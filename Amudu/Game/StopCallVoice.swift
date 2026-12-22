import AVFoundation

/// Android `StopCallVoice`: this selects the caller's avatar, including remote humans, not the local player's avatar.
enum StopCallVoice {
    case funny
    case regular
    case female

    static func forCaller(_ language: String, _ character: String?) -> StopCallVoice? {
        var base = language.lowercased()
        if let dash = base.firstIndex(of: "-") { base = String(base[..<dash]) }
        if let underscore = base.firstIndex(of: "_") { base = String(base[..<underscore]) }
        if base != "he" && base != "iw" { return nil }
        switch character {
        case "minik", "miniko": return .funny
        case "kyra", "gaya", "mia", "amber", "june": return .female
        default: return .regular
        }
    }
}

/// Android `SpokenNames`: names the phone's Hebrew voice says wrongly are played from a recording instead.
/// - מיניק is said מלעיל, as in the Minik apps (owner, 2026-11-30); voices stress the last syllable. The recording is
///   the name said on its own, at the pace of Mia's (owner, 2026-12-22: the one cut from a sentence was "very fast").
/// - מיה is said "Mee-YAH" (owner, 2026-12-18, Android 3ef1ec6); voices read it as מאיה, "MAH-yah".
/// A nickname after the name ("מיה המצחיקה") is still said by the voice, right after the recording.
enum SpokenNames {
    static let minikHebrew = "מיניק"
    static let miaHebrew = "מיה"
    /// The recorded names, with each recording's length in milliseconds (Audio/spud_name_*_he.mp3).
    static let recorded: [String: Int] = [minikHebrew: 744, miaHebrew: 552]
    static func isHebrewMinik(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespaces) == minikHebrew }

    /// A recorded name at the start of `text`, and what follows it; nil when the text does not start with one.
    static func split(_ text: String) -> (name: String, rest: String)? {
        let t = Kotlin.trim(text)
        let parts = t.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: false)
        let first = parts.first.map(String.init) ?? ""
        guard recorded[first] != nil else { return nil }
        let rest = parts.count > 1 ? Kotlin.trim(String(parts[1])) : ""
        return (first, rest)
    }
}

/// Android `HebrewStopCalls`: preloaded short recordings (the stop calls and the names in `SpokenNames`), one at a time (a
/// SoundPool with one stream). Like Android's `loaded` samples, they are prepared asynchronously, off the main thread
/// (`PreparedPlayers`), and a call asked for before its recording is ready is skipped.
@MainActor final class HebrewStopCalls {
    private var samples: [StopCallVoice: AVAudioPlayer] = [:]
    /// "מיניק" with the stress on its first syllable, cut from the Minik apps' approved recording "מיניק ניצח!".
    private var minikName: AVAudioPlayer?
    /// "מיה" said "Mee-YAH" (owner, 2026-12-18), Azure he-IL-HilaNeural from {mi.ˈja|מיה}.
    private var miaName: AVAudioPlayer?
    private var playing: AVAudioPlayer?
    private var released = false
    private var loading: Task<Void, Never>?

    init() {
        let files = ["funny": "amodu_call_funny.mp3", "regular": "amodu_call_standard.mp3", "female": "amodu_call_female.mp3",
                     "minik": "spud_name_minik_he.mp3", "mia": "spud_name_mia_he.mp3"]
        loading = Task { [weak self] in
            let prepared = await PreparedPlayers.prepare(files, copies: 1, volume: 1)
            for (key, file) in files.sorted(by: { $0.key < $1.key }) where prepared.players[key] == nil {
                print("HebrewStopCalls", "Voice sample failed to load: \(file)")
            }
            guard let self, !self.released else { return }
            let voices: [(StopCallVoice, String)] = [(.funny, "funny"), (.regular, "regular"), (.female, "female")]
            for (voice, key) in voices {
                if let player = prepared.players[key]?.first { self.samples[voice] = player }
            }
            self.minikName = prepared.players["minik"]?.first
            self.miaName = prepared.players["mia"]?.first
        }
    }

    /// Waits until the recordings are prepared (Android `loaded`).
    func loaded() async {
        await loading?.value
    }

    var isMinikNameReady: Bool { !released && minikName != nil }

    /// Says the name Minik in Hebrew.
    func playMinikName() {
        playName(SpokenNames.minikHebrew)
    }

    /// Says one of `SpokenNames.recorded` in Hebrew.
    func playName(_ hebrewName: String) {
        if released || SpokenNames.recorded[hebrewName] == nil { return }
        stop()
        guard let sample = hebrewName == SpokenNames.miaHebrew ? miaName : minikName else { return }
        sample.currentTime = 0
        if !sample.play() { print("HebrewStopCalls", "Voice stream did not start") }
        playing = sample
    }

    func isReady(_ voice: StopCallVoice) -> Bool {
        return !released && samples[voice] != nil
    }

    func play(_ voice: StopCallVoice) {
        if released { return }
        stop()
        guard let sample = samples[voice] else { return }
        sample.currentTime = 0
        if !sample.play() { print("HebrewStopCalls", "Voice stream did not start") }
        playing = sample
    }

    func stop() {
        playing?.stop()
        playing = nil
    }

    func release() {
        if released { return }
        stop()
        released = true
        samples.removeAll()
        minikName = nil
        miaName = nil
    }
}
