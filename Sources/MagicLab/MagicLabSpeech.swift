import Foundation

// What the Hebrew Magic Lab says, and when. Android magiclab/LabSpeech.kt and LabVoice.kt.
//
// On iOS the Hebrew is Hila's recordings (tools/hebrew-speech, the "magic lab" texts): a word or a sentence finds
// its clip by its text, a syllable's sound by its own key (LabSpeech.soundClipKey: מָה and מֶה both lose their
// points in HebrewRecordedSpeech.key). The spellings below are what the device's Hebrew voice is given when a clip
// is missing, as Android gives them to the phone's voice.

enum LabSpeech {
    /// Spellings that would read as another word (תָּה is "tea", זֶה...).
    private static let overrides: [String: String] = {
        let pairs: [(String, String)] = [
            ("תָּה", "תָּא"), ("פָּה", "פָּא"), ("שָׁה", "שָׁא"), ("זָה", "זָא"), ("נָה", "נָא"), ("גָּה", "גָּא"),
            ("תּוֹ", "טוֹ"),
            // A rafe פ with an a or e sound: פָה and פֶה could be read as פֹּה ("here") or פֶּה ("mouth").
            ("פָה", "פָא"), ("פֶה", "פֶא"),
        ]
        var map: [String: String] = [:]
        for (k, v) in pairs { map[LabNikud.normalize(k)] = LabNikud.normalize(v) }
        return map
    }()

    /// The sound of `syl`: a syllable alone ("מִ") is often read as the letter's name ("mem"), so each sound is
    /// spelled as a tiny pointed word that can only be read one way: the vowel's own letter is added (ה, י, ו) and
    /// letters are swapped for ones that sound the same where that is clearer (a rafe ב is a ו, a כּ is a ק, a rafe
    /// כ is a ח, a שׂ is a ס, an ע is an א). A shva is never said on its own (the plan: it has no one sound).
    static func syllable(_ syl: LabSyllable) -> String {
        var base: [Unicode.Scalar]
        switch syl.letter {
        case "\u{05D1}": base = syl.dagesh ? ["\u{05D1}", LabNikud.dagesh] : ["\u{05D5}"]
        case "\u{05DB}": base = syl.dagesh ? ["\u{05E7}"] : ["\u{05D7}"]
        case "\u{05E4}": base = syl.dagesh ? ["\u{05E4}", LabNikud.dagesh] : ["\u{05E4}"]
        case "\u{05E9}": base = syl.dot == LabNikud.sinDot ? ["\u{05E1}"] : ["\u{05E9}", LabNikud.shinDot]
        case "\u{05E2}": base = ["\u{05D0}"]
        case "\u{05D3}", "\u{05D2}", "\u{05EA}": base = [syl.letter, LabNikud.dagesh]
        default: base = [syl.letter]
        }
        switch syl.vowel {
        case .a: base += [LabNikud.kamatz, "\u{05D4}"]
        case .i: base += [LabNikud.hirik, "\u{05D9}"]
        case .o: base += ["\u{05D5}", LabNikud.holam]
        case .e: base += [LabNikud.segol, "\u{05D4}"]
        case .u: base += ["\u{05D5}", LabNikud.dagesh]
        }
        let normal = LabNikud.normalize(LabNikud.string(base))
        return overrides[normal] ?? normal
    }

    /// The sound of a pointed syllable as written ("מִ", "דּוֹ"); nil when it has no vowel.
    static func syllable(_ text: String) -> String? {
        LabNikud.firstSyllable(text).map { syllable($0) }
    }

    // MARK: Hila's syllable clips

    private static let markNames: [Unicode.Scalar: String] = [
        LabNikud.shva: "shva", LabNikud.hirik: "hirik", LabNikud.tsere: "tsere", LabNikud.segol: "segol",
        LabNikud.patach: "patach", LabNikud.kamatz: "kamatz", LabNikud.holam: "holam", LabNikud.kubutz: "kubutz",
        LabNikud.dagesh: "dagesh", LabNikud.shinDot: "shindot", LabNikud.sinDot: "sindot",
    ]

