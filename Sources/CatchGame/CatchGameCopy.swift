import Foundation

// The flying-Minik games' texts (Android values*/catch_games_strings.xml, keys catchGame.* in both string catalogs)
// and what the games say (Android CatchGameFragment's speech, f322517 with c7c35fc's one Hebrew sentence).

/// The texts of the screen in `locale`.
struct CatchGameCopy {
    let locale: InterfaceLocaleID

    func title(_ mode: CatchMode) -> String {
        switch mode {
        case .hebrewLetters, .englishLetters: return locale.text("catchGame.lettersTitle")
        case .hebrewForms: return locale.text("catchGame.formsHeTitle")
        case .englishForms: return locale.text("catchGame.formsEnTitle")
        case .numbers: return locale.text("catchGame.numbersTitle")
        case .shapes: return locale.text("catchGame.shapesTitle")
        }
    }

    /// The hub card's label (two lines), for the menu (docs/catch-games-ios-handoff.md).
    func menuLabel(_ mode: CatchMode) -> String {
        switch mode {
        case .hebrewLetters, .englishLetters: return locale.text("catchGame.lettersMenu")
        case .hebrewForms: return locale.text("catchGame.formsHeMenu")
        case .englishForms: return locale.text("catchGame.formsEnMenu")
        case .numbers: return locale.text("catchGame.numbersMenu")
        case .shapes: return locale.text("catchGame.shapesMenu")
        }
    }

    func instruction(_ instruction: CatchInstruction) -> String {
        switch instruction {
        case .listenLetter: return locale.text("catchGame.listenLetter")
        case .listenCursive: return locale.text("catchGame.listenCursive")
        case .listenLower: return locale.text("catchGame.listenLower")
        case .meetCursive: return locale.text("catchGame.meetCursive")
        case .meetLower: return locale.text("catchGame.meetLower")
        case .findCursive: return locale.text("catchGame.findCursive")
        case .findPrint: return locale.text("catchGame.findPrint")
        case .findLower: return locale.text("catchGame.findLower")
        case .findUpper: return locale.text("catchGame.findUpper")
        case .listenNumber: return locale.text("catchGame.listenNumber")
        case .countNumber: return locale.text("catchGame.countNumber")
        case .listenShape: return locale.text("catchGame.listenShape")
        }
    }

    /// What the bubble shows behind the opening panel, before the first task (Android defaultInstructionRes).
    static func defaultInstruction(_ mode: CatchMode) -> CatchInstruction {
        switch mode {
        case .hebrewLetters, .englishLetters: return .listenLetter
        case .hebrewForms: return .findCursive
        case .englishForms: return .findLower
        case .numbers: return .listenNumber
        case .shapes: return .listenShape
        }
    }

    func shapeName(_ id: String) -> String {
        switch id {
        case "circle": return locale.text("catchGame.shapeCircle")
        case "square": return locale.text("catchGame.shapeSquare")
        case "triangle": return locale.text("catchGame.shapeTriangle")
        case "star": return locale.text("catchGame.shapeStar")
        case "heart": return locale.text("catchGame.shapeHeart")
        case "rectangle": return locale.text("catchGame.shapeRectangle")
        case "oval": return locale.text("catchGame.shapeOval")
        case "rhombus": return locale.text("catchGame.shapeRhombus")
        case "pentagon": return locale.text("catchGame.shapePentagon")
        case "trapezoid": return locale.text("catchGame.shapeTrapezoid")
        default: return locale.text("catchGame.shapeHexagon")
        }
    }

    /// "Find the circle!" (only spoken).
    func sayShape(_ id: String) -> String {
        switch id {
        case "circle": return locale.text("catchGame.sayShapeCircle")
        case "square": return locale.text("catchGame.sayShapeSquare")
        case "triangle": return locale.text("catchGame.sayShapeTriangle")
        case "star": return locale.text("catchGame.sayShapeStar")
        case "heart": return locale.text("catchGame.sayShapeHeart")
        case "rectangle": return locale.text("catchGame.sayShapeRectangle")
        case "oval": return locale.text("catchGame.sayShapeOval")
        case "rhombus": return locale.text("catchGame.sayShapeRhombus")
        case "pentagon": return locale.text("catchGame.sayShapePentagon")
        case "trapezoid": return locale.text("catchGame.sayShapeTrapezoid")
        default: return locale.text("catchGame.sayShapeHexagon")
        }
    }

    var sayFindLetter: String { locale.text("catchGame.sayFindLetter") }
    var sayFindCursive: String { locale.text("catchGame.sayFindCursive") }
    var sayFindLower: String { locale.text("catchGame.sayFindLower") }

