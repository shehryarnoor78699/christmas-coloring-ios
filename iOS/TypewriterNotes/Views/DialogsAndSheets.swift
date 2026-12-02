import SwiftUI

enum DeskModal: Identifiable, Equatable {
    case paper
    case ink
    case lamp
    case options
    case exportNote
    case pro
    case deleteConfirm(NoteItem)
    case privacy
    case setupWelcome

    var id: String {
        switch self {
        case .paper: return "paper"
        case .ink: return "ink"
        case .lamp: return "lamp"
        case .options: return "options"
        case .exportNote: return "export"
        case .pro: return "pro"
        case .deleteConfirm(let n): return "delete-\(n.id.uuidString)"
        case .privacy: return "privacy"
        case .setupWelcome: return "setupWelcome"
        }
    }
}

struct DeskDialogCard<Content: View>: View {
    let title: String
    let onDismiss: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(DeskStyle.serifFont(size: 24))
                    .foregroundColor(DeskStyle.cream)
                Spacer()
                Button(action: onDismiss) {
                    Text("×")
                        .font(.system(size: 24, weight: .regular))
                        .foregroundColor(DeskStyle.cream)
                        .frame(width: 38, height: 38)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(DeskStyle.optionActive)
                        )
                }
                .accessibilityLabel("Close dialog")
            }

            content()
        }
        .padding(17)
        .frame(maxWidth: 348)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(DeskStyle.dialogBg)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(DeskStyle.line, lineWidth: 1)
                )
        )
        .shadow(color: Color.black.opacity(0.68), radius: 28, x: 0, y: 14)
        .padding(.horizontal, 20)
    }
}

struct DeskOptionButton: View {
    let label: String
    var isSelected: Bool = false
    var isPrimary: Bool = false
    var isDanger: Bool = false
    var disabled: Bool = false
    var leadingSwatchColor: Color? = nil
    var roundSwatch: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                if let swatch = leadingSwatchColor {
                    if roundSwatch {
                        Circle()
                            .fill(swatch)
                            .overlay(Circle().strokeBorder(Color(hex: 0xBAA78F), lineWidth: 1))
                            .frame(width: 14, height: 14)
                    } else {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(swatch)
                            .frame(width: 14, height: 14)
                    }
                }
                Text(label)
                    .font(.system(size: 15, weight: isPrimary ? .semibold : .regular))
                    .foregroundColor(foregroundColor)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: isPrimary ? 0 : 1)
                    )
            )
            .opacity(disabled ? 0.45 : 1.0)
        }
        .disabled(disabled)
        .buttonStyle(.plain)
    }

    private var foregroundColor: Color {
        if isPrimary { return Color(hex: 0x281D11) }
        if isDanger { return DeskStyle.danger }
        return DeskStyle.cream
    }

    private var backgroundColor: Color {
        if isPrimary { return DeskStyle.gold }
        if isSelected { return DeskStyle.optionActive }
        return DeskStyle.optionBg
    }

    private var borderColor: Color {
        isSelected ? Color(hex: 0x698075) : DeskStyle.line
    }
}

struct ExportAndPrintDialogView: View {
    let note: NoteItem
    @ObservedObject var proStore: ProStore
    @Binding var selectedSize: ExportPageSize
    let onUnlockPro: () -> Void
    let onExportPNG: () -> Void
    let onExportPDF: (ExportPageSize) -> Void
    let onPrint: (ExportPageSize) -> Void
    let onClose: () -> Void

