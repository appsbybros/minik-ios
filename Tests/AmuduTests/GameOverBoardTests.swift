import XCTest
@testable import MinikAmudu

/// Port of Android `GameOverBoardTest.kt` (Spud 0.38): the "Game over!" box of the owner's note of 2026-12-23:
/// everyone standing together with their score, a proper margin round the winners line, on every screen from the
/// smallest iPhone to the 13" iPad, with 1 to 10 players.
final class GameOverBoardTests: XCTestCase {
    /// About the width of bold system text: 0.58 of the size per letter.
    private let measure: (String, CGFloat) -> CGFloat = { s, size in CGFloat(s.count) * size * 0.58 }
    private struct Screen { let name: String; let w: CGFloat; let h: CGFloat; let s: CGFloat }
    private let screens = [
        Screen(name: "iPhone SE", w: 375, h: 667, s: 1), Screen(name: "iPhone SE landscape", w: 667, h: 375, s: 1),
        Screen(name: "iPhone 17 Pro Max", w: 440, h: 956, s: 1), Screen(name: "iPhone 17 Pro Max landscape", w: 956, h: 440, s: 1),
        Screen(name: "iPad mini", w: 744, h: 1133, s: 1.3), Screen(name: "iPad mini landscape", w: 1133, h: 744, s: 1.3),
        Screen(name: "iPad 13", w: 1032, h: 1376, s: 1.3), Screen(name: "iPad 13 landscape", w: 1376, h: 1032, s: 1.3),
    ]
    private let characters = ["minik", "kyra", "flare", "gaya", "mia", "amber", "comet", "june", "moshiko", "coach67"]
    private func players(_ n: Int, winners: Int = 1, name: ((Int) -> String)? = nil) -> [GameOverBoard.Player] {
        return (0..<n).map { i in
            let fallback = i == 0 ? "You" : characters[i].prefix(1).uppercased() + characters[i].dropFirst()
            return GameOverBoard.Player(id: "p\(i)", character: characters[i], name: name?(i) ?? fallback,
                                        score: i < winners ? "—" : String("SP".prefix(1 + i % 2)), winner: i < winners)
        }
    }

    private func check(_ sc: Screen, _ b: GameOverBoard.Board, _ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let inner = GameOverBoard.Area(left: b.box.left + 14 * sc.s - 1, top: b.box.top, right: b.box.right - 14 * sc.s + 1, bottom: b.box.bottom)
        XCTAssertTrue(b.box.left >= 15 && b.box.right <= sc.w - 15 && b.box.top >= 11 && b.box.bottom <= sc.h - 11,
                      "\(label): the box is on the screen with a margin: \(b.box)", file: file, line: line)
        for w in b.winners { XCTAssertLessThanOrEqual(measure(w, b.winnersSize), inner.width + 1, "\(label): '\(w)' keeps the margin", file: file, line: line) }
        XCTAssertLessThanOrEqual(b.winners.count, 2, "\(label): at most two lines of winners", file: file, line: line)
        let groupTop = b.winnersTop + CGFloat(b.winners.count) * b.winnersLineHeight
        for c in b.cells {
            XCTAssertTrue(inner.contains(c.figure) && inner.contains(c.score), "\(label): \(c.player.id) is inside the box", file: file, line: line)
            XCTAssertGreaterThanOrEqual(c.figure.top, groupTop - 1, "\(label): \(c.player.id) is under the winners", file: file, line: line)
            for n in c.names {
                XCTAssertLessThanOrEqual(measure(n, b.nameSize), c.figure.width - 6 * sc.s + 1, "\(label): '\(n)' fits", file: file, line: line)
            }
            XCTAssertGreaterThanOrEqual(c.score.top, c.nameTop + CGFloat(c.names.count) * b.lineHeight - 1, "\(label): score under name", file: file, line: line)
            XCTAssertLessThanOrEqual(c.figure.height * GameOverBoard.ASPECT, c.figure.width + 1, "\(label): not squeezed", file: file, line: line)
        }
        for i in b.cells.indices {
            for j in b.cells.indices where j > i {
                let a = b.cells[i], o = b.cells[j]
                XCTAssertFalse(a.figure.overlaps(o.figure) || a.score.overlaps(o.score) || a.figure.overlaps(o.score),
                               "\(label): \(a.player.id) and \(o.player.id) overlap", file: file, line: line)
            }
        }
        let widths = b.cells.map { $0.figure.width }, heights = b.cells.map { $0.figure.height }
        XCTAssertLessThan((widths.max() ?? 0) - (widths.min() ?? 0), 0.5, "\(label): equal widths", file: file, line: line)
        XCTAssertLessThan((heights.max() ?? 0) - (heights.min() ?? 0), 0.5, "\(label): equal heights", file: file, line: line)
    }

