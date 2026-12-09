import CoreGraphics
import Foundation

// Android cross/CrossFraming.kt, cross/CrossCamera.kt, cross/ScoreCardNames.kt and FootworkDrag.kt (MinikCrossPong e7fb968,
// 2039041, 84008a8, 0a88c47, 91541e1; the camera's motion limit and landscape follow projection 7a00c49): the follow camera's
// framing rules, the reversible camera transform, the score cards' name size and the footwork drag. Pure value types in view
// points (y down), so the rules are tested without a scene.

/// Android `Box`: a screen-space rectangle (view points, y down).
struct CrossBox: Equatable {
    let left: Double, top: Double, right: Double, bottom: Double
    init(_ left: Double, _ top: Double, _ right: Double, _ bottom: Double) {
        self.left = left; self.top = top; self.right = right; self.bottom = bottom
    }
    init(_ rect: CGRect) { self.init(Double(rect.minX), Double(rect.minY), Double(rect.maxX), Double(rect.maxY)) }
    var width: Double { right - left }
    var height: Double { bottom - top }
    var centerX: Double { (left + right) / 2 }
    var centerY: Double { (top + bottom) / 2 }
    var empty: Bool { width <= 0 || height <= 0 }
    var rect: CGRect { CGRect(x: left, y: top, width: width, height: height) }
    func union(_ o: CrossBox?) -> CrossBox {
        guard let o, !o.empty else { return self }
        if empty { return o }
        return CrossBox(min(left, o.left), min(top, o.top), max(right, o.right), max(bottom, o.bottom))
    }
    func grow(_ d: Double) -> CrossBox { CrossBox(left - d, top - d, right + d, bottom + d) }
    /// Share of `o`'s area inside this box (1 = fully inside).
    func visibleFraction(_ o: CrossBox) -> Double {
        if o.empty { return 1 }
        let w = max(0, min(right, o.right) - max(left, o.left))
        let h = max(0, min(bottom, o.bottom) - max(top, o.top))
        return w * h / (o.width * o.height)
    }
    static func around(_ x: Double, _ y: Double, _ r: Double) -> CrossBox { CrossBox(x - r, y - r, x + r, y + r) }
}

/// Android `Shot`: one camera state. The base-layout point (`focusX`, `focusY`) is drawn at the viewport centre, magnified by
/// `zoom`; zoom 1 with the focus at the viewport centre is the plain whole-table layout.
struct CrossShot: Equatable {
    var zoom: Double, focusX: Double, focusY: Double
    init(_ zoom: Double, _ focusX: Double, _ focusY: Double) { self.zoom = zoom; self.focusX = focusX; self.focusY = focusY }
    /// The part of the base layout that is visible through `viewport`.
    func window(_ viewport: CrossBox) -> CrossBox {
        CrossBox(focusX - viewport.width / 2 / zoom, focusY - viewport.height / 2 / zoom,
                 focusX + viewport.width / 2 / zoom, focusY + viewport.height / 2 / zoom)
    }
    func screenX(_ x: Double, _ viewport: CrossBox) -> Double { (x - focusX) * zoom + viewport.centerX }
    func screenY(_ y: Double, _ viewport: CrossBox) -> Double { (y - focusY) * zoom + viewport.centerY }
    /// Android `copy(zoom = …)`.
    func with(zoom: Double) -> CrossShot { CrossShot(zoom, focusX, focusY) }
}

/// Android `CrossFraming`: camera framing rules shared by every table size.
/// - `target`: the closest shot (zoom between 1 and maxZoom) that shows everything in `wanted`, kept inside the drawn content
///   where possible;
/// - `follow` / `glide`: ease toward the target (zooming out faster than in), then `contain` enforces the hard rule that the
///   `must` box (the ball, a player sending it toward the user, and the user when receiving) is always fully visible.
enum CrossFraming {
    static func whole(_ viewport: CrossBox) -> CrossShot { CrossShot(1, viewport.centerX, viewport.centerY) }

    /// Largest zoom (≥ 1, ≤ `maxZoom`) at which `wanted` fits inside `viewport`.
    static func fitZoom(_ wanted: CrossBox, _ viewport: CrossBox, _ maxZoom: Double) -> Double {
        if wanted.empty || viewport.empty { return 1 }
        return max(1, min(maxZoom, min(viewport.width / wanted.width, viewport.height / wanted.height)))
    }

