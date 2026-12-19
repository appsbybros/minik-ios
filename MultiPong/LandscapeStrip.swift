import Foundation

// Android LandscapeStrip.kt (MinikCrossPong 5d4719b, landscape strip; final state 1600b08). Pure layout, shared with Android
// statement by statement: Android measures pixels, iOS the same numbers in points (whole points, as Android whole pixels).

/// The landscape strip (v36 owner, 6 December 2026: "reposition the buttons (icons) and labels so the table and players can stretch
/// across all width and be big (put everything that is not the table and players above and below it)"). One full-width strip at
/// the top, as tall as the tools row, and nothing else over the court. From the reading side: the tools in one row, the status
/// (one line, a second only inside the strip), the scores in one row at the far end. Mirrored in right-to-left languages.
enum LandscapeStrip {
    /// A rectangle: left, top, right, bottom (y down).
    struct Box: Equatable {
        let left: Int, top: Int, right: Int, bottom: Int
        init(_ left: Int, _ top: Int, _ right: Int, _ bottom: Int) { self.left = left; self.top = top; self.right = right; self.bottom = bottom }
        var width: Int { right - left }
        var height: Int { bottom - top }
        var empty: Bool { width <= 0 || height <= 0 }
    }
    /// `strip`: the whole strip (what the court keeps clear); `scores` is empty when there are none.
    struct Boxes: Equatable {
        let strip: Box, tools: Box, status: Box, scores: Box
    }

    /// The strip in a `width`-wide court: `gap` around and between the parts, `height` the strip's own (the tools row), `tools`
    /// and `scores` the widths those parts need (0 = none). `rtl`: the tools at the right. The status gets all the room between;
    /// only sizes decide, never the texts shown, so nothing moves when a message changes.
    static func arrange(width: Int, gap: Int, height: Int, tools: Int, scores: Int, rtl: Bool) -> Boxes {
        let top = gap, bottom = gap + height
        // `start` from the reading-side edge, `w` wide.
        func span(_ start: Int, _ w: Int) -> Box { rtl ? Box(width - start - w, top, width - start, bottom) : Box(start, top, start + w, bottom) }
        let toolsBox = tools > 0 ? span(gap, tools) : span(gap, 0)
        let scoresBox = scores > 0 ? span(width - gap - scores, scores) : span(width - gap, 0)
        let statusStart = gap + (tools > 0 ? tools + gap : 0)
        let statusEnd = width - gap - (scores > 0 ? scores + gap : 0)
        return Boxes(strip: Box(gap, top, width - gap, bottom), tools: toolsBox, status: span(statusStart, max(0, statusEnd - statusStart)), scores: scoresBox)
    }

    /// The status (or a tip in its place): the largest text size from `base` down to `floor`, in `step`s, at which the text fits
    /// its box whole (`fits`: the text laid out at that size, in as many lines as it needs, is no taller than the box). `floor`
    /// when nothing fits.
    static func fitSize(_ base: Double, _ floor: Double, _ step: Double, _ fits: (Double) -> Bool) -> Double {
        var size = base
        while size > floor + 1e-3 {
            if fits(size) { return size }
            size -= step
        }
        return floor
    }

    /// Landscape: a status written as several paragraphs (a heading, a hint, a progress line) is shown as one, the parts joined
    /// by " · ", so the strip's one or two lines hold all of it. Empty paragraphs are left out.
    static func oneParagraph(_ text: String) -> String {
        text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }  // as Kotlin trim(): also line ends
            .filter { !$0.isEmpty }
            .joined(separator: " \u{00B7} ")
    }

    /// The top padding that centres a text block's ink in a `box`-tall view (rule 1: measured on the glyphs, not the line
    /// boxes). `inkTop` and `inkBottom`: the ink's top and bottom within the laid-out text (from its first line's top), `total`:
    /// the view's top and bottom padding together, kept the same.
    static func inkPaddingTop(_ box: Int, _ inkTop: Int, _ inkBottom: Int, _ total: Int) -> Int {
        let ink = inkBottom - inkTop
        // Kotlin Math.round(Float): half up.
        let rounded = Int((Double(box - ink) / 2 - Double(inkTop) + 0.5).rounded(.down))
        return min(max(rounded, 0), max(total, 0))
    }

    /// The strip status's smallest text size, points (v36 coordinator: 8.5 was too small for the owner). A hint is shown only at
    /// this size or larger; an essential status (whose serve, who missed, the scores, the final duel, team results) always shows
    /// and is never cut.
    static let statusMinimum = 11.0

    /// Hint-like statuses (how to serve or return) and, for each, the plain status of that moment.
    private static var registered: [String: String] = [:]
    private static let lock = NSLock()
    /// Registers `text` as a hint whose plain status is `normal` (the first registration wins); returns `text`.
    @discardableResult
    static func hint(_ text: String, _ normal: String) -> String {
        if text != normal {
            lock.lock()
            if registered[text] == nil { registered[text] = normal }
            lock.unlock()
        }
        return text
    }
    static func hints() -> [String: String] {
        lock.lock()
        defer { lock.unlock() }
        return registered
    }

    /// What the strip shows for `text` (v36 coordinator: "treat it like a tip"): `text` itself when it `fits` at the minimum size
    /// or holds no hint; otherwise `text` with each hint in it replaced by its plain status, so the status line is as it was
    /// before the hint existed for that moment. Portrait and the help never use this.
    static func stripStatus(_ text: String, _ hints: [String: String], _ fits: (String) -> Bool) -> String {
        let inside = hints.keys.filter { text.contains($0) }.sorted { $0.count > $1.count }
        if inside.isEmpty || fits(text) { return text }
        var out = text
        for h in inside { out = out.replacingOccurrences(of: h, with: hints[h] ?? h) }
        return out
    }

    /// A score cell's width in the strip: the name over the score (with room for the serve mark beside the score, so the cell
    /// never resizes when the serve changes), `pad` at each side, between `least` and `most`.
    static func cellWidth(_ name: Double, _ score: Double, _ serve: Double, _ pad: Double, _ least: Double, _ most: Double) -> Double {
        min(max(max(name, score + serve) + 2 * pad, least), most)
    }
}
