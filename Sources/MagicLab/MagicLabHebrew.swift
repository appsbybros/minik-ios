import Foundation

// The Hebrew pieces of the Magic Lab (מעבדת הקסמים): vowels, nikud marks and syllables. Android
// magiclab/LabHebrew.kt (Minik 1.25.0, f322517), plain Swift and unit tested.
//
// The child learns how to *read* the marks, not their names (the owner's plan): two marks that make the same
// vowel (קמץ and פתח, סגול and צירה, שורוק and קובוץ, חולם with or without ו) are taught together.
//
// Everything works on Unicode scalars: Swift's Character joins a Hebrew letter and its marks into one grapheme,
// while Android's Kotlin Char is one UTF-16 unit, one mark each (every Hebrew letter and mark is one unit).

/// The five vowels, in Android's order (Vowel.entries: A, I, O, E, U).
enum LabVowel: Int, CaseIterable, Hashable, Sendable {
    case a, i, o, e, u

    /// Android's enum name ("A"), used in sound keys.
    var name: String {
        switch self {
        case .a: return "A"
        case .i: return "I"
        case .o: return "O"
        case .e: return "E"
        case .u: return "U"
        }
    }
}

enum LabNikud {
    static let shva: Unicode.Scalar = "\u{05B0}"
    static let hatafSegol: Unicode.Scalar = "\u{05B1}"
    static let hatafPatach: Unicode.Scalar = "\u{05B2}"
    static let hatafKamatz: Unicode.Scalar = "\u{05B3}"
    static let hirik: Unicode.Scalar = "\u{05B4}"
    static let tsere: Unicode.Scalar = "\u{05B5}"
    static let segol: Unicode.Scalar = "\u{05B6}"
    static let patach: Unicode.Scalar = "\u{05B7}"
    static let kamatz: Unicode.Scalar = "\u{05B8}"
    static let holam: Unicode.Scalar = "\u{05B9}"
    static let holamForVav: Unicode.Scalar = "\u{05BA}"
    static let kubutz: Unicode.Scalar = "\u{05BB}"
    static let dagesh: Unicode.Scalar = "\u{05BC}"
    static let rafe: Unicode.Scalar = "\u{05BF}"
    static let shinDot: Unicode.Scalar = "\u{05C1}"
    static let sinDot: Unicode.Scalar = "\u{05C2}"
    static let kamatzKatan: Unicode.Scalar = "\u{05C7}"
    static let vav: Unicode.Scalar = "\u{05D5}"

    /// A Hebrew point or accent (not a letter, not the maqaf, paseq, sof pasuq or nun hafukha).
    static func isMark(_ c: Unicode.Scalar) -> Bool {
        (0x0591 ... 0x05C7).contains(c.value) && c.value != 0x05BE && c.value != 0x05C0 && c.value != 0x05C3 && c.value != 0x05C6
    }

    static func isLetter(_ c: Unicode.Scalar) -> Bool {
        (0x05D0 ... 0x05EA).contains(c.value)
    }

