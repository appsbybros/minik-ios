import Foundation

// Port of game/AnswerSpotClearance.kt (Android b0a04a9; new in 5c4a67e, bc12c16 wider room around the feet, f7aaf84
// freeOf / readingPlace, 5964af7 the lens's perspective and the letter's height, 357bf6f two players overlapping),
// statement by statement (Kotlin lines 1-141).
// - Kotlin `object AnswerSpotClearance` -> an enum with static members (`const val` -> `static let`). The nested
//   `data class Ground / View / Body / Person` are Hashable structs whose initialisers keep the Kotlin parameter names,
//   plus the Kotlin positional constructor. The Kotlin-private `behindOutline` is internal.
// - Every function has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin
//   defaults (`stepAside`'s `people = emptyList()`). `List<X>` is `[X]`; `any` / `none` / `all` are `contains(where:)`
//   / `!contains(where:)` / `allSatisfy`; `minByOrNull` is `kMinBy` (the first minimum, JVM Float order).
// - Numbers: Float maths in the Kotlin operation order; kotlin.math hypot on Float is `khypot` (computed in Double like
//   the JVM), `abs` on Float is Swift `abs`, `Float.MAX_VALUE` is `Float.greatestFiniteMagnitude`.

/**
 * The computer player never stands on an answer spot (A-D) the person may still choose, nor in front of one so that
 * the spot's letter shows on its body (owner 2026-12-04, picture bb9: Dunkicorn stood on D. "We should try to make the
 * bot move a bit if he's on one of my choices").
 *
 * Everything is on the court floor, in the 3D world's metres: x sideways, z toward the camera. Which spots a standing
 * body covers on the screen follows from where the lens is ([View]): the body hides the floor behind it along the
 * line from the lens, a band that widens with the distance (perspective; on the emulator a spot 1 m to the side of the
 * person's player but 6 m further back showed on her head). Plain Kotlin, so the iOS app can copy it line by line.
 */
enum AnswerSpotClearance {
    /** A point on the floor. */
    struct Ground: Hashable {
        let x: Float
        let z: Float

        init(x: Float, z: Float) {
            self.x = x
            self.z = z
        }

        /// Kotlin positional constructor `Ground(x, z)`.
        init(_ x: Float, _ z: Float) {
            self.init(x: x, z: z)
        }
    }

    /** The lens: above the floor point ([eyeX], [eyeZ]) at [eyeHeightM]. */
    struct View: Hashable {
        let eyeX: Float
        let eyeZ: Float
        let eyeHeightM: Float

        init(eyeX: Float, eyeZ: Float, eyeHeightM: Float) {
            self.eyeX = eyeX
            self.eyeZ = eyeZ
            self.eyeHeightM = eyeHeightM
        }

        /// Kotlin positional constructor `View(eyeX, eyeZ, eyeHeightM)`.
        init(_ eyeX: Float, _ eyeZ: Float, _ eyeHeightM: Float) {
            self.init(eyeX: eyeX, eyeZ: eyeZ, eyeHeightM: eyeHeightM)
        }
    }

    /** A standing player's picture: [halfWidthM] to each side of the feet, [heightM] from the feet to the head. */
    struct Body: Hashable {
        let halfWidthM: Float
        let heightM: Float

        init(halfWidthM: Float, heightM: Float) {
            self.halfWidthM = halfWidthM
            self.heightM = heightM
        }

        /// Kotlin positional constructor `Body(halfWidthM, heightM)`.
        init(_ halfWidthM: Float, _ heightM: Float) {
            self.init(halfWidthM: halfWidthM, heightM: heightM)
        }
    }

    /** Half the width of an answer letter on the floor, and a gap so that it does not touch the body's outline. */
    static let LETTER_HALF_M: Float = 0.45

    /** The letter stands above its floor point; it shows on a body this much higher than the head (emulator check). */
    static let LETTER_HEIGHT_M: Float = 0.6

    /**
     * Feet nearer to a spot than this stand on it: the ring under a player, the letter beside it and the room a big
     * character's feet take (on the emulator a letter 1.7 m from Dunkicorn's feet still touched his shoe).
     */
    static let STAND_CLEAR_M: Float = 1.8

