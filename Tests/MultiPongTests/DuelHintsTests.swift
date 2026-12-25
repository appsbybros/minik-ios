import XCTest
@testable import MinikMultiPingPong

// Android cross/DuelHintsTest.kt (MinikCrossPong 0a88c47).
/// Final QA of the v36 round: the final duel (two players) said "Drag sideways to choose who gets it" in English and Hebrew. With
/// one opponent there is no choice: the drag places the ball across the opponent's half (AimMap). Every serve and return hint is
/// checked at two players, at every control level, in all six languages.
final class DuelHintsTests: XCTestCase {
    override func tearDown() {
        MPText.configure("en")
        super.tearDown()
    }

    private let languages = ["en", "he", "es", "ar", "hi", "nl"]
    /// Words that offer a choice of player, per language (the 3/4-player hints use them).
    private let choice: [String: [String]] = [
        "en": ["who gets it", "a player", "choose"],
        "he": ["לבחור למי", "לעבר שחקן", "לבחור שחקן"],
        "es": ["elegir", "un jugador"],
        "ar": ["لاختيار", "باتجاه لاعب"],
        "hi": ["चुनने", "किसी खिलाड़ी"],
        "nl": ["kiezen", "een speler"]]

    /// Kotlin `inEveryLanguage`: runs `block` with each app language (Hebrew through the `hebrew` flag), then restores it.
    private func inEveryLanguage(_ block: (String, Bool) -> Void) {
        let old = MPText.language
        defer { MPText.configure(old) }
        for l in languages {
            MPText.configure(l)
            block(l, l == "he")
        }
    }

    // Kotlin: twoPlayerHintsNeverOfferAChoiceOfPlayer
    func testTwoPlayerHintsNeverOfferAChoiceOfPlayer() {
        inEveryLanguage { lang, he in
            for c in CrossControl.allCases {
                for hint in [CrossText.serveHint(c, players: 2, hebrew: he), CrossText.returnHint(c, players: 2, hebrew: he)] {
                    for word in choice[lang] ?? [] { XCTAssertFalse(hint.contains(word), "\(lang) \(c): \(hint)") }
                }
            }
        }
    }

    // Kotlin: onlyTheTwoPlayerTableChangesAndEveryNewHintIsTranslated
    func testOnlyTheTwoPlayerTableChangesAndEveryNewHintIsTranslated() {
        inEveryLanguage { lang, he in
            for c in CrossControl.allCases {
                // Android 0e834a7: the owner's serve text (13 December 2026) names no player, so it is the same at every table;
                // only Pro's swipe goes "toward your opponent" at two players and "toward a player" at three or four.
                if c == .pro {
                    XCTAssertNotEqual(CrossText.serveHint(c, players: 4, hebrew: he), CrossText.serveHint(c, players: 2, hebrew: he), "\(lang) \(c)")
                } else {
                    XCTAssertEqual(CrossText.serveHint(c, players: 4, hebrew: he), CrossText.serveHint(c, players: 2, hebrew: he), "\(lang) \(c)")
                }
                XCTAssertEqual(CrossText.serveHint(c, players: 4, hebrew: he), CrossText.serveHint(c, players: 3, hebrew: he))
                XCTAssertEqual(CrossText.returnHint(c, players: 4, hebrew: he), CrossText.returnHint(c, players: 3, hebrew: he))
                // Starter and Standard returns only say "aim", right for two players too.
                let returnChanges = c == .beginner || c == .pro
                XCTAssertEqual(returnChanges, CrossText.returnHint(c, players: 4, hebrew: he) != CrossText.returnHint(c, players: 2, hebrew: he), "\(lang) \(c)")
                if lang != "en" {
                    MPText.configure("en")
                    let english = [CrossText.serveHint(c, players: 2, hebrew: false), CrossText.returnHint(c, players: 2, hebrew: false)]
                    MPText.configure(lang)
                    let shown = [CrossText.serveHint(c, players: 2, hebrew: he), CrossText.returnHint(c, players: 2, hebrew: he)]
                    for (en, text) in zip(english, shown) { XCTAssertNotEqual(en, text, "\(lang) \(c) is translated") }
                }
            }
        }
    }

    // Kotlin: theFinalDuelShowsTheTwoPlayerHints
    func testTheFinalDuelShowsTheTwoPlayerHints() {
        let names = ["You", "Flare"]
        for c in CrossControl.allCases {
            let duel = CrossMatch(roster: localTable("flare"), control: c, target: 3, seed: 7)
            XCTAssertEqual(CrossScoring.classic, duel.engine.scoring)
            XCTAssertEqual(CrossStatus.yourServe, duel.engine.status)
            let serve = CrossText.matchStatus(duel, names: names, last: nil, hebrew: false, finalDuel: true)
            XCTAssertTrue(serve.hasSuffix("\n" + CrossText.serveHint(c, players: 2, hebrew: false)), "\(c): \(serve)")
            XCTAssertFalse(serve.contains("who gets it"), "\(c): \(serve)")
            XCTAssertEqual(CrossText.serveHint(c, players: 2, hebrew: true), CrossText.status(duel.engine, names: names, last: nil, hebrew: true))
            duel.engine.incoming(from: 1, to: 0)
            XCTAssertEqual(CrossStatus.yourReturn, duel.engine.status)
            XCTAssertEqual(CrossText.returnHint(c, players: 2, hebrew: false), CrossText.status(duel.engine, names: names, last: nil, hebrew: false))
        }
        // The 3/4-player table: the owner's serve text (Multiplayer_Ping_Pong_Feedback_EN.pdf, section 5; Android 0e834a7).
        let table = CrossEngine(seats: localTable("flare", "kyra", "mia"), control: .beginner, target: 7, seed: 7)
        XCTAssertEqual("Your serve: Tap on your side. Swipe in the direction you want to aim your serve.",
                       CrossText.status(table, names: names + ["Kyra", "Mia"], last: nil, hebrew: false))
        XCTAssertEqual("ההגשה שלכם: הקישו בצד שלכם. החליקו לכיוון שאליו תרצו לכוון את ההגשה.",
                       CrossText.status(table, names: names + ["Kyra", "Mia"], last: nil, hebrew: true))
        // The 3/4-player return names whom the ball goes to in full (the Hebrew once stopped at "…כדי לבחור למי").
        XCTAssertTrue(CrossText.returnHint(.beginner, players: 4, hebrew: true).contains("כדי לבחור למי לשלוח את הכדור"))
    }
}
