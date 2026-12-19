import Foundation

// Port of game/ReboundPhysics.kt (Android 6b21d6b; new in a3f8ec2, tuned by 7dcf388; 1dd9986: the pole stands behind
// the end line, POLE_BEHIND_RIM 2.6 m; d01feaf: the grab height follows the player's real height), statement by
// statement.
// - Kotlin `object ReboundPhysics` -> an enum with static members. `data class Vec3 / Basket / Contact` -> Hashable
//   structs (Basket's body properties are derived from its two constructor properties, so the synthesized equality is
//   the data-class equality); `class Ball / Path / MissPlan` -> final classes. Kotlin `private` members stay private
//   (one file, no split class).
// - Every function has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin
//   defaults; `planMiss` also has the Kotlin named-argument form `planMiss(basket, from, flightS, layup: ...) { ... }`.
//   `advance(..., onContact)` takes an optional closure, so a trailing closure works as in Kotlin.
// - Numbers: Float maths in the Kotlin operation order; kotlin.math sqrt/sin/cos on Float go through ksqrt/ksin/kcos
//   (computed in Double like the JVM); kotlin.math min/max on Float are kmin/kmax (java.lang.Math); `PI.toFloat()` is
//   PI_F; `for (k in 0 until n)` with a possibly negative n is kuntil.
// - Static members of the enum are written `ReboundPhysics.X` inside the nested types.

/**
 * The ball after a shot misses (owner, 2026-12-01: "rebounds should obey physics, bounce from the basket, then
 * land on the floor and keep bouncing").
 *
 * Everything is in the 3D world's metres: x sideways, y up, z depth toward the camera. The ball flies under
 * gravity, bounces off the rim, the backboard, the pole and the floor with real energy loss, then rolls and
 * stops. The views only draw [Path] samples, move players to [Path.interceptPoint] and play sounds for
 * [Contact]s. Pure maths, no Android.
 */
enum ReboundPhysics {
    static let GRAVITY: Float = TeamShotPlanner.GRAVITY

    /** The ball as the 3D world draws it (TripleShotPremiumRenderer: a billboard of radius 0.26 m). */
    static let BALL_RADIUS: Float = 0.26

    /** A basketball keeps about 0.75-0.8 of its vertical speed when it bounces on a wooden floor. */
    static let FLOOR_RESTITUTION: Float = 0.78
    /** Share of the speed along the floor kept at each bounce (the floor grips the ball for a moment). */
    static let FLOOR_BOUNCE_KEEP: Float = 0.7
    /** Below this vertical speed (m/s) the ball stops bouncing and rolls. */
    static let MIN_BOUNCE_SPEED: Float = 0.55
    /** A rolling ball slows down by this much every second (m/s²). */
    static let ROLL_DECELERATION: Float = 1.2
    /** Below this speed (m/s) a rolling ball has stopped. */
    static let REST_SPEED: Float = 0.04

    /** The steel rim gives back a bit more than half of the speed into it; the glass a bit more. */
    static let RIM_RESTITUTION: Float = 0.55
    static let BOARD_RESTITUTION: Float = 0.62
    static let POLE_RESTITUTION: Float = 0.45
    /** Share of the speed along the surface kept at a contact (friction and spin): the thin rim grips more. */
    static let RIM_KEEP: Float = 0.7
    static let BOARD_KEEP: Float = 0.8

    // The basket exactly as TripleShotBasketMeshes builds it.
    static let RIM_RADIUS: Float = 0.55
    static let RIM_TUBE: Float = 0.045
    /** Centre of the 0.10 m thick board, behind the middle of the rim. */
    static let BOARD_BEHIND_RIM: Float = 0.67
    static let BOARD_HALF_THICKNESS: Float = 0.05
    static let BOARD_HALF_WIDTH: Float = 1.305
    static let BOARD_BOTTOM: Float = 3.04
    static let BOARD_TOP: Float = 4.60
    /**
     * The pole stands behind the end line (owner 2026-12-03: "the pole and padding behind the end line"): the team
     * end line is 1.63 m behind the middle of the ring (TeamCourtFloor), and the 1.2 m deep base starts 0.37 m behind it.
     */
    static let POLE_BEHIND_RIM: Float = 2.6
    static let POLE_HALF_WIDTH: Float = 0.17
    static let POLE_TOP: Float = 3.75
    static let BASE_HALF_WIDTH: Float = 0.475
    static let BASE_HALF_DEPTH: Float = 0.60
    static let BASE_HEIGHT: Float = 0.36

    /**
     * A player of BasketballRatings.REFERENCE_HEIGHT_M takes the ball with the hands up to this height (ball centre),
     * plus the height of a jump. A taller or shorter player reaches in proportion ([reachFor], owner 2026-12-03).
     */
    static let REACH_HEIGHT_M: Float = 2.4

    /** The standing grab height (ball centre, world metres) of a player [heightM] tall (real metres). */
    static func reachFor(heightM: Float) -> Float { return PlayerBody.forHeight(referenceM: REACH_HEIGHT_M, heightM: heightM) }

    /// Kotlin positional call form `ReboundPhysics.reachFor(heightM)`.
    static func reachFor(_ heightM: Float) -> Float { return reachFor(heightM: heightM) }
    /** ...when the ball is this close to the player's feet on the floor. */
    static let GRAB_RADIUS_M: Float = 0.95

    /** Simulation step and drawing samples. */
    static let STEP_S: Float = Float(1) / Float(240)
    static let SAMPLE_S: Float = Float(1) / Float(60)
    static let MAX_SECONDS: Float = 9

    struct Vec3: Hashable, CustomStringConvertible {
        let x: Float
        let y: Float
        let z: Float

