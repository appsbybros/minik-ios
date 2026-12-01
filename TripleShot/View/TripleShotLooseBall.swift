import Foundation

// Port of view/TripleShotLooseBall.kt (Android 69f01a4), statement by statement. Since a3f8ec2 the ball moves with
// game/ReboundPhysics (ReboundPhysics.swift): the gravity argument is gone, an optional solid basket is new, and the
// contacts of the last advance and an intercept point for a chaser are read by the 1-on-1 court.

/**
 * The rebound remains in the same court coordinates as the released shot and both players. It moves with the
 * shared rebound physics (game/ReboundPhysics): gravity, floor bounces that keep 0.78 of the vertical speed,
 * then rolling to a stop. [basket], when given, is solid (rim, glass, pole).
 */
final class TripleShotLooseBall {
    private let centerX: Float
    private let back: Float
    private let basket: ReboundPhysics.Basket?
    private let ball: ReboundPhysics.Ball
    private var ageS: Float = 0
    /** The same physics run ahead from the start, so a chaser can run to where the ball will be. */
    private let predicted: ReboundPhysics.Path
    private(set) var position: CourtPoint
    private(set) var velocity: CourtPoint
    /** What the ball touched during the last [advance] (floor bounces, the basket), for sounds. */
    private(set) var contacts: [ReboundPhysics.Contact] = []

    init(start: CourtPoint, velocity: CourtPoint, centerX: Float = 0, back: Float = -11, basket: ReboundPhysics.Basket? = nil) {
        self.centerX = centerX
        self.back = back
        self.basket = basket
        let ball = ReboundPhysics.Ball(ReboundPhysics.Vec3(start.x, start.y, start.z),
                                       ReboundPhysics.Vec3(velocity.x, velocity.y, velocity.z))
        self.ball = ball
        self.predicted = ReboundPhysics.simulate(ball.position, ball.velocity, basket)
        self.position = start
        self.velocity = velocity
    }

    func advance(seconds: Float) {
        contacts.removeAll()
        let dt = seconds.coerceIn(0, 0.05)
        ReboundPhysics.advance(ball, basket, dt, ageS) { self.contacts.append($0) }
        ageS += dt
        position = CourtPoint(x: ball.position.x, y: ball.position.y, z: ball.position.z)
        velocity = CourtPoint(x: ball.velocity.x, y: ball.velocity.y, z: ball.velocity.z)
    }

    /// Kotlin positional call form `advance(seconds)`.
    func advance(_ seconds: Float) {
        advance(seconds: seconds)
    }

    /** Where a player with feet at ([feetX], [feetZ]) running at [speedMps] meets the ball low enough ([reachM]). */
    func interceptPoint(feetX: Float, feetZ: Float, speedMps: Float, reachM: Float) -> CourtPoint {
        let it = predicted.interceptPoint(ageS, feetX, feetZ, speedMps, reachM)
        return CourtPoint(x: it.x, y: it.y, z: it.z)
    }

    /// Kotlin positional call form `interceptPoint(feetX, feetZ, speedMps, reachM)`.
    func interceptPoint(_ feetX: Float, _ feetZ: Float, _ speedMps: Float, _ reachM: Float) -> CourtPoint {
        return interceptPoint(feetX: feetX, feetZ: feetZ, speedMps: speedMps, reachM: reachM)
    }

    var outOfBounds: Bool { abs(position.x - centerX) > 8.4 || position.z < back - 0.4 || position.z > 12.4 }

    static let RADIUS: Float = ReboundPhysics.BALL_RADIUS
}
