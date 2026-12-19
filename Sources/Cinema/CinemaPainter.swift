import CoreText
import ImageIO
import SwiftUI
import UIKit

// Android cinema/CinemaPainter.kt (0791f93; Android main f322517): the cinema's colours and the pieces every
// cinema view draws (curtains, signs, bulbs, stars, seats, popcorn, places, badges), in points (Android dp) with the
// same shapes and colours, and the texts drawn on their ink (UI rule 1).

enum CinemaColors {
    static func hex(_ value: UInt32, alpha: Double = 1) -> Color { ToyStoreColors.hex(value, alpha: alpha) }
    static func argb(_ a: Int, _ r: Int, _ g: Int, _ b: Int) -> Color { ToyStoreColors.argb(a, r, g, b) }

    static let purple = hex(0x4A2C9A)
    static let purpleDark = hex(0x3A1E78)
    static let navy = hex(0x2E2160)
    static let cream = hex(0xFFF7E0)
    static let gold = hex(0xF4B531)
    static let goldDark = hex(0xC9861A)
    /// A wrong picture's place, for a moment.
    static let wrong = hex(0xE0475B)
    static let star = hex(0xFFD43B)
    static let starEdge = hex(0xF08C00)
    static let red = hex(0xD92B45)
    static let redDark = hex(0x8F1730)
    static let green = hex(0x3FB23A)
    static let lilac = hex(0xF4ECFF)
    static let lilacLine = hex(0xA98BE0)
    /// The pills' and the caption's face.
    static let pillFace = hex(0xFFF3D2)
    /// The subtitle ("Choose a film").
    static let subtitle = hex(0x5A2BA0)
    /// Android fragment_cinema.xml's background.
    static let background = hex(0x4B2384)
}

enum CinemaPainter {
    typealias C = CinemaColors

