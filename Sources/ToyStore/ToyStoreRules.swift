import CoreGraphics
import Foundation

// Android Minik Plus Toy Store ("חנות הצעצועים של מיניק"), toystore/ToyStoreRules.kt and the
// Letter Bridge progress it shares (letterbridge/LetterBridgeRules.kt, BridgeProgress), ported
// from Android 6052005 (version 1.20.0). Every type is prefixed ToyStore so it never clashes
// with the Letter Bridge port, which has its own Box and progress types.

/// The grammatical gender of a Hebrew noun: the number before it agrees with it ("שתי בובות", "שני כדורים").
enum ToyStoreHebrewGender: Hashable, Sendable {
    case masculine
    case feminine
}

/// A toy of the store. `picture` is the name of one of the app's word pictures
/// (LanguageImages.xcassets); nil means it is drawn in code (the doll). `id` also names its
/// plural strings ("toyStore.toy.<id> %lld") for the spoken order in every language but
/// Hebrew, which is built from `hebrewOne`, `hebrewMany` and `gender`.
struct ToyStoreToy: Hashable, Sendable {
    let id: String
    let picture: String?
    let hebrewOne: String
    let hebrewMany: String
    let gender: ToyStoreHebrewGender
    /// The toy's place on the shelf, as a part of its height: its picture's width / height, kept to 0.72...1.7.
    var width: CGFloat = 1
}

enum ToyStoreToys {
    static let all: [ToyStoreToy] = [
        ToyStoreToy(id: "doll", picture: nil, hebrewOne: "בובה", hebrewMany: "בובות", gender: .feminine),
        ToyStoreToy(id: "car", picture: "car", hebrewOne: "מכונית", hebrewMany: "מכוניות", gender: .feminine, width: 1.37),
        ToyStoreToy(id: "teddy", picture: "bear", hebrewOne: "דובי", hebrewMany: "דובים", gender: .masculine),
        ToyStoreToy(id: "ball", picture: "soccer_ball", hebrewOne: "כדור", hebrewMany: "כדורים", gender: .masculine),
        ToyStoreToy(id: "train", picture: "locomotive", hebrewOne: "רכבת", hebrewMany: "רכבות", gender: .feminine, width: 1.43),
        ToyStoreToy(id: "block", picture: "cube", hebrewOne: "קובייה", hebrewMany: "קוביות", gender: .feminine, width: 0.93),
        ToyStoreToy(id: "robot", picture: "robot", hebrewOne: "רובוט", hebrewMany: "רובוטים", gender: .masculine, width: 0.72),
        ToyStoreToy(id: "duck", picture: "duck", hebrewOne: "ברווז", hebrewMany: "ברווזים", gender: .masculine, width: 0.72),
        ToyStoreToy(id: "drum", picture: "drum", hebrewOne: "תוף", hebrewMany: "תופים", gender: .masculine, width: 1.14),
        ToyStoreToy(id: "boat", picture: "boat", hebrewOne: "סירה", hebrewMany: "סירות", gender: .feminine, width: 1.57)
    ]

    static func byID(_ id: String) -> ToyStoreToy? {
        all.first { $0.id == id }
    }
}

/// Hebrew number words, so the voice never reads "2 בובות": the number agrees with the noun's
/// gender (1 to 19), two is "שני"/"שתי" before a noun, and one comes after it ("מכונית אחת").
/// A price or a count without a noun uses the feminine counting form, 1 to 99 ("החבילה עולה
/// עשר", "עשרים ושלוש").
enum ToyStoreHebrewNumbers {
    /// The most toys a number word agrees with (`alone`, `withNoun`); `counting` goes to `maxCounting`.
    static let max = 19
    static let maxCounting = 99

