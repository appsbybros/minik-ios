import SpriteKit
import UIKit
import CoreText

/// Android PongPlayerAtlas (MinikCrossPong 5c1aa4d, dd94c09): complete authored paddle poses, no detached limbs or synthetic legs.
/// Each character sheet (`mpx_pose_<id>`, and `mpx_pose_<id>_walk`) holds 12 frames: rows FRONT, SIDE, REAR of 4 phases. The
/// frame's foot, visible bounds and paddle centre are in frame pixels (`mpx_pose_atlas`, Android `pong-poses/atlas.json`).
/// Android a9140c3: every frame is registered to its pelvis (`hipX`) instead of the shoe touching the bottom row, and the floor
/// support of both shoes (`floorSupports`) is read from the same pixels. Android 4969038, d376d64, b0cdeb3, fcfd6b2: the traced
/// front hands and paddle of Minik, Mia, Flare and Kyra (`frontHands`), the only part of a far player drawn over the table.
final class MPXPoseAtlas {
    enum Facing: Int { case front = 0, side = 1, rear = 2 }
    struct Geometry { var bounds: CGRect; var racket: CGPoint; var radius: Double }
    private struct Frame { var source: CGRect; var visible: CGRect; var foot: CGPoint; var paddle: CGPoint; var radius: Double }
    private struct Sheet { var sheet: SKTexture; var size: CGSize; var frames: [Frame]; var heights: [Double]; var soles: [[CGPoint]] }
    static let shared = MPXPoseAtlas()
    private lazy var manifest: [String: Any] = {
        guard let data = NSDataAsset(name: "mpx_pose_atlas")?.data, let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return value
    }()
    private var characters: [String: Sheet] = [:]
    private var textures: [String: SKTexture] = [:]
    /// "amber" → `mpx_pose_amber`, "amber-walk" → `mpx_pose_amber_walk`.
    private static func asset(_ id: String) -> String { "mpx_pose_" + id.replacingOccurrences(of: "-", with: "_") }
    func has(_ id: String) -> Bool { manifest[id] != nil }
    private func character(_ id: String) -> Sheet? {
        if let known = characters[id] { return known }
        guard let data = manifest[id] as? [String: Any], let list = data["frames"] as? [[String: Any]], list.count >= 12,
              let image = UIImage(named: MPXPoseAtlas.asset(id)) else { return nil }
        func numbers(_ value: Any?) -> [Double] { (value as? [Any] ?? []).map { ($0 as? NSNumber)?.doubleValue ?? 0 } }
        let frames = list.map { f -> Frame in
            let r = numbers(f["rect"]), b = numbers(f["bounds"]), foot = numbers(f["foot"]), p = numbers(f["paddle"])
            func at(_ a: [Double], _ i: Int) -> Double { i < a.count ? a[i] : 0 }
            return Frame(source: CGRect(x: at(r, 0), y: at(r, 1), width: at(r, 2) - at(r, 0), height: at(r, 3) - at(r, 1)),
                         visible: CGRect(x: at(b, 0), y: at(b, 1), width: at(b, 2) - at(b, 0), height: at(b, 3) - at(b, 1)),
                         foot: CGPoint(x: at(foot, 0), y: at(foot, 1)), paddle: CGPoint(x: at(p, 0), y: at(p, 1)),
                         radius: (f["radius"] as? NSNumber)?.doubleValue ?? 20)
        }
        let size = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let sheet = SKTexture(image: image)
        sheet.filteringMode = .linear
        // Android a9140c3: a common pelvis anchor for every phase, not a different planted shoe for each drawing; mirroring now
        // turns about the body instead of moving it. Feet and racket stay intact in each original image. The alpha channel is
        // read once and released.
        var registered = frames
        var soles = frames.map { [$0.foot] }
        if let cg = image.cgImage, let alpha = Alpha(cg) {
            registered = frames.map { f -> Frame in
                var r = f
                r.foot.x = CGFloat(MPXPoseAtlas.hipX(alpha, f))
                return r
            }
            soles = registered.map { MPXPoseAtlas.soles(alpha, $0) }
        }
        let value = Sheet(sheet: sheet, size: size, frames: registered, heights: (0...2).map { Double(frames[$0 * 4].visible.height) }, soles: soles)
        characters[id] = value
        return value
    }
    /// The sheet's alpha channel, top row first (Android `Bitmap.getPixel` alpha).
    private struct Alpha {
        let width: Int, height: Int, values: [UInt8]
        init?(_ image: CGImage) {
            let w = image.width, h = image.height
            guard w > 0, h > 0 else { return nil }
            var rgba = [UInt8](repeating: 0, count: w * h * 4)
            let drawn: Bool = rgba.withUnsafeMutableBytes { buffer in
                guard let context = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
                return true
            }
            guard drawn else { return nil }
            width = w; height = h; values = stride(from: 3, to: rgba.count, by: 4).map { rgba[$0] }
        }
        func at(_ x: Int, _ y: Int) -> Int { x >= 0 && y >= 0 && x < width && y < height ? Int(values[y * width + x]) : 0 }
    }
    /// Android a9140c3 `hipX`: the median alpha-weighted centre (alpha ≥ 128) of the rows 60…68 % down the visible body, in
    /// Kotlin Float arithmetic; the authored foot when no row has an opaque pixel.
    private static func hipX(_ alpha: Alpha, _ f: Frame) -> Float {
        var centers: [Float] = []
        let top = Float(f.visible.minY), height = Float(f.visible.height)
        let first = Int(top + height * Float(0.60)), last = Int(top + height * Float(0.68))
        let left = Int(Float(f.visible.minX)), right = Int(Float(f.visible.maxX))
        let sourceX = Int(f.source.minX), sourceY = Int(f.source.minY)
        if first <= last {
            for y in first...last {
                var weight = 0.0, moment = 0.0
                for x in left..<max(left, right) {
                    let a = alpha.at(sourceX + x, sourceY + y)
                    if a >= 128 { weight += Double(a); moment += Double(a) * Double(x) }
                }
                if weight > 0 { centers.append(Float(moment / weight)) }
            }
        }
        let sorted = centers.sorted()
        return sorted.isEmpty ? Float(f.foot.x) : sorted[sorted.count / 2]
    }
    /// Android a9140c3 `floorSupports` pixels: in each column of the bottom 16 % of the visible body the lowest pixel with alpha
    /// ≥ 160; the first and last such column (frame pixels), or the registered foot when there is none.
    private static func soles(_ alpha: Alpha, _ f: Frame) -> [CGPoint] {
        var columns: [CGPoint] = []
        let top = Int(Float(f.visible.maxY) - Float(f.visible.height) * Float(0.16)), bottom = Int(Float(f.visible.maxY)) - 1
        let left = Int(Float(f.visible.minX)), right = Int(Float(f.visible.maxX))
        let sourceX = Int(f.source.minX), sourceY = Int(f.source.minY)
        if bottom >= top {
            for x in left..<max(left, right) {
                for y in stride(from: bottom, through: top, by: -1) where alpha.at(sourceX + x, sourceY + y) >= 160 {
                    columns.append(CGPoint(x: Double(x), y: Double(y)))
                    break
                }
            }
        }
        guard let first = columns.first, let last = columns.last else { return [f.foot] }
        return [first, last]
    }
    private func frame(_ id: String, _ facing: Facing, _ phase: Int) -> (Sheet, Frame)? {
        guard let c = character(id) else { return nil }
        return (c, c.frames[facing.rawValue * 4 + min(3, max(0, phase))])
    }
    /// View coordinates (y down): the drawn bounds, the paddle centre and its radius for a pose standing on `foot`.
    func geometry(_ id: String, _ facing: Facing, mirror: Bool, foot: CGPoint, height: Double, phase: Int) -> Geometry? {
        guard let pair = frame(id, facing, phase) else { return nil }
        let (c, f) = pair
        let scale = height / max(1, c.heights[facing.rawValue])
        func x(_ v: Double) -> Double { Double(foot.x) + (v - Double(f.foot.x)) * scale * (mirror ? -1 : 1) }
        func y(_ v: Double) -> Double { Double(foot.y) + (v - Double(f.foot.y)) * scale }
        let l = x(Double(f.visible.minX)), r = x(Double(f.visible.maxX))
        return Geometry(bounds: CGRect(x: min(l, r), y: y(Double(f.visible.minY)), width: abs(r - l), height: Double(f.visible.height) * scale),
                        racket: CGPoint(x: x(Double(f.paddle.x)), y: y(Double(f.paddle.y))), radius: f.radius * scale)
    }
    /// Android a9140c3 `floorSupports`: the ground support of both shoes, not just the single registration anchor (view
    /// coordinates, y down). Empty when the art is missing.
    func floorSupports(_ id: String, _ facing: Facing, mirror: Bool, foot: CGPoint, height: Double, phase: Int) -> [CGPoint] {
        guard let c = character(id) else { return [] }
        let index = facing.rawValue * 4 + min(3, max(0, phase))
        let f = c.frames[index], scale = height / max(1, c.heights[facing.rawValue])
        return c.soles[index].map {
            CGPoint(x: Double(foot.x) + (Double($0.x) - Double(f.foot.x)) * scale * (mirror ? -1 : 1), y: Double(foot.y) + (Double($0.y) - Double(f.foot.y)) * scale)
        }
    }
    /// Android `drawMinikFrontHands` / `drawMiaFrontHands` / `drawFlareFrontHands` / `drawKyraFrontHands` (4969038, d376d64, b0cdeb3,
    /// fcfd6b2): the traced hands, forearms and paddle of the FRONT pose as one path in view coordinates (y down), with the frame's
    /// registration, scale and mirror. Nil for a character without traced hands. The caller clips the same pose to it.
    func frontHands(_ id: String, mirror: Bool, foot: CGPoint, height: Double, phase: Int) -> CGPath? {
        guard let masks = MPXPoseAtlas.frontHandMasks[id], masks.count == 4, let pair = frame(id, .front, phase) else { return nil }
        let (c, f) = pair
        let scale = height / max(1, c.heights[Facing.front.rawValue]), m: Double = mirror ? -1 : 1
        let registration = CGAffineTransform(a: CGFloat(scale * m), b: 0, c: 0, d: CGFloat(scale),
                                      tx: CGFloat(Double(foot.x) - Double(f.foot.x) * scale * m), ty: CGFloat(Double(foot.y) - Double(f.foot.y) * scale))
        let path = CGMutablePath()
        for polygon in masks[min(3, max(0, phase))] where polygon.count >= 6 {
            path.move(to: CGPoint(x: polygon[0], y: polygon[1]), transform: registration)
            for i in stride(from: 2, to: polygon.count - 1, by: 2) { path.addLine(to: CGPoint(x: polygon[i], y: polygon[i + 1]), transform: registration) }
            path.closeSubpath()
        }
        return path
    }
    /// Android PongPlayerAtlas `minikFrontHands`, `miaFrontHands`, `flareFrontHands`, `kyraFrontHands`: per phase, the polygons
    /// (x, y pairs in frame pixels) of the four complete FRONT drawings.
    private static let frontHandMasks: [String: [[[Double]]]] = ["minik": minikFrontHands, "mia": miaFrontHands, "flare": flareFrontHands, "kyra": kyraFrontHands]
    private static let minikFrontHands: [[[Double]]] = [
        [[126, 211, 151, 209, 169, 221, 179, 240, 178, 256, 164, 267, 152, 275, 141, 273, 137, 267, 127, 261, 119, 245, 120, 227],
         [165, 215, 174, 203, 190, 199, 207, 203, 217, 215, 222, 232, 217, 249, 205, 260, 190, 264, 175, 259, 164, 247, 161, 232],
         [263, 208, 284, 209, 300, 220, 309, 236, 303, 250, 284, 258, 265, 255, 251, 244, 249, 226]],
        [[40, 123, 67, 119, 92, 130, 104, 151, 103, 175, 90, 190, 115, 176, 139, 181, 181, 194, 183, 220, 129, 225, 104, 214, 96, 221, 84, 220, 76, 209, 71, 192, 51, 188, 35, 175, 31, 152],
         [217, 211, 243, 213, 259, 224, 264, 240, 254, 253, 233, 256, 215, 246, 208, 229]],
        [[135, 209, 156, 208, 176, 218, 187, 230, 185, 247, 173, 260, 154, 263, 137, 254, 127, 242, 127, 224],
         [181, 224, 197, 219, 199, 205, 214, 193, 235, 191, 255, 198, 266, 215, 266, 234, 255, 250, 236, 260, 214, 257, 201, 245, 185, 245],
         [270, 204, 293, 209, 308, 221, 310, 237, 296, 245, 277, 241, 265, 230]],
        [[151, 196, 174, 199, 239, 207, 258, 215, 273, 227, 276, 240, 263, 252, 249, 253, 237, 246, 173, 240, 151, 231],
         [267, 211, 274, 191, 288, 179, 308, 175, 326, 183, 335, 198, 334, 219, 321, 235, 301, 243, 283, 238, 273, 228, 262, 234, 256, 226]]
    ]
    private static let miaFrontHands: [[[Double]]] = [
        [[126, 97, 109, 118, 96, 148, 99, 172, 112, 186, 123, 190, 133, 189, 140, 184, 151, 185, 158, 180, 166, 170, 162, 152, 146, 150, 133, 156, 131, 138, 139, 116],
         [215, 99, 230, 100, 252, 130, 279, 158, 282, 180, 266, 188, 245, 178, 227, 158, 213, 137]],
        [[159, 102, 140, 123, 128, 154, 105, 177, 96, 182, 80, 174, 58, 177, 50, 190, 54, 208, 75, 216, 96, 207, 109, 204, 142, 184, 157, 164, 173, 135],
         [236, 100, 265, 116, 285, 140, 291, 164, 278, 181, 257, 174, 247, 155, 229, 140]],
        [[130, 94, 115, 115, 120, 145, 135, 169, 157, 177, 182, 171, 196, 159, 198, 141, 185, 128, 167, 126, 152, 134, 147, 112],
         [213, 99, 233, 112, 243, 143, 260, 136, 276, 137, 281, 154, 272, 175, 249, 183, 230, 169, 215, 143]],
        [[123, 94, 107, 112, 109, 134, 140, 153, 205, 160, 243, 151, 260, 145, 275, 146, 296, 141, 307, 127, 307, 108, 295, 96, 279, 92, 265, 101, 260, 114, 242, 113, 213, 121, 165, 117, 149, 99]]
    ]
    private static let flareFrontHands: [[[Double]]] = [
        [[119, 108, 103, 129, 89, 158, 88, 183, 104, 201, 123, 208, 140, 204, 160, 203, 177, 190, 178, 170, 166, 157, 148, 157, 134, 170, 128, 169, 132, 139, 141, 118],
         [238, 108, 256, 124, 273, 151, 291, 173, 299, 195, 291, 217, 278, 215, 264, 201, 257, 179, 240, 163]],
        [[111, 115, 101, 143, 82, 147, 79, 127, 60, 119, 41, 126, 37, 145, 44, 162, 62, 168, 72, 180, 91, 176, 116, 170, 133, 150, 138, 126],
         [249, 110, 271, 120, 288, 140, 301, 168, 293, 191, 274, 207, 250, 208, 236, 196, 246, 180, 265, 172, 244, 149]],
        [[112, 108, 101, 128, 111, 155, 131, 173, 151, 179, 174, 176, 195, 169, 203, 152, 198, 137, 181, 130, 164, 134, 150, 148, 139, 143, 133, 114],
         [231, 109, 251, 120, 269, 143, 283, 175, 302, 188, 303, 207, 291, 216, 278, 202, 262, 197, 247, 169, 231, 149]],
        [[133, 111, 123, 130, 134, 151, 156, 165, 184, 170, 210, 170, 243, 168, 264, 172, 278, 167, 298, 164, 310, 151, 310, 136, 300, 123, 283, 122, 268, 133, 261, 149, 235, 148, 204, 143, 174, 132, 153, 116],
         [244, 177, 264, 176, 284, 185, 295, 202, 291, 219, 278, 224, 262, 209, 243, 199]]
    ]
    private static let kyraFrontHands: [[[Double]]] = [
        [[128, 109, 110, 128, 101, 155, 95, 180, 109, 198, 135, 201, 150, 191, 174, 194, 185, 179, 187, 159, 175, 145, 154, 145, 145, 157, 140, 146, 153, 121],
         [238, 108, 257, 120, 266, 145, 280, 172, 284, 187, 276, 204, 260, 210, 244, 199, 242, 181, 250, 169, 233, 146]],
        [[139, 110, 136, 138, 121, 156, 104, 161, 95, 154, 89, 146, 69, 146, 52, 154, 48, 175, 60, 190, 78, 194, 92, 202, 108, 192, 134, 184, 157, 170, 164, 128],
         [227, 109, 246, 120, 267, 143, 285, 168, 287, 185, 275, 202, 255, 202, 243, 192, 241, 177, 250, 165, 231, 151]],
        [[132, 104, 119, 116, 118, 139, 127, 161, 148, 174, 169, 180, 190, 176, 201, 162, 204, 143, 193, 131, 172, 126, 159, 135, 151, 120],
         [219, 110, 240, 123, 256, 150, 279, 166, 301, 178, 312, 196, 311, 212, 295, 220, 280, 207, 270, 196, 249, 186, 229, 170, 216, 143]],
        [[140, 109, 125, 120, 124, 139, 138, 154, 161, 165, 191, 175, 217, 174, 237, 168, 248, 176, 270, 177, 281, 163, 281, 144, 269, 128, 249, 124, 235, 132, 228, 146, 211, 147, 179, 137, 157, 117],
         [240, 178, 264, 178, 287, 185, 301, 202, 299, 215, 284, 218, 269, 208, 245, 201]]
    ]
    /// Places `node` (anchor at the foot) for the pose; `sk` turns view coordinates into the scene's.
    @discardableResult func place(_ node: SKSpriteNode, _ id: String, _ facing: Facing, mirror: Bool, foot: CGPoint, height: Double, phase: Int,
                                  sk: (CGPoint) -> CGPoint) -> Geometry? {
        guard let pair = frame(id, facing, phase) else { node.isHidden = true; return nil }
        let (c, f) = pair
        let key = id + "/" + String(facing.rawValue * 4 + min(3, max(0, phase)))
        let texture: SKTexture
        if let known = textures[key] { texture = known }
        else {
            let w = Double(c.size.width), h = Double(c.size.height)
            texture = SKTexture(rect: CGRect(x: Double(f.source.minX) / w, y: 1 - Double(f.source.maxY) / h,
                                             width: Double(f.source.width) / w, height: Double(f.source.height) / h), in: c.sheet)
            textures[key] = texture
        }
        let scale = height / max(1, c.heights[facing.rawValue])
        node.isHidden = false
        node.texture = texture
        // A sprite's size includes its scale: reset last frame's mirror before sizing, or the next mirror cancels out.
        node.xScale = 1
        node.size = CGSize(width: max(1, Double(f.source.width) * scale), height: max(1, Double(f.source.height) * scale))
        node.anchorPoint = CGPoint(x: Double(f.foot.x) / max(1, Double(f.source.width)), y: 1 - Double(f.foot.y) / max(1, Double(f.source.height)))
        node.xScale = mirror ? -1 : 1
        node.position = sk(foot)
        return geometry(id, facing, mirror: mirror, foot: foot, height: height, phase: phase)
    }
    /// Android BotPortrait (5c1aa4d): the first FRONT pose, cropped to its visible bounds.
    func portrait(_ id: String) -> UIImage? {
        guard let data = manifest[id] as? [String: Any], let list = data["frames"] as? [[String: Any]], let first = list.first,
              let image = UIImage(named: MPXPoseAtlas.asset(id)), let cg = image.cgImage else { return nil }
        let r = (first["rect"] as? [Any] ?? []).map { ($0 as? NSNumber)?.doubleValue ?? 0 }
        let b = (first["bounds"] as? [Any] ?? []).map { ($0 as? NSNumber)?.doubleValue ?? 0 }
        guard r.count >= 2, b.count >= 4 else { return nil }
        let crop = CGRect(x: r[0] + b[0], y: r[1] + b[1], width: b[2] - b[0], height: b[3] - b[1])
        guard let part = cg.cropping(to: crop) else { return nil }
        return UIImage(cgImage: part)
    }
}

/// Android ReceptionCamera (5375378): an eased zoom toward this player's (or another human's) return, a reversible screen
/// transform that stays fixed while a finger is down. "zoom" asks for it on this player's own returns, "follow" on another
/// human's. The pivot is fixed at (`pivotX`, 62 % of the height): assistance changes the magnification, never pans the court
/// sideways. Android e7fb968: the classic court passes the table's centre as `pivotX` (the widened table may be off the view's
/// centre); by default the view's centre. Used by the classic court (`MPScene`); the cross court has its own `CrossCamera`.
struct CrossReceptionCamera {
    private(set) var amount = 0.0
    private var x = 0.0, y = 0.0
    var zoom: Double { 1 + 0.42 * amount }
    mutating func update(_ dt: Double, assist: CrossReception, local: Int, width: Double, height: Double, holding: Bool,
                         zoomOwn: Bool, follow: Bool, pivotX: Double? = nil) {
        if holding { return }
        let own = assist.receiver == local
        let allowed = (own ? zoomOwn : follow) && assist.receiver >= 0 && !UIAccessibility.isReduceMotionEnabled
        let target = allowed ? assist.strength : 0
        let k = 1 - exp(-min(0.075, max(0, dt)) * 4)
        amount += (target - amount) * k
        if amount < 0.0001 { amount = 0 }
        x = pivotX ?? width * 0.5; y = height * 0.62
    }
    /// Base (camera-free) view point → painted view point.
    func painted(_ p: CGPoint) -> CGPoint { CGPoint(x: x + (Double(p.x) - x) * zoom, y: y + (Double(p.y) - y) * zoom) }
    /// Painted view point → base view point (touches).
    func base(_ p: CGPoint) -> CGPoint { CGPoint(x: x + (Double(p.x) - x) / zoom, y: y + (Double(p.y) - y) / zoom) }
    /// The fixed pivot (view coordinates).
    var focus: CGPoint { CGPoint(x: x, y: y) }
}

