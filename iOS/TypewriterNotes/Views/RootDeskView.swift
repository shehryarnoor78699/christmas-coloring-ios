import SwiftUI

struct RootDeskView: View {
    @StateObject private var store = NoteStore()
    @StateObject private var proStore = ProStore()
    @StateObject private var bridge = TypewriterEditorBridge()
    @ObservedObject private var consent = AdConsentCoordinator.shared

    @State private var showingLibrary = false
    @State private var useSystemKeyboard = false
    @State private var searchQuery = ""
    @State private var activeModal: DeskModal?
    @State private var selectedExportSize: ExportPageSize = .basic
    @State private var toastMessage: String?
    @State private var setupStep: Int = 0

    var body: some View {
        ZStack {
            // Desk felt background matching #19221F + texture_desk.png
            PaperTiledBackground(assetName: "texture_desk", fallbackColor: DeskStyle.desk)
                .ignoresSafeArea()

            if showingLibrary {
                libraryScreen
                    .transition(.opacity)
            } else {
                editorScreen
                    .transition(.opacity)
            }

            // Centered Modal Overlay matching UI-Preview dark forest dialogs
            if let modal = activeModal, modal != .privacy {
                Color.black.opacity(modal == .lamp ? 0.22 : 0.68)
                    .ignoresSafeArea()
                    .onTapGesture { activeModal = nil }

                modalContent(for: modal)
                    .frame(maxHeight: .infinity, alignment: modal == .lamp ? .bottom : .center)
                    .padding(.bottom, modal == .lamp ? 14 : 0)
                    .zIndex(20)
            }

            // Subtle Export / Status Toast
            if let toastMessage {
                VStack {
                    Spacer()
                    Text(toastMessage)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(hex: 0x281D11))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(DeskStyle.gold))
                        .padding(.bottom, 28)
                }
                .zIndex(30)
            }
        }
        .sheet(isPresented: Binding(
            get: { activeModal == .privacy },
            set: { if !$0 { activeModal = nil } }
        )) {
            OfflinePrivacyPolicySheet { activeModal = nil }
        }
        .onAppear {
            if !store.setupComplete && store.notes.isEmpty && store.currentDraft.isBlank {
                activeModal = .setupWelcome
            }
        }
    }

    // MARK: - Writing Desk Screen
    private var editorScreen: some View {
        GeometryReader { geo in
            let isLandscapeWide = geo.size.width > geo.size.height && geo.size.width >= 560

            VStack(spacing: 0) {
                // Header Bar
                HStack {
                    HeaderIconButton(kind: .notes, label: "My notes") {
                        store.saveDraftImmediately()
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        withAnimation(.easeOut(duration: 0.16)) {
                            showingLibrary = true
                        }
                    }
                    Spacer()
                    Text("Typewriter")
                        .font(DeskStyle.serifFont(size: 30))
                        .foregroundColor(DeskStyle.cream)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    HeaderIconButton(kind: .options, label: "Note options") {
                        activeModal = .options
                    }
                }
                .padding(.horizontal, 16)
                .frame(height: 60)

                if setupStep > 0 {
                    setupTipBanner
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }

                if isLandscapeWide {
                    HStack(alignment: .bottom, spacing: 14) {
                        writingPaperAndRail
                        VStack(spacing: 0) {
                            Spacer(minLength: 0)
                            writingControlBar
                            if !useSystemKeyboard {
                                typewriterDeckView
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                } else {
                    VStack(spacing: 0) {
                        writingPaperAndRail
                            .padding(.horizontal, 16)

                        writingControlBar
                            .padding(.horizontal, 16)

                        if !useSystemKeyboard {
                            typewriterDeckView
                                .padding(.horizontal, 16)
                                .padding(.bottom, 8)
                        }
                    }
                }
            }
        }
    }

    private var writingPaperAndRail: some View {
        VStack(spacing: 2) {
            PaperSheetView(
                store: store,
                bridge: bridge,
                useSystemKeyboard: useSystemKeyboard
            ) { optionalKeyAction in
                store.scheduleSave()
                if let action = optionalKeyAction {
                    KeySoundEngine.shared.play(action, soundEnabled: store.soundEnabled)
                }
            }

            BrassRailView(
                caretNormalizedX: bridge.caretNormalizedX,
                kickOffset: bridge.carriageKick,
                lampOn: store.lamp.on
            ) {
                store.lamp.on.toggle()
            }
        }
    }

    private var writingControlBar: some View {
        let paperChoice = DeskStyle.paper(at: store.currentDraft.paper)
        let inkChoice = DeskStyle.ink(at: store.currentDraft.ink)

        return HStack(spacing: 7) {
            // Paper Chip
            Button {
                activeModal = .paper
            } label: {
                HStack(spacing: 7) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(paperChoice.color)
                        .frame(width: 13, height: 13)
                    Text(paperChoice.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(DeskStyle.cream)
                }
                .padding(.horizontal, 10)
                .frame(height: 37)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(DeskStyle.panel)
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(DeskStyle.line, lineWidth: 1))
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Paper: \(paperChoice.name)")

            // Ink Chip
            Button {
                activeModal = .ink
            } label: {
                HStack(spacing: 7) {
                    Circle()
                        .fill(inkChoice.color)
                        .overlay(Circle().strokeBorder(Color(hex: 0xBAA78F), lineWidth: 1))
                        .frame(width: 13, height: 13)
                    Text(inkChoice.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(DeskStyle.cream)
                }
                .padding(.horizontal, 10)
                .frame(height: 37)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(DeskStyle.panel)
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(DeskStyle.line, lineWidth: 1))
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ink: \(inkChoice.name)")

            Spacer(minLength: 0)

            // Desk Lamp Toggle
            PlainControlIconButton(
                kind: .lamp,
                isActive: store.lamp.on,
                label: store.lamp.on ? "Turn off desk lamp" : "Turn on desk lamp"
            ) {
                store.lamp.on.toggle()
            }

            // System vs Typewriter Keyboard Toggle
            PlainControlIconButton(
                kind: .keyboard,
                isActive: useSystemKeyboard,
                label: useSystemKeyboard ? "Use typewriter keyboard" : "Use iPhone keyboard"
            ) {
                useSystemKeyboard.toggle()
                if useSystemKeyboard {
                    bridge.focusBodyAtEnd()
                } else {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }

            // Sound Mute Toggle
            PlainControlIconButton(
                kind: store.soundEnabled ? .sound : .mute,
                isActive: false,
                label: store.soundEnabled ? "Mute key sounds" : "Unmute key sounds"
            ) {
                store.soundEnabled.toggle()
                if store.soundEnabled {
                    KeySoundEngine.shared.play(.strike, soundEnabled: true)
                }
            }
        }
        .frame(height: 49)
    }

    private var typewriterDeckView: some View {
        TypewriterKeyboardView(
            lampOn: store.lamp.on,
            sentenceStart: bridge.sentenceStartState(),
            onType: { ch in
                bridge.typeText(ch) { act in
                    KeySoundEngine.shared.play(act, soundEnabled: store.soundEnabled)
                }
                store.scheduleSave()
            },
            onBackspace: {
                bridge.backspace { act in
                    KeySoundEngine.shared.play(act, soundEnabled: store.soundEnabled)
                }
                store.scheduleSave()
            }
        )
    }

    private var setupTipBanner: some View {
        let stepInfo: (String, String, String) = {
            switch setupStep {
            case 1: return ("Type your first line", "Try the mechanical keys or tap the keyboard icon.", "Next")
            case 2: return ("Try the desk lamp", "Tap the lamp icon or the brass carriage on the rail.", "Tune light")
            default: return ("Adjust the light", "Tune warmth and brightness anytime in Note options.", "Finish")
            }
        }()

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(stepInfo.0)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(DeskStyle.cream)
                Text(stepInfo.1)
                    .font(.system(size: 12))
                    .foregroundColor(DeskStyle.muted)
            }
            Spacer(minLength: 4)
            VStack(spacing: 4) {
                Button(stepInfo.2) {
                    if setupStep == 1 {
                        setupStep = 2
                    } else if setupStep == 2 {
                        if !store.lamp.on { store.lamp.on = true }
                        setupStep = 3
                        activeModal = .lamp
                    } else {
                        setupStep = 0
                        store.setupComplete = true
                    }
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color(hex: 0x281D11))
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(DeskStyle.gold))

                Button("Skip") {
                    setupStep = 0
                    store.setupComplete = true
                }
                .font(.system(size: 11))
                .foregroundColor(DeskStyle.muted)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(hex: 0x29362E))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(DeskStyle.line, lineWidth: 1))
        )
    }

    // MARK: - My Notes Library Screen
    private var libraryScreen: some View {
        let visibleNotes = store.filteredNotes(query: searchQuery)

        return VStack(spacing: 0) {
            // Library Header
            HStack {
                HeaderIconButton(kind: .back, label: "Back to editor") {
                    withAnimation(.easeOut(duration: 0.16)) {
                        showingLibrary = false
                    }
                }
                Spacer()
                Text("My notes")
                    .font(DeskStyle.serifFont(size: 30))
                    .foregroundColor(DeskStyle.cream)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                HeaderIconButton(kind: .plus, label: "New note", goldAccent: true) {
                    store.createNewNote(isPro: proStore.isPro)
                    withAnimation(.easeOut(duration: 0.16)) {
                        showingLibrary = false
                    }
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 60)

            // Search Box
            HStack(spacing: 10) {
                DeskIconView(kind: .search, size: 20, color: DeskStyle.muted)
                TextField("", text: $searchQuery, prompt: Text("Search notes").foregroundColor(DeskStyle.muted))
                    .foregroundColor(DeskStyle.cream)
                    .font(.system(size: 15))
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 13)
            .frame(height: 49)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(DeskStyle.panel)
                    .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(DeskStyle.line, lineWidth: 1))
            )
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 12)

            // Notes List
            ScrollView {
                if visibleNotes.isEmpty {
                    VStack(spacing: 14) {
                        DeskIconView(kind: searchQuery.isEmpty ? .notes : .search, size: 42, color: DeskStyle.gold)
                        Text(searchQuery.isEmpty ? "No notes yet" : "No matching notes")
                            .font(DeskStyle.serifFont(size: 25))
                            .foregroundColor(DeskStyle.cream)
                        if searchQuery.isEmpty {
                            Button("Write a note") {
                                store.createNewNote(isPro: proStore.isPro)
                                showingLibrary = false
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(DeskStyle.gold)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(DeskStyle.panel)
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(DeskStyle.line, lineWidth: 1))
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 52)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(visibleNotes) { note in
                            LibraryNoteCard(
                                note: note,
                                onOpen: {
                                    store.openNote(note)
                                    showingLibrary = false
                                },
                                onDelete: {
                                    activeModal = .deleteConfirm(note)
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
                }
            }

            // Library Footer + Single Non-Intrusive AdMob Banner for Free Users
            VStack(spacing: 6) {
                HStack(spacing: 16) {
                    Button {
                        activeModal = .privacy
                    } label: {
                        Text("Privacy policy")
                            .font(.system(size: 14))
                            .underline()
                            .foregroundColor(Color(hex: 0xE5D9BE))
                    }

                    Button {
                        activeModal = .pro
                    } label: {
                        Text(proStore.isPro ? "Manage Pro" : "Explore Pro")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(DeskStyle.gold)
                            .padding(.horizontal, 12)
                            .frame(height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(DeskStyle.panel)
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(DeskStyle.line, lineWidth: 1))
                            )
                    }

                    if consent.isPrivacyOptionsRequired {
                        Button("Ad privacy") {
                            consent.presentPrivacyChoices()
                        }
                        .font(.system(size: 13))
                        .foregroundColor(DeskStyle.muted)
                    }
                }

                LibraryAdBannerSlot(isPro: proStore.isPro)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    // MARK: - Modal Dispatcher
    @ViewBuilder
    private func modalContent(for modal: DeskModal) -> some View {
        switch modal {
        case .setupWelcome:
            DeskDialogCard(title: "Set up your desk", onDismiss: {
                store.setupComplete = true
                activeModal = nil
            }) {
                Text("Pick a paper for your first note.")
                    .font(.system(size: 14))
                    .foregroundColor(DeskStyle.muted)

                paperChoiceList(closeOnPick: false)

                DeskOptionButton(label: "Try typing", isPrimary: true) {
                    activeModal = nil
                    setupStep = 1
                }
                DeskOptionButton(label: "Skip setup") {
                    store.setupComplete = true
                    activeModal = nil
                }
            }

        case .paper:
            DeskDialogCard(title: "Paper", onDismiss: { activeModal = nil }) {
                paperChoiceList(closeOnPick: true)
            }

        case .ink:
            DeskDialogCard(title: "Ink", onDismiss: { activeModal = nil }) {
                VStack(spacing: 6) {
                    ForEach(DeskStyle.inks) { ink in
                        DeskOptionButton(
                            label: ink.name,
                            isSelected: store.currentDraft.ink == ink.id,
                            leadingSwatchColor: ink.color,
                            roundSwatch: true
                        ) {
                            store.setInk(ink.id)
                            activeModal = nil
                        }
                    }
                }
            }

        case .lamp:
            LampSettingsDialogView(lamp: $store.lamp) {
                activeModal = nil
            }

        case .options:
            DeskDialogCard(title: "Note options", onDismiss: { activeModal = nil }) {
                VStack(spacing: 6) {
                    DeskOptionButton(label: "New note") {
                        store.createNewNote(isPro: proStore.isPro)
                        activeModal = nil
                    }
                    DeskOptionButton(label: "Lamp settings") {
                        if !store.lamp.on { store.lamp.on = true }
                        activeModal = .lamp
                    }
                    DeskOptionButton(label: "Export & Print", disabled: store.currentDraft.isBlank) {
                        activeModal = .exportNote
                    }
                    DeskOptionButton(label: "Typewriter Pro") {
                        activeModal = .pro
                    }
                    DeskOptionButton(
                        label: "Delete note",
                        isDanger: true,
                        disabled: store.currentDraft.isBlank && !store.isCurrentSavedInStore
                    ) {
                        activeModal = .deleteConfirm(store.currentDraft)
                    }
                }
            }

        case .exportNote:
            ExportAndPrintDialogView(
                note: store.currentDraft,
                proStore: proStore,
                selectedSize: $selectedExportSize,
                onUnlockPro: { activeModal = .pro },
                onExportPNG: {
                    activeModal = nil
                    performExportPNG()
                },
                onExportPDF: { size in
                    activeModal = nil
                    performExportPDF(size: size)
                },
                onPrint: { size in
                    activeModal = nil
                    performPrint(size: size)
                },
                onClose: { activeModal = nil }
            )

        case .pro:
            TypewriterProDialogView(proStore: proStore) {
                activeModal = nil
            }

        case .deleteConfirm(let targetNote):
            DeskDialogCard(title: "Delete this note?", onDismiss: { activeModal = nil }) {
                Text("Remove “\(targetNote.displayTitle)” permanently from this device?")
                    .font(.system(size: 14))
                    .foregroundColor(DeskStyle.muted)
                VStack(spacing: 6) {
                    DeskOptionButton(label: "Cancel") { activeModal = nil }
                    DeskOptionButton(label: "Delete note", isDanger: true) {
                        store.deleteNote(targetNote, isPro: proStore.isPro)
                        activeModal = nil
                    }
                }
            }

        case .privacy:
            EmptyView()
        }
    }

    private func paperChoiceList(closeOnPick: Bool) -> some View {
        VStack(spacing: 6) {
            ForEach(DeskStyle.papers) { p in
                let locked = p.isPro && !proStore.isPro
                DeskOptionButton(
                    label: locked ? "\(p.name) · Pro" : p.name,
                    isSelected: store.currentDraft.paper == p.id,
                    leadingSwatchColor: p.color
                ) {
                    if locked {
                        activeModal = .pro
                    } else {
                        store.setPaper(p.id)
                        if closeOnPick { activeModal = nil }
                    }
                }
            }
        }
    }

    // MARK: - Export & Print Actions (1 Free Basic Export, Then Pro Required)
    private func performExportPDF(size: ExportPageSize) {
        guard proStore.canExport(size: size) else {
            activeModal = .pro
            return
        }
        store.saveDraftImmediately()
        do {
            let url = try NoteExporter.exportPDF(note: store.currentDraft, pageSize: size)
            proStore.recordExportUsed()
            NoteExporter.shareFile(url: url)
        } catch {
            showToast(error.localizedDescription)
        }
    }

    private func performExportPNG() {
        guard proStore.hasFreeBasicExportRemaining else {
            activeModal = .pro
            return
        }
        store.saveDraftImmediately()
        do {
            let url = try NoteExporter.exportPNG(note: store.currentDraft)
            proStore.recordExportUsed()
            NoteExporter.shareFile(url: url)
        } catch {
            showToast(error.localizedDescription)
        }
    }

    private func performPrint(size: ExportPageSize) {
        guard proStore.canExport(size: size) else {
            activeModal = .pro
            return
        }
        store.saveDraftImmediately()
        do {
            try NoteExporter.printNote(note: store.currentDraft, pageSize: size)
            proStore.recordExportUsed()
        } catch {
            showToast(error.localizedDescription)
        }
    }

    private func showToast(_ text: String) {
        withAnimation { toastMessage = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
            withAnimation { toastMessage = nil }
        }
    }
}

private struct HeaderIconButton: View {
    let kind: DeskIconKind
    let label: String
    var goldAccent: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            DeskIconView(kind: kind, size: 22, color: DeskStyle.cream)
                .frame(width: 46, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(goldAccent ? DeskStyle.goldButton : DeskStyle.panel)
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .strokeBorder(goldAccent ? DeskStyle.gold : DeskStyle.line, lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct PlainControlIconButton: View {
    let kind: DeskIconKind
    let isActive: Bool
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            DeskIconView(kind: kind, size: 22, color: DeskStyle.cream)
                .frame(width: 42, height: 42)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isActive ? Color(hex: 0x354138) : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct LibraryNoteCard: View {
    let note: NoteItem
    let onOpen: () -> Void
    let onDelete: () -> Void

    private static let df: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        return f
    }()

    var body: some View {
        let paper = DeskStyle.paper(at: note.paper)
        let ink = DeskStyle.ink(at: note.ink)
        let summary = note.body.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)

        HStack(spacing: 4) {
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(note.displayTitle)
                        .font(DeskStyle.serifFont(size: 21))
                        .foregroundColor(ink.color)
                        .lineLimit(1)

                    if !summary.isEmpty && summary != note.displayTitle {
                        Text(summary)
                            .font(DeskStyle.typewriterFont(size: 14.5))
                            .foregroundColor(DeskStyle.lightInk)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    Text(Self.df.string(from: note.updated))
                        .font(.system(size: 12))
                        .foregroundColor(DeskStyle.lightInk)
                        .padding(.top, 2)
                }
                .padding(.leading, 15)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Button(action: onDelete) {
                DeskIconView(kind: .delete, size: 21, color: DeskStyle.lightInk)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 4)
            .accessibilityLabel("Delete \(note.displayTitle)")
        }
        .background(
            PaperTiledBackground(assetName: paper.textureAsset, fallbackColor: paper.color)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        )
        .shadow(color: Color.black.opacity(0.32), radius: 5, x: 0, y: 2)
    }
}