    var body: some View {
        let paper = DeskStyle.paper(at: note.paper)
        let ink = DeskStyle.ink(at: note.ink)
        let freeTrialAvailable = proStore.hasFreeBasicExportRemaining

        DeskDialogCard(title: "Export note", onDismiss: onClose) {
            // Live miniature paper preview
            VStack(alignment: .leading, spacing: 6) {
                if !note.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(note.title)
                        .font(DeskStyle.serifFont(size: 20))
                        .foregroundColor(ink.color)
                        .lineLimit(1)
                }
                Text(note.body.isEmpty ? " " : note.body)
                    .font(DeskStyle.typewriterFont(size: 13.5))
                    .foregroundColor(ink.color)
                    .lineLimit(4)
            }
            .padding(15)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
            .background(
                PaperTiledBackground(assetName: paper.textureAsset, fallbackColor: paper.color)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            )

            // Free export quota indicator for non-Pro users
            if !proStore.isPro {
                Text(freeTrialAvailable
                     ? "1 free Basic export included · Pro unlocks unlimited exports & print sizes"
                     : "Free Basic export used · Unlock Typewriter Pro to continue exporting")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(freeTrialAvailable ? DeskStyle.muted : DeskStyle.gold)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Page Size Selector: Basic (1x Free), A4 · Pro, A5 · Pro, US Letter · Pro
            VStack(alignment: .leading, spacing: 8) {
                Text("PDF page size")
                    .font(.system(size: 13))
                    .foregroundColor(DeskStyle.muted)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 6)], spacing: 6) {
                    ForEach(ExportPageSize.allCases) { size in
                        let locked = !proStore.canExport(size: size)
                        let active = selectedSize == size && !locked
                        let label: String = {
                            if proStore.isPro { return size.rawValue }
                            if size == .basic {
                                return freeTrialAvailable ? "Basic · 1 Free" : "Basic · Pro"
                            }
                            return "\(size.rawValue) · Pro"
                        }()

                        Button {
                            if locked {
                                onUnlockPro()
                            } else {
                                selectedSize = size
                            }
                        } label: {
                            Text(label)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundColor(active ? DeskStyle.gold : DeskStyle.cream)
                                .padding(.horizontal, 8)
                                .frame(maxWidth: .infinity, minHeight: 36)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(DeskStyle.panel)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(active ? DeskStyle.gold : DeskStyle.line, lineWidth: 1)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(9)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(DeskStyle.line, lineWidth: 1)
            )

            VStack(spacing: 6) {
                DeskOptionButton(
                    label: (!proStore.isPro && !freeTrialAvailable) ? "Print note · Pro" : "Print note"
                ) {
                    if proStore.canExport(size: selectedSize) {
                        onPrint(selectedSize)
                    } else {
                        onUnlockPro()
                    }
                }

                DeskOptionButton(
                    label: (!proStore.isPro && !freeTrialAvailable) ? "Export PNG · Pro" : "Export PNG"
                ) {
                    if proStore.hasFreeBasicExportRemaining {
                        onExportPNG()
                    } else {
                        onUnlockPro()
                    }
                }

                DeskOptionButton(
                    label: (!proStore.isPro && !freeTrialAvailable)
                        ? "Unlock Pro to Export · \(proStore.formattedPrice)"
                        : "Export PDF (\(selectedSize.rawValue))",
                    isPrimary: true
                ) {
                    if proStore.canExport(size: selectedSize) {
                        onExportPDF(selectedSize)
                    } else {
                        onUnlockPro()
                    }
                }
            }
        }
    }
}

struct TypewriterProDialogView: View {
    @ObservedObject var proStore: ProStore
    let onClose: () -> Void

