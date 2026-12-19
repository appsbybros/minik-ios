import Foundation

// Port of model/QuestionTextFit.kt (Android 8720cf8), statement by statement. Android 8720cf8 (0a51036, c5defc9):
// a run of code gets break chances only when the caller's `tooWide` says it is wider than the line (WholeText
// measures it), only after "(" "{" "," ";" "=" "/" with at least MIN_PIECE characters of code on each side, never
// before a dot and never inside an index; in a Hebrew sentence only the part inside a direction isolate counts as code.
// Kotlin's `tooWide: (String) -> Boolean = { false }` is a non-escaping closure with the same default.
// Kotlin `object QuestionTextFit` -> an enum with static members (`const val` -> `static let`). Kotlin works on the
// String's UTF-16 chars, so every index here is a UTF-16 unit index into `[UInt16]` (`text[i]` is a Java `char`) and
// the StringBuilder is a `[UInt16]`. The Java character classes are those of a single UTF-16 char:
// `Char.isWhitespace()` is AndroidKit `kIsWhitespace`. `BREAK` (U+200B) is written as an escape. Every function
// has the labelled form (the Kotlin parameter names) and the positional form; `heightScale`'s `current` keeps its
// default of 1.
//
// The break chances need nothing new from AndroidKit: the TextView line breaker (AWidgetsTextLayout.swift) finds its
// break opportunities with ICU's line-break rules (CFStringTokenizer kCFStringTokenizerUnitLineBreak), where U+200B
// is a break opportunity (UAX #14 LB8), as in minikin, and it is default-ignorable, so it is drawn as nothing.

/**
 * Whole questions and answers on every quiz screen (owner, 2026-12-02: "we must see the whole question").
 *
 * A text is never cut with "..." or clipped. It wraps onto as many lines as it needs, and its card grows. Two
 * things can still make a line wider than its card, because a line can only break between words:
 *  - a run of code without spaces that is wider than the line ("renderer.setPixelRatio(window.devicePixelRatio)").
 *    [withCodeBreaks] adds invisible break chances inside such a run, at places where both pieces read on their own
 *    (below);
 *  - one long word that has no such place ("ExpressionChangedAfterItHasBeenCheckedError"). Then the whole text
 *    steps down in size until its widest unbreakable piece fits ([fittedTextSize]), but never below the
 *    minimum the screen allows. Only past that minimum would the line break inside the word.
 *
 * The break chances are U+200B ZERO WIDTH SPACE: not drawn, not a letter for right-to-left ordering, and only
 * added to what is shown. Saved answers, statistics and ids keep the original text.
 *
 * Where code may break (owner, 2026-12-02: prog_python_178 in Hebrew showed `d["a"]` alone at the end of line 1 and
 * ",.append(1)" on line 2; in English it broke as `d["a"].append(` / `1)`). In a right-to-left line the piece of code
 * reads left to right and the Hebrew that follows touches the piece's first character, so a break inside an
 * expression leaves a stub such as `d["a"]` next to the Hebrew before it and a continuation such as ".append(1)"
 * whose dot touches the sentence's comma (",." reads as doubled punctuation). The same rule holds in both languages:
 *  - a run of code that fits on one line gets no break chance: Android breaks the code only at its spaces (between
 *    statements and words) and otherwise moves the whole run to the next line;
 *  - only a run wider than a whole line ([withCodeBreaks]'s tooWide says which) gets break chances, and only after
 *    "(" "{" "," ";" "=" "/" with at least [MIN_PIECE] characters of code on each side, never before a dot and never
 *    inside an index such as `d["a"]`;
 *  - a run with no such place keeps the step-down in size ([fittedTextSize]).
 * In Hebrew text the code is the part inside a left-to-right isolate made by [QuestionBidi]; a Hebrew prefix ("ל-")
 * or the sentence's own punctuation next to it is not counted as code.
 */
enum QuestionTextFit {
    /** U+200B ZERO WIDTH SPACE: a place where a line may break, drawn as nothing. */
    static let BREAK: Character = "\u{200B}"

