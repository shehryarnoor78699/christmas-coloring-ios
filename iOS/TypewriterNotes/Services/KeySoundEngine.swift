import AVFoundation
import UIKit

enum KeyAction {
    case strike
    case space
    case backspace
    case carriageReturn
}

@MainActor
final class KeySoundEngine {
    static let shared = KeySoundEngine()

    private let strikeNames = ["strike_1", "strike_2", "strike_3", "strike_4"]
    private var pools: [String: [AVAudioPlayer]] = [:]
    private var strikeCursor = 0
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let carriageImpact = UIImpactFeedbackGenerator(style: .medium)

    private init() {
        configureAudioSession()
        preloadAll()
        lightImpact.prepare()
        carriageImpact.prepare()
    }

    private func configureAudioSession() {
        // .ambient respects the hardware Silent switch and mixes cleanly with user music
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func preloadAll() {
        let allSamples = strikeNames + ["space", "backspace", "carriage"]
        for sample in allSamples {
            guard let url = Bundle.main.url(forResource: sample, withExtension: "wav") else { continue }
            var instances: [AVAudioPlayer] = []
            for _ in 0..<3 {
                if let player = try? AVAudioPlayer(contentsOf: url) {
                    player.volume = 0.65
                    player.prepareToPlay()
                    instances.append(player)
                }
            }
            pools[sample] = instances
        }
    }

    func play(_ action: KeyAction, soundEnabled: Bool) {
        if !UIAccessibility.isReduceMotionEnabled {
            switch action {
            case .carriageReturn:
                carriageImpact.impactOccurred(intensity: 0.75)
            case .strike, .space:
                lightImpact.impactOccurred(intensity: 0.5)
            case .backspace:
                lightImpact.impactOccurred(intensity: 0.35)
            }
        }

        guard soundEnabled else { return }

        let sampleName: String
        switch action {
        case .strike:
            sampleName = strikeNames[strikeCursor % strikeNames.count]
            strikeCursor += 1
        case .space:
            sampleName = "space"
        case .backspace:
            sampleName = "backspace"
        case .carriageReturn:
            sampleName = "carriage"
        }

        guard let players = pools[sampleName], !players.isEmpty else { return }
        if let idle = players.first(where: { !$0.isPlaying }) {
            idle.currentTime = 0
            idle.play()
        } else if let first = players.first {
            first.currentTime = 0
            first.play()
        }
    }
}
