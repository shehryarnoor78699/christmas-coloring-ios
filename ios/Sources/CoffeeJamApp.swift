import SwiftUI
import GoogleMobileAds

@main
struct CoffeeJamApp: App {
    init() {
        GADMobileAds.sharedInstance().start(completionHandler: nil)
    }

    var body: some Scene {
        WindowGroup {
            CoffeeJamContainer()
                .ignoresSafeArea()
                .onOpenURL { url in
                    if let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
                       let room = comps.queryItems?.first(where: { $0.name == "room" })?.value {
                        NotificationCenter.default.post(name: .coffeeJamRoomInvite, object: room)
                    }
                }
        }
    }
}

extension Notification.Name {
    static let coffeeJamRoomInvite = Notification.Name("coffeeJamRoomInvite")
}

struct CoffeeJamContainer: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> CoffeeJamViewController {
        CoffeeJamViewController()
    }
    func updateUIViewController(_ uiViewController: CoffeeJamViewController, context: Context) {}
}
