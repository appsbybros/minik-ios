import Foundation

// Port of view/TripleShotTeamCourtView.kt (Android 01d5c69), PART 1: Kotlin lines 1-4586 at 01d5c69 (1-4575 at 26e145b,
// 1-4505 at 35474fa and 4ca74e4, 1-4499 at 111205e, 1-4454 at b0a04a9,
// 1-4389 at 6b21d6b, 1-4266 at fea74ed, 1-4007 at 2ba5512, 1-3939 at 69f01a4), statement by statement (spec 11-team1). DESIGN 2.9 / 2.10: this file declares the class, every stored property of the WHOLE
// Kotlin class (including the ones Kotlin declares after line 3939: lastSpeedLogAt L4907, leagueLabelColors L5336
// and the premium* presentation timers and swishPlayedFor L5373-5375), the initialiser, every override of the whole
// file (onDraw L5346 is a forwarding stub to `onDraw_impl` in part 2), the nested types of lines 1-3939 (incl.
// ShotMotion, MoveTrail and PassIntent) and every method of lines 1-3939 (including all of updateOpponentOffense,
// L3589-3909, and aiClockSecondsLeft / startAiShot / fmt2, L3911-3938). Part 2 (TripleShotTeamCourtView+Part2.swift:
// L3940-5926 incl. the companion object constants, the `Transform` type and helpers such as currentBallHandler,
// giveBall, the loose ball and rebound physics, updateCamera, transform, dp) is an extension.
// The `L...` line numbers in the comments and MARKs below are the Kotlin line numbers of the earlier port (8cbb29e);
// the code is the 69f01a4 code.
// Ported up to Android 01d5c69 (from 26e145b), the owner's "a throw-in can be stolen" of 2026-12-10 (4366215, ca17c01,
// 682bb08; part 2 holds most of it): passBall's interceptor search is the method likeliestInterceptor (Kotlin
// `Pair<Actor?, Float>` -> `(first:, second:)`), shared with the throw-in. Kotlin's debug-only `qaForceInboundSteal`
// (L6019-6023, set only by the debug InboundLab through TripleShotQaActivity's "forceInboundSteal" extra) is not
// ported (DESIGN 3: no debug launch extras on iOS); part 2's qaStealForced is always the release value, false.
// Ported up to Android 26e145b (from 4ca74e4), the owner's review of 2026-12-09, items 7.2-7.5 (ae68165, 97f5327, c8af690,
// e8eb5be, db1bba9; part 2 holds most of it): in a match every restart after a dead ball is a real inbound
// (game/InboundRules): startPossession hands over to startInbound when a ball lies dead or after a basket (the
// baseline formation stays for the practice drills), the clocks stop from the basket or whistle until the catch
// (possessionStartedAt 0), and the throw-in cannot be intercepted; aiRunnable moves the dead ball (followDeadBall) and
// the inbound (updateInbound); the dead ball and the inbound survive the runtime state ("deadBall", "inboundTeam",
// "inboundAfterBasket"); clearForQuestion marks the court covered (questionCoveredCourt) for InboundRules.walks;
// a made shot leaves the ball dropping through the net and bouncing under the basket (startScoredDeadBall).
// The shooter keeps facing the basket ShotFollowThrough.HOLD_AFTER_LANDING_MS after landing (followThroughUntil,
// shotStartFacing, followingThrough L2351-2357, set by startShot and updateShotMotion; the TRIPLE_FACING logs are
// ALog, DEBUG builds only). Stored properties Kotlin declares in part 2's range live here too: reboundWaitSpots
// (ReboundJumpRules waiting spots, L5810), deadBall / inbound / returningInbounderId / questionCoveredCourt /
// returningInbounderUntil (L5989-6007), lastBallDrawnKey (L6773), followThroughLoggedView / facingLogUntil
// (L7267-7268). The nested DeadBall and Inbound classes (L5987, L5991) are declared in part 2.
// Ported up to Android 35474fa (from 111205e): a blocker faces the shooter (or the ball in the air) from take-off to
// landing (Actor.blockFacing, game/BlockFacing; part 2 beginBlockJump and refreshLiveFacing, 521cb6c) at the jump-shot
// block, the alley-oop block, the person's block of a pass in the air and of a shooter on the way up (and part 2's pump
// fake), and another tap while the person's blocker is in the air no longer turns him (stopControlledMovement); a long
// press waits during the pressed teammate's own set screen too (commandScreen, TeamOffBallRules.askedScreenWaits,
// bb21382); yieldScreen also drops a screen whose ball handler passed (part 2 updateOffBallOffense,
// TeamOffBallRules.keepsScreenTarget, f081296).
// Ported up to Android 111205e (from b0a04a9), the team movement work of 2026-12-04 (game/TeamOffBallRules,
// game/TeamSpacing; part 2 has the spacing, the screen run and the off-ball decision): a268ead one screen at a time
// per team: Actor.screenStartedAt / screenOverAt (saved and restored with the game), cleared with every new
// possession; commandScreen (the person's long press) is refused with R.string.minik_swish_team_screen_wait while a
// teammate's screen is set and not over, and otherwise takes over from a computer teammate on his way (yieldScreen);
// mateScreen / mateScreens / startScreenRun feed TeamOffBallRules.mayScreen and keepsScreen; an alley-oop catcher
// screens nobody. The debug check debugCheckOneScreen (the "twoScreens" TRIPLE_OFFBALL line, stored flag
// debugTwoScreens) runs in DEBUG builds only (`#if DEBUG` in aiRunnable); debugLogPositions and its tags stay unported.
// Ported up to Android b0a04a9 (from 6b21d6b): a defensive tap on the ball or on the dribbler steals even where a
// computer teammate's body is in front (TouchPick.onHandler, isDefensiveTap, tapOnOpponentHandler; 66bd3b9); a tap
// while the arm is still out reaches again as soon as it is back (defensiveTapQueued, TeamStealRules.RETRY_MS;
// 7bcead3); the person's reach takes the ball by the Defender level's share (TeamStealRules.humanStealChance with
// `defenseLevel`; 780eaf2). Debug-build tap logs (logDefensiveTapDown) are debug-QA only and not ported.
// Ported up to Android f5bc7f9 (from 6c38131): defender levels (151bb6a: DefenseTuning for the OPPONENT's defenders,
// TOUGH for the human's AI teammates), the jump starting on the press with layups, dunks, fadeaways and drifts
// planned in floor metres (82eb337, TeamShotMechanics), the release meter callbacks and the release result (41e575c),
// the painted 3-point line per side and a dunk when reasonably free (04b5e70), the shot release at its own moment
// after a slow frame (4562b00) and no computer steal in the first 1.2 s of a human possession (f5bc7f9).
// Ported up to Android 69f01a4 (from 8cbb29e), the team-game owner feedback of 2026-12-01 (game/TeamPlayRules):
// - e62a875 a tap on the ball or its handler on defense runs the controlled defender to the ball (it bends around
//   bodies in the way) and reaches as soon as it is in range, with a short lunge (TeamStealRules);
// - ebe77d5 a press nearer a teammate than the basket is a pass made when the finger lifts (PassIntent), its distance
//   from the drawn body sets how far off line the ball goes; interception by the ball's real path, the receiver runs
//   to an off-line ball, catches by its reach, and 225aee4 a missed catch carries on into the rebound physics;
// - 8aa3529 the passer faces the pass in its own back half; in the front court a pass against a run is a no-look fake;
// - 0260a47 a free player very close to the rim and going to it dunks (the rim contest counts a trailing defender a
//   third; the person's run is remembered 0.9 s; a computer handler dunks at once);
// - 7509fd9 alley-oops: a cutter freed by a screen sometimes goes up, the lob (the person's tap on the cutter or a
//   computer passer's timing) must reach the hands near the top of the jump; pass and cut (double tap) for the person,
//   who can jump at the rim for a lob from a computer teammate and throw it down in the air; the old double-tap
//   alley-oop (startAlleyOop) is gone;
// - a3f8ec2 / 7dcf388 missed shots, blocks and missed lobs become a loose ball on a ReboundPhysics path (off the rim
//   or glass, bouncing and rolling, out of bounds at a bounce beyond the court) with its own random numbers
//   (`reboundRandom`), the rim / glass / floor / net sounds, and the computer runs to where the ball can be taken.
// Ported up to Android 2ba5512 (from 69f01a4), the owner's dribble feedback of 2026-12-02:
// - feed623 no double dribble: `dribbleHold` (game/DoubleDribble) is picked up by a computer pump fake (part 2) and
//   given back by every catch, rebound, steal and new possession; a player who ended the dribble holds the ball in
//   the two-hand picture (withBallMotion), may pivot but not travel, and the computer then passes or shoots
//   (DoubleDribbleRules.choice in updateOpponentOffense); the person's crossover, spin or move with a picked-up ball
//   is a "Double dribble!" turnover (personDoubleDribbled); the state survives a rotation;
// - feed623 a no-look pass leaves from the hand on the receiver's side of the run picture (passReleaseWorld,
//   game/PassRelease) instead of the two-hand passing picture;
// - ac5edd6 after a crossover the next team bounce starts from the hand that caught it (DribbleBall.phase01).
// The `L...` numbers stay those of 8cbb29e.
// Ported up to Android fea74ed (from 2ba5512 = 8720cf8), the owner's team feedback of 2026-12-02/03:
// - 90221c6 / 51d6a7f / cac5bf8 / fc99fd6 give and go (game/GiveAndGoRules): the double tap keeps the person on the
//   passer; the computer holder reads the person's run (lobToCuttingPerson, a lob caught on the floor under the rim:
//   dropLobToPerson; a pass that leads the running person: personPassLead, and the person steps to it), passes to an
//   open third teammate, keeps the ball (holderWaits) or shoots (holderShoots); between two computer teammates the
//   person keeps their own player;
// - 90221c6 / 4b59d71 / bf28bdf moving without the ball for both teams (game/TeamOffBallRules, part 2: decideOffBallMove,
//   runOffBallPlan; the catch shot that fits the move, maybeCatchAndShoot); the computer handler's extra screen call
//   is gone;
// - bfd07e6 the computer handler dribbles around a guard in his way (BallHandlerRules, part 2: dribbleWay), a ball
//   just caught is not stripped (CATCH_PROTECT_MS), rim finishes on a catch only through a free lane;
// - cd8882f / 6735fa6 the person's teammates defend at Normal (TeamDefenseLevels: personsTeamDefense), computer-on-
//   computer steals and interceptions are scaled by 0.3, a teammate helps at the rim (part 2: rimHelperId);
// - 60dbfad one contested-finish rule for both teams (RimFinishRules: rimFinishContest01 / contestedRimPercent in
//   humanBasePercent and startAiShot) and open catch-and-shoot jumpers (OpenShotRules, part 2: maybeOpenCatchJumper);
// - c46650b / 6a25958 dunks over the rim (game/DunkPath: DunkContact, dunkGlide, dunkTakeOffClearOfRing, the push
//   through the ring in animateBallArcSource), bad1ea6 shots face the basket at its real angle (shotFacing,
//   game/SpriteFacing), 58296b9 the drawn body for pass taps is PlayerSize.WORLD_SCALE bigger;
// - 33e7e87 / fa940d5 each basket's net reacts (game/NetReaction: netClocks, startBasketNetReaction) and
//   netSettleRemainingMs tells the match how long the net still moves; 77106e2 / 1dd9986 every
//   TripleShotCourtCatalog.teamCourtIds court plays on the same baskets (geometryProfile).
// Ported up to Android 6b21d6b (from fea74ed), the owner's feedback of 2026-12-03:
// - d01feaf real heights: the role and matchup scores weigh BasketballRatings.sizeRating (the old 0..100 height),
//   rim finishes count heights and jumps (RimFinishRules.defenderContest01), the person's reach by StealOdds
//   (TeamStealRules.humanStealChance), the drawn body for taps follows PlayerSize.characterScale (bodyOffsetPx);
// - 30884dd / 2720e9a the bounce rhythm follows the running speed (Actor.dribbleClock, game/DribbleClock, from the
//   catch and the end of a crossover), a dunk only when the hand clears the rim (planShot: game/DunkReach), the
//   person's reach goes for the ball in the dribbling hand and its picture stays up StealReach.POSE_MS
//   (stealReachBallDx);
// - 9a6e3a4 / 857d370 computer defenders go up with a jump shooter and may block it at the release
//   (jumpShotBlockers, maybeAiJumpShotBlocker, aiJumpShotBlocked: BlockRules), the person's block tap and the
//   alley-oop block by reach and Blocking (BlockRules);
// - 7a66b3d / 527f7de eight views: BasketballVisualMotion turns the camera's floor directions (cameraRightX/Z) and
//   aims shooters at the basket at the real angle (faceNow aimAtBasket, aimTowardDeg, shotAimDeg);
// - cbbbcf9 the alley-oop call isolates the name in its sentence (PlayerNameText.isolate).
// Not ported (debug-QA only, DESIGN 3): `debugForceAlley` (always the release value, false), `debugScreenAt` and
// `debugLogPositions` (screen points logged for adb tap scripts in debug builds).
//
// Conventions (DESIGN 2.1-2.5):
// - Every Kotlin name is kept; Kotlin `private` members are `internal` (the class is split over several files).
//   Argument labels are the Kotlin parameter names, so cross-part calls are e.g. `distanceToHoop(a: actor)`.
// - Units are Android pixels (AndroidKit). Simulation state lives in the 1672 x 941 "source" space; the virtual 2D
//   camera of part 2 (`transform()`) is kept although nothing is drawn with it (spec 11 section 2.5).
// - Numbers: Float/Int/Int64 exactly as Kotlin (`Int * Float` promotes the Int first, `Long / Float` is
//   `toFloat() / x`, `kotlin.math.sin/sqrt/hypot(Float)` go through ksin/ksqrt/khypot). Long expressions are split
//   into sequential Float statements in the Kotlin evaluation order (no reassociation).
// - Random: the single bit-exact KotlinRandom `random`; every roll sits in the same short-circuit position as in
//   Kotlin, so a roll is drawn only when every earlier operand of its condition held.
// - First max/min: kMaxBy / kMinBy (Kotlin maxByOrNull / minByOrNull, first extreme wins); stable descending sort:
//   kSortedByDescending. `defensiveAssignments` and `touchPicks` are insertion-ordered KLinkedMaps (LinkedHashMap).
// - Clocks: gameTime() = SystemClock.elapsedRealtime() minus paused time; the 32 ms AI tick is View.postDelayed;
//   postAction uses a main-looper AHandler (AndroidKit Handler semantics); System.nanoTime() = ASystem.nanoTime().
// - Touch: AndroidKit delivers Android MotionEvents (pointer ids, ACTION_POINTER_DOWN/UP); the AOSP GestureDetector
//   port (AGestureDetector: 300 ms tap confirmation, 40-300 ms double tap, 400 ms long press, 8 dp slop) runs first,
//   then the raw pointer state machine, exactly as Kotlin.
//
// Not ported (dead on Android, spec 11 sections 3.3 and 8.4): `atmosphereRenderer` (L259, the base class draws the
// weather) and the eight legacy Canvas paints (L414-454: ballPaint, ballLinePaint, labelPaint, controlRingFill,
// controlRing, teammateRing, boostBadgePaint, backboardGlassPaint), none of which is ever read.
// Kept although vestigial: currentBallDrawable, TouchPick.ball, the fakeBurst*/lastMoveUpdate actor fields,
// CourtGeometryProfile.nearHoopLayerY, the TRIPLE_INPUT / TRIPLE_PLAY logs (ALog, DEBUG builds only).
// Deliberate type deviation: the `ballSkinResId` Bundle entry is written with putString because iOS drawable ids
// are their Android names (DESIGN 2.7); restoreRuntimeState never reads it (it forces R.drawable.basketball).

/**
 * Local 2v2 / 3v3 court layer.
 *
 * It deliberately lives beside TripleShotCourtView rather than branching the mature 1v1 state
 * machine. The same player renderer, character ratings and photographed court are reused, while
 * team-only concepts (passes, screens, switches, alley-oops and pass interceptions) remain local
 * to this view until the rules are stable enough to share with Live multiplayer.
 */
final class TripleShotTeamCourtView: TripleShotWorldHostView {

    enum Team: String, KotlinEnum {
        case HUMAN
        case OPPONENT
    }

    /**
     * Stable basketball roles for local team play. Roles are chosen once from the selected roster
     * and then guide spacing/decision-making; they are not hard restrictions on what a player can do.
     */
    enum TeamRole: String, KotlinEnum {
        case POINT_GUARD
        case WING
        case INTERIOR
    }

    enum DefenseScheme: String, KotlinEnum {
        case MAN_TO_MAN
        case ZONE
    }

    enum BallFlightKind: String, KotlinEnum {
        case NONE
        case PASS
        case SHOT
        case ALLEY_OOP
    }

    /// Kotlin `data class HumanGuidance` (compared by value in notifyHumanGuidanceIfChanged).
    struct HumanGuidance: Hashable {
        var role: TeamRole
        var matchupName: String?
        var defenseScheme: DefenseScheme

        init(role: TeamRole, matchupName: String?, defenseScheme: DefenseScheme) {
            self.role = role
            self.matchupName = matchupName
            self.defenseScheme = defenseScheme
        }
    }

    /// Kotlin `data class ActorSnapshot`: a read-only snapshot for hosts and tests.
    struct ActorSnapshot: Hashable {
        var id: String
        var team: Team
        var characterId: String
        var sourceX: Float
        var sourceY: Float
        var hasBall: Bool
        var controlled: Bool
        var boost01: Float

        init(id: String, team: Team, characterId: String, sourceX: Float, sourceY: Float, hasBall: Bool,
             controlled: Bool, boost01: Float) {
            self.id = id
            self.team = team
            self.characterId = characterId
            self.sourceX = sourceX
            self.sourceY = sourceY
            self.hasBall = hasBall
            self.controlled = controlled
            self.boost01 = boost01
        }
    }

    /// Kotlin `interface Listener`. Every callback runs synchronously on the main thread; hosts may re-enter the
    /// view from inside them. The three methods with Kotlin default bodies (`= Unit`) have empty defaults in the
    /// protocol extension below; `onStatus(message:)` is the Kotlin `team = null` default-argument form.
    protocol Listener: AnyObject {
        func onHighlight(team: TripleShotTeamCourtView.Team, event: TrumpetCadence.Event)
        func onTeamBasket(team: TripleShotTeamCourtView.Team, points: Int)
        func onPossessionChanged(team: TripleShotTeamCourtView.Team)
        func onStatus(message: String, team: TripleShotTeamCourtView.Team?)

        /**
         * A message about something happening right now (a steal reach, an alley-oop call): shown at once instead
         * of waiting behind older messages. Screens without a queue just treat it as [onStatus].
         */
        func onActionStatus(message: String, team: TripleShotTeamCourtView.Team?)
        func onShotQuality(percent: Int, visible: Bool)
        func onDeadBall(defaultNextTeam: TripleShotTeamCourtView.Team)

        /** Short-lived UI hint when the user's defensive responsibility actually changes. */
        func onHumanGuidanceChanged(guidance: TripleShotTeamCourtView.HumanGuidance)
        func onShotClock(seconds: Int)
        func onLiveTime(milliseconds: Int64)

        /**
         * Release meter while the controlled player holds a jump shot: [progress01] runs from the press to the
         * landing, the perfect window is [perfectStart01]..[perfectEnd01]. No percentage is shown before release.
         */
        func onShotMeter(progress01: Float, perfectStart01: Float, perfectEnd01: Float, visible: Bool)

        /**
         * The ball left the controlled player's hand: [percent] is the make chance that is rolled, [timing] the
         * release timing (null for a layup or dunk, which release by themselves) and [finish] the kind of shot.
         */
        func onShotReleased(percent: Int, timing: ShotRelease.Timing?, finish: TeamShotPlanner.Finish)

        /** A new question, restart or turnover: hide the last release result. */
        func onShotFeedbackCleared()
    }

    /**
     * One shot in progress, from the press (or the computer's decision) to the landing. Positions are in
     * source units, but they are planned in floor metres (see TeamCourtMetres) so the drift is the same
     * size in every direction.
     */
    /// Kotlin `private class ShotMotion` (a mutable reference: `released` is set from several places).
    final class ShotMotion {
        let plan: TeamShotPlanner.Plan
        let startedAt: Int64
        let startX: Float
        let startY: Float
        let takeOffX: Float
        let takeOffY: Float
        let landX: Float
        let landY: Float
        /** Layup / dunk steps (or an alley-oop run) before the take-off. */
        let approachMs: Int64
        /** Knees bend before a jump shot leaves the floor (ShotRelease.GATHER_MS). */
        let gatherMs: Int64
        let airMs: Int64
        /** The controlled player's jump shot: released by lifting the finger. */
        let timed: Bool
        /** Make chance before the release timing, in percent. */
        let basePercent: Float
        /** Zone shooting rating that sets the perfect window. */
        let zoneRating: Int
        /** Alley-oop: the ball arrives by itself at the top, this actor only catches and slams it. */
        let alleyOop: Bool

        var released = false
        /** Alley-oop: the lob is in the catcher's hands (in the air). */
        var caught = false
        /** Alley-oop: make chance of the slam, set at the catch (percent); -1 = not set. */
        var finishPercent = -1
        /** Dunk: how the body reaches the rim on the way up (game/DunkPath); null = straight glide. */
        var dunkGlide: DunkPath.Glide? = nil

        init(
            plan: TeamShotPlanner.Plan,
            startedAt: Int64,
            startX: Float,
            startY: Float,
            takeOffX: Float,
            takeOffY: Float,
            landX: Float,
            landY: Float,
            approachMs: Int64,
            gatherMs: Int64,
            airMs: Int64,
            timed: Bool,
            basePercent: Float,
            zoneRating: Int,
            alleyOop: Bool = false
        ) {
            self.plan = plan
            self.startedAt = startedAt
            self.startX = startX
            self.startY = startY
            self.takeOffX = takeOffX
            self.takeOffY = takeOffY
            self.landX = landX
            self.landY = landY
            self.approachMs = approachMs
            self.gatherMs = gatherMs
            self.airMs = airMs
            self.timed = timed
            self.basePercent = basePercent
            self.zoneRating = zoneRating
            self.alleyOop = alleyOop
        }

        var jumpAt: Int64 { return startedAt + approachMs + gatherMs }
        var apexAt: Int64 { return jumpAt + airMs / 2 }
        var landAt: Int64 { return jumpAt + airMs }
    }

    /** Last positions of a player, used to read the direction and speed of a run when a shot starts. */
    final class MoveTrail {
        private var t = [Int64](repeating: 0, count: 16)
        private var x = [Float](repeating: 0, count: 16)
        private var y = [Float](repeating: 0, count: 16)
        private var count = 0
        private var head = 0

        func clear() { count = 0; head = 0 }

        func add(now: Int64, px: Float, py: Float) {
            if count > 0 {
                let last = (head + 15) % 16
                if now == t[last] { x[last] = px; y[last] = py; return }
            }
            t[head] = now; x[head] = px; y[head] = py
            head = (head + 1) % 16
            if count < 16 { count += 1 }
        }

        /** Floor velocity in metres per second over the last [windowMs] of a run that ended at most [staleMs] ago. */
        func velocity(now: Int64, windowMs: Int64 = 320, staleMs: Int64 = 520) -> (first: Float, second: Float) {
            if count < 2 { return (0, 0) }
            let last = (head + 15) % 16
            if now - t[last] > staleMs { return (0, 0) }
            var first = last
            for i in 1..<count {
                let index = (last - i + 16) % 16
                if t[last] - t[index] > windowMs { break }
                first = index
            }
            let dt = (t[last] - t[first]).toFloat() / 1000
            if dt < 0.06 { return (0, 0) }
            return (TeamCourtMetres.metresX(sourceDx: x[last] - x[first]) / dt,
                    TeamCourtMetres.metresZ(sourceDy: y[last] - y[first]) / dt)
        }
    }

    /// Kotlin `private data class Actor`: one player, a mutable reference shared by all logic (spec 11 section 8.1
    /// item 4). Data-class equality is never needed (ids are unique); `==` / hashing are by identity.
    final class Actor: Hashable {
        let id: String
        let team: Team
        let characterId: String
        let profile: TripleShotCharacterProfile
        var x: Float
        var y: Float
        var vx: Float
        var vy: Float
        var hasBall: Bool
        var controlled: Bool
        var facing: TripleShotPlayerRenderer.Facing
        var motion: TripleShotPlayerRenderer.Motion
        var mirror: Bool
        var dribblePhase: Float
        /** Visual bounce amplitude in dp, intentionally matched to the mature 1v1 rhythm. */
        var dribbleBounce: Float
        var dribbleHandSign: Float
        var crossAt: Int64
        var crossFrom: Float
        var crossBehind: Bool
        var spinAt: Int64
        var spinSign: Int
        var fallenUntil: Int64
        let spinSeries: BasketballMoves.SpinSeries
        var jumpPx: Float
        var jumpStarted: Int64
        var jumpUntil: Int64
        var jumpAirMs: Int64
        var screenedUntil: Int64
        var screenTargetId: String?
        var boost01: Float
        var cutUntil: Int64
        var lastAiDecision: Int64
        var lastStealAttempt: Int64
        var screenCooldownUntil: Int64
        var role: TeamRole
        var possessionReceivedAt: Int64
        var lastReboundClaimAt: Int64
        var actionLockUntil: Int64
        var fakeBurstUntil: Int64
        var fakeBurstSign: Float
        /** Last physical AI movement update; used to make speed frame-rate independent. */
        var lastMoveUpdate: Int64
        /** Last time this player actually changed floor position by a meaningful amount. */
        var lastMeaningfulMovementAt: Int64
        var targetX: Float
        var targetY: Float
        var travelScale: Float
        var screenPlantedAt: Int64
        var screenHoldUntil: Int64
        /** On the way to a screen since (with [screenTargetId]); one screen at a time per team (TeamOffBallRules). */
        var screenStartedAt: Int64
        /** The screen this player set is over (TeamOffBallRules.screenOverAt); a teammate's next screen waits for it. */
        var screenOverAt: Int64
        var returnPassId: String?
        var returnPassUntil: Int64
        let visual: BasketballVisualMotion
        /** Height of the feet above the floor in metres (jumps, shots, dunks). */
        var liftM: Float
        var shot: ShotMotion?
        let trail: MoveTrail
        /** Index into the character's dunk library while [motion] is DUNK. */
        var dunkFrameIndex: Int
        /** Fastest floor speed reached since the last speed log (metres per second). */
        var recentMaxMps: Float
        /** The bounce rhythm, matched to this player's running speed (game/DribbleClock). */
        let dribbleClock: DribbleClock
        /** The view a block jump took off with, kept until the landing (game/BlockFacing). */
        let blockFacing: BlockFacing.Lock

        /// Kotlin primary constructor with its defaults; `targetX`/`targetY` default to `x`/`y` (nil = default).
        init(
            id: String,
            team: Team,
            characterId: String,
            profile: TripleShotCharacterProfile,
            x: Float,
            y: Float,
            vx: Float = 0,
            vy: Float = 0,
            hasBall: Bool = false,
            controlled: Bool = false,
            facing: TripleShotPlayerRenderer.Facing = TripleShotPlayerRenderer.Facing.BACK,
            motion: TripleShotPlayerRenderer.Motion = TripleShotPlayerRenderer.Motion.IDLE,
            mirror: Bool = false,
            dribblePhase: Float = 0,
            dribbleBounce: Float = 0,
            dribbleHandSign: Float = 1,
            crossAt: Int64 = -10000, crossFrom: Float = 1, crossBehind: Bool = false,
            spinAt: Int64 = -10000, spinSign: Int = 1, fallenUntil: Int64 = 0,
            spinSeries: BasketballMoves.SpinSeries = BasketballMoves.SpinSeries(),
            jumpPx: Float = 0,
            jumpStarted: Int64 = 0,
            jumpUntil: Int64 = 0,
            jumpAirMs: Int64 = 0,
            screenedUntil: Int64 = 0,
            screenTargetId: String? = nil,
            boost01: Float = 0,
            cutUntil: Int64 = 0,
            lastAiDecision: Int64 = 0,
            lastStealAttempt: Int64 = 0,
            screenCooldownUntil: Int64 = 0,
            role: TeamRole = TeamRole.WING,
            possessionReceivedAt: Int64 = 0,
            lastReboundClaimAt: Int64 = 0,
            actionLockUntil: Int64 = 0,
            fakeBurstUntil: Int64 = 0,
            fakeBurstSign: Float = 0,
            lastMoveUpdate: Int64 = 0,
            lastMeaningfulMovementAt: Int64 = 0,
            targetX: Float? = nil,
            targetY: Float? = nil,
            travelScale: Float = 0,
            screenPlantedAt: Int64 = 0,
            screenHoldUntil: Int64 = 0,
            screenStartedAt: Int64 = 0,
            screenOverAt: Int64 = 0,
            returnPassId: String? = nil,
            returnPassUntil: Int64 = 0,
            visual: BasketballVisualMotion = BasketballVisualMotion(
                cameraRightX: TripleShotWorldMath.RIGHT_X, cameraRightZ: TripleShotWorldMath.RIGHT_Z),
            liftM: Float = 0,
            shot: ShotMotion? = nil,
            trail: MoveTrail = MoveTrail(),
            dunkFrameIndex: Int = -1,
            recentMaxMps: Float = 0,
            dribbleClock: DribbleClock = DribbleClock(),
            blockFacing: BlockFacing.Lock = BlockFacing.Lock()
        ) {
            self.id = id
            self.team = team
            self.characterId = characterId
            self.profile = profile
            self.x = x
            self.y = y
            self.vx = vx
            self.vy = vy
            self.hasBall = hasBall
            self.controlled = controlled
            self.facing = facing
            self.motion = motion
            self.mirror = mirror
            self.dribblePhase = dribblePhase
            self.dribbleBounce = dribbleBounce
            self.dribbleHandSign = dribbleHandSign
            self.crossAt = crossAt
            self.crossFrom = crossFrom
            self.crossBehind = crossBehind
            self.spinAt = spinAt
            self.spinSign = spinSign
            self.fallenUntil = fallenUntil
            self.spinSeries = spinSeries
            self.jumpPx = jumpPx
            self.jumpStarted = jumpStarted
            self.jumpUntil = jumpUntil
            self.jumpAirMs = jumpAirMs
            self.screenedUntil = screenedUntil
            self.screenTargetId = screenTargetId
            self.boost01 = boost01
            self.cutUntil = cutUntil
            self.lastAiDecision = lastAiDecision
            self.lastStealAttempt = lastStealAttempt
            self.screenCooldownUntil = screenCooldownUntil
            self.role = role
            self.possessionReceivedAt = possessionReceivedAt
            self.lastReboundClaimAt = lastReboundClaimAt
            self.actionLockUntil = actionLockUntil
            self.fakeBurstUntil = fakeBurstUntil
            self.fakeBurstSign = fakeBurstSign
            self.lastMoveUpdate = lastMoveUpdate
            self.lastMeaningfulMovementAt = lastMeaningfulMovementAt
            self.targetX = targetX ?? x
            self.targetY = targetY ?? y
            self.travelScale = travelScale
            self.screenPlantedAt = screenPlantedAt
            self.screenHoldUntil = screenHoldUntil
            self.screenStartedAt = screenStartedAt
            self.screenOverAt = screenOverAt
            self.returnPassId = returnPassId
            self.returnPassUntil = returnPassUntil
            self.visual = visual
            self.liftM = liftM
            self.shot = shot
            self.trail = trail
            self.dunkFrameIndex = dunkFrameIndex
            self.recentMaxMps = recentMaxMps
            self.dribbleClock = dribbleClock
            self.blockFacing = blockFacing
        }

        static func == (lhs: Actor, rhs: Actor) -> Bool {
            return lhs === rhs
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(ObjectIdentifier(self))
        }
    }

    struct HoopGeometry: Hashable {
        var rimX: Float
        var rimY: Float
        /** Ground projection used for spacing, drives and defensive positioning. */
        var footX: Float
        var footY: Float

        init(rimX: Float, rimY: Float, footX: Float, footY: Float) {
            self.rimX = rimX
            self.rimY = rimY
            self.footX = footX
            self.footY = footY
        }
    }

    struct CourtGeometryProfile: Hashable {
        var top: HoopGeometry
        var bottom: HoopGeometry
        var nearHoopLayerY: Float

        init(top: HoopGeometry, bottom: HoopGeometry, nearHoopLayerY: Float) {
            self.top = top
            self.bottom = bottom
            self.nearHoopLayerY = nearHoopLayerY
        }
    }

    // L258-262
    let renderer = TripleShotPlayerRenderer()
    // L259 `atmosphereRenderer` is dead on Android (the base class draws the weather): not ported.
    var courtAtmosphere = TripleShotCourtAtmosphere.COLORED_LIGHTS
    var currentBallSkinResId: ADrawableRes = R.drawable.basketball
    var currentBallDrawable: ADrawable? = nil

    /*
     * Team play uses one calibrated full-court source image in BOTH device orientations. Keeping
     * one source coordinate system is what makes passes, hoop physics, AI spacing and camera pans
     * stay identical when the user chooses portrait instead of landscape.
     */
    var cameraCenterX: Float = TripleShotTeamCourtView.FULL_COURT_CENTER_X
    var cameraCenterY: Float = TripleShotTeamCourtView.FULL_COURT_CENTER_Y
    var cameraZoom: Float = 1
    var cameraInitialized = false
    var currentCourtStyleId: String = TripleShotTeamCourtView.FULL_COURT_STYLE_ID
    var actors: [Actor] = []
    /** Who ended their dribble and still holds the ball (double-dribble rule, game/DoubleDribble). */
    let dribbleHold = DribbleHold()
    var listener: Listener? = nil
    /** Local guided practice only. Existing matches do not install these hooks. */
    var practiceAction: ((BasketballSkill, Double) -> Void)? = nil
    var practiceQuiet = false
    /**
     * How tightly the OPPONENT team's defenders guard the human team. The human's own AI teammates defend at
     * TeamDefenseLevels.PERSONS_TEAMMATES_LEVEL whatever is chosen, and a view that is never given a level stays
     * TOUGH. Keeps its value across [configure], so a rematch keeps the level.
     */
    var defenseLevel: DefenseLevel = DefenseLevel.TOUGH {
        didSet {
            opponentDefense = DefenseTuning.team(
                level: TeamDefenseLevels.levelFor(defenderOnPersonsTeam: false, chosen: defenseLevel))
        }
    }
    var opponentDefense: DefenseTuning.Team = DefenseTuning.team(level: DefenseLevel.TOUGH)
    let personsTeamDefense: DefenseTuning.Team =
        DefenseTuning.team(level: TeamDefenseLevels.levelFor(defenderOnPersonsTeam: true, chosen: DefenseLevel.TOUGH))
    /** Tuning for this defender: the chosen level for the computer's team, TeamDefenseLevels for the human's. */
    func defenseFor(defender: Actor) -> DefenseTuning.Team {
        return defender.team == Team.OPPONENT ? opponentDefense : personsTeamDefense
    }
    /** Tuning for whoever defends this ball handler or shooter. */
    func defenseAgainst(attacker: Actor) -> DefenseTuning.Team {
        return attacker.team == Team.HUMAN ? opponentDefense : personsTeamDefense
    }
    /// Kotlin `mutableSetOf<String>()` (add / remove -> Boolean / clear; never iterated).
    var requestedPracticeScreens = KLinkedSet<String>()

