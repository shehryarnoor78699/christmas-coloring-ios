import Foundation
import StoreKit

@MainActor
final class FruityStoreKit {
    static let productIDs: [String] = [
        "fruity_vip_weekly",
        "fruity_vip_monthly",
        "fruity_remove_ads",
        "fruity_starter_pack",
        "fruity_coins_1500"
    ]

    private let defaults = UserDefaults.standard
    private static let vipKey = "fruity.entitlement.vip"
    private static let noAdsKey = "fruity.entitlement.noads"
    private static let starterKey = "fruity.entitlement.starter"

    private(set) var products: [String: Product] = [:]
    private var updatesTask: Task<Void, Never>?

    var onStateChange: (() -> Void)?
    var onCoinsGranted: ((Int) -> Void)?
    var onStarterGranted: (() -> Void)?
    var onStatusMessage: ((String) -> Void)?

    var isVIP: Bool {
        get { defaults.bool(forKey: Self.vipKey) }
        set { defaults.set(newValue, forKey: Self.vipKey) }
    }

    var hasNoAds: Bool {
        get { isVIP || defaults.bool(forKey: Self.noAdsKey) }
        set { defaults.set(newValue, forKey: Self.noAdsKey) }
    }

    var starterBought: Bool {
        get { defaults.bool(forKey: Self.starterKey) }
        set { defaults.set(newValue, forKey: Self.starterKey) }
    }

    init() {
        updatesTask = Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let tx) = result {
                    await self?.applyVerified(tx)
                    await tx.finish()
                }
            }
        }
        Task { await refresh() }
    }

    deinit {
        updatesTask?.cancel()
    }

    func refresh() async {
        await verifyCurrentEntitlements()
        if products.isEmpty {
            if let fetched = try? await Product.products(for: Self.productIDs) {
                var map: [String: Product] = [:]
                for p in fetched { map[p.id] = p }
                products = map
                onStateChange?()
            }
        }
    }

    func priceMap() -> [String: String] {
        var out: [String: String] = [:]
        for id in Self.productIDs {
            if let p = products[id] { out[id] = p.displayPrice }
        }
        return out
    }

    func purchase(productID: String) async {
        if products[productID] == nil { await refresh() }
        guard let target = products[productID] else {
            onStatusMessage?("App Store product unavailable right now. Please check your connection and try again.")
            return
        }
        do {
            let result = try await target.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let tx) = verification {
                    await applyVerified(tx)
                    await tx.finish()
                } else {
                    onStatusMessage?("Purchase verification could not be completed.")
                }
            case .pending:
                onStatusMessage?("Purchase is pending approval.")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            onStatusMessage?("Checkout could not be completed. Tap Restore Purchases if already owned.")
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await verifyCurrentEntitlements()
        onStatusMessage?(isVIP || hasNoAds || starterBought
            ? "Purchases restored on this device ✓"
            : "No previous Fruity Saga purchases found on this Apple Account.")
    }

    private func verifyCurrentEntitlements() async {
        var vip = false
        var noAds = false
        var starter = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result, tx.revocationDate == nil else { continue }
            switch tx.productID {
            case "fruity_vip_weekly", "fruity_vip_monthly":
                vip = true
                noAds = true
            case "fruity_remove_ads":
                noAds = true
            case "fruity_starter_pack":
                starter = true
            default:
                break
            }
        }
        isVIP = vip
        if noAds { defaults.set(true, forKey: Self.noAdsKey) }
        if starter { starterBought = true }
        onStateChange?()
    }

    private func applyVerified(_ tx: Transaction) async {
        switch tx.productID {
        case "fruity_vip_weekly", "fruity_vip_monthly":
            isVIP = true
            defaults.set(true, forKey: Self.noAdsKey)
            onStatusMessage?("Fruity VIP Pass Activated! Unlimited Hearts & Zero Ads ✓")
        case "fruity_remove_ads":
            defaults.set(true, forKey: Self.noAdsKey)
            onStatusMessage?("All Ads Removed Forever ✓")
        case "fruity_starter_pack":
            if !starterBought {
                starterBought = true
                onStarterGranted?()
            }
            onStatusMessage?("Orchard Starter Pack Unlocked ✓")
        case "fruity_coins_1500":
            onCoinsGranted?(1500)
            onStatusMessage?("+1,500 Golden Coins Added ✓")
        default:
            break
        }
        onStateChange?()
    }
}
