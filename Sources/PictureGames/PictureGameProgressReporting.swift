import Foundation

/// What the picture games record, in the shapes of the other Language choice pages. Android scores them
/// as the First Letter Pictures page they are built on (WriteScreen.checkAnswer): every right tap is a
/// correct answer (1 to 5 points by the clean run, the streak goes on) and every wrong tap a wrong one
/// (minus one point, the streak and the clean run end).
///
/// The hub gives every answer to `recordLanguageAttempt(_:activity:)` with the game's LanguageActivityKind
/// (activity ids "language.rhymes", "language.opposites", "language.oddOneOut"), and
/// LanguageChoiceRewardMapper takes those ids and `skills` (docs/picture-games-ios-handoff.md), so
/// LanguageWordPracticeRewardService scores them as WriteScreen does.
enum PictureGameProgressReporting {
    static let activityFamily: ActivityFamily = .multipleChoice

    /// "language." + the LanguageActivityKind raw value (PictureGame's raw value).
    static func activityID(for game: PictureGame) -> ProgressActivityID {
        ProgressActivityID(rawValue: "language.\(game.rawValue)")
    }

    /// Hearing which words rhyme; finding a picture's opposite; finding the picture that does not belong.
    static func skillID(for game: PictureGame) -> SkillID {
        switch game {
        case .rhymes: return SkillID(rawValue: "language.rhymes")
        case .opposites: return SkillID(rawValue: "language.opposites")
        case .oddOneOut: return SkillID(rawValue: "language.oddOneOut")
        }
    }

    /// The three skills, for LanguageChoiceRewardMapper's list.
    static var skills: Set<SkillID> { Set(PictureGame.allCases.map { skillID(for: $0) }) }

    /// The three activity ids, for LanguageChoiceRewardMapper's routes.
    static var activityIDs: Set<String> { Set(PictureGame.allCases.map { activityID(for: $0).rawValue }) }

    static let curriculumStage = CurriculumStageID(rawValue: "language.pictureGames")

    /// What a card means: the game, the language and the picture ("pictureGame.rhymes.he.pic_coop"). The
    /// answer's id is the attempt's item id (MultipleChoicePresentation.usesExpectedSemanticProgressIdentity).
    static func contentItemID(game: PictureGame, language: PictureGameLanguage, picture: String) -> ContentItemID {
        ContentItemID(rawValue: "pictureGame.\(game.rawValue).\(language.code).\(picture)")
    }
}
