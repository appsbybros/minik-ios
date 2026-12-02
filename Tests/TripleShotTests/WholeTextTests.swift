import Foundation
import XCTest
@testable import MinikTripleShot

// ui/WholeText.kt and ui/QuestionScroll.kt (Android 2ba5512) on the AndroidKit TextView and ScrollView. The Android app
// has no unit test for them (BasketballFeedbackDeviceTest checks them on a device). These pin what whole questions
// need from the iOS text engine: every line shown (no maxLines, no ellipsis), QuestionTextFit's invisible U+200B
// break chances used as line breaks, the size stepped down for a long word only as far as needed and never below
// the minimum, a wrap_content view left at its normal size, and a new question starting the card's scroll at the top.

private func wholeExactly(_ size: Int) -> Int { AMeasureSpec.makeMeasureSpec(size, AMeasureSpec.EXACTLY) }
private func wholeUnspecified() -> Int { AMeasureSpec.makeMeasureSpec(0, AMeasureSpec.UNSPECIFIED) }

private func wholeLayout(_ v: AView, _ width: Int) {
    v.measure(wholeExactly(width), wholeUnspecified())
    v.layout(0, 0, v.measuredWidth, v.measuredHeight)
}

private func spPx(_ sp: Float) -> Float {
    return ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_SP, sp)
}

final class WholeTextTests: XCTestCase {

    func testShowLeavesEveryLineAndNoEllipsis() {
        let view = ATextView()
        view.maxLines = 3
        view.ellipsize = ATextUtils.TruncateAt.END
        WholeText.show(view, "Mia Essence Skies", 13.5, 11)
        XCTAssertEqual(view.maxLines, Int(Int32.max))
        XCTAssertNil(view.ellipsize)
        XCTAssertEqual(view.text, "Mia Essence Skies")
        // Not laid out yet: the normal size.
        XCTAssertEqual(view.textSize, spPx(13.5), accuracy: 0.5)
    }

    func testQuestionTextGetsTheCodeBreakChances() {
        let view = ATextView()
        let code = "renderer.setPixelRatio(window.devicePixelRatio)"
        WholeText.question(view, code, 15)
        XCTAssertEqual(view.text, QuestionTextFit.withCodeBreaks(code))
        XCTAssertEqual(view.text.replacingOccurrences(of: String(QuestionTextFit.BREAK), with: ""), code)
    }

    func testLinesBreakAtTheInvisibleBreakChances() throws {
        let view = ATextView()
        view.textSize = 16
        view.layoutParams = AViewGroup.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        let shown = QuestionTextFit.withCodeBreaks("renderer.setPixelRatio(window.devicePixelRatio)")
        let widest = QuestionTextFit.unbreakablePieces(shown).map { view.paint.measureText($0) }.max() ?? 0
        let whole = view.paint.measureText(shown.replacingOccurrences(of: String(QuestionTextFit.BREAK), with: ""))
        let width = Int(widest.rounded(.up)) + 6
        XCTAssertLessThan(Float(width), whole)
        view.text = shown
        wholeLayout(view, width)
        let layout = try XCTUnwrap(view.getLayout())
        XCTAssertGreaterThan(layout.lineCount, 1)
        let units = Array(shown.utf16)
        for line in 0..<(layout.lineCount - 1) {
            let end = layout.getLineEnd(line)
            XCTAssertGreaterThan(end, 0)
            // Every line ends right after a U+200B: never inside a piece of code.
            XCTAssertEqual(units[end - 1], 0x200B, "line \(line) ends at \(end)")
        }
    }

    func testALongWordStepsTheSizeDownOnlyAsFarAsNeeded() {
        let view = ATextView()
        view.layoutParams = AViewGroup.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        let word = "ExpressionChangedAfterItHasBeenCheckedError"
        let paint = APaint(view.paint)
        paint.textSize = spPx(18)
        let widestAtNormal = paint.measureText(word)
        // A view a little narrower than the word at 18 sp, wide enough for it at the 13.5 sp minimum.
        let width = Int(widestAtNormal * Float(0.85))
        view.text = "x"
        wholeLayout(view, width)
        WholeText.question(view, word, 18)
        let available = Float(width - view.compoundPaddingLeft - view.compoundPaddingRight)
        let expected = QuestionTextFit.fittedTextSize(18, 13.5, widestAtNormal, available)
        XCTAssertLessThan(expected, 18)
        XCTAssertGreaterThan(expected, 13.5)
        XCTAssertEqual(view.textSize, spPx(expected), accuracy: 0.5)
        // Never below the minimum: a much narrower view stops at three quarters of the normal size.
        let narrow = ATextView()
        narrow.layoutParams = AViewGroup.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        narrow.text = "x"
        wholeLayout(narrow, Int(widestAtNormal * Float(0.3)))
        WholeText.question(narrow, word, 18)
        XCTAssertEqual(narrow.textSize, spPx(18 * QuestionTextFit.MIN_SCALE), accuracy: 0.5)
    }

    func testAWrapContentViewKeepsItsNormalSize() {
        let view = ATextView()
        view.layoutParams = AViewGroup.LayoutParams(AViewGroup.LayoutParams.WRAP_CONTENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        view.text = "x"
        wholeLayout(view, 40)
        WholeText.show(view, "ExpressionChangedAfterItHasBeenCheckedError", 18)
        XCTAssertEqual(view.textSize, spPx(18), accuracy: 0.5)
    }

    func testANewQuestionStartsTheCardAtTheTop() {
        let scroll = AScrollView()
        QuestionScroll.prepare(scroll)
        XCTAssertEqual(scroll.overScrollMode, AView.OVER_SCROLL_NEVER)
        // ScrollView measures its child with an UNSPECIFIED height: a plain View is then its minimum height.
        let content = AView()
        content.minimumHeight = 1000
        scroll.addView(content, AFrameLayout.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, 1000))
        scroll.measure(wholeExactly(200), wholeExactly(300))
        scroll.layout(0, 0, 200, 300)
        scroll.scrollTo(0, 400)
        XCTAssertEqual(scroll.scrollY, 400)
        QuestionScroll.newQuestion(scroll)
        XCTAssertEqual(scroll.scrollY, 0)
    }
}