        init(x: Float, y: Float, z: Float) {
            self.x = x
            self.y = y
            self.z = z
        }

        /// Kotlin positional constructor `Vec3(x, y, z)`.
        init(_ x: Float, _ y: Float, _ z: Float) {
            self.init(x: x, y: y, z: z)
        }

        static func + (a: Vec3, o: Vec3) -> Vec3 { return Vec3(a.x + o.x, a.y + o.y, a.z + o.z) }
        static func - (a: Vec3, o: Vec3) -> Vec3 { return Vec3(a.x - o.x, a.y - o.y, a.z - o.z) }
        static func * (a: Vec3, s: Float) -> Vec3 { return Vec3(a.x * s, a.y * s, a.z * s) }

        /// Kotlin `plus` / `minus` / `times` called by name.
        func plus(_ o: Vec3) -> Vec3 { return self + o }
        func minus(_ o: Vec3) -> Vec3 { return self - o }
        func times(_ s: Float) -> Vec3 { return self * s }

        func dot(_ o: Vec3) -> Float { return x * o.x + y * o.y + z * o.z }
        func length() -> Float { return ksqrt(x * x + y * y + z * z) }
        func horizontalLength() -> Float { return ksqrt(x * x + z * z) }

        /// Kotlin data-class `toString()` (Java Float formatting).
        var description: String {
            return "Vec3(x=\(javaString(x)), y=\(javaString(y)), z=\(javaString(z)))"
        }
    }

    /**
     * One basket: [rim] is the middle of the rim ring, [towardCourtZ] is +1 when the court lies at larger z than
     * the backboard (the far/top basket and the 1-on-1 basket) and -1 for the near/bottom basket.
     */
    struct Basket: Hashable {
        let rim: Vec3
        let towardCourtZ: Float
        let boardCentre: Vec3
        let boardHalf: Vec3
        let poleCentre: Vec3
        let poleHalf: Vec3
        let baseCentre: Vec3
        let baseHalf: Vec3
        /** Where the middle of the ball is when it touches the glass from the court side. */
        let boardTouchZ: Float

        init(rim: Vec3, towardCourtZ: Float) {
            self.rim = rim
            self.towardCourtZ = towardCourtZ
            boardCentre = Vec3(rim.x, (ReboundPhysics.BOARD_BOTTOM + ReboundPhysics.BOARD_TOP) / 2,
                               rim.z - towardCourtZ * ReboundPhysics.BOARD_BEHIND_RIM)
            boardHalf = Vec3(ReboundPhysics.BOARD_HALF_WIDTH, (ReboundPhysics.BOARD_TOP - ReboundPhysics.BOARD_BOTTOM) / 2,
                             ReboundPhysics.BOARD_HALF_THICKNESS)
            poleCentre = Vec3(rim.x, ReboundPhysics.POLE_TOP / 2, rim.z - towardCourtZ * ReboundPhysics.POLE_BEHIND_RIM)
            poleHalf = Vec3(ReboundPhysics.POLE_HALF_WIDTH, ReboundPhysics.POLE_TOP / 2, ReboundPhysics.POLE_HALF_WIDTH)
            baseCentre = Vec3(rim.x, ReboundPhysics.BASE_HEIGHT / 2, rim.z - towardCourtZ * ReboundPhysics.POLE_BEHIND_RIM)
            baseHalf = Vec3(ReboundPhysics.BASE_HALF_WIDTH, ReboundPhysics.BASE_HEIGHT / 2, ReboundPhysics.BASE_HALF_DEPTH)
            boardTouchZ = rim.z - towardCourtZ *
                (ReboundPhysics.BOARD_BEHIND_RIM - ReboundPhysics.BOARD_HALF_THICKNESS - ReboundPhysics.BALL_RADIUS)
        }

        /// Kotlin positional constructor `Basket(rim, towardCourtZ)`.
        init(_ rim: Vec3, _ towardCourtZ: Float) {
            self.init(rim: rim, towardCourtZ: towardCourtZ)
        }
    }

    enum Surface: String, KotlinEnum {
        case RIM
        case BOARD
        case POLE
        case FLOOR
    }

    /** The ball touched [surface] at [timeS] after the start of the path, moving into it at [speed] m/s. */
    struct Contact: Hashable {
        let timeS: Float
        let surface: Surface
        let position: Vec3
        let speed: Float

        init(timeS: Float, surface: Surface, position: Vec3, speed: Float) {
            self.timeS = timeS
            self.surface = surface
            self.position = position
            self.speed = speed
        }

        /// Kotlin positional constructor `Contact(timeS, surface, position, speed)`.
        init(_ timeS: Float, _ surface: Surface, _ position: Vec3, _ speed: Float) {
            self.init(timeS: timeS, surface: surface, position: position, speed: speed)
        }
    }

    /** A ball being simulated. [rolling]: on the floor, no longer bouncing. */
    final class Ball {
        var position: Vec3
        var velocity: Vec3
        var rolling = false
        /** The middle of the ball went down through the rim ring (would count as a basket). */
        var droppedThroughRim = false

        init(position: Vec3, velocity: Vec3) {
            self.position = position
            self.velocity = velocity
        }

        /// Kotlin positional constructor `Ball(position, velocity)`.
        convenience init(_ position: Vec3, _ velocity: Vec3) {
            self.init(position: position, velocity: velocity)
        }
    }

    /**
     * Moves [ball] on by [seconds] (in [STEP_S] steps). Every contact is passed to [onContact] with its time
     * ([startS] + the time inside this call).
     */
    static func advance(ball: Ball, basket: Basket?, seconds: Float, startS: Float = 0, onContact: ((Contact) -> Void)? = nil) {
        var done: Float = 0
        while done < seconds - 1e-6 {
            let dt = kmin(STEP_S, seconds - done)
            step(ball, basket, dt, startS + done + dt, onContact)
            done += dt
        }
    }

