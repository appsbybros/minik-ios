import Foundation

// Android catchgame/GameSpeech.kt (f322517, with 5dd4fbc's breath after the words): what the games say,
// decided in plain Swift (CatchGameSpeechTests). The owner's notes of 2026-12-15:
// - an instruction that stays the same is said in full once, then only what is asked (the number, the shape...);
// - with the parents' "encouragement messages" off, a right answer says only what was chosen;
// - a child who learns English hears the numbers and shapes in English.
// And of 2026-12-22 (Android 1.25.8): a child who learns Hebrew on an English screen hears the explanations in
// English, and only what is taught in Hebrew (CatchGameVoice.explainsInScreenLanguage).

/// Which instructions were already said in full (Android InstructionMemory). `sayFull` is true for the first
/// question after entering a game and whenever the task changes (another level or another kind of question);
/// then only the asked item is said. A game whose stages take turns gives each stage its own `channel`, so
/// taking turns is not a change. The speaker button always says everything, without asking this.
final class CatchInstructionMemory {
    private var last: [String: String] = [:]

    /// True when `task` (for example "2|listenNumber") is new on `channel`; it is then remembered.
    func sayFull(_ task: String, channel: String = "") -> Bool {
        let previous = last[channel]
        last[channel] = task
        return previous != task
    }

    /// After a break (a level's end panel, "continue or start over"), the next question says it all again.
    func forget() {
        last.removeAll()
    }
}

/// Goes on (`then`) once (Android AfterSpeech): when `spoken()` reports that the words just queued were said,
/// but not before `minMs` from the start (so a short word still leaves the usual pause), and not before `gapMs`
/// of quiet after the words (5dd4fbc: the next word must not sound glued to them), or after `maxMs` if the
/// voice never reports it. `schedule` runs a block after a delay on the screen's thread; `now` is the clock
/// in milliseconds.
final class CatchAfterSpeech {
    private let schedule: (Int64, @escaping () -> Void) -> Void
    private let now: () -> Int64
    private let minMs: Int64
    private let gapMs: Int64
    private let then: () -> Void
    private let start: Int64
    private var done = false

    init(
        schedule: @escaping (Int64, @escaping () -> Void) -> Void,
        now: @escaping () -> Int64,
        minMs: Int64,
        maxMs: Int64,
        gapMs: Int64 = 0,
        then: @escaping () -> Void
    ) {
        self.schedule = schedule
        self.now = now
        self.minMs = minMs
        self.gapMs = gapMs
        self.then = then
        self.start = now()
        // Held by the scheduler (strongly), so a wait nobody keeps still goes on after the longest wait.
        schedule(max(minMs, maxMs)) { self.go() }
    }

    /// The words were said (call on the screen's thread).
    func spoken() {
        let left = max(minMs - (now() - start), gapMs)
        if left > 0 {
            schedule(left) { self.go() }
        } else {
            go()
        }
    }

    /// Stops waiting: `then` will not run (the screen closed, or something else moved on).
    func cancel() {
        done = true
    }

    private func go() {
        if done { return }
        done = true
        then()
    }
}

/// The language of the letters, numbers and shapes the games say (Android GameVoice).
enum CatchGameVoice {
    /// The child learns Hebrew (the letters, words and numbers are Hebrew); otherwise English.
    static func learnsHebrew(englishOnly: Bool, learnedLanguage: String?) -> Bool {
        guard !englishOnly, let learnedLanguage else { return false }
        let code = learnedLanguage.split(separator: "-").first.map { String($0).lowercased() } ?? ""
        return code == "he" || code == "iw"
    }

    /// The voice of Hebrew (when `hebrew`) or English: the child's learned language's own tag (`learned`) when it
    /// is that language (en-GB stays en-GB), otherwise he-IL or en-US.
    static func voiceTag(hebrew: Bool, learned: String?) -> String {
        let wanted: Set<String> = hebrew ? ["he", "iw"] : ["en"]
        if let learned {
            let code = learned.replacingOccurrences(of: "_", with: "-").split(separator: "-").first.map { String($0).lowercased() } ?? ""
            if wanted.contains(code) { return learned.replacingOccurrences(of: "_", with: "-") }
        }
        return hebrew ? "he-IL" : "en-US"
    }

    /// What a game says, in the language the child learns ("באנגלית כל משחק מדבר אנגלית", the owner,
    /// 2026-12-15): the strings' language and the voice. The screen keeps its own language.
    struct Spoken: Equatable {
        let hebrew: Bool
        let strings: InterfaceLocaleID
        let voiceTag: String
    }

    static func spoken(englishOnly: Bool, learnedLanguage: String?, learned: String?) -> Spoken {
        let hebrew = learnsHebrew(englishOnly: englishOnly, learnedLanguage: learnedLanguage)
        return Spoken(hebrew: hebrew, strings: hebrew ? .hebrew : .english, voiceTag: voiceTag(hebrew: hebrew, learned: learned))
    }

    /// Whether a game explains (its instructions, the order, prices, hints and praise) in the screen's language
    /// rather than the learned one (Android GameVoice.explainsInScreenLanguage, 1.25.8): for a child who learns
    /// Hebrew on a screen in another language. The owner, 2026-12-22, of Catch the Shapes and the Toy Store on an
    /// English screen: "אם זה הסבר זה צריך להיות באנגלית"; only what is taught stays Hebrew (the shape's name, the
    /// number, the toys counted into the basket, a coin's value). A child who learns English hears English on any
    /// screen (2026-12-15), and a child who learns Hebrew on a Hebrew screen hears only Hebrew.
    static func explainsInScreenLanguage(learnsHebrew: Bool, screen: InterfaceLocaleID) -> Bool {
        learnsHebrew && screen != .hebrew
    }
}