/// Android 3b52d51 `SunsetTerrace.drawForeground`: the foreground foliage traced in the original terrace painting, drawn again
/// over the court with the painting's exact transform (a depth pass, not a pasted image). The polygons are fractions of the
/// painting's width and height (y down); the portrait painting's when the terrace is not wider than tall, else the landscape one's.
enum MPXTerraceFoliage {
    /// The foliage of the painting drawn into `rect` (view coordinates, y down), as one path filled by the non-zero rule.
    static func path(portrait: Bool, in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        for polygon in (portrait ? MPXTerraceFoliage.portrait : MPXTerraceFoliage.landscape) where polygon.count >= 6 {
            func point(_ i: Int) -> CGPoint { CGPoint(x: Double(rect.minX) + polygon[i] * Double(rect.width), y: Double(rect.minY) + polygon[i + 1] * Double(rect.height)) }
            path.move(to: point(0))
            for i in stride(from: 2, to: polygon.count - 1, by: 2) { path.addLine(to: point(i)) }
            path.closeSubpath()
        }
        // Android Path's default WINDING fill, made explicit for the SpriteKit mask.
        return path.normalized(using: .winding)
    }
    private static let portrait: [[Double]] = [
        [0, 0.735, 0.054, 0.731, 0.028, 0.755, 0.011, 0.772, 0.081, 0.763, 0.124, 0.768, 0.062, 0.785, 0.018, 0.801, 0.08, 0.787, 0.14, 0.802, 0.065, 0.809, 0.13, 0.822, 0.153, 0.803, 0.166, 0.824, 0.189, 0.811, 0.181, 0.836, 0.218, 0.831, 0.245, 0.848, 0.204, 0.843, 0.217, 0.867, 0.177, 0.85, 0.165, 0.879, 0.246, 0.886, 0.285, 0.912, 0.232, 0.902, 0.193, 0.904, 0.249, 0.931, 0.214, 0.928, 0.279, 0.949, 0.312, 0.951, 0.262, 0.966, 0.314, 0.985, 0.311, 1, 0, 1],
        [1, 0.739, 0.962, 0.735, 0.98, 0.753, 0.949, 0.759, 0.916, 0.77, 0.978, 0.768, 0.95, 0.792, 0.92, 0.805, 0.89, 0.807, 0.92, 0.822, 0.858, 0.823, 0.814, 0.813, 0.851, 0.839, 0.9, 0.859, 0.818, 0.86, 0.857, 0.875, 0.76, 0.879, 0.813, 0.894, 0.849, 0.903, 0.757, 0.905, 0.698, 0.922, 0.754, 0.923, 0.808, 0.932, 0.764, 0.956, 0.697, 0.977, 0.738, 0.976, 0.735, 1, 1, 1]
    ]
    private static let landscape: [[Double]] = [
        [0, 0.67, 0.025, 0.66, 0.006, 0.706, 0.061, 0.737, 0.086, 0.733, 0.062, 0.762, 0.11, 0.747, 0.09, 0.791, 0.14, 0.774, 0.17, 0.738, 0.164, 0.787, 0.19, 0.77, 0.21, 0.789, 0.24, 0.76, 0.232, 0.806, 0.267, 0.831, 0.25, 0.867, 0.273, 0.91, 0.26, 0.954, 0.287, 1, 0, 1],
        [1, 0.773, 0.97, 0.743, 0.987, 0.802, 0.948, 0.828, 0.925, 0.807, 0.936, 0.866, 0.889, 0.874, 0.865, 0.86, 0.879, 0.895, 0.833, 0.883, 0.803, 0.929, 0.834, 0.937, 0.81, 0.976, 0.797, 1, 1, 1]
    ]
}

/// One rendered world for every seat (Android cross/CrossCourt.kt, MinikCrossPong 5c1aa4d, dd94c09; v36 e7fb968, 2039041,
/// 0a88c47, 91541e1): the shared table rotated so the viewer's seat is at the bottom, with thickness, supports, real nets (mesh,
/// tape, cord and posts) and a sunset sheen; whole authored player poses that walk and swing outside the table (the local player
/// seen from behind, holding the real paddle; far players drawn back behind the table rim with only their hands and paddle over
/// it); the whole-table view and the follow camera (CrossCamera, CrossFraming) with the ball assistance zoom; the terrace's
/// foreground foliage drawn before the players (2039041); team colours and a team scoreboard; and the daily practice targets and
/// paint. Portrait puts the scores in a row above the table; landscape in a column on the far side from the reading start, with a
/// low camera and the other players framed at home. Drawing, input and collision all use CrossGeometry. Android draws in view
/// coordinates (y down); here "view" points are those coordinates and `sk` turns them into SpriteKit's (y up).
///
/// v36 round (Android 5d4719b, df0d02f, 7a00c49): in landscape the court fills the screen under the strip (MPXStrip): the table
/// and the players with their name tags are fitted below it (`cornerFit`), the camera never frames the sender or the user under
/// it, and the scores are one row of cells in the strip (`strip(keepOut:scores:)`); another phone's hit eases onto and leaves
/// from the drawn racket (RemoteHitEase); a body crosses the tabletop through nested crops of one table piece
/// (TableOcclusion), never a per-frame path intersection.
final class CrossScene: SKScene {
    static let near = 1.45
    static let liftMax = 0.62
    static let liftScale = 0.75
    static let ballSize = 0.042
    static let stand = 0.10
    /// Android `TILT`: the projection before the first layout.
    static let tilt = 0.92
    /// Android `SCENE_SETTLE_MS`: how long a scene must have been on screen before a relayout carries its picture.
    static let sceneSettle = 0.6
    /// Android `NET_CELL` (table units along a net) and `NET_MIN_DP` (smallest on-screen thickness of a net's fabric).
    static let netCell = 0.024
    static let netMin = 11.0
    /// Android `NEAR_BODY_SHOWN`: landscape, the share of the near player's height (from the head) that must stay on screen.
    static let nearBodyShown = 0.60
    /// Android `NEAR_BODY_SHOWN_TWO` (5d4719b): the same for the two-player game under the landscape strip, from the head to the
    /// hands (v36 owner: the duel's players as big as before the strip).
    static let nearBodyShownTwo = 0.53
    /// Android `STRIP_NAME_SP`, `STRIP_SCORE_SP` and `STRIP_CELL_GAP` (5d4719b): the landscape strip's score cells, points.
    static let stripNameSize = 11.0, stripScoreSize = 19.0, stripCellGap = 4.0
    /// Android `CONTACT_LINE`, `MIN_EASE`, `LATERAL_EASE`, `LATERAL_SPEED` (df0d02f): where a network receiver meets the ball (local
    /// depth: the house and local contact rule), the shortest ease onto its racket (s), and a remote player's drawn walk toward the
    /// ball (time constant, s; top speed, table units per second).
    static let contactLine = CrossGeometry.reach - 0.12
    static let minEase = 0.08, lateralEase = 0.08, lateralSpeed = 2.5
    /// Android `FAR_LEGS`, `FAR_LEGS_MINIK`, `FAR_CLEAR`: the player facing the user (draw-only stand-back), the share of the drawn
    /// height from the soles that the table's far edge may hide (Minik's legs are shorter), and the clearance above it.
    static let farLegs = 0.36, farLegsMinik = 0.20, farClear = 0.02
    /// Android `HOME_FRAMING`: landscape frames the other players at home (their paddle at contact over the whole range stays in).
    static let homeFraming = true
    /// Android `ASSIST_IN` / `ASSIST_OUT`: seconds the ball assistance zoom takes to ease in, and out after the user's hit.
    static let assistIn = 0.4, assistOut = 0.6
    /// Android `PLAYER_LATERAL`: how far (seat-local u) another player's body moves sideways with their racket.
    static let playerLateral = 0.48
    /// Android `TWO_WIDENING_PORTRAIT` / `TWO_WIDENING_LANDSCAPE`: how much wider the two-player table may be drawn.
    static let twoWideningPortrait = 1.3, twoWideningLandscape = 1.85
    /// Android `HAND_SWITCH`: seconds another player takes to walk across between forehand and backhand.
    static let handSwitch = 0.22
    /// Android `CONTINUITY_DP`: a contact may move the drawn ball by at most this many points in one frame.
    static let continuity = 8.0
    static let seatColors: [(Double, Double, Double)] = [(183, 53, 120), (37, 112, 205), (34, 197, 94), (250, 204, 21)]
    static let ink = UIColor(red: 23 / 255, green: 62 / 255, blue: 86 / 255, alpha: 1)

    var engine: CrossEngine { didSet { if engine !== oldValue { rebuild() } } }
    /// Who advances the clock: a multi-stage match drives its current table; a practice its own engines; by default the engine.
    var step: ((Double) -> Void)?
    /// Once per frame after the clock advanced (the controller drains events here).
    var onFrame: (() -> Void)?
    var tutorialTarget: Int?
    /// The daily practice whose targets, marks and paint are drawn on the table.
    var practice: CrossPractice? { didSet { if (oldValue?.stage.skill == .serve) != (practice?.stage.skill == .serve) { layoutCourt() } } }
    var acceptsInput = true
    var names: [String] = []
    /// Kept for the room screens; remote players without a character are shown by their name tag only (5c1aa4d).
    var avatarIcons: [Int: String] = [:]
    /// Android `fullScreen` (e7fb968): off (the default, Android `cross/close_camera` false) the stable whole table; on, the follow
    /// camera: courts of equal size, magnified, following the rally from the player's side without ever hiding a player who sends
    /// the ball toward them. Switching lays the court out again (its projection changes).
    var fullScreen = false { didSet { if oldValue != fullScreen { scoreFeedback.clear(); layoutCourt() } } }
    /// Reception assistance and sound settings (Android `reception_assistance`, `cross_skill_journey/sound`).
    var preferences = MPPreferences()
    /// Team and practice screens: every engine event plays its cue while the court runs (Android CrossCourt.soundEffects).
    var playCue: ((CrossCue) -> Void)? { didSet { bindSounds(force: true) } }

    private var scale = 1.0, cx = 0.0, cy = 0.0
    /// Android `tilt`, `depth` (CrossProjection) and `horizontalFov` (the two-player widening).
    private var tilt = CrossScene.tilt
    private var depth = CrossProjection.depth
    private var horizontalFov = 1.0
    /// Android `stage`: where the table is laid out and the camera looks (base view coordinates). `board`: the scores, a row above
    /// the table in portrait, a column on the far side in landscape (empty without scores).
    private var stage = CrossBox(0, 0, 0, 0), board = CrossBox(0, 0, 0, 0)
    /// iOS (store screenshot review): the portrait scoreboard and name tags grow on an iPad (MPXTablet); 1 on a phone and in
    /// landscape.
    private var ui = 1.0
    private var landscapeLayout = false
    private var laidOutScores: Bool?
    /// Android 5d4719b `keepOuts` (ReservedArea.keepOut from MatchSceneLayout's strip): the part of the court the landscape strip
    /// covers (view coordinates); empty = no strip (portrait). The table and the players (with their name tags) are fitted below
    /// it, and the camera never frames the sender or the user under it. `stripBoard`: the strip's score box the court draws its
    /// cells in (Android `dockBoard`, from `reserve(spare)`); `boardInStrip`: the scores are drawn there now.
    private var keepOuts: [CrossBox] = []
    private var stripBoard: CrossBox?
    private var boardInStrip = false
    private var corners: Bool { !keepOuts.isEmpty }
    /// Android `partsCache`: corner-fit parts per projection, sideways stretch, framing and players.
    private var partsCache: [String: (parts: [[Double]], unit: [Double])] = [:]
    /// Android df0d02f (another phone's hit, drawing only; RemoteHitEase): each player's drawn contact racket kept between
    /// frames; REMOTE players' drawn lateral and hand while the ball comes to them; the drawn ball's recent path; the ball going to
    /// a network receiver (its seat, hit, ease window and slow-down, time left to the contact line and when it crossed it); the
    /// waits learnt so far; a waiting ball let go; a network hit's ball leaving the hitter's racket.
    private var shownRackets: [Int: CGPoint] = [:]
    private var shownLateral: [Int: Double] = [:], shownLeftHand: [Int: Bool] = [:]
    private let netTrail = BallTrail()
    private var netNow = 0.0
    private var netDrawn: CGPoint?
    private var netHitKey = ""
    private var holdSeat = -1, holdKey = "", holdWindow = RemoteHitEase.approach, holdSoft = 0.0
    private var holdLeft = Double.nan, holdLine = Double.nan, holdWaitKey = ""
    private var netWaits: [String: Double] = [:]
    private var releaseAt = Double.nan, releaseOffset = CGPoint.zero
    private var departKey = "", departOffset = CGPoint.zero, departK = 0.0, departFresh = false
    private var departRecon = MPPoint(0, 0), departFrozenAt = Double.nan, departHr = MPPoint(0, 0)
    /// Android 7a00c49 `armPieces` / `rimPieces`: the table as convex pieces (view coordinates, camera-free): the arms and the
    /// 3-player hub, and the same with the rim around them; and their SpriteKit paths.
    private var armPieces: [[Double]] = [], rimPieces: [[Double]] = []
    private var armPiecePaths: [CGPath] = [], rimPiecePaths: [CGPath] = []
    /// Android `Laid`: the layout the camera's current shot belongs to (orientation, players, view mode, scale and origin).
    private var laid: (wide: Bool, players: Int, follow: Bool, scale: Double, cx: Double, cy: Double)?
    /// Android `sceneShownAt`: when this scene (orientation, players, view mode) was first drawn; 0 = not yet. A relayout in its
    /// first moments is no change anyone saw, so it fits afresh.
    private var sceneShownAt: TimeInterval = 0
    /// Android CrossCourt `receptionCamera` (a CrossCamera since a9140c3); `camera` is SKScene's own camera node.
    private var courtCamera = CrossCamera()
    /// Android `updateCamera`: the last committed strike and how long ago it was seen.
    private var shotKey = "", shotAge = 10.0
    /// Android `assistZoom`, `assistRamp`, `assistSeat` (v36 QA): the ball assistance eases in once the ball is on its way.
    private var assistZoom = 0.0, assistRamp = 0.0, assistSeat: Int?
    /// Android 3b52d51 `ballPresentationOffset`: the committed strike whose flight starts at the drawn paddle, and that offset;
    /// `lastIncoming` (91541e1): the incoming ball's last drawn offset toward the receiver's racket.
    private var contactFlightKey = "", contactFlightOffset = CGPoint.zero, lastIncoming = CGPoint.zero
    /// Android a9140c3 `stanceSoles`: both shoes' floor supports of every standing and walking pose, per character/facing/mirror.
    private var stanceSoles: [String: [CGPoint]] = [:]
    /// Android `handBlend` / `handAt`: another player's eased switch between forehand (0) and backhand (1).
    private var handBlend: [Int: Double] = [:], handAt: [Int: TimeInterval] = [:]
    private var notes: [Int: (text: String, at: TimeInterval)] = [:]
    private var previousTime: TimeInterval = 0
    private var hasRendered = false
    private var activeTouch: UITouch?
    private var downPoint = CGPoint.zero
    private var samples: [(time: TimeInterval, point: CGPoint)] = []
    private var lastTapAt: TimeInterval = -1000, lastTapPoint = CGPoint.zero, raisedTap = false
    /// Android 971e958: the second tap of a double tap counts within the system's double-tap timeout (Android
    /// `ViewConfiguration.getDoubleTapTimeout()`, 300 ms; iOS exposes no such value).
    static let doubleTapTimeout = 0.300
    /// Android fcfd6b2 `standardGesture`: on a Starter/Standard court away from the own serve (not a raised ball, not a learning
    /// court), a finger first tells a tap from footwork. A finger that never moves 12 points is one tap: a return from the current
    /// stance at finger-up, aimed at the court it lifted on (d0bed3b). A drag walks the player sideways, or, once the incoming
    /// ball is reachable (`canAimReturn`), aims the bound return from where aiming began; once that ball has gone (`aimOver`,
    /// 2039041) the same drag walks the player again.
    private var standardGesture = false, standardDragged = false, standardAiming = false, standardStarted = false
    private var standardAnchor = MPPoint.zero, standardWidth = 1.0, aimStartX = 0.0
    /// Android 6fcb446/971e958/0b03418 `practiceDrag`: on a learning court, or a Beginner court, a drag that starts on the visible
    /// local body (Starter/Standard: anywhere on the own side) walks that player.
    private var practiceDrag = false
    /// Android `footwork` (FootworkDrag, 0a88c47): one drag reaches the whole footwork range.
    private let footwork = MPFootworkDrag()
    private var walkDistance: [Int: Double] = [:], lastLateral: [Int: Double] = [:], lastStep: [Int: TimeInterval] = [:]
    private var walkFrame: [Int: Int] = [:], walkFrameAt: [Int: TimeInterval] = [:]
    private var bodyBounds: [Int: CGRect] = [:]
    private var contactRackets: [Int: CGPoint] = [:]
    private var soundEngine: CrossEngine?
    private var soundPolicy = CrossSoundPolicy(localSeat: nil)
    private var running = false
    private let canvas = SKNode()
    private let hud = SKNode()
    private let castShadow = SKShapeNode(), supports = SKNode(), tableUnder = SKShapeNode(), tableRim = SKShapeNode(), tableFill = SKShapeNode()
    private let sheenCrop = SKCropNode(), sheenMask = SKShapeNode(), sheen = SKSpriteNode()
    private let centreLines = SKShapeNode(), tableEdge = SKShapeNode(), highlightNode = SKShapeNode(), bounceNode = SKShapeNode()
    private var territoryNodes: [SKShapeNode] = []
    private var territoryPaths: [CGPath] = []
    private var tablePath: CGPath = CGMutablePath()
    /// Android 80fc74e `tableBodyMask`: the table with its visible 5 pt rim, which hides a far (FRONT) player's body.
    private var tableBodyMask: CGPath = CGMutablePath()
    private var outsidePath: CGPath = CGMutablePath()
    private let practiceCrop = SKCropNode(), practiceMask = SKShapeNode(), practiceNode = SKNode()
    private let netsNode = SKNode()
    private var actors: [Int: CrossActorNodes] = [:]
    private let ballShadow = SKShapeNode(circleOfRadius: 1), ballNode = SKShapeNode(circleOfRadius: 1), ballShine = SKShapeNode(circleOfRadius: 1)
    private let netFlash = SKShapeNode(circleOfRadius: 1)
    private let paddleNode = SKNode()
    private let arrowNode = SKShapeNode()
    private var tags: [Int: CrossTagNodes] = [:]
    /// iOS (store screenshot review: "Mia 0" peeked out above the tour card): while a guide or help card is laid over the court
    /// (MPXGuideCard), the players' name tags are not drawn, so no label shows around the card's edge.
    var tagsHidden = false { didSet { if tagsHidden != oldValue { render() } } }
    private var boards: [Int: CrossBoardNodes] = [:]
    private static let font = "HelveticaNeue-Bold"
    private var width: Double { Double(size.width) }
    private var height: Double { Double(size.height) }
    /// Android 7254ab2: serving practice shows neither the match scoreboard nor the score beside each name.
    private var showsScores: Bool { practice?.stage.skill != .serve }
    private let scoreFeedback = CrossScoreFeedback()
    /// Android 3b52d51 `SunsetTerrace.foreground`: the terrace painting's foreground foliage, unzoomed. Since Android 0e834a7
    /// (owner's report 4.1, 13 December 2026) it stands in front of the players: the colour cut-out of the leaves and flowers
    /// (mpx_sunset_*_plants), not the painting inside the traced outline, whose straight edges would show pieces of floor over a
    /// player.
    private let foliageCrop = SKCropNode(), foliageMask = SKShapeNode(), foliage = SKSpriteNode()
    private var foliageFrame = CGRect.null, foliageWindow = CGSize.zero

