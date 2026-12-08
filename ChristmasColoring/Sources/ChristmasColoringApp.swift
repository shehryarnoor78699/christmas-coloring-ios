import SwiftUI

@main
struct ChristmasColoringApp: App {
    var body: some Scene {
        WindowGroup {
            ColoringHost().ignoresSafeArea()
        }
    }
}

struct ColoringHost: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ChristmasViewController { ChristmasViewController() }
    func updateUIViewController(_ uiViewController: ChristmasViewController, context: Context) {}
}