    static func target(_ wanted: CrossBox, _ viewport: CrossBox, _ content: CrossBox, _ maxZoom: Double) -> CrossShot {
        if wanted.empty || viewport.empty { return whole(viewport) }
        let zoom = fitZoom(wanted, viewport, maxZoom)
        let area = content.union(wanted)
        let halfW = viewport.width / 2 / zoom, halfH = viewport.height / 2 / zoom
        return CrossShot(zoom, place(wanted.centerX, area.left, area.right, halfW, wanted.left, wanted.right),
                         place(wanted.centerY, area.top, area.bottom, halfH, wanted.top, wanted.bottom))
    }

    /// `target`, then every box in `others` that the shot would cut at its edge joins the wanted area (the frame grows to show it
    /// whole); boxes outside the frame stay out. Used between two other players, so the follow camera never slices a head off at
    /// the screen edge.
    static func framedWhole(_ wanted: CrossBox, _ others: [CrossBox], _ viewport: CrossBox, _ content: CrossBox, _ maxZoom: Double) -> CrossShot {
        var want = wanted
        var left = others
        var shot = target(want, viewport, content, maxZoom)
        while true {
            let window = shot.window(viewport)
            guard let index = left.firstIndex(where: { let f = window.visibleFraction($0); return f > cutSlack && f < 1 - cutSlack }) else { return shot }
            let cut = left.remove(at: index)
            want = want.union(cut)
            shot = target(want, viewport, content, maxZoom)
        }
    }
    /// Shares of a player box that count as "outside" or "whole" for `framedWhole` (rounding slack).
    private static let cutSlack = 0.001

    /// Centre on `want`, keep the window inside `lo`…`hi` when it fits, and never cut `needLo`…`needHi`.
    private static func place(_ want: Double, _ lo: Double, _ hi: Double, _ half: Double, _ needLo: Double, _ needHi: Double) -> Double {
        var x = hi - lo >= 2 * half ? min(hi - half, max(lo + half, want)) : (lo + hi) / 2
        let least = needHi - half, most = needLo + half
        if least <= most { x = min(most, max(least, x)) }
        return x
    }

    /// The shot that keeps the picture exactly where it was when the base layout is rebuilt `ratio` times as large around a new
    /// origin (`ox`,`oy` → `nx`,`ny`) and viewport (`from` → `to`): the court's room changed (a status band), so the camera eases
    /// from the old picture to its new framing instead of jumping (v36 QA). The zoom may fall below 1 for a moment; the glide
    /// eases it back.
    static func carry(_ s: CrossShot, _ from: CrossBox, _ to: CrossBox, _ ox: Double, _ oy: Double, _ nx: Double, _ ny: Double, _ ratio: Double) -> CrossShot {
        if !(ratio > 0) || !ratio.isFinite || to.empty { return whole(to) }
        let zoom = s.zoom / ratio
        return CrossShot(zoom, nx - (s.zoom * (ox - s.focusX) + from.centerX - to.centerX) / zoom,
                         ny - (s.zoom * (oy - s.focusY) + from.centerY - to.centerY) / zoom)
    }

    /// The picture never jumps (v36 QA): in one frame the window's edges move at most `edgeSpeed` viewport sizes per second on
    /// screen, so even the hard rule's instant zoom-out takes a few frames. The step blends the window's edges in a straight line,
    /// so whatever both the old and the new window show stays visible on the way.
    static func limit(_ current: CrossShot, _ next: CrossShot, _ dt: Double, _ viewport: CrossBox) -> CrossShot {
        if viewport.empty || current == next { return next }
        let a = current.window(viewport), b = next.window(viewport)
        let zoom = max(current.zoom, next.zoom)
        let step = edgeSpeed * min(0.1, max(0, dt)) / zoom
        let dx = max(abs(b.left - a.left), abs(b.right - a.right)), dy = max(abs(b.top - a.top), abs(b.bottom - a.bottom))
        let t = min(dx > 0 ? step * viewport.width / dx : 1, dy > 0 ? step * viewport.height / dy : 1)
        if t >= 1 { return next }
        let w = CrossBox(a.left + (b.left - a.left) * t, a.top + (b.top - a.top) * t, a.right + (b.right - a.right) * t, a.bottom + (b.bottom - a.bottom) * t)
        return CrossShot(viewport.width / w.width, w.centerX, w.centerY)
    }
    /// Fastest movement of the picture's edges, in viewport sizes per second on screen.
    static let edgeSpeed = 2.5

