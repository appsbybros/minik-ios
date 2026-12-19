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

private final class StopCallBundleToken {}

/// Android `SpokenNames`: names the phone voice says wrongly are played from a recording instead (owner, 2026-11-30):
/// Hebrew voices stress מיניק on the last syllable; it is said מלעיל, as in the Minik apps.
enum SpokenNames {
    static let minikHebrew = "מיניק"
    static func isHebrewMinik(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespaces) == minikHebrew }
}

/// Android `HebrewStopCalls`: preloaded short recordings (the stop calls and the name Minik), one at a time (a SoundPool with one stream). The players load
/// before the first call, so the Android wait for a sample that is still loading is not needed.
@MainActor final class HebrewStopCalls {
    private var samples: [StopCallVoice: AVAudioPlayer] = [:]
    /// "מיניק" with the stress on its first syllable, cut from the Minik apps' approved recording "מיניק ניצח!".
    private var minikName: AVAudioPlayer?
    private var playing: AVAudioPlayer?
    private var released = false

    init() {
        let bundle = Bundle(for: StopCallBundleToken.self)
        let files: [(StopCallVoice, String)] = [(.funny, "amodu_call_funny"), (.regular, "amodu_call_standard"),
                                                 (.female, "amodu_call_female")]
        for (voice, name) in files {
            guard let url = bundle.url(forResource: name, withExtension: "mp3") ?? Bundle.main.url(forResource: name, withExtension: "mp3"),
                  let player = try? AVAudioPlayer(contentsOf: url) else {
                print("HebrewStopCalls", "Voice sample failed to load: \(name)")
                continue
            }
            player.volume = 1
            player.prepareToPlay()
            samples[voice] = player
        }
        if let url = bundle.url(forResource: "spud_name_minik_he", withExtension: "mp3") ?? Bundle.main.url(forResource: "spud_name_minik_he", withExtension: "mp3"),
           let player = try? AVAudioPlayer(contentsOf: url) {
            player.volume = 1
            player.prepareToPlay()
            minikName = player
        } else {
            print("HebrewStopCalls", "Voice sample failed to load: spud_name_minik_he")
        }
    }

    var isMinikNameReady: Bool { !released && minikName != nil }

    /// Says the name Minik in Hebrew.
    func playMinikName() {
        if released { return }
        stop()
        guard let sample = minikName else { return }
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
    }
}