    static func rect(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat) -> CGRect {
        CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    static func roundRect(_ r: CGRect, _ radius: CGFloat) -> Path { ToyStorePainter.roundRect(r, radius) }

    static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path { ToyStorePainter.circle(cx, cy, r) }

    static func vertical(_ colors: [Color], _ y0: CGFloat, _ y1: CGFloat, stops: [CGFloat]? = nil) -> GraphicsContext.Shading {
        let gradient = stops.map { Gradient(stops: zip(colors, $0).map { Gradient.Stop(color: $0, location: $1) }) }
            ?? Gradient(colors: colors)
        return .linearGradient(gradient, startPoint: CGPoint(x: 0, y: y0), endPoint: CGPoint(x: 0, y: y1))
    }

    static func radial(_ inner: Color, _ outer: Color, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> GraphicsContext.Shading {
        .radialGradient(Gradient(colors: [inner, outer]), center: CGPoint(x: cx, y: cy), startRadius: 0, endRadius: max(r, 0.001))
    }

    /// The wall: deep purple at the top, lilac lower down.
    static func wall(_ c: GraphicsContext, _ w: CGFloat, _ h: CGFloat) {
        c.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: vertical(
            [C.hex(0x3B1A6E), C.hex(0x6B3DB3), C.hex(0xA584E2), C.hex(0x8A63CF)], 0, h, stops: [0, 0.32, 0.78, 1]
        ))
    }

    /// A red stage curtain at the left or right edge, `cw` wide at the top and `ch` tall (to the floor), tied back
    /// with a gold tie at `tieY`.
    static func curtain(_ c: GraphicsContext, w: CGFloat, cw: CGFloat, ch: CGFloat, left: Bool, tieY: CGFloat? = nil) {
        let tieY = tieY ?? 0.66 * ch
        let x0: CGFloat = left ? 0 : w
        let dir: CGFloat = left ? 1 : -1
        let below = ch - tieY
        var path = Path()
        path.move(to: CGPoint(x: x0, y: 0))
        path.addLine(to: CGPoint(x: x0 + dir * cw, y: 0))
        // The curtain's inner edge curves in to the tie, then falls to the floor, a little wider.
        path.addCurve(to: CGPoint(x: x0 + dir * 0.3 * cw, y: tieY),
                      control1: CGPoint(x: x0 + dir * 0.75 * cw, y: 0.52 * tieY),
                      control2: CGPoint(x: x0 + dir * 0.25 * cw, y: 0.8 * tieY))
        path.addCurve(to: CGPoint(x: x0 + dir * 0.44 * cw, y: ch),
                      control1: CGPoint(x: x0 + dir * 0.36 * cw, y: tieY + 0.35 * below),
                      control2: CGPoint(x: x0 + dir * 0.48 * cw, y: tieY + 0.75 * below))
        path.addLine(to: CGPoint(x: x0, y: ch))
        path.closeSubpath()
        c.fill(path, with: .linearGradient(
            Gradient(colors: [C.redDark, C.red, C.hex(0xF0566B), C.red, C.redDark, C.red, C.hex(0xB91F38)]),
            startPoint: CGPoint(x: x0, y: 0), endPoint: CGPoint(x: x0 + dir * cw, y: 0)
        ))
        // The gold tie.
        let t = 0.085 * cw
        c.fill(roundRect(rect(min(x0, x0 + dir * 0.42 * cw), tieY - t / 2, max(x0, x0 + dir * 0.42 * cw), tieY + t / 2), t / 2), with: .color(C.gold))
        c.fill(circle(x0 + dir * 0.36 * cw, tieY, 0.14 * cw), with: .color(C.goldDark))
        c.fill(circle(x0 + dir * 0.36 * cw, tieY - 0.02 * cw, 0.093 * cw), with: .color(C.star))
    }

    /// The valance across the top: a red band with round scallops and a gold edge.
    static func valance(_ c: GraphicsContext, w: CGFloat, vh: CGFloat) {
        guard vh > 0 else { return }
        let n = max(5, Int(w / (2.4 * vh)))
        let step = w / CGFloat(n)
        var path = Path()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: w, y: 0))
        path.addLine(to: CGPoint(x: w, y: 0.55 * vh))
        for i in stride(from: n - 1, through: 0, by: -1) {
            let x = CGFloat(i) * step
            path.addQuadCurve(to: CGPoint(x: x, y: 0.55 * vh), control: CGPoint(x: x + step / 2, y: 1.25 * vh))
        }
        path.closeSubpath()
        c.fill(path.applying(CGAffineTransform(translationX: 0, y: 0.12 * vh)), with: .color(C.gold))
        c.fill(path, with: vertical([C.red, C.redDark], 0, vh))
    }

    /// A five-pointed star centred at (cx, cy), `r` to its points.
    static func star(_ c: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, fill: Color = C.star, edge: Color = C.starEdge) {
        guard r > 0 else { return }
        var path = Path()
        for k in 0..<10 {
            let radius = k % 2 == 0 ? r : 0.46 * r
            let a = -Double.pi / 2 + Double(k) * Double.pi / 5
            let point = CGPoint(x: cx + radius * CGFloat(cos(a)), y: cy + radius * CGFloat(sin(a)))
            if k == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        c.stroke(path, with: .color(edge), style: StrokeStyle(lineWidth: 0.22 * r, lineJoin: .round))
        c.fill(path, with: .color(fill))
        // A shine on the upper left.
        c.fill(circle(cx - 0.22 * r, cy - 0.2 * r, 0.13 * r), with: .color(C.argb(150, 255, 255, 255)))
    }

    /// A sign: gold frame, cream face (the face is `box` inset by `rim`).
    static func sign(_ c: GraphicsContext, _ box: CGRect, rim: CGFloat, face: Color = C.cream) {
        guard box.width > 0, box.height > 0 else { return }
        let r = min(box.height / 2, 22 * rim / 4)
        c.fill(roundRect(rect(box.minX, box.minY + 0.6 * rim, box.maxX, box.maxY + 0.9 * rim), r), with: .color(C.argb(70, 40, 10, 80)))
        c.fill(roundRect(box, r), with: vertical([C.hex(0xFFD866), C.goldDark], box.minY, box.maxY))
        c.fill(roundRect(box.insetBy(dx: rim, dy: rim), r - rim / 2), with: .color(face))
    }

    /// Light bulbs evenly around the rounded rectangle `box` (marquee lights).
    static func bulbs(_ c: GraphicsContext, _ box: CGRect, radius: CGFloat, spacing: CGFloat) {
        guard spacing > 0, radius > 0 else { return }
        let perimeter = 2 * (box.width + box.height)
        let count = max(8, Int(perimeter / spacing))
        for i in 0..<count {
            var d = CGFloat(i) * perimeter / CGFloat(count)
            let x: CGFloat
            let y: CGFloat
            if d < box.width {
                x = box.minX + d; y = box.minY
            } else if d < box.width + box.height {
                d -= box.width; x = box.maxX; y = box.minY + d
            } else if d < 2 * box.width + box.height {
                d -= box.width + box.height; x = box.maxX - d; y = box.maxY
            } else {
                d -= 2 * box.width + box.height; x = box.minX; y = box.maxY - d
            }
            c.fill(circle(x, y, 2.2 * radius), with: radial(C.argb(120, 255, 236, 150), C.argb(0, 255, 236, 150), x, y, 2.2 * radius))
            c.fill(circle(x, y, radius), with: .color(C.hex(0xFFF6C2)))
        }
    }

    /// The cinema screen's frame: a dark bezel with a gold rim and bulbs.
    static func screenFrame(_ c: GraphicsContext, _ frame: CGRect, s: CGFloat) {
        let r = 14 * s
        c.fill(roundRect(rect(frame.minX, frame.minY + 4 * s, frame.maxX, frame.maxY + 6 * s), r), with: .color(C.argb(80, 20, 0, 50)))
        c.fill(roundRect(frame, r), with: vertical([C.hex(0xFFD866), C.goldDark], frame.minY, frame.maxY))
        c.fill(roundRect(frame.insetBy(dx: 3.5 * s, dy: 3.5 * s), r - 3 * s), with: .color(C.navy))
        bulbs(c, frame.insetBy(dx: 1.75 * s, dy: 1.75 * s), radius: 1.5 * s, spacing: 13 * s)
    }

    /// A row of red cinema seats along the bottom of `area` (only their backs show).
    static func seats(_ c: GraphicsContext, _ area: CGRect, s: CGFloat) {
        if area.height < 8 { return }
        let seatW = min(1.25 * area.height, 96 * s)
        let gap = 0.1 * seatW
        let count = Int(area.width / (seatW + gap)) + 2
        let start = area.midX - CGFloat(count) * (seatW + gap) / 2
        let top = area.minY + 0.12 * area.height
        for i in 0..<count {
            let x = start + CGFloat(i) * (seatW + gap)
            let seat = rect(x, top, x + seatW, area.maxY + 0.3 * area.height)
            c.fill(roundRect(seat, 0.32 * seatW), with: vertical([C.hex(0xE8435B), C.redDark], seat.minY, area.maxY))
            let shine = rect(x + 0.18 * seatW, top + 0.1 * area.height, x + 0.82 * seatW, top + 0.22 * area.height)
            c.fill(roundRect(shine, shine.height / 2), with: .color(C.argb(70, 255, 255, 255)))
        }
    }

    /// A striped popcorn bucket, its bottom centre at (cx, bottom), `h` tall.
    static func popcorn(_ c: GraphicsContext, cx: CGFloat, bottom: CGFloat, h: CGFloat) {
        guard h > 0 else { return }
        let topW = 0.78 * h
        let botW = 0.56 * h
        let top = bottom - 0.68 * h
        // Popcorn puffs over the rim.
        let puffs: [(CGFloat, CGFloat)] = [(-0.3, 0), (-0.12, -0.12), (0.08, -0.08), (0.26, 0), (0, 0.05), (-0.2, 0.08), (0.18, 0.1)]
        for (dx, dy) in puffs { c.fill(circle(cx + dx * h, top + dy * h, 0.15 * h), with: .color(C.hex(0xFFF3C4))) }
        for (dx, dy) in puffs.prefix(4) {
            c.fill(circle(cx + dx * h + 0.04 * h, top + dy * h + 0.04 * h, 0.07 * h), with: .color(C.hex(0xFFE08A)))
        }
        var bucket = Path()
        bucket.move(to: CGPoint(x: cx - topW / 2, y: top))
        bucket.addLine(to: CGPoint(x: cx + topW / 2, y: top))
        bucket.addLine(to: CGPoint(x: cx + botW / 2, y: bottom))
        bucket.addLine(to: CGPoint(x: cx - botW / 2, y: bottom))
        bucket.closeSubpath()
        var clipped = c
        clipped.clip(to: bucket)
        clipped.fill(Path(rect(cx - topW, top, cx + topW, bottom)), with: .color(.white))
        let stripe = topW / 5
        for k in stride(from: -3, through: 3, by: 2) {
            clipped.fill(Path(rect(cx + CGFloat(k) * stripe - stripe / 2, top, cx + CGFloat(k) * stripe + stripe / 2, bottom)), with: .color(C.red))
        }
        c.fill(roundRect(rect(cx - topW / 2 - 0.03 * h, top - 0.03 * h, cx + topW / 2 + 0.03 * h, top + 0.06 * h), 0.03 * h), with: .color(C.gold))
        star(c, cx, bottom - 0.3 * h, 0.12 * h)
    }

    /// A dashed, rounded place with its big number (the ordering activity's empty place).
    static func place(_ c: GraphicsContext, _ box: CGRect, number: String, s: CGFloat, highlight: Bool, wrong: Bool) {
        let r = 0.14 * min(box.width, box.height)
        let fill = wrong ? C.hex(0xFFE1E4) : highlight ? C.hex(0xFFF4C9) : .white
        c.fill(roundRect(box, r), with: .color(fill))
        let line = wrong ? C.wrong : highlight ? C.goldDark : C.lilacLine
        c.stroke(roundRect(box.insetBy(dx: 4 * s, dy: 4 * s), r * 0.8), with: .color(line),
                 style: StrokeStyle(lineWidth: (highlight || wrong ? 3 : 2.2) * s, dash: [7 * s, 5 * s]))
        let digit = wrong ? C.wrong : highlight ? C.goldDark : C.hex(0xB59BE5)
        ToyStorePainter.drawDigits(c, number, in: box, color: digit, fraction: 0.46)
    }

    /// A round number badge (the place's number, on a placed picture's corner).
    static func badge(_ c: GraphicsContext, cx: CGFloat, cy: CGFloat, r: CGFloat, number: String) {
        c.fill(circle(cx, cy, r), with: .color(.white))
        c.fill(circle(cx, cy, 0.84 * r), with: .color(C.purple))
        ToyStorePainter.drawDigits(c, number, in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r), color: .white, fraction: 0.62)
    }

    /// A check mark in a green circle (a right answer).
    static func check(_ c: GraphicsContext, cx: CGFloat, cy: CGFloat, r: CGFloat) {
        c.fill(circle(cx, cy, r), with: .color(.white))
        c.fill(circle(cx, cy, 0.84 * r), with: .color(C.green))
        var path = Path()
        path.move(to: CGPoint(x: cx - 0.42 * r, y: cy + 0.02 * r))
        path.addLine(to: CGPoint(x: cx - 0.1 * r, y: cy + 0.34 * r))
        path.addLine(to: CGPoint(x: cx + 0.46 * r, y: cy - 0.32 * r))
        c.stroke(path, with: .color(.white), style: StrokeStyle(lineWidth: 0.2 * r, lineCap: .round, lineJoin: .round))
    }

    /// `image` scaled to cover `dst` (its middle part shows), clipped to rounded corners of `radius`.
    static func drawCover(_ c: GraphicsContext, _ image: GraphicsContext.ResolvedImage, _ dst: CGRect, radius: CGFloat) {
        let size = image.size
        guard size.width > 0, size.height > 0, dst.width > 0, dst.height > 0 else { return }
        let scale = max(dst.width / size.width, dst.height / size.height)
        let w = size.width * scale
        let h = size.height * scale
        var clipped = c
        clipped.clip(to: roundRect(dst, radius))
        clipped.draw(image, in: CGRect(x: dst.midX - w / 2, y: dst.midY - h / 2, width: w, height: h))
    }

    /// A pill: a sign with a cream face and a star at each end ("Put the story in order").
    static func pill(_ c: GraphicsContext, _ box: CGRect, s: CGFloat) {
        sign(c, box, rim: 3.5 * s, face: C.pillFace)
        let r = min(0.36 * box.height, 15 * s)
        star(c, box.minX + 2 * s, box.midY, r)
        star(c, box.maxX - 2 * s, box.midY, r)
    }
}

