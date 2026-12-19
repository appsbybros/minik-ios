import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/QuestionBidiTest.kt (Android f5bc7f9): every exact-output assertion, with the
// same texts. Not ported: the `shownRtl` checks, which lay the text out with the JDK's java.text.Bidi (the Unicode
// bidi algorithm) to show what a Hebrew screen draws; Foundation has no public bidi-reordering API to run them with.
// The exact LRI ... PDI output they were derived from is checked here.

final class QuestionBidiTests: XCTestCase {
    private func iso(_ run: String) -> String { return "\(QuestionBidi.LRI)\(run)\(QuestionBidi.PDI)" }

    func testCodeAnswerReadsLeftToRightOnAHebrewScreen() {
        XCTAssertEqual(iso("p.getX()"), QuestionBidi.forRtl("p.getX()"))
        XCTAssertEqual(iso("p.get(\"x\")"), QuestionBidi.forRtl("p.get(\"x\")"))
    }

    func testAnswerLabelStaysOnTheHebrewSide() {
        XCTAssertEqual("א. " + iso("p.getX()"), "א. " + QuestionBidi.forRtl("p.getX()"))
        // The labelled answer as a whole keeps the isolate around the code only.
        XCTAssertEqual("א. " + iso("p.getX()"), QuestionBidi.isolateLatinRuns("א. p.getX()"))
    }

    func testHebrewQuestionKeepsHebrewOrderAndItsQuestionMark() {
        let text = "מה מחזיר typeof null?"
        XCTAssertEqual("מה מחזיר \(iso("typeof null"))?", QuestionBidi.forRtl(text))
    }

    func testRecordDeclarationInsideAHebrewQuestionStaysWhole() {
        let text = "איך קוראים את x מתוך record Point(int x, int y) {}?"
        let out = QuestionBidi.forRtl(text)
        XCTAssertEqual("איך קוראים את \(iso("x")) מתוך \(iso("record Point(int x, int y) {}"))?", out)
    }

    func testNumbersAndListsStayInOrder() {
        XCTAssertEqual(iso("3.14"), QuestionBidi.forRtl("3.14"))
        XCTAssertEqual("הערך הוא \(iso("3.14")).", QuestionBidi.forRtl("הערך הוא 3.14."))
        XCTAssertEqual("מה יודפס: \(iso("[1, 2]"))", QuestionBidi.forRtl("מה יודפס: [1, 2]"))
        // A leading minus would otherwise be drawn after the number.
        XCTAssertEqual("התוצאה היא \(iso("-5"))", QuestionBidi.forRtl("התוצאה היא -5"))
        XCTAssertEqual("כמה זה: \(iso("15 - 8"))", QuestionBidi.forRtl("כמה זה: 15 - 8"))
    }

    func testOperatorsTagsAndLanguageNamesStayWhole() {
        XCTAssertEqual(iso("a?.b ?? c"), QuestionBidi.forRtl("a?.b ?? c"))
        XCTAssertEqual("מה עושה \(iso("a?.b ?? c")) בקוד?", QuestionBidi.forRtl("מה עושה a?.b ?? c בקוד?"))
        XCTAssertEqual("התגית \(iso("<div>")) עוטפת", QuestionBidi.forRtl("התגית <div> עוטפת"))
        XCTAssertEqual(
            "בשפות \(iso("C++")) ו-\(iso("C#")) וגם ב-\(iso("Node.js")).",
            QuestionBidi.forRtl("בשפות C++ ו-C# וגם ב-Node.js.")
        )
        XCTAssertEqual("ההבדל בין \(iso("==")) ל-\(iso("==="))", QuestionBidi.forRtl("ההבדל בין == ל-==="))
    }