    /** The computer player keeps at least this far from the person's player when it steps aside. */
    static let KEEP_AWAY_M: Float = 1.6

    /** Whether feet at [feet] stand on [spot]. */
    static func standsOn(feet: Ground, spot: Ground) -> Bool {
        return khypot(spot.x - feet.x, spot.z - feet.z) < STAND_CLEAR_M
    }

    /** Whether [spot] is behind a [body] standing at [feet], inside its outline as the lens sees it. */
    static func hides(feet: Ground, spot: Ground, body: Body, view: View) -> Bool {
        return behindOutline(feet, spot, body.halfWidthM + LETTER_HALF_M, body.heightM + LETTER_HEIGHT_M, view)
    }

    /**
     * Whether the floor point [point] is behind feet at [feet], within [halfWidthM] of the line from the lens and
     * close enough that something [tallM] high at the feet is drawn over it.
     */
    static func behindOutline(_ feet: Ground, _ point: Ground, _ halfWidthM: Float, _ tallM: Float, _ view: View) -> Bool {
        // The floor direction from the lens to the feet.
        let rx = feet.x - view.eyeX
        let rz = feet.z - view.eyeZ
        let range = khypot(rx, rz)
        if range < 0.01 { return false }
        let ux = rx / range
        let uz = rz / range
        let dx = point.x - feet.x
        let dz = point.z - feet.z
        // Behind: further from the lens than the feet. Across: sideways, as the lens sees it.
        let behind = dx * ux + dz * uz
        let across = dx * uz - dz * ux
        if behind <= 0 { return false }
        // The line from the lens over the head reaches the floor this far behind the feet.
        let reach: Float = view.eyeHeightM > tallM + 0.01
            ? range * tallM / (view.eyeHeightM - tallM)
            : Float.greatestFiniteMagnitude
        if behind > reach { return false }
        // Further back, the same width on the screen is wider on the floor.
        let widen = (range + behind) / range
        return abs(across) < halfWidthM * widen
    }

    /**
     * Whether two standing players overlap on the screen (owner 2026-12-04: with seed 780 the computer player stood just
     * behind the person's player): their feet are less than [KEEP_AWAY_M] apart, or one stands behind the other close
     * enough to be drawn over (the one in front hides the other's feet; their widths add up).
     */
    static func overlaps(a: Person, b: Person, view: View) -> Bool {
        if khypot(a.feet.x - b.feet.x, a.feet.z - b.feet.z) < KEEP_AWAY_M { return true }
        let halfWidths = a.body.halfWidthM + b.body.halfWidthM
        return behindOutline(a.feet, b.feet, halfWidths, a.body.heightM, view) ||
            behindOutline(b.feet, a.feet, halfWidths, b.body.heightM, view)
    }

    /** Whether a [body] at [feet] stands on [spot] or hides it. */
    static func covers(feet: Ground, spot: Ground, body: Body, view: View) -> Bool {
        return standsOn(feet: feet, spot: spot) || hides(feet: feet, spot: spot, body: body, view: view)
    }

    static func coversAny(feet: Ground, spots: [Ground], body: Body, view: View) -> Bool {
        return spots.contains(where: { covers(feet: feet, spot: $0, body: body, view: view) })
    }

    /** A player standing at [feet] with [body]: the person's player or the computer player. */
    struct Person: Hashable {
        let feet: Ground
        let body: Body

        init(feet: Ground, body: Body) {
            self.feet = feet
            self.body = body
        }

        /// Kotlin positional constructor `Person(feet, body)`.
        init(_ feet: Ground, _ body: Body) {
            self.init(feet: feet, body: body)
        }
    }

    /**
     * Whether an answer spot may go at [spot]: none of [people] stands on it or hides it (owner 2026-12-04: the
     * person's own reading place must not cover a spot either; bb9 showed A under the player).
     */
    static func freeOf(spot: Ground, people: [Person], view: View) -> Bool {
        return !people.contains(where: { covers(feet: $0.feet, spot: spot, body: $0.body, view: view) })
    }