    private static let feminine = [
        "", "אחת", "שתיים", "שלוש", "ארבע", "חמש", "שש", "שבע", "שמונה", "תשע", "עשר",
        "אחת עשרה", "שתים עשרה", "שלוש עשרה", "ארבע עשרה", "חמש עשרה",
        "שש עשרה", "שבע עשרה", "שמונה עשרה", "תשע עשרה"
    ]
    private static let masculine = [
        "", "אחד", "שניים", "שלושה", "ארבעה", "חמישה", "שישה", "שבעה", "שמונה", "תשעה", "עשרה",
        "אחד עשר", "שנים עשר", "שלושה עשר", "ארבעה עשר", "חמישה עשר",
        "שישה עשר", "שבעה עשר", "שמונה עשר", "תשעה עשר"
    ]
    private static let tens = ["", "", "עשרים", "שלושים", "ארבעים", "חמישים", "שישים", "שבעים", "שמונים", "תשעים"]

    /// The counting form (feminine), as for a price: 10 → "עשר", 23 → "עשרים ושלוש". Outside 1...99: the digits.
    static func counting(_ n: Int) -> String {
        if n >= 1, n <= 19 {
            return feminine[n]
        }
        if n >= 20, n <= maxCounting {
            let ones = n % 10
            return tens[n / 10] + (ones == 0 ? "" : " ו" + feminine[ones])
        }
        return String(n)
    }

    /// The number in `gender` alone: 3, masculine → "שלושה".
    static func alone(_ n: Int, gender: ToyStoreHebrewGender) -> String {
        let words = gender == .masculine ? masculine : feminine
        guard n >= 0, n < words.count, !words[n].isEmpty else { return String(n) }
        return words[n]
    }

    /// `n` of `toy`: "מכונית אחת", "שתי בובות", "שני כדורים", "שלושה דובים", "שלוש מכוניות".
    static func withNoun(_ n: Int, toy: ToyStoreToy) -> String {
        switch n {
        case 1:
            return toy.hebrewOne + " " + alone(1, gender: toy.gender)
        case 2:
            return (toy.gender == .masculine ? "שני" : "שתי") + " " + toy.hebrewMany
        default:
            return alone(n, gender: toy.gender) + " " + toy.hebrewMany
        }
    }

    /// "א, ב וג": the last item takes the prefix ו.
    static func list(_ items: [String]) -> String {
        switch items.count {
        case 0:
            return ""
        case 1:
            return items[0]
        default:
            return items.dropLast().joined(separator: ", ") + " ו" + items[items.count - 1]
        }
    }
}

/// One level of the store. Counting: `kinds` kinds of toy in the order, `minCount`...`maxCount`
/// of each, at most `maxOrderTotal` toys in all; the shelf has `extraKinds` kinds that are not in
/// the order. Paying: a price in `minPrice`...`maxPrice`, paid with up to `slots` of the `coins`.
/// `change`: Minik pays with a bigger coin and the child gives the change instead (subtraction).
struct ToyStoreLevel: Hashable, Sendable {
    let level: Int
    let kinds: Int
    let minCount: Int
    let maxCount: Int
    let maxOrderTotal: Int
    let extraKinds: Int
    /// The shelf holds 1 to `maxExtra` more of each ordered kind than the order asks for.
    let maxExtra: Int
    let minPrice: Int
    let maxPrice: Int
    let slots: Int
    var coins: [Int] = ToyStoreRules.smallCoins
    var change = false
}

/// One line of the order: `count` of `toy`; the shelf holds `onShelf` of them, always more than `count`.
struct ToyStoreOrderLine: Hashable, Sendable {
    let toy: ToyStoreToy
    let count: Int
    let onShelf: Int
}

/// One kind of toy on the shelf and how many of it stand there.
struct ToyStoreShelfKind: Hashable, Sendable {
    let toy: ToyStoreToy
    let count: Int
}

/// A change round's numbers: the price, and the coin Minik paid with.
struct ToyStoreChangeOption: Hashable, Sendable {
    let price: Int
    let paidWith: Int
}