    init(engine: CrossEngine) {
        self.engine = engine
        super.init(size: CGSize(width: 430, height: 760))
        scaleMode = .resizeFill
        backgroundColor = .clear
        canvas.zPosition = 0; hud.zPosition = 20
        addChild(canvas); addChild(hud)
        castShadow.fillColor = UIColor(red: 8 / 255, green: 20 / 255, blue: 32 / 255, alpha: 70 / 255); castShadow.strokeColor = .clear; castShadow.zPosition = 0.2
        supports.zPosition = 0.3
        tableUnder.fillColor = UIColor(red: 20 / 255, green: 42 / 255, blue: 59 / 255, alpha: 1); tableUnder.strokeColor = .clear; tableUnder.zPosition = 0.4
        tableRim.strokeColor = UIColor(red: 119 / 255, green: 173 / 255, blue: 192 / 255, alpha: 1); tableRim.lineWidth = 5; tableRim.lineJoin = .round
        tableRim.fillColor = .clear; tableRim.zPosition = 0.5
        tableFill.fillColor = .white; tableFill.strokeColor = .clear; tableFill.zPosition = 0.6
        tableFill.fillTexture = CrossScene.gradient([(20, 104, 126), (44, 179, 192), (16, 108, 141)], vertical: true)
        sheenMask.fillColor = .white; sheenMask.strokeColor = .clear; sheenCrop.maskNode = sheenMask; sheenCrop.zPosition = 0.7
        sheen.texture = CrossScene.sheenTexture(); sheenCrop.addChild(sheen)
        centreLines.strokeColor = UIColor(white: 1, alpha: 210 / 255); centreLines.lineWidth = 1.6; centreLines.zPosition = 1.3
        tableEdge.strokeColor = UIColor(white: 1, alpha: 210 / 255); tableEdge.lineWidth = 2.6; tableEdge.fillColor = .clear; tableEdge.lineJoin = .round; tableEdge.zPosition = 1.4
        highlightNode.strokeColor = UIColor(red: 1, green: 221 / 255, blue: 87 / 255, alpha: 235 / 255); highlightNode.lineWidth = 3.4; highlightNode.fillColor = .clear
        highlightNode.lineJoin = .round; highlightNode.zPosition = 1.5
        bounceNode.fillColor = .clear; bounceNode.strokeColor = .white; bounceNode.lineWidth = 2; bounceNode.zPosition = 1.6
        practiceMask.fillColor = .white; practiceMask.strokeColor = .clear; practiceCrop.maskNode = practiceMask; practiceCrop.zPosition = 1.7
        practiceCrop.addChild(practiceNode)
        netsNode.zPosition = 4
        ballShadow.fillColor = UIColor(red: 10 / 255, green: 34 / 255, blue: 45 / 255, alpha: 1); ballShadow.strokeColor = .clear; ballShadow.zPosition = 4.8
        netFlash.fillColor = .clear; netFlash.strokeColor = UIColor(red: 1, green: 84 / 255, blue: 84 / 255, alpha: 1); netFlash.zPosition = 5.1
        ballNode.fillColor = UIColor(red: 245 / 255, green: 248 / 255, blue: 251 / 255, alpha: 1)
        ballNode.strokeColor = UIColor(red: 171 / 255, green: 186 / 255, blue: 200 / 255, alpha: 1); ballNode.zPosition = 5
        ballShine.fillColor = .white; ballShine.strokeColor = .clear; ballShine.zPosition = 5.05
        paddleNode.zPosition = 6
        // Android e7fb968 drawBallArrow: in screen coordinates after the camera's content, before the tags.
        arrowNode.fillColor = UIColor(white: 1, alpha: 230 / 255); arrowNode.strokeColor = .clear; arrowNode.zPosition = 15
        let arrow = CGMutablePath()
        arrow.move(to: CGPoint(x: 10, y: 0)); arrow.addLine(to: CGPoint(x: -6, y: -7)); arrow.addLine(to: CGPoint(x: -6, y: 7)); arrow.closeSubpath()
        arrowNode.path = arrow
        for node in [castShadow, tableUnder, tableRim, tableFill] { canvas.addChild(node) }
        canvas.addChild(supports); canvas.addChild(sheenCrop)
        for node in [centreLines, tableEdge, highlightNode, bounceNode] { canvas.addChild(node) }
        canvas.addChild(practiceCrop)
        canvas.addChild(netsNode)
        for node in [ballShadow, ballNode, ballShine, netFlash] { canvas.addChild(node) }
        canvas.addChild(paddleNode)
        addChild(arrowNode)
        // Android 0e834a7 CrossCourt `foreground()` (owner's report 4.1, 13 December 2026): the plants cover the table's corners
        // and legs and every player they overlap: after the players (2 to 3.03) and the nets (4), before the ball in play (4.8 up)
        // and the paddle (6). A ball bouncing away after a point is depth-sorted with the players (under 2.4), so it may go behind
        // them, as on Android. SpriteKit orders the scene by global z, so this root node sits between the canvas's children.
        foliageMask.fillColor = .white; foliageMask.strokeColor = .clear; foliageMask.lineWidth = 0
        foliageCrop.maskNode = foliageMask; foliageCrop.addChild(foliage); foliageCrop.zPosition = 4.5; foliageCrop.isHidden = true
        addChild(foliageCrop)
        buildPaddle()
        rebuild()
    }
    required init?(coder: NSCoder) { return nil }
    override func didMove(to view: SKView) { view.isMultipleTouchEnabled = false; layoutCourt() }
    override func didChangeSize(_ oldSize: CGSize) { layoutCourt() }
    /// Starts or stops the frame loop (Android resumeFrames/stopFrames); pausing play itself is the controller's job.
    func setActive(_ active: Bool) {
        running = active; isPaused = !active; previousTime = 0
        if !active { cancelTouch() }
        bindSounds(force: false)
    }
    /// Android `toggleCamera`: the follow camera or the whole table; the owner remembers it (`cross/close_camera`) and announces
    /// it (MPCameraChoice.announce).
    func toggleCamera() { fullScreen.toggle() }

    private var g: CrossGeometry { engine.geometry }
    private var viewSeat: Int { engine.localSeat ?? 0 }

    // ---- projection -------------------------------------------------------------------------------
    private func k(_ y: Double) -> Double { depth / (depth + (CrossScene.near - y)) }
    /// Concave display height: low balls separate clearly from the net band, high lobs stay on screen. Android 5375378: a
    /// height below the table plane continues the curve's slope at 0 linearly.
    private func lift(_ h: Double) -> Double {
        h < 0 ? h * CrossScene.liftMax / CrossScene.liftScale : CrossScene.liftMax * (1 - exp(-h / CrossScene.liftScale))
    }
    /// Android `screen`: base view coordinates (y down), without the camera (its pan is always 0 since a9140c3).
    func screen(_ p: MPPoint, _ h: Double = 0) -> CGPoint { unpanned(p, h) }
    /// The same point, for nodes inside the canvas (which the camera moves). Android e7fb968: the sides are stretched by
    /// `horizontalFov` (the wider two-player table).
    private func unpanned(_ p: MPPoint, _ h: Double = 0) -> CGPoint {
        let v = g.toView(viewSeat, p), kk = k(v.y)
        return CGPoint(x: cx + v.x * scale * horizontalFov * kk, y: cy + (v.y * tilt - lift(h)) * scale * kk)
    }
    /// View coordinates (y down) → SpriteKit (y up).
    private func sk(_ q: CGPoint) -> CGPoint { CGPoint(x: q.x, y: size.height - q.y) }
    private func sizeAt(_ p: MPPoint) -> Double { scale * k(g.toView(viewSeat, p).y) }
    /// Inverse of `screen` for points on the table plane (height 0).
    func world(_ sx: Double, _ sy: Double) -> MPPoint {
        let yy = (sy - cy) / (scale * tilt)
        let y = yy * (depth + CrossScene.near) / (depth + yy)
        return g.fromView(viewSeat, MPPoint((sx - cx) / (scale * horizontalFov * k(y)), y))
    }
    /// Android `viewport`: the camera's view of the base layout, the stage inset 4 points. Android 7a00c49 (v36 final QA: the
    /// follow camera framed players under the strip): in landscape the part below the strip, so the camera frames what it shows
    /// where it can be seen; the whole table (zoom 1) is the same picture, already fitted below the strip.
    private func viewport() -> CrossBox {
        let top = corners && landscapeLayout ? max(stage.top, keepOuts.map { $0.bottom }.max() ?? stage.top) : stage.top
        return CrossBox(stage.left + 4, top + 4, stage.right - 4, stage.bottom - 4)
    }
    /// Android `nearShown` (5d4719b): landscape, the share of the user's drawn height (from the head) kept on screen.
    private var nearShown: Double { g.players == 2 ? CrossScene.nearBodyShownTwo : CrossScene.nearBodyShown }

    // ---- landscape strip (Android 5d4719b ReservedArea: keepOut, stripScores, reserve(spare)) -------------------------------
    /// The strip's box (`keepOut`, view coordinates; empty in portrait) and the box the court draws its score cells in (nil = the
    /// court's own column, or none). Lays the court out again when either changes.
    func strip(keepOut: [CGRect], scores: CGRect?) {
        let next = keepOut.map { CrossBox(Double($0.minX), Double($0.minY), Double($0.maxX), Double($0.maxY)) }
        let dock = scores.map { CrossBox(Double($0.minX), Double($0.minY), Double($0.maxX), Double($0.maxY)) }
        if next == keepOuts && dock == stripBoard { return }
        keepOuts = next; stripBoard = dock
        layoutCourt()
    }
    /// Android `stripScores`: the strip's score cells, one per player (or team) in one row, the name over the score, all as wide
    /// as the widest needs (with room for the serve mark beside the score, so nothing moves when the serve changes), together at
    /// most `maxWidth`. Nil without scores.
    func stripScores(height: Double, maxWidth: Double) -> CGSize? {
        guard showsScores else { return nil }
        let titles = scoreRows().map { $0.title }
        guard !titles.isEmpty else { return nil }
        let n = Double(titles.count)
        let cell = stripCellWidth(titles, maxWidth: maxWidth)
        return CGSize(width: ceil(n * cell + (n - 1) * CrossScene.stripCellGap), height: height)
    }
    private func stripCellWidth(_ titles: [String], maxWidth: Double) -> Double {
        let n = Double(max(1, titles.count))
        let score = CrossScene.textWidth("88", CrossScene.stripScoreSize)
        let serve = CrossScene.textWidth("🏓", CrossScene.stripNameSize) + 3
        let widest = titles.map { LandscapeStrip.cellWidth(CrossScene.textWidth($0, CrossScene.stripNameSize), score, serve, 7, 44, 120) }.max() ?? 44
        return min(widest, (maxWidth - (n - 1) * CrossScene.stripCellGap) / n)
    }
    /// Android `scoreRows`: the title (names; the server is marked when drawn), the colour and the seats of each score cell: one per
    /// team (the user's first), or one per player from the user round the table.
    private func scoreRows() -> [(title: String, color: UIColor, seats: [Int])] {
        if let teams = engine.teams {
            let mine = teams.seats[min(viewSeat, teams.seats.count - 1)]
            var ids = [mine]
            for id in teams.seats where !ids.contains(id) { ids.append(id) }
            let hebrew = MPText.language == "he"
            return ids.map { id in
                let seats = g.seats.filter { teams.seats[min($0, teams.seats.count - 1)] == id }
                let c = CrossScene.seatColors[id % CrossScene.seatColors.count]
                let title = CrossText.teamName(seats.map { $0 < names.count ? names[$0] : engine.seats[$0].name }, hebrew: hebrew)
                return (title: title, color: UIColor(red: CGFloat(c.0 / 255), green: CGFloat(c.1 / 255), blue: CGFloat(c.2 / 255), alpha: 1), seats: seats)
            }
        }
        return g.seats.map { g.wrap(viewSeat + $0) }.map { s in
            let c = CrossScene.seatColors[colorIndex(s) % CrossScene.seatColors.count]
            return (title: s < names.count ? names[s] : "", color: UIColor(red: CGFloat((c.0 / 2 + 15) / 255), green: CGFloat((c.1 / 2 + 15) / 255),
                                                                         blue: CGFloat((c.2 / 2 + 25) / 255), alpha: 230 / 255), seats: [s])
        }
    }

