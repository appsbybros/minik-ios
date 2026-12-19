import XCTest
@testable import MinikPlus

/// The shared wiring of the plus-catch games (Sources/PlusCatch): each child keeps their own place in every game,
/// in each learned language apart (Android a9a3f88), because ChildProfileStore swaps these keys with the learner.
final class PlusCatchHubTests: XCTestCase {
    func testEveryGameKeepsItsPlacePerChildAndLanguage() {
        let names = PlusCatchGames.learnerKeys.map(\.name)
        XCTAssertEqual(names.count, Set(names).count, "no key twice")
        XCTAssertEqual(names.count, 8 + 2 + 8, "catch games 4x2, Big · Small · Equal 2, the bridges 2x2x2")
        for language in ["he", "en"] {
            XCTAssertEqual(names.filter { $0.hasSuffix(".\(language)") }.count, 9, language)
        }
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let keys = Set(ChildProfileStoredKey.learnerKeys(for: product))
            XCTAssertTrue(keys.isSuperset(of: CatchGameStoredKeys.learnerKeys), "\(product)")
            XCTAssertTrue(keys.isSuperset(of: BigSmallEqualStoredKeys.learnerKeys), "\(product)")
            XCTAssertTrue(keys.isSuperset(of: SequenceBridgeStoredKeys.learnerKeys), "\(product)")
        }
    }

    /// Android CatchGameFragment's focused round (a560ac0): a Learning Progress suggestion opens Catch the Letters on
    /// the letters the child mixes up, six tasks, no "welcome back", and the child's own level and progress untouched;
    /// at its end "again" or "continue level N".
    @MainActor
    func testAFocusedRoundAsksThePairAndNeverTouchesTheChildsProgress() throws {
        let saved = CatchProgress(level: 2, done: 3).serialized
        let store = CatchMemoryProgressStore(saved, game: .letters, learnsHebrew: true)
        let focus = LearningFocus(
            game: .catchLetters, skill: LearningSkill.letterByEar, items: ["ב", "כ"], known: ["א", "מ", "ש", "ל"]
        )
        let game = CatchGame(
            kind: .letters, learnedLanguage: .hebrew, store: store, seed: 7, speaks: false, autoAdvance: false,
            focus: focus
        )
        game.update(size: CGSize(width: 390, height: 760), fontScale: 1, locale: .hebrew)
        XCTAssertNil(game.panel, "no welcome back in a focused round")
        for i in 0..<CatchRules.focusTasks {
            let t = try XCTUnwrap(game.task)
            XCTAssertEqual(t.target, i % 2 == 0 ? "ב" : "כ")
            XCTAssertEqual(game.progressBar.to, CGFloat(i) / CGFloat(CatchRules.focusTasks), accuracy: 0.001)
            game.tap(try XCTUnwrap(t.rightIndices.first))
            XCTAssertEqual(game.focusDone, i + 1)
            if i < CatchRules.focusTasks - 1 { game.startTask() }
        }
        XCTAssertEqual(store.load(.letters, learnsHebrew: true), saved, "the child's progress is not saved over")
        XCTAssertEqual(game.progress.level, 2)
        game.qaShowFocusEnd()
        XCTAssertEqual(game.panel, .focusEnd)
        XCTAssertEqual(game.panelLayout?.buttons.map(\.action), [.focusAgain, .focusContinue])
        game.panelAction(.focusAgain)
        XCTAssertEqual(game.focusDone, 0)
        XCTAssertNotNil(game.focus)
        game.qaShowFocusEnd()
        game.panelAction(.focusContinue)
        XCTAssertNil(game.focus, "continue goes on with the child's own level")
        game.stop()
    }

    /// Only Catch the Letters takes a focus, and only with letters of the language the child learns.
    @MainActor
    func testOnlyCatchTheLettersTakesAFocusOfItsOwnLetters() {
        let hebrew = LearningFocus(game: .catchLetters, skill: LearningSkill.letterByEar, items: ["ב", "כ"])
        XCTAssertNotNil(CatchGame.acceptedFocus(hebrew, kind: .letters, mode: .hebrewLetters, level: 1))
        XCTAssertNil(CatchGame.acceptedFocus(hebrew, kind: .letters, mode: .englishLetters, level: 1))
        XCTAssertNil(CatchGame.acceptedFocus(hebrew, kind: .forms, mode: .hebrewForms, level: 1))
        let other = LearningFocus(game: .magicLab, skill: LearningSkill.letterByEar, items: ["ב"])
        XCTAssertNil(CatchGame.acceptedFocus(other, kind: .letters, mode: .hebrewLetters, level: 1))
        XCTAssertNil(CatchGame.acceptedFocus(nil, kind: .letters, mode: .hebrewLetters, level: 1))
    }
}