struct ToyStoreRound: Hashable, Sendable {
    let level: Int
    let order: [ToyStoreOrderLine]
    /// Toys on the shelf that are not in the order (level 5 and up), with how many of each.
    let extras: [ToyStoreShelfKind]
    let price: Int
    let slots: Int
    /// The coins the child can tap, smallest first.
    var coins: [Int] = ToyStoreRules.smallCoins
    /// A change round: Minik paid with this coin and the child gives the change. Nil: the child pays the price.
    var paidWith: Int? = nil

    /// Every toy on the shelf, kind by kind: the order's kinds first, then the extras.
    var shelf: [ToyStoreShelfKind] {
        order.map { ToyStoreShelfKind(toy: $0.toy, count: $0.onShelf) } + extras
    }

    var shelfTotal: Int { shelf.reduce(0) { $0 + $1.count } }
    var isChange: Bool { paidWith != nil }

    /// What the child's coins must add up to: the price, or in a change round the change.
    var target: Int {
        if let paidWith { return paidWith - price }
        return price
    }
}

/// What is wrong with the basket when the child taps Done.
struct ToyStoreCountCheck: Hashable, Sendable {
    /// Order lines (by index) whose count in the basket is not the ordered one.
    let wrongLines: [Int]
    /// Toys in the basket that are not in the order at all.
    let strangers: [String]

    var isRight: Bool { wrongLines.isEmpty && strangers.isEmpty }
}

enum ToyStoreLevelChange: Hashable, Sendable {
    case none
    case up
    case down
}

/// The child's place in the game (saved per child), Letter Bridge's BridgeProgress with the
/// store's top level. `stars` are the good rounds at this level, shown in the star pill; the
/// third one moves the child up. Two hard rounds in a row move the child one level down,
/// quietly. A round in between changes nothing.
struct ToyStoreProgress: Hashable, Sendable {
    var level: Int = ToyStoreRules.minLevel
    var stars: Int = 0
    var hardInRow: Int = 0

    struct Result: Hashable, Sendable {
        let progress: ToyStoreProgress
        let change: ToyStoreLevelChange
        let earnedStar: Bool
    }

    /// BridgeProgress.afterBridge: `mistakes` wrong taps in a round; `hardMistakes` or more make it hard.
    func after(mistakes: Int, hardMistakes: Int, maxLevel: Int) -> Result {
        let good = mistakes <= ToyStoreRules.goodMaxMistakes
        let hard = mistakes >= hardMistakes
        if good, stars + 1 >= ToyStoreRules.starsToLevelUp, level < maxLevel {
            return Result(progress: ToyStoreProgress(level: level + 1, stars: 0, hardInRow: 0), change: .up, earnedStar: true)
        }
        if good, stars + 1 >= ToyStoreRules.starsToLevelUp {
            // At the top level a full pill starts again.
            return Result(progress: ToyStoreProgress(level: level, stars: 0, hardInRow: 0), change: .none, earnedStar: true)
        }
        if good {
            return Result(progress: ToyStoreProgress(level: level, stars: stars + 1, hardInRow: 0), change: .none, earnedStar: true)
        }
        if hard, hardInRow + 1 >= ToyStoreRules.hardRoundsToLevelDown, level > ToyStoreRules.minLevel {
            return Result(progress: ToyStoreProgress(level: level - 1, stars: 0, hardInRow: 0), change: .down, earnedStar: false)
        }
        if hard {
            let hardRounds = min(hardInRow + 1, ToyStoreRules.hardRoundsToLevelDown)
            return Result(progress: ToyStoreProgress(level: level, stars: stars, hardInRow: hardRounds), change: .none, earnedStar: false)
        }
        return Result(progress: ToyStoreProgress(level: level, stars: stars, hardInRow: 0), change: .none, earnedStar: false)
    }

    /// Saved as "level,stars,hardInRow", as on Android ("toyStore_<slot>").
    func serialize() -> String {
        "\(level),\(stars),\(hardInRow)"
    }

