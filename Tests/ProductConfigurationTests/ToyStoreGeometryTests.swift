import CoreGraphics
import XCTest
@testable import MinikPlus

/// Android StoreGeometryTest (6052005): the Toy Store screen on phones and tablets (portrait), every
/// stage: nothing overlaps, everything is big enough.
final class ToyStoreGeometryTests: XCTestCase {
    private struct Case {
        let name: String
        let layout: ToyStoreLayout
        let round: ToyStoreRound
    }

    private static let screens: [(CGFloat, CGFloat)] = [
        (320, 560), (360, 600), (360, 640), (360, 720), (393, 640), (393, 713),
        (393, 800), (412, 780), (412, 870), (480, 760), (540, 860), (600, 900), (600, 960),
        (720, 1100), (768, 980), (800, 1200), (834, 1112), (1024, 1300),
    ]

    /// Titles and texts of one or two lines (font scale 1.0 and 1.3).
    private static func text(_ font: CGFloat) -> (ToyStoreText, CGFloat, CGFloat) -> CGFloat {
        { t, w, s in
            let lines: CGFloat = (t == .instruction && w < 340 * s) ? 2 : 1
            switch t {
            case .title: return 23 * 1.25 * s * font
            case .headline: return 19 * 1.3 * s * font
            case .instruction: return lines * 16 * 1.35 * s * font
            case .label: return 17 * 1.25 * s * font
            }
        }
    }

    /// The hardest rounds of every level (the most toys) and some random ones.
    private static let rounds: [ToyStoreRound] = (1...ToyStoreRules.maxLevel).flatMap { level -> [ToyStoreRound] in
        var random = ToyStoreSeededRandom(seed: UInt64(level * 7))
        let all = (0..<150).map { _ in ToyStoreRules.pickRound(level: level, random: &random) }
        return Array(all.sorted { $0.shelfTotal > $1.shelfTotal }.prefix(4)) + Array(all.prefix(3))
    }

    private static func layout(_ w: CGFloat, _ h: CGFloat, _ stage: ToyStoreStage, rtl: Bool, round r: ToyStoreRound, slots: Int? = nil, font: CGFloat = 1) -> ToyStoreLayout {
        ToyStoreGeometry.layout(
            width: w, height: h, stage: stage, rtl: rtl,
            shelf: r.shelf.map(\.count), orderLines: r.order.count, slots: slots ?? r.slots,
            widths: r.shelf.map(\.toy.width), coins: r.coins.count, textHeight: ToyStoreGeometryTests.text(font)
        )
    }

    /// Every screen, round, side and font size, counting and then the round's second stage.
    private static let all: [Case] = {
        var cases: [Case] = []
        for (w, h) in ToyStoreGeometryTests.screens {
            for r in ToyStoreGeometryTests.rounds {
                for rtl in [false, true] {
                    for font in [CGFloat(1), 1.3] {
                        for stage in [ToyStoreStage.count, r.isChange ? .change : .pay] {
                            let l = ToyStoreGeometryTests.layout(w, h, stage, rtl: rtl, round: r, font: font)
                            cases.append(Case(name: "\(w)x\(h) L\(r.level) \(r.shelf.map(\.count)) \(stage) rtl=\(rtl) font=\(font)", layout: l, round: r))
                        }
                    }
                }
            }
        }
        return cases
    }()

    private func pairs(_ list: [ToyStoreBox]) -> [(ToyStoreBox, ToyStoreBox)] {
        var result: [(ToyStoreBox, ToyStoreBox)] = []
        for i in list.indices {
            for j in list.indices where j > i {
                result.append((list[i], list[j]))
            }
        }
        return result
    }