// MARK: Texts drawn on their ink

/// A text laid out as Android's StaticLayout does it here (centred lines, balanced breaks, no font padding), drawn
/// as glyph outlines so its letters (not the font's line box) are centred where they go (UI rule 1).
struct CinemaTextBlock {
    struct Line {
        let text: String
        let glyphs: ToyStoreGlyphs
    }

    let lines: [Line]
    let font: UIFont
    let lineSpacing: CGFloat

    var size: CGFloat { font.pointSize }
    /// One line's height (the font's ascent plus descent, Android's includeFontPadding off).
    var lineHeight: CGFloat { font.ascender - font.descender }
    var height: CGFloat {
        lines.isEmpty ? 0 : CGFloat(lines.count) * lineHeight + CGFloat(lines.count - 1) * lineSpacing
    }
    var width: CGFloat { lines.map(\.glyphs.advance).max() ?? 0 }

    func baseline(_ line: Int) -> CGFloat { CGFloat(line) * (lineHeight + lineSpacing) + font.ascender }

    /// Android CinemaPainter.textMiddle: the vertical middle of the letters from the block's top. Hebrew, Latin and
    /// Cyrillic from the letters' body top (ה, H) on the first line to the last line's base line; other scripts
    /// (Arabic, Amharic) from their ink's top to their ink's bottom.
    var textMiddle: CGFloat {
        guard let first = lines.first, let last = lines.last else { return 0 }
        let lastIndex = lines.count - 1
        let letter = first.text.first(where: \.isLetter)
        if let letter, let body = Self.bodyLetter(letter) {
            let top = ToyStoreGlyphs(body, font: font).bounds.minY
            return (baseline(0) + top + baseline(lastIndex)) / 2
        }
        if letter == nil {
            let top = ToyStoreGlyphs("H", font: font).bounds.minY
            return (baseline(0) + top + baseline(lastIndex)) / 2
        }
        let firstInk = first.glyphs.bounds
        let lastInk = last.glyphs.bounds
        guard !firstInk.isNull, !lastInk.isNull else { return height / 2 }
        return (baseline(0) + firstInk.minY + baseline(lastIndex) + lastInk.maxY) / 2
    }