    func practiceEvent(skill: BasketballSkill, amount: Double = 1.0) {
        if possession != nil { practiceAction?(skill, amount) }
    }

    func practiceActorPoint(id: String) -> APointF? {
        guard let actor = actors.first(where: { $0.id == id }) else { return nil }
        guard let bounds = gpuWorld.actorBounds(actor: worldActor(actor: actor)) else { return nil }
        return APointF(bounds.centerX(), bounds.centerY())
    }

    func practiceBallPoint() -> APointF? {
        guard let ball = worldScene?.balls.first else { return nil }
        let owner = worldScene?.actors.first(where: { $0.id == ball.owner })
        let position = owner != nil ? gpuWorld.actorSocket(actor: owner!, inFront: ball.inFront) : ball.position
        guard let projected = gpuWorld.project(p: position) else { return nil }
        return APointF(projected.first, projected.second)
    }

    var teamSize = 2
    var seed: Int64 = ASystem.currentTimeMillis()
    var random: KotlinRandom
    /** Rebounds draw from their own numbers, so they never change the shot rolls. */
    var reboundRandom: KotlinRandom
    var possession: Team? = nil
    var activeHumanActorId = "H0"
    var movementAt: Int64 = 0
    var humanMoveAt: Int64 = 0
    lazy var dribbleGesture: DribbleGesture = DribbleGesture(dp(v: 18))
    lazy var circularGesture: CircularDribbleGesture = CircularDribbleGesture(dp(v: 14))
    var lastClockSeconds = -1
    var shotClockLeftMs: Int64 = TripleShotTeamCourtView.SHOT_CLOCK_MS
    /** League game clock, from the match screen; null when the mode has no game clock. */
    var gameClockLeftSeconds: Float? = nil
    func setGameClockLeft(seconds: Float?) { gameClockLeftSeconds = seconds }
    /// Kotlin positional call form `setGameClockLeft(seconds)`.
    func setGameClockLeft(_ seconds: Float?) { setGameClockLeft(seconds: seconds) }
    var lastLiveTick: Int64 = 0
    var pauseAt: Int64 = 0
    var pausedDuration: Int64 = 0

    func gameTime() -> Int64 {
        return (pauseAt > 0 ? pauseAt : ASystemClock.elapsedRealtime()) - pausedDuration
    }

    func setMatchPaused(paused: Bool) {
        if paused && pauseAt == 0 {
            pauseAt = ASystemClock.elapsedRealtime()
            resetTouchInteractionState()
            ballAnimator?.pause()
        } else if !paused && pauseAt > 0 {
            pausedDuration += ASystemClock.elapsedRealtime() - pauseAt
            pauseAt = 0
            lastLiveTick = 0
            ballAnimator?.resume()
        }
    }

    /// Kotlin positional call form `setMatchPaused(paused)`.
    func setMatchPaused(_ paused: Bool) {
        setMatchPaused(paused: paused)
    }

    // Action poses and possession transfers use the same paused clock as the match.
    func postAction(action: @escaping () -> Void, delay: Int64) {
        let due = gameTime() + delay
        actionHandler.postDelayed(ARunnable(withSelf: { [self] runnable in
            let remaining = due - gameTime()
            if pauseAt > 0 || remaining > 0 {
                actionHandler.postDelayed(runnable, pauseAt > 0 ? 100 : remaining)
            } else {
                action()
            }
        }), delay)
    }

    var pendingShotActor: String? = nil
    var passReceiverId: String? = nil

    var possessionStartedAt: Int64 = 0
    var trackedHandlerId: String? = nil
    var trackedHandlerSince: Int64 = 0

    /** Persistent matchups stop defenders from re-picking the nearest player every frame. */
    var defensiveAssignments = KLinkedMap<String, String>()
    var activeDefenseScheme = DefenseScheme.MAN_TO_MAN
    var defendingTeam: Team? = nil
    var lastGuidance: HumanGuidance? = nil

    var ballVisible = false
    /** Current screen-space ball position used only for drawing / touch proximity. */
    var ballX: Float = 0
    var ballY: Float = 0
    /** In-flight and loose balls live in full-court coordinates so the camera can move underneath them. */
    var ballSourceX: Float = TripleShotTeamCourtView.FULL_COURT_CENTER_X
    var ballSourceY: Float = TripleShotTeamCourtView.FULL_COURT_CENTER_Y
    // Camera follows the ball's GROUND-PROJECTED travel, not the vertical arc itself. Otherwise a
    // jump shot makes the whole court bob up/down even though the landing point is predictable.
    var ballCameraFocusX: Float = TripleShotTeamCourtView.FULL_COURT_CENTER_X
    var ballCameraFocusY: Float = TripleShotTeamCourtView.FULL_COURT_CENTER_Y
    var premiumFlightBall = CourtPoint(x: 0, y: 1.4, z: 0)
    var premiumFlightStart = CourtPoint(x: 0, y: 1.4, z: 0)
    var premiumFlightEnd = CourtPoint(x: 0, y: 1.4, z: 0)
    var ballInFlight = false
    var ballFlightKind = BallFlightKind.NONE
    var ballAnimator: AValueAnimator? = nil
    var looseBall = false
    /** The loose ball's whole path (game/ReboundPhysics), started at [looseStartedAt] on the match clock. */
    var loosePath: ReboundPhysics.Path? = nil
    var looseStartedAt: Int64 = 0
    var looseContactsPlayed = 0

    /*
     * Touch priority for team play:
     * 1) SWIPE is movement and must never silently turn into a shot.
     * 2) A real tap can still be used for teammate pass / defensive switch.
     * 3) A stationary hold can gather a shot.
     *
     * We keep both the ACTION_DOWN origin and the latest point. The origin decides whether the
     * gesture has become a swipe; the latest point supplies the incremental movement delta.
     */
    var dragPointerId = -1
    var dragDownX: Float = 0
    var dragDownY: Float = 0
    var lastTouchX: Float = 0
    var lastTouchY: Float = 0
    var dragMoved = false

    // Android's device-specific touch slop is more reliable than a hard-coded dp threshold.
    let movementTouchSlopPx: Float = AViewConfiguration.get().scaledTouchSlop.toFloat()

    var shotPointerId = -1
    var shotHoldStarted: Int64 = 0
    var shotHoldActive = false
    var pendingShotRunnable: ARunnable? = nil

    /*
     * Steal (owner, 2026-12-01): a tap on the ball or its handler while defending sends the controlled player to
     * the ball. These hold the run toward the handler and the short lunge of the reach (TeamStealRules).
     */
    var stealChaseTargetId: String? = nil
    /** A tap that came while the arm was still out (TeamStealRules.RETRY_MS) reaches again once it is back. */
    var defensiveTapQueued = false
    var stealChaseStartedAt: Int64 = 0
    var stealChaseStepAt: Int64 = 0
    var stealLungeActorId: String? = nil
    var stealLungeStartedAt: Int64 = 0
    var stealLungeFromX: Float = 0
    var stealLungeFromY: Float = 0
    var stealLungeToX: Float = 0
    var stealLungeToY: Float = 0

    /**
     * Pass targeting (owner, 2026-12-01): a press nearer a teammate than the basket (TeamPassRules.passTarget) is a
     * pass, made when that finger lifts without a swipe. [offsetDp] is how far from the teammate's drawn body the
     * press was (0 on the body) and [dirX]/[dirY] the screen direction from the body to the press.
     */
    /// Kotlin `private data class PassIntent` (value semantics; never mutated).
    struct PassIntent: Hashable {
        var pointerId: Int
        var teammateId: String
        var offsetDp: Float
        var dirX: Float
        var dirY: Float

        init(pointerId: Int, teammateId: String, offsetDp: Float, dirX: Float, dirY: Float) {
            self.pointerId = pointerId
            self.teammateId = teammateId
            self.offsetDp = offsetDp
            self.dirX = dirX
            self.dirY = dirY
        }
    }
    var pendingPassIntent: PassIntent? = nil
    /** The pass in the air runs its receiver to an off-line ball from this moment. */
    var passReceiverRuns = false
    var passReactAt: Int64 = 0

    // L414-454: the legacy Canvas paints are dead since the GPU migration (never read): not ported.

    // Single taps wait for Android's double-tap decision. Keep the intended player/ball
    // from touch-down: a moving teammate must not become unselectable during that delay.
    // A changed possession invalidates the old choice; normal pass/reach rules still apply.
    struct TouchPick: Hashable {
        var actorId: String?
        var ball: Bool
        var team: Team?
        var possessionAt: Int64
        var onHandler: Bool

        init(actorId: String?, ball: Bool, team: Team?, possessionAt: Int64, onHandler: Bool = false) {
            self.actorId = actorId
            self.ball = ball
            self.team = team
            self.possessionAt = possessionAt
            self.onHandler = onHandler
        }
    }

    var touchPicks = KLinkedMap<Int64, TouchPick>()

    func touchPick(e: AMotionEvent) -> TouchPick? {
        guard let pick = touchPicks[e.downTime] else { return nil }
        return (pick.team == possession && pick.possessionAt == possessionStartedAt) ? pick : nil
    }

    func pickedActor(e: AMotionEvent) -> Actor? {
        guard let id = touchPick(e: e)?.actorId else { return nil }
        return actors.first(where: { $0.id == id })
    }

    /**
     * A tap while the other team has the ball goes for the ball (steal, or block against a shooter): on court space, on
     * an opponent, on the person's own player, and on the ball or the dribbler even where a computer teammate's body
     * overlaps them (owner 2026-12-04: "I tried to tap the ball, but couldn't"; on 2026-12-04 one tap in five on the
     * ball or the dribbler in 3x3 switched to the teammate standing in front instead). Any other tap on a computer
     * teammate switches to him.
     */
    func isDefensiveTap(e: AMotionEvent) -> Bool {
        guard let pick = touchPick(e: e) else { return false }
        if possession != Team.OPPONENT { return false }
        let actor = pickedActor(e: e)
        return pick.ball || pick.onHandler || actor?.team != Team.HUMAN || actor?.controlled == true
    }

    /**
     * Whether a press lands on the drawn body of the other team's ball handler (the same box as [actorAt]). In a crowd a
     * computer teammate often stands in front of the dribbler; a tap on the dribbler is still meant as a steal.
     */
    func tapOnOpponentHandler(x: Float, y: Float) -> Bool {
        guard let handler = currentBallHandler(), handler.team != Team.HUMAN else { return false }
        guard let bounds = gpuWorld.actorBounds(actor: worldActor(actor: handler)) else { return false }
        return abs(x - bounds.centerX()) <= bounds.width() * 0.5 + dp(v: 8) && abs(y - bounds.centerY()) <= bounds.height() * 0.5 + dp(v: 8)
    }

    /// Kotlin `GestureDetector(context, object : GestureDetector.SimpleOnGestureListener() { ... })`; the anonymous
    /// listener is `TeamGestureListener` (weak back-reference, no retain cycle). Created on first use (no side
    /// effects at construction).
    lazy var gestureDetector: AGestureDetector = AGestureDetector(TeamGestureListener(view: self))

    /// The anonymous `GestureDetector.SimpleOnGestureListener` of L463-534.
    final class TeamGestureListener: ASimpleOnGestureListener {
        weak var view: TripleShotTeamCourtView?

        init(view: TripleShotTeamCourtView) {
            self.view = view
            super.init()
        }

        override func onDown(_ e: AMotionEvent) -> Bool {
            guard let v = view else { return true }
            let actor = v.actorAt(x: e.x, y: e.y)
            // The expanded steal target must not swallow a teammate's body. A direct
            // tap on the visible ball still wins; nearby empty space keeps its generous radius.
            let ball = v.tapHitsLiveBall(x: e.x, y: e.y, radiusDp: actor?.team == Team.HUMAN ? 14 : 38)
            v.touchPicks[e.downTime] = TouchPick(actorId: actor?.id, ball: ball, team: v.possession,
                                                 possessionAt: v.possessionStartedAt,
                                                 onHandler: v.possession == Team.OPPONENT && v.tapOnOpponentHandler(x: e.x, y: e.y))
            while v.touchPicks.count > 4 {
                let oldest = v.touchPicks.keys.first!
                v.touchPicks.remove(oldest)
            }
            // Kotlin `if (BuildConfig.DEBUG && possession == Team.OPPONENT) logDefensiveTapDown(...)`: debug-QA only (the
            // hit areas against the drawn ball, read from adb logs), not ported, like debugLogPositions.
            return true
        }

        override func onSingleTapUp(_ e: AMotionEvent) -> Bool {
            guard let v = view else { return false }
            // Defense does not need to wait for a possible alley-oop double tap.
            // Reach while the player is in range at release, not 300ms later.
            #if DEBUG
            if v.possession == Team.OPPONENT {
                ALog.i("TRIPLE_STEAL", "tap up pick=\(v.touchPick(e: e) != nil) actor=\(v.pickedActor(e: e)?.id ?? "null")")
            }
            #endif
            if v.isDefensiveTap(e: e) {
                v.attemptHumanDefensiveAction()
                return true
            }
            return false
        }

        override func onSingleTapConfirmed(_ e: AMotionEvent) -> Bool {
            guard let v = view else { return true }
            /*
             * Defense has one unambiguous priority:
             *   tap court space / opponent / controlled player -> nearby steal or block
             *   tap a HUMAN teammate -> switch control
             */
            if v.isDefensiveTap(e: e) {
                return true
            }

            let actor = v.pickedActor(e: e)
            #if DEBUG
            if v.possession == Team.OPPONENT {
                ALog.i("TRIPLE_STEAL", "tap confirmed actor=\(actor?.id ?? "null") pick=\(v.touchPick(e: e) != nil) -> \(actor != nil ? "actorTap" : "none")")
            }
            #endif
            if let actor = actor {
                v.handleActorTap(actor: actor)
            }
            return true
        }

        // Double tap on offense = give and go: the first tap passes at once (PassIntent), the second keeps the
        // person on the passer (owner, 2026-12-02; GiveAndGoRules).
        override func onDoubleTap(_ e: AMotionEvent) -> Bool {
            guard let v = view else { return true }
            // A defensive double-tap should not swallow a valid steal just because Android suppresses
            // onSingleTapConfirmed when it recognizes the second tap.
            if v.isDefensiveTap(e: e) {
                v.attemptHumanDefensiveAction()
                return true
            }

            // Give and go: the first tap already passed; the second keeps the person on the passer, who can cut to
            // the basket for a lob or get open anywhere else for the return pass.
            if v.possession == Team.HUMAN && v.ballFlightKind == BallFlightKind.PASS && v.passFromId == v.activeHumanActorId {
                v.passKeepsPasser = true
                ALog.i("TRIPLE_GIVEGO", "start passer=\(v.passFromId ?? "null") receiver=\(v.passReceiverId ?? "null")")
                v.listener?.onActionStatus(message: v.context.getString(R.string.minik_swish_team_give_and_go),
                                           team: Team.HUMAN)
            }
            return true
        }

        override func onLongPress(_ e: AMotionEvent) {
            guard let v = view else { return }
            guard let actor = v.pickedActor(e: e) else { return }
            guard let handler = v.currentBallHandler() else { return }
            if actor.team == Team.HUMAN && handler.team == Team.HUMAN && actor.id != handler.id {
                if v.practiceAction != nil && handler.controlled { v.requestedPracticeScreens.add(actor.id) }
                // A long press on the teammate asks for a screen; the lift must not pass the ball as well.
                v.pendingPassIntent = nil
                v.commandScreen(screener: actor, ballHandler: handler)
            }
        }
    }

    /// L536-546: the 32 ms AI tick (`object : Runnable`, re-posted with View.postDelayed after its work).
    lazy var aiRunnable: ARunnable = ARunnable(withSelf: { [weak self] runnable in
        guard let self = self else { return }
        if self.pauseAt > 0 {
            self.postDelayed(runnable, TripleShotTeamCourtView.TEAM_FRAME_MS)
            return
        }
        let now = self.gameTime()
        self.followDeadBall(now: now)
        self.updateActors(now: now)
        if self.looseBall { self.updateLooseBall(now: now) }
        if self.inbound != nil { self.updateInbound(now: now) }
        self.refreshLiveFacing(now: now)
        // Kotlin `if (BuildConfig.DEBUG) { debugLogPositions(now); debugCheckOneScreen(now) }`: debugLogPositions is
        // debug-QA only (adb tap scripts), not ported; the one-screen check logs in DEBUG builds only.
        #if DEBUG
        self.debugCheckOneScreen(now: now)
        #endif
        self.invalidate()
        self.postDelayed(runnable, TripleShotTeamCourtView.TEAM_FRAME_MS)
    })

    // L573 (Kotlin declares it after the init block; it is created before any use either way).
    let actionHandler = AHandler(ALooper.getMainLooper())

    // L5336 (part 2 range): `Pair<Int, Int>?` of the league label colours (own, rival).
    var leagueLabelColors: (first: Int, second: Int)? = nil

    // L5373-5375 (part 2 range; fea74ed L5966-5972 with premiumScoredEntryMps and netClocks): presentation-only
    // timers and points (System.nanoTime based).
    var premiumScoredAt: Int64 = 0
    var premiumScoredPosition = CourtPoint(x: 0, y: 3.35, z: 0)
    /** How fast the last basket's ball dropped into the rim (m/s). */
    var premiumScoredEntryMps: Float = 3.7
    /** The net sound of a basket plays once per basket (the `premiumScoredAt` it was played for). */
    var swishPlayedFor: Int64 = 0
    /** The top basket's net and the bottom basket's net, in the order of the 3D world's hoops (game/NetReaction). */
    let netClocks: [NetReactionClock] = [NetReactionClock(), NetReactionClock()]

    // fea74ed L4939-5191 (part 2 range): the off-ball decisions (TeamOffBallRules) and the move a catcher was making
    // (Kotlin `HashMap`s, only read, set, removed and cleared; OffBallPlan / CatchMove are declared in part 2).
    var offBallPlans: [String: OffBallPlan] = [:]
    var catchMoves: [String: CatchMove] = [:]
    /** 111205e L3628 (a268ead): debug, two players of the team with the ball screening at once was logged. */
    var debugTwoScreens: Bool = false
    /** The give and go started at this moment (the person's pass was caught by a computer teammate); 0 = none. */
    var giveAndGoSince: Int64 = 0
    /** The catch (possessionReceivedAt) already judged for an open early jumper, per player (OpenShotRules). */
    var openCatchJudged: [String: Int64] = [:]

    // Kotlin declares `lastSpeedLogAt` beside logSpeeds (part 2 range); stored properties live here.
    var lastSpeedLogAt: Int64 = 0

    /** fea74ed L3040: the last "HOLD" give-and-go read was logged at this time (declared after the handler). */
    var giveAndGoHoldLogAt: Int64 = 0

    // 26e145b L5810 (part 2 range): each waiting player's spot for the current shot (lateral, toward metres from the
    // basket shot at; game/ReboundJumpRules). A Kotlin `HashMap<String, FloatArray>`, only read by key, set and cleared.
    var reboundWaitSpots: [String: [Float]] = [:]

    // 26e145b L5989-6007 (01d5c69 L6000-6029; part 2 range): the dead ball and the inbound (owner's review 2026-12-09,
    // items 7.2 and 7.3; game/InboundRules). DeadBall / Inbound are declared in part 2. 01d5c69's debug-only
    // `qaForceInboundSteal` (L6019-6023, set only by the debug InboundLab) is not ported (DESIGN 3; see the header).
    var deadBall: DeadBall? = nil
    var inbound: Inbound? = nil
    /** The last inbounder may stand outside the lines until he has stepped back in (at most until [returningInbounderUntil]). */
    var returningInbounderId: String? = nil
    /** A question was shown since the ball went dead (InboundRules.walks). */
    var questionCoveredCourt = false
    var returningInbounderUntil: Int64 = 0

    // 26e145b L6773 (part 2 range): the last place the ball was drawn, for the TRIPLE_BALL log (logBallDrawn).
    var lastBallDrawnKey: String? = nil

    // 26e145b L7267-7268 (part 2 range): the follow-through log's last view per shooter, and until when he is logged
    // (Long.MAX_VALUE = through the shot). Kotlin `HashMap`s, only read by key, set and removed.
    var followThroughLoggedView: [String: SpriteFacing.View8] = [:]
    var facingLogUntil: [String: Int64] = [:]

    /// `TripleShotTeamCourtView(context, attrs)` (programmatic only).
    override init() {
        random = KotlinRandom(seed: seed)
        reboundRandom = KotlinRandom(seed: seed ^ TripleShotTeamCourtView.REBOUND_SEED_SALT)
        super.init()
        // L548-552
        isClickable = true
        isFocusable = true
        post(aiRunnable)
    }

    required convenience init?(coder: NSCoder) {
        self.init()
    }

    // `drawsInTraversal` (onDraw from the Choreographer traversal with a no-op canvas) is already `true` in
    // TripleShotWorldHostView, so the snapshot-building onDraw below runs once per vsync like Android's.

    override func onSizeChanged(_ w: Int, _ h: Int, _ oldw: Int, _ oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        if w <= 0 || h <= 0 || actors.isEmpty { return }
        // Not during a dead ball or an inbound: the players are where the last play left them.
        if possession == nil && deadBall == nil && inbound == nil {
            // configure() can run before layout, when the visible center-crop corridor is unknown.
            // Recompute the role formation once real dimensions exist instead of clamping two
            // different role homes onto the same screen edge.
            placeInitialRoleFormation(team: Team.HUMAN, attacking: true)
            placeInitialRoleFormation(team: Team.OPPONENT, attacking: false)
        } else {
            for actor in actors { clampActorToPlayableArea(actor: actor) }
        }
        // Rotation / window resize must not reset the live camera to a fresh snap. Preserve the
        // current source-space focus and let the normal easing adapt it to the new aspect ratio.
        let hadCamera = cameraInitialized
        updateCamera(force: !hadCamera)
        if !ballInFlight && !looseBall { updateHeldBall() }
    }

    /// L4328 `override fun onDraw(canvas)`: the body (snapshot build + present) is `onDraw_impl` in part 2.
    override func onDraw(_ canvas: ACanvas) {
        onDraw_impl(canvas)
    }

    func setListener(listener: Listener?) {
        self.listener = listener
    }

    /// Kotlin positional call form `setListener(listener)`.
    func setListener(_ listener: Listener?) {
        setListener(listener: listener)
    }

    /**
     * Team mode is calibrated against the real two-basket Sunset source. Until another court has
     * matching full-court geometry we deliberately keep team physics on this artwork instead of
     * pretending differently-oriented images share the same hoop coordinates.
     */
    func setCourtStyle(style: TripleShotCourtStyle) {
        let chosen: TripleShotCourtStyle
        if TripleShotCourtCatalog.teamCourtIds.contains(style.id) {
            chosen = style
        } else {
            chosen = TripleShotCourtCatalog.find(Self.FULL_COURT_STYLE_ID)
        }
        currentCourtStyleId = chosen.id
        courtAtmosphere = chosen.atmosphere
        invalidate()
    }

    /// Kotlin positional call form `setCourtStyle(style)`.
    func setCourtStyle(_ style: TripleShotCourtStyle) {
        setCourtStyle(style: style)
    }

    /**
     * Every team court has the same baskets, 7.72 m either side of the middle (owner 2026-12-03: Fairy Falls had one
     * basket 6.6 m and the other 8.9 m from the middle). Each picture's painted court is laid around them
     * (game/TeamCourtFloor, TripleShotCourtFloorCalibration.teamPaint).
     */
    func geometryProfile() -> CourtGeometryProfile { return Self.SUNSET_GEOMETRY }

    func topHoop() -> HoopGeometry { return geometryProfile().top }
    func bottomHoop() -> HoopGeometry { return geometryProfile().bottom }

    func attackingHoop(team: Team) -> HoopGeometry {
        return team == Team.HUMAN ? topHoop() : bottomHoop()
    }

    func defendingHoop(team: Team) -> HoopGeometry {
        return team == Team.HUMAN ? bottomHoop() : topHoop()
    }

    /** +1 means movement from the hoop toward mid-court goes down in source Y; -1 means up. */
    func towardCenterSign(hoop: HoopGeometry) -> Float {
        return hoop.footY < Self.FULL_COURT_CENTER_Y ? 1 : -1
    }

    func configure(
        teamSize: Int,
        humanCharacterId: String,
        teammateCharacterIds: [String],
        opponentCharacterIds: [String],
        seed: Int64
    ) {
        self.teamSize = teamSize.coerceIn(2, 3)
        self.seed = seed
        self.random = KotlinRandom(seed: seed)
        self.reboundRandom = KotlinRandom(seed: seed ^ TripleShotTeamCourtView.REBOUND_SEED_SALT)
        movementAt = 0
        // A consistent orange ball stays legible against patterned uniforms and neon scenery.
        currentBallSkinResId = R.drawable.basketball
        currentBallDrawable = nil
        actors.removeAll()

        var builtIds: [String] = []
        builtIds.append(humanCharacterId)
        builtIds.append(contentsOf: teammateCharacterIds)
        let humanIds: [String]
        if builtIds.count >= self.teamSize {
            humanIds = Array(builtIds.prefix(self.teamSize))
        } else {
            humanIds = builtIds + [String](repeating: TripleShotCharacterRoster.ID_WOMAN_DARK,
                                           count: self.teamSize - builtIds.count)
        }
        let opponentIds: [String]
        if opponentCharacterIds.count >= self.teamSize {
            opponentIds = Array(opponentCharacterIds.prefix(self.teamSize))
        } else {
            opponentIds = opponentCharacterIds + [String](repeating: TripleShotCharacterRoster.ID_WOMAN_DARK,
                                                          count: self.teamSize - opponentCharacterIds.count)
        }

        let humanSpots: [APointF]
        if self.teamSize == 2 {
            humanSpots = [APointF(834, 590), APointF(560, 510)]
        } else {
            humanSpots = [APointF(834, 590), APointF(560, 510), APointF(1050, 425)]
        }
        let opponentSpots: [APointF]
        if self.teamSize == 2 {
            opponentSpots = [APointF(834, 420), APointF(1110, 500)]
        } else {
            opponentSpots = [APointF(834, 420), APointF(1110, 500), APointF(620, 585)]
        }

        for (index, id) in humanIds.enumerated() {
            actors.append(Actor(
                id: "H\(index)",
                team: Team.HUMAN,
                characterId: id,
                profile: TripleShotCharacterRoster.find(id: id) ?? TripleShotCharacterRoster.womanDark,
                x: humanSpots[index].x,
                y: humanSpots[index].y,
                controlled: index == 0
            ))
        }
        for (index, id) in opponentIds.enumerated() {
            actors.append(Actor(
                id: "O\(index)",
                team: Team.OPPONENT,
                characterId: id,
                profile: TripleShotCharacterRoster.find(id: id) ?? TripleShotCharacterRoster.womanDark,
                x: opponentSpots[index].x,
                y: opponentSpots[index].y
            ))
        }

        assignTeamRoles(team: Team.HUMAN)
        assignTeamRoles(team: Team.OPPONENT)
        placeInitialRoleFormation(team: Team.HUMAN, attacking: true)
        placeInitialRoleFormation(team: Team.OPPONENT, attacking: false)

        activeHumanActorId = "H0"
        possession = nil
        possessionStartedAt = 0
        trackedHandlerId = nil
        trackedHandlerSince = 0
        defendingTeam = nil
        activeDefenseScheme = DefenseScheme.MAN_TO_MAN
        defensiveAssignments.clear()
        lastGuidance = nil
        ballVisible = false
        ballInFlight = false
        ballFlightKind = BallFlightKind.NONE
        looseBall = false
        pendingShotActor = nil
        shotClockLeftMs = TripleShotTeamCourtView.SHOT_CLOCK_MS
        resetTouchInteractionState(restoreActorMotion: false)
        listener?.onShotFeedbackCleared()
        cameraInitialized = false
        updateCamera(force: true)
        invalidate()
    }

    /// Kotlin positional call form `configure(teamSize, human, teammates, opponents, seed)`.
    func configure(_ teamSize: Int, _ humanCharacterId: String, _ teammateCharacterIds: [String],
                   _ opponentCharacterIds: [String], _ seed: Int64) {
        configure(teamSize: teamSize, humanCharacterId: humanCharacterId, teammateCharacterIds: teammateCharacterIds,
                  opponentCharacterIds: opponentCharacterIds, seed: seed)
    }

    /** Current role + defensive responsibility for the player the user is controlling now. */
    func humanGuidance() -> HumanGuidance {
        let human = actors.first(where: { $0.id == activeHumanActorId })
            ?? actors.first(where: { $0.id == "H0" })
        var matchup: Actor? = nil
        if let id = defensiveAssignments["H0"] {
            matchup = actors.first(where: { $0.id == id })
        }
        if matchup == nil, let human = human {
            matchup = previewMatchupFor(defender: human)
        }
        return HumanGuidance(
            role: human?.role ?? TeamRole.POINT_GUARD,
            matchupName: matchup?.profile.displayName,
            defenseScheme: defendingTeam == Team.HUMAN ? activeDefenseScheme : DefenseScheme.MAN_TO_MAN
        )
    }

    /**
     * Role selection is rating-driven, not roster-order-driven. We intentionally keep it soft:
     * every roster can still fill every slot, but a strong handler becomes PG, a versatile scorer
     * tends to become the wing, and size/strength/jump/inside play push a player toward INTERIOR.
     */
    func assignTeamRoles(team: Team) {
        let teamActors = actors.filter { $0.team == team }
        if teamActors.isEmpty { return }

        guard let pointGuard = teamActors.kMaxBy({ pointGuardRoleScore(actor: $0) }) else { return }
        pointGuard.role = TeamRole.POINT_GUARD

        let remaining = teamActors.filter { $0.id != pointGuard.id }
        if remaining.isEmpty { return }

        if teamActors.count == 2 {
            let other = remaining.first!
            if interiorRoleScore(actor: other) > wingRoleScore(actor: other) + 4 {
                other.role = TeamRole.INTERIOR
            } else {
                other.role = TeamRole.WING
            }
            return
        }

        let interior = remaining.kMaxBy({ interiorRoleScore(actor: $0) }) ?? remaining.last!
        interior.role = TeamRole.INTERIOR
        for wing in remaining.filter({ $0.id != interior.id }) { wing.role = TeamRole.WING }
    }

    func pointGuardRoleScore(actor: Actor) -> Float {
        let r = actor.profile.ratings
        var score: Float = r.ballHandling.toFloat() * 0.31
        score = score + passingSkillProxy(actor: actor) * 100 * 0.23
        score = score + r.agility.toFloat() * 0.18
        score = score + r.speed.toFloat() * 0.12
        score = score + r.offense.toFloat() * 0.10
        score = score + r.threePoint.toFloat() * 0.06
        score = score - r.sizeRating.toFloat() * 0.03
        return score
    }

    func wingRoleScore(actor: Actor) -> Float {
        let r = actor.profile.ratings
        var score: Float = r.threePoint.toFloat() * 0.22
        score = score + r.midRange.toFloat() * 0.19
        score = score + r.offense.toFloat() * 0.18
        score = score + r.agility.toFloat() * 0.14
        score = score + r.speed.toFloat() * 0.10
        score = score + r.sizeRating.toFloat() * 0.10
        score = score + r.ballHandling.toFloat() * 0.07
        return score
    }

    func interiorRoleScore(actor: Actor) -> Float {
        let r = actor.profile.ratings
        var score: Float = r.sizeRating.toFloat() * 0.24
        score = score + r.strength.toFloat() * 0.18
        score = score + r.inside.toFloat() * 0.20
        score = score + r.jumping.toFloat() * 0.16
        score = score + r.blocking.toFloat() * 0.10
        score = score + r.dunking.toFloat() * 0.08
        score = score + r.defense.toFloat() * 0.04
        return score
    }

    func reboundSkillProxy(actor: Actor) -> Float {
        let r = actor.profile.ratings
        var sum: Float = r.jumping.toFloat() * 0.33
        sum = sum + r.sizeRating.toFloat() * 0.25
        sum = sum + r.strength.toFloat() * 0.18
        sum = sum + r.inside.toFloat() * 0.10
        sum = sum + r.defense.toFloat() * 0.08
        sum = sum + r.agility.toFloat() * 0.06
        return sum / 100
    }

    /**
     * Full-court half-court spacing. Homes are derived from the basket a team is currently
     * attacking/defending, so the same AI works at both ends instead of walking everybody toward
     * the old portrait coordinates.
     */
    func roleHomeSpot(team: Team, role: TeamRole, attacking: Bool) -> APointF {
        let hoop = attacking ? attackingHoop(team: team) : defendingHoop(team: team)
        let towardCenter = towardCenterSign(hoop: hoop)
        let mirror: Float = team == Team.HUMAN ? 1 : -1
        let lateral: Float
        switch role {
        case .POINT_GUARD: lateral = 0
        // 3v3 needs real width, but the old 285/215 source offsets pushed teammates completely
        // outside the action camera once the far-hoop zoom became useful. Keep a compact
        // half-court triangle so the passer can still SEE both options without bunching them.
        case .WING: lateral = -205 * mirror
        case .INTERIOR: lateral = 165 * mirror
        }
        let depth: Float
        if attacking {
            switch role {
            case .POINT_GUARD: depth = 285
            case .WING: depth = 205
            case .INTERIOR: depth = 120
            }
        } else {
            switch role {
            case .POINT_GUARD: depth = 220
            case .WING: depth = 165
            case .INTERIOR: depth = 98
            }
        }
        return clampPointToPlayable(point: APointF(hoop.footX + lateral, hoop.footY + towardCenter * depth))
    }

    func placeInitialRoleFormation(team: Team, attacking: Bool) {
        for actor in actors.filter({ $0.team == team }) {
            let home = roleHomeSpot(team: team, role: actor.role, attacking: attacking)
            actor.x = home.x
            actor.y = home.y
            clampActorToPlayableArea(actor: actor)
        }
    }

    /**
     * A made basket is a dead-ball restart, not a continuation under the rim where the last play
     * ended. Whoever earns the next possession starts from THEIR own basket and must bring the ball
     * through the court again. This also applies when a knowledge question awards the ball back to
     * the team that just scored.
     */
    func placeDeadBallRestartFormation(team: Team, handler: Actor) {
        let ownHoop = defendingHoop(team: team)
        let towardCenter = towardCenterSign(hoop: ownHoop)

        // Ball-handler starts just inside the court beneath their own basket.
        handler.x = ownHoop.footX
        handler.y = ownHoop.footY + towardCenter * 72
        handler.vx = 0
        handler.vy = 0
        handler.motion = TripleShotPlayerRenderer.Motion.DRIBBLE
        clampActorToPlayableArea(actor: handler)

        let offenseMates = actors.filter { $0.team == team && $0.id != handler.id }
        for (index, mate) in offenseMates.enumerated() {
            let side: Float = index % 2 == 0 ? -1 : 1
            let lane: Float = 150 + index.toFloat() * 58
            mate.x = ownHoop.footX + side * (155 + index.toFloat() * 44)
            mate.y = ownHoop.footY + towardCenter * lane
            mate.vx = 0
            mate.vy = 0
            mate.motion = TripleShotPlayerRenderer.Motion.IDLE
            clampActorToPlayableArea(actor: mate)
        }

        // The defense resets to its half-court shell instead of remaining under the previous rim.
        for defender in actors.filter({ $0.team != team }) {
            let home = roleHomeSpot(team: defender.team, role: defender.role, attacking: false)
            defender.x = home.x
            defender.y = home.y
            defender.vx = 0
            defender.vy = 0
            defender.motion = TripleShotPlayerRenderer.Motion.IDLE
            clampActorToPlayableArea(actor: defender)
        }

        for mate in offenseMates {
            mate.facing = stableIdleFacingTowardPoint(actor: mate, targetX: handler.x, targetY: handler.y)
        }
    }

