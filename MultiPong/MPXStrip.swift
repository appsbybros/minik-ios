import SwiftUI
import UIKit
import CoreText

// Android MatchSceneLayout.measureStrip / layoutStrip / fitsAt / fitInBox and ReservedArea (MinikCrossPong 5d4719b, the landscape
// strip; final state 1600b08). The pure arrangement is LandscapeStrip.swift (shared with Android statement by statement); this
// file lays the strip out in SwiftUI over the court and measures its texts with CoreText (Android StaticLayout).

/// Android `ReservedArea` (strip part): a court under the landscape strip. `stripScores`: the size the court's own score cells
/// need in one row (`height` tall, at most `maxWidth` wide; nil = it draws none there). `strip`: the strip's box the court keeps
/// clear of (`keepOut`, view coordinates; empty in portrait) and the box it draws its score cells in (nil = none).
@MainActor protocol MPXStripCourt: AnyObject {
    func stripScores(height: Double, maxWidth: Double) -> CGSize?
    func strip(keepOut: [CGRect], scores: CGRect?)
}
extension CrossScene: MPXStripCourt {}
extension MPScene: MPXStripCourt {}

/// The strip's status (Android: the screen's status TextView, whose own look the strip keeps): the text as the screen writes it
/// (paragraphs; the strip joins them), its portrait size (the strip starts from it), weight, panel and alignment.
struct MPXStripStatus {
    let text: String
    var size: Double = 14
    var bold = true
    var fill: Color = MPXMenu.status
    var corner: Double = 16
    var alignment: TextAlignment = .leading
}

/// The classic game's score line in the strip (Android `matchScore`: 24 sp bold, outlined, no panel).
struct MPXStripScore {
    let text: String
    var size: Double = 24
}

/// What a game screen gives the landscape strip: its status, the classic score line (nil: the court draws its own cells) and the
/// court that keeps clear of the strip.
struct MPXStripSpec {
    let status: MPXStripStatus
    var score: MPXStripScore? = nil
    let court: (any MPXStripCourt)?
}

/// Android `fitsAt` / `fitInBox` with CoreText: the strip's texts are laid out as SwiftUI lays out one paragraph (whole lines of
/// the font's line height), never cut above the floor size, with the ink of the whole text centred up and down (rule 1, measured
/// on the glyphs). Results are cached (a status is measured on every redraw of the screen).
enum MPXStripText {
    /// `size` (points), the `lines` shown (the last ends with "…" only when even the floor size does not fit), the padding above
    /// the text that centres its ink in the box (`top`), and whether the whole text fits.
    struct Fit: Equatable {
        let size: Double, lines: Int, top: Double, fits: Bool
    }
    /// Android `4 dp`: the room the box keeps up and down beyond the text's lines.
    static let keep = 4.0
    /// Android GameNotice in the strip: 15 sp, never below `MIN_DOCK_SP` (11 sp); a notice that does not fit whole is not shown.
    static let noticeSize = 15.0, noticeFloor = 11.0
    static func font(_ size: Double, bold: Bool) -> UIFont { UIFont.systemFont(ofSize: CGFloat(size), weight: bold ? .bold : .regular) }

    private static let lock = NSLock()
    private static var fitCache: [String: Fit] = [:]
    private static var fitsCache: [String: Bool] = [:]

