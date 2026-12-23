import CoreGraphics
import XCTest
@testable import MinikPlus

/// Android BseGeometryTest (81a1d4d): the Big · Small · Equal screen on phones and tablets, in left-to-right and
/// right-to-left languages, plus the iOS phones and the device's larger text.
final class BigSmallEqualGeometryTests: XCTestCase {
    /// Screens in points (without the system bars): small phone, Android's QA phone, a 7" and a 10" tablet, then
    /// iPhone SE, iPhone 15 / 16 and Pro Max play areas and an iPad mini and 13" iPad.
    private static let screens: [(CGFloat, CGFloat)] = [
        (360, 592), (393, 713), (600, 904), (800, 1216),
        (375, 647), (393, 759), (440, 862), (744, 1093), (1032, 1326)
    ]

    /// The title on one line, the instruction on one or two lines (German), as the real labels measure.
    private func layout(_ w: CGFloat, _ h: CGFloat, rtl: Bool, instructionLines: CGFloat = 1, font: CGFloat = 1) -> BigSmallEqualLayout {
        BigSmallEqualGeometry.layout(width: w, height: h, rtl: rtl) { text, _, scale in
            switch text {
            case .title: return 28 * scale * font
            case .instruction: return 21 * scale * instructionLines * font
            }
        }
    }

    private func inScreen(_ b: BigSmallEqualBox, _ w: CGFloat, _ h: CGFloat) -> Bool {
        b.left >= -0.01 && b.right <= w + 0.01 && b.top >= -0.01 && b.bottom <= h + 0.01
    }

    func testTheSquaresAndTheSignsAreNeverMirrored() {
        for (w, h) in Self.screens {
            let ltr = layout(w, h, rtl: false)
            let rtl = layout(w, h, rtl: true)
            // The left square stays on the left, and the buttons read < = > in every language.
            XCTAssertEqual(ltr.left, rtl.left)
            XCTAssertEqual(ltr.slot, rtl.slot)
            XCTAssertEqual(ltr.right, rtl.right)
            XCTAssertEqual(ltr.buttons, rtl.buttons)
            XCTAssertTrue(ltr.left.right < ltr.slot.left && ltr.slot.right < ltr.right.left)
            XCTAssertTrue(zip(ltr.buttons, ltr.buttons.dropFirst()).allSatisfy { $0.right < $1.left })
            // The top bar does follow the language: the logo at the start, close at the end.
            XCTAssertTrue(ltr.logo.centerX < w / 2 && ltr.close.centerX > w / 2)
            XCTAssertTrue(rtl.logo.centerX > w / 2 && rtl.close.centerX < w / 2)
        }
    }

    func testTheExerciseIsCentredAndTheMiddleSquareSitsBetween() {
        for (w, h) in Self.screens {
            for lines in [CGFloat(1), 2] {
                let l = layout(w, h, rtl: false, instructionLines: lines)
                XCTAssertEqual(l.left.width, l.right.width, accuracy: 0.01)
                XCTAssertEqual(l.left.width, l.left.height, accuracy: 0.01)
                XCTAssertEqual(l.left.top, l.right.top, accuracy: 0.01)
                XCTAssertEqual(l.left.centerY, l.slot.centerY, accuracy: 0.01)
                XCTAssertEqual(w / 2, (l.left.left + l.right.right) / 2, accuracy: 0.5)
                XCTAssertEqual(w / 2, l.slot.centerX, accuracy: 0.5)
                XCTAssertEqual(w / 2, (l.buttons[0].left + l.buttons[2].right) / 2, accuracy: 0.5)
                XCTAssertTrue(l.slot.width < l.left.width)
            }
        }
    }