    private static func bodyLetter(_ c: Character) -> String? {
        guard let v = c.unicodeScalars.first?.value else { return nil }
        switch v {
        case 0x0590...0x05FF, 0xFB1D...0xFB4F: return "ה"
        case 0x0041...0x024F, 0x1E00...0x1EFF, 0x0370...0x03FF, 0x0400...0x04FF: return "H"
        default: return nil
        }
    }

    /// The lines' outlines, each centred on `centerX`, with the letters' middle on `centerY`.
    func path(centerX: CGFloat, centerY: CGFloat) -> Path {
        var out = Path()
        let top = centerY - textMiddle
        for (i, line) in lines.enumerated() {
            out.addPath(line.glyphs.placed(at: CGPoint(x: centerX - line.glyphs.advance / 2, y: top + baseline(i))))
        }
        return out
    }

    /// `text` broken into lines no wider than `maxWidth` (never a word broken unless it alone is too wide), with
    /// Android's balanced breaks: the narrowest width that keeps the number of lines.
    static func make(_ text: String, font: UIFont, maxWidth: CGFloat, lineSpacing: CGFloat = 0, rtl: Bool? = nil) -> CinemaTextBlock {
        let width = max(1, maxWidth)
        var lines = breakLines(text, font: font, width: width)
        if lines.count > 1 {
            var low: CGFloat = 1
            var high = width
            while high - low > 1 {
                let middle = ((low + high) / 2).rounded(.down)
                if breakLines(text, font: font, width: middle).count <= lines.count { high = middle } else { low = middle }
            }
            lines = breakLines(text, font: font, width: min(width, high))
        }
        return CinemaTextBlock(lines: lines.map { Line(text: $0, glyphs: ToyStoreGlyphs($0, font: font)) }, font: font, lineSpacing: lineSpacing)
    }

