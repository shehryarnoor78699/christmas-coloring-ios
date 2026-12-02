import SwiftUI

struct BrassRailView: View {
    let caretNormalizedX: CGFloat
    let kickOffset: CGFloat
    let lampOn: Bool
    let onToggleLamp: () -> Void

    var body: some View {
        GeometryReader { geo in
            let railWidth = geo.size.width
            let clampedX = min(max(railWidth * caretNormalizedX + kickOffset, 18), max(18, railWidth - 18))

            ZStack(alignment: .leading) {
                // Dark recessed channel
                Capsule()
                    .fill(Color(hex: 0x101713))
                    .frame(height: 9)

                // Brushed steel inner guide bar
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x82917D), Color(hex: 0x4F584F)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .padding(.horizontal, 5)
                    .frame(height: 5)

                // Brass carriage head
                Button(action: onToggleLamp) {
                    ZStack(alignment: .top) {
                        if lampOn {
                            // Tiny lamp stem above carriage when lamp is ON
                            VStack(spacing: 0) {
                                Rectangle()
                                    .fill(Color(hex: 0x302E28))
                                    .frame(width: 8, height: 3)
                                Rectangle()
                                    .fill(Color(hex: 0x594E3C))
                                    .frame(width: 2, height: 8)
                            }
                            .offset(y: -11)
                        }

                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0xE3BB7B), Color(hex: 0xB4874D)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .strokeBorder(Color(hex: 0x977143), lineWidth: 2.5)
                            )
                            .shadow(color: lampOn ? Color(hex: 0xFFD598, alpha: 0.56) : Color.black.opacity(0.45),
                                    radius: lampOn ? 6 : 2, x: 0, y: lampOn ? -2 : 1)
                            .frame(width: 30, height: 13)
                    }
                }
                .buttonStyle(.plain)
                .position(x: clampedX, y: geo.size.height / 2)
                .accessibilityLabel(lampOn ? "Brass carriage, desk lamp on. Double-tap to turn off." : "Brass carriage. Double-tap to turn on desk lamp.")
            }
        }
        .frame(height: 15)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
    }
}

struct TypewriterKeyboardView: View {
    let lampOn: Bool
    let sentenceStart: Bool
    let onType: (String) -> Void
    let onBackspace: () -> Void

    @State private var symbolsMode: Bool = false
    @State private var shifted: Bool = true
    @State private var capsLock: Bool = false
    @State private var lastShiftTap: Date = .distantPast

    private let letterRows = [
        ["q","w","e","r","t","y","u","i","o","p"],
        ["a","s","d","f","g","h","j","k","l"],
        ["z","x","c","v","b","n","m"]
    ]
    private let symbolRows = [
        ["1","2","3","4","5","6","7","8","9","0"],
        ["@","#","$","%","&","-","+","(",")"],
        ["!","?",":",";","'","\"","/"]
    ]