    /// Android 7a00c49 `cameraStep`: the camera's time step for one frame (v36 final QA: a ~90 ms frame hitch turned into a
    /// 74-88 px snap of the follow camera): a long frame counts as at most `stepSlack` usual frames (`typical`, the running frame
    /// interval) and never more than `maxStep`, so the picture only ever moves a frame's worth. The game itself keeps real time.
    static func cameraStep(_ dt: Double, _ typical: Double) -> Double {
        min(max(dt, 0), min(maxStep, stepSlack * min(max(typical, minTypical), maxStep)))
    }
    /// Android `typicalStep`: the running frame interval after a frame of `dt` s: a slow average that one long frame barely moves.
    static func typicalStep(_ typical: Double, _ dt: Double) -> Double {
        dt <= 0 ? typical : typical + (min(dt, 2 * typical) - typical) * typicalRate
    }
    static let maxStep = 1.0 / 30
    static let stepSlack = 1.5
    static let minTypical = 1.0 / 120
    static let typicalRate = 0.05

    /// Android `shift`: how far the picture moves on screen from `a` to `b`, in points: the longest move of a viewport corner
    /// (the change is a scale and a shift, so no point inside the viewport moves farther than its corners).
    static func shift(_ a: CrossShot, _ b: CrossShot, _ viewport: CrossBox) -> Double {
        let m = moves(a, b, viewport)
        return max(max(hypot(m[0], m[1]), hypot(m[2], m[3])), max(hypot(m[4], m[5]), hypot(m[6], m[7])))
    }
    /// The four viewport corners' moves on screen (x and y of each) from `a` to `b`.
    private static func moves(_ a: CrossShot, _ b: CrossShot, _ v: CrossBox) -> [Double] {
        var out: [Double] = []
        out.reserveCapacity(8)
        for sx in [v.left, v.right] {
            for sy in [v.top, v.bottom] {
                let px = a.focusX + (sx - v.centerX) / a.zoom, py = a.focusY + (sy - v.centerY) / a.zoom
                out.append(b.screenX(px, v) - sx); out.append(b.screenY(py, v) - sy)
            }
        }
        return out
    }
    /// The shot whose window is `t` of the straight way from `a`'s window to `b`'s (what both show stays shown).
    private static func blend(_ a: CrossShot, _ b: CrossShot, _ t: Double, _ viewport: CrossBox) -> CrossShot {
        let wa = a.window(viewport), wb = b.window(viewport)
        let w = CrossBox(wa.left + (wb.left - wa.left) * t, wa.top + (wb.top - wa.top) * t, wa.right + (wb.right - wa.right) * t,
                         wa.bottom + (wb.bottom - wa.bottom) * t)
        return CrossShot(viewport.width / w.width, w.centerX, w.centerY)
    }

    /// Android 7a00c49 `smooth`: one frame of the picture's motion (v36 final QA: "the camera must never jump"; a zoom-out after
    /// the user's return started at full speed). From `current` toward `next` (this frame's eased step, after the hard rule), no
    /// point on screen moves faster than `maxSpeed` or speeds up faster than `maxAccel` (in sizes of the viewport's shorter side),
    /// and the picture slows down in time to stop where it will rest (`rest`): every move, the hard rule's too, starts and ends
    /// gently. `previous` and `lastStep`: the shot one frame earlier and that frame's time step (its speed is carried on only as
    /// far as the new move goes the same way). `step`: this frame's time step (`cameraStep`). The way is the straight one between
    /// the two windows, as in `limit`.
    static func smooth(_ previous: CrossShot, _ current: CrossShot, _ next: CrossShot, _ rest: CrossShot, _ step: Double, _ lastStep: Double,
                       _ viewport: CrossBox) -> CrossShot {
        if viewport.empty || current == next { return next }
        if step <= 0 { return current }
        let unit = min(viewport.width, viewport.height)
        let top = maxSpeed * unit, accel = maxAccel * unit
        let move = moves(current, next, viewport)
        let last = moves(previous, current, viewport)
        var dot = 0.0, a2 = 0.0, b2 = 0.0
        for k in 0..<8 { dot += last[k] * move[k]; a2 += last[k] * last[k]; b2 += move[k] * move[k] }
        let lastSpeed = lastStep > 0 ? shift(previous, current, viewport) / lastStep : 0
        let carried = a2 > 0 && b2 > 0 ? lastSpeed * max(dot / (a2 * b2).squareRoot(), 0) : 0
        // Never faster than the speed from which the picture can still stop where it will rest.
        let brake = (2 * accel * shift(current, rest, viewport)).squareRoot()
        let allowed = min(top, carried + accel * step, max(brake, accel * step)) * step
        if shift(current, next, viewport) <= allowed { return next }
        // The largest part of the way that moves no corner more than `allowed`.
        var lo = 0.0, hi = 1.0
        for _ in 0..<30 {
            let m = (lo + hi) / 2
            if shift(current, blend(current, next, m, viewport), viewport) <= allowed { lo = m } else { hi = m }
        }
        return blend(current, next, lo, viewport)
    }
    /// `smooth`: the fastest the picture moves (sizes of the viewport's shorter side per second) and how quickly it may speed up
    /// or slow down (per second squared: from rest to full speed in a quarter of a second).
    static let maxSpeed = 1.0
    static let maxAccel = 4.0

