import XCTest
@testable import MinikTripleShot

// Port of the Android unit test view/OneOnOneBlockOddsTest.kt (Android 26e145b, new in 890dd28; 0cb95e1: the old points
// keep the pictures' scale of that time): the same two cases, shots and numbers, statement by statement, on the sim
// ported beside it (OneOnOneBlockShots).
// iOS differences:
// - Run time. On the JVM the two cases take about 16 s and 4 s (3000 shots for each of the 144 pairs, the person's 1000
//   shots at 15 tap moments, each followed at the 1/180 s physics step, before and after); a Debug (-Onone) iOS test
//   build is many times slower, so they would add minutes to every CI run. They run when the environment variable
//   TRIPLESHOT_BLOCK_ODDS is 1 (XCTSkipUnless); fewer shots are not a way out, the 15 % before/after assertions need all
//   3000 (on the JVM 1000, 600, 400 or 300 shots per pair put the before/after ratio at 0.82-0.92 and fail them). What
//   always runs is testNobodyIsShutOutAgainstItself: the first case's last assertion (every blocker whose hand gets above
//   2.4 m blocks itself in more than 0.2 % of the 3000 shots), with the same shots and numbers; it needs only the 12
//   pairs of a character with itself (`rates.after[j][j]` is OneOnOneBlockShots.ruleRate of that pair).
// - Kotlin reads each picture's width and height from its WebP header in res/drawable-nodpi (R.drawable's fields give the
//   names); a drawable id here is its name and `size` reads TripleShot/Res/drawable-sizes.json (AResources.drawablePixelSize,
//   checked against every file's pixels by VisualsTests.testEveryReferencedDrawableIsADrawableNodpiImage).
// - The reports Kotlin writes to build/reports/ are printed and written to the temporary directory.
// - Kotlin `Pair<String, Boolean>` map keys are the Hashable `Shown`; `FloatArray` is `[Float]`; `copy(ballSourceX = null,
//   ballSourceY = null)` is a mutated copy; `average()` of Floats is `kotlinAverage` (a Double); `sortedByDescending`
//   (stable) sorts by the value, then by the index; `String.format` is AFormat.format (the US locale where Kotlin gives
//   it); kotlin.math `sin` / `sqrt` on Float are `ksin` / `ksqrt`, `maxOf` on Float is `kmax`; the default `liftScale =
//   computer.liftScale` is the constant COMPUTER_LIFT_SCALE (Swift default arguments cannot read instance members).

/**
 * 1-on-1 block odds before and after the hand came from the body (owner 2026-12-06, game/BlockHand), on the same shots
 * (game/OneOnOneBlockShots): the computer blocks the person's jump shot, its jump starting at the release; and the person
 * blocks the computer's, tapping 0.1 s before the release (the tap's block lasts 0.28 s).
 *
 * Before, the hand was the ball point of the block picture that decided the block (the old picture with both arms up for
 * Dunkicorn, Ace 23, Buddy 23, Rooza, BOB, Kyra and Gaya; for the others their own picture, which had no ball point, so
 * the renderer's stand-in point at the chest), in the view shown toward the shooter (TripleShotCourtView.oneOnOneActionFacing),
 * raised by the drawn block jump; the hand's catch radius was (0.38 + 0.12 x Blocking) x BlockRules.handRadiusScale(reach).
 * Now it is BlockHand's. Writes build/reports/one_on_one_block_odds.txt and one_on_one_block_hand_gap.txt.
 */
final class OneOnOneBlockOddsTests: XCTestCase {

    private let ids = TripleShotCharacterRoster.all.map { $0.id }
    private func r(_ id: String) -> BasketballRatings { return TripleShotCharacterRoster.find(id)!.ratings }
    private func name(_ id: String) -> String { return TripleShotCharacterRoster.find(id)!.displayName }

    private lazy var spots: [OneOnOneBlockShots.Spot] = OneOnOneBlockShots.spots(3000)

