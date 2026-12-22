import XCTest
@testable import MinikPlus

/// Android HebrewNumbersTest (6052005): Hebrew numbers agree with the toy's gender, so the voice
/// never reads "2 בובות".
final class ToyStoreHebrewNumbersTests: XCTestCase {
    private func toy(_ id: String) -> ToyStoreToy { ToyStoreToys.byID(id)! }

    func testTheSpecsExamples() {
        XCTAssertEqual("שתי בובות", ToyStoreHebrewNumbers.withNoun(2, toy: toy("doll")))
        XCTAssertEqual("שלוש מכוניות", ToyStoreHebrewNumbers.withNoun(3, toy: toy("car")))
        XCTAssertEqual("שלושה דובים", ToyStoreHebrewNumbers.withNoun(3, toy: toy("teddy")))
        XCTAssertEqual("שני כדורים", ToyStoreHebrewNumbers.withNoun(2, toy: toy("ball")))
        XCTAssertEqual("עשר", ToyStoreHebrewNumbers.counting(10))
    }

    func testOneComesAfterTheNoun() {
        XCTAssertEqual("מכונית אחת", ToyStoreHebrewNumbers.withNoun(1, toy: toy("car")))
        XCTAssertEqual("רובוט אחד", ToyStoreHebrewNumbers.withNoun(1, toy: toy("robot")))
    }

    func testEveryNumberUpToNineteenIsAWord() {
        for n in 1...ToyStoreHebrewNumbers.max {
            for t in ToyStoreToys.all {
                let phrase = ToyStoreHebrewNumbers.withNoun(n, toy: t)
                XCTAssertFalse(phrase.contains(where: \.isNumber), "\(n) \(t.id): \(phrase)")
            }
            XCTAssertFalse(ToyStoreHebrewNumbers.counting(n).contains(where: \.isNumber))
        }
        XCTAssertEqual("חמש עשרה", ToyStoreHebrewNumbers.counting(15))
        XCTAssertEqual("חמישה ברווזים", ToyStoreHebrewNumbers.withNoun(5, toy: toy("duck")))
        XCTAssertEqual("חמש סירות", ToyStoreHebrewNumbers.withNoun(5, toy: toy("boat")))
        XCTAssertEqual("שתים עשרה בובות", ToyStoreHebrewNumbers.withNoun(12, toy: toy("doll")))
        XCTAssertEqual("שנים עשר כדורים", ToyStoreHebrewNumbers.withNoun(12, toy: toy("ball")))
    }

    func testCountingGoesToNinetyNine() {
        for n in 1...ToyStoreHebrewNumbers.maxCounting {
            XCTAssertFalse(ToyStoreHebrewNumbers.counting(n).contains(where: \.isNumber), "\(n)")
        }
        XCTAssertEqual("שש עשרה", ToyStoreHebrewNumbers.counting(16))
        XCTAssertEqual("תשע עשרה", ToyStoreHebrewNumbers.counting(19))
        XCTAssertEqual("עשרים", ToyStoreHebrewNumbers.counting(20))
        XCTAssertEqual("עשרים ואחת", ToyStoreHebrewNumbers.counting(21))
        XCTAssertEqual("עשרים ושתיים", ToyStoreHebrewNumbers.counting(22))
        XCTAssertEqual("עשרים וחמש", ToyStoreHebrewNumbers.counting(25))
        XCTAssertEqual("שלושים", ToyStoreHebrewNumbers.counting(30))
        XCTAssertEqual("תשעים ותשע", ToyStoreHebrewNumbers.counting(99))
        XCTAssertEqual("100", ToyStoreHebrewNumbers.counting(100))
        XCTAssertEqual("שבעה עשר דובים", ToyStoreHebrewNumbers.withNoun(17, toy: toy("teddy")))
    }

    func testLists() {
        XCTAssertEqual("שתי בובות ושלוש מכוניות", ToyStoreHebrewNumbers.list(["שתי בובות", "שלוש מכוניות"]))
        XCTAssertEqual("א, ב וג", ToyStoreHebrewNumbers.list(["א", "ב", "ג"]))
        XCTAssertEqual("א", ToyStoreHebrewNumbers.list(["א"]))
    }
}