    /// The nearest shot to `s` that keeps all of `must` visible: zoom out only as much as needed, then slide.
    static func contain(_ s: CrossShot, _ viewport: CrossBox, _ must: CrossBox?, _ margin: Double = 0) -> CrossShot {
        guard let must, !must.empty, !viewport.empty else { return s }
        let need = must.grow(margin)
        let zoom = max(min(1, s.zoom), min(s.zoom, min(viewport.width / need.width, viewport.height / need.height)))
        let halfW = viewport.width / 2 / zoom, halfH = viewport.height / 2 / zoom
        func slide(_ c: Double, _ lo: Double, _ hi: Double, _ half: Double) -> Double {
            let a = hi - half, b = lo + half
            return a <= b ? min(b, max(a, c)) : (lo + hi) / 2
        }
        return CrossShot(zoom, slide(s.focusX, need.left, need.right, halfW), slide(s.focusY, need.top, need.bottom, halfH))
    }

    /// Android `clearOf` (landscape corners, 0a88c47): the nearest shot on the straight way from `s` back to the whole picture at
    /// which none of `guarded` (base coordinates) is drawn under any of `keepOut` (screen coordinates). The iOS landscape top band
    /// passes no keep-out boxes yet, so this returns `s` unchanged; the later corner step only has to pass them.
    static func clearOf(_ s: CrossShot, _ viewport: CrossBox, _ guarded: [CrossBox], _ keepOut: [CrossBox]) -> CrossShot {
        if keepOut.isEmpty || guarded.isEmpty || viewport.empty { return s }
        let home = CrossFraming.whole(viewport)
        func at(_ t: Double) -> CrossShot {
            CrossShot(s.zoom + (home.zoom - s.zoom) * t, s.focusX + (home.focusX - s.focusX) * t, s.focusY + (home.focusY - s.focusY) * t)
        }
        func clear(_ x: CrossShot) -> Bool {
            !guarded.contains { b in
                let l = x.screenX(b.left, viewport), r = x.screenX(b.right, viewport), t = x.screenY(b.top, viewport), bt = x.screenY(b.bottom, viewport)
                return keepOut.contains { k in r > k.left && l < k.right && bt > k.top && t < k.bottom }
            }
        }
        if clear(s) { return s }
        if !clear(home) { return s }
        var lo = 0.0, hi = 1.0
        for _ in 0..<16 { let m = (lo + hi) / 2; if clear(at(m)) { hi = m } else { lo = m } }
        return at(hi)
    }

    /// One eased step toward `target`, then the hard visibility rule. Zooming out is quick (a player who is about to matter
    /// appears at once); zooming in and panning are calmer.
    static func follow(_ current: CrossShot, _ target: CrossShot, _ dt: Double, _ viewport: CrossBox, _ must: CrossBox?, _ margin: Double = 0) -> CrossShot {
        let step = min(0.1, max(0, dt))
        let zk = 1 - exp(-step / (target.zoom < current.zoom ? zoomOut : zoomIn))
        let pk = 1 - exp(-step / pan)
        let next = CrossShot(current.zoom + (target.zoom - current.zoom) * zk,
                             current.focusX + (target.focusX - current.focusX) * pk, current.focusY + (target.focusY - current.focusY) * pk)
        let settled = abs(next.zoom - 1) < 0.0005 && abs(target.zoom - 1) < 1e-9 ? next.with(zoom: 1) : next
        return contain(settled, viewport, must, margin)
    }