    /// `text` laid out at `size` in `width` points: its lines (CoreText breaks lines and orders bidi text as SwiftUI does).
    private static func lines(_ text: String, _ width: Double, _ size: Double, bold: Bool) -> [CTLine] {
        if text.isEmpty { return [] }
        let attributed = NSAttributedString(string: text, attributes: [.font: font(size, bold: bold)])
        let setter = CTFramesetterCreateWithAttributedString(attributed as CFAttributedString)
        let path = CGPath(rect: CGRect(x: 0, y: 0, width: max(1, width), height: 100_000), transform: nil)
        let frame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), path, nil)
        return (CTFrameGetLines(frame) as? [CTLine]) ?? []
    }
    private static func height(_ text: String, _ width: Double, _ size: Double, bold: Bool) -> Double {
        Double(lines(text, width, size, bold: bold).count) * Double(font(size, bold: bold).lineHeight)
    }

    /// Android `fitsAt`: true when `text` laid out at `size` fits whole in `w` x `h` (`side` points of padding at each side).
    static func fitsAt(_ text: String, _ w: Double, _ h: Double, _ size: Double, bold: Bool = true, side: Double = 8) -> Bool {
        let key = "\(text)\u{1}\(w)/\(h)/\(size)/\(bold)/\(side)"
        lock.lock()
        if let known = fitsCache[key] { lock.unlock(); return known }
        lock.unlock()
        let fits = height(text, max(1, w - 2 * side), size, bold: bold) <= h - keep
        lock.lock()
        if fitsCache.count > 400 { fitsCache.removeAll() }
        fitsCache[key] = fits
        lock.unlock()
        return fits
    }

    /// Android `fitInBox`: the largest size from `base` down to `floor` (in 0.5 pt steps) at which `text` fits `w` x `h` in as many
    /// lines as the box holds, and the top padding that centres the ink of the lines shown. Only when it does not fit even at
    /// `floor` do the lines that fit show, the last ending with "…" (`fits` false then).
    static func fitInBox(_ text: String, _ w: Double, _ h: Double, base: Double, floor: Double, bold: Bool = true, side: Double = 8,
                         maxLines: Int = 12) -> Fit {
        let key = "\(text)\u{1}\(w)/\(h)/\(base)/\(floor)/\(bold)/\(side)/\(maxLines)"
        lock.lock()
        if let known = fitCache[key] { lock.unlock(); return known }
        lock.unlock()
        let fit = measure(text, w, h, base: base, floor: floor, bold: bold, side: side, maxLines: maxLines)
        lock.lock()
        if fitCache.count > 400 { fitCache.removeAll() }
        fitCache[key] = fit
        lock.unlock()
        return fit
    }
    private static func measure(_ text: String, _ w: Double, _ h: Double, base: Double, floor: Double, bold: Bool, side: Double,
                                maxLines: Int) -> Fit {
        let avail = max(1, w - 2 * side), inner = h - keep
        let size = LandscapeStrip.fitSize(base, floor, 0.5) { s in
            let count = lines(text, avail, s, bold: bold).count
            return count <= maxLines && Double(count) * Double(font(s, bold: bold).lineHeight) <= inner
        }
        let laid = lines(text, avail, size, bold: bold)
        let f = font(size, bold: bold), lineHeight = Double(f.lineHeight), ascent = Double(f.ascender)
        guard !laid.isEmpty else { return Fit(size: size, lines: 1, top: max(0, (h - lineHeight) / 2), fits: true) }
        let fits = laid.count <= maxLines && Double(laid.count) * lineHeight <= inner
        let shown = fits ? laid.count : max(1, min(maxLines, (0..<laid.count).filter { Double($0 + 1) * lineHeight <= inner }.count))
        // The ink (CoreText glyph bounds, y up from each line's baseline): the first line's top to the last shown line's bottom.
        // A line's baseline sits `ascent` below its top (y down from the text's top).
        let first = CTLineGetBoundsWithOptions(laid[0], .useGlyphPathBounds)
        let last = CTLineGetBoundsWithOptions(laid[shown - 1], .useGlyphPathBounds)
        let inkTop = first.isNull || first.isEmpty ? 0 : ascent - Double(first.maxY)
        let inkBottom = last.isNull || last.isEmpty ? Double(shown) * lineHeight : Double(shown - 1) * lineHeight + ascent - Double(last.minY)
        let total = max(0, h - Double(shown) * lineHeight)
        let top = LandscapeStrip.inkPaddingTop(Int(h.rounded()), Int(inkTop.rounded()), Int(inkBottom.rounded()), Int(total.rounded(.down)))
        return Fit(size: size, lines: shown, top: Double(top), fits: fits)
    }
    /// A one-line text's width in `font` (Android `measureText`).
    static func width(_ text: String, _ font: UIFont) -> Double { Double(NSString(string: text).size(withAttributes: [.font: font]).width) }
}

/// The landscape strip (v36 owner, 6 December 2026: everything that is not the table and players goes above it, so they can
/// stretch across the whole width and be big): one full-width strip at the top, as tall as the tools row, over the court and
/// nothing else over it. From the reading side: the tools in one row, the status (one paragraph in one line, a second only inside
/// the strip; a hint that does not fit at 11 pt shows as the moment's plain status), and the scores in one row at the far end
/// (the court's own cells, or the classic score line). A game notice takes the status's place for its few seconds.
struct MPXStrip<Tools: View>: View {
    let size: CGSize
    let tools: Int
    @ViewBuilder let toolbar: () -> Tools
    let spec: MPXStripSpec
    /// `MPXGameNotice.shared`.
    @ObservedObject var notice: MPXGameNotice
    /// Android `STRIP_GAP` and the tools' cell (dp → points).
    static var gap: Int { 6 }
    static var cell: Int { 46 }
    /// Android `STATUS_FLOOR_SP`: an essential status that does not fit at 11 pt shrinks down to this rather than lose words.
    static var statusFloor: Double { 8 }

