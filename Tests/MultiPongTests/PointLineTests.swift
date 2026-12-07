import XCTest
@testable import MinikMultiPingPong

// Android cross/PointLineTest.kt (MinikCrossPong 7a00c49).

/// v36 final QA: in Arabic the point line's "+1" wrapped to the next line, away from its name. Every "name ±1" (and "your team +1")
/// stays on one line in every language: no breakable space between the name and its sign.
final class PointLineTests: XCTestCase {
    override func tearDown() {
        MPText.configure("en")
        super.tearDown()
    }

    /// Kotlin `o(kind, striker, faultOwner, deltas, after)`.
    private func outcomeOf(_ kind: CrossRallyKind, _ striker: Int, _ faultOwner: Int?, _ deltas: [Int], _ after: [Int]) -> CrossRallyOutcome {
        CrossRallyOutcome(rallyId: 1, kind: kind, striker: striker, receiver: nil, faultOwner: faultOwner, deltas: deltas,
                          scoresAfter: after, floored: false, nextServer: 1, winner: nil)
    }

    // Kotlin: aNameAndItsPointNeverBreakApart
    func testANameAndItsPointNeverBreakApart() {
        let badReturn = outcomeOf(.out, 1, 1, [1, -1, 0, 0], [3, 1, 0, 0])
        let names: [(String, [String])] = [("en", ["You", "Mia Lee", "Kyra", "Flare"]), ("ar", ["أنت", "ميا", "كايرا", "فلير"]),
                                           ("he", ["אתם", "מיה", "קיירה", "פלייר"]), ("es", ["Tú", "Mia", "Kyra", "Flare"]),
                                           ("hi", ["आप", "मिया", "काइरा", "फ्लेयर"]), ("nl", ["Jij", "Mia", "Kyra", "Flare"])]
        for (lang, n) in names {
            MPText.configure(lang == "he" ? "en" : lang)
            let he = lang == "he"
            let text = CrossText.outcome(badReturn, names: n, local: 0, hebrew: he)
            for sign in [CrossText.signed(1, hebrew: he), CrossText.signed(-1, hebrew: he)] {
                guard let at = text.range(of: sign) else {
                    XCTFail("\(lang): \(text)")
                    continue
                }
                XCTAssertTrue(at.lowerBound > text.startIndex, "\(lang): \(text)")
                // The character before the sign (after any isolate mark) is a no-break space, never a plain space.
                XCTAssertEqual("\u{00A0}", text[..<at.lowerBound].unicodeScalars.last, "\(lang): \(text)")
            }
            if lang == "en" {
                XCTAssertTrue(text.contains("Mia\u{00A0}Lee\u{00A0}" + CrossText.signed(-1, hebrew: false)), "a name with a space stays whole: \(text)")
            }
            // The two parts still have a breakable space after the comma between them.
            XCTAssertTrue(text.contains(", ") || text.contains("\u{060C} "), "\(lang): \(text)")
        }
    }

    // Kotlin: gluedKeepsTheTeamPointOnItsLine
    func testGluedKeepsTheTeamPointOnItsLine() {
        XCTAssertEqual("your team\u{00A0}+1", CrossText.glued("your team +1", "+1"))
        XCTAssertEqual("הקבוצה שלכם\u{00A0}\u{200E}+1", CrossText.glued("הקבוצה שלכם \u{200E}+1", CrossText.signed(1, hebrew: true)))
        XCTAssertEqual("Mia\u{00A0}Lee\u{00A0}\u{2212}1", CrossText.points("Mia Lee", -1, hebrew: false))
    }
}
