import CoreGraphics
import Foundation

/// Android 0.38 `GameOverBoard.kt`: the "Game over!" box on the field (the owner, 2026-12-23): the title, who won, and
/// every player standing side by side, each with their name and score under them (3, 7, or the letters so far: SP,
/// בטט). Winners first, with a gold ring at their feet. Only the layout, in points, so the unit tests can check it on
/// every screen size; ArenaView.drawGameOver draws it.
enum GameOverBoard {
    struct Area: Equatable {
        let left: CGFloat, top: CGFloat, right: CGFloat, bottom: CGFloat
        var width: CGFloat { right - left }
        var height: CGFloat { bottom - top }
        var centerX: CGFloat { (left + right) / 2 }
        var centerY: CGFloat { (top + bottom) / 2 }
        var rect: CGRect { CGRect(x: left, y: top, width: width, height: height) }
        func contains(_ o: Area, slack: CGFloat = 0.5) -> Bool {
            o.left >= left - slack && o.right <= right + slack && o.top >= top - slack && o.bottom <= bottom + slack
        }
        func overlaps(_ o: Area) -> Bool {
            left < o.right - 0.5 && o.left < right - 0.5 && top < o.bottom - 0.5 && o.top < bottom - 0.5
        }
    }
    struct Player: Equatable {
        let id: String, character: String, name: String, score: String, winner: Bool
    }
    /// `figure`: where the standing picture goes (256 x 320, feet at `FEET` of its height), `names`: one line each.
    struct Cell {
        let player: Player, figure: Area, names: [String], nameTop: CGFloat, score: Area
    }
    struct Board {
        let box: Area, title: Area, titleSize: CGFloat, winners: [String], winnersTop: CGFloat, winnersSize: CGFloat
        let nameSize: CGFloat, lineHeight: CGFloat, winnersLineHeight: CGFloat, scoreSize: CGFloat, cells: [Cell]
    }

    /// The picture is 256 x 320 with the feet at y 304 (SpriteSizing.portrait).
    static let FEET: CGFloat = 304.0 / 320.0
    static let ASPECT: CGFloat = 256.0 / 320.0

    /// Winners first, then fewest penalties, then the order they joined.
    static func order(_ players: [Player], _ penalties: [String: Int]) -> [Player] {
        return players.enumerated().sorted { a, b in
            if a.element.winner != b.element.winner { return a.element.winner }
            let pa = penalties[a.element.id] ?? 0, pb = penalties[b.element.id] ?? 0
            if pa != pb { return pa < pb }
            return a.offset < b.offset
        }.map { $0.element }
    }