    func previewMatchupFor(defender: Actor) -> Actor? {
        let opponents = actors.filter { $0.team != defender.team }
        return opponents.first(where: { $0.role == defender.role })
            ?? opponents.kMinBy({ distance(a: defender, b: $0) })
    }

    /**
     * Build a stable defensive plan once per possession. Man-to-man is the default. A 3v3 team can
     * occasionally pack the paint when the opponent selected two genuine interior threats.
     */
    func prepareDefenseForPossession(offenseTeam: Team, now: Int64) {
        defendingTeam = offenseTeam == Team.HUMAN ? Team.OPPONENT : Team.HUMAN
        activeDefenseScheme = chooseDefenseScheme(defenseTeam: defendingTeam ?? Team.OPPONENT, offenseTeam: offenseTeam)
        rebuildDefensiveAssignments(offenseTeam: offenseTeam)
        for defender in actors.filter({ $0.team == defendingTeam }) {
            defender.screenedUntil = 0
            defender.lastStealAttempt = now - Self.TEAM_STEAL_RETRY_MS
        }
        if defendingTeam == Team.HUMAN { notifyHumanGuidanceIfChanged() }
    }

    func chooseDefenseScheme(defenseTeam: Team, offenseTeam: Team) -> DefenseScheme {
        if teamSize < 3 { return DefenseScheme.MAN_TO_MAN }

        /*
         * A zone is useful only when it owns real floor responsibilities. The current 2-1 shell keeps
         * three DISTINCT anchors and always promotes the closest zone defender to the live ball. Use it
         * selectively rather than every possession. (The comment's "human team zones less often" is not
         * implemented on Android: both teams use the same chance.)
         */
        let offense = actors.filter { $0.team == offenseTeam }
        let paintThreats = offense.filter { interiorThreatScore(actor: $0) >= 0.64 }.count
        let perimeterThreats = offense.filter {
            max($0.profile.ratings.midRange, $0.profile.ratings.threePoint) >= 80
        }.count
        let zoneChance: Float
        if paintThreats >= 2 && perimeterThreats <= 1 {
            zoneChance = 0.42
        } else if paintThreats >= 1 {
            zoneChance = 0.24
        } else {
            zoneChance = 0.14
        }
        return random.nextFloat() < zoneChance ? DefenseScheme.ZONE : DefenseScheme.MAN_TO_MAN
    }

    func interiorThreatScore(actor: Actor) -> Float {
        let r = actor.profile.ratings
        var sum: Float = r.sizeRating.toFloat() * 0.21
        sum = sum + r.strength.toFloat() * 0.19
        sum = sum + r.inside.toFloat() * 0.22
        sum = sum + r.dunking.toFloat() * 0.14
        sum = sum + r.jumping.toFloat() * 0.14
        sum = sum + r.offense.toFloat() * 0.10
        return sum / 100
    }

    /** Stable one-to-one responsibilities are retained even while a zone is used as the shell. */
    func rebuildDefensiveAssignments(offenseTeam: Team) {
        defensiveAssignments.clear()
        var offense = actors.filter { $0.team == offenseTeam }
        let defenders = actors.filter { $0.team != offenseTeam }
        if offense.isEmpty || defenders.isEmpty { return }

        func matchupCost(defender: Actor, candidate: Actor) -> Float {
            let rolePenalty: Float
            if defender.role == candidate.role {
                rolePenalty = 0
            } else if defender.role == TeamRole.WING || candidate.role == TeamRole.WING {
                rolePenalty = 46
            } else {
                rolePenalty = 78
            }
            let d = defender.profile.ratings
            let c = candidate.profile.ratings
            let sizePenalty: Float
            if candidate.role == TeamRole.INTERIOR {
                let heightGap: Float = abs(d.sizeRating - c.sizeRating).toFloat() * 0.75
                sizePenalty = heightGap + abs(d.strength - c.strength).toFloat() * 0.35
            } else {
                let agilityGap: Float = abs(d.agility - c.agility).toFloat() * 0.32
                sizePenalty = agilityGap + abs(d.speed - c.speed).toFloat() * 0.24
            }
            let fixed: Float = rolePenalty + sizePenalty
            return fixed + distance(a: defender, b: candidate) * 0.11
        }

        // The controlled human receives the most intuitive role-matched assignment first.
        if let controlled = defenders.first(where: { $0.controlled }) {
            let target = offense.kMinBy({ matchupCost(defender: controlled, candidate: $0) })
            if let target = target {
                defensiveAssignments[controlled.id] = target.id
                if let index = offense.firstIndex(where: { $0 === target }) { offense.remove(at: index) }
            }
        }

        let ordered = defenders
            .filter { !$0.controlled }
            .kSortedByDescending { $0.profile.ratings.defense * 2 + $0.profile.ratings.agility }
        for defender in ordered {
            guard let target = offense.kMinBy({ matchupCost(defender: defender, candidate: $0) }) else { continue }
            defensiveAssignments[defender.id] = target.id
            if let index = offense.firstIndex(where: { $0 === target }) { offense.remove(at: index) }
        }
    }

    /// Kotlin `Map<String, Actor>` built with `toMap()` (a LinkedHashMap): defenderId -> offense actor, in the
    /// insertion order of `defensiveAssignments` (part 2 iterates it).
    func assignmentActors() -> KLinkedMap<String, Actor> {
        var result = KLinkedMap<String, Actor>()
        for (defenderId, offenseId) in defensiveAssignments {
            if let actor = actors.first(where: { $0.id == offenseId }) {
                result[defenderId] = actor
            }
        }
        return result
    }

    func notifyHumanGuidanceIfChanged(force: Bool = false) {
        let guidance = humanGuidance()
        if !force && guidance == lastGuidance { return }
        lastGuidance = guidance
        listener?.onHumanGuidanceChanged(guidance: guidance)
    }

    /**
     * A screen can trigger a normal basketball switch. The team with the local human deliberately
     * switches less often, unless the screened defender is badly beaten, so controls stay learnable.
     */
    func maybeSwitchAssignmentsForScreen(
        screener: Actor,
        ballHandler: Actor,
        screenedDefender: Actor,
        now: Int64
    ) {
        if activeDefenseScheme == DefenseScheme.ZONE { return }
        let defense = screenedDefender.team
        if defense != defendingTeam { return }

        guard let screenerDefenderEntry = defensiveAssignments.entries.first(where: { $0.value == screener.id })
        else { return }
        guard let screenerDefender = actors.first(where: { $0.id == screenerDefenderEntry.key }) else { return }
        if screenerDefender.id == screenedDefender.id { return }

        let handlerEntry = defensiveAssignments.entries.first(where: { $0.value == ballHandler.id })
        if handlerEntry?.key != screenedDefender.id { return }

        let probability = BasketballMoves.switchChance(defense: screenerDefender.profile.ratings.defense)
        if random.nextFloat() >= probability {
            screenerDefender.screenedUntil = now + 1000 + random.nextInt(1001).toLong()
            return
        }

        defensiveAssignments[screenedDefender.id] = screener.id
        defensiveAssignments[screenerDefender.id] = ballHandler.id
        if defense == Team.HUMAN { notifyHumanGuidanceIfChanged() }
    }

    func actorSnapshots() -> [ActorSnapshot] {
        return actors.map {
            ActorSnapshot(
                id: $0.id,
                team: $0.team,
                characterId: $0.characterId,
                sourceX: $0.x,
                sourceY: $0.y,
                hasBall: $0.hasBall,
                controlled: $0.controlled,
                boost01: $0.boost01
            )
        }
    }

    /**
     * Lightweight source-space snapshot used only as a safety net when an integrating Activity
     * recreates us during a portrait/landscape change. The normal path uses configChanges and never
     * needs this, but a host app is allowed to have different manifest flags.
     */
    func saveRuntimeState() -> ABundle {
        let b = ABundle()
        b.putString("possession", possession?.name)
        b.putString("activeHumanActorId", activeHumanActorId)
        b.putLong("possessionStartedAt", possessionStartedAt)
        b.putString("trackedHandlerId", trackedHandlerId)
        b.putLong("trackedHandlerSince", trackedHandlerSince)
        b.putString("defendingTeam", defendingTeam?.name)
        b.putString("defenseScheme", activeDefenseScheme.name)

        b.putString("dribblePickedUpBy", dribbleHold.pickedUpBy)
        b.putLong("dribblePickedUpAt", dribbleHold.pickedUpAt)
        b.putBoolean("ballVisible", ballVisible)
        b.putBoolean("ballInFlight", ballInFlight)
        b.putBoolean("looseBall", looseBall)
        b.putFloat("ballSourceX", ballSourceX)
        b.putFloat("ballSourceY", ballSourceY)
        b.putFloat("ballCameraFocusX", ballCameraFocusX)
        b.putFloat("ballCameraFocusY", ballCameraFocusY)
        // A loose ball (or one in the air) continues from where it is, with its speed, after recreation.
        var looseNow: (first: ReboundPhysics.Vec3, second: ReboundPhysics.Vec3)? = nil
        if looseBall, let path = loosePath {
            looseNow = (first: path.position(timeS: looseElapsedS()), second: path.velocity(timeS: looseElapsedS()))
        }
        let ballNow = looseNow?.first
            ?? ReboundPhysics.Vec3(x: premiumFlightBall.x, y: premiumFlightBall.y, z: premiumFlightBall.z)
        let speedNow = looseNow?.second ?? ReboundPhysics.Vec3(x: 0, y: 0, z: 0)
        b.putFloatArray("looseWorld", [ballNow.x, ballNow.y, ballNow.z, speedNow.x, speedNow.y, speedNow.z])
        // A dead ball and an inbound survive recreation: the ball lies where it was and the inbound starts again.
        if let d = deadBall, let p = deadBallWorld() {
            let v = d.path.velocity(timeS: deadBallElapsedS(d: d, now: gameTime()))
            b.putFloatArray("deadBall", [p.x, p.y, p.z, v.x, v.y, v.z])
        }
        if let it = inbound { b.putString("inboundTeam", it.team.name); b.putBoolean("inboundAfterBasket", it.afterBasket) }
        // Android stores the Int resource id; iOS drawable ids are names (never read back, see the header).
        b.putString("ballSkinResId", currentBallSkinResId)

        b.putFloat("cameraCenterX", cameraCenterX)
        b.putFloat("cameraCenterY", cameraCenterY)
        b.putFloat("cameraZoom", cameraZoom)
        b.putBoolean("cameraInitialized", cameraInitialized)

        b.putStringArrayList("assignmentKeys", defensiveAssignments.keys)
        b.putStringArrayList("assignmentValues", defensiveAssignments.keys.compactMap { defensiveAssignments[$0] })

        b.putInt("actorCount", actors.count)
        for (index, actor) in actors.enumerated() {
            let k = "a\(index)_"
            b.putString(k + "id", actor.id)
            b.putFloat(k + "x", actor.x)
            b.putFloat(k + "y", actor.y)
            b.putFloat(k + "vx", actor.vx)
            b.putFloat(k + "vy", actor.vy)
            b.putBoolean(k + "hasBall", actor.hasBall)
            b.putBoolean(k + "controlled", actor.controlled)
            b.putString(k + "facing", actor.facing.name)
            b.putString(k + "motion", actor.motion.name)
            b.putBoolean(k + "mirror", actor.mirror)
            b.putFloat(k + "dribblePhase", actor.dribblePhase)
            b.putFloat(k + "dribbleBounce", actor.dribbleBounce)
            b.putFloat(k + "dribbleHandSign", actor.dribbleHandSign)
            b.putFloat(k + "jumpPx", actor.jumpPx)
            b.putLong(k + "jumpStarted", actor.jumpStarted)
            b.putLong(k + "jumpUntil", actor.jumpUntil)
            b.putLong(k + "screenedUntil", actor.screenedUntil)
            b.putString(k + "screenTargetId", actor.screenTargetId)
            b.putLong(k + "screenStartedAt", actor.screenStartedAt)
            b.putLong(k + "screenOverAt", actor.screenOverAt)
            b.putFloat(k + "boost01", actor.boost01)
            b.putLong(k + "cutUntil", actor.cutUntil)
            b.putLong(k + "lastAiDecision", actor.lastAiDecision)
            b.putLong(k + "lastStealAttempt", actor.lastStealAttempt)
            b.putLong(k + "screenCooldownUntil", actor.screenCooldownUntil)
            b.putString(k + "role", actor.role.name)
            b.putLong(k + "possessionReceivedAt", actor.possessionReceivedAt)
            b.putLong(k + "lastReboundClaimAt", actor.lastReboundClaimAt)
            b.putLong(k + "actionLockUntil", actor.actionLockUntil)
            b.putLong(k + "fakeBurstUntil", actor.fakeBurstUntil)
            b.putFloat(k + "fakeBurstSign", actor.fakeBurstSign)
            b.putLong(k + "lastMoveUpdate", actor.lastMoveUpdate)
            b.putLong(k + "lastMeaningfulMovementAt", actor.lastMeaningfulMovementAt)
        }
        return b
    }

    func restoreRuntimeState(state: ABundle) -> Bool {
        if actors.isEmpty { return false }
        cancelBallAnimator()
        resetTouchInteractionState(restoreActorMotion: false)

        let savedCount = state.getInt("actorCount", -1)
        if savedCount != actors.count { return false }
        pendingShotActor = nil

        for index in kuntil(0, savedCount) {
            let k = "a\(index)_"
            guard let id = state.getString(k + "id") else { return false }
            guard let actor = actors.first(where: { $0.id == id }) else { return false }
            actor.x = state.getFloat(k + "x", actor.x)
            actor.y = state.getFloat(k + "y", actor.y)
            actor.vx = state.getFloat(k + "vx", 0)
            actor.vy = state.getFloat(k + "vy", 0)
            actor.hasBall = state.getBoolean(k + "hasBall", false)
            actor.controlled = state.getBoolean(k + "controlled", false)
            actor.facing = TripleShotPlayerRenderer.Facing.named(state.getString(k + "facing") ?? "") ?? actor.facing
            actor.motion = TripleShotPlayerRenderer.Motion.named(state.getString(k + "motion") ?? "") ?? actor.motion
            actor.mirror = state.getBoolean(k + "mirror", actor.mirror)
            actor.dribblePhase = state.getFloat(k + "dribblePhase", 0)
            actor.dribbleBounce = state.getFloat(k + "dribbleBounce", 0)
            actor.dribbleHandSign = state.getFloat(k + "dribbleHandSign", 1)
            // A shot in the air cannot survive recreation (its ball animator is gone); land everybody.
            actor.shot = nil
            actor.liftM = 0
            actor.jumpPx = 0
            actor.jumpStarted = state.getLong(k + "jumpStarted", 0)
            actor.jumpUntil = state.getLong(k + "jumpUntil", 0)
            actor.screenedUntil = state.getLong(k + "screenedUntil", 0)
            actor.screenTargetId = state.getString(k + "screenTargetId")
            actor.screenStartedAt = state.getLong(k + "screenStartedAt", 0)
            actor.screenOverAt = state.getLong(k + "screenOverAt", 0)
            actor.boost01 = state.getFloat(k + "boost01", 0)
            actor.cutUntil = state.getLong(k + "cutUntil", 0)
            actor.lastAiDecision = state.getLong(k + "lastAiDecision", 0)
            actor.lastStealAttempt = state.getLong(k + "lastStealAttempt", 0)
            actor.screenCooldownUntil = state.getLong(k + "screenCooldownUntil", 0)
            actor.role = TeamRole.named(state.getString(k + "role") ?? "") ?? actor.role
            actor.possessionReceivedAt = state.getLong(k + "possessionReceivedAt", 0)
            actor.lastReboundClaimAt = state.getLong(k + "lastReboundClaimAt", 0)
            actor.actionLockUntil = state.getLong(k + "actionLockUntil", 0)
            actor.fakeBurstUntil = state.getLong(k + "fakeBurstUntil", 0)
            actor.fakeBurstSign = state.getFloat(k + "fakeBurstSign", 0)
            actor.lastMoveUpdate = state.getLong(k + "lastMoveUpdate", 0)
            actor.lastMeaningfulMovementAt = state.getLong(k + "lastMeaningfulMovementAt", actor.possessionReceivedAt)
            clampActorToPlayableArea(actor: actor)
        }

        possession = state.getString("possession").flatMap { Team.named($0) }
        activeHumanActorId = state.getString("activeHumanActorId") ?? activeHumanActorId
        possessionStartedAt = state.getLong("possessionStartedAt", 0)
        trackedHandlerId = state.getString("trackedHandlerId")
        trackedHandlerSince = state.getLong("trackedHandlerSince", 0)
        defendingTeam = state.getString("defendingTeam").flatMap { Team.named($0) }
        activeDefenseScheme = DefenseScheme.named(state.getString("defenseScheme") ?? "") ?? DefenseScheme.MAN_TO_MAN

        defensiveAssignments.clear()
        let keys = state.getStringArrayList("assignmentKeys") ?? []
        let values = state.getStringArrayList("assignmentValues") ?? []
        for (key, value) in zip(keys, values) { defensiveAssignments[key] = value }

        dribbleHold.restore(holderId: state.getString("dribblePickedUpBy"), at: state.getLong("dribblePickedUpAt", 0))
        ballVisible = state.getBoolean("ballVisible", false)
        ballSourceX = state.getFloat("ballSourceX", Self.FULL_COURT_CENTER_X)
        ballSourceY = state.getFloat("ballSourceY", Self.FULL_COURT_CENTER_Y)
        ballCameraFocusX = state.getFloat("ballCameraFocusX", ballSourceX)
        ballCameraFocusY = state.getFloat("ballCameraFocusY", ballSourceY)
        currentBallSkinResId = R.drawable.basketball
        currentBallDrawable = nil

        // A ValueAnimator itself cannot survive Activity recreation. If rotation happened during a
        // pass/shot, continue from that exact ball position as a loose ball instead of restarting
        // the entire match or freezing an orphaned airborne ball forever.
        let wasInFlight = state.getBoolean("ballInFlight", false)
        looseBall = state.getBoolean("looseBall", false) || wasInFlight
        ballInFlight = false
        ballFlightKind = BallFlightKind.NONE
        loosePath = nil
        if looseBall {
            let saved = state.getFloatArray("looseWorld")
            let start: ReboundPhysics.Vec3
            if let saved = saved, saved.count == 6 {
                start = ReboundPhysics.Vec3(x: saved[0], y: kmax(saved[1], ReboundPhysics.BALL_RADIUS), z: saved[2])
            } else {
                start = ReboundPhysics.Vec3(x: TripleShotWorldCoordinates.team(sourceX: ballSourceX, sourceY: ballSourceY).x, y: 1,
                                            z: TripleShotWorldCoordinates.team(sourceX: ballSourceX, sourceY: ballSourceY).z)
            }
            let speed: ReboundPhysics.Vec3
            if let saved = saved, saved.count == 6 {
                speed = ReboundPhysics.Vec3(x: saved[3], y: saved[4], z: saved[5])
            } else {
                speed = ReboundPhysics.Vec3(x: 0, y: 0, z: 0)
            }
            loosePath = ReboundPhysics.simulate(start: start, velocity: speed, basket: nearestReboundBasket(z: start.z))
            looseStartedAt = gameTime()
            looseContactsPlayed = 0
        }
        if let it = state.getFloatArray("deadBall"), it.count == 6 {
            deadBall = DeadBall(path: ReboundPhysics.simulate(start: ReboundPhysics.Vec3(x: it[0], y: kmax(it[1], ReboundPhysics.BALL_RADIUS), z: it[2]),
                                                              velocity: ReboundPhysics.Vec3(x: it[3], y: it[4], z: it[5]), basket: nil),
                                startedAt: gameTime())
        } else {
            deadBall = nil
        }
        inbound = nil
        returningInbounderId = nil
        // Kotlin `runCatching { Team.valueOf(it) }.getOrNull()`: an unknown name is no inbound.
        let inboundTeam = state.getString("inboundTeam").flatMap { Team.named($0) }
        if inboundTeam != nil {
            looseBall = false
            loosePath = nil
            ballVisible = false
            for it in actors { it.hasBall = false }
        }

        cameraCenterX = state.getFloat("cameraCenterX", Self.FULL_COURT_CENTER_X)
        cameraCenterY = state.getFloat("cameraCenterY", Self.FULL_COURT_CENTER_Y)
        cameraZoom = state.getFloat("cameraZoom", Self.QUESTION_CAMERA_ZOOM)
        cameraInitialized = state.getBoolean("cameraInitialized", true)

        for human in actors.filter({ $0.team == Team.HUMAN }) {
            human.controlled = human.id == activeHumanActorId
        }

        if ballVisible {
            if looseBall { syncBallViewFromSource() } else { updateHeldBall() }
        }
        if let inboundTeam = inboundTeam { startInbound(team: inboundTeam, afterBasket: state.getBoolean("inboundAfterBasket", false)) }
        refreshLiveFacing(now: gameTime())
        if let possession = possession { listener?.onPossessionChanged(team: possession) }
        invalidate()
        return true
    }

    /// Kotlin positional call form `restoreRuntimeState(state)`.
    func restoreRuntimeState(_ state: ABundle) -> Bool {
        return restoreRuntimeState(state: state)
    }

    /**
     * Where the basket the player's team attacks (backboard and rim) is drawn, in this view's pixels, so
     * shot messages can stay clear of it. Null before the first framed picture.
     */
    func humanBasketScreenBounds() -> ARectF? {
        let hoop = attackingHoop(team: Team.HUMAN)
        let rim = TripleShotWorldCoordinates.team(sourceX: hoop.footX, sourceY: hoop.footY)
        let boardZ: Float = rim.z + (rim.z > 0 ? 0.67 : -0.67)
        let points = [
            CourtPoint(x: rim.x - 1.3, y: 4.6, z: boardZ), CourtPoint(x: rim.x + 1.3, y: 4.6, z: boardZ),
            CourtPoint(x: rim.x - 1.3, y: 2.8, z: rim.z), CourtPoint(x: rim.x + 1.3, y: 2.8, z: rim.z)
        ]
        var corners: [(first: Float, second: Float)] = []
        for point in points {
            guard let projected = gpuWorld.project(p: point) else { return nil }
            corners.append(projected)
        }
        return ARectF(corners.map { $0.first }.min()!, corners.map { $0.second }.min()!,
                      corners.map { $0.first }.max()!, corners.map { $0.second }.max()!)
    }

    /** True once every texture of the 3D court is on the GPU (no loading spinner needed). */
    func isWorldReadyNow() -> Bool { return gpuWorld.isWorldReady() }

    func setActorBoost(actorId: String, boost01: Float) {
        actors.first(where: { $0.id == actorId })?.boost01 = boost01.coerceIn(0, 0.35)
    }

    /// Kotlin positional call form `setActorBoost(id, boost)`.
    func setActorBoost(_ actorId: String, _ boost01: Float) {
        setActorBoost(actorId: actorId, boost01: boost01)
    }

    func humanActorIds() -> [String] { return actors.filter { $0.team == Team.HUMAN }.map { $0.id } }
    func opponentActorIds() -> [String] { return actors.filter { $0.team == Team.OPPONENT }.map { $0.id } }

    func startPossession(team: Team, restartFromOwnBaseline: Bool = false) {
        cancelBallAnimator()
        resetTouchInteractionState()
        cancelStealChase()
        resetAlleyState()
        clearShotMotions()
        shotClockLeftMs = TripleShotTeamCourtView.SHOT_CLOCK_MS
        for actor in actors { actor.trail.clear() }
        looseBall = false
        ballInFlight = false
        ballFlightKind = BallFlightKind.NONE
        for actor in actors {
            actor.hasBall = false
            actor.screenTargetId = nil
            actor.cutUntil = 0
            actor.actionLockUntil = 0
            actor.fakeBurstUntil = 0
            actor.travelScale = 0
            actor.returnPassId = nil
            actor.screenPlantedAt = 0
            actor.screenHoldUntil = 0
            actor.screenOverAt = 0
        }
        // In a match every restart after a dead ball is a real inbound (review 7.2 / 7.3): the ball is fetched where it
        // lies and thrown in from out of bounds. The first possession and the practice drills start as before.
        if practiceAction == nil && (deadBall != nil || restartFromOwnBaseline) {
            startInbound(team: team, afterBasket: restartFromOwnBaseline)
            return
        }
        deadBall = nil
        inbound = nil
        possession = team
        requestedPracticeScreens.clear()
        let now = gameTime()
        possessionStartedAt = now

        let handler: Actor
        if team == Team.HUMAN {
            // Local play deliberately starts with the real player whenever their team wins the
            // question. That keeps the human involved even if their basketball role is not PG.
            handler = actors.first(where: { $0.id == "H0" })
                ?? actors.first(where: { $0.id == activeHumanActorId && $0.team == Team.HUMAN })
                ?? actors.first(where: { $0.team == Team.HUMAN })!
        } else {
            // Structured possessions start through the assigned point guard instead of handing the
            // ball to whichever bot happened to stand nearest the rim.
            handler = actors.first(where: { $0.team == Team.OPPONENT && $0.role == TeamRole.POINT_GUARD })
                ?? actors.first(where: { $0.team == Team.OPPONENT })!
        }
        if restartFromOwnBaseline {
            placeDeadBallRestartFormation(team: team, handler: handler)
        }

        handler.hasBall = true
        dribbleHold.ballCaught()
        handler.possessionReceivedAt = now
        handler.lastMeaningfulMovementAt = now
        // A new ball-handler must face the basket they are ACTUALLY attacking immediately.
        handler.facing = facingTowardAttackingHoop(actor: handler)
        trackedHandlerId = handler.id
        trackedHandlerSince = now
        if team == Team.HUMAN { setControlled(id: handler.id) }

        prepareDefenseForPossession(offenseTeam: team, now: now)
        ballVisible = true
        updateCamera(force: !cameraInitialized)
        updateHeldBall()
        listener?.onPossessionChanged(team: team)
        invalidate()
    }

    /// Kotlin positional call form `startPossession(team, restartFromOwnBaseline = ...)`.
    func startPossession(_ team: Team, restartFromOwnBaseline: Bool = false) {
        startPossession(team: team, restartFromOwnBaseline: restartFromOwnBaseline)
    }

    func clearForQuestion() {
        cancelBallAnimator()
        resetTouchInteractionState()
        cancelStealChase()
        resetAlleyState()
        clearShotMotions()
        listener?.onShotFeedbackCleared()
        reboundWaitSpots.removeAll()
        // A dead ball stays where it lies during the question (review 7.2); an inbound starts again after it, and may
        // start with the players at their spots, as the card covered the court.
        inbound = nil
        returningInbounderId = nil
        questionCoveredCourt = true
        possessionStartedAt = 0
        lastLiveTick = 0
        possession = nil
        looseBall = false
        ballInFlight = false
        ballFlightKind = BallFlightKind.NONE
        ballVisible = false
        for actor in actors {
            actor.hasBall = false
            actor.motion = TripleShotPlayerRenderer.Motion.IDLE
        }
        // Keep the last live camera framing while the question is on screen. Resetting to 1x here
        // made every dead-ball question suddenly reveal the whole court and hid the sense of travel.
        if !cameraInitialized {
            cameraCenterX = Self.FULL_COURT_CENTER_X
            cameraCenterY = Self.FULL_COURT_CENTER_Y
            cameraZoom = Self.QUESTION_CAMERA_ZOOM
            cameraInitialized = true
        }
        listener?.onShotQuality(percent: 0, visible: false)
        invalidate()
    }

    override func onAttachedToWindow() {
        super.onAttachedToWindow()
        removeCallbacks(aiRunnable)
        post(aiRunnable)
    }

    override func onDetachedFromWindow() {
        actionHandler.removeCallbacksAndMessages(nil)
        removeCallbacks(aiRunnable)
        resetTouchInteractionState()
        cancelBallAnimator()
        super.onDetachedFromWindow()
    }

    /**
     * Team-game input contract.
     *
     * SWIPE has first priority and moves the currently controlled human on offense, defense,
     * during a pass/shot flight, and while chasing a loose ball. A gesture is classified as a
     * swipe by its TOTAL distance from ACTION_DOWN, not by one tiny MOVE-event delta.
     *
     * Existing team interactions remain intact:
     * - tap teammate -> pass (or defensive switch),
     * - double tap teammate -> give and go (pass, keep your own player, get it back),
     * - long press teammate -> screen,
     * - stationary hold on empty court while owning the ball -> shot gather/release.
     *
     * Two-finger shooting is also preserved: the primary finger may keep moving while a second
     * finger holds the shot. Only a same-finger hold is cancelled when that finger turns into
     * a swipe.
     */
    override func onTouchEvent(_ event: AMotionEvent) -> Bool {
        if pauseAt > 0 { return true }
        _ = gestureDetector.onTouchEvent(event)

        // Questions/dead transitions deliberately freeze court control. Ball flight and loose-ball
        // phases do NOT freeze movement: those are exactly the moments when rebounding/rotation
        // movement matters.
        if possession == nil {
            if event.actionMasked == AMotionEvent.ACTION_UP || event.actionMasked == AMotionEvent.ACTION_CANCEL {
                resetTouchInteractionState()
            }
            return true
        }

        switch event.actionMasked {
        case AMotionEvent.ACTION_DOWN:
            ALog.d("TRIPLE_INPUT", "team down x=\(javaString(event.x)) y=\(javaString(event.y)) possession=\(possession?.name ?? "null")")
            cancelPendingShotHold()

            dragPointerId = event.getPointerId(event.actionIndex)
            dragDownX = event.x
            dragDownY = event.y
            lastTouchX = event.x
            lastTouchY = event.y
            dragMoved = false
            humanMoveAt = gameTime()

            // A press nearer a teammate than the basket is a pass, never a shot.
            pendingPassIntent = passIntentAt(pointerId: dragPointerId, x: event.x, y: event.y)
            if pendingPassIntent == nil && canHumanJumpOffBall() {
                // Without the ball while a teammate has it: a press is a jump (for a lob at the rim).
                scheduleOffBallJump(pointerId: dragPointerId, x: event.x, y: event.y)
            } else if pendingPassIntent == nil {
                scheduleShotHold(pointerId: dragPointerId, x: event.x, y: event.y)
            }
            return true

        case AMotionEvent.ACTION_POINTER_DOWN:
            /*
             * Preserve the existing two-finger gather: finger A can keep the player moving,
             * finger B can hold/release the shot. This path is intentionally disabled while
             * the ball is already travelling or loose.
             */
            if shotPointerId < 0 &&
                !shotHoldActive &&
                !ballInFlight &&
                !looseBall &&
                possession == Team.HUMAN &&
                currentBallHandler()?.team == Team.HUMAN {
                let index = event.actionIndex
                // Run with one finger, pass with the other: a second finger near a teammate passes.
                let intent = passIntentAt(pointerId: event.getPointerId(index), x: event.getX(index), y: event.getY(index))
                if let intent = intent { pendingPassIntent = intent } else { startShotHold(pointerId: event.getPointerId(index)) }
            }
            return true

        case AMotionEvent.ACTION_MOVE:
            let idx = event.findPointerIndex(dragPointerId)
            if idx >= 0 {
                let x = event.getX(idx)
                let y = event.getY(idx)
                let dx = x - lastTouchX
                let dy = y - lastTouchY

                let totalDx = x - dragDownX
                let totalDy = y - dragDownY
                let totalDistanceSq = totalDx * totalDx + totalDy * totalDy
                let movementSlopSq = movementTouchSlopPx * movementTouchSlopPx

                if !dragMoved && totalDistanceSq > movementSlopSq {
                    dragMoved = true
                    cancelPendingShotHold()
                    // Steering by hand always beats the automatic run to the ball.
                    cancelStealChase()
                    // A swipe is movement: the press that started it is no longer a pass.
                    if pendingPassIntent?.pointerId == dragPointerId { pendingPassIntent = nil }
                    cancelPendingJump()

                    /*
                     * If the primary finger itself had become a stationary shot hold, movement
                     * wins immediately. A second-finger hold is NOT cancelled, so running shots
                     * remain possible.
                     */
                    if shotHoldActive && shotPointerId == dragPointerId {
                        cancelShotHoldForMovement()
                    }
                }

                if dragMoved {
                    let actor = actors.first(where: { $0.controlled })
                    if actor?.hasBall == true && actor?.shot == nil && !ballInFlight && !looseBall {
                        let spin = circularGesture.move(dx: dx, dy: dy, now: gameTime())
                        if spin != 0 { trySpin(actor: actor!, direction: spin, now: gameTime()); dribbleGesture.reset() }
                        else if dribbleGesture.move(dx: dx, now: gameTime()) != 0 { crossHands(actor: actor!, now: gameTime()) }
                    }
                    moveControlledBy(dxPx: dx, dyPx: dy)
                }

                lastTouchX = x
                lastTouchY = y
            }

            if shotHoldActive {
                updateShotMeter()
            }
            return true

        case AMotionEvent.ACTION_POINTER_UP:
            let pointerId = event.getPointerId(event.actionIndex)

            if pointerId == shotPointerId && shotHoldActive {
                releaseShot()
            }
            if let intent = pendingPassIntent, intent.pointerId == pointerId && (pointerId != dragPointerId || !dragMoved) {
                executePassIntent(intent: intent)
            }

            if pointerId == dragPointerId {
                dragPointerId = -1
            }
            return true

        case AMotionEvent.ACTION_UP:
            // A quick still tap (released before the hold delay) while driving at the basket is enough
            // for a layup or a dunk. Jump shots still need the press, because their release is timed.
            // Caught a lob in the air: lifting the finger throws it (an alley-oop dunk close to the rim).
            let flyer = actors.first(where: { $0.id == activeHumanActorId })
            let air = flyer?.shot
            if !dragMoved, let flyer = flyer, flyer.hasBall, let air = air, air.alleyOop && air.caught && !air.released {
                cancelPendingShotHold()
                pendingPassIntent = nil
                throwFromAir(me: flyer)
                dragPointerId = -1
                dragMoved = false
                return true
            }
            if pendingJumpRunnable != nil && !dragMoved {
                cancelPendingJump()
                startHumanLobJump()
            }
            let quickTap = pendingShotRunnable != nil && !dragMoved && !shotHoldActive
            cancelPendingShotHold()
            let pointerId = event.getPointerId(event.actionIndex)
            if quickTap { tryTapFinish() }
            if let intent = pendingPassIntent, intent.pointerId == pointerId && !dragMoved {
                executePassIntent(intent: intent)
            }
            pendingPassIntent = nil

            /*
             * If the shot hold is still active here, it is valid to release. A same-finger
             * swipe would already have cancelled the hold inside ACTION_MOVE. This also keeps
             * the two-finger path correct if the movement finger was lifted before the shot
             * finger.
             */
            if shotHoldActive && pointerId == shotPointerId {
                releaseShot()
            }

            dragPointerId = -1
            dragMoved = false
            humanMoveAt = gameTime()
            stopControlledMovement()

            if !shotHoldActive {
                listener?.onShotQuality(percent: 0, visible: false)
            }
            return true

        case AMotionEvent.ACTION_CANCEL:
            stopControlledMovement()
            resetTouchInteractionState()
            return true

        default:
            break
        }

        return true
    }

