import AVFoundation
import Foundation

/// What the flying-Minik games say, through MinikSpeaker: a Hebrew text from its recording (Hila) when it has one,
/// otherwise the device's voice. Android speakParts: every new speech stops the one before, and the parts are said
/// one after another, each in its own language (an English sentence, then a Hebrew letter).
@MainActor
final class CatchGameVoiceOutput {
    /// Android TextToSpeechManager.setSpeechRate(0.9f) while the game is open (the device's voice only: the
    /// recordings keep their own pace).
    static let rate: Float = 0.9

    private let speaker = MinikSpeaker()

    func speak(_ parts: [CatchSpokenPart]) {
        stop()
        for part in parts {
            let text = part.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = MinikSpeechVoice.voice(for: part.languageTag)
                ?? MinikSpeechVoice.languageCode(part.languageTag).flatMap { MinikSpeechVoice.voice(for: $0) }
            let recorded = HebrewRecordedSpeech.clipURLs(for: text, languageTag: part.languageTag) != nil
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (recorded ? 1 : Self.rate)
            speaker.speak(utterance, languageTag: part.languageTag)
        }
    }

    func stop() {
        speaker.stopSpeaking()
    }
}

/// The games' sounds (Android SoundPool in CatchGameFragment): success_sound for the right Minik and
/// success_in_a_raw_sound at a level's end.
@MainActor
final class CatchGameSounds {
    enum Sound: String, CaseIterable {
        case right = "success_sound"
        case levelEnd = "success_in_a_raw_sound"
    }

    private var players: [Sound: AVAudioPlayer] = [:]

    init() {
        for sound in Sound.allCases {
            guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "mp3"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { continue }
            player.prepareToPlay()
            players[sound] = player
        }
    }

    func play(_ sound: Sound) {
        guard let player = players[sound] else { return }
        player.currentTime = 0
        player.play()
    }

    func stop() {
        for player in players.values { player.stop() }
    }
}