    /// Android `layoutFor` (e7fb968, 2039041, 0a88c47). The scores take a row above the table in portrait and a column on the far
    /// side from the reading start in landscape (at most 124 points or a fifth of the width); the rest is the stage. The
    /// projection is CrossProjection's for the orientation, players and view. The fit holds the table arms and every player over
    /// their whole sideways range and every swing and walking pose (`extent`), with an 8 pt margin and 99 % of the fit; landscape
    /// frames the other players at home and the user from the head to below the waist. Two players: the table gets wider (portrait
    /// up to 1.3, landscape up to 1.85 times) as far as that makes nothing smaller. A relayout of a scene that has been on screen
    /// (the status band changed the court's room) carries the camera's picture and eases from there (2039041); a new orientation,
    /// player count or view starts afresh.
    ///
    /// Android 5d4719b (the landscape strip): with the strip (`keepOuts`) the court is the whole screen, its scores are drawn in the
    /// strip's score box (`stripBoard`), and the table and every player (the others with their name tags) are fitted clear of the
    /// strip at the largest scale that allows (`cornerFit`); two players' table gets as wide as that leaves room for, refined to
    /// 0.001. Landscape keeps one projection for both camera views, so a change of view eases too (the carried picture).
    func layoutCourt() {
        let w = width, h = height
        guard w > 1, h > 1 else { return }
        // Same orientation, players and view: the camera carries its picture into the new layout and eases from there.
        let before = laid, beforeShot = courtCamera.shot, beforeView = courtCamera.viewport
        contactFlightKey = ""; contactFlightOffset = .zero
        let wide = w > h
        landscapeLayout = wide; laidOutScores = showsScores
        ui = Double(MPXTablet.scale(CGSize(width: w, height: h)))
        stage = CrossBox(0, 0, w, h)
        boardInStrip = false
        if !showsScores { board = CrossBox(0, 0, 0, 0) }
        else if wide, let dock = stripBoard { board = dock; boardInStrip = true }
        else if wide {
            // The reading side keeps the controls (the iOS top band starts there); the scores take the opposite edge, full height.
            let bw = min(124, w * 0.2), start = MPText.rtl
            board = start ? CrossBox(0, 0, bw, h) : CrossBox(w - bw, 0, w, h)
            stage = start ? CrossBox(bw, 0, w, h) : CrossBox(0, 0, w - bw, h)
        } else {
            board = CrossBox(0, 0, w, 66 * ui)
            stage = CrossBox(0, (66 + 8) * ui, w, h)
        }
        let projection = CrossProjection.of(g.players, landscape: wide, follow: fullScreen)
        tilt = projection.tilt; depth = projection.depth
        courtCamera.reset(viewport())
        let margin = 8.0
        func fit(_ b: [Double]) -> Double { min((stage.width - 2 * margin) / (b[1] - b[0]), (stage.height - 2 * margin) / (b[3] - b[2])) }
        var fov = 1.0
        var b = extent(1, homeFrame: wide && CrossScene.homeFraming)
        var placed: (scale: Double, x: Double, y: Double)?
        if wide && corners {
            let keep = keepOuts, room = stage
            placed = cornerFit(1, room, keep)
            // Two players: the long table gets wider (up to x1.85) as far as that makes nothing smaller. Framed at home, the room
            // that gains goes to the table: wider while the players stay as big as the whole-range framing made them.
            if g.players == 2, let first = placed {
                // The widest stretch in .05 steps, then refined to .001 (v36: the duel's table is as wide as its players allow).
                func widest(_ home: Bool, _ least: Double) -> (f: Double, fit: (scale: Double, x: Double, y: Double))? {
                    var f = CrossScene.twoWideningLandscape
                    while f > 1 {
                        if let c = cornerFit(f, room, keep, home: home), c.scale >= least * 0.999 {
                            var best = (f: f, fit: c)
                            var lo = f, hi = min(f + 0.05, CrossScene.twoWideningLandscape)
                            if hi > lo {
                                for _ in 0..<6 {
                                    let mid = (lo + hi) / 2
                                    if let m = cornerFit(mid, room, keep, home: home), m.scale >= least * 0.999 { best = (f: mid, fit: m); lo = mid } else { hi = mid }
                                }
                            }
                            return best
                        }
                        f -= 0.05
                    }
                    return nil
                }
                var least = first.scale
                if CrossScene.homeFraming, let away = cornerFit(1, room, keep, home: false) {
                    least = min(first.scale, widest(false, away.scale)?.fit.scale ?? away.scale)
                }
                if let found = widest(true, least) { fov = found.f; placed = found.fit; b = extent(found.f, homeFrame: CrossScene.homeFraming) }
            }
        }
        // Two players (final duel, tie-break): the long classic table gets wider (portrait x1.3, landscape x1.85) as far as the
        // screen allows without making it any shorter. Ball, rings and players keep their size.
        if g.players == 2 && placed == nil {
            let base = fit(b)
            var f = wide ? CrossScene.twoWideningLandscape : CrossScene.twoWideningPortrait
            while f > 1 {
                let c = extent(f, homeFrame: wide && CrossScene.homeFraming)
                if fit(c) >= base * 0.999 { fov = f; b = c; break }
                f -= 0.05
            }
        }
        horizontalFov = fov
        let minX = b[0], maxX = b[1], minY = b[2], maxY = b[3]
        scale = placed?.scale ?? fit(b) * 0.99
        cx = placed?.x ?? stage.centerX - (minX + maxX) * scale / 2
        cy = placed?.y ?? stage.centerY - (minY + maxY) * scale / 2
        buildPaths()
        // A change of the court's room never snaps the picture: the camera continues from what is on screen and eases to the
        // new framing (v36 QA). A new orientation, player count or view mode starts afresh.
        let now = viewport()
        let seen = sceneShownAt != 0 && CACurrentMediaTime() - sceneShownAt >= CrossScene.sceneSettle
        var carried: CrossShot?
        if let before, seen, before.wide == wide, before.players == g.players, before.follow == fullScreen || wide, before.scale > 0 {
            carried = CrossFraming.carry(beforeShot, beforeView, now, before.cx, before.cy, cx, cy, scale / before.scale)
        }
        if let carried { courtCamera.carry(carried, now) } else { courtCamera.reset(now); sceneShownAt = 0 }
        laid = (wide: wide, players: g.players, follow: fullScreen, scale: scale, cx: cx, cy: cy)
        render()
    }
    /// Android `extent` (e7fb968, 2039041, 0a88c47): the table and every player's bounds at unit scale, the sides stretched by
    /// `fov`. Every player is fitted over their whole sideways range and every swing and walking pose, both hands where they
    /// switch: the others over the drawn range (`playerLateral`), the user over their whole footwork. `homeFrame` (landscape):
    /// another player is fitted standing at home; over the rest of their range only their paddle at contact must stay on screen.
    /// Landscape: the user may stand with their legs below the screen edge (`nearBodyShown` of their height from the head, with
    /// the racket, stays in). Returns minX, maxX, minY, maxY.
    private func extent(_ fov: Double, reach: Bool = true, localRange: Bool? = nil, homeFrame: Bool = false) -> [Double] {
        extentParts(fov, reach: reach, localRange: localRange, collect: false, wide: landscapeLayout, homeFrame: homeFrame).bounds
    }
    /// Android `extent(parts =)` (5d4719b, 7a00c49): also each table arm and each player apart, for the landscape corner fit:
    /// minX, maxX, minY, maxY, kind (0 an arm, 1 the user, 2 another player with the name tag above, 3 with it below, 4 a paddle
    /// at home, 5 the far player, whose tag goes beside the head when above would meet the strip; 6 a side player's highest head
    /// over the range, 7 the same with the name tag above it) and, for a body, its lowest drawn point. Landscape: the user's
    /// backhand only where it can meet a ball (`CrossStance.backhandMeetsBall`), and a side player's whole body over the range.
    private func extentParts(_ fov: Double, reach: Bool = true, localRange: Bool? = nil, collect: Bool, wide: Bool, homeFrame: Bool) -> (bounds: [Double], parts: [[Double]]) {
        let wholeLocal = localRange ?? reach
        var parts: [[Double]] = []
        var minX = 0.0, maxX = 0.0, minY = 0.0, maxY = 0.0
        let geometry = g, me = viewSeat, t = tilt
        let big = Double.greatestFiniteMagnitude
        for s in geometry.seats {
            var arm = [big, -big, big, -big, 0]
            for p in geometry.armCorners(s) {
                let v = geometry.toView(me, p), kk = k(v.y)
                minX = min(minX, v.x * kk * fov); maxX = max(maxX, v.x * kk * fov)
                minY = min(minY, v.y * t * kk); maxY = max(maxY, v.y * t * kk)
                arm[0] = min(arm[0], v.x * kk * fov); arm[1] = max(arm[1], v.x * kk * fov)
                arm[2] = min(arm[2], v.y * t * kk); arm[3] = max(arm[3], v.y * t * kk)
            }
            if collect { parts.append(arm) }
        }
        func unit(_ p: MPPoint, _ height: Double) -> CGPoint {
            let v = geometry.toView(me, p), kk = k(v.y)
            return CGPoint(x: v.x * kk * fov, y: (v.y * t - lift(height)) * kk)
        }
        let atlas = MPXPoseAtlas.shared
        for seat in geometry.seats where seat < engine.seats.count {
            let info = engine.seats[seat]
            let botCharacter = info.bot?.characterId ?? ""
            let id = botCharacter.isEmpty ? info.characterId : botCharacter
            guard !id.isEmpty, atlas.has(id) else { continue }
            let view = geometry.toView(me, geometry.home(seat))
            let facing: MPXPoseAtlas.Facing = view.y > 0.45 ? .rear : (view.y < -0.45 ? .front : .side)
            let mirror = view.x > 0.45, actorHeight = id == "minik" ? 0.76 : 0.84
            let contactPose = 2
            let local = seat == me
            let range: [Double]
            if local && wholeLocal { range = [-CrossGeometry.strikeHalf, 0, engine.localFootworkRight] }
            else if local || !reach { range = [0] }
            else { range = [-CrossScene.playerLateral, 0, CrossScene.playerLateral] }
            let wholeRange = local ? wholeLocal : reach
            // Backhand (as renderPlayer): the same art mirrored; another player's feet move so the racket stays on the ball, the
            // user's stay. The fit covers both hands and the switch between them.
            let hands: [(mirror: Bool, blend: Double)]
            if !wholeRange || facing == .side { hands = [(mirror, 0)] }
            else if local { hands = [(mirror, 0), (!mirror, 0)] }
            else if abs(view.x) > 0.45 { hands = [(mirror, 0)] }
            else { hands = [(mirror, 0), (mirror, 0.5), (!mirror, 0.5), (!mirror, 1)] }
            guard let fore = atlas.geometry(id, facing, mirror: mirror, foot: .zero, height: actorHeight, phase: contactPose)?.racket,
                  let back = atlas.geometry(id, facing, mirror: !mirror, foot: .zero, height: actorHeight, phase: contactPose)?.racket else { continue }
            let atHome = homeFrame && !local && wholeRange
            var poses: [(art: String, pose: Int)] = [(id, 0), (id, contactPose)]
            if wholeRange { poses = []; for pose in 0...3 { poses.append((id, pose)); poses.append((id + "-walk", pose)) } }
            // [5]: the lowest drawn point (the user's legs may leave the screen at the bottom, never go under the strip).
            let kind: Double = local ? 1 : (view.y < -0.45 ? 5 : (view.x > 0.5 ? 3 : 2))
            var body = [big, -big, big, -big, kind, -big]
            var paddle = [big, -big, big, -big, 4]
            // A side player's sideways range runs up and down the screen: their head (and a name tag above it) over the whole range
            // stays clear of the strip, so a sender is never hidden at the hit (v36 owner's rule).
            let side = atHome && abs(view.x) > 0.45
            var reachTop = big
            for u in range {
                guard let home = playerFoot(id, facing, mirror: mirror, seat: seat, u: u, unitScale: 1, project: unit) else { continue }
                for hand in hands {
                    // Landscape: the user's backhand only where it can meet a ball (CrossStance.backhandLeft), so the picture keeps no
                    // empty floor for a swing that can only miss (v36: the duel's table off centre).
                    var from = home
                    if local && wide && hand.mirror != mirror && u < CrossStance.backhandLeft,
                       let reachable = playerFoot(id, facing, mirror: mirror, seat: seat, u: CrossStance.backhandLeft, unitScale: 1, project: unit) {
                        from = reachable
                    }
                    let foot = CGPoint(x: Double(from.x) + Double(fore.x - back.x) * hand.blend, y: Double(from.y) + Double(fore.y - back.y) * hand.blend)
                    if atHome {
                        if let r = atlas.geometry(id, facing, mirror: hand.mirror, foot: foot, height: actorHeight, phase: contactPose) {
                            paddle[0] = min(paddle[0], Double(r.racket.x) - r.radius); paddle[1] = max(paddle[1], Double(r.racket.x) + r.radius)
                            paddle[2] = min(paddle[2], Double(r.racket.y) - r.radius); paddle[3] = max(paddle[3], Double(r.racket.y) + r.radius)
                            minX = min(minX, paddle[0]); maxX = max(maxX, paddle[1]); minY = min(minY, paddle[2]); maxY = max(maxY, paddle[3])
                        }
                        if side {
                            for pose in 0...3 {
                                for art in [id, id + "-walk"] {
                                    guard let b = atlas.geometry(art, facing, mirror: hand.mirror, foot: foot, height: actorHeight, phase: pose)?.bounds else { continue }
                                    reachTop = min(reachTop, Double(b.minY))
                                    // v36 final QA (7" tablet, 3 players): a side player's whole body stays on screen over the range,
                                    // across and below (above: `reachTop`, clear of the strip), so a sender is always seen whole.
                                    minX = min(minX, Double(b.minX)); maxX = max(maxX, Double(b.maxX)); maxY = max(maxY, Double(b.maxY))
                                    body[0] = min(body[0], Double(b.minX)); body[1] = max(body[1], Double(b.maxX))
                                    body[3] = max(body[3], Double(b.maxY)); body[5] = max(body[5], Double(b.maxY))
                                }
                            }
                        }
                        if u != 0 { continue }
                    }
                    for item in poses {
                        guard let shape = atlas.geometry(item.art, facing, mirror: hand.mirror, foot: foot, height: actorHeight, phase: item.pose) else { continue }
                        let bounds = shape.bounds
                        let bottomLimit = wide && seat == me
                            ? max(Double(bounds.minY) + Double(bounds.height) * nearShown, Double(shape.racket.y) + shape.radius)
                            : Double(bounds.maxY)
                        minX = min(minX, Double(bounds.minX)); maxX = max(maxX, Double(bounds.maxX))
                        minY = min(minY, Double(bounds.minY)); maxY = max(maxY, bottomLimit)
                        body[0] = min(body[0], Double(bounds.minX)); body[1] = max(body[1], Double(bounds.maxX))
                        body[2] = min(body[2], Double(bounds.minY)); body[3] = max(body[3], bottomLimit); body[5] = max(body[5], Double(bounds.maxY))
                    }
                }
            }
            if collect {
                parts.append(body)
                if atHome { parts.append(paddle) }
            }
            // [4] 6: the side player's highest head over the range (no room for a tag), 7: with the name tag above it.
            if side && reachTop < big {
                minY = min(minY, reachTop)
                if collect { parts.append([paddle[0], paddle[1], reachTop, reachTop, body[4] == 2 ? 7 : 6]) }
            }
        }
        return (bounds: [minX, maxX, minY, maxY], parts: parts)
    }
    /// Android `cornerFit` (0a88c47, 5d4719b): the largest scale, and the centre, at which the table arms and every player (the
    /// others with their name tags) stay inside `stage` and clear of the strip (`keep`). The picture stays centred across; up and
    /// down it takes the free place nearest the middle. Nil = no room.
    private func cornerFit(_ fov: Double, _ stage: CrossBox, _ keep: [CrossBox], home: Bool = CrossScene.homeFraming) -> (scale: Double, x: Double, y: Double)? {
        let (parts, u) = cornerParts(fov, home: home)
        let m = 8.0, tagUp = 27.0, tagDown = 30.0, clear = 4.0
        let avoid = keep.map { CrossBox($0.left - clear, $0.top - clear, $0.right + clear, $0.bottom + clear) }
        func up(_ p: [Double]) -> Double { p[4] == 2 || p[4] == 7 ? tagUp : 0 }
        func down(_ p: [Double]) -> Double { p[4] == 3 ? tagDown : 0 }
        func place(_ sc: Double) -> (x: Double, y: Double)? {
            let x0 = stage.centerX - sc * (u[0] + u[1]) / 2
            var lo = -Double.greatestFiniteMagnitude, hi = Double.greatestFiniteMagnitude
            for p in parts {
                if x0 + sc * p[0] < stage.left + m - 1e-6 || x0 + sc * p[1] > stage.right - m + 1e-6 { return nil }
                lo = max(lo, stage.top + m - sc * p[2] + up(p)); hi = min(hi, stage.bottom - m - sc * p[3] - down(p))
            }
            if lo > hi { return nil }
            var banned: [(low: Double, high: Double)] = []
            for p in parts {
                let l = x0 + sc * p[0], r = x0 + sc * p[1]
                let low = p.count > 5 ? p[5] : p[3]
                for k in avoid where r > k.left && l < k.right { banned.append((low: k.top - sc * low - down(p), high: k.bottom - sc * p[2] + up(p))) }
            }
            let want = (stage.centerY - sc * (u[2] + u[3]) / 2).mpClamp(lo, hi)
            var candidates = [want, lo, hi]
            for b in banned { candidates.append(b.low); candidates.append(b.high) }
            let free = candidates.filter { c in c >= lo && c <= hi && !banned.contains { c > $0.low + 1e-6 && c < $0.high - 1e-6 } }
            guard let y = free.min(by: { abs($0 - want) < abs($1 - want) }) else { return nil }
            return (x: x0, y: y)
        }
        let most = min((stage.width - 2 * m) / (u[1] - u[0]), (stage.height - 2 * m) / (u[3] - u[2]))
        var sc = most, failed = most
        while place(sc) == nil {
            failed = sc; sc *= 0.97
            if sc < most * 0.2 { return nil }
        }
        if sc < most {
            for _ in 0..<10 {
                let mid = (sc + failed) / 2
                if place(mid) != nil { sc = mid } else { failed = mid }
            }
        }
        guard let at = place(sc) else { return nil }
        return (scale: sc, x: at.x, y: at.y)
    }
    /// Android `cornerParts`: the corner-fit parts for one sideways stretch, kept while the projection and the players stay the
    /// same (the layout tries several stretches).
    private func cornerParts(_ fov: Double, home: Bool = CrossScene.homeFraming) -> (parts: [[Double]], unit: [Double]) {
        let key = "\(tilt)/\(depth)/\(fov)/\(home)/\(ObjectIdentifier(engine).hashValue)/\(engine.localFootworkRight)"
        if partsCache.count > 64 { partsCache = [:] }
        if let known = partsCache[key] { return known }
        let made = extentParts(fov, collect: true, wide: true, homeFrame: home)
        let value = (parts: made.parts, unit: made.bounds)
        partsCache[key] = value
        return value
    }
    /// Android a9140c3 `playerFoot`: the authored contact pose's racket defines where the feet stand at the rest depth; the paddle
    /// depth never moves a body onto the table. A side player stands on the floor just beyond its arm's edge (reach + 0.05) with
    /// BOTH shoes outside the enlarged arm (the innermost floor support of every standing and walking pose), not one shoe at its
    /// edge while the other leg and hip stay inside the table. Android 0a88c47 (draw-only stand-back): the player facing the user is
    /// drawn far enough back that the table's far edge cuts the legs, not the waist, and the paddle at contact is above the edge; the
    /// engine's contact point is unchanged and the ball eases onto the drawn paddle (`ballOffset`). `project` is `unpanned` (or the
    /// layout's unit projection).
    private func playerFoot(_ id: String, _ facing: MPXPoseAtlas.Facing, mirror: Bool, seat: Int, u: Double, unitScale: Double,
                            project: (MPPoint, Double) -> CGPoint) -> CGPoint? {
        let atlas = MPXPoseAtlas.shared
        let actorHeight = unitScale * (id == "minik" ? 0.76 : 0.84)
        let contactPose = 2
        guard let contact = atlas.geometry(id, facing, mirror: mirror, foot: .zero, height: actorHeight, phase: contactPose) else { return nil }
        let rest = project(g.fromLocal(seat, u, CrossGeometry.homeDepth), 0.15)
        var foot = CGPoint(x: rest.x - contact.racket.x, y: rest.y - contact.racket.y)
        let view = g.toView(viewSeat, g.home(seat))
        if seat != viewSeat && abs(view.x) > 0.45 {
            let floor = project(g.fromLocal(seat, u, CrossGeometry.reach + 0.05), 0)
            let key = id + "/" + String(facing.rawValue) + "/" + String(mirror)
            let offsets: [CGPoint]
            if let known = stanceSoles[key] { offsets = known }
            else {
                var found: [CGPoint] = []
                for art in [id, id + "-walk"] {
                    for phase in 0...3 { found += atlas.floorSupports(art, facing, mirror: mirror, foot: .zero, height: 1, phase: phase) }
                }
                stanceSoles[key] = found
                offsets = found
            }
            let xs = offsets.map { Double($0.x) }
            let inward = (view.x > 0 ? xs.min() : xs.max()) ?? 0
            foot.x = CGFloat(Double(floor.x) - inward * actorHeight)
            foot.y = CGFloat(Double(floor.y) + unitScale * k(view.y) * 0.32)
        } else if seat != viewSeat && facing == .front, let body = atlas.geometry(id, facing, mirror: mirror, foot: .zero, height: actorHeight, phase: 0)?.bounds {
            let edge = Double(project(g.fromLocal(seat, u, CrossGeometry.reach), 0).y)
            let legs = Double(foot.y) + Double(body.maxY) - Double(body.height) * (id == "minik" ? CrossScene.farLegsMinik : CrossScene.farLegs)
            let paddle = Double(rest.y) + contact.radius * 1.2
            foot.y -= CGFloat(max(0, max(legs, paddle) - edge + actorHeight * CrossScene.farClear))
        }
        return foot
    }
    /// Per-seat nodes for the current table (a new stage may have fewer seats).
    private func rebuild() {
        cancelTouch()
        actors.values.forEach { $0.remove() }
        tags.values.forEach { $0.remove() }
        boards.values.forEach { $0.remove() }
        actors = [:]; tags = [:]; boards = [:]
        for s in g.seats {
            actors[s] = CrossActorNodes(parent: canvas)
            tags[s] = CrossTagNodes(parent: hud, font: CrossScene.font)
            boards[s] = CrossBoardNodes(parent: hud, font: CrossScene.font)
        }
        notes = [:]; walkDistance = [:]; lastLateral = [:]; lastStep = [:]; walkFrame = [:]; walkFrameAt = [:]
        scoreFeedback.clear()
        bindSounds(force: false)
        layoutCourt()
    }
    private func buildPaths() {
        // Paths are built camera-free inside the canvas, which the camera moves.
        var table: CGPath?
        for s in g.seats {
            let corners = g.armCorners(s).map { sk(unpanned($0)) }
            let arm = CGMutablePath()
            arm.addLines(between: corners); arm.closeSubpath()
            table = table.map { $0.union(arm) } ?? arm
        }
        if g.hub > 0 {
            let hub = CGMutablePath()
            for i in 0...72 {
                let a = Double(i) * 2 * Double.pi / 72
                let q = sk(unpanned(MPPoint(sin(a) * g.hub, cos(a) * g.hub)))
                if i == 0 { hub.move(to: q) } else { hub.addLine(to: q) }
            }
            hub.closeSubpath()
            table = table.map { $0.union(hub) } ?? hub
        }
        let shape: CGPath = table ?? CGMutablePath()
        tablePath = shape
        // Android 7a00c49: the same table as convex pieces (view coordinates), and with the 2.5 pt rim around them.
        var pieces: [[Double]] = []
        for s in g.seats { pieces.append(g.armCorners(s).flatMap { p -> [Double] in let q = unpanned(p); return [Double(q.x), Double(q.y)] }) }
        if g.hub > 0 {
            var ring: [Double] = []
            for i in 0..<72 {
                let a = Double(i) * 2 * Double.pi / 72
                let q = unpanned(MPPoint(sin(a) * g.hub, cos(a) * g.hub))
                ring.append(Double(q.x)); ring.append(Double(q.y))
            }
            pieces.append(ring)
        }
        armPieces = pieces
        rimPieces = pieces.map { TableOcclusion.outset($0, 2.5) }
        armPiecePaths = armPieces.map { piecePath($0) }
        rimPiecePaths = rimPieces.map { piecePath($0) }
        // Android 80fc74e: the visible rim (the 5 pt round-joined stroke) extends outside the playing surface. Bodies behind it are
        // hidden there too; their hands are restored separately.
        tableBodyMask = shape.union(shape.copy(strokingWithWidth: 5, lineCap: .butt, lineJoin: .round, miterLimit: 4))
        // Cast shadow and support legs are behind the extruded table, never collision surfaces.
        castShadow.path = shape; castShadow.position = CGPoint(x: 8, y: -scale * 0.27)
        tableUnder.path = shape; tableUnder.position = CGPoint(x: 0, y: -8)
        tableRim.path = shape; tableFill.path = shape; tableEdge.path = shape
        sheenMask.path = shape
        practiceMask.path = shape
        let box = shape.boundingBoxOfPath
        sheen.size = CGSize(width: max(1, 2 * scale), height: max(1, box.height + 40))
        sheen.position = CGPoint(x: cx, y: box.midY)
        supports.removeAllChildren()
        for seat in g.seats {
            for u in [-0.38, 0.38] {
                let foot = sk(unpanned(g.fromLocal(seat, u, CrossGeometry.reach - 0.12)))
                let leg = sizeAt(g.home(seat)) * 0.32
                let post = SKShapeNode(rect: CGRect(x: Double(foot.x) - 3, y: Double(foot.y) - leg, width: 8, height: leg), cornerRadius: 2)
                post.fillColor = UIColor(red: 70 / 255, green: 88 / 255, blue: 101 / 255, alpha: 1); post.strokeColor = .clear
                supports.addChild(post)
                let base = SKShapeNode(ellipseIn: CGRect(x: Double(foot.x) - 6, y: Double(foot.y) - leg - 3, width: 14, height: 5))
                base.fillColor = UIColor(red: 14 / 255, green: 23 / 255, blue: 36 / 255, alpha: 1); base.strokeColor = .clear
                supports.addChild(base)
            }
        }
        territoryNodes.forEach { $0.removeFromParent() }
        territoryNodes = []; territoryPaths = []
        for s in g.seats {
            let wedge = CGMutablePath()
            wedge.move(to: sk(unpanned(MPPoint(0, 0))))
            let from = g.angle(s) - g.sector / 2
            for i in 0...24 {
                let a = from + g.sector * Double(i) / 24
                wedge.addLine(to: sk(unpanned(MPPoint(sin(a), cos(a)) * 3.0)))
            }
            wedge.closeSubpath()
            let clipped = wedge.intersection(shape)
            territoryPaths.append(clipped)
            let node = SKShapeNode(path: clipped)
            let c = CrossScene.seatColors[colorIndex(s) % CrossScene.seatColors.count]
            node.fillColor = UIColor(red: CGFloat(c.0 / 255), green: CGFloat(c.1 / 255), blue: CGFloat(c.2 / 255), alpha: CGFloat(s == viewSeat ? 14.0 / 255 : 24.0 / 255))
            node.strokeColor = .clear; node.lineWidth = 0; node.zPosition = 1.2
            canvas.addChild(node); territoryNodes.append(node)
        }
        // Centre lines along each arm, like the classic table markings.
        let lines = CGMutablePath()
        for s in g.seats {
            lines.move(to: sk(unpanned(g.fromLocal(s, 0, max(g.netLength, 0.62)))))
            lines.addLine(to: sk(unpanned(g.fromLocal(s, 0, CrossGeometry.reach))))
        }
        centreLines.path = lines
        // Bodies are drawn outside the table (Android clipOutPath); a far (FRONT) body outside the table and its rim (80fc74e). The
        // floor shadow is clipped by the table alone.
        let everything = CGPath(rect: CGRect(x: -3 * width, y: -height, width: 7 * width, height: 3 * height), transform: nil)
        outsidePath = everything.subtracting(shape)
        let outsideBody = everything.subtracting(tableBodyMask)
        for (seat, nodes) in actors {
            let front = g.toView(viewSeat, g.home(seat)).y < -0.45
            nodes.setMasks(body: front ? outsideBody : outsidePath, shadow: outsidePath)
        }
        buildNets()
    }
    /// Android e7fb968 `drawNets`: real nets: a see-through dark fabric with a visible knotted mesh (threads at a fixed table
    /// spacing, `netCell`, so the mesh scales with the camera), a white top tape, a cord along the table, a soft shadow line and a
    /// post. Seen from high above (portrait), a net along the view direction projects to a hairline, so its fabric is kept at least
    /// `netMin` points thick on screen, opened toward the top of the screen.
    private func buildNets() {
        netsNode.removeAllChildren()
        let netHeight = engine.physics.netHeight
        func color(_ a: Double, _ r: Double, _ g: Double, _ b: Double) -> UIColor {
            UIColor(red: CGFloat(r / 255), green: CGFloat(g / 255), blue: CGFloat(b / 255), alpha: CGFloat(a / 255))
        }
        func line(_ from: CGPoint, _ to: CGPoint, _ width: Double, _ stroke: UIColor, round: Bool, z: Double) {
            let path = CGMutablePath()
            path.move(to: from); path.addLine(to: to)
            let node = SKShapeNode(path: path)
            node.strokeColor = stroke; node.lineWidth = CGFloat(width); node.lineCap = round ? .round : .butt; node.zPosition = CGFloat(z)
            netsNode.addChild(node)
        }
        for net in g.nets {
            let steps = max(12, Int(net.end.length / CrossScene.netCell))
            let base = (0...steps).map { unpanned(net.end * (Double($0) / Double(steps))) }
            let raw = (0...steps).map { unpanned(net.end * (Double($0) / Double(steps)), netHeight) }
            let dx = Double(base[steps].x - base[0].x), dy = Double(base[steps].y - base[0].y), length = max(1, hypot(dx, dy))
            var nx = -dy / length, ny = dx / length
            if ny > 0 { nx = -nx; ny = -ny }
            let rise = Double(raw[0].x - base[0].x) * nx + Double(raw[0].y - base[0].y) * ny
            let extra = max(0, CrossScene.netMin - rise)
            let top = raw.map { CGPoint(x: Double($0.x) + nx * extra, y: Double($0.y) + ny * extra) }
            let bottomLine = base.map { sk($0) }, topLine = top.map { sk($0) }
            let band = CGMutablePath()
            band.addLines(between: bottomLine + topLine.reversed()); band.closeSubpath()
            // A soft shadow line on the tabletop gives the net its standing depth.
            line(sk(CGPoint(x: base[0].x + 1.5, y: base[0].y + 2)), sk(CGPoint(x: base[steps].x + 1.5, y: base[steps].y + 2)), 3.2,
                 color(70, 6, 20, 30), round: true, z: 0)
            let fill = SKShapeNode(path: band)
            fill.fillColor = color(118, 8, 26, 40); fill.strokeColor = .clear; fill.zPosition = 0.05
            netsNode.addChild(fill)
            // Mesh: vertical threads every cell and horizontal threads in rows, drawn inside the fabric only (the stroked threads
            // intersected with the band).
            let mesh = CGMutablePath()
            for i in 1..<steps { mesh.move(to: bottomLine[i]); mesh.addLine(to: topLine[i]) }
            let rows = 4
            for row in 1..<rows {
                let f = CGFloat(row) / CGFloat(rows)
                for i in 0...steps {
                    let q = CGPoint(x: bottomLine[i].x + (topLine[i].x - bottomLine[i].x) * f, y: bottomLine[i].y + (topLine[i].y - bottomLine[i].y) * f)
                    if i == 0 { mesh.move(to: q) } else { mesh.addLine(to: q) }
                }
            }
            let threads = SKShapeNode(path: mesh.copy(strokingWithWidth: 0.8, lineCap: .butt, lineJoin: .miter, miterLimit: 10).intersection(band))
            threads.fillColor = color(215, 226, 241, 246); threads.strokeColor = .clear; threads.lineWidth = 0; threads.zPosition = 0.1
            netsNode.addChild(threads)
            // Cord along the tabletop and the white top tape.
            line(bottomLine[0], bottomLine[steps], 1.1, color(200, 20, 48, 66), round: false, z: 0.15)
            line(topLine[0], topLine[steps], 2.6, .white, round: true, z: 0.2)
            // Post at the table edge.
            line(sk(CGPoint(x: base[steps].x, y: base[steps].y + 1.5)), sk(CGPoint(x: top[steps].x, y: top[steps].y - 2)), 3.4,
                 color(255, 30, 80, 150), round: true, z: 0.3)
        }
        if g.players == 2 { return }
        let c0 = sk(unpanned(MPPoint(0, 0))), c1 = sk(unpanned(MPPoint(0, 0), netHeight))
        let centre = CGMutablePath()
        centre.move(to: c0); centre.addLine(to: CGPoint(x: c1.x, y: c1.y + 2))
        let centreNode = SKShapeNode(path: centre)
        centreNode.strokeColor = UIColor(red: 30 / 255, green: 80 / 255, blue: 150 / 255, alpha: 1); centreNode.lineWidth = 4; centreNode.zPosition = 0.4
        netsNode.addChild(centreNode)
        let cap = SKShapeNode(circleOfRadius: 3.2)
        cap.fillColor = UIColor(red: 250 / 255, green: 214 / 255, blue: 90 / 255, alpha: 1); cap.strokeColor = .clear
        cap.position = CGPoint(x: c1.x, y: c1.y + 2); cap.zPosition = 0.5
        netsNode.addChild(cap)
    }
    /// Team colour index of a seat (Android `teams?.seats?.get(s) ?: s`).
    private func colorIndex(_ seat: Int) -> Int {
        if let teams = engine.teams, seat >= 0, seat < teams.seats.count { return teams.seats[seat] }
        return seat
    }

