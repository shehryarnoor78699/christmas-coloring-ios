import SwiftUI
import UIKit

enum DeskStyle {
    // Core Desk Palette matching UI-Preview & Android 1:1
    static let desk = Color(hex: 0x19221F)
    static let deskDark = Color(hex: 0x111916)
    static let panel = Color(hex: 0x25312B)
    static let dialogBg = Color(hex: 0x26322B)
    static let optionBg = Color(hex: 0x202C25)
    static let optionActive = Color(hex: 0x34423A)
    static let line = Color(hex: 0x405049)
    static let cream = Color(hex: 0xF3E6CD)
    static let muted = Color(hex: 0xBAC5B8)
    static let gold = Color(hex: 0xE0B97C)
    static let goldButton = Color(hex: 0x907043)
    static let lightInk = Color(hex: 0x645746)
    static let danger = Color(hex: 0xFFC7B6)

    static let deskUIColor = UIColor(hex: 0x19221F)
    static let lightInkUIColor = UIColor(hex: 0x645746)

    struct PaperChoice: Identifiable, Equatable {
        let id: Int
        let name: String
        let hex: UInt32
        let textureAsset: String
        let isPro: Bool

        var color: Color { Color(hex: hex) }
        var uiColor: UIColor { UIColor(hex: hex) }
    }

    struct InkChoice: Identifiable, Equatable {
        let id: Int
        let name: String
        let hex: UInt32

        var color: Color { Color(hex: hex) }
        var uiColor: UIColor { UIColor(hex: hex) }
    }

    static let papers: [PaperChoice] = [
        PaperChoice(id: 0, name: "Ivory", hex: 0xF4E7CC, textureAsset: "texture_ivory", isPro: false),
        PaperChoice(id: 1, name: "Linen", hex: 0xF2EFE2, textureAsset: "texture_linen", isPro: false),
        PaperChoice(id: 2, name: "Sage", hex: 0xDDE4D1, textureAsset: "texture_sage", isPro: false),
        PaperChoice(id: 3, name: "Rose", hex: 0xF0DED5, textureAsset: "texture_rose", isPro: false),
        PaperChoice(id: 4, name: "Laid", hex: 0xE1D1AE, textureAsset: "texture_laid", isPro: true),
        PaperChoice(id: 5, name: "Speckled", hex: 0xE3CFB1, textureAsset: "texture_speckled", isPro: true)
    ]

    static let inks: [InkChoice] = [
        InkChoice(id: 0, name: "Black", hex: 0x302722),
        InkChoice(id: 1, name: "Sepia", hex: 0x704329),
        InkChoice(id: 2, name: "Indigo", hex: 0x314467),
        InkChoice(id: 3, name: "Wine", hex: 0x762F46)
    ]

    static func paper(at index: Int) -> PaperChoice {
        papers.indices.contains(index) ? papers[index] : papers[0]
    }

    static func ink(at index: Int) -> InkChoice {
        inks.indices.contains(index) ? inks[index] : inks[0]
    }

    static func typewriterFont(size: CGFloat, bold: Bool = false) -> Font {
        if UIFont(name: "CourierPrime-Regular", size: size) != nil {
            return bold ? Font.custom("CourierPrime-Regular", size: size).weight(.bold) : Font.custom("CourierPrime-Regular", size: size)
        }
        return .system(size: size, weight: bold ? .bold : .regular, design: .monospaced)
    }

    static func typewriterUIFont(size: CGFloat, bold: Bool = false) -> UIFont {
        if let custom = UIFont(name: "CourierPrime-Regular", size: size) {
            if bold, let descriptor = custom.fontDescriptor.withSymbolicTraits(.traitBold) {
                return UIFont(descriptor: descriptor, size: size)
            }
            return custom
        }
        return UIFont.monospacedSystemFont(ofSize: size, weight: bold ? .bold : .regular)
    }

    static func serifFont(size: CGFloat) -> Font {
        Font.custom("Georgia", size: size)
    }

    static func serifUIFont(size: CGFloat) -> UIFont {
        UIFont(name: "Georgia", size: size) ?? UIFont.systemFont(ofSize: size, weight: .regular)
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}