    func sayFindNumber(_ number: String) -> String {
        locale.text("catchGame.sayFindNumber \(number)")
    }

    /// "Find the number" / "Find the shape" alone: a child who learns Hebrew on another screen hears this in the
    /// screen's language, then the number or the shape's name in Hebrew (Android 1.25.8).
    var sayFindTheNumber: String { locale.text("catchGame.sayFindTheNumber") }
    var sayFindTheShape: String { locale.text("catchGame.sayFindTheShape") }

    var tryAgain: String { locale.text("catchGame.tryAgain") }
    var tryAlmost: String { locale.text("catchGame.tryAlmost") }

    func levelDone(_ level: String) -> String {
        locale.text("catchGame.levelDone \(level)")
    }

    var allDone: String { locale.text("catchGame.allDone") }
    var welcomeBack: String { locale.text("catchGame.welcomeBack") }

    func continueLevel(_ level: Int) -> String {
        locale.text("catchGame.continueLevel \(level)")
    }

    var startOver: String { locale.text("catchGame.startOver") }
    var nextLevel: String { locale.text("catchGame.nextLevel") }
    var playAgain: String { locale.text("catchGame.playAgain") }
    var chooseLevel: String { locale.text("catchGame.chooseLevel") }
    /// A Learning Progress focused round's end (Android lp_focus_done, Learning Progress's own text).
    var focusDone: String { locale.text("learningProgress.focus_done") }

    func level(_ level: Int) -> String {
        locale.text("catchGame.level \(level)")
    }

    func progress(level: Int, done: Int, tasks: Int) -> String {
        locale.text("catchGame.progress \(level) \(done) \(tasks)")
    }

    var hearAgain: String { locale.text("catchGame.hearAgain") }
    var close: String { locale.text("Close") }

    func flyer(_ item: String) -> String {
        locale.text("catchGame.flyer \(item)")
    }

    func inCursive(_ letter: String) -> String {
        locale.text("catchGame.inCursive \(letter)")
    }

    /// Android excellent, great, awesome, correct (the app's own praise words).
    func praise(_ index: Int) -> String {
        switch ((index % 4) + 4) % 4 {
        case 0: return locale.text("Excellent!")
        case 1: return locale.text("Fantastic!")
        case 2: return locale.text("Awesome!")
        default: return locale.text("Correct")
        }
    }

    /// What VoiceOver says for a card: the letter (and its form), the number, or the shape's name.
    func itemName(_ item: CatchItem) -> String {
        switch item.glyph {
        case .shape: return shapeName(item.id)
        case .cursive: return inCursive(item.text)
        default: return item.text
        }
    }
}

/// One utterance: its text and the voice's language tag.
struct CatchSpokenPart: Equatable {
    let text: String
    let languageTag: String
}

/// What the games say (Android CatchGameFragment's speech). The screen's sentences are in the screen's language, or
/// English when no voice can say it (Android speechContext); the letters in their own language; the numbers and
/// shapes in the language the child learns (the owner, 2026-12-15), but for a child who learns Hebrew on another
/// screen only the number or the shape's name, the instruction in the screen's language (2026-12-22, Android
/// 1.25.8). A Hebrew sentence and a Hebrew letter are one
/// sentence (c7c35fc: the pause between two utterances was too long for the owner).
struct CatchGameSpeech {
    let screen: InterfaceLocaleID
    let spoken: InterfaceLocaleID
    let learnsHebrew: Bool
    /// The child's learned language's own voice tag (en-GB stays en-GB), if known.
    let learnedVoiceTag: String?

    init(screen: InterfaceLocaleID, learnsHebrew: Bool, learnedVoiceTag: String? = nil) {
        self.screen = screen
        self.spoken = ToyStoreSpeech.spokenLocale(for: screen)
        self.learnsHebrew = learnsHebrew
        self.learnedVoiceTag = learnedVoiceTag
    }

    var spokenCopy: CatchGameCopy { CatchGameCopy(locale: spoken) }
    /// The numbers' and shapes' strings: Hebrew or English, as the child learns.
    var contentCopy: CatchGameCopy { CatchGameCopy(locale: learnsHebrew ? .hebrew : .english) }
    /// A child who learns Hebrew on another screen: the numbers' and shapes' instructions in the screen's language,
    /// only the number or the shape's name in Hebrew (the owner, 2026-12-22; Android 1.25.8).
    var explainsOnScreen: Bool { CatchGameVoice.explainsInScreenLanguage(learnsHebrew: learnsHebrew, screen: screen) }