    // ---- frame loop ---------------------------------------------------------------------------------
    override func update(_ currentTime: TimeInterval) {
        bindSounds(force: false)
        let cameraElapsed = previousTime == 0 ? 0 : min(0.1, max(0, currentTime - previousTime))
        let elapsed = previousTime == 0 || !hasRendered ? 0 : min(0.10, max(0, currentTime - previousTime))
        previousTime = currentTime
        if !engine.networked {
            engine.reception.enabled = true
            if let local = engine.localSeat { engine.reception.slow[local] = preferences.receptionSlow }
        }
        // Keep real-time pace under rendering load; physics still receives small steps.
        var remaining = elapsed
        while remaining > 1e-9 {
            let slice = min(remaining, 1.0 / 60)
            if let step { step(slice) } else { engine.advance(slice) }
            remaining -= slice
        }
        // Android 7a00c49 (`lastCameraFrame`): the camera moves only on frames that are drawn, by the time since the last drawn
        // frame. SpriteKit calls `update` once for every frame it renders, so `cameraElapsed` is already that time.
        updateCamera(cameraElapsed)
        onFrame?()
        render()
    }
    /// Android `ballBox`: the drawn ball with room around it (base view coordinates).
    private func ballBox() -> CrossBox { let b = renderedBallPoint(); return CrossBox.around(Double(b.x), Double(b.y), 22) }
    /// Android `seatBox`: a seat's drawn body, racket and name tag (base view coordinates). A user shown as a paddle only (no
    /// character): the paddle and the near half of their court. Landscape: the user's legs may stay below the screen edge, as in
    /// the whole-table fit (`nearBodyShown`).
    private func seatBox(_ seat: Int) -> CrossBox? {
        guard let r = bodyBounds[seat] else {
            guard seat == engine.localSeat else { return nil }
            let p = screen(engine.paddle ?? engine.restingPaddle)
            var b = CrossBox.around(Double(p.x), Double(p.y), 48)
            for v in [0.45, CrossGeometry.reach] {
                for u in [-0.5, 0.5] { let q = screen(g.fromLocal(seat, u, v)); b = b.union(CrossBox.around(Double(q.x), Double(q.y), 8)) }
            }
            return b
        }
        let bottom = seat == viewSeat && landscapeLayout ? Double(r.minY) + Double(r.height) * nearShown : Double(r.maxY)
        var b = CrossBox(Double(r.minX) - 6, Double(r.minY) - 36, Double(r.maxX) + 6, bottom + 4)
        if let c = contactRackets[seat] { b = b.union(CrossBox.around(Double(c.x), Double(c.y), 16)) }
        return b
    }
    /// Android `contentBox`: the table and every player, with 12 points around them.
    private func contentBox() -> CrossBox {
        var b = CrossBox(tablePath.boundingBoxOfPath)
        // The table path is built in SpriteKit coordinates (y up): turn its box back into view coordinates.
        b = CrossBox(b.left, height - b.bottom, b.right, height - b.top)
        for seat in g.seats { b = b.union(seatBox(seat)) }
        return b.grow(12)
    }
    /// Android e7fb968/2039041/0a88c47 `updateCamera`. The whole table by default; the follow view (`fullScreen`) and the ball
    /// assistance zoom frame the seats CrossFraming.seats asks for, with the ball, never cutting a player at the frame's edge
    /// between two others, while the ball and a player sending it toward the user always stay in the picture. The assistance
    /// eases in over `assistIn` seconds once the ball is on its way to its receiver and stays until that player has played it
    /// (out over `assistOut`). While a finger is down the picture holds still under it. Uses the previous frame's bodies and
    /// rackets, as Android does.
    private func updateCamera(_ dt: Double) {
        guard width > 1, height > 1, !stage.empty else { return }
        let strike = engine.lastCommittedStrike
        let key = strike.map { "\($0.rallyId)/\($0.hitIndex)/\($0.seat)" } ?? ""
        if key != shotKey { shotKey = key; shotAge = 0 } else { shotAge += dt }
        let local = engine.localSeat
        let receiver = engine.predictedReceiver
        // Ball assistance zoom: the engine's reception strength (the ball's time to the receiver) drives it.
        let reception = engine.reception
        let assisted: Int? = reception.receiver >= 0 && reception.strength > 0 ? reception.receiver : nil
        var wantsAssist = false
        if let assisted, !UIAccessibility.isReduceMotionEnabled {
            let wanted = assisted == local ? preferences.receptionZoom : preferences.receptionFollow
            wantsAssist = wanted && (assisted == local || engine.kind(assisted) == .remote)
        }
        if wantsAssist { assistSeat = assisted }
        else if let seat = assistSeat, !(seat == local && receiver == local && strike?.seat != local && engine.ballVisible && !engine.postPointBall) {
            assistSeat = nil
        }
        let ball = engine.renderBallPosition
        let onSide = assistSeat.map { g.toLocal($0, ball).v > 0.08 } ?? false
        assistRamp = (assistRamp + min(0.1, max(0, dt)) / (assistSeat != nil && onSide ? CrossScene.assistIn : -CrossScene.assistOut)).mpClamp(0, 1)
        assistZoom = assistRamp * assistRamp * (3 - 2 * assistRamp)
        let phase = engine.referee.phase
        let live = engine.ballVisible && !engine.postPointBall && (phase == .serveOwn || phase == .toReceiver || phase == .receivable)
        let input = CrossFramingInput(follow: fullScreen, local: local, live: live, receiver: receiver, hitter: strike?.seat, shotAge: shotAge,
                                      localStroke: local.map { engine.stroke($0).active } ?? false, touching: activeTouch != nil,
                                      ballOnSide: onSide, assist: assistZoom, assisted: assistSeat, alwaysLocal: landscapeLayout)
        let view = viewport()
        let holding = activeTouch != nil
        guard let plan = CrossFraming.seats(input) else {
            courtCamera.update(dt, view: view, target: nil, must: nil, margin: 0, holding: holding)
            return
        }
        // A small margin: bodies move after the camera step, so the hard rule keeps a few points of slack.
        var wanted = ballBox(), must = ballBox()
        for seat in plan.wanted {
            guard let box = seatBox(seat) else { continue }
            wanted = wanted.union(box)
            if plan.must.contains(seat) { must = must.union(box) }
        }
        let content = contentBox()
        // Between two other players, a player the frame would cut at its edge is framed whole instead. The hard rule (must) is
        // unchanged, so shots toward the user keep their sender whatever this adds.
        let others: [CrossBox] = receiver != nil && receiver != local ? g.seats.filter { !plan.wanted.contains($0) }.compactMap { seatBox($0) } : []
        let target = CrossFraming.framedWhole(wanted, others, view, content, plan.maxZoom)
        // Landscape strip (Android 0a88c47 `guard` / `cornerBoxes`, 5d4719b): the sender (must) and the user are never framed under
        // the strip.
        var guarded: [CrossBox] = []
        if corners && landscapeLayout {
            var seats: [Int] = []
            for seat in plan.must where !seats.contains(seat) { seats.append(seat) }
            if let local, !seats.contains(local) { seats.append(local) }
            guarded = seats.compactMap { seatBox($0) }
        }
        courtCamera.update(dt, view: view, target: target, must: must, margin: 10, holding: holding, quick: plan.quick,
                           guarded: guarded, keepOut: corners && landscapeLayout ? keepOuts : [])
    }

    // ---- sounds -------------------------------------------------------------------------------------
    private func bindSounds(force: Bool) {
        guard playCue != nil else {
            if soundEngine != nil { soundEngine?.onEvent = nil; soundEngine = nil }
            return
        }
        if force || soundEngine !== engine {
            soundEngine?.onEvent = nil
            soundEngine = engine
            let policy = CrossSoundPolicy(localSeat: engine.localSeat)
            soundPolicy = policy
            engine.onEvent = { [weak self] event in
                guard let self, self.running, self.preferences.journeySound, let play = self.playCue else { return }
                for cue in policy.cues(event) { play(cue) }
            }
        }
    }