    /// The clip a sound's spelling is filed under: "magiclab sound " and the spelling with each point named
    /// ("מָה" -> "magiclab sound מ kamatz ה"). tools/hebrew-speech/magic_lab.py names them the same way.
    static func soundClipKey(_ spelling: String) -> String {
        var parts: [String] = []
        for scalar in LabNikud.normalize(spelling).unicodeScalars {
            if let name = markNames[scalar] {
                parts.append(name)
            } else {
                parts.append(String(Character(scalar)))
            }
        }
        return "magiclab sound " + parts.joined(separator: " ")
    }

    /// Every sound the lab can say (each letter of the lab, every vowel, with and without a dagesh, the shin and
    /// sin dots): a text said is a sound when it is one of these spellings.
    static let soundSpellings: Set<String> = {
        var set = Set<String>()
        for letter in soundLetters {
            for mark in LabMark.allCases {
                for dagesh in [false, true] {
                    var dots: [Unicode.Scalar?] = [nil]
                    if letter == "\u{05E9}" { dots = [LabNikud.shinDot, LabNikud.sinDot] }
                    for dot in dots {
                        set.insert(syllable(LabSyllable(letter: letter, mark: mark, dagesh: dagesh, dot: dot)))
                    }
                }
            }
        }
        return set
    }()

    /// The letters whose sounds the lab says: the first letters of its words, the potion letters and ב כ פ.
    static var soundLetters: [Unicode.Scalar] {
        var letters = LabContent.syllableWords.compactMap { $0.first?.letter }
        letters += Array(LabContent.potionLetters.unicodeScalars) + Array(LabContent.dageshLetters.unicodeScalars)
        return letters.distinctInOrder().sorted { $0.value < $1.value }
    }

    static func isSound(_ text: String) -> Bool { soundSpellings.contains(LabNikud.normalize(text)) }

    // MARK: The device voice's spellings (Android, for when a clip is missing)

    /// A word or a sentence: said as written (full nikud tells the voice how).
    static func word(_ pointed: String) -> String { pointed }

    /// Hebrew instructions are shown without nikud; the voice is given the words it misreads with their vowels, or
    /// respelled (Android: measured on a Pixel 6's Google voice, then checked by the owner's ear). Hila's recordings
    /// follow the same decisions (tools/hebrew-speech/magic_lab.py).
    static let imperatives: [(String, String)] = [
        ("עזרו", "עִזְרוּ"), ("בחרו", "בִּחְרוּ"), ("קראו", "קִרְאוּ"), ("הקשיבו", "הַקְשִׁיבוּ"), ("מצאו", "מִצְאוּ"),
        ("לחצו", "לִחְצוּ"), ("נסו", "נַסּוּ"), ("הראו", "הַרְאוּ"), ("סיימתם", "סִיַּמְתֶּם"),
        ("למדתם", "לְמַדְתֶּם"), ("עליתם", "עֲלִיתֶם"), ("ניצחתם", "נִצַּחְתֶּם"),
        ("למעבדת", "למעבדאת"), ("משתנה", "מִשְׁתַּנֶּה"), ("השווא", "השבא"), ("בצליל", "בַּצליל"),
        ("נתרגל", "נְתַרְגֵּל"), ("חולם", "חוֹלָם"), ("סגול", "סֶגּוֹל"), ("צירה", "צֵירֵה"), ("מיניק", "מִינִק"),
    ].map { ($0.0, LabNikud.normalize($0.1)) }

    /// Phrases: "ב, כ ו־פ" is "...and pe"; את השיקוי "a-shi-KUY"; the shin and sin part's name; "la-ot shin".
    private static let phrases: [(String, String)] = [
        ("ו־פ", LabNikud.normalize("וְ־פ")), ("את השיקוי", LabNikud.normalize("את הַשִׁקּוּי")),
        ("שׁ ימנית ושׂ שמאלית", LabNikud.normalize("שִׁין יְמָנִית וְסִין שְׂמָאלִית")),
        ("לאות ש ", LabNikud.normalize("לָאוֹת ש ")),
    ]

