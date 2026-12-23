import Foundation

// What the hub needs to run the Magic Lab as Android's ButtonsMenuFragment, MagicLabFragment and
// MagicLabEnglishFragment do: the points and streak of each answer, the analytics names, and the answers
// Learning Progress records (wired later). See docs/magic-lab-ios-handoff.md.

/// One answer the child chose (a card or a bottle). Android scores each as the other Plus games do (scoreCorrect /
/// scoreWrong) and counts it in the day's outcomes (incDailyOutcome).
enum MagicLabAnswer: Hashable, Sendable {
    case correct
    case incorrect
}

/// Android MagicLabFragment.scoreCorrect / scoreWrong: a right answer is one point and one more in the streak (and
/// the best streak); a wrong one ends the streak and costs no point ("no points lost, no limit on tries").
enum MagicLabRewardMapper {
    static func rewardEvent(
        sourceEventID: UUID,
        product: ProductVariant,
        answer: MagicLabAnswer,
        occurredAt: Date
    ) -> RewardEvent? {
        guard product == .minikPlus || product == .minikPlusEnglish else { return nil }
        return RewardEvent(
            id: sourceEventID,
            sourceActivityEventID: sourceEventID,
            scope: RewardScope(ownerID: .localDefault, product: product),
            reason: answer == .correct ? .correctAnswer : .incorrectAnswer,
            occurredAt: occurredAt
        )
    }
}

extension RewardPolicy {
    /// MagicLabFragment: +1 point and +1 streak for a right answer; a wrong one resets the streak without taking a
    /// point.
    static var androidMagicLabReference: RewardPolicy {
        RewardPolicy(rules: [
            .correctAnswer: RewardRule(pointsDelta: 1, streakEffect: .increment),
            .incorrectAnswer: RewardRule(pointsDelta: 0, streakEffect: .reset)
        ])!
    }
}

/// The names Android's PracticeAnalytics sends for the game (PracticeKind.MAGIC_LAB, both courses), for the day iOS
/// has analytics: "minik_practice_selected" when the menu card is tapped and "minik_practice_opened" when the lab
/// opens, each with practice_mode and screen MAGIC_LAB.
enum MagicLabAnalytics {
    static let selectedEvent = "minik_practice_selected"
    static let openedEvent = "minik_practice_opened"
    static let practiceMode = "MAGIC_LAB"
    static let screen = "MAGIC_LAB"
}

// MARK: Learning Progress

/// One answer for the learning record, as Android's LearningAnswer (progress/LearningModel.kt) holds it, with its
/// keys as Android writes them: game "magic_lab", areas "reading" / "letters" / "english", skills "vowels",
/// "dagesh", "shva", "shin_sin", "read_words", "read_sentences", "upper_lower", "letter_by_ear".
struct MagicLabLearningAnswer: Hashable, Sendable {
    let game: String
    let areas: [String]
    let skill: String
    let item: String
    let right: Bool
    let firstTry: Bool
    let helped: Bool
    let lang: String
    /// What was chosen when it was wrong (nil when right).
    let chosen: String?
    let level: Int
}

enum MagicLabLearning {
    static let game = "magic_lab"

    enum Skill {
        static let vowels = "vowels"
        static let dagesh = "dagesh"
        static let shva = "shva"
        static let shinSin = "shin_sin"
        static let readWords = "read_words"
        static let readSentences = "read_sentences"
        static let upperLower = "upper_lower"
        static let letterByEar = "letter_by_ear"
    }

    enum Area {
        static let letters = "letters"
        static let reading = "reading"
        static let english = "english"
    }

    // MARK: The Hebrew lab (Android LearningAnswers.labAnswer)

    /// Option `option` of `task` chosen. A guided task (the sound said) counts as helped.
    static func hebrew(_ task: LabTask, option: Int, firstTry: Bool, helped: Bool, level: Int) -> MagicLabLearningAnswer? {
        guard task.options.indices.contains(option), let (skill, item) = hebrewSkill(task) else { return nil }
        let right = task.correct.contains(option)
        let chosen: String?
        if right {
            chosen = nil
        } else if skill == Skill.vowels {
            chosen = vowelOf(task, option)
        } else {
            chosen = task.options[option].picture ?? task.options[option].text
        }
        return MagicLabLearningAnswer(
            game: game, areas: [Area.reading], skill: skill, item: item, right: right, firstTry: firstTry,
            helped: helped || task.guided, lang: "he", chosen: chosen, level: level
        )
    }