    var body: some View {
        VStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { rowIdx in
                HStack(spacing: 4) {
                    if rowIdx == 2 {
                        KeyCapButton(
                            kind: (!symbolsMode && shifted) ? .accent : .action,
                            lampOn: lampOn,
                            weight: 1.25,
                            accessibilityLabel: capsLock ? "Shift, caps lock on" : "Shift"
                        ) {
                            handleShiftTap()
                        } content: {
                            DeskIconView(kind: .shift, size: 20, color: keyTextColor)
                        }
                    }

                    let activeRow = symbolsMode ? symbolRows[rowIdx] : letterRows[rowIdx]
                    ForEach(activeRow, id: \.self) { rawChar in
                        let displayChar = (!symbolsMode && shifted) ? rawChar.uppercased() : rawChar
                        KeyCapButton(
                            kind: .letter,
                            lampOn: lampOn,
                            weight: 1.0,
                            accessibilityLabel: displayChar
                        ) {
                            onType(displayChar)
                            if shifted && !capsLock && !symbolsMode {
                                shifted = false
                            }
                        } content: {
                            Text(displayChar)
                                .font(DeskStyle.typewriterFont(size: 19, bold: true))
                                .foregroundColor(keyTextColor)
                        }
                    }

                    if rowIdx == 2 {
                        KeyCapButton(
                            kind: .action,
                            lampOn: lampOn,
                            weight: 1.25,
                            accessibilityLabel: "Backspace"
                        ) {
                            onBackspace()
                        } content: {
                            DeskIconView(kind: .erase, size: 20, color: keyTextColor)
                        }
                    }
                }
                .padding(.horizontal, rowIdx == 1 ? 11 : 0)
            }

            // Bottom Space & Return Row
            HStack(spacing: 4) {
                KeyCapButton(
                    kind: .action,
                    lampOn: lampOn,
                    weight: 1.65,
                    accessibilityLabel: symbolsMode ? "Letters" : "Numbers and symbols"
                ) {
                    symbolsMode.toggle()
                } content: {
                    Text(symbolsMode ? "ABC" : "123")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(keyTextColor)
                }

                KeyCapButton(kind: .letter, lampOn: lampOn, weight: 0.95, accessibilityLabel: "Comma") {
                    onType(",")
                } content: {
                    Text(",")
                        .font(DeskStyle.typewriterFont(size: 19, bold: true))
                        .foregroundColor(keyTextColor)
                }

                KeyCapButton(kind: .letter, lampOn: lampOn, weight: 3.6, accessibilityLabel: "Space") {
                    onType(" ")
                } content: {
                    Text("space")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(keyTextColor)
                }

                KeyCapButton(kind: .letter, lampOn: lampOn, weight: 0.95, accessibilityLabel: "Period") {
                    onType(".")
                } content: {
                    Text(".")
                        .font(DeskStyle.typewriterFont(size: 19, bold: true))
                        .foregroundColor(keyTextColor)
                }

                KeyCapButton(kind: .accent, lampOn: lampOn, weight: 1.65, accessibilityLabel: "Return") {
                    onType("\n")
                } content: {
                    DeskIconView(kind: .carriageReturn, size: 20, color: keyTextColor)
                }
            }
        }
        .padding(.horizontal, 7)
        .padding(.top, 6)
        .padding(.bottom, 8)
        .background(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: lampOn
                            ? [Color(hex: 0x222922), Color(hex: 0x1D231D)]
                            : [Color(hex: 0x303D33), Color(hex: 0x242E27)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .strokeBorder(lampOn ? Color(hex: 0x41463E) : Color(hex: 0x47564B), lineWidth: 1)
        )
        .onChange(of: sentenceStart) { newValue in
            if !capsLock {
                shifted = newValue
            }
        }
    }

    private var keyTextColor: Color {
        lampOn ? Color(hex: 0xEBE4D5) : Color(hex: 0x332B22)
    }

    private func handleShiftTap() {
        if symbolsMode {
            symbolsMode = false
        } else {
            let now = Date()
            if now.timeIntervalSince(lastShiftTap) < 0.33 && !capsLock {
                capsLock = true
                shifted = true
            } else {
                shifted.toggle()
                capsLock = false
            }
            lastShiftTap = now
        }
    }
}

private enum KeyCapKind {
    case letter, action, accent
}

private struct KeyCapButton<LabelContent: View>: View {
    let kind: KeyCapKind
    let lampOn: Bool
    let weight: CGFloat
    let accessibilityLabel: String
    let action: () -> Void
    @ViewBuilder let content: () -> LabelContent

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(gradientColors)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(lampOn ? Color(hex: 0x56584D) : Color(hex: 0xD5BC8F), lineWidth: 1)
                    )
                    .shadow(color: lampOn ? Color(hex: 0x191C18) : Color(hex: 0x162019), radius: 0, x: 0, y: 2)

                content()
                    .padding(.bottom, 2)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 41)
            .scaleEffect(isPressed ? 0.96 : 1.0)
            .offset(y: isPressed ? 2 : 0)
        }
        .buttonStyle(KeyPressStyle(isPressed: $isPressed))
        .layoutPriority(Double(weight))
        .frame(minWidth: 20 * weight, maxWidth: .infinity)
        .accessibilityLabel(accessibilityLabel)
    }

    private var gradientColors: LinearGradient {
        if lampOn {
            switch kind {
            case .accent:
                return LinearGradient(colors: [Color(hex: 0x746445), Color(hex: 0x5B513E)], startPoint: .top, endPoint: .bottom)
            case .letter, .action:
                return LinearGradient(colors: [Color(hex: 0x484B41), Color(hex: 0x3B3E36)], startPoint: .top, endPoint: .bottom)
            }
        } else {
            switch kind {
            case .letter:
                return LinearGradient(colors: [Color(hex: 0xF6EAD1), Color(hex: 0xEDDBB9)], startPoint: .top, endPoint: .bottom)
            case .action:
                return LinearGradient(colors: [Color(hex: 0xDFCBA7), Color(hex: 0xC5AD84)], startPoint: .top, endPoint: .bottom)
            case .accent:
                return LinearGradient(colors: [Color(hex: 0xE4BC7D), Color(hex: 0xCC9D56)], startPoint: .top, endPoint: .bottom)
            }
        }
    }
}

private struct KeyPressStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { newVal in
                withAnimation(.easeOut(duration: 0.08)) {
                    isPressed = newVal
                }
            }
    }
}