    private static func isHebrewLetter(_ c: Unicode.Scalar) -> Bool { (0x05D0 ... 0x05EA).contains(c.value) }

    static func hebrewInstruction(_ text: String) -> String {
        var out = phrases.reduce(text) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
        for (plain, pointed) in imperatives {
            out = replaceWord(plain, in: out) { hasAnd in
                guard hasAnd else { return pointed }
                // "and ...": וּ before ב ו מ פ, otherwise וְ; a plain ו before a respelling without nikud ("והשבא").
                let pointedScalars = Array(pointed.unicodeScalars)
                let and: String
                if !pointedScalars.contains(where: LabNikud.isMark) {
                    and = "ו"
                } else if let first = plain.unicodeScalars.first, "בומפ".unicodeScalars.contains(first) {
                    and = "וּ"
                } else {
                    and = "וְ"
                }
                // After "and" a ב ג ד כ פ ת loses its dagesh (וּבִחְרוּ).
                var word = pointedScalars
                if word.count > 1, "בגדכפת".unicodeScalars.contains(word[0]), word[1] == LabNikud.dagesh {
                    word.remove(at: 1)
                }
                return LabNikud.normalize(and) + LabNikud.string(word)
            }
        }
        return out
    }

    /// Replaces `plain` where it is a whole Hebrew word, or a whole word after ו ("and"); `replacement(hasAnd)`.
    private static func replaceWord(_ plain: String, in text: String, replacement: (Bool) -> String) -> String {
        let scalars = Array(text.unicodeScalars)
        let word = Array(plain.unicodeScalars)
        guard !word.isEmpty else { return text }
        var out: [Unicode.Scalar] = []
        var i = 0
        while i < scalars.count {
            var matched = false
            for hasAnd in [true, false] {
                let start = hasAnd ? i + 1 : i
                if hasAnd && scalars[i] != "\u{05D5}" { continue }
                guard start + word.count <= scalars.count, Array(scalars[start ..< start + word.count]) == word else { continue }
                let before = i > 0 && isHebrewLetter(scalars[i - 1])
                let afterIndex = start + word.count
                let after = afterIndex < scalars.count && isHebrewLetter(scalars[afterIndex])
                guard !before && !after else { continue }
                out.append(contentsOf: replacement(hasAnd).unicodeScalars)
                i = afterIndex
                matched = true
                break
            }
            if !matched {
                out.append(scalars[i])
                i += 1
            }
        }
        return LabNikud.string(out)
    }

    /// Hebrew words and sentences the child reads (fully pointed) that the voice still says wrong, and what it is
    /// given instead (whole words, compared with their marks in one order).
    private static let content: [String: String] = {
        let pairs: [(String, String)] = [
            ("מִינִיק", "מִינִק"), // the name as in English, "MI-nik" (לְמִינִיק was already right and stays)
            ("אוֹכֵל", "אוֹכֵאל"), // eats, "o-CHEL", not the food "O-chel"
            ("בַּכַּדּוּר", "בַּקָּדוּר"), // "ba-ka-DUR"
            ("קִיוִי", "kiwi"), // "KI-wi", not "ki-vi"
            ("טִירָה", "טִירָא"), // castle, "ti-RA", not "TI-ra"
        ]
        var map: [String: String] = [:]
        for (k, v) in pairs { map[LabNikud.normalize(k)] = v }
        return map
    }()

