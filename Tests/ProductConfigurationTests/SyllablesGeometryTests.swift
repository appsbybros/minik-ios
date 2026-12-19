import CoreGraphics
import XCTest
@testable import MinikPlus

/// Android SyllableGeometryTest: the Clap the Syllables screen on phones and tablets (portrait), with nothing
/// overlapping and everything big enough. Android's screens with its two-line text, and the iOS screens with the
/// title and an instruction of two or three lines at text size 1.0 and 1.3 (the screen caps Dynamic Type at 1.3).
final class SyllablesGeometryTests: XCTestCase {
    /// Android's: phones from the smallest to big ones, a 7" and a 10" tablet (dp, without the system bars).
    private let androidScreens: [(CGFloat, CGFloat)] = [(320, 520), (360, 592), (393, 780), (411, 822), (600, 960), (800, 1232)]
    /// iOS boards in points: SE, mini, the 6.1" to 6.9" phones, iPads (portrait, inside the safe area).
    private let iosScreens: [(CGFloat, CGFloat)] = [
        (320, 548), (360, 568), (360, 640), (375, 647), (390, 763), (393, 759), (430, 839),
        (744, 1089), (768, 980), (820, 1140), (834, 1150), (1024, 1318)
    ]

    /// Android's two lines of text, as the title and a two-line instruction measure.
    private let androidText: (CGFloat, CGFloat) -> CGFloat = { _, scale in 21 * scale * 1.2 + 4 * scale + 2 * 16 * scale * 1.25 }

    private func text(lines: Int, fontScale: CGFloat) -> (CGFloat, CGFloat) -> CGFloat {
        { _, scale in (21 * 1.3 + 4 + CGFloat(lines) * 16 * 1.35) * scale * fontScale }
    }

    private struct Case {
        let name: String
        let layout: SyllablesLayout
    }

    private func all() -> [Case] {
        var cases: [Case] = []
        func add(_ screens: [(CGFloat, CGFloat)], _ texts: [(String, (CGFloat, CGFloat) -> CGFloat)]) {
            for (width, height) in screens {
                for (textName, textHeight) in texts {
                    for answers in 3 ... 4 {
                        for rtl in [false, true] {
                            cases.append(Case(
                                name: "\(width) x \(height), \(textName), \(answers) answers, rtl \(rtl)",
                                layout: SyllablesGeometry.layout(width: width, height: height, answers: answers, rtl: rtl, textHeight: textHeight)
                            ))
                        }
                    }
                }
            }
        }
        add(androidScreens, [("android text", androidText)])
        add(androidScreens + iosScreens, [
            ("2 lines", text(lines: 2, fontScale: 1)),
            ("2 lines at 1.3", text(lines: 2, fontScale: 1.3)),
            ("3 lines", text(lines: 3, fontScale: 1)),
            ("3 lines at 1.3", text(lines: 3, fontScale: 1.3))
        ])
        return cases
    }

    private func boxes(_ l: SyllablesLayout) -> [LetterBridgeBox] {
        [l.close, l.speaker, l.logo, l.panel, l.card, l.minik, l.wordPanel, l.pill] + l.answers
    }

    func testEverythingIsOnScreenAndNothingOverlaps() {
        for item in all() {
            let l = item.layout
            let screen = LetterBridgeBox(left: 0, top: 0, right: l.width, bottom: l.height)
            for box in boxes(l) + [l.word, l.text, l.burst] {
                XCTAssertTrue(screen.contains(box), "\(item.name): \(box)")
            }
            let solid = [l.panel, l.card, l.minik, l.wordPanel, l.pill] + l.answers
            for i in solid.indices {
                for j in solid.indices where j > i {
                    XCTAssertFalse(solid[i].overlaps(solid[j]), "\(item.name): \(solid[i]) and \(solid[j])")
                }
            }
            for icon in [l.close, l.speaker, l.logo] {
                XCTAssertFalse(icon.overlaps(l.panel), item.name)
            }
            XCTAssertFalse(l.close.overlaps(l.speaker), item.name)
            XCTAssertFalse(l.logo.overlaps(l.speaker), item.name)
        }
    }

    func testPicturesAndAnswersAreBigEnoughToTap() {
        for item in all() {
            let l = item.layout
            XCTAssertGreaterThanOrEqual(l.card.width, 150, item.name)
            XCTAssertTrue(l.answers.allSatisfy { $0.width >= 60 && $0.height >= 60 }, "\(item.name): \(l.answers[0].width)")
            XCTAssertGreaterThanOrEqual(l.wordPanel.height, 44, item.name)
            XCTAssertEqual(l.card.width, l.card.height, accuracy: 0.01, item.name)
        }
    }

    func testAnswersGoLeftToRightInEveryLanguage() {
        for rtl in [false, true] {
            let l = SyllablesGeometry.layout(width: 411, height: 822, answers: 4, rtl: rtl, textHeight: androidText)
            XCTAssertEqual(l.answers.sorted { $0.left < $1.left }, l.answers)
            XCTAssertEqual(Set(l.answers.map(\.top)).count, 1)
        }
    }

    func testMinikStandsAtTheStartOfThePictureAndTheCloseButtonAtTheEnd() {
        let ltr = SyllablesGeometry.layout(width: 411, height: 822, answers: 3, rtl: false, textHeight: androidText)
        XCTAssertLessThanOrEqual(ltr.minik.right, ltr.card.left)
        XCTAssertGreaterThan(ltr.close.left, ltr.logo.right)
        let rtl = SyllablesGeometry.layout(width: 411, height: 822, answers: 3, rtl: true, textHeight: androidText)
        XCTAssertGreaterThanOrEqual(rtl.minik.left, rtl.card.right)
        XCTAssertLessThan(rtl.close.right, rtl.logo.left)
        XCTAssertEqual(ltr.card.bottom, ltr.minik.bottom, accuracy: 0.01)
    }
}
