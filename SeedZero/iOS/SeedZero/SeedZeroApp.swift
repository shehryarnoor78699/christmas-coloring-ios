import SwiftUI

@main
struct SeedZeroApp: App {
    @StateObject private var proStore = SeedZeroProStore()
    @StateObject private var scanStore = SeedZeroScanStore()

    var body: some Scene {
        WindowGroup {
            SeedZeroRootView()
                .environmentObject(proStore)
                .environmentObject(scanStore)
                .preferredColorScheme(.dark)
        }
    }
}