    /// Greedy line breaks at `width` (Core Text's word breaks; explicit new lines kept).
    static func breakLines(_ text: String, font: UIFont, width: CGFloat) -> [String] {
        var out: [String] = []
        for paragraph in text.components(separatedBy: "\n") {
            let attributed = NSAttributedString(string: paragraph, attributes: [.font: font])
            let typesetter = CTTypesetterCreateWithAttributedString(attributed)
            let length = attributed.length
            if length == 0 { out.append(""); continue }
            var start = 0
            while start < length {
                let count = CTTypesetterSuggestLineBreak(typesetter, start, Double(width))
                let used = max(1, count)
                let piece = (paragraph as NSString).substring(with: NSRange(location: start, length: used))
                out.append(piece.trimmingCharacters(in: .whitespaces))
                start += used
            }
        }
        return out
    }

    /// Android CinemaPainter.fit: `text` as big as fits `maxWidth` on at most `maxLines` lines without breaking a
    /// word, from `maxSize` down to `minSize`.
    static func fit(_ text: String, maxWidth: CGFloat, maxLines: Int, maxSize: CGFloat, minSize: CGFloat) -> CinemaTextBlock {
        var size = max(maxSize, 1)
        let floor = max(minSize, 1)
        while true {
            let font = ToyStoreFonts.bold(size)
            let block = make(text, font: font, maxWidth: maxWidth)
            let brokenWord = block.brokeWord(text)
            let tooWide = block.lines.contains { $0.glyphs.advance > maxWidth + 0.5 }
            if (block.lines.count <= maxLines && !brokenWord && !tooWide) || size <= floor { return block }
            size = max(floor, size - max(1, 0.05 * size))
        }
    }