    /// Zoom hysteresis (v36 QA, motion sickness): a zoom-in waits `zoomHold` seconds after the camera last zoomed out (`sinceOut`)
    /// and ignores differences under `zoomDeadband`, so the picture never zooms out and in again within about a second. Zooming
    /// out (or staying) passes at once; the pan still follows.
    static func hold(_ current: CrossShot, _ target: CrossShot, _ sinceOut: Double) -> CrossShot {
        // Below the whole table (a relayout carried the picture) the camera always returns to it.
        if target.zoom <= current.zoom || current.zoom < 1 { return target }
        if sinceOut < zoomHold || target.zoom < current.zoom * (1 + zoomDeadband) { return target.with(zoom: current.zoom) }
        return target
    }

    /// Camera speed (zoom per second, focus points per second) for `glide`.
    struct Motion: Equatable {
        var zoom = 0.0, x = 0.0, y = 0.0
    }

    /// One step of a critically damped spring toward `target` (v36 QA): every move of the picture starts and ends gently, zooming
    /// in calmer than out.
    static func glide(_ current: CrossShot, _ velocity: Motion, _ target: CrossShot, _ dt: Double, quick: Bool = false) -> (CrossShot, Motion) {
        let h = min(0.1, max(0, dt))
        if h == 0 { return (current, velocity) }
        func spring(_ x: Double, _ v: Double, _ to: Double, _ w: Double) -> (Double, Double) {
            // Exact step of x'' = -w^2 (x - to) - 2 w x' (critical damping): stable for any step.
            let e = exp(-w * h), d = x - to, c = v + w * d
            // At the target (also a zoom held by `hold`) the camera rests: a speed left over from the hard rule must not carry it
            // on (it drifted the zoom far below the whole table, v36 device check).
            if d == 0 { return (to, 0) }
            let nx = to + (d + c * h) * e
            // Never past the target: stop there.
            if (nx - to) * d < 0 { return (to, 0) }
            return (nx, (v - w * c * h) * e)
        }
        let panRate = quick ? glideQuick : glidePan
        let (z, vz) = spring(current.zoom, velocity.zoom, target.zoom, quick ? glideQuick : (target.zoom < current.zoom ? glideOut : glideIn))
        let (x, vx) = spring(current.focusX, velocity.x, target.focusX, panRate)
        let (y, vy) = spring(current.focusY, velocity.y, target.focusY, panRate)
        // Settles exactly (the whole table is the identity).
        if abs(z - target.zoom) < 0.0005 && abs(vz) < 0.002 && abs(x - target.focusX) < 0.5 && abs(y - target.focusY) < 0.5 && abs(vx) < 2 && abs(vy) < 2 {
            return (target, Motion())
        }
        return (CrossShot(z, x, y), Motion(zoom: vz, x: vx, y: vy))
    }

