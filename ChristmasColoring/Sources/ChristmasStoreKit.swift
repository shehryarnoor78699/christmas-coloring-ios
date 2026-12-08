import Foundation
import StoreKit

@MainActor
final class ChristmasStoreKit {
    static let productIDs = [
        "christmas_pro_weekly",
        "christmas_pro_monthly",
        "christmas_pro_lifetime"
    ]
    private let defaults = UserDefaults.standard
    private static let proKey = "christmas.pro.unlocked.v2"
    private(set) var products: [String: Product] = [:]
    private var updatesTask: Task<Void, Never>?

    var onChange: (() -> Void)?
    var onMessage: ((String) -> Void)?

    var isPro: Bool {
        get { defaults.bool(forKey: Self.proKey) }
        set { defaults.set(newValue, forKey: Self.proKey) }
    }

    init() {
        updatesTask = Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let tx) = result {
                    await self?.setPro(true)
                    await tx.finish()
                }
            }
        }
        Task { await refresh() }
    }

    deinit { updatesTask?.cancel() }

    private func setPro(_ val: Bool) {
        isPro = val
        onChange?()
    }

    func priceMap() -> [String: String] {
        var out: [String: String] = [:]
        for id in Self.productIDs {
            if let p = products[id] { out[id] = p.displayPrice }
        }
        return out
    }

    func refresh() async {
        var entitled = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, tx.revocationDate == nil, Self.productIDs.contains(tx.productID) {
                entitled = true
            }
        }
        if entitled { isPro = true }
        if products.isEmpty, let fetched = try? await Product.products(for: Self.productIDs) {
            for p in fetched { products[p.id] = p }
        }
        onChange?()
    }

    func purchase(productID: String) async {
        if products[productID] == nil { await refresh() }
        guard let target = products[productID] else {
            onMessage?("App Store product unavailable right now. Please check connection and retry.")
            return
        }
        do {
            let result = try await target.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let tx) = verification {
                    isPro = true
                    await tx.finish()
                    onMessage?("Christmas Studio Pro Unlocked! All 300 pages & tools are ready ✓")
                    onChange?()
                }
            case .pending:
                onMessage?("Purchase is pending approval.")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            onMessage?("Purchase could not be completed. Tap Restore Purchases if already owned.")
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refresh()
        onMessage?(isPro ? "Christmas Studio Pro Restored ✓" : "No previous Christmas Studio Pro purchase found.")
    }
}