    func scheduleShotHold(pointerId: Int, x: Float, y: Float) {
        cancelPendingShotHold()

        if possession != Team.HUMAN { return }
        if ballInFlight || looseBall || shotHoldActive || pendingShotActor != nil { return }

        guard let handler = currentBallHandler() else { return }
        if handler.team != Team.HUMAN || handler.id != activeHumanActorId { return }

        // A teammate owns tap/pass/screen semantics. Holding on the CONTROLLED player itself is
        // still a valid shot gather, matching the freedom of the 1v1 control scheme. A press that lands on a
        // defender's body (crowded at the rim) is still a shot or a finish: on offense it has no other meaning.
        let touchedActor = actorAt(x: x, y: y)
        if let touchedActor = touchedActor, touchedActor.team == Team.HUMAN && touchedActor.id != activeHumanActorId { return }

        let runnable = ARunnable { [weak self] in
            guard let self = self else { return }
            self.pendingShotRunnable = nil
            if !self.dragMoved &&
                self.dragPointerId == pointerId &&
                self.possession == Team.HUMAN &&
                !self.ballInFlight &&
                !self.looseBall {
                self.startShotHold(pointerId: pointerId)
            }
        }

        pendingShotRunnable = runnable
        postDelayed(runnable, Self.SHOT_HOLD_DELAY_MS)
    }

    func cancelPendingShotHold() {
        if let runnable = pendingShotRunnable { removeCallbacks(runnable) }
        pendingShotRunnable = nil
    }

    /**
     * The shot press is recognised (a still hold, or a second finger while the first keeps running).
     * Owner's rule (2026-11-30): the shot starts NOW - short gather, then the jump - and letting go throws the
     * ball at once. The kind of shot comes from how the player was moving: standing jumps in place, a drive at
     * the basket becomes a layup or a dunk, moving away is a fadeaway, any other direction drifts that way.
     */
    func startShotHold(pointerId: Int) {
        guard let handler = currentBallHandler() else { return }
        if handler.team != Team.HUMAN ||
            handler.id != activeHumanActorId ||
            ballInFlight ||
            looseBall ||
            pendingShotActor != nil { return }

        cancelPendingShotHold()
        let now = gameTime()
        let plan = planShot(actor: handler, now: now)
        if !startShot(actor: handler, plan: plan, aiPercent: nil) { return }
        // Layups and dunks release by themselves at the top; the finger no longer matters.
        if plan.autoRelease { return }
        shotPointerId = pointerId
        shotHoldActive = true
        shotHoldStarted = now
        updateShotMeter()
    }

    /** A quick tap while driving at the basket is enough for a layup or a dunk (no timing needed). */
    func tryTapFinish() {
        if possession != Team.HUMAN || ballInFlight || looseBall || pendingShotActor != nil { return }
        guard let handler = currentBallHandler() else { return }
        if handler.team != Team.HUMAN || handler.id != activeHumanActorId { return }
        let now = gameTime()
        let plan = planShot(actor: handler, now: now)
        let (vx, vz) = handler.trail.velocity(now: now)
        ALog.i("TRIPLE_SHOT", "tap finish=\(plan.finish.name) distM=\(fmt2(value: metresToHoop(actor: handler))) " +
            "speedMps=\(fmt2(value: khypot(vx, vz)))")
        if plan.autoRelease { _ = startShot(actor: handler, plan: plan, aiPercent: nil) }
    }

    /**
     * A swipe must always beat a same-finger shot hold. Before the feet leave the floor the shot is simply
     * called off; once the player is in the air the shot goes on and is released when the finger lifts.
     * This does NOT affect a second-finger gather ("run with one finger, shoot with the other").
     */
    func cancelShotHoldForMovement() {
        if !shotHoldActive { return }
        let found = actors.first(where: { $0.id == activeHumanActorId })
        guard let handler = found, let motion = handler.shot, !motion.released else {
            shotHoldActive = false
            shotPointerId = -1
            shotHoldStarted = 0
            hideShotMeter()
            return
        }
        if gameTime() >= motion.jumpAt { return }

        shotHoldActive = false
        shotPointerId = -1
        shotHoldStarted = 0
        abortShotMotion(actor: handler)
        hideShotMeter()
        invalidate()
    }

    /** Calls off a shot that has not left the hand yet (the body lands where it is). */
    func abortShotMotion(actor: Actor) {
        actor.shot = nil
        actor.liftM = 0
        actor.jumpPx = 0
        actor.actionLockUntil = 0
        if pendingShotActor == actor.id { pendingShotActor = nil }
        actor.motion = actor.hasBall ? withBallMotion(actor: actor) : TripleShotPlayerRenderer.Motion.IDLE
    }

    /** Every shot in progress stops (question, restart, turnover): bodies back on the floor, no release. */
    func clearShotMotions() {
        for actor in actors {
            if actor.shot != nil || actor.liftM > 0 {
                actor.shot = nil
                actor.liftM = 0
                actor.jumpPx = 0
                actor.jumpUntil = 0
                actor.actionLockUntil = 0
            }
        }
        pendingShotActor = nil
    }

    func hideShotMeter() {
        listener?.onShotMeter(progress01: 0, perfectStart01: 0, perfectEnd01: 0, visible: false)
        listener?.onShotQuality(percent: 0, visible: false)
    }

    /**
     * Clears stale gesture/shot state at possession boundaries, question transitions and detach.
     * Keeping this centralized prevents an old hold from freezing the next possession.
     * A jump shot already in the air is not undone here: it releases by itself at the landing.
     * (`restoreActorMotion` is no longer read on Android either; the parameter is kept.)
     */
    func resetTouchInteractionState(restoreActorMotion: Bool = true) {
        cancelPendingShotHold()
        cancelPendingJump()

        dragPointerId = -1
        dragDownX = 0
        dragDownY = 0
        lastTouchX = 0
        lastTouchY = 0
        dragMoved = false

        shotPointerId = -1
        shotHoldStarted = 0
        shotHoldActive = false
        hideShotMeter()
    }

    func updateShotMeter() {
        if !shotHoldActive { return }
        guard let handler = actors.first(where: { $0.id == activeHumanActorId }) else { return }
        guard let motion = handler.shot else { return }
        if motion.released { return }
        let heldMs = (gameTime() - motion.startedAt).coerceAtLeast(0)
        let jumping = handler.profile.ratings.jumping
        let meter = ShotRelease.meter01(heldMs: heldMs, jumping: jumping)
        let (bandStart, bandEnd) = ShotRelease.perfectBand01(jumping: jumping, shooting: motion.zoneRating)
        listener?.onShotMeter(progress01: meter, perfectStart01: bandStart, perfectEnd01: bandEnd, visible: true)
        // The guided practice HUD reads this as its release meter.
        listener?.onShotQuality(percent: (meter * 100).toInt(), visible: true)
    }

    /** The finger lifted: the ball leaves the hand at once, with the timing of this moment. */
    func releaseShot() {
        if !shotHoldActive { return }
        shotHoldActive = false
        shotPointerId = -1
        shotHoldStarted = 0
        hideShotMeter()
        guard let handler = actors.first(where: { $0.id == activeHumanActorId }) else { return }
        guard let motion = handler.shot else { return }
        if motion.released || !motion.timed { return }
        // The ball leaves from where the body is at this very moment, not at the last frame.
        placeShooter(actor: handler, m: motion, time: gameTime())
        releaseShotMotion(actor: handler, m: motion)
    }

    // ---- Shot planning in floor metres ----

    /// Kotlin `Pair<Float, Float>` (x, z) in metres.
    func hoopVectorM(actor: Actor) -> (first: Float, second: Float) {
        let hoop = attackingHoop(team: actor.team)
        return (TeamCourtMetres.metresX(sourceDx: hoop.footX - actor.x),
                TeamCourtMetres.metresZ(sourceDy: hoop.footY - actor.y))
    }

    /** Floor distance from the middle of the basket a player attacks, in metres. */
    func metresToHoop(actor: Actor) -> Float {
        let (x, z) = hoopVectorM(actor: actor)
        return khypot(x, z)
    }

    /** The painted 3-point line's distance in this player's direction from the basket, in metres. */
    func threeLineM(actor: Actor) -> Float {
        let hoop = attackingHoop(team: actor.team)
        let lateral = TeamCourtMetres.metresX(sourceDx: actor.x - hoop.footX)
        let towardCourt = TeamCourtMetres.metresZ(sourceDy: actor.y - hoop.footY) * towardCenterSign(hoop: hoop)
        return TeamCourtMetres.threePointLineM(courtId: currentCourtStyleId, lateralM: lateral, towardCourtM: towardCourt)
    }

    func zoneRating(actor: Actor) -> Int {
        let distance = metresToHoop(actor: actor)
        if distance < TeamCourtMetres.INSIDE_RANGE_M { return actor.profile.ratings.inside }
        if !AiShotPolicy.isThree(distanceM: distance, threeLineM: threeLineM(actor: actor)) {
            return actor.profile.ratings.midRange
        }
        return actor.profile.ratings.threePoint
    }

    /** Points lost for every metre a shot is taken further out than just behind the line (heaves). */
    func beyondLinePenalty(actor: Actor) -> Float {
        return (metresToHoop(actor: actor) - threeLineM(actor: actor) - 0.5).coerceAtLeast(0) * 7
    }

    func planShot(actor: Actor, now: Int64, closeFinish: Bool = false) -> TeamShotPlanner.Plan {
        let (toX, toZ) = hoopVectorM(actor: actor)
        // A person lifts the finger from the swipe to tap for the finish: the run still counts for a moment.
        let (vx, vz) = actor.trail.velocity(now: now, staleMs: actor.controlled ? TeamDunkRules.HUMAN_RUN_MEMORY_MS : 520)
        // Dunk or layup is decided by the defenders still between the shooter and the rim (owner, 2026-12-01).
        let rimContest = rimContest01(attacker: actor)
        let dunking = actor.profile.ratings.dunking
        let jumping = actor.profile.ratings.jumping
        let plan = TeamShotPlanner.choose(toHoopXM: toX, toHoopZM: toZ, velXM: vx, velZM: vz, dunking: dunking,
                                          contest01: rimContest, jumping: jumping)
        let distM = khypot(toX, toZ)
        let chosen: TeamShotPlanner.Plan
        if (closeFinish && !plan.autoRelease) ||
            (!plan.autoRelease && TeamDunkRules.standingDunk(
                distanceM: distM, ability: TeamDunkRules.ability(dunking: dunking, jumping: jumping),
                rimContest01: rimContest)) {
            chosen = TeamShotPlanner.closeFinish(toHoopXM: toX, toHoopZM: toZ, dunking: dunking, contest01: rimContest,
                                                 jumping: jumping)
        } else {
            chosen = plan
        }
        // A take-off too far from the rim, or a jump too short for the height, finishes with one hand near the basket
        // instead of a dunk (game/DunkReach with the real height and jump, game/PlayerBody).
        let result: TeamShotPlanner.Plan
        if chosen.finish != TeamShotPlanner.Finish.DUNK {
            result = chosen
        } else {
            let takeOffM: Float = distM - chosen.steps.toFloat() * chosen.stepLengthM
            let heightM = actor.profile.ratings.heightM
            let can = DunkReach.canDunk(takeOffM: takeOffM, heightM: heightM, jumping: jumping)
            ALog.i("TRIPLE_DUNK", "reach actor=\(actor.id) takeOffM=\(fmt2(value: takeOffM)) heightM=\(fmt2(value: heightM)) " +
                "jumping=\(jumping) top=\(fmt2(value: PlayerBody.rimReachM(heightM: heightM, jumping: jumping))) can=\(can)")
            result = can ? chosen : TeamShotPlanner.closeFinish(toHoopXM: toX, toHoopZM: toZ, dunking: 0, contest01: rimContest,
                                                                jumping: 0)
        }
        if distM <= TeamShotPlanner.DUNK_RANGE_M {
            let speed = khypot(vx, vz)
            let cos: Float = speed > 0.01 && distM > 0.01 ? (vx * toX + vz * toZ) / (speed * distM) : 0
            ALog.i(
                "TRIPLE_DUNK",
                "plan actor=\(actor.id) team=\(actor.team.name) human=\(actor.controlled) distM=\(fmt2(value: distM)) " +
                    "speed=\(fmt2(value: speed)) cos=\(fmt2(value: cos)) rimContest=\(fmt2(value: rimContest)) " +
                    "ability=\(fmt2(value: TeamDunkRules.ability(dunking: dunking, jumping: jumping))) " +
                    "finish=\(result.finish.name)"
            )
        }
        return result
    }

    /** How much the defenders still between this player and the rim bother a dunk (0 = free). */
    func rimContest01(attacker: Actor) -> Float {
        let toRim = metresToHoop(actor: attacker)
        let hoop = attackingHoop(team: attacker.team)
        // Kotlin `maxOfOrNull { .. } ?: 0f` (Math.max fold).
        let defenders = actors.filter { $0.team != attacker.team }
        if defenders.isEmpty { return 0 }
        return defenders.kMaxOf { (d: Actor) -> Float in
            let defenderToRim = TeamCourtMetres.distance(sourceDx: hoop.footX - d.x, sourceDy: hoop.footY - d.y)
            return TeamDunkRules.rimContest01(gapM: floorDistance(a: attacker, b: d), defenderToRimM: defenderToRim,
                                              attackerToRimM: toRim, defense: d.profile.ratings.defense)
        }
    }

    /**
     * Owner (2026-12-01): a free computer player very close to the rim and running to it goes up for a dunk at once
     * (also a cutter who has just caught the ball).
     */
    func aiWantsDunk(handler: Actor, now: Int64) -> Bool {
        let distM = metresToHoop(actor: handler)
        if distM > TeamDunkRules.VERY_CLOSE_M { return false }
        let (vx, vz) = handler.trail.velocity(now: now, staleMs: TeamDunkRules.HUMAN_RUN_MEMORY_MS)
        let (hx, hz) = hoopVectorM(actor: handler)
        let speed = khypot(vx, vz)
        let cos: Float = speed > 0.01 && distM > 0.01 ? (vx * hx + vz * hz) / (speed * distM) : 0
        let rim = rimContest01(attacker: handler)
        let ability = TeamDunkRules.ability(dunking: handler.profile.ratings.dunking,
                                            jumping: handler.profile.ratings.jumping)
        let go = TeamDunkRules.goesUpForDunk(distanceM: distM, towardCos: cos, speedMps: speed, ability: ability,
                                             rimContest01: rim)
        ALog.i(
            "TRIPLE_DUNK",
            "ai check actor=\(handler.id) team=\(handler.team.name) distM=\(fmt2(value: distM)) speed=\(fmt2(value: speed)) " +
                "cos=\(fmt2(value: cos)) rimContest=\(fmt2(value: rim)) ability=\(fmt2(value: ability)) go=\(go)"
        )
        return go
    }

    /**
     * The FREE make chance of a computer finish at the rim (the old numbers with nobody near); startAiShot takes the
     * contest off with the shared rule RimFinishRules, like for the person's finishes.
     */
    func aiRimFinishPercent(handler: Actor) -> Int {
        let ratings = handler.profile.ratings
        var insideSum: Float = ratings.inside.toFloat() * 0.38
        insideSum = insideSum + ratings.dunking.toFloat() * 0.18
        insideSum = insideSum + ratings.jumping.toFloat() * 0.12
        insideSum = insideSum + ratings.strength.toFloat() * 0.12
        insideSum = insideSum + ratings.sizeRating.toFloat() * 0.08
        insideSum = insideSum + ratings.offense.toFloat() * 0.12
        let insidePower: Float = insideSum / 100
        let finishRaw: Float = 63 + insidePower * 29 + 9
        return finishRaw.toInt().coerceIn(48, 96)
    }

    /**
     * The strongest contest of a finish at the rim by the finisher's opponents (RimFinishRules, one rule for both
     * teams), scaled by how hard that defence plays (DefenseTuning.Team.shotContestPenaltyScale: the chosen level
     * against the person, TeamDefenseLevels for the person's computer teammates).
     */
    func rimFinishContest01(finisher: Actor) -> Float {
        let hoop = attackingHoop(team: finisher.team)
        let finisherToRim = metresToHoop(actor: finisher)
        // Kotlin `maxOfOrNull { .. } ?: 0f` (Math.max fold).
        let defenders = actors.filter { $0.team != finisher.team }
        var raw: Float = 0
        if !defenders.isEmpty {
            raw = defenders.kMaxOf { (d: Actor) -> Float in
                let defenderToRim = TeamCourtMetres.distance(sourceDx: hoop.footX - d.x, sourceDy: hoop.footY - d.y)
                return RimFinishRules.defenderContest01(
                    gapM: floorDistance(a: finisher, b: d), defenderToRimM: defenderToRim, finisherToRimM: finisherToRim,
                    blocking: d.profile.ratings.blocking, defenderHeightM: d.profile.ratings.heightM,
                    defenderJumping: d.profile.ratings.jumping, finisherHeightM: finisher.profile.ratings.heightM,
                    finisherJumping: finisher.profile.ratings.jumping)
            }
        }
        return (raw * defenseAgainst(attacker: finisher).shotContestPenaltyScale).coerceIn(0, 1)
    }

    func contestedRimPercent(finisher: Actor, freePercent: Float) -> Float {
        let finishing = RimFinishRules.finishing01(inside: finisher.profile.ratings.inside,
                                                   dunking: finisher.profile.ratings.dunking)
        return RimFinishRules.contestedPercent(freePercent: freePercent, contest01: rimFinishContest01(finisher: finisher),
                                               finishing01: finishing)
    }

    /**
     * Base make chance of the controlled player's shot from where the ball leaves the hand: the zone rating,
     * the contest (an easier computer defense takes fewer points off), the quiz boost and the kind of finish.
     * The release timing then multiplies it (ShotRelease). There is no "hold longer for a better shot" any more.
     */
    func humanBasePercent(actor: Actor, finish: TeamShotPlanner.Finish) -> Float {
        let contestScale: Float = finish == TeamShotPlanner.Finish.FADEAWAY ? 0.6 : 1
        let contest = contest01(shooter: actor) * contestScale
        let penalty = contest * 38 * defenseAgainst(attacker: actor).shotContestPenaltyScale
        let boost = actor.boost01 * 8
        // Finishes at the rim: the free chance, then the shared contest rule (RimFinishRules), like the computer.
        if finish == TeamShotPlanner.Finish.DUNK {
            var free: Float = 72 + actor.profile.ratings.dunking.toFloat() * 0.25
            free = free + boost
            return contestedRimPercent(finisher: actor, freePercent: free).coerceIn(8, 95)
        }
        if finish == TeamShotPlanner.Finish.LAYUP {
            // `25f + zone * 0.67f + boost - beyondLinePenalty(actor) + 6f`, left to right.
            var free: Float = 25 + zoneRating(actor: actor).toFloat() * 0.67
            free = free + boost
            free = free - beyondLinePenalty(actor: actor)
            free = free + 6
            return contestedRimPercent(finisher: actor, freePercent: free).coerceIn(8, 95)
        }
        // `25f + zone * 0.67f - penalty + boost - beyondLinePenalty(actor)`, left to right.
        var base: Float = 25 + zoneRating(actor: actor).toFloat() * 0.67
        base = base - penalty
        base = base + boost
        base = base - beyondLinePenalty(actor: actor)
        let finishBonus: Float
        switch finish {
        case .LAYUP: finishBonus = 6
        case .FADEAWAY: finishBonus = -6
        case .DRIFT: finishBonus = -4
        default: finishBonus = 0
        }
        base += finishBonus
        return base.coerceIn(8, 95)
    }

    /**
     * A dunk's contact: the feet's source point at the top ([contactX], [contactY]), how high the feet rise ([lift]),
     * where the ball in the hand is relative to the feet ([handOffX], [handOffZ], metres) and how high the ball's centre
     * is above the rim at the top ([apexAboveRimM]; less than DunkPath.HAND_ABOVE_RIM_M when the jump is capped).
     * Kotlin `private data class DunkContact`; its `val (contactX, contactY, lift) = contact` reads the first three.
     */
    struct DunkContact: Hashable {
        var contactX: Float
        var contactY: Float
        var lift: Float
        var handOffX: Float
        var handOffZ: Float
        var apexAboveRimM: Float
    }

    /**
     * Where a dunker's feet must be, and how high they must rise, so the ball in the hand is over the rim at the top
     * of the jump (game/DunkPath: the whole ball above the rim, owner 2026-12-02). Measured on the real dunk frame and
     * hand socket of this character.
     */
    func dunkContact(actor: Actor) -> DunkContact {
        let hoop = attackingHoop(team: actor.team)
        let savedMotion = actor.motion
        let savedLift = actor.liftM
        let savedJump = actor.jumpPx
        actor.motion = TripleShotPlayerRenderer.Motion.DUNK
        actor.liftM = 0
        actor.jumpPx = 0
        let world = worldActor(actor: actor)
        let socket = gpuWorld.actorSocket(actor: world, inFront: actor.facing != TripleShotPlayerRenderer.Facing.BACK)
        actor.motion = savedMotion
        actor.liftM = savedLift
        actor.jumpPx = savedJump
        let rim = TripleShotWorldCoordinates.team(sourceX: hoop.footX, sourceY: hoop.footY)
        let rawLift: Float = TripleShotWorldCoordinates.RIM_HEIGHT + Self.DUNK_HAND_ABOVE_RIM_M - (socket.y - world.position.y)
        let lift = rawLift.coerceIn(Self.DUNK_MIN_LIFT_M, Self.DUNK_MAX_LIFT_M)
        // The ball over the front half of the ring on the side the dunker comes from, the body in front of the ring
        // (game/DunkPath.feetAtContact). Coming from far to the side still counts as coming from the court side.
        let sign = towardCenterSign(hoop: hoop)
        let awayX: Float = world.position.x - rim.x
        let awayZ: Float = ((world.position.z - rim.z) * sign).coerceAtLeast(abs(awayX) * 0.6).coerceAtLeast(0.05)
        let awayLen = khypot(awayX, awayZ)
        let handOffX: Float = socket.x - world.position.x
        let handOffZ: Float = socket.z - world.position.z
        let (floorX, floorZ) = DunkPath.feetAtContact(handOffX: handOffX, handOffZ: handOffZ, rimX: rim.x, rimZ: rim.z,
                                                      dirX: awayX / awayLen, dirZ: awayZ / awayLen * sign)
        let feetX: Float = (834 + TeamCourtMetres.sourceX(metresDx: floorX)).coerceIn(playableMinX(), playableMaxX())
        let feetY: Float = (531 + TeamCourtMetres.sourceY(metresDz: floorZ)).coerceIn(Self.SOURCE_PLAY_MIN_Y,
                                                                                       Self.SOURCE_PLAY_MAX_Y)
        // `socket.y - world.position.y + lift - RIM_HEIGHT`, left to right.
        var apexAboveRim: Float = socket.y - world.position.y
        apexAboveRim = apexAboveRim + lift
        apexAboveRim = apexAboveRim - TripleShotWorldCoordinates.RIM_HEIGHT
        return DunkContact(contactX: feetX, contactY: feetY, lift: lift, handOffX: handOffX, handOffZ: handOffZ,
                           apexAboveRimM: apexAboveRim)
    }

    /**
     * How a dunker taking off at ([takeOffX], [takeOffY]) reaches [contact] on the way up so the ball rises in front of
     * the rim and is over the rim's height before it is over the ring (game/DunkPath).
     */
    func dunkGlide(actor: Actor, takeOffX: Float, takeOffY: Float, contact: DunkContact) -> DunkPath.Glide {
        let rim = TripleShotWorldCoordinates.team(sourceX: attackingHoop(team: actor.team).footX,
                                                  sourceY: attackingHoop(team: actor.team).footY)
        let takeOff = TripleShotWorldCoordinates.team(sourceX: takeOffX, sourceY: takeOffY)
        let top = TripleShotWorldCoordinates.team(sourceX: contact.contactX, sourceY: contact.contactY)
        return DunkPath.plan(handX: takeOff.x + contact.handOffX, handZ: takeOff.z + contact.handOffZ,
                             contactX: top.x + contact.handOffX, contactZ: top.z + contact.handOffZ,
                             rimX: rim.x, rimZ: rim.z, liftM: contact.lift, apexAboveRimM: contact.apexAboveRimM)
    }

    /**
     * A take-off so close to the rim that the ball would already be over the ring moves out by a gather step
     * (game/DunkPath.takeOffShift). Returns the take-off's source point.
     */
    func dunkTakeOffClearOfRing(actor: Actor, takeOffX: Float, takeOffY: Float, contact: DunkContact) -> APointF {
        let rim = TripleShotWorldCoordinates.team(sourceX: attackingHoop(team: actor.team).footX,
                                                  sourceY: attackingHoop(team: actor.team).footY)
        let takeOff = TripleShotWorldCoordinates.team(sourceX: takeOffX, sourceY: takeOffY)
        let top = TripleShotWorldCoordinates.team(sourceX: contact.contactX, sourceY: contact.contactY)
        let (dx, dz) = DunkPath.takeOffShift(handX: takeOff.x + contact.handOffX, handZ: takeOff.z + contact.handOffZ,
                                             contactX: top.x + contact.handOffX, contactZ: top.z + contact.handOffZ,
                                             rimX: rim.x, rimZ: rim.z)
        return APointF(
            (takeOffX + TeamCourtMetres.sourceX(metresDx: dx)).coerceIn(playableMinX(), playableMaxX()),
            (takeOffY + TeamCourtMetres.sourceY(metresDz: dz)).coerceIn(Self.SOURCE_PLAY_MIN_Y, Self.SOURCE_PLAY_MAX_Y))
    }

    /** Turns the drawn body to [Actor.facing] at once (shots are committed actions), so hand sockets are right. */
    func faceNow(actor: Actor, now: Int64, aimAtBasket: Bool = false) {
        actor.visual.update(now: now, nextX: actor.x, nextY: actor.y, wantedFacing: actor.facing.ordinal,
                            sideFacing: TripleShotPlayerRenderer.Facing.SIDE.ordinal, wantedMirror: actor.mirror,
                            committedAction: true, aimAngleDeg: aimAtBasket ? shotAimDeg(actor: actor) : Float.nan,
                            diagonals: BasketballDiagonalArt.hasDiagonals(characterId: actor.characterId))
    }

    /**
     * The real direction to the basket a shooter faces (game/SpriteFacing angles), for the nearest of the eight views
     * (owner 2026-12-03); NaN right under the basket, where the four-view choice stays.
     */
    func aimTowardDeg(actor: Actor, targetX: Float, targetY: Float) -> Float {
        let (right, toward) = cameraDeltaM(dxM: TeamCourtMetres.metresX(sourceDx: targetX - actor.x),
                                           dzM: TeamCourtMetres.metresZ(sourceDy: targetY - actor.y))
        if khypot(right, toward) < 0.3 { return Float.nan }
        return SpriteFacing.angleDeg(right: right, toward: toward)
    }

    func shotAimDeg(actor: Actor) -> Float {
        let (toX, toZ) = hoopVectorM(actor: actor)
        let (right, toward) = cameraDeltaM(dxM: toX, dzM: toZ)
        if khypot(right, toward) < Self.SHOT_FACING_MIN_M { return Float.nan }
        return SpriteFacing.angleDeg(right: right, toward: toward)
    }

    func chooseDunkFrame(actor: Actor) -> Int {
        guard let dunks = TripleShotCharacterVisualCatalog.find(characterId: actor.characterId)?.dunks else { return -1 }
        if dunks.isEmpty { return -1 }
        // The dunk picture faces the way the dunker was just turned (shotFacing: the basket at its real angle).
        let facing = actor.facing
        let matching = dunks.enumerated().filter { $0.element.facing == facing }.map { $0.offset }
        let pool = matching.isEmpty ? Array(dunks.indices) : matching
        return pool[random.nextInt(pool.count)]
    }

    /**
     * Starts a whole shot: layup/dunk steps or a jump shot's gather, the jump and its drift. [aiPercent] is the
     * computer's make chance (it releases at the top by itself); null means the controlled player shoots.
     * (Kotlin also reads `attackingHoop(actor.team)` into an unused `hoop` here; it has no side effect.)
     */
    func startShot(actor: Actor, plan: TeamShotPlanner.Plan, aiPercent: Int?) -> Bool {
        if !actor.hasBall || pendingShotActor != nil || ballInFlight || looseBall || actor.shot != nil { return false }
        let now = gameTime()
        let jumping = actor.profile.ratings.jumping
        pendingShotActor = actor.id
        actor.travelScale = 0
        actor.vx = 0
        actor.vy = 0
        actor.facing = shotFacing(actor: actor)
        faceNow(actor: actor, now: now, aimAtBasket: true)
        actor.screenTargetId = nil
        // The way he faces the basket as the shot begins is kept through the shot and its follow-through: a layup or
        // a dunk that ends under or past the rim must not turn him round (review 7.5).
        shotStartFacing[actor.id] = (first: actor.facing, second: shotAimDeg(actor: actor))
        // Evidence for the follow-through (review 7.5): every view he shows from the shot until after the hold.
        facingLogUntil[actor.id] = Int64.max
        followThroughLoggedView.removeValue(forKey: actor.id)

        let (toX, toZ) = hoopVectorM(actor: actor)
        let distance = khypot(toX, toZ).coerceAtLeast(0.01)
        let ux = toX / distance
        let uz = toZ / distance
        var takeOffX = actor.x
        var takeOffY = actor.y
        var landX: Float
        var landY: Float
        var airMs = ShotRelease.airMs(jumping: jumping)
        var gatherMs = ShotRelease.GATHER_MS
        var approachMs: Int64 = 0
        var glidePlan: DunkPath.Glide? = nil
        switch plan.finish {
        case .LAYUP:
            let approach = plan.steps.toFloat() * plan.stepLengthM
            takeOffX = actor.x + TeamCourtMetres.sourceX(metresDx: ux * approach)
            takeOffY = actor.y + TeamCourtMetres.sourceY(metresDz: uz * approach)
            approachMs = plan.steps.toLong() * TeamShotPlanner.STEP_MS
            gatherMs = 0
            // At the top of the jump the ball leaves about LAYUP_RELEASE_FROM_RIM_M from the rim; the
            // drift is even over the whole jump, so the landing is twice as far on (never under the rim).
            let toApex = (distance - approach - TeamShotPlanner.LAYUP_RELEASE_FROM_RIM_M)
                .coerceIn(0, TeamShotPlanner.LAYUP_GLIDE_M)
            let glide = (toApex * 2).coerceAtMost((distance - approach - 0.35).coerceAtLeast(0))
            landX = takeOffX + TeamCourtMetres.sourceX(metresDx: ux * glide)
            landY = takeOffY + TeamCourtMetres.sourceY(metresDz: uz * glide)
        case .DUNK:
            actor.dunkFrameIndex = chooseDunkFrame(actor: actor)
            let contact = dunkContact(actor: actor)
            let contactX = contact.contactX
            let contactY = contact.contactY
            let lift = contact.lift
            let cdx = TeamCourtMetres.metresX(sourceDx: contactX - actor.x)
            let cdz = TeamCourtMetres.metresZ(sourceDy: contactY - actor.y)
            let toContact = khypot(cdx, cdz).coerceAtLeast(0.01)
            let approach = (plan.steps.toFloat() * plan.stepLengthM).coerceAtMost((toContact - 0.6).coerceAtLeast(0))
            takeOffX = actor.x + TeamCourtMetres.sourceX(metresDx: cdx / toContact * approach)
            takeOffY = actor.y + TeamCourtMetres.sourceY(metresDz: cdz / toContact * approach)
            approachMs = plan.steps.toLong() * TeamShotPlanner.STEP_MS
            // Too close to go up in front of the rim: a gather step out first (game/DunkPath).
            let clear = dunkTakeOffClearOfRing(actor: actor, takeOffX: takeOffX, takeOffY: takeOffY, contact: contact)
            if clear.x != takeOffX || clear.y != takeOffY {
                takeOffX = clear.x
                takeOffY = clear.y
                approachMs = max(approachMs, TeamShotPlanner.STEP_MS)
            }
            gatherMs = 0
            airMs = TeamShotPlanner.airMsForHeight(heightM: lift)
            landX = contactX
            landY = contactY
            glidePlan = dunkGlide(actor: actor, takeOffX: takeOffX, takeOffY: takeOffY, contact: contact)
        default:
            landX = actor.x + TeamCourtMetres.sourceX(metresDx: plan.driftXM)
            landY = actor.y + TeamCourtMetres.sourceY(metresDz: plan.driftZM)
        }
        landX = landX.coerceIn(playableMinX(), playableMaxX())
        landY = landY.coerceIn(Self.SOURCE_PLAY_MIN_Y, Self.SOURCE_PLAY_MAX_Y)
        takeOffX = takeOffX.coerceIn(playableMinX(), playableMaxX())
        takeOffY = takeOffY.coerceIn(Self.SOURCE_PLAY_MIN_Y, Self.SOURCE_PLAY_MAX_Y)

        let motion = ShotMotion(
            plan: plan,
            startedAt: now,
            startX: actor.x,
            startY: actor.y,
            takeOffX: takeOffX,
            takeOffY: takeOffY,
            landX: landX,
            landY: landY,
            approachMs: approachMs,
            gatherMs: gatherMs,
            airMs: airMs,
            timed: aiPercent == nil && !plan.autoRelease,
            basePercent: aiPercent?.toFloat() ?? -1,
            zoneRating: zoneRating(actor: actor)
        )
        motion.dunkGlide = glidePlan
        actor.shot = motion
        actor.actionLockUntil = motion.landAt + 120
        actor.motion = TripleShotPlayerRenderer.Motion.SHOT_LOW
        ALog.i(
            "TRIPLE_SHOT",
            "start actor=\(actor.id) team=\(actor.team.name) finish=\(plan.finish.name) distM=\(fmt2(value: distance)) " +
                "lineM=\(fmt2(value: threeLineM(actor: actor))) steps=\(plan.steps) " +
                "drift=\(fmt2(value: khypot(plan.driftXM, plan.driftZM))) airMs=\(airMs) ai=\(aiPercent != nil)"
        )
        if plan.finish == TeamShotPlanner.Finish.DUNK || plan.finish == TeamShotPlanner.Finish.LAYUP {
            listener?.onStatus(
                message: context.getString(
                    plan.finish == TeamShotPlanner.Finish.DUNK ? R.string.minik_swish_finish_dunk
                        : R.string.minik_swish_finish_layup
                ),
                team: actor.team
            )
        }
        updateShotMotion(actor: actor, now: now)
        return true
    }