    /// Who the camera shows this frame (nil = the whole table).
    /// - Between rallies and while anyone serves: the whole table.
    /// - Follow view, live ball: the receiver, the last hitter while their shot is young, and the user whenever the ball comes to
    ///   them, they swing or they touch the screen. A player sending the ball toward the user stays required until the user has
    ///   played it.
    /// - Ball assistance (either view): once the ball is on the receiver's side, zoom toward that receiver and the ball, to at
    ///   most 1 + `assistZoom` at full strength (v36 QA: about 1.4x).
    /// - Landscape (`alwaysLocal`): the user (from the waist up) is always in the picture.
    static func seats(_ i: CrossFramingInput) -> CrossFramingPlan? {
        if !i.live { return nil }
        var wanted = Set<Int>()
        let incoming = i.local != nil && i.receiver == i.local && i.hitter != nil && i.hitter != i.local
        if i.assist > 0, let assisted = i.assisted, i.ballOnSide, i.receiver == assisted {
            wanted.insert(assisted)
            if i.alwaysLocal, let local = i.local { wanted.insert(local) }
            // Plain follow view keeps the sender too; the assistance zoom starts only after the ball has crossed to the user's
            // side, so the hit itself was seen.
            if incoming && i.follow && i.assist < 0.35, let hitter = i.hitter { wanted.insert(hitter) }
            // The follow view already frames closely (up to followZoom, the same 1.4): the assistance changes only who is framed.
            return CrossFramingPlan(wanted: wanted, must: wanted, maxZoom: i.follow ? followZoom : 1 + assistZoom * i.assist, quick: true)
        }
        if !i.follow { return nil }
        if let receiver = i.receiver { wanted.insert(receiver) }
        if let hitter = i.hitter, incoming || i.shotAge < seeHit { wanted.insert(hitter) }
        if let local = i.local, i.alwaysLocal || i.receiver == local || i.localStroke || i.touching || (i.hitter == local && i.shotAge < seeHit) {
            wanted.insert(local)
        }
        if i.receiver == nil && i.hitter == nil { return nil }
        return CrossFramingPlan(wanted: wanted, must: wanted, maxZoom: followZoom)
    }
    /// Closest follow framing during normal rallies (v36 QA), the same as the assistance's full zoom (1 + assistZoom).
    static let followZoom = 1.4
    static let assistZoom = 0.4
    /// Seconds a hit stays in the picture after contact (about a ball's flight, so a rally of two keeps both).
    static let seeHit = 1.0
    static let zoomOut = 0.16
    static let zoomIn = 0.50
    static let pan = 0.26
    /// `hold`: seconds after a zoom-out before the camera may zoom in again, and the zoom difference ignored.
    static let zoomHold = 1.2
    static let zoomDeadband = 0.08
    /// `glide` spring rates (1/s): zooming in settles in about 2 s, out in about 1 s, panning in about 1 s.
    static let glideIn = 2.4
    static let glideOut = 4.5
    static let glidePan = 4.5
    /// Ball assistance: the zoom (itself eased in over CrossScene.assistIn) is followed within about 0.3 s.
    static let glideQuick = 14.0
}

/// Android `FramingInput`: one frame's facts for `CrossFraming.seats` (seat numbers are table seats).
struct CrossFramingInput {
    var follow: Bool, local: Int?, live: Bool, receiver: Int?, hitter: Int?
    var shotAge: Double, localStroke: Bool, touching: Bool, ballOnSide: Bool
    var assist: Double, assisted: Int?, alwaysLocal: Bool = false
}
/// Android `FramingPlan`: seats to frame (`wanted`) and seats that must stay fully visible (`must`); the ball is always in both.
/// `quick`: the ball assistance, which the user asked for: no hysteresis, and a quicker (still eased) glide.
struct CrossFramingPlan: Equatable {
    var wanted: Set<Int>, must: Set<Int>, maxZoom: Double, quick: Bool = false
}

/// Android `CrossProjection`: the shared table's projection for one view. `tilt` scales depth on screen, `depth` sets the
/// perspective strength (larger = the far and near courts look more equal).
struct CrossProjection: Equatable {
    let tilt: Double, depth: Double
    /// Whole-table view (the default) and the follow view.
    /// - Portrait 4 players keeps its tall layout. The Y table (3 players) uses a natural, undistorted depth.
    /// - Landscape uses a low camera with the full screen (`landscapeTilt`).
    /// - Follow view in portrait: courts of equal size (weak perspective, true proportions), magnified by the camera.
    /// - Follow view in landscape (Android 7a00c49, v36 final QA: its own projection showed the table at 37-43 % of the width and
    ///   the players smaller than the whole table did, 56-57 %): the whole table's own projection and framing, so at rest it is
    ///   exactly the whole-table picture, and the camera zooms in from there.
    static func of(_ players: Int, landscape: Bool, follow: Bool) -> CrossProjection {
        if follow && !landscape { return CrossProjection(tilt: 0.98, depth: 14) }
        if landscape && players == 2 { return CrossProjection(tilt: twoLandscapeTilt, depth: depth) }
        if landscape { return CrossProjection(tilt: landscapeTilt, depth: depth) }
        if players == 3 { return CrossProjection(tilt: 1.0, depth: depth) }
        return CrossProjection(tilt: portraitTilt, depth: depth)
    }
    static let depth = 4.2
    static let portraitTilt = 1.72
    /// Landscape (owner, 6 December 2026: "the whole point of landscape is to see the tables and players big"): a lower camera,
    /// so the far end recedes and the table and players fill the width.
    static let landscapeTilt = 0.30
    static let twoLandscapeTilt = 0.30
}

