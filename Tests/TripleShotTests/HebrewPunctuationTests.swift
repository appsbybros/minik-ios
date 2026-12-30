import CoreText
import XCTest
@testable import MinikTripleShot

/// Hebrew punctuation on iOS (2026-12-30): the iOS Run Check pictures showed "לשלם .בין" - the dot of the first
/// sentence drawn on the first word of the next one - on every Hebrew screen (No ads, home, buttons). The text is
/// drawn into a bitmap and the dot's gaps are measured: it must sit on the word before it (on its right).
final class HebrewPunctuationTests: XCTestCase {
    private let sentence = "\u{05D1}\u{05DC}\u{05D9} \u{05DC}\u{05E9}\u{05DC}\u{05DD}. \u{05D1}\u{05D9}\u{05DF} \u{05DE}\u{05E9}\u{05D7}\u{05E7}"
    private let size: Float = 48

    private func paint() -> APaint {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.textSize = size
        p.color = AColor.BLACK
        return p
    }

    /// Ink blobs of the drawn text, left to right (columns with any pixel of alpha > 100).
    private func blobs(_ bitmap: ABitmap) -> [(l: Int, r: Int, t: Int, b: Int)] {
        let w = bitmap.width, h = bitmap.height
        var pixels = [Int](repeating: 0, count: w * h)
        bitmap.getPixels(&pixels, 0, w, 0, 0, w, h)
        var result: [(l: Int, r: Int, t: Int, b: Int)] = []
        var current: (l: Int, r: Int, t: Int, b: Int)?
        for x in 0..<w {
            var top = h, bottom = -1
            for y in 0..<h where (pixels[y * w + x] >> 24) & 0xFF > 100 {
                top = min(top, y)
                bottom = max(bottom, y)
            }
            if bottom >= 0 {
                if var c = current {
                    c.r = x; c.t = min(c.t, top); c.b = max(c.b, bottom)
                    current = c
                } else {
                    current = (x, x, top, bottom)
                }
            } else if let c = current {
                result.append(c)
                current = nil
            }
        }
        if let c = current { result.append(c) }
        return result
    }

    /// The gaps in px left and right of the dot: the short blob lowest on the line (the yod is short too, but high).
    private func dotGaps(_ found: [(l: Int, r: Int, t: Int, b: Int)]) -> (left: Int, right: Int)? {
        let short = found.indices.filter { found[$0].b - found[$0].t <= Int(size * 0.2) }
        guard let dot = short.max(by: { found[$0].b < found[$1].b }), dot > 0, dot < found.count - 1 else { return nil }
        return (found[dot].l - found[dot - 1].r, found[dot + 1].l - found[dot].r)
    }

    /// Core Text's glyph runs of the sentence in a right-to-left paragraph, for the failure messages.
    private func runs(_ p: APaint) -> String {
        let ns = NSMutableAttributedString(string: sentence)
        let all = NSRange(location: 0, length: ns.length)
        ns.addAttribute(AWShaping.fontKey, value: p.kgFont(), range: all)
        ns.addAttribute(AWShaping.paragraphKey, value: AWShaping.paragraphStyle(true), range: all)
        let line = CTLineCreateWithAttributedString(ns as CFAttributedString)
        var out: [String] = []
        for item in (CTLineGetGlyphRuns(line) as NSArray) {
            let run = item as! CTRun
            let range = CTRunGetStringRange(run)
            let attrs = CTRunGetAttributes(run) as NSDictionary
            let font = attrs[kCTFontAttributeName as String].map { CTFontCopyPostScriptName($0 as! CTFont) as String } ?? "?"
            let count = CTRunGetGlyphCount(run)
            var positions = [CGPoint](repeating: .zero, count: max(count, 1))
            var indices = [CFIndex](repeating: 0, count: max(count, 1))
            if count > 0 {
                CTRunGetPositions(run, CFRange(location: 0, length: 0), &positions)
                CTRunGetStringIndices(run, CFRange(location: 0, length: 0), &indices)
            }
            let rtl = CTRunGetStatus(run).contains(.rightToLeft)
            let glyphs = (0..<count).map { "\(indices[$0])@\(Int(positions[$0].x))" }.joined(separator: ",")
            out.append("[\(range.location)+\(range.length) rtl=\(rtl) \(font) \(glyphs)]")
        }
        return out.joined(separator: " ")
    }

    private func drawLayout(_ textDir: ATextDirectionHeuristic) -> (left: Int, right: Int)? {
        let p = paint()
        let layout = ALayout(text: sentence, paint: p, width: 900, alignment: .ALIGN_NORMAL, textDir: textDir,
                             spacingMult: 1, spacingAdd: 0, includePad: true, ellipsize: nil, ellipsizedWidth: 900,
                             maxLines: Int(Int32.max), breakStrategy: 0)
        let bitmap = ABitmap.createBitmap(900, max(layout.getHeight(), 1) + 4, .ARGB_8888)
        layout.draw(ACanvas(bitmap))
        return dotGaps(blobs(bitmap))
    }

    func testTheDotSitsOnTheWordBeforeItInARightToLeftParagraph() throws {
        let gaps = try XCTUnwrap(drawLayout(.RTL), "no dot found; runs: \(runs(paint()))")
        XCTAssertLessThan(gaps.right, gaps.left, "RTL paragraph gaps \(gaps); runs: \(runs(paint()))")
    }

    func testTheDotSitsOnTheWordBeforeItInALeftToRightParagraph() throws {
        // TEXT_DIRECTION_LOCALE with an English device: the Hebrew sentence is still one right-to-left run.
        let gaps = try XCTUnwrap(drawLayout(.LTR), "no dot found; runs: \(runs(paint()))")
        XCTAssertLessThan(gaps.right, gaps.left, "LTR paragraph gaps \(gaps); runs: \(runs(paint()))")
    }

    func testARightToLeftRunOfADotAndASpaceDrawsTheDotOnTheRight() {
        let p = paint()
        let bitmap = ABitmap.createBitmap(200, 80, .ARGB_8888)
        let canvas = ACanvas(bitmap)
        let width = p.measureText(". ")
        canvas.drawTextRun(". ", 0, 2, 0, 2, 50, 60, true, p)
        let found = blobs(bitmap)
        XCTAssertEqual(found.count, 1, "\(found)")
        if let dot = found.first {
            XCTAssertGreaterThan(Float(dot.l), 50 + width / 2 - 2, "dot \(dot), run 50..\(50 + width)")
        }
    }
}
