import XCTest
@testable import MinikMultiPingPong

// Android GameTipsTest.kt (MinikCrossPong e7fb968, 91541e1). Name map: Kotlin `GameTips` -> `MPGameTips`, `MAX_EACH` -> `maxEach`,
// `Tip.ordinal` -> `Tip.rawValue`, `AppText.covers` / `translated` -> `MPText.covers` / `translated`.
final class GameTipsTests: XCTestCase {
    // Kotlin: tipsTakeTurnsAndStopAfterTheirLimit
    func testTipsTakeTurnsAndStopAfterTheirLimit() {
        var shown: [MPGameTips.Tip: Int] = [:]
        var last = -1
        var seen: [MPGameTips.Tip] = []
        while let tip = MPGameTips.next(shown, last: last, landscape: false, assistOn: false) {
            seen.append(tip)
            shown[tip] = (shown[tip] ?? 0) + 1
            last = tip.rawValue
        }
        XCTAssertEqual(MPGameTips.Tip.allCases.count * MPGameTips.maxEach, seen.count)
        XCTAssertEqual(Array(MPGameTips.Tip.allCases), Array(seen.prefix(MPGameTips.Tip.allCases.count)))
    }

    // Kotlin: uselessTipsAreSkipped
    func testUselessTipsAreSkipped() {
        XCTAssertEqual(MPGameTips.Tip.camera, MPGameTips.next([:], last: -1, landscape: true, assistOn: true))
        XCTAssertEqual(MPGameTips.Tip.sound, MPGameTips.next([:], last: MPGameTips.Tip.camera.rawValue, landscape: true, assistOn: true))
    }

    // Kotlin: everyNewTextHasAllFourCatalogLanguages
    func testEveryNewTextHasAllFourCatalogLanguages() {
        let needed = MPGameTips.Tip.allCases.map(\.en) + ["Follow camera", "Whole table", "Turn to landscape", "Turn to portrait",
            "Follow camera: bigger courts that follow the ball. You always see who sends it to you.", "Whole table: every player in view."]
        for en in needed {
            XCTAssertTrue(MPText.covers(en), en)
            for lang in ["es", "ar", "hi", "nl"] {
                let text = MPText.translated(en, lang)
                XCTAssertNotNil(text, lang + " " + en)
                XCTAssertTrue(!(text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && text != en, lang + " " + en)
            }
        }
        for tip in MPGameTips.Tip.allCases { XCTAssertFalse(tip.he.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
    }

    /// v36 QA: on large screens the rotate button is hidden, so the tip that names it is never shown there.
    // Kotlin: noRotateTipWithoutTheButton
    func testNoRotateTipWithoutTheButton() {
        XCTAssertEqual(MPGameTips.Tip.landscape, MPGameTips.next([:], last: -1, landscape: false, assistOn: false))
        XCTAssertEqual(MPGameTips.Tip.camera, MPGameTips.next([:], last: -1, landscape: false, assistOn: false, rotateButton: false))
    }

    /// v36 QA: the classic game has no camera button, so the tip that names it is never shown there; nothing else is lost.
    // Kotlin: noCameraTipWithoutTheButton
    func testNoCameraTipWithoutTheButton() {
        var shown: [MPGameTips.Tip: Int] = [:]
        var last = -1
        var seen: [MPGameTips.Tip] = []
        while let tip = MPGameTips.next(shown, last: last, landscape: false, assistOn: false, cameraButton: false) {
            shown[tip] = (shown[tip] ?? 0) + 1
            last = tip.rawValue
            seen.append(tip)
        }
        XCTAssertFalse(seen.contains(MPGameTips.Tip.camera))
        XCTAssertEqual((MPGameTips.Tip.allCases.count - 1) * MPGameTips.maxEach, seen.count)
        XCTAssertEqual(MPGameTips.Tip.assist, MPGameTips.next([:], last: MPGameTips.Tip.landscape.rawValue, landscape: false, assistOn: false, cameraButton: false))
    }
}
