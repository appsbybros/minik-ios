import AVFoundation

private final class AudioBundleToken {}

/// Android SoundPool (five streams, volume 0.7) and TextToSpeech, as AVAudioPlayer pools and AVSpeechSynthesizer.
@MainActor final class GameAudio {
    /// Android `audio` map: event kind (or lobby cue) → raw resource.
    static let files: [String: String] = [
        "paint": "balloon_burst.mp3",
        "throw": "sfx_throw.mp3",
        "bounce": "bounce.wav",
        "catch": "ball_catch.wav",
        "pickup": "sfx_pickup.mp3",
        "penalty": "sfx_wrong.mp3",
        "freeze": "whistle.wav",
        "finish": "sfx_finish.mp3",
        "connected": "connected.mp3",
        "ready": "player_ready.mp3",
    ]

    private var players: [String: [AVAudioPlayer]] = [:]
    /// Made on the first speech, not during launch.
    private lazy var synthesizer = AVSpeechSynthesizer()
    private let streamsPerSound = 3
    private var loading: Task<Void, Never>?

    /// Android `SoundPool.load` loads the sounds asynchronously; here the audio session and the players are prepared off
    /// the main thread (`PreparedPlayers`), and a sound asked for before its players are ready is skipped.
    init() {
        let files = GameAudio.files
        let streams = streamsPerSound
        loading = Task { [weak self] in
            let prepared = await PreparedPlayers.prepare(files, copies: streams, volume: 0.7, activateSession: true)
            guard let self else { return }
            for kind in files.keys {
                if let pool = prepared.players[kind] { self.players[kind] = pool }
            }
        }
    }

    /// Waits until the players are prepared.
    func loaded() async {
        await loading?.value
    }

    /// Whether `kind` has players ready.
    func hasSound(_ kind: String) -> Bool {
        return !(players[kind] ?? []).isEmpty
    }

    /// Android `audio[kind]?.let { sounds.play(it, .7f, .7f, 0, 0, 1f) }`; kinds without a sound are ignored.
    func play(_ kind: String) {
        guard let pool = players[kind], !pool.isEmpty else { return }
        let player = pool.first(where: { !$0.isPlaying }) ?? pool[0]
        player.currentTime = 0
        player.play()
    }

    /// Android `onInit` (2026-11): speech is offered only when the phone has a voice for the app language
    /// (`setLanguage(...) >= LANG_AVAILABLE`); otherwise no phrase is offered and nothing is spoken. Like Android's
    /// `onInit`, the answer comes later: the voices are looked up off the main thread, since on a freshly installed
    /// device the first lookup waits for the speech service (minutes on a new simulator) and the first frame must never
    /// wait for it (2026-12-19: a white first launch). The voices found, and US English for `speak(english:)`, are kept
    /// for `speak`.
    static func lookUpVoice(_ language: String = AppText.speechLanguage) async -> Bool {
        return await Task.detached(priority: .userInitiated) { () -> Bool in
            let voice = findVoice(language)
            if let voice { foundVoices.keep(voice, for: language) }
            if let english = findVoice("en-US") { foundVoices.keep(english, for: "en-US") }
            return voice != nil
        }.value
    }

    /// Android `speak(s, english, queued)`: QUEUE_FLUSH (or QUEUE_ADD for a chosen phrase) with the phone language
    /// voice, or US English when requested.
    func speak(_ text: String, english: Bool = false, queued: Bool = false) {
        if text.isEmpty { return }
        if !queued { synthesizer.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: text)
        // The voice found off the main thread; until then (or without one) the system's default voice.
        utterance.voice = foundVoices.voice(english ? "en-US" : AppText.speechLanguage)
        synthesizer.speak(utterance)
    }

    func stopSpeech() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}

/// Audio players prepared off the main thread. On a fresh device the audio session and each player's preparation wait for
/// the audio server, and the first frame must never wait for them (2026-12-19 Compile Check: on a new simulator the
/// first player took 4 s and the launch's 35 players about 16 s, all on the main thread). The players are handed to the
/// main actor when ready; each is then used there only.
final class PreparedPlayers: @unchecked Sendable {
    /// Key → its players (`copies` of each file).
    let players: [String: [AVAudioPlayer]]

    private init(_ players: [String: [AVAudioPlayer]]) {
        self.players = players
    }

    /// Prepares `copies` players at `volume` for each key's file ("name.mp3"), from the app's bundle; with
    /// `activateSession`, first the ambient audio session that mixes with other audio.
    static func prepare(_ files: [String: String], copies: Int, volume: Float, activateSession: Bool = false) async -> PreparedPlayers {
        return await Task.detached(priority: .userInitiated) { () -> PreparedPlayers in
            if activateSession {
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
                try? session.setActive(true)
            }
            let bundle = Bundle(for: AudioBundleToken.self)
            var out: [String: [AVAudioPlayer]] = [:]
            for (key, file) in files {
                let parts = file.split(separator: ".").map(String.init)
                guard parts.count == 2,
                      let url = bundle.url(forResource: parts[0], withExtension: parts[1]) ?? Bundle.main.url(forResource: parts[0], withExtension: parts[1]) else { continue }
                var pool: [AVAudioPlayer] = []
                for _ in 0..<copies {
                    if let player = try? AVAudioPlayer(contentsOf: url) {
                        player.volume = volume
                        player.prepareToPlay()
                        pool.append(player)
                    }
                }
                if !pool.isEmpty { out[key] = pool }
            }
            return PreparedPlayers(out)
        }.value
    }
}

/// The voice for a language: the exact one, or the first whose language starts with it. It can block for minutes on a
/// fresh device, so it runs off the main thread (`GameAudio.lookUpVoice`).
private func findVoice(_ language: String) -> AVSpeechSynthesisVoice? {
    if let exact = AVSpeechSynthesisVoice(language: language) { return exact }
    let prefix = language.lowercased()
    return AVSpeechSynthesisVoice.speechVoices().first { $0.language.lowercased().hasPrefix(prefix) }
}

/// The voices `GameAudio.lookUpVoice` found, by language (written off the main thread, read by `speak`).
private final class FoundVoices: @unchecked Sendable {
    private let lock = NSLock()
    private var voices: [String: AVSpeechSynthesisVoice] = [:]

    func keep(_ voice: AVSpeechSynthesisVoice, for language: String) {
        lock.lock()
        voices[language] = voice
        lock.unlock()
    }

    func voice(_ language: String) -> AVSpeechSynthesisVoice? {
        lock.lock()
        defer { lock.unlock() }
        return voices[language]
    }
}

private let foundVoices = FoundVoices()