    /// iOS: the two Android cases run only with TRIPLESHOT_BLOCK_ODDS=1 (see the file comment).
    private func requireLongRun() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["TRIPLESHOT_BLOCK_ODDS"] == "1",
                          "1-on-1 block odds over every pair take minutes in a Debug build: set TRIPLESHOT_BLOCK_ODDS=1")
    }

    // ---- The old deciding point (as TripleShotPremiumRenderer.socket found it) and the drawn hand -------------------------

    /** Width and height of a picture in pixels (Kotlin: its WebP or PNG header). */
    private func size(_ resId: ADrawableRes) -> (first: Int, second: Int) {
        let s = AResources.drawablePixelSize(resId)
        precondition(s.width > 0 && s.height > 0, "no file for \(resId)")
        return (first: s.width, second: s.height)
    }

    /** The ball point of a block picture from the feet: metres to the camera's right, up, toward the camera. */
    private func point(_ id: String, _ frame: CharacterSpriteFrame, _ mirrored: Bool, _ inFront: Bool,
                       then: Bool = false) -> [Float] {
        let left = BasketballLeftArt.instead(frame: frame, flipped: mirrored != TripleShotHandSockets.drawnFacingLeft(resId: frame.resId))
        let f = left ?? frame
        let wh = size(f.resId)
        let w = wh.first, h = wh.second
        // [then]: the real-height scale the pictures had before 2026-12-06; Ace 23's smaller picture (PlayerSize.PICTURE_FIT,
        // 2026-12-09) is not a block rule and must not move that comparison.
        let fitThen: Float = then ? (PlayerSize.PICTURE_FIT[id] ?? 1) : 1
        let scale: Float = PlayerSize.characterScale(characterId: id) / fitThen
        let height = PlayerSize.pictureHeightM(heightDp: f.targetHeightDp!) * scale
        let width = height * Float(w) / Float(h)
        // A picture without a ball point: the renderer's stand-in point (TripleShotPremiumRenderer.socket).
        var x: Float = f.hasBallAnchor ? (f.ballSourceX! / Float(w) - f.anchorX01) * width
            : PlayerSize.scaledM(authoredM: 0.22, characterScale: scale)
        var y: Float = f.hasBallAnchor ? (f.anchorY01 - f.ballSourceY! / Float(h)) * height
            : PlayerSize.scaledM(authoredM: 1.25, characterScale: scale)
        if let it = TripleShotHandSockets.shotBall(resId: f.resId) {
            x = (it[0] - f.anchorX01) * width; y = (f.anchorY01 - it[1]) * height
        }
        if mirrored != (left != nil || TripleShotHandSockets.drawnFacingLeft(resId: f.resId)) { x = -x }
        return [x, y, inFront ? Float(0.2) : Float(-0.2)]
    }

    private let remade: Set<String> = ["unicorn_32", "ace_23", "buddy_23", "rooza", "bob", "kyra_original", "kyra"]

    private func oldBase(_ id: String) -> CharacterSpriteSet {
        return id == "kyra_original" ? BasketballFeedbackArt.kyra
            : BasketballFeedbackArt.folded(old: BasketballSpriteCompletion.find(id: id)!)
    }

    private func pick(_ a: CharacterDirectionalActionSprites, _ view: String) -> CharacterSpriteFrame {
        switch view {
        case "front": return a.front
        case "back": return a.back
        default: return a.side
        }
    }

    /**
     * The picture that decided a block before: the old both-arms-up picture of a remade character (Gaya's with wings
     * spread); the own picture of the others, which had no ball point until 2026-12-06.
     */
    private func decidingFrame(_ id: String, _ view: String) -> CharacterSpriteFrame {
        if remade.contains(id) {
            let it = pick(oldBase(id).block!, view)
            return id == "kyra" && SpriteSet.SPREAD_WINGS_IN_AIR ? BasketballSpreadWings.spreadOf(frame: it) : it
        }
        var own = drawnFrame(id, view)
        own.ballSourceX = nil
        own.ballSourceY = nil
        return own
    }

    /** The block picture the game draws now. */
    private func drawnFrame(_ id: String, _ view: String) -> CharacterSpriteFrame {
        return pick(TripleShotCharacterVisualCatalog.find(characterId: id)!.block!, view)
    }

    /** One way a 1-on-1 block picture is shown: the view and whether it is mirrored (Kotlin `Pair<String, Boolean>`). */
    private struct Shown: Hashable {
        let view: String
        let mirrored: Bool
        init(_ view: String, _ mirrored: Bool) { self.view = view; self.mirrored = mirrored }
    }

    /** (view, mirrored) for the four ways a 1-on-1 block picture is shown. */
    private let shown: [Shown] = [Shown("front", false), Shown("back", false), Shown("side", false), Shown("side", true)]

    /**
     * Kotlin `ids.associateWith { id -> shown.associateWith { (v, m) -> point(id, frame(id, v), m, v != "back") } }`; the
     * deciding (old) points with `then = true`.
     */
    private func pointTable(deciding: Bool) -> [String: [Shown: [Float]]] {
        var out: [String: [Shown: [Float]]] = [:]
        for id in ids {
            var m: [Shown: [Float]] = [:]
            for s in shown {
                let frame = deciding ? decidingFrame(id, s.view) : drawnFrame(id, s.view)
                m[s] = point(id, frame, s.mirrored, s.view != "back", then: deciding)
            }
            out[id] = m
        }
        return out
    }

    private lazy var oldPoints: [String: [Shown: [Float]]] = pointTable(deciding: true)
    private lazy var drawnPoints: [String: [Shown: [Float]]] = pointTable(deciding: false)

    /**
     * The view the computer's block picture shows toward the shooter [dx], [dz] world metres away on the floor
     * (TripleShotCourtView.oneOnOneActionFacing on the test emulator: 22 dp in depth, 34 dp across).
     */
    private func view(_ dx: Float, _ dz: Float) -> Shown {
        let depth: Float = Float(22) * Float(0.017) / Float(1.5625) * Float(2.625)
        let across: Float = Float(34) * Float(0.014) / (Float(1.5625) * Float(0.92)) * Float(2.625)
        if dz <= -depth { return Shown("back", false) }
        if dz >= depth { return Shown("front", false) }
        if abs(dx) >= across { return Shown("side", dx < 0) }
        if dz >= 0 { return Shown("front", false) }
        return Shown("back", false)
    }

    /**
     * Who blocks: the drawn block jump (27 dp x [liftScale] x 1.78, the Jumping rating's scale; 1.42 for the computer,
     * 1.48 for the person), the moments the jump may start (s after the release, each as likely; the person taps at any
     * of them) and how long the block is on from the jump's start.
     */
    private final class Blocker {
        let label: String
        let liftScale: Float
        let jumpStarts: [Float]
        let windowS: Float
        let spots: Int

        init(_ label: String, _ liftScale: Float, _ jumpStarts: [Float], _ windowS: Float, _ spots: Int) {
            self.label = label
            self.liftScale = liftScale
            self.jumpStarts = jumpStarts
            self.windowS = windowS
            self.spots = spots
        }
    }

    /// Kotlin `computer.liftScale`, the default of `pictureHand`.
    private static let COMPUTER_LIFT_SCALE: Float = 1.42

    private let computer = Blocker("computer blocks the person's shot (its jump starts at the release)",
                                   OneOnOneBlockOddsTests.COMPUTER_LIFT_SCALE, [0], OneOnOneBlockShots.COMPUTER_WINDOW_S, 3000)
    private let person = Blocker("person blocks the computer's shot, tapping at any moment from 0.15 s before to 0.27 s after the release",
                                 1.48, (0..<15).map { Float(-0.15) + Float(0.03) * Float($0) }, OneOnOneBlockShots.PERSON_WINDOW_S, 1000)

    /** The drawn block jump [t] s after the release when it started at [jumpStartS], with [liftScale]. */
    private func drawnLift(_ jumping: Int, _ t: Float, _ jumpStartS: Float, _ liftScale: Float) -> Float {
        let p: Float = (t - jumpStartS) * 1000 / Float(BlockHand.JUMP_MS)
        if p <= 0 || p >= 1 { return 0 }
        let lift: Float = Float(27) * liftScale * Float(1.78) * Float(0.012) * PlayerBody.jumpScale(jumping: jumping)
        return lift * ksin(p * Float(Double.pi))
    }

    /** A picture's point in the court ([points]) at [t] s for [blocker] in [shot] (the computer's jump at the release unless given). */
    private func pictureHand(_ points: [Shown: [Float]], _ blocker: BasketballRatings, _ shot: OneOnOneBlockShots.Shot, _ t: Float,
                             _ jumpStartS: Float = 0, _ liftScale: Float = OneOnOneBlockOddsTests.COMPUTER_LIFT_SCALE) -> [Float] {
        let p = points[view(shot.shooterX - shot.blockerX, shot.shooterZ - shot.blockerZ)]!
        let x: Float = shot.blockerX + p[0] * TripleShotWorldMath.RIGHT_X - p[2] * TripleShotWorldMath.RIGHT_Z
        let y: Float = p[1] + drawnLift(blocker.jumping, t, jumpStartS, liftScale)
        let z: Float = shot.blockerZ + p[0] * TripleShotWorldMath.RIGHT_Z + p[2] * TripleShotWorldMath.RIGHT_X
        return [x, y, z]
    }

    private func oldRadius(_ shooter: BasketballRatings, _ blocker: BasketballRatings) -> Float {
        let reach = BlockRules.reach01(shooter.heightM, shooter.jumping, blocker.heightM, blocker.jumping)
        return (Float(0.38) + Float(0.12) * Float(blocker.blocking) / Float(100)) * (reach * Float(1.15)).coerceAtMost(1.15)
    }

    private final class Rates {
        let before: [[Float]]
        let after: [[Float]]
        init(_ before: [[Float]], _ after: [[Float]]) { self.before = before; self.after = after }
    }

    /** [i] shoots, [j] blocks. */
    private func rates(_ who: Blocker) -> Rates {
        let n = ids.count
        var before = [[Float]](repeating: [Float](repeating: 0, count: n), count: n)
        var after = [[Float]](repeating: [Float](repeating: 0, count: n), count: n)
        let starts = Float(who.jumpStarts.count)
        for i in 0..<n {
            for j in 0..<n {
                let s = r(ids[i]); let b = r(ids[j])
                var shots = 0; var oldShare: Float = 0; var newShare: Float = 0
                let radius = oldRadius(s, b)
                let points = oldPoints[ids[j]]!
                for spot in spots.prefix(who.spots) {
                    guard let shot = OneOnOneBlockShots.shot(spot, s, b) else { continue }
                    shots += 1
                    var oldCount = 0
                    for start in who.jumpStarts {
                        if OneOnOneBlockShots.blocked(shot, radius, kmax(0, start), start + who.windowS, { t in
                            self.pictureHand(points, b, shot, t, start, who.liftScale)
                        }) { oldCount += 1 }
                    }
                    oldShare += Float(oldCount) / starts
                    var newCount = 0
                    for start in who.jumpStarts where OneOnOneBlockShots.ruleBlocks(shot, b, who.windowS, start) { newCount += 1 }
                    newShare += Float(newCount) / starts
                }
                before[i][j] = oldShare / Float(shots)
                after[i][j] = newShare / Float(shots)
            }
        }
        return Rates(before, after)
    }

    private lazy var computerRates: Rates = rates(computer)
    private lazy var personRates: Rates = rates(person)

    private func column(_ m: [[Float]], _ j: Int) -> [Float] { return m.indices.map { m[$0][j] } }
    private func mean(_ m: [[Float]]) -> Float { return Float(kotlinAverage(m.flatMap { $0 })) }
    private func pct(_ x: Float) -> String { return AFormat.format(ALocale.US, "%5.1f%%", Float(100) * x) }

    /** The team games' chance for the same pair: a defender who went up, right on the shooter, in front of him. */
    private func team(_ shooter: BasketballRatings, _ blocker: BasketballRatings) -> Float {
        return BlockRules.jumpShotBlockChance(
            BlockRules.reach01(shooter.heightM, shooter.jumping, blocker.heightM, blocker.jumping), blocker.blocking)
    }

    private func writeReport(_ report: String, _ file: String) {
        print(report)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(file)
        try? report.write(to: url, atomically: true, encoding: .utf8)
    }

    func testBlocksFollowTheBodyAndStayAsFrequentOverall() throws {
        try requireLongRun()
        let rates = computerRates
        let n = ids.count
        var report = "1-on-1 block odds per blocker, the average over all 12 shooters\n"
        for (who, m) in [(computer, rates), (person, personRates)] {
            report += "\(who.label), \(who.spots) spots per pair\n"
            report += AFormat.format("%-10s %6s %4s %4s  %8s %8s   (vs itself: before / after)   team game*\n",
                                     "blocker", "height", "jump", "blk", "before", "after")
            // Kotlin `sortedByDescending` is stable: equal averages keep their order.
            let order = ids.indices.sorted { a, b in
                let va = kotlinAverage(column(m.after, a)), vb = kotlinAverage(column(m.after, b))
                return va != vb ? va > vb : a < b
            }
            for j in order {
                let b = r(ids[j])
                let teamAverage = Float(kotlinAverage(ids.map { team(r($0), b) }))
                report += AFormat.format(ALocale.US, "%-10s %5.2fm %4d %4d  %8s %8s   (%s / %s)   %s\n", name(ids[j]), b.heightM,
                                         b.jumping, b.blocking, pct(Float(kotlinAverage(column(m.before, j)))),
                                         pct(Float(kotlinAverage(column(m.after, j)))), pct(m.before[j][j]), pct(m.after[j][j]),
                                         pct(teamAverage))
            }
            var allTeam: [Float] = []
            for s in ids { for b in ids { allTeam.append(team(r(s), r(b))) } }
            report += "all pairs: before \(pct(mean(m.before))), after \(pct(mean(m.after))), team game* " +
                "\(pct(Float(kotlinAverage(allTeam))))\n\n"
        }
        report += "* team game: a computer defender who went up, right on the shooter and in front of him " +
            "(BlockRules.jumpShotBlockChance: \(javaString(BlockRules.JUMP_SHOT_MAX_CHANCE)) x reach01 x skill01)\n\n"
        for (title, m) in [("computer blocks, before", rates.before), ("computer blocks, after", rates.after)] {
            report += AFormat.format("\(title): rows = shooter, columns = blocker\n%-10s", "")
            for id in ids { report += AFormat.format("%10s", String(name(id).prefix(9))) }
            report += "\n"
            for i in 0..<n {
                report += AFormat.format("%-10s", String(name(ids[i]).prefix(10)))
                for j in 0..<n { report += AFormat.format("%10s", pct(m[i][j])) }
                report += "\n"
            }
            report += "\n"
        }
        writeReport(report, "one_on_one_block_odds.txt")

        // Overall as often as before (within 15 %), so 1-on-1 gets neither easier nor harder.
        XCTAssertEqual(1, mean(rates.after) / mean(rates.before), accuracy: 0.15, report)
        // Both ways together (the computer's blocks and the person's) too.
        XCTAssertEqual(1, (mean(rates.after) + mean(personRates.after)) / (mean(rates.before) + mean(personRates.before)),
                       accuracy: 0.15, report)
        // The order follows the ratings: a blocker at least as tall, springy and good at blocking as another blocks at
        // least as often.
        for a in 0..<n {
            for b in 0..<n {
                let x = r(ids[a]); let y = r(ids[b])
                if a != b && x.heightM >= y.heightM && x.jumping >= y.jumping && x.blocking >= y.blocking {
                    XCTAssertTrue(kotlinAverage(column(rates.after, a)) >= kotlinAverage(column(rates.after, b)),
                                  "\(ids[a]) vs \(ids[b])\n\(report)")
                }
            }
        }
        // Nobody is shut out against a shooter of their own size (themselves), except a blocker whose hand cannot get above
        // 2.4 m (Buddy 23, 1.28 m, Jumping 70, Blocking 35: his own ball still has to climb to a 3.05 m rim).
        for j in 0..<n where PlayerBody.rimReachM(r(ids[j]).heightM, r(ids[j]).jumping) >= 2.4 {
            XCTAssertTrue(rates.after[j][j] > 0.002, "\(ids[j]) vs itself\n\(report)")
        }
    }

    /**
     * iOS only, always run: the last assertion of testBlocksFollowTheBodyAndStayAsFrequentOverall with the same 3000
     * shots. The computer's rate against itself (`rates.after[j][j]`: its jump at the release, on for
     * COMPUTER_WINDOW_S) is OneOnOneBlockShots.ruleRate of the pair.
     */
    func testNobodyIsShutOutAgainstItself() {
        for id in ids where PlayerBody.rimReachM(r(id).heightM, r(id).jumping) >= 2.4 {
            let rate = OneOnOneBlockShots.ruleRate(r(id), r(id), spots)
            XCTAssertTrue(rate > 0.002, "\(id) vs itself: \(rate)")
        }
    }

    func testTheDrawnHandIsCloseToTheRuleHandAtTheContact() throws {
        try requireLongRun()
        var report = "Gap at the contact (world m; 1.485 world m per real m): rule hand to drawn high hand (and how much of " +
            "it is height: + drawn hand higher), and the old deciding point to the drawn hand\n"
        var worst: Float = 0
        for id in ids {
            let b = r(id)
            var count = 0; var sumNew: Float = 0; var maxNew: Float = 0; var sumOld: Float = 0; var sumUp: Float = 0
            for shooter in ids {
                let s = r(shooter)
                for spot in spots {
                    guard let shot = OneOnOneBlockShots.shot(spot, s, b) else { continue }
                    let radius = BlockHand.touchRadiusWorldM(b.blocking)
                    var t: Float = 0
                    while t <= OneOnOneBlockShots.COMPUTER_WINDOW_S {
                        let ball = shot.ball(t)
                        let hand = OneOnOneBlockShots.ruleHand(shot, b, t)
                        if dist(ball, hand) <= radius {
                            let drawn = pictureHand(drawnPoints[id]!, b, shot, t)
                            let old = pictureHand(oldPoints[id]!, b, shot, t)
                            let gap = dist(hand, drawn)
                            count += 1; sumNew += gap; maxNew = kmax(maxNew, gap); sumOld += dist(old, drawn); sumUp += drawn[1] - hand[1]
                            break
                        }
                        t += OneOnOneBlockShots.STEP_S
                    }
                }
            }
            if count == 0 { continue }
            worst = kmax(worst, sumNew / Float(count))
            report += AFormat.format(ALocale.US, "%-10s blocks %5d  rule->drawn mean %.2f max %.2f (height %+.2f)   old point->drawn mean %.2f\n",
                                     name(id), count, sumNew / Float(count), maxNew, sumUp / Float(count), sumOld / Float(count))
        }
        writeReport(report, "one_on_one_block_hand_gap.txt")
        XCTAssertTrue(worst < 1.2, report)
    }

    private func dist(_ a: [Float], _ b: [Float]) -> Float {
        let dx = a[0] - b[0]; let dy = a[1] - b[1]; let dz = a[2] - b[2]
        return ksqrt(dx * dx + dy * dy + dz * dz)
    }
}
