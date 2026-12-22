import SwiftUI
import UIKit
import CoreText

// Multi Ping Pong v36 screens round (Android MinikCrossPong cd336d3, 95fd3e6, 84008a8; ported 2026-12-06): the pure rules the
// Android screens share with iOS (PongTextInk, PongAlignedBlock, NicknameLayout, PortraitCleanup, EliminationStages,
// PongContrast, PongCodeField, PongHudLines) and the one label component that centres a control's letters (owner's UI
// rule 1). `MPProfileAvatar` (Android ProfileAvatar) lives in the game branch's MPProfileAvatar.swift. Every rule keeps
// Android's numbers; Scripts/audit-multi-pong.py (`check_screens_v36`) and Tests/MultiPongTests/ScreensV36Tests.swift,
// FollowUpV36Tests.swift and FriendlyExitV36Tests.swift pin them.

/// Android `PongTextInk` (cd336d3, 95fd3e6): the optical middle of a label, measured on its real glyphs (owner's UI rule 1).
/// Latin, Cyrillic, Greek and digits: the letters' body, from the highest ink to the last baseline, so the tail of a g, p or y
/// never lifts the word above the middle. Hebrew: the letters' body (a lone lamed or final letter does not count fully).
/// Arabic, Devanagari and symbols such as + − ‹ › keep the full ink box.
enum MPTextInk {
    enum Mode: Equatable { case body, weighted, full }
    /// Android `hebrew(text)`: any letter of the Hebrew block (U+0590–U+05FF).
    static func hebrew(_ text: String) -> Bool { text.unicodeScalars.contains { (0x0590...0x05FF).contains($0.value) } }
    /// Android `mode(text)`: which measurement a label uses.
    static func mode(_ text: String) -> Mode {
        if hebrew(text) { return .weighted }
        let full = text.unicodeScalars.contains { scalar in
            let v = scalar.value
            return (0x0600...0x06FF).contains(v) || (0x0750...0x077F).contains(v) || (0xFB50...0xFDFF).contains(v) ||
                (0xFE70...0xFEFF).contains(v) || (0x0900...0x097F).contains(v)
        }
        if full { return .full }
        if text.unicodeScalars.contains(where: { CharacterSet.letters.contains($0) || CharacterSet.decimalDigits.contains($0) }) { return .body }
        return .full
    }
    /// Android `middle(mode, first, last, weighted, lastBaseline)`, in layout rows (down): the measured span's middle.
    static func middle(_ mode: Mode, first: Int, last: Int, weighted: Double, lastBaseline: Int) -> Double {
        switch mode {
        case .weighted: return weighted
        case .body: return first < lastBaseline ? Double(first + lastBaseline) / 2 : Double(first + last + 1) / 2
        case .full: return Double(first + last + 1) / 2
        }
    }
    /// Android `bodyMiddle(rows, share)` (95fd3e6, owner's UI rule 4): the middle of the rows that carry at least `share` of the
    /// busiest row's ink, so a lamed above or a final letter's tail below does not move it; NaN without ink.
    static func bodyMiddle(_ rows: [Int64], share: Double = 0.2) -> Double {
        guard let most = rows.max(), most > 0 else { return .nan }
        let floor = Double(most) * share
        guard let first = rows.firstIndex(where: { Double($0) >= floor }), let last = rows.lastIndex(where: { Double($0) >= floor }) else { return .nan }
        return Double(first + last + 1) / 2
    }
    /// How far (points, down positive) a one-line label in `font` moves so the middle of its letters (`mode`) sits on the middle
    /// of its line box. CoreText glyph path bounds, measured up from the baseline; Hebrew uses the letters' body (the median top
    /// and bottom of its glyphs). At most a fifth of the font size either way.
    static func offset(_ text: String, font: UIFont) -> CGFloat {
        guard !text.isEmpty, font.pointSize > 0 else { return 0 }
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        guard !ink.isNull, !ink.isEmpty, ink.midY.isFinite else { return 0 }
        let middle: CGFloat
        switch mode(text) {
        case .body: middle = ink.maxY > 0 ? ink.maxY / 2 : ink.midY
        case .full: middle = ink.midY
        case .weighted: middle = letterBody(line) ?? ink.midY
        }
        // Both measured up from the baseline; the descender is negative.
        let box = (font.ascender + font.descender) / 2
        let limit = font.pointSize * 0.2
        return (min(limit, max(-limit, middle - box)) * 2).rounded() / 2
    }
    /// The middle of the glyphs' common body: the median of their tops and of their bottoms (up from the baseline).
    private static func letterBody(_ line: CTLine) -> CGFloat? {
        var tops: [CGFloat] = [], bottoms: [CGFloat] = []
        let runs = (CTLineGetGlyphRuns(line) as? [CTRun]) ?? []
        for run in runs {
            let count = CTRunGetGlyphCount(run)
            guard count > 0 else { continue }
            let attributes = CTRunGetAttributes(run) as NSDictionary
            guard let raw = attributes[kCTFontAttributeName as String] else { continue }
            let font = raw as! CTFont
            var glyphs = [CGGlyph](repeating: 0, count: count)
            CTRunGetGlyphs(run, CFRange(location: 0, length: count), &glyphs)
            var rects = [CGRect](repeating: .zero, count: count)
            _ = CTFontGetBoundingRectsForGlyphs(font, .default, glyphs, &rects, count)
            for r in rects where r.width > 0 && r.height > 0 { tops.append(r.maxY); bottoms.append(r.minY) }
        }
        guard !tops.isEmpty else { return nil }
        tops.sort(); bottoms.sort()
        return (tops[tops.count / 2] + bottoms[bottoms.count / 2]) / 2
    }
}

