import Foundation

// Port of model/QuestionBidi.kt (Android f5bc7f9), statement by statement. Kotlin `object` -> an enum with static
// members. Kotlin works on the String's UTF-16 chars, so every index here is a UTF-16 unit index into `[UInt16]`
// (`text[i]` is a Java `char`). The Java character classes are those of a single UTF-16 char:
// - `Char.isWhitespace()` is AndroidKit `kIsWhitespace`; `isBlank()` is `kotlinIsBlank`;
// - `Character.isLetter` / `isDigit` / `isLetterOrDigit` are the general categories L* / Nd (false for a surrogate);
// - `Character.getDirectionality` R or AL: Swift has no bidi-class query, so `isStrongRtl` lists the BMP blocks
//   whose letters are R or AL (Hebrew is decided by `isHebrew` before it), minus their marks (NSM), digits (AN, EN),
//   format and neutral characters. It only matters for non-Hebrew right-to-left scripts, which no bank uses.
// iOS fix (an Android bug): a low surrogate right after its high surrogate never starts a run, so an isolate is
// never put inside an emoji's surrogate pair (Android would split the pair after a Hebrew letter, e.g. "שלום😀",
// and show two broken characters).

/**
 * Display text for questions, answers and explanations in a right-to-left (Hebrew) screen.
 *
 * Inside a Hebrew paragraph, the neutral characters at the ends of a Latin or code run (brackets, dots, quotes,
 * operators, a leading minus) take the paragraph's right-to-left direction, so "p.getX()" shows as "()p.getX".
 * Each such run is wrapped in a Unicode left-to-right isolate (LRI ... PDI): it keeps its own order, and the
 * Hebrew around it keeps the Hebrew order. A text with no Hebrew letter at all (a code answer, a number) becomes
 * one left-to-right isolate, while the paragraph, and so the alignment, stays right-to-left.
 *
 * A run starts at a Latin letter, a digit, or a code symbol not glued to a Hebrew letter ("ב-get(i)" keeps its
 * Hebrew prefix outside), and ends before the next Hebrew letter or line break; a quoted Hebrew string inside code,
 * as in Buffer.from("שלום"), stays in the run. Before it is isolated, the run gives back what belongs to the Hebrew
 * sentence: surrounding spaces, a comma or full stop opening it, the sentence's closing . , : (and ! ? when nothing
 * follows on the line) unless they continue an operator, a bracket or quote it does not pair itself, and a hyphen
 * joined to a following Hebrew word ("HTML-ים").
 *
 * Calling it again on its own output gives the same text: existing isolates are removed and rebuilt.
 */
enum QuestionBidi {
    /** U+2066 LEFT-TO-RIGHT ISOLATE. */
    static let LRI: Character = "\u{2066}"

    /** U+2069 POP DIRECTIONAL ISOLATE. */
    static let PDI: Character = "\u{2069}"

    private static let LRI_UNIT: UInt16 = 0x2066
    private static let PDI_UNIT: UInt16 = 0x2069

    private static let SENTENCE_END: [UInt16] = Array(".,:".utf16)
    private static let QUOTES: [UInt16] = Array("\"'`".utf16)
    private static let OPENING: [UInt16] = Array("([{".utf16)
    private static let CLOSING: [UInt16] = Array(")]}".utf16)

    /** Code characters right before a quote that opens a string literal: from("..."), alt="...", f('...'). */
    private static let LITERAL_LEAD: [UInt16] = Array("([{=,+:".utf16)

    private static let NEWLINE: UInt16 = 0x0A
    private static let SPACE: UInt16 = 0x20

    private static func unit(_ s: String) -> UInt16 { return s.utf16.first! }

    /** [text] for a right-to-left screen when [rtl], otherwise unchanged. */
    static func forDisplay(text: String, rtl: Bool) -> String {
        return rtl ? forRtl(text) : text
    }

