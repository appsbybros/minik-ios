import CoreGraphics
import Foundation

// Number Bridge ("גשר המספרים של מיניק") and Shape Bridge ("גשר הצורות של מיניק"), Minik Plus games: the
// Letter Bridge without the pictures and arrows (owner's plan, 2026-12-10). The bridge shows a sequence; some of
// its bricks are missing, and the child drags the missing ones from the tray. Numbers: counting on, missing
// numbers at the start, in the middle or at the end, more numbers and bigger ones, then counting by 2, 5 and 10,
// and counting down. Shapes: patterns such as triangle, square, triangle, square. The sequence always goes left
// to right, the way Minik walks over the bridge (and the number line goes).
//
// Android numberbridge/SequenceBridgeRules.kt (ff0c637, a9a3f88). Plain Swift, unit tested
// (Tests/ProductConfigurationTests/SequenceBridgeRulesTests.swift).

/// The two games of the bridge with sequences.
enum SequenceBridgeKind: String, CaseIterable, Hashable, Sendable {
    case numbers
    case shapes

    var maxLevel: Int {
        switch self {
        case .numbers: return 8
        case .shapes: return 5
        }
    }

    /// The menu name of the game, as Android's PracticeKind and the hub's activity id ("numberBridge").
    var activityName: String {
        switch self {
        case .numbers: return "numberBridge"
        case .shapes: return "shapeBridge"
        }
    }
}

/// One bridge. `cells` is the whole sequence, left to right; the bricks of `gaps` are missing and wait in
/// `bricks` (the tray: the missing bricks and the `distractors`, shuffled).
struct SequenceBridgeRound: Hashable, Sendable {
    let kind: SequenceBridgeKind
    let level: Int
    let cells: [String]
    let gaps: [Int]
    let bricks: [String]
    let distractors: [String]

    var signature: String {
        cells.joined(separator: "|") + "@" + gaps.map { String($0) }.joined(separator: ",")
    }

    func isGap(_ cell: Int) -> Bool {
        gaps.contains(cell)
    }
}

/// A number level: `steps` (negative counts down), `length` numbers, `gaps` missing ones.
struct SequenceBridgeNumberLevel: Hashable, Sendable {
    let level: Int
    let steps: [Int]
    var length: Int
    let gaps: Int
    let distractors: Int
    /// The biggest number when counting by 1 or 2 (counting by 5 goes to 50, by 10 to 100).
    let upTo: Int
    var lowest: Int = 1
    /// Level 1: the missing number is in the middle or at the end, never first.
    var gapFirstAllowed = true
    var adjacentGaps = false
}

/// A shape level: patterns made of `patterns` ("AB", "AAB" ...), `length` bricks, `gaps` missing ones.
struct SequenceBridgeShapeLevel: Hashable, Sendable {
    let level: Int
    let patterns: [String]
    var length: Int
    let gaps: Int
    let distractors: Int
    /// Level 1: "what comes next?", the missing brick is the last one.
    var gapLastOnly = false
    /// The pattern's shapes have one colour, so only the shape tells them apart (never only the colour).
    var oneColour = false
}

enum SequenceBridgeRules {
    static let minLevel = LetterBridgeRules.minLevel

    /// How many recent bridges a new one avoids repeating.
    static let recentRounds = 10

    static let shapes = ["circle", "square", "triangle", "star", "heart"]
    static let colours = ["red", "blue", "yellow", "green", "purple"]

    /// A shape brick's label: "#shape:colour" (LetterBridgePainter draws it; a number brick's label is the number).
    static func shapeToken(_ shape: String, _ colour: String) -> String {
        "#\(shape):\(colour)"
    }

    static func isShapeToken(_ label: String) -> Bool {
        label.hasPrefix("#")
    }