    func testEveryoneFitsOnEveryScreen() {
        for sc in screens {
            for n in 1...10 {
                let p = players(n, winners: n >= 6 ? 6 : 1)
                let names = p.filter { $0.winner }.map { $0.name }.joined(separator: ", ")
                let b = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: false, title: "Game over!", winners: "Winners: " + names, p, measure)
                check(sc, b, "\(sc.name), \(n) players")
                XCTAssertEqual(n, b.cells.count)
                XCTAssertGreaterThanOrEqual(b.cells[0].figure.height, 60, "\(sc.name), \(n) players: big enough to see who is who")
            }
        }
    }

    func testSixWinnersNoLongerTouchTheEdgesOfTheBox() {
        // The iPhone picture of 2026-12-23: "Winners: You, Minik, Mia, Kyra, Gaya, Flare" ran into the box's sides.
        let sc = screens[0]
        let b = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: false, title: "Game over!", winners: "Winners: You, Minik, Mia, Kyra, Gaya, Flare",
                                     players(6, winners: 6), measure)
        check(sc, b, "six winners")
        let ten = players(10, winners: 10)
        let b10 = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: false, title: "Game over!",
                                       winners: "Winners: " + ten.map { $0.name }.joined(separator: ", "), ten, measure)
        check(sc, b10, "ten winners")
        XCTAssertEqual(2, b10.winners.count)
    }

    func testLongNicknamesWrapBetweenWordsAndStillFit() {
        let long = "Funny Banana Sleepy Rocket Pickle Sneaky Noodle"
        for sc in screens {
            let p = players(10, name: { i in i % 3 == 1 ? long : (i == 0 ? "You" : "Gaya") })
            let b = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: false, title: "Game over!", winners: "Winner: You", p, measure)
            check(sc, b, "\(sc.name), long nicknames")
            for c in b.cells where c.player.name == long {
                XCTAssertEqual(Set(long.split(separator: " ").map(String.init)),
                               Set(c.names.flatMap { $0.split(separator: " ").map(String.init) }), "\(sc.name): every word is whole")
            }
        }
    }

    func testHebrewStandsRightToLeft() {
        let sc = screens[2]
        let p = players(6)
        let ltr = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: false, title: "המשחק נגמר!", winners: "המנצח/ת: אתם", p, measure)
        let rtl = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: true, title: "המשחק נגמר!", winners: "המנצח/ת: אתם", p, measure)
        check(sc, rtl, "Hebrew")
        for (a, b) in zip(ltr.cells, rtl.cells) { XCTAssertEqual(sc.w - a.figure.right, b.figure.left, accuracy: 1, "\(a.player.id) is mirrored") }
        XCTAssertGreaterThan(rtl.cells[0].figure.left, rtl.cells[1].figure.left, "the first player (the winner) stands on the right")
    }

    func testTheBoxStandsUnderTheTopBarWhenItFitsThere() {
        // Android's Pixel 3 picture in landscape: with 6 players the box no longer cuts through "Turn 1" (2026-12-23).
        let sc = screens[1]
        let b = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: false, title: "Game over!", winners: "Winner: Kyra", players(6), topLimit: 53, measure)
        XCTAssertGreaterThanOrEqual(b.box.top, 53 + 8 - 0.5, "under the bar")
        for n in 1...10 {
            let p = GameOverBoard.layout(440, 956, 1, rtl: false, title: "Game over!", winners: "Winner: You", players(n), topLimit: 62, measure)
            XCTAssertGreaterThanOrEqual(p.box.top, 70 - 0.5, "\(n) players")
        }
        // Ten players with long nicknames on the iPhone SE in landscape need the whole height (under the bar the figures
        // would shrink by more than 15%): the box then covers the bar, still on screen.
        let words = "Funny Banana Sleepy Rocket Pickle Sneaky Noodle".split(separator: " ").map(String.init)
        let long = players(10, name: { i in words.prefix(1 + i % 7).joined(separator: " ") })
        let c = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: false, title: "Game over!", winners: "Winner: You", long, topLimit: 53, measure)
        check(sc, c, "long nicknames on the iPhone SE in landscape")
    }

    func testABoxALittleTooTallStandsUnderTheBarWithSmallerFigures() {
        // An iPhone in landscape (956 x 419 pt above the home indicator) with ten long nicknames: at full figure size the
        // box was 2 pt too tall for the space under the bar, so it covered the bar, whose ends showed beside it (2026-12-24).
        let words = "Funny Banana Sleepy Rocket Pickle Sneaky Noodle".split(separator: " ").map(String.init)
        let long = players(10, name: { i in words.prefix(1 + i % 7).joined(separator: " ") })
        let b = GameOverBoard.layout(956, 419, 1, rtl: false, title: "Game over!", winners: "Winners: You, Gaya", long, topLimit: 53, measure)
        XCTAssertGreaterThanOrEqual(b.box.top, 53 + 8 - 0.5, "under the bar")
        check(Screen(name: "iPhone landscape", w: 956, h: 419, s: 1), b, "long nicknames on an iPhone in landscape")
        // The figures only a little smaller than with room to spare.
        let roomy = GameOverBoard.layout(956, 600, 1, rtl: false, title: "Game over!", winners: "Winners: You, Gaya", long, topLimit: 53, measure)
        XCTAssertGreaterThanOrEqual(b.cells[0].figure.height, roomy.cells[0].figure.height * 0.85 - 0.5, "figures")
    }

    func testEachRowIsOnlyAsTallAsItsOwnNames() {
        // Android's Pixel 3 picture: the first row kept room for the second row's seven-word nickname.
        let sc = screens[2]
        let long = "Funny Banana Sleepy Rocket Pickle Sneaky Noodle"
        let p = players(10, name: { i in i == 9 ? long : (i == 0 ? "You" : "Gaya") })
        let b = GameOverBoard.layout(sc.w, sc.h, sc.s, rtl: false, title: "Game over!", winners: "Winner: You", p, topLimit: 62, measure)
        check(sc, b, "one long nickname")
        let first = b.cells[0]
        XCTAssertEqual(1, first.names.count, "one line of name in the first row")
        XCTAssertEqual(first.nameTop + b.lineHeight, first.score.top, accuracy: 1, "the score right under it")
    }

    func testWinnersComeFirstThenFewestPenalties() {
        let p = [GameOverBoard.Player(id: "a", character: "minik", name: "A", score: "3", winner: false),
                 GameOverBoard.Player(id: "b", character: "kyra", name: "B", score: "7", winner: false),
                 GameOverBoard.Player(id: "c", character: "mia", name: "C", score: "1", winner: true),
                 GameOverBoard.Player(id: "d", character: "gaya", name: "D", score: "1", winner: false)]
        XCTAssertEqual(["c", "d", "a", "b"], GameOverBoard.order(p, ["a": 3, "b": 7, "c": 1, "d": 1]).map { $0.id })
    }

    func testAWordTooLongForItsPlaceIsTheOnlyThingBrokenInside() {
        let lines = GameOverBoard.wrap("Supercalifragilistic Ace", 60, 10, measure)
        XCTAssertTrue(lines.allSatisfy { measure($0, 10) <= 60 })
        XCTAssertEqual(["Supercalif", "ragilistic", "Ace"], lines)
        XCTAssertEqual(["Bouncy", "Bob"], GameOverBoard.wrap("Bouncy Bob", 40, 10, measure))
    }
}