    // ---- drawing --------------------------------------------------------------------------------------
    private func render() {
        guard size.width > 1, size.height > 1 else { return }
        hasRendered = true
        if sceneShownAt == 0 { sceneShownAt = CACurrentMediaTime() }
        if laidOutScores != showsScores { layoutCourt(); return }
        // The camera (Android CrossCamera.begin): a base view point p is painted at (p - focus) × zoom + the viewport's centre. In
        // SpriteKit (y up) the canvas is scaled by the zoom and moved so that sk(p) lands on sk(painted(p)).
        let shot = courtCamera.shot, view = courtCamera.viewport, z = shot.zoom
        canvas.setScale(CGFloat(z))
        canvas.position = CGPoint(x: view.centerX - shot.focusX * z, y: height - view.centerY - z * (height - shot.focusY))
        bodyBounds = [:]; contactRackets = [:]
        if engine.networked { updateNetworkBall() }
        let receiver = tutorialTarget ?? engine.predictedReceiver
        if let receiver, receiver >= 0, receiver < territoryPaths.count {
            highlightNode.isHidden = false; highlightNode.path = territoryPaths[receiver]
        } else { highlightNode.isHidden = true }
        if let bounce = engine.bouncePoint, engine.bounceAge < 0.38 {
            let q = sk(unpanned(bounce)), r = sizeAt(bounce) * (0.04 + engine.bounceAge * 0.10)
            bounceNode.isHidden = false
            bounceNode.path = CGPath(ellipseIn: CGRect(x: q.x - CGFloat(r), y: q.y - CGFloat(r), width: CGFloat(2 * r), height: CGFloat(2 * r)), transform: nil)
            bounceNode.alpha = CGFloat(1 - engine.bounceAge / 0.38) * 220 / 255
        } else { bounceNode.isHidden = true }
        renderPractice()
        let ballDepth: Double
        if engine.postPointBall {
            // Android 5375378: live contact uses the traced racket anchors; after a point the freely bouncing ball is depth-sorted
            // with the bodies (nets first, then the players back to front, the ball before the first player nearer than it), so it
            // cannot be pasted onto a tail.
            netsNode.zPosition = 1.9
            func depthOf(_ seat: Int) -> Double { g.toView(viewSeat, g.home(seat)).y }
            let ball = g.toView(viewSeat, engine.renderBallPosition).y
            var drawn: Double?
            for (order, seat) in g.seats.sorted(by: { depthOf($0) < depthOf($1) || (depthOf($0) == depthOf($1) && $0 < $1) }).enumerated() {
                let depth = 2 + Double(order) * 0.1
                if drawn == nil && ball < depthOf(seat) { drawn = depth - 0.05 }
                renderPlayer(seat, depth: depth)
            }
            ballDepth = drawn ?? (2 + Double(engine.players) * 0.1)
        } else {
            netsNode.zPosition = 4
            // Back-to-front: farther players first, so nearer bodies overlap correctly; the local player last. A spectator (the
            // friendly host watching a house final) sees the nearest seat's player there too (Android 1fc4bc2 `drawLocalAvatar`).
            let others = g.seats.filter { $0 != viewSeat }.sorted { screen(g.home($0)).y < screen(g.home($1)).y }
            for (order, seat) in others.enumerated() { renderPlayer(seat, depth: 2 + Double(order) * 0.1) }
            renderPlayer(viewSeat, depth: 3)
            ballDepth = 4.8
        }
        renderBall(depth: ballDepth)
        renderPaddle()
        renderForeground()
        renderBallArrow()
        renderTags()
        if showsScores {
            if let last = engine.referee.lastOutcome { scoreFeedback.record(last, now: CACurrentMediaTime(), teams: engine.teams != nil) }
            renderScoreboard()
        } else { boards.values.forEach { $0.hide() } }
    }
    /// Android drawPractice: paint cells, landed marks, the shape outline and its numbered circles, the golden targets.
    private var practiceSignature = ""
    private func renderPractice() {
        guard let p = practice else {
            if !practiceSignature.isEmpty { practiceNode.removeAllChildren(); practiceSignature = "" }
            return
        }
        // Rebuilt only when something drawn changes (the canvas transform moves it otherwise).
        let signature = "\(p.stage.id)|\(scale)|\(cx)|\(cy)|\(tilt)|\(depth)|\(horizontalFov)|\(p.paint.owners.hashValue)|\(p.marks.count)|\(p.painted.count)|\(p.attempts)|\(viewSeat)"
        if signature == practiceSignature { return }
        practiceSignature = signature
        practiceNode.removeAllChildren()
        func patch(_ at: MPPoint, _ radius: Double, _ color: UIColor) {
            let path = CGMutablePath()
            for i in 0...32 {
                let angle = Double(i) * 2 * Double.pi / 32
                let v = sk(unpanned(at + MPPoint(cos(angle) * radius, sin(angle) * radius)))
                if i == 0 { path.move(to: v) } else { path.addLine(to: v) }
            }
            path.closeSubpath()
            let node = SKShapeNode(path: path)
            node.fillColor = color; node.strokeColor = .clear
            practiceNode.addChild(node)
        }
        func argb(_ value: UInt32) -> UIColor {
            UIColor(red: CGFloat((value >> 16) & 0xff) / 255, green: CGFloat((value >> 8) & 0xff) / 255, blue: CGFloat(value & 0xff) / 255, alpha: CGFloat(value >> 24) / 255)
        }
        if p.stage.skill == .paint {
            let grid = p.paint, half = grid.span / Double(grid.size) / 2
            let ours = CGMutablePath(), theirs = CGMutablePath()
            for (i, owner) in grid.owners.enumerated() where owner >= 0 {
                let at = grid.point(i)
                let corners = [MPPoint(-half, -half), MPPoint(half, -half), MPPoint(half, half), MPPoint(-half, half)].map { sk(unpanned(at + $0)) }
                let target = owner == 0 ? ours : theirs
                target.addLines(between: corners); target.closeSubpath()
            }
            for (path, color) in [(ours, argb(0xb244e4ca)), (theirs, argb(0xb2ff8abb))] {
                let node = SKShapeNode(path: path)
                node.fillColor = color; node.strokeColor = .clear
                practiceNode.addChild(node)
            }
            return
        }
        p.marks.forEach { patch($0, 0.07, argb(0xb250ebd3)) }
        let targets = p.targets()
        if p.stage.skill == .shape {
            let outline = CGMutablePath()
            outline.addLines(between: targets.map { sk(unpanned($0)) }); outline.closeSubpath()
            let node = SKShapeNode(path: outline)
            node.strokeColor = argb(0xaac2f1ff); node.lineWidth = 2; node.fillColor = .clear
            practiceNode.addChild(node)
        }
        if p.stage.aimed {
            for (i, at) in targets.enumerated() {
                let done = p.painted.contains(i)
                let next = p.stage.skill != .shape || i == p.painted.count
                patch(at, p.radius, done ? argb(0xff46dfc2) : (next ? argb(0xffffd663) : argb(0x88b7eaff)))
                if p.stage.skill == .shape {
                    let label = SKLabelNode(fontNamed: CrossScene.font)
                    label.text = done ? "✓" : String(i + 1)
                    label.fontSize = 13; label.fontColor = UIColor(red: 20 / 255, green: 52 / 255, blue: 65 / 255, alpha: 1)
                    label.horizontalAlignmentMode = .center; label.verticalAlignmentMode = .baseline
                    let q = unpanned(at)
                    label.position = sk(CGPoint(x: q.x, y: q.y + 4))
                    practiceNode.addChild(label)
                }
            }
        }
    }
    /// Android drawPlayer (5c1aa4d, dd94c09): a whole authored pose standing outside the table, walking with its racket's sideways
    /// moves, winding up, meeting the ball and following through. The contact pose's racket defines where the feet stand
    /// (`playerFoot`); the paddle depth never moves a body onto the table. A far (FRONT) player stands behind the table and its rim:
    /// the tabletop hides the whole body and only the traced hands and paddle of Minik, Mia, Flare and Kyra cross it (4969038,
    /// d376d64, 80fc74e, b0cdeb3, fcfd6b2). A side player's connected upper body is in front of the raised tabletop down to its
    /// waist (0285385); the lower body and shoes stay behind it.
    private func renderPlayer(_ seat: Int, depth: Double) {
        guard let nodes = actors[seat], seat < engine.seats.count else { return }
        nodes.setDepth(depth)
        nodes.hideAll()
        let info = engine.seats[seat]
        let botCharacter = info.bot?.characterId ?? ""
        let id = botCharacter.isEmpty ? info.characterId : botCharacter
        let atlas = MPXPoseAtlas.shared
        guard !id.isEmpty, atlas.has(id) else { return }
        let local = g.toLocal(seat, engine.racket(seat))
        // Android 2039041 (v36 report item 6.1): the local player's drawn racket follows the engine's whole footwork range on
        // every court, so the body reaches right of centre as far as left of it; the others keep their drawn range.
        // Android df0d02f: a network player's drawn walk is smoothed (`shownLateral`, drawing only).
        let u = seat == viewSeat ? local.u.mpClamp(-CrossGeometry.strikeHalf, engine.localFootworkRight) : (shownLateral[seat] ?? local.u).mpClamp(-CrossScene.playerLateral, CrossScene.playerLateral)
        let view = g.toView(viewSeat, g.home(seat))
        let facing: MPXPoseAtlas.Facing = view.y > 0.45 ? .rear : (view.y < -0.45 ? .front : .side)
        // Android 0b03418 (item 7): the backhand is the same art mirrored, which puts the racket on the body's other side.
        // Side-facing art has no backhand (mirroring would turn the player away from the table).
        // Android 5d4719b: landscape, a swing left of where a backhand can meet the ball is drawn with the forehand (the camera keeps
        // the user's racket in view over the reachable backhands only; see `extentParts`).
        let blend = backhandBlend(seat, facing)
        let backhand = seat == viewSeat && landscapeLayout && !CrossStance.backhandMeetsBall(u) ? 0 : blend
        let forehandMirror = view.x > 0.45
        let mirror = forehandMirror != (backhand >= 0.5)
        let actorHeight = scale * (id == "minik" ? 0.76 : 0.84)
        let stroke = engine.stroke(seat)
        let now = CACurrentMediaTime()
        let previous = lastLateral[seat] ?? u
        lastLateral[seat] = u
        if abs(u - previous) > 0.0015 { walkDistance[seat] = (walkDistance[seat] ?? 0) + abs(u - previous); lastStep[seat] = now }
        // Android df0d02f `waitingPose`: a network receiver is drawn swinging back, then in its contact pose, until its hit arrives.
        let waiting = stroke.active ? 0 : waitingPose(seat)
        let walking = waiting == 0 && !stroke.active && now - (lastStep[seat] ?? 0) < 0.240
        let desired = Int((walkDistance[seat] ?? 0) / 0.11) % 4
        if now - (walkFrameAt[seat] ?? 0) >= 0.110 && walkFrame[seat] != desired { walkFrame[seat] = desired; walkFrameAt[seat] = now }
        let artId = walking && atlas.has(id + "-walk") ? id + "-walk" : id
        // Android a9140c3: every character meets the ball in its contact pose 2.
        let contactPose = 2
        let phase: Int
        if walking { phase = walkFrame[seat] ?? 0 }
        else if waiting == 1 { phase = id == "minik" && facing == .rear ? 0 : 1 }
        else if waiting == 2 { phase = contactPose }
        else if !stroke.active { phase = 0 }
        // Android 47ad0c9: around the actual impact time, not the earliest allowed contact time.
        else if stroke.age < stroke.impactAt - 0.04 { phase = id == "minik" && facing == .rear ? 0 : 1 }
        else if stroke.age <= stroke.impactAt + 0.075 { phase = contactPose }
        else if stroke.age < stroke.followEnd { phase = 3 }
        else { phase = 0 }
        // The authored contact pose defines the racket offset from the feet; the stance stays outside the table.
        guard var foot = playerFoot(id, facing, mirror: forehandMirror, seat: seat, u: u, unitScale: scale, project: { self.unpanned($0, $1) }) else { return }
        // House and remote players walk to the backhand side of the ball (their racket point is the ball); the local player's body
        // is the player's own footwork, so only its racket side changes.
        if backhand > 0 && seat != viewSeat && abs(view.x) <= 0.45,
           let fore = atlas.geometry(id, facing, mirror: forehandMirror, foot: .zero, height: actorHeight, phase: contactPose)?.racket,
           let back = atlas.geometry(id, facing, mirror: !forehandMirror, foot: .zero, height: actorHeight, phase: contactPose)?.racket {
            foot.x += (fore.x - back.x) * CGFloat(backhand); foot.y += (fore.y - back.y) * CGFloat(backhand)
        }
        if let racket = atlas.geometry(id, facing, mirror: mirror, foot: foot, height: actorHeight, phase: contactPose)?.racket {
            contactRackets[seat] = racket; shownRackets[seat] = racket
        }
        let shadow = CGRect(x: Double(foot.x) - actorHeight * 0.21, y: Double(foot.y) - actorHeight * 0.025, width: actorHeight * 0.42, height: actorHeight * 0.06)
        nodes.showShadow(CGPath(ellipseIn: CGRect(x: shadow.minX, y: height - shadow.maxY, width: shadow.width, height: shadow.height), transform: nil))
        let skPoint: (CGPoint) -> CGPoint = { [unowned self] p in self.sk(p) }
        let placed = atlas.place(facing == .rear ? nodes.free : nodes.body, artId, facing, mirror: mirror, foot: foot, height: actorHeight, phase: phase, sk: skPoint)
        if let placed { bodyBounds[seat] = placed.bounds }
        // The body was clipped out of this mask (CrossActorNodes.setMasks); what crosses it is drawn inside it. Android 7a00c49 (v36
        // final QA, landscape frame pacing): the table hides a body through its convex pieces (TableOcclusion), never through a mask
        // made on the CPU per player per frame. Here what crosses the table is drawn through two nested crops (both on the GPU):
        // the one table piece the body reaches (the whole table, kept per layout, when it reaches more than one), then the hands or
        // the upper body; a body no piece reaches is not cut by the table and needs no second drawing.
        let front = facing == .front
        let bodyMask = front ? tableBodyMask : tablePath
        guard facing != .rear, let rendered = placed else { return }
        let pieces = front ? rimPieces : armPieces, piecePaths = front ? rimPiecePaths : armPiecePaths
        let b = rendered.bounds
        let near = pieces.indices.filter { TableOcclusion.reaches(pieces[$0], Double(b.minX), Double(b.minY), Double(b.maxX), Double(b.maxY)) }
        guard !near.isEmpty else { return }
        let table = near.count == 1 && near[0] < piecePaths.count ? piecePaths[near[0]] : bodyMask
        if front && ["mia", "minik", "flare", "kyra"].contains(id) {
            // The tabletop occludes the whole body; restore only the traced hands and paddle. A low racket never extends a torso
            // mask into the shorts. Nothing crosses the table while walking.
            if !walking, let hands = atlas.frontHands(id, mirror: mirror, foot: foot, height: actorHeight, phase: phase) {
                let skHands = CGMutablePath()
                skHands.addPath(hands, transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: size.height))
                nodes.showUpper(table, skHands)
                atlas.place(nodes.upper, id, facing, mirror: mirror, foot: foot, height: actorHeight, phase: phase, sk: skPoint)
            }
        } else {
            // The paddle is in front of the table even when its authored pose is lower than the torso cutoff: reveal one connected
            // upper body down to the waist (Android 0285385, 3b52d51), not a round paddle patch that could sever the wrist.
            let waist = max(Double(foot.y) - actorHeight * 0.48, Double(rendered.racket.y) + rendered.radius * 1.45)
            let above = CGPath(rect: CGRect(x: Double(b.minX), y: height - waist, width: Double(b.width),
                                            height: max(0, waist - Double(b.minY))), transform: nil)
            nodes.showUpper(table, above)
            atlas.place(nodes.upper, artId, facing, mirror: mirror, foot: foot, height: actorHeight, phase: phase, sk: skPoint)
        }
    }
    /// A table piece (view coordinates) as a SpriteKit path (camera-free, inside the canvas).
    private func piecePath(_ q: [Double]) -> CGPath {
        let path = CGMutablePath()
        for i in 0..<(q.count / 2) {
            let p = sk(CGPoint(x: q[2 * i], y: q[2 * i + 1]))
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }
    /// Android 0b03418 `backhandBlend`: 0 = forehand, 1 = backhand. The local player's swing shows its hand at once (the body does
    /// not move); the others ease across over `handSwitch` seconds, so their body walks instead of jumping.
    private func backhandBlend(_ seat: Int, _ facing: MPXPoseAtlas.Facing) -> Double {
        if facing == .side { return 0 }
        let stroke = engine.stroke(seat)
        if seat == viewSeat { return stroke.active && stroke.left ? 1 : 0 }
        let target: Double = (stroke.active ? stroke.left : (shownLeftHand[seat] ?? engine.motion(seat).left)) ? 1 : 0
        let now = CACurrentMediaTime()
        let dt = min(0.1, max(0, now - (handAt[seat] ?? now)))
        handAt[seat] = now
        let from = handBlend[seat] ?? target
        let step = dt / CrossScene.handSwitch
        let next = abs(target - from) <= step ? target : from + step * (target > from ? 1 : -1)
        handBlend[seat] = next
        return next
    }
    /// Android 3b52d51/1fc4bc2/91541e1 `ballPresentationOffset` (drawing and touch only, never game time, ownership, score or
    /// network state). A committed strike's first flight starts at the drawn contact paddle and joins the simulated path linearly
    /// by its first real bounce (the offset fades with the flight time, no extra acceleration). It leaves from the racket only when
    /// the ball was already drawn there (within `continuity` points of the incoming offset); otherwise from where it was last drawn,
    /// so the ball never vanishes and reappears beside the paddle (v36 report items 6.2 and 18.5). Otherwise only an incoming
    /// anticipation (`incomingOffset`). The loose ball after a point has no offset (Android 5375378).
    private func ballOffset() -> CGPoint {
        if engine.networked, let network = networkBallOffset() { return network }
        if engine.postPointBall { return .zero }
        if let hit = engine.lastCommittedStrike {
            let key = "\(hit.rallyId)/\(hit.hitIndex)/\(hit.seat)"
            if key != contactFlightKey, let racket = contactRackets[hit.seat] {
                contactFlightKey = key
                let p = unpanned(hit.point, hit.height)
                let full = CGPoint(x: racket.x - p.x, y: racket.y - p.y)
                contactFlightOffset = hypot(Double(full.x - lastIncoming.x), Double(full.y - lastIncoming.y)) <= CrossScene.continuity ? full : lastIncoming
            }
            let firstFlight = hit.serve ? engine.referee.phase == .serveOwn : engine.referee.phase == .toReceiver
            if firstFlight && key == contactFlightKey && !engine.ballState.stopped {
                let gravity = engine.physics.gravity
                let duration = (hit.ball.lift + sqrt(hit.ball.lift * hit.ball.lift + 2 * gravity * max(0, hit.ball.height))) / gravity
                let elapsed = (hit.ball.lift - engine.ballState.lift) / gravity
                let weight = (1 - elapsed / max(0.001, duration)).mpClamp(0, 1)
                return CGPoint(x: Double(contactFlightOffset.x) * weight, y: Double(contactFlightOffset.y) * weight)
            }
        }
        // Incoming anticipation only; an old follow-through must not pull a newly returned ball back toward the previous player's
        // hand.
        lastIncoming = incomingOffset()
        return lastIncoming
    }
    /// Android `incomingOffset`: the responsible receiver's swing meets the ball at its paddle within 0.16 s of the impact, while
    /// the swing's point is within 0.20 of the ball (zero when none). Android 5d4719b (v36 QA: the drawn ball 36-162 px from the
    /// server's drawn racket at contact): the ball waiting at the serve spot eases onto the server's drawn racket over the last
    /// moments of the swing, as a return does, so the serve leaves from the racket (drawing only: the serve's point, time and
    /// flight are unchanged). The serve leaves at the swing's contact time, a queued serve of this device's own seat at the
    /// stroke's earliest contact (CrossEngine.serving); a serve waiting past it stays on the racket.
    private func incomingOffset() -> CGPoint {
        var best: (seat: Int, distance: Double)?
        let server = engine.referee.server, serverStroke = engine.stroke(server)
        let serving = engine.referee.phase == .awaitingServe && contactRackets[server] != nil && serverStroke.active && !serverStroke.contacted
            && serverStroke.point.distance(engine.ballPosition) < 0.20
        if serving {
            let s = serverStroke
            best = (server, max(0, (server == engine.localSeat ? min(s.impactAt, s.contactAt) : s.impactAt) - s.age))
        }
        for seat in g.seats where !serving && seat == engine.referee.receiver && engine.referee.phase == .receivable && contactRackets[seat] != nil {
            let s = engine.stroke(seat)
            guard s.active && !s.contacted && s.point.distance(engine.ballPosition) < 0.20 else { continue }
            let d = abs(s.age - s.impactAt)
            if best == nil || d < best!.distance { best = (seat, d) }
        }
        guard let chosen = best, chosen.distance < 0.16, let racket = contactRackets[chosen.seat] else { return .zero }
        let stroke = engine.stroke(chosen.seat)
        let weight = (1 + cos(Double.pi * chosen.distance / 0.16)) / 2
        let physics = unpanned(stroke.point, stroke.height)
        return CGPoint(x: Double(racket.x - physics.x) * weight, y: Double(racket.y - physics.y) * weight)
    }
    // ---- another phone's hit, drawing only (Android df0d02f, v36 round online remote hits; RemoteHitEase) ----------------------
    // That hit reaches this phone 0.1-0.4 s late. The ball going to that player eases onto the player's drawn racket and waits
    // there; the hit's ball then leaves that racket and rejoins its true flight by the first bounce. A REMOTE player's drawn body
    // walks to where the ball will be met. Engines, wire and scores are untouched.
    /// Android `networkSeat`: this phone learns `seat`'s hits over the network: another human's anywhere, every player's but its own
    /// on a follower.
    private func networkSeat(_ seat: Int) -> Bool {
        engine.networked && seat != engine.localSeat && (engine.kind(seat) == .remote || !engine.authoritative)
    }
    private func strikeKey(_ hit: CrossStrike) -> String { "\(hit.rallyId)/\(hit.hitIndex)/\(hit.seat)" }
    private func flightElapsed(_ hit: CrossStrike) -> Double { (hit.ball.lift - engine.ballState.lift) / engine.physics.gravity }
    private func firstFlightOf(_ hit: CrossStrike) -> Bool { hit.serve ? engine.referee.phase == .serveOwn : engine.referee.phase == .toReceiver }
    private func flightDuration(_ hit: CrossStrike) -> Double {
        let g0 = engine.physics.gravity
        return (hit.ball.lift + sqrt(hit.ball.lift * hit.ball.lift + 2 * g0 * max(0, hit.ball.height))) / g0
    }
    /// Android `approach`: the ball's local depth, depth speed (per real second) and lateral speed toward `seat`, at `p` (the
    /// drawn ball for the ease, which a follower's checkpoint never moves at once).
    private func approach(_ seat: Int, _ p: MPPoint) -> (local: CrossLocal, speed: Double, lateral: Double) {
        let v = engine.ballState.velocity
        let a = g.toLocal(seat, p), b = g.toLocal(seat, p + v * 0.01), rate = engine.reception.scale
        return (local: a, speed: (b.v - a.v) / 0.01 * rate, lateral: (b.u - a.u) / 0.01 * rate)
    }
    /// Android `updateNetworkBall`: once per drawn frame, before drawing.
    private func updateNetworkBall() {
        let now = CACurrentMediaTime()
        let dt = netNow == 0 ? 0 : min(0.1, max(0, now - netNow))
        netNow = now
        let previous = netDrawn
        if engine.ballVisible {
            let p = engine.renderBallPosition
            netTrail.add(now, p.x, p.y, engine.renderHeight)
        } else { netTrail.clear() }
        let hit = engine.lastCommittedStrike
        let key = hit.map { strikeKey($0) } ?? ""
        if key != netHitKey {
            netHitKey = key; departKey = ""
            if let hit, networkSeat(hit.seat), engine.ballVisible, !engine.postPointBall {
                if hit.seat == holdSeat && !holdWaitKey.isEmpty && !holdLeft.isNaN {
                    netWaits[holdWaitKey] = RemoteHitEase.learn(netWaits[holdWaitKey] ?? RemoteHitEase.firstWait, holdLine.isNaN ? 0 : now - holdLine)
                }
                let r = shownRackets[hit.seat]
                // From the racket when the ball waited there or was hidden (a serve); else from where it was drawn.
                let start: CGPoint?
                if let r, let previous { start = hypot(Double(previous.x - r.x), Double(previous.y - r.y)) <= CrossScene.continuity ? r : previous }
                else { start = r ?? previous }
                if let start {
                    let truth = screen(engine.ballPosition, engine.renderHeight)
                    departKey = key; departOffset = CGPoint(x: start.x - truth.x, y: start.y - truth.y); departFresh = true
                    departK = firstFlightOf(hit) && flightDuration(hit) - flightElapsed(hit) > 1e-6 ? 1 : 0
                    departRecon = engine.renderBallPosition - engine.ballPosition; departHr = departRecon; departFrozenAt = .nan
                }
            }
            holdSeat = -1; holdLeft = .nan; releaseAt = .nan
        }
        if !departKey.isEmpty, let hit {
            if engine.postPointBall || !engine.ballVisible {
                // The point ended in this flight (a net or an out ball): what is still drawn off its path fades out.
                let o = departureOffset()
                departKey = ""
                if let o, engine.ballVisible { releaseOffset = o; releaseAt = now }
            } else {
                // The engine's blend of this hit's correction is drawn out; a later correction stays (its blend is smooth), and this
                // hit's part then fades as the engine would have faded it.
                let rc = engine.renderBallPosition - engine.ballPosition
                if departFrozenAt.isNaN {
                    let l0 = departRecon.length, l1 = rc.length
                    let s = l0 > 1e-9 ? l1 / l0 : 0
                    if l1 <= l0 + 1e-6 && (rc - departRecon * s).length <= 1e-4 { departRecon = rc; departHr = rc }
                    else { departFrozenAt = now; departHr = departRecon }
                } else { departHr = departRecon * max(0, 1 - (now - departFrozenAt) * engine.reception.scale / CrossEngine.blend) }
                // The offset shrinks by frame time toward the first bounce: a follower's checkpoint that moves the flight's clock
                // changes only the rate, never the drawn ball.
                if !firstFlightOf(hit) || engine.ballState.stopped { departK = 0 }
                else if !departFresh { departK = RemoteHitEase.departStep(departK, dt * engine.reception.scale, flightDuration(hit) - flightElapsed(hit)) }
                departFresh = false
                if !firstFlightOf(hit) && departHr.length < 1e-6 { departKey = "" }
            }
        }
        // The ball going to a network receiver, after its receiving bounce.
        var receiver: Int?
        if let r = engine.referee.receiver, engine.referee.phase == .receivable, engine.ballVisible, !engine.postPointBall, networkSeat(r) { receiver = r }
        if let receiver, receiver != holdSeat || holdKey != key {
            holdSeat = receiver; holdKey = key; holdLine = .nan; releaseAt = .nan
            let launchedHere = hit.map { $0.seat == engine.localSeat || (engine.authoritative && engine.kind($0.seat) == .house) } ?? false
            holdWaitKey = "\(engine.kind(receiver))/\(launchedHere)"
            holdSoft = RemoteHitEase.soft(netWaits[holdWaitKey] ?? RemoteHitEase.firstWait)
            let a = approach(receiver, engine.renderBallPosition)
            let left = RemoteHitEase.timeToLine(a.local.v, a.speed, CrossScene.contactLine)
            // A bounce at or past the line: a short ease from here instead of a jump onto the racket.
            if let left, left >= CrossScene.minEase { holdWindow = min(RemoteHitEase.approach, left) }
            else { holdLine = now + CrossScene.minEase; holdWindow = CrossScene.minEase }
            holdLeft = .nan
        }
        if let receiver, receiver == holdSeat {
            let left: Double?
            if !holdLine.isNaN { left = holdLine - now }
            else { let a = approach(receiver, engine.renderBallPosition); left = RemoteHitEase.timeToLine(a.local.v, a.speed, CrossScene.contactLine) }
            if let left {
                if left <= 0 && holdLine.isNaN { holdLine = now + left }
                holdLeft = left
            }
            if !holdLeft.isNaN && holdLeft < -RemoteHitEase.holdLimit { releaseHold(now) }
        } else if holdSeat >= 0 { releaseHold(now) }
        if !releaseAt.isNaN && (now - releaseAt >= RemoteHitEase.release || !engine.ballVisible) { releaseAt = .nan }
        // REMOTE players walk to where the ball coming to them will be met (the ball's lateral at their contact line). Every network
        // player's drawn walk is smoothed: a follower's checkpoint may place a house player at once, which would carry a ball
        // waiting on its racket with it.
        for seat in g.seats {
            guard networkSeat(seat) else { shownLateral[seat] = nil; shownLeftHand[seat] = nil; continue }
            let m = engine.motion(seat), remote = engine.kind(seat) == .remote
            let phase = engine.referee.phase
            let coming = remote && hit?.seat != seat && engine.ballVisible && !engine.postPointBall && !engine.stroke(seat).active &&
                ((phase == .receivable && engine.referee.receiver == seat) || (phase == .toReceiver && engine.predictedReceiver == seat))
            var target = remote && m.moving ? m.destination.u : m.racket.u
            if coming {
                let a = approach(seat, engine.ballPosition)
                if let t = RemoteHitEase.timeToLine(a.local.v, a.speed, CrossScene.contactLine) {
                    target = (a.local.u + a.lateral * max(0, t)).mpClamp(-CrossScene.playerLateral, CrossScene.playerLateral)
                }
                shownLeftHand[seat] = target < 0
            } else { shownLeftHand[seat] = nil }
            let from = shownLateral[seat] ?? target
            let step = ((target - from) * (1 - exp(-dt / CrossScene.lateralEase))).mpClamp(-CrossScene.lateralSpeed * dt, CrossScene.lateralSpeed * dt)
            shownLateral[seat] = from + step
        }
        if engine.ballVisible {
            let p = screen(engine.renderBallPosition, engine.renderHeight), o = networkBallOffset() ?? .zero
            netDrawn = CGPoint(x: p.x + o.x, y: p.y + o.y)
        } else { netDrawn = nil }
    }
    private func releaseHold(_ now: Double) {
        let shown = holdOffset()
        holdSeat = -1; holdLeft = .nan; holdLine = .nan
        if let shown, engine.ballVisible { releaseOffset = shown; releaseAt = now }
    }
    /// Android `holdOffset`: the waiting ball's offset from its drawn flight: on its way onto the receiver's racket, or resting there.
    private func holdOffset() -> CGPoint? {
        guard holdSeat >= 0, !holdLeft.isNaN, let r = shownRackets[holdSeat] else { return nil }
        let shownLeft = RemoteHitEase.shownLeft(holdLeft, holdSoft)
        let w = RemoteHitEase.approachWeight(shownLeft, holdWindow)
        if w <= 0 { return nil }
        let render = screen(engine.renderBallPosition, engine.renderHeight)
        // Slowed into the racket: the flight as it was drawn a moment ago.
        var path = render
        if shownLeft > holdLeft + 1e-9, let past = netTrail.at(netNow + holdLeft - shownLeft) { path = screen(MPPoint(past[0], past[1]), past[2]) }
        return CGPoint(x: Double(path.x) + Double(r.x - path.x) * w - Double(render.x), y: Double(path.y) + Double(r.y - path.y) * w - Double(render.y))
    }
    /// Android `departureOffset`: a network hit's ball leaving the hitter's racket.
    private func departureOffset() -> CGPoint? {
        if departKey.isEmpty { return nil }
        let render = screen(engine.renderBallPosition, engine.renderHeight)
        let base = screen(engine.renderBallPosition - departHr, engine.renderHeight)
        return CGPoint(x: Double(base.x) + Double(departOffset.x) * departK - Double(render.x), y: Double(base.y) + Double(departOffset.y) * departK - Double(render.y))
    }
    /// Android `networkBallOffset`: the drawn ball's offset around a network hit, or nil when the court's own presentation applies.
    private func networkBallOffset() -> CGPoint? {
        if !departKey.isEmpty, engine.lastCommittedStrike != nil, let o = departureOffset() { return o }
        if let o = holdOffset() { return o }
        if !releaseAt.isNaN {
            let w = RemoteHitEase.releaseWeight(netNow - releaseAt)
            return CGPoint(x: Double(releaseOffset.x) * w, y: Double(releaseOffset.y) * w)
        }
        return nil
    }
    /// Android `waitingPose`: the pose a network receiver is drawn in while the ball comes to it: back swing (1), then the contact
    /// pose (2) until its hit arrives (0: none).
    private func waitingPose(_ seat: Int) -> Int {
        if seat != holdSeat || holdLeft.isNaN { return 0 }
        let left = RemoteHitEase.shownLeft(holdLeft, holdSoft)
        return left <= 0.04 ? 2 : (left < holdWindow ? 1 : 0)
    }
    /// Android `renderedBallPoint`: where the ball is drawn (base view coordinates, the contact offset included).
    func renderedBallPoint() -> CGPoint {
        let b = screen(engine.renderBallPosition, engine.renderHeight), o = ballOffset()
        return CGPoint(x: b.x + o.x, y: b.y + o.y)
    }
    /// Android drawBall at `depth` (its shadow, the net flash and the ball in Android's order). Android 5375378: no ball before a
    /// serve swing (`ballVisible`), none under the tabletop, and the loose ball's height below the table plane uses the linear
    /// branch of `lift`.
    private func renderBall(depth: Double) {
        let ground = engine.renderBallPosition
        let h = engine.renderHeight
        guard engine.ballVisible, !(h < 0 && g.onTable(ground)) else {
            for node in [ballShadow, ballNode, ballShine, netFlash] { node.isHidden = true }
            return
        }
        ballShadow.zPosition = CGFloat(depth); netFlash.zPosition = CGFloat(depth + 0.01)
        ballNode.zPosition = CGFloat(depth + 0.02); ballShine.zPosition = CGFloat(depth + 0.025)
        ballNode.isHidden = false; ballShine.isHidden = false
        let unit = sizeAt(ground)
        let radius = unit * CrossScene.ballSize * (1 + h.mpClamp(0, 0.4) * 0.35)
        let offset = ballOffset()
        let lifted = unpanned(ground, h)
        let s = sk(unpanned(ground)), b = sk(CGPoint(x: lifted.x + offset.x, y: lifted.y + offset.y))
        let raised = h.mpClamp(0, 1.5) / 1.5
        if h >= 0 && g.onTable(ground) {
            ballShadow.isHidden = false
            ballShadow.position = CGPoint(x: s.x + CGFloat(radius * 0.15), y: s.y - CGFloat(radius * 0.2))
            ballShadow.xScale = CGFloat(radius * (1 + raised * 0.6)); ballShadow.yScale = CGFloat(radius * (0.5 + raised * 0.25))
            ballShadow.alpha = CGFloat(110 - 70 * raised) / 255 * 0.8
        } else { ballShadow.isHidden = true }
        if engine.netAge < 0.5 {
            netFlash.isHidden = false
            netFlash.position = b
            netFlash.setScale(CGFloat(radius * (1.5 + engine.netAge * 4)))
            netFlash.lineWidth = CGFloat(2.5 / max(0.5, radius * (1.5 + engine.netAge * 4)))
            netFlash.alpha = CGFloat(1 - engine.netAge / 0.5) * 240 / 255
        } else { netFlash.isHidden = true }
        ballNode.position = b; ballNode.setScale(CGFloat(max(0.5, radius)))
        ballNode.lineWidth = CGFloat(0.8 / max(0.5, radius))
        ballShine.position = CGPoint(x: b.x - CGFloat(radius * 0.3), y: b.y + CGFloat(radius * 0.35)); ballShine.setScale(CGFloat(max(0.2, radius * 0.35)))
    }
    /// Android e7fb968 `drawBallArrow`: a ball outside the visible stage gets a small edge arrow pointing to it (screen
    /// coordinates, 14 points inside the stage).
    private func renderBallArrow() {
        guard engine.ballVisible, !stage.empty else { arrowNode.isHidden = true; return }
        let b = painted(renderedBallPoint())
        let bx = Double(b.x), by = Double(b.y), inset = 14.0
        guard bx < stage.left || bx > stage.right || by < stage.top || by > stage.bottom else { arrowNode.isHidden = true; return }
        let ex = bx.mpClamp(stage.left + inset, stage.right - inset), ey = by.mpClamp(stage.top + inset, stage.bottom - inset)
        let angle = atan2(by - ey, bx - ex)
        arrowNode.isHidden = false
        arrowNode.position = sk(CGPoint(x: ex, y: ey))
        arrowNode.zRotation = CGFloat(-angle)
    }
    /// Android drawRacket: handle, dark rim and red face, drawn at the engine's contact centre.
    private func buildPaddle() {
        let handle = SKShapeNode(rect: CGRect(x: -0.23, y: -1.65, width: 0.46, height: 1.1), cornerRadius: 0.16)
        handle.fillColor = UIColor(red: 232 / 255, green: 181 / 255, blue: 113 / 255, alpha: 1); handle.strokeColor = .clear
        let rim = SKShapeNode(ellipseIn: CGRect(x: -1.06, y: -1.2, width: 2.12, height: 2.4))
        rim.fillColor = UIColor(red: 51 / 255, green: 32 / 255, blue: 38 / 255, alpha: 1); rim.strokeColor = .clear
        let face = SKShapeNode(ellipseIn: CGRect(x: -1, y: -1.12, width: 2, height: 2.24))
        face.fillColor = UIColor(red: 224 / 255, green: 44 / 255, blue: 74 / 255, alpha: 1)
        face.strokeColor = UIColor(red: 1, green: 213 / 255, blue: 157 / 255, alpha: 1); face.lineWidth = 0.08
        for node in [handle, rim, face] { paddleNode.addChild(node) }
    }
    private func renderPaddle() {
        // The local player's own character holds the paddle; only a player without one sees the bare paddle.
        guard let local = engine.localSeat, engine.seats[local].characterId.trimmingCharacters(in: .whitespaces).isEmpty else { paddleNode.isHidden = true; return }
        let stroke = engine.stroke(local)
        let at = engine.paddle ?? engine.restingPaddle
        // Android d0bed3b `CrossPaddlePose`: after the impact the paddle eases from the contact back to the player's stance.
        let pose = CrossPaddlePose.at(stroke, at)
        let p = pose.point
        paddleNode.isHidden = false
        paddleNode.position = sk(unpanned(p, pose.height))
        paddleNode.setScale(CGFloat(max(1, sizeAt(p) * 0.09)))
        let degrees = UIAccessibility.isReduceMotionEnabled ? 0 : engine.paddleTilt + stroke.angle
        paddleNode.zRotation = CGFloat(-degrees * Double.pi / 180)
    }
    /// Android 3b52d51 `SunsetTerrace.foreground(this, canvas)`: after the camera's content and before the tags, the terrace's
    /// foreground foliage is drawn again over the court, unzoomed. The terrace (`MPXSunsetBackground`) aspect-fills the whole
    /// window, top aligned and horizontally centred; this scene finds its own place in the window and draws that painting's
    /// foliage at the same spot. Rebuilt only when the scene moves or resizes.
    private func renderForeground() {
        guard let view, let window = view.window, window.bounds.width > 0, window.bounds.height > 0 else { foliageCrop.isHidden = true; return }
        let frame = view.convert(view.bounds, to: nil), terrace = window.bounds.size
        if frame == foliageFrame && terrace == foliageWindow && !foliageCrop.isHidden { return }
        foliageFrame = frame; foliageWindow = terrace
        let landscape = terrace.width > terrace.height
        guard let image = UIImage(named: landscape ? "mpx_sunset_landscape" : "mpx_sunset_portrait"), image.size.width > 0, image.size.height > 0 else {
            foliageCrop.isHidden = true; return
        }
        let cover = max(terrace.width / image.size.width, terrace.height / image.size.height)
        let w = image.size.width * cover, h = image.size.height * cover
        // The painting's rectangle in this scene's view coordinates (y down).
        let destination = CGRect(x: (terrace.width - w) / 2 - frame.minX, y: -frame.minY, width: w, height: h)
        // Android 0e834a7 `SunsetTerrace.plantsCut`: the cut-out, the painting's size, drawn unmasked; without it the painting
        // inside the traced outline (MPXTerraceFoliage), as before.
        if let cut = UIImage(named: landscape ? "mpx_sunset_landscape_plants" : "mpx_sunset_portrait_plants"), cut.size == image.size {
            foliageCrop.maskNode = nil
            foliage.texture = SKTexture(image: cut)
        } else {
            let skMask = CGMutablePath()
            skMask.addPath(MPXTerraceFoliage.path(portrait: !landscape, in: destination), transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: size.height))
            foliageMask.path = skMask
            foliageCrop.maskNode = foliageMask
            foliage.texture = SKTexture(image: image)
        }
        foliage.texture?.filteringMode = .linear
        foliage.size = CGSize(width: w, height: h)
        foliage.position = sk(CGPoint(x: destination.midX, y: destination.midY))
        foliageCrop.isHidden = false
    }
    /// Android 7254ab2: light seat colours (Gaya's yellow and green) are darkened to 60 % so the white names stay readable.
    private func tagColor(_ seat: Int) -> UIColor {
        let c = CrossScene.seatColors[colorIndex(seat) % CrossScene.seatColors.count]
        let f = CrossScoreFeedback.luminance(c) > 0.20 ? 0.60 : 1.0
        return UIColor(red: CGFloat((c.0 * f).rounded(.down) / 255), green: CGFloat((c.1 * f).rounded(.down) / 255),
                       blue: CGFloat((c.2 * f).rounded(.down) / 255), alpha: 245 / 255)
    }
    private func seatColor(_ seat: Int, alpha: Double) -> UIColor {
        let c = CrossScene.seatColors[colorIndex(seat) % CrossScene.seatColors.count]
        return UIColor(red: CGFloat(c.0 / 255), green: CGFloat(c.1 / 255), blue: CGFloat(c.2 / 255), alpha: CGFloat(alpha / 255))
    }
    /// Base view point → painted view point (the camera).
    private func painted(_ base: CGPoint) -> CGPoint { courtCamera.painted(base) }
    /// The first-strong isolates and their end (U+2066 to U+2069) removed: a name may arrive already isolated (online play).
    private static func withoutIsolates(_ text: String) -> String {
        var kept = String.UnicodeScalarView()
        kept.append(contentsOf: text.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) })
        return String(kept)
    }
    /// The width of `text` in the court's bold font at `size` points (Android Paint.measureText).
    private static func textWidth(_ text: String, _ size: Double) -> Double {
        let font = UIFont(name: CrossScene.font, size: CGFloat(size)) ?? UIFont.boldSystemFont(ofSize: CGFloat(size))
        return Double((text as NSString).size(withAttributes: [.font: font]).width)
    }
    /// Name (and, individually, score) next to every player, with a server marker and floating +1/−1 notes. The badges sit above
    /// the drawn heads; a side player on the right has it below, a far head near the top of the stage has it beside. Android
    /// e7fb968/84008a8/f1ec8ee: a tag fades while the ball passes behind it, the follow camera hides the user's own tag while their
    /// character is mostly out of the picture, and the name is a first-strong isolate inside a tag laid out in the reader's
    /// direction, so a mixed nickname reads the same everywhere and a score never lands inside it.
    private func renderTags() {
        if tagsHidden { tags.values.forEach { $0.setHidden(true) }; return }
        let now = CACurrentMediaTime()
        let ref = engine.referee
        let ballOnScreen: CGPoint? = engine.ballVisible ? painted(renderedBallPoint()) : nil
        let ballRadius = engine.ballVisible ? sizeAt(engine.renderBallPosition) * CrossScene.ballSize * 1.2 * courtCamera.zoom : 0
        for s in g.seats {
            guard let tag = tags[s] else { continue }
            // Follow camera: while the user's own character is mostly out of the picture (others are playing), their name tag is
            // not left alone at the screen edge; it returns with the character.
            if s == viewSeat && fullScreen, let b = bodyBounds[s] {
                let p = courtCamera.painted(b)
                let w = max(0, min(Double(p.maxX), stage.right) - max(Double(p.minX), stage.left))
                let h = max(0, min(Double(p.maxY), stage.bottom) - max(Double(p.minY), stage.top))
                if p.width > 0 && p.height > 0 && w * h / (Double(p.width) * Double(p.height)) < 0.5 { tag.setHidden(true); continue }
            }
            tag.setHidden(false)
            let homeView = g.toView(viewSeat, g.home(s))
            let at: CGPoint
            if s == viewSeat {
                if let box = bodyBounds[s] { at = painted(CGPoint(x: box.midX, y: box.minY - 12 * ui)) } else { at = CGPoint(x: stage.centerX, y: stage.bottom - 9 * ui) }
            } else if let box = bodyBounds[s] {
                at = painted(CGPoint(x: box.midX, y: homeView.x > 0.5 ? box.maxY + 24 * ui : box.minY - 12 * ui))
            } else {
                // The sprite's stand-line projection: a separate world-height projection can put the badge over a face.
                let lateral = g.toLocal(s, engine.racket(s)).u.mpClamp(-0.75, 0.75)
                at = painted(unpanned(g.fromLocal(s, lateral, CrossGeometry.reach + CrossScene.stand)))
            }
            let serving = ref.server == s && ref.phase == .awaitingServe
            let label = (MPText.rtl ? "\u{200F}" : "\u{200E}") + (serving ? "🏓 " : "") + "\u{2068}" + CrossScene.withoutIsolates(s < names.count ? names[s] : "")
                + "\u{2069}" + (showsScores && engine.teams == nil ? "  " + String(ref.score(s)) : "")
            tag.label.text = label
            tag.label.fontSize = CGFloat(13.5 * ui)
            let boxWidth = CrossScene.textWidth(label, 13.5 * ui) + 16 * ui
            // On wide screens the far player's head can approach the top of the stage: the name goes beside that head rather than
            // onto the face.
            let minimumY = stage.top + 18 * ui
            var badge = at
            // Android 5d4719b (landscape strip, v36 owner: big table and players): the far player's tag never takes room above the
            // head; where it would meet the strip it goes beside the head (the whole-table fit keeps no room above them).
            let underStrip = landscapeLayout && keepOuts.contains { k in
                Double(at.y) - 15 < k.bottom + 4 && Double(at.x) + boxWidth / 2 > k.left && Double(at.x) - boxWidth / 2 < k.right
            }
            if homeView.y < -0.45, Double(at.y) < minimumY || underStrip, let box = bodyBounds[s] {
                // Android 9862dc6: the central far badge shares the left neighbour's head row, so it goes to the right of its head;
                // genuinely left-hand seats keep their outside-left badge.
                let left = homeView.x < -0.05
                badge = painted(CGPoint(x: left ? Double(box.minX) - boxWidth / 2 - 10 * ui : Double(box.maxX) + boxWidth / 2 + 10 * ui, y: Double(box.minY) + 22 * ui))
            }
            let x = Double(badge.x).mpClamp(stage.left + boxWidth / 2 + 2, max(stage.left + boxWidth / 2 + 2, stage.right - boxWidth / 2 - 2))
            var y = Double(badge.y).mpClamp(minimumY, max(minimumY, stage.bottom - 12 * ui))
            // Android 5d4719b (v36 final QA: with the follow camera's zoom a tag sat under the status box): a tag never goes under the
            // strip. It moves to just below the strip while its player is seen below it, and is left out while the strip cuts the
            // player (it returns with them).
            if corners && landscapeLayout {
                let strip = (keepOuts.map { $0.bottom }.max() ?? 0) + 3
                if y - 15 < strip && keepOuts.contains(where: { x + boxWidth / 2 > $0.left && x - boxWidth / 2 < $0.right }) {
                    if let body = bodyBounds[s], Double(courtCamera.painted(body).minY) < strip { tag.setHidden(true); continue }
                    y = strip + 15
                }
            }
            // A name tag never hides the ball: it fades while the ball passes behind it.
            var clear = Double.greatestFiniteMagnitude
            if let b = ballOnScreen {
                let bx = Double(b.x), by = Double(b.y)
                clear = hypot(max(0, max(x - boxWidth / 2 - bx, bx - x - boxWidth / 2)), max(0, max(y - 15 - by, by - y - 6))) - ballRadius
            }
            let fade = CGFloat(0.18 + 0.82 * (clear / 18).mpClamp(0, 1))
            let box = CGRect(x: x - boxWidth / 2, y: height - (y + 6 * ui), width: boxWidth, height: 21 * ui)
            tag.box.path = CrossScene.rounded(box, 10 * ui)
            tag.box.fillColor = tagColor(s)
            tag.box.alpha = fade
            let highlight = (tutorialTarget ?? engine.predictedReceiver) == s
            tag.outline.isHidden = !highlight
            tag.outline.path = tag.box.path
            tag.outline.alpha = fade
            tag.label.position = CGPoint(x: x, y: height - y)
            tag.label.alpha = fade
            // Beginner/Standard: who a return would go to now, following the latest sideways swipe. Above a tag that is under its
            // player; beside a tag above its player (toward the middle of the screen), so it stays in the tag's own row.
            if engine.aimTarget == s {
                tag.aim.isHidden = false
                let tagAbove = s != viewSeat && homeView.x <= 0.5
                let half = CrossScene.textWidth("🎯", 20) / 2 + 4
                let mx = !tagAbove ? x : (x <= stage.centerX ? x + boxWidth / 2 + half : x - boxWidth / 2 - half)
                if tagAbove {
                    // Centred on the tag's row (Android: the baseline at the row's centre less half the glyph's ascent and descent).
                    tag.aim.verticalAlignmentMode = .center
                    tag.aim.position = CGPoint(x: mx, y: height - (y - 4.5))
                } else {
                    tag.aim.verticalAlignmentMode = .baseline
                    tag.aim.position = CGPoint(x: mx, y: height - (y - 20))
                }
                tag.aim.alpha = CGFloat((170 + 85 * sin(now * 1000 / 160)).mpClamp(0, 255) / 255)
            } else { tag.aim.isHidden = true }
            if showsScores, let note = notes[s] {
                let age = (now - note.at) / 1.6
                if age >= 1 { notes[s] = nil; tag.note.isHidden = true }
                else {
                    tag.note.isHidden = false
                    tag.note.text = note.text
                    tag.note.fontColor = note.text.hasPrefix("+") ? UIColor(red: 140 / 255, green: 1, blue: 160 / 255, alpha: 1)
                        : (note.text.hasPrefix("−") ? UIColor(red: 1, green: 140 / 255, blue: 140 / 255, alpha: 1) : .white)
                    tag.note.alpha = CGFloat(1 - age)
                    var nx = x, ny = y - 22 - age * 26
                    // Android 5d4719b (landscape strip): a note never rises into the strip; there it floats beside its tag (toward the
                    // middle of the screen) instead, on the tag's own line.
                    let half = CrossScene.textWidth(note.text, 22) / 2
                    let font = UIFont(name: CrossScene.font, size: 22) ?? UIFont.boldSystemFont(ofSize: 22)
                    if corners && landscapeLayout && keepOuts.contains(where: { ny - Double(font.ascender) < $0.bottom + 2 && nx + half > $0.left && nx - half < $0.right }) {
                        nx = x <= stage.centerX ? x + boxWidth / 2 + half + 6 : x - boxWidth / 2 - half - 6
                        ny = y - 4.5 + Double(font.ascender + font.descender) / 2
                    }
                    tag.note.position = CGPoint(x: nx, y: height - ny)
                }
            } else { tag.note.isHidden = true }
        }
    }
    /// Every participant's score: one card per player in a row above the table (portrait) or stacked in the side column
    /// (landscape), the server marked; teams share one card per team.
    private func renderScoreboard() {
        if boardInStrip { renderStripScores(); return }
        // The strip's serve mark is drawn only in the strip (the cards show "🏓" in the name line).
        for card in boards.values { card.serve.isHidden = true }
        if let teams = engine.teams { renderTeamScoreboard(teams); return }
        let ref = engine.referee
        let order = g.seats.map { g.wrap(viewSeat + $0) }
        let gap = 6.0 * ui, n = Double(max(1, order.count))
        let h = landscapeLayout ? min(66, (board.height - gap * (n + 1)) / n) : board.height - 12 * ui
        let w = landscapeLayout ? board.width - 2 * gap : (board.width - gap * (n + 1)) / n
        let firstY = landscapeLayout ? board.top + (board.height - n * h - (n - 1) * gap) / 2 : board.top + 6 * ui
        let now = CACurrentMediaTime()
        for (i, s) in order.enumerated() {
            guard let card = boards[s] else { continue }
            card.box.isHidden = false; card.name.isHidden = false; card.score.isHidden = false
            let x = landscapeLayout ? board.left + gap : board.left + gap + Double(i) * (w + gap)
            let top = landscapeLayout ? firstY + Double(i) * (h + gap) : firstY
            let rect = CGRect(x: x, y: height - (top + h), width: max(1, w), height: max(1, h))
            card.box.path = CrossScene.rounded(rect, 14 * ui)
            let c = CrossScene.seatColors[colorIndex(s) % CrossScene.seatColors.count]
            card.box.fillColor = UIColor(red: CGFloat((c.0 / 2 + 15) / 255), green: CGFloat((c.1 / 2 + 15) / 255), blue: CGFloat((c.2 / 2 + 25) / 255), alpha: 225 / 255)
            card.outline.isHidden = !(ref.winner == s || (tutorialTarget ?? engine.predictedReceiver) == s)
            card.outline.path = card.box.path
            card.showFlash(scoreFeedback.color(s, now: now))
            // Lead QA 1206: the whole name ("Flare בנצנוץ", not "Flare בנצ…"): 13 pt, smaller down to 10 pt, then "…".
            // iPad: the name fitted at the phone's size in the card's width over the scale, then drawn that much larger.
            let line = cardName(ref.server == s ? "🏓 " : "", s < names.count ? names[s] : "", (w - 12 * ui) / ui)
            card.name.text = line.text
            card.name.fontSize = CGFloat(line.size * ui)
            card.name.position = CGPoint(x: x + w / 2, y: height - (top + h * 0.36))
            card.score.text = String(ref.score(s))
            card.score.fontSize = landscapeLayout ? 21 : 25 * ui
            card.score.position = CGPoint(x: x + w / 2, y: height - (top + h * 0.86))
        }
    }
    /// Android 5d4719b `drawDockScores`: the landscape strip's cells, one per player or team in one row (the first at the reading
    /// start), the name over the score, the serve mark beside the score, the receiver (or the winner) outlined; both lines' ink is
    /// centred as a block in the cell (rule 1): the name's capital height, 4 pt, the digits' height. The name is 11 pt, smaller
    /// down to 9 pt, then ends with "…" (the name tags on the court show the whole name).
    private func renderStripScores() {
        let ref = engine.referee, teams = engine.teams
        let rows = scoreRows()
        let gap = CrossScene.stripCellGap, rtl = MPText.rtl
        let n = Double(max(1, rows.count))
        let cell = min(stripCellWidth(rows.map { $0.title }, maxWidth: board.width), (board.width - (n - 1) * gap) / n)
        let now = CACurrentMediaTime()
        let nameFont = UIFont(name: CrossScene.font, size: CGFloat(CrossScene.stripNameSize)) ?? UIFont.boldSystemFont(ofSize: CGFloat(CrossScene.stripNameSize))
        let scoreFont = UIFont(name: CrossScene.font, size: CGFloat(CrossScene.stripScoreSize)) ?? UIFont.boldSystemFont(ofSize: CGFloat(CrossScene.stripScoreSize))
        let cap = CrossScene.inkHeight("H", nameFont), digits = CrossScene.inkHeight("8", scoreFont)
        // Every cell is drawn by the first seat of its row; the other seats' boxes are hidden.
        var drawn = Set<Int>()
        for (i, row) in rows.enumerated() {
            guard let first = row.seats.first, let card = boards[first] else { continue }
            drawn.insert(first)
            card.box.isHidden = false; card.name.isHidden = false; card.score.isHidden = false
            let col = Double(rtl ? rows.count - 1 - i : i)
            let left = board.left + col * (cell + gap)
            let top = board.top + 2, bottom = board.bottom - 2
            let rect = CGRect(x: left, y: height - bottom, width: max(1, cell), height: max(1, bottom - top))
            card.box.path = CrossScene.rounded(rect, 12)
            card.box.fillColor = row.color
            let mark = row.seats.lazy.compactMap { self.scoreFeedback.color($0, now: now) }.first
            let receiving = teams == nil && (ref.winner == first || (tutorialTarget ?? engine.predictedReceiver) == first)
            card.outline.isHidden = mark != nil || !receiving
            card.outline.path = card.box.path
            card.showFlash(mark)
            // The block: the name's capital height, a gap, the digits' height; centred up and down in the cell.
            let between = 4.0, block = cap + between + digits
            let blockTop = (top + bottom) / 2 - block / 2
            let nameBase = blockTop + cap, scoreBase = blockTop + cap + between + digits
            let score = String(ref.score(first))
            let serving = teams == nil && ref.server == first
            let scoreWidth = CrossScene.textWidth(score, CrossScene.stripScoreSize)
            let serveWidth = serving ? CrossScene.textWidth("🏓", CrossScene.stripNameSize) + 3 : 0
            // The score (with the serve mark at its reading-start side) centred across the cell.
            let lineWidth = scoreWidth + serveWidth, lineLeft = left + cell / 2 - lineWidth / 2
            card.serve.isHidden = !serving
            if serving {
                card.serve.text = "🏓"; card.serve.fontSize = CGFloat(CrossScene.stripNameSize)
                let markX = rtl ? lineLeft + lineWidth - serveWidth / 2 + 1.5 : lineLeft + serveWidth / 2 - 1.5
                card.serve.position = CGPoint(x: markX, y: height - (scoreBase - digits / 2))
            }
            card.score.text = score
            card.score.fontSize = CGFloat(CrossScene.stripScoreSize)
            card.score.position = CGPoint(x: rtl ? lineLeft + scoreWidth / 2 : lineLeft + serveWidth + scoreWidth / 2, y: height - scoreBase)
            card.name.text = stripName(row.title, cell - 10)
            card.name.fontSize = CGFloat(stripNameSize(row.title, cell - 10))
            card.name.position = CGPoint(x: left + cell / 2, y: height - nameBase)
        }
        for (s, card) in boards where !drawn.contains(s) { card.hide() }
    }
    /// The strip cell's name size: 11 pt, smaller down to 9 pt while it does not fit `room`.
    private func stripNameSize(_ title: String, _ room: Double) -> Double {
        var size = CrossScene.stripNameSize
        while CrossScene.textWidth(title, size) > room && size > 9 { size -= 0.5 }
        return size
    }
    /// The strip cell's name: whole when it fits at its size, else its longest start with "…", isolated in the reader's direction.
    private func stripName(_ title: String, _ room: Double) -> String {
        let size = stripNameSize(title, room)
        var shown = title
        if CrossScene.textWidth(title, size) > room {
            var characters = Array(CrossScene.withoutIsolates(title))
            while !characters.isEmpty && CrossScene.textWidth(String(characters) + "…", size) > room { characters.removeLast() }
            shown = String(characters) + "…"
        }
        return MPMatchText.inText(shown)
    }
    /// The height of `text`'s ink in `font` (CoreText glyph path bounds; Android Paint.getTextBounds).
    private static func inkHeight(_ text: String, _ font: UIFont) -> Double {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        return ink.isNull || ink.isEmpty ? Double(font.capHeight) : Double(ink.height)
    }
    /// Android 84008a8/0a88c47 `cardName`: `prefix` and the name as one score-card line no wider than `room`: the size goes from
    /// 13 pt down to 10 pt (CrossScoreCardNames) before the name ends with "…"; the name is first-strong (as on the name tag and in
    /// the team names) and the line isolated in the reader's direction. Kept per name, prefix and room.
    private var cardNames: [String: (text: String, size: Double)] = [:]
    private func cardName(_ prefix: String, _ isolated: String, _ room: Double) -> (text: String, size: Double) {
        let key = prefix + "|" + isolated + "|" + String(room)
        if let known = cardNames[key] { return known }
        // Names may arrive already isolated; drop those marks so the ellipsis can't cut a pair, then isolate the whole line.
        let name = CrossScene.withoutIsolates(isolated)
        let size = CrossScoreCardNames.size(13, 10) { CrossScene.textWidth(prefix + name, $0) <= room }
        var shown = name
        if CrossScene.textWidth(prefix + name, size) > room {
            // Android TextUtils.ellipsize(END): the longest start of the name that fits with "…", or nothing.
            let left = room - CrossScene.textWidth(prefix, size)
            var characters = Array(name)
            while !characters.isEmpty && CrossScene.textWidth(String(characters) + "…", size) > left { characters.removeLast() }
            shown = characters.isEmpty ? (CrossScene.textWidth("…", size) <= left ? "…" : "") : String(characters) + "…"
        }
        let result = (text: MPMatchText.inText(prefix + "\u{2068}" + shown + "\u{2069}"), size: size)
        if cardNames.count > 64 { cardNames = [:] }
        cardNames[key] = result
        return result
    }
    private func renderTeamScoreboard(_ teams: CrossTeams) {
        let mine = teams.seats[min(viewSeat, teams.seats.count - 1)]
        var ids = [mine]
        for id in teams.seats where !ids.contains(id) { ids.append(id) }
        // Android dd94c09: each team box (and its highlight) reaches 4 pt further down; the texts keep their places.
        let bottomPadding = 4.0 * ui, gap = 6.0 * ui, n = Double(ids.count)
        let h = landscapeLayout ? min(78, (board.height - gap * (n + 1)) / n - bottomPadding) : board.height - 12 * ui
        let w = landscapeLayout ? board.width - 2 * gap : (board.width - gap * (n + 1)) / n
        let firstY = landscapeLayout ? board.top + (board.height - n * (h + bottomPadding) - (n - 1) * gap) / 2 : board.top + 6 * ui
        let hebrew = MPText.language == "he"
        let now = CACurrentMediaTime()
        for (s, card) in boards {
            let index = ids.firstIndex(of: teams.seats[min(s, teams.seats.count - 1)]) ?? 0
            let members = g.seats.filter { teams.seats[$0] == ids[index] }
            // One box per team, drawn by its first seat.
            guard members.first == s else { card.hide(); continue }
            card.box.isHidden = false; card.name.isHidden = false; card.score.isHidden = false; card.outline.isHidden = true
            let x = landscapeLayout ? board.left + gap : board.left + gap + Double(index) * (w + gap)
            let y = landscapeLayout ? firstY + Double(index) * (h + bottomPadding + gap) : firstY
            card.box.path = CrossScene.rounded(CGRect(x: x, y: height - (y + h + bottomPadding), width: max(1, w), height: h + bottomPadding), 12 * ui)
            card.showFlash(members.lazy.compactMap { self.scoreFeedback.color($0, now: now) }.first)
            let c = CrossScene.seatColors[ids[index] % CrossScene.seatColors.count]
            card.box.fillColor = UIColor(red: CGFloat(c.0 / 255), green: CGFloat(c.1 / 255), blue: CGFloat(c.2 / 255), alpha: 1)
            // Android ef36941/f1ec8ee: the team's names joined in the app language (CrossText.teamName), each first-strong.
            let title = CrossText.teamName(members.map { $0 < names.count ? names[$0] : engine.seats[$0].name }, hebrew: hebrew)
            card.name.text = title
            var font = 13.0 * ui
            while CrossScene.textWidth(title, font) > w - 12 * ui && font > 10 * ui { font -= 0.5 }
            card.name.fontSize = CGFloat(font)
            card.name.position = CGPoint(x: x + w / 2, y: height - (y + h * 0.34))
            card.score.text = String(engine.referee.score(members[0]))
            card.score.fontSize = landscapeLayout ? 21 : 25 * ui
            card.score.position = CGPoint(x: x + w / 2, y: height - (y + h * 0.88))
        }
    }
    /// A rounded rectangle whose corner radius always fits (CGPath requires it).
    private static func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
        guard rect.width > 0, rect.height > 0 else { return CGMutablePath() }
        let r = min(radius, rect.width / 2 - 0.01, rect.height / 2 - 0.01)
        guard r > 0 else { return CGPath(rect: rect, transform: nil) }
        return CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)
    }
    /// A gradient fill texture (Android LinearGradient), from the first colour to the last.
    private static func gradient(_ colors: [(Double, Double, Double)], vertical: Bool) -> SKTexture {
        let size = vertical ? CGSize(width: 4, height: 256) : CGSize(width: 256, height: 4)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let cg = colors.map { UIColor(red: CGFloat($0.0 / 255), green: CGFloat($0.1 / 255), blue: CGFloat($0.2 / 255), alpha: 1).cgColor } as CFArray
            guard let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cg, locations: nil) else { return }
            context.cgContext.drawLinearGradient(g, start: .zero, end: vertical ? CGPoint(x: 0, y: size.height) : CGPoint(x: size.width, y: 0), options: [])
        }
        return SKTexture(image: image)
    }
    /// The narrow sunset sheen across the table (transparent → warm 70/255 at 68 % → transparent).
    private static func sheenTexture() -> SKTexture {
        let size = CGSize(width: 256, height: 4)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let warm = UIColor(red: 1, green: 240 / 255, blue: 174 / 255, alpha: 70 / 255).cgColor, clear = UIColor(red: 1, green: 240 / 255, blue: 174 / 255, alpha: 0).cgColor
            guard let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [clear, warm, clear] as CFArray, locations: [0, 0.68, 1]) else { return }
            context.cgContext.drawLinearGradient(g, start: .zero, end: CGPoint(x: size.width, y: 0), options: [])
        }
        return SKTexture(image: image)
    }
    /// Show the score change of a resolved rally next to every affected player (individual play only). Android aefb7b4: team
    /// tables mark only the scoring team, and the two-player game never shows a "0" (CrossScoreFeedback.notes).
    func showOutcome(_ outcome: CrossRallyOutcome) {
        scoreFeedback.record(outcome, now: CACurrentMediaTime(), teams: engine.teams != nil)
        if engine.teams != nil { return }
        let now = CACurrentMediaTime()
        for (s, note) in CrossScoreFeedback.notes(outcome, classic: engine.scoring == .classic) { notes[s] = (note, now) }
    }

    // ---- input --------------------------------------------------------------------------------------
    /// The touch in base view coordinates: the camera is undone, as Android transforms the MotionEvent. One gesture keeps the
    /// transform of its first touch (`beginGesture`), so a drag keeps its meaning while the picture follows the rally.
    private func viewPoint(_ touch: UITouch) -> CGPoint {
        let p = touch.location(in: self)
        return courtCamera.touch(CGPoint(x: p.x, y: size.height - p.y))
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard acceptsInput, activeTouch == nil, let touch = touches.first else { return }
        activeTouch = touch
        courtCamera.beginGesture()
        let p = viewPoint(touch)
        downPoint = p
        samples = [(touch.timestamp, p)]
        let serving = engine.localSeat.map { engine.referee.mayServe($0) } ?? true
        standardGesture = (engine.control == .starter || engine.control == .standard) && !serving && !engine.receivingSet && !engine.tapTargets
        standardDragged = false; standardStarted = false; standardAiming = engine.canAimReturn()
        // A drag starting on the visible local body remains footwork even when its head or shoulder overlaps a selectable table
        // area; on a raised ball it is the smash.
        let visibleBall = renderedBallPoint()
        let startsOnBall = hypot(Double(p.x - visibleBall.x), Double(p.y - visibleBall.y)) < max(44, scale * 0.16)
        // Android 0b03418 (v36 report item 10): the daily challenge at Starter and Standard drags the player from anywhere on
        // their own side (a tap there returns, never moving the player to the tapped point); Beginner in every game: a drag that
        // starts on the drawn player (below the table) moves the player too. Pro swipes its paddle through the ball as in a match.
        let ownSide = engine.localSeat.map { seat in g.owner(world(Double(p.x), Double(p.y))).map { $0 == seat } ?? true } ?? false
        let starterOrStandard = engine.control == .starter || engine.control == .standard
        practiceDrag = (engine.tapTargets || engine.control == .beginner) && engine.control != .pro && !(engine.receivingSet && startsOnBall) && !serving
            && (bodyBounds[viewSeat]?.contains(p) == true || (starterOrStandard && ownSide))
        standardAnchor = engine.restingPaddle; aimStartX = Double(p.x)
        let anchor = g.toView(viewSeat, standardAnchor)
        standardWidth = max(1, abs(Double(screen(g.fromView(viewSeat, MPPoint(anchor.x + 1, anchor.y))).x - screen(standardAnchor).x)))
        startDrag(Double(p.x))
        // Team play: a second quick tap near the first arms one raised pass to the teammate.
        raisedTap = false
        if engine.teams != nil {
            let gap = touch.timestamp - lastTapAt
            raisedTap = gap >= 0.001 && gap <= CrossScene.doubleTapTimeout && hypot(p.x - lastTapPoint.x, p.y - lastTapPoint.y) < 56 && engine.liftToTeammate()
        }
        send(p, down: true)
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard acceptsInput, let touch = activeTouch, touches.contains(touch) else { return }
        for sample in event?.coalescedTouches(for: touch) ?? [touch] {
            let p = viewPoint(sample)
            samples.append((sample.timestamp, p))
            send(p, down: false)
        }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = activeTouch, touches.contains(touch) else { return }
        if acceptsInput {
            let p = viewPoint(touch)
            samples.append((touch.timestamp, p))
            if hypot(p.x - downPoint.x, p.y - downPoint.y) < 12 { lastTapAt = raisedTap ? -1000 : touch.timestamp; lastTapPoint = p }
            else { lastTapAt = -1000 }
            send(p, down: false, up: true)
            engine.endTouch(cancelled: false)
        }
        activeTouch = nil; samples = []
        courtCamera.endGesture()
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { cancelTouch() }
    func cancelTouch() {
        if activeTouch != nil { engine.release() }
        activeTouch = nil; samples = []; practiceDrag = false
        courtCamera.endGesture()
    }
    /// Android VelocityTracker: the finger's speed over the last few samples, in points per second.
    private func fingerVelocity() -> CGVector {
        guard let last = samples.last else { return .zero }
        samples = samples.filter { last.time - $0.time <= 0.08 }
        guard let first = samples.first, last.time - first.time > 0.004 else { return .zero }
        let dt = CGFloat(last.time - first.time)
        return CGVector(dx: (last.point.x - first.point.x) / dt, dy: (last.point.y - first.point.y) / dt)
    }
    private func send(_ p: CGPoint, down: Bool, up: Bool = false) {
        // Android 971e958: the second tap armed a set; it keeps the current footwork and aim.
        if raisedTap { return }
        if standardGesture { standardTouch(p, down: down, up: up); return }
        // Android 5375378: a finger on the airborne ball (nearer to the drawn ball than to its ground point) is a touch at the ball's
        // world position, not at the farther table surface behind it; the drag and aim displacement are kept.
        let rawBall = screen(engine.renderBallPosition, engine.renderHeight)
        let offset = ballOffset()
        let groundBall = screen(engine.ballPosition)
        let visibleDistance = hypot(Double(p.x - rawBall.x - offset.x), Double(p.y - rawBall.y - offset.y))
        let touchingBall = engine.predictedReceiver == engine.localSeat &&
            visibleDistance < max(44, scale * 0.16) && visibleDistance < hypot(Double(p.x - groundBall.x), Double(p.y - groundBall.y))
        let projected = touchingBall ? world(Double(groundBall.x + p.x - rawBall.x - offset.x), Double(groundBall.y + p.y - rawBall.y - offset.y))
            : world(Double(p.x), Double(p.y))
        // Android c93e760/6fcb446/971e958: learners drag the visible player, whose feet are below the table: a drag from the body
        // walks it sideways from where it stood; any other touch below the far strike edge is projected onto the legal racket
        // depth (up to the footwork reach). Other courts still select aim; the smash keeps its swept ball gesture.
        let serving = engine.localSeat.map { engine.referee.mayServe($0) } ?? true
        let point: MPPoint
        if practiceDrag {
            point = g.fromLocal(viewSeat, footwork.at(Double(p.x)), g.toLocal(viewSeat, standardAnchor).v)
        } else if engine.tapTargets && !serving {
            let at = g.toLocal(viewSeat, projected)
            point = at.v >= CrossGeometry.strikeNear ? g.fromLocal(viewSeat, at.u.mpClamp(-CrossGeometry.strikeHalf, engine.localFootworkRight),
                                                                    at.v.mpClamp(CrossGeometry.strikeNear, CrossGeometry.strikeFar)) : projected
        } else { point = projected }
        let here = g.toView(viewSeat, point)
        let unit = max(1, scale * k(here.y))
        let finger = fingerVelocity()
        let velocity = MPPoint(Double(finger.dx) / unit, Double(finger.dy) / (unit * tilt))
        let drag = MPPoint(Double(p.x - downPoint.x), Double(p.y - downPoint.y))
        if practiceDrag && engine.receivingSet { engine.moveOnly(point); return }
        engine.touch(point, drag: drag, velocity: velocity, down: down)
    }
    /// Android fcfd6b2/d0bed3b `standardTouch` (base view points, y down).
    private func standardTouch(_ p: CGPoint, down: Bool, up: Bool) {
        if down { return } // distinguish a tap from footwork first
        standardDragged = standardDragged || hypot(p.x - downPoint.x, p.y - downPoint.y) > 12
        let finger = fingerVelocity()
        if standardDragged {
            // The aim lasts while this ball is the player's to return, through the swing and its follow-through. Once the ball has
            // gone (returned, missed or the point over), the same drag moves the player again from where the finger is now, so a
            // finger kept down never leaves the player stuck (Android 2039041, v36 report item 6.1).
            if standardAiming && engine.aimOver {
                standardAiming = false; standardStarted = false; downPoint.x = p.x; standardAnchor = engine.restingPaddle; startDrag(Double(p.x))
            }
            if !standardAiming && engine.canAimReturn() { standardAiming = true; aimStartX = Double(p.x) }
            if standardAiming {
                let speed = hypot(Double(finger.dx), Double(finger.dy)) / standardWidth
                // Keep the stance for the whole aiming gesture, including its follow-through.
                if !standardStarted { standardStarted = engine.aimReturn(drag: Double(p.x) - aimStartX, speed: speed, start: true) }
                else { engine.aimReturn(drag: Double(p.x) - aimStartX, speed: speed, start: false) }
            } else {
                let anchor = g.toView(viewSeat, standardAnchor)
                engine.moveOnly(g.fromView(viewSeat, MPPoint(footwork.at(Double(p.x)), anchor.y.mpClamp(CrossGeometry.strikeNear, CrossGeometry.strikeFar))))
            }
        } else if up {
            // A single tap returns from the current stance; no teleport to the tapped pixel. The court it lifted on is its target.
            engine.aimReturn(drag: 0, speed: 0, start: true, target: world(Double(p.x), Double(p.y)))
        }
    }
    /// Android 0a88c47 `startDrag`: footwork from the finger at `x` (base points), 1:1 with the drawn player while the screen has
    /// room, so one drag reaches the whole range (MPFootworkDrag); the screen edges are inset `edgeInset` points.
    private func startDrag(_ x: Double) {
        let edge = MPFootworkDrag.edgeInset
        footwork.start(g.toLocal(viewSeat, standardAnchor).u, x, standardWidth, Double(courtCamera.base(CGPoint(x: edge, y: 0)).x),
                       Double(courtCamera.base(CGPoint(x: width - edge, y: 0)).x), -CrossGeometry.strikeHalf, engine.localFootworkRight)
    }
}