    func testEverythingIsOnTheScreenAndBigEnough() {
        for c in Self.all {
            let l = c.layout, r = c.round, name = c.name
            let screen = ToyStoreBox(0, 0, l.width, l.height)
            var boxes = [l.logo, l.speaker, l.close, l.sign, l.bubble, l.minik, l.register, l.pill]
            boxes += [l.done, l.pay, l.equation, l.basket, l.gift].compactMap { $0 }
            boxes += l.coins + l.orderLines + l.toys
            for box in boxes {
                XCTAssertTrue(screen.contains(box), "\(name): \(box) off screen")
            }
            XCTAssertTrue(l.sign.contains(l.title), "\(name) title in sign")
            XCTAssertTrue(l.bubble.contains(l.headline), "\(name) headline in bubble")
            XCTAssertTrue(l.bubble.contains(l.instruction), "\(name) instruction in bubble")
            if l.stage == .count {
                XCTAssertEqual(r.shelfTotal, l.toys.count, "\(name) toys")
                // 36 points on every phone; the smallest old phones (320 wide) get 30.
                let widths = r.shelf.map(\.toy.width)
                XCTAssertGreaterThanOrEqual(l.toySize, ToyStoreGeometry.minToyHeight(widths, square: l.width < 360 ? 30 : 36), "\(name) toy size")
                for line in l.orderLines {
                    XCTAssertTrue(l.orderBox?.contains(line) == true && line.height >= (l.width < 360 ? 26 : 40), "\(name) order line \(line.height)")
                }
                XCTAssertTrue(l.instructionPill.map { l.bubble.contains($0) } == true, "\(name) pill text")
            } else {
                XCTAssertEqual(r.coins.count, l.coins.count, "\(name) coins")
                for coin in l.coins {
                    XCTAssertGreaterThanOrEqual(coin.width, 46, "\(name) coin")
                }
                let parts = l.slots + l.pluses + [l.equals, l.total, l.label, l.paid, l.minus, l.price].compactMap { $0 }
                for part in parts {
                    XCTAssertTrue(l.equation?.contains(part) == true, "\(name) equation part \(part)")
                }
                XCTAssertEqual(r.slots, l.slots.count, "\(name) slots")
                XCTAssertGreaterThanOrEqual(l.slots.first?.width ?? 0, 40, "\(name) slot")
                if l.stage == .change {
                    // paid - price = slot, left to right, with no total.
                    guard let paid = l.paid, let minus = l.minus, let price = l.price, let equals = l.equals, let slot = l.slots.first else {
                        XCTFail("\(name) change row parts")
                        continue
                    }
                    XCTAssertTrue(paid.right < minus.left && minus.right < price.left && price.right < equals.left
                        && equals.right < slot.left && l.slots.count == 1 && l.total == nil, "\(name) change row")
                } else {
                    XCTAssertTrue(l.paid == nil && l.minus == nil && l.price == nil && l.total != nil, "\(name) pay row")
                }
            }
        }
    }

    func testNothingOverlaps() {
        for c in Self.all {
            let l = c.layout, name = c.name
            XCTAssertFalse(l.logo.overlaps(l.speaker, gap: 4), "\(name) logo/speaker")
            XCTAssertFalse(l.speaker.overlaps(l.close, gap: 4), "\(name) speaker/close")
            for bar in [l.logo, l.speaker, l.close] {
                XCTAssertFalse(bar.overlaps(l.sign), "\(name) bar/sign")
            }
            XCTAssertFalse(l.sign.overlaps(l.bubble), "\(name) sign/bubble")
            for button in [l.done, l.pay].compactMap({ $0 }) {
                XCTAssertFalse(button.overlaps(l.pill, gap: 4), "\(name) button/pill")
                for gift in l.decorGifts {
                    XCTAssertFalse(button.overlaps(gift), "\(name) button/gift")
                }
            }
            for gift in l.decorGifts {
                XCTAssertFalse(gift.overlaps(l.pill), "\(name) gift/pill")
            }
            XCTAssertGreaterThanOrEqual(l.minik.top, l.bubble.bottom, "\(name) Minik under the bubble")
            XCTAssertGreaterThanOrEqual(l.register.top, l.bubble.bottom, "\(name) register under the bubble")
            if l.stage == .count {
                guard let orderBox = l.orderBox, let pill = l.instructionPill, let basketArea = l.basketArea,
                      let basket = l.basket, let done = l.done else {
                    XCTFail("\(name) counting parts")
                    continue
                }
                for (a, b) in pairs(l.toys) {
                    XCTAssertFalse(a.overlaps(b), "\(name) toys overlap")
                }
                for (a, b) in pairs(l.orderLines) {
                    XCTAssertFalse(a.overlaps(b), "\(name) order lines")
                }
                XCTAssertFalse(l.headline.overlaps(orderBox), "\(name) headline/order")
                XCTAssertFalse(orderBox.overlaps(pill), "\(name) order/pill")
                for t in l.toys {
                    XCTAssertGreaterThanOrEqual(t.top, l.bubble.bottom, "\(name) toy below the bubble")
                    XCTAssertFalse(t.overlaps(l.minik), "\(name) toy/Minik")
                    XCTAssertFalse(t.overlaps(basketArea), "\(name) toy/basket")
                    XCTAssertFalse(t.overlaps(l.register), "\(name) toy/register")
                }
                XCTAssertFalse(basket.overlaps(l.minik), "\(name) basket/Minik")
                XCTAssertFalse(basket.overlaps(l.register), "\(name) basket/register")
                XCTAssertGreaterThanOrEqual(done.top, l.counterBottom, "\(name) Done below the counter")
            } else {
                guard let equation = l.equation, let pay = l.pay, let first = l.slots.first,
                      let gift = l.gift else {
                    XCTFail("\(name) paying parts")
                    continue
                }
                for (a, b) in pairs(l.coins) {
                    XCTAssertFalse(a.overlaps(b), "\(name) coins")
                }
                for (a, b) in pairs(l.slots + l.pluses + [l.equals, l.total, l.paid, l.minus, l.price].compactMap { $0 }) {
                    XCTAssertFalse(a.overlaps(b), "\(name) equation")
                }
                for coin in l.coins {
                    XCTAssertFalse(coin.overlaps(equation), "\(name) coin/equation")
                    XCTAssertGreaterThanOrEqual(coin.top, l.counterBottom, "\(name) coin below the counter")
                }
                XCTAssertFalse(equation.overlaps(pay), "\(name) equation/pay")
                // Change rounds have no label over the equation (Minik-plus-fixes.pdf 3.1).
                if l.stage == .change {
                    XCTAssertNil(l.label, "\(name) change label")
                } else if let label = l.label {
                    XCTAssertFalse(label.overlaps(first), "\(name) label/slots")
                } else {
                    XCTFail("\(name) label")
                }
                XCTAssertFalse(gift.overlaps(l.minik), "\(name) gift/Minik")
                XCTAssertFalse(gift.overlaps(l.register), "\(name) gift/register")
                XCTAssertGreaterThanOrEqual(gift.top, l.bubble.bottom, "\(name) gift below the bubble")
            }
        }
    }