/// Android ToyStoreRulesTest (6052005): the round generator, the counting check, the payment and
/// change checks, and the levels.
final class ToyStoreRulesTests: XCTestCase {
    private let levels = ToyStoreRules.minLevel...ToyStoreRules.maxLevel

    private func rounds(_ level: Int, count: Int = 400, seed: UInt64? = nil) -> [ToyStoreRound] {
        var random = ToyStoreSeededRandom(seed: seed ?? UInt64(level))
        var last: ToyStoreRound?
        var result: [ToyStoreRound] = []
        for _ in 0..<count {
            let round = ToyStoreRules.pickRound(
                level: level, random: &random,
                avoid: last?.order.map { $0.toy.id } ?? [], lastPrice: last?.price
            )
            result.append(round)
            last = round
        }
        return result
    }

    private func toy(_ id: String) -> ToyStoreToy { ToyStoreToys.byID(id)! }

    /// Android theChangeLevelsMixInAPayingRoundEveryThirdRound (the owner, 2026-12-22): a child at the top level
    /// keeps adding, not only subtracting.
    func testTheChangeLevelsMixInAPayingRoundEveryThirdRound() {
        for level in levels {
            let played = (0..<9).map { ToyStoreRules.playedLevel(level, roundsAtLevel: $0) }
            if ToyStoreRules.level(level).change {
                XCTAssertEqual([level, level, 6, level, level, 6, level, level, 6], played)
            } else {
                XCTAssertEqual(Array(repeating: level, count: 9), played)
            }
        }
        // The mixed-in round pays (no change) with the coin of 10, prices 11 to 20; the others give change.
        var random = ToyStoreSeededRandom(seed: 8)
        for i in 0..<300 {
            let r = ToyStoreRules.pickRound(level: ToyStoreRules.playedLevel(8, roundsAtLevel: i), random: &random)
            if i % 3 == 2 {
                XCTAssertTrue(!r.isChange && (11...20).contains(r.price) && r.coins.contains(10) && r.slots == 3, "round \(i) pays")
            } else {
                XCTAssertTrue(r.isChange && r.paidWith == 20, "round \(i) gives change from 20")
            }
        }
    }

    func testEveryRoundKeepsItsLevelsNumbers() {
        for level in levels {
            let spec = ToyStoreRules.level(level)
            for r in rounds(level) {
                XCTAssertEqual(spec.kinds, r.order.count)
                XCTAssertEqual(spec.extraKinds, r.extras.count)
                XCTAssertEqual(spec.slots, r.slots)
                XCTAssertLessThanOrEqual(r.order.reduce(0) { $0 + $1.count }, spec.maxOrderTotal)
                for line in r.order {
                    XCTAssertTrue((spec.minCount...spec.maxCount).contains(line.count), "L\(level) count \(line.count)")
                    XCTAssertLessThanOrEqual(line.count, ToyStoreHebrewNumbers.max)
                }
                XCTAssertTrue((spec.minPrice...spec.maxPrice).contains(r.price), "L\(level) price \(r.price)")
                XCTAssertEqual(spec.coins, r.coins, "L\(level) coins")
                XCTAssertEqual(spec.change, r.isChange, "L\(level) change")
                // Kinds are all different, and the extras are not in the order.
                let ids = r.shelf.map { $0.toy.id }
                XCTAssertEqual(ids.count, Set(ids).count)
            }
        }
    }

    func testTheShelfAlwaysHoldsMoreThanTheOrder() {
        for level in levels {
            for r in rounds(level) {
                for line in r.order {
                    XCTAssertGreaterThan(line.onShelf, line.count, "L\(level) \(line.toy.id)")
                    XCTAssertLessThanOrEqual(line.onShelf, ToyStoreRules.maxOnShelf)
                }
                for extra in r.extras {
                    XCTAssertGreaterThanOrEqual(extra.count, 1)
                }
            }
        }
    }