    func testHebrewPrefixesSuffixesParenthesesAndQuotesStayHebrew() {
        // "ב-get(i)" reads get(i) after the Hebrew prefix, with the hyphen between them.
        XCTAssertEqual("ב-\(iso("get(i)"))", QuestionBidi.forRtl("ב-get(i)"))
        XCTAssertEqual("\(iso("HTML"))-ים", QuestionBidi.forRtl("HTML-ים"))
        // The brackets of a Hebrew remark are not swallowed by the English word inside it.
        XCTAssertEqual("(למשל \(iso("HTML")))", QuestionBidi.forRtl("(למשל HTML)"))
        XCTAssertEqual("הפונקציה \(iso("\"print\"")) מדפיסה", QuestionBidi.forRtl("הפונקציה \"print\" מדפיסה"))
        XCTAssertEqual("צה\"ל ו\"שלום\"", QuestionBidi.forRtl("צה\"ל ו\"שלום\""))
        XCTAssertEqual("שלום עולם, מה נשמע?", QuestionBidi.forRtl("שלום עולם, מה נשמע?"))
        XCTAssertEqual("רגע... ומה עכשיו?!", QuestionBidi.forRtl("רגע... ומה עכשיו?!"))
    }

    func testHebrewRemarksAndPunctuationAroundCodeStayOutside() {
        // Found in the banks: a run must not swallow the bracket of a Hebrew remark or the comma after it.
        XCTAssertEqual(
            "זה \(iso("delegating constructor")) (מ-\(iso("C++11"))).",
            QuestionBidi.forRtl("זה delegating constructor (מ-C++11).")
        )
        XCTAssertEqual("באתן (אתילן), \(iso("C2H4"))?", QuestionBidi.forRtl("באתן (אתילן), C2H4?"))
        XCTAssertEqual("מה זה \(iso("C++"))?", QuestionBidi.forRtl("מה זה C++?"))
        // Operators keep their own punctuation: Swift's try? and try!, Kotlin's ?. and !!.
        XCTAssertEqual("\(iso("try?")) מחזיר \(iso("nil; try!")) קורס", QuestionBidi.forRtl("try? מחזיר nil; try! קורס"))
        // "??" looks the same either way round, so only "?." needs an isolate.
        XCTAssertEqual("\(iso("?.")) ו-?? בודקים", QuestionBidi.forRtl("?. ו-?? בודקים"))
        XCTAssertEqual("מה עושה \(iso("x!!"))?", QuestionBidi.forRtl("מה עושה x!!?"))
    }

    func testQuotedHebrewInsideCodeStaysInTheCode() {
        let text = "מה מחזיר Buffer.from(\"שלום\").length?"
        XCTAssertEqual("מה מחזיר \(iso("Buffer.from(\"שלום\").length"))?", QuestionBidi.forRtl(text))
        XCTAssertEqual(
            "\(iso("<img src=\"cat.jpg\" alt=\"חתול\">")) מציג תמונה.",
            QuestionBidi.forRtl("<img src=\"cat.jpg\" alt=\"חתול\"> מציג תמונה.")
        )
        // A quotation in Hebrew prose is not a code string.
        XCTAssertEqual("הספר \"\(iso("Code")) שלם\" מומלץ", QuestionBidi.forRtl("הספר \"Code שלם\" מומלץ"))
    }

    func testEnglishTextIsUnchanged() {
        for text in ["What does typeof null return?", "p.getX()", "ArrayList<String>", "C++", "Node.js", "3.14", ""] {
            XCTAssertEqual(text, QuestionBidi.forDisplay(text: text, rtl: false))
            XCTAssertEqual(text, QuestionBidi.isolateLatinRuns(text))
        }
    }

    func testRepeatingGivesTheSameTextAndLinesAreIsolatedSeparately() {
        for text in ["מה מחזיר typeof null?", "p.getX()", "ב-get(i)", "int x = 5;\nמה הערך של x?", "a\nb"] {
            let once = QuestionBidi.forRtl(text)
            XCTAssertEqual(once, QuestionBidi.forRtl(once))
        }
        XCTAssertEqual("\(iso("int x = 5;"))\nמה הערך של \(iso("x"))?", QuestionBidi.forRtl("int x = 5;\nמה הערך של x?"))
        XCTAssertEqual("\(iso("a"))\n\(iso("b"))", QuestionBidi.forRtl("a\nb"))
    }

    /// iOS fix (see QuestionBidi.swift): an isolate never goes inside an emoji's surrogate pair.
    func testAnEmojiAfterAHebrewLetterKeepsItsSurrogatePair() {
        let out = QuestionBidi.forRtl("כל הכבוד\u{1F3C0} סיימת")
        XCTAssertFalse(out.unicodeScalars.contains("\u{FFFD}"))
        XCTAssertEqual(out.unicodeScalars.filter { $0 == "\u{1F3C0}" }.count, 1)
    }
}