    static func numberLevel(_ level: Int) -> SequenceBridgeNumberLevel {
        switch min(max(level, minLevel), SequenceBridgeKind.numbers.maxLevel) {
        case 1:
            return SequenceBridgeNumberLevel(level: 1, steps: [1], length: 3, gaps: 1, distractors: 1, upTo: 10, gapFirstAllowed: false)
        case 2:
            return SequenceBridgeNumberLevel(level: 2, steps: [1], length: 4, gaps: 1, distractors: 2, upTo: 10)
        case 3:
            return SequenceBridgeNumberLevel(level: 3, steps: [1], length: 4, gaps: 1, distractors: 2, upTo: 20, lowest: 0)
        case 4:
            return SequenceBridgeNumberLevel(level: 4, steps: [1], length: 5, gaps: 2, distractors: 2, upTo: 20, lowest: 0)
        case 5:
            return SequenceBridgeNumberLevel(level: 5, steps: [2], length: 4, gaps: 1, distractors: 2, upTo: 20, lowest: 0)
        case 6:
            return SequenceBridgeNumberLevel(level: 6, steps: [10, 5], length: 4, gaps: 1, distractors: 2, upTo: 20, lowest: 0)
        case 7:
            return SequenceBridgeNumberLevel(level: 7, steps: [-1], length: 4, gaps: 1, distractors: 2, upTo: 20, lowest: 0)
        default:
            return SequenceBridgeNumberLevel(
                level: 8, steps: [1, 2, 5, 10, -1], length: 5, gaps: 2, distractors: 2, upTo: 30, lowest: 0,
                adjacentGaps: true
            )
        }
    }

    static func shapeLevel(_ level: Int) -> SequenceBridgeShapeLevel {
        switch min(max(level, minLevel), SequenceBridgeKind.shapes.maxLevel) {
        case 1:
            return SequenceBridgeShapeLevel(level: 1, patterns: ["AB"], length: 5, gaps: 1, distractors: 1, gapLastOnly: true)
        case 2:
            return SequenceBridgeShapeLevel(level: 2, patterns: ["AB"], length: 6, gaps: 1, distractors: 2)
        case 3:
            return SequenceBridgeShapeLevel(level: 3, patterns: ["AAB", "ABB"], length: 6, gaps: 1, distractors: 2)
        case 4:
            return SequenceBridgeShapeLevel(level: 4, patterns: ["ABC"], length: 6, gaps: 1, distractors: 2)
        default:
            return SequenceBridgeShapeLevel(
                level: 5, patterns: ["AB", "AAB", "ABB", "ABC"], length: 6, gaps: 2, distractors: 2, oneColour: true
            )
        }
    }

    /// Narrow phones (under 340 points) fit 5 bricks on the bridge, wider screens 6.
    static let narrowScreenWidth: CGFloat = 340

    static func maxCells(screenWidth: CGFloat) -> Int {
        screenWidth < narrowScreenWidth ? 5 : 6
    }

    static func pickRound<G: RandomNumberGenerator>(
        kind: SequenceBridgeKind,
        level: Int,
        recent: [String],
        maxCells: Int = 6,
        using generator: inout G
    ) -> SequenceBridgeRound {
        var round = make(kind: kind, level: level, maxCells: maxCells, using: &generator)
        // A bridge seen lately is made again when another one can be found.
        var tries = 0
        while recent.contains(round.signature) && tries < 25 {
            tries += 1
            round = make(kind: kind, level: level, maxCells: maxCells, using: &generator)
        }
        return round
    }

    static func rememberRecent(_ recent: [String], round: SequenceBridgeRound) -> [String] {
        let kept = recent.filter { $0 != round.signature } + [round.signature]
        return Array(kept.suffix(recentRounds))
    }

    private static func make<G: RandomNumberGenerator>(
        kind: SequenceBridgeKind,
        level: Int,
        maxCells: Int,
        using generator: inout G
    ) -> SequenceBridgeRound {
        switch kind {
        case .numbers:
            var spec = numberLevel(level)
            spec.length = min(spec.length, maxCells)
            return numberRound(spec, using: &generator)
        case .shapes:
            var spec = shapeLevel(level)
            spec.length = min(spec.length, maxCells)
            return shapeRound(spec, using: &generator)
        }
    }

    // MARK: - Numbers

    /// The numbers a sequence counting by `step` may use at `level`: from-to, and the multiple they keep to.
    static func range(_ level: SequenceBridgeNumberLevel, step: Int) -> (range: ClosedRange<Int>, multiple: Int) {
        switch abs(step) {
        case 10: return (10 ... 100, 10)
        case 5: return (5 ... 50, 5)
        case 2: return (max(level.lowest, 0) ... level.upTo, 2)
        default: return (level.lowest ... level.upTo, 1)
        }
    }