    /// Invisible direction marks are never said (String(localized:) puts isolates around every value it fills in),
    /// so a sentence finds its recording.
    static func plain(_ text: String) -> String {
        let marks: Set<UInt32> = [0x200E, 0x200F, 0x202A, 0x202B, 0x202C, 0x202D, 0x202E, 0x2066, 0x2067, 0x2068, 0x2069]
        var scalars = String.UnicodeScalarView()
        for scalar in text.unicodeScalars where !marks.contains(scalar.value) {
            scalars.append(scalar)
        }
        return String(scalars)
    }

    private func voiceTag(hebrew: Bool) -> String {
        CatchGameVoice.voiceTag(hebrew: hebrew, learned: learnedVoiceTag)
    }

    private static func isHebrew(_ tag: String) -> Bool {
        let code = tag.split(separator: "-").first.map { String($0).lowercased() } ?? ""
        return code == "he" || code == "iw"
    }

    /// A screen sentence in the spoken language.
    func say(_ text: String) -> CatchSpokenPart {
        CatchSpokenPart(text: Self.plain(spoken.spokenText(for: text)), languageTag: spoken.rawValue)
    }

    /// A letter in its own language: a Hebrew final as "מ' סופית"; an English letter in lower case, which Apple's
    /// voices say as the bare letter name (a lone capital is "Capital M"; LearningSpeechLetterName).
    func letter(_ id: String, hebrew: Bool) -> CatchSpokenPart {
        let text = hebrew ? CatchRules.spokenLetter(id, hebrew: true) : LearningSpeechLetterName.spokenText(id.uppercased())
        return CatchSpokenPart(text: text, languageTag: voiceTag(hebrew: hebrew))
    }

    /// A number's or shape's words in the learned language's voice.
    func content(_ text: String) -> CatchSpokenPart {
        let said = learnsHebrew ? InterfaceLocaleID.hebrew.spokenText(for: text) : text
        return CatchSpokenPart(text: Self.plain(said), languageTag: voiceTag(hebrew: learnsHebrew))
    }

    /// A number in the learned language: Hebrew number words (the counting form), or the digits for English.
    func contentNumber(_ n: Int) -> String {
        learnsHebrew ? ToyStoreHebrewNumbers.counting(n) : String(n)
    }

    /// A number in the spoken screen language (the level-end sentence): Hebrew number words, otherwise the digits.
    func numberWord(_ n: Int) -> String {
        spoken == .hebrew ? ToyStoreHebrewNumbers.counting(n) : String(n)
    }

    /// A sentence ending in "the letter" and the letter: one Hebrew sentence when both are Hebrew, otherwise one after
    /// the other.
    func withLetter(_ sentence: String, _ id: String, hebrew: Bool) -> [CatchSpokenPart] {
        let said = say(sentence)
        let name = letter(id, hebrew: hebrew)
        if Self.isHebrew(said.languageTag) && Self.isHebrew(name.languageTag) {
            return [CatchSpokenPart(text: said.text + " " + name.text, languageTag: name.languageTag)]
        }
        return [said, name]
    }

    /// What the task says. `full`: the instruction with what is asked; otherwise only what is asked (the letter,
    /// the number or the shape's name), and nothing for a task that shows it at the top.
    func taskSpeech(_ t: CatchTask, full: Bool) -> [CatchSpokenPart] {
        let hebrewLetters = t.mode.hebrew
        switch t.mode.game {
        case .letters:
            return full ? withLetter(spokenCopy.sayFindLetter, t.target, hebrew: hebrewLetters) : [letter(t.target, hebrew: hebrewLetters)]
        case .numbers:
            if t.prompt == .count {
                if !full { return [] }
                return [explainsOnScreen ? say(spokenCopy.instruction(.countNumber)) : content(contentCopy.instruction(.countNumber))]
            }
            let number = contentNumber(Int(t.target) ?? 0)
            if !full { return [content(number)] }
            // "Find the number" in the screen's language, then the number in Hebrew (Android 1.25.8).
            return explainsOnScreen ? [say(spokenCopy.sayFindTheNumber), content(number)] : [content(contentCopy.sayFindNumber(number))]
        case .shapes:
            let name = content(contentCopy.shapeName(t.target))
            if !full { return [name] }
            // "Find the shape" in the screen's language, then the shape's name in Hebrew (Android 1.25.8).
            return explainsOnScreen ? [say(spokenCopy.sayFindTheShape), name] : [content(contentCopy.sayShape(t.target))]
        case .forms:
            switch t.prompt {
            case .meet:
                let said = letter(t.target, hebrew: hebrewLetters)
                return full ? [said, say(spokenCopy.instruction(CatchInstruction.of(t)))] : [said]
            case .byEar:
                if !full { return [letter(t.target, hebrew: hebrewLetters)] }
                let sentence = hebrewLetters ? spokenCopy.sayFindCursive : spokenCopy.sayFindLower
                return withLetter(sentence, t.target, hebrew: hebrewLetters)
            default:
                return full ? [say(spokenCopy.instruction(CatchInstruction.of(t)))] : []
            }
        }
    }