    private static func words(_ s: String) -> [String] {
        return s.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    /// Lines of at most `room` wide, broken between words. A single word wider than `room` is broken inside only then.
    static func wrap(_ text: String, _ room: CGFloat, _ size: CGFloat, _ measure: (String, CGFloat) -> CGFloat) -> [String] {
        var out: [String] = []
        var line = ""
        for word in words(text) {
            let joined = line.isEmpty ? word : line + " " + word
            if measure(joined, size) <= room { line = joined; continue }
            if !line.isEmpty { out.append(line) }
            line = word
            while measure(line, size) > room && line.count > 1 {
                let chars = Array(line)
                var cut = chars.count - 1
                while cut > 1 && measure(String(chars[0..<cut]), size) > room { cut -= 1 }
                out.append(String(chars[0..<cut]))
                line = String(chars[cut...])
            }
        }
        if !line.isEmpty { out.append(line) }
        return out
    }

    /// The size (at most `base`, at least `base` * `floor`) at which `text` fits in `maxLines` lines without breaking
    /// a word.
    static func fit(_ text: String, _ room: CGFloat, _ base: CGFloat, _ maxLines: Int, _ floor: CGFloat,
                    _ measure: (String, CGFloat) -> CGFloat) -> CGFloat {
        var size = base
        while size > base * floor {
            let lines = wrap(text, room, size, measure)
            if lines.count <= maxLines && lines.allSatisfy({ measure($0, size) <= room })
                && words(text).allSatisfy({ measure($0, size) <= room }) { return size }
            size -= base * 0.02
        }
        return base * floor
    }

    /// `w` x `h`: the view in points; `dp`: points per Android dp (1 on iOS); `s`: the view's ui scale (1.3 on iPads);
    /// `topLimit`: the bottom of the top bar. The box stands under the top bar when it fits there, and covers the bar
    /// only when it must.
    static func layout(_ w: CGFloat, _ h: CGFloat, dp: CGFloat = 1, _ s: CGFloat, rtl: Bool, title: String, winners: String,
                       _ players: [Player], topLimit: CGFloat = 0, _ measure: (String, CGFloat) -> CGFloat) -> Board {
        let u = dp * s
        let margin = 16 * dp, pad = 14 * u, n = max(1, players.count)
        let minCell = 62 * u, smallest = 40 * u, maxCell = 96 * u
        let widest = min(w - 2 * margin, 760 * u)
        let boxW = min(widest, max(330 * u, CGFloat(n) * maxCell + 2 * pad))
        let inner = boxW - 2 * pad
        let titleH = 50 * u, titleSize = 34 * u
        let winnersBase = 17 * u
        let blank = winners.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let winnersSize = blank ? winnersBase : fit(winners, inner, winnersBase, 2, 0.62, measure)
        let winnerLines = blank ? [] : wrap(winners, inner, winnersSize, measure)
        let winnersLineH = winnersSize * 1.3
        let winnersH = CGFloat(winnerLines.count) * winnersLineH
        let gap = 10 * u, rowGap = 8 * u, nameGap = 5 * u, scoreH = 28 * u, scoreSize = 19 * u
        struct Plan { let rows: Int, cols: Int, cw: CGFloat, nameSize: CGFloat, rowLines: [Int], fh: CGFloat, total: CGFloat, full: Bool }
        func plan(_ rows: Int, _ avail: CGFloat) -> Plan {
            let cols = (n + rows - 1) / rows
            let cw = min(inner / CGFloat(cols), maxCell)
            let room = cw - 6 * u
            let nameBase = 13 * u
            let nameSize = players.map { fit($0.name, room, nameBase, 99, 0.55, measure) }.min() ?? nameBase
            // Each row is as tall as its own longest name: a long nickname in one row leaves no gap in the others.
            let rowLines: [Int] = (0..<rows).map { r in
                let slice = players.dropFirst(r * cols).prefix(cols)
                return max(1, slice.map { wrap($0.name, room, nameSize, measure).count }.max() ?? 1)
            }
            let namesH = CGFloat(rowLines.reduce(0, +)) * nameSize * 1.25
            func total(_ fh: CGFloat) -> CGFloat {
                return pad + titleH + winnersH + gap + CGFloat(rows) * (fh + nameGap + scoreH) + namesH + CGFloat(rows - 1) * rowGap + pad
            }
            let natural = cw / ASPECT
            var fh = natural
            if total(fh) > avail { fh = max(cw * 0.7, fh - (total(fh) - avail) / CGFloat(rows)) }
            return Plan(rows: rows, cols: cols, cw: cw, nameSize: nameSize, rowLines: rowLines, fh: fh, total: total(fh), full: fh >= natural - 0.5)
        }
        func choose(_ avail: CGFloat) -> Plan {
            let plans = (1...n).map { plan($0, avail) }.filter { $0.cw >= smallest || $0.rows == n }
            return plans.first(where: { $0.cw >= minCell && $0.total <= avail && $0.full })
                ?? plans.filter({ $0.total <= avail }).max(by: { $0.fh < $1.fh })
                ?? plans.min(by: { $0.total < $1.total })!
        }
        let belowBar = max(12 * dp, topLimit + 8 * dp), bottomEdge = h - 12 * dp
        let under = choose(bottomEdge - belowBar), whole = choose(h - 24 * dp)
        // Under the bar also with figures a little smaller (at least 85%): over the bar, its ends showed beside the box.
        let fitsUnder = under.total <= bottomEdge - belowBar && (under.full || under.fh >= whole.fh * 0.85)
        let best = fitsUnder ? under : whole
        let boxH = best.total
        let left = (w - boxW) / 2
        let low = fitsUnder ? belowBar : 12 * dp
        let top = min(max(h * 0.45 - boxH / 2, low), max(low, bottomEdge - boxH))
        let box = Area(left: left, top: top, right: left + boxW, bottom: top + boxH)
        let titleArea = Area(left: left, top: top + pad, right: left + boxW, bottom: top + pad + titleH)
        let winnersTop = titleArea.bottom
        let lineH = best.nameSize * 1.25
        var y = winnersTop + winnersH + gap
        var cells: [Cell] = []
        for row in 0..<best.rows {
            let namesH = CGFloat(best.rowLines[row]) * lineH
            let inRow = min(best.cols, n - row * best.cols)
            let rowW = CGFloat(inRow) * best.cw, start = left + pad + (inner - rowW) / 2
            for col in 0..<inRow {
                let index = row * best.cols + col
                guard index < players.count else { break }
                let p = players[index]
                let x = rtl ? start + rowW - CGFloat(col + 1) * best.cw : start + CGFloat(col) * best.cw
                let figure = Area(left: x, top: y, right: x + best.cw, bottom: y + best.fh)
                let nameTop = figure.bottom + nameGap
                cells.append(Cell(player: p, figure: figure, names: wrap(p.name, best.cw - 6 * u, best.nameSize, measure), nameTop: nameTop,
                                  score: Area(left: x, top: nameTop + namesH, right: x + best.cw, bottom: nameTop + namesH + scoreH)))
            }
            y += best.fh + nameGap + namesH + scoreH + rowGap
        }
        return Board(box: box, title: titleArea, titleSize: titleSize, winners: winnerLines, winnersTop: winnersTop,
                     winnersSize: winnersSize, nameSize: best.nameSize, lineHeight: lineH, winnersLineHeight: winnersLineH,
                     scoreSize: scoreSize, cells: cells)
    }
}