/// One player's sprites: a floor shadow clipped to the space outside the table, the body clipped to the space outside the table
/// (a far player: outside the table and its rim), what crosses the tabletop (a side player's upper body, a far player's traced
/// hands and paddle) and an unclipped body (the local player seen from behind).
private final class CrossActorNodes {
    let crop = SKCropNode(), mask = SKShapeNode()
    let shadowCrop = SKCropNode(), shadowMask = SKShapeNode(), shadow = SKShapeNode()
    let body = SKSpriteNode(), free = SKSpriteNode()
    let upperCrop = SKCropNode(), upperMask = SKShapeNode(), upper = SKSpriteNode()
    /// Android 7a00c49: the part that crosses the table is drawn through two nested crops: the table (`upperMask`: one table piece
    /// or the whole table) and the hands or the upper body (`innerMask`).
    let innerCrop = SKCropNode(), innerMask = SKShapeNode()
    init(parent: SKNode) {
        for m in [mask, shadowMask, upperMask, innerMask] { m.fillColor = .white; m.strokeColor = .clear; m.lineWidth = 0 }
        crop.maskNode = mask; crop.addChild(body)
        shadowCrop.maskNode = shadowMask; shadowCrop.addChild(shadow)
        shadow.fillColor = UIColor(red: 13 / 255, green: 29 / 255, blue: 38 / 255, alpha: 65 / 255); shadow.strokeColor = .clear
        upperCrop.maskNode = upperMask; upperCrop.addChild(innerCrop)
        innerCrop.maskNode = innerMask; innerCrop.addChild(upper)
        parent.addChild(shadowCrop); parent.addChild(crop); parent.addChild(upperCrop); parent.addChild(free)
    }
    func setMasks(body: CGPath, shadow: CGPath) { mask.path = body; shadowMask.path = shadow }
    func setDepth(_ z: Double) {
        shadowCrop.zPosition = CGFloat(z); crop.zPosition = CGFloat(z + 0.01); upperCrop.zPosition = CGFloat(z + 0.02); free.zPosition = CGFloat(z + 0.03)
    }
    func hideAll() { shadow.isHidden = true; body.isHidden = true; free.isHidden = true; upperCrop.isHidden = true }
    func showShadow(_ path: CGPath) { shadow.isHidden = false; shadow.path = path }
    /// `table`: the table piece (or table) it crosses, the same path object while it stays the same, so it is not built again;
    /// `part`: the hands or the upper body.
    func showUpper(_ table: CGPath, _ part: CGPath) {
        upperCrop.isHidden = false
        if upperMask.path !== table { upperMask.path = table }
        innerMask.path = part
    }
    func remove() { [shadowCrop, crop, upperCrop, free].forEach { $0.removeFromParent() } }
}