    struct Plan: Equatable {
        let strip: CGRect, tools: CGRect, status: CGRect, scores: CGRect
    }
    /// The strip's boxes in this `size` (Android measureStrip): only sizes decide, never the texts shown.
    @MainActor static func plan(_ size: CGSize, tools: Int, spec: MPXStripSpec) -> Plan {
        let w = Int(Double(size.width).rounded(.down))
        let scores: Int
        if let score = spec.score {
            // Android: the score line as wide as "88 : 88" from the start, 10 dp of padding at each side.
            let font = MPXStripText.font(score.size, bold: true)
            scores = Int(MPXStripText.width(MPMatchText.score(88, 88), font) + 20 + 1)
        } else {
            scores = Int((spec.court?.stripScores(height: Double(cell), maxWidth: Double(w / 2))?.width ?? 0).rounded(.up))
        }
        let b = LandscapeStrip.arrange(width: w, gap: gap, height: cell, tools: max(0, tools) * cell, scores: scores, rtl: MPText.rtl)
        func rect(_ box: LandscapeStrip.Box) -> CGRect {
            box.empty ? .zero : CGRect(x: box.left, y: box.top, width: box.width, height: box.height)
        }
        return Plan(strip: rect(b.strip), tools: CGRect(x: b.tools.left, y: b.tools.top, width: max(0, b.tools.width), height: b.tools.height),
                    status: rect(b.status), scores: rect(b.scores))
    }

