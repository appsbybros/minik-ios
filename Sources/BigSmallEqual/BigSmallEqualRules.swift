import CoreGraphics
import Foundation

// Big · Small · Equal ("גדול • קטן • שווה"), Android bigsmallequal/BigSmallEqualRules.kt (81a1d4d, 60a0d89):
// the signs, the school things, the exercises, the levels and the things' places in the squares.

/// A box in points (Android letterbridge.Box), the game's own copy so it does not depend on another game's
/// geometry.
struct BigSmallEqualBox: Hashable, Sendable {
    let left: CGFloat
    let top: CGFloat
    let right: CGFloat
    let bottom: CGFloat

    init(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat) {
        self.left = left
        self.top = top
        self.right = right
        self.bottom = bottom
    }

    var width: CGFloat { right - left }
    var height: CGFloat { bottom - top }
    var centerX: CGFloat { (left + right) / 2 }
    var centerY: CGFloat { (top + bottom) / 2 }
    var rect: CGRect { CGRect(x: left, y: top, width: right - left, height: bottom - top) }
    var toyStore: ToyStoreBox { ToyStoreBox(left, top, right, bottom) }

    static func of(_ left: CGFloat, _ top: CGFloat, _ width: CGFloat, _ height: CGFloat) -> BigSmallEqualBox {
        BigSmallEqualBox(left, top, left + width, top + height)
    }

    func overlaps(_ other: BigSmallEqualBox) -> Bool {
        left < other.right && other.left < right && top < other.bottom && other.top < bottom
    }

    func contains(_ other: BigSmallEqualBox) -> Bool {
        let eps: CGFloat = 0.01
        return other.left >= left - eps && other.right <= right + eps && other.top >= top - eps && other.bottom <= bottom + eps
    }
}

/// The comparison signs, in the order of the buttons. The left square is always on the left and the signs are
/// never mirrored, also in Hebrew and Arabic: "4 < 6" reads left to right in every language.
enum BigSmallEqualSign: String, CaseIterable, Hashable, Sendable {
    case less
    case equal
    case greater

    /// The sign that goes between `left` and `right`: 4, 6 -> less ("4 < 6").
    static func of(_ left: Int, _ right: Int) -> BigSmallEqualSign {
        if left < right { return .less }
        if left == right { return .equal }
        return .greater
    }
}

/// The school things of level 1, drawn in code (BigSmallEqualPainter). `aspect` is the drawing's width / height,
/// so a square's grid (BigSmallEqualGrid) gives every thing its natural shape at one size for both squares.
enum BigSmallEqualThing: String, CaseIterable, Hashable, Sendable {
    case pencil
    case eraser
    case sharpener
    case notebook
    case book
    case ruler
    case marker
    case pencilCase = "pencil_case"
    case lunchBox = "lunch_box"
    case waterBottle = "water_bottle"

    var aspect: CGFloat {
        switch self {
        case .pencil: return 0.3
        case .eraser: return 1.35
        case .sharpener: return 1.0
        case .notebook: return 0.78
        case .book: return 0.8
        case .ruler: return 0.26
        case .marker: return 0.3
        case .pencilCase: return 1.9
        case .lunchBox: return 1.3
        case .waterBottle: return 0.42
        }
    }
}

/// What the squares show: school things (0 to 10), numbers 0 to 10, or numbers 10 to 20.
enum BigSmallEqualKind: String, CaseIterable, Hashable, Sendable {
    case objects
    case numbers
    case bigNumbers = "big_numbers"
}

/// One exercise: `left` and `right` in the squares; `thing` is the school thing of both squares (objects only).
struct BigSmallEqualExercise: Hashable, Sendable {
    let kind: BigSmallEqualKind
    let left: Int
    let right: Int
    var thing: BigSmallEqualThing?

    init(kind: BigSmallEqualKind, left: Int, right: Int, thing: BigSmallEqualThing? = nil) {
        self.kind = kind
        self.left = left
        self.right = right
        self.thing = thing
    }

    var answer: BigSmallEqualSign { BigSmallEqualSign.of(left, right) }

    /// The same exercise: the same kind, numbers and thing.
    func sameAs(_ other: BigSmallEqualExercise?) -> Bool {
        guard let other else { return false }
        return kind == other.kind && left == other.left && right == other.right && thing == other.thing
    }
}

