import Foundation

// Android cross/TableOcclusion.kt (MinikCrossPong 7a00c49, landscape frame pacing; final state 1600b08).

/// v36 final QA (landscape frame pacing on the Pixel 3): the table as convex pieces (its arms, and the 3-player table's round
/// hub), so a player standing behind the table is cut by a few simple convex shapes instead of the whole table's outline. On
/// Android that moved a per-player, per-frame CPU mask onto the GPU. On iOS the body's crop masks are built once per layout and
/// drawn by SpriteKit on the GPU; what ran per frame on the CPU was the boolean operation that builds the upper body's (and the
/// far player's traced hands') mask from the whole table outline with its stroked rim. CrossScene now builds that mask from the
/// one convex piece near the body (a few straight edges), and uses the whole outline only where two pieces meet.
///
/// Pure math, as on Android. A polygon is a convex polygon as x0, y0, x1, y1, ... in view coordinates (y down).
enum TableOcclusion {
    /// `poly` grown outward by `by` on every side, with mitred corners: an arm with its rim stroked around it (the rim's round
    /// corners lie inside the mitred ones, at most about 0.4 `by` away at a right angle).
    static func outset(_ poly: [Double], _ by: Double) -> [Double] {
        let n = poly.count / 2
        if n < 3 || by == 0 { return poly }
        let sign: Double = area(poly) >= 0 ? 1 : -1
        var out = [Double](repeating: 0, count: poly.count)
        for i in 0..<n {
            let a = (i + n - 1) % n, c = (i + 1) % n
            let n1 = normal(poly, a, i, sign), n2 = normal(poly, i, c, sign)
            // The corner where the two moved edges meet: along the sum of the normals, as far as both edges moved by.
            let k = by / max(1 + n1.x * n2.x + n1.y * n2.y, 0.05)
            out[2 * i] = poly[2 * i] + (n1.x + n2.x) * k
            out[2 * i + 1] = poly[2 * i + 1] + (n1.y + n2.y) * k
        }
        return out
    }

    /// The part of convex `poly` at or below the line y = `y` (a larger y is lower on screen); empty when none is.
    static func below(_ poly: [Double], _ y: Double) -> [Double] {
        let n = poly.count / 2
        var out: [Double] = []
        out.reserveCapacity(poly.count + 4)
        for i in 0..<n {
            let j = (i + 1) % n
            let ax = poly[2 * i], ay = poly[2 * i + 1], bx = poly[2 * j], by = poly[2 * j + 1]
            let aIn = ay >= y, bIn = by >= y
            if aIn { out.append(ax); out.append(ay) }
            if aIn != bIn {
                let t = (y - ay) / (by - ay)
                out.append(ax + (bx - ax) * t); out.append(y)
            }
        }
        return out.count >= 6 ? out : []
    }

    /// iOS: the part of convex `poly` at or above the line y = `y` (`below` mirrored vertically): the table in front of a side
    /// player's upper body.
    static func above(_ poly: [Double], _ y: Double) -> [Double] {
        var flipped = poly
        for i in 0..<(poly.count / 2) { flipped[2 * i + 1] = -poly[2 * i + 1] }
        var cut = below(flipped, -y)
        for i in 0..<(cut.count / 2) { cut[2 * i + 1] = -cut[2 * i + 1] }
        return cut
    }

    /// left, top, right, bottom of `poly`.
    static func bounds(_ poly: [Double]) -> [Double] {
        var l = Double.greatestFiniteMagnitude, t = Double.greatestFiniteMagnitude
        var r = -Double.greatestFiniteMagnitude, b = -Double.greatestFiniteMagnitude
        for i in 0..<(poly.count / 2) {
            let x = poly[2 * i], y = poly[2 * i + 1]
            if x < l { l = x }
            if x > r { r = x }
            if y < t { t = y }
            if y > b { b = y }
        }
        return [l, t, r, b]
    }

    /// True when `poly`'s bounding box overlaps the box `l`, `t`, `r`, `b` (a piece that may cover part of it).
    static func reaches(_ poly: [Double], _ l: Double, _ t: Double, _ r: Double, _ b: Double) -> Bool {
        if poly.count < 6 { return false }
        let box = bounds(poly)
        return box[0] < r && box[2] > l && box[1] < b && box[3] > t
    }

    private static func area(_ poly: [Double]) -> Double {
        var s = 0.0
        let n = poly.count / 2
        for i in 0..<n {
            let j = (i + 1) % n
            s += poly[2 * i] * poly[2 * j + 1] - poly[2 * j] * poly[2 * i + 1]
        }
        return s / 2
    }

    /// The outward unit normal of the edge from vertex `a` to vertex `b`.
    private static func normal(_ poly: [Double], _ a: Int, _ b: Int, _ sign: Double) -> (x: Double, y: Double) {
        let dx = poly[2 * b] - poly[2 * a], dy = poly[2 * b + 1] - poly[2 * a + 1]
        let len = max(hypot(dx, dy), 1e-6)
        return (sign * dy / len, -sign * dx / len)
    }
}