    static func parse(_ value: String?, maxLevel: Int) -> ToyStoreProgress {
        guard let value else { return ToyStoreProgress() }
        let parts = value.split(separator: ",", omittingEmptySubsequences: false)
            .map { Int($0.trimmingCharacters(in: .whitespaces)) }
        guard let first = parts.first, let savedLevel = first else { return ToyStoreProgress() }
        let level = min(max(savedLevel, ToyStoreRules.minLevel), maxLevel)
        let savedStars: Int = parts.count > 1 ? (parts[1] ?? 0) : 0
        let savedHard: Int = parts.count > 2 ? (parts[2] ?? 0) : 0
        let stars = min(max(savedStars, 0), ToyStoreRules.starsToLevelUp - 1)
        let hard = min(max(savedHard, 0), ToyStoreRules.hardRoundsToLevelDown)
        return ToyStoreProgress(level: level, stars: stars, hardInRow: hard)
    }
}

enum ToyStoreRules {
    static let minLevel = 1

    /// Levels 1-5 pay up to 15 with coins of 1 to 5; level 6 adds a coin of 10 and prices to 20; levels 7 and 8 are
    /// change: from 10 first, then from 20, as paying grows from small numbers to large ones (Android 2026-12-19,
    /// Minik-plus-fixes.pdf 3.3), with a paying round every `payEvery`th round.
    static let maxLevel = 8

    /// The first level whose rounds give change (subtraction, from 10).
    static let changeLevel = 7

    /// At the change levels every `payEvery`th round is a paying round of `mixedPayLevel` (prices 11 to 20 with the
    /// coin of 10), so a child at the top level keeps adding as well as subtracting (the owner, 2026-12-22; Android
    /// ToyStoreRules.playedLevel, Minik 1.25.10).
    static let payEvery = 3
    static let mixedPayLevel = 6

    /// The level whose round to play as round `roundsAtLevel` (0 first) on `level`: the level itself, or at a change
    /// level `mixedPayLevel` for every `payEvery`th round (change, change, pay, change, change, pay, ...).
    static func playedLevel(_ level: Int, roundsAtLevel: Int) -> Int {
        Self.level(level).change && roundsAtLevel % payEvery == payEvery - 1 ? mixedPayLevel : level
    }

    /// The coins of levels 1-5.
    static let smallCoins: [Int] = [1, 2, 3, 4, 5]

    /// From level 6: the coins of 1 to 5 and a coin of 10, so prices reach 20 (10 + 5 + 5, 10 + 10).
    static let withTen: [Int] = smallCoins + [10]

    /// Every coin any level shows, smallest first.
    static let allCoins: [Int] = withTen

    /// Change rounds: Minik pays with one of these, and the change is one coin.
    static let paidWith: [Int] = [10, 20]

    /// The most toys of one kind on the shelf.
    static let maxOnShelf = 6

    /// Letter Bridge's BridgeRules: three good rounds at a level move the child up.
    static let starsToLevelUp = 3

    /// Mistakes (wrong Done or wrong Pay) in a round that still earn a star, as in Letter Bridge.
    static let goodMaxMistakes = 1

    /// Mistakes that make a round "hard"; two hard rounds in a row move the child one level down.
    static let hardMistakes = 3
    static let hardRoundsToLevelDown = 2

