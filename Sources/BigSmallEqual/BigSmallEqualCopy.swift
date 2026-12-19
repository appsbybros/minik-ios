import Foundation

// Android res/values*/big_small_equal_strings.xml and BigSmallEqualFragment.instructionText (81a1d4d, the voice
// rounds d626b07 and 4c7c1b2). The catalogue keys are identifiers ("bigSmallEqual.drag"), one-line entries
// after "Math Cards / Facts Table" in both catalogues.

/// The game's texts in one interface language.
struct BigSmallEqualCopy {
    let locale: InterfaceLocaleID

    var title: String { locale.text("bigSmallEqual.title") }
    /// The menu card's label (two lines, as on Android: "Big · Small ·\nEqual").
    var menu: String { locale.text("bigSmallEqual.menu") }
    /// The instruction under the title, and the second sentence the speaker says.
    var drag: String { locale.text("bigSmallEqual.drag") }
    var level1: String { locale.text("bigSmallEqual.level1") }
    var level2: String { locale.text("bigSmallEqual.level2") }
    var level3: String { locale.text("bigSmallEqual.level3") }
    var mixed: String { locale.text("bigSmallEqual.mixed") }
    /// The level-up window's message after the end video.
    var finished: String { locale.text("bigSmallEqual.finished") }
    var hearInstructions: String { locale.text("bigSmallEqual.hear") }
    var skip: String { locale.text("Skip") }
    var close: String { locale.text("Close") }

    /// "3 of 8 right answers to the next level" (the star pill, for VoiceOver).
    func progress(_ correct: Int, _ total: Int) -> String { locale.text("bigSmallEqual.progress \(correct) \(total)") }
    /// "Left: 3. Right: 5." (the squares, for VoiceOver).
    func squares(_ left: Int, _ right: Int) -> String { locale.text("bigSmallEqual.squares \(left) \(right)") }

    /// The sign buttons' names: "Less than", "Equal to", "Greater than".
    func name(of sign: BigSmallEqualSign) -> String {
        switch sign {
        case .less: return locale.text("bigSmallEqual.less")
        case .equal: return locale.text("bigSmallEqual.equal")
        case .greater: return locale.text("bigSmallEqual.greater")
        }
    }

    /// What the stage compares: level 1, 2, 3, or the mix after them.
    func stageSentence(_ stage: Int) -> String {
        switch stage {
        case 1: return level1
        case 2: return level2
        case 3: return level3
        default: return mixed
        }
    }

    /// What the speaker says (Android instructionText): what to compare, then where the sign goes, as one
    /// text (one recording per stage).
    func instruction(stage: Int) -> String {
        stageSentence(stage) + " " + drag
    }
}

/// What the game says, and in which language: the screen's language when a voice can say it, otherwise English
/// (Android TextToSpeechManager.getLocalOrFallbackString), as the Toy Store. Hebrew always has its voice (the
/// recorded Hila clips, then the system voice). Big · Small · Equal says only its instructions: no praise, no
/// numbers (Android speaks nothing else, with or without encouragement).
struct BigSmallEqualSpeech {
    let screen: InterfaceLocaleID
    let spoken: InterfaceLocaleID

    init(screen: InterfaceLocaleID) {
        self.screen = screen
        self.spoken = ToyStoreSpeech.spokenLocale(for: screen)
    }

    var spokenCopy: BigSmallEqualCopy { BigSmallEqualCopy(locale: spoken) }

    /// The stage's instruction, as the voice is given it.
    func spokenInstruction(stage: Int) -> String {
        spoken.spokenText(for: spokenCopy.instruction(stage: stage))
    }

    /// Every Hebrew text the game can say, exactly as it is said (the recorder's list): one per stage.
    static func allHebrewSpokenTexts() -> [String] {
        let copy = BigSmallEqualCopy(locale: .hebrew)
        return (1...BigSmallEqualRules.mixed).map { InterfaceLocaleID.hebrew.spokenText(for: copy.instruction(stage: $0)) }
    }

    /// The same four texts as the Hebrew catalogue spells them (BigSmallEqualCopyTests checks the catalogue
    /// still says this, so a changed text is noticed before its recording is missing).
    static let expectedHebrewSpokenTexts = [
        "השוו בין הכמויות. גררו את הסימן המתאים לריבוע האמצעי.",
        "עכשיו השוו בין המספרים. גררו את הסימן המתאים לריבוע האמצעי.",
        "עכשיו מספרים גדולים יותר. גררו את הסימן המתאים לריבוע האמצעי.",
        "עכשיו הכול ביחד! גררו את הסימן המתאים לריבוע האמצעי."
    ]
}
