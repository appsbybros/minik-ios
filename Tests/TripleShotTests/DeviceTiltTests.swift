import CoreMotion
import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/DeviceTiltTest.kt (Android 8720cf8, new in 36bb507, the
// 60-degree cases from 7f44fd6): the same cases, numbers and tolerances. Kotlin `DoubleArray` / `FloatArray` are
// `[Double]` / `[Float]`, `Pair<Double, Double>` a `(first:, second:)` tuple, `Math.toRadians` / `Math.toDegrees`
// AndroidKit's `mathToRadians` / `mathToDegrees`, kotlin.math sin / cos / asin / atan2 / atan / tan Foundation's.
// Kotlin `(q[it] * scale).toFloat()` multiplies a Double by a Float in Double.

final class DeviceTiltTests: XCTestCase {
    private func rad(_ deg: Double) -> Double { return mathToRadians(deg) }

    /** x, y, z, w of a turn of [deg] degrees around the axis (ax, ay, az). */
    private func turn(_ ax: Double, _ ay: Double, _ az: Double, _ deg: Double) -> [Double] {
        let n = sqrt(ax * ax + ay * ay + az * az)
        let s = sin(rad(deg) / 2)
        return [ax / n * s, ay / n * s, az / n * s, cos(rad(deg) / 2)]
    }

    /** a then b, both as x, y, z, w (Hamilton product a * b: b is turned first in the phone's own axes). */
    private func times(_ a: [Double], _ b: [Double]) -> [Double] {
        let ax = a[0], ay = a[1], az = a[2], aw = a[3]
        let bx = b[0], by = b[1], bz = b[2], bw = b[3]
        return [
            aw * bx + ax * bw + ay * bz - az * by,
            aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw,
            aw * bw - ax * bx - ay * by - az * bz,
        ]
    }

    private func values(_ q: [Double]) -> [Float] {
        return (0..<4).map { Float(q[$0]) }
    }

    private func angles(_ q: [Double]) -> DeviceTilt.Angles {
        return DeviceTilt.fromRotationVector(values(q))!
    }

    /** Android's own SensorManager.getOrientation maths (pitch asin(-R7), roll atan2(-R6, R8)), unclamped. */
    private func androidPitchRoll(_ v: [Float]) -> (first: Double, second: Double) {
        let q1 = Double(v[0]), q2 = Double(v[1]), q3 = Double(v[2]), q0 = Double(v[3])
        let r6 = 2 * q1 * q3 - 2 * q2 * q0
        let r7 = 2 * q2 * q3 + 2 * q1 * q0
        let r8 = 1 - 2 * q1 * q1 - 2 * q2 * q2
        return (first: mathToDegrees(asin(-r7)), second: mathToDegrees(atan2(-r6, r8)))
    }

    func testTheEmulatorsUprightQuaternionGaveNaNAndNowGivesUpright() {
        let upright: [Float] = [0.51, -0.49, -0.49, 0.51]
        XCTAssertTrue(androidPitchRoll(upright).first.isNaN, "Android's maths: NaN")
        let tilt = DeviceTilt.fromRotationVector(upright)!
        XCTAssertTrue(tilt.rollDeg.isFinite && tilt.pitchDeg.isFinite)
        XCTAssertEqual(tilt.rollDeg, 0, accuracy: 0.5)
        XCTAssertEqual(tilt.pitchDeg, -90, accuracy: 0.5)
    }

    func testQuaternionsThatAreNotExactlyOneLongGiveTheSameAngles() {
        let q = times(turn(1, 0, 0, 90), turn(0, 0, 1, 7))
        let exact = angles(q)
        for scale: Float in [0.98, 1.0002, 1.0004, 1.03] {
            let tilt = DeviceTilt.fromRotationVector((0..<4).map { Float(q[$0] * Double(scale)) })!
            XCTAssertEqual(tilt.rollDeg, exact.rollDeg, accuracy: 0.01)
            XCTAssertEqual(tilt.pitchDeg, exact.pitchDeg, accuracy: 0.01)
        }
    }

    /** The owner's feel (2026-12-02): from lying flat up to a 60-degree lean, movement and aim are as before. */
    func testUpToSixtyDegreesItMatchesAndroidsRollAndPitch() {
        for lean: Double in [0, 20, 45, 60] {
            // Android's order: lean around the phone's x axis (top up), then roll around its own long axis.
            for roll: Double in [-13, -6, 0, 6, 13] {
                let q = times(turn(1, 0, 0, lean), turn(0, 1, 0, roll))
                let android = androidPitchRoll(values(q))
                let tilt = angles(q)
                XCTAssertEqual(Double(tilt.pitchDeg), android.first, accuracy: 0.3, "lean \(lean) roll \(roll)")
                XCTAssertEqual(Double(tilt.rollDeg), android.second, accuracy: 0.3, "lean \(lean) roll \(roll)")
            }
            // Turning the phone like a steering wheel, around the screen's own z axis.
            for side: Double in [-8, -3, 3, 8] {
                let q = times(turn(1, 0, 0, lean), turn(0, 0, 1, side))
                let android = androidPitchRoll(values(q))
                let tilt = angles(q)
                XCTAssertEqual(Double(tilt.pitchDeg), android.first, accuracy: 0.3, "lean \(lean) side \(side)")
                XCTAssertEqual(Double(tilt.rollDeg), android.second, accuracy: 0.3, "lean \(lean) side \(side)")
            }
        }
    }

    func testLeaningStraightForwardOrBackGivesAndroidsPitchAtEveryAngle() {
        for lean: Double in [0, 20, 45, 70, 85] {
            let q = turn(1, 0, 0, lean)
            XCTAssertEqual(Double(angles(q).pitchDeg), androidPitchRoll(values(q)).first, accuracy: 0.05)
            XCTAssertEqual(Double(angles(q).rollDeg), 0, accuracy: 0.05)
        }
    }

    func testHeldUprightALeanMovesOnlyForwardAndBackAndASideTiltOnlySideways() {
        let upright = turn(1, 0, 0, 90)
        let base = angles(upright)
        for lean: Double in [-8, -2, -0.5, 0.5, 2, 8] {
            let leaning = angles(times(upright, turn(1, 0, 0, lean)))
            XCTAssertEqual(DeviceTilt.differenceDeg(leaning.rollDeg, base.rollDeg), 0, accuracy: 0.01, "lean \(lean)")
            XCTAssertEqual(DeviceTilt.differenceDeg(leaning.pitchDeg, base.pitchDeg), -Float(lean), accuracy: 0.01,
                           "lean \(lean)")
        }
        // Android's roll jumps by 180 degrees between half a degree forward and half a degree back: not used.
        let back = androidPitchRoll(values(times(upright, turn(1, 0, 0, 0.5)))).second
        let forward = androidPitchRoll(values(times(upright, turn(1, 0, 0, -0.5)))).second
        XCTAssertEqual(abs(back - forward), 180, accuracy: 1)
        for side: Double in [-8, -2, 2, 8] {
            // Turning the upright phone like a steering wheel (around the screen's own z axis): the roll keeps the
            // gain it has at the 60-degree limit, twice the turn for a small turn, instead of Android's endless one.
            let steering = angles(times(upright, turn(0, 0, 1, side)))
            let expected = Float(-mathToDegrees(atan(2 * tan(mathToRadians(side)))))
            XCTAssertEqual(DeviceTilt.differenceDeg(steering.rollDeg, base.rollDeg), expected, accuracy: 0.01, "side \(side)")
            XCTAssertEqual(DeviceTilt.differenceDeg(steering.pitchDeg, base.pitchDeg), 0, accuracy: 0.2, "side \(side)")
        }
    }

    func testFromFlatToUprightAndPastItNothingJumpsAndNothingIsNaN() {
        let sideways = [
            turn(0, 1, 0, 0), turn(0, 1, 0, 6), turn(0, 1, 0, -13),
            turn(0, 0, 1, 6), turn(0, 0, 1, -13),
        ]
        for side in sideways {
            var previous: DeviceTilt.Angles? = nil
            var lean = 0.0
            while lean <= 130.0 {
                let tilt = angles(times(turn(1, 0, 0, lean), side))
                XCTAssertTrue(tilt.rollDeg.isFinite && tilt.pitchDeg.isFinite, "lean \(lean)")
                if let it = previous {
                    XCTAssertTrue(abs(DeviceTilt.differenceDeg(tilt.pitchDeg, it.pitchDeg)) < 0.6, "lean \(lean) pitch")
                    XCTAssertTrue(abs(DeviceTilt.differenceDeg(tilt.rollDeg, it.rollDeg)) < 0.6, "lean \(lean) roll")
                }
                previous = tilt
                lean += 0.25
            }
        }
    }

    func testEdgeQuaternionsAreFiniteOrRefused() {
        let edges: [[Float]] = [
            [0, 0, 0, 1],
            [0, 0, 0, -1],
            [1, 0, 0, 0],
            [0, 1, 0, 0],
            [0, 0, 1, 0],
            [0.7072, 0, 0, 0.7072],
            [0.5, 0.5, 0.5, 0.5],
            [-0.5, 0.5, -0.5, 0.5],
            [0.70710677, 0.70710677, 0, 0],
            [1e-30, 1e-30, 1e-30, 1],
            [3, -2, 1, 0.5],
            [0.7, 0, 0],
            [0.9, 0.9, 0.9],
            [0.51, -0.49, -0.49, 0.51, 0],
        ]
        for v in edges {
            let label = v.map { "\($0)" }.joined(separator: ", ")
            let tilt = DeviceTilt.fromRotationVector(v)
            XCTAssertNotNil(tilt, label)
            if let tilt = tilt {
                XCTAssertTrue(tilt.rollDeg.isFinite && tilt.pitchDeg.isFinite, label)
            }
        }
        XCTAssertNil(DeviceTilt.fromRotationVector([0, 0, 0, 0]))
        XCTAssertNil(DeviceTilt.fromRotationVector([Float.nan, 0, 0, 1]))
        XCTAssertNil(DeviceTilt.fromRotationVector([0, Float.infinity, 0, 1]))
        XCTAssertNil(DeviceTilt.fromRotationVector([0.1, 0.2]))
        XCTAssertNil(DeviceTilt.fromUp(0.0, 0.0, 0.0))
        XCTAssertNil(DeviceTilt.fromUp(Double.nan, 1.0, 0.0))
    }

    func testDifferencesTakeTheShortTurnAndNeverPassNaNOn() {
        XCTAssertEqual(DeviceTilt.differenceDeg(5, -5), 10, accuracy: 0.0001)
        XCTAssertEqual(DeviceTilt.differenceDeg(170, -170), -20, accuracy: 0.0001)
        XCTAssertEqual(DeviceTilt.differenceDeg(-170, 170), 20, accuracy: 0.0001)
        XCTAssertEqual(DeviceTilt.differenceDeg(Float.nan, 0), 0)
        XCTAssertEqual(DeviceTilt.differenceDeg(0, Float.nan), 0)
        XCTAssertEqual(DeviceTilt.differenceDeg(Float.infinity, 0), 0)
        XCTAssertEqual(DeviceTilt.differenceDeg(1000, 10), -90, accuracy: 0.001)
    }

    func testMovementHasADeadZoneAFullScaleAndNoNaN() {
        XCTAssertEqual(DeviceTilt.movementAxis(0.1, 0.14), 0)
        XCTAssertEqual(DeviceTilt.movementAxis(-0.14, 0.14), 0)
        XCTAssertEqual(DeviceTilt.movementAxis(1, 0.14), 1, accuracy: 0.0001)
        XCTAssertEqual(DeviceTilt.movementAxis(-5, 0.14), -1, accuracy: 0.0001)
        XCTAssertEqual(DeviceTilt.movementAxis(0.57, 0.14), 0.5, accuracy: 0.0001)
        XCTAssertEqual(DeviceTilt.movementAxis(-0.57, 0.14), -0.5, accuracy: 0.0001)
        XCTAssertEqual(DeviceTilt.movementAxis(Float.nan, 0.14), 0)
        XCTAssertEqual(DeviceTilt.movementAxis(Float.infinity, 0.14), 0)
        XCTAssertEqual(DeviceTilt.movementAxis(-Float.infinity, 0.14), 0)
    }

    func testFiniteOrKeepsNumbersAndReplacesTheRest() {
        XCTAssertEqual(DeviceTilt.finiteOr(0.3, 0), 0.3)
        XCTAssertEqual(DeviceTilt.finiteOr(Float.nan, 0), 0)
        XCTAssertEqual(DeviceTilt.finiteOr(-Float.infinity, 1), 1)
    }

    /// iOS: the angles start from the quaternion AndroidKit hands the controller for a CoreMotion sample
    /// (ASensorManager.Mapping.gameRotationVector), so a phone held upright on iOS is finite too.
    func testCoreMotionSamplesHeldUprightGiveFiniteAngles() {
        let identity = CMQuaternion(x: 0, y: 0, z: 0, w: 1)
        for pitch: Double in [-89.9, -90, -90.1] {
            let p = pitch * Double.pi / 180
            // Android: pitch = asin(-up.y); CoreMotion gravity = -up.
            let values = ASensorManager.Mapping.gameRotationVector(
                attitude: identity, gravity: CMAcceleration(x: 0, y: sin(p), z: -cos(p))
            )
            let tilt = DeviceTilt.fromRotationVector(values)
            XCTAssertNotNil(tilt, "pitch \(pitch)")
            if let tilt = tilt {
                XCTAssertTrue(tilt.rollDeg.isFinite && tilt.pitchDeg.isFinite, "pitch \(pitch)")
                XCTAssertEqual(tilt.pitchDeg, Float(pitch), accuracy: 0.5, "pitch \(pitch)")
            }
        }
    }
}
