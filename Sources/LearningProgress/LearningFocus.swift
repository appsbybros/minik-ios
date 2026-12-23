import Foundation

/// A focused round, asked for by a Practice button of Learning Progress (Android progress/LearningFocus.kt, a560ac0):
/// the `skill` and its `items` (one, or the two the games saw mixed up) in `game`, and for Catch the Letters the
/// letters the child already knows well (`known`) to fly beside the pair, so the round is never a 50/50 guess. A
/// focused round never changes the child's level or main progress: the games keep it apart from their saved progress.
///
/// Games with a focused round: Catch the Letters (letters by ear), the Magic Lab (a vowel or a topic) and the Toy
/// Store (change rounds, for subtraction). Every other suggestion opens its game as usual (`of` gives nil).
struct LearningFocus: Hashable, Sendable {
    let game: LearningGame
    let skill: String
    let items: [String]
    var known: [String] = []

    private static let field = "\u{1F}"
    private static let list = "\u{1E}"

    /// Known letters flown beside the pair: at most this many, the best known first.
    static let maxKnown = 6

    /// One text (Android passes it to the game's fragment as an argument).
    func encode() -> String {
        [game.key, skill, items.joined(separator: Self.list), known.joined(separator: Self.list)]
            .joined(separator: Self.field)
    }

    static func decode(_ value: String?) -> LearningFocus? {
        guard let parts = value?.components(separatedBy: field), parts.count == 4,
              let game = LearningGame.byKey(parts[0]) else { return nil }
        func items(_ text: String) -> [String] { text.components(separatedBy: list).filter { !$0.isEmpty } }
        let asked = items(parts[2])
        guard !asked.isEmpty else { return nil }
        return LearningFocus(game: game, skill: parts[1], items: asked, known: items(parts[3]))
    }

    private static let labSkills: Set<String> = [
        LearningSkill.vowels, LearningSkill.dagesh, LearningSkill.shva,
        LearningSkill.shinSin, LearningSkill.readWords, LearningSkill.readSentences
    ]

    /// The focused round of `recommendation`, or nil when its game has none.
    static func of(
        _ recommendation: LearningRecommendation,
        profile: LearningProfile,
        config: LearningConfig = .default
    ) -> LearningFocus? {
        let rec = recommendation
        if rec.game == .catchLetters, rec.skill == LearningSkill.letterByEar, !rec.items.isEmpty {
            return LearningFocus(
                game: rec.game, skill: rec.skill, items: Array(rec.items.prefix(2)),
                known: knownLetters(profile, rec, config: config)
            )
        }
        if rec.game == .magicLab, labSkills.contains(rec.skill), !rec.items.isEmpty {
            return LearningFocus(game: rec.game, skill: rec.skill, items: Array(rec.items.prefix(1)))
        }
        if rec.game == .toyStore, rec.skill == LearningSkill.subtraction {
            return LearningFocus(game: rec.game, skill: rec.skill, items: ["change"])
        }
        return nil
    }

    /// Letters by ear the child knows well (same area and language), the best first, not the asked ones.
    static func knownLetters(
        _ profile: LearningProfile,
        _ rec: LearningRecommendation,
        config: LearningConfig = .default
    ) -> [String] {
        let judged = profile.itemsOf(rec.area)
            .filter { $0.skill == LearningSkill.letterByEar && !rec.items.contains($0.item) }
            .filter { profile.attempts($0).last?.lang == rec.lang }
            .map { ($0, LearningRules.judgeItem(profile, $0, config: config)) }
            .filter { $0.1.mastery == .good }
        return judged
            .learningStableSorted { ($0.1.percent ?? 0) > ($1.1.percent ?? 0) }
            .prefix(maxKnown)
            .map { $0.0.item }
    }
}