    /// Kotlin positional call form `QuestionBidi.forDisplay(text, rtl)`.
    static func forDisplay(_ text: String, _ rtl: Bool) -> String {
        return forDisplay(text: text, rtl: rtl)
    }

    /** [text] for a right-to-left screen: Hebrew keeps its order, code and Latin runs read left to right. */
    static func forRtl(_ text: String) -> String {
        let plainUnits = Array(text.utf16).filter { !isIsolateControl($0) }
        let plain = string(plainUnits)
        if plain.kotlinIsBlank { return plain }
        if !plainUnits.contains(where: { isRtl($0) }) {
            // One isolate per line: an isolate cannot cross a paragraph break.
            var lines: [[UInt16]] = [[]]
            for u in plainUnits {
                if u == NEWLINE { lines.append([]) } else { lines[lines.count - 1].append(u) }
            }
            var out: [UInt16] = []
            for (index, line) in lines.enumerated() {
                if index > 0 { out.append(NEWLINE) }
                if string(line).kotlinIsBlank {
                    out.append(contentsOf: line)
                } else {
                    out.append(LRI_UNIT)
                    out.append(contentsOf: line)
                    out.append(PDI_UNIT)
                }
            }
            return string(out)
        }
        return isolateLatinRuns(plain)
    }

    /// Kotlin named call form `QuestionBidi.forRtl(text = ...)`.
    static func forRtl(text: String) -> String {
        return forRtl(text)
    }

    /** Wraps every Latin or code run inside Hebrew text in LRI ... PDI. Text without Hebrew comes back unchanged. */
    static func isolateLatinRuns(_ textString: String) -> String {
        let text = Array(textString.utf16)
        if !text.contains(where: { isRtl($0) }) { return textString }
        var out: [UInt16] = []
        out.reserveCapacity(text.count + 16)
        var i = 0
        while i < text.count {
            if !startsRun(text, i) {
                out.append(text[i])
                i += 1
                continue
            }
            let end = runEnd(text, i)
            let (start, stop) = trimRun(text, i, end)
            if stop > start && worthIsolating(text, start, stop) {
                out.append(contentsOf: text[i..<start])
                out.append(LRI_UNIT)
                out.append(contentsOf: text[start..<stop])
                out.append(PDI_UNIT)
                out.append(contentsOf: text[stop..<end])
            } else {
                out.append(contentsOf: text[i..<end])
            }
            i = end
        }
        return string(out)
    }

    /// Kotlin named call form `QuestionBidi.isolateLatinRuns(text = ...)`.
    static func isolateLatinRuns(text: String) -> String {
        return isolateLatinRuns(text)
    }

    /** A Hebrew character (letters, points, punctuation, presentation forms) or any other right-to-left one. */
    static func isRtl(_ c: UInt16) -> Bool {
        if isHebrew(c) { return true }
        return isStrongRtl(c)
    }

    /// `isRtl` of a Swift Character that is one UTF-16 unit (false otherwise).
    static func isRtl(_ c: Character) -> Bool {
        let units = Array(String(c).utf16)
        return units.count == 1 && isRtl(units[0])
    }

    private static func isHebrew(_ c: UInt16) -> Bool {
        return (0x0590...0x05FF).contains(c) || (0xFB1D...0xFB4F).contains(c)
    }

