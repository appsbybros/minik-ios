import AVFoundation
import Foundation

/// The Toy Store's voice: InterfaceSpeechPlayer's sentences (each Hebrew sentence from its own
/// recording or its named parts, a sentence's pause between them) that also report when the last one
/// was said, as Android's TextToSpeechManager.addToQueueAndSpeak(text, locale, onSaid) does. The next
/// stage and the next round wait for it (Android a4bbf98, ToyStoreFragment.afterSpeaking), so the
/// praise or the subtraction is never cut into by the next order.
@MainActor
final class ToyStoreVoice {
    private let speaker = MinikSpeaker()
    /// The last utterance of the words now being said, and what runs when it ends.
    private var last: ObjectIdentifier?
    private var onSaid: (@MainActor () -> Void)?

    init() {
        speaker.onUtteranceEnd = { [weak self] id in self?.ended(id) }
    }

    /// Says `sentences` one after another in `interfaceLocale`'s voice (stopping what was being said);
    /// `onSaid` runs once, when the last of them ends or is cut off.
    func speak(
        _ sentences: [InterfaceSpeechSentence],
        interfaceLocale: InterfaceLocaleID,
        onSaid: (@MainActor () -> Void)? = nil
    ) {
        stop()
        let localeIdentifier = interfaceLocale.rawValue
        let said = sentences.filter { !$0.text.isEmpty }
        let utterances = said.enumerated().map { index, sentence -> AVSpeechUtterance in
            let utterance = AVSpeechUtterance(string: sentence.text)
            let languageCode = Locale(identifier: localeIdentifier).language.languageCode?.identifier
            utterance.voice = MinikSpeechVoice.voice(for: localeIdentifier)
                ?? languageCode.flatMap { MinikSpeechVoice.voice(for: $0) }
            if index > 0 {
                utterance.preUtteranceDelay = InterfaceSpeechPlayer.sentencePause
            }
            return utterance
        }
        guard let final = utterances.last else {
            onSaid?()
            return
        }
        last = ObjectIdentifier(final)
        self.onSaid = onSaid
        for (sentence, utterance) in zip(said, utterances) {
            if let keys = sentence.clipKeys {
                speaker.speak(utterance, languageTag: localeIdentifier, clipKeys: keys)
            } else {
                speaker.speak(utterance, languageTag: localeIdentifier)
            }
        }
    }

    /// Stops speaking. Words cut off count as said: a waiting stage goes on (not before its own
    /// shortest wait), as when they end.
    func stop() {
        let pending = onSaid
        onSaid = nil
        last = nil
        speaker.stopSpeaking()
        pending?()
    }

    private func ended(_ id: ObjectIdentifier) {
        guard id == last else { return }
        let pending = onSaid
        onSaid = nil
        last = nil
        pending?()
    }
}