/// The child's place in the game: `stage` 1 to 3 are the levels, `BigSmallEqualRules.mixed` is the mix that
/// follows them; `correct` counts the right answers in the stage (0 until the next level). Android BseProgress,
/// saved as "stage,correct".
struct BigSmallEqualProgress: Hashable, Sendable {
    var stage: Int = 1
    var correct: Int = 0

    init(stage: Int = 1, correct: Int = 0) {
        self.stage = stage
        self.correct = correct
    }

    var isMixed: Bool { stage >= BigSmallEqualRules.mixed }

    var serialized: String { "\(stage),\(correct)" }

    static func parse(_ value: String?) -> BigSmallEqualProgress {
        guard let value else { return BigSmallEqualProgress() }
        let parts = value.split(separator: ",", omittingEmptySubsequences: false)
            .compactMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        guard parts.count >= 2 else { return BigSmallEqualProgress() }
        let stage = min(max(parts[0], 1), BigSmallEqualRules.mixed)
        let correct = min(max(parts[1], 0), BigSmallEqualRules.correctPerLevel - 1)
        return BigSmallEqualProgress(stage: stage, correct: correct)
    }
}

/// What a right answer changed: nothing more, the next level, the end of the third level, or a full set of the mix.
enum BigSmallEqualEvent: Hashable, Sendable {
    case none
    case levelUp
    case finishedAll
    case mixedSet
}

struct BigSmallEqualAfterCorrect: Hashable, Sendable {
    let progress: BigSmallEqualProgress
    let event: BigSmallEqualEvent
}

enum BigSmallEqualRules {
    /// Levels 1 (school things), 2 (numbers to 10) and 3 (numbers 10 to 20).
    static let levels = 3
    /// The stage after the three levels: a mix of all of them.
    static let mixed = levels + 1
    /// Right answers that finish a level (and a set of the mix).
    static let correctPerLevel = 8
    /// The most times one sign may be the answer in a row.
    static let maxSameSignInARow = 2

    static let maxObjects = 10
    static let maxSmallNumber = 10
    static let minBigNumber = 10
    static let maxBigNumber = 20

    /// The most things in one row of a square.
    static let maxInRow = 5

    /// Level 1 starts small and grows: the most things in a square after 0, 1, ... 7 right answers.
    static let objectsMaxByStep = [4, 5, 6, 7, 8, 9, 10, 10]

    /// Level 1 has no empty square in its first answers.
    static let firstStepWithZero = 3

    /// Level 3's two numbers that differ are close (1 or 2 apart) or far (at least `far` apart).
    static let close = 2
    static let far = 5

    static func kind(of stage: Int) -> BigSmallEqualKind? {
        switch stage {
        case 1: return .objects
        case 2: return .numbers
        case 3: return .bigNumbers
        default: return nil
        }
    }

    static func afterCorrect(_ progress: BigSmallEqualProgress) -> BigSmallEqualAfterCorrect {
        let correct = progress.correct + 1
        if correct < correctPerLevel {
            return BigSmallEqualAfterCorrect(
                progress: BigSmallEqualProgress(stage: progress.stage, correct: correct),
                event: .none
            )
        }
        if progress.isMixed {
            return BigSmallEqualAfterCorrect(progress: BigSmallEqualProgress(stage: mixed, correct: 0), event: .mixedSet)
        }
        if progress.stage == levels {
            return BigSmallEqualAfterCorrect(progress: BigSmallEqualProgress(stage: mixed, correct: 0), event: .finishedAll)
        }
        return BigSmallEqualAfterCorrect(progress: BigSmallEqualProgress(stage: progress.stage + 1, correct: 0), event: .levelUp)
    }

    /// The numbers a square of `kind` may show, after `step` right answers in the stage (level 1 grows).
    static func range(_ kind: BigSmallEqualKind, step: Int) -> ClosedRange<Int> {
        switch kind {
        case .objects:
            let s = min(max(step, 0), objectsMaxByStep.count - 1)
            return (s < firstStepWithZero ? 1 : 0)...objectsMaxByStep[s]
        case .numbers:
            return 0...maxSmallNumber
        case .bigNumbers:
            return minBigNumber...maxBigNumber
        }
    }
}