    func testTheBasketHoldsEveryOrder() {
        for c in Self.all where c.layout.stage == .count {
            let l = c.layout, r = c.round, name = c.name
            guard let area = l.basketArea else {
                XCTFail("\(name) basket area")
                continue
            }
            // Every toy of the shelf may go into the basket, in any order: the widest first is the hardest.
            let shelfToys = r.shelf.flatMap { Array(repeating: $0.toy.width, count: $0.count) }
            let ordered = r.order.reduce(0) { $0 + $1.count }
            for widths in [shelfToys, shelfToys.sorted(by: >)] {
                for n in 1...widths.count {
                    let first = Array(widths.prefix(n))
                    let items = l.basketItems(first)
                    XCTAssertEqual(n, items.count, name)
                    // Big enough to count up to one more than the order; past that only inside the basket.
                    let small: CGFloat = n > ordered + 1 ? 0 : ToyStoreGeometry.minToyHeight(first, square: l.width < 360 ? 12 : 18)
                    for item in items {
                        XCTAssertTrue(area.contains(item) && item.height >= small, "\(name) basket item \(n) of \(widths): \(item) in \(area)")
                    }
                    for (x, y) in pairs(items) {
                        XCTAssertFalse(x.top == y.top && x.overlaps(y, gap: -0.01), "\(name) basket items side by side")
                    }
                }
            }
        }
    }

    func testTheToysAreListedKindByKindInTheShelfOrder() {
        // The screen makes the toy pictures kind by kind in the shelf's order and puts picture i at toys[i].
        for c in Self.all where c.layout.stage == .count {
            let l = c.layout, name = c.name
            var i = 0
            for kind in c.round.shelf {
                guard i + kind.count <= l.toys.count else {
                    XCTFail("\(name) too few toys")
                    break
                }
                let boxes = Array(l.toys[i..<(i + kind.count)])
                for box in boxes {
                    XCTAssertTrue(box.top == boxes[0].top && abs(box.width - kind.toy.width * box.height) < 0.01, "\(name) \(kind.toy.id): \(box)")
                }
                i += kind.count
            }
            XCTAssertEqual(i, l.toys.count, name)
        }
    }

    func testKindsShareRowsInTheOrderThatNeedsFewestRows() {
        // Three, five and three toys where a row holds six: in the shelf's order that is three rows, 3+3 and 5 is two.
        let fit = ToyStoreGeometry.fitShelf([3, 5, 3], widths: [1, 1, 1], width: 270, height: 101, scale: 1)
        XCTAssertEqual(40, fit.size, "\(fit)")
        XCTAssertEqual(2, fit.rows.count, "\(fit)")
        XCTAssertEqual(Set([[0, 2], [1]]), Set(fit.rows.map { $0.sorted() }), "\(fit)")
    }

    func testTheStartSideFollowsTheLanguage() {
        guard let r = Self.rounds.first(where: { $0.order.count == 2 }) else {
            return XCTFail("no round with two kinds")
        }
        let ltr = Self.layout(393, 713, .count, rtl: false, round: r)
        let rtl = Self.layout(393, 713, .count, rtl: true, round: r)
        XCTAssertLessThan(ltr.orderLines[0].left, ltr.orderLines[1].left)
        XCTAssertGreaterThan(rtl.orderLines[0].left, rtl.orderLines[1].left)
        XCTAssertTrue(ltr.toys.first!.left < ltr.toys.last!.left || ltr.toys.first!.top < ltr.toys.last!.top)
        XCTAssertGreaterThan(rtl.toys.first!.right, ltr.toys.first!.right)
        let pay = Self.layout(393, 713, .pay, rtl: true, round: r, slots: 3)
        // Coins and the sum read left to right in every language.
        XCTAssertTrue(zip(pay.coins, pay.coins.dropFirst()).allSatisfy { $0.left < $1.left })
        XCTAssertLessThan(pay.slots.last!.right, pay.total!.left)
    }
}
