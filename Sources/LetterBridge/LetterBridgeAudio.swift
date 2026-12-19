import AVFoundation
import Foundation

/// What Letter Bridge says, through MinikSpeaker, so Hebrew is said by the recorded clips (Hila) where it
/// has them and by the device's voice otherwise. Android TextToSpeechManager as LetterBridgeFragment uses it:
/// every new sentence stops the one before, and stopping drops the waiting "when finished" action
/// (Android stopSpeaking clears its callbacks), so a cut-off sentence never starts the video.
@MainActor
final class LetterBridgeSpeech {
    /// Android SLOW_SPEECH_RATE: a word is said slowly after a few wrong drops on its picture.
    static let slowRate: Float = 0.55

    private let speaker = MinikSpeaker()
    private var completions: [ObjectIdentifier: () -> Void] = [:]

    init() {
        speaker.onUtteranceEnd = { [weak self] id in self?.ended(id) }
    }

    func stop() {
        completions.removeAll()
        speaker.stopSpeaking()
    }

    /// An interface sentence (the instruction, "Well done!"). Android getLocalOrFallbackString: when no voice
    /// can say the interface language, the English sentence is said instead.
    func speakInterface(
        _ text: String,
        english: String,
        locale: InterfaceLocaleID,
        completion: (() -> Void)? = nil
    ) {
        stop()
        let voice = Self.voice(for: locale)
        if voice != nil || locale == .hebrew {
            say(locale.spokenText(for: text), languageTag: locale.rawValue, voice: voice, rate: 1, completion: completion)
        } else {
            say(english, languageTag: "en-US", voice: MinikSpeechVoice.voice(for: "en-US"), rate: 1, completion: completion)
        }
    }

    /// A picture's word in the learning language (Hebrew from its recorded clip).
    func speakWord(_ word: LetterBridgeWord, slow: Bool) {
        stop()
        let tag = LearningSpeechVoiceLocale.identifier(for: word.language.learnedLanguage)
        say(word.text, languageTag: tag, voice: MinikSpeechVoice.voice(for: tag), rate: slow ? Self.slowRate : 1, completion: nil)
    }

    /// Text in the learning language: the Number Bridge's numbers ("4, 5, 6"), said in the language the
    /// child learns (Android 4b834e9 GameVoice: a child who learns English hears them in English; Hebrew from
    /// the recorded clips of each number). `rate` 1 is the usual speed.
    func speakLearned(
        _ text: String,
        language: LetterBridgeLanguage,
        rate: Float = 1,
        completion: (() -> Void)? = nil
    ) {
        stop()
        let tag = LearningSpeechVoiceLocale.identifier(for: language.learnedLanguage)
        say(text, languageTag: tag, voice: MinikSpeechVoice.voice(for: tag), rate: rate, completion: completion)
    }

    /// The device's voice for the interface language, if it has one (Hebrew also has the recorded clips).
    static func voice(for locale: InterfaceLocaleID) -> AVSpeechSynthesisVoice? {
        MinikSpeechVoice.voice(for: locale.rawValue)
            ?? MinikSpeechVoice.languageCode(locale.rawValue).flatMap { MinikSpeechVoice.voice(for: $0) }
    }

    private func say(
        _ text: String,
        languageTag: String,
        voice: AVSpeechSynthesisVoice?,
        rate: Float,
        completion: (() -> Void)?
    ) {
        guard !text.isEmpty else {
            completion?()
            return
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * rate
        if let completion {
            completions[ObjectIdentifier(utterance)] = completion
        }
        speaker.speak(utterance, languageTag: languageTag)
    }

    private func ended(_ id: ObjectIdentifier) {
        guard let completion = completions.removeValue(forKey: id) else { return }
        completion()
    }
}

/// The game's sounds (Android SoundPool in LetterBridgeFragment): success_sound for a brick in its place and
/// minik_claps for a finished bridge (the level-up message plays success_in_a_raw_sound itself).
@MainActor
final class LetterBridgeSounds {
    enum Sound: String, CaseIterable {
        case brick = "success_sound"
        case bridge = "minik_claps"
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