    var body: some View {
        DeskDialogCard(title: "Typewriter Pro", onDismiss: onClose) {
            Text("One-time unlock for unlimited PDF, PNG & print exports, A4, A5 and US Letter print layouts, Laid and Speckled paper textures, and an ad-free library.")
                .font(.system(size: 14))
                .foregroundColor(DeskStyle.muted)
                .fixedSize(horizontal: false, vertical: true)

            if let msg = proStore.statusMessage {
                Text(msg)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(DeskStyle.gold)
                    .fixedSize(horizontal: false, vertical: true)
            } else if proStore.isPro {
                Text("Typewriter Pro is unlocked on this device.")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(DeskStyle.gold)
            } else {
                Text("One-time purchase through the App Store. No subscription.")
                    .font(.system(size: 13))
                    .foregroundColor(DeskStyle.muted)
            }

            VStack(spacing: 6) {
                if !proStore.isPro {
                    DeskOptionButton(
                        label: proStore.isLoading ? "Connecting…" : "Unlock · \(proStore.formattedPrice)",
                        isPrimary: true,
                        disabled: proStore.isLoading
                    ) {
                        Task { await proStore.purchase() }
                    }
                }

                DeskOptionButton(
                    label: "Restore purchases",
                    disabled: proStore.isLoading
                ) {
                    Task { await proStore.restorePurchases() }
                }

                DeskOptionButton(label: "Close", action: onClose)
            }
        }
    }
}

struct LampSettingsDialogView: View {
    @Binding var lamp: LampConfig
    let onClose: () -> Void

    var body: some View {
        DeskDialogCard(title: "Desk lamp", onDismiss: onClose) {
            VStack(spacing: 10) {
                LampSliderRow(label: "Warmth", value: $lamp.warmth)
                LampSliderRow(label: "Spread", value: $lamp.spread)
                LampSliderRow(label: "Reach", value: $lamp.reach)
                LampSliderRow(label: "Brightness", value: $lamp.intensity)
            }

            DeskOptionButton(label: "Done", isPrimary: true, action: onClose)
        }
    }
}

private struct LampSliderRow: View {
    let label: String
    @Binding var value: Double

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(label)
                    .font(.system(size: 14))
                    .foregroundColor(DeskStyle.cream)
                Spacer()
                Text("\(Int(value))%")
                    .font(.system(size: 12))
                    .foregroundColor(DeskStyle.muted)
            }
            Slider(value: $value, in: 0...100, step: 1)
                .tint(DeskStyle.gold)
        }
    }
}

struct OfflinePrivacyPolicySheet: View {
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Typewriter Notes")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color(hex: 0x162C36))
                    Text("Privacy policy")
                        .font(DeskStyle.serifFont(size: 32))
                        .foregroundColor(Color(hex: 0x162C36))
                    Text("Updated December 2, 2026 · Shehryar Noor")
                        .font(.system(size: 13))
                        .foregroundColor(Color(hex: 0x555B58))

                    Divider()

                    Group {
                        Text("Where your writing goes")
                            .font(DeskStyle.serifFont(size: 21))
                        Text("Typewriter Notes saves your titles, note text, dates and paper choices locally on your iPhone or iPad. Writing, searching and saving work offline without creating an account. Notes are stored in private app storage excluded from automatic cloud backup.")

                        Text("Exporting, printing and deleting notes")
                            .font(DeskStyle.serifFont(size: 21))
                        Text("When you export or print a note, you choose the destination via the iOS Share Sheet or AirPrint. Free users receive one Basic export; unlimited exports and print sizes unlock with Typewriter Pro. To erase a note permanently, open My notes and choose Delete.")

                        Text("Advertising and App Store purchases")
                            .font(DeskStyle.serifFont(size: 21))
                        Text("The free iOS edition may display one Google AdMob banner at the bottom of My notes when online. Note text and titles are never included in ad requests. On iOS, the app respects your App Tracking Transparency choice and regional consent preferences. Purchasing Typewriter Pro through Apple StoreKit permanently removes the banner and unlocks unlimited exports, A4/A5/US Letter layouts, and Pro papers. Apple processes payments directly.")

                        Text("Privacy questions")
                            .font(DeskStyle.serifFont(size: 21))
                        Text("Contact Shehryar Noor at contact@shehryarnoor.com with any questions about this policy.")
                    }
                    .font(.system(size: 15))
                    .foregroundColor(Color(hex: 0x242B2B))
                }
                .padding(24)
            }
            .background(Color(hex: 0xF7F1E3))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onClose)
                }
            }
        }
    }
}