    static func numberRound<G: RandomNumberGenerator>(
        _ level: SequenceBridgeNumberLevel,
        using generator: inout G
    ) -> SequenceBridgeRound {
        let step = level.steps.randomElement(using: &generator) ?? 1
        let bounds = Self.range(level, step: step)
        let span = abs(step) * (level.length - 1)
        // The smallest number of the sequence: a multiple of what it counts by, and the whole sequence in range.
        let highestLow = max(bounds.range.lowerBound, bounds.range.upperBound - span)
        let lows = (bounds.range.lowerBound ... highestLow).filter { $0 % bounds.multiple == 0 }
        let low = lows.randomElement(using: &generator) ?? bounds.range.lowerBound
        let upward = (0 ..< level.length).map { low + $0 * abs(step) }
        let ordered: [Int] = step < 0 ? Array(upward.reversed()) : upward
        let cells = ordered.map { String($0) }
        let gaps = pickGaps(
            length: level.length,
            count: level.gaps,
            allowed: { level.gapFirstAllowed || $0 > 0 },
            adjacent: level.adjacentGaps,
            using: &generator
        )
        let numbers = ordered
        let answers = gaps.map { numbers[$0] }
        let distractors = numberDistractors(
            answers: answers,
            sequence: numbers,
            step: step,
            count: level.distractors,
            range: bounds.range,
            using: &generator
        )
        let bricks = (gaps.map { cells[$0] } + distractors).shuffled(using: &generator)
        return SequenceBridgeRound(
            kind: .numbers, level: level.level, cells: cells, gaps: gaps, bricks: bricks, distractors: distractors
        )
    }

    /// Wrong bricks that look right: one more or one less, one step more or less, and the same digits turned
    /// round (12 and 21). Never a number of the sequence, never below 0, never above 100.
    static func numberDistractors<G: RandomNumberGenerator>(
        answers: [Int],
        sequence: [Int],
        step: Int,
        count: Int,
        range: ClosedRange<Int> = 0 ... 100,
        using generator: inout G
    ) -> [String] {
        let s = abs(step)
        var near: [Int] = []
        for a in answers {
            near += [a + 1, a - 1, a + s, a - s, a + 2 * s, a - 2 * s]
            if let reversed = reversedDigits(a) { near.append(reversed) }
            if s == 1 { near.append(a + 10) }
        }
        let candidates = distinct(near).filter { (0 ... 100).contains($0) && !sequence.contains($0) }
        // In the level's numbers first; one "one more or less" early, the others random. Then other numbers of
        // the level, the nearest first; numbers past the level only when nothing else is left.
        let inRange = candidates.filter { range.contains($0) }
        let oneOff = inRange.filter { c in answers.contains { abs($0 - c) == 1 } }.shuffled(using: &generator)
        let first = Array(oneOff.prefix(1))
        let restInRange = inRange.filter { !first.contains($0) }.shuffled(using: &generator)
        let others = range.filter { !sequence.contains($0) && !candidates.contains($0) }.shuffled(using: &generator)
        // Kotlin's sortedBy is stable: the shuffled order breaks ties.
        let nearest = others.enumerated()
            .sorted { lhs, rhs in
                let l = distance(lhs.element, answers)
                let r = distance(rhs.element, answers)
                return l != r ? l < r : lhs.offset < rhs.offset
            }
            .map(\.element)
        let beyond = candidates.filter { !range.contains($0) }.shuffled(using: &generator)
        let chosen = Array(distinct(first + restInRange + nearest + beyond).prefix(count))
        assert(chosen.count == count, "Not enough wrong numbers for \(answers)")
        return chosen.map { String($0) }
    }

    private static func distance(_ value: Int, _ answers: [Int]) -> Int {
        answers.map { abs($0 - value) }.min() ?? 0
    }

    private static func reversedDigits(_ n: Int) -> Int? {
        guard (10 ... 99).contains(n), n % 10 != 0, n / 10 != n % 10 else { return nil }
        return (n % 10) * 10 + n / 10
    }