    /// A string made of exactly these scalars, in this order.
    static func string(_ scalars: [Unicode.Scalar]) -> String {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars)
        return String(view)
    }

    static func scalars(_ text: String) -> [Unicode.Scalar] {
        Array(text.unicodeScalars)
    }

    static func contains(_ text: String, _ scalar: Unicode.Scalar) -> Bool {
        text.unicodeScalars.contains(scalar)
    }

    static func strip(_ text: String) -> String {
        string(text.unicodeScalars.filter { !isMark($0) })
    }

    /// The same text with each letter's marks in one order (shin or sin dot, dagesh, then the vowel), so two
    /// spellings of one syllable compare equal. Fonts draw either order the same.
    static func normalize(_ text: String) -> String {
        var out: [Unicode.Scalar] = []
        for cluster in clusterScalars(text) {
            guard cluster.count > 2 else {
                out.append(contentsOf: cluster)
                continue
            }
            func rank(_ m: Unicode.Scalar) -> Int {
                if m == shinDot || m == sinDot { return 0 }
                if m == dagesh { return 1 }
                return 2
            }
            // A stable sort, as Kotlin's sortedBy.
            let marks = cluster.dropFirst().enumerated().sorted { lhs, rhs in
                let (l, r) = (rank(lhs.element), rank(rhs.element))
                return l != r ? l < r : lhs.offset < rhs.offset
            }.map(\.element)
            out.append(cluster[0])
            out.append(contentsOf: marks)
        }
        return string(out)
    }

    static func marksIn(_ text: String) -> Set<Unicode.Scalar> {
        Set(text.unicodeScalars.filter(isMark))
    }

    /// The marks the Magic Lab never shows: hataf vowels and kamatz katan are never taught (the plan's list),
    /// nor the rafe, the holam for vav and the cantillation.
    static let neverShown: Set<Unicode.Scalar> = {
        var set: Set<Unicode.Scalar> = [hatafSegol, hatafPatach, hatafKamatz, kamatzKatan, rafe, holamForVav]
        for value in 0x0591 ... 0x05AF {
            if let scalar = Unicode.Scalar(value) { set.insert(scalar) }
        }
        return set
    }()

    /// Splits `text` into clusters: a letter with the marks that follow it.
    static func clusterScalars(_ text: String) -> [[Unicode.Scalar]] {
        var out: [[Unicode.Scalar]] = []
        var current: [Unicode.Scalar] = []
        for c in text.unicodeScalars {
            if isMark(c) && !current.isEmpty {
                current.append(c)
            } else {
                if !current.isEmpty { out.append(current) }
                current = [c]
            }
        }
        if !current.isEmpty { out.append(current) }
        return out
    }

    static func clusters(_ text: String) -> [String] {
        clusterScalars(text).map(string)
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The first syllable of a pointed word: its first letter and the vowel heard after it. A ו with a holam
    /// (holam male) or with a dot in it and no vowel of its own (shuruk) right after the letter is that letter's
    /// vowel. Nil when the first letter has no vowel (shva) or the word starts with no letter.
    static func firstSyllable(_ pointed: String) -> LabSyllable? {
        let parts = clusterScalars(trimmed(pointed))
        guard let first = parts.first, let letter = first.first, isLetter(letter) else { return nil }
        let marks = Set(first.dropFirst())
        let hasDagesh = marks.contains(dagesh)
        let dot: Unicode.Scalar? = marks.contains(shinDot) ? shinDot : (marks.contains(sinDot) ? sinDot : nil)
        if let own = LabMark.allCases.first(where: { !$0.withVav && marks.contains($0.char) }) {
            return LabSyllable(letter: letter, mark: own, dagesh: hasDagesh, dot: dot)
        }
        guard parts.count > 1 else { return nil }
        let next = parts[1]
        if next.first == vav {
            let vavMarks = Set(next.dropFirst())
            if vavMarks.contains(holam) { return LabSyllable(letter: letter, mark: .holamMale, dagesh: hasDagesh, dot: dot) }
            if vavMarks == [dagesh] { return LabSyllable(letter: letter, mark: .shuruk, dagesh: hasDagesh, dot: dot) }
        }
        return nil
    }

    /// The whole first syllable as written in `pointed` (the letter, and its ו for holam male or shuruk).
    static func firstSyllableText(_ pointed: String) -> String? {
        firstSyllable(pointed)?.text
    }

    /// The vowels heard in `pointed`, in order (holam male and shuruk count once, with their letter).
    static func vowels(_ pointed: String) -> [LabVowel] {
        var out: [LabVowel] = []
        for (i, part) in clusterScalars(pointed).enumerated() {
            let marks = Set(part.dropFirst())
            if let own = LabMark.allCases.first(where: { !$0.withVav && marks.contains($0.char) }) {
                out.append(own.vowel)
            } else if part.first == vav && marks.contains(holam) {
                out.append(.o)
            } else if part.first == vav && marks == [dagesh] && i > 0 {
                out.append(.u)
            }
        }
        return out
    }

    /// Splits a pointed word into the pieces a child reads one by one: each letter with its marks, and a ו of
    /// holam male or shuruk, a silent י after hirik or tsere, or a silent final ה or א joined to the letter before.
    /// גְּלִידָה -> [גְּ, לִי, דָה].
    static func readingChunks(_ pointed: String) -> [String] {
        let parts = clusterScalars(trimmed(pointed))
        var out: [[Unicode.Scalar]] = []
        for (i, part) in parts.enumerated() {
            let letter = part[0]
            let marks = Set(part.dropFirst())
            let previous = out.last
            let previousMarks = previous.map { Set($0.filter(isMark)) } ?? []
            var joins = false
            if previous != nil {
                if letter == vav && (marks.contains(holam) || marks == [dagesh]) {
                    joins = true
                } else if letter == "\u{05D9}" && marks.isEmpty && (previousMarks.contains(hirik) || previousMarks.contains(tsere)) {
                    joins = true
                } else if (letter == "\u{05D4}" || letter == "\u{05D0}") && marks.isEmpty && i == parts.count - 1 {
                    joins = true
                }
            }
            if joins {
                out[out.count - 1].append(contentsOf: part)
            } else {
                out.append(part)
            }
        }
        return out.map(string)
    }
}

