import SwiftUI
@main struct FruitySagaApp: App {
    var body: some Scene { WindowGroup { GameHost().ignoresSafeArea() } }
}
struct GameHost: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> GameViewController { GameViewController() }
    func updateUIViewController(_ controller: GameViewController, context: Context) {}
}
