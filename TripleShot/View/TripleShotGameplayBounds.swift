import Foundation

// Port of view/TripleShotGameplayBounds.kt (Android fea74ed; 1dd9986: the pole depth is ReboundPhysics.POLE_BEHIND_RIM),
// statement by statement: ScreenBox and
// TripleShotGameplayBounds. The Kotlin `object` is a Swift enum with static members; the Kotlin parameter names are
// the labels (DESIGN 2.1), with the Kotlin positional call form beside them. `data class ScreenBox` is a struct.
// `Pair<Float, Float>?` (a projected point) is the port's `(first: Float, second: Float)?` (TripleShotWorldMath.project,
// TripleShotGpuWorldView.project). kotlin.math.min/max on Float are kmin/kmax (Math.min/max semantics).

/** A rectangle in view pixels. Plain floats, so JVM tests need no Android classes. */
struct ScreenBox: Hashable {
    var left: Float
    var top: Float
    var right: Float
    var bottom: Float

    init(left: Float, top: Float, right: Float, bottom: Float) {
        self.left = left
        self.top = top
        self.right = right
        self.bottom = bottom
    }

    /// Kotlin positional constructor form `ScreenBox(left, top, right, bottom)`.
    init(_ left: Float, _ top: Float, _ right: Float, _ bottom: Float) {
        self.init(left: left, top: top, right: right, bottom: bottom)
    }

    var width: Float { return right - left }
    var height: Float { return bottom - top }

    func union(other: ScreenBox) -> ScreenBox {
        return ScreenBox(kmin(left, other.left), kmin(top, other.top), kmax(right, other.right), kmax(bottom, other.bottom))
    }

    /// Kotlin positional call form `union(other)`.
    func union(_ other: ScreenBox) -> ScreenBox {
        return union(other: other)
    }
}

/**
 * The part of the screen a shot needs to stay visible: every player sprite, the basket (backboard, rim, net and
 * stand), the ball, the aim marker and arc guide, and the answer spots. The backboard top gets [ARC_HEADROOM_M]
 * more because the ball's arc rises to about the top of the board on a normal shot.
 *
 * It only reads the frame that was drawn; it never moves the camera or anything in the world. Teaching panels use
 * it to stay off the action.
 */
enum TripleShotGameplayBounds {
    /** Metres above the backboard top kept clear for the rising ball. */
    static let ARC_HEADROOM_M: Float = 1.0

    // Basket mesh measurements (TripleShotBasketMeshes): board top, half width, board/pole depth, stand base.
    private static let BOARD_TOP_M: Float = 4.6
    private static let BOARD_HALF_WIDTH_M: Float = 1.3
    private static let BOARD_DEPTH_M: Float = 0.67
    private static let POLE_DEPTH_M: Float = ReboundPhysics.POLE_BEHIND_RIM
    private static let BASE_HALF_WIDTH_M: Float = 0.5
    private static let BASE_HALF_DEPTH_M: Float = 0.6
    private static let RIM_RADIUS_M: Float = 0.55
    private static let NET_LENGTH_M: Float = 0.8
    /** Name labels are drawn this far above an actor's feet. */
    private static let LABEL_HEIGHT_M: Float = 2.9
    /** Used when an actor's sprite has not been uploaded yet (same height the camera keeps in frame). */
    private static let ACTOR_HEIGHT_M: Float = 2.5

    /**
     * @param project world point to view pixels, or null when it is behind the camera
     * @param actorBox an actor's drawn sprite box, or null when its sprite is not ready
     * @param markerPadPx room around an answer-spot point for its ring and letter
     * @param ballPadPx room around the ball centre
     */
    static func of(
        scene: TripleShotWorldSnapshot,
        project: (CourtPoint) -> (first: Float, second: Float)?,
        actorBox: (TripleShotWorldActor) -> ScreenBox?,
        markerPadPx: Float,
        ballPadPx: Float
    ) -> ScreenBox? {
        // Kotlin's local `addBox` / `add` (which close over `box` and `project`) are the static helpers below, which
        // take `box` and `project` as arguments (a Swift local function may not capture a non-escaping closure).
        var box: ScreenBox? = nil

        for actor in scene.actors {
            let p = actor.position
            if let drawn = actorBox(actor) {
                box = addBox(box, drawn)
            } else {
                box = add(box, project, p)
                box = add(box, project, CourtPoint(p.x, p.y + ACTOR_HEIGHT_M, p.z))
            }
            if !actor.label.isEmpty { box = add(box, project, CourtPoint(p.x, p.y + LABEL_HEIGHT_M, p.z), markerPadPx) }
        }

        if let hoop = scene.hoops.getOrNull(scene.activeHoopIndex) ?? scene.hoops.first {
            // Same side rule as the basket mesh: a single basket's board stands behind the rim.
            let side: Float = (scene.hoops.count > 1 && hoop.z > 0) ? 1 : -1
            let boardZ = hoop.z + side * BOARD_DEPTH_M
            let poleZ = hoop.z + side * POLE_DEPTH_M
            for dx in [-BOARD_HALF_WIDTH_M, BOARD_HALF_WIDTH_M] {
                box = add(box, project, CourtPoint(hoop.x + dx, BOARD_TOP_M + ARC_HEADROOM_M, boardZ))
                box = add(box, project, CourtPoint(hoop.x + dx, hoop.y - NET_LENGTH_M, hoop.z - side * RIM_RADIUS_M))
            }
            for dx in [-BASE_HALF_WIDTH_M, BASE_HALF_WIDTH_M] {
                for dz in [-BASE_HALF_DEPTH_M, BASE_HALF_DEPTH_M] {
                    box = add(box, project, CourtPoint(hoop.x + dx, 0, poleZ + dz))
                }
            }
        }

        for ball in scene.balls { box = add(box, project, ball.position, ballPadPx) }
        for guide in scene.guides { box = add(box, project, guide) }
        for marker in scene.markers { box = add(box, project, marker.position, markerPadPx) }
        return box
    }

    /// Kotlin local `fun addBox(b)`: `box = box?.union(b) ?: b`.
    private static func addBox(_ box: ScreenBox?, _ b: ScreenBox) -> ScreenBox {
        return box?.union(other: b) ?? b
    }

    /// Kotlin local `fun add(p, pad = 0f)`: the projected point with `pad` around it, when it projects.
    private static func add(
        _ box: ScreenBox?,
        _ project: (CourtPoint) -> (first: Float, second: Float)?,
        _ p: CourtPoint,
        _ pad: Float = 0
    ) -> ScreenBox? {
        guard let projected = project(p) else { return box }
        let x = projected.first
        let y = projected.second
        return addBox(box, ScreenBox(x - pad, y - pad, x + pad, y + pad))
    }

    /// Kotlin positional call form `of(scene, project, actorBox, markerPadPx, ballPadPx)`.
    static func of(
        _ scene: TripleShotWorldSnapshot,
        _ project: (CourtPoint) -> (first: Float, second: Float)?,
        _ actorBox: (TripleShotWorldActor) -> ScreenBox?,
        _ markerPadPx: Float,
        _ ballPadPx: Float
    ) -> ScreenBox? {
        return of(scene: scene, project: project, actorBox: actorBox, markerPadPx: markerPadPx, ballPadPx: ballPadPx)
    }
}