    func testEveryPriceCanBePaidWithTheSlots() {
        for level in levels {
            for r in rounds(level) {
                XCTAssertTrue(ToyStoreRules.isReachable(r.target, slots: r.slots, coins: r.coins), "L\(level) target \(r.target)")
                // And a real payment exists: the biggest coin that fits, then the rest.
                var coins: [Int] = []
                var left = r.target
                while left > 0, let coin = r.coins.last(where: { $0 <= left }) {
                    coins.append(coin)
                    left -= coin
                }
                XCTAssertTrue(ToyStoreRules.isRight(r, coins: coins), "L\(level) \(r.target): \(coins)")
            }
        }
    }

    func testLevelSixReachesTwentyWithATen() {
        XCTAssertEqual(Set(11...20), Set(rounds(6).map(\.price)))
        func round(_ level: Int, _ price: Int, coins: [Int] = ToyStoreRules.smallCoins) -> ToyStoreRound {
            ToyStoreRound(level: level, order: [], extras: [], price: price, slots: 3, coins: coins)
        }
        XCTAssertTrue(ToyStoreRules.isRight(round(6, 20, coins: ToyStoreRules.withTen), coins: [10, 10]))
        XCTAssertTrue(ToyStoreRules.isRight(round(6, 20, coins: ToyStoreRules.withTen), coins: [10, 5, 5]))
        XCTAssertTrue(ToyStoreRules.isRight(round(6, 17, coins: ToyStoreRules.withTen), coins: [5, 2, 10]))
        XCTAssertFalse(ToyStoreRules.isRight(round(6, 20, coins: ToyStoreRules.withTen), coins: [5, 5, 5]))
        // Levels 1-5 keep the coins of 1 to 5: a 10 does not pay there.
        XCTAssertFalse(ToyStoreRules.isRight(round(4, 10), coins: [10]))
        // 16 to 20 need the 10 with three slots.
        XCTAssertFalse(ToyStoreRules.isReachable(16, slots: 3, coins: ToyStoreRules.smallCoins))
        XCTAssertTrue(ToyStoreRules.isReachable(16, slots: 3, coins: ToyStoreRules.withTen))
    }

    func testLevelsSevenAndEightAreChangeFromTenThenFromTwenty() {
        // Minik-plus-fixes.pdf 3.3: subtraction grows like addition, small numbers first.
        let seven = rounds(7)
        XCTAssertEqual(Set([10]), Set(seven.compactMap(\.paidWith)))
        XCTAssertEqual(Set([5, 6, 7, 8, 9]), Set(seven.map(\.price)))
        XCTAssertEqual(Set([1, 2, 3, 4, 5]), Set(seven.map(\.target)))
        let eight = rounds(8)
        XCTAssertEqual(Set([20]), Set(eight.compactMap(\.paidWith)))
        XCTAssertEqual(Set([10, 15, 16, 17, 18, 19]), Set(eight.map(\.price)))
        XCTAssertEqual(Set([1, 2, 3, 4, 5, 10]), Set(eight.map(\.target)))
        XCTAssertEqual(7, ToyStoreRules.changeLevel)
        let list = seven + eight
        for r in list {
            guard let paid = r.paidWith else {
                XCTFail("no change")
                continue
            }
            XCTAssertTrue(ToyStoreRules.paidWith.contains(paid), "paid with \(paid)")
            XCTAssertTrue((1..<paid).contains(r.price), "price \(r.price) below \(paid)")
            XCTAssertEqual(paid - r.price, r.target)
            XCTAssertTrue(r.coins.contains(r.target), "change \(r.target) is one coin")
            XCTAssertEqual(1, r.slots)
        }
        let round = ToyStoreRound(level: 8, order: [], extras: [], price: 15, slots: 1, coins: ToyStoreRules.withTen, paidWith: 20)
        XCTAssertTrue(ToyStoreRules.isRight(round, coins: [5]))
        XCTAssertFalse(ToyStoreRules.isRight(round, coins: [4]))
        XCTAssertFalse(ToyStoreRules.isRight(round, coins: [15]))   // the price is not the change
        XCTAssertFalse(ToyStoreRules.isRight(round, coins: [2, 3])) // one coin
    }