    /// Kotlin positional call form `ReboundPhysics.advance(ball, basket, seconds, startS) { ... }`.
    static func advance(_ ball: Ball, _ basket: Basket?, _ seconds: Float, _ startS: Float = 0,
                        _ onContact: ((Contact) -> Void)? = nil) {
        advance(ball: ball, basket: basket, seconds: seconds, startS: startS, onContact: onContact)
    }

    private static func step(_ ball: Ball, _ basket: Basket?, _ dt: Float, _ timeS: Float, _ onContact: ((Contact) -> Void)?) {
        let previous = ball.position
        var v = ball.velocity
        if !ball.rolling { v = Vec3(v.x, v.y - GRAVITY * dt, v.z) }
        var p = previous + v * dt

        if let basket = basket {
            if let rim = collideRim(p, v, basket) {
                if rim.speed > 0 { onContact?(Contact(timeS, Surface.RIM, rim.position, rim.speed)) }
                p = rim.position; v = rim.velocity
            }
            if let board = collideBox(p, v, basket.boardCentre, basket.boardHalf, BOARD_RESTITUTION, BOARD_KEEP) {
                if board.speed > 0 { onContact?(Contact(timeS, Surface.BOARD, board.position, board.speed)) }
                p = board.position; v = board.velocity
            }
            if let pole = collideBox(p, v, basket.poleCentre, basket.poleHalf, POLE_RESTITUTION, BOARD_KEEP) {
                if pole.speed > 0 { onContact?(Contact(timeS, Surface.POLE, pole.position, pole.speed)) }
                p = pole.position; v = pole.velocity
            }
            if let base = collideBox(p, v, basket.baseCentre, basket.baseHalf, POLE_RESTITUTION, BOARD_KEEP) {
                if base.speed > 0 { onContact?(Contact(timeS, Surface.POLE, base.position, base.speed)) }
                p = base.position; v = base.velocity
            }
            let crossedRimPlane = previous.y >= basket.rim.y && p.y < basket.rim.y
            if crossedRimPlane && horizontalDistance(p, basket.rim) < RIM_RADIUS { ball.droppedThroughRim = true }
        }

        if p.y <= BALL_RADIUS {
            p = Vec3(p.x, BALL_RADIUS, p.z)
            if !ball.rolling && v.y < 0 {
                let impact = -v.y
                if impact > MIN_BOUNCE_SPEED {
                    v = Vec3(v.x * FLOOR_BOUNCE_KEEP, impact * FLOOR_RESTITUTION, v.z * FLOOR_BOUNCE_KEEP)
                } else {
                    v = Vec3(v.x, 0, v.z)
                    ball.rolling = true
                }
                onContact?(Contact(timeS, Surface.FLOOR, p, impact))
            }
        }
        if ball.rolling {
            let speed = v.horizontalLength()
            let slower = kmax(0, speed - ROLL_DECELERATION * dt)
            v = speed > 1e-6 ? Vec3(v.x * slower / speed, 0, v.z * slower / speed) : Vec3(0, 0, 0)
            p = Vec3(p.x, BALL_RADIUS, p.z)
        }
        ball.position = p
        ball.velocity = v
    }

    private struct Hit {
        let position: Vec3
        let velocity: Vec3
        let speed: Float
    }

    /** The rim is a ring: the ball touches it when its middle is BALL_RADIUS + RIM_TUBE from the ring's circle. */
    private static func collideRim(_ p: Vec3, _ v: Vec3, _ basket: Basket) -> Hit? {
        let rim = basket.rim
        let dx = p.x - rim.x
        let dz = p.z - rim.z
        let h = ksqrt(dx * dx + dz * dz)
        let ux: Float = h > 1e-4 ? dx / h : 1
        let uz: Float = h > 1e-4 ? dz / h : 0
        let ring = Vec3(rim.x + ux * RIM_RADIUS, rim.y, rim.z + uz * RIM_RADIUS)
        let d = p - ring
        let distance = d.length()
        let touching = BALL_RADIUS + RIM_TUBE
        if distance >= touching { return nil }
        let n = distance > 1e-5 ? d * (1 / distance) : Vec3(0, 1, 0)
        let into = -v.dot(n)
        let out = into > 0 ? bounce(v, n, RIM_RESTITUTION, RIM_KEEP) : v
        return Hit(position: ring + n * touching, velocity: out, speed: kmax(0, into))
    }

    /** A box (the board, the pole, its base): the ball touches it when its middle is BALL_RADIUS from the box. */
    private static func collideBox(_ p: Vec3, _ v: Vec3, _ centre: Vec3, _ half: Vec3, _ restitution: Float, _ keep: Float) -> Hit? {
        let closest = Vec3(
            p.x.coerceIn(centre.x - half.x, centre.x + half.x),
            p.y.coerceIn(centre.y - half.y, centre.y + half.y),
            p.z.coerceIn(centre.z - half.z, centre.z + half.z)
        )
        let d = p - closest
        let distance = d.length()
        if distance >= BALL_RADIUS { return nil }
        let n: Vec3
        let outside: Vec3
        if distance > 1e-5 {
            n = d * (1 / distance)
            outside = closest + n * BALL_RADIUS
        } else {
            // The middle of the ball is inside the box: leave by the nearest face.
            let gapX = half.x - abs(p.x - centre.x)
            let gapY = half.y - abs(p.y - centre.y)
            let gapZ = half.z - abs(p.z - centre.z)
            if gapX <= gapY && gapX <= gapZ {
                let sx: Float = p.x >= centre.x ? 1 : -1
                n = Vec3(sx, 0, 0)
            } else if gapY <= gapZ {
                let sy: Float = p.y >= centre.y ? 1 : -1
                n = Vec3(0, sy, 0)
            } else {
                let sz: Float = p.z >= centre.z ? 1 : -1
                n = Vec3(0, 0, sz)
            }
            let ox: Float = n.x != 0 ? centre.x + n.x * (half.x + BALL_RADIUS) : p.x
            let oy: Float = n.y != 0 ? centre.y + n.y * (half.y + BALL_RADIUS) : p.y
            let oz: Float = n.z != 0 ? centre.z + n.z * (half.z + BALL_RADIUS) : p.z
            outside = Vec3(ox, oy, oz)
        }
        let into = -v.dot(n)
        let out = into > 0 ? bounce(v, n, restitution, keep) : v
        return Hit(position: outside, velocity: out, speed: kmax(0, into))
    }

