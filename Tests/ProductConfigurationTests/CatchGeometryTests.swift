import CoreGraphics
import XCTest
@testable import MinikPlus

/// Android CatchGeometryTest (f322517): the flying-Minik screen's places. Everything fits, nothing overlaps, every
/// Minik floats in its own cell. iPhone and iPad screens are added to Android's four.
final class CatchGeometryTests: XCTestCase {
    /// Screens in points: Android's QA phone (1080 x 2160), a small phone, a 7" and a 10" tablet, then an iPhone SE,
    /// an iPhone 15 Pro Max and an 11" iPad (the play area inside the safe area).
    private let screens: [(CGFloat, CGFloat)] = [
        (392.7, 785.5), (360, 640), (600, 960), (800, 1280), (320, 548), (430, 840), (834, 1150)
    ]

    /// The texts' heights as a phone draws them: one line of title, two lines of instruction.
    private let texts: (CatchTextKind, CGFloat, CGFloat) -> CGFloat = { kind, _, scale in
        switch kind {
        case .title: return 28 * scale
        case .instruction: return 2 * 22 * scale
        }
    }

    private struct Case {
        let name: String
        let layout: CatchLayout
        let n: Int
    }

    private func layouts() -> [Case] {
        var all: [Case] = []
        for (w, h) in screens {
            for rtl in [false, true] {
                for n in 3...5 {
                    for shape in [CatchPromptShape.none, .card, .pair] {
                        let l = CatchGeometry.layout(width: w, height: h, rtl: rtl, prompt: shape, count: 0, characters: n, textHeight: texts)
                        all.append(Case(name: "\(w) x \(h) rtl=\(rtl) n=\(n) \(shape)", layout: l, n: n))
                    }
                    for count in [1, 5, 9, 14, 20] {
                        let l = CatchGeometry.layout(width: w, height: h, rtl: rtl, prompt: .objects, count: count, characters: n, textHeight: texts)
                        all.append(Case(name: "\(w) x \(h) rtl=\(rtl) n=\(n) count=\(count)", layout: l, n: n))
                    }
                }
            }
        }
        return all
    }

    private func screen(_ l: CatchLayout) -> CatchBox {
        CatchBox(0, 0, l.width, l.height)
    }

    func testTheTopFitsInOrderWithoutOverlaps() {
        for c in layouts() {
            let l = c.layout
            let name = c.name
            var all = [l.logo, l.speaker, l.close, l.sign, l.badge, l.progress, l.bubble]
            if let minik = l.bubbleMinik { all.append(minik) }
            if let prompt = l.prompt { all.append(prompt) }
            for box in all {
                XCTAssertTrue(screen(l).contains(box), "\(name) \(box)")
            }
            // The top bar, then the sign, the progress row, the bubble, the prompt and the sky, top to bottom.
            let bar = max(l.logo.bottom, l.speaker.bottom, l.close.bottom)
            XCTAssertGreaterThanOrEqual(l.sign.top, bar, name)
            XCTAssertTrue(l.badge.top >= l.sign.bottom && l.progress.top >= l.sign.bottom, name)
            XCTAssertGreaterThanOrEqual(l.bubble.top, max(l.badge.bottom, l.progress.bottom), name)
            if let prompt = l.prompt {
                XCTAssertGreaterThanOrEqual(prompt.top, max(l.bubble.bottom, l.bubbleMinik?.bottom ?? 0), name)
            }
            XCTAssertGreaterThanOrEqual(l.play.top, l.prompt?.bottom ?? l.bubble.bottom, name)
            XCTAssertTrue(l.play.bottom <= l.height && l.play.height > 0, name)
            XCTAssertFalse(l.badge.overlaps(l.progress), name)
            XCTAssertFalse(l.logo.overlaps(l.speaker) || l.speaker.overlaps(l.close), name)
            if let minik = l.bubbleMinik {
                XCTAssertFalse(minik.overlaps(l.bubble), name)
            }
            XCTAssertTrue(l.sign.contains(l.title), name)
            XCTAssertTrue(l.bubble.contains(l.instruction), name)
        }
    }

    func testTheLogoIsAtTheReadingStartAndCloseAtTheEnd() {
        let ltr = CatchGeometry.layout(width: 392.7, height: 785.5, rtl: false, prompt: .none, count: 0, characters: 3, textHeight: texts)
        let rtl = CatchGeometry.layout(width: 392.7, height: 785.5, rtl: true, prompt: .none, count: 0, characters: 3, textHeight: texts)
        XCTAssertTrue(ltr.logo.centerX < ltr.speaker.centerX && ltr.speaker.centerX < ltr.close.centerX)
        XCTAssertTrue(rtl.logo.centerX > rtl.speaker.centerX && rtl.speaker.centerX > rtl.close.centerX)
        // The level badge comes first in reading order; the rainbow is at the logo's side.
        XCTAssertLessThan(ltr.badge.centerX, ltr.progress.centerX)
        XCTAssertGreaterThan(rtl.badge.centerX, rtl.progress.centerX)
        XCTAssertTrue(ltr.rainbowX < ltr.width / 2 && rtl.rainbowX > rtl.width / 2)
    }

