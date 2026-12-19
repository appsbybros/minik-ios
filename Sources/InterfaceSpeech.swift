import AVFoundation
import Combine
import Foundation

/// One sentence for `InterfaceSpeechPlayer.speak(sentences:interfaceLocale:)`. `clipKeys` names the
/// recorded parts it is said from when it has no recording of its own (the Toy Store's order list);
/// nil finds its recording by its text, as `speak(_:interfaceLocale:)` does.
struct InterfaceSpeechSentence: Equatable {
    let text: String
    var clipKeys: [String]? = nil
}

@MainActor
final class InterfaceSpeechPlayer: ObservableObject {
    /// The quiet added before each sentence after the first, so recorded sentences said one after
    /// another keep Hila's own pause between two sentences of one recording (1.0-1.1 s: the clips'
    /// own quiet at their ends and the player's start, about 0.36 s, plus this).
    static let sentencePause: TimeInterval = 0.7

    private let speaker = MinikSpeaker()

    func speak(_ text: String, interfaceLocale: InterfaceLocaleID) {
        stop()
        guard !text.isEmpty else { return }
        let localeIdentifier = interfaceLocale.rawValue
        speaker.speak(makeUtterance(text, localeIdentifier: localeIdentifier), languageTag: localeIdentifier)
    }

    /// Says `sentences` one after another, each as its own utterance, so each Hebrew sentence plays
    /// its own recording (or its parts), with a sentence's pause between them.
    func speak(sentences: [InterfaceSpeechSentence], interfaceLocale: InterfaceLocaleID) {
        stop()
        let localeIdentifier = interfaceLocale.rawValue
        var first = true
        for sentence in sentences where !sentence.text.isEmpty {
            let utterance = makeUtterance(sentence.text, localeIdentifier: localeIdentifier)
            if !first {
                utterance.preUtteranceDelay = Self.sentencePause
            }
            first = false
            if let keys = sentence.clipKeys {
                speaker.speak(utterance, languageTag: localeIdentifier, clipKeys: keys)
            } else {
                speaker.speak(utterance, languageTag: localeIdentifier)
            }
        }
    }

    private func makeUtterance(_ text: String, localeIdentifier: String) -> AVSpeechUtterance {
        let utterance = AVSpeechUtterance(string: text)
        let languageCode = Locale(identifier: localeIdentifier).language.languageCode?.identifier
        utterance.voice = MinikSpeechVoice.voice(for: localeIdentifier)
            ?? languageCode.flatMap { MinikSpeechVoice.voice(for: $0) }
        return utterance
    }

    func stop() {
        speaker.stopSpeaking()
    }
}
