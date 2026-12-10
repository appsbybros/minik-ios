import XCTest
@testable import MinikTripleShot

// Port of the Android unit test PlayerNameTextTest.kt (Android 6b21d6b, new in cbbbcf9, app/src/test/.../model): the
// same sentences. `String.format` is AFormat.format; java.text.Bidi's `baseIsLeftToRight()` with
// DIRECTION_DEFAULT_LEFT_TO_RIGHT (the paragraph's first strong letter outside isolates, else left to right) is
// AndroidKit's first-strong heuristic (ATextDirectionHeuristic.FIRSTSTRONG_LTR), which skips isolates the same way.
// Hebrew letters, the dash and the isolate marks are \u{...} escapes.

final class PlayerNameTextTests: XCTestCase {
    private let fsi = PlayerNameText.FSI
    private let pdi = PlayerNameText.PDI
    /** "David" in Hebrew, the owner's example. */
    private let david = "\u{05D3}\u{05D5}\u{05D3}"

    private func baseIsLeftToRight(_ sentence: String) -> Bool {
        return !ATextDirectionHeuristic.FIRSTSTRONG_LTR.isRtl(sentence)
    }

    func testTheNameIsIsolatedAndTheSentenceKeepsItsOwnWords() {
        // The owner's video (2026-12-03): the English app showed ".scored - 2 points" and the name after it.
        let sentence = AFormat.format(ALocale.US, "%1$s scored \u{2014} %2$d points.", [PlayerNameText.isolate(david), 2])
        XCTAssertEqual("\(fsi)\(david)\(pdi) scored \u{2014} 2 points.", sentence)
        // The name no longer decides the sentence's direction: an English sentence stays left to right.
        XCTAssertTrue(baseIsLeftToRight(sentence))
    }

    func testAnEnglishNameInAHebrewSentenceLeavesItRightToLeft() {
        // "%1$s scored - %2$d points." in Hebrew.
        let pattern = "%1$s \u{05E7}\u{05DC}\u{05E2} \u{2014} %2$d \u{05E0}\u{05E7}\u{05D5}\u{05D3}\u{05D5}\u{05EA}."
        let sentence = AFormat.format(ALocale.US, pattern, [PlayerNameText.isolate("Buddy 23"), 2])
        XCTAssertEqual("\(fsi)Buddy 23\(pdi) \u{05E7}\u{05DC}\u{05E2} \u{2014} 2 \u{05E0}\u{05E7}\u{05D5}\u{05D3}\u{05D5}\u{05EA}.",
                       sentence)
        XCTAssertFalse(baseIsLeftToRight(sentence))
    }

    func testIsolatingTwiceOrNothingChangesNothing() {
        let once = PlayerNameText.isolate("Maya")
        XCTAssertEqual(once, PlayerNameText.isolate(once))
        XCTAssertEqual("", PlayerNameText.isolate(""))
        // A name isolated left to right by older code is not wrapped again.
        XCTAssertEqual("\u{2066}Maya\(pdi)", PlayerNameText.isolate("\u{2066}Maya\(pdi)"))
    }
}