    func testThePromptsHaveTheirCardsAndObjects() {
        let card = CatchGeometry.layout(width: 392.7, height: 785.5, rtl: false, prompt: .card, count: 0, characters: 4, textHeight: texts)
        XCTAssertEqual(card.promptCards.count, 1)
        let pair = CatchGeometry.layout(width: 392.7, height: 785.5, rtl: true, prompt: .pair, count: 0, characters: 3, textHeight: texts)
        XCTAssertEqual(pair.promptCards.count, 2)
        XCTAssertFalse(pair.promptCards[0].overlaps(pair.promptCards[1]))
        // In Hebrew the first form (print) is at the right.
        XCTAssertGreaterThan(pair.promptCards[0].centerX, pair.promptCards[1].centerX)
        let none = CatchGeometry.layout(width: 392.7, height: 785.5, rtl: false, prompt: .none, count: 0, characters: 3, textHeight: texts)
        XCTAssertNil(none.prompt)
        XCTAssertTrue(none.promptCards.isEmpty && none.objects.isEmpty)
        for count in 1...20 {
            let l = CatchGeometry.layout(width: 392.7, height: 785.5, rtl: false, prompt: .objects, count: count, characters: 5, textHeight: texts)
            XCTAssertEqual(l.objects.count, count)
            guard let panel = l.prompt else {
                XCTFail("no panel for \(count)")
                continue
            }
            for object in l.objects {
                XCTAssertTrue(panel.contains(object), "\(count) \(object)")
            }
            for i in l.objects.indices {
                for j in (i + 1)..<l.objects.count {
                    XCTAssertFalse(l.objects[i].overlaps(l.objects[j]))
                }
            }
            XCTAssertTrue(l.objects.allSatisfy { $0.width >= 20 })
        }
    }

    func testTheMinikAreBigEnoughToReadOnPhonesAndTablets() {
        for c in layouts() {
            guard let best = CatchGeometry.bestCells(c.layout.play, c.n, c.layout.scale).first else {
                XCTFail(c.name)
                continue
            }
            XCTAssertGreaterThanOrEqual(best.side, CatchGeometry.minSide, "\(c.name) side=\(best.side)")
        }
        // A tablet's Minik are bigger than a phone's.
        let phone = CatchGeometry.layout(width: 392.7, height: 785.5, rtl: false, prompt: .none, count: 0, characters: 5, textHeight: texts)
        let tablet = CatchGeometry.layout(width: 800, height: 1280, rtl: false, prompt: .none, count: 0, characters: 5, textHeight: texts)
        XCTAssertGreaterThan(
            CatchGeometry.bestCells(tablet.play, 5, tablet.scale)[0].side,
            CatchGeometry.bestCells(phone.play, 5, phone.scale)[0].side
        )
    }

    func testEveryMinikHasItsOwnCellInsideTheSky() {
        for c in layouts() {
            let l = c.layout
            for cells in CatchGeometry.bestCells(l.play, c.n, l.scale) {
                XCTAssertEqual(cells.cells.count, c.n)
                XCTAssertEqual(cells.pattern.reduce(0, +), c.n)
                for cell in cells.cells {
                    XCTAssertTrue(l.play.contains(cell), "\(c.name) \(cell)")
                    XCTAssertTrue(cells.side <= cell.width + 0.01 && cells.side <= cell.height + 0.01)
                }
                for i in cells.cells.indices {
                    for j in (i + 1)..<cells.cells.count {
                        XCTAssertFalse(cells.cells[i].overlaps(cells.cells[j], gap: -0.01), "\(c.name) \(cells.cells[i]) \(cells.cells[j])")
                    }
                }
            }
        }
        for n in 1...5 {
            XCTAssertTrue(CatchGeometry.patterns(n).allSatisfy { $0.reduce(0, +) == n })
        }
    }

    func testTheFloatNeverLeavesTheCellSoMinikNeverMeet() {
        let random = CatchRandom(seed: 4)
        for (index, c) in layouts().enumerated() where index % 3 == 0 {
            let l = c.layout
            let cells = CatchGeometry.bestCells(l.play, c.n, l.scale)[0]
            for speed: CGFloat in [1, 1.5] {
                let paths = cells.cells.map { CatchGeometry.path($0, cells.side, speed, random) }
                var t = 0.0
                while t < 90 {
                    let squares = paths.map { p in
                        CatchBox.of(p.x(t) - cells.side / 2, p.y(t) - cells.side / 2, cells.side, cells.side)
                    }
                    for (i, square) in squares.enumerated() {
                        XCTAssertTrue(cells.cells[i].contains(square), "\(c.name) t=\(t) \(square) \(cells.cells[i])")
                    }
                    for i in squares.indices {
                        for j in (i + 1)..<squares.count {
                            XCTAssertFalse(squares[i].overlaps(squares[j]))
                        }
                    }
                    XCTAssertLessThanOrEqual(abs(paths[0].tilt(t)), CatchFlyerPath.maxTilt + 1e-4)
                    t += 0.37
                }
            }
        }
    }

    func testTheFloatIsSlowAndHigherLevelsFloatABitFaster() {
        let cell = CatchBox(0, 0, 200, 200)
        let slow = CatchGeometry.path(cell, 150, 1, CatchRandom(seed: 1))
        let fast = CatchGeometry.path(cell, 150, 1.5, CatchRandom(seed: 1))
        // Level 1 sways once in about ten seconds; level 5 a third faster, never hectic.
        XCTAssertGreaterThanOrEqual(slow.periodX, 9.5)
        XCTAssertTrue(fast.periodX < slow.periodX && fast.periodX >= 6.5)
    }
}
