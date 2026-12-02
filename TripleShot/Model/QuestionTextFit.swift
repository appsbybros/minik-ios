import Foundation

// Port of model/QuestionTextFit.kt (Android 2ba5512), statement by statement.
// Kotlin `object QuestionTextFit` -> an enum with static members (`const val` -> `static let`). Kotlin works on the
// String's UTF-16 chars, so every index here is a UTF-16 unit index into `[UInt16]` (`text[i]` is a Java `char`) and
// the StringBuilder is a `[UInt16]`. The Java character classes are those of a single UTF-16 char:
// `Char.isWhitespace()` is AndroidKit `kIsWhitespace`; `Character.isLetter` is general category L* (false for a
// surrogate), as in QuestionBidi.swift. `BREAK` (U+200B) is written as an escape. Every function has the labelled
// form (the Kotlin parameter names) and the positional form; `heightScale`'s `current` keeps its default of 1.
//
// The break chances need nothing new from AndroidKit: the TextView line breaker (AWidgetsTextLayout.swift) finds its
// break opportunities with ICU's line-break rules (CFStringTokenizer kCFStringTokenizerUnitLineBreak), where U+200B
// is a break opportunity (UAX #14 LB8), as in minikin, and it is default-ignorable, so it is drawn as nothing.

/**
 * Whole questions and answers on every quiz screen (owner, 2026-12-02: "we must see the whole question").
 *
 * A text is never cut with "..." or clipped. It wraps onto as many lines as it needs, and its card grows. Two
 * things can still make a line wider than its card, because a line can only break between words:
 *  - a long run of code without spaces ("renderer.setPixelRatio(window.devicePixelRatio)"). [withCodeBreaks]
 *    adds invisible break chances inside such a run, where code is usually wrapped: after an opening bracket, a
 *    comma, a semicolon, an equals sign or a slash, and before a dot that starts a member name (".append(1)").
 *  - one long word that has no such place ("ExpressionChangedAfterItHasBeenCheckedError"). Then the whole text
 *    steps down in size until its widest unbreakable piece fits ([fittedTextSize]), but never below the
 *    minimum the screen allows. Only past that minimum would the line break inside the word.
 *
 * The break chances are U+200B ZERO WIDTH SPACE: not drawn, not a letter for right-to-left ordering, and only
 * added to what is shown. Saved answers, statistics and ids keep the original text.
 */
enum QuestionTextFit {
    /** U+200B ZERO WIDTH SPACE: a place where a line may break, drawn as nothing. */
    static let BREAK: Character = "\u{200B}"

    /** Runs without spaces shorter than this never need a break chance on any screen of the game. */
    static let LONG_RUN: Int = 14

    /** The smallest step-down for a long word: three quarters of the screen's normal size. */
    static let MIN_SCALE: Float = 0.75

    private static let BREAK_UNIT: UInt16 = 0x200B
    private static let DOT: UInt16 = 0x2E
    private static let UNDERSCORE: UInt16 = 0x5F

    private static let BREAK_AFTER: [UInt16] = Array("([{,;=/".utf16)
    private static let CLOSING: [UInt16] = Array(")]}".utf16)

    /** [text] with break chances inside each long run of code; short words and normal sentences are unchanged. */
    static func withCodeBreaks(text: String) -> String {
        if text.isEmpty { return text }
        let units = Array(text.utf16)
        var out: [UInt16] = []
        out.reserveCapacity(units.count + 8)
        var i = 0
        while i < units.count {
            if isSpace(units[i]) {
                out.append(units[i])
                i += 1
                continue
            }
            var end = i
            while end < units.count && !isSpace(units[end]) { end += 1 }
            appendRun(units, i, end, &out)
            i = end
        }
        return String(decoding: out, as: UTF16.self)
    }

    static func withCodeBreaks(_ text: String) -> String {
        return withCodeBreaks(text: text)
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
        let usable = available * Float(0.98)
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

    private static func appendRun(_ text: [UInt16], _ start: Int, _ end: Int, _ out: inout [UInt16]) {
        var visible = 0
        for k in start..<end where !isIsolateControl(text[k]) { visible += 1 }
        if visible < LONG_RUN {
            out.append(contentsOf: text[start..<end])
            return
        }
        for k in start..<end {
            let c = text[k]
            if c == DOT && breaksBeforeDot(text, start, end, k) && !out.isEmpty && out[out.count - 1] != BREAK_UNIT {
                out.append(BREAK_UNIT)
            }
            out.append(c)
            if BREAK_AFTER.contains(c) && breaksAfter(text, end, k) { out.append(BREAK_UNIT) }
        }
    }

    /** "a.b(" or ").method": a dot between a name or a closing bracket and a letter, not a decimal point. */
    private static func breaksBeforeDot(_ text: [UInt16], _ start: Int, _ end: Int, _ at: Int) -> Bool {
        guard let before = previousVisible(text, start, at) else { return false }
        guard let after = nextVisible(text, end, at) else { return false }
        if !isLetter(after) && after != UNDERSCORE { return false }
        return isLetter(before) || CLOSING.contains(before) || before == UNDERSCORE
    }

    /**
     * After "(" "[" "{" "," ";" "=" "/" when more of the run follows, but never inside an empty pair "()" or an
     * operator of several symbols ("==", "=>", "//", "/=").
     */
    private static func breaksAfter(_ text: [UInt16], _ end: Int, _ at: Int) -> Bool {
        guard let next = nextVisible(text, end, at) else { return false }
        return !CLOSING.contains(next) && !BREAK_AFTER.contains(next) && !OPERATOR_PARTS.contains(next)
    }

    private static let OPERATOR_PARTS: [UInt16] = Array(".=<>!&|+-*%^~?:".utf16)

    private static func previousVisible(_ text: [UInt16], _ start: Int, _ at: Int) -> UInt16? {
        var k = at - 1
        while k >= start {
            if !isIsolateControl(text[k]) { return text[k] }
            k -= 1
        }
        return nil
    }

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

    /** `java.lang.Character.isLetter(char)`: general category Lu, Ll, Lt, Lm or Lo (a surrogate is not). */
    private static func isLetter(_ c: UInt16) -> Bool {
        guard let scalar = Unicode.Scalar(c) else { return false }
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter:
            return true
        default:
            return false
        }
    }
}