    /// What was found, said again: the letter's name, the number, or the shape.
    func found(_ t: CatchTask) -> CatchSpokenPart {
        switch t.mode.game {
        case .letters, .forms: return letter(t.target, hebrew: t.mode.hebrew)
        case .numbers: return content(contentNumber(Int(t.target) ?? 0))
        case .shapes: return content(contentCopy.shapeName(t.target))
        }
    }

    /// "Excellent!" (praise word `pick`) and what was found; with the parents' encouragement messages off, only
    /// what was found (the owner, 2026-12-15).
    func praise(_ t: CatchTask, encouragement: Bool, pick: Int) -> [CatchSpokenPart] {
        encouragement ? [say(spokenCopy.praise(pick)), found(t)] : [found(t)]
    }

    /// A wrong Minik: a kind word (the two take turns), and what to find again when it was only said.
    func tryAgain(_ t: CatchTask, index: Int) -> [CatchSpokenPart] {
        let words = say(index % 2 == 0 ? spokenCopy.tryAgain : spokenCopy.tryAlmost)
        let again = t.prompt == .byEar || t.mode.game == .shapes ? taskSpeech(t, full: false) : []
        return [words] + again
    }

    func levelEnd(_ finishedLevel: Int) -> [CatchSpokenPart] {
        let text = finishedLevel >= CatchRules.maxLevel ? spokenCopy.allDone : spokenCopy.levelDone(numberWord(finishedLevel))
        return [say(text)]
    }

    func welcomeBack() -> [CatchSpokenPart] {
        [say(spokenCopy.welcomeBack)]
    }

    func focusDone() -> [CatchSpokenPart] {
        [say(spokenCopy.focusDone)]
    }

    /// The written instructions that are also said (the forms' tasks that show a card or both forms, and counting);
    /// the others are only shown, the letter, number or shape being said instead.
    static let spokenInstructions: [CatchInstruction] = [
        .meetCursive, .meetLower, .findCursive, .findPrint, .findLower, .findUpper, .countNumber
    ]

    /// Every Hebrew text the four games can say, for the recordings (tools/hebrew-speech) and the tests: each
    /// letter in its sentences (one sentence per letter), the numbers 1 to 99 in theirs, the shapes, the
    /// instructions said aloud, the kind words, the praise and the panels.
    static func allHebrewSpokenTexts() -> [String] {
        let copy = CatchGameCopy(locale: .hebrew)
        var texts: [String] = []
        for id in CatchRules.hebrewAll {
            let name = CatchRules.spokenLetter(id, hebrew: true)
            texts.append(copy.sayFindLetter + " " + name)
            texts.append(copy.sayFindCursive + " " + name)
            texts.append(name)
        }
        // A Hebrew screen with English letters: the sentence, then the English letter.
        texts.append(copy.sayFindLetter)
        texts.append(copy.sayFindLower)
        for instruction in spokenInstructions {
            texts.append(copy.instruction(instruction))
        }
        for n in 1...99 {
            let word = ToyStoreHebrewNumbers.counting(n)
            texts.append(copy.sayFindNumber(word))
            texts.append(word)
        }
        for id in CatchRules.shapes {
            texts.append(copy.sayShape(id))
            texts.append(copy.shapeName(id))
        }
        texts.append(copy.tryAgain)
        texts.append(copy.tryAlmost)
        for i in 0..<4 {
            texts.append(copy.praise(i))
        }
        for level in CatchRules.minLevel..<CatchRules.maxLevel {
            texts.append(copy.levelDone(ToyStoreHebrewNumbers.counting(level)))
        }
        texts.append(copy.allDone)
        texts.append(copy.welcomeBack)
        // Recorded with Learning Progress's texts (tools/hebrew-speech PHRASE_KEYS "learning progress").
        texts.append(copy.focusDone)
        var seen = Set<String>()
        return texts.map { plain(InterfaceLocaleID.hebrew.spokenText(for: $0)) }.filter { seen.insert($0).inserted }
    }
}
