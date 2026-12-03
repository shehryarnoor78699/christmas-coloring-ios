import Foundation
import StoreKit

@MainActor
final class ClearLabelProStore: ObservableObject {
    nonisolated static let productID = "clearlabel_pro"
    private static let entitlementKey = "ios_clearlabel_pro_verified"
    private static let scansUsedKey = "ios_clearlabel_free_scans_used"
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

    var freeScansRemaining: Int {
        isPro ? 9999 : max(0, Self.maxFreeScans - freeScansUsed)
    }

    var canScanLive: Bool {
        isPro || freeScansUsed < Self.maxFreeScans
    }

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
                    statusMessage = "ClearLabel Pro Lifetime Unlocked!"
                }
            case .pending:
                statusMessage = "Purchase is pending approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            statusMessage = "Checkout could not be completed. Tap Restore Purchases if already owned."
        }
    }

    func restore() async {
        isLoading = true
        defer { isLoading = false }
        try? await AppStore.sync()
        await verifyEntitlements()
        statusMessage = isPro ? "ClearLabel Pro restored!" : "No previous ClearLabel Pro purchase found on this Apple Account."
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
                if case .verified(let tx) = result, tx.productID == ClearLabelProStore.productID {
                    await tx.finish()
                    await MainActor.run { self?.setPro(true) }
                }
            }
        }
    }
}

@MainActor
final class ClearLabelScanStore: ObservableObject {
    private static let historyKey = "clearlabel_scan_history_v1"
    @Published var currentReport: ScannedProductReport
    @Published var history: [ScannedProductReport] = []
    @Published var isFetchingBarcode = false

    init() {
        if let raw = UserDefaults.standard.data(forKey: Self.historyKey),
           let saved = try? JSONDecoder().decode([ScannedProductReport].self, from: raw),
           let first = saved.first {
            self.history = saved
            self.currentReport = first
        } else {
            self.currentReport = AdditiveCatalog.samples[0]
        }
    }

    func recordReport(_ report: ScannedProductReport, save: Bool = true) {
        currentReport = report
        if save {
            history.insert(report, at: 0)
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

    func lookupBarcode(_ rawCode: String) async -> ScannedProductReport {
        let clean = rawCode.filter(\.isNumber)
        if let sample = AdditiveCatalog.samples.first(where: { $0.barcode == clean }) {
            return sample
        }
        isFetchingBarcode = true
        defer { isFetchingBarcode = false }
        if !clean.isEmpty, let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(clean).json") {
            var req = URLRequest(url: url, timeoutInterval: 6.5)
            req.setValue("ClearLabelScanner/1.0 (iOS; contact@shehryarnoor.com)", forHTTPHeaderField: "User-Agent")
            if let (data, resp) = try? await URLSession.shared.data(for: req),
               (resp as? HTTPURLResponse)?.statusCode == 200,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               (json["status"] as? Int) == 1,
               let prod = json["product"] as? [String: Any] {
                let rawName = (prod["product_name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let name = rawName.isEmpty ? "Scanned Grocery Item" : rawName
                let rawBrand = (prod["brands"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let brand = rawBrand.isEmpty ? "Open Food Facts" : rawBrand
                let nova = (prod["nova_group"] as? Int) ?? 0
                let ingr = (prod["ingredients_text"] as? String) ?? ""
                let tags = (prod["additives_tags"] as? [String] ?? []).map { $0.replacingOccurrences(of: "en:", with: "") }.joined(separator: " ")
                let combined = (ingr + " " + tags).trimmingCharacters(in: .whitespacesAndNewlines)
                return AdditiveCatalog.analyze(
                    barcode: clean,
                    name: name,
                    brand: brand,
                    explicitNova: nova,
                    ingredients: combined.isEmpty ? "Ingredients not listed in catalog yet. Use Label OCR mode to read printed ingredients." : combined
                )
            }
        }
        return AdditiveCatalog.analyze(
            barcode: clean.isEmpty ? "BARCODE" : clean,
            name: "Barcode \(clean)",
            brand: "Local Check",
            ingredients: "Product barcode not yet in public catalog or offline. Switch scanner to 'Label OCR' to read the printed Ingredients list directly!"
        )
    }
}