    func testNumbersVaryBetweenRounds() {
        for level in levels {
            let list = rounds(level, count: 60)
            XCTAssertGreaterThanOrEqual(Set(list.map(\.price)).count, 3, "L\(level) prices")
            XCTAssertGreaterThanOrEqual(Set(list.flatMap { $0.order.map(\.toy.id) }).count, 6, "L\(level) toys")
            for (a, b) in zip(list, list.dropFirst()) {
                XCTAssertNotEqual(a.price, b.price, "L\(level) same price twice")
            }
        }
    }

    func testTheNextOrderUsesOtherToysWhenItCan() {
        for level in levels {
            let list = rounds(level, count: 100)
            for (a, b) in zip(list, list.dropFirst()) {
                let before = Set(a.order.map(\.toy.id))
                XCTAssertTrue(b.order.allSatisfy { !before.contains($0.toy.id) }, "L\(level) repeats a kind")
            }
        }
    }

    func testAnyCombinationThatAddsUpPays() {
        XCTAssertTrue(ToyStoreRules.isPaid([5, 5], price: 10, slots: 2))
        XCTAssertTrue(ToyStoreRules.isPaid([5, 4, 1], price: 10, slots: 3))
        XCTAssertTrue(ToyStoreRules.isPaid([4, 1, 5], price: 10, slots: 3))
        XCTAssertTrue(ToyStoreRules.isPaid([3, 3], price: 6, slots: 3))   // fewer coins than slots
        XCTAssertTrue(ToyStoreRules.isPaid([4], price: 4, slots: 2))
        XCTAssertFalse(ToyStoreRules.isPaid([5, 3], price: 10, slots: 2))
        XCTAssertFalse(ToyStoreRules.isPaid([5, 5, 5], price: 15, slots: 2)) // more coins than slots
        XCTAssertFalse(ToyStoreRules.isPaid([6, 4], price: 10, slots: 2))    // no such coin
        XCTAssertFalse(ToyStoreRules.isPaid([], price: 0, slots: 2))
    }

    func testReachablePrices() {
        XCTAssertTrue(ToyStoreRules.isReachable(10, slots: 2))
        XCTAssertFalse(ToyStoreRules.isReachable(11, slots: 2))
        XCTAssertTrue(ToyStoreRules.isReachable(15, slots: 3))
        XCTAssertFalse(ToyStoreRules.isReachable(16, slots: 3))
        XCTAssertFalse(ToyStoreRules.isReachable(0, slots: 3))
        XCTAssertTrue(ToyStoreRules.isReachable(25, slots: 3, coins: ToyStoreRules.withTen))
        XCTAssertFalse(ToyStoreRules.isReachable(26, slots: 3, coins: ToyStoreRules.withTen)) // 10 + 10 + 6: no coin of 6
        XCTAssertTrue(ToyStoreRules.isReachable(30, slots: 3, coins: ToyStoreRules.withTen))
    }

    func testTheBasketCheck() {
        let round = ToyStoreRound(
            level: 2,
            order: [ToyStoreOrderLine(toy: toy("doll"), count: 2, onShelf: 4), ToyStoreOrderLine(toy: toy("car"), count: 3, onShelf: 4)],
            extras: [ToyStoreShelfKind(toy: toy("ball"), count: 2)],
            price: 10,
            slots: 2
        )
        XCTAssertTrue(ToyStoreRules.checkBasket(round, basket: ["car", "doll", "car", "doll", "car"]).isRight)
        let short = ToyStoreRules.checkBasket(round, basket: ["doll", "doll", "car"])
        XCTAssertEqual([1], short.wrongLines)
        let extra = ToyStoreRules.checkBasket(round, basket: ["doll", "doll", "car", "car", "car", "ball"])
        XCTAssertEqual([], extra.wrongLines)
        XCTAssertEqual(["ball"], extra.strangers)
        XCTAssertFalse(extra.isRight)
        XCTAssertEqual([0, 1], ToyStoreRules.checkBasket(round, basket: []).wrongLines)
    }

