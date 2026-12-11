import CoreGraphics
import XCTest
@testable import MinikPlus

/// Android BridgeGeometryTest: the Letter Bridge screen on phones and tablets (portrait), with nothing
/// overlapping and everything big enough. The text block is measured as two-line title and instruction at
/// text size 1.0 and 1.3 (the screen caps Dynamic Type at 1.3).
final class LetterBridgeGeometryTests: XCTestCase {
    /// Board sizes in points: small and big phones, 7" and 10" tablets, tall and short.
    private let screens: [(CGFloat, CGFloat)] = [
        (320, 560), (360, 568), (360, 600), (360, 640), (360, 720), (393, 640), (393, 713),
        (393, 800), (412, 780), (412, 870), (480, 760), (540, 860), (600, 900), (600, 960),
        (720, 1100), (768, 980), (800, 1200), (834, 1112), (1024, 1300)
    ]

    private struct Case {
        let name: String
        let layout: LetterBridgeLayout
        let level: LetterBridgeLevel
    }

    private func text(_ fontScale: CGFloat) -> (CGFloat, CGFloat) -> CGFloat {
        { _, scale in (21 * 1.3 + 4 + 2 * 16 * 1.35) * scale * fontScale }
    }

    private func all() -> [Case] {
        var cases: [Case] = []
        for (width, height) in screens {
            for level in (1 ... 5).map({ LetterBridgeRules.level($0) }) {
                for rtl in [false, true] {
                    for font: CGFloat in [1, 1.3] {
                        let layout = LetterBridgeGeometry.layout(
                            width: width,
                            height: height,
                            pictures: level.pictures,
                            bricks: level.bricks,
                            rtl: rtl,
                            textHeight: text(font)
                        )
                        cases.append(Case(
                            name: "\(width)x\(height) L\(level.level) rtl=\(rtl) font=\(font)",
                            layout: layout,
                            level: level
                        ))
                    }
                }
            }
        }
        return cases
    }

    func testEverythingIsOnTheScreen() {
        for item in all() {
            let l = item.layout
            let screen = LetterBridgeBox(left: 0, top: 0, right: l.width, bottom: l.height)
            let boxes = [l.logo, l.speaker, l.close, l.panel, l.tray, l.minik, l.flag, l.pill] + l.pictures + l.slots + l.bricks
            for box in boxes {
                XCTAssertTrue(screen.contains(box), "\(item.name): \(box) off screen")
            }
            for picture in l.pictures {
                XCTAssertTrue(l.panel.contains(picture), "\(item.name) picture")
            }
            XCTAssertTrue(l.panel.contains(l.text), "\(item.name) text")
            for brick in l.bricks {
                XCTAssertTrue(l.tray.contains(brick), "\(item.name) brick")
            }
            XCTAssertTrue(l.tray.contains(l.pill), "\(item.name) pill")
        }
    }

    func testNothingOverlaps() {
        for item in all() {
            let l = item.layout
            let name = item.name
            for box in [l.logo, l.speaker, l.close] {
                XCTAssertFalse(box.overlaps(l.panel), "\(name) bar/panel")
            }
            XCTAssertFalse(l.logo.overlaps(l.speaker, gap: 4), "\(name) logo/speaker")
            XCTAssertFalse(l.speaker.overlaps(l.close, gap: 4), "\(name) speaker/close")
            XCTAssertFalse(l.panel.overlaps(l.tray, gap: 4), "\(name) panel/tray")
            XCTAssertFalse(l.text.overlaps(l.pictures[0]), "\(name) text/pictures")
            for (a, b) in pairs(l.pictures) {
                XCTAssertFalse(a.overlaps(b), "\(name) pictures")
            }
            for (a, b) in pairs(l.slots) {
                XCTAssertFalse(a.overlaps(b), "\(name) slots")
            }
            for (a, b) in pairs(l.bricks) {
                XCTAssertFalse(a.overlaps(b), "\(name) bricks")
            }
            XCTAssertFalse(l.bricks.contains { $0.overlaps(l.pill) }, "\(name) bricks/pill")
            for slot in l.slots {
                XCTAssertGreaterThan(slot.top, l.panel.bottom, "\(name) slot below panel")
                XCTAssertLessThan(slot.bottom, l.tray.top, "\(name) slot above tray")
                XCTAssertFalse(slot.overlaps(l.minik), "\(name) slot/Minik")
                XCTAssertFalse(slot.overlaps(l.flag), "\(name) slot/flag")
            }
            for other in [l.panel, l.tray, l.flag] + l.pictures + l.bricks {
                XCTAssertFalse(l.minik.overlaps(other), "\(name) Minik overlaps \(other)")
            }
            XCTAssertFalse(l.flag.overlaps(l.panel), "\(name) flag/panel")
            XCTAssertFalse(l.flag.overlaps(l.tray), "\(name) flag/tray")
        }
    }

