import SwiftUI

@main
struct ClearLabelApp: App {
    @StateObject private var proStore = ClearLabelProStore()
    @StateObject private var scanStore = ClearLabelScanStore()

    var body: some Scene {
        WindowGroup {
            ClearLabelRootView()
                .environmentObject(proStore)
                .environmentObject(scanStore)
                .preferredColorScheme(.light)
        }
    }
}