/// A nikud mark that makes a vowel. `withVav`: written as a ו after the letter (holam male "וֹ", shuruk "וּ").
/// The cases keep Android's order (Mark.entries).
enum LabMark: Int, CaseIterable, Hashable, Sendable {
    case kamatz, patach, hirik, holam, holamMale, segol, tsere, kubutz, shuruk

    var vowel: LabVowel {
        switch self {
        case .kamatz, .patach: return .a
        case .hirik: return .i
        case .holam, .holamMale: return .o
        case .segol, .tsere: return .e
        case .kubutz, .shuruk: return .u
        }
    }

    var char: Unicode.Scalar {
        switch self {
        case .kamatz: return LabNikud.kamatz
        case .patach: return LabNikud.patach
        case .hirik: return LabNikud.hirik
        case .holam, .holamMale: return LabNikud.holam
        case .segol: return LabNikud.segol
        case .tsere: return LabNikud.tsere
        case .kubutz: return LabNikud.kubutz
        case .shuruk: return LabNikud.dagesh
        }
    }

    var withVav: Bool { self == .holamMale || self == .shuruk }

    /// The mark on its own, as it is written after a letter: the point, or ו with its point.
    var written: String {
        withVav ? LabNikud.string([LabNikud.vav, char]) : LabNikud.string([char])
    }

    static func forVowel(_ v: LabVowel) -> [LabMark] {
        allCases.filter { $0.vowel == v }
    }
}

/// A syllable: a letter, the mark of its vowel, and a dagesh (בּ כּ פּ ...) or a shin/sin dot. `text` is how it
/// is written: letter, dot, dagesh, then the vowel mark (or ו with its point).
struct LabSyllable: Hashable, Sendable {
    var letter: Unicode.Scalar
    var mark: LabMark
    var dagesh: Bool = false
    var dot: Unicode.Scalar?

    var vowel: LabVowel { mark.vowel }

    var text: String {
        var out: [Unicode.Scalar] = [letter]
        if let dot { out.append(dot) }
        if dagesh { out.append(LabNikud.dagesh) }
        if mark.withVav {
            out.append(LabNikud.vav)
        }
        out.append(mark.char)
        return LabNikud.string(out)
    }

    /// The bare letter (with its shin/sin dot, and a dagesh only where `keepDagesh`).
    func bare(keepDagesh: Bool = false) -> String {
        var out: [Unicode.Scalar] = [letter]
        if let dot { out.append(dot) }
        if keepDagesh && dagesh { out.append(LabNikud.dagesh) }
        return LabNikud.string(out)
    }

    func with(mark other: LabMark) -> LabSyllable {
        var copy = self
        copy.mark = other
        return copy
    }

    func with(dagesh value: Bool) -> LabSyllable {
        var copy = self
        copy.dagesh = value
        return copy
    }

    /// A key that does not depend on which of two equal marks is written.
    var soundKey: String { soundLetter() + vowel.name }

    /// The letter as it sounds: בּ/כּ/פּ with a dagesh are b/k/p, without it v/kh/f; ת ד ג sound the same either
    /// way; ש with a sin dot is s.
    func soundLetter() -> String {
        let letterText = LabNikud.string([letter])
        if "בכפ".unicodeScalars.contains(letter) { return letterText + (dagesh ? "+" : "-") }
        if letter == "\u{05E9}" && dot == LabNikud.sinDot { return "ס" }
        return letterText
    }
}

/// Android's String.hashCode (Java): the Magic Lab keys a sentence and the English bottles' colours by it, so
/// iOS keeps the same numbers (Swift's own hash changes with every launch).
enum LabJavaHash {
    static func of(_ text: String) -> Int32 {
        var h: Int32 = 0
        for unit in text.utf16 {
            h = h &* 31 &+ Int32(unit)
        }
        return h
    }

    /// Kotlin Math.floorMod(hash, n).
    static func floorMod(_ value: Int32, _ n: Int) -> Int {
        let m = Int(value) % n
        return m < 0 ? m + n : m
    }
}