    func testNothingOverlapsAndEverythingIsOnTheScreen() {
        for (w, h) in Self.screens {
            for rtl in [false, true] {
                for lines in [CGFloat(1), 2] {
                    let l = layout(w, h, rtl: rtl, instructionLines: lines)
                    let parts = [l.left, l.slot, l.right, l.pill] + l.buttons
                    for b in parts + [l.logo, l.speaker, l.close, l.sign, l.instructionPill] {
                        XCTAssertTrue(inScreen(b, w, h), "\(w) x \(h): \(b)")
                    }
                    for i in parts.indices {
                        for j in parts.indices where j > i {
                            XCTAssertFalse(parts[i].overlaps(parts[j]), "\(w) x \(h): \(parts[i]) / \(parts[j])")
                        }
                    }
                    // The top bar, the title and the instruction come before the squares, in this order.
                    XCTAssertLessThanOrEqual(max(l.logo.bottom, l.speaker.bottom, l.close.bottom), l.sign.top)
                    XCTAssertTrue(l.sign.contains(l.title))
                    XCTAssertTrue(l.sign.bottom <= l.instructionPill.top && l.instructionPill.contains(l.instruction))
                    XCTAssertLessThanOrEqual(l.instructionPill.bottom, l.left.top)
                    // Minik and his things sit under the buttons, on the rug, above the star pill.
                    let bottomRow = l.buttons.map(\.bottom).max() ?? 0
                    XCTAssertTrue(l.minik.top >= bottomRow && l.backpack.top >= bottomRow)
                    XCTAssertLessThanOrEqual(l.minik.bottom, l.pill.top + 0.01)
                    XCTAssertFalse(l.minik.overlaps(l.backpack))
                    for item in l.rugThings {
                        let b = item.box
                        XCTAssertTrue(b.top >= bottomRow && b.left >= l.minik.right - 0.1 * l.minik.width && b.right <= l.backpack.left + 1)
                    }
                    // The shelf, when there is room for it, hangs whole on the wall between the buttons and the floor.
                    if let shelf = l.shelf {
                        XCTAssertTrue(shelf.top >= bottomRow && shelf.bottom <= l.floorTop)
                        XCTAssertFalse((parts + [l.minik, l.backpack]).contains { $0.overlaps(shelf) })
                    }
                }
            }
        }
    }

    func testBigEnoughForSmallFingersAndEyes() {
        for (w, h) in Self.screens {
            let l = layout(w, h, rtl: false, instructionLines: 2)
            XCTAssertGreaterThanOrEqual(l.buttons[0].width, 56, "buttons on \(w) x \(h)")
            XCTAssertGreaterThanOrEqual(l.left.width, 110, "squares on \(w) x \(h)")
            XCTAssertGreaterThanOrEqual(l.minik.height, 100, "Minik on \(w) x \(h)")
            // The school things are there on every screen (the shelf only where the wall has room for it).
            XCTAssertEqual(4, l.rugThings.count, "\(w) x \(h)")
            // The squares fill most of the width on phones.
            if w < 500 {
                XCTAssertGreaterThan((l.right.right - l.left.left) / w, 0.85)
            }
        }
    }

    func testTheTabletGetsBiggerSquares() {
        let phone = layout(393, 713, rtl: false)
        let tablet = layout(800, 1216, rtl: false)
        XCTAssertGreaterThan(tablet.left.width, 1.4 * phone.left.width)
        XCTAssertGreaterThan(abs(tablet.scale - phone.scale), 0.3)
    }

    /// iOS: the device's larger text (Dynamic Type, up to twice Android's sp) still leaves the exercise whole.
    func testLargerTextKeepsEverythingOnTheScreen() {
        for (w, h) in Self.screens {
            for font in [CGFloat(1.3), 2] {
                let l = layout(w, h, rtl: true, instructionLines: 2, font: font)
                for b in [l.left, l.slot, l.right, l.pill, l.sign, l.instructionPill] + l.buttons {
                    XCTAssertTrue(inScreen(b, w, h), "\(w) x \(h) at \(font): \(b)")
                }
                XCTAssertLessThanOrEqual(l.instructionPill.bottom, l.left.top)
                XCTAssertLessThanOrEqual(l.minik.bottom, l.pill.top + 0.01)
            }
        }
    }

    /// The middle square takes a placed button at 92% of its width (Android slotTransform), so a placed sign never
    /// spills out of it.
    func testAPlacedSignFitsTheMiddleSquare() {
        for (w, h) in Self.screens {
            let l = layout(w, h, rtl: false)
            for home in l.buttons {
                let scale = 0.92 * l.slot.width / home.width
                XCTAssertLessThan(home.width * scale, l.slot.width)
            }
        }
    }
}