    static func level(_ level: Int) -> ToyStoreLevel {
        switch min(max(level, minLevel), maxLevel) {
        case 1:
            return ToyStoreLevel(level: 1, kinds: 1, minCount: 1, maxCount: 3, maxOrderTotal: 3, extraKinds: 0, maxExtra: 2, minPrice: 2, maxPrice: 5, slots: 2)
        case 2:
            return ToyStoreLevel(level: 2, kinds: 2, minCount: 1, maxCount: 3, maxOrderTotal: 6, extraKinds: 0, maxExtra: 2, minPrice: 2, maxPrice: 10, slots: 2)
        case 3:
            return ToyStoreLevel(level: 3, kinds: 2, minCount: 1, maxCount: 5, maxOrderTotal: 8, extraKinds: 0, maxExtra: 2, minPrice: 3, maxPrice: 10, slots: 3)
        case 4:
            return ToyStoreLevel(level: 4, kinds: 3, minCount: 1, maxCount: 5, maxOrderTotal: 9, extraKinds: 0, maxExtra: 1, minPrice: 5, maxPrice: 15, slots: 3)
        case 5:
            return ToyStoreLevel(level: 5, kinds: 3, minCount: 1, maxCount: 5, maxOrderTotal: 9, extraKinds: 1, maxExtra: 1, minPrice: 5, maxPrice: 15, slots: 3)
        case 6:
            return ToyStoreLevel(level: 6, kinds: 3, minCount: 1, maxCount: 5, maxOrderTotal: 9, extraKinds: 1, maxExtra: 1, minPrice: 11, maxPrice: 20, slots: 3, coins: withTen)
        case 7:
            // Change from 10: Minik pays 10 for a price of 5 to 9, and the change is one coin (10 - 7 = 3).
            return ToyStoreLevel(level: 7, kinds: 3, minCount: 1, maxCount: 5, maxOrderTotal: 9, extraKinds: 1, maxExtra: 1, minPrice: 5, maxPrice: 9, slots: 1, coins: withTen, change: true)
        default:
            // Change from 20: Minik pays 20 for a price of 10 to 19 (20 - 15 = 5, 20 - 10 = 10).
            return ToyStoreLevel(level: 8, kinds: 3, minCount: 1, maxCount: 5, maxOrderTotal: 9, extraKinds: 1, maxExtra: 1, minPrice: 10, maxPrice: 19, slots: 1, coins: withTen, change: true)
        }
    }

    /// True when `price` can be paid with 1 to `slots` of the `coins` (the same coin may repeat).
    static func isReachable(_ price: Int, slots: Int, coins: [Int] = smallCoins) -> Bool {
        guard slots >= 1, price >= 1 else { return false }
        var sums: Set<Int> = [0]
        for _ in 0..<slots {
            var next = sums
            for sum in sums {
                for coin in coins {
                    next.insert(sum + coin)
                }
            }
            sums = next
        }
        return sums.contains(price)
    }

    /// A payment is right when 1 to `slots` of the `allowed` coins add up to `price`; fewer coins than slots are fine.
    static func isPaid(_ coins: [Int], price: Int, slots: Int, allowed: [Int] = smallCoins) -> Bool {
        !coins.isEmpty && coins.count <= slots && coins.allSatisfy { allowed.contains($0) }
            && coins.reduce(0, +) == price
    }

    /// The child's coins are right for `round`: they pay its price, or in a change round they are its change.
    static func isRight(_ round: ToyStoreRound, coins: [Int]) -> Bool {
        isPaid(coins, price: round.target, slots: round.slots, allowed: round.coins)
    }

    /// Every change round of `level` as (price, paid with): the change is one of its coins and the price is in the level.
    static func changeOptions(_ level: ToyStoreLevel) -> [ToyStoreChangeOption] {
        var options: [ToyStoreChangeOption] = []
        for paid in paidWith {
            for coin in level.coins where coin < paid {
                let price = paid - coin
                if price >= level.minPrice, price <= level.maxPrice {
                    options.append(ToyStoreChangeOption(price: price, paidWith: paid))
                }
            }
        }
        return options
    }

    /// Compares the basket (toy ids, any order) with the order.
    static func checkBasket(_ round: ToyStoreRound, basket: [String]) -> ToyStoreCountCheck {
        var counts: [String: Int] = [:]
        for id in basket {
            counts[id, default: 0] += 1
        }
        var wrong: [Int] = []
        for (index, line) in round.order.enumerated() where (counts[line.toy.id] ?? 0) != line.count {
            wrong.append(index)
        }
        let ordered = Set(round.order.map { $0.toy.id })
        var strangers: [String] = []
        for id in basket where !ordered.contains(id) && !strangers.contains(id) {
            strangers.append(id)
        }
        return ToyStoreCountCheck(wrongLines: wrong, strangers: strangers)
    }