/// The one shared label of Multi Ping Pong's buttons and controls (owner's UI rule 1, Android PongButton / PongTextInk): the
/// letters' ink, not the font's line box, sits on the control's middle. Grows with the reader's text size.
struct MPInkText: View {
    let text: String
    var size: CGFloat = 17
    var weight: Font.Weight = .bold
    var rounded = false
    var underline = false
    @ScaledMetric private var scale: CGFloat = 1
    init(_ text: String, size: CGFloat = 17, weight: Font.Weight = .bold, rounded: Bool = false, underline: Bool = false) {
        self.text = text; self.size = size; self.weight = weight; self.rounded = rounded; self.underline = underline
    }
    private var uiWeight: UIFont.Weight {
        switch weight {
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .heavy: return .heavy
        case .black: return .black
        default: return .bold
        }
    }
    private var uiFont: UIFont {
        let base = UIFont.systemFont(ofSize: size * scale, weight: uiWeight)
        guard rounded, let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: descriptor, size: size * scale)
    }
    var body: some View {
        // The underline (a link) is not counted as letters (Android PongCodeField.centerInk).
        Text(text).font(.system(size: size * scale, weight: weight, design: rounded ? .rounded : .default)).underline(underline)
            .offset(y: MPTextInk.offset(text, font: uiFont))
    }
}

/// Android `PongAlignedBlock.blockStart` (cd336d3): a block of lines that share one start edge is centred as a whole by its
/// widest line (never pushed past the start).
enum MPAlignedBlock {
    static func blockStart(available: Int, widest: Int) -> Int { max(0, (available - widest) / 2) }
}

/// Android `NicknameLayout` (cd336d3, owner's report 16.2): the ‹ › nickname arrows sit on both sides of the nickname; only
/// when the character's widest nickname does not fit between them do they move below it.
enum MPNicknameLayout {
    static let arrowBeside: CGFloat = 56
    static let arrowBelow: CGFloat = 76
    static let arrowHeight: CGFloat = 56
    static let gap: CGFloat = 8
    static func beside(available: CGFloat, widestName: CGFloat, arrow: CGFloat, gap: CGFloat) -> Bool { widestName + 2 * (arrow + gap) <= available }
}

