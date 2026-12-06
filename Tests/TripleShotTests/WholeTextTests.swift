import Foundation
import XCTest
@testable import MinikTripleShot

// ui/WholeText.kt (Android 8720cf8) and ui/QuestionScroll.kt (Android 2ba5512) on the AndroidKit TextView and
// ScrollView. The Android app has no unit test for them (BasketballFeedbackDeviceTest checks them on a device). These
// pin what whole questions need from the iOS text engine: every line shown (no maxLines, no ellipsis), code that gets
// QuestionTextFit's invisible U+200B break chances only while it is wider than the view (measured again at each new
// width), those break chances used as line breaks, the size stepped down for a long word only as far as needed and
// never below the minimum, a wrap_content view left at its normal size, and a new question starting the card's scroll
// at the top.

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

    func testQuestionCodeGetsBreakChancesOnlyWhileItIsWiderThanTheView() {
        let code = "renderer.setPixelRatio(window.devicePixelRatio)"
        let broken = "renderer.setPixelRatio(\u{200B}window.devicePixelRatio)"
        let paint = APaint(ATextView().paint)
        paint.textSize = spPx(15)
        let whole = paint.measureText(code)
        let wideWidth = Int(whole * Float(1.1)) + 10
        let narrowWidth = Int(whole * Float(0.8))
        // Not laid out yet: nothing is measured, so the code stays whole.
        let fresh = ATextView()
        fresh.layoutParams = AViewGroup.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        WholeText.question(fresh, code, 15)
        XCTAssertEqual(fresh.text, code)
        // Wider than the code: no break chance.
        let roomy = ATextView()
        roomy.layoutParams = AViewGroup.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        roomy.text = "x"
        wholeLayout(roomy, wideWidth)
        WholeText.question(roomy, code, 15)
        XCTAssertEqual(roomy.text, code)
        // Narrower than the code: the one readable place, after "(".
        let view = ATextView()
        view.layoutParams = AViewGroup.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        view.text = "x"
        wholeLayout(view, narrowWidth)
        WholeText.question(view, code, 15)
        XCTAssertEqual(view.text, broken)
        XCTAssertEqual(view.text.replacingOccurrences(of: String(QuestionTextFit.BREAK), with: ""), code)
        // Shown again at a new width (as the fragments resize a question), it stays a question and is measured again.
        wholeLayout(view, wideWidth)
        WholeText.show(view, view.text, 15)
        XCTAssertEqual(view.text, code)
        wholeLayout(view, narrowWidth)
        WholeText.show(view, view.text, 15)
        XCTAssertEqual(view.text, broken)
        // Another text through show is not a question: its code gets no break chance.
        WholeText.show(view, "Why " + code, 15)
        XCTAssertEqual(view.text, "Why " + code)
    }

    func testLinesBreakAtTheInvisibleBreakChances() throws {
        let view = ATextView()
        view.textSize = 16
        view.layoutParams = AViewGroup.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        let shown = QuestionTextFit.withCodeBreaks("renderer.setPixelRatio(window.devicePixelRatio)") { _ in true }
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