/// Android `CrossCamera` (e7fb968, 2039041, 0a88c47; the motion limit and frame step of 7a00c49): a reversible scene transform (magnification about a focus point that is
/// drawn at the viewport centre). The whole-table view is the identity; the follow view and the ball-assistance zoom move it
/// smoothly (CrossFraming). Touches use the transform captured when the finger went down (`beginGesture`), so a drag keeps its
/// world meaning while the picture keeps following the rally.
struct CrossCamera {
    private(set) var shot = CrossShot(1, 0, 0)
    var zoom: Double { shot.zoom }
    /// The viewport of the current shot (the court's last one).
    private(set) var viewport = CrossBox(0, 0, 0, 0)
    private var gesture: (shot: CrossShot, viewport: CrossBox)?
    private var clock = 0.0, zoomedOutAt = -10.0
    private var velocity = CrossFraming.Motion()
    /// Android 7a00c49: `CrossFraming.smooth`'s memory: the shot one frame earlier and that frame's time step.
    private var previous = CrossShot(1, 0, 0)
    private var lastStep = 0.0
    /// The running frame interval (`CrossFraming.typicalStep`).
    private var typical = 1.0 / 60
    mutating func reset(_ view: CrossBox? = nil) {
        if let view { viewport = view }
        shot = CrossFraming.whole(viewport); velocity = CrossFraming.Motion(); settle()
    }
    /// Continue from `next` in the new `view` (CrossFraming.carry): no jump when the court's room changes.
    mutating func carry(_ next: CrossShot, _ view: CrossBox) { viewport = view; shot = next; velocity = CrossFraming.Motion(); settle() }
    /// The picture is still (no speed carried into the next move).
    private mutating func settle() { previous = shot; lastStep = 0 }
    /// One frame: ease toward `target` (nil = whole table) while `must` stays visible. While a finger is down (`holding`) the
    /// picture stays still under it and moves only as far as `must` requires.
    mutating func update(_ dt: Double, view v: CrossBox, target: CrossShot?, must: CrossBox?, margin: Double, holding: Bool = false,
                         quick: Bool = false, guarded: [CrossBox] = [], keepOut: [CrossBox] = []) {
        if v != viewport { viewport = v; if shot.zoom == 1 { shot = CrossFraming.whole(v); settle() } }
        clock += min(0.1, max(0, dt))
        // Android 7a00c49 (v36 final QA): a long frame (a hitch) moves the picture by one usual frame's worth at most, never a big
        // step.
        let h = CrossFraming.cameraStep(dt, typical)
        typical = CrossFraming.typicalStep(typical, min(0.1, max(0, dt)))
        // v36 QA (motion sickness): hysteresis, then a spring that starts and stops every move gently; the hard rule (must) comes
        // next, so the sender and the ball are never hidden, and last the motion limit (CrossFraming.smooth): no point on screen
        // moves or speeds up faster than a set pace, so nothing jumps, and the hard rule's moves start and end gently too.
        // Landscape strip: the sender and the user are never framed under it.
        let aim = target ?? CrossFraming.whole(v)
        let goal = CrossFraming.clearOf(quick ? aim : CrossFraming.hold(shot, aim, clock - zoomedOutAt), v, guarded, keepOut)
        var eased = shot, motion = CrossFraming.Motion()
        if !holding { (eased, motion) = CrossFraming.glide(shot, velocity, goal, h, quick: quick) }
        func ruled(_ s: CrossShot) -> CrossShot { CrossFraming.clearOf(CrossFraming.contain(s, v, must, margin), v, guarded, keepOut) }
        let proposed = ruled(eased)
        let rest = ruled(holding ? shot : goal)
        let next = CrossFraming.limit(shot, CrossFraming.smooth(previous, shot, proposed, rest, h, lastStep, v), h, v)
        // After the hard rule or the motion limit moved the picture, the spring goes on from that real speed, but never keeps a
        // speed away from its goal.
        func toward(_ speed: Double, _ from: Double, _ to: Double) -> Double { speed * (to - from) > 0 ? speed : 0 }
        if next == eased || h == 0 { velocity = motion }
        else {
            velocity = CrossFraming.Motion(zoom: toward((next.zoom - shot.zoom) / h, next.zoom, goal.zoom),
                                           x: toward((next.focusX - shot.focusX) / h, next.focusX, goal.focusX),
                                           y: toward((next.focusY - shot.focusY) / h, next.focusY, goal.focusY))
        }
        if next.zoom < shot.zoom - CrossCamera.zoomOutStep { zoomedOutAt = clock }
        previous = shot; lastStep = h
        shot = next
    }
    /// A frame whose zoom falls by more than this counts as zooming out (for the hysteresis).
    static let zoomOutStep = 0.0008
    /// Base (camera-free) view point → painted view point.
    func painted(_ p: CGPoint) -> CGPoint { CrossCamera.painted(p, shot, viewport) }
    func painted(_ r: CGRect) -> CGRect {
        let a = painted(CGPoint(x: r.minX, y: r.minY)), b = painted(CGPoint(x: r.maxX, y: r.maxY))
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
    }
    /// Painted view point → base view point, with the current transform.
    func base(_ p: CGPoint) -> CGPoint { CrossCamera.base(p, shot, viewport) }
    /// Freeze the touch mapping for one gesture (the picture may still move).
    mutating func beginGesture() { gesture = (shot, viewport) }
    mutating func endGesture() { gesture = nil }
    /// A touch (painted view point) → base view point, with the transform of the gesture's first touch.
    func touch(_ p: CGPoint) -> CGPoint { gesture.map { CrossCamera.base(p, $0.shot, $0.viewport) } ?? base(p) }
    /// The visible part of the base layout.
    func window() -> CrossBox { shot.window(viewport) }
    private static func painted(_ p: CGPoint, _ s: CrossShot, _ v: CrossBox) -> CGPoint {
        CGPoint(x: s.screenX(Double(p.x), v), y: s.screenY(Double(p.y), v))
    }
    private static func base(_ p: CGPoint, _ s: CrossShot, _ v: CrossBox) -> CGPoint {
        let z = s.zoom > 0 ? s.zoom : 1
        return CGPoint(x: (Double(p.x) - v.centerX) / z + s.focusX, y: (Double(p.y) - v.centerY) / z + s.focusY)
    }
}