    private static func distinct<T: Hashable>(_ values: [T]) -> [T] {
        var seen: Set<T> = []
        return values.filter { seen.insert($0).inserted }
    }

    // MARK: - Shapes

    static func shapeRound<G: RandomNumberGenerator>(
        _ level: SequenceBridgeShapeLevel,
        using generator: inout G
    ) -> SequenceBridgeRound {
        let pattern = Array(level.patterns.randomElement(using: &generator) ?? "AB")
        let letters = Set(pattern).sorted()
        // Every pattern element has its own shape; its own colour too, unless the level keeps one colour.
        let shuffledShapes = shapes.shuffled(using: &generator)
        let shuffledColours = colours.shuffled(using: &generator)
        let oneColour = shuffledColours[0]
        let elements: [(letter: Character, token: String)] = letters.enumerated().map { index, letter in
            (letter, shapeToken(shuffledShapes[index], level.oneColour ? oneColour : shuffledColours[index]))
        }
        func token(_ letter: Character) -> String {
            elements.first { $0.letter == letter }?.token ?? elements[0].token
        }
        let cells = (0 ..< level.length).map { token(pattern[$0 % pattern.count]) }
        // The bricks left on the bridge must show every element of the pattern, or it cannot be worked out.
        var gaps: [Int] = [level.length - 1]
        for _ in 0 ..< 500 {
            gaps = level.gapLastOnly
                ? [level.length - 1]
                : pickGaps(length: level.length, count: level.gaps, allowed: { _ in true }, adjacent: false, using: &generator)
            let shown = Set(cells.enumerated().filter { !gaps.contains($0.offset) }.map(\.element))
            if shown == Set(cells) { break }
        }
        let answers = gaps.map { cells[$0] }
        // Wrong bricks: the pattern's other elements first (the real question), then new shapes.
        let others = elements.map(\.token).filter { !answers.contains($0) }.shuffled(using: &generator)
        let freshColour = level.oneColour ? oneColour : shuffledColours[letters.count]
        let fresh = shuffledShapes.dropFirst(letters.count).map { shapeToken($0, freshColour) }
        let distractors = Array(distinct(others + fresh).prefix(level.distractors))
        assert(distractors.count == level.distractors, "Not enough wrong shapes")
        // One brick for each gap, even when two gaps take the same shape.
        let bricks = (answers + distractors).shuffled(using: &generator)
        return SequenceBridgeRound(
            kind: .shapes, level: level.level, cells: cells, gaps: gaps, bricks: bricks, distractors: distractors
        )
    }

    // MARK: - Shared

    /// `count` different gap places among `length` cells, kept apart unless `adjacent`; sorted.
    static func pickGaps<G: RandomNumberGenerator>(
        length: Int,
        count: Int,
        allowed: (Int) -> Bool,
        adjacent: Bool,
        using generator: inout G
    ) -> [Int] {
        let places = (0 ..< length).filter(allowed)
        var gaps: [Int] = []
        for _ in 0 ..< 200 {
            gaps = Array(places.shuffled(using: &generator).prefix(count)).sorted()
            let apart = zip(gaps, gaps.dropFirst()).allSatisfy { $1 - $0 > 1 }
            if adjacent || apart { return gaps }
        }
        // Never reached with the game's levels (the tests make every level many times).
        return gaps
    }

    /// The hint after a wrong brick: the known cells leading to `gap`, in the order a child would count them
    /// (those before it, left to right; when it is the first, those after it, from the far end back to it).
    static func hintCells(_ round: SequenceBridgeRound, gap: Int, known: (Int) -> Bool) -> [Int] {
        var before: [Int] = []
        var cell = gap - 1
        while cell >= 0 && known(cell) {
            before.append(cell)
            cell -= 1
        }
        if !before.isEmpty { return before.reversed() }
        var after: [Int] = []
        cell = gap + 1
        while cell < round.cells.count && known(cell) {
            after.append(cell)
            cell += 1
        }
        return after.reversed()
    }

    /// Good bridges have no wrong brick when one brick was missing, and at most one otherwise.
    static func goodMaxWrong(_ round: SequenceBridgeRound) -> Int {
        round.gaps.count == 1 ? 0 : LetterBridgeRules.goodMaxWrong
    }
}