/// Android `PortraitCleanup` (cd336d3, owner's report 8.1): a menu portrait cut from the pose atlas can carry a small patch of
/// the figure in the next atlas row (Mia: the top of a head between her feet). That patch touches the portrait's lower edge
/// without touching the figure, and is removed with its faint rim.
enum MPPortraitCleanup {
    /// True for every pixel of a small patch (under `share` of the largest patch, 4-connected, alpha ≥ `threshold`) that touches
    /// the lower edge, plus the pixels below the threshold within two pixels of it. `alpha` is row-major, `w` × `h`.
    static func strayAtBottom(_ alpha: [Int], w: Int, h: Int, threshold: Int = 16, share: Double = 0.03) -> [Bool] {
        let n = w * h
        guard w > 0, h > 0, alpha.count >= n else { return [Bool](repeating: false, count: max(0, n)) }
        var label = [Int](repeating: -1, count: n)
        var sizes: [Int] = [], touchesBottom: [Bool] = []
        var stack = [Int](repeating: 0, count: n)
        for start in 0..<n {
            if label[start] >= 0 || alpha[start] < threshold { continue }
            let id = sizes.count
            var size = 0, bottom = false, top = 0
            stack[top] = start; top += 1; label[start] = id
            while top > 0 {
                top -= 1
                let p = stack[top]
                size += 1
                let x = p % w, y = p / w
                if y == h - 1 { bottom = true }
                for q in [x > 0 ? p - 1 : -1, x < w - 1 ? p + 1 : -1, y > 0 ? p - w : -1, y < h - 1 ? p + w : -1] where q >= 0 {
                    if label[q] < 0 && alpha[q] >= threshold { label[q] = id; stack[top] = q; top += 1 }
                }
            }
            sizes.append(size); touchesBottom.append(bottom)
        }
        guard let largest = sizes.max() else { return [Bool](repeating: false, count: n) }
        let stray = sizes.indices.map { touchesBottom[$0] && Double(sizes[$0]) < Double(largest) * share }
        var out = (0..<n).map { label[$0] >= 0 && stray[label[$0]] }
        let core = out
        for p in 0..<n where core[p] {
            let x = p % w, y = p / w
            for dy in -2...2 {
                for dx in -2...2 {
                    let nx = x + dx, ny = y + dy
                    if nx >= 0 && nx < w && ny >= 0 && ny < h && alpha[ny * w + nx] < threshold { out[ny * w + nx] = true }
                }
            }
        }
        return out
    }
    /// The portrait with its stray patches cleared (Android BotPicker); the image itself when nothing is stray.
    static func cleaned(_ image: UIImage) -> UIImage {
        guard let cg = image.cgImage else { return image }
        let w = cg.width, h = cg.height
        guard w > 0, h > 0, w * h <= 4_000_000 else { return image }
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        let info = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        let drawn: CGImage? = pixels.withUnsafeMutableBytes { buffer -> CGImage? in
            guard let context = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                          space: space, bitmapInfo: info) else { return nil }
            context.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            let alpha = (0..<(w * h)).map { Int(buffer[$0 * 4 + 3]) }
            let stray = strayAtBottom(alpha, w: w, h: h)
            guard stray.contains(true) else { return nil }
            for p in 0..<(w * h) where stray[p] { for c in 0..<4 { buffer[p * 4 + c] = 0 } }
            return context.makeImage()
        }
        guard let drawn else { return image }
        return UIImage(cgImage: drawn, scale: image.scale, orientation: image.imageOrientation)
    }
}

/// Android `StageRow` (cd336d3): one stage of an elimination game, the players still in (fixture order) and their scores.
struct MPStageRow: Equatable {
    var players: [String]
    var scores: [Int]
}