    /** Speed into the surface (normal [n]) comes back times [restitution]; speed along it is kept times [keep]. */
    static func bounce(v: Vec3, n: Vec3, restitution: Float, keep: Float) -> Vec3 {
        let into = v.dot(n)
        if into >= 0 { return v }
        let normal = n * into
        let along = v - normal
        return along * keep - normal * restitution
    }

    /// Kotlin positional call form `ReboundPhysics.bounce(v, n, restitution, keep)`.
    static func bounce(_ v: Vec3, _ n: Vec3, _ restitution: Float, _ keep: Float) -> Vec3 {
        return bounce(v: v, n: n, restitution: restitution, keep: keep)
    }

    private static func horizontalDistance(_ a: Vec3, _ b: Vec3) -> Float {
        let dx = a.x - b.x
        let dz = a.z - b.z
        return ksqrt(dx * dx + dz * dz)
    }

    /**
     * The whole flight of a loose ball from [start] with [velocity], sampled every [SAMPLE_S] until it rests
     * (or [maxSeconds]). Deterministic: the same start always gives the same path.
     */
    static func simulate(start: Vec3, velocity: Vec3, basket: Basket?, maxSeconds: Float = ReboundPhysics.MAX_SECONDS) -> Path {
        let ball = Ball(start, velocity)
        var samples: [Float] = []
        var rolled: [Float] = []
        var contacts: [Contact] = []
        var distance: Float = 0
        var time: Float = 0
        func record() {
            samples.append(ball.position.x); samples.append(ball.position.y); samples.append(ball.position.z)
            rolled.append(distance)
        }
        record()
        while time < maxSeconds - 1e-6 {
            let before = ball.position
            advance(ball, basket, SAMPLE_S, time) { contacts.append($0) }
            time += SAMPLE_S
            distance += horizontalDistance(before, ball.position)
            record()
            if ball.rolling && ball.velocity.horizontalLength() < REST_SPEED { break }
        }
        return Path(samples, rolled, contacts, ball.droppedThroughRim)
    }

    /// Kotlin positional call form `ReboundPhysics.simulate(start, velocity, basket)` (and `maxSeconds`).
    static func simulate(_ start: Vec3, _ velocity: Vec3, _ basket: Basket?, _ maxSeconds: Float = ReboundPhysics.MAX_SECONDS) -> Path {
        return simulate(start: start, velocity: velocity, basket: basket, maxSeconds: maxSeconds)
    }

    /**
     * A simulated loose ball. [samples]: x, y, z every [SAMPLE_S]; [rolledM]: horizontal distance travelled so
     * far (for the spin of the drawn ball); [contacts] in time order; [droppedThroughRim]: the ball fell down
     * through the ring (a miss path must never do that).
     */
    final class Path {
        let samples: [Float]
        let rolledM: [Float]
        let contacts: [Contact]
        let droppedThroughRim: Bool

        init(samples: [Float], rolledM: [Float], contacts: [Contact], droppedThroughRim: Bool) {
            self.samples = samples
            self.rolledM = rolledM
            self.contacts = contacts
            self.droppedThroughRim = droppedThroughRim
        }

        /// Kotlin positional constructor `Path(samples, rolledM, contacts, droppedThroughRim)`.
        convenience init(_ samples: [Float], _ rolledM: [Float], _ contacts: [Contact], _ droppedThroughRim: Bool) {
            self.init(samples: samples, rolledM: rolledM, contacts: contacts, droppedThroughRim: droppedThroughRim)
        }

        var count: Int { return samples.count / 3 }
        var durationS: Float { return Float(count - 1) * ReboundPhysics.SAMPLE_S }

        func position(timeS: Float) -> Vec3 {
            let f = (timeS / ReboundPhysics.SAMPLE_S).coerceIn(0, Float(count - 1))
            let i = min(f.toInt(), max(0, count - 2))
            let t: Float = count < 2 ? 0 : (f - Float(i)).coerceIn(0, 1)
            let j = min(i + 1, count - 1)
            return Vec3(
                samples[i * 3] + (samples[j * 3] - samples[i * 3]) * t,
                samples[i * 3 + 1] + (samples[j * 3 + 1] - samples[i * 3 + 1]) * t,
                samples[i * 3 + 2] + (samples[j * 3 + 2] - samples[i * 3 + 2]) * t
            )
        }

        /// Kotlin positional call form `path.position(timeS)`.
        func position(_ timeS: Float) -> Vec3 { return position(timeS: timeS) }

        func velocity(timeS: Float) -> Vec3 {
            if timeS >= durationS { return Vec3(0, 0, 0) }
            let a = position(timeS: timeS)
            let b = position(timeS: timeS + ReboundPhysics.SAMPLE_S)
            return (b - a) * (1 / ReboundPhysics.SAMPLE_S)
        }