    /** Runs without spaces shorter than this never need a break chance on any screen of the game (not measured). */
    static let LONG_RUN: Int = 14

    /** The smallest step-down for a long word: three quarters of the screen's normal size. */
    static let MIN_SCALE: Float = 0.75

    /** The share of a line that a piece may fill: the 2% left absorbs rounding of measured widths. */
    static let FIT_MARGIN: Float = 0.98

    /** The fewest characters of code a piece of a broken run keeps on each side of the break. */
    static let MIN_PIECE: Int = 4

    private static let BREAK_UNIT: UInt16 = 0x200B

    /** Characters after which code may break: no "[" (an index) and no dot (see the class comment). */
    private static let BREAK_AFTER: [UInt16] = Array("({,;=/".utf16)

    /** Characters that never start a piece after a break: a closing bracket, or more of an opening sequence "([". */
    private static let NO_BREAK_BEFORE: [UInt16] = Array("([{,;=/)]}".utf16)

    /**
     * [text] with break chances inside each run of code that [tooWide] says cannot fit on one line (it gets the run as
     * shown, without isolate marks), at the readable places described in the class comment. Without [tooWide] no run
     * gets any; short words and normal sentences are always unchanged.
     */
    static func withCodeBreaks(text: String, tooWide: (String) -> Bool = { _ in false }) -> String {
        if text.isEmpty { return text }
        let units = Array(text.utf16)
        var out: [UInt16] = []
        out.reserveCapacity(units.count + 8)
        var isolateDepth = 0
        var i = 0
        while i < units.count {
            if isSpace(units[i]) {
                out.append(units[i])
                i += 1
                continue
            }
            var end = i
            while end < units.count && !isSpace(units[end]) { end += 1 }
            isolateDepth = appendRun(units, i, end, &out, isolateDepth, tooWide)
            i = end
        }
        return String(decoding: out, as: UTF16.self)
    }

    /// Kotlin positional call forms `withCodeBreaks(text)` and `withCodeBreaks(text) { run -> ... }`.
    static func withCodeBreaks(_ text: String, _ tooWide: (String) -> Bool = { _ in false }) -> String {
        return withCodeBreaks(text: text, tooWide: tooWide)
    }

    /**
     * The pieces of [text] that a line cannot break inside: split at spaces, line breaks and [BREAK]. Direction
     * isolates (U+2066 to U+2069) are dropped: they take no room.
     */
    static func unbreakablePieces(text: String) -> [String] {
        var pieces: [String] = []
        var piece: [UInt16] = []
        for c in text.utf16 {
            if isSpace(c) {
                if !piece.isEmpty { pieces.append(String(decoding: piece, as: UTF16.self)) }
                piece.removeAll()
            } else if isIsolateControl(c) {
                // Unit
            } else {
                piece.append(c)
            }
        }
        if !piece.isEmpty { pieces.append(String(decoding: piece, as: UTF16.self)) }
        return pieces
    }

    static func unbreakablePieces(_ text: String) -> [String] {
        return unbreakablePieces(text: text)
    }

    /// Kotlin `unbreakablePieces(text: CharSequence)` called with a spanned text: its characters (toString()).
    static func unbreakablePieces(_ text: ACharSequence) -> [String] {
        return unbreakablePieces(text: text.aw_plain)
    }

    /**
     * The text size that lets a piece [widestAtNormal] wide (measured at [normalSize]) fit in [available], never
     * above [normalSize] nor below [minSize]. Text width grows in proportion to its size; a 2% margin absorbs
     * rounding of the measured widths.
     */
    static func fittedTextSize(normalSize: Float, minSize: Float, widestAtNormal: Float, available: Float) -> Float {
        if widestAtNormal <= 0 || available <= 0 { return normalSize }
        let usable = available * FIT_MARGIN
        if widestAtNormal <= usable { return normalSize }
        return (normalSize * usable / widestAtNormal).coerceIn(Swift.min(minSize, normalSize), normalSize)
    }

    static func fittedTextSize(_ normalSize: Float, _ minSize: Float, _ widestAtNormal: Float, _ available: Float) -> Float {
        return fittedTextSize(normalSize: normalSize, minSize: minSize, widestAtNormal: widestAtNormal, available: available)
    }