    /**
     * `Character.getDirectionality(c)` is DIRECTIONALITY_RIGHT_TO_LEFT (R) or DIRECTIONALITY_RIGHT_TO_LEFT_ARABIC
     * (AL), for a char outside the Hebrew ranges of [isHebrew].
     */
    private static func isStrongRtl(_ c: UInt16) -> Bool {
        if c == 0x200F || c == 0x061C { return true } // RIGHT-TO-LEFT MARK (R), ARABIC LETTER MARK (AL)
        let rtlBlock = (0x0600...0x08FF).contains(c) || (0xFB50...0xFDFF).contains(c) || (0xFE70...0xFEFE).contains(c)
        if !rtlBlock { return false }
        // Neutral (ON, CS, ET) and Arabic-number (AN) characters of those blocks.
        switch c {
        case 0x0606, 0x0607, 0x0609, 0x060A, 0x060C, 0x060E, 0x060F, 0x066A, 0x066B, 0x066C, 0x06DD, 0x06DE, 0x06E9,
             0x08E2, 0xFD3E, 0xFD3F, 0xFDFD:
            return false
        default:
            break
        }
        guard let scalar = Unicode.Scalar(c) else { return false }
        switch scalar.properties.generalCategory {
        case .nonspacingMark, .enclosingMark, .spacingMark, .decimalNumber, .format, .control:
            return false
        default:
            return true
        }
    }

    /** LRI, RLI, FSI and PDI (U+2066 to U+2069). */
    private static func isIsolateControl(_ c: UInt16) -> Bool {
        return (0x2066...0x2069).contains(c)
    }