        /// Kotlin positional call form `path.velocity(timeS)`.
        func velocity(_ timeS: Float) -> Vec3 { return velocity(timeS: timeS) }

        func rolled(timeS: Float) -> Float {
            let f = (timeS / ReboundPhysics.SAMPLE_S).coerceIn(0, Float(count - 1))
            let i = min(f.toInt(), max(0, count - 2))
            let j = min(i + 1, count - 1)
            return rolledM[i] + (rolledM[j] - rolledM[i]) * (f - Float(i)).coerceIn(0, 1)
        }

        /// Kotlin positional call form `path.rolled(timeS)`.
        func rolled(_ timeS: Float) -> Float { return rolled(timeS: timeS) }

        var restPosition: Vec3 { return position(timeS: durationS) }

        /** Highest point of the ball between one floor contact and the next (the bounce heights, ball middle). */
        func bounceHeights() -> [Float] {
            let floors = contacts.filter { $0.surface == Surface.FLOOR }
            var heights: [Float] = []
            for k in kuntil(0, floors.count - 1) {
                var top: Float = 0
                var t = floors[k].timeS
                while t <= floors[k + 1].timeS { top = kmax(top, position(timeS: t).y); t += ReboundPhysics.SAMPLE_S }
                heights.append(top)
            }
            return heights
        }

        /**
         * Where a player standing at ([fromX], [fromZ]) who runs at [speedMps] should go to meet the ball, looking
         * from [nowS] on: the first moment the ball is low enough to take (its middle at most [reachM] high) and the
         * player can be within [GRAB_RADIUS_M] of it by then. If there is no such moment, where the ball stops.
         */
        func interceptPoint(nowS: Float, fromX: Float, fromZ: Float, speedMps: Float,
                            reachM: Float = ReboundPhysics.REACH_HEIGHT_M) -> Vec3 {
            var t = kmax(0, nowS)
            while t <= durationS {
                let p = position(timeS: t)
                if p.y <= reachM {
                    let dx = p.x - fromX
                    let dz = p.z - fromZ
                    let run = kmax(0, ksqrt(dx * dx + dz * dz) - ReboundPhysics.GRAB_RADIUS_M)
                    if run <= speedMps * (t - nowS) { return p }
                }
                t += ReboundPhysics.SAMPLE_S
            }
            return restPosition
        }

        /// Kotlin positional call form `path.interceptPoint(nowS, fromX, fromZ, speedMps)` (and `reachM`).
        func interceptPoint(_ nowS: Float, _ fromX: Float, _ fromZ: Float, _ speedMps: Float,
                            _ reachM: Float = ReboundPhysics.REACH_HEIGHT_M) -> Vec3 {
            return interceptPoint(nowS: nowS, fromX: fromX, fromZ: fromZ, speedMps: speedMps, reachM: reachM)
        }
    }

    /**
     * Can a player whose feet are [horizontalM] from the ball (on the floor), lifted [liftM] by a jump, take it?
     * [reachM]: the player's standing grab height ([reachFor]).
     */
    static func canGrab(ballHeightM: Float, horizontalM: Float, liftM: Float,
                        reachM: Float = ReboundPhysics.REACH_HEIGHT_M) -> Bool {
        return horizontalM <= GRAB_RADIUS_M && ballHeightM <= reachM + kmax(0, liftM)
    }

    /// Kotlin positional call form `ReboundPhysics.canGrab(ballHeightM, horizontalM, liftM[, reachM])`.
    static func canGrab(_ ballHeightM: Float, _ horizontalM: Float, _ liftM: Float,
                        _ reachM: Float = ReboundPhysics.REACH_HEIGHT_M) -> Bool {
        return canGrab(ballHeightM: ballHeightM, horizontalM: horizontalM, liftM: liftM, reachM: reachM)
    }

    /** A rebound jump reaches its top about this long after take-off (half of a 0.56 s jump). */
    static let JUMP_RISE_S: Float = 0.28

    /**
     * Should a player at ([footX], [footZ]) jump now for the ball? Yes when, at the top of the jump ([riseS] from
     * now), the ball will be coming down close to the player, above the standing reach but within [maxJumpM] more.
     */
    static func shouldJump(path: Path, nowS: Float, footX: Float, footZ: Float, maxJumpM: Float,
                           riseS: Float = ReboundPhysics.JUMP_RISE_S,
                           reachM: Float = ReboundPhysics.REACH_HEIGHT_M) -> Bool {
        let at = nowS + riseS
        let p = path.position(timeS: at)
        let dx = p.x - footX
        let dz = p.z - footZ
        let falling = path.velocity(timeS: at).y < 0
        let aboveHands = p.y > reachM && p.y <= reachM + maxJumpM
        return falling && aboveHands && ksqrt(dx * dx + dz * dz) <= GRAB_RADIUS_M + 0.3
    }

    /// Kotlin positional call form `ReboundPhysics.shouldJump(path, nowS, footX, footZ, maxJumpM)` (and `riseS`,
    /// `reachM`).
    static func shouldJump(_ path: Path, _ nowS: Float, _ footX: Float, _ footZ: Float, _ maxJumpM: Float,
                           _ riseS: Float = ReboundPhysics.JUMP_RISE_S,
                           _ reachM: Float = ReboundPhysics.REACH_HEIGHT_M) -> Bool {
        return shouldJump(path: path, nowS: nowS, footX: footX, footZ: footZ, maxJumpM: maxJumpM, riseS: riseS,
                          reachM: reachM)
    }

    /** A ball on the floor further than this beyond where players can stand is out of bounds (they could not reach it). */
    static let OUT_OF_BOUNDS_MARGIN_M: Float = 0.4