    /// A line ends inside a word (a letter or digit on both sides of the break).
    func brokeWord(_ text: String) -> Bool {
        guard lines.count > 1 else { return false }
        let letters = Array(text)
        var index = 0
        for line in lines.dropLast() {
            // Find this line in the text from `index` on.
            let chars = Array(line.text)
            guard !chars.isEmpty else { continue }
            var found = -1
            var i = index
            while i + chars.count <= letters.count {
                if Array(letters[i..<i + chars.count]) == chars { found = i; break }
                i += 1
            }
            guard found >= 0 else { continue }
            let end = found + chars.count
            if end > 0, end < letters.count, (letters[end - 1].isLetter || letters[end - 1].isNumber),
               (letters[end].isLetter || letters[end].isNumber) {
                return true
            }
            index = end
        }
        return false
    }
}

// MARK: Pictures

/// The films' pictures, decoded at a bounded size (Android CinemaLibrary.bitmap), once each.
@MainActor
enum CinemaImages {
    private static var cache: [String: UIImage] = [:]

    static func image(_ url: URL, maxPixels: Int) -> UIImage? {
        let key = "\(url.path)#\(maxPixels)"
        if let cached = cache[key] { return cached }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let image = UIImage(cgImage: cg)
        if cache.count > 80 { cache.removeAll() }
        cache[key] = image
        return image
    }

    static func clear() { cache.removeAll() }
}

// MARK: The menu card's picture

/// Android CinemaCardArt (a Drawable of 640 x 560): red curtains, a lit cinema screen with Minik in it, popcorn and
/// a star. The hub shows it on the Cinema card (bg_menu_card_pink) with CinemaCopy.menu under it.
struct CinemaCardArt: View {
    static let aspectRatio: CGFloat = 640.0 / 560.0

    var body: some View {
        Canvas { context, size in
            Self.draw(context, size: size)
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .accessibilityHidden(true)
    }

    static func draw(_ context: GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        var c = context
        c.clip(to: CinemaPainter.roundRect(CGRect(x: 0, y: 0, width: w, height: h), 0.09 * min(w, h)))
        CinemaPainter.wall(c, w, 1.6 * h)
        let s = w / 320
        // The screen with Minik in it.
        let frame = CinemaPainter.rect(0.17 * w, 0.17 * h, 0.83 * w, 0.17 * h + (0.66 * w - 18 * s) * 9 / 16 + 18 * s)
        CinemaPainter.screenFrame(c, frame, s: s)
        let screen = frame.insetBy(dx: 9 * s, dy: 9 * s)
        c.fill(CinemaPainter.roundRect(screen, 6 * s), with: CinemaPainter.vertical([CinemaColors.hex(0xBFE6FF), CinemaColors.hex(0xFBE3F4)], screen.minY, screen.maxY))
        // Android CinemaPainter.loadMinik: minik_plus_success (iOS minik_feedback_success).
        let minik = c.resolve(Image(MinikVisualAsset.success))
        if minik.size.height > 0 {
            let mh = 0.96 * screen.height
            let mw = mh * minik.size.width / minik.size.height
            var inside = c
            inside.clip(to: Path(screen))
            inside.draw(minik, in: CGRect(x: screen.midX - mw / 2, y: screen.maxY - mh, width: mw, height: mh))
        }
        CinemaPainter.seats(c, CGRect(x: 0, y: 0.86 * h, width: w, height: 0.14 * h), s: s)
        CinemaPainter.curtain(c, w: w, cw: 0.2 * w, ch: 0.95 * h, left: true)
        CinemaPainter.curtain(c, w: w, cw: 0.2 * w, ch: 0.95 * h, left: false)
        CinemaPainter.valance(c, w: w, vh: 0.1 * h)
        CinemaPainter.popcorn(c, cx: 0.86 * w, bottom: 0.97 * h, h: 0.3 * h)
        CinemaPainter.star(c, 0.11 * w, 0.84 * h, 0.07 * h)
    }
}