    /**
     * Where the person's player reads the question: [usual] when it covers none of [spots], else the index in
     * [candidates] of the nearest place that covers none (or at least stands on none) and keeps [KEEP_AWAY_M] from
     * [others] (the computer player). -1 for the usual place. Free practice's fixed spots have one at the usual place.
     */
    static func readingPlace(usual: Ground, spots: [Ground], candidates: [Ground], others: [Ground], body: Body,
                             view: View) -> Int {
        return stepAside(feet: usual, spots: spots, candidates: candidates, others: others, body: body, view: view)
    }

    /**
     * Where the computer player at [feet] goes so that it covers none of [spots] and overlaps none of [people] on the
     * screen (the person's player): the index in [candidates] of the nearest place that does neither and is at least
     * [KEEP_AWAY_M] from every point in [others]. When every such place hides a spot, the nearest one that at least
     * stands on none of them and overlaps nobody. -1 when it may stay where it is or no candidate is better.
     */
    static func stepAside(
        feet: Ground,
        spots: [Ground],
        candidates: [Ground],
        others: [Ground],
        body: Body,
        view: View,
        people: [Person] = []
    ) -> Int {
        func overlapsSomeone(_ c: Ground) -> Bool {
            return people.contains(where: { overlaps(a: Person(feet: c, body: body), b: $0, view: view) })
        }
        if !coversAny(feet: feet, spots: spots, body: body, view: view) && !overlapsSomeone(feet) { return -1 }
        func farFromOthers(_ c: Ground) -> Bool {
            return others.allSatisfy { khypot($0.x - c.x, $0.z - c.z) >= KEEP_AWAY_M }
        }
        func distance(_ i: Int) -> Float {
            return khypot(candidates[i].x - feet.x, candidates[i].z - feet.z)
        }
        let clear: [Int] = candidates.indices.filter { (i: Int) -> Bool in
            return farFromOthers(candidates[i]) && !coversAny(feet: candidates[i], spots: spots, body: body, view: view) &&
                !overlapsSomeone(candidates[i])
        }
        if !clear.isEmpty { return clear.kMinBy { distance($0) }! }
        if !spots.contains(where: { standsOn(feet: feet, spot: $0) }) && !overlapsSomeone(feet) { return -1 }
        let notOn: [Int] = candidates.indices.filter { (i: Int) -> Bool in
            return farFromOthers(candidates[i]) && !spots.contains(where: { standsOn(feet: candidates[i], spot: $0) }) &&
                !overlapsSomeone(candidates[i])
        }
        return notOn.kMinBy { distance($0) } ?? -1
    }

    // Kotlin positional call forms.
    static func standsOn(_ feet: Ground, _ spot: Ground) -> Bool {
        return standsOn(feet: feet, spot: spot)
    }
    static func hides(_ feet: Ground, _ spot: Ground, _ body: Body, _ view: View) -> Bool {
        return hides(feet: feet, spot: spot, body: body, view: view)
    }
    static func overlaps(_ a: Person, _ b: Person, _ view: View) -> Bool {
        return overlaps(a: a, b: b, view: view)
    }
    static func covers(_ feet: Ground, _ spot: Ground, _ body: Body, _ view: View) -> Bool {
        return covers(feet: feet, spot: spot, body: body, view: view)
    }
    static func coversAny(_ feet: Ground, _ spots: [Ground], _ body: Body, _ view: View) -> Bool {
        return coversAny(feet: feet, spots: spots, body: body, view: view)
    }
    static func freeOf(_ spot: Ground, _ people: [Person], _ view: View) -> Bool {
        return freeOf(spot: spot, people: people, view: view)
    }
    static func readingPlace(_ usual: Ground, _ spots: [Ground], _ candidates: [Ground], _ others: [Ground], _ body: Body,
                             _ view: View) -> Int {
        return readingPlace(usual: usual, spots: spots, candidates: candidates, others: others, body: body, view: view)
    }
    static func stepAside(_ feet: Ground, _ spots: [Ground], _ candidates: [Ground], _ others: [Ground], _ body: Body,
                          _ view: View, _ people: [Person] = []) -> Int {
        return stepAside(feet: feet, spots: spots, candidates: candidates, others: others, body: body, view: view,
                         people: people)
    }
}