    /** Is a ball on the floor at ([x], [z]) out, for a playing area (where feet can be) of [minX]..[maxX] by [minZ]..[maxZ]? */
    static func outOfBounds(x: Float, z: Float, minX: Float, maxX: Float, minZ: Float, maxZ: Float) -> Bool {
        return x < minX - OUT_OF_BOUNDS_MARGIN_M || x > maxX + OUT_OF_BOUNDS_MARGIN_M ||
            z < minZ - OUT_OF_BOUNDS_MARGIN_M || z > maxZ + OUT_OF_BOUNDS_MARGIN_M
    }

    /// Kotlin positional call form `ReboundPhysics.outOfBounds(x, z, minX, maxX, minZ, maxZ)`.
    static func outOfBounds(_ x: Float, _ z: Float, _ minX: Float, _ maxX: Float, _ minZ: Float, _ maxZ: Float) -> Bool {
        return outOfBounds(x: x, z: z, minX: minX, maxX: maxX, minZ: minZ, maxZ: maxZ)
    }

    // ---- Where a missed shot meets the basket ----

    enum MissKind: String, KotlinEnum {
        case FRONT_RIM
        case SIDE_RIM
        case BACK_RIM
        case BACKBOARD
        case NONE
    }

    /**
     * A missed shot: the flight ends at [contact] (the middle of the ball when it touches the basket) with
     * [incoming] velocity, and [path] is everything after that moment (its first contact is that touch).
     */
    final class MissPlan {
        let kind: MissKind
        let contact: Vec3
        let incoming: Vec3
        let path: Path

        init(kind: MissKind, contact: Vec3, incoming: Vec3, path: Path) {
            self.kind = kind
            self.contact = contact
            self.incoming = incoming
            self.path = path
        }

        /// Kotlin positional constructor `MissPlan(kind, contact, incoming, path)`.
        convenience init(_ kind: MissKind, _ contact: Vec3, _ incoming: Vec3, _ path: Path) {
            self.init(kind: kind, contact: contact, incoming: incoming, path: path)
        }
    }

    /**
     * The velocity at the end of a shot flight that goes from [from] to [to] in [flightS] seconds along a gravity
     * arc (TeamShotPlanner.arcLiftM above the straight line): the straight-line speed plus g·T/2 downward.
     */
    static func incomingVelocity(from: Vec3, to: Vec3, flightS: Float) -> Vec3 {
        let t = kmax(0.05, flightS)
        let d = (to - from) * (1 / t)
        return Vec3(d.x, d.y - GRAVITY * t / 2, d.z)
    }

    /// Kotlin positional call form `ReboundPhysics.incomingVelocity(from, to, flightS)`.
    static func incomingVelocity(_ from: Vec3, _ to: Vec3, _ flightS: Float) -> Vec3 {
        return incomingVelocity(from: from, to: to, flightS: flightS)
    }

    /**
     * Chooses where a missed jump shot or layup meets the basket and simulates the rebound. [from]: where the ball
     * leaves the hand; [flightS]: the flight time. A bank-shot miss off the glass is possible only from in front
     * of the board. Kinds, roughly: front rim (most misses), side rim, back rim, glass. [random01] gives numbers
     * in 0..1 (the same numbers always give the same plan). A plan never drops down through the ring.
     */
    static func planMiss(basket: Basket, from: Vec3, flightS: Float, layup: Bool, random01: () -> Float) -> MissPlan {
        let toRimX = basket.rim.x - from.x
        let toRimZ = basket.rim.z - from.z
        let toRim = ksqrt(toRimX * toRimX + toRimZ * toRimZ)
        let fx: Float = toRim > 1e-3 ? toRimX / toRim : 0
        let fz: Float = toRim > 1e-3 ? toRimZ / toRim : -basket.towardCourtZ
        let inFrontOfBoard = (from.z - basket.rim.z) * basket.towardCourtZ > 0.3
        let bankIfInFront: Float = layup ? 0.35 : 0.2
        let bankChance: Float = inFrontOfBoard && abs(fz) >= 0.4 ? bankIfInFront : 0
        for _ in 0..<MAX_PLAN_ATTEMPTS {
            let u = random01()
            let kind: MissKind
            if u < bankChance {
                kind = MissKind.BACKBOARD
            } else if u < bankChance + (1 - bankChance) * 0.45 {
                kind = MissKind.FRONT_RIM
            } else if u < bankChance + (1 - bankChance) * 0.78 {
                kind = MissKind.SIDE_RIM
            } else {
                kind = MissKind.BACK_RIM
            }
            if let plan = candidate(kind, basket, from, fx, fz, flightS, random01), leavesTheBasket(plan.path, basket) {
                return plan
            }
        }
        // Always possible: off the front of the rim, back out toward the shooter.
        for elevationDeg: Float in [55, 65, 75] {
            if let plan = rimCandidate(MissKind.FRONT_RIM, basket, from, fx, fz, flightS, 0, elevationDeg, 1, 1),
               leavesTheBasket(plan.path, basket) {
                return plan
            }
        }
        let contact = Vec3(basket.rim.x - fx * (RIM_RADIUS + 0.3), basket.rim.y + 0.2, basket.rim.z - fz * (RIM_RADIUS + 0.3))
        let incoming = incomingVelocity(from, contact, flightS)
        let out = Vec3(-fx * 2.5, 2, -fz * 2.5)
        return MissPlan(MissKind.FRONT_RIM, contact, incoming,
                        simulateWithFirstContact(contact, out, basket, Surface.RIM, kmax(MIN_CONTACT_SPEED, incoming.length())))
    }

