import Foundation
import StoreKit

@MainActor
final class SeedZeroProStore: ObservableObject {
    nonisolated static let productID = "seedzero_pro"
    private static let entitlementKey = "ios_seedzero_pro_verified"
    private static let scansUsedKey = "ios_seedzero_free_scans_used"
    static let maxFreeScans = 3

    @Published private(set) var isPro: Bool
    @Published private(set) var freeScansUsed: Int
    @Published private(set) var product: Product?
    @Published private(set) var isLoading: Bool = false
    @Published var statusMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        self.isPro = UserDefaults.standard.bool(forKey: Self.entitlementKey)
        self.freeScansUsed = UserDefaults.standard.integer(forKey: Self.scansUsedKey)
        updatesTask = listenForTransactions()
        Task { await refresh() }
    }

    deinit { updatesTask?.cancel() }

    var formattedPrice: String { product?.displayPrice ?? "$6.99" }
    var freeScansRemaining: Int { isPro ? 9999 : max(0, Self.maxFreeScans - freeScansUsed) }
    var canScanLive: Bool { isPro || freeScansUsed < Self.maxFreeScans }

    func recordLiveScan() {
        guard !isPro else { return }
        freeScansUsed += 1
        UserDefaults.standard.set(freeScansUsed, forKey: Self.scansUsedKey)
    }

    func refresh() async {
        await verifyEntitlements()
        if product == nil {
            if let fetched = try? await Product.products(for: [Self.productID]).first {
                product = fetched
            }
        }
    }

    func purchase() async {
        guard !isPro else { return }
        if product == nil { await refresh() }
        guard let target = product else {
            statusMessage = "App Store product unavailable right now. Check connection and retry."
            return
        }
        isLoading = true
        statusMessage = nil
        defer { isLoading = false }
        do {
            let result = try await target.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let tx) = verification {
                    setPro(true)
                    await tx.finish()
                    statusMessage = "SeedZero Pro Lifetime Unlocked!"
                }
            case .pending:
                statusMessage = "Purchase is pending approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            statusMessage = "Checkout could not complete. Tap Restore Purchases if already owned."
        }
    }

    func restore() async {
        isLoading = true
        defer { isLoading = false }
        try? await AppStore.sync()
        await verifyEntitlements()
        statusMessage = isPro ? "SeedZero Pro restored!" : "No previous SeedZero Pro purchase found on this Apple Account."
    }

    private func verifyEntitlements() async {
        var entitled = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, tx.productID == Self.productID, tx.revocationDate == nil {
                entitled = true
            }
        }
        if entitled { setPro(true) }
    }

    private func setPro(_ val: Bool) {
        isPro = val
        UserDefaults.standard.set(val, forKey: Self.entitlementKey)
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let tx) = result, tx.productID == SeedZeroProStore.productID {
                    await tx.finish()
                    await MainActor.run { self?.setPro(true) }
                }
            }
        }
    }
}

@MainActor
final class SeedZeroScanStore: ObservableObject {
    private static let historyKey = "seedzero_scan_history_v1"
    @Published var currentVerdict: SeedOilVerdictReport
    @Published var history: [SeedOilVerdictReport] = []
    @Published var isFetching = false

    init() {
        if let raw = UserDefaults.standard.data(forKey: Self.historyKey),
           let saved = try? JSONDecoder().decode([SeedOilVerdictReport].self, from: raw),
           let first = saved.first {
            self.history = saved
            self.currentVerdict = first
        } else {
            self.currentVerdict = SeedOilCatalog.samples[0]
        }
    }

    func record(_ rep: SeedOilVerdictReport, save: Bool = true) {
        currentVerdict = rep
        if save {
            history.insert(rep, at: 0)
            if history.count > 40 { history = Array(history.prefix(40)) }
            if let data = try? JSONEncoder().encode(history) {
                UserDefaults.standard.set(data, forKey: Self.historyKey)
            }
        }
    }

    func clearHistory() {
        history.removeAll()
        UserDefaults.standard.removeObject(forKey: Self.historyKey)
    }

    func lookupBarcode(_ rawCode: String) async -> SeedOilVerdictReport {
        let clean = rawCode.filter(\.isNumber)
        if let sample = SeedOilCatalog.samples.first(where: { $0.barcode == clean }) {
            return sample
        }
        isFetching = true
        defer { isFetching = false }
        if !clean.isEmpty, let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(clean).json") {
            var req = URLRequest(url: url, timeoutInterval: 6.5)
            req.setValue("SeedZeroScanner/1.0 (iOS; contact@shehryarnoor.com)", forHTTPHeaderField: "User-Agent")
            if let (data, resp) = try? await URLSession.shared.data(for: req),
               (resp as? HTTPURLResponse)?.statusCode == 200,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               (json["status"] as? Int) == 1,
               let prod = json["product"] as? [String: Any] {
                let rawName = (prod["product_name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let name = rawName.isEmpty ? "Scanned Grocery Item" : rawName
                let rawBrand = (prod["brands"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let brand = rawBrand.isEmpty ? "Open Food Facts" : rawBrand
                let ingr = (prod["ingredients_text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return SeedOilCatalog.analyze(
                    barcode: clean,
                    name: name,
                    brand: brand,
                    ingredients: ingr.isEmpty ? "Ingredients not listed in catalog yet. Switch to Label OCR mode to read printed ingredients." : ingr
                )
            }
        }
        return SeedOilCatalog.analyze(
            barcode: clean.isEmpty ? "BARCODE" : clean,
            name: "Barcode \(clean)",
            brand: "Local Check",
            ingredients: "Barcode not yet in public catalog or offline. Switch scanner to 'Label OCR' to read the printed Ingredients list directly!"
        )
    }
}