/// Android `EliminationStages` (cd336d3, owner's report 19): below the friendly room's first row (every player's picture and
/// name) come the stages reached so far, the three who went on, then the two finalists, each as pictures with scores. The
/// table's eliminations happen inside one fixture, so before the table ends they come from its live checkpoint.
enum MPEliminationStages {
    /// `table`: the 3/4-player elimination fixture; `live`: its latest checkpoint; `duel` / `duelLive`: its final duel.
    static func rows(_ table: MPFixture, live: CrossMatchState?, duel: MPFixture?, duelLive: CrossMatchState?) -> [MPStageRow] {
        let n = table.players.count
        let out: [String]
        let score: (String) -> Int
        if table.phase == .finished && table.placement.count == n {
            // placement = the two survivors, then the others from the last out to the first.
            out = Array(table.placement.dropFirst(2).reversed())
            score = { table.scoreOf($0) }
        } else if let live, live.finals.count == n, table.phase == .playing {
            out = live.eliminated.filter { $0 >= 0 && $0 < n }.map { table.players[$0] }
            score = { uid in seatScore(live, table.players.firstIndex(of: uid) ?? -1) }
        } else { return [] }
        var rows: [MPStageRow] = []
        var left = table.players
        for gone in out {
            if let i = left.firstIndex(of: gone) { left.remove(at: i) }
            if left.count < 2 { break }
            rows.append(MPStageRow(players: left, scores: left.map(score)))
        }
        // The finalists' row follows their final duel once it exists.
        if let last = rows.last, last.players.count == 2, let duel, Set(duel.players) == Set(last.players) {
            rows[rows.count - 1] = MPStageRow(players: last.players, scores: last.players.map { duelScore(duel, live: duelLive, $0) })
        }
        return rows
    }
    /// A fixture seat's score in the stage it last played (its score when it went out, else the current stage).
    static func seatScore(_ s: CrossMatchState, _ seat: Int) -> Int {
        func at(_ values: [Int], _ i: Int) -> Int { i >= 0 && i < values.count ? values[i] : 0 }
        if seat < 0 { return 0 }
        if s.eliminated.contains(seat) || s.finished { return at(s.finals, seat) }
        if let next = s.next, let i = next.active.firstIndex(of: seat) { return at(next.scores, i) }
        if let i = s.active.firstIndex(of: seat) { return at(s.engine.referee.scores, i) }
        return at(s.finals, seat)
    }
    static func duelScore(_ duel: MPFixture, live: CrossMatchState?, _ uid: String) -> Int {
        if duel.phase == .finished { return duel.scoreOf(uid) }
        guard duel.phase == .playing, let live, live.finals.count == duel.players.count else { return 0 }
        return seatScore(live, duel.players.firstIndex(of: uid) ?? -1)
    }
    /// A live checkpoint of the current protocol, else nil (an empty or older snapshot shows no stage).
    static func checkpoint(_ w: MPWire) -> CrossMatchState? {
        if w.isEmpty || CrossWire.number(w, "protocol", 1) != Int64(CrossLink.protocolVersion) { return nil }
        return try? CrossMatchState.read(MPCodec.map(w["engine"]))
    }
}