    func testArrowsMissMinikAndTheFlag() {
        for item in all() {
            let l = item.layout
            for index in l.pictures.indices {
                let (from, to) = l.arrow(index)
                XCTAssertGreaterThan(to.y, from.y, "\(item.name) arrow \(index) goes down")
                for step in 0 ... 40 {
                    let t = CGFloat(step) / 40
                    let x = from.x + t * (to.x - from.x)
                    let y = from.y + t * (to.y - from.y)
                    XCTAssertFalse(inside(l.minik, x, y), "\(item.name) arrow \(index) crosses Minik")
                    XCTAssertFalse(inside(l.flag, x, y), "\(item.name) arrow \(index) crosses the flag")
                }
            }
        }
    }

    func testBigEnoughForSmallFingers() {
        for item in all() {
            let l = item.layout
            XCTAssertGreaterThanOrEqual(l.brickSize, 46, "\(item.name) brick")
            XCTAssertGreaterThanOrEqual(l.slotSize, 36, "\(item.name) slot")
            XCTAssertGreaterThanOrEqual(l.pictures[0].width, 50, "\(item.name) picture")
            XCTAssertGreaterThanOrEqual(l.minik.height, 1.15 * l.slotSize, "\(item.name) Minik")
            XCTAssertEqual(l.slots.count, item.level.pictures, "\(item.name) slots")
            XCTAssertEqual(l.bricks.count, item.level.bricks, "\(item.name) bricks")
        }
        // A usual phone keeps the design's sizes.
        let phone = LetterBridgeGeometry.layout(width: 393, height: 713, pictures: 3, bricks: 3, rtl: true, textHeight: text(1))
        XCTAssertGreaterThanOrEqual(phone.brickSize, 70)
        XCTAssertGreaterThanOrEqual(phone.slotSize, 55)
        XCTAssertGreaterThanOrEqual(phone.pictures[0].width, 90)
    }

    func testRightToLeftOnlySwapsTheTopBar() {
        let ltr = LetterBridgeGeometry.layout(width: 393, height: 713, pictures: 4, bricks: 6, rtl: false, textHeight: text(1))
        let rtl = LetterBridgeGeometry.layout(width: 393, height: 713, pictures: 4, bricks: 6, rtl: true, textHeight: text(1))
        XCTAssertLessThan(ltr.logo.centerX, ltr.close.centerX)
        XCTAssertGreaterThan(rtl.logo.centerX, rtl.close.centerX)
        XCTAssertEqual(ltr.slots, rtl.slots)
        XCTAssertEqual(ltr.bricks, rtl.bricks)
        XCTAssertEqual(ltr.minik, rtl.minik)
    }

    private func inside(_ box: LetterBridgeBox, _ x: CGFloat, _ y: CGFloat) -> Bool {
        x > box.left && x < box.right && y > box.top && y < box.bottom
    }

    private func pairs<T>(_ list: [T]) -> [(T, T)] {
        var result: [(T, T)] = []
        for i in list.indices {
            for j in list.indices where j > i {
                result.append((list[i], list[j]))
            }
        }
        return result
    }
}