    /** Moves, lifts and poses one shooter along the planned shot, and releases the ball at the right moment. */
    func updateShotMotion(actor: Actor, now: Int64) {
        guard let m = actor.shot else { return }
        maybeAiJumpShotBlocker(shooter: actor, m: m, now: now)
        // An alley-oop catcher slams at the top once the lob is in the hands; the person throws it by tapping.
        let autoRelease = !m.alleyOop || (m.caught && !actor.controlled)
        if !m.released && autoRelease {
            // Layups, dunks and the computer release at the top; a held jump shot goes at the landing.
            let dueAt = m.timed ? m.landAt : m.apexAt
            if now >= dueAt {
                // Release at its own moment even when this frame came late (a slow frame must not turn a
                // release at the top of the jump into one from the floor).
                placeShooter(actor: actor, m: m, time: dueAt)
                releaseShotMotion(actor: actor, m: m)
            }
        }
        placeShooter(actor: actor, m: m, time: now)

        if now >= m.landAt {
            jumpShotBlockers.removeValue(forKey: ObjectIdentifier(m))
            actor.shot = nil
            actor.liftM = 0
            actor.jumpPx = 0
            actor.lastMeaningfulMovementAt = now
            if actor.motion == TripleShotPlayerRenderer.Motion.RELEASE ||
                actor.motion == TripleShotPlayerRenderer.Motion.DUNK ||
                actor.motion == TripleShotPlayerRenderer.Motion.SHOT_SET ||
                actor.motion == TripleShotPlayerRenderer.Motion.SHOT_MID ||
                actor.motion == TripleShotPlayerRenderer.Motion.SHOT_LOW ||
                (m.alleyOop && actor.motion == TripleShotPlayerRenderer.Motion.REBOUND) {
                actor.motion = actor.hasBall ? withBallMotion(actor: actor)
                    : TripleShotPlayerRenderer.Motion.IDLE
            }
            if pendingShotActor == actor.id { pendingShotActor = nil }
            if actor.controlled && shotHoldActive {
                shotHoldActive = false
                shotPointerId = -1
                hideShotMeter()
            }
            // The follow-through: he stays facing the basket he shot at for a moment before he turns and runs
            // (game/ShotFollowThrough, review 7.5), the person's player too.
            let holdUntil = ShotFollowThrough.holdUntil(landAt: m.landAt)
            followThroughUntil[actor.id] = holdUntil
            facingLogUntil[actor.id] = holdUntil + 900
            actor.actionLockUntil = max(actor.actionLockUntil, holdUntil)
            actor.vx = 0
            actor.vy = 0
            ALog.i("TRIPLE_FACING", "land actor=\(actor.id) who=\(actor.characterId) team=\(actor.team.name) " +
                "finish=\(m.plan.finish.name) view=\(actor.visual.view8.name) holdMs=\(holdUntil - now)")
        }
    }

    /** Until when each shooter keeps facing the basket he shot at after landing (game/ShotFollowThrough). */
    var followThroughUntil: [String: Int64] = [:]

    /** Each shooter's facing and aim (SpriteFacing degrees, NaN = none) toward the basket when his last shot began. */
    var shotStartFacing: [String: (first: TripleShotPlayerRenderer.Facing, second: Float)] = [:]

    func followingThrough(actor: Actor, now: Int64) -> Bool {
        return ShotFollowThrough.keepsFacingBasket(now: now, holdUntil: followThroughUntil[actor.id] ?? 0, hasBall: actor.hasBall)
    }

    /** Floor position, height and pose of a shooter at [time] of its shot. */
    func placeShooter(actor: Actor, m: ShotMotion, time: Int64) {
        let dunk = m.plan.finish == TeamShotPlanner.Finish.DUNK
        // Steps (or the alley-oop run), the gather, then an even glide through the air.
        // A dunk glides to the rim on the way up and comes straight down.
        if time < m.startedAt + m.approachMs {
            let p = ((time - m.startedAt).toFloat() / m.approachMs.coerceAtLeast(1).toFloat()).coerceIn(0, 1)
            actor.x = m.startX + (m.takeOffX - m.startX) * p
            actor.y = m.startY + (m.takeOffY - m.startY) * p
        } else if time < m.jumpAt {
            actor.x = m.takeOffX
            actor.y = m.takeOffY
        } else {
            let q = ((time - m.jumpAt).toFloat() / m.airMs.coerceAtLeast(1).toFloat()).coerceIn(0, 1)
            // A dunk rises in front of the rim, reaches over it at the top and comes straight down (game/DunkPath).
            // Kotlin `if (dunk) m.dunkGlide?.let { DunkPath.glide01(q * 2f, it) } ?: (q * 2f).coerceAtMost(1f) else q`.
            let glide: Float
            if dunk {
                if let dunkGlide = m.dunkGlide {
                    glide = DunkPath.glide01(rise01: q * 2, glide: dunkGlide)
                } else {
                    glide = (q * 2).coerceAtMost(1)
                }
            } else {
                glide = q
            }
            actor.x = m.takeOffX + (m.landX - m.takeOffX) * glide
            actor.y = m.takeOffY + (m.landY - m.takeOffY) * glide
        }
        clampActorToPlayableArea(actor: actor)
        actor.liftM = TeamShotPlanner.jumpHeightM(elapsedMs: time - m.jumpAt, airMs: m.airMs)
        actor.jumpPx = dp(v: actor.liftM / Self.WORLD_METRES_PER_DP)
        actor.vx = 0
        actor.vy = 0

        // Pose: no layup/fadeaway sprites exist, so steps and flight use the shot set and release frames.
        if !m.released || dunk {
            if dunk && time >= m.jumpAt {
                // Alley-oop: hands up in the air until the lob is caught, then the slam.
                actor.motion = m.alleyOop && !m.caught ? TripleShotPlayerRenderer.Motion.REBOUND
                    : TripleShotPlayerRenderer.Motion.DUNK
            } else if m.alleyOop && time < m.jumpAt {
                actor.motion = TripleShotPlayerRenderer.Motion.WALK
            } else if m.approachMs > 0 && time < m.startedAt + m.approachMs {
                actor.motion = time - m.startedAt < TeamShotPlanner.STEP_MS ? TripleShotPlayerRenderer.Motion.SHOT_LOW
                    : TripleShotPlayerRenderer.Motion.SHOT_MID
            } else if time < m.jumpAt {
                actor.motion = TripleShotPlayerRenderer.Motion.SHOT_LOW
            } else if time < m.jumpAt + m.airMs / 4 {
                actor.motion = TripleShotPlayerRenderer.Motion.SHOT_MID
            } else {
                actor.motion = TripleShotPlayerRenderer.Motion.SHOT_SET
            }
        }
    }

    /**
     * Jump shots a computer defender went up to block (lead, 2026-12-03): the shot to his id, "" = nobody went up.
     * Kotlin `java.util.IdentityHashMap<ShotMotion, String>`: keyed by the shot's identity; the entry keeps the shot
     * alive like the Kotlin map's key reference, so an identity is never reused while it is listed.
     */
    var jumpShotBlockers: [ObjectIdentifier: (shot: ShotMotion, id: String)] = [:]

    func isJumpShot(m: ShotMotion) -> Bool {
        return !m.alleyOop && m.plan.finish != TeamShotPlanner.Finish.LAYUP && m.plan.finish != TeamShotPlanner.Finish.DUNK
    }

    /** How well [defender]'s highest hand gets up to [shooter]'s release (BlockRules); a fadeaway or drift takes it away. */
    func jumpShotReach01(shooter: Actor, defender: Actor, finish: TeamShotPlanner.Finish) -> Float {
        let reach = BlockRules.reach01(shooterHeightM: shooter.profile.ratings.heightM,
                                       shooterJumping: shooter.profile.ratings.jumping,
                                       defenderHeightM: defender.profile.ratings.heightM,
                                       defenderJumping: defender.profile.ratings.jumping)
        let scale: Float
        switch finish {
        case .FADEAWAY: scale = BlockRules.FADEAWAY_REACH_SCALE
        case .DRIFT: scale = BlockRules.DRIFT_REACH_SCALE
        default: scale = 1
        }
        return reach * scale
    }

    /**
     * When a jump shooter leaves the floor, the computer defender best placed to block (close, in front, eager to
     * block, at his level) may go up with him (BlockRules.goesUpChance). The person blocks with a tap instead.
     */
    func maybeAiJumpShotBlocker(shooter: Actor, m: ShotMotion, now: Int64) {
        if now < m.jumpAt || m.released || !isJumpShot(m: m) || jumpShotBlockers[ObjectIdentifier(m)] != nil { return }
        let (hx, hz) = hoopVectorM(actor: shooter)
        let toHoop = khypot(hx, hz).coerceAtLeast(0.01)
        var best: Actor? = nil
        var bestUp: Float = 0
        for d in actors {
            if d.team == shooter.team || d.controlled || d.shot != nil || d.jumpUntil > now { continue }
            let gap = floorDistance(a: shooter, b: d)
            let forward: Float = (TeamCourtMetres.metresX(sourceDx: d.x - shooter.x) * hx +
                TeamCourtMetres.metresZ(sourceDy: d.y - shooter.y) * hz) / toHoop
            let up = BlockRules.goesUpChance(blockAggression: d.profile.tendencies.blockAggression,
                                             closeness01: BlockRules.closeness01(gapM: gap),
                                             position01: BlockRules.position01(forwardM: forward, gapM: gap),
                                             levelScale: defenseFor(defender: d).shotContestPenaltyScale)
            if up > bestUp { best = d; bestUp = up }
        }
        let blocker = best
        let goes = blocker != nil && random.nextFloat() < bestUp
        jumpShotBlockers[ObjectIdentifier(m)] = (shot: m, id: goes && blocker != nil ? blocker!.id : "")
        if goes, let blocker = blocker {
            beginBlockJump(actor: blocker, targetX: shooter.x, targetY: shooter.y)
        }
        ALog.i("TRIPLE_BLOCK", "jumpShot shooter=\(shooter.characterId) finish=\(m.plan.finish.name) " +
            "defender=\(blocker?.characterId ?? "-") gapM=\(blocker.map { fmt2(value: floorDistance(a: shooter, b: $0)) } ?? "-") " +
            "goesUp=\(fmt2(value: bestUp)) up=\(goes)")
    }

    /** At the release: a defender who went up and is still in the air may block it (BlockRules). True = blocked. */
    func aiJumpShotBlocked(shooter: Actor, m: ShotMotion, now: Int64) -> Bool {
        guard let id = jumpShotBlockers.removeValue(forKey: ObjectIdentifier(m))?.id else { return false }
        guard let d = actors.first(where: { $0.id == id }) else { return false }
        if d.jumpUntil <= now || floorDistance(a: shooter, b: d) > BlockRules.CONTEST_NO_GAP_M {
            ALog.i("TRIPLE_BLOCK", "jumpShot release shooter=\(shooter.characterId) defender=\(d.characterId) late=true")
            return false
        }
        let reach = jumpShotReach01(shooter: shooter, defender: d, finish: m.plan.finish)
        let chance = BlockRules.jumpShotBlockChance(reach01: reach, blocking: d.profile.ratings.blocking)
        let blocked = random.nextFloat() < chance
        ALog.i("TRIPLE_BLOCK", "jumpShot release shooter=\(shooter.characterId) defender=\(d.characterId) " +
            "finish=\(m.plan.finish.name) reach=\(fmt2(value: reach)) chance=\(fmt2(value: chance)) blocked=\(blocked)")
        if !blocked { return false }
        if pendingShotActor == shooter.id { pendingShotActor = nil }
        let start = heldBallSourceFor(actor: shooter)
        startLooseBallSource(sourceX: start.x, sourceY: start.y, vxSource: d.x < shooter.x ? 120 : -120, vySource: 130)
        listener?.onStatus(message: context.getString(
            d.team == Team.HUMAN ? R.string.minik_swish_team_block_success : R.string.minik_swish_team_opponent_block
        ), team: d.team)
        return true
    }

    /** The ball leaves the hand now (timed by the finger, at the top, or at the landing if still held). */
    func releaseShotMotion(actor: Actor, m: ShotMotion) {
        m.released = true
        if pendingShotActor == actor.id { pendingShotActor = nil }
        if !actor.hasBall || possession != actor.team {
            // The ball was taken away mid-shot (block, steal, dead ball): the body just lands.
            return
        }
        // A computer defender who went up with the shooter may block the jump shot right at the release.
        if aiJumpShotBlocked(shooter: actor, m: m, now: gameTime()) { return }
        let finish = m.plan.finish
        let now = gameTime()
        var timing: ShotRelease.Timing? = nil
        let percent: Int
        if m.finishPercent >= 0 {
            percent = m.finishPercent
        } else if m.basePercent >= 0 {
            percent = m.basePercent.toInt().coerceIn(5, 95)
        } else {
            let base = humanBasePercent(actor: actor, finish: finish)
            if m.timed {
                let judgement = ShotRelease.judge(heldMs: now - m.startedAt, jumping: actor.profile.ratings.jumping,
                                                  shooting: m.zoneRating)
                timing = judgement.timing
                percent = ShotRelease.chance(basePercent: base, judgement: judgement)
            } else {
                percent = base.toInt().coerceIn(5, 95)
            }
        }
        if actor.controlled && m.basePercent < 0 {
            listener?.onShotReleased(percent: percent, timing: timing, finish: finish)
        }
        let timingText = timing.map { "\($0)" } ?? "null"
        ALog.i(
            "TRIPLE_SHOT",
            "release actor=\(actor.id) finish=\(finish.name) heldMs=\(now - m.startedAt) timing=\(timingText) " +
                "percent=\(percent) distM=\(fmt2(value: metresToHoop(actor: actor))) " +
                "lineM=\(fmt2(value: threeLineM(actor: actor))) liftM=\(fmt2(value: actor.liftM))"
        )
        releaseCommittedShot(
            actor: actor,
            chance: percent,
            finishMotion: finish == TeamShotPlanner.Finish.DUNK ? TripleShotPlayerRenderer.Motion.DUNK : nil
        )
    }

    /** Advances every shooter in the air. Runs before the rest of the frame so the ball leaves on time. */
    func updateShotMotions(now: Int64) {
        for actor in actors {
            if actor.shot != nil { updateShotMotion(actor: actor, now: now) }
        }
    }

    func releaseCommittedShot(actor: Actor, chance: Int, finishMotion: TripleShotPlayerRenderer.Motion?) {
        let humanRelease = actor.controlled && practiceAction != nil
        if humanRelease && chance >= 65 { practiceEvent(skill: BasketballSkill.RELEASE) }
        let finish = actor.shot?.plan.finish
            ?? (finishMotion == TripleShotPlayerRenderer.Motion.DUNK ? TeamShotPlanner.Finish.DUNK
                : TeamShotPlanner.Finish.JUMP_SHOT)
        let isDunk = finish == TeamShotPlanner.Finish.DUNK
        let made = random.nextInt(100) < chance
        let targetHoop = attackingHoop(team: actor.team)
        let shotMeters = metresToHoop(actor: actor)
        // 3 points exactly beyond the painted line, measured on the floor in metres.
        let isThree = !isDunk && AiShotPolicy.isThree(distanceM: shotMeters, threeLineM: threeLineM(actor: actor))
        let points = isThree ? 3 : 2
        ALog.i(
            "TRIPLE_PLAY",
            "teamShot actor=\(actor.id) team=\(actor.team.name) finish=\(finish.name) chance=\(chance) made=\(made) " +
                "distM=\(fmt2(value: shotMeters)) lineM=\(fmt2(value: threeLineM(actor: actor))) points=\(points)"
        )
        let startSource = heldBallSourceFor(actor: actor)
        let startWorld = gpuWorld.actorSocket(actor: worldActor(actor: actor),
                                              inFront: actor.facing != TripleShotPlayerRenderer.Facing.BACK)
        actor.hasBall = false
        actor.travelScale = 0
        actor.actionLockUntil = max(actor.actionLockUntil, gameTime() + 300)
        actor.motion = isDunk ? TripleShotPlayerRenderer.Motion.DUNK : TripleShotPlayerRenderer.Motion.RELEASE
        // A new shot: the players who will not go for the rebound choose their waiting spots afresh (ReboundJumpRules).
        reboundWaitSpots.removeAll()
        possession = actor.team
        ballVisible = true
        ballInFlight = true
        ballFlightKind = BallFlightKind.SHOT
        setBallSource(sourceX: startSource.x, sourceY: startSource.y)
        let duration = TeamShotPlanner.flightMs(finish: finish, distanceM: shotMeters)
        // A missed jump shot or layup flies to a real touch on the rim or the glass (game/ReboundPhysics).
        let missPlan: ReboundPhysics.MissPlan? = made || isDunk ? nil
            : planMissRebound(hoop: targetHoop, from: startWorld, flightMs: duration, finish: finish)
        let missSign: Float = random.nextBoolean() ? 1 : -1
        let missOffsetSource: Float = 44 + random.nextFloat() * 26
        // The far/top rim is much smaller in the photographed perspective. Its calibrated visual
        // rim center sits higher than the old generic target; using the bottom-hoop +10px offset
        // made the ball appear to hit empty air below the visible far rim. Keep a shallow through-
        // rim offset at the top basket, while retaining the proven near-basket target.
        let targetsTopHoop = actor.team == Team.HUMAN
        let madeTargetOffsetY: Float = targetsTopHoop ? 4 : 10
        let missTargetBaseY: Float = targetsTopHoop ? 0 : 3
        let targetSource: APointF
        if isDunk {
            // A dunk is pushed down through the rim from the hand: no ball flying on its own.
            let dunkX: Float = targetHoop.rimX + (made ? 0 : 26 * missSign)
            let dunkY: Float = targetHoop.rimY + (made ? madeTargetOffsetY + 6 : 0)
            targetSource = APointF(dunkX, dunkY)
        } else {
            let targetSourceX: Float = targetHoop.rimX + (made ? 0 : missOffsetSource * missSign)
            let targetSourceY: Float = targetHoop.rimY + (made ? madeTargetOffsetY : missTargetBaseY + random.nextFloat() * 9)
            targetSource = APointF(targetSourceX, targetSourceY)
        }
        let apex: Float = isDunk ? 0 : (isThree ? 150 : 106)
        let follow: Float = isDunk ? 0 : (isThree ? 0.74 : 0.68)
        animateBallArcSource(
            start: startSource,
            end: targetSource,
            durationMs: duration,
            apexSource: apex,
            cameraArcFollow01: follow,
            worldStartOverride: startWorld,
            gravityArc: !isDunk,
            worldEndLiftM: isDunk && made ? -0.18 : 0,
            worldEndOverride: missPlan.map { CourtPoint(x: $0.contact.x, y: $0.contact.y, z: $0.contact.z) },
            dunkPush: isDunk,
            onEnd: { [self] in
                ballInFlight = false
                ballFlightKind = BallFlightKind.NONE
                if actor.motion == TripleShotPlayerRenderer.Motion.RELEASE && actor.shot == nil {
                    actor.motion = TripleShotPlayerRenderer.Motion.IDLE
                }
                if made {
                    premiumScoredAt = ASystem.nanoTime()
                    // A dunk keeps falling from where the hand pushed it through the rim.
                    premiumScoredPosition = isDunk ? premiumFlightBall
                        : TripleShotWorldCoordinates.team(sourceX: targetHoop.footX, sourceY: targetHoop.footY,
                                                          lift: TripleShotWorldCoordinates.RIM_HEIGHT)
                    startBasketNetReaction(atTopHoop: targetsTopHoop, isDunk: isDunk, shotMeters: shotMeters,
                                           from: startWorld)
                    // The ball goes on through the net to the floor and stays there until the other team takes it out
                    // (review 7.3); the shot clock stops at the basket (it ran on and could even call 24 seconds).
                    startScoredDeadBall(scoredAt: premiumScoredPosition, entryMps: premiumScoredEntryMps)
                    possessionStartedAt = 0
                    ballVisible = false
                    actor.boost01 = 0
                    if humanRelease { practiceEvent(skill: BasketballSkill.BASKET) }
                    listener?.onTeamBasket(team: actor.team, points: points)
                    if isDunk || shotMeters >= 2 {
                        listener?.onHighlight(team: actor.team,
                                              event: isDunk ? TrumpetCadence.Event.DUNK : TrumpetCadence.Event.DISTANCE_BASKET)
                    }
                    listener?.onDeadBall(defaultNextTeam: actor.team == Team.HUMAN ? Team.OPPONENT : Team.HUMAN)
                } else {
                    if actor.team == Team.HUMAN {
                        BasketballSoundscape.effect(context: self.context, kind: BasketballSoundscape.Effect.DISAPPOINT)
                    }
                    startMissRebound(plan: missPlan, hoop: targetHoop, flightMs: duration, gravityArc: !isDunk)
                }
            }
        )
    }

    /**
     * The net of the basket just scored reacts (owner 2026-12-02, game/NetReaction): a dunk pulls it down hard, a
     * shot drags it down and lets it swing back, away from the shooter first. Team baskets never touch the rim.
     */
    func startBasketNetReaction(atTopHoop: Bool, isDunk: Bool, shotMeters: Float, from: CourtPoint) {
        let hoop = atTopHoop ? topHoop() : bottomHoop()
        let rim = TripleShotWorldCoordinates.team(sourceX: hoop.footX, sourceY: hoop.footY,
                                                  lift: TripleShotWorldCoordinates.RIM_HEIGHT)
        // A longer shot comes down into the rim faster; the dunk is pushed through it.
        premiumScoredEntryMps = isDunk ? 3.0 : (3.2 + shotMeters * 0.25).coerceAtMost(6.5)
        let strength: Float = isDunk ? 1 : NetReaction.strength01(ballSpeedMps: premiumScoredEntryMps)
        _ = netClocks[atTopHoop ? 0 : 1].trigger(
            kind: isDunk ? NetReaction.Kind.DUNK : NetReaction.Kind.SWISH,
            nowNanos: ASystem.nanoTime(),
            strength01: strength,
            dirX: rim.x - from.x,
            dirZ: rim.z - from.z
        )
    }

    /*
     * Alley-oop (owner, 2026-12-01; rules in AlleyOopRules). A cutter freed by a screen sometimes goes up for it:
     * the run, the jump and its highest point are planned when it starts, and the lob - from the person's tap or a
     * computer passer's timing - must reach the hands near that highest point. The person can also be the
     * finisher after a give and go (GiveAndGoRules): run to the rim, press to jump, catch the lob and throw it down
     * in the air.
     */
    var alleyRunId: String? = nil
    var alleyLobThrown = false
    var alleyBotDecided = false
    var alleyBotThrows = false
    var alleyBotErrMs: Int64 = 0
    var alleyBotOffsetDp: Float = 0
    var alleyCallShown = false
    /** The call over the cutter is showing: a pass now would reach the hands in time. */
    var alleyCueOn = false
    /** Give and go (double tap): the person keeps the passer; the receiver holds the ball as a computer player. */
    var passKeepsPasser = false
    var passFromId: String? = nil
    /** A lob thrown to the person: when it reaches the catch point and the ideal moment to press for the jump. */
    var humanLobInAir = false
    var humanLobArrivalAt: Int64 = 0
    var humanLobIdealJumpAt: Int64 = 0
    var humanLobCooldownUntil: Int64 = 0
    var humanLobDecidedForJump = false
    var pendingJumpRunnable: ARunnable? = nil
    /** Guided practice only: the alley-oop stage lets every teammate's cut go up for one. */
    var practiceAlleyFocus: (() -> Bool)? = nil

    /**
     * Debug builds only, for emulator tests: `adb shell setprop log.tag.TRIPLE_ALLEY_FORCE DEBUG` makes every cut go
     * up for an alley-oop. Release builds never read it. iOS: debug-QA only (DESIGN 3), so always the release value.
     * Kotlin's `debugScreenAt` (screen points for adb tap scripts, logged in debug builds only) is not ported.
     */
    func debugForceAlley() -> Bool { return false }

    func resetAlleyState() {
        alleyRunId = nil
        alleyLobThrown = false
        alleyBotDecided = false
        alleyBotThrows = false
        alleyCallShown = false
        alleyCueOn = false
        passKeepsPasser = false
        humanLobInAir = false
        humanLobDecidedForJump = false
        giveAndGoSince = 0
        offBallPlans.removeAll()
        catchMoves.removeAll()
    }

    /** A cutter (just freed by a screen) sometimes goes up for an alley-oop. */
    func maybeStartAlleyRun(cutter: Actor, now: Int64) {
        if alleyRunId != nil || ballInFlight || looseBall || pendingShotActor != nil || possession != cutter.team { return }
        if cutter.hasBall || cutter.controlled || cutter.shot != nil { return }
        guard let handler = currentBallHandler() else { return }
        if handler.team != cutter.team || handler.id == cutter.id || handler.shot != nil { return }
        if TeamDunkRules.ability(dunking: cutter.profile.ratings.dunking, jumping: cutter.profile.ratings.jumping) <
            TeamDunkRules.MIN_ABILITY { return }
        let distM = metresToHoop(actor: cutter)
        if distM < 3.0 || distM > 10 { return }
        let chance: Float = debugForceAlley() ? 1
            : AlleyOopRules.attemptChance(personsTeam: cutter.team == Team.HUMAN,
                                          practiceFocus: practiceAlleyFocus?() == true)
        let goesUp = random.nextFloat() < chance
        ALog.i(
            "TRIPLE_ALLEY",
            "cut actor=\(cutter.id) team=\(cutter.team.name) distM=\(fmt2(value: distM)) chance=\(fmt2(value: chance)) " +
                "goesUp=\(goesUp)"
        )
        if goesUp { beginAlleyRun(cutter: cutter, handler: handler, now: now) }
    }

    /** The cutter's whole alley-oop: the run to the take-off, the jump, and the highest point the lob must meet. */
    func beginAlleyRun(cutter: Actor, handler: Actor, now: Int64) {
        cutter.facing = shotFacing(actor: cutter)
        faceNow(actor: cutter, now: now)
        cutter.dunkFrameIndex = chooseDunkFrame(actor: cutter)
        let contact = dunkContact(actor: cutter)
        let contactX = contact.contactX
        let contactY = contact.contactY
        let lift = contact.lift
        let airMs = TeamShotPlanner.airMsForHeight(heightM: lift)
        let runM = TeamCourtMetres.distance(sourceDx: contactX - cutter.x, sourceDy: contactY - cutter.y)
        let topSpeed = TeamMovementRules.topSpeedMps(speed: cutter.profile.ratings.speed,
                                                     agility: cutter.profile.ratings.agility,
                                                     scale: TeamMovementRules.humanScale(boost01: cutter.boost01))
        let glideM = kmin(runM, Self.ALLEY_OOP_GLIDE_M)
        let fastRunMs = ((runM - glideM) / topSpeed * 1000).toLong()
        // Long enough that the passer can see the call and still throw in time.
        let flightMs = AlleyOopRules.lobFlightMs(
            distanceM: TeamCourtMetres.distance(sourceDx: contactX - handler.x, sourceDy: contactY - handler.y))
        let runMs = max(fastRunMs, AlleyOopRules.REACTION_MS + flightMs - airMs / 2).coerceIn(0, 2600)
        let dirX: Float = runM > 0.01 ? (contactX - cutter.x) / runM : 0
        let dirY: Float = runM > 0.01 ? (contactY - cutter.y) / runM : 0
        let m = ShotMotion(
            plan: TeamShotPlanner.Plan(finish: TeamShotPlanner.Finish.DUNK),
            startedAt: now,
            startX: cutter.x,
            startY: cutter.y,
            takeOffX: contactX - dirX * glideM,
            takeOffY: contactY - dirY * glideM,
            landX: contactX,
            landY: contactY,
            approachMs: runMs,
            gatherMs: 0,
            airMs: airMs,
            timed: false,
            basePercent: -1,
            zoneRating: cutter.profile.ratings.inside,
            alleyOop: true
        )
        m.dunkGlide = dunkGlide(actor: cutter, takeOffX: m.takeOffX, takeOffY: m.takeOffY, contact: contact)
        cutter.shot = m
        cutter.actionLockUntil = now + runMs + airMs + 120
        cutter.cutUntil = max(cutter.cutUntil, now + runMs + airMs)
        cutter.travelScale = 0
        alleyRunId = cutter.id
        alleyLobThrown = false
        alleyBotDecided = false
        alleyBotThrows = false
        alleyCallShown = false
        ALog.i(
            "TRIPLE_ALLEY",
            "run actor=\(cutter.id) team=\(cutter.team.name) runM=\(fmt2(value: runM)) runMs=\(runMs) airMs=\(airMs) " +
                "apexInMs=\(m.apexAt - now) passer=\(handler.id) flightMs=\(flightMs)"
        )
    }

    /** Every frame: the call over the cutter for the person, a computer passer's lob, and the end of a run. */
    func updateAlleyOops(now: Int64) {
        alleyCueOn = false
        guard let runId = alleyRunId else { return }
        // Kotlin `val cutter = actors.firstOrNull { .. }; val m = cutter?.shot; if (cutter == null || m == null || ..)`.
        let found = actors.first(where: { $0.id == runId })
        guard let cutter = found, let m = cutter.shot, m.alleyOop, possession == cutter.team else {
            alleyRunId = nil
            return
        }
        if alleyLobThrown || ballInFlight || looseBall || m.caught || m.released { return }
        if now > m.apexAt + AlleyOopRules.LATE_LIMIT_MS { return }
        guard let handler = currentBallHandler() else { return }
        if handler.team != cutter.team || handler.shot != nil { return }
        let flightMs = AlleyOopRules.lobFlightMs(
            distanceM: TeamCourtMetres.distance(sourceDx: m.landX - handler.x, sourceDy: m.landY - handler.y))
        let err = AlleyOopRules.timingErrorMs(now: now, flightMs: flightMs, apexAt: m.apexAt)
        if handler.controlled {
            // The call shows while a pass now would still reach the hands (a little before the late edge).
            alleyCueOn = AlleyOopRules.windowOpen(timingErrorMs: err) && err < AlleyOopRules.LATE_LIMIT_MS - 120
            if alleyCueOn && !alleyCallShown {
                alleyCallShown = true
                // Kotlin adds the debug-only `debugScreenAt` tap points in debug builds (not ported).
                ALog.i("TRIPLE_ALLEY", "call open cutter=\(cutter.id) timingErrMs=\(err) flightMs=\(flightMs)")
                listener?.onActionStatus(
                    message: context.getString(R.string.minik_swish_team_alley_call,
                                               PlayerNameText.isolate(name: cutter.profile.displayName)),
                    team: Team.HUMAN)
            }
            return
        }
        if now < handler.actionLockUntil { return }
        if !alleyBotDecided {
            // A computer passer decides once, and its passing quality sets how well it times and aims the lob.
            alleyBotDecided = true
            let passing01 = passingSkillProxy(actor: handler).coerceIn(0, 1)
            alleyBotThrows = random.nextFloat() < 0.55 + 0.40 * passing01
            alleyBotErrMs = AlleyOopRules.botTimingErrorMs(passing01: passing01, randomSigned: random.nextFloat() * 2 - 1)
            alleyBotOffsetDp = TeamPassRules.botTapOffsetDp(passing01: passing01, random01: random.nextFloat())
            ALog.i(
                "TRIPLE_ALLEY",
                "computer passer=\(handler.id) throws=\(alleyBotThrows) timingErrMs=\(alleyBotErrMs) " +
                    "offsetDp=\(fmt2(value: alleyBotOffsetDp))"
            )
        }
        if alleyBotThrows && err >= alleyBotErrMs && err <= AlleyOopRules.LATE_LIMIT_MS {
            launchAlleyLob(from: handler, catcher: cutter, tapOffsetDp: alleyBotOffsetDp, humanAim: nil)
        }
    }