/// Android `ScoreCardNames` (84008a8, lead QA 1206): a score card shows the whole name ("Flare בנצנוץ", not "Flare בנצ…"): its
/// size goes from the full size down to the smallest in `step`s until it `fits`; only a name that is still too long there is cut
/// with "…" by the caller.
enum CrossScoreCardNames {
    static func size(_ full: Double, _ smallest: Double, step: Double = 0.5, fits: (Double) -> Bool) -> Double {
        var size = full
        while size > smallest && !fits(size) { size = max(smallest, size - step) }
        return size
    }
}

/// Android `FootworkDrag` (2039041, 0a88c47; v36 QA, classic and cross games): one drag reaches the whole footwork range without
/// making normal control jumpy. While the screen has room the finger moves the player 1:1 (`unit` points per footwork unit);
/// toward a side without room for the rest of the range (the finger would leave the screen first) the gain grows just enough
/// that the screen edge (inset `edgeInset`) reaches the range's end, at most `maxGain`. The mapping is continuous at the start.
final class MPFootworkDrag {
    private var anchor = 0.0, downX = 0.0, unit = 1.0
    private var toLeft = 1.0, toRight = 1.0
    private var low = 0.0, high = 1.0
    /// `anchor`: the player's footwork value at finger-down; `downX`: the finger's x; `edgeLeft`/`edgeRight`: the usable screen
    /// edges (in the same points as x); `low`…`high`: the footwork range.
    func start(_ anchor: Double, _ downX: Double, _ unit: Double, _ edgeLeft: Double, _ edgeRight: Double, _ low: Double, _ high: Double) {
        self.anchor = min(high, max(low, anchor)); self.downX = downX; self.unit = max(unit, 1)
        self.low = low; self.high = high
        toLeft = MPFootworkDrag.gain((self.anchor - low) * self.unit, downX - edgeLeft)
        toRight = MPFootworkDrag.gain((high - self.anchor) * self.unit, edgeRight - downX)
    }
    /// The footwork value for the finger at `x`.
    func at(_ x: Double) -> Double {
        let moved = (x - downX) / unit
        return min(high, max(low, anchor + moved * (moved < 0 ? toLeft : toRight)))
    }
    static func gain(_ need: Double, _ room: Double) -> Double {
        if need <= 0 { return 1 }
        if room <= 1 { return maxGain }
        return min(maxGain, max(1, need / room))
    }
    var gains: (Double, Double) { (toLeft, toRight) }
    static let maxGain = 3.0
    static let edgeInset = 24.0
}
