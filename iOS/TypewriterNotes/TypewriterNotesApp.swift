import SwiftUI
import CoreText

@main
struct TypewriterNotesApp: App {
    init() {
        Self.registerBundledFont()
    }

    var body: some Scene {
        WindowGroup {
            RootDeskView()
                .preferredColorScheme(.dark)
        }
    }

    private static func registerBundledFont() {
        guard let fontURL = Bundle.main.url(forResource: "CourierPrime-Regular", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, nil)
    }
}
