import AVFoundation
#if os(macOS)
import AppKit
#endif

enum SoundEffect: String, CaseIterable, Identifiable, Codable, Hashable {
    case none = "__none__"
    case confetti = "confetti"
    case yay = "Yay"
    case yippie = "Yippie"
    case catLaugh = "Cat Laugh"
    case applePay = "Apple Pay"
    case rizz = "Rizz"
    case clickNice = "Click Nice"
    case custom = "__custom__"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none: return "None"
        case .confetti: return "Confetti"
        case .yay: return "Yay"
        case .yippie: return "Yippie"
        case .catLaugh: return "Cat Laugh"
        case .applePay: return "Apple Pay"
        case .rizz: return "Rizz"
        case .clickNice: return "Click, Nice"
        case .custom: return "Custom..."
        }
    }

    /// The built-in presets (everything except custom)
    static var presets: [SoundEffect] {
        allCases.filter { $0 != .custom }
    }
}

@MainActor
class SoundManager: ObservableObject {
    static let shared = SoundManager()

    @Published var selectedSound: SoundEffect {
        didSet {
            UserDefaults.standard.set(selectedSound.rawValue, forKey: "selectedSound")
            loadCurrentSound()
        }
    }

    @Published var customSoundURL: URL? {
        didSet {
            if let url = customSoundURL {
#if os(macOS)
                // Bookmark the URL so we can access it after app restart (macOS sandbox)
                if let bookmark = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
                    UserDefaults.standard.set(bookmark, forKey: "customSoundBookmark")
                }
#endif
                UserDefaults.standard.set(url.lastPathComponent, forKey: "customSoundName")
            }
            if selectedSound == .custom {
                loadCurrentSound()
            }
        }
    }

    var customSoundName: String {
        UserDefaults.standard.string(forKey: "customSoundName") ?? "None"
    }

    private init() {
        // Restore saved selection
        let savedKey = UserDefaults.standard.string(forKey: "selectedSound") ?? SoundEffect.confetti.rawValue
        self.selectedSound = SoundEffect(rawValue: savedKey) ?? .confetti

        // Restore custom sound bookmark (macOS sandbox only)
#if os(macOS)
        if let bookmarkData = UserDefaults.standard.data(forKey: "customSoundBookmark") {
            var isStale = false
            if let url = try? URL(resolvingBookmarkData: bookmarkData, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &isStale) {
                self.customSoundURL = url
            }
        }
#endif

        loadCurrentSound()
    }

    /// Plays a ticked task's sound: the note's own, or the app's default. It
    /// returns at once; the sound starts on a background queue.
    func playCompletionSound(sound: SoundEffect? = nil, volume: ConfettiVolume? = nil) {
        let effectiveSound = sound ?? selectedSound
        guard effectiveSound != .none, let url = soundURL(for: effectiveSound) else { return }
        let vol = (volume ?? ConfettiSettings.shared.volume).volume
        guard vol > 0 else { return }
        SoundPlayers.shared.play(url, volume: vol)
    }

    /// Preview a specific sound effect, cutting off anything still playing
    func previewSound(_ sound: SoundEffect) {
        guard let url = soundURL(for: sound) else { return }
        SoundPlayers.shared.play(url, volume: 0.7, stoppingOthers: true)
    }

    /// Gets the default sound ready so the first tick plays without a wait
    private func loadCurrentSound() {
        guard let url = soundURL(for: selectedSound) else { return }
        if selectedSound == .custom {
            // Start security-scoped access for sandboxed apps
            _ = url.startAccessingSecurityScopedResource()
        }
        SoundPlayers.shared.prepare(url)
    }

    private func soundURL(for sound: SoundEffect) -> URL? {
        switch sound {
        case .none: return nil
        case .custom: return customSoundURL
        default: return Bundle.main.url(forResource: sound.rawValue, withExtension: "mp3")
        }
    }

    // MARK: - Custom Sound Import (macOS only)

#if os(macOS)
    func importCustomSound() {
        let panel = NSOpenPanel()
        panel.title = "Choose a Sound Effect"
        panel.allowedContentTypes = [.mp3, .wav, .aiff, .audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        if panel.runModal() == .OK, let url = panel.url {
            customSoundURL = url
            selectedSound = .custom
        }
    }
#endif
}

// MARK: - Players

/// One ready player per sound file, used only on a background queue, so a
/// tick never waits for audio on the main thread. Each file keeps its own
/// player: a note with its own sound can't swap out the default one.
final class SoundPlayers: @unchecked Sendable {
    static let shared = SoundPlayers()

    private let queue = DispatchQueue(label: "com.stickytodos.app.sound", qos: .userInteractive)
    /// Only touched on `queue`
    private var players: [URL: AVAudioPlayer] = [:]

    init() {}

    func prepare(_ url: URL) {
        queue.async { _ = self.player(for: url) }
    }

    func play(_ url: URL, volume: Float, stoppingOthers: Bool = false) {
        queue.async {
            if stoppingOthers {
                for (other, player) in self.players where other != url && player.isPlaying { player.stop() }
            }
            guard let player = self.player(for: url) else { return }
            if player.isPlaying { player.stop() }
            player.currentTime = 0
            player.volume = volume
            player.play()
        }
    }

    /// The files that have a player ready (waits for queued work first)
    var preparedFiles: Set<URL> {
        queue.sync { Set(players.keys) }
    }

    private func player(for url: URL) -> AVAudioPlayer? {
        if let existing = players[url] { return existing }
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        players[url] = player
        return player
    }
}