    private static func isLineBreak(_ c: UInt16) -> Bool {
        return c == 0x0A || c == 0x0D || c == 0x2028 || c == 0x2029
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

    /** `java.lang.Character.isDigit(char)`: general category Nd. */
    private static func isDigit(_ c: UInt16) -> Bool {
        guard let scalar = Unicode.Scalar(c) else { return false }
        return scalar.properties.generalCategory == .decimalNumber
    }

    private static func isLetterOrDigit(_ c: UInt16) -> Bool {
        return isLetter(c) || isDigit(c)
    }

    private static func isLatinOrDigit(_ c: UInt16) -> Bool {
        return (isLetter(c) && !isRtl(c)) || isDigit(c)
    }

    private static func startsRun(_ text: [UInt16], _ i: Int) -> Bool {
        let c = text[i]
        if kIsWhitespace(c) || isRtl(c) || isIsolateControl(c) { return false }
        // iOS fix: the second half of a surrogate pair belongs to the first half (see the header).
        if UTF16.isTrailSurrogate(c) && i > 0 && UTF16.isLeadSurrogate(text[i - 1]) { return false }
        if isLatinOrDigit(c) { return true }
        // A symbol glued to a Hebrew letter belongs to the Hebrew word: "ב-", "צה\"ל", "ג'".
        return i == 0 || !isHebrew(text[i - 1])
    }

    /** The run goes on until a right-to-left character or a line break, through quoted Hebrew inside code. */
    private static func runEnd(_ text: [UInt16], _ from: Int) -> Int {
        var end = from
        while end < text.count && !isLineBreak(text[end]) {
            if isRtl(text[end]) {
                guard let close = hebrewLiteralEnd(text, from, end) else { break }
                end = close
            }
            end += 1
        }
        return end
    }

    /**
     * When the run stops at Hebrew right after an opening quote of a code string literal ("from(\"", "alt=\""),
     * the index of the closing quote on the same line, else null.
     */
    private static func hebrewLiteralEnd(_ text: [UInt16], _ from: Int, _ at: Int) -> Int? {
        let quoteAt = at - 1
        if quoteAt - 1 < from { return nil }
        let quote = text[quoteAt]
        if !QUOTES.contains(quote) || !LITERAL_LEAD.contains(text[quoteAt - 1]) { return nil }
        if count(text, from, at, quote) % 2 == 0 { return nil }
        var k = at
        while k < text.count && !isLineBreak(text[k]) {
            if text[k] == quote { return k }
            k += 1
        }
        return nil
    }

    private static func trimRun(_ text: [UInt16], _ from: Int, _ to: Int) -> (Int, Int) {
        var start = from
        var stop = to
        var changed: Bool
        repeat {
            changed = false
            while stop > start && kIsWhitespace(text[stop - 1]) { stop -= 1 }
            while start < stop && kIsWhitespace(text[start]) { start += 1 }
            if stop > start && dropLast(text, start, stop, to) {
                stop -= 1
                changed = true
            }
            if stop > start && dropFirst(text, start, stop) {
                start += 1
                changed = true
            }
        } while changed && stop > start
        return (start, stop)
    }

    private static func dropLast(_ text: [UInt16], _ start: Int, _ stop: Int, _ to: Int) -> Bool {
        let last = text[stop - 1]
        // Punctuation ends the Hebrew sentence ("Node.js.", "C++?"), unless it continues an operator: ?. ?? !! ... ::
        let previous: UInt16 = stop - 1 > start ? text[stop - 2] : SPACE
        if SENTENCE_END.contains(last) {
            return !Array("?!.:".utf16).contains(previous)
        }
        // "typeof null?" and "x!!?" end the question; "try? ..." with more on the line is Swift.
        if last == unit("?") {
            return !Array("?.:".utf16).contains(previous) && restOfLineHasNoWords(text, stop)
        }
        if last == unit("!") {
            return !Array("?!.:".utf16).contains(previous) && restOfLineHasNoWords(text, stop)
        }
        if let index = CLOSING.firstIndex(of: last) {
            return count(text, start, stop, last) > count(text, start, stop, OPENING[index])
        }
        if let index = OPENING.firstIndex(of: last) {
            return count(text, start, stop, last) > count(text, start, stop, CLOSING[index])
        }
        if QUOTES.contains(last) {
            return count(text, start, stop, last) % 2 == 1
        }
        // "HTML-ים": the hyphen joins the Hebrew suffix that follows it.
        if last == unit("-") {
            return stop == to && to < text.count && isRtl(text[to])
        }
        return false
    }

    private static func dropFirst(_ text: [UInt16], _ start: Int, _ stop: Int) -> Bool {
        let first = text[start]
        if let index = OPENING.firstIndex(of: first) {
            return count(text, start, stop, first) > count(text, start, stop, CLOSING[index])
        }
        if let index = CLOSING.firstIndex(of: first) {
            return count(text, start, stop, first) > count(text, start, stop, OPENING[index])
        }
        if QUOTES.contains(first) {
            return count(text, start, stop, first) % 2 == 1
        }
        // ", C2H4" after a Hebrew remark: the comma is the sentence's (".js" or ":root" are not followed by a space).
        if first == unit(",") || first == unit(".") || first == unit(";") {
            return start + 1 < stop && kIsWhitespace(text[start + 1])
        }
        return false
    }

    private static func restOfLineHasNoWords(_ text: [UInt16], _ from: Int) -> Bool {
        var k = from
        while k < text.count && !isLineBreak(text[k]) {
            if isLetterOrDigit(text[k]) { return false }
            k += 1
        }
        return true
    }

    /**
     * A run with a Latin letter or digit, or an operator of two or more symbols ("==", "=>", "&&", "?."). Prose
     * punctuation ("...", "?!") is left to the Hebrew sentence.
     */
    private static func worthIsolating(_ text: [UInt16], _ start: Int, _ stop: Int) -> Bool {
        let run = text[start..<stop]
        if run.contains(where: { isLatinOrDigit($0) }) { return true }
        let symbols = run.filter { !kIsWhitespace($0) }
        let prose = Array(".!?".utf16)
        return symbols.count >= 2 && (symbols.contains { !prose.contains($0) } || containsQuestionDot(symbols))
    }

    /// Kotlin `"?." in symbols`.
    private static func containsQuestionDot(_ symbols: [UInt16]) -> Bool {
        if symbols.count < 2 { return false }
        for k in 0..<(symbols.count - 1) where symbols[k] == unit("?") && symbols[k + 1] == unit(".") { return true }
        return false
    }

    private static func count(_ text: [UInt16], _ start: Int, _ stop: Int, _ c: UInt16) -> Int {
        var n = 0
        for k in kuntil(start, stop) where text[k] == c { n += 1 }
        return n
    }

    private static func string(_ units: [UInt16]) -> String {
        return String(decoding: units, as: UTF16.self)
    }
}