/// A seeded generator (SplitMix64), so a seed always gives the same exercises (tests, QA scenes).
struct BigSmallEqualRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    init() {
        var system = SystemRandomNumberGenerator()
        state = system.next()
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Makes the exercises, one after another (Android ExerciseMaker): the signs come from a shuffled deck of two of
/// each (so they stay balanced), never more than `maxSameSignInARow` the same in a row; an exercise is never the
/// same as the one before (nor the same two numbers the other way round), and level 1's thing changes every
/// time. Level 3 takes close and far numbers in turns from its own small deck. The mix after the levels takes
/// the three kinds from a deck too.
final class BigSmallEqualExerciseMaker {
    private var random: BigSmallEqualRandom
    private var signs: [BigSmallEqualSign] = []
    private var recentSigns: [BigSmallEqualSign] = []
    private var distances: [Bool] = []
    private var kinds: [BigSmallEqualKind] = []
    private(set) var last: BigSmallEqualExercise?

    init(random: BigSmallEqualRandom = BigSmallEqualRandom()) {
        self.random = random
    }

    func next(_ progress: BigSmallEqualProgress) -> BigSmallEqualExercise {
        let kind = BigSmallEqualRules.kind(of: progress.stage) ?? nextMixedKind()
        // The mix shows level 1's things at their full range.
        let step = progress.isMixed ? BigSmallEqualRules.correctPerLevel - 1 : progress.correct
        let sign = nextSign()
        // Level 3: close or far, decided once (a retry below keeps it, so the turns stay even).
        let close: Bool? = (kind == .bigNumbers && sign != .equal) ? nextDistanceIsClose() : nil
        var exercise = make(kind, sign: sign, step: step, close: close)
        var tries = 0
        while tooLike(exercise, last) && tries < 60 {
            exercise = make(kind, sign: sign, step: step, close: close)
            tries += 1
        }
        last = exercise
        recentSigns.append(sign)
        while recentSigns.count > BigSmallEqualRules.maxSameSignInARow {
            recentSigns.removeFirst()
        }
        return exercise
    }

    /// The same exercise, or the same two numbers the other way round, or (level 1) the same thing again.
    private func tooLike(_ a: BigSmallEqualExercise, _ b: BigSmallEqualExercise?) -> Bool {
        guard let b, a.kind == b.kind else { return false }
        if a.sameAs(b) { return true }
        if min(a.left, a.right) == min(b.left, b.right) && max(a.left, a.right) == max(b.left, b.right) { return true }
        return a.thing != nil && a.thing == b.thing
    }

    private func nextSign() -> BigSmallEqualSign {
        if signs.isEmpty {
            signs = BigSmallEqualSign.allCases.flatMap { [$0, $0] }.shuffled(using: &random)
        }
        let full = recentSigns.count >= BigSmallEqualRules.maxSameSignInARow && Set(recentSigns).count == 1
        let banned = full ? recentSigns.first : nil
        let index = signs.firstIndex(where: { $0 != banned }) ?? 0
        return signs.remove(at: index)
    }

    private func nextMixedKind() -> BigSmallEqualKind {
        if kinds.isEmpty {
            var deck = BigSmallEqualKind.allCases.shuffled(using: &random)
            // A new deck does not start with the kind the last one ended with.
            if let first = deck.first, first == last?.kind {
                deck = Array(deck.dropFirst()) + [first]
            }
            kinds = deck
        }
        return kinds.removeFirst()
    }

    private func make(_ kind: BigSmallEqualKind, sign: BigSmallEqualSign, step: Int, close: Bool?) -> BigSmallEqualExercise {
        let range = BigSmallEqualRules.range(kind, step: step)
        // Equal school things are at least one of each: two empty squares would show no thing at all (60a0d89).
        let equalRange = kind == .objects ? max(1, range.lowerBound)...range.upperBound : range
        var left = 0
        var right = 0
        if sign == .equal {
            let value = Int.random(in: equalRange, using: &random)
            left = value
            right = value
        } else {
            let pair = distinctPair(range, sign: sign, close: close)
            left = pair.0
            right = pair.1
        }
        var thing: BigSmallEqualThing?
        if kind == .objects {
            let lastThing = last?.thing
            let choices = BigSmallEqualThing.allCases.filter { $0 != lastThing }
            thing = choices.randomElement(using: &random)
        }
        return BigSmallEqualExercise(kind: kind, left: left, right: right, thing: thing)
    }

    private func nextDistanceIsClose() -> Bool {
        if distances.isEmpty {
            distances = [true, false].shuffled(using: &random)
        }
        return distances.removeFirst()
    }