    var body: some View {
        let plan = MPXStrip.plan(size, tools: tools, spec: spec)
        let covered = notice.inStrip && notice.text != nil
        ZStack(alignment: .topLeading) {
            Color.clear.allowsHitTesting(false)
            if tools > 0 {
                HStack(spacing: 4) { toolbar() }
                    .environment(\.mpxToolHeight, CGFloat(MPXStrip.cell))
                    .environment(\.layoutDirection, MPText.rtl ? .rightToLeft : .leftToRight)
                    .frame(width: plan.tools.width, height: plan.tools.height)
                    .offset(x: plan.tools.minX, y: plan.tools.minY)
            }
            if plan.status.width > 16 {
                statusView(plan.status).opacity(covered ? 0 : 1)
                if covered, let text = notice.text { noticeView(text, plan.status).transition(.opacity) }
            }
            if let score = spec.score, plan.scores.width > 0 { scoreView(score, plan.scores) }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .environment(\.layoutDirection, .leftToRight)
        .animation(.easeInOut(duration: 0.18), value: covered)
        .onAppear { place(plan) }
        .onChange(of: plan) { _, next in place(next) }
        .onDisappear { notice.slot = nil }
    }
    /// Android `layoutStrip` → ReservedArea: the court keeps clear of the strip and (cross) draws its cells in the scores box; a
    /// game notice gets the status's place (Android `noticeSlot`).
    @MainActor private func place(_ plan: Plan) {
        spec.court?.strip(keepOut: [plan.strip], scores: spec.score == nil && plan.scores.width > 0 ? plan.scores : nil)
        notice.slot = plan.status.width > 16 ? plan.status.size : nil
    }
    /// The status in its box: one paragraph, the largest size that fits whole from the screen's own size down to 8 pt (a hint only
    /// at 11 pt or more, else the plain status), its ink centred up and down.
    private func statusView(_ box: CGRect) -> some View {
        let status = spec.status
        let w = Double(box.width), h = Double(box.height)
        let chosen = LandscapeStrip.stripStatus(status.text, LandscapeStrip.hints()) {
            MPXStripText.fitsAt(LandscapeStrip.oneParagraph($0), w, h, LandscapeStrip.statusMinimum, bold: status.bold)
        }
        let shown = LandscapeStrip.oneParagraph(chosen)
        let fit = MPXStripText.fitInBox(shown, w, h, base: status.size, floor: MPXStrip.statusFloor, bold: status.bold)
        let alignment: Alignment = status.alignment == .center ? .center : (status.alignment == .trailing ? .trailing : .leading)
        return Text(shown).font(.system(size: CGFloat(fit.size), weight: status.bold ? .bold : .regular)).foregroundStyle(.white)
            .multilineTextAlignment(status.alignment).lineLimit(max(1, fit.lines)).truncationMode(.tail)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: max(0, box.width - 16), alignment: alignment)
            .padding(.top, CGFloat(fit.top))
            .frame(width: box.width, height: box.height, alignment: .top)
            .background(status.fill, in: RoundedRectangle(cornerRadius: CGFloat(status.corner)))
            .environment(\.layoutDirection, MPText.rtl ? .rightToLeft : .leftToRight)
            .offset(x: box.minX, y: box.minY)
            .allowsHitTesting(false)
            .accessibilityElement(children: .combine).accessibilityAddTraits(.updatesFrequently)
    }
    /// Android GameNotice in the strip: the status's box, the text leading-aligned at 15 pt down to 11 pt, its ink centred.
    private func noticeView(_ text: String, _ box: CGRect) -> some View {
        let fit = MPXStripText.fitInBox(text, Double(box.width), Double(box.height), base: MPXStripText.noticeSize, floor: MPXStripText.noticeFloor, bold: false)
        return Text(text).font(.system(size: CGFloat(fit.size))).foregroundStyle(.white)
            .multilineTextAlignment(.leading).lineLimit(max(1, fit.lines)).truncationMode(.tail)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: max(0, box.width - 16), alignment: .leading)
            .padding(.top, CGFloat(fit.top))
            .frame(width: box.width, height: box.height, alignment: .top)
            .background(Color(red: 0x16 / 255, green: 0x28 / 255, blue: 0x3a / 255).opacity(0xf2 / 255), in: RoundedRectangle(cornerRadius: 14))
            .environment(\.layoutDirection, MPText.rtl ? .rightToLeft : .leftToRight)
            .offset(x: box.minX, y: box.minY)
            .allowsHitTesting(false)
            .accessibilityAddTraits(.updatesFrequently)
    }
    /// The classic score line ("a : b", left to right), its ink centred in the box.
    private func scoreView(_ score: MPXStripScore, _ box: CGRect) -> some View {
        let fit = MPXStripText.fitInBox(score.text, Double(box.width), Double(box.height), base: score.size, floor: score.size, side: 10, maxLines: 1)
        return Text(score.text).font(.system(size: CGFloat(fit.size), weight: .bold)).foregroundStyle(.white).lineLimit(1)
            .shadow(color: MPStyle.outline, radius: 1).shadow(color: MPStyle.outline, radius: 1)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: max(0, box.width - 20), alignment: .center)
            .padding(.top, CGFloat(fit.top))
            .frame(width: box.width, height: box.height, alignment: .top)
            .offset(x: box.minX, y: box.minY)
            .allowsHitTesting(false)
            .accessibilityAddTraits(.updatesFrequently)
    }
}

/// The tools' height (MPXTool): 48 pt, 46 pt in the landscape strip (Android MatchToolbar `cell`).
private struct MPXToolHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat = 48
}
extension EnvironmentValues {
    var mpxToolHeight: CGFloat {
        get { self[MPXToolHeightKey.self] }
        set { self[MPXToolHeightKey.self] = newValue }
    }
    /// The match screen's tablet scale (`MPXTablet`), set by MPXMatchLayout for its portrait bars: 1 on a phone.
    var mpxScale: CGFloat {
        get { self[MPXScaleKey.self] }
        set { self[MPXScaleKey.self] = newValue }
    }
}
private struct MPXScaleKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1
}

/// iOS (store screenshot review, 2026-12-25): on an iPad the portrait match screen's bars (tools, status, scores, name tags) grow
/// with the screen instead of keeping a phone's sizes on a 13" display. 1 on a phone and in landscape (the strip keeps its own
/// sizes); on an iPad the shorter side over 600 pt, from 1 to 1.35 (iPad mini 1.24, 11" and 13" 1.35; a narrow Split View 1).
enum MPXTablet {
    static let most: CGFloat = 1.35
    @MainActor static func scale(_ size: CGSize) -> CGFloat {
        guard UIDevice.current.userInterfaceIdiom == .pad, size.height >= size.width else { return 1 }
        return min(most, max(1, size.width / 600))
    }
}

/// Reads the match screen's tablet scale where a status view is built (`mpxScale`).
struct MPXScaled<Content: View>: View {
    @Environment(\.mpxScale) private var scale
    @ViewBuilder let content: (CGFloat) -> Content
    var body: some View { content(scale) }
}
