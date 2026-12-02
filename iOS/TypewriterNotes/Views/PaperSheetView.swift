import SwiftUI
import UIKit

enum ActiveEditorField {
    case title
    case body
}

@MainActor
final class TypewriterEditorBridge: ObservableObject {
    @Published var activeField: ActiveEditorField = .body
    @Published var caretNormalizedX: CGFloat = 0.5
    @Published var strikeFlash: Bool = false
    @Published var lineFeedBump: Bool = false
    @Published var carriageKick: CGFloat = 0

    weak var titleField: UITextField?
    weak var bodyTextView: RuledPaperTextView?

    func focusBodyAtEnd() {
        bodyTextView?.becomeFirstResponder()
    }

    func typeText(_ str: String, onAction: (KeyAction) -> Void) {
        if activeField == .title, let tf = titleField {
            if str == "\n" {
                activeField = .body
                bodyTextView?.becomeFirstResponder()
                triggerFeedback(.carriageReturn, onAction: onAction)
                return
            }
            let current = tf.text ?? ""
            guard current.count + str.count <= 120 else { return }
            tf.insertText(str)
            triggerFeedback(str == " " ? .space : .strike, onAction: onAction)
        } else if let tv = bodyTextView {
            if !tv.isFirstResponder {
                tv.becomeFirstResponder()
            }
            tv.insertText(str)
            let act: KeyAction = str == "\n" ? .carriageReturn : (str == " " ? .space : .strike)
            triggerFeedback(act, onAction: onAction)
            updateCaretMetrics(from: tv)
        }
    }

    func backspace(onAction: (KeyAction) -> Void) {
        if activeField == .title, let tf = titleField {
            guard !(tf.text ?? "").isEmpty else { return }
            tf.deleteBackward()
            onAction(.backspace)
        } else if let tv = bodyTextView {
            guard !tv.text.isEmpty else { return }
            tv.deleteBackward()
            onAction(.backspace)
            updateCaretMetrics(from: tv)
        }
    }

    func sentenceStartState() -> Bool {
        let rawText: String
        if activeField == .title {
            rawText = titleField?.text ?? ""
        } else {
            rawText = bodyTextView?.text ?? ""
        }
        let trimmed = rawText.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return true }
        if rawText.hasSuffix("\n") { return true }
        if let lastNonSpace = trimmed.last, ".!?".contains(lastNonSpace), rawText.last?.isWhitespace == true {
            return true
        }
        return false
    }

    func updateCaretMetrics(from tv: UITextView) {
        guard tv.bounds.width > 10, let selected = tv.selectedTextRange else { return }
        let rect = tv.caretRect(for: selected.end)
        if rect.origin.x.isFinite {
            let clamped = min(max(rect.origin.x / max(1, tv.bounds.width), 0.06), 0.94)
            caretNormalizedX = clamped
        }
    }

    private func triggerFeedback(_ action: KeyAction, onAction: (KeyAction) -> Void) {
        onAction(action)
        guard !UIAccessibility.isReduceMotionEnabled else { return }

        let kickAmount: CGFloat = action == .carriageReturn ? -20 : 3
        withAnimation(.easeOut(duration: action == .carriageReturn ? 0.24 : 0.10)) {
            carriageKick = kickAmount
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            withAnimation(.easeOut(duration: 0.14)) {
                self?.carriageKick = 0
            }
        }

        if action == .carriageReturn {
            lineFeedBump = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { [weak self] in
                self?.lineFeedBump = false
            }
        } else if action == .strike && activeField == .body {
            strikeFlash = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
                self?.strikeFlash = false
            }
        }
    }
}

final class RuledPaperTextView: UITextView {
    var drawRuledLines: Bool = true {
        didSet { setNeedsDisplay() }
    }
    var lineStep: CGFloat = 29