    /// The lab's skill and item: a vowel (by its sound), the dagesh, the shva, shin and sin, words or sentences.
    static func hebrewSkill(_ task: LabTask) -> (String, String)? {
        if task.kind == .sentencePicture { return (Skill.readSentences, Skill.readSentences) }
        if task.topic == .dagesh || task.kind == .dageshPotion || task.kind == .soundSyllable || task.kind == .pictureSyllable {
            return (Skill.dagesh, Skill.dagesh)
        }
        if task.topic == .shva || task.kind == .findShva || task.kind == .chunksPicture { return (Skill.shva, Skill.shva) }
        if task.topic == .shin { return (Skill.shinSin, Skill.shinSin) }
        if task.kind == .soundPicture || task.kind == .potion {
            guard let vowel = vowelOf(task, task.answer) else { return nil }
            return (Skill.vowels, vowel)
        }
        if task.kind == .wordPicture { return (Skill.readWords, Skill.readWords) }
        return nil
    }

    /// The vowel heard in option `index` of a vowel task ("a", "i", "o", "e", "u"), or nil.
    static func vowelOf(_ task: LabTask, _ index: Int) -> String? {
        guard task.options.indices.contains(index) else { return nil }
        let option = task.options[index]
        let vowel: LabVowel?
        switch task.kind {
        case .potion:
            vowel = task.made(option)?.vowel
        case .soundPicture:
            if let picture = option.picture {
                vowel = LabContent.words.first { $0.picture == picture }?.first?.vowel
                    ?? (task.correct.contains(index) ? LabNikud.firstSyllable(task.target)?.vowel : nil)
            } else {
                vowel = task.correct.contains(index) ? LabNikud.firstSyllable(task.target)?.vowel : nil
            }
        default:
            vowel = nil
        }
        return vowel?.name.lowercased()
    }

    /// The topic a Learning Progress suggestion practises (Android MagicLabFragment.focusTopic): a vowel by its key,
    /// the dagesh, the shva, the shin and sin dots, words or sentences. Only a topic the child has reached is opened;
    /// such a round counts its tasks only and never saves.
    static func focusTopic(skill: String, item: String?) -> LabTopic? {
        switch skill {
        case Skill.vowels: return LabTopic.allCases.first { $0.vowel != nil && $0.key == item }
        case Skill.dagesh: return .dagesh
        case Skill.shva: return .shva
        case Skill.shinSin: return .shin
        case Skill.readWords: return .words
        case Skill.readSentences: return .sentences
        default: return nil
        }
    }

    // MARK: The English lab (Android EnglishLabAnswers)

    /// In the Hebrew apps every answer goes to the English card; in the English-only apps the letters' tasks go to
    /// Letters and the rest to Reading (LearningAnswers.languageArea).
    static func english(_ task: EnTask, option: Int, firstTry: Bool, helped: Bool, englishOnly: Bool) -> MagicLabLearningAnswer? {
        guard task.options.indices.contains(option) else { return nil }
        let right = task.correct.contains(option)
        let (area, skill, item) = englishSkill(task)
        let o = task.options[option]
        return MagicLabLearningAnswer(
            game: game, areas: [englishOnly ? area : Area.english], skill: skill, item: item, right: right,
            firstTry: firstTry, helped: helped || task.guided, lang: "en", chosen: right ? nil : (o.picture ?? o.text),
            level: task.stage
        )
    }

    /// The area, skill and item of a task: a letter (its two forms or its sound), a vowel, words or sentences.
    static func englishSkill(_ task: EnTask) -> (String, String, String) {
        let item = task.key.firstIndex(of: ":").map { String(task.key[task.key.index(after: $0)...]) } ?? task.key
        let words = (Area.reading, Skill.readWords, Skill.readWords)
        switch task.source {
        case .letterCase: return (Area.letters, Skill.upperLower, item.lowercased())
        case .letterSounds, .beginning, .ending: return (Area.letters, Skill.letterByEar, item.lowercased())
        // A short vowel as a letter heard (the parents' screen names VOWELS by the Hebrew vowel signs).
        case .shortVowels: return (Area.letters, Skill.letterByEar, item)
        case .digraphs: return task.kind == .wordPicture ? words : (Area.letters, Skill.letterByEar, item)
        case .sentences: return (Area.reading, Skill.readSentences, Skill.readSentences)
        default: return words
        }
    }
}