    func testProgressFollowsLetterBridgesRules() {
        var p = ToyStoreProgress()
        for _ in 0..<2 { p = ToyStoreRules.afterRound(p, mistakes: 0).progress }
        let up = ToyStoreRules.afterRound(p, mistakes: 1)
        XCTAssertEqual(.up, up.change)
        XCTAssertEqual(2, up.progress.level)
        var q = ToyStoreProgress(level: 3, stars: 0, hardInRow: 0)
        q = ToyStoreRules.afterRound(q, mistakes: ToyStoreRules.hardMistakes).progress
        let down = ToyStoreRules.afterRound(q, mistakes: ToyStoreRules.hardMistakes + 1)
        XCTAssertEqual(.down, down.change)
        XCTAssertEqual(2, down.progress.level)
        // Two mistakes: no star, and not hard.
        let middle = ToyStoreRules.afterRound(ToyStoreProgress(level: 3, stars: 1, hardInRow: 0), mistakes: 2)
        XCTAssertFalse(middle.earnedStar)
        XCTAssertEqual(.none, middle.change)
    }

    func testTheStoreGoesPastLetterBridgesTopLevel() {
        // Level 5 is not the top: three good rounds there move the child to 6, and from 6 to 7.
        let five = ToyStoreRules.afterRound(ToyStoreProgress(level: 5, stars: 2, hardInRow: 0), mistakes: 0)
        XCTAssertEqual(.up, five.change)
        XCTAssertEqual(6, five.progress.level)
        XCTAssertEqual(7, ToyStoreRules.afterRound(ToyStoreProgress(level: 6, stars: 2, hardInRow: 0), mistakes: 0).progress.level)
        XCTAssertEqual(8, ToyStoreRules.afterRound(ToyStoreProgress(level: 7, stars: 2, hardInRow: 0), mistakes: 0).progress.level)
        // 8 is the top: a full pill starts again.
        let eight = ToyStoreRules.afterRound(ToyStoreProgress(level: 8, stars: 2, hardInRow: 0), mistakes: 0)
        XCTAssertEqual(.none, eight.change)
        XCTAssertTrue(eight.earnedStar)
        XCTAssertEqual(ToyStoreProgress(level: 8, stars: 0, hardInRow: 0), eight.progress)
        XCTAssertEqual(7, ToyStoreRules.parseProgress("7,1,0").level)
        XCTAssertEqual(6, ToyStoreRules.parseProgress("6,0,0").level)
        XCTAssertEqual(8, ToyStoreRules.parseProgress("9,0,0").level)
    }

    func testSavedProgressRoundTrips() {
        let progress = ToyStoreProgress(level: 4, stars: 2, hardInRow: 1)
        XCTAssertEqual("4,2,1", progress.serialize())
        XCTAssertEqual(progress, ToyStoreRules.parseProgress(progress.serialize()))
        XCTAssertEqual(ToyStoreProgress(), ToyStoreRules.parseProgress(nil))
        XCTAssertEqual(ToyStoreProgress(), ToyStoreRules.parseProgress(""))
        XCTAssertEqual(ToyStoreProgress(), ToyStoreRules.parseProgress("x,1,1"))
        XCTAssertEqual(ToyStoreProgress(level: 1, stars: 2, hardInRow: 2), ToyStoreRules.parseProgress("0,9,9"))
        XCTAssertEqual(ToyStoreProgress(level: 3, stars: 0, hardInRow: 0), ToyStoreRules.parseProgress("3"))
    }

    func testHardRoundsStayAtTwoAtTheBottomLevel() {
        var p = ToyStoreProgress(level: 1, stars: 1, hardInRow: 0)
        for _ in 0..<4 {
            let result = ToyStoreRules.afterRound(p, mistakes: 5)
            XCTAssertEqual(.none, result.change)
            p = result.progress
        }
        XCTAssertEqual(ToyStoreProgress(level: 1, stars: 1, hardInRow: 2), p)
    }

    func testEveryToyHasAPictureOrIsDrawn() {
        let five = ToyStoreRules.level(5)
        XCTAssertGreaterThanOrEqual(ToyStoreToys.all.count, five.kinds + five.extraKinds + 3)
        XCTAssertEqual(ToyStoreToys.all.count, Set(ToyStoreToys.all.map(\.id)).count)
        XCTAssertEqual(["doll"], ToyStoreToys.all.filter { $0.picture == nil }.map(\.id))
    }
}