    /// Kotlin positional call form `ReboundPhysics.planMiss(basket, from, flightS, layup, random01)`.
    static func planMiss(_ basket: Basket, _ from: Vec3, _ flightS: Float, _ layup: Bool, _ random01: () -> Float) -> MissPlan {
        return planMiss(basket: basket, from: from, flightS: flightS, layup: layup, random01: random01)
    }

    /// Kotlin call form with the named argument: `ReboundPhysics.planMiss(basket, from, flightS, layup = ...) { ... }`.
    static func planMiss(_ basket: Basket, _ from: Vec3, _ flightS: Float, layup: Bool, _ random01: () -> Float) -> MissPlan {
        return planMiss(basket: basket, from: from, flightS: flightS, layup: layup, random01: random01)
    }

    private static let MAX_PLAN_ATTEMPTS = 16
    /**
     * A planned miss really hits the basket, not a graze: at least this fast into the rim or the glass (m/s), or
     * half the ball's speed for a soft shot (a short layup arrives at about 2 m/s).
     */
    private static let MIN_CONTACT_SPEED: Float = 2.0
    /** A planned rebound leaves the basket quickly: no rim or glass touch after this, first landing before... */
    private static let MAX_BASKET_CONTACT_S: Float = 1.2
    private static let MAX_FIRST_LANDING_S: Float = 2.2
    /** ...and not further than this from the basket (on the floor). */
    private static let MAX_FIRST_LANDING_M: Float = 6
    /**
     * However hard the shot (a long heave arrives at 11-13 m/s), the ball leaves the basket at most this fast: the
     * rim bends, the net and the glass take the rest. Real long rebounds land a few metres out, not across the court.
     */
    static let MAX_REBOUND_SPEED: Float = 5

    private static func contactSpeedNeeded(_ incoming: Vec3) -> Float {
        return kmin(MIN_CONTACT_SPEED, 0.5 * incoming.length())
    }

    private static func capped(_ v: Vec3) -> Vec3 {
        let speed = v.length()
        return speed > MAX_REBOUND_SPEED ? v * (MAX_REBOUND_SPEED / speed) : v
    }

    /** The ball does not rattle on the rim, hang between rim and glass for seconds, or fly far away. */
    private static func leavesTheBasket(_ path: Path, _ basket: Basket) -> Bool {
        if path.droppedThroughRim { return false }
        guard let firstFloor = path.contacts.first(where: { $0.surface == Surface.FLOOR }) else { return false }
        if firstFloor.timeS > MAX_FIRST_LANDING_S { return false }
        if horizontalDistance(firstFloor.position, basket.rim) > MAX_FIRST_LANDING_M { return false }
        return !path.contacts.contains { ($0.surface == Surface.RIM || $0.surface == Surface.BOARD) && $0.timeS > MAX_BASKET_CONTACT_S }
    }

    /// Kotlin `when (kind)`: the random numbers are drawn in the Kotlin argument order (left to right).
    private static func candidate(_ kind: MissKind, _ basket: Basket, _ from: Vec3, _ fx: Float, _ fz: Float, _ flightS: Float,
                                  _ random01: () -> Float) -> MissPlan? {
        let jitterTurn = (random01() * 2 - 1) * 10
        let jitterSpeed = 0.9 + random01() * 0.2
        switch kind {
        case .FRONT_RIM:
            let angleDeg = (random01() * 2 - 1) * 45
            let elevationDeg = 25 + random01() * 35
            return rimCandidate(kind, basket, from, fx, fz, flightS, angleDeg, elevationDeg, jitterSpeed, jitterTurn)
        case .SIDE_RIM:
            let side: Float = random01() < 0.5 ? -1 : 1
            let angleDeg = side * (55 + random01() * 60)
            let elevationDeg = 20 + random01() * 35
            return rimCandidate(kind, basket, from, fx, fz, flightS, angleDeg, elevationDeg, jitterSpeed, jitterTurn)
        case .BACK_RIM:
            let angleDeg = 180 + (random01() * 2 - 1) * 35
            let elevationDeg = 30 + random01() * 35
            return rimCandidate(kind, basket, from, fx, fz, flightS, angleDeg, elevationDeg, jitterSpeed, jitterTurn)
        case .BACKBOARD:
            let r1 = random01()
            let r2 = random01()
            return boardCandidate(basket, from, fx, fz, flightS, r1, r2, jitterSpeed, jitterTurn)
        case .NONE:
            return nil
        }
    }

    /**
     * The ball meets the ring at [angleDeg] around it (0 = the side nearest the shooter, 180 = the back), its
     * middle [elevationDeg] above the ring's tube. Front and side contacts push the ball outward; a back-rim
     * contact comes from inside the ring and pushes it back toward the shooter.
     */
    private static func rimCandidate(_ kind: MissKind, _ basket: Basket, _ from: Vec3, _ fx: Float, _ fz: Float, _ flightS: Float,
                                     _ angleDeg: Float, _ elevationDeg: Float, _ speedScale: Float, _ turnDeg: Float) -> MissPlan? {
        let a = angleDeg * PI_F / 180
        let sx = fz
        let sz = -fx
        let dx = -fx * kcos(a) + sx * ksin(a)
        let dz = -fz * kcos(a) + sz * ksin(a)
        let ring = Vec3(basket.rim.x + dx * RIM_RADIUS, basket.rim.y, basket.rim.z + dz * RIM_RADIUS)
        let inward = abs(angleDeg) > 125
        let e = elevationDeg * PI_F / 180
        let hx = inward ? -dx : dx
        let hz = inward ? -dz : dz
        let n = Vec3(hx * kcos(e), ksin(e), hz * kcos(e))
        let contact = ring + n * (BALL_RADIUS + RIM_TUBE)
        if (contact.z - basket.boardTouchZ) * basket.towardCourtZ < 0 { return nil }
        let incoming = incomingVelocity(from, contact, flightS)
        let into = -incoming.dot(n)
        if into < contactSpeedNeeded(incoming) { return nil }
        let out = capped(turn(bounce(incoming, n, RIM_RESTITUTION, RIM_KEEP), turnDeg) * speedScale)
        return MissPlan(kind, contact, incoming, simulateWithFirstContact(contact, out, basket, Surface.RIM, -incoming.dot(n)))
    }

