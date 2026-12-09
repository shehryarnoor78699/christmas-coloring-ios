import SwiftUI
import GoogleMobileAds

@main
struct WaterSortApp: App {
    init() {
        GADMobileAds.sharedInstance().start(completionHandler: nil)
    }

    var body: some Scene {
        WindowGroup {
            WaterSortContainer()
                .ignoresSafeArea()
        }
    }
}

struct WaterSortContainer: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> WaterSortViewController {
        WaterSortViewController()
    }
    func updateUIViewController(_ uiViewController: WaterSortViewController, context: Context) {}
}
