import Foundation

// AndroidKit additions for the Triple Shot round-F world port (Android b0a04a9): android.graphics.Camera, which
// view/ShootingControlsDemoView uses to tilt its phone. A new file so the shared AndroidKit files stay untouched
// (precedent: AKitAdditionsB.swift, AKitAdditionsD.swift).

/**
 * android.graphics.Camera: Skia's Sk3DView with its default SkCamera3D (the eye 576 px, "8 inches", in front of the
 * canvas, looking along +z, up = -y). `rotateX` / `rotateY` / `rotateZ` / `translate` pre-concatenate onto the
 * current 3D matrix (Sk3DView::rotateX = preConcat(SkM44::Rotate({1, 0, 0}, rad)), rotateY about {0, -1, 0},
 * rotateZ about {0, 0, 1}); `save` / `restore` push and pop it; `getMatrix` projects the unit patch (origin, u = (1, 0,
 * 0), v = (0, -1, 0)) through the camera exactly as SkCamera3D::patchToMatrix does, giving a 2D matrix with
 * perspective. All in Float like SkScalar.
 */
final class ACamera {
    /// Row-major 4x4 (SkM44 element order m(row, col) = m[row * 4 + col]).
    private var matrix: [Float] = ACamera.identity
    private var stack: [[Float]] = []
    private static let identity: [Float] = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
    /// SkCamera3D::reset: fLocation = (0, 0, -576); the observer at the same distance.
    private static let LOCATION_Z: Float = -576

    init() {}

    func save() { stack.append(matrix) }

    func restore() {
        // Sk3DView::restore: SkASSERT(fRec != &fInitialRec); a pop of an empty stack keeps the matrix.
        if let top = stack.popLast() { matrix = top }
    }

    func translate(_ x: Float, _ y: Float, _ z: Float) {
        preConcat([1, 0, 0, x, 0, 1, 0, y, 0, 0, 1, z, 0, 0, 0, 1])
    }

    func rotateX(_ deg: Float) { rotate(1, 0, 0, deg) }
    func rotateY(_ deg: Float) { rotate(0, -1, 0, deg) }
    func rotateZ(_ deg: Float) { rotate(0, 0, 1, deg) }

    /// SkM44::Rotate(axis, radians) -> setRotateUnitSinCos (the axis is already a unit vector here).
    private func rotate(_ x: Float, _ y: Float, _ z: Float, _ deg: Float) {
        let radians: Float = deg * Float.pi / 180
        let s: Float = sin(radians)
        let c: Float = cos(radians)
        let t: Float = 1 - c
        preConcat([t * x * x + c, t * x * y - s * z, t * x * z + s * y, 0,
                   t * x * y + s * z, t * y * y + c, t * y * z - s * x, 0,
                   t * x * z - s * y, t * y * z + s * x, t * z * z + c, 0,
                   0, 0, 0, 1])
    }

    private func preConcat(_ b: [Float]) {
        let a = matrix
        var out = [Float](repeating: 0, count: 16)
        for r in 0..<4 {
            for col in 0..<4 {
                var sum: Float = 0
                for k in 0..<4 { sum += a[r * 4 + k] * b[k * 4 + col] }
                out[r * 4 + col] = sum
            }
        }
        matrix = out
    }

    /// Sk3DView::getMatrix: SkPatch3D (u, v, origin) transformed by the 3D matrix, then SkCamera3D::patchToMatrix.
    func getMatrix(_ out: AMatrix) {
        let m = matrix
        // mapVector (no translation) of u = (1, 0, 0) and v = (0, -1, 0); mapPoint of the origin.
        let ux = m[0], uy = m[4], uz = m[8]
        let vx = -m[1], vy = -m[5], vz = -m[9]
        let ox = m[3], oy = m[7], oz = m[11]
        // fOrientation of the default camera: rows (576, 0, 0), (0, -576, 0), (0, 0, 1).
        let dx = ox, dy = oy, dz = oz - ACamera.LOCATION_Z
        let dot: Float = dz
        let k: Float = -ACamera.LOCATION_Z
        out.setValues([
            (ux * k) / dot, (vx * k) / dot, (dx * k) / dot,
            (uy * -k) / dot, (vy * -k) / dot, (dy * -k) / dot,
            uz / dot, vz / dot, 1
        ])
    }
}