    /// A Hebrew word or sentence the child reads, as the device's voice is given it.
    static func hebrewContent(_ text: String) -> String {
        var out = ""
        var word: [Unicode.Scalar] = []
        func flush() {
            guard !word.isEmpty else { return }
            let w = LabNikud.string(word)
            out += content[LabNikud.normalize(w)] ?? w
            word.removeAll()
        }
        for c in text.unicodeScalars {
            if isHebrewLetter(c) || (0x0591 ... 0x05C7).contains(c.value) {
                word.append(c)
            } else {
                flush()
                out.unicodeScalars.append(c)
            }
        }
        flush()
        return out
    }
}

/// When the voice says a task's whole instruction. The owner (2026-12-14): hearing every instruction again and
/// again is tiresome; once or twice is enough, but in the big challenge, where the kinds of tasks are mixed, every
/// instruction should be said. So the full instruction is said on the first task after entering the lab (or after
/// a lesson, or when practice starts), and again when the kind of task changes: a kind the child has already heard
/// in this topic counts as no change. After that, only the sound or word itself is said (tasks with the sound), or
/// nothing (reading alone). Where kinds are mixed the full instruction is said every time. The speaker says it all.
final class LabInstructionMemory<Topic: Hashable, Instruction: Hashable> {
    private var topic: Topic?
    private var heard = Set<Instruction>()

    /// Forget what was heard (entering the lab, a lesson, starting practice).
    func reset() {
        topic = nil
        heard.removeAll()
    }

    /// True when the instruction is said in full as it appears (`mixed`: kinds of tasks are mixed).
    func sayFull(topic t: Topic, instruction: Instruction, mixed: Bool) -> Bool {
        if mixed { return true }
        if t != topic {
            topic = t
            heard.removeAll()
        }
        return heard.insert(instruction).inserted
    }
}

typealias InstructionMemory = LabInstructionMemory<LabTopic, LabInstruction>

extension LabInstructionMemory where Topic == LabTopic, Instruction == LabInstruction {
    func sayFull(_ t: LabTask, mixed: Bool) -> Bool {
        sayFull(topic: t.topic, instruction: t.instruction, mixed: mixed || t.topic == .challenge)
    }
}

/// What the voice says when a task appears, or when the speaker is pressed.
struct TaskSpeech: Hashable, Sendable {
    let instruction: Bool
    let sound: String?

    /// `full`: the instruction is said in full (InstructionMemory). The target's sound is said by itself only on
    /// tasks with the sound; reading alone, the speaker gives it as a hint. The speaker always says both.
    static func of(_ t: LabTask, full: Bool, byButton: Bool) -> TaskSpeech {
        if byButton { return TaskSpeech(instruction: true, sound: t.targetSay) }
        return TaskSpeech(instruction: full, sound: t.guided ? t.targetSay : nil)
    }
}

enum LabVoice {
    /// What Minik says at the end of a unit: "Well done! You finished a unit!" and what comes next. Without the
    /// narrator's encouragement (the parent's setting) only what comes next is said; the panel still shows both.
    static func unitSpeech(encourage: Bool, wellDone: String, next: String?) -> String {
        [encourage ? wellDone : nil, next].compactMap { $0 }.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .joined(separator: " ")
    }

    /// Longest wait (seconds) for the voice to say `text` (it may be missing on a device): the game must go on.
    static func maxSpeechSeconds(_ text: String) -> TimeInterval { (2600 + 95 * Double(text.utf16.count)) / 1000 }
}

/// Runs its action once, when every one of its parts is done, in any order (each part counts once). After an answer
/// the next task waits for both the answer's animation and the voice saying what belongs to the answer, so speech
/// never runs into the next question (the owner, 2026-12-14).
final class WhenAllDone {
    private var left: Set<String>
    private var fired = false
    private let action: () -> Void

    var isDone: Bool { fired }

    init(_ parts: [String], action: @escaping () -> Void) {
        left = Set(parts)
        self.action = action
        if left.isEmpty {
            fired = true
            action()
        }
    }

    func done(_ part: String) {
        guard !fired, left.remove(part) != nil, left.isEmpty else { return }
        fired = true
        action()
    }

    /// Never runs (the screen moved on).
    func cancel() {
        fired = true
    }
}