/// A player's name tag: box, highlight outline, label, the 🎯 aim marker and the floating score note.
private final class CrossTagNodes {
    let box = SKShapeNode(), outline = SKShapeNode()
    let label: SKLabelNode, aim: SKLabelNode, note: SKLabelNode
    init(parent: SKNode, font: String) {
        label = SKLabelNode(fontNamed: font); aim = SKLabelNode(text: "🎯"); note = SKLabelNode(fontNamed: font)
        box.strokeColor = .clear; box.zPosition = 0
        outline.fillColor = .clear; outline.strokeColor = UIColor(red: 1, green: 221 / 255, blue: 87 / 255, alpha: 1); outline.lineWidth = 2.2; outline.zPosition = 0.1
        label.fontColor = .white; label.horizontalAlignmentMode = .center; label.verticalAlignmentMode = .baseline; label.zPosition = 0.2
        aim.fontSize = 20; aim.horizontalAlignmentMode = .center; aim.verticalAlignmentMode = .baseline; aim.zPosition = 0.3
        note.fontSize = 22; note.horizontalAlignmentMode = .center; note.verticalAlignmentMode = .baseline; note.zPosition = 0.4
        for node in [box, outline] { parent.addChild(node) }
        for node in [label, aim, note] { parent.addChild(node) }
    }
    func remove() { [box, outline].forEach { $0.removeFromParent() }; [label, aim, note].forEach { $0.removeFromParent() } }
    /// Android `continue` in drawTags: the whole tag (its box, highlight, name, aim marker and note) is not drawn this frame.
    func setHidden(_ hidden: Bool) {
        box.isHidden = hidden; label.isHidden = hidden
        if hidden { outline.isHidden = true; aim.isHidden = true; note.isHidden = true }
    }
}

/// One scoreboard box: background, highlight outline, name and score.
private final class CrossBoardNodes {
    let box = SKShapeNode(), outline = SKShapeNode()
    let name: SKLabelNode, score: SKLabelNode
    /// The landscape strip's serve mark beside the score (Android 5d4719b drawDockScores).
    let serve: SKLabelNode
    init(parent: SKNode, font: String) {
        name = SKLabelNode(fontNamed: font); score = SKLabelNode(fontNamed: font)
        serve = SKLabelNode(fontNamed: font)
        serve.horizontalAlignmentMode = .center; serve.verticalAlignmentMode = .center; serve.zPosition = 0.2; serve.isHidden = true
        parent.addChild(serve)
        box.strokeColor = .clear; box.zPosition = 0
        outline.fillColor = .clear; outline.strokeColor = UIColor(red: 1, green: 221 / 255, blue: 87 / 255, alpha: 1); outline.lineWidth = 2.5; outline.zPosition = 0.1
        for label in [name, score] {
            label.fontColor = .white; label.horizontalAlignmentMode = .center; label.verticalAlignmentMode = .baseline; label.zPosition = 0.2
        }
        for node in [box, outline] { parent.addChild(node) }
        for node in [name, score] { parent.addChild(node) }
    }
    let flash = SKShapeNode()
    func hide() { box.isHidden = true; outline.isHidden = true; flash.isHidden = true; name.isHidden = true; score.isHidden = true; serve.isHidden = true }
    /// The timed gain/loss outline over the box (Android CrossScoreFeedback), drawn above the highlight outline.
    func showFlash(_ color: UIColor?) {
        guard let color else { flash.isHidden = true; return }
        if flash.parent == nil, let parent = box.parent {
            flash.fillColor = .clear; flash.lineWidth = 3; flash.zPosition = 0.15; parent.addChild(flash)
        }
        flash.isHidden = false; flash.strokeColor = color; flash.path = box.path
    }
    func remove() { [box, outline, flash].forEach { $0.removeFromParent() }; [name, score, serve].forEach { $0.removeFromParent() } }
}