    /** The ball meets the glass above the rim, a little to the side the shot comes from. */
    private static func boardCandidate(_ basket: Basket, _ from: Vec3, _ fx: Float, _ fz: Float, _ flightS: Float,
                                       _ r1: Float, _ r2: Float, _ speedScale: Float, _ turnDeg: Float) -> MissPlan? {
        let z = basket.boardTouchZ
        let along: Float = abs(fz) > 1e-3 ? (z - from.z) / fz : 0
        let lineX = from.x + fx * along
        let x = (lineX + (r1 * 2 - 1) * 0.25).coerceIn(basket.rim.x - 1.0, basket.rim.x + 1.0)
        let y = 3.75 + r2 * 0.5
        let contact = Vec3(x, y, z)
        let n = Vec3(0, 0, basket.towardCourtZ)
        let incoming = incomingVelocity(from, contact, flightS)
        let into = -incoming.dot(n)
        if into < contactSpeedNeeded(incoming) { return nil }
        let out = capped(turn(bounce(incoming, n, BOARD_RESTITUTION, BOARD_KEEP), turnDeg) * speedScale)
        return MissPlan(MissKind.BACKBOARD, contact, incoming,
                        simulateWithFirstContact(contact, out, basket, Surface.BOARD, -incoming.dot(n)))
    }

    /** [simulate], with the touch that starts the rebound recorded as its first contact (time 0). */
    private static func simulateWithFirstContact(_ start: Vec3, _ velocity: Vec3, _ basket: Basket, _ surface: Surface,
                                                 _ speed: Float) -> Path {
        let path = simulate(start, velocity, basket)
        var contacts: [Contact] = []
        contacts.reserveCapacity(path.contacts.count + 1)
        contacts.append(Contact(0, surface, start, speed))
        contacts.append(contentsOf: path.contacts)
        return Path(path.samples, path.rolledM, contacts, path.droppedThroughRim)
    }

    /** Turns the horizontal part of [v] by [degrees] (a little variety in where a rebound goes). */
    private static func turn(_ v: Vec3, _ degrees: Float) -> Vec3 {
        let a = degrees * PI_F / 180
        let c = kcos(a)
        let s = ksin(a)
        return Vec3(v.x * c - v.z * s, v.y, v.x * s + v.z * c)
    }

    /**
     * A ball that arrives at [at] with [incoming] velocity some other way (a missed dunk pushed at the rim, a
     * blocked shot): if it touches the rim or the glass there it bounces off it, otherwise it just flies on. It
     * never drops down through the ring: if it would, it comes off the top of the rim outward instead.
     */
    static func reboundFrom(basket: Basket?, at: Vec3, incoming: Vec3) -> MissPlan {
        guard let basket = basket else { return MissPlan(MissKind.NONE, at, incoming, simulate(at, incoming, nil)) }
        let rimDx = at.x - basket.rim.x
        let rimDz = at.z - basket.rim.z
        let h = ksqrt(rimDx * rimDx + rimDz * rimDz)
        let ux: Float = h > 1e-3 ? rimDx / h : 0
        let uz: Float = h > 1e-3 ? rimDz / h : basket.towardCourtZ
        let ring = Vec3(basket.rim.x + ux * RIM_RADIUS, basket.rim.y, basket.rim.z + uz * RIM_RADIUS)
        let toRing = at - ring
        let ringDistance = toRing.length()
        let touching = BALL_RADIUS + RIM_TUBE
        if ringDistance < touching + 0.05 {
            let start = ringDistance > 1e-4 ? ring + toRing * (touching / ringDistance) : ring + Vec3(0, touching, 0)
            let n = ringDistance > 1e-4 ? toRing * (1 / ringDistance) : Vec3(0, 1, 0)
            let first = simulateWithFirstContact(start, capped(bounce(incoming, n, RIM_RESTITUTION, RIM_KEEP)), basket, Surface.RIM,
                                                 kmax(0, -incoming.dot(n)))
            if !first.droppedThroughRim { return MissPlan(MissKind.SIDE_RIM, start, incoming, first) }
            // Off the top of the rim and outward, as hard as the ball came in.
            for elevationDeg: Float in [50, 62, 74] {
                let e = elevationDeg * PI_F / 180
                let out = Vec3(ux * kcos(e), ksin(e), uz * kcos(e))
                let outStart = ring + out * touching
                let speed = kmax(2, kmin(MAX_REBOUND_SPEED, incoming.length() * RIM_RESTITUTION))
                let path = simulateWithFirstContact(outStart, out * speed, basket, Surface.RIM, kmax(0, -incoming.dot(out)))
                if !path.droppedThroughRim { return MissPlan(MissKind.SIDE_RIM, outStart, incoming, path) }
            }
        }
        return MissPlan(MissKind.NONE, at, incoming, simulate(at, incoming, basket))
    }

    /// Kotlin positional call form `ReboundPhysics.reboundFrom(basket, at, incoming)`.
    static func reboundFrom(_ basket: Basket?, _ at: Vec3, _ incoming: Vec3) -> MissPlan {
        return reboundFrom(basket: basket, at: at, incoming: incoming)
    }
}
