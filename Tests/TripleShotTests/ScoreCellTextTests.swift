import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/ScoreCellTextTest.kt (Android 111205e, new in 9b10934): the same cases and
// texts (Android's test keeps "Mia Essence Skies" as its long name, after cf1fc93 too). Kotlin `substringBefore('\n')`
// is the text up to the first line break (the whole text when there is none), `components(separatedBy:)[0]`.

final class ScoreCellTextTests: XCTestCase {
    private let fsi = PlayerNameText.FSI
    private let pdi = PlayerNameText.PDI

    func testAShortNameAndItsScoreShareALine() {
        XCTAssertEqual("\(fsi)Maya\(pdi) 12", ScoreCellText.compose(name: "Maya", score: "12", fitsOnOneLine: true))
    }

    func testALongNameGetsTheScoreOnALineOfItsOwn() {
        let text = ScoreCellText.compose(name: "Mia Essence Skies", score: "0", fitsOnOneLine: false)
        XCTAssertEqual("\(fsi)Mia Essence Skies\(pdi)\n0", text)
        // The score is never between the name's words, whatever the line breaks inside the name.
        let nameLine = text.components(separatedBy: "\n")[0]
        XCTAssertFalse(nameLine.contains("0"))
        XCTAssertTrue(text.hasSuffix("\n0"))
    }

    func testTheSeparatorIsKeptOnOneLineAndDroppedOnTwo() {
        XCTAssertEqual("\(fsi)Mia Essence Skies\(pdi) \u{00B7} 3", ScoreCellText.compose("Mia Essence Skies", "3", true, " \u{00B7} "))
        XCTAssertEqual("\(fsi)Mia Essence Skies\(pdi)\n3", ScoreCellText.compose("Mia Essence Skies", "3", false, " \u{00B7} "))
    }

    func testAHebrewNameIsIsolatedToo() {
        XCTAssertEqual("\(fsi)כוכבי הלילה\(pdi)\n7", ScoreCellText.compose(name: "כוכבי הלילה", score: "7", fitsOnOneLine: false))
    }

    func testTheOneLineFormIsWhatIsMeasured() {
        XCTAssertEqual(ScoreCellText.compose("Buddy 23", "5", true), ScoreCellText.oneLine("Buddy 23", "5"))
    }
}
