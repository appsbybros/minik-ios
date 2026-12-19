import AVFoundation
import Combine

struct LearningSpeechUtterance: Hashable, Sendable {
    let text: String
    let language: LanguageIdentifier
}

extension LearningTextRepresentation {
    var learningSpeechCue: LearningSpeechUtterance? {
        guard let language,
              !(speechText ?? text).isEmpty else {
            return nil
        }
        return LearningSpeechUtterance(
            text: speechText ?? text,
            language: language
        )
    }
}

extension Representation {
    var learningSpeechCue: LearningSpeechUtterance? {
        guard case .learningText(let text) = self else {
            return nil
        }
        return text.learningSpeechCue
    }
}

struct LearningSpeechPlan: Equatable, Sendable {
    let utterances: [LearningSpeechUtterance]

    init(card: StudyCard) {
        utterances = card.representations.compactMap { representation in
            guard case .learningText(let text) = representation,
                  let language = text.language else {
                return nil
            }
            return LearningSpeechUtterance(
                text: text.speechText ?? text.text,
                language: language
            )
        }
    }
}

enum LearningSpeechVoiceLocale {
    static func identifier(for language: LanguageIdentifier) -> String {
        switch language {
        case .english:
            "en-US"
        case .hebrew:
            "he-IL"
        default:
            language.rawValue
        }
    }
}

/// Apple's voices read a lone capital letter as "Capital D". The letter
/// activities show capitals only and never teach the difference, so a lone
/// letter is handed to the voice in lowercase, which it reads as the bare
/// letter name ("D"), as Android's voice says it and as Learn already does
/// ("a" for "A a"). Only the spoken copy changes; screens keep the capitals.
/// Words and sentences are left as they are, and so are caseless letters
/// (Hebrew).
enum LearningSpeechLetterName {
    static func spokenText(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count == 1,
              let letter = trimmed.first,
              letter.isLetter,
              letter.isUppercase else {
            return text
        }
        return trimmed.lowercased()
    }
}

/// The wait after a right answer on the word and letter pages with the parents' encouragement messages
/// off (Android WriteScreen: RIGHT_ANSWER_MIN_PAUSE_MS, RIGHT_ANSWER_MAX_WAIT_MS, RIGHT_ANSWER_GAP_MS;
/// GameSpeech's AfterSpeech). The next word comes once the answer's words were said, a breath after them
/// (on the Pixel 3 the next rhyme started 0.15 s after the tapped word and sounded glued to it), never
/// sooner than the old 0.8 seconds after the answer and never later than 6 seconds after it. With nothing
/// said it is the old 0.8 seconds.
enum LanguageRightAnswerPause {
    static let shortest: TimeInterval = 0.8
    static let longest: TimeInterval = 6
    static let breath: TimeInterval = 0.7

    /// The wait still left when the words ended `elapsed` seconds after the answer.
    static func secondsLeft(wordsEndedAfter elapsed: TimeInterval) -> TimeInterval {
        min(max(shortest - elapsed, breath), max(0, longest - elapsed))
    }
}

@MainActor
final class LearningSpeechPlayer: NSObject, ObservableObject {
    private let speaker = MinikSpeaker()
    private var queue = LearningSpeechQueueState()
    private var completionWaiters: [CheckedContinuation<Void, Never>] = []

    override init() {
        super.init()
        speaker.onUtteranceEnd = { [weak self] id in self?.finished(id) }
    }

    func speak(_ plan: LearningSpeechPlan) { speak(plan.utterances) }
    func speak(_ utterance: LearningSpeechUtterance) { speak([utterance]) }

    /// Every letter, word and prompt of the learning screens is said here: a lone
    /// letter by its name only (LearningSpeechLetterName), never "Capital D".
    func speak(_ utterances: [LearningSpeechUtterance]) {
        stop()
        enqueue(utterances)
    }

