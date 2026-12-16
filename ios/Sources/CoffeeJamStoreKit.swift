import Foundation
import StoreKit

@MainActor
final class CoffeeJamStoreKit: ObservableObject {
    static let shared = CoffeeJamStoreKit()
    static let productIDs = [
        "barista_vip_lifetime",
        "barista_vip_monthly",
        "barista_vip_weekly",
        "barista_coins_1000",
        "barista_coins_5000",
        "barista_coins_12000",
        "barista_booster_pack"
    ]

    @Published var isVIP: Bool = false
    var onVIPChanged: ((Bool) -> Void)?
    var onCoinsGranted: ((Int) -> Void)?
    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task {
            await refreshEntitlements()
            for await result in Transaction.updates {
                if case .verified(let tx) = result {
                    await handleVerified(tx)
                    await tx.finish()
                }
            }
        }
    }

    func refreshEntitlements() async {
        var vip = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result {
                if tx.productID.contains("vip") && tx.revocationDate == nil {
                    vip = true
                }
            }
        }
        isVIP = vip
        onVIPChanged?(vip)
    }

    func purchase(_ productId: String) async {
        do {
            let products = try await Product.products(for: [productId])
            guard let product = products.first else { return }
            let result = try await product.purchase()
            if case .success(.verified(let tx)) = result {
                await handleVerified(tx)
                await tx.finish()
            }
        } catch {
            print("StoreKit purchase error: \(error)")
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    private func handleVerified(_ tx: Transaction) async {
        switch tx.productID {
        case "barista_coins_1000":
            onCoinsGranted?(1000)
        case "barista_coins_5000":
            onCoinsGranted?(5000)
        case "barista_coins_12000":
            onCoinsGranted?(12000)
        case "barista_booster_pack":
            onCoinsGranted?(600)
        default:
            if tx.productID.contains("vip") {
                isVIP = true
                onVIPChanged?(true)
            }
        }
    }
}
