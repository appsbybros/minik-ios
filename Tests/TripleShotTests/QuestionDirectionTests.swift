import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/QuestionDirectionTest.kt (Android 111205e, new in 9b10934): the same cases and
// texts. The isolate marks are \u{...} escapes (no raw bidi controls in Swift sources); the Hebrew texts are written
// as on Android.

final class QuestionDirectionTests: XCTestCase {
    private let lri = "\u{2066}"
    private let rli = "\u{2067}"
    private let pdi = "\u{2069}"

    func testAHebrewQuestionIsRightToLeftEvenWhenItStartsWithCode() {
        XCTAssertTrue(QuestionDirection.isRtl("ב-PostgreSQL, מה עושה INCLUDE (name)?"))
        XCTAssertTrue(QuestionDirection.isRtl("enum Color {RED, GREEN, BLUE} ביטוי switch על RED. מה התוצאה?"))
    }

    func testAnEnglishQuestionOrACodeAnswerIsLeftToRight() {
        XCTAssertFalse(QuestionDirection.isRtl("What does the Java Memory Model allow?"))
        XCTAssertFalse(QuestionDirection.isRtl("StopIteration.value"))
        XCTAssertFalse(QuestionDirection.isRtl("42"))
    }

    func testAHebrewQuestionHasItsCodeIsolatedInAnyScreen() {
        let shown = QuestionDirection.display("מה מחזיר p.getX()?")
        XCTAssertEqual("מה מחזיר \(lri)p.getX()\(pdi)?", shown)
    }

    func testAnEnglishTextIsShownAsItIs() {
        XCTAssertEqual("What is 1/3 of 30?", QuestionDirection.display("What is 1/3 of 30?"))
    }

    func testAnAnswerInALabelLineKeepsItsOwnDirection() {
        XCTAssertEqual("\(rli)שומר את \(lri)name\(pdi) כעמודה\(pdi)", QuestionDirection.inSentence("שומר את name כעמודה"))
        XCTAssertEqual("\(lri)StopIteration.value\(pdi)", QuestionDirection.inSentence("StopIteration.value"))
    }
}
