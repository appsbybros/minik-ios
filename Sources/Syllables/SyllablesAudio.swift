import AVFoundation
import Foundation

/// What Clap the Syllables says, through MinikSpeaker, so Hebrew is said by the recorded clips (Hila) and everything
/// else by the device's voice. Android TextToSpeechManager as SyllablesFragment uses it: the game says one thing at a
/// time and waits for its end (or its longest wait); stopping drops every waiting "when finished" action.
@MainActor
final class SyllablesSpeech {
    /// Android SLOW_RATE: the hint after a wrong answer says the word and its parts a little slower.
    static let slowRate: Float = 0.8

    private let speaker = MinikSpeaker()
    private var completions: [ObjectIdentifier: () -> Void] = [:]

    init() {
        speaker.onUtteranceEnd = { [weak self] id in self?.ended(id) }
    }

    func stop() {
        completions.removeAll()
        speaker.stopSpeaking()
    }

    /// The instruction, in the interface language. Android getLocalOrFallbackString: when no voice can say the
    /// interface language, the English sentence is said instead.
    func sayInterface(_ text: String, english: String, locale: InterfaceLocaleID, completion: @escaping () -> Void) {
        let voice = Self.voice(for: locale)
        if voice != nil || locale == .hebrew {
            say(locale.spokenText(for: text), languageTag: locale.rawValue, voice: voice, clipKeys: nil, rate: 1, completion: completion)
        } else {
            say(english, languageTag: "en-US", voice: MinikSpeechVoice.voice(for: "en-US"), clipKeys: nil, rate: 1, completion: completion)
        }
    }

    /// The whole word in the learning language (Hebrew: the vocabulary word's clip).
    func sayWord(_ word: SyllablesWord, rate: Float, completion: @escaping () -> Void) {
        let tag = LearningSpeechVoiceLocale.identifier(for: word.language.learnedLanguage)
        say(word.spokenWord, languageTag: tag, voice: MinikSpeechVoice.voice(for: tag), clipKeys: nil, rate: rate, completion: completion)
    }

    /// Part `index` of the word on its own (Hebrew: its recorded sound; the device's voice says Android's spelling of
    /// it when the clip is missing).
    func sayPart(_ word: SyllablesWord, index: Int, rate: Float, completion: @escaping () -> Void) {
        guard word.say.indices.contains(index) else {
            completion()
            return
        }
        let tag = LearningSpeechVoiceLocale.identifier(for: word.language.learnedLanguage)
        let keys = word.partClipKeys.flatMap { $0.indices.contains(index) ? [$0[index]] : nil }
        say(word.say[index], languageTag: tag, voice: MinikSpeechVoice.voice(for: tag), clipKeys: keys, rate: rate, completion: completion)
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
        clipKeys: [String]?,
        rate: Float,
        completion: @escaping () -> Void
    ) {
        guard !text.isEmpty else {
            completion()
            return
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * rate
        completions[ObjectIdentifier(utterance)] = completion
        if let clipKeys, !clipKeys.isEmpty {
            speaker.speak(utterance, languageTag: languageTag, clipKeys: clipKeys)
        } else {
            speaker.speak(utterance, languageTag: languageTag)
        }
    }

    private func ended(_ id: ObjectIdentifier) {
        guard let completion = completions.removeValue(forKey: id) else { return }
        completion()
    }
}

/// The game's sounds (Android SoundPool in SyllablesFragment): syllables_clap for each clap, success_sound for a
/// right answer and success_in_a_raw_sound for a full star pill, a new level and the end of the last level.
@MainActor
final class SyllablesSounds {
    enum Sound: String, CaseIterable {
        case clap = "syllables_clap"
        case success = "success_sound"
        case levelUp = "success_in_a_raw_sound"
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