    /** The lob to a cutter who is up for the alley-oop; caught or not is decided by its timing and accuracy. */
    func launchAlleyLob(from: Actor, catcher: Actor, tapOffsetDp: Float, humanAim: PassIntent?) {
        guard let m = catcher.shot else { return }
        if !from.hasBall || ballInFlight { return }
        let now = gameTime()
        let humanLob = from.controlled && practiceAction != nil
        let passing01 = passingSkillProxy(actor: from).coerceIn(0, 1)
        let aimErrM = TeamPassRules.aimErrorM(tapOffsetDp: tapOffsetDp)
        let flightMs = AlleyOopRules.lobFlightMs(
            distanceM: TeamCourtMetres.distance(sourceDx: m.landX - from.x, sourceDy: m.landY - from.y))
        let timingErr = AlleyOopRules.timingErrorMs(now: now, flightMs: flightMs, apexAt: m.apexAt)
        let catcher01 = AlleyOopRules.catcherSkill01(ballHandling: catcher.profile.ratings.ballHandling,
                                                     jumping: catcher.profile.ratings.jumping,
                                                     dunking: catcher.profile.ratings.dunking)
        let chance = AlleyOopRules.catchChance(timingErrorMs: timingErr, aimErrorM: aimErrM, passing01: passing01,
                                               catcher01: catcher01)
        let caught = random.nextFloat() < chance
        alleyLobThrown = true
        alleyCueOn = false
        ALog.i(
            "TRIPLE_ALLEY",
            "lob from=\(from.id) to=\(catcher.id) human=\(from.controlled) flightMs=\(flightMs) timingErrMs=\(timingErr) " +
                "aimErrM=\(fmt2(value: aimErrM)) passing=\(fmt2(value: passing01)) catcher=\(fmt2(value: catcher01)) " +
                "chance=\(fmt2(value: chance)) caught=\(caught)"
        )
        let (errX, errZ) = aimDirection(humanAim: humanAim)
        throwLob(from: from, contactX: m.landX, contactY: m.landY, flightMs: flightMs, aimErrM: aimErrM, errX: errX,
                 errZ: errZ, onIntercepted: { [self] in abortShotMotion(actor: catcher) }, onArrive: { [self] in
            if caught && catcher.shot === m && !m.released && possession == catcher.team {
                let defender = nearestDefender(actor: catcher, maxSource: 130)
                // The catcher finishes at the top of his jump; only a defender whose hand gets up there can block it.
                let blocked = defender.map { (it: Actor) -> Bool in
                    let reach = BlockRules.reach01(shooterHeightM: catcher.profile.ratings.heightM,
                                                   shooterJumping: catcher.profile.ratings.jumping,
                                                   defenderHeightM: it.profile.ratings.heightM,
                                                   defenderJumping: it.profile.ratings.jumping,
                                                   jumpShare: BlockRules.RIM_FINISH_JUMP_SHARE)
                    let percent = (BlockRules.blockChance(reach01: reach, blocking: it.profile.ratings.blocking,
                                                          maxChance: BlockRules.ALLEY_OOP_MAX_CHANCE) * 100 + 0.5).toInt()
                    return random.nextInt(100) < defenseFor(defender: it).alleyOopBlockPercent(toughPercent: percent)
                } == true
                if blocked, let defender = defender {
                    m.released = true
                    beginBlockJump(actor: defender, targetX: catcher.x, targetY: catcher.y)
                    let hoop = attackingHoop(team: catcher.team)
                    ALog.i("TRIPLE_ALLEY", "blocked by=\(defender.id)")
                    startLooseBallSource(sourceX: hoop.footX, sourceY: hoop.footY + towardCenterSign(hoop: hoop) * 40,
                                         vxSource: -150, vySource: 145)
                } else {
                    m.caught = true
                    m.finishPercent = AlleyOopRules.finishPercent(dunking: catcher.profile.ratings.dunking,
                                                                  jumping: catcher.profile.ratings.jumping,
                                                                  rimContest01: rimContest01(attacker: catcher))
                    for actor in actors { actor.hasBall = false }
                    catcher.hasBall = true
                    catcher.screenTargetId = nil
                    dribbleHold.ballCaught()
                    possession = catcher.team
                    trackedHandlerId = catcher.id
                    trackedHandlerSince = gameTime()
                    ALog.i("TRIPLE_ALLEY", "caught by=\(catcher.id) finishPercent=\(m.finishPercent)")
                    listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_alley_oop),
                                             team: catcher.team)
                    if catcher.team == Team.HUMAN {
                        BasketballSoundscape.effect(context: context, kind: BasketballSoundscape.Effect.CLAPS)
                    }
                    if humanLob { practiceEvent(skill: BasketballSkill.ALLEY) }
                    // The slam follows at the top of the jump (updateShotMotion).
                }
            } else {
                alleyMiss(team: from.team, timingErrMs: catcher.shot === m ? timingErr : nil, aimErrM: aimErrM,
                          flightMs: flightMs)
            }
        })
    }

    /** Off-line direction on the floor (unit x, z): toward the person's press, or random for the computer. */
    func aimDirection(humanAim: PassIntent?) -> (first: Float, second: Float) {
        let x: Float
        let z: Float
        if let humanAim = humanAim, abs(humanAim.dirX) + abs(humanAim.dirY) > 0.001 {
            x = humanAim.dirX * TripleShotWorldMath.RIGHT_X - humanAim.dirY * TripleShotWorldMath.RIGHT_Z
            z = humanAim.dirX * TripleShotWorldMath.RIGHT_Z + humanAim.dirY * TripleShotWorldMath.RIGHT_X
        } else {
            // Kotlin `random.nextFloat() * 2f * Math.PI.toFloat()`.
            let angle: Float = random.nextFloat() * 2 * Float(Double.pi)
            x = kcos(angle)
            z = ksin(angle)
        }
        let len = khypot(x, z).coerceAtLeast(0.001)
        return (first: x / len, second: z / len)
    }

    /** A high lob to the catch point just over the rim (off line by [aimErrM]), arriving after [flightMs]. */
    func throwLob(
        from: Actor,
        contactX: Float,
        contactY: Float,
        flightMs: Int64,
        aimErrM: Float,
        errX: Float,
        errZ: Float,
        onIntercepted: @escaping () -> Void,
        onArrive: @escaping () -> Void
    ) {
        let now = gameTime()
        facePass(from: from, targetX: contactX, targetY: contactY, now: now)
        let startSource = heldBallSourceFor(actor: from)
        let startWorld = gpuWorld.actorSocket(actor: worldActor(actor: from),
                                              inFront: from.facing != TripleShotPlayerRenderer.Facing.BACK)
        from.hasBall = false
        from.travelScale = 0
        from.motion = TripleShotPlayerRenderer.Motion.SHOT_MID
        from.actionLockUntil = now + 600
        let hoop = attackingHoop(team: from.team)
        let rim = TripleShotWorldCoordinates.team(sourceX: hoop.footX, sourceY: hoop.footY)
        let catchZ: Float = rim.z + towardCenterSign(hoop: hoop) * Self.DUNK_HAND_IN_FRONT_M + errZ * aimErrM
        let catchWorld = CourtPoint(x: rim.x + errX * aimErrM,
                                    y: TripleShotWorldCoordinates.RIM_HEIGHT + Self.DUNK_HAND_ABOVE_RIM_M,
                                    z: catchZ)
        let target2D = APointF(hoop.rimX, hoop.rimY + 24 * towardCenterSign(hoop: hoop))
        ballVisible = true
        ballInFlight = true
        ballFlightKind = BallFlightKind.ALLEY_OOP
        setBallSource(sourceX: startSource.x, sourceY: startSource.y)
        animateBallArcSource(
            start: startSource,
            end: target2D,
            durationMs: flightMs,
            apexSource: 164,
            cameraArcFollow01: 0.22,
            worldStartOverride: startWorld,
            gravityArc: true,
            worldEndOverride: catchWorld,
            onFrame: { [self] progress, sourcePoint in
                // Defenders can still take the lob on its way up (the same small chance as before).
                // (Rolled on every animation frame.)
                if progress >= 0.20 && progress <= 0.82 {
                    let interceptor = nearestDefenderToSourcePoint(attackingTeam: from.team, point: sourcePoint, maxSource: 58)
                    if let interceptor = interceptor,
                       random.nextFloat() <
                        interceptionChance(actor: interceptor) * 0.035 * defenseFor(defender: interceptor).interceptionScale *
                        TeamDefenseLevels.stealScale(defenderIsComputer: !interceptor.controlled,
                                                     ballIsComputers: !from.controlled) {
                        cancelBallAnimator()
                        ballInFlight = false
                        ballFlightKind = BallFlightKind.NONE
                        humanLobInAir = false
                        onIntercepted()
                        giveBall(actor: interceptor)
                        ALog.i("TRIPLE_ALLEY", "lob intercepted by=\(interceptor.id)")
                        listener?.onStatus(message: context.getString(R.string.minik_swish_team_pass_intercepted),
                                           team: interceptor.team)
                    }
                }
            },
            onEnd: { [self] in
                if !ballInFlight { return }
                ballInFlight = false
                ballFlightKind = BallFlightKind.NONE
                onArrive()
            }
        )
    }

    /**
     * A lob nobody caught goes on with its own speed into the same rebound physics as a missed shot
     * (game/ReboundPhysics): off the rim or the glass, onto the floor, and out of bounds if that is where it goes.
     */
    func alleyMiss(team: Team, timingErrMs: Int64?, aimErrM: Float, flightMs: Int64) {
        let timingText = timingErrMs.map { "\($0)" } ?? "null"
        ALog.i(
            "TRIPLE_ALLEY",
            "missed team=\(team.name) timingErrMs=\(timingText) aimErrM=\(fmt2(value: aimErrM)) -> rebound physics"
        )
        listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_alley_missed), team: nil)
        startMissRebound(plan: nil, hoop: attackingHoop(team: team), flightMs: flightMs, gravityArc: true)
    }

    // ---- The person as the finisher (after a give and go) ----

    /** Off the ball while a teammate holds it (or a lob to the person is in the air): a press is a jump. */
    func canHumanJumpOffBall() -> Bool {
        if possession != Team.HUMAN || looseBall { return false }
        guard let me = actors.first(where: { $0.id == activeHumanActorId }) else { return false }
        if me.team != Team.HUMAN || me.hasBall || me.shot != nil || me.jumpUntil > gameTime() { return false }
        if ballInFlight { return ballFlightKind == BallFlightKind.ALLEY_OOP && humanLobInAir }
        guard let handler = currentBallHandler() else { return false }
        return handler.team == Team.HUMAN && handler.id != me.id
    }

    func scheduleOffBallJump(pointerId: Int, x: Float, y: Float) {
        cancelPendingJump()
        // A press on a teammate is a call for the ball (or a switch), not a jump.
        let touched = actorAt(x: x, y: y)
        if let touched = touched, touched.team == Team.HUMAN && !touched.controlled { return }
        let runnable = ARunnable { [weak self] in
            guard let self = self else { return }
            self.pendingJumpRunnable = nil
            if !self.dragMoved && self.dragPointerId == pointerId { self.startHumanLobJump() }
        }
        pendingJumpRunnable = runnable
        postDelayed(runnable, Self.SHOT_HOLD_DELAY_MS)
    }

    func cancelPendingJump() {
        if let runnable = pendingJumpRunnable { removeCallbacks(runnable) }
        pendingJumpRunnable = nil
    }

    /** The person jumps off the ball: at the rim when close enough (an alley-oop jump), otherwise straight up. */
    func startHumanLobJump() {
        if !canHumanJumpOffBall() { return }
        guard let me = actors.first(where: { $0.id == activeHumanActorId }) else { return }
        let now = gameTime()
        humanLobDecidedForJump = false
        let distM = metresToHoop(actor: me)
        if distM > AlleyOopRules.LOB_JUMP_RANGE_M {
            ALog.i("TRIPLE_ALLEY", "person jumps (too far for the rim) distM=\(fmt2(value: distM))")
            beginDefensiveJump(actor: me, motion: TripleShotPlayerRenderer.Motion.REBOUND)
            return
        }
        me.facing = shotFacing(actor: me)
        faceNow(actor: me, now: now)
        me.dunkFrameIndex = chooseDunkFrame(actor: me)
        let contact = dunkContact(actor: me)
        let contactX = contact.contactX
        let contactY = contact.contactY
        let lift = contact.lift
        let airMs = TeamShotPlanner.airMsForHeight(heightM: lift)
        let m = ShotMotion(
            plan: TeamShotPlanner.Plan(finish: TeamShotPlanner.Finish.DUNK),
            startedAt: now,
            startX: me.x,
            startY: me.y,
            takeOffX: me.x,
            takeOffY: me.y,
            landX: contactX,
            landY: contactY,
            approachMs: 0,
            gatherMs: Self.HUMAN_LOB_GATHER_MS,
            airMs: airMs,
            timed: false,
            basePercent: -1,
            zoneRating: me.profile.ratings.inside,
            alleyOop: true
        )
        m.dunkGlide = dunkGlide(actor: me, takeOffX: m.takeOffX, takeOffY: m.takeOffY, contact: contact)
        me.shot = m
        me.vx = 0
        me.vy = 0
        me.actionLockUntil = m.landAt + 120
        let lobArrivesInMs: Int64 = humanLobInAir ? humanLobArrivalAt - now : 0
        ALog.i(
            "TRIPLE_ALLEY",
            "person jumps at the rim distM=\(fmt2(value: distM)) airMs=\(airMs) apexInMs=\(m.apexAt - now) " +
                "lobInAir=\(humanLobInAir) lobArrivesInMs=\(lobArrivesInMs)"
        )
    }

    /** The person (off the ball) is running hard at the rim. */
    func humanCutting(me: Actor, now: Int64) -> Bool {
        if me.hasBall || me.shot != nil { return false }
        let distM = metresToHoop(actor: me)
        if distM < 2.0 || distM > Self.HUMAN_CUT_LOB_MAX_M { return false }
        let (vx, vz) = me.trail.velocity(now: now)
        let speed = khypot(vx, vz)
        if speed < 2.0 { return false }
        let (hx, hz) = hoopVectorM(actor: me)
        return (vx * hx + vz * hz) / (speed * distM) >= 0.6
    }

    /**
     * The person pressed to jump at the rim before any lob: a computer teammate with the ball decides once whether
     * the lob can still reach the hands at the top of the jump.
     */
    @discardableResult
    func maybeLobToJumpingPerson(handler: Actor, me: Actor, now: Int64) -> Bool {
        if ballInFlight || humanLobInAir || alleyRunId != nil { return false }
        guard let jump = me.shot else { return false }
        if !jump.alleyOop || jump.caught || jump.released || humanLobDecidedForJump { return false }
        humanLobDecidedForJump = true
        let passing01 = passingSkillProxy(actor: handler).coerceIn(0, 1)
        let flightMs = AlleyOopRules.lobFlightMs(
            distanceM: TeamCourtMetres.distance(sourceDx: jump.landX - handler.x, sourceDy: jump.landY - handler.y))
        let thrownArrival = now + flightMs
        let timedArrival = jump.apexAt + AlleyOopRules.botTimingErrorMs(passing01: passing01,
                                                                        randomSigned: random.nextFloat() * 2 - 1)
        let arrival = max(thrownArrival, timedArrival)
        let inTime = arrival - jump.apexAt <= AlleyOopRules.LATE_LIMIT_MS - 60
        let throwIt = inTime && random.nextFloat() < AlleyOopRules.botLobChance(passing01: passing01)
        ALog.i(
            "TRIPLE_ALLEY",
            "person up first: passer=\(handler.id) inTime=\(inTime) throws=\(throwIt) " +
                "arrivesAfterApexMs=\(arrival - jump.apexAt)"
        )
        if throwIt { throwLobToHuman(from: handler, me: me, arrivalAt: arrival, now: now) }
        return throwIt
    }

    /**
     * Give and go, the person cutting hard to the rim ahead of their guard (GiveAndGoRules): the lob is thrown ahead,
     * timed for the person to reach the rim and rise; pressing to jump in time is the alley-oop, otherwise the person
     * catches it near the basket.
     */
    func lobToCuttingPerson(handler: Actor, me: Actor, now: Int64) {
        humanLobCooldownUntil = now + 2600
        let passing01 = passingSkillProxy(actor: handler).coerceIn(0, 1)
        let contact = dunkContact(actor: me)
        let contactX = contact.contactX
        let contactY = contact.contactY
        let lift = contact.lift
        let runM = TeamCourtMetres.distance(sourceDx: contactX - me.x, sourceDy: contactY - me.y)
        let topSpeed = TeamMovementRules.topSpeedMps(speed: me.profile.ratings.speed, agility: me.profile.ratings.agility,
                                                     scale: TeamMovementRules.humanScale(boost01: me.boost01))
        let airMs = TeamShotPlanner.airMsForHeight(heightM: lift)
        // Running on to within jumping range of the rim, the knees, half the jump, and a moment to react.
        let runOnM = (runM - AlleyOopRules.LOB_JUMP_RANGE_M * 0.6).coerceAtLeast(0)
        let runOnMs = (runOnM / topSpeed * 1000).toLong()
        let needMs = runOnMs + Self.HUMAN_LOB_GATHER_MS + airMs / 2 + Self.HUMAN_LOB_REACTION_MS
        let flightMs = max(AlleyOopRules.lobFlightMs(
            distanceM: TeamCourtMetres.distance(sourceDx: contactX - handler.x, sourceDy: contactY - handler.y)), needMs)
            .coerceAtMost(AlleyOopRules.MAX_FLIGHT_MS)
        ALog.i(
            "TRIPLE_ALLEY",
            "person cutting distM=\(fmt2(value: metresToHoop(actor: me))) passer=\(handler.id) throws=true " +
                "flightMs=\(flightMs)"
        )
        let arrival = now + flightMs + AlleyOopRules.botTimingErrorMs(passing01: passing01,
                                                                     randomSigned: random.nextFloat() * 2 - 1)
        throwLobToHuman(from: handler, me: me, arrivalAt: arrival.coerceAtLeast(now + AlleyOopRules.MIN_FLIGHT_MS), now: now)
        humanLobIdealJumpAt = humanLobArrivalAt - Self.HUMAN_LOB_GATHER_MS - airMs / 2
        ALog.i(
            "TRIPLE_ALLEY",
            "lob to person idealJumpInMs=\(humanLobIdealJumpAt - now) arrivesInMs=\(humanLobArrivalAt - now)"
        )
    }

    func throwLobToHuman(from: Actor, me: Actor, arrivalAt: Int64, now: Int64) {
        let contact = dunkContact(actor: me)
        let contactX = contact.contactX
        let contactY = contact.contactY
        let flightMs = (arrivalAt - now).coerceIn(AlleyOopRules.MIN_FLIGHT_MS, AlleyOopRules.MAX_FLIGHT_MS)
        let passing01 = passingSkillProxy(actor: from).coerceIn(0, 1)
        let aimErrM = TeamPassRules.aimErrorM(
            tapOffsetDp: TeamPassRules.botTapOffsetDp(passing01: passing01, random01: random.nextFloat()))
        humanLobInAir = true
        humanLobArrivalAt = now + flightMs
        humanLobIdealJumpAt = humanLobArrivalAt - Self.HUMAN_LOB_GATHER_MS - (me.shot?.airMs ?? 800) / 2
        ALog.i("TRIPLE_ALLEY", "lob to person from=\(from.id) flightMs=\(flightMs) aimErrM=\(fmt2(value: aimErrM))")
        if me.shot == nil {
            listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_alley_lob_coming),
                                     team: Team.HUMAN)
        }
        let (errX, errZ) = aimDirection(humanAim: nil)
        throwLob(from: from, contactX: contactX, contactY: contactY, flightMs: flightMs, aimErrM: aimErrM, errX: errX,
                 errZ: errZ, onIntercepted: {}, onArrive: { [self] in
            humanLobInAir = false
            let shot = me.shot
            if let m = shot, m.alleyOop && !m.caught && !m.released && me.controlled && possession == Team.HUMAN {
                let err = humanLobArrivalAt - m.apexAt
                let catcher01 = AlleyOopRules.catcherSkill01(ballHandling: me.profile.ratings.ballHandling,
                                                             jumping: me.profile.ratings.jumping,
                                                             dunking: me.profile.ratings.dunking)
                let chance = AlleyOopRules.catchChance(timingErrorMs: err, aimErrorM: aimErrM, passing01: passing01,
                                                       catcher01: catcher01)
                let caught = random.nextFloat() < chance
                ALog.i(
                    "TRIPLE_ALLEY",
                    "person catch timingErrMs=\(err) aimErrM=\(fmt2(value: aimErrM)) chance=\(fmt2(value: chance)) " +
                        "caught=\(caught)"
                )
                if caught {
                    m.caught = true
                    for actor in actors { actor.hasBall = false }
                    me.hasBall = true
                    me.screenTargetId = nil
                    dribbleHold.ballCaught()
                    possession = Team.HUMAN
                    trackedHandlerId = me.id
                    trackedHandlerSince = gameTime()
                    listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_alley_caught),
                                             team: Team.HUMAN)
                    BasketballSoundscape.effect(context: context, kind: BasketballSoundscape.Effect.CLAPS)
                } else {
                    alleyMiss(team: Team.HUMAN, timingErrMs: err, aimErrM: aimErrM, flightMs: flightMs)
                }
            } else if shot == nil && me.controlled && possession == Team.HUMAN && !me.hasBall &&
                        TeamCourtMetres.distance(
                            sourceDx: me.x - contactX - TeamCourtMetres.sourceX(metresDx: errX * aimErrM),
                            sourceDy: me.y - contactY - TeamCourtMetres.sourceY(metresDz: errZ * aimErrM)
                        ) <= TripleShotTeamCourtView.LOB_FLOOR_CATCH_M {
                // Nobody went up for it, but the person is under it: caught near the basket (give and go).
                dropLobToPerson(me: me)
            } else {
                // Nobody went up for it: it sails over the rim.
                alleyMiss(team: Team.HUMAN, timingErrMs: nil, aimErrM: aimErrM, flightMs: flightMs)
            }
        })
    }

    /** The lob comes down into the hands of the person standing under it. */
    func dropLobToPerson(me: Actor) {
        ballInFlight = true
        ballFlightKind = BallFlightKind.PASS
        let hands = heldBallSourceFor(actor: me)
        let socket = gpuWorld.actorSocket(actor: worldActor(actor: me),
                                          inFront: me.facing != TripleShotPlayerRenderer.Facing.BACK)
        ALog.i("TRIPLE_ALLEY",
               "lob comes down to the person on the floor by=\(me.id) hoopM=\(fmt2(value: metresToHoop(actor: me)))")
        animateBallArcSource(start: APointF(ballSourceX, ballSourceY), end: hands, durationMs: 260, apexSource: 0,
                             worldStartOverride: premiumFlightBall, worldEndOverride: socket, onEnd: { [self] in
            ballInFlight = false
            ballFlightKind = BallFlightKind.NONE
            if possession != Team.HUMAN || looseBall { return }
            giveBall(actor: me)
            ALog.i("TRIPLE_ALLEY", "lob caught on the floor by=\(me.id)")
        })
    }

    /** The person threw the lob they caught in the air: close to the rim it is the alley-oop dunk. */
    func throwFromAir(me: Actor) {
        guard let m = me.shot else { return }
        let now = gameTime()
        placeShooter(actor: me, m: m, time: now)
        let distM = metresToHoop(actor: me)
        m.released = true
        if AlleyOopRules.airThrowIsAlleyOop(distanceToRimM: distM) {
            let percent = AlleyOopRules.finishPercent(dunking: me.profile.ratings.dunking,
                                                      jumping: me.profile.ratings.jumping,
                                                      rimContest01: rimContest01(attacker: me))
            ALog.i("TRIPLE_ALLEY", "person slams distM=\(fmt2(value: distM)) percent=\(percent) liftM=\(fmt2(value: me.liftM))")
            listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_alley_oop), team: Team.HUMAN)
            practiceEvent(skill: BasketballSkill.ALLEY)
            me.motion = TripleShotPlayerRenderer.Motion.DUNK
            releaseCommittedShot(actor: me, chance: percent, finishMotion: TripleShotPlayerRenderer.Motion.DUNK)
        } else {
            // Too far from the rim to throw it down: a shot from the air; the body finishes its jump.
            let percent = humanBasePercent(actor: me, finish: TeamShotPlanner.Finish.LAYUP).toInt().coerceIn(5, 95)
            ALog.i("TRIPLE_ALLEY", "person shoots from the air distM=\(fmt2(value: distM)) percent=\(percent)")
            me.jumpStarted = m.jumpAt
            me.jumpUntil = m.landAt
            me.shot = nil
            releaseCommittedShot(actor: me, chance: percent, finishMotion: nil)
        }
    }

    /**
     * A computer teammate holding the ball while the person plays off it (give and go, GiveAndGoRules): it reads the
     * person's run - a lob for an open cut to the rim, a normal pass when the person is open anywhere else, in 3x3 the
     * third teammate when clearly more open, otherwise keep the ball (dribble and wait) or take a good shot. A tap on
     * the holder still asks for the ball at once (handleActorTap).
     */
    func updateHumanTeamBotHandler(now: Int64) {
        guard let handler = currentBallHandler() else { return }
        if handler.team != Team.HUMAN || handler.controlled || handler.shot != nil || pendingShotActor != nil { return }
        guard let me = actors.first(where: { $0.id == activeHumanActorId && $0.team == Team.HUMAN }) else { return }
        if now < handler.actionLockUntil { return }
        // The person went up at the rim first: the lob is decided at once.
        if me.shot != nil {
            maybeLobToJumpingPerson(handler: handler, me: me, now: now)
            return
        }
        if alleyRunId != nil && alleyBotThrows && !alleyLobThrown { return }
        if now - handler.lastAiDecision < Self.TEAM_BALL_HANDLER_DECISION_MS { return }
        handler.lastAiDecision = now
        if humanLobInAir || ballInFlight { return }
        if aiWantsDunk(handler: handler, now: now) {
            startAiShot(actor: handler, percent: aiRimFinishPercent(handler: handler), closeFinish: true, reason: "dunk")
            return
        }
        let heldMs = (now - trackedHandlerSince).coerceAtLeast(0)
        let third = actors.first(where: { $0.team == Team.HUMAN && $0.id != handler.id && $0.id != me.id })
        let person = giveAndGoReceiver(holder: handler, receiver: me, now: now)
        let mate = third.map { giveAndGoReceiver(holder: handler, receiver: $0, now: now) }
        let ownShot = holderOwnShot(handler: handler, now: now)
        let read = GiveAndGoRules.Read(
            person: person,
            mate: mate,
            heldMs: heldMs,
            sinceGiveMs: giveAndGoSince > 0 ? (now - giveAndGoSince).coerceAtLeast(0) : heldMs,
            ownShot: ownShot,
            clockSecondsLeft: aiClockSecondsLeft(),
            canLob: now >= humanLobCooldownUntil && alleyRunId == nil,
            fromMate: third != nil && passFromId == third?.id
        )
        let action = GiveAndGoRules.decide(read: read, random01: random.nextFloat())
        if action != GiveAndGoRules.Action.HOLD || now - giveAndGoHoldLogAt >= 1000 {
            if action == GiveAndGoRules.Action.HOLD { giveAndGoHoldLogAt = now }
            let mateOpenText = mate.map { fmt2(value: $0.openM) } ?? "null"
            let mateLaneText = mate.map { fmt2(value: $0.laneSafety) } ?? "null"
            ALog.i(
                "TRIPLE_GIVEGO",
                "read holder=\(handler.id) heldMs=\(heldMs) sinceGiveMs=\(read.sinceGiveMs) person=\(me.id) " +
                    "openM=\(fmt2(value: person.openM)) lane=\(fmt2(value: person.laneSafety)) " +
                    "speed=\(fmt2(value: person.speedMps)) cutting=\(person.cuttingToRim) rimOpen=\(person.rimOpen) " +
                    "hoopM=\(fmt2(value: metresToHoop(actor: me))) mate=\(third?.id ?? "null") mateOpenM=\(mateOpenText) " +
                    "mateLane=\(mateLaneText) ownShot=\(ownShot.name) -> \(action.name)"
            )
        }
        switch action {
        case .LOB_TO_PERSON: lobToCuttingPerson(handler: handler, me: me, now: now)
        case .PASS_TO_PERSON: passBall(from: handler, to: me)
        case .PASS_TO_MATE: if let third = third { passBall(from: handler, to: third) }
        case .SHOOT: holderShoots(handler: handler, now: now)
        case .HOLD: holderWaits(handler: handler, me: me, heldMs: heldMs)
        }
    }

    /** How open [receiver] is for a pass from [holder]: floor metres to the nearest defender, the lane, the run. */
    func giveAndGoReceiver(holder: Actor, receiver: Actor, now: Int64) -> GiveAndGoRules.Receiver {
        let defenders = actors.filter { $0.team != receiver.team }
        // Kotlin `minOfOrNull { .. } ?: 9f` (Math.min fold).
        var openM: Float = 9
        if !defenders.isEmpty {
            openM = defenders.kMinOf { (d: Actor) -> Float in floorDistance(a: receiver, b: d) }
        }
        let endXM = TeamCourtMetres.metresX(sourceDx: receiver.x - holder.x)
        let endZM = TeamCourtMetres.metresZ(sourceDy: receiver.y - holder.y)
        // The nearest defender to the ball's path, in floor metres (the same line the interception rules use).
        var laneM: Float = 9
        if !defenders.isEmpty {
            laneM = defenders.kMinOf { (d: Actor) -> Float in
                TeamPassRules.laneDistanceM(pointXM: TeamCourtMetres.metresX(sourceDx: d.x - holder.x),
                                            pointZM: TeamCourtMetres.metresZ(sourceDy: d.y - holder.y),
                                            endXM: endXM, endZM: endZM)
            }
        }
        let (vx, vz) = receiver.trail.velocity(now: now)
        let cutting = receiver.controlled && humanCutting(me: receiver, now: now)
        let guardian = primaryDefenderFor(offense: receiver) ?? nearestDefender(actor: receiver, maxSource: 1000)
        let hoop = attackingHoop(team: receiver.team)
        var rimOpen = false
        if cutting {
            let guardToRimM: Float = guardian.map {
                TeamCourtMetres.distance(sourceDx: hoop.footX - $0.x, sourceDy: hoop.footY - $0.y)
            } ?? 99
            let guardGapM: Float = guardian.map { floorDistance(a: receiver, b: $0) } ?? 99
            rimOpen = GiveAndGoRules.lobOpen(
                rimFree: TeamDunkRules.isFree(rimContest01: rimContest01(attacker: receiver)),
                guardToRimM: guardToRimM,
                cutterToRimM: metresToHoop(actor: receiver),
                guardGapM: guardGapM
            )
        }
        return GiveAndGoRules.Receiver(
            openM: openM,
            laneSafety: (laneM / Self.GIVE_AND_GO_SAFE_LANE_M).coerceIn(0, 1),
            speedMps: khypot(vx, vz),
            cuttingToRim: cutting,
            rimOpen: rimOpen
        )
    }

    /** The holder's own shot by the existing computer rules: a free finish at the rim, or a jumper it may settle for. */
    func holderOwnShot(handler: Actor, now: Int64) -> GiveAndGoRules.OwnShot {
        if let caught = catchMoves[handler.id], now - caught.at <= Self.CATCH_SHOT_WINDOW_MS {
            switch catchShotFor(handler: handler, move: caught.move) {
            case .RIM: return GiveAndGoRules.OwnShot.RIM
            case .NONE: break
            default: return GiveAndGoRules.OwnShot.JUMPER
            }
        }
        let distM = metresToHoop(actor: handler)
        if distM < Self.AI_CLOSE_FINISH_M && TeamDunkRules.isFree(rimContest01: rimContest01(attacker: handler)) {
            return GiveAndGoRules.OwnShot.RIM
        }
        let lineM = threeLineM(actor: handler)
        let settle = AiShotPolicy.maySettleForJumper(
            distanceM: distM, threeLineM: lineM, threePointRating: handler.profile.ratings.threePoint,
            midRangeRating: handler.profile.ratings.midRange, open01: 1 - contest01(shooter: handler),
            clockSecondsLeft: aiClockSecondsLeft())
        let threshold: Float
        if AiShotPolicy.isThree(distanceM: distM, threeLineM: lineM) {
            threshold = 0.68
        } else if distM > TeamCourtMetres.INSIDE_RANGE_M {
            threshold = 0.63
        } else {
            threshold = 0.59
        }
        return settle && aiShotQuality(actor: handler) >= threshold ? GiveAndGoRules.OwnShot.JUMPER
            : GiveAndGoRules.OwnShot.NONE
    }

    func holderShoots(handler: Actor, now: Int64) {
        if maybeCatchAndShoot(handler: handler, now: now, force: true) { return }
        if metresToHoop(actor: handler) < Self.AI_CLOSE_FINISH_M {
            startAiShot(actor: handler, percent: aiRimFinishPercent(handler: handler), closeFinish: true,
                        reason: "giveAndGo")
        } else {
            startAiShot(actor: handler, percent: (aiShotQuality(actor: handler) * 100).toInt().coerceIn(15, 94),
                        reason: "giveAndGo")
        }
    }

    /** Keep the ball: attack the rim when the guard leaves room, otherwise dribble at a spot and wait. */
    func holderWaits(handler: Actor, me: Actor, heldMs: Int64) {
        let guardian = primaryDefenderFor(offense: handler) ?? nearestDefender(actor: handler, maxSource: 1000)
        let gapM: Float = guardian.map { floorDistance(a: handler, b: $0) } ?? 9
        if heldMs >= 900 && metresToHoop(actor: handler) > Self.AI_CLOSE_FINISH_M &&
            (gapM >= 2.2 || driveAdvantage(attacker: handler, defender: guardian) > 0.08) {
            let hoop = attackingHoop(team: handler.team)
            let target = applyTeammateSpacing(actor: handler,
                                              target: APointF(hoop.footX, hoop.footY + towardCenterSign(hoop: hoop) * 40))
            moveAiToward(actor: handler, tx: target.x, ty: target.y, speedScale: 0.78)
            return
        }
        // Kotlin `offBallSpacingTarget(handler, me)`: the ball holder spaces itself around the person.
        let target = offBallSpacingTarget(actor: handler, handler: me)
        moveAiToward(actor: handler, tx: target.x, ty: target.y, speedScale: 0.5)
    }

    /** Labels over players: the alley-oop call over a cutter, and "jump" over the person when a lob is coming. */
    func alleyMarkers(worldActors: [TripleShotWorldActor]) -> [TripleShotWorldMarker] {
        var out: [TripleShotWorldMarker] = []
        if alleyCueOn {
            if let a = worldActors.first(where: { $0.id == alleyRunId }) {
                out.append(TripleShotWorldMarker(
                    position: CourtPoint(x: a.position.x, y: a.position.y + 2.75, z: a.position.z),
                    text: context.getString(R.string.minik_swish_team_alley_marker), selected: true))
            }
        }
        let now = gameTime()
        let me = actors.first(where: { $0.id == activeHumanActorId })
        if humanLobInAir, let me = me, me.shot == nil && abs(now - humanLobIdealJumpAt) <= AlleyOopRules.LATE_LIMIT_MS {
            if let a = worldActors.first(where: { $0.id == me.id }) {
                out.append(TripleShotWorldMarker(
                    position: CourtPoint(x: a.position.x, y: a.position.y + 2.75, z: a.position.z),
                    text: context.getString(R.string.minik_swish_team_jump_marker), selected: true))
            }
        }
        return out
    }

    /** Where a press would pass to, or null when the press keeps its old meaning (shot, finish, screen). */
    func passIntentAt(pointerId: Int, x: Float, y: Float) -> PassIntent? {
        if possession != Team.HUMAN || ballInFlight || looseBall || pendingShotActor != nil { return nil }
        guard let me = actors.first(where: { $0.id == activeHumanActorId }) else { return nil }
        if !me.hasBall || me.shot != nil || me.team != Team.HUMAN { return nil }
        let mates = actors.filter { $0.team == me.team && $0.id != me.id }
        if mates.isEmpty { return nil }
        // Kotlin `resources.displayMetrics.density`.
        let density = AResources.density
        let bodies = mates.map { bodyOffsetPx(actor: $0, x: x, y: y) }
        let offsets: [Float] = bodies.map { body in body.map { $0.first / density } ?? Float.greatestFiniteMagnitude }
        let own = bodyOffsetPx(actor: me, x: x, y: y).map { $0.first / density } ?? Float.greatestFiniteMagnitude
        let hoop = attackingHoop(team: me.team)
        let rim = gpuWorld.project(p: TripleShotWorldCoordinates.team(sourceX: hoop.footX, sourceY: hoop.footY,
                                                                      lift: TripleShotWorldCoordinates.RIM_HEIGHT))
        let toBasket = rim.map { khypot(x - $0.first, y - $0.second) / density } ?? Float.greatestFiniteMagnitude
        let index = TeamPassRules.passTarget(toTeammatesDp: offsets, toOwnPlayerDp: own, toBasketDp: toBasket)
        if index < 0 { return nil }
        guard let nearest = bodies[index]?.second else { return nil }
        let len = khypot(x - nearest.x, y - nearest.y)
        let dirX: Float = len > 0.5 ? (x - nearest.x) / len : 0
        let dirY: Float = len > 0.5 ? (y - nearest.y) / len : 0
        ALog.i(
            "TRIPLE_PASS",
            "press passTo=\(mates[index].id) offsetDp=\(fmt2(value: offsets[index])) ownDp=\(fmt2(value: own)) " +
                "basketDp=\(fmt2(value: toBasket))"
        )
        return PassIntent(pointerId: pointerId, teammateId: mates[index].id, offsetDp: offsets[index], dirX: dirX,
                          dirY: dirY)
    }

    /**
     * Screen distance (px) from a point to a player's drawn body - a capsule from the feet to the head, about a
     * shoulder wide - and the nearest point of the body's middle line. (The picture box itself is padded.)
     */
    func bodyOffsetPx(actor: Actor, x: Float, y: Float) -> (first: Float, second: APointF)? {
        let p = worldActor(actor: actor).position
        // Each character is drawn at its own height (game/PlayerSize), so is its body for taps.
        let size = PlayerSize.characterScale(characterId: actor.characterId)
        guard let feet = gpuWorld.project(p: p) else { return nil }
        guard let head = gpuWorld.project(p: CourtPoint(x: p.x, y: p.y + Self.BODY_HEIGHT_M * size, z: p.z)) else { return nil }
        guard let side = gpuWorld.project(p: CourtPoint(x: p.x + Self.BODY_HALF_WIDTH_M * size * TripleShotWorldMath.RIGHT_X,
                                                        y: p.y + Self.BODY_HEIGHT_M * size * 0.5,
                                                        z: p.z + Self.BODY_HALF_WIDTH_M * size * TripleShotWorldMath.RIGHT_Z))
        else { return nil }
        let midX: Float = (feet.first + head.first) * 0.5
        let midY: Float = (feet.second + head.second) * 0.5
        let halfWidth = khypot(side.first - midX, side.second - midY)
        let ax = head.first - feet.first
        let ay = head.second - feet.second
        let len2 = (ax * ax + ay * ay).coerceAtLeast(0.001)
        let along: Float = (x - feet.first) * ax + (y - feet.second) * ay
        let t = (along / len2).coerceIn(0, 1)
        let nx = feet.first + ax * t
        let ny = feet.second + ay * t
        return (first: (khypot(x - nx, y - ny) - halfWidth).coerceAtLeast(0), second: APointF(nx, ny))
    }

    /**
     * A floor displacement as the camera sees it, in metres: (to the screen's right, toward the camera). The 3D
     * camera looks at the court at an angle (TripleShotWorldMath.RIGHT_X/RIGHT_Z), so court x is not screen x.
     */
    func cameraDeltaM(dxM: Float, dzM: Float) -> (first: Float, second: Float) {
        return (first: dxM * TripleShotWorldMath.RIGHT_X + dzM * TripleShotWorldMath.RIGHT_Z,
                second: -dxM * TripleShotWorldMath.RIGHT_Z + dzM * TripleShotWorldMath.RIGHT_X)
    }

    func applyLook(actor: Actor, look: PassLookRules.Look) {
        switch look {
        case .LEFT: actor.facing = TripleShotPlayerRenderer.Facing.SIDE; actor.mirror = true
        case .RIGHT: actor.facing = TripleShotPlayerRenderer.Facing.SIDE; actor.mirror = false
        case .AWAY_FROM_CAMERA: actor.facing = TripleShotPlayerRenderer.Facing.BACK
        case .TOWARD_CAMERA: actor.facing = TripleShotPlayerRenderer.Facing.FRONT
        }
    }

    /** Faces [actor] at the point as seen by the camera (side pictures mirrored for the left). */
    func lookAtPoint(actor: Actor, targetX: Float, targetY: Float) {
        let (right, toward) = cameraDeltaM(dxM: TeamCourtMetres.metresX(sourceDx: targetX - actor.x),
                                           dzM: TeamCourtMetres.metresZ(sourceDy: targetY - actor.y))
        applyLook(actor: actor, look: PassLookRules.toward(passDx: right, passDy: toward))
    }

    func executePassIntent(intent: PassIntent) {
        pendingPassIntent = nil
        if pendingShotActor != nil || possession != Team.HUMAN || ballInFlight || looseBall { return }
        guard let from = currentBallHandler() else { return }
        if !from.controlled || from.team != Team.HUMAN || from.shot != nil { return }
        guard let to = actors.first(where: { $0.id == intent.teammateId && $0.team == from.team && $0.id != from.id })
        else { return }
        passBall(from: from, to: to, humanAim: intent)
    }

    /**
     * Where the passed ball leaves [from] (already in its passing picture): the picture's hands; for a no-look pass
     * the bottom of the hand on the receiver's side of the run / standing picture (game/PassRelease), so the ball
     * leaves that hand toward the receiver instead of rising to the far hands and flying back over the head.
     */
    func passReleaseWorld(from: Actor, toX: Float, toY: Float, noLook: Bool) -> CourtPoint {
        let world = worldActor(actor: from)
        let inFront = from.facing != TripleShotPlayerRenderer.Facing.BACK
        if !noLook { return gpuWorld.actorSocket(actor: world, inFront: inFront) }
        let target = TripleShotWorldCoordinates.team(sourceX: toX, sourceY: toY)
        let (passRight, _) = cameraDeltaM(dxM: target.x - world.position.x, dzM: target.z - world.position.z)
        // The same picture with the ball at the top of a bounce in that hand = the ball in the hand.
        var inHand = world
        inHand.state.motion = TripleShotPlayerRenderer.Motion.DRIBBLE
        inHand.state.dribblePhase01 = 0
        inHand.state.dribbleHandSign = PassRelease.throwingHandSign(passDx: passRight)
        inHand.state.crossoverProgress = 1
        ALog.i("TRIPLE_PASS", "release passer=\(from.id) noLook hand=\(passRight < 0 ? "left" : "right")")
        return gpuWorld.actorSocket(actor: inHand, inFront: inFront)
    }

    /**
     * The passer's picture (owner, 2026-12-01): in its own back half the passer faces the pass; in the front court a
     * pass against a sideways run keeps facing the run (a no-look fake). Side pictures face right; mirrored = left.
     */
    /** Returns true for a no-look pass (the picture faces away from the receiver). */
    @discardableResult
    func facePass(from: Actor, targetX: Float, targetY: Float, now: Int64) -> Bool {
        let (runX, runZ) = from.trail.velocity(now: now, staleMs: 600)
        let ownBackHalf = from.team == Team.HUMAN ? from.y > Self.FULL_COURT_CENTER_Y : from.y < Self.FULL_COURT_CENTER_Y
        // Left / right / up / down as the camera sees them (the court is drawn at an angle).
        let (passRight, passToward) = cameraDeltaM(dxM: TeamCourtMetres.metresX(sourceDx: targetX - from.x),
                                                   dzM: TeamCourtMetres.metresZ(sourceDy: targetY - from.y))
        let (runRight, runToward) = cameraDeltaM(dxM: runX, dzM: runZ)
        let look = PassLookRules.look(passDx: passRight, passDy: passToward, runVxMps: runRight, runVzMps: runToward,
                                      inOwnBackHalf: ownBackHalf)
        applyLook(actor: from, look: look)
        faceNow(actor: from, now: now)
        ALog.i(
            "TRIPLE_PASS",
            "look passer=\(from.id) look=\(look.name) ownHalf=\(ownBackHalf) runRight=\(fmt2(value: runRight)) " +
                "runToward=\(fmt2(value: runToward)) passRight=\(fmt2(value: passRight)) " +
                "passToward=\(fmt2(value: passToward))"
        )
        return PassRelease.isNoLook(look: look, passDx: passRight, passDy: passToward)
    }

    /** The receiver's catching skill (0..1) for an off-line ball. */
    func catching01(actor: Actor) -> Float {
        let sum: Float = actor.profile.ratings.ballHandling.toFloat() * 0.6 + actor.profile.ratings.agility.toFloat() * 0.4
        return (sum / 100).coerceIn(0, 1)
    }

    /**
     * One pass, the same model for the person and the computer (owner, 2026-12-01). The person's press offset from
     * the receiver ([humanAim]) or the computer's passing quality sets how far off line the ball goes; that line
     * decides who can intercept it, whether the receiver can reach it, and whether it goes out of bounds.
     */
    func passBall(from: Actor, to: Actor, humanAim: PassIntent? = nil) {
        if !from.hasBall || to.team != from.team || ballInFlight { return }
        let humanPass = from.controlled && practiceAction != nil
        let now = gameTime()
        let passing01 = passingSkillProxy(actor: from).coerceIn(0, 1)
        let tapOffsetDp = humanAim?.offsetDp ?? TeamPassRules.botTapOffsetDp(passing01: passing01, random01: random.nextFloat())
        // A teammate already running up for an alley-oop gets the lob to the rim, timed by this very pass.
        if to.id == alleyRunId, let alley = to.shot, alley.alleyOop && !alley.caught && !alley.released {
            launchAlleyLob(from: from, catcher: to, tapOffsetDp: tapOffsetDp, humanAim: humanAim)
            return
        }
        passFromId = from.id
        let aimErrorM = TeamPassRules.aimErrorM(tapOffsetDp: tapOffsetDp)
        // The ball goes off line toward where the person pressed (screen right = court x, screen down = court y),
        // or in a random direction for the computer.
        var errX: Float
        var errZ: Float
        if let humanAim = humanAim, abs(humanAim.dirX) + abs(humanAim.dirY) > 0.001 {
            // Screen right is the camera's right on the floor; screen down is toward the camera.
            errX = humanAim.dirX * TripleShotWorldMath.RIGHT_X - humanAim.dirY * TripleShotWorldMath.RIGHT_Z
            errZ = humanAim.dirX * TripleShotWorldMath.RIGHT_Z + humanAim.dirY * TripleShotWorldMath.RIGHT_X
        } else {
            // Kotlin `random.nextFloat() * 2f * Math.PI.toFloat()`.
            let angle: Float = random.nextFloat() * 2 * Float(Double.pi)
            errX = kcos(angle)
            errZ = ksin(angle)
        }
        let errLen = khypot(errX, errZ).coerceAtLeast(0.001)
        errX /= errLen
        errZ /= errLen
        // A computer teammate's pass to the person on the run leads them (half their run during the flight), so it
        // reaches the hands whether they keep running or stop.
        let (leadX, leadY) = personPassLead(from: from, to: to, now: now)
        let landX = to.x + leadX + TeamCourtMetres.sourceX(metresDx: errX * aimErrorM)
        let landY = to.y + leadY + TeamCourtMetres.sourceY(metresDz: errZ * aimErrorM)

        let gatherStart = heldBallSourceFor(actor: from)
        let gatherWorldStart = gpuWorld.actorSocket(actor: worldActor(actor: from),
                                                    inFront: from.facing != TripleShotPlayerRenderer.Facing.BACK)
        from.hasBall = false
        from.travelScale = 0
        let noLook = facePass(from: from, targetX: to.x, targetY: to.y, now: now)
        // A no-look pass is thrown on the run from the near hand; any other pass uses the two-hand passing picture.
        from.motion = noLook ? TripleShotPlayerRenderer.Motion.WALK : TripleShotPlayerRenderer.Motion.SHOT_MID
        from.actionLockUntil = now + 600
        let releaseWorld = passReleaseWorld(from: from, toX: to.x, toY: to.y, noLook: noLook)
        passReceiverId = to.id
        let startSource = heldBallSourceFor(actor: from)
        let receiverHands = heldBallSourceFor(actor: to)
        let receiverSocket = gpuWorld.actorSocket(actor: worldActor(actor: to),
                                                  inFront: to.facing != TripleShotPlayerRenderer.Facing.BACK)
        ballVisible = true
        ballInFlight = true
        ballFlightKind = BallFlightKind.PASS
        setBallSource(sourceX: startSource.x, sourceY: startSource.y)

        // Defenders near the ball's real path (floor metres) may take it; a sloppier pass is easier to steal.
        let (interceptor, interceptChance) = likeliestInterceptor(from: from, endXM: TeamCourtMetres.metresX(sourceDx: landX - from.x),
                                                                  endZM: TeamCourtMetres.metresZ(sourceDy: landY - from.y),
                                                                  aimErrorM: aimErrorM, passing01: passing01)
        let intercepted = interceptor != nil && random.nextFloat() < interceptChance
        let offLine = aimErrorM > 0.05 || leadX != 0 || leadY != 0
        passReceiverRuns = !intercepted && aimErrorM > 0.25 && !to.controlled
        passReactAt = now + 110 + TeamPassRules.RECEIVER_REACT_MS
        if passReceiverRuns {
            to.targetX = landX.coerceIn(Self.SOURCE_PLAY_MIN_X, Self.SOURCE_PLAY_MAX_X)
            to.targetY = landY.coerceIn(Self.SOURCE_PLAY_MIN_Y, Self.SOURCE_PLAY_MAX_Y)
            to.travelScale = 0.9
        }
        ALog.i(
            "TRIPLE_PASS",
            "throw from=\(from.id) to=\(to.id) human=\(humanAim != nil) tapDp=\(fmt2(value: tapOffsetDp)) " +
                "aimErrM=\(fmt2(value: aimErrorM)) passing=\(fmt2(value: passing01)) " +
                "interceptor=\(interceptor?.id ?? "null") interceptChance=\(fmt2(value: interceptChance)) " +
                "intercepted=\(intercepted)"
        )
        let catcher = interceptor
        let targetSource: APointF
        if intercepted, let catcher = catcher {
            targetSource = heldBallSourceFor(actor: catcher)
        } else {
            targetSource = APointF(receiverHands.x + (landX - to.x), receiverHands.y + (landY - to.y))
        }
        let worldEnd: CourtPoint? = !intercepted && offLine
            ? TripleShotWorldCoordinates.team(sourceX: landX, sourceY: landY, lift: receiverSocket.y) : nil
        let dx = targetSource.x - startSource.x
        let dy = targetSource.y - startSource.y
        let passDistanceSource = ksqrt(dx * dx + dy * dy)
        let duration = (245 + passDistanceSource * 0.21).toLong().coerceIn(245, 430)
        animateBallArcSource(start: gatherStart, end: startSource, durationMs: 110, apexSource: 0, cameraArcFollow01: 0,
                             worldStartOverride: gatherWorldStart, worldEndOverride: releaseWorld, onEnd: { [self] in
            animateBallArcSource(start: startSource, end: targetSource, durationMs: duration, apexSource: 38,
                                 cameraArcFollow01: 0.04, worldStartOverride: releaseWorld, worldEndOverride: worldEnd,
                                 onEnd: { [self] in
                ballInFlight = false
                ballFlightKind = BallFlightKind.NONE
                passReceiverRuns = false
                let keepPasser = passKeepsPasser && to.team == Team.HUMAN && from.controlled
                passKeepsPasser = false
                // Between two computer teammates during a give and go, the person keeps their own player
                // (GiveAndGoRules.PERSON_KEEPS_OWN_PLAYER; false = control jumps to whoever catches it).
                let botToBot = from.team == Team.HUMAN && !from.controlled && !to.controlled
                let keepControl = keepPasser || (botToBot && GiveAndGoRules.PERSON_KEEPS_OWN_PLAYER)
                if intercepted, let catcher = catcher {
                    passReceiverId = nil
                    giveBall(actor: catcher)
                    listener?.onStatus(message: context.getString(R.string.minik_swish_team_pass_intercepted),
                                       team: catcher.team)
                    return
                }
                let rawMissM = TeamCourtMetres.distance(sourceDx: to.x - landX, sourceDy: to.y - landY)
                // The person steps to a computer teammate's pass that arrives a little off their hands.
                let missM = to.controlled && !from.controlled ? GiveAndGoRules.personMissM(missM: rawMissM) : rawMissM
                let catchChance = TeamPassRules.catchChance(missM: missM, catching01: catching01(actor: to))
                let caught = random.nextFloat() < catchChance
                // Kotlin `landX !in MIN..MAX || landY !in MIN..MAX`.
                let outOfBounds = !(landX >= Self.SOURCE_PLAY_MIN_X && landX <= Self.SOURCE_PLAY_MAX_X) ||
                    !(landY >= Self.SOURCE_PLAY_MIN_Y && landY <= Self.SOURCE_PLAY_MAX_Y)
                ALog.i(
                    "TRIPLE_PASS",
                    "arrive to=\(to.id) missM=\(fmt2(value: missM)) catchChance=\(fmt2(value: catchChance)) " +
                        "caught=\(caught) outOfBounds=\(outOfBounds)"
                )
                if caught {
                    giveBall(actor: to, switchControl: !keepControl)
                    if keepPasser {
                        giveAndGoSince = gameTime()
                        ALog.i("TRIPLE_GIVEGO", "caught person keeps \(from.id); \(to.id) holds the ball")
                    } else if botToBot {
                        ALog.i("TRIPLE_GIVEGO", "botPass from=\(from.id) to=\(to.id) personKeeps=\(keepControl)")
                    }
                    if humanPass { practiceEvent(skill: BasketballSkill.PASS) }
                    passReceiverId = nil
                    // Pass-and-cut creates an actual return lane; it is not an automatic basket.
                    let caughtAt = gameTime()
                    if distanceToHoop(a: from) > 130 && random.nextFloat() < 0.65 {
                        beginCut(actor: from, now: caughtAt)
                        to.returnPassId = from.id
                        to.returnPassUntil = from.cutUntil + 700
                        ALog.i("TRIPLE_PLAY", "giveAndGo cutter=\(from.id) receiver=\(to.id)")
                    }
                    if to.team == Team.HUMAN && !keepControl { setControlled(id: to.id) }
                } else {
                    passReceiverId = nil
                    // Past or off the receiver's hands: the ball goes on along the pass into the rebound physics,
                    // which also decides whether it bounces out of bounds.
                    let dirXM = TeamCourtMetres.metresX(sourceDx: landX - from.x)
                    let dirZM = TeamCourtMetres.metresZ(sourceDy: landY - from.y)
                    let dirLen = khypot(dirXM, dirZM).coerceAtLeast(0.01)
                    let onMps = Self.MISSED_PASS_CARRY_MPS / TeamCourtMetres.METRES_PER_SOURCE_X
                    listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_pass_out), team: nil)
                    startLooseBallSource(sourceX: landX, sourceY: landY, vxSource: dirXM / dirLen * onMps,
                                         vySource: dirZM / dirLen * onMps)
                }
            })
        })
    }

    /**
     * The pass-steal rule of every pass in the team game (passBall and the throw-in): of the defenders near the ball's
     * path from [from] to ([endXM], [endZM]) floor metres from him, the one most likely to take it and that chance
     * (TeamPassRules.interceptionChance by his stealing, his distance to the path, the pass's [aimErrorM] and the
     * passer's [passing01], scaled by the defence level and TeamDefenseLevels.stealScale). (null, 0) when nobody can.
     * Kotlin `Pair<Actor?, Float>`.
     */
    func likeliestInterceptor(from: Actor, endXM: Float, endZM: Float, aimErrorM: Float,
                              passing01: Float) -> (first: Actor?, second: Float) {
        var interceptor: Actor? = nil
        var interceptChance: Float = 0
        if !practiceQuiet {
            for d in actors.filter({ $0.team != from.team }) {
                let lane = TeamPassRules.laneDistanceM(
                    pointXM: TeamCourtMetres.metresX(sourceDx: d.x - from.x),
                    pointZM: TeamCourtMetres.metresZ(sourceDy: d.y - from.y), endXM: endXM, endZM: endZM)
                let c = TeamPassRules.interceptionChance(defenderSkill01: interceptionChance(actor: d), laneM: lane,
                                                         aimErrorM: aimErrorM, passing01: passing01,
                                                         levelScale: defenseFor(defender: d).interceptionScale) *
                    TeamDefenseLevels.stealScale(defenderIsComputer: !d.controlled, ballIsComputers: !from.controlled)
                if c > interceptChance { interceptChance = c; interceptor = d }
            }
        }
        return (first: interceptor, second: interceptChance)
    }

    /** Lead of a computer teammate's pass to the running person, in source units (0 for every other pass). */
    func personPassLead(from: Actor, to: Actor, now: Int64) -> (first: Float, second: Float) {
        if !to.controlled || from.controlled || to.team != Team.HUMAN { return (first: 0, second: 0) }
        let (vx, vz) = to.trail.velocity(now: now)
        let dx = to.x - from.x
        let dy = to.y - from.y
        // The pass's gather and flight (passBall's own timing).
        let flightMsF: Float = 110 + (245 + ksqrt(dx * dx + dy * dy) * 0.21).coerceIn(245, 430)
        let flightS: Float = flightMsF / 1000
        var lx: Float = vx * flightS * Self.PERSON_PASS_LEAD_SHARE
        var lz: Float = vz * flightS * Self.PERSON_PASS_LEAD_SHARE
        let len = khypot(lx, lz)
        if len < 0.05 { return (first: 0, second: 0) }
        if len > Self.PERSON_PASS_MAX_LEAD_M {
            lx *= Self.PERSON_PASS_MAX_LEAD_M / len
            lz *= Self.PERSON_PASS_MAX_LEAD_M / len
        }
        return (first: TeamCourtMetres.sourceX(metresDx: lx), second: TeamCourtMetres.sourceY(metresDz: lz))
    }

    func commandScreen(screener: Actor, ballHandler: Actor) {
        if screener.team != ballHandler.team || screener.id == ballHandler.id { return }
        let now = gameTime()
        // One screen at a time (TeamOffBallRules.askedScreenWaits): while a screen is set and not over - a teammate's or
        // the pressed teammate's own - the person is told to ask again in a moment. A computer teammate still on his
        // way gives way to the one the person asked for.
        if TeamOffBallRules.askedScreenWaits(own: mateScreen(a: screener), mates: mateScreens(actor: screener), now: now) {
            requestedPracticeScreens.remove(screener.id)
            listener?.onStatus(message: context.getString(R.string.minik_swish_team_screen_wait), team: screener.team)
            return
        }
        for other in actors.filter({ $0.team == screener.team && $0.id != screener.id && !$0.hasBall && $0.screenTargetId != nil }) {
            yieldScreen(actor: other, reason: "command")
        }
        startScreenRun(actor: screener, targetId: ballHandler.id, now: now)
        listener?.onStatus(message: context.getString(R.string.minik_swish_team_screen_set), team: screener.team)
    }

    /** A teammate's screen for TeamOffBallRules (one screen at a time): on the way, or set and not over yet. */
    func mateScreen(a: Actor) -> TeamOffBallRules.MateScreen {
        return TeamOffBallRules.MateScreen(id: a.id,
                                           onTheWaySince: a.screenTargetId != nil ? a.screenStartedAt.coerceAtLeast(1) : 0,
                                           overAt: a.screenOverAt)
    }

    /** The screens of [actor]'s teammates without the ball (the ball handler screens nobody). */
    func mateScreens(actor: Actor) -> [TeamOffBallRules.MateScreen] {
        return actors.filter { $0.team == actor.team && $0.id != actor.id && !$0.hasBall }.map { mateScreen(a: $0) }
    }

    func startScreenRun(actor: Actor, targetId: String, now: Int64) {
        actor.screenTargetId = targetId
        actor.screenStartedAt = now
        actor.screenPlantedAt = 0
    }

    /**
     * A screener on the way stops and makes another off-ball move: a second screener (his next decision cannot screen
     * while the other one is busy), or one whose ball handler has passed (he may screen for the new one).
     */
    func yieldScreen(actor: Actor, reason: String) {
        ALog.i("TRIPLE_OFFBALL", "screen yield actor=\(actor.id) team=\(actor.team.name) reason=\(reason)")
        actor.screenTargetId = nil
        actor.screenPlantedAt = 0
        if offBallPlans[actor.id]?.move == TeamOffBallRules.Move.SCREEN { offBallPlans.removeValue(forKey: actor.id) }
    }

    /**
     * Debug: two players of the team with the ball on the way to a screen or in one at the same moment (must not happen).
     * Kotlin calls it under `BuildConfig.DEBUG` (aiRunnable): `#if DEBUG` there; `debugTwoScreens` is stored in part 1's
     * property block.
     */
    func debugCheckOneScreen(now: Int64) {
        guard let offense = possession else { return }
        let busy = actors.filter { $0.team == offense && !$0.hasBall && mateScreen(a: $0).busy(now: now) }
        let two = busy.count >= 2
        if two && !debugTwoScreens {
            ALog.i("TRIPLE_OFFBALL", "twoScreens team=\(offense.name) " +
                busy.map { "\($0.id):\($0.screenTargetId != nil ? "onTheWay" : "set")" }.joined(separator: " "))
        }
        debugTwoScreens = two
    }

    func tapHitsLiveBall(x: Float, y: Float, radiusDp: Float = 38) -> Bool {
        if !ballVisible { return false }
        if let ball = worldScene?.balls.first {
            let actor = worldScene?.actors.first(where: { $0.id == ball.owner })
            let position = actor != nil ? gpuWorld.actorSocket(actor: actor!, inFront: ball.inFront) : ball.position
            if let projected = gpuWorld.project(p: position) {
                let dx = x - projected.first; let dy = y - projected.second
                return dx * dx + dy * dy <= dp(v: radiusDp) * dp(v: radiusDp)
            }
        }
        let point: APointF
        if ballInFlight || looseBall {
            point = APointF(ballX, ballY)
        } else {
            guard let handler = currentBallHandler() else { return false }
            point = heldBallFor(actor: handler)
        }
        let dx = x - point.x
        let dy = y - point.y
        let radius = dp(v: radiusDp)
        return dx * dx + dy * dy <= radius * radius
    }

    func handleActorTap(actor: Actor) {
        // No passing out of a shot that has already started.
        if pendingShotActor != nil { return }
        if actor.team == Team.HUMAN {
            let handler = currentBallHandler()
            let me = actors.first(where: { $0.id == activeHumanActorId })
            // Off the ball (give and go): a tap on the teammate who holds the ball asks for it back at once.
            if possession == Team.HUMAN, let handler = handler, handler.id == actor.id && !handler.controlled &&
                handler.team == Team.HUMAN, let me = me, !me.hasBall && me.shot == nil && handler.shot == nil {
                ALog.i("TRIPLE_GIVEGO", "person asks \(handler.id) for the ball")
                passBall(from: handler, to: me)
                return
            }
            // Passes are made when the finger lifts (PassIntent), so a tap on a teammate is not passed twice.
            if possession == Team.OPPONENT {
                if actor.id != activeHumanActorId { practiceEvent(skill: BasketballSkill.SWITCH) }
                setControlled(id: actor.id)
                listener?.onStatus(message: context.getString(R.string.minik_swish_team_switch), team: Team.HUMAN)
            }
        }
    }

    func attemptHumanDefensiveAction() {
        guard let defender = actors.first(where: { $0.id == activeHumanActorId }) else { return }
        if defender.team != Team.HUMAN || possession == nil { return }
        // A second tap while already running to the ball just keeps the run going.
        if stealChaseTargetId != nil && !ballInFlight && currentBallHandler()?.team == Team.OPPONENT {
            stealChaseStartedAt = gameTime()
            ALog.i("TRIPLE_STEAL", "tap keeps the run going")
            return
        }
        let armBackInMs = TeamStealRules.RETRY_MS - (gameTime() - defender.lastStealAttempt)
        if armBackInMs > 0 {
            // The tap is not lost (owner 2026-12-04: "I tried to tap the ball, but couldn't"): the next reach comes as
            // soon as the arm is back, if this is still the same possession.
            ALog.i("TRIPLE_STEAL", "tap waits \(armBackInMs) ms for the arm")
            if !defensiveTapQueued {
                defensiveTapQueued = true
                let at = possessionStartedAt
                postAction(action: { [weak self] in
                    guard let self = self else { return }
                    self.defensiveTapQueued = false
                    if self.possession == Team.OPPONENT && self.possessionStartedAt == at { self.attemptHumanDefensiveAction() }
                }, delay: armBackInMs)
            }
            return
        }

        if ballInFlight && ballVisible && possession == Team.OPPONENT {
            let ground = TripleShotWorldCoordinates.team(sourceX: defender.x, sourceY: defender.y)
            let d = khypot(ground.x - premiumFlightBall.x, ground.z - premiumFlightBall.z)
            let p = viewPoint(actor: defender)
            defender.lastStealAttempt = gameTime()
            beginBlockJump(actor: defender, targetX: ballSourceX, targetY: ballSourceY)
            if d < 1.65 && premiumFlightBall.y < 3.8 {
                cancelBallAnimator()
                ballInFlight = false
                let vxDp: Float = ballX < p.x ? -95 : 95
                startLooseBall(x: ballX, y: ballY, vx: dp(v: vxDp), vy: dp(v: 90))
                listener?.onStatus(message: context.getString(R.string.minik_swish_team_ball_loose), team: nil)
            }
            return
        }

        guard let handler = currentBallHandler(), handler.team == Team.OPPONENT else {
            let current = currentBallHandler()
            ALog.i("TRIPLE_STEAL", "tap ignored: handler=\(current?.id ?? "null") possession=\(possession?.name ?? "null") " +
                "flight=\(ballInFlight) loose=\(looseBall)")
            return
        }
        if let shooting = handler.shot, !shooting.released {
            // A shooter on the way up can only be blocked, never stripped.
            defender.lastStealAttempt = gameTime()
            beginBlockJump(actor: defender, targetX: handler.x, targetY: handler.y)
            if floorDistance(a: defender, b: handler) <= 1.3 {
                // The defender's highest hand against where the shooter lets the ball go, and his Blocking (BlockRules).
                let atRim = shooting.plan.finish == TeamShotPlanner.Finish.LAYUP || shooting.plan.finish == TeamShotPlanner.Finish.DUNK
                let reach = BlockRules.reach01(shooterHeightM: handler.profile.ratings.heightM,
                                               shooterJumping: handler.profile.ratings.jumping,
                                               defenderHeightM: defender.profile.ratings.heightM,
                                               defenderJumping: defender.profile.ratings.jumping,
                                               jumpShare: atRim ? BlockRules.RIM_FINISH_JUMP_SHARE : BlockRules.JUMP_SHOT_JUMP_SHARE)
                let block = BlockRules.blockChance(reach01: reach, blocking: defender.profile.ratings.blocking)
                let blocked = random.nextFloat() < block
                ALog.i("TRIPLE_BLOCK", "tap defender=\(defender.characterId) shooter=\(handler.characterId) " +
                    "atRim=\(atRim) reach=\(fmt2(value: reach)) chance=\(fmt2(value: block)) blocked=\(blocked)")
                if blocked {
                    shooting.released = true
                    if pendingShotActor == handler.id { pendingShotActor = nil }
                    let start = heldBallSourceFor(actor: handler)
                    startLooseBallSource(sourceX: start.x, sourceY: start.y,
                                         vxSource: defender.x < handler.x ? 120 : -120, vySource: 130)
                    listener?.onStatus(message: context.getString(R.string.minik_swish_team_ball_loose), team: nil)
                }
            }
            return
        }
        let gap = floorDistance(a: defender, b: handler)
        if gap > TeamStealRules.REACH_M {
            // Too far to reach: run to the ball and reach as soon as it is in range (updateHumanStealChase).
            stealChaseTargetId = handler.id
            stealChaseStartedAt = gameTime()
            stealChaseStepAt = gameTime()
            ALog.i("TRIPLE_STEAL", "chase defender=\(defender.id) handler=\(handler.id) gapM=\(fmt2(value: gap))")
            listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_steal_chase), team: Team.HUMAN)
            return
        }
        performHumanSteal(defender: defender, handler: handler)
    }

    /** The controlled defender reaches for the ball: a short lunge, the reach picture and the unchanged odds. */
    func performHumanSteal(defender: Actor, handler: Actor) {
        let now = gameTime()
        cancelStealChase()
        // Lock the steal pose toward the ACTUAL ball handler before the committed action starts.
        // That prevents a front-facing steal sprite when the live ball is behind the defender.
        // Side pictures face right; mirrored they reach to the left (as the camera sees the two players).
        // Owner 2026-12-03 ("has to try"): the reach goes for the ball in the dribbling hand, not the body's middle.
        let ballSource = heldBallSourceFor(actor: handler)
        lookAtPoint(actor: defender, targetX: ballSource.x, targetY: handler.y)
        stealReachBallDx = cameraDeltaM(dxM: TeamCourtMetres.metresX(sourceDx: ballSource.x - defender.x),
                                        dzM: TeamCourtMetres.metresZ(sourceDy: handler.y - defender.y)).first
        defender.lastStealAttempt = now
        defender.motion = TripleShotPlayerRenderer.Motion.STEAL
        defender.actionLockUntil = now + 360
        faceNow(actor: defender, now: now)
        let gap = floorDistance(a: defender, b: handler)
        let lunge = TeamStealRules.lungeM(distanceM: gap)
        if lunge > 0.01 && gap > 0.01 {
            let dxM = TeamCourtMetres.metresX(sourceDx: handler.x - defender.x) / gap
            let dzM = TeamCourtMetres.metresZ(sourceDy: handler.y - defender.y) / gap
            stealLungeActorId = defender.id
            stealLungeStartedAt = now
            stealLungeFromX = defender.x
            stealLungeFromY = defender.y
            stealLungeToX = defender.x + TeamCourtMetres.sourceX(metresDx: dxM * lunge)
            stealLungeToY = defender.y + TeamCourtMetres.sourceY(metresDz: dzM * lunge)
        }
        listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_steal_attempt), team: Team.HUMAN)

        let chance = TeamStealRules.humanStealChance(stealing: defender.profile.ratings.stealing,
                                                     handlerBallHandling: handler.profile.ratings.ballHandling,
                                                     level: defenseLevel)
        let success = random.nextFloat() < chance
        ALog.i(
            "TRIPLE_STEAL",
            "reach defender=\(defender.id) handler=\(handler.id) gapM=\(fmt2(value: gap)) lungeM=\(fmt2(value: lunge)) " +
                "stealer=\(defender.characterId) holder=\(handler.characterId) level=\(defenseLevel.name) chance=\(fmt2(value: chance)) success=\(success)"
        )
        if success {
            // Let the reach frame actually appear before ownership changes. Instant giveBall()
            // made a successful steal look like teleportation.
            handler.actionLockUntil = max(handler.actionLockUntil, now + 190)
            postAction(action: { [self] in
                if handler.hasBall && possession == Team.OPPONENT {
                    handler.hasBall = false
                    giveBall(actor: defender)
                    practiceEvent(skill: BasketballSkill.STEAL)
                    listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_steal_success),
                                             team: defender.team)
                }
            }, delay: Self.STEAL_TRANSFER_DELAY_MS)
        } else {
            postAction(action: { [self] in
                if possession == Team.OPPONENT && handler.hasBall {
                    listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_steal_miss),
                                             team: Team.OPPONENT)
                }
            }, delay: 380)
        }
        // The reach picture stays up long enough to be seen (game/StealReach); the outcome above is unchanged.
        postAction(action: {
            if defender.motion == TripleShotPlayerRenderer.Motion.STEAL {
                defender.motion = defender.hasBall ? TripleShotPlayerRenderer.Motion.DRIBBLE
                    : TripleShotPlayerRenderer.Motion.IDLE
                defender.actionLockUntil = 0
            }
        }, delay: StealReach.POSE_MS)
    }

    /** Floor metres from the person's reaching defender to the ball, sideways (for the reach picture's mirror). */
    var stealReachBallDx: Float = 0

    func cancelStealChase() {
        stealChaseTargetId = nil
    }

    /**
     * After a tap on the ball from too far away the controlled defender runs to the handler at a person's top
     * speed and reaches as soon as the ball is in range. After a pass it keeps going for the ball (the new handler)
     * until the run's time is up. A swipe, a shot, a loose ball or a lost possession ends the run.
     */
    func updateHumanStealChase(now: Int64) {
        if stealChaseTargetId == nil { return }
        let defenderOrNil = actors.first(where: { $0.id == activeHumanActorId })
        let handlerOrNil = currentBallHandler()
        guard let defender = defenderOrNil, defender.team == Team.HUMAN, let handler = handlerOrNil,
              handler.team == Team.OPPONENT, possession == Team.OPPONENT, !looseBall else {
            cancelStealChase()
            return
        }
        if handler.id != stealChaseTargetId {
            ALog.i("TRIPLE_STEAL", "chase follows the ball to \(handler.id)")
            stealChaseTargetId = handler.id
        }
        if handler.shot != nil {
            // A shooter can only be blocked: that is a tap of its own, not part of the run.
            cancelStealChase()
            return
        }
        let gap = floorDistance(a: defender, b: handler)
        switch TeamStealRules.chaseStep(distanceM: gap, elapsedMs: now - stealChaseStartedAt) {
        case .REACH:
            if now - defender.lastStealAttempt >= TeamStealRules.RETRY_MS {
                performHumanSteal(defender: defender, handler: handler)
            }
            stealChaseStepAt = now
        case .GIVE_UP:
            cancelStealChase()
            ALog.i("TRIPLE_STEAL", "chase gaveUp defender=\(defender.id) gapM=\(fmt2(value: gap))")
            listener?.onActionStatus(message: context.getString(R.string.minik_swish_team_steal_gave_up),
                                     team: Team.HUMAN)
        case .RUN:
            let dt = ((now - stealChaseStepAt).toFloat() / 1000).coerceIn(0, 0.05)
            stealChaseStepAt = now
            if now < defender.actionLockUntil || defender.screenedUntil > now { return }
            let others = actors.filter { $0.id != defender.id && $0.id != handler.id }
            var obstacles = [Float](repeating: 0, count: others.count * 2)
            for (i, o) in others.enumerated() {
                obstacles[i * 2] = TeamCourtMetres.metresX(sourceDx: o.x - defender.x)
                obstacles[i * 2 + 1] = TeamCourtMetres.metresZ(sourceDy: o.y - defender.y)
            }
            let toX = TeamCourtMetres.metresX(sourceDx: handler.x - defender.x)
            let toZ = TeamCourtMetres.metresZ(sourceDy: handler.y - defender.y)
            let (dirX, dirZ) = TeamStealRules.runDirection(toTargetXM: toX, toTargetZM: toZ, obstaclesXZ: obstacles)
            let ahead = khypot(toX, toZ)
            let step = BasketballMovement.step(TeamCourtMetres.sourceX(metresDx: dirX * ahead),
                                               TeamCourtMetres.sourceY(metresDz: dirZ * ahead),
                                               defender.profile.ratings.speed, defender.profile.ratings.agility,
                                               TeamMovementRules.humanScale(boost01: defender.boost01), dt)
            defender.x += step.x
            defender.y += step.y
            defender.vx = step.x
            defender.vy = step.y
            let (stepRight, _) = cameraDeltaM(dxM: TeamCourtMetres.metresX(sourceDx: step.x),
                                              dzM: TeamCourtMetres.metresZ(sourceDy: step.y))
            if abs(stepRight) > 0.005 { defender.mirror = stepRight < 0 }
            clampActorToPlayableArea(actor: defender)
            resolveActorCollisions(moved: defender)
            clampActorToPlayableArea(actor: defender)
            if khypot(step.x * 0.014, step.y * 0.034) > 0.01 { defender.lastMeaningfulMovementAt = now }
            defender.motion = TripleShotPlayerRenderer.Motion.WALK
            defender.facing = basketballFacing(actor: defender, moveDx: defender.vx, moveDy: defender.vy)
            defender.trail.add(now: now, px: defender.x, py: defender.y)
        }
    }

    /** The short step of a reach toward the ball (bodies still never overlap). */
    func updateStealLunge(now: Int64) {
        guard let id = stealLungeActorId else { return }
        let found = actors.first(where: { $0.id == id })
        guard let actor = found, actor.shot == nil else { stealLungeActorId = nil; return }
        let p = ((now - stealLungeStartedAt).toFloat() / TeamStealRules.LUNGE_MS.toFloat()).coerceIn(0, 1)
        actor.x = stealLungeFromX + (stealLungeToX - stealLungeFromX) * p
        actor.y = stealLungeFromY + (stealLungeToY - stealLungeFromY) * p
        clampActorToPlayableArea(actor: actor)
        resolveActorCollisions(moved: actor)
        clampActorToPlayableArea(actor: actor)
        if p >= 1 { stealLungeActorId = nil }
    }

    func setControlled(id: String) {
        if id != activeHumanActorId { cancelStealChase() }
        activeHumanActorId = id
        for human in actors.filter({ $0.team == Team.HUMAN }) { human.controlled = human.id == id }
        if possession == Team.OPPONENT { notifyHumanGuidanceIfChanged(force: true) }
    }

    /**
     * The picture of a player who has the ball and is not shooting or passing: a dribble (a stationary dribble when
     * standing), or the two-hand hold after the dribble was ended (double-dribble rule) - never the hold otherwise.
     */
    func withBallMotion(actor: Actor) -> TripleShotPlayerRenderer.Motion {
        return dribbleHold.mayDribble(holderId: actor.id) ? TripleShotPlayerRenderer.Motion.DRIBBLE : Self.PICKED_UP_HOLD_MOTION
    }

    /** True (and the ball goes to the other team) when the person's player dribbles again after ending the dribble. */
    func personDoubleDribbled(actor: Actor) -> Bool {
        if !actor.hasBall || !DoubleDribbleRules.isViolation(holderId: actor.id, hold: dribbleHold) { return false }
        ALog.i("TRIPLE_PLAY", "doubleDribble actor=\(actor.id) team=\(actor.team.name)")
        // The English text and the Hebrew "double dribble!" text (written as escapes).
        turnover(team: actor.team, english: "Double dribble!",
                 hebrew: "\u{05D3}\u{05D0}\u{05D1}\u{05DC} \u{05D3}\u{05E8}\u{05D9}\u{05D1}\u{05DC}!")
        return true
    }

    func crossHands(actor: Actor, now: Int64) {
        if personDoubleDribbled(actor: actor) { return }
        actor.crossBehind = now &- actor.crossAt < 2200 && !actor.crossBehind
        actor.crossFrom = actor.dribbleHandSign; actor.dribbleHandSign = -actor.dribbleHandSign; actor.crossAt = now
        if actor.controlled {
            practiceEvent(skill: actor.crossBehind ? BasketballSkill.BEHIND_BACK : BasketballSkill.CROSSOVER)
        }
        ALog.i("TRIPLE_PLAY", "cross actor=\(actor.id) behind=\(actor.crossBehind)")
    }

    func trySpin(actor: Actor, direction: Int, now: Int64) {
        if now &- actor.spinAt < 400 || !actor.hasBall { return }
        if personDoubleDribbled(actor: actor) { return }
        actor.spinAt = now; actor.spinSign = direction
        let defender = primaryDefenderFor(offense: actor) ?? nearestDefender(actor: actor, maxSource: 1000)
        if actor.controlled { practiceEvent(skill: BasketballSkill.SPIN) }
        guard let defender = defender, !(floorDistance(a: actor, b: defender) > 2) else { return }
        let result = actor.spinSeries.attempt(now: now, defense: defender.profile.ratings.defense) { random.nextFloat() }
        if result.success {
            defender.screenedUntil = now + result.recoveryMs
            if result.fall { defender.fallenUntil = defender.screenedUntil }
        }
        ALog.i("TRIPLE_PLAY", "spin actor=\(actor.id) success=\(result.success) fall=\(result.fall) chance=\(javaString(result.chance))")
    }

    func moveControlledBy(dxPx: Float, dyPx: Float) {
        if actors.first(where: { $0.controlled }).map({ $0.screenedUntil > gameTime() }) == true { return }
        guard let actor = actors.first(where: { $0.id == activeHumanActorId }) else { return }
        let t = transform()

        /*
         * Human touch follows SCREEN distance first, then converts back to logical court space.
         * That matters in landscape because X/Y use different scales; capping a source-space vector
         * made vertical dribbles feel heavy while horizontal movement felt fast.
         */
        let now = gameTime()
        if now < actor.actionLockUntil { return }
        if personDoubleDribbled(actor: actor) { return }
        let dt = ((now - humanMoveAt).toFloat() / 1000).coerceIn(0, 0.05)
        humanMoveAt = now
        let foot = gpuWorld.project(p: TripleShotWorldCoordinates.team(sourceX: actor.x, sourceY: actor.y))
        let from = foot.flatMap { gpuWorld.screenGround(x: $0.first, y: $0.second) }
        let to = foot.flatMap { gpuWorld.screenGround(x: $0.first + dxPx, y: $0.second + dyPx) }
        let dx: Float
        let dy: Float
        if let from = from, let to = to {
            dx = (to.x - from.x) / 0.014
        } else {
            dx = dxPx / t.scaleX.coerceAtLeast(0.001)
        }
        if let from = from, let to = to {
            dy = (to.z - from.z) / 0.034
        } else {
            dy = dyPx / t.scaleY.coerceAtLeast(0.001)
        }
        let step = BasketballMovement.step(dx: dx, dy: dy, speed: actor.profile.ratings.speed,
                                           agility: actor.profile.ratings.agility,
                                           scale: TeamMovementRules.humanScale(boost01: actor.boost01),
                                           dtSeconds: dt)
        let beforeX = actor.x; let beforeY = actor.y
        actor.x += step.x
        actor.y += step.y
        actor.vx = step.x
        actor.vy = step.y
        let insideX = actor.x >= Self.SOURCE_PLAY_MIN_X && actor.x <= Self.SOURCE_PLAY_MAX_X
        let insideY = actor.y >= Self.SOURCE_PLAY_MIN_Y && actor.y <= Self.SOURCE_PLAY_MAX_Y
        if actor.hasBall && (!insideX || !insideY) {
            clampActorToPlayableArea(actor: actor)
            // Kotlin L2497: the English text and the Hebrew "out of the court" text (written as escapes).
            turnover(team: actor.team, english: "Out of bounds",
                     hebrew: "\u{05DE}\u{05D7}\u{05D5}\u{05E5} \u{05DC}\u{05DE}\u{05D2}\u{05E8}\u{05E9}")
            return
        }
        if khypot(step.x * 0.014, step.y * 0.034) > 0.025 { actor.lastMeaningfulMovementAt = now }
        actor.motion = actor.hasBall ? withBallMotion(actor: actor) : TripleShotPlayerRenderer.Motion.WALK
        actor.facing = basketballFacing(actor: actor, moveDx: actor.vx, moveDy: actor.vy)
        clampActorToPlayableArea(actor: actor)
        resolveActorCollisions(moved: actor)
        clampActorToPlayableArea(actor: actor)
        actor.trail.add(now: now, px: actor.x, py: actor.y)
        if actor.hasBall {
            // Kotlin `(dx * .014).toDouble()` with a Double literal: a Double multiplication, then Math.hypot.
            practiceEvent(skill: BasketballSkill.MOVE,
                          amount: hypot(Double(actor.x - beforeX) * 0.014, Double(actor.y - beforeY) * 0.034))
        }
        updateCamera()
        updateHeldBall()
        invalidate()
    }

    func stopControlledMovement() {
        guard let actor = actors.first(where: { $0.id == activeHumanActorId }) else { return }
        if actor.shot != nil { return }
        // Another tap while the person's blocker is in the air no longer turns him and ends the block picture before he
        // lands (game/BlockFacing; seen 2026-12-05: Buddy's side block became the standing picture mid-jump).
        if actor.motion == TripleShotPlayerRenderer.Motion.BLOCK && gameTime() < actor.jumpUntil { return }
        actor.vx = 0
        actor.vy = 0
        actor.facing = basketballFacing(actor: actor, moveDx: 0, moveDy: 0)
        if !shotHoldActive && !ballInFlight {
            actor.motion = actor.hasBall ? withBallMotion(actor: actor) : TripleShotPlayerRenderer.Motion.IDLE
        }
    }

    func updateActors(now: Int64) {
        if actors.isEmpty { return }

        // Shooters first: a ball due to leave the hand this frame must not wait for the AI below.
        updateShotMotions(now: now)
        updateStealLunge(now: now)
        updateAlleyOops(now: now)
        for actor in actors {
            updateJump(actor: actor, now: now)
            updateDribbleRhythm(actor: actor, now: now)
        }

        guard let liveTeam = possession else { return }
        if !ballInFlight && !looseBall {
            let handler = currentBallHandler()
            // A computer spin move now and then under pressure (about one every 6-8 seconds of close
            // guarding), not a spin every two seconds.
            if let handler = handler, !handler.controlled, handler.shot == nil, dribbleHold.mayDribble(holderId: handler.id),
               now &- handler.spinAt > 2600, now &- handler.possessionReceivedAt > 700 {
                let defender = primaryDefenderFor(offense: handler)
                if let defender = defender, floorDistance(a: handler, b: defender) < Float(1.75),
                   random.nextFloat() < Float(0.005) {
                    trySpin(actor: handler, direction: random.nextBoolean() ? 1 : -1, now: now)
                }
            }
        }
        if practiceAction == nil && possessionStartedAt > 0 {
            let delta: Int64 = lastLiveTick == 0 ? 0 : (now - lastLiveTick).coerceIn(0, 80)
            lastLiveTick = now
            listener?.onLiveTime(milliseconds: delta)
            if possession == nil { return }
            shotClockLeftMs = (Self.SHOT_CLOCK_MS - (now - possessionStartedAt)).coerceAtLeast(0)
            let seconds = ((shotClockLeftMs + 999) / 1000).toInt().coerceAtLeast(0)
            if seconds != lastClockSeconds { lastClockSeconds = seconds; listener?.onShotClock(seconds: seconds) }
            // A shot already on its way up beats the buzzer, like a ball already in the air.
            if seconds == 0 && ballFlightKind != BallFlightKind.SHOT && pendingShotActor == nil {
                // Kotlin L2556: "24 seconds - other team's ball" (U+2014 em dash) and its Hebrew text (escapes).
                turnover(team: liveTeam, english: "24 seconds \u{2014} other team's ball",
                         hebrew: "24 \u{05E9}\u{05E0}\u{05D9}\u{05D5}\u{05EA} \u{2014} \u{05D4}\u{05DB}\u{05D3}\u{05D5}\u{05E8} \u{05DC}\u{05E7}\u{05D1}\u{05D5}\u{05E6}\u{05D4} \u{05D4}\u{05E9}\u{05E0}\u{05D9}\u{05D9}\u{05D4}")
                return
            }
        }
        if shotHoldActive { updateShotMeter() }

        if looseBall {
            updateAiLooseBallChase(now: now)
            advancePlannedMovement(now: now)
            return
        }

        if !ballInFlight {
            updateHandlerTracking(now: now)
            if liveTeam == Team.OPPONENT { updateHumanStealChase(now: now) }
            if liveTeam == Team.OPPONENT { updateOpponentOffense(now: now) }
            if liveTeam == Team.HUMAN && !ballInFlight { updateHumanTeamBotHandler(now: now) }

            // A decision above can immediately start a pass/shot. Do not run a second ground step
            // after the ball has already left the handler.
            if !ballInFlight && !looseBall {
                updateOffBallAndDefense(now: now)
                updateCamera()
                updateHeldBall()
            }
        } else if ballFlightKind == BallFlightKind.SHOT {
            // Players should react to a shot while it is in the air rather than freezing until the
            // rebound is already loose.
            updateShotReboundAnticipation(now: now)
        }
        // Movement has its own clock. A 360ms tactical decision must not yield one 80ms step.
        // Existing cuts/defensive rotations continue while a pass is in flight.
        advancePlannedMovement(now: now)
        updateCamera()
        if !ballInFlight && !looseBall { updateHeldBall() }
    }

    func updateHandlerTracking(now: Int64) {
        guard let handler = currentBallHandler() else {
            trackedHandlerId = nil
            trackedHandlerSince = 0
            return
        }
        if trackedHandlerId != handler.id {
            trackedHandlerId = handler.id
            trackedHandlerSince = now
            handler.possessionReceivedAt = now
        }
    }

    /**
     * Team mode intentionally matches the mature 1v1 dribble rhythm (the Kotlin KDoc's "520ms" is stale:
     * the period constant is 740 ms) with a 46dp travel distance. The phase is actor-specific so six
     * players do not bounce in mechanical lockstep.
     */
    func updateDribbleRhythm(actor: Actor, now: Int64) {
        if !actor.hasBall {
            actor.dribbleBounce = 0
            return
        }

        // Owner 2026-12-03: the bounce rhythm follows the player's own running speed (game/DribbleClock), the computer's
        // players too. After a crossover, and when the ball is caught, the next bounce starts from the hand.
        let restartAt: Int64 = max(actor.crossAt &+ Self.CROSSOVER_MS, actor.possessionReceivedAt)
        actor.dribblePhase = actor.dribbleClock.update(nowMs: now, xM: TeamCourtMetres.metresX(sourceDx: actor.x),
                                                       zM: TeamCourtMetres.metresZ(sourceDy: actor.y), restartAtMs: restartAt)
        actor.dribbleBounce =
            abs(ksin(actor.dribblePhase * PI_F)) * Self.TEAM_DRIBBLE_AMPLITUDE_DP
        // Keep the chosen hand until a deliberate crossover; facing must not swap it every frame.
    }

    /**
     * Structured opponent offense. The important rule is patience: a bot does not need to finish a
     * possession at the first legal opportunity. It can hold, probe, use a screen, fake, pass and
     * reset. Exceptional open layups remain fast because real basketball should punish an empty rim.
     */
    func updateOpponentOffense(now: Int64) {
        if practiceQuiet { return }
        guard let handler = currentBallHandler() else { return }
        if handler.team != Team.OPPONENT { return }
        if now < handler.actionLockUntil { return }
        if now - handler.lastAiDecision < Self.TEAM_BALL_HANDLER_DECISION_MS { return }
        handler.lastAiDecision = now

        if handler.shot != nil || pendingShotActor != nil { return }
        // A teammate is up for an alley-oop and this passer means to throw it: hold the ball for the lob.
        if alleyRunId != nil && alleyBotThrows && !alleyLobThrown { return }

        let possessionAge = (now - possessionStartedAt).coerceAtLeast(0)
        let handlerAge = (now - trackedHandlerSince).coerceAtLeast(0)
        let defender = primaryDefenderFor(offense: handler) ?? nearestDefender(actor: handler, maxSource: 1000)
        let defenderDistance: Float = defender.map { distance(a: handler, b: $0) } ?? 999
        let ownShotQuality = aiShotQuality(actor: handler)
        let distHoop = distanceToHoop(a: handler)
        // Shot rules use real floor metres and the painted 3-point line (source units stretch in depth).
        let distM = metresToHoop(actor: handler)
        let lineM = threeLineM(actor: handler)
        let clockLeft = aiClockSecondsLeft()

        // The shot or game clock is about to run out: any shot is better than none.
        if let clockLeft = clockLeft, clockLeft <= AiShotPolicy.LAST_SECONDS && possessionAge >= 600 {
            startAiShot(actor: handler, percent: (ownShotQuality * 100).toInt().coerceIn(12, 94), reason: "clock")
            return
        }
        // Free, very close and going to the rim: dunk now (owner, 2026-12-01).
        if aiWantsDunk(handler: handler, now: now) {
            startAiShot(actor: handler, percent: aiRimFinishPercent(handler: handler), closeFinish: true, reason: "dunk")
            return
        }
        // Caught after an off-ball move: the shot that fits where the player went (TeamOffBallRules.catchShot).
        if maybeCatchAndShoot(handler: handler, now: now) { return }
        // Caught open and in range: a good shooter may take it now, early in the clock (OpenShotRules).
        if maybeOpenCatchJumper(handler: handler, now: now) { return }
        let passSkill = passingSkillProxy(actor: handler)
        let baseDriveEdge = driveAdvantage(attacker: handler, defender: defender)
        let screenedBonus: Float = (defender.map { $0.screenedUntil > now } == true) ? 0.22 : 0
        let driveEdge = (baseDriveEdge + screenedBonus).coerceIn(-0.35, 0.48)

        let mates = actors.filter { $0.team == handler.team && $0.id != handler.id }
        let bestPass: (first: Actor, second: Float)? =
            mates
                .map { mate -> (first: Actor, second: Float) in
                    let cutBonus: Float = mate.cutUntil > now ? 0.20 : 0
                    let movementBonus: Float =
                        (mate.screenTargetId == nil && distanceToHoop(a: mate) + 45 < distHoop) ? 0.055 : 0
                    let score: Float = aiPassScore(from: handler, to: mate) + cutBonus + movementBonus
                    return (first: mate, second: score.coerceAtMost(1.15))
                }
                .kMaxBy { $0.second }

        // Ended the dribble (pump fake): pass, shoot or pivot - never dribble again (owner 2026-12-02).
        if !dribbleHold.mayDribble(holderId: handler.id) {
            let heldMs = now - dribbleHold.pickedUpAt
            let mate = bestPass?.first
            let lane: Float? = mate.map { passLaneSafety(from: handler, to: $0) }
            let choice = DoubleDribbleRules.choice(heldMs: heldMs, laneSafety: lane, passScore: bestPass?.second ?? 0,
                                                   shotQuality: ownShotQuality)
            if choice != DoubleDribbleRules.Choice.HOLD {
                let laneText = lane.map { fmt2(value: $0) } ?? "null"
                ALog.i("TRIPLE_PLAY", "pickedUp actor=\(handler.id) heldMs=\(heldMs) choice=\(choice.name) lane=\(laneText) " +
                    "pass=\(fmt2(value: bestPass?.second ?? 0)) shot=\(fmt2(value: ownShotQuality))")
            }
            switch choice {
            case .PASS: if let mate = mate { passBall(from: handler, to: mate) }
            case .SHOOT:
                startAiShot(actor: handler, percent: (ownShotQuality * 100).toInt().coerceIn(12, 94), reason: "pickedUp")
            case .HOLD: break
            }
            return
        }

        let returnRunner = mates.first(where: { $0.id == handler.returnPassId })
        if let returnRunner = returnRunner, now < handler.returnPassUntil && returnRunner.cutUntil > now {
            let runnerDistance = distanceToHoop(a: returnRunner)
            // A called give-and-go allows a contested but usable return lane; passBall still
            // applies interception. Requiring a completely unguarded lane prevented every return.
            if handlerAge >= 320 && passLaneSafety(from: handler, to: returnRunner) > 0.42 &&
                runnerDistance + 10 < distHoop {
                handler.returnPassId = nil
                ALog.i("TRIPLE_PLAY", "giveAndGoReturn from=\(handler.id) to=\(returnRunner.id)")
                passBall(from: handler, to: returnRunner)
                return
            }
            // Briefly probe sideways while the cutter runs. Never delay an open close finish,
            // freeze a pressured handler, or keep waiting after this play's short setup window.
            if handlerAge < 1700 && distHoop > 165 && defenderDistance > 85 {
                let side: Float = handler.x < returnRunner.x ? -1 : 1
                moveAiToward(actor: handler, tx: handler.x + side * 30, ty: handler.y, speedScale: 0.40)
                return
            }
        }
        let pressured = defenderDistance < 128

        // Screens for the ball come from the off-ball decisions (TeamOffBallRules, owner 2026-12-02: the computer
        // team's players without the ball move like the person's teammates), not from an extra call here.

        /*
         * Continuous possession flow. EVERY receiver gets the same clock from giveBall(), so a wing
         * or interior cannot become a terminal state after the PG's first pass. By ~2 seconds a
         * guarded/distant handler must move the possession toward a better option; by the absolute
         * stall deadline it must pass OR make a decisive drive.
         */
        if let bestPass = bestPass, handlerAge >= Self.TEAM_FORCED_BALL_MOVEMENT_MS {
            let mate = bestPass.first
            let passScore = bestPass.second
            let laneSafety = passLaneSafety(from: handler, to: mate)
            let mateDefenderDistance: Float = nearestDefender(actor: mate, maxSource: 1000).map { distance(a: mate, b: $0) } ?? 999
            let clearlyMoreOpen = mateDefenderDistance > defenderDistance + 28
            let meaningfullyCloser = distanceToHoop(a: mate) + 55 < distHoop
            let activeCutter = mate.cutUntil > now
            let poorOrDistantLook = distHoop > 250 || pressured || ownShotQuality < 0.67
            if laneSafety > 0.24 &&
                poorOrDistantLook &&
                (activeCutter || clearlyMoreOpen || meaningfullyCloser || passScore >= ownShotQuality - 0.08) {
                passBall(from: handler, to: mate)
                return
            }
        }

        if handlerAge >= Self.TEAM_ABSOLUTE_STALL_MS {
            let safestReceiver =
                mates
                    .map { mate -> (first: Actor, second: Float, third: Float) in
                        let safety = passLaneSafety(from: handler, to: mate)
                        let cutBonus: Float = mate.cutUntil > now ? 0.22 : 0
                        let value: Float = aiPassScore(from: handler, to: mate) + cutBonus + safety * 0.24
                        return (first: mate, second: safety, third: value)
                    }
                    .filter { $0.second > 0.14 }
                    .kMaxBy { $0.third }

            if let safestReceiver = safestReceiver {
                passBall(from: handler, to: safestReceiver.first)
                return
            }

            // Both lanes are genuinely crowded: do not stand still. Attack a shoulder and force the
            // defense to move, which will open the next pass/shot decision on the following ticks.
            if distHoop > 135 {
                let hoop = attackingHoop(team: handler.team)
                let dx = hoop.footX - handler.x
                let dy = hoop.footY - handler.y
                let len = ksqrt(dx * dx + dy * dy).coerceAtLeast(1)
                let side: Float = (defender == nil || handler.x <= defender!.x) ? -1 : 1
                let driveX: Float = handler.x + dx / len * 145 + side * 42
                let driveY: Float = handler.y + dy / len * 155
                let driveTarget = applyTeammateSpacing(actor: handler, target: APointF(driveX, driveY))
                moveAiToward(actor: handler, tx: driveTarget.x, ty: driveTarget.y, speedScale: 1.03)
                return
            }
        }

        let ratings = handler.profile.ratings
        var insideSum: Float = ratings.inside.toFloat() * 0.38
        insideSum = insideSum + ratings.dunking.toFloat() * 0.18
        insideSum = insideSum + ratings.jumping.toFloat() * 0.12
        insideSum = insideSum + ratings.strength.toFloat() * 0.12
        insideSum = insideSum + ratings.sizeRating.toFloat() * 0.08
        insideSum = insideSum + ratings.offense.toFloat() * 0.12
        let insidePower: Float = insideSum / 100

        let recentRebound = now - handler.lastReboundClaimAt <= Self.TEAM_REBOUND_PUTBACK_WINDOW_MS
        let openCloseFinish =
            distM < Self.AI_CLOSE_FINISH_M &&
            (defenderDistance > 94 || driveEdge > 0.18) &&
            insidePower > 0.48
        if openCloseFinish &&
            (recentRebound || possessionAge >= Self.TEAM_MIN_FAST_FINISH_MS || handlerAge >= 900) {
            startAiShot(actor: handler, percent: aiRimFinishPercent(handler: handler), closeFinish: true, reason: "rim")
            return
        }

        // Offensive rebound with no real put-back: get the ball back out and rebuild the shape.
        // This is what stops all three attackers from living under the rim after one miss.
        if recentRebound && !openCloseFinish && handlerAge >= 620 && handler.role != TeamRole.POINT_GUARD {
            let pg = mates.first(where: { $0.role == TeamRole.POINT_GUARD })
            if let pg = pg, passLaneSafety(from: handler, to: pg) > 0.38 {
                passBall(from: handler, to: pg)
                return
            }
        }

        // A wing/interior who has held the ball too long normally resets to the PG instead of
        // forcing a bad shot. High passing skill reaches this reset earlier.
        if handler.role != TeamRole.POINT_GUARD && handlerAge >= Self.TEAM_STUCK_HANDLER_MS {
            let pg = mates.first(where: { $0.role == TeamRole.POINT_GUARD })
            if let pg = pg, passLaneSafety(from: handler, to: pg) > 0.46 {
                passBall(from: handler, to: pg)
                return
            }
        }

        // Passes are allowed before shots. A gifted passer processes the floor faster; a scorer with
        // weaker passing can hold the dribble and work for a better look.
        if let bestPass = bestPass, handlerAge >= Self.TEAM_MIN_PASS_HOLD_MS {
            let mate = bestPass.first
            let passScore = bestPass.second
            let laneSafety = passLaneSafety(from: handler, to: mate)
            let requiredEdge: Float = 0.13 - passSkill * 0.07
            let quickPassBoost = ((passSkill - 0.62) * 0.32).coerceAtLeast(0)
            let passChance: Float = 0.24 + passScore * 0.34 + quickPassBoost
            if laneSafety > 0.43 &&
                passScore > ownShotQuality + requiredEdge &&
                random.nextFloat() < passChance.coerceIn(0.20, 0.74) {
                passBall(from: handler, to: mate)
                return
            }
        }

        // A visible pump fake is useful only when a defender is close enough to react. This is not a
        // hidden RNG make/miss modifier: the fake simply buys a brief movement/reaction window.
        if handlerAge >= 1500 &&
            defender != nil &&
            (defenderDistance >= 78 && defenderDistance <= 148) &&
            ownShotQuality >= 0.48 &&
            random.nextFloat() < 0.10 + handler.profile.ratings.offense.toFloat() / 100 * 0.10 {
            startAiPumpFake(handler: handler, defender: defender!, now: now)
            return
        }

        let beyondLine = AiShotPolicy.isThree(distanceM: distM, threeLineM: lineM)
        let zoneRating = self.zoneRating(actor: handler)
        let roleShotAdjustment: Float
        switch handler.role {
        case .POINT_GUARD: roleShotAdjustment = beyondLine ? -0.025 : 0.015
        case .WING: roleShotAdjustment = beyondLine ? -0.045 : 0
        case .INTERIOR: roleShotAdjustment = (beyondLine && zoneRating < 76) ? 0.12 : -0.015
        }
        let thresholdBase: Float
        if beyondLine {
            thresholdBase = 0.68
        } else if distM > TeamCourtMetres.INSIDE_RANGE_M {
            thresholdBase = 0.63
        } else {
            thresholdBase = 0.59
        }
        let shotThreshold = thresholdBase + roleShotAdjustment
        let eliteImmediateLook = ownShotQuality >= 0.88 && defenderDistance > 150 && handlerAge >= 1700
        let normalShotClockReached = possessionAge >= Self.TEAM_MIN_NORMAL_SHOT_MS && handlerAge >= 1250
        // Owner (2026-11-30): get as close to the basket as possible. A jumper is fine close in, from mid-range
        // when free, or a free three at most AiShotPolicy.MAX_BEYOND_LINE_M behind the painted line by a good
        // 3-point shooter. Anything further is a drive or a pass instead.
        let maySettle = AiShotPolicy.maySettleForJumper(
            distanceM: distM, threeLineM: lineM, threePointRating: handler.profile.ratings.threePoint,
            midRangeRating: handler.profile.ratings.midRange,
            open01: 1 - contest01(shooter: handler), clockSecondsLeft: clockLeft
        )
        let shotRollLimit: Float = (0.18 + ownShotQuality * 0.40).coerceAtMost(0.62)
        if maySettle &&
            (normalShotClockReached || eliteImmediateLook) &&
            ownShotQuality >= shotThreshold &&
            defenderDistance > 105 &&
            random.nextFloat() < shotRollLimit {
            startAiShot(actor: handler, percent: (ownShotQuality * 100).toInt().coerceIn(20, 94), reason: "jumper")
            return
        }

        // Before the attack matures, keep the shape: PG probes outside, wing works from the corner,
        // interior oscillates between weak-side spacing and a short seal. Later, a real driving edge
        // can override that structure.
        let home = roleHomeSpot(team: handler.team, role: handler.role, attacking: true)
        // Out of shooting range the possession must come closer: after a few seconds the handler attacks the
        // basket even without a clear edge, instead of passing around the perimeter until the clock runs out.
        let outOfRange = distM > lineM + AiShotPolicy.MAX_BEYOND_LINE_M
        let canAttackGap =
            handlerAge >= Self.TEAM_MIN_DRIVE_HOLD_MS &&
            (((driveEdge > 0.04 || defenderDistance > 150) &&
                handler.profile.ratings.offense + handler.profile.ratings.agility >= 105) ||
                (outOfRange && possessionAge >= Self.AI_OUT_OF_RANGE_DRIVE_MS))

        if !canAttackGap || possessionAge < Self.TEAM_EARLY_ACTION_GRACE_MS {
            let probeSign: Float = ((now / 1300 &+ Int64(handler.id.javaHashCode)) % 2 == 0) ? -1 : 1
            let probeX: Float = home.x + probeSign * (18 + handler.profile.ratings.agility.toFloat() * 0.12)
            let probeY: Float = home.y - (handler.role == TeamRole.INTERIOR ? 28 : 8)
            let target = applyTeammateSpacing(actor: handler, target: APointF(probeX, probeY))
            moveAiToward(actor: handler, tx: target.x, ty: target.y, speedScale: 0.66)
            return
        }

        let driveHoop = attackingHoop(team: handler.team)
        let dx = driveHoop.footX - handler.x
        let dy = driveHoop.footY - handler.y
        let len = ksqrt(dx * dx + dy * dy).coerceAtLeast(1)
        let lateAggression = ((possessionAge - 8000).toFloat() / 9000).coerceIn(0, 0.28)
        let attackBiasRaw: Float = 0.70 + driveEdge * 0.30 + lateAggression
        let attackBias = attackBiasRaw.coerceIn(0.58, 1.12)
        let lateralSign: Float
        if defender == nil {
            lateralSign = handler.x < driveHoop.footX ? -1 : 1
        } else if handler.x < defender!.x {
            lateralSign = -1
        } else {
            lateralSign = 1
        }
        let lateralStrength: Float =
            defenderDistance < 175 ? 0.24 + handler.profile.ratings.agility.toFloat() / 100 * 0.50 : 0.08
        let roleDrive: Float
        switch handler.role {
        case .POINT_GUARD: roleDrive = 0.88
        case .WING: roleDrive = 0.96
        case .INTERIOR: roleDrive = 1.08
        }
        let forwardX: Float = dx / len * 105 * attackBias * roleDrive
        let targetX: Float = handler.x + forwardX + lateralSign * 80 * lateralStrength
        let targetY: Float = handler.y + dy / len * 115 * attackBias * roleDrive
        let target = applyTeammateSpacing(actor: handler, target: APointF(targetX, targetY))
        moveAiToward(actor: handler, tx: target.x, ty: target.y, speedScale: 0.82 + driveEdge * 0.16)
    }

    /** Seconds left on the shot clock, or on the league game clock when that is lower. Null in practice. */
    func aiClockSecondsLeft() -> Float? {
        if practiceAction != nil || possessionStartedAt == 0 { return nil }
        let shotClock = shotClockLeftMs.toFloat() / 1000
        return gameClockLeftSeconds.map { kmin($0, shotClock) } ?? shotClock
    }

    /** A computer shot: the same steps, jump and drift as the player's, released at the top by itself. */
    func startAiShot(actor: Actor, percent: Int, closeFinish: Bool = false, reason: String) {
        let plan = planShot(actor: actor, now: gameTime(), closeFinish: closeFinish)
        let rimFinish = plan.finish == TeamShotPlanner.Finish.DUNK || plan.finish == TeamShotPlanner.Finish.LAYUP
        // A finish at the rim: the free rim chance, then the shared contest rule (RimFinishRules).
        let base = rimFinish ? aiRimFinishPercent(handler: actor) : percent
        let raw: Int
        switch plan.finish {
        case .DUNK: raw = base + 6
        case .FADEAWAY: raw = base - 6
        case .DRIFT: raw = base - 4
        default: raw = base
        }
        let free = raw.coerceIn(5, 96)
        let adjusted = rimFinish
            ? contestedRimPercent(finisher: actor, freePercent: free.toFloat()).toInt().coerceIn(5, 96) : free
        let distM = metresToHoop(actor: actor)
        let lineM = threeLineM(actor: actor)
        let gameClockText = gameClockLeftSeconds.map { fmt2(value: $0) } ?? "null"
        let rimContestText = rimFinish ? fmt2(value: rimFinishContest01(finisher: actor)) : "-"
        ALog.i(
            "TRIPLE_AI_SHOT",
            "actor=\(actor.id) team=\(actor.team.name) reason=\(reason) finish=\(plan.finish.name) " +
                "contest=\(fmt2(value: contest01(shooter: actor))) " +
                "rimContest=\(rimContestText) free=\(free) distM=\(fmt2(value: distM)) " +
                "lineM=\(fmt2(value: lineM)) beyondLineM=\(fmt2(value: distM - lineM)) percent=\(adjusted) " +
                "shotClock=\(fmt2(value: shotClockLeftMs.toFloat() / 1000)) gameClock=\(gameClockText)"
        )
        _ = startShot(actor: actor, plan: plan, aiPercent: adjusted)
    }

    /// Kotlin `String.format(java.util.Locale.US, "%.2f", value)` (the log number format).
    func fmt2(value: Float) -> String { return AFormat.format(ALocale.US, "%.2f", value) }
}

/// Kotlin `Listener` default bodies (`= Unit`, and `onActionStatus` = `onStatus`) and the `team = null` default
/// arguments of `onStatus` / `onActionStatus`.
extension TripleShotTeamCourtView.Listener {
    func onHighlight(team: TripleShotTeamCourtView.Team, event: TrumpetCadence.Event) {}

    func onStatus(message: String) {
        onStatus(message: message, team: nil)
    }

    /// Kotlin `fun onActionStatus(message: String, team: Team? = null) = onStatus(message, team)`.
    func onActionStatus(message: String, team: TripleShotTeamCourtView.Team?) {
        onStatus(message: message, team: team)
    }

    func onActionStatus(message: String) {
        onActionStatus(message: message, team: nil)
    }

    func onHumanGuidanceChanged(guidance: TripleShotTeamCourtView.HumanGuidance) {}
    func onShotClock(seconds: Int) {}
    func onLiveTime(milliseconds: Int64) {}
    func onShotMeter(progress01: Float, perfectStart01: Float, perfectEnd01: Float, visible: Bool) {}
    func onShotReleased(percent: Int, timing: ShotRelease.Timing?, finish: TeamShotPlanner.Finish) {}
    func onShotFeedbackCleared() {}
}