    /// A new round for `levelNumber`. The order's kinds are different from `avoid` when there
    /// are enough toys, the counts and the price differ from the last round's when possible, and
    /// every number is within the level. The shelf always holds more of each ordered kind than
    /// the order asks for.
    static func pickRound<R: RandomNumberGenerator>(
        level levelNumber: Int,
        random: inout R,
        avoid: [String] = [],
        lastPrice: Int? = nil,
        toys: [ToyStoreToy] = ToyStoreToys.all
    ) -> ToyStoreRound {
        let spec = Self.level(levelNumber)
        precondition(toys.count >= spec.kinds + spec.extraKinds)
        let fresh = toys.filter { !avoid.contains($0.id) }.shuffled(using: &random)
        let repeated = toys.filter { avoid.contains($0.id) }.shuffled(using: &random)
        let pool = fresh + repeated
        let kinds = Array(pool.prefix(spec.kinds))
        let extraKinds = Array(pool.dropFirst(spec.kinds).prefix(spec.extraKinds))

        let orderCounts = Self.counts(for: spec, random: &random)
        var order: [ToyStoreOrderLine] = []
        for (index, toy) in kinds.enumerated() {
            let count = orderCounts[index]
            let extra = Int.random(in: 1...spec.maxExtra, using: &random)
            let onShelf = max(min(count + extra, maxOnShelf), count + 1)
            order.append(ToyStoreOrderLine(toy: toy, count: count, onShelf: onShelf))
        }
        var extras: [ToyStoreShelfKind] = []
        for toy in extraKinds {
            extras.append(ToyStoreShelfKind(toy: toy, count: Int.random(in: 2...3, using: &random)))
        }

        if spec.change {
            let all = changeOptions(spec)
            let others = all.filter { $0.price != lastPrice }
            let options = others.isEmpty ? all : others
            let option = options[Int.random(in: 0..<options.count, using: &random)]
            return ToyStoreRound(
                level: spec.level, order: order, extras: extras, price: option.price,
                slots: spec.slots, coins: spec.coins, paidWith: option.paidWith
            )
        }
        let reachable = (spec.minPrice...spec.maxPrice).filter {
            $0 != lastPrice && isReachable($0, slots: spec.slots, coins: spec.coins)
        }
        let prices = reachable.isEmpty ? [spec.minPrice] : reachable
        let price = prices[Int.random(in: 0..<prices.count, using: &random)]
        return ToyStoreRound(level: spec.level, order: order, extras: extras, price: price, slots: spec.slots, coins: spec.coins)
    }

    /// `kinds` counts in min...max whose sum is at most `maxOrderTotal`.
    private static func counts<R: RandomNumberGenerator>(for level: ToyStoreLevel, random: inout R) -> [Int] {
        for _ in 0..<200 {
            var counts: [Int] = []
            for _ in 0..<level.kinds {
                counts.append(Int.random(in: level.minCount...level.maxCount, using: &random))
            }
            // Two kinds with the same count teach less: prefer different counts when there is room.
            let distinct = Set(counts).count == counts.count || level.maxCount - level.minCount + 1 < level.kinds
            if counts.reduce(0, +) <= level.maxOrderTotal, distinct {
                return counts
            }
        }
        return Array(repeating: level.minCount, count: level.kinds)
    }

    /// The child's progress after a paid round with `mistakes` wrong Done or Pay taps (Letter Bridge's rules).
    static func afterRound(_ progress: ToyStoreProgress, mistakes: Int) -> ToyStoreProgress.Result {
        progress.after(mistakes: mistakes, hardMistakes: hardMistakes, maxLevel: maxLevel)
    }

    /// The saved progress ("level,stars,hard"), with this game's levels.
    static func parseProgress(_ value: String?) -> ToyStoreProgress {
        ToyStoreProgress.parse(value, maxLevel: maxLevel)
    }
}

/// A seeded generator (SplitMix64) for the tests and the QA screens, so a round can be made again.
struct ToyStoreSeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