    /// Two different numbers of `range` in the order `sign` asks for; `close` true: 1...close apart, false: at
    /// least far apart.
    private func distinctPair(_ range: ClosedRange<Int>, sign: BigSmallEqualSign, close: Bool?) -> (Int, Int) {
        var pairs: [(Int, Int)] = []
        for small in range {
            guard small < range.upperBound else { continue }
            for big in (small + 1)...range.upperBound {
                let d = big - small
                if close == true && d > BigSmallEqualRules.close { continue }
                if close == false && d < BigSmallEqualRules.far { continue }
                pairs.append((small, big))
            }
        }
        guard let pair = pairs.randomElement(using: &random) else {
            return sign == .less ? (range.lowerBound, range.upperBound) : (range.upperBound, range.lowerBound)
        }
        return sign == .less ? (pair.0, pair.1) : (pair.1, pair.0)
    }
}

/// Where the school things of one exercise go in the two squares (Android ObjectGrid): neat rows of at most
/// `maxInRow`, the rows as even as possible (the longer ones first), each row centred and the block in the
/// middle of the square. Both squares use the same columns and the same thing size, so only the number of
/// things differs, never their size.
enum BigSmallEqualGrid {
    /// The gap around a thing, as a part of its cell.
    private static let pad: CGFloat = 0.12

    /// Row lengths for `count` things in rows of at most `columns`: 7 in 5 -> [4, 3]; 10 in 5 -> [5, 5].
    static func rows(_ count: Int, columns: Int) -> [Int] {
        guard count > 0, columns > 0 else { return [] }
        let n = Int((Double(count) / Double(columns)).rounded(.up))
        let base = count / n
        let extra = count % n
        return (0..<n).map { $0 < extra ? base + 1 : base }
    }

    /// The columns for `maxCount` things of `aspect` in an `inner` square: the biggest things win.
    static func columns(_ maxCount: Int, aspect: CGFloat, inner: BigSmallEqualBox) -> Int {
        if maxCount <= 1 { return 1 }
        var best = 1
        var bestArea: CGFloat = -1
        for k in 1...min(BigSmallEqualRules.maxInRow, maxCount) {
            let r = rows(maxCount, columns: k)
            // The longest row must use the columns (else another k gives the same layout).
            guard let first = r.first, first == k else { continue }
            let size = thingSize(columns: first, rowCount: r.count, aspect: aspect, inner: inner)
            if size.width * size.height > bestArea + 0.01 {
                bestArea = size.width * size.height
                best = k
            }
        }
        return best
    }

    /// A thing's size in a grid of `columns` x `rowCount` cells over `inner`.
    static func thingSize(columns: Int, rowCount: Int, aspect: CGFloat, inner: BigSmallEqualBox) -> CGSize {
        let cellW = inner.width / CGFloat(max(columns, 1))
        let cellH = inner.height / CGFloat(max(rowCount, 1))
        let w = min(cellW * (1 - pad), cellH * (1 - pad) * aspect)
        return CGSize(width: w, height: w / aspect)
    }

    /// The things' boxes for both squares: `left` and `right` things of `aspect` in the `leftInner` and
    /// `rightInner` squares (of one size).
    static func layout(
        left: Int,
        right: Int,
        aspect: CGFloat,
        leftInner: BigSmallEqualBox,
        rightInner: BigSmallEqualBox
    ) -> (left: [BigSmallEqualBox], right: [BigSmallEqualBox]) {
        let maxCount = max(left, right, 1)
        let k = columns(maxCount, aspect: aspect, inner: leftInner)
        let maxRows = rows(maxCount, columns: k)
        let size = thingSize(columns: k, rowCount: maxRows.count, aspect: aspect, inner: leftInner)
        return (
            place(left, columns: k, w: size.width, h: size.height, inner: leftInner),
            place(right, columns: k, w: size.width, h: size.height, inner: rightInner)
        )
    }

    private static func place(_ count: Int, columns: Int, w: CGFloat, h: CGFloat, inner: BigSmallEqualBox) -> [BigSmallEqualBox] {
        let r = rows(count, columns: columns)
        guard !r.isEmpty else { return [] }
        let cellW = w / (1 - pad)
        let cellH = h / (1 - pad)
        let blockH = CGFloat(r.count) * cellH
        let top = inner.centerY - blockH / 2
        var boxes: [BigSmallEqualBox] = []
        for (row, n) in r.enumerated() {
            let rowW = CGFloat(n) * cellW
            let left = inner.centerX - rowW / 2
            let cy = top + (CGFloat(row) + 0.5) * cellH
            for i in 0..<n {
                let cx = left + (CGFloat(i) + 0.5) * cellW
                boxes.append(BigSmallEqualBox(cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2))
            }
        }
        return boxes
    }
}
