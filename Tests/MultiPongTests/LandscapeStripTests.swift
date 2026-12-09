import XCTest
@testable import MinikMultiPingPong

// Android LandscapeStripTest.kt (MinikCrossPong 5d4719b, landscape strip).

final class LandscapeStripTests: XCTestCase {
    // Pixel 3 landscape court: 2028 x 1014 px at density 2.75; seven tools of 46dp (126 px), four score cells.
    private let gap = 16, tools = 7 * 126, scores = 560

    func testToolsAtTheReadingSideScoresAtTheFarEndStatusBetween() {
        let b = LandscapeStrip.arrange(width: 2028, gap: gap, height: 126, tools: tools, scores: scores, rtl: false)
        XCTAssertEqual(LandscapeStrip.Box(16, 16, 2012, 142), b.strip)
        XCTAssertEqual(LandscapeStrip.Box(16, 16, 16 + tools, 142), b.tools)
        XCTAssertEqual(LandscapeStrip.Box(2012 - scores, 16, 2012, 142), b.scores)
        XCTAssertEqual(LandscapeStrip.Box(16 + tools + gap, 16, 2012 - scores - gap, 142), b.status)
        // One strip: every part is exactly as tall as the strip, and nothing overlaps.
        for p in [b.tools, b.status, b.scores] {
            XCTAssertEqual(b.strip.top, p.top)
            XCTAssertEqual(b.strip.bottom, p.bottom)
        }
        XCTAssertTrue(b.tools.right < b.status.left && b.status.right < b.scores.left)
    }

    func testRightToLeftMirrorsTheStrip() {
        let l = LandscapeStrip.arrange(width: 2028, gap: gap, height: 126, tools: tools, scores: scores, rtl: false)
        let r = LandscapeStrip.arrange(width: 2028, gap: gap, height: 126, tools: tools, scores: scores, rtl: true)
        func mirrored(_ a: LandscapeStrip.Box) -> LandscapeStrip.Box { LandscapeStrip.Box(2028 - a.right, a.top, 2028 - a.left, a.bottom) }
        XCTAssertEqual(mirrored(l.tools), r.tools)
        XCTAssertEqual(mirrored(l.status), r.status)
        XCTAssertEqual(mirrored(l.scores), r.scores)
        XCTAssertEqual(l.strip, r.strip)
    }

    func testWithoutScoresTheStatusReachesTheFarEnd() {
        let b = LandscapeStrip.arrange(width: 2028, gap: gap, height: 126, tools: 5 * 126, scores: 0, rtl: false)
        XCTAssertTrue(b.scores.empty)
        XCTAssertEqual(2012, b.status.right)
        let r = LandscapeStrip.arrange(width: 2028, gap: gap, height: 126, tools: 5 * 126, scores: 0, rtl: true)
        XCTAssertEqual(16, r.status.left)
    }

    func testTheStripNeverDependsOnTheText() {
        // Only sizes go in: the same sizes give the same boxes, whatever the status says.
        XCTAssertEqual(LandscapeStrip.arrange(width: 1920, gap: 10, height: 80, tools: 560, scores: 400, rtl: false),
                       LandscapeStrip.arrange(width: 1920, gap: 10, height: 80, tools: 560, scores: 400, rtl: false))
    }

    func testStatusKeepsItsFullSizeWhenItFitsAndShrinksOnlyAsFarAsNeeded() {
        XCTAssertEqual(14, LandscapeStrip.fitSize(14, 8, 0.5) { _ in true }, accuracy: 0)
        // Fits from 11.5 down: the largest fitting size wins.
        XCTAssertEqual(11.5, LandscapeStrip.fitSize(14, 8, 0.5) { $0 <= 11.5 }, accuracy: 1e-4)
        // Nothing fits: the floor.
        XCTAssertEqual(8, LandscapeStrip.fitSize(14, 8, 0.5) { _ in false }, accuracy: 0)
    }

    func testParagraphsBecomeOneLineOfParts() {
        XCTAssertEqual("Team match \u{00B7} Choose your target.", LandscapeStrip.oneParagraph("Team match\nChoose your target."))
        XCTAssertEqual("Serve \u{00B7} Tap \u{00B7} 0 / 6", LandscapeStrip.oneParagraph("Serve\n Tap \n\n0 / 6"))
        XCTAssertEqual("Starter \u{00B7} Your serve", LandscapeStrip.oneParagraph("Starter \u{00B7} Your serve"))
    }

    func testInkIsCentredInItsBox() {
        // A 126 box, ink from 20 to 70 of the text block: 38 above and below.
        let top = LandscapeStrip.inkPaddingTop(126, 20, 70, 40)
        XCTAssertEqual(126 - (top + 70), top + 20)
        // Never more than the padding the view has.
        XCTAssertEqual(10, LandscapeStrip.inkPaddingTop(126, 0, 10, 10))
        XCTAssertEqual(0, LandscapeStrip.inkPaddingTop(40, 30, 80, 10))
    }

    func testScoreCellFitsTheNameOrTheScoreWithItsServeMark() {
        XCTAssertEqual(60, LandscapeStrip.cellWidth(40, 30, 10, 10, 20, 200), accuracy: 0)
        XCTAssertEqual(70, LandscapeStrip.cellWidth(50, 30, 10, 10, 20, 200), accuracy: 0)
        XCTAssertEqual(80, LandscapeStrip.cellWidth(200, 30, 10, 10, 20, 80), accuracy: 0)
    }

    /// v36 coordinator: a hint shows in the strip only when it fits at the minimum size (11); otherwise the moment's plain status,
    /// as before the hint existed. A status with no hint always shows as it is.
    func testAHintShowsOnlyWhenItFitsAtTheMinimumElseThePlainStatus() {
        let serve = "Your serve: tap your side. Drag sideways to choose who gets it"
        let back = "Move into reach, then tap or swipe when the ball comes close to aim. Starter gives you a longer return window."
        let hints = [serve: "Your serve", back: "The ball is coming to you!"]
        XCTAssertEqual(11, LandscapeStrip.statusMinimum, accuracy: 0)
        // Fits at 11: the hint itself.
        XCTAssertEqual(back, LandscapeStrip.stripStatus(back, hints) { _ in true })
        // Does not fit: the plain status of that moment.
        XCTAssertEqual("The ball is coming to you!", LandscapeStrip.stripStatus(back, hints) { _ in false })
        XCTAssertEqual("Your serve", LandscapeStrip.stripStatus(serve, hints) { _ in false })
        // The online game's level in front, and the final duel's line over it, stay; only the hint is replaced.
        XCTAssertEqual("Starter \u{00B7} Your serve", LandscapeStrip.stripStatus("Starter \u{00B7} \(serve)", hints) { _ in false })
        XCTAssertEqual("Final duel: You vs Mia. First to 5!\nYour serve", LandscapeStrip.stripStatus("Final duel: You vs Mia. First to 5!\n\(serve)", hints) { _ in false })
        // The choice measures the whole status with the hint in it.
        var asked = ""
        _ = LandscapeStrip.stripStatus("Starter \u{00B7} \(back)", hints) { asked = $0; return $0.count < 40 }
        XCTAssertEqual("Starter \u{00B7} \(back)", asked)
        // An essential status (no hint in it) is never changed, whatever fits.
        let missed = "You missed Minik's shot: Minik +1"
        XCTAssertEqual(missed, LandscapeStrip.stripStatus(missed, hints) { _ in false })
        XCTAssertEqual("", LandscapeStrip.stripStatus("", hints) { _ in false })
    }
}