    override func draw(_ rect: CGRect) {
        super.draw(rect)
        guard drawRuledLines else { return }
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.saveGState()
        ctx.setStrokeColor(UIColor(red: 0.43, green: 0.44, blue: 0.39, alpha: 0.22).cgColor)
        ctx.setLineWidth(1.0)

        let startY: CGFloat = textContainerInset.top + 24
        let maxY = max(bounds.height + contentOffset.y, contentSize.height + bounds.height)
        var y = startY
        while y < maxY {
            ctx.move(to: CGPoint(x: 0, y: y))
            ctx.addLine(to: CGPoint(x: bounds.width, y: y))
            y += lineStep
        }
        ctx.strokePath()
        ctx.restoreGState()
    }
}

struct TypewriterTitleFieldRepresentable: UIViewRepresentable {
    @Binding var text: String
    let inkColor: UIColor
    let lampOn: Bool
    let useSystemKeyboard: Bool
    let bridge: TypewriterEditorBridge
    let onEdit: (KeyAction?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> UITextField {
        let tf = UITextField()
        tf.font = DeskStyle.serifUIFont(size: 28)
        tf.borderStyle = .none
        tf.backgroundColor = .clear
        tf.returnKeyType = .next
        tf.autocorrectionType = .no
        tf.spellCheckingType = .no
        tf.delegate = context.coordinator
        tf.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        tf.accessibilityLabel = "Note title"
        bridge.titleField = tf
        return tf
    }

    func updateUIView(_ tf: UITextField, context: Context) {
        if tf.text != text {
            tf.text = text
        }
        tf.textColor = inkColor
        tf.tintColor = lampOn ? UIColor(hex: 0x8C351D) : inkColor
        let placeholderColor = lampOn ? UIColor(hex: 0xE4DCCB, alpha: 0.85) : UIColor(hex: 0x726351)
        tf.attributedPlaceholder = NSAttributedString(
            string: "Untitled note",
            attributes: [.foregroundColor: placeholderColor, .font: DeskStyle.serifUIFont(size: 28)]
        )
        let desiredInputView: UIView? = useSystemKeyboard ? nil : UIView(frame: .zero)
        if (tf.inputView == nil) != useSystemKeyboard {
            tf.inputView = desiredInputView
            tf.inputAssistantItem.leadingBarButtonGroups = []
            tf.inputAssistantItem.trailingBarButtonGroups = []
            if tf.isFirstResponder { tf.reloadInputViews() }
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: TypewriterTitleFieldRepresentable

        init(_ parent: TypewriterTitleFieldRepresentable) {
            self.parent = parent
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            parent.bridge.activeField = .title
        }

        @objc func changed(_ textField: UITextField) {
            let newValue = String((textField.text ?? "").prefix(120))
            if textField.text != newValue { textField.text = newValue }
            let previousCount = parent.text.count
            parent.text = newValue
            if parent.useSystemKeyboard {
                let act: KeyAction = newValue.count < previousCount ? .backspace : (newValue.hasSuffix(" ") ? .space : .strike)
                parent.onEdit(act)
            } else {
                parent.onEdit(nil)
            }
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            parent.bridge.activeField = .body
            parent.bridge.bodyTextView?.becomeFirstResponder()
            parent.onEdit(.carriageReturn)
            return false
        }
    }
}

struct TypewriterBodyEditorRepresentable: UIViewRepresentable {
    @Binding var text: String
    let inkColor: UIColor
    let lampOn: Bool
    let useSystemKeyboard: Bool
    let bridge: TypewriterEditorBridge
    let onEdit: (KeyAction?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> RuledPaperTextView {
        let tv = RuledPaperTextView()
        tv.backgroundColor = .clear
        tv.textContainerInset = UIEdgeInsets(top: 10, left: 0, bottom: 18, right: 0)
        tv.textContainer.lineFragmentPadding = 0
        tv.autocorrectionType = .no
        tv.spellCheckingType = .no
        tv.smartQuotesType = .no
        tv.smartDashesType = .no
        tv.alwaysBounceVertical = true
        tv.showsVerticalScrollIndicator = true
        tv.delegate = context.coordinator
        tv.accessibilityLabel = "Note text"
        bridge.bodyTextView = tv
        return tv
    }

    func updateUIView(_ tv: RuledPaperTextView, context: Context) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = 29
        paragraph.maximumLineHeight = 29
        let font = DeskStyle.typewriterUIFont(size: 19.5)
        tv.typingAttributes = [
            .font: font,
            .foregroundColor: inkColor,
            .paragraphStyle: paragraph
        ]
        tv.font = font
        tv.textColor = inkColor
        tv.tintColor = lampOn ? UIColor(hex: 0x8C351D) : inkColor
        tv.drawRuledLines = !lampOn

        if tv.text != text {
            let selected = tv.selectedRange
            tv.text = text
            if selected.location <= tv.text.utf16.count {
                tv.selectedRange = selected
            }
        }

        let desiredInputView: UIView? = useSystemKeyboard ? nil : UIView(frame: .zero)
        if (tv.inputView == nil) != useSystemKeyboard {
            tv.inputView = desiredInputView
            tv.inputAssistantItem.leadingBarButtonGroups = []
            tv.inputAssistantItem.trailingBarButtonGroups = []
            if tv.isFirstResponder { tv.reloadInputViews() }
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: TypewriterBodyEditorRepresentable

        init(_ parent: TypewriterBodyEditorRepresentable) {
            self.parent = parent
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.bridge.activeField = .body
            parent.bridge.updateCaretMetrics(from: textView)
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            parent.bridge.updateCaretMetrics(from: textView)
        }

        func textViewDidChange(_ textView: UITextView) {
            let oldText = parent.text
            let newText = textView.text ?? ""
            parent.text = newText
            parent.bridge.updateCaretMetrics(from: textView)

            if parent.useSystemKeyboard {
                if newText.count < oldText.count {
                    parent.onEdit(.backspace)
                } else if newText.hasSuffix("\n") {
                    parent.onEdit(.carriageReturn)
                } else if newText.hasSuffix(" ") {
                    parent.onEdit(.space)
                } else {
                    parent.onEdit(.strike)
                }
            } else {
                parent.onEdit(nil)
            }
        }
    }
}

struct PaperSheetView: View {
    @ObservedObject var store: NoteStore
    @ObservedObject var bridge: TypewriterEditorBridge
    let useSystemKeyboard: Bool
    let onUserKeyAction: (KeyAction?) -> Void

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        return df
    }()

    var body: some View {
        let paperChoice = DeskStyle.paper(at: store.currentDraft.paper)
        let inkChoice = DeskStyle.ink(at: store.currentDraft.ink)
        let lamp = store.lamp

        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                // Base paper texture
                PaperTiledBackground(assetName: paperChoice.textureAsset, fallbackColor: paperChoice.color)

                // Night Desk Lamp Overlay (soft-edged warm pool coming from the brass carriage)
                if lamp.on {
                    LampGlowOverlay(lamp: lamp, caretX: bridge.caretNormalizedX, size: geo.size)
                        .allowsHitTesting(false)
                }

                VStack(alignment: .leading, spacing: 0) {
                    // Metadata Row
                    HStack(spacing: 8) {
                        Text(Self.dateFormatter.string(from: store.currentDraft.created).uppercased())
                            .kerning(1.4)
                        Spacer()
                        if lamp.on {
                            Text(wordCountLabel)
                                .padding(.trailing, 6)
                        }
                        Text(statusLabel)
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(lamp.on ? Color(hex: 0xE4DCCB) : DeskStyle.lightInk)
                    .frame(height: 18)

                    // Note Title
                    TypewriterTitleFieldRepresentable(
                        text: $store.currentDraft.title,
                        inkColor: inkChoice.uiColor,
                        lampOn: lamp.on,
                        useSystemKeyboard: useSystemKeyboard,
                        bridge: bridge,
                        onEdit: onUserKeyAction
                    )
                    .frame(height: 48)
                    .padding(.top, 2)

                    Rectangle()
                        .fill(lamp.on ? Color(hex: 0xE5D9BE, alpha: 0.22) : Color(hex: 0x696051, alpha: 0.38))
                        .frame(height: 1)

                    // Ruled Body Editor
                    ZStack(alignment: .topLeading) {
                        if store.currentDraft.body.isEmpty {
                            Text("Start typing…")
                                .font(DeskStyle.typewriterFont(size: 19.5))
                                .foregroundColor(lamp.on ? Color(hex: 0x3F352A) : Color(hex: 0x726351))
                                .padding(.top, 11)
                                .allowsHitTesting(false)
                        }

                        TypewriterBodyEditorRepresentable(
                            text: $store.currentDraft.body,
                            inkColor: inkChoice.uiColor,
                            lampOn: lamp.on,
                            useSystemKeyboard: useSystemKeyboard,
                            bridge: bridge,
                            onEdit: onUserKeyAction
                        )
                        .offset(y: bridge.lineFeedBump ? 3 : 0)
                        .animation(.easeOut(duration: 0.15), value: bridge.lineFeedBump)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if !lamp.on {
                        Text(wordCountLabel)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(DeskStyle.lightInk)
                            .padding(.top, 6)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 17)
                .padding(.bottom, 11)
            }
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .shadow(color: Color.black.opacity(0.45), radius: 5, x: 0, y: 3)
        }
    }

    private var wordCountLabel: String {
        let count = store.currentDraft.wordCount
        return count == 1 ? "1 word" : "\(count.formatted()) words"
    }

    private var statusLabel: String {
        if store.isDirty { return "Saving…" }
        return store.isCurrentSavedInStore ? "Saved on device" : "Draft"
    }
}

struct PaperTiledBackground: View {
    let assetName: String
    let fallbackColor: Color

    var body: some View {
        GeometryReader { geo in
            if let uiImage = UIImage(named: assetName) {
                Canvas { context, size in
                    context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(fallbackColor))
                    let resolved = context.resolve(Image(uiImage: uiImage))
                    let tile: CGFloat = 256
                    var y: CGFloat = 0
                    while y < size.height {
                        var x: CGFloat = 0
                        while x < size.width {
                            context.draw(resolved, in: CGRect(x: x, y: y, width: tile, height: tile))
                            x += tile
                        }
                        y += tile
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            } else {
                fallbackColor
            }
        }
    }
}

private struct LampGlowOverlay: View {
    let lamp: LampConfig
    let caretX: CGFloat
    let size: CGSize

    var body: some View {
        let warmHue = (52.0 - 0.24 * lamp.warmth) / 360.0
        let sat = (18.0 + 0.32 * lamp.warmth) / 100.0
        let bright = min(1.0, (70.0 + 0.28 * lamp.intensity) / 100.0)
        let warmBeamColor = Color(hue: warmHue, saturation: sat, brightness: bright)
        let radius = max(140, CGFloat(130 + 2.3 * lamp.reach + 1.2 * lamp.spread))
        let center = CGPoint(x: size.width * caretX, y: size.height * 0.90)

        ZStack {
            // Dimmed ambient paper outside the lamp cone
            LinearGradient(
                colors: [
                    Color(hex: 0x35342F, alpha: 0.78),
                    Color(hex: 0x4A473E, alpha: 0.62),
                    Color(hex: 0x6A6356, alpha: 0.32)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Warm directional lamp pool anchored at the carriage X position
            RadialGradient(
                gradient: Gradient(stops: [
                    .init(color: warmBeamColor.opacity(0.62), location: 0.0),
                    .init(color: warmBeamColor.opacity(0.32), location: 0.45),
                    .init(color: Color.clear, location: 1.0)
                ]),
                center: UnitPoint(x: center.x / max(1, size.width), y: center.y / max(1, size.height)),
                startRadius: 8,
                endRadius: radius
            )
            .blendMode(.screen)
        }
    }
}