/// Android `PongContrast` (95fd3e6): WCAG 2 contrast for colours as ARGB values.
enum MPContrast {
    /// `top` (with its alpha) drawn over an opaque `bottom`.
    static func over(_ top: UInt32, _ bottom: UInt32) -> UInt32 {
        let a = Double((top >> 24) & 0xff) / 255
        func mix(_ shift: UInt32) -> UInt32 {
            let value = Int(Double((top >> shift) & 0xff) * a + Double((bottom >> shift) & 0xff) * (1 - a))
            return UInt32(min(255, max(0, value)))
        }
        return 0xff00_0000 | (mix(16) << 16) | (mix(8) << 8) | mix(0)
    }
    static func luminance(_ color: UInt32) -> Double {
        func channel(_ shift: UInt32) -> Double {
            let c = Double((color >> shift) & 0xff) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }
    static func ratio(_ a: UInt32, _ b: UInt32) -> Double {
        let la = luminance(a), lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }
    /// Android `TEAM_LINK` and `TEAM_LINK_CHIP` (CrossJourneyActivity): the team page's links, blue on a pale flat chip in the
    /// card's colour, readable over any part of the terrace photo (at least 5.8:1; WCAG AA is 4.5:1).
    static let teamLink: UInt32 = 0xff20_5ca8
    static let teamLinkChip: UInt32 = 0xf4f8_fcff
}

/// Android `PongCodeField` (95fd3e6): a left-to-right code field (room codes are Latin letters and digits) in any language.
/// Right-to-left languages: the empty field's hint starts on the right; the typed code stays left to right.
enum MPCodeField {
    /// Android `horizontalGravity`: right only while the field is empty in a right-to-left language.
    static func alignment(empty: Bool, rtl: Bool) -> TextAlignment { empty && rtl ? .trailing : .leading }
    static func right(empty: Bool, rtl: Bool) -> Bool { empty && rtl }
    /// Android `padding(target, ink, top, bottom)`: new (top, bottom) padding that moves the ink middle onto `target` and keeps
    /// their total, or nil when the ink is already within 0.75 of the target.
    static func padding(target: Double, ink: Double, top: Int, bottom: Int) -> (Int, Int)? {
        if target.isNaN || ink.isNaN || abs(target - ink) <= 0.75 { return nil }
        let total = top + bottom
        let newTop = min(total, max(0, top + Int((target - ink).rounded())))
        return newTop == top ? nil : (newTop, total - newTop)
    }
    /// Android `measureWidth`: the layout's own width, or (a one-line field that scrolls sideways) just the text's width.
    static func measureWidth(layoutWidth: Int, textWidth: Double) -> Int {
        (1...8192).contains(layoutWidth) ? layoutWidth : Int(ceil(max(0, textWidth))) + 2
    }
}

/// Android `PongButton.fitsOneLine` (84008a8): a one-line label shrinks (to 0.85 of its size at most, 20 pt from each edge)
/// before it touches the button's edges.
enum MPButtonFit {
    static let gap: CGFloat = 20
    static let smallest: CGFloat = 0.85
}

/// Android `PongHudLines` (cd336d3, owner's reports 11 and 21.2): the match panel's first line is a slightly larger heading,
/// every line is centred, and a practice's last line keeps a small gap above it.
enum MPHudLines {
    static let titleScale: CGFloat = 1.15
    static let practiceGap: CGFloat = 5
    /// Android `slotHeight`: a fixed portrait slot of `lines` text lines that also holds the larger title and the gap.
    static func slotHeight(lineHeight: CGFloat, lines: Int, gap: CGFloat) -> CGFloat {
        CGFloat(lines) * lineHeight + ceil(lineHeight * (titleScale - 1)) + gap
    }
    /// Android CrossJourneyActivity `progressLine` (final QA of the v36 round, item 3): "Controls: Starter · 0 / 6 · ♥ 3" on one
    /// line when it fits the panel; otherwise it breaks between the controls and the progress, so no line starts with "·".
    /// Android 5d4719b: one left-to-right isolate, never one inside another: after Arabic or Hebrew text a nested one is laid out
    /// in the wrong order ("· ♥ 2" before "0 / 6", read as "20 / 6"; v36 landscape strip, where the two lines become one).
    static func together(_ controls: String, _ score: String) -> String { controls + " · \u{2066}" + flat(score) + "\u{2069}" }
    static func broken(_ controls: String, _ score: String) -> String {
        controls + "\n\u{2066}" + flat(score).replacingOccurrences(of: " ", with: "\u{00a0}") + "\u{2069}"
    }
    /// `score` without its own isolates and their end (U+2066 to U+2069).
    static func flat(_ score: String) -> String {
        var kept = String.UnicodeScalarView()
        kept.append(contentsOf: score.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) })
        return String(kept)
    }
    static func progressLine(_ controls: String, _ score: String, room: CGFloat, width: (String) -> CGFloat) -> String {
        let one = together(controls, score)
        return room <= 0 || width(one) <= room ? one : broken(controls, score)
    }
}

/// Android PongButton (84008a8 `fitsOneLine`, cd336d3 PongTextInk): a button's label with its letters on the button's middle
/// (owner's UI rule 1). A one-line label that would come closer than 20 pt to a side is drawn a little smaller (down to 0.85 of
/// its size); a label that still does not fit keeps its size and wraps, centred.
struct MPButtonLabel: View {
    let text: String
    var size: CGFloat = 17
    var weight: Font.Weight = .bold
    var rounded = false
    init(_ text: String, size: CGFloat = 17, weight: Font.Weight = .bold, rounded: Bool = false) {
        self.text = text; self.size = size; self.weight = weight; self.rounded = rounded
    }
    var body: some View {
        ViewThatFits(in: .horizontal) {
            line(1)
            line(0.95)
            line(0.9)
            line(MPButtonFit.smallest)
            Text(text).font(.system(size: size, weight: weight, design: rounded ? .rounded : .default))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 12)
        }
    }
    private func line(_ scale: CGFloat) -> some View {
        MPInkText(text, size: size * scale, weight: weight, rounded: rounded).lineLimit(1).padding(.horizontal, MPButtonFit.gap)
    }
}
