import SwiftUI

@main
struct BreastfeedingApp: App {
    var body: some Scene {
        WindowGroup {
            BreastfeedingHost().ignoresSafeArea()
        }
    }
}

struct BreastfeedingHost: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> BreastfeedingViewController { BreastfeedingViewController() }
    func updateUIViewController(_ uiViewController: BreastfeedingViewController, context: Context) {}
}