    /// Says `utterances` after what is already being said (speak stops it first).
    func enqueue(_ utterances: [LearningSpeechUtterance]) {
        for item in utterances where !item.text.isEmpty {
            let utterance = AVSpeechUtterance(string: LearningSpeechLetterName.spokenText(item.text))
            utterance.voice = MinikSpeechVoice.voice(for: LearningSpeechVoiceLocale.identifier(for: item.language))
            enqueue(utterance, languageTag: LearningSpeechVoiceLocale.identifier(for: item.language))
        }
    }

    /// True while something queued has not been said yet.
    var isSpeaking: Bool { !queue.pending.isEmpty }

    /// One queue preserves learned-word / host-encouragement ordering. Only the
    /// spoken copy gets the locale's pronunciation fixes (HebrewSpeechPronunciation).
    func enqueueInterfaceSpeech(_ text: String, interfaceLocale: InterfaceLocaleID) {
        guard !text.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: LearningSpeechLetterName.spokenText(
            interfaceLocale.spokenText(for: text)
        ))
        utterance.voice = MinikSpeechVoice.voice(for: interfaceLocale.rawValue)
            ?? interfaceLocale.locale.language.languageCode.flatMap { MinikSpeechVoice.voice(for: $0.identifier) }
        enqueue(utterance, languageTag: interfaceLocale.rawValue)
    }

    func enqueuePracticeEncouragement(cleanRun: Int, interfaceLocale: InterfaceLocaleID) {
        if cleanRun >= 3 {
            let number = cleanRun.formatted(.number.locale(interfaceLocale.locale))
            enqueueInterfaceSpeech(number + " " + interfaceLocale.text("correct answers in a row"), interfaceLocale: interfaceLocale)
            enqueueInterfaceSpeech(interfaceLocale.text(LanguageWordEncouragement.suffix(for: cleanRun)), interfaceLocale: interfaceLocale)
        } else if let phrase = LanguageWordEncouragement.ordinary.randomElement() {
            enqueueInterfaceSpeech(interfaceLocale.text(phrase), interfaceLocale: interfaceLocale)
        }
    }

    /// Automatic progression waits for real utterance completion, including
    /// queued encouragement. Explicit replay/exit may still interrupt immediately.
    func waitUntilFinished() async {
        guard !queue.pending.isEmpty, !Task.isCancelled else { return }
        await withCheckedContinuation { continuation in
            completionWaiters.append(continuation)
        }
    }

    /// With the parents' encouragement messages off, a right answer's wait before the next word (Android
    /// WriteScreen.afterRightAnswerWords with GameSpeech's AfterSpeech, commits 00bbc0a and 5dd4fbc): until
    /// the words said for the answer (`saidWords`) were said, then a breath, as LanguageRightAnswerPause
    /// counts it from `answeredAt`. Returns early when the task is cancelled.
    func waitAfterRightAnswer(answeredAt: Date, saidWords: Bool) async {
        let longest = answeredAt.addingTimeInterval(LanguageRightAnswerPause.longest)
        if saidWords {
            while isSpeaking && Date() < longest {
                do {
                    try await Task.sleep(nanoseconds: 50_000_000)
                } catch {
                    return
                }
            }
        }
        let elapsed = Date().timeIntervalSince(answeredAt)
        let seconds = saidWords
            ? LanguageRightAnswerPause.secondsLeft(wordsEndedAfter: elapsed)
            : max(0, LanguageRightAnswerPause.shortest - elapsed)
        guard seconds > 0, !Task.isCancelled else { return }
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    func stop() {
        // Clear identities before stop: delayed cancellation callbacks for the
        // previous queue must never finish a newer queue or its waiting task.
        queue.cancelAll()
        speaker.stopSpeaking()
        resumeCompletionWaiters()
    }

    private func enqueue(_ utterance: AVSpeechUtterance, languageTag: String) {
        queue.enqueue(ObjectIdentifier(utterance))
        speaker.speak(utterance, languageTag: languageTag)
    }

    private func finished(_ id: ObjectIdentifier) {
        guard queue.finish(id) else { return }
        resumeCompletionWaiters()
    }

    private func resumeCompletionWaiters() {
        let pending = completionWaiters
        completionWaiters.removeAll()
        for continuation in pending { continuation.resume() }
    }
}