    /**
     * The size step for a question card whose content is [contentHeight] tall in [roomHeight] (landscape, small
     * phones): 1 when it fits, else the ratio of the two, never below [MIN_SCALE]. Past that minimum the card
     * scrolls, as the last resort.
     */
    static func heightScale(contentHeight: Int, roomHeight: Int, current: Float = 1) -> Float {
        if contentHeight <= 0 || roomHeight <= 0 || contentHeight <= roomHeight { return current }
        // Kotlin `current * roomHeight / contentHeight`: Float times Int, then divided by Int, in Float.
        return (current * Float(roomHeight) / Float(contentHeight)).coerceIn(MIN_SCALE, current)
    }

    static func heightScale(_ contentHeight: Int, _ roomHeight: Int, _ current: Float = 1) -> Float {
        return heightScale(contentHeight: contentHeight, roomHeight: roomHeight, current: current)
    }

    /** Appends the run [start, end) with its break chances; returns the isolate depth after it. */
    private static func appendRun(
        _ text: [UInt16],
        _ start: Int,
        _ end: Int,
        _ out: inout [UInt16],
        _ depthBefore: Int,
        _ tooWide: (String) -> Bool
    ) -> Int {
        // The run's code: the part inside an isolate when the run has one (code in a Hebrew sentence), else all of it.
        var visible = 0
        var isolated = 0
        var depth = depthBefore
        for k in start..<end {
            let c = text[k]
            if isIsolateControl(c) {
                depth = nextDepth(depth, c)
            } else {
                visible += 1
                if depth > 0 { isolated += 1 }
            }
        }
        let onlyIsolated = isolated > 0
        let codeTotal = onlyIsolated ? isolated : visible
        // Kotlin `text.substring(start, end).filterNot(::isIsolateControl)`, asked only for a long run.
        let split = visible >= LONG_RUN && tooWide(
            String(decoding: text[start..<end].filter { !isIsolateControl($0) }, as: UTF16.self)
        )
        depth = depthBefore
        var codeBefore = 0
        for k in start..<end {
            let c = text[k]
            out.append(c)
            if isIsolateControl(c) {
                depth = nextDepth(depth, c)
                continue
            }
            if onlyIsolated && depth == 0 { continue }
            codeBefore += 1
            if
                split && BREAK_AFTER.contains(c) && breaksAfter(text, end, k) &&
                codeBefore >= MIN_PIECE && codeTotal - codeBefore >= MIN_PIECE
            {
                out.append(BREAK_UNIT)
            }
        }
        return depth
    }

    /**
     * When more of the run follows, but never inside an empty pair "()", inside an opening sequence such as "([", or
     * inside an operator of several symbols ("==", "=>", "//", "/=").
     */
    private static func breaksAfter(_ text: [UInt16], _ end: Int, _ at: Int) -> Bool {
        guard let next = nextVisible(text, end, at) else { return false }
        return !NO_BREAK_BEFORE.contains(next) && !OPERATOR_PARTS.contains(next)
    }

    private static let OPERATOR_PARTS: [UInt16] = Array(".=<>!&|+-*%^~?:".utf16)

    private static func nextVisible(_ text: [UInt16], _ end: Int, _ at: Int) -> UInt16? {
        var k = at + 1
        while k < end {
            if !isIsolateControl(text[k]) { return text[k] }
            k += 1
        }
        return nil
    }

    private static func isSpace(_ c: UInt16) -> Bool {
        return kIsWhitespace(c) || c == BREAK_UNIT
    }

    private static func isIsolateControl(_ c: UInt16) -> Bool {
        return c >= 0x2066 && c <= 0x2069
    }

    /** The isolate depth after the control [c]: U+2069 POP DIRECTIONAL ISOLATE closes one, the others open one. */
    private static func nextDepth(_ depth: Int, _ c: UInt16) -> Int {
        return c == 0x2069 ? (depth - 1).coerceAtLeast(0) : depth + 1
    }
}
