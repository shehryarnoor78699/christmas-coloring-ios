import Foundation
import StoreKit

enum ExportPageSize: String, CaseIterable, Identifiable {
    case basic = "Basic"
    case a4 = "A4"
    case a5 = "A5"
    case usLetter = "US Letter"

    var id: String { rawValue }

    var pageRect: CGRect {
        switch self {
        case .basic:
            return CGRect(x: 0, y: 0, width: 540, height: 756)
        case .a4:
            return CGRect(x: 0, y: 0, width: 595, height: 842)
        case .a5:
            return CGRect(x: 0, y: 0, width: 420, height: 595)
        case .usLetter:
            return CGRect(x: 0, y: 0, width: 612, height: 792)
        }
    }

    // A4, A5, and US Letter all require Typewriter Pro.
    // Basic allows 1 free trial export, after which Typewriter Pro is required for all exports.
    var requiresPro: Bool {
        self != .basic
    }
}

@MainActor
final class ProStore: ObservableObject {
    nonisolated static let productID = "typewriter_pro"
    private static let entitlementCacheKey = "ios_typewriter_pro_verified"
    private static let freeExportsUsedKey = "ios_free_basic_exports_used"
    static let maxFreeExports = 1

    @Published private(set) var isPro: Bool
    @Published private(set) var freeExportsUsed: Int
    @Published private(set) var product: Product?
    @Published private(set) var isLoading: Bool = false
    @Published var statusMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        self.isPro = UserDefaults.standard.bool(forKey: Self.entitlementCacheKey)
        self.freeExportsUsed = UserDefaults.standard.integer(forKey: Self.freeExportsUsedKey)
        updatesTask = listenForTransactions()
        Task {
            await refresh()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    var formattedPrice: String {
        product?.displayPrice ?? "Rs 2,000"
    }

    var hasFreeBasicExportRemaining: Bool {
        isPro || freeExportsUsed < Self.maxFreeExports
    }

    var freeExportsRemainingCount: Int {
        max(0, Self.maxFreeExports - freeExportsUsed)
    }

    func canExport(size: ExportPageSize) -> Bool {
        if isPro { return true }
        if size.requiresPro { return false }
        return freeExportsUsed < Self.maxFreeExports
    }

    func recordExportUsed() {
        guard !isPro else { return }
        freeExportsUsed += 1
        UserDefaults.standard.set(freeExportsUsed, forKey: Self.freeExportsUsedKey)
    }

    func refresh() async {
        await verifyCurrentEntitlements()
        if product == nil {
            do {
                let fetched = try await Product.products(for: [Self.productID])
                product = fetched.first
            } catch {
                // Offline or product not yet available; cached entitlement still respected.
            }
        }
    }

    func purchase() async {
        guard !isPro else { return }
        if product == nil {
            await refresh()
        }
        guard let targetProduct = product else {
            statusMessage = "App Store product is currently unavailable. Check your connection and try again."
            return
        }

        isLoading = true
        statusMessage = nil
        defer { isLoading = false }

        do {
            let result = try await targetProduct.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    setEntitled(true)
                    await transaction.finish()
                    statusMessage = "Typewriter Pro is now unlocked on this device."
                } else {
                    statusMessage = "Purchase verification could not be completed."
                }
            case .pending:
                statusMessage = "Your purchase is pending approval in the App Store."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            statusMessage = "App Store checkout could not complete. You can also Restore Purchases below."
        }
    }

    func restorePurchases() async {
        isLoading = true
        statusMessage = nil
        defer { isLoading = false }

        do {
            try await AppStore.sync()
            await verifyCurrentEntitlements()
            statusMessage = isPro
                ? "Your Typewriter Pro purchase has been restored."
                : "No previous Typewriter Pro purchase was found for this Apple Account."
        } catch {
            statusMessage = "Connect to the App Store to restore purchases."
        }
    }

    private func verifyCurrentEntitlements() async {
        var entitled = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                entitled = true
            }
        }
        setEntitled(entitled)
    }

    private func setEntitled(_ value: Bool) {
        if isPro != value {
            isPro = value
            UserDefaults.standard.set(value, forKey: Self.entitlementCacheKey)
        }
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    if transaction.productID == ProStore.productID {
                        let valid = transaction.revocationDate == nil
                        await MainActor.run {
                            self?.setEntitled(valid)
                        }
                    }
                    await transaction.finish()
                }
            }
        }
    }
}
