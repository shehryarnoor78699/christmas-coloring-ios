import Foundation
import Combine

struct NoteItem: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var body: String
    var paper: Int
    var ink: Int
    var created: Date
    var updated: Date

    var isBlank: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var displayTitle: String {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanTitle.isEmpty { return cleanTitle }
        let firstLine = body
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .newlines)
            .first ?? ""
        if !firstLine.isEmpty {
            return String(firstLine.prefix(48))
        }
        return "Untitled note"
    }

    var wordCount: Int {
        body.split { $0.isWhitespace || $0.isNewline }.count
    }
}

struct LampConfig: Codable, Equatable {
    var on: Bool = false
    var warmth: Double = 65
    var spread: Double = 55
    var reach: Double = 60
    var intensity: Double = 65
}

@MainActor
final class NoteStore: ObservableObject {
    @Published private(set) var notes: [NoteItem] = []
    @Published var currentDraft: NoteItem
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "desk_sound") }
    }
    @Published var lamp: LampConfig {
        didSet { saveLamp() }
    }
    @Published var setupComplete: Bool {
        didSet { UserDefaults.standard.set(setupComplete, forKey: "desk_setup_complete") }
    }
    @Published var isDirty: Bool = false

    private let fileURL: URL
    private var autosaveTask: Task<Void, Never>?

    init() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "desk_sound") == nil {
            defaults.set(true, forKey: "desk_sound")
        }
        self.soundEnabled = defaults.bool(forKey: "desk_sound")
        self.setupComplete = defaults.bool(forKey: "desk_setup_complete")

        if let lampData = defaults.data(forKey: "desk_lamp"),
           let decoded = try? JSONDecoder().decode(LampConfig.self, from: lampData) {
            self.lamp = decoded
        } else {
            self.lamp = LampConfig()
        }

        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        var folder = appSupport.appendingPathComponent("TypewriterNotes", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // Exclude notes directory from automatic cloud backup to match Privacy Policy
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        try? folder.setResourceValues(resourceValues)

        self.fileURL = folder.appendingPathComponent("notes.json")

        let loadedNotes: [NoteItem]
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([NoteItem].self, from: data) {
            loadedNotes = decoded.sorted { $0.updated > $1.updated }
        } else {
            loadedNotes = []
        }
        self.notes = loadedNotes

        if let lastIDStr = defaults.string(forKey: "desk_last_note_id"),
           let lastUUID = UUID(uuidString: lastIDStr),
           let existing = loadedNotes.first(where: { $0.id == lastUUID }) {
            self.currentDraft = existing
        } else if let mostRecent = loadedNotes.first {
            self.currentDraft = mostRecent
        } else {
            let now = Date()
            self.currentDraft = NoteItem(
                id: UUID(),
                title: "",
                body: "",
                paper: defaults.integer(forKey: "desk_default_paper"),
                ink: defaults.integer(forKey: "desk_default_ink"),
                created: now,
                updated: now
            )
        }
    }

    var isCurrentSavedInStore: Bool {
        notes.contains(where: { $0.id == currentDraft.id })
    }

    func scheduleSave() {
        isDirty = true
        autosaveTask?.cancel()
        autosaveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            self?.saveDraftImmediately()
        }
    }

    func saveDraftImmediately() {
        autosaveTask?.cancel()
        guard !currentDraft.isBlank || isCurrentSavedInStore else {
            isDirty = false
            return
        }
        currentDraft.updated = Date()
        if let idx = notes.firstIndex(where: { $0.id == currentDraft.id }) {
            notes[idx] = currentDraft
        } else if !currentDraft.isBlank {
            notes.insert(currentDraft, at: 0)
        }
        notes.sort { $0.updated > $1.updated }
        persistNotes()
        UserDefaults.standard.set(currentDraft.id.uuidString, forKey: "desk_last_note_id")
        isDirty = false
    }

    func createNewNote(isPro: Bool) {
        saveDraftImmediately()
        var preferredPaper = UserDefaults.standard.integer(forKey: "desk_default_paper")
        if DeskStyle.paper(at: preferredPaper).isPro && !isPro {
            preferredPaper = 0
        }
        let preferredInk = UserDefaults.standard.integer(forKey: "desk_default_ink")
        let now = Date()
        currentDraft = NoteItem(
            id: UUID(),
            title: "",
            body: "",
            paper: preferredPaper,
            ink: preferredInk,
            created: now,
            updated: now
        )
        isDirty = false
        UserDefaults.standard.removeObject(forKey: "desk_last_note_id")
    }

    func openNote(_ note: NoteItem) {
        saveDraftImmediately()
        currentDraft = note
        isDirty = false
        UserDefaults.standard.set(note.id.uuidString, forKey: "desk_last_note_id")
    }

    func deleteNote(_ note: NoteItem, isPro: Bool) {
        notes.removeAll { $0.id == note.id }
        persistNotes()
        if currentDraft.id == note.id {
            let now = Date()
            var preferredPaper = UserDefaults.standard.integer(forKey: "desk_default_paper")
            if DeskStyle.paper(at: preferredPaper).isPro && !isPro {
                preferredPaper = 0
            }
            currentDraft = NoteItem(
                id: UUID(),
                title: "",
                body: "",
                paper: preferredPaper,
                ink: UserDefaults.standard.integer(forKey: "desk_default_ink"),
                created: now,
                updated: now
            )
            isDirty = false
            UserDefaults.standard.removeObject(forKey: "desk_last_note_id")
        }
    }

    func setPaper(_ index: Int) {
        currentDraft.paper = index
        UserDefaults.standard.set(index, forKey: "desk_default_paper")
        if isCurrentSavedInStore || !currentDraft.isBlank {
            scheduleSave()
        }
    }

    func setInk(_ index: Int) {
        currentDraft.ink = index
        UserDefaults.standard.set(index, forKey: "desk_default_ink")
        if isCurrentSavedInStore || !currentDraft.isBlank {
            scheduleSave()
        }
    }

    func filteredNotes(query: String) -> [NoteItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return notes }
        return notes.filter {
            $0.title.lowercased().contains(q) || $0.body.lowercased().contains(q)
        }
    }

    private func persistNotes() {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        try? data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private func saveLamp() {
        if let data = try? JSONEncoder().encode(lamp) {
            UserDefaults.standard.set(data, forKey: "desk_lamp")
        }
    }
}
