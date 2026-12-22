// TripleShotCourtView+Part2.swift
//
// Port of android view/TripleShotCourtView.kt (Android 26e145b) lines 3288-6644 (3138-6487 at 890dd28 and 4ca74e4, 3138-6456 at 35474fa, 3131-6364 at b0a04a9 and 111205e, 2834-5927 at 6b21d6b, 2771-5806 at fea74ed, 2779-5770 at 8720cf8,
// 2775-5766 at 2ba5512, 2752-5740 at 69f01a4, 2746-5725 at 8cbb29e; the MARK line numbers below are f5bc7f9 numbers, 3 lower than 8cbb29e's) (spec 09-court2). 2ba5512
// (856864a): a crossover and a spin start the person's hand switch through the floor (humanSwitchHands). 26e145b (0a6af6d, game/OneOnOneTakeBack): a scored
// dunk's ball falls on as the dead ball (oneOnOneDeadBall), a ball out of bounds rolls on as the dead ball
// (resolveOneOnOneDeadBall), and a new loose ball clears it (startOneOnOneLooseBall). 69f01a4 (a3f8ec2, 7dcf388): the dunk's
// net swish and rim sounds, a loose ball that moves with ReboundPhysics against the solid 1-on-1 basket, and a bot that
// runs to where the ball will first be low enough to take (TripleShotLooseBall.interceptPoint). The local 1v1
// action, AI and contact layer (contested jumpers, drive finishes, pump fakes, crossovers, hesitations, spins, shot
// escapes, the floor-metre shot plans (jump shots, layups, fadeaways) and the world-space dunk of both players,
// defender positioning by defender level, body collisions, box-out, steals, blocks, loose ball, rebounds), the
// local-bot / Shooting Challenge turn helpers, and the human and bot shot launchers (animateBotShot, setStation,
// animateShot). 890dd28: a 1-on-1 block, the person's and the computer's alike, is decided at the blocker's raised hand
// from his height, jump and Blocking (game/BlockHand: oneOnOneBlockHandWorld, oneOnOneBlockTouchWorldM,
// oneOnOneJumpProgress01), no longer at the old block picture's ball point (35474fa's releaseSocket with blockDecision,
// 521cb6c) nor with oneOnOneBlockReach01 / BlockRules.handRadiusScale (both gone); the TRIPLE_BLOCK log says the floor gap,
// the hand's top and its touch radius, and each 1-on-1 release (logOneOnOneRelease, debug builds). 35474fa: the drawn
// ball meets the drawn raised hand (blockContact, blockDrawingClockS, blockDrawn, lookAheadForBlock;
// game/BlockBallDrawing, 0497a72), and a new shot resets its block drawing.
// fea74ed: the dunk's body stays in front of the ring and the ball rises in front of the rim, over it, then is pushed
// across and down (game/DunkPath feetAtContact / takeOffShift / plan / glide01 / push01, 6a25958, c46650b); a dunk
// pulls the net through NetReaction (33e7e87); a steal knocks the ball toward the stealer's side in court metres
// (game/StealKnock) and the player who lost the dribble may take it back only after StealKnock's delay
// (oneOnOneLooseBallStealerHuman, oneOnOneLastLooseBallStealerHuman, logOneOnOneLooseBall; 524804f).
// 6b21d6b: a dunk needs the hand over the rim from the take-off with the player's real height and jump
// (oneOnOneCanDunkFrom, game/DunkReach; the person's planned dunk falls back to the plan without it; 30884dd); every
// steal hand is a Stealing-75 hand and whether it takes the ball is Stealing against Ball handling (StealOdds,
// ONE_ON_ONE_STEAL_HAND_SKILL01; d01feaf); reaches for the ball and blocks grow with the real height (PlayerBody.forHeight,
// oneOnOneBlockReach01 and BlockRules.handRadiusScale; d01feaf, fe5d8f1; replaced by game/BlockHand in 890dd28); the jump scale is PlayerBody.jumpScale; the
// person's steal lunges toward the drawn ball for StealReach.POSE_MS (oneOnOneHumanStealVisualOffset, 2720e9a).
// b0a04a9: a defensive tap in 1-on-1 reaches at once or runs for the ball and reaches as soon as it is close enough
// (oneOnOneHumanStealTap, stepOneOnOneStealChase, cancelOneOnOneStealChase), every tap gets an OneOnOneStealEvent for
// the status line (7bcead3, 4d89240); both players' reaches are judged on the floor in world metres
// (oneOnOneHumanStealGeometry / oneOnOneBotStealGeometry, game/StealReach: the arm by real height, shorter around the
// dribbler's body, no steal of a ball above the defender's head) and take the ball by the level's share
// (StealOdds.personReachChance / computerReachChance; 780eaf2, c8a39a6, 08c9a0d); the computer defender steps in to a
// ball just beyond its hand (ONE_ON_ONE_BOT_STEP_IN_M, b6e485e); the screen-measured hand points are removed (47f3fee);
// body contact keeps the feet apart in floor metres by PlayerBody.contactRadiusM (separateOneOnOneBodies, c7c30ae); a
// bot sent to its own answer spot stays there (botOnItsAnswerSpot) and a placed bot steps off the answer spots.
//
// Rules (DESIGN 2.9 / 2.10): this file is an extension only. Every stored property lives in part 1
// (TripleShotCourtView.swift) under its Kotlin name; companion constants are static members declared by the part
// that owns the companion object; nothing here is an `override`. Kotlin `private` members are `internal`.
// Units are Android pixels (DESIGN 2.5); all simulation maths stays in Float with Kotlin's operation order.
// Every `sin` is computed in Double (`sin(t * Math.PI).toFloat()`), every `sqrt` through `ksqrt`.

import Foundation

/// Re-entrancy depth of the 1v1 steal lunge offsets (spec 09 §8.8 / §10.3). Until fea74ed Android's
/// humanRendererState -> oneOnOneHumanStealVisualOffset -> heldBotBallPosition -> botRendererState ->
/// oneOnOneBotStealVisualOffset -> heldBallPosition -> humanRendererState chain only terminates because the two steal
/// reaches can never be active at the same time (possession protections outlast the 310 ms reach). While one lunge
/// is being computed, a nested lunge of either side reports no offset, which is exactly what it reports in every
/// state Android can reach; it only turns the unreachable both-reaches-active case from a stack overflow into (0, 0).
/// Since 6b21d6b the person's lunge reads the drawn ball (botShotPresentation.held), so the chain ends there; the
/// guard is kept on the bot's lunge only, where it can no longer trigger.
@MainActor private var court2StealLungeDepth = 0

extension TripleShotCourtView {

    // MARK: - Contested jump-shots (Kotlin 2738-2791)

    /**
     * An open set-shot may stay grounded. When the defender is genuinely close, start a real
     * vertical jump during the release gather. The ball socket then rises with the body, so the
     * higher release is naturally harder to block without changing the block hitbox by fiat.
     */
    @discardableResult
    func beginOneOnOneHumanContestedJumperIfNeeded() -> Bool {
        if !oneOnOneEnabled || sharedHorseBallOwner != .HUMAN { return false }
        if oneOnOneLooseBallActive || shotFrameRunning || botShotFrameRunning { return false }

        let dx = botX - playerX
        let dy = (botFootY - playerFootY) * Self.ONE_ON_ONE_COLLISION_Y_SCALE
        let distance = ksqrt(dx * dx + dy * dy)
        let closeDistance =
            dp(
                v: Self.ONE_ON_ONE_CONTESTED_JUMPER_BASE_DISTANCE_DP +
                    Self.ONE_ON_ONE_CONTESTED_JUMPER_DEFENSE_BONUS_DP *
                        (Float(oneOnOneBotDefenseRating.coerceIn(0, 100)) / 100)
            )
        if distance > closeDistance { return false }

        let now = ASystem.nanoTime()
        oneOnOneHumanJumpStartedAtNanos = now
        oneOnOneHumanJumpUntilNanos =
            now + Self.ONE_ON_ONE_CONTESTED_JUMPER_JUMP_MS * 1_000_000
        oneOnOneHumanJumpHeightMultiplier = Self.ONE_ON_ONE_CONTESTED_JUMPER_MULTIPLIER
        invalidate()
        return true
    }

    /** Bot equivalent: an open jumper can stay compact, but a defender in her space makes Maya
     * rise into a real jump shot. Jump rating scales the actual vertical reach. */
    @discardableResult
    func beginOneOnOneBotContestedJumperIfNeeded() -> Bool {
        if !oneOnOneEnabled || sharedHorseBallOwner != .BOT { return false }
        if oneOnOneLooseBallActive || shotFrameRunning || botShotFrameRunning || oneOnOneBotDunkActive { return false }

        let dx = playerX - botX
        let dy = (playerFootY - botFootY) * Self.ONE_ON_ONE_COLLISION_Y_SCALE
        let distance = ksqrt(dx * dx + dy * dy)
        let closeDistance =
            dp(
                v: Self.ONE_ON_ONE_CONTESTED_JUMPER_BASE_DISTANCE_DP +
                    Self.ONE_ON_ONE_CONTESTED_JUMPER_DEFENSE_BONUS_DP *
                        (Float(oneOnOneHumanDefenseRating.coerceIn(0, 100)) / 100)
            )
        if distance > closeDistance { return false }

        let now = ASystem.nanoTime()
        oneOnOneBotJumpStartedAtNanos = now
        oneOnOneBotJumpUntilNanos =
            now + Self.ONE_ON_ONE_CONTESTED_JUMPER_JUMP_MS * 1_000_000
        oneOnOneBotJumpHeightMultiplier = Self.ONE_ON_ONE_CONTESTED_JUMPER_MULTIPLIER
        invalidate()
        return true
    }

    // MARK: - Human drive finish (Kotlin 2793-2819)

    /**
     * Starts the first layup/dunk step with the selected character's directional finish frames.
     */
    @discardableResult
    func beginOneOnOneHumanDriveFinish(finish: OneOnOneDriveFinish) -> Bool {
        if finish == .JUMPER { return true }
        if !oneOnOneEnabled || sharedHorseBallOwner != .HUMAN { return false }
        oneOnOneHumanActiveFinish = finish
        ALog.i("TRIPLE_PLAY", "humanFinish=\(finish.name)")

        // The approach already happened in the live drive. Jump from those real feet.
        // The old final-step/side-lane correction teleported the body 1–3 metres here.
        // Safe release coordinates are handled by the shot plane, never by relocating a player.
        let now = ASystem.nanoTime()
        oneOnOneHumanJumpStartedAtNanos = now
        oneOnOneHumanJumpUntilNanos =
            now + (finish == .DUNK ? Self.ONE_ON_ONE_DUNK_JUMP_MS : Self.ONE_ON_ONE_LAYUP_JUMP_MS) * 1_000_000
        oneOnOneHumanJumpHeightMultiplier =
            finish == .DUNK ? Float(1.58) : Float(1.24)
        invalidate()
        return true
    }

    // MARK: - Bot finish choice and open lane (Kotlin 2821-2861)

    /**
     * Owner items 3 and 10: the computer drives as close as it can; from the take-off spot (1.5-2.3 m) it
     * dunks when free and able, otherwise lays it up; only further out does it shoot a jump shot.
     * [movementIntensity01] is kept for callers; the live drive speed is what counts.
     */
    func chooseOneOnOneBotDriveFinish(
        movementIntensity01: Float,
        dunkAbility: Int
    ) -> OneOnOneDriveFinish {
        if !oneOnOneEnabled || sharedHorseBallOwner != .BOT || width <= 0 || height <= 0 {
            return .JUMPER
        }
        let distance = oneOnOneDistanceToBasketM(human: false)
        let laneOpen = oneOnOneLaneOpen(human: false)
        let contest = oneOnOneShotContest01(shooterHuman: false)
        if distance <= Self.ONE_ON_ONE_BOT_FINISH_RANGE_M &&
            laneOpen &&
            contest <= OneOnOneShotPlan.DUNK_MAX_CONTEST &&
            dunkAbility >= OneOnOneShotPlan.DUNK_MIN_ABILITY &&
            // Too far from the rim or too short a reach: a one-hand finish near the basket (game/DunkReach).
            oneOnOneCanDunkFrom(human: false, takeOffM: distance) {
            return .DUNK
        }
        if distance <= Self.ONE_ON_ONE_BOT_CONTESTED_LAYUP_M { return .LAYUP }
        if distance <= OneOnOneShotPlan.LAYUP_MAX_START_M && laneOpen { return .LAYUP }
        return .JUMPER
    }

    func oneOnOneBotHasOpenRimLane() -> Bool {
        if !oneOnOneEnabled || sharedHorseBallOwner != .BOT { return false }
        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_DEPTH_FOOT_Y)
        let hx = hoop.x - botX
        let hy = hoop.y - botFootY
        let hLen = ksqrt(hx * hx + hy * hy).coerceAtLeast(1)
        let ux = hx / hLen
        let uy = hy / hLen
        let defX = playerX - botX
        let defY = playerFootY - botFootY
        let forward = defX * ux + defY * uy
        let lateral = abs(defX * uy - defY * ux)
        let laneHalfWidth = dp(v: oneOnOneBodyRadiusDp(human: true) + 18)

        // "Open lane" means the next part of the drive is open, not that no defender exists
        // anywhere between Maya and the rim. A defender 250dp ahead should make Maya advance,
        // not pull up from the same bad spot forever.
        let immediateLaneDepth = kmin(hLen, dp(v: Self.ONE_ON_ONE_BOT_IMMEDIATE_LANE_DEPTH_DP))
        return !((forward >= 0 && forward <= immediateLaneDepth) && lateral < laneHalfWidth)
    }

    // MARK: - Contest permission, pump-fake bite, held motion, bot pressure (Kotlin 2863-2910)

    /** Current gather decides whether the bot is willing to bite on the shot fake. */
    func setOneOnOneBotContestAllowed(allowed: Bool) {
        oneOnOneBotContestAllowed = allowed
        if !allowed && !shotFrameRunning {
            oneOnOneBotContestActive = false
            botPullBack = 0
        }
        invalidate()
    }

    /**
     * Starts a real visible contest jump for a pump fake when geometry allows it.
     * The Fragment decides whether this defender bites; CourtView only verifies that the defender
     * is actually close/in front enough to make that reaction believable.
     */
    @discardableResult
    func oneOnOneBotBiteOnPumpFake() -> Bool {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .HUMAN ||
            !shotGuidesVisible ||
            oneOnOneLooseBallActive {
            return false
        }

        maybeStartOneOnOneBotContest()
        return oneOnOneBotContestActive
    }

    /** Visual-only LOW/MID hold while the human has legally picked up the dribble. */
    func setOneOnOneHumanHeldMotion(high: Bool?) {
        switch high {
        case .some(true):
            oneOnOneHumanHeldMotionOverride = .SHOT_MID
        case .some(false):
            oneOnOneHumanHeldMotionOverride = .SHOT_LOW
        case .none:
            oneOnOneHumanHeldMotionOverride = nil
        }
        invalidate()
    }

    /** 0..1 pressure around the bot's live dribble, used by AI to decide when to protect the ball. */
    func oneOnOneBotPressure01() -> Float {
        if !oneOnOneEnabled || sharedHorseBallOwner != .BOT { return 0 }
        let ball = heldBotBallPosition()
        let dx = ball.x - playerX
        let dy = ball.y - (playerFootY - dp(v: 68))
        let dist = ksqrt(dx * dx + dy * dy)
        return (1 - dist / dp(v: 112)).coerceIn(0, 1)
    }

    // MARK: - Shot-contest metric and gather defense (Kotlin 2912-2983)

    /**
     * Live shot pressure, 0 = clean look and 1 = fully smothered. This is deliberately based on
     * body position first: a defender between the ball and the rim matters even without a block
     * animation. Defense/Agility improve containment; Stealing/Blocking stay separate skills.
     */
    func oneOnOneShotContest01(shooterHuman: Bool) -> Float {
        if !oneOnOneEnabled || !botEnabled || width <= 0 || height <= 0 { return 0 }

        let shooterX = shooterHuman ? playerX : botX
        let shooterY = shooterHuman ? playerFootY : botFootY
        let defenderX = shooterHuman ? botX : playerX
        let defenderY = shooterHuman ? botFootY : playerFootY
        let defense = shooterHuman ? oneOnOneBotDefenseRating : oneOnOneHumanDefenseRating
        let agility = shooterHuman ? oneOnOneBotAgilityRating : oneOnOneHumanAgilityRating

        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_DEPTH_FOOT_Y)
        let hx = hoop.x - shooterX
        let hy = hoop.y - shooterY
        let hLen = ksqrt(hx * hx + hy * hy).coerceAtLeast(1)
        let ux = hx / hLen
        let uy = hy / hLen

        let dx = defenderX - shooterX
        let dy = defenderY - shooterY
        let distance = ksqrt(dx * dx + dy * dy)
        let forward = dx * ux + dy * uy
        let lateral = abs(dx * uy - dy * ux)

        // A defender behind the shooter may still bother a release, but is not rewarded like
        // somebody who actually stayed between the ball and the basket.
        let frontFactor: Float
        if forward < -dp(v: 10) {
            frontFactor = 0.18
        } else if forward > hLen {
            frontFactor = 0.26
        } else {
            frontFactor = 1
        }
        let proximity = (1 - distance / dp(v: 176)).coerceIn(0, 1)
        let lane = (1 - lateral / dp(v: 96)).coerceIn(0, 1)
        let positioning = (proximity * 0.68 + lane * 0.32) * frontFactor
        let ratingScale: Float = 0.58 + (Float(defense) / 100) * 0.31 + (Float(agility) / 100) * 0.11

        let now = ASystem.nanoTime()
        let activeHandBonus: Float
        if shooterHuman && oneOnOneBotContestActive {
            activeHandBonus = 0.17
        } else if !shooterHuman && now < oneOnOneHumanBlockUntilNanos {
            activeHandBonus = 0.17
        } else {
            activeHandBonus = 0
        }
        let fooledMultiplier: Float =
            (shooterHuman && now < oneOnOneBotReactionLockedUntilNanos) ? 0.10 : 1

        return ((positioning * ratingScale + activeHandBonus) * fooledMultiplier)
            .coerceIn(0, 1)
    }

    func oneOnOneHumanShotContest01() -> Float { return oneOnOneShotContest01(shooterHuman: true) }

    func oneOnOneBotShotContest01() -> Float { return oneOnOneShotContest01(shooterHuman: false) }

    /**
     * While the shooter is holding the ball, a defender who was beaten is allowed to recover once
     * the earned stun window ends. This prevents "create space, wait forever" from becoming the
     * dominant strategy and makes the timing after a fake/crossover genuinely valuable.
     */
    func oneOnOneAdvanceBotDefenseDuringGather() {
        if !oneOnOneEnabled || sharedHorseBallOwner != .HUMAN ||
            !shotGuidesVisible || shotFrameRunning || oneOnOneLooseBallActive {
            return
        }
        updateOneOnOneBotDefensePosition(force: false)
        resolveHumanBotBodyCollision()
    }

    // MARK: - Bot escape side, finish range, bot drive finish (Kotlin 2985-3036)

    /**
     * Side-step direction for the bot. It still protects the ball from the defender, but the
     * sideline is part of the decision: a smart escape should create one step of space, not run
     * forever until the attacker is trapped at the edge of the screen.
     */
    func oneOnOneBotEscapeSideSign() -> Float {
        if !oneOnOneEnabled || width <= 0 { return playerX <= botX ? 1 : -1 }

        let minX = horseFreeMinX()
        let maxX = horseFreeMaxX()
        let edgeBand = dp(v: Self.ONE_ON_ONE_BOT_EDGE_TURN_DP)
        if botX <= minX + edgeBand { return 1 }
        if botX >= maxX - edgeBand { return -1 }

        // Protecting the ball should not mean fleeing to the sideline forever. Once Maya has
        // drifted meaningfully outside the hoop lane, her next protection/crossover bends back
        // toward the basket unless the defender is literally occupying that side.
        let hoopX = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_DEPTH_FOOT_Y).x
        let inwardSign: Float = hoopX >= botX ? 1 : -1
        let farFromLane = abs(botX - hoopX) >= dp(v: Self.ONE_ON_ONE_BOT_REATTACK_LANE_DP)
        let defenderBlocksInward: Bool
        if inwardSign > 0 {
            defenderBlocksInward = playerX > botX && playerX - botX < dp(v: 52)
        } else {
            defenderBlocksInward = playerX < botX && botX - playerX < dp(v: 52)
        }
        if farFromLane && !defenderBlocksInward { return inwardSign }

        return playerX <= botX ? 1 : -1
    }

    /** Close enough for a layup or dunk take-off (floor metres from the middle of the basket). */
    func oneOnOneBotIsAtFinishRange() -> Bool {
        if !oneOnOneEnabled || width <= 0 || height <= 0 { return false }
        return oneOnOneDistanceToBasketM(human: false) <= Self.ONE_ON_ONE_BOT_FINISH_RANGE_M
    }

    @discardableResult
    func beginOneOnOneBotDriveFinish(
        finish: OneOnOneDriveFinish,
        preferredSideSign: Float = 0
    ) -> Bool {
        if finish == .JUMPER { return true }
        if !oneOnOneEnabled || sharedHorseBallOwner != .BOT { return false }

        // The approach already happened in the live drive. Jump from those real feet.
        // The old final-step/side-lane correction teleported the body 1–3 metres here.
        // Safe release coordinates are handled by the shot plane, never by relocating a player.
        let now = ASystem.nanoTime() + (finish == .DUNK ? 0 : Self.BOT_VISIBLE_AIM_MS - Self.ONE_ON_ONE_LAYUP_JUMP_MS / 2) * 1_000_000
        oneOnOneBotJumpStartedAtNanos = now
        oneOnOneBotJumpUntilNanos =
            now + (finish == .DUNK ? Self.ONE_ON_ONE_DUNK_JUMP_MS : Self.ONE_ON_ONE_LAYUP_JUMP_MS) * 1_000_000
        oneOnOneBotJumpHeightMultiplier = finish == .DUNK ? Float(1.58) : Float(1.24)
        invalidate()
        return true
    }

    // MARK: - Bot dunk (Kotlin 3038-3093)

    /**
     * Real 1v1 dunk (owner item 10, 2026-11-30). DUNK is not a projectile: the ball stays in the dunking
     * hand while the body flies to the rim, and that hand pushes it down through the hoop. The defender
     * can still stop it with a raised hand that reaches the ball before the rim.
     */
    func animateOneOnOneBotDunk(onEnd: @escaping (ShotResult) -> Void) {
        if !oneOnOneEnabled || !botEnabled || sharedHorseBallOwner != .BOT { return }

        if width <= 0 || height <= 0 {
            post { [weak self] in self?.animateOneOnOneBotDunk(onEnd: onEnd) }
            return
        }

        cancelBotShotSimulation(callEnd: false)
        cancelOneOnOneBotDunk()
        botMoveAnimator?.cancel()
        oneOnOneBotShotBlocked = false
        oneOnOneBotDunkReleasedPose = false
        oneOnOneBotDunkRenderShiftX = 0
        oneOnOneBotDunkRenderLiftPx = 0
        botPullBack = 0
        botFineAim = 0
        botBallVisible = true
        botBallRotationDeg = 0
        // Owner item 10: one jump that carries the body to the rim, the ball in the hand until it goes
        // through the hoop, one dunk pose, landing under the rim. See runOneOnOneWorldDunk().
        runOneOnOneWorldDunk(human: false, made: true, onEnd: onEnd)
    }

    func cancelOneOnOneBotDunk() {
        if !oneOnOneBotDunkActive && oneOnOneBotDunkAnimator == nil { return }
        oneOnOneBotDunkActive = false
        oneOnOneBotDunkBlocked = false
        oneOnOneBotDunkReleasedPose = false
        oneOnOneBotDunkRenderShiftX = 0
        oneOnOneBotDunkRenderLiftPx = 0
        oneOnOneBotDunkLiftPx = 0
        oneOnOneBotDunkBallWorld = nil
        oneOnOneBotDunkFrameIndex = -1
        let animator = oneOnOneBotDunkAnimator
        oneOnOneBotDunkAnimator = nil
        botShotOnEnd = nil
        animator?.cancel()
        oneOnOneBotActiveFinish = .JUMPER
    }

    func cancelOneOnOneHumanDunk() {
        if !oneOnOneHumanDunkActive && oneOnOneHumanDunkAnimator == nil { return }
        oneOnOneHumanDunkActive = false
        oneOnOneHumanDunkLiftPx = 0
        oneOnOneHumanDunkBallWorld = nil
        let animator = oneOnOneHumanDunkAnimator
        oneOnOneHumanDunkAnimator = nil
        animator?.cancel()
        oneOnOneHumanActiveFinish = .JUMPER
    }

    // MARK: - Human aim prepare / cancel, pump fake (Kotlin 3095-3175)

    /** Freezes the current grounded position as the real shooting origin and shows the full arc. */
    @discardableResult
    func prepareOneOnOneHumanShot(showArc: Bool = true) -> Bool {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .HUMAN ||
            shotFrameRunning ||
            botShotFrameRunning ||
            width <= 0 ||
            height <= 0 {
            return false
        }

        clampHumanToHorseFreeBounds()
        let source = currentPlayerSourcePosition()
        let dx = source.x - Self.SRC_HOOP_CENTER_X
        let dy = source.y - Self.SRC_HOOP_PLANE_Y
        let distance = ksqrt(dx * dx + dy * dy)
        let difficulty = ((distance - 280) / 820).coerceIn(0.12, 0.96)

        horseHumanStation = Station(
            id: "ONE_ON_ONE",
            sourceX: source.x,
            sourceY: source.y,
            distanceDifficulty: difficulty,
            zone: "one_on_one"
        )
        horseFreeMoveEnabled = false
        fineAim = 0
        pullBack = 0
        shotGuidesVisible = true
        oneOnOneSuppressShotGuideDrawing = !showArc
        cancelHumanIdleDribble()
        invalidate()
        return true
    }

    /** Cancels aiming. If it was a fake, the defender stays committed briefly before recovering. */
    func cancelOneOnOneHumanAim(pumpFake: Bool) {
        if !oneOnOneEnabled { return }
        shotGuidesVisible = false
        oneOnOneSuppressShotGuideDrawing = false
        horseHumanStation = nil
        horseFreeMoveEnabled = true
        fineAim = 0
        pullBack = 0

        if pumpFake && oneOnOneBotContestActive {
            let recoveryDelay = Self.ONE_ON_ONE_CONTEST_FAKE_HOLD_MS
            postDelayed({ [weak self] in
                guard let self = self else { return }
                if !oneOnOneEnabled || shotFrameRunning { return }
                oneOnOneBotContestActive = false
                botPullBack = 0
                oneOnOneBotContestRecoveryUntilNanos =
                    ASystem.nanoTime() + Self.ONE_ON_ONE_CONTEST_RECOVERY_MS * 1_000_000
                invalidate()
            }, recoveryDelay)
        } else if !shotFrameRunning {
            oneOnOneBotContestActive = false
            botPullBack = 0
        }

        scheduleHumanIdleDribble()
        invalidate()
    }

    /**
     * Gesture pump-fake: keep the shooter in aim mode, drop the ball back to LOW and make the
     * defender pay for biting. Unlike cancelOneOnOneHumanAim(), this does not hide the arc or
     * leave the shooting state, so LOW -> MID -> SET can be repeated several times naturally.
     */
    func oneOnOnePumpFakeCycle() {
        if !oneOnOneEnabled || sharedHorseBallOwner != .HUMAN || !shotGuidesVisible { return }
        pullBack = 0.02
        if oneOnOneBotContestActive {
            oneOnOneBotContestActive = false
            botPullBack = 0
            oneOnOneBotReactionLockedUntilNanos =
                ASystem.nanoTime() + Self.ONE_ON_ONE_PUMP_FAKE_STUN_MS * 1_000_000
            oneOnOneBotContestRecoveryUntilNanos = oneOnOneBotReactionLockedUntilNanos
        }
        invalidate()
    }

    // MARK: - Human crossover, hesitation, contact spin (Kotlin 3177-3290)

    /**
     * Fast left-right-left movement gives the ball-handler a real separation window. The directional
     * body frames and a continuous behind-back ball path present the move.
     */
    func oneOnOneHumanCrossover(directionSign: Float) {
        if !oneOnOneEnabled || sharedHorseBallOwner != .HUMAN || shotGuidesVisible { return }
        let now = ASystem.nanoTime()
        let handling01 = Float(oneOnOneHumanBallHandlingRating) / 100
        let offense01 = Float(oneOnOneHumanOffenseRating) / 100
        let defenderRecovery01 =
            (Float(oneOnOneBotAgilityRating) * 0.62 + Float(oneOnOneBotDefenseRating) * 0.38) / 100
        let creator01 = (handling01 * 0.62 + offense01 * 0.38).coerceIn(0, 1)
        let edge = (creator01 - defenderRecovery01).coerceIn(-0.75, 0.75)
        let windowMs =
            (Int64(300) + (creator01 * 230).toLong() + (edge * 70).toLong())
                .coerceIn(260, 560)
        let stunMs =
            (Int64(230) + (creator01 * 390).toLong() + (edge * 180).toLong())
                .coerceIn(180, 720)
        oneOnOneHumanCrossoverUntilNanos = now + windowMs * 1_000_000
        oneOnOneBotReactionLockedUntilNanos = now + stunMs * 1_000_000
        humanCrossBehind = now &- humanCrossAt < 2_200_000_000 && !humanCrossBehind
        humanCrossAt = now
        humanCrossFrom = humanDribbleHandSign
        humanSwitchHands(from: humanCrossFrom, behind: humanCrossBehind)
        humanDribbleHandSign = -humanDribbleHandSign
        humanWalkingDribbleHandSign = humanDribbleHandSign
        // The move is easy to trigger, but elite creation comes from ratings + timing against the
        // specific defender rather than from a hidden button combo.
        humanWalkingBallPassInFront = !humanCrossBehind
        ALog.i("TRIPLE_PLAY", humanCrossBehind ? "humanMove=behindBack" : "humanMove=crossover")
        // The swipe supplies translation; do not teleport the body when changing hands.
        clampHumanToHorseFreeBounds()
        invalidate()
    }

    /** A quick drive-then-retreat hesitation buys a short reaction gap without moving the defender. */
    func oneOnOneHumanHesitation() {
        if !oneOnOneEnabled || sharedHorseBallOwner != .HUMAN || shotGuidesVisible { return }
        let now = ASystem.nanoTime()
        let handling01 = Float(oneOnOneHumanBallHandlingRating) / 100
        let stunMs = (Int64(190) + (handling01 * 250).toLong()).coerceIn(190, 440)
        oneOnOneBotReactionLockedUntilNanos = max(
            oneOnOneBotReactionLockedUntilNanos,
            now + stunMs * 1_000_000
        )
        invalidate()
    }

    /**
     * Contact spin: used only when the handler is already on the defender's body. It rotates the
     * drive around the defender instead of phasing through them. The direction sequence follows a
     * continuous turn around the defender.
     */
    @discardableResult
    func oneOnOneHumanSpin(directionSign: Float) -> Bool {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .HUMAN ||
            shotGuidesVisible ||
            !isOneOnOneHumanInBodyContact() {
            return false
        }

        let now = ASystem.nanoTime()
        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_DEPTH_FOOT_Y)
        let fx = hoop.x - botX
        let fy = hoop.y - botFootY
        let fl = ksqrt(fx * fx + fy * fy).coerceAtLeast(1)
        let forwardX = fx / fl
        let forwardY = fy / fl
        let sideSign: Float = directionSign < 0 ? -1 : 1
        let lateralX = -forwardY * sideSign
        let lateralY = forwardX * sideSign

        let handling01 = Float(oneOnOneHumanBallHandlingRating) / 100
        let offense01 = Float(oneOnOneHumanOffenseRating) / 100
        let defenderRecovery01 =
            (Float(oneOnOneBotAgilityRating) * 0.62 + Float(oneOnOneBotDefenseRating) * 0.38) / 100
        let creator01 = handling01 * 0.58 + offense01 * 0.42
        let edge = (creator01 - defenderRecovery01).coerceIn(-0.65, 0.65)
        let lateralDp = Self.ONE_ON_ONE_SPIN_LATERAL_DP * (0.68 + creator01 * 0.44 + edge * 0.10)
        let forwardDp = Self.ONE_ON_ONE_SPIN_FORWARD_DP * (0.68 + creator01 * 0.42 + edge * 0.12)
        let startX = playerX
        let startY = playerFootY
        humanSpinAt = now
        humanCrossAt = now
        humanCrossFrom = humanDribbleHandSign
        // The spin pulls the ball round in front of the body to the outside hand.
        humanSwitchHands(from: humanCrossFrom, behind: false)
        playerMoveAnimator?.cancel()
        let spinAnimator = AValueAnimator.ofFloat(0, 1)
        spinAnimator.duration = 360
        spinAnimator.interpolator = ADecelerateInterpolator()
        spinAnimator.addUpdateListener { [weak self] animator in
            guard let self = self else { return }
            let t = animator.animatedValueFloat
            let side = Float(sin(Double(t) * Double.pi * 0.5))
            playerX = startX + lateralX * dp(v: lateralDp) * side + forwardX * dp(v: forwardDp) * t
            playerFootY = startY + lateralY * dp(v: lateralDp) * side + forwardY * dp(v: forwardDp) * t
            clampHumanToHorseFreeBounds()
            resolveHumanBotBodyCollision()
            invalidate()
        }
        spinAnimator.start()
        playerMoveAnimator = spinAnimator
        ALog.i("TRIPLE_PLAY", "humanMove=spin")

        let spinWindowMs =
            (Self.ONE_ON_ONE_SPIN_WINDOW_MS + (edge * 120).toLong()).coerceIn(380, 640)
        let result = humanSpinSeries.attempt(now: now / 1_000_000, defense: oneOnOneBotDefenseRating,
                                             random: { KotlinRandom.Default.nextFloat() })
        oneOnOneHumanCrossoverUntilNanos = result.success ? now + spinWindowMs * 1_000_000 : now
        if result.success {
            oneOnOneBotReactionLockedUntilNanos = now + result.recoveryMs * 1_000_000
            if result.fall { botFallenUntil = oneOnOneBotReactionLockedUntilNanos }
        }
        ALog.i("TRIPLE_PLAY", "spin human success=\(result.success) fall=\(result.fall) chance=\(javaString(result.chance))")
        humanDribbleHandSign = sideSign
        humanWalkingDribbleHandSign = sideSign
        invalidate()
        return true
    }

    // MARK: - Bot attack step, bot crossover / contact spin (Kotlin 3292-3390)

    /**
     * Continuous bot drive step used by the Fragment's possession script. `forwardDp` is toward
     * the hoop; `lateralDp` is a perpendicular cut. Body collision is resolved every step, so the
     * human can genuinely contain a drive instead of watching an animator pass through them.
     */
    func moveOneOnOneBotAttackStep(forwardDp: Float, lateralDp: Float) {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .BOT ||
            oneOnOneLooseBallActive ||
            botShotFrameRunning ||
            oneOnOneBotDunkActive ||
            width <= 0 || height <= 0 {
            return
        }

        /*
         * Owner item 5 (2026-11-30): "some of the bots' moves are too fast for a human". The old step moved a
         * fixed number of SCREEN dp per tick; screen units stretch differently sideways and in depth, so a
         * drive toward the camera ran faster than any human-controlled player could. The step values are now
         * only an effort (3.85 dp per 48 ms tick = flat out) and the actual movement is in floor metres per
         * second with exactly the human formula and top speed for the same Speed rating.
         */
        let now = ASystem.nanoTime()
        let dt: Float
        if oneOnOneBotAttackStepLastNanos == 0 || now &- oneOnOneBotAttackStepLastNanos > 150_000_000 {
            dt = Self.ONE_ON_ONE_BOT_ATTACK_TICK_SECONDS
        } else {
            dt = ((now &- oneOnOneBotAttackStepLastNanos).toFloat() / Float(1_000_000_000)).coerceIn(0.008, 0.07)
        }
        oneOnOneBotAttackStepLastNanos = now

        let feet = oneOnOneFeetWorld(human: false)
        let hoop = worldHoop()
        let toX = hoop.x - feet.x
        let toZ = hoop.z - feet.z
        let distance = khypot(toX, toZ).coerceAtLeast(0.001)
        let ux = toX / distance
        let uz = toZ / distance
        // Perpendicular, with +1 toward screen-right like the old screen-space lateral.
        let lx = -uz
        let lz = ux

        let effortDp = khypot(forwardDp, lateralDp)
        if effortDp < 0.0001 { return }
        let effort01 = (effortDp / Self.ONE_ON_ONE_BOT_FULL_EFFORT_DP_PER_TICK).coerceIn(0, 1)
        let speed = OneOnOneShotPlan.runSpeedCapMps(speedRating: oneOnOneBotSpeedRating) * effort01
        var forwardM = forwardDp / effortDp * speed * dt
        let lateralM = lateralDp / effortDp * speed * dt
        // Normal dribbling stops just outside the take-off spot; layups/dunks do their own last steps.
        if forwardM > 0 { forwardM = kmin(forwardM, (distance - Self.ONE_ON_ONE_BOT_RIM_STOP_M).coerceAtLeast(0)) }
        moveOneOnOneFeetWorldBy(human: false, dx: ux * forwardM + lx * lateralM, dz: uz * forwardM + lz * lateralM)

        let stepIntensity = effort01.coerceIn(0.28, 1)
        let athleticScale: Float = 0.82 + 0.18 * (Float(oneOnOneBotSpeedRating.coerceIn(0, 100)) / 100)
        oneOnOneBotRecentAttackIntensity01 =
            (oneOnOneBotRecentAttackIntensity01 * 0.58 + stepIntensity * athleticScale * 0.42)
                .coerceIn(0.28, 1)
        resolveBotHumanBodyCollision()
        oneOnOneBotDrivingUntilNanos = now + 150 * 1_000_000
        let bouncePhase = Float((now / 1_000_000) % Self.ONE_ON_ONE_BOT_DRIBBLE_PERIOD_MS) /
            Float(Self.ONE_ON_ONE_BOT_DRIBBLE_PERIOD_MS)
        botDribbleBouncePx = abs(Float(sin(Double(bouncePhase) * Double.pi * 2.0))) * dp(v: 34)
        invalidate()
    }

    /** Lateral burst for a bot crossover. No hidden human stun: the separation is physical. */
    func oneOnOneBotCrossover(directionSign: Float) {
        if !oneOnOneEnabled || sharedHorseBallOwner != .BOT || botShotFrameRunning { return }
        let sign: Float = directionSign < 0 ? -1 : 1
        botCrossBehind = ASystem.nanoTime() &- botCrossAt < 2_200_000_000 && !botCrossBehind
        botCrossAt = ASystem.nanoTime()
        botCrossFrom = botDribbleHandSign
        botDribbleHandSign = -botDribbleHandSign
        let startX = botX
        let startY = botFootY
        let contact = isOneOnOneHumanInBodyContact()
        let dx: Float = dp(v: Self.ONE_ON_ONE_BOT_CROSSOVER_BURST_DP) * (contact ? Float(1.7) : Float(1)) * sign
        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_DEPTH_FOOT_Y)
        let dy: Float = contact ? dp(v: 18) * (hoop.y < botFootY ? Float(-1) : Float(1)) : 0
        if contact {
            botSpinAt = ASystem.nanoTime()
            let result = botSpinSeries.attempt(now: botSpinAt / 1_000_000, defense: oneOnOneHumanDefenseRating,
                                               random: { KotlinRandom.Default.nextFloat() })
            if result.success {
                humanRecoveryUntil = botSpinAt + result.recoveryMs * 1_000_000
                if result.fall { humanFallenUntil = humanRecoveryUntil }
            }
            ALog.i("TRIPLE_PLAY", "spin bot success=\(result.success) fall=\(result.fall) chance=\(javaString(result.chance))")
        }
        botMoveAnimator?.cancel()
        let crossAnimator = AValueAnimator.ofFloat(0, 1)
        crossAnimator.duration = contact ? 360 : 230
        crossAnimator.interpolator = ADecelerateInterpolator()
        crossAnimator.addUpdateListener { [weak self] animator in
            guard let self = self else { return }
            let t = animator.animatedValueFloat
            botX = (startX + dx * t).coerceIn(horseFreeMinX(), horseFreeMaxX())
            botFootY = clampHorseFreeY(x: botX, y: startY + dy * t)
            resolveBotHumanBodyCollision()
            invalidate()
        }
        crossAnimator.start()
        botMoveAnimator = crossAnimator
        ALog.i("TRIPLE_PLAY", contact ? "botMove=spin" : "botMove=behindBack")
        invalidate()
    }

    // MARK: - Human jump/rebound, shot escape (Kotlin 3392-3502)

    /**
     * Off-ball jump/rebound. The body gets a real vertical offset and the loose-ball simulation
     * checks the raised hand every frame during the jump window.
     */
    @discardableResult
    func oneOnOneHumanJumpOrReboundAttempt(allowBlock: Bool = true) -> Bool {
        if !oneOnOneEnabled { return false }
        let now = ASystem.nanoTime()
        oneOnOneHumanJumpStartedAtNanos = now
        oneOnOneHumanJumpUntilNanos = now + Self.ONE_ON_ONE_JUMP_MS * 1_000_000
        oneOnOneHumanJumpHeightMultiplier =
            allowBlock ? Self.ONE_ON_ONE_BLOCK_JUMP_MULTIPLIER : Self.ONE_ON_ONE_REBOUND_JUMP_MULTIPLIER
        if allowBlock &&
            sharedHorseBallOwner == .BOT &&
            botShotFrameRunning {
            oneOnOneHumanBlockUntilNanos = now + Self.ONE_ON_ONE_HUMAN_BLOCK_WINDOW_MS * 1_000_000
        }
        if oneOnOneLooseBallActive {
            resolveOneOnOneLooseBallPossession(now: now)
        }
        invalidate()
        postDelayed({ [weak self] in self?.invalidate() }, Self.ONE_ON_ONE_JUMP_MS + 30)
        return true
    }

    /**
     * A tap on the jump/escape pad while aiming performs a fadeaway; dragging that pad left/right
     * performs a side-step. The shooting station is rebuilt from the new feet position so the
     * physical release really starts from the escaped location.
     */
    @discardableResult
    func oneOnOneHumanShotEscape(move: OneOnOneShotEscape) -> Bool {
        if !oneOnOneEnabled || sharedHorseBallOwner != .HUMAN || !shotGuidesVisible { return false }

        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_DEPTH_FOOT_Y)
        let toHoopX = hoop.x - playerX
        let toHoopY = hoop.y - playerFootY
        let len = ksqrt(toHoopX * toHoopX + toHoopY * toHoopY).coerceAtLeast(1)
        let ux = toHoopX / len
        let uy = toHoopY / len
        let lateralX = -uy
        let lateralY = ux

        // Fade distance must reflect the momentum that actually existed before the gather. A tiny
        // retreat should create a compact Kobe-style hop, not slide half a court. A full-speed
        // drive can still produce the larger escape. Side-steps keep their authored distance.
        let moveSpeed01 =
            (humanMovementSpeedDpPerSec / Self.ONE_ON_ONE_FADE_SPEED_REFERENCE_DP_PER_SEC)
                .coerceIn(0, 1)
        let distance =
            dp(
                v: move == .FADE_AWAY
                    ? Self.ONE_ON_ONE_FADE_BASE_DISTANCE_DP +
                        Self.ONE_ON_ONE_FADE_EXTRA_DISTANCE_DP * moveSpeed01
                    : Self.ONE_ON_ONE_ESCAPE_DISTANCE_DP
            )

        switch move {
        case .FADE_AWAY:
            playerX -= ux * distance
            playerFootY -= uy * distance
        case .SIDE_LEFT:
            playerX -= lateralX * distance
            playerFootY -= lateralY * distance
        case .SIDE_RIGHT:
            playerX += lateralX * distance
            playerFootY += lateralY * distance
        }

        clampHumanToHorseFreeBounds()
        oneOnOneHumanJumpStartedAtNanos = ASystem.nanoTime()
        oneOnOneHumanJumpUntilNanos = oneOnOneHumanJumpStartedAtNanos + Self.ONE_ON_ONE_ESCAPE_JUMP_MS * 1_000_000
        oneOnOneHumanJumpHeightMultiplier =
            move == .FADE_AWAY
                ? Self.ONE_ON_ONE_FADE_MIN_JUMP_MULTIPLIER +
                    Self.ONE_ON_ONE_FADE_EXTRA_JUMP_MULTIPLIER * moveSpeed01
                : Self.ONE_ON_ONE_SIDE_STEP_JUMP_MULTIPLIER
        let escapeCreation01 =
            (Float(oneOnOneHumanOffenseRating) * 0.62 + Float(oneOnOneHumanAgilityRating) * 0.38) / 100
        let defenderRecovery01 =
            (Float(oneOnOneBotDefenseRating) * 0.42 + Float(oneOnOneBotAgilityRating) * 0.58) / 100
        let escapeEdge = (escapeCreation01 - defenderRecovery01).coerceIn(-0.65, 0.65)
        let defenderDelayMs =
            (Self.ONE_ON_ONE_ESCAPE_DEFENDER_DELAY_MS + (escapeEdge * 190).toLong())
                .coerceIn(140, 390)
        oneOnOneBotReactionLockedUntilNanos =
            ASystem.nanoTime() + defenderDelayMs * 1_000_000
        oneOnOneBotContestActive = false
        botPullBack = 0

        let source = currentPlayerSourcePosition()
        let dx = source.x - Self.SRC_HOOP_CENTER_X
        let dy = source.y - Self.SRC_HOOP_PLANE_Y
        let distanceSrc = ksqrt(dx * dx + dy * dy)
        horseHumanStation = Station(
            id: "ONE_ON_ONE_ESCAPE",
            sourceX: source.x,
            sourceY: source.y,
            distanceDifficulty: ((distanceSrc - 280) / 820).coerceIn(0.12, 0.96),
            zone: "one_on_one"
        )
        invalidate()
        return true
    }

    // MARK: - 1-on-1 in floor metres, human 1v1 shot (Kotlin 3504-4165)

    // ---------------------------------------------------------------------------------------------
    // 1-on-1 in floor metres (owner feedback 2026-11-30, items 3, 5, 6, 7 and 10).
    // Screen/source units stretch differently sideways and in depth, so every distance, step, drift
    // and dunk path below is planned in world metres and only converted back for the 2D bookkeeping.
    // ---------------------------------------------------------------------------------------------

    func oneOnOneFeetWorld(human: Bool) -> CourtPoint {
        return worldGround(x: human ? playerX : botX, y: human ? playerFootY : botFootY)
    }

    func setOneOnOneFeetWorld(human: Bool, x: Float, z: Float) {
        let p = logicalGround(p: CourtPoint(x: x, y: 0, z: z))
        if human {
            playerX = p.x
            playerFootY = p.y
        } else {
            botX = p.x
            botFootY = p.y
        }
    }

    func moveOneOnOneFeetWorldBy(human: Bool, dx: Float, dz: Float) {
        if abs(dx) < 0.00001 && abs(dz) < 0.00001 { return }
        let feet = oneOnOneFeetWorld(human: human)
        setOneOnOneFeetWorld(human: human, x: feet.x + dx, z: feet.z + dz)
        if human {
            playerX = playerX.coerceIn(horseFreeMinX(), horseFreeMaxX())
            playerFootY = clampHorseFreeY(x: playerX, y: playerFootY)
        } else {
            botX = botX.coerceIn(horseFreeMinX(), horseFreeMaxX())
            botFootY = clampHorseFreeY(x: botX, y: botFootY)
        }
    }

    func oneOnOneZone(human: Bool) -> ShotZone {
        let feet = oneOnOneFeetWorld(human: human)
        let hoop = worldHoop()
        return OneOnOneCourtLines.zone(courtId: premiumCourtId, dx: feet.x - hoop.x, dz: feet.z - hoop.z)
    }

    /** Floor metres from this player's feet to the middle of the basket. */
    func oneOnOneDistanceToBasketM(human: Bool) -> Float {
        if !oneOnOneEnabled || width <= 0 || height <= 0 { return 6 }
        let feet = oneOnOneFeetWorld(human: human)
        let hoop = worldHoop()
        return OneOnOneCourtLines.distanceM(dx: feet.x - hoop.x, dz: feet.z - hoop.z)
    }

    /** The painted 3-point line's distance from the basket in this player's direction, metres. */
    func oneOnOneThreeLineM(human: Bool) -> Float {
        if !oneOnOneEnabled || width <= 0 || height <= 0 { return 7 }
        let feet = oneOnOneFeetWorld(human: human)
        let hoop = worldHoop()
        return OneOnOneCourtLines.threeLineM(courtId: premiumCourtId, dx: feet.x - hoop.x, dz: feet.z - hoop.z)
    }

    func sampleOneOnOneHumanRunVelocity(from: CourtPoint, to: CourtPoint, dt: Float) {
        if dt <= 0.004 { return }
        let vx = (to.x - from.x) / dt
        let vz = (to.z - from.z) / dt
        // Finger jitter while the press is being recognised must not erase the real run.
        if khypot(vx, vz) < Self.ONE_ON_ONE_RUN_SAMPLE_MIN_MPS { return }
        let now = ASystem.nanoTime()
        let blend: Float = now &- oneOnOneHumanRunAtNanos > 250_000_000 ? 1 : 0.35
        oneOnOneHumanRunVelX += (vx - oneOnOneHumanRunVelX) * blend
        oneOnOneHumanRunVelZ += (vz - oneOnOneHumanRunVelZ) * blend
        oneOnOneHumanRunAtNanos = now
    }

    /** The human's recent run (m/s, x and z). It is kept for 0.35 s after the finger stops, then fades. */
    func oneOnOneHumanRecentRun() -> APointF {
        if oneOnOneHumanRunAtNanos == 0 { return APointF(0, 0) }
        let ageMs = (ASystem.nanoTime() &- oneOnOneHumanRunAtNanos) / 1_000_000
        let keep: Float
        if ageMs <= Self.ONE_ON_ONE_RUN_KEEP_MS {
            keep = 1
        } else if ageMs >= Self.ONE_ON_ONE_RUN_FADE_END_MS {
            keep = 0
        } else {
            keep = 1 - (ageMs - Self.ONE_ON_ONE_RUN_KEEP_MS).toFloat() /
                (Self.ONE_ON_ONE_RUN_FADE_END_MS - Self.ONE_ON_ONE_RUN_KEEP_MS).toFloat()
        }
        return APointF(oneOnOneHumanRunVelX * keep, oneOnOneHumanRunVelZ * keep)
    }

    /** True when the other player is not standing in the corridor between this player and the rim. */
    func oneOnOneLaneOpen(human: Bool, halfWidthM: Float = TripleShotCourtView.ONE_ON_ONE_LANE_HALF_WIDTH_M) -> Bool {
        let shooter = oneOnOneFeetWorld(human: human)
        let defender = oneOnOneFeetWorld(human: !human)
        let hoop = worldHoop()
        let hx = hoop.x - shooter.x
        let hz = hoop.z - shooter.z
        let length = khypot(hx, hz).coerceAtLeast(0.001)
        let ux = hx / length
        let uz = hz / length
        let dx = defender.x - shooter.x
        let dz = defender.z - shooter.z
        let forward = dx * ux + dz * uz
        let lateral = abs(dx * uz - dz * ux)
        return !((forward >= -0.1 && forward <= length + 0.3) && lateral < halfWidthM)
    }

    /** The human shot chosen from the run at the moment the press is recognised (owner items 6 and 7). */
    func planOneOnOneHumanShot(dunkAbility: Int) -> OneOnOneShotPlan.Plan {
        if !oneOnOneEnabled || width <= 0 || height <= 0 || sharedHorseBallOwner != .HUMAN {
            return OneOnOneShotPlan.Plan(OneOnOneShotPlan.Kind.STILL_JUMPER, 0, 0, 0, 0, 0)
        }
        let feet = oneOnOneFeetWorld(human: true)
        let hoop = worldHoop()
        let run = oneOnOneHumanRecentRun()
        let laneOpen = oneOnOneLaneOpen(human: true)
        let contest = oneOnOneShotContest01(shooterHuman: true)
        ALog.i(
            "TRIPLE_PLAY",
            "humanPlan run=\(javaString(run.x)),\(javaString(run.y)) speed=\(javaString(khypot(run.x, run.y))) " +
                "laneOpen=\(laneOpen) contest=\(javaString(contest)) dunkAbility=\(dunkAbility)"
        )
        func plan(_ ability: Int) -> OneOnOneShotPlan.Plan {
            return OneOnOneShotPlan.plan(
                dx: feet.x - hoop.x,
                dz: feet.z - hoop.z,
                vx: run.x,
                vz: run.y,
                speedCapMps: OneOnOneShotPlan.runSpeedCapMps(speedRating: oneOnOneHumanSpeedRating),
                dunkAbility: ability,
                laneOpen: laneOpen,
                contest01: contest
            )
        }
        let wanted = plan(dunkAbility)
        if wanted.kind != OneOnOneShotPlan.Kind.DUNK { return wanted }
        // A take-off too far from the rim, or a jump too short for the height, finishes with one hand near the basket
        // instead (game/DunkReach, owner 2026-12-03).
        let takeOffM = khypot(feet.x - hoop.x, feet.z - hoop.z) - khypot(wanted.approachX, wanted.approachZ)
        if oneOnOneCanDunkFrom(human: true, takeOffM: takeOffM) { return wanted }
        return plan(0)
    }

    /** game/DunkReach with the player's real height and jump (game/PlayerBody.rimReachM). */
    func oneOnOneCanDunkFrom(human: Bool, takeOffM: Float) -> Bool {
        let heightM = human ? oneOnOneHumanHeightM : oneOnOneBotHeightM
        let jumping = human ? oneOnOneHumanJumpRating : oneOnOneBotJumpRating
        let can = DunkReach.canDunk(takeOffM: takeOffM, heightM: heightM, jumping: jumping)
        ALog.i("TRIPLE_PLAY", "dunkReach human=\(human) takeOffM=\(javaString(takeOffM)) heightM=\(javaString(heightM)) " +
            "jumping=\(jumping) top=\(javaString(PlayerBody.rimReachM(heightM: heightM, jumping: jumping))) " +
            "maxTakeOff=\(javaString(DunkReach.maxTakeOffM(jumping: jumping))) can=\(can)")
        return can
    }

    func startOneOnOneJump(human: Bool, startNanos: Int64, airMs: Int64, multiplier: Float) {
        if human {
            oneOnOneHumanJumpStartedAtNanos = startNanos
            oneOnOneHumanJumpUntilNanos = startNanos + airMs * 1_000_000
            oneOnOneHumanJumpHeightMultiplier = multiplier
        } else {
            oneOnOneBotJumpStartedAtNanos = startNanos
            oneOnOneBotJumpUntilNanos = startNanos + airMs * 1_000_000
            oneOnOneBotJumpHeightMultiplier = multiplier
        }
    }

    /**
     * Moves the feet along a planned path: [steps] quick steps covering the approach, a pause until the
     * take-off at [airDelayMs], then a straight drift while in the air (constant speed, like a real jump).
     * The path is applied as per-frame deltas, so body contact can still nudge the player without a fight.
     */
    func animateOneOnOneFeetPath(
        human: Bool,
        approachX: Float,
        approachZ: Float,
        steps: Int,
        stepMs: Int64,
        airDelayMs: Int64,
        driftX: Float,
        driftZ: Float,
        airMs: Int64
    ) {
        let stepsMs = Int64(steps.coerceAtLeast(0)) * stepMs
        let totalMs = max(stepsMs, airDelayMs + airMs).coerceAtLeast(1)
        // Kotlin local `fun offsetAt(elapsedMs: Float): PointF` (it reads only the parameters).
        func offsetAt(_ elapsedMs: Float) -> APointF {
            var fraction: Float = 0
            if steps > 0 && stepMs > 0 {
                let stepPosition = (elapsedMs / stepMs.toFloat()).coerceIn(0, steps.toFloat())
                let whole = Float(floor(Double(stepPosition)))
                let inStep = stepPosition - whole
                let eased = inStep * inStep * (3 - 2 * inStep)
                fraction = ((whole + eased) / steps.toFloat()).coerceIn(0, 1)
            }
            let air = ((elapsedMs - airDelayMs.toFloat()) / airMs.coerceAtLeast(1).toFloat()).coerceIn(0, 1)
            return APointF(approachX * fraction + driftX * air, approachZ * fraction + driftZ * air)
        }
        var previous = APointF(0, 0)
        let animator = AValueAnimator.ofFloat(0, totalMs.toFloat())
        animator.duration = totalMs
        animator.interpolator = ALinearInterpolator()
        animator.addUpdateListener { [weak self] it in
            guard let self = self else { return }
            let now = offsetAt(it.animatedValueFloat)
            moveOneOnOneFeetWorldBy(human: human, dx: now.x - previous.x, dz: now.y - previous.y)
            previous = now
            if human { resolveHumanBotBodyCollision() } else { resolveBotHumanBodyCollision() }
            invalidate()
        }
        if human {
            playerMoveAnimator?.cancel()
            playerMoveAnimator = animator
        } else {
            botMoveAnimator?.cancel()
            botMoveAnimator = animator
        }
        animator.start()
    }

    /** Facing and mirror stay as they were at the press until the shooter lands. */
    func lockOneOnOneHumanShotFacing(untilNanos: Int64) {
        oneOnOneHumanShotFacingLock = nil
        let facing = currentHumanFacing(motion: TripleShotPlayerRenderer.Motion.SHOT_SET)
        let mirror = currentHumanMirrorX(motion: TripleShotPlayerRenderer.Motion.SHOT_SET)
        oneOnOneHumanShotFacingLock = facing
        oneOnOneHumanShotMirrorLock = mirror
        oneOnOneHumanShotLockUntilNanos = untilNanos
    }

    func oneOnOneHumanShotLockActive(motion: TripleShotPlayerRenderer.Motion) -> Bool {
        return oneOnOneHumanShotFacingLock != nil &&
            ASystem.nanoTime() < oneOnOneHumanShotLockUntilNanos &&
            (isHumanShotMotion(motion: motion) || motion == TripleShotPlayerRenderer.Motion.IDLE)
    }

    /**
     * Starts the body movement of the human's shot (owner items 6 and 7): a jump shot jumps right after a
     * short gather and drifts with the run; a layup takes two quick steps to the rim and jumps toward it;
     * a dunk takes its approach steps (the flight to the rim starts with [animateOneOnOneHumanShot]).
     *
     * Returns milliseconds from now to: a jump shot's landing (automatic late release), a layup's release at
     * the top of its jump, or a dunk's take-off.
     */
    func beginOneOnOneHumanShotMotion(plan: OneOnOneShotPlan.Plan) -> Int64 {
        if !oneOnOneEnabled || width <= 0 || height <= 0 { return ShotRelease.landMs(jumping: oneOnOneHumanJumpRating) }
        let now = ASystem.nanoTime()
        switch plan.kind {
        case .LAYUP:
            let stepsMs = Int64(plan.steps) * OneOnOneShotPlan.LAYUP_STEP_MS
            let airMs = OneOnOneShotPlan.LAYUP_AIR_MS
            oneOnOneHumanActiveFinish = .LAYUP
            startOneOnOneJump(human: true, startNanos: now + stepsMs * 1_000_000, airMs: airMs,
                              multiplier: Self.ONE_ON_ONE_LAYUP_LIFT_MULTIPLIER)
            animateOneOnOneFeetPath(
                human: true,
                approachX: plan.approachX,
                approachZ: plan.approachZ,
                steps: plan.steps,
                stepMs: OneOnOneShotPlan.LAYUP_STEP_MS,
                airDelayMs: stepsMs,
                driftX: plan.driftX,
                driftZ: plan.driftZ,
                airMs: airMs
            )
            lockOneOnOneHumanShotFacing(untilNanos: now + (stepsMs + airMs + 160) * 1_000_000)
            return stepsMs + airMs / 2

        case .DUNK:
            let stepsMs = Int64(plan.steps) * OneOnOneShotPlan.DUNK_STEP_MS
            oneOnOneHumanActiveFinish = .DUNK
            if plan.steps > 0 {
                animateOneOnOneFeetPath(
                    human: true,
                    approachX: plan.approachX,
                    approachZ: plan.approachZ,
                    steps: plan.steps,
                    stepMs: OneOnOneShotPlan.DUNK_STEP_MS,
                    airDelayMs: stepsMs,
                    driftX: 0,
                    driftZ: 0,
                    airMs: 1
                )
            }
            lockOneOnOneHumanShotFacing(untilNanos: now + (stepsMs + 40) * 1_000_000)
            return stepsMs

        default:
            let airMs = ShotRelease.airMs(jumping: oneOnOneHumanJumpRating)
            oneOnOneHumanActiveFinish = .JUMPER
            startOneOnOneJump(
                human: true,
                startNanos: now + ShotRelease.GATHER_MS * 1_000_000,
                airMs: airMs,
                multiplier: Self.ONE_ON_ONE_JUMPER_LIFT_MULTIPLIER
            )
            if plan.kind != .STILL_JUMPER {
                animateOneOnOneFeetPath(
                    human: true,
                    approachX: 0,
                    approachZ: 0,
                    steps: 0,
                    stepMs: 0,
                    airDelayMs: ShotRelease.GATHER_MS,
                    driftX: plan.driftX,
                    driftZ: plan.driftZ,
                    airMs: airMs
                )
            }
            let landMs = ShotRelease.landMs(jumping: oneOnOneHumanJumpRating)
            lockOneOnOneHumanShotFacing(untilNanos: now + (landMs + 160) * 1_000_000)
            // A defender who reads the jump goes up with the shooter, not only after the release.
            return landMs
        }
    }

    /**
     * A computer player's layup: two quick steps to the rim, then a jump toward it. Returns the ms until the
     * ball should leave the hand at the top of the jump ([animateBotShot] with LAYUP).
     */
    func beginOneOnOneBotLayupMotion() -> Int64 {
        if !oneOnOneEnabled || width <= 0 || height <= 0 || sharedHorseBallOwner != .BOT { return 0 }
        let feet = oneOnOneFeetWorld(human: false)
        let hoop = worldHoop()
        let dx = feet.x - hoop.x
        let dz = feet.z - hoop.z
        let distance = khypot(dx, dz).coerceAtLeast(0.001)
        let ux = -dx / distance
        let uz = -dz / distance
        let approach = (distance - OneOnOneShotPlan.LAYUP_TAKEOFF_M).coerceIn(0, 2 * OneOnOneShotPlan.LAYUP_MAX_STEP_M)
        let drift = OneOnOneShotPlan.LAYUP_AIR_DRIFT_M
            .coerceAtMost((distance - approach - OneOnOneShotPlan.MIN_RIM_GAP_M).coerceAtLeast(0))
        let steps = 2
        let stepsMs = Int64(steps) * OneOnOneShotPlan.LAYUP_STEP_MS
        let airMs = OneOnOneShotPlan.LAYUP_AIR_MS
        let now = ASystem.nanoTime()
        oneOnOneBotActiveFinish = .LAYUP
        oneOnOneBotDrivingUntilNanos = now + stepsMs * 1_000_000
        startOneOnOneJump(human: false, startNanos: now + stepsMs * 1_000_000, airMs: airMs,
                          multiplier: Self.ONE_ON_ONE_LAYUP_LIFT_MULTIPLIER)
        animateOneOnOneFeetPath(
            human: false,
            approachX: ux * approach,
            approachZ: uz * approach,
            steps: steps,
            stepMs: OneOnOneShotPlan.LAYUP_STEP_MS,
            airDelayMs: stepsMs,
            driftX: ux * drift,
            driftZ: uz * drift,
            airMs: airMs
        )
        postDelayed({ [weak self] in
            guard let self = self else { return }
            if oneOnOneEnabled && sharedHorseBallOwner == .BOT && !botShotFrameRunning {
                botPullBack = 0.62
                invalidate()
            }
        }, stepsMs)
        return stepsMs + airMs / 2
    }

    /** Dunk pose for the whole jump: one frame that faces the basket from the take-off spot. */
    func chooseOneOnOneDunkFrame(characterId: String, facing: TripleShotPlayerRenderer.Facing, avoid: Int) -> Int {
        guard let dunks = TripleShotCharacterVisualCatalog.find(characterId: characterId)?.dunks else { return -1 }
        if dunks.isEmpty { return -1 }
        // `indices.filter { ... }.ifEmpty { indices.toList() }`, then `filter { it != avoid }.ifEmpty { matching }`.
        var matching = dunks.indices.filter { dunks[$0].facing == facing }
        if matching.isEmpty { matching = Array(dunks.indices) }
        var pool = matching.filter { $0 != avoid }
        if pool.isEmpty { pool = matching }
        return pool[KotlinRandom(seed: ASystem.nanoTime()).nextInt(pool.count)]
    }

    /** The human dunker's raised hand, in metres, for a block during the computer's dunk. */
    func oneOnOneHumanBlockReachesBall(ball: CourtPoint) -> Bool {
        if ASystem.nanoTime() >= oneOnOneHumanBlockUntilNanos { return false }
        let feet = oneOnOneFeetWorld(human: true)
        let lift = oneOnOneHumanJumpOffsetPx() / density * 0.012
        // The old reach of a height-75 player (+0.30 m), grown or shrunk with the real height (PlayerBody).
        let reachTop = lift + PlayerBody.forHeight(referenceM: Self.ONE_ON_ONE_STANDING_REACH_M + 0.30, heightM: oneOnOneHumanHeightM)
        let horizontal = khypot(ball.x - feet.x, ball.z - feet.z)
        return horizontal <= Self.ONE_ON_ONE_DUNK_BLOCK_REACH_M && ball.y <= reachTop + 0.15
    }

    /**
     * World-space dunk for the human and the computer player (owner item 10). From the take-off spot the body
     * travels through the air to the rim (sideways and in depth), the ball stays in the dunking hand until the
     * hand is over the rim, and only then is it pushed down through the hoop. One jump, one dunk pose, and the
     * dunker lands under the rim where the jump ended: nothing snaps back.
     *
     * [made] false (human only): the ball comes off the front of the rim at contact and stays live.
     *
     * Kotlin's local funs `clearDunk`, `handSocketNow` and `startLooseFromHand` are closures that capture the view
     * weakly (the animator that keeps them is owned by the view); `result` reads no view state.
     */
    func runOneOnOneWorldDunk(human: Bool, made: Bool, onEnd: @escaping (ShotResult) -> Void) {
        let hoop = worldHoop()
        let takeoff = oneOnOneFeetWorld(human: human)
        let actorX = human ? playerX : botX
        let actorFoot = human ? playerFootY : botFootY
        let facing = shotFacingFor(actorX: actorX, actorFootY: actorFoot, fallback: human ? humanCourtFacing : botCourtFacing)
        let mirror = facing == TripleShotPlayerRenderer.Facing.SIDE &&
            hoopScreenDirection(actorX: actorX, actorFootY: actorFoot).x < 0
        if human {
            oneOnOneHumanDunkAnimator?.cancel()
            oneOnOneHumanDunkFrameIndex = chooseOneOnOneDunkFrame(characterId: humanCharacterId, facing: facing, avoid: -1)
            oneOnOneHumanDunkFacing = facing
            oneOnOneHumanDunkMirrorX = mirror
            oneOnOneHumanDunkLiftPx = 0
            oneOnOneHumanDunkBallWorld = nil
            oneOnOneHumanDunkActive = true
            oneOnOneHumanActiveFinish = .DUNK
        } else {
            oneOnOneBotDunkFrameIndex = chooseOneOnOneDunkFrame(characterId: botCharacterId, facing: facing,
                                                                avoid: oneOnOneBotLastDunkFrameIndex)
            if oneOnOneBotDunkFrameIndex >= 0 { oneOnOneBotLastDunkFrameIndex = oneOnOneBotDunkFrameIndex }
            oneOnOneBotDunkFacing = facing
            oneOnOneBotDunkMirrorX = mirror
            oneOnOneBotDunkLiftPx = 0
            oneOnOneBotDunkBallWorld = nil
            oneOnOneBotDunkActive = true
            oneOnOneBotDunkBlocked = false
            oneOnOneBotActiveFinish = .DUNK
        }

        // Where must the feet be so that the dunking hand (this pose's ball socket) is over the rim?
        let state = human ? humanRendererState() : botRendererState()
        let socket = gpuWorld.actorSocket(
            actor: TripleShotWorldActor(id: human ? "human" : "bot", position: CourtPoint(x: takeoff.x, y: 0, z: takeoff.z),
                                        state: state),
            inFront: facing != TripleShotPlayerRenderer.Facing.BACK
        )
        let handOffsetX = socket.x - takeoff.x
        let handOffsetZ = socket.z - takeoff.z
        // The ball over the front half of the ring on the side the dunker comes from and the body in front of the ring,
        // never under it with the arms coming up through it (game/DunkPath.feetAtContact, owner 2026-12-02).
        let awayX = takeoff.x - hoop.x
        let awayZ = (takeoff.z - hoop.z).coerceAtLeast(abs(awayX) * 0.6).coerceAtLeast(0.05)
        let awayLen = khypot(awayX, awayZ)
        let feetAtContact = DunkPath.feetAtContact(handOffX: handOffsetX, handOffZ: handOffsetZ, rimX: hoop.x, rimZ: hoop.z,
                                                   dirX: awayX / awayLen, dirZ: awayZ / awayLen)
        let feetX = feetAtContact.first
        let feetZ = feetAtContact.second
        var contactX = feetX
        var contactZ = feetZ.coerceAtLeast(hoop.z - Self.ONE_ON_ONE_DUNK_MAX_BEHIND_RIM_M)
        var travelX = contactX - takeoff.x
        var travelZ = contactZ - takeoff.z
        let travel = khypot(travelX, travelZ)
        if travel > Self.ONE_ON_ONE_DUNK_MAX_AIR_TRAVEL_M {
            travelX *= Self.ONE_ON_ONE_DUNK_MAX_AIR_TRAVEL_M / travel
            travelZ *= Self.ONE_ON_ONE_DUNK_MAX_AIR_TRAVEL_M / travel
            contactX = takeoff.x + travelX
            contactZ = takeoff.z + travelZ
        }
        let travelLength = khypot(travelX, travelZ).coerceAtLeast(0.001)
        let landX = contactX + travelX / travelLength * Self.ONE_ON_ONE_DUNK_CARRY_M
        let landZ = (contactZ + travelZ / travelLength * Self.ONE_ON_ONE_DUNK_CARRY_M)
            .coerceAtLeast(hoop.z - Self.ONE_ON_ONE_DUNK_MAX_BEHIND_RIM_M)
        let liftM = (hoop.y + Self.ONE_ON_ONE_DUNK_HAND_OVER_RIM_M - socket.y)
            .coerceIn(Self.ONE_ON_ONE_DUNK_MIN_LIFT_M, Self.ONE_ON_ONE_DUNK_MAX_LIFT_M)
        // The ball rises in front of the rim, is above it before it is over the ring, then reaches over (game/DunkPath,
        // owner 2026-12-02). A take-off with the ball already over the ring first drifts out of it while rising.
        let takeOffShift = DunkPath.takeOffShift(handX: socket.x, handZ: socket.z, contactX: contactX + handOffsetX,
                                                 contactZ: contactZ + handOffsetZ, rimX: hoop.x, rimZ: hoop.z)
        let outX = takeOffShift.first
        let outZ = takeOffShift.second
        let riseFromX = takeoff.x + outX
        let riseFromZ = takeoff.z + outZ
        let dunkGlide = DunkPath.plan(
            handX: riseFromX + handOffsetX, handZ: riseFromZ + handOffsetZ, contactX: contactX + handOffsetX,
            contactZ: contactZ + handOffsetZ, rimX: hoop.x, rimZ: hoop.z, liftM: liftM, apexAboveRimM: socket.y + liftM - hoop.y)
        let contactT = OneOnOneShotPlan.DUNK_CONTACT_T
        let liftPxPerMetre = density / 0.012
        // The closures below read the final values of these locals (they never change after this point).
        let flightX = travelX
        let flightZ = travelZ
        let finalContactX = contactX
        let finalContactZ = contactZ
        ALog.i(
            "TRIPLE_PLAY",
            "dunk human=\(human) made=\(made) takeoff=\(javaString(takeoff.x)),\(javaString(takeoff.z)) " +
                "contact=\(javaString(contactX)),\(javaString(contactZ)) " +
                "land=\(javaString(landX)),\(javaString(landZ)) lift=\(javaString(liftM)) handY=\(javaString(socket.y)) " +
                "distance=\(javaString(khypot(takeoff.x - hoop.x, takeoff.z - hoop.z)))"
        )

        var finished = false
        var netKicked = false
        var looseStarted = false
        var pushFrom: CourtPoint? = nil

        func result(_ scored: Bool) -> ShotResult {
            return ShotResult(
                outcome: ShotOutcome(made: scored, targetOffsetX: 0, targetOffsetY: 0, quality: scored ? 1 : 0),
                kind: scored ? ShotKind.SWISH : ShotKind.RIM_OUT,
                rimHits: scored ? 0 : 1,
                backboardHits: 0
            )
        }

        let clearDunk: () -> Void = { [weak self] in
            guard let self = self else { return }
            if human {
                oneOnOneHumanDunkActive = false
                oneOnOneHumanDunkAnimator = nil
                oneOnOneHumanDunkLiftPx = 0
                oneOnOneHumanDunkBallWorld = nil
                oneOnOneHumanActiveFinish = .JUMPER
            } else {
                oneOnOneBotDunkActive = false
                oneOnOneBotDunkAnimator = nil
                oneOnOneBotDunkLiftPx = 0
                oneOnOneBotDunkBallWorld = nil
                oneOnOneBotActiveFinish = .JUMPER
            }
        }

        let handSocketNow: () -> CourtPoint = { [weak self] in
            guard let self = self else { return hoop }
            let now = human ? humanRendererState() : botRendererState()
            let feet = oneOnOneFeetWorld(human: human)
            let lift = (human ? oneOnOneHumanDunkLiftPx : oneOnOneBotDunkLiftPx) / liftPxPerMetre
            return gpuWorld.actorSocket(
                actor: TripleShotWorldActor(id: human ? "human" : "bot", position: CourtPoint(x: feet.x, y: lift, z: feet.z),
                                            state: now),
                inFront: facing != TripleShotPlayerRenderer.Facing.BACK
            )
        }

        let startLooseFromHand: (Bool) -> Void = { [weak self] awayFromHuman in
            guard let self = self else { return }
            if looseStarted { return }
            looseStarted = true
            let hand = handSocketNow()
            let outX: Float
            let outZ: Float
            if awayFromHuman {
                let blocker = oneOnOneFeetWorld(human: true)
                let ax = hand.x - blocker.x
                let az = hand.z - blocker.z
                let al = khypot(ax, az).coerceAtLeast(0.001)
                outX = ax / al
                outZ = az / al
            } else {
                outX = -flightX / travelLength
                outZ = -flightZ / travelLength
            }
            if human { oneOnOneHumanDunkBallWorld = nil } else { oneOnOneBotDunkBallWorld = nil }
            startOneOnOneLooseBall(
                x: human ? ballX : botBallX,
                y: human ? ballY : botBallY,
                vx: 0,
                vy: 0,
                claimDelaySeconds: Self.ONE_ON_ONE_REBOUND_CLAIM_MIN_AGE_SECONDS,
                worldStart: hand,
                worldVelocity: CourtPoint(x: outX * 2.1, y: 1.5, z: outZ * 2.1)
            )
        }

        let animator = AValueAnimator.ofFloat(0, 1)
        animator.duration = OneOnOneShotPlan.DUNK_AIR_MS
        animator.interpolator = ALinearInterpolator()
        animator.addUpdateListener { [weak self] animation in
            guard let self = self else { return }
            if finished { return }
            let t = animation.animatedValueFloat.coerceIn(0, 1)
            let feetX: Float
            let feetZ: Float
            let lift: Float
            if t <= contactT {
                let u = t / contactT
                let g = DunkPath.glide01(rise01: u, glide: dunkGlide)
                let out: Float = dunkGlide.clearRise01 > 0 ? (u / dunkGlide.clearRise01).coerceIn(0, 1) : 1
                feetX = takeoff.x + outX * out + (finalContactX - riseFromX) * g
                feetZ = takeoff.z + outZ * out + (finalContactZ - riseFromZ) * g
                let k = (t - contactT) / contactT
                lift = liftM * (1 - k * k)
            } else {
                let u = (t - contactT) / (1 - contactT)
                let eased = 1 - (1 - u) * (1 - u)
                feetX = finalContactX + (landX - finalContactX) * eased
                feetZ = finalContactZ + (landZ - finalContactZ) * eased
                lift = liftM * (1 - u * u)
            }
            setOneOnOneFeetWorld(human: human, x: feetX, z: feetZ)
            if human { oneOnOneHumanDunkLiftPx = lift * liftPxPerMetre } else { oneOnOneBotDunkLiftPx = lift * liftPxPerMetre }

            if !human && !oneOnOneBotDunkBlocked && !looseStarted && t <= contactT + 0.04 {
                let hand = handSocketNow()
                if oneOnOneHumanBlockReachesBall(ball: hand) {
                    oneOnOneBotDunkBlocked = true
                    oneOnOneBotShotBlocked = true
                    oneOnOneBlockEventListener?(true)
                    startLooseFromHand(true)
                    let callback = botShotOnEnd
                    botShotOnEnd = nil
                    callback?(result(false))
                }
            }

            if t >= contactT && !looseStarted {
                if made {
                    if !netKicked {
                        netKicked = true
                        // A dunk pulls the net down hard, along the dunker's run (world x / z).
                        netReaction.trigger(kind: NetReaction.Kind.DUNK, nowNanos: ASystem.nanoTime(), strength01: 1,
                                            dirX: flightX, dirZ: flightZ)
                        playBallSwish()
                    }
                    // Kotlin `pushFrom ?: handSocketNow().also { pushFrom = it; Log.i(...) }`.
                    let from: CourtPoint
                    if let pushed = pushFrom {
                        from = pushed
                    } else {
                        let it = handSocketNow()
                        pushFrom = it
                        ALog.i(
                            "TRIPLE_PLAY",
                            "dunkContact human=\(human) hand=\(javaString(it.x)),\(javaString(it.y)),\(javaString(it.z)) " +
                                "rim=\(javaString(hoop.x)),\(javaString(hoop.y)),\(javaString(hoop.z)) " +
                                "handToRimM=\(javaString(khypot(it.x - hoop.x, it.z - hoop.z)))"
                        )
                        from = it
                    }
                    // The hand pushes the ball over the ring's opening and down through its middle; then it falls.
                    let afterS = (t - contactT) * OneOnOneShotPlan.DUNK_AIR_MS.toFloat() / 1000
                    let centre = DunkPath.push01(t01: (afterS / Self.ONE_ON_ONE_DUNK_PUSH_SECONDS).coerceIn(0, 1)).first
                    let pushedBallY =
                        (kmax(from.y, hoop.y + 0.05) - Self.ONE_ON_ONE_DUNK_PUSH_SPEED * afterS - 4.9 * afterS * afterS)
                            .coerceAtLeast(0.2)
                    let ballPoint = CourtPoint(
                        x: from.x + (hoop.x - from.x) * centre,
                        y: pushedBallY,
                        z: from.z + (hoop.z - from.z) * centre
                    )
                    if human { oneOnOneHumanDunkBallWorld = ballPoint } else { oneOnOneBotDunkBallWorld = ballPoint }
                } else {
                    // Off the front of the rim: the ball stays live for a rebound.
                    triggerRimShake(impactSpeed: dp(v: 260))
                    ballSound(kind: BasketballAudio.Contact.RIM, strength01: 1)
                    startLooseFromHand(false)
                    let callback = shotOnEnd
                    shotOnEnd = nil
                    callback?(result(false))
                }
            }
            invalidate()
        }
        animator.addListener(AAnimatorListenerAdapter(
            onEnd: { [weak self] _ in
                guard let self = self else { return }
                if finished { return }
                finished = true
                let scored = made && !looseStarted
                let pushedBall = human ? oneOnOneHumanDunkBallWorld : oneOnOneBotDunkBallWorld
                clearDunk()
                if scored {
                    if human { ballVisible = false } else { botBallVisible = false }
                    // The dunked ball falls on under the basket and stays there until it is taken back.
                    if let pushedBall = pushedBall {
                        startOneOnOneDeadBall(start: pushedBall, velocity: CourtPoint(x: 0, y: -3, z: 0.6), reason: "dunk")
                    }
                }
                let callback = human ? shotOnEnd : botShotOnEnd
                if human { shotOnEnd = nil } else { botShotOnEnd = nil }
                invalidate()
                if !looseStarted { callback?(result(scored)) }
            },
            onCancel: { [weak self] _ in
                guard let self = self else { return }
                finished = true
                clearDunk()
                invalidate()
            }
        ))
        if human {
            shotOnEnd = onEnd
            oneOnOneHumanDunkAnimator = animator
        } else {
            botShotOnEnd = onEnd
            oneOnOneBotDunkAnimator = animator
        }
        animator.start()
    }

    /**
     * Owner item 5: after the ball leaves the hand it flew too fast. 1-on-1 flights now take about 1.0 s
     * from close in to 1.35 s from three (a layup 0.6-0.8 s), measured from the real hand to the basket.
     */
    func oneOnOneFlightSecondsFrom(release: CourtPoint, finish: OneOnOneDriveFinish) -> Float {
        let hoop = worldHoop()
        let distance = khypot(release.x - hoop.x, release.z - hoop.z)
        if finish == .LAYUP {
            return OneOnOneShotPlan.layupFlightSeconds(horizontalDistanceM: distance)
        } else {
            return OneOnOneShotPlan.jumperFlightSeconds(horizontalDistanceM: distance)
        }
    }

    func animateOneOnOneHumanShot(
        skill: ShotSkill,
        pullBackAtRelease: Float,
        finish: OneOnOneDriveFinish = .JUMPER,
        onEnd: @escaping (ShotResult) -> Void
    ) {
        if !oneOnOneEnabled || sharedHorseBallOwner != .HUMAN { return }
        oneOnOneHumanShotBlocked = false
        if finish == .DUNK {
            if width <= 0 || height <= 0 {
                post { [weak self] in
                    self?.animateOneOnOneHumanShot(skill: skill, pullBackAtRelease: pullBackAtRelease, finish: finish, onEnd: onEnd)
                }
                return
            }
            // Owner item 7/10: the dunk is the body reaching the rim with the ball in the hand, not a throw.
            // A made percentage roll arrives as an error-free skill; anything else comes off the rim.
            let made = abs(skill.aimError) < 0.0005 && abs(skill.powerError) < 0.0005 && abs(skill.arcError) < 0.0005
            cancelShotSimulation(callEnd: false)
            cancelOneOnOneHumanDunk()
            playerMoveAnimator?.cancel()
            ballVisible = true
            runOneOnOneWorldDunk(human: true, made: made) { [weak self] result in
                guard let self = self else { return }
                horseHumanStation = nil
                shotGuidesVisible = false
                oneOnOneSuppressShotGuideDrawing = false
                horseFreeMoveEnabled = true
                pullBack = 0
                fineAim = 0
                onEnd(result)
            }
            return
        }
        // A quick shooter can release before the pre-shot pull threshold lingered long enough.
        // Re-check real geometry at release so a close defender can still jump after the ball is up.
        maybeStartOneOnOneBotContest()
        if oneOnOneBotContestActive {
            let now = ASystem.nanoTime()
            oneOnOneBotJumpStartedAtNanos = now
            oneOnOneBotJumpUntilNanos = now + Self.ONE_ON_ONE_JUMP_MS * 1_000_000
            oneOnOneBotJumpHeightMultiplier = Self.ONE_ON_ONE_BOT_BLOCK_JUMP_MULTIPLIER
        }
        animateHorseShot(
            skill: skill,
            pullBackAtRelease: pullBackAtRelease,
            hot: false,
            oneOnOneFinish: finish
        ) { [weak self] result in
            guard let self = self else { return }
            postDelayed({ [weak self] in
                guard let self = self else { return }
                oneOnOneBotContestActive = false
                botPullBack = 0
                invalidate()
            }, 60)
            horseHumanStation = nil
            shotGuidesVisible = false
            oneOnOneSuppressShotGuideDrawing = false
            horseFreeMoveEnabled = true
            onEnd(result)
        }
    }

    // MARK: - Block lane, chase-down, block attempt, steals (Kotlin 4167-4360)

    /**
     * Used by the gesture-only defender control. During the opponent gather / very early flight a
     * double tap means BLOCK. Once the ball is clearly beyond the normal hand-contact window, the
     * same gesture becomes a pure rebound jump instead.
     */
    func oneOnOneHumanInBlockLane() -> Bool {
        if !oneOnOneEnabled || sharedHorseBallOwner != .BOT || width <= 0 || height <= 0 {
            return false
        }
        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_PLANE_Y)
        let shotDx = hoop.x - botX
        let shotDy = hoop.y - botFootY
        let shotLen = ksqrt(shotDx * shotDx + shotDy * shotDy).coerceAtLeast(1)
        let ux = shotDx / shotLen
        let uy = shotDy / shotLen
        let defDx = playerX - botX
        let defDy = playerFootY - botFootY
        let forward = defDx * ux + defDy * uy
        let lateral = abs(defDx * uy - defDy * ux)
        let maxForward = dp(v: 106 + 30 * (Float(oneOnOneHumanBlockRating) / 100))
        let maxLateral = dp(v: 36 + 18 * (Float(oneOnOneHumanBlockRating) / 100))
        return (forward >= -dp(v: 5) && forward <= maxForward) && lateral <= maxLateral
    }

    /**
     * A dunk can still be chased down from the side/behind. Ordinary jump-shots keep the tighter
     * lane test, but once Maya has committed to a dunk the defender only needs to get physically
     * close enough to the live finish to TRY a block. The actual result is still decided later by
     * the real raised-hand vs ball overlap, so this does not grant a magnetic chase-down block.
     */
    func oneOnOneHumanCanChaseDunkBlock() -> Bool {
        if !oneOnOneBotDunkActive || width <= 0 || height <= 0 { return false }

        let dx = botX - playerX
        let dy = (botFootY - playerFootY) * Self.ONE_ON_ONE_COLLISION_Y_SCALE
        let bodyDistance = ksqrt(dx * dx + dy * dy)

        // Give a defender who reacts quickly enough a real chase-down chance, but do not let a
        // player jump from the opposite side of the court and magically reach the dunking hand.
        let jumpRating01 = Float(oneOnOneHumanJumpRating.coerceIn(0, 100)) / 100
        let blockRating01 = Float(oneOnOneHumanBlockRating.coerceIn(0, 100)) / 100
        let maxDistance =
            dp(
                v: Self.ONE_ON_ONE_DUNK_CHASE_BLOCK_BASE_DISTANCE_DP +
                    Self.ONE_ON_ONE_DUNK_CHASE_BLOCK_JUMP_BONUS_DP * jumpRating01 +
                    Self.ONE_ON_ONE_DUNK_CHASE_BLOCK_RATING_BONUS_DP * blockRating01
            )
        return bodyDistance <= maxDistance
    }

    func oneOnOneHumanShouldAttemptBlock() -> Bool {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .BOT ||
            oneOnOneLooseBallActive {
            return false
        }

        // Important for the "I thought I was beaten, sprinted back and got it" moment: during a
        // dunk, do not require the defender to already occupy the normal shot lane before the jump
        // input is accepted. They may close the distance while Maya is rising and then jump.
        if oneOnOneBotDunkActive { return oneOnOneHumanCanChaseDunkBlock() }

        if !oneOnOneHumanInBlockLane() { return false }

        if !botShotFrameRunning {
            return botPullBack >= Self.ONE_ON_ONE_DEFENSE_BLOCK_GATHER_PULL
        }

        let elapsed = botPhysicsState?.elapsedSeconds ?? 0
        return elapsed <= Self.ONE_ON_ONE_DEFENSE_BLOCK_EARLY_FLIGHT_SECONDS
    }

    /** Timed defensive jump/contest window. The actual block is a ball-vs-hand collision. */
    @discardableResult
    func oneOnOneHumanBlockAttempt() -> Bool {
        let validGeometry =
            oneOnOneBotDunkActive ? oneOnOneHumanCanChaseDunkBlock()
            : oneOnOneHumanInBlockLane()
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .BOT ||
            !validGeometry ||
            oneOnOneHumanBlockUntilNanos > ASystem.nanoTime() {
            return false
        }

        let now = ASystem.nanoTime()
        oneOnOneHumanBlockUntilNanos =
            now + Self.ONE_ON_ONE_HUMAN_BLOCK_WINDOW_MS * 1_000_000
        oneOnOneHumanJumpStartedAtNanos = now
        oneOnOneHumanJumpUntilNanos = now + Self.ONE_ON_ONE_JUMP_MS * 1_000_000
        oneOnOneHumanJumpHeightMultiplier = Self.ONE_ON_ONE_BLOCK_JUMP_MULTIPLIER
        invalidate()
        postDelayed({ [weak self] in self?.invalidate() }, Self.ONE_ON_ONE_HUMAN_BLOCK_WINDOW_MS + 20)
        return true
    }

    /**
     * 1v1 steal is movement-driven. If the human deliberately closes toward the live ball, Maya
     * automatically reaches once the hand is genuinely close enough. Moving away never triggers
     * a steal, so the gesture remains intuitive instead of becoming a hidden proximity lottery.
     *
     * Unused in Android too (no callers); kept for API parity.
     */
    func maybeStartOneOnOneHumanAutoSteal(moveDx: Float, moveDy: Float) {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .BOT ||
            botShotFrameRunning ||
            oneOnOneLooseBallActive ||
            oneOnOneHumanStealResolvePosted {
            return
        }

        let now = ASystem.nanoTime()
        if now < oneOnOneHumanStealCooldownUntilNanos ||
            now < oneOnOneHumanStealUntilNanos {
            return
        }

        let liveBall = heldBotBallPosition()
        let toBallX = liveBall.x - playerX
        let toBallY = liveBall.y - (playerFootY - dp(v: 68))
        let moveLen = ksqrt(moveDx * moveDx + moveDy * moveDy)
        let ballLen = ksqrt(toBallX * toBallX + toBallY * toBallY)
        if moveLen < dp(v: 1.5) || ballLen < 1 { return }

        let towardBall = (moveDx * toBallX + moveDy * toBallY) / (moveLen * ballLen)
        if towardBall < Self.ONE_ON_ONE_AUTO_STEAL_MIN_TOWARD_DOT { return }

        let effectiveSteal =
            ((Float(oneOnOneHumanStealRating) * 0.80 + Float(oneOnOneHumanAgilityRating) * 0.20) -
                Float(oneOnOneBotBallHandlingRating - 50) * 0.34)
                .coerceIn(8, 100)
        let nearSide =
            oneOnOneBallOnDefenderSide(defenderX: playerX, handlerX: botX, ballX: liveBall.x)
        let sideScale: Float = nearSide ? 1 : 0.55
        let triggerReach = dp(v: (28 + 18 * (effectiveSteal / 100)) * sideScale)
        if ballLen > triggerReach { return }

        oneOnOneHumanStealAttempt()
    }

    /**
     * What the person's steal did, for the status line (owner 2026-12-04: "I couldn't steal. Not sure maybe how to do
     * it. I tried to tap the ball, but couldn't."). Every defensive tap is answered: the player reaches at once, or runs
     * to the ball and reaches as soon as it is close enough; then the reach knocks the ball loose, touches it while the
     * dribbler keeps it, falls short, or meets the dribbler's body.
     */
    enum OneOnOneStealEvent: String, KotlinEnum {
        case REACH
        case RUN
        case KNOCKED
        case KEPT
        case SHORT
        case AROUND_BODY
        case GAVE_UP
    }

    func setOneOnOneStealEventListener(listener: ((OneOnOneStealEvent) -> Void)?) {
        oneOnOneStealEventListener = listener
    }

    /// Kotlin positional call form `setOneOnOneStealEventListener(listener)`.
    func setOneOnOneStealEventListener(_ listener: ((OneOnOneStealEvent) -> Void)?) {
        setOneOnOneStealEventListener(listener: listener)
    }

    func emitOneOnOneStealEvent(_ event: OneOnOneStealEvent) {
        ALog.i("TRIPLE_PLAY", "steal event=\(event.name)")
        oneOnOneStealEventListener?(event)
    }

    /** The person's feet against the bot's ball on the floor, in world metres (game/StealReach). */
    struct StealGeometry {
        let feetToBallM: Float
        let aroundBody: Bool
        let inReach: Bool
        let ballX: Float
        let ballZ: Float
        let ballY: Float
    }

    func oneOnOneHumanStealGeometry() -> StealGeometry {
        let feet = oneOnOneFeetWorld(human: true)
        let handler = oneOnOneFeetWorld(human: false)
        let ball = botShotPresentation.held
        let gap = khypot(ball.x - feet.x, ball.z - feet.z)
        let around = StealReach.aroundBody(defX: feet.x, defZ: feet.z, handlerX: handler.x, handlerZ: handler.z, ballX: ball.x, ballZ: ball.z)
        let inReach = StealReach.handGetsThere(feetToBallM: gap, heightM: oneOnOneHumanHeightM, aroundBody: around) &&
            StealReach.ballLowEnough(ballHeightM: ball.y, heightM: oneOnOneHumanHeightM)
        return StealGeometry(feetToBallM: gap, aroundBody: around, inReach: inReach, ballX: ball.x, ballZ: ball.z, ballY: ball.y)
    }

    func oneOnOneHumanMayGoForTheBall() -> Bool {
        return oneOnOneEnabled && sharedHorseBallOwner == .BOT && !botShotFrameRunning && !oneOnOneLooseBallActive
    }

    /**
     * A defensive tap in 1-on-1 (anywhere on the court): reach now when the ball is close enough, otherwise run to it and
     * reach as soon as it is (a swipe takes the control back). A tap while the arm is still out reaches again once it
     * is back. Returns false when there is nothing to steal (no live dribble).
     */
    @discardableResult
    func oneOnOneHumanStealTap() -> Bool {
        if !oneOnOneHumanMayGoForTheBall() { return false }
        let now = ASystem.nanoTime()
        if oneOnOneStealChaseUntilNanos > now {
            // Already running to the ball: a second tap keeps the run going.
            oneOnOneStealChaseUntilNanos = now + TeamStealRules.CHASE_MAX_MS * 1_000_000
            return true
        }
        if oneOnOneHumanStealResolvePosted || now < oneOnOneHumanStealCooldownUntilNanos {
            if !oneOnOneStealTapQueued {
                oneOnOneStealTapQueued = true
                let waitMs: Int64 = ((oneOnOneHumanStealCooldownUntilNanos &- now) / 1_000_000)
                    .coerceIn(Self.ONE_ON_ONE_STEAL_CONTACT_DELAY_MS, Self.ONE_ON_ONE_STEAL_COOLDOWN_MS) + 10
                ALog.i("TRIPLE_PLAY", "steal tap waits \(waitMs) ms for the arm")
                postDelayed({ [weak self] in
                    guard let self = self else { return }
                    self.oneOnOneStealTapQueued = false
                    self.oneOnOneHumanStealTap()
                }, waitMs)
            }
            return true
        }
        let g = oneOnOneHumanStealGeometry()
        if g.inReach {
            if oneOnOneHumanStealAttempt() { emitOneOnOneStealEvent(.REACH) }
            return true
        }
        ALog.i("TRIPLE_PLAY", "steal run feetToBallM=\(AFormat.format("%.2f", g.feetToBallM)) aroundBody=\(g.aroundBody) " +
            "reachM=\(AFormat.format("%.2f", StealReach.reachM(heightM: oneOnOneHumanHeightM, aroundBody: g.aroundBody)))")
        oneOnOneStealChaseUntilNanos = now + TeamStealRules.CHASE_MAX_MS * 1_000_000
        oneOnOneStealChaseBestGapM = g.feetToBallM
        oneOnOneStealChaseBestAtNanos = now
        removeCallbacks(oneOnOneStealChaseFrame)
        postOnAnimation(oneOnOneStealChaseFrame)
        emitOneOnOneStealEvent(.RUN)
        return true
    }

    /** A swipe steers the player again: the run to the ball stops. */
    func cancelOneOnOneStealChase() {
        if oneOnOneStealChaseUntilNanos == 0 { return }
        oneOnOneStealChaseUntilNanos = 0
        removeCallbacks(oneOnOneStealChaseFrame)
        ALog.i("TRIPLE_PLAY", "steal run stopped by a swipe")
    }

    /** One frame of the run to the ball: the person's top speed, around nothing (1-on-1 has only the dribbler). */
    func stepOneOnOneStealChase() {
        if oneOnOneStealChaseUntilNanos == 0 { return }
        if !oneOnOneHumanMayGoForTheBall() {
            oneOnOneStealChaseUntilNanos = 0
            return
        }
        let now = ASystem.nanoTime()
        let g = oneOnOneHumanStealGeometry()
        if g.feetToBallM < oneOnOneStealChaseBestGapM - Self.ONE_ON_ONE_STEAL_RUN_PROGRESS_M {
            oneOnOneStealChaseBestGapM = g.feetToBallM
            oneOnOneStealChaseBestAtNanos = now
        }
        // Blocked by the dribbler's body just short of the ball: reach anyway, so the run always ends in a try (the
        // reach then says whether the hand got there).
        let stuck = now &- oneOnOneStealChaseBestAtNanos > Self.ONE_ON_ONE_STEAL_RUN_STUCK_MS * 1_000_000 &&
            g.feetToBallM <= StealReach.handReachM(heightM: oneOnOneHumanHeightM) + Self.ONE_ON_ONE_STEAL_RUN_BLOCKED_M
        if (g.inReach || stuck) && !oneOnOneHumanStealResolvePosted && now >= oneOnOneHumanStealCooldownUntilNanos {
            oneOnOneStealChaseUntilNanos = 0
            if stuck && !g.inReach { ALog.i("TRIPLE_PLAY", "steal run blocked feetToBallM=\(AFormat.format("%.2f", g.feetToBallM))") }
            if oneOnOneHumanStealAttempt() { emitOneOnOneStealEvent(.REACH) }
            return
        }
        if now >= oneOnOneStealChaseUntilNanos {
            oneOnOneStealChaseUntilNanos = 0
            ALog.i("TRIPLE_PLAY", "steal run gave up feetToBallM=\(AFormat.format("%.2f", g.feetToBallM))")
            emitOneOnOneStealEvent(.GAVE_UP)
            return
        }
        if !g.inReach {
            // Toward the ball's spot on the floor, as the person would swipe (moveHumanFreeBy keeps the top speed).
            let foot = gpuWorld.project(p: oneOnOneFeetWorld(human: true))
            let target = gpuWorld.project(p: CourtPoint(x: g.ballX, y: 0, z: g.ballZ))
            if let foot = foot, let target = target {
                moveHumanFreeBy(dx: target.first - foot.first, dy: target.second - foot.second)
                oneOnOneHumanLastMoveNanos = now
                resolveBotHumanBodyCollision()
            }
        }
        postOnAnimation(oneOnOneStealChaseFrame)
    }

    /**
     * Starts a visible steal reach. The hand is judged a moment later against the ball as it is drawn, on the floor in
     * world metres (game/StealReach: the arm by the player's height plus the lunge, shorter around the dribbler's body);
     * a hand that gets there takes the ball by the person's Stealing against the bot's Ball handling (StealOdds). A
     * touch knocks the ball loose instead of teleporting possession.
     */
    @discardableResult
    func oneOnOneHumanStealAttempt() -> Bool {
        #if DEBUG
        do {
            let feet = oneOnOneFeetWorld(human: true)
            let ball = botShotPresentation.held
            ALog.i("TRIPLE_PLAY", "steal tap owner=\(sharedHorseBallOwner?.name ?? "null") botShot=\(botShotFrameRunning) loose=\(oneOnOneLooseBallActive) " +
                "posted=\(oneOnOneHumanStealResolvePosted) cooldownMs=\((oneOnOneHumanStealCooldownUntilNanos &- ASystem.nanoTime()) / 1_000_000) " +
                "feetToBallM=\(AFormat.format("%.2f", khypot(ball.x - feet.x, ball.z - feet.z))) ballY=\(AFormat.format("%.2f", ball.y)) " +
                "landscape=\(resources.configuration.orientation == AConfiguration.ORIENTATION_LANDSCAPE)")
        }
        #endif
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .BOT ||
            botShotFrameRunning ||
            oneOnOneLooseBallActive ||
            oneOnOneHumanStealResolvePosted {
            return false
        }

        let now = ASystem.nanoTime()
        if now < oneOnOneHumanStealCooldownUntilNanos {
            return false
        }
        oneOnOneHumanStealCooldownUntilNanos =
            now + Self.ONE_ON_ONE_STEAL_COOLDOWN_MS * 1_000_000
        oneOnOneHumanStealStartedAtNanos = now
        oneOnOneHumanStealUntilNanos = now + Self.ONE_ON_ONE_STEAL_REACH_MS * 1_000_000
        oneOnOneHumanStealPoseUntilNanos = now + StealReach.POSE_MS * 1_000_000
        ALog.i("TRIPLE_PLAY", "steal human pose start")
        oneOnOneHumanStealResolvePosted = true
        invalidate()

        postDelayed({ [weak self] in
            guard let self = self else { return }
            if !oneOnOneEnabled || !oneOnOneHumanStealResolvePosted { return }
            oneOnOneHumanStealResolvePosted = false
            if sharedHorseBallOwner != .BOT || oneOnOneLooseBallActive ||
                ASystem.nanoTime() < oneOnOneBotStealProtectedUntilNanos { return }

            let liveBall = heldBotBallPosition()
            // The hand must really get to the ball, judged on the floor in world metres for every screen shape (the
            // arm by the person's height and the lunge, shorter around the dribbler's body: game/StealReach); whether
            // it then takes it is the person's Stealing against the bot's Ball handling (StealOdds, owner 2026-12-03).
            let g = oneOnOneHumanStealGeometry()
            let hit = g.inReach
            // The Defender level sets how well the computer protects its dribble (StealOdds.personReachShare).
            let odds = StealOdds.personReachChance(stealing: oneOnOneHumanStealRating, ballHandling: oneOnOneBotBallHandlingRating,
                                                   level: oneOnOneDefense.level)
            let taken = hit && KotlinRandom.Default.nextFloat() < odds
            ALog.i(
                "TRIPLE_PLAY",
                "steal human reach level=\(oneOnOneDefense.level.name) hit=\(hit) feetToBallM=\(AFormat.format("%.2f", g.feetToBallM)) ballY=\(AFormat.format("%.2f", g.ballY)) aroundBody=\(g.aroundBody) " +
                    "reachM=\(AFormat.format("%.2f", StealReach.reachM(heightM: oneOnOneHumanHeightM, aroundBody: g.aroundBody))) heightM=\(javaString(oneOnOneHumanHeightM))" +
                    " stealing=\(oneOnOneHumanStealRating) handling=\(oneOnOneBotBallHandlingRating) odds=\(AFormat.format("%.2f", odds)) taken=\(taken)" +
                    " landscape=\(resources.configuration.orientation == AConfiguration.ORIENTATION_LANDSCAPE)"
            )
            if taken {
                botMoveAnimator?.cancel()
                startOneOnOneStealDeflection(
                    liveBall: liveBall,
                    stealerHuman: true
                )
            }
            let event: OneOnOneStealEvent
            if taken {
                event = .KNOCKED
            } else if hit {
                event = .KEPT
            } else if g.aroundBody && StealReach.handGetsThere(feetToBallM: g.feetToBallM, heightM: oneOnOneHumanHeightM, aroundBody: false) {
                event = .AROUND_BODY
            } else {
                event = .SHORT
            }
            emitOneOnOneStealEvent(event)
            invalidate()
        }, Self.ONE_ON_ONE_STEAL_CONTACT_DELAY_MS)
        return true
    }

    // MARK: - Bot attack spot (dead), bot defensive positioning (Kotlin 4362-4457)

    /**
     * Bot drive target for the current possession. Human movement remains enabled while it runs.
     *
     * Unused in Android too (no callers); kept for API parity.
     */
    func moveOneOnOneBotToAttackSpot(
        seed: Int64,
        animate: Bool = true,
        onEnd: (() -> Void)? = nil
    ) {
        if !oneOnOneEnabled || sharedHorseBallOwner != .BOT {
            onEnd?()
            return
        }
        if width <= 0 || height <= 0 {
            post { [weak self] in self?.moveOneOnOneBotToAttackSpot(seed: seed, animate: animate, onEnd: onEnd) }
            return
        }

        let random = KotlinRandom(seed: seed ^ Self.ONE_ON_ONE_ATTACK_SEED_SALT)
        let candidates = [
            Station(id: "1V1_L", sourceX: 360, sourceY: 1120, distanceDifficulty: 0.52, zone: "one_on_one"),
            Station(id: "1V1_M", sourceX: 585, sourceY: 1135, distanceDifficulty: 0.40, zone: "one_on_one"),
            Station(id: "1V1_R", sourceX: 815, sourceY: 1090, distanceDifficulty: 0.58, zone: "one_on_one"),
            Station(id: "1V1_DEEP", sourceX: 475, sourceY: 1260, distanceDifficulty: 0.76, zone: "one_on_one")
        ]
        let station = candidates.kShuffled(random).first(where: { candidate in
            let p = sourcePointToView(sourceX: candidate.sourceX, sourceY: candidate.sourceY)
            let dx = p.x - playerX
            let dy = p.y - playerFootY
            return dx * dx + dy * dy >= dp(v: 72) * dp(v: 72)
        }) ?? candidates.kRandom(random)

        botCurrentStation = station
        botBallVisible = true
        let point = sourcePointToView(sourceX: station.sourceX, sourceY: station.sourceY)
        setBotPosition(x: point.x, y: point.y, animate: animate, onEnd: onEnd)
    }

    func updateOneOnOneBotDefensePosition(force: Bool) {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .HUMAN ||
            botShotFrameRunning ||
            botMoveAnimator?.isRunning == true ||
            ASystem.nanoTime() < oneOnOneBotStealUntilNanos {
            return
        }

        let now = ASystem.nanoTime()
        if !force && (now < oneOnOneBotContestRecoveryUntilNanos || now < oneOnOneBotReactionLockedUntilNanos) {
            oneOnOneBotDefenseLastUpdateNanos = now
            return
        }

        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_DEPTH_FOOT_Y)
        let dx = hoop.x - playerX
        let dy = hoop.y - playerFootY
        let length = ksqrt(dx * dx + dy * dy).coerceAtLeast(1)
        let defense01 = Float(oneOnOneBotDefenseRating) / 100
        let agility01 = Float(oneOnOneBotAgilityRating) / 100
        let speed01 = Float(oneOnOneBotSpeedRating) / 100

        let idleAgeMs: Int64 =
            oneOnOneHumanLastMoveNanos == 0 ? 0
            : ((now - oneOnOneHumanLastMoveNanos) / 1_000_000).coerceAtLeast(0)
        let idlePressure01 =
            (Float(idleAgeMs - Self.ONE_ON_ONE_IDLE_DEFENSE_WAIT_MS) /
                Float(Self.ONE_ON_ONE_IDLE_DEFENSE_CLOSE_MS)).coerceIn(0, 1)

        _ = defense01 // still declared in Kotlin; the cushion now comes from DefenseTuning

        // Standing still invites pressure. Close the gap gradually and shade toward the hand that
        // actually owns the live ball, rather than waiting for another MOVE event. The cushion and
        // how much standing still matters come from the chosen defender level (TOUGH = original).
        let spacingDp =
            oneOnOneDefense.spacingDp(
                defenseRating: oneOnOneBotDefenseRating,
                idlePressure01: idlePressure01,
                hoopDistanceDp: length / density
            )
        let spacing = dp(v: spacingDp)
        let liveBall = heldBallPosition()
        let ballSideBiasX =
            (liveBall.x - playerX) * (0.30 * idlePressure01 * oneOnOneDefense.idlePressureScale)
        let targetX = playerX + dx / length * spacing + ballSideBiasX
        let targetY = playerFootY + dy / length * spacing * 0.78

        let previous = oneOnOneBotDefenseLastUpdateNanos
        let dt: Float = previous == 0 ? Float(1) / Float(60)
            : ((now &- previous).toFloat() / Float(1_000_000_000)).coerceIn(0, 0.06)
        oneOnOneBotDefenseLastUpdateNanos = now
        // Owner item 5: never quicker than a human-controlled player with the same Speed rating.
        let closeOutMps = kmin(
            (Float(2.3) + speed01 * Float(2.2) + agility01 * Float(0.7)) * oneOnOneDefense.closeOutSpeedScale,
            OneOnOneShotPlan.runSpeedCapMps(speedRating: oneOnOneBotSpeedRating)
        )
        let bounded = limitedGroundMove(x: botX, y: botFootY, tx: targetX, ty: targetY,
                                        limit: closeOutMps * dt)
        botX = bounded.x; botFootY = bounded.y
        botX = botX.coerceIn(horseFreeMinX(), horseFreeMaxX())
        botFootY = clampHorseFreeY(x: botX, y: botFootY)
        botDribbleBouncePx = 0
        invalidate()
    }

    // MARK: - Bodies, collisions, box-out (Kotlin 4459-4683)

    /** The body's radius on the floor, world metres, by real height and build (game/PlayerBody.contactRadiusM). */
    func oneOnOneBodyRadiusM(human: Bool) -> Float {
        return human
            ? PlayerBody.contactRadiusM(heightM: oneOnOneHumanHeightM, strength: oneOnOneHumanStrengthRating, weight: oneOnOneHumanWeightRating)
            : PlayerBody.contactRadiusM(heightM: oneOnOneBotHeightM, strength: oneOnOneBotStrengthRating, weight: oneOnOneBotWeightRating)
    }

    /** The two bodies' feet can come no closer than this, world metres. */
    func oneOnOneContactDistanceM() -> Float {
        return oneOnOneBodyRadiusM(human: true) + oneOnOneBodyRadiusM(human: false)
    }

    /** The person's feet relative to the computer's, on the floor in world metres. */
    struct OneOnOneContact {
        let dx: Float
        let dz: Float
        let distanceM: Float
    }

    func oneOnOneContact() -> OneOnOneContact {
        let h = oneOnOneFeetWorld(human: true)
        let b = oneOnOneFeetWorld(human: false)
        let dx = h.x - b.x
        let dz = h.z - b.z
        return OneOnOneContact(dx: dx, dz: dz, distanceM: khypot(dx, dz))
    }

    /**
     * Pushes the two bodies apart on the floor (world metres) so their feet keep [minDistanceM]: the person moves
     * [humanShare] of the overlap, the computer the rest. [fallbackX] is the direction (+1/-1 sideways, from the
     * computer to the person) when the feet are on top of each other.
     */
    func separateOneOnOneBodies(minDistanceM: Float, humanShare: Float, fallbackX: Float) {
        let c = oneOnOneContact()
        if c.distanceM >= minDistanceM { return }
        let nx: Float = c.distanceM > 0.001 ? c.dx / c.distanceM : fallbackX
        let nz: Float = c.distanceM > 0.001 ? c.dz / c.distanceM : 0
        let overlap = minDistanceM - c.distanceM
        moveOneOnOneFeetWorldBy(human: true, dx: nx * overlap * humanShare, dz: nz * overlap * humanShare)
        moveOneOnOneFeetWorldBy(human: false, dx: -nx * overlap * (1 - humanShare), dz: -nz * overlap * (1 - humanShare))
    }

    func oneOnOneBodyRadiusDp(human: Bool) -> Float {
        let height = human ? oneOnOneHumanHeightRating : oneOnOneBotHeightRating
        let strength = human ? oneOnOneHumanStrengthRating : oneOnOneBotStrengthRating
        let weight = human ? oneOnOneHumanWeightRating : oneOnOneBotWeightRating
        let size01 = (Float(height) * 0.46 + Float(strength) * 0.20 + Float(weight) * 0.34) / 100
        return Float(22.0) + size01.coerceIn(0, 1) * 8.5
    }

    /**
     * 1v1 body contact is asymmetric on purpose: the defender has an anchoring advantage, so
     * repeatedly dragging straight through a same-strength defender does not bulldoze them to
     * the rim. Strength/height can still move a smaller defender a little, while a quick smaller
     * player pays for that lack of mass with much better movement elsewhere.
     */
    func resolveHumanBotBodyCollision() {
        if !oneOnOneEnabled || !botEnabled { return }
        // A dunker in the air flies over/past bodies on the floor; contact resumes after the landing.
        if oneOnOneHumanDunkActive || oneOnOneBotDunkActive { return }
        let crossoverScale: Float =
            ASystem.nanoTime() < oneOnOneHumanCrossoverUntilNanos
                ? Self.ONE_ON_ONE_CROSSOVER_COLLISION_SCALE
                : 1
        // On the floor in world metres by the players' real sizes (game/PlayerBody.contactRadiusM).
        let minDistanceM = oneOnOneContactDistanceM() * crossoverScale
        if oneOnOneContact().distanceM >= minDistanceM { return }

        let attackerPower =
            Float(oneOnOneHumanStrengthRating) * 0.48 +
                Float(oneOnOneHumanWeightRating) * 0.30 +
                Float(oneOnOneHumanSpeedRating) * 0.10 +
                Float(oneOnOneHumanHeightRating) * 0.12
        let defenderPower =
            Float(oneOnOneBotStrengthRating) * 0.36 +
                Float(oneOnOneBotWeightRating) * 0.28 +
                Float(oneOnOneBotDefenseRating) * 0.22 +
                Float(oneOnOneBotHeightRating) * 0.14 +
                Self.ONE_ON_ONE_DEFENDER_ANCHOR_BONUS
        let advantage = ((attackerPower - defenderPower) / 100).coerceIn(-0.75, 0.75)
        let defenderMoveShare =
            (Self.ONE_ON_ONE_BASE_DEFENDER_DISPLACEMENT_SHARE + advantage * 0.22)
                .coerceIn(0.035, 0.34)
        let attackerCorrectionShare = 1 - defenderMoveShare

        // Move both bodies away from the overlap instead of teleporting the defender. With equal
        // Maya ratings the defender gives only a small amount and the attacker has to go around.
        separateOneOnOneBodies(minDistanceM: minDistanceM, humanShare: attackerCorrectionShare, fallbackX: -1)

        clampHumanToHorseFreeBounds()
        botX = botX.coerceIn(horseFreeMinX(), horseFreeMaxX())
        botFootY = clampHorseFreeY(x: botX, y: botFootY)
    }

    /** Same contact rule with BOT as the attacker and the human as the planted defender. */
    func resolveBotHumanBodyCollision() {
        if !oneOnOneEnabled || !botEnabled { return }
        if oneOnOneHumanDunkActive || oneOnOneBotDunkActive { return }
        let minDistanceM = oneOnOneContactDistanceM()
        if oneOnOneContact().distanceM >= minDistanceM { return }

        let attackerPower =
            Float(oneOnOneBotStrengthRating) * 0.48 +
                Float(oneOnOneBotWeightRating) * 0.30 +
                Float(oneOnOneBotSpeedRating) * 0.10 +
                Float(oneOnOneBotHeightRating) * 0.12
        let defenderPower =
            Float(oneOnOneHumanStrengthRating) * 0.36 +
                Float(oneOnOneHumanWeightRating) * 0.28 +
                Float(oneOnOneHumanDefenseRating) * 0.22 +
                Float(oneOnOneHumanHeightRating) * 0.14 +
                Self.ONE_ON_ONE_DEFENDER_ANCHOR_BONUS
        let advantage = ((attackerPower - defenderPower) / 100).coerceIn(-0.75, 0.75)
        let defenderMoveShare =
            (Self.ONE_ON_ONE_BASE_DEFENDER_DISPLACEMENT_SHARE + advantage * 0.22)
                .coerceIn(0.035, 0.34)
        // Kotlin keeps `val attackerCorrectionShare = 1f - defenderMoveShare` here, unused since b0a04a9.

        // The person defends here: he gives defenderMoveShare, the computer the rest.
        separateOneOnOneBodies(minDistanceM: minDistanceM, humanShare: defenderMoveShare, fallbackX: -1)

        botX = botX.coerceIn(horseFreeMinX(), horseFreeMaxX())
        botFootY = clampHorseFreeY(x: botX, y: botFootY)
        clampHumanToHorseFreeBounds()
    }

    /**
     * Returns true when the human has established inside rebounding position, false when the bot
     * has it, and null when neither player is meaningfully boxing the other out. The important
     * nuance is spatial, not button-based: simply staying between the opponent and the basket can
     * make the next rebound harder for them.
     */
    func oneOnOneBoxOutOwner() -> Bool? {
        if !oneOnOneEnabled || !oneOnOneLooseBallActive || width <= 0 || height <= 0 { return nil }
        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_DEPTH_FOOT_Y)

        func blocks(
            blockerX: Float,
            blockerY: Float,
            blockerWeight: Int,
            runnerX: Float,
            runnerY: Float
        ) -> Bool {
            let vx = hoop.x - runnerX
            let vy = hoop.y - runnerY
            let lenSq = vx * vx + vy * vy
            if lenSq < 1 { return false }
            let wx = blockerX - runnerX
            let wy = blockerY - runnerY
            let t = ((wx * vx + wy * vy) / lenSq).coerceIn(-1, 2)
            if !(t >= 0.08 && t <= 0.88) { return false }
            let closestX = runnerX + vx * t
            let closestY = runnerY + vy * t
            let lateral = ksqrt(
                (blockerX - closestX) * (blockerX - closestX) +
                    (blockerY - closestY) * (blockerY - closestY)
            )
            let bodyDistance = ksqrt(wx * wx + wy * wy)
            let corridor = dp(v: 32 + Float(blockerWeight) * 0.10)
            return lateral <= corridor && bodyDistance <= dp(v: 118)
        }

        let humanBlocks = blocks(
            blockerX: playerX,
            blockerY: playerFootY,
            blockerWeight: oneOnOneHumanWeightRating,
            runnerX: botX,
            runnerY: botFootY
        )
        let botBlocks = blocks(
            blockerX: botX,
            blockerY: botFootY,
            blockerWeight: oneOnOneBotWeightRating,
            runnerX: playerX,
            runnerY: playerFootY
        )
        if humanBlocks && !botBlocks { return true }
        if botBlocks && !humanBlocks { return false }
        return nil
    }

    /** Loose-ball contact becomes asymmetric when somebody has earned inside box-out position. */
    func resolveNeutralHumanBotBodyCollision() {
        if !oneOnOneEnabled || !botEnabled { return }
        if oneOnOneHumanDunkActive || oneOnOneBotDunkActive { return }
        let minDistanceM = oneOnOneContactDistanceM() * 0.90
        if oneOnOneContact().distanceM >= minDistanceM { return }

        let boxOutOwner = oneOnOneBoxOutOwner()
        let humanBoxPower =
            Float(oneOnOneHumanWeightRating) * 0.44 +
                Float(oneOnOneHumanStrengthRating) * 0.31 +
                Float(oneOnOneHumanDefenseRating) * 0.25
        let botBoxPower =
            Float(oneOnOneBotWeightRating) * 0.44 +
                Float(oneOnOneBotStrengthRating) * 0.31 +
                Float(oneOnOneBotDefenseRating) * 0.25
        let powerEdge = ((humanBoxPower - botBoxPower) / 100).coerceIn(-0.65, 0.65)
        let humanMoveShare: Float
        switch boxOutOwner {
        case .some(true):
            humanMoveShare = (0.22 - powerEdge * 0.10).coerceIn(0.10, 0.30)
        case .some(false):
            humanMoveShare = (0.78 - powerEdge * 0.10).coerceIn(0.70, 0.90)
        case .none:
            humanMoveShare = 0.50
        }

        separateOneOnOneBodies(minDistanceM: minDistanceM, humanShare: humanMoveShare, fallbackX: -1)
        clampHumanToHorseFreeBounds()
        botX = botX.coerceIn(horseFreeMinX(), horseFreeMaxX())
        botFootY = clampHorseFreeY(x: botX, y: botFootY)
    }

    /**
     * A steal is much easier when the live dribble is on the defender-facing side of the handler.
     * Cross-body steals remain possible only at very close range; there is no invisible RNG miss.
     */
    func oneOnOneBallOnDefenderSide(
        defenderX: Float,
        handlerX: Float,
        ballX: Float
    ) -> Bool {
        let defenderDelta = defenderX - handlerX
        let ballDelta = ballX - handlerX
        if abs(defenderDelta) < dp(v: 2) || abs(ballDelta) < dp(v: 4) { return true }
        return (defenderDelta < 0 && ballDelta < 0) ||
            (defenderDelta > 0 && ballDelta > 0)
    }

    // MARK: - Steal deflection, bot steal (Kotlin 4685-4818)

    /**
     * Steals should usually create a short scramble, not a missile to the sideline.
     * About two thirds of contacts stay weak and biased toward the stealer; the rest can pop
     * farther, but are still capped to playable 1v1 distances.
     */
    func startOneOnOneStealDeflection(
        liveBall: APointF,
        stealerHuman: Bool
    ) {
        oneOnOneLooseEventSerial &+= 1
        // Kotlin Long arithmetic (wrapping): serial * 1103515245L + x.toBits().toLong() * 31L + y.toBits().toLong()
        let seedBits: Int64 =
            oneOnOneLooseEventSerial &* 1103515245 &+
                Int64(liveBall.x.toBits()) &* 31 &+
                Int64(liveBall.y.toBits())
        let random = KotlinRandom(seed: seedBits.toInt())
        let side: Float = random.nextBoolean() ? 1 : -1
        let bucket = random.nextFloat()
        let speedRoll = random.nextFloat()

        // The loose ball starts in the dribbler's hand, exactly where startOneOnOneLooseBall would start it.
        let start = stealerHuman ? botShotPresentation.held : humanShotPresentation.held
        let handlerFeet = oneOnOneFeetWorld(human: !stealerHuman)
        let stealerFeet = oneOnOneFeetWorld(human: stealerHuman)
        let knock = StealKnock.knock(
            ballX: start.x, ballZ: start.z, handlerX: handlerFeet.x, handlerZ: handlerFeet.z, stealerX: stealerFeet.x,
            stealerZ: stealerFeet.z, bucket: bucket, speedRoll: speedRoll, side: side
        )

        startOneOnOneLooseBall(
            x: liveBall.x,
            y: liveBall.y,
            vx: 0,
            vy: 0,
            claimDelaySeconds: StealKnock.STEALER_CLAIM_DELAY_S,
            worldStart: start,
            worldVelocity: CourtPoint(x: knock.vx, y: knock.vy, z: knock.vz),
            stealerHuman: stealerHuman
        )
        logOneOnOneLooseBall(event: "steal knock by=\(stealerHuman ? "human" : "bot")")
    }

    func logOneOnOneLooseBall(event: String) {
        guard let loose = worldLooseBall else { return }
        let p = loose.position
        let v = loose.velocity
        let human = oneOnOneFeetWorld(human: true)
        let bot = oneOnOneFeetWorld(human: false)
        ALog.i(
            "TRIPLE_PLAY",
            "\(event) age=\(AFormat.format("%.2f", oneOnOneLooseBallAgeSeconds)) ball=(\(AFormat.format("%.2f", p.x)),\(AFormat.format("%.2f", p.y)),\(AFormat.format("%.2f", p.z)))" +
                " v=(\(AFormat.format("%.2f", v.x)),\(AFormat.format("%.2f", v.y)),\(AFormat.format("%.2f", v.z)))" +
                " dHuman=\(AFormat.format("%.2f", khypot(p.x - human.x, p.z - human.z)))" +
                " dBot=\(AFormat.format("%.2f", khypot(p.x - bot.x, p.z - bot.z)))" +
                " humanToBot=\(AFormat.format("%.2f", khypot(human.x - bot.x, human.z - bot.z)))"
        )
    }

    func maybeStartOneOnOneBotSteal() {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .HUMAN ||
            shotGuidesVisible ||
            oneOnOneLooseBallActive ||
            ASystem.nanoTime() < oneOnOneHumanStealProtectedUntilNanos {
            return
        }

        let now = ASystem.nanoTime()
        if now < oneOnOneBotStealCooldownUntilNanos ||
            now < oneOnOneBotReactionLockedUntilNanos ||
            now < oneOnOneBotStealUntilNanos {
            return
        }

        // Judged on the floor in world metres, like the person's reach (game/StealReach, lead 2026-12-04: "Rooza in
        // landscape never hit"; the old hand was measured on the screen). The bot tries when the person's ball is within
        // its hand's reach plus a little, so some tries visibly fall short; standing still with the ball widens the
        // try a little more. The level scales the whole reach (stealReachScale), as before.
        let g = oneOnOneBotStealGeometry()
        let idleAgeMs: Int64 =
            oneOnOneHumanLastMoveNanos == 0 ? 0
            : ((now - oneOnOneHumanLastMoveNanos) / 1_000_000).coerceAtLeast(0)
        let idleTryM = ((Float(idleAgeMs - 650) / 900).coerceIn(0, 1)) * Self.ONE_ON_ONE_BOT_IDLE_TRY_M *
            oneOnOneDefense.idlePressureScale
        let tryReachM = (StealReach.reachM(heightM: oneOnOneBotHeightM, aroundBody: g.aroundBody) + Self.ONE_ON_ONE_BOT_TRY_MARGIN_M + idleTryM) *
            oneOnOneDefense.stealReachScale
        if g.feetToBallM > tryReachM || !StealReach.ballLowEnough(ballHeightM: g.ballY, heightM: oneOnOneBotHeightM) { return }

        // A ball just beyond the hand: the defender jabs a step in first, as the person's run ends at the ball. The step
        // is real (the bodies still never overlap), so a reach also tightens the defence for a moment.
        let handM = StealReach.reachM(heightM: oneOnOneBotHeightM, aroundBody: g.aroundBody)
        if g.feetToBallM > handM {
            let feet = oneOnOneFeetWorld(human: false)
            // Inside the hand by a little, so the dribble moving on for the moment before contact does not undo it.
            let step = kmin(g.feetToBallM - handM + Self.ONE_ON_ONE_BOT_STEP_INSIDE_M, Self.ONE_ON_ONE_BOT_STEP_IN_M)
            let dx = g.ballX - feet.x
            let dz = g.ballZ - feet.z
            let d = khypot(dx, dz).coerceAtLeast(0.01)
            moveOneOnOneFeetWorldBy(human: false, dx: dx / d * step, dz: dz / d * step)
            resolveHumanBotBodyCollision()
        }

        oneOnOneBotStealStartedAtNanos = now
        oneOnOneBotStealUntilNanos = now + Self.ONE_ON_ONE_STEAL_REACH_MS * 1_000_000
        oneOnOneBotStealResolvePosted = true
        oneOnOneBotStealCooldownUntilNanos =
            now +
                oneOnOneDefense.stealCooldownMs(stealRating: oneOnOneBotStealRating, agilityRating: oneOnOneBotAgilityRating) *
                1_000_000
        invalidate()

        postDelayed({ [weak self] in
            guard let self = self else { return }
            if !oneOnOneEnabled || !oneOnOneBotStealResolvePosted { return }
            oneOnOneBotStealResolvePosted = false
            if sharedHorseBallOwner != .HUMAN || oneOnOneLooseBallActive { return }

            let liveBall = heldBallPosition()
            let hitG = oneOnOneBotStealGeometry()
            // The same hand as the person's (StealReach); then the level's share of reaches that get a hand on the
            // person's dribble and the bot's Stealing against the person's Ball handling.
            let reachM = StealReach.reachM(heightM: oneOnOneBotHeightM, aroundBody: hitG.aroundBody)
            let hit = hitG.feetToBallM <= reachM && StealReach.ballLowEnough(ballHeightM: hitG.ballY, heightM: oneOnOneBotHeightM)
            let odds = StealOdds.computerReachChance(stealing: oneOnOneBotStealRating, ballHandling: oneOnOneHumanBallHandlingRating,
                                                     level: oneOnOneDefense.level)
            let taken = hit && KotlinRandom.Default.nextFloat() < odds
            ALog.i(
                "TRIPLE_PLAY",
                "steal bot reach hit=\(hit) feetToBallM=\(AFormat.format("%.2f", hitG.feetToBallM)) reachM=\(AFormat.format("%.2f", reachM)) " +
                    "aroundBody=\(hitG.aroundBody) level=\(oneOnOneDefense.level.name) stealing=\(oneOnOneBotStealRating) " +
                    "handling=\(oneOnOneHumanBallHandlingRating) odds=\(AFormat.format("%.2f", odds)) taken=\(taken) " +
                    "landscape=\(resources.configuration.orientation == AConfiguration.ORIENTATION_LANDSCAPE)"
            )
            if taken {
                playerMoveAnimator?.cancel()
                startOneOnOneStealDeflection(
                    liveBall: liveBall,
                    stealerHuman: false
                )
            }
            invalidate()
        }, Self.ONE_ON_ONE_STEAL_CONTACT_DELAY_MS)
    }

    /** The bot's feet against the person's ball on the floor, in world metres (game/StealReach). */
    func oneOnOneBotStealGeometry() -> StealGeometry {
        let feet = oneOnOneFeetWorld(human: false)
        let handler = oneOnOneFeetWorld(human: true)
        let ball = humanShotPresentation.held
        let gap = khypot(ball.x - feet.x, ball.z - feet.z)
        let around = StealReach.aroundBody(defX: feet.x, defZ: feet.z, handlerX: handler.x, handlerZ: handler.z, ballX: ball.x, ballZ: ball.z)
        let inReach = StealReach.handGetsThere(feetToBallM: gap, heightM: oneOnOneBotHeightM, aroundBody: around) &&
            StealReach.ballLowEnough(ballHeightM: ball.y, heightM: oneOnOneBotHeightM)
        return StealGeometry(feetToBallM: gap, aroundBody: around, inReach: inReach, ballX: ball.x, ballZ: ball.z, ballY: ball.y)
    }

    // MARK: - Loose ball start/stop/claim/dead, rebounds, bot chase (Kotlin 4820-5007)

    func startOneOnOneLooseBall(
        x: Float,
        y: Float,
        vx: Float,
        vy: Float,
        claimDelaySeconds: Float = TripleShotCourtView.ONE_ON_ONE_REBOUND_CLAIM_MIN_AGE_SECONDS,
        gravityPxPerSec2: Float? = nil,
        worldStart: CourtPoint? = nil,
        worldVelocity: CourtPoint? = nil,
        stealerHuman: Bool? = nil
    ) {
        if !oneOnOneEnabled { return }
        clearOneOnOneDeadBall()
        removeCallbacks(oneOnOneLooseBallFrameRunnable)
        cancelHumanIdleDribble()
        botMoveAnimator?.cancel()
        oneOnOneLooseBallStealerHuman = stealerHuman
        switch sharedHorseBallOwner {
        case .some(.HUMAN):
            oneOnOneLooseBallLastOwnerHuman = true
        case .some(.BOT):
            oneOnOneLooseBallLastOwnerHuman = false
        case .none:
            break // keeps oneOnOneLooseBallLastOwnerHuman
        }
        let ownerWasBot = sharedHorseBallOwner == .BOT
        let t = backgroundTransform()
        let start = worldStart ?? (ownerWasBot ? botShotPresentation.held : humanShotPresentation.held)
        let hoop = worldHoop()
        worldLooseBall = TripleShotLooseBall(
            start: start,
            velocity: worldVelocity ?? CourtPoint(x: vx / t.scaleX * Float(0.014), y: Float(-1.4), z: vy / t.scaleY * Float(0.017)),
            centerX: hoop.x, back: hoop.z - Float(2.4),
            // The 1-on-1 basket (glass behind the rim, toward smaller z) is solid for the loose ball too.
            basket: ReboundPhysics.Basket(ReboundPhysics.Vec3(hoop.x, hoop.y, hoop.z), 1))
        sharedHorseBallOwner = nil
        ballVisible = true
        botBallVisible = false
        oneOnOneLooseBallActive = true

        // Preserve the physical direction that came from the rim/backboard/hand. Do not bend it
        // toward screen centre and do not clamp the starting point to the phone rectangle.
        oneOnOneLooseBallVx = vx
        oneOnOneLooseBallVy = vy
        if let gravity = gravityPxPerSec2, gravity > 0 {
            oneOnOneLooseBallGravityPxPerSec2 = gravity
        } else {
            oneOnOneLooseBallGravityPxPerSec2 = Float(height) * 1.52
        }
        oneOnOneLooseBallLastFrameNanos = 0
        oneOnOneLooseBallAgeSeconds = 0
        oneOnOneLooseBallClaimDelaySeconds = claimDelaySeconds.coerceAtLeast(0)
        ballX = x
        ballY = y
        oneOnOneAutomaticBallStateListener?(.LOOSE)
        postOnAnimation(oneOnOneLooseBallFrameRunnable)
        invalidate()
    }

    func stopOneOnOneLooseBall() {
        removeCallbacks(oneOnOneLooseBallFrameRunnable)
        oneOnOneLooseBallActive = false
        worldLooseBall = nil
        oneOnOneLooseBallVx = 0
        oneOnOneLooseBallVy = 0
        oneOnOneLooseBallGravityPxPerSec2 = 0
        oneOnOneLooseBallLastFrameNanos = 0
        oneOnOneLooseBallAgeSeconds = 0
        oneOnOneLooseBallClaimDelaySeconds = Self.ONE_ON_ONE_REBOUND_CLAIM_MIN_AGE_SECONDS
    }

    func claimOneOnOneLooseBall(human: Bool) {
        if !oneOnOneEnabled || !oneOnOneLooseBallActive { return }
        logOneOnOneLooseBall(event: "loose claim by=\(human ? "human" : "bot") humanHeightM=\(javaString(oneOnOneHumanHeightM)) humanJump=\(oneOnOneHumanJumpRating)" +
            " botHeightM=\(javaString(oneOnOneBotHeightM)) botJump=\(oneOnOneBotJumpRating)")
        stopOneOnOneLooseBall()
        let now = ASystem.nanoTime()
        if human {
            giveSharedHorseBallToHuman()
            oneOnOneHumanStealProtectedUntilNanos =
                now + oneOnOneDefense.pickupProtectionMs * 1_000_000
            oneOnOneHumanLastMoveNanos = now
            updateOneOnOneBotDefensePosition(force: true)

            // oneOnOneGiveBallToBot() removes the defensive heartbeat. When the human later
            // recovered a rebound/loose ball, this path changed ownership back to HUMAN but never
            // restarted that heartbeat. That is why Maya sometimes kept reaching normally and,
            // after a different rebound sequence, could stand in front of an idle dribbler forever.
            removeCallbacks(oneOnOneDefenseHeartbeatRunnable)
            postDelayed(oneOnOneDefenseHeartbeatRunnable, Self.ONE_ON_ONE_DEFENSE_HEARTBEAT_MS)

            oneOnOneAutomaticBallStateListener?(.HUMAN)
        } else {
            giveSharedHorseBallToBot()
            oneOnOneBotStealProtectedUntilNanos =
                now + Self.ONE_ON_ONE_STEAL_AFTER_PICKUP_PROTECTION_MS * 1_000_000
            oneOnOneAutomaticBallStateListener?(.BOT)
        }
    }

    /**
     * A ball that genuinely leaves the side of the court becomes dead instead of bouncing off an
     * invisible wall. For the current alpha the next possession goes to the team that did not own
     * the ball before it became loose; the Fragment then performs a normal check-ball reset.
     */
    func resolveOneOnOneDeadBall() {
        if !oneOnOneEnabled || !oneOnOneLooseBallActive { return }
        let previousHuman = oneOnOneLooseBallLastOwnerHuman
        let outBall = worldLooseBall
        stopOneOnOneLooseBall()
        // The ball rolls on beside the court and stays drawn until it is taken back (game/OneOnOneTakeBack).
        if let outBall = outBall { startOneOnOneDeadBall(ball: outBall, reason: "out") }
        sharedHorseBallOwner = nil
        ballVisible = false
        botBallVisible = false
        switch previousHuman {
        case .some(true):
            oneOnOneAutomaticBallStateListener?(.DEAD_BOT)
        case .some(false):
            oneOnOneAutomaticBallStateListener?(.DEAD_HUMAN)
        case .none:
            oneOnOneAutomaticBallStateListener?(.DEAD_HUMAN)
        }
        invalidate()
    }

    /** Kotlin `private data class OneOnOneReboundCandidate(val human: Boolean, val score: Float)`. */
    struct OneOnOneReboundCandidate: Hashable {
        var human: Bool
        var score: Float
    }

    /**
     * Resolves a live rebound from geometry, not from a dedicated REBOUND button or an RNG roll.
     * A low ball can be scooped by getting the feet close enough. A ball above shoulder height
     * requires an active jump and is tested against the raised hand. If both can reach on the same
     * frame, the lower normalised distance wins, with a small advantage for the higher jump.
     */
    func resolveOneOnOneLooseBallPossession(now: Int64) {
        if !oneOnOneLooseBallActive { return }
        if oneOnOneLooseBallAgeSeconds < oneOnOneLooseBallClaimDelaySeconds { return }

        let human = oneOnOneReboundCandidate(human: true, now: now)
        let bot = oneOnOneReboundCandidate(human: false, now: now)

        let winner: OneOnOneReboundCandidate?
        if human == nil && bot == nil {
            winner = nil
        } else if human != nil && bot == nil {
            winner = human
        } else if human == nil && bot != nil {
            winner = bot
        } else {
            winner = human!.score <= bot!.score ? human : bot
        }

        if let winner = winner {
            claimOneOnOneLooseBall(human: winner.human)
            return
        }

        // No timer-based teleport. If nobody reaches a stopped ball it simply stays on the floor
        // until somebody gets there; if it leaves the sideline, resolveOneOnOneDeadBall() resets
        // the next possession from a normal check position.
    }

    func oneOnOneReboundCandidate(
        human: Bool,
        now: Int64
    ) -> OneOnOneReboundCandidate? {
        guard let ball = worldLooseBall?.position else { return nil }
        let foot = worldGround(x: human ? playerX : botX, y: human ? playerFootY : botFootY)
        let horizontal = khypot(ball.x - foot.x, ball.z - foot.z)
        let jumping = now < (human ? oneOnOneHumanJumpUntilNanos : oneOnOneBotJumpUntilNanos)
        let jump = (human ? oneOnOneHumanJumpOffsetPx(now: now) : oneOnOneBotJumpOffsetPx(now: now)) / density * Float(0.012)
        // Standing reach grows with the player's height, the jump with Jumping (PlayerBody, owner 2026-12-03).
        let heightM = human ? oneOnOneHumanHeightM : oneOnOneBotHeightM
        let reachHeight: Float = jumping ? PlayerBody.forHeight(referenceM: Self.ONE_ON_ONE_STANDING_GRAB_M, heightM: heightM) + jump
            : PlayerBody.forHeight(referenceM: Self.ONE_ON_ONE_GROUND_REACH_M, heightM: heightM)
        if ball.y > reachHeight || horizontal > StealKnock.GRAB_RADIUS_M { return nil }
        if oneOnOneLooseBallAgeSeconds < Self.ONE_ON_ONE_GROUND_PICKUP_MIN_AGE_SECONDS { return nil }
        // After a steal knock the player who lost the dribble reacts later than the stealer.
        let stealer = oneOnOneLooseBallStealerHuman
        if let stealer = stealer, !StealKnock.mayClaim(ageS: oneOnOneLooseBallAgeSeconds, lostTheBall: stealer != human) { return nil }
        return OneOnOneReboundCandidate(human: human, score: horizontal / StealKnock.GRAB_RADIUS_M - (jumping ? Float(0.04) : Float(0)))
    }

    func updateOneOnOneBotLooseBallChase(dt: Float, now: Int64) {
        if !oneOnOneLooseBallActive || !botEnabled { return }
        let reactionSeconds =
            (Float(0.38) - (Float(oneOnOneBotAgilityRating) / 100) * 0.15).coerceIn(0.22, 0.38)
        if oneOnOneLooseBallAgeSeconds < reactionSeconds { return }

        guard let loose = worldLooseBall else { return }
        let worldBall = loose.position
        // Run to where the ball will first be low enough to take (it bounces on), not to where it is now.
        let botSpeedMps = Float(3.2) + oneOnOneBotSpeedRating.toFloat() * Float(0.018)
        let botFeet = oneOnOneFeetWorld(human: false)
        let botGrabM = PlayerBody.forHeight(referenceM: Self.ONE_ON_ONE_STANDING_GRAB_M, heightM: oneOnOneBotHeightM)
        let logical = logicalGround(p: loose.interceptPoint(feetX: botFeet.x, feetZ: botFeet.z, speedMps: botSpeedMps,
                                                            reachM: botGrabM))
        let targetFootX = logical.x
        let targetFootY = logical.y

        let bounded = limitedGroundMove(x: botX, y: botFootY, tx: targetFootX, ty: targetFootY,
                                        limit: botSpeedMps * dt)
        botX = bounded.x; botFootY = bounded.y
        botX = botX.coerceIn(horseFreeMinX(), horseFreeMaxX())
        botFootY = clampHorseFreeY(x: botX, y: botFootY)
        resolveNeutralHumanBotBodyCollision()

        // Owner item 10 ("jumps many times strangely"): jump once, only when the ball is coming down within
        // reach of the raised hands and right above, then land and wait before any second jump.
        let feet = oneOnOneFeetWorld(human: false)
        let horizontal = khypot(worldBall.x - feet.x, worldBall.z - feet.z)
        let falling = (worldLooseBall?.velocity.y ?? 0) <= 0.6
        let maxJumpM = dp(v: Self.ONE_ON_ONE_JUMP_HEIGHT_DP) * Self.ONE_ON_ONE_REBOUND_JUMP_MULTIPLIER *
            oneOnOneJumpRatingScale(rating: oneOnOneBotJumpRating) / density * 0.012
        let inReach = worldBall.y > PlayerBody.forHeight(referenceM: Self.ONE_ON_ONE_GROUND_REACH_M, heightM: oneOnOneBotHeightM) &&
            worldBall.y <= botGrabM + maxJumpM + 0.35
        let rested = now >= oneOnOneBotJumpUntilNanos + Self.ONE_ON_ONE_REBOUND_JUMP_COOLDOWN_MS * 1_000_000
        if falling && inReach && horizontal <= Self.ONE_ON_ONE_REBOUND_JUMP_RANGE_M && rested {
            oneOnOneBotJumpStartedAtNanos = now
            oneOnOneBotJumpUntilNanos = now + Self.ONE_ON_ONE_JUMP_MS * 1_000_000
            oneOnOneBotJumpHeightMultiplier = Self.ONE_ON_ONE_REBOUND_JUMP_MULTIPLIER
        }
    }

    // MARK: - Steal hands, lunges, jump offsets, bot contest, block hands (Kotlin 5009-5143)

    // b0a04a9 (47f3fee): oneOnOneBotStealHandPoint / oneOnOneHumanStealHandPoint, the screen-measured hands the metre
    // reach (game/StealReach) replaced, are removed as on Android.

    /**
     * The visible lunge of the person's steal (game/StealReach, owner 2026-12-03: "has to try"): the body moves toward the
     * ball on the floor, sideways and in depth. Returns (screen x offset, feet y offset); presentation only.
     * (6b21d6b: it reads the ball as drawn, botShotPresentation.held, no longer the bot's renderer state, so it needs no
     * re-entrancy guard.)
     */
    func oneOnOneHumanStealVisualOffset() -> APointF {
        let now = ASystem.nanoTime()
        if now >= oneOnOneHumanStealPoseUntilNanos || oneOnOneHumanStealStartedAtNanos <= 0 || width <= 0 {
            return APointF(0, 0)
        }
        let total = (oneOnOneHumanStealPoseUntilNanos - oneOnOneHumanStealStartedAtNanos).coerceAtLeast(1)
        let p = (Float(now - oneOnOneHumanStealStartedAtNanos) / Float(total)).coerceIn(0, 1)
        let feet = worldGround(x: playerX, y: playerFootY)
        // The ball as it is drawn (in the dribbling hand, or loose).
        let target = (oneOnOneLooseBallActive ? worldLooseBall?.position : nil) ?? botShotPresentation.held
        let (dx, dz) = StealReach.lungeM(dx: target.x - feet.x, dz: target.z - feet.z, t01: p)
        let t = backgroundTransform()
        return APointF(dx / 0.014 * t.scaleX, dz / 0.017 * t.scaleY)
    }

    func oneOnOneHumanJumpOffsetPx(now: Int64 = ASystem.nanoTime()) -> Float {
        return oneOnOneJumpOffsetPx(now: now, started: oneOnOneHumanJumpStartedAtNanos, until: oneOnOneHumanJumpUntilNanos) *
            oneOnOneHumanJumpHeightMultiplier * oneOnOneJumpRatingScale(rating: oneOnOneHumanJumpRating)
    }

    func oneOnOneBotJumpOffsetPx(now: Int64 = ASystem.nanoTime()) -> Float {
        return oneOnOneJumpOffsetPx(now: now, started: oneOnOneBotJumpStartedAtNanos, until: oneOnOneBotJumpUntilNanos) *
            oneOnOneBotJumpHeightMultiplier * oneOnOneJumpRatingScale(rating: oneOnOneBotJumpRating)
    }

    /**
     * How high this player jumps against the court's normal jump: the Jumping rating's real vertical jump
     * (PlayerBody.jumpScale, owner 2026-12-03: 65 -> 0.76, 75 -> 1, 95 -> 1.71). Jump is real reach, not only the picture.
     */
    func oneOnOneJumpRatingScale(rating: Int) -> Float {
        return PlayerBody.jumpScale(jumping: rating)
    }

    func oneOnOneJumpOffsetPx(now: Int64, started: Int64, until: Int64) -> Float {
        if started <= 0 || until <= started || now >= until { return 0 }
        let p = (Float(now - started) / Float(until - started)).coerceIn(0, 1)
        return Float(sin(Double(p) * Double.pi)).coerceAtLeast(0) * dp(v: Self.ONE_ON_ONE_JUMP_HEIGHT_DP)
    }

    func oneOnOneBotStealVisualOffset() -> APointF {
        let now = ASystem.nanoTime()
        if now >= oneOnOneBotStealUntilNanos || oneOnOneBotStealStartedAtNanos <= 0 {
            return APointF(0, 0)
        }
        // Re-entrancy guard, see court2StealLungeDepth (never triggers in a state Android can reach).
        if court2StealLungeDepth > 0 { return APointF(0, 0) }
        court2StealLungeDepth += 1
        defer { court2StealLungeDepth -= 1 }
        let total = (oneOnOneBotStealUntilNanos - oneOnOneBotStealStartedAtNanos).coerceAtLeast(1)
        let p = (Float(now - oneOnOneBotStealStartedAtNanos) / Float(total)).coerceIn(0, 1)
        let reachT = Float(sin(Double(p) * Double.pi)).coerceAtLeast(0)
        let ball = heldBallPosition()
        return APointF(
            (ball.x - botX) * 0.13 * reachT,
            (ball.y - (botFootY - dp(v: 72))) * 0.05 * reachT
        )
    }

    func maybeStartOneOnOneBotContest() {
        if !oneOnOneEnabled ||
            sharedHorseBallOwner != .HUMAN ||
            !oneOnOneBotContestAllowed ||
            oneOnOneBotContestActive ||
            ASystem.nanoTime() < oneOnOneBotContestRecoveryUntilNanos ||
            ASystem.nanoTime() < oneOnOneBotReactionLockedUntilNanos {
            return
        }

        let hoop = sourcePointToView(sourceX: Self.SRC_HOOP_CENTER_X, sourceY: Self.SRC_HOOP_PLANE_Y)
        let shotDx = hoop.x - playerX
        let shotDy = hoop.y - playerFootY
        let shotLen = ksqrt(shotDx * shotDx + shotDy * shotDy).coerceAtLeast(1)
        let ux = shotDx / shotLen
        let uy = shotDy / shotLen
        let defDx = botX - playerX
        let defDy = botFootY - playerFootY
        let forward = defDx * ux + defDy * uy
        let lateral = abs(defDx * uy - defDy * ux)
        // An easier defender has to be closer in front of the shooter before jumping to contest.
        let maxForward =
            dp(v: (116 + 34 * (Float(oneOnOneBotBlockRating) / 100)) * oneOnOneDefense.contestWindowScale)
        let maxLateral =
            dp(v: (43 + 22 * (Float(oneOnOneBotBlockRating) / 100)) * oneOnOneDefense.contestWindowScale)

        if (forward >= 0 && forward <= maxForward) && lateral <= maxLateral {
            let feet = oneOnOneFeetWorld(human: false)
            let shooter = oneOnOneFeetWorld(human: true)
            var contest = "bot contest gapM=\(AFormat.format(ALocale.US, "%.2f", khypot(shooter.x - feet.x, shooter.z - feet.z)))"
            contest += " handTopM=\(AFormat.format(ALocale.US, "%.2f", BlockHand.handHeightM(heightM: oneOnOneBotHeightM, jumping: oneOnOneBotJumpRating, progress01: 0.5)))"
            contest += " touchM=\(AFormat.format(ALocale.US, "%.2f", BlockHand.touchRadiusM(blocking: oneOnOneBotBlockRating)))"
            contest += " shooterHeightM=\(javaString(oneOnOneHumanHeightM)) shooterJump=\(oneOnOneHumanJumpRating)"
            contest += " defenderHeightM=\(javaString(oneOnOneBotHeightM)) defenderJump=\(oneOnOneBotJumpRating) blocking=\(oneOnOneBotBlockRating)"
            ALog.i("TRIPLE_BLOCK", contest)
            oneOnOneBotContestActive = true
            botPullBack = 0.62
            botBallVisible = false
            let jumpNow = ASystem.nanoTime()
            oneOnOneBotJumpStartedAtNanos = jumpNow
            oneOnOneBotJumpUntilNanos = jumpNow + Self.ONE_ON_ONE_JUMP_MS * 1_000_000
            oneOnOneBotJumpHeightMultiplier = Self.ONE_ON_ONE_BOT_BLOCK_JUMP_MULTIPLIER
            invalidate()
        }
    }

    func oneOnOneHumanBlockHandPoint(ballX: Float, ballY: Float) -> APointF {
        let jump = oneOnOneHumanJumpOffsetPx()
        let shoulderY = playerFootY - dp(v: 92) - jump
        let dx = ballX - playerX
        let dy = ballY - shoulderY
        let len = ksqrt(dx * dx + dy * dy).coerceAtLeast(1)
        let reach = dp(v: 28 + Float(oneOnOneHumanHeightRating) * 0.085)
        return APointF(playerX + dx / len * reach, shoulderY + dy / len * reach)
    }

    func oneOnOneBotBlockHandPoint(ballX: Float, ballY: Float) -> APointF {
        let jump = oneOnOneBotJumpOffsetPx()
        let shoulderY = botFootY - dp(v: 92) - jump
        let dx = ballX - botX
        let dy = ballY - shoulderY
        let len = ksqrt(dx * dx + dy * dy).coerceAtLeast(1)
        let reach = dp(v: 28 + Float(oneOnOneBotHeightRating) * 0.085)
        return APointF(botX + dx / len * reach, shoulderY + dy / len * reach)
    }

    /**
     * Where the raised hand of the 1-on-1 blocker ([blockerHuman]: the person) is at [atNanos] for a ball [ballY] high, in
     * the court's world metres: from his height, his jump at that moment and the way to the shooter, brought down to the
     * ball as far as his shoulders (game/BlockHand, owner 2026-12-06: height and ratings decide, not the picture). It
     * decides every 1-on-1 block, the person's and the computer's alike.
     */
    func oneOnOneBlockHandWorld(blockerHuman: Bool, atNanos: Int64, ballY: Float) -> CourtPoint {
        let feet = oneOnOneFeetWorld(human: blockerHuman)
        let shooter = oneOnOneFeetWorld(human: !blockerHuman)
        let progress: Float = blockerHuman
            ? oneOnOneJumpProgress01(now: atNanos, started: oneOnOneHumanJumpStartedAtNanos, until: oneOnOneHumanJumpUntilNanos)
            : oneOnOneJumpProgress01(now: atNanos, started: oneOnOneBotJumpStartedAtNanos, until: oneOnOneBotJumpUntilNanos)
        let o = BlockHand.worldOffsetM(heightM: blockerHuman ? oneOnOneHumanHeightM : oneOnOneBotHeightM,
                                       jumping: blockerHuman ? oneOnOneHumanJumpRating : oneOnOneBotJumpRating,
                                       progress01: progress, towardX: shooter.x - feet.x, towardZ: shooter.z - feet.z,
                                       ballWorldY: ballY)
        return CourtPoint(x: feet.x + o[0], y: o[1], z: feet.z + o[2])
    }

    /**
     * For the log: where a 1-on-1 shot ([human]: the person's) leaves the hand, its height in world metres and in body metres
     * (/ BlockHand.WORLD_PER_REAL) beside BlockRules.releaseHeightM, and the floor gap to the other player (debug builds;
     * measured 2026-12-06 for OneOnOneBlockShots.DRAWN_RELEASE_SHARE).
     */
    func logOneOnOneRelease(human: Bool, socket: CourtPoint) {
        // Kotlin `if (!BuildConfig.DEBUG) return`: the Swift DEBUG build flag.
        #if DEBUG
        let heightM = human ? oneOnOneHumanHeightM : oneOnOneBotHeightM
        let jumping = human ? oneOnOneHumanJumpRating : oneOnOneBotJumpRating
        let me = oneOnOneFeetWorld(human: human); let other = oneOnOneFeetWorld(human: !human)
        let hoop = worldHoop()
        var line = "release \(human ? "person" : "bot") yM=\(AFormat.format(ALocale.US, "%.2f", socket.y))"
        line += " bodyM=\(AFormat.format(ALocale.US, "%.2f", socket.y / BlockHand.WORLD_PER_REAL))"
        line += " ruleM=\(AFormat.format(ALocale.US, "%.2f", BlockRules.releaseHeightM(heightM: heightM, jumping: jumping)))"
        line += " heightM=\(javaString(heightM)) jumping=\(jumping) gapM=\(AFormat.format(ALocale.US, "%.2f", khypot(other.x - me.x, other.z - me.z)))"
        line += " hoopM=\(AFormat.format(ALocale.US, "%.2f", khypot(hoop.x - me.x, hoop.z - me.z)))"
        ALog.i("TRIPLE_BLOCK", line)
        #endif
    }

    /** How far from the middle of the blocker's hand the ball's centre is still touched, world metres (game/BlockHand). */
    func oneOnOneBlockTouchWorldM(blockerHuman: Bool) -> Float {
        return BlockHand.touchRadiusWorldM(blocking: blockerHuman ? oneOnOneHumanBlockRating : oneOnOneBotBlockRating)
    }

    /** How far through a 1-on-1 jump that started at [started] and lands at [until] the player is at [now] (0 on the floor). */
    func oneOnOneJumpProgress01(now: Int64, started: Int64, until: Int64) -> Float {
        if started <= 0 || until <= started || now <= started || now >= until { return 0 }
        return Float(now &- started) / Float(until &- started)
    }

    // MARK: - Shot-block physics hooks (Kotlin 5145-5243), called per physics sub-step

    func applyOneOnOneBotBlockToHumanShot(
        state: TripleShotPhysics.ShotState,
        geometry: TripleShotPhysics.Geometry
    ) {
        if !oneOnOneEnabled ||
            oneOnOneHumanShotBlocked ||
            !oneOnOneBotContestActive ||
            state.elapsedSeconds > Self.ONE_ON_ONE_BLOCK_COLLISION_MAX_SECONDS {
            return
        }

        let ball = humanShotPresentation.sample(state: state, geometry: geometry, hoop: worldHoop(), verticalScale: worldVerticalScale())
        // Whether, when and where the ball meets the block: the computer's raised hand from its height, jump and Blocking
        // (game/BlockHand, owner 2026-12-06), not a picture.
        let handWorld = oneOnOneBlockHandWorld(blockerHuman: false, atNanos: ASystem.nanoTime(), ballY: ball.y)
        let reachMetres = oneOnOneBlockTouchWorldM(blockerHuman: false)
        let distance = ksqrt((ball.x - handWorld.x) * (ball.x - handWorld.x) + (ball.y - handWorld.y) * (ball.y - handWorld.y) +
                             (ball.z - handWorld.z) * (ball.z - handWorld.z))
        if distance > reachMetres { return }
        let hand = humanShotPresentation.planePoint(point: handWorld, geometry: geometry, hoop: worldHoop(), scale: worldVerticalScale())
        if reflectBallFromDefenderHand(state: state, handX: hand.0, handY: hand.1,
                                       collisionRadius: reachMetres * geometry.ballRadius / Float(0.21)) {
            oneOnOneHumanShotBlocked = true
            let contact = blockContact(human: false, ball: ball, decided: handWorld)
            ALog.i("TRIPLE_BLOCK", "bot blocked the person's shot \(contact)")
            oneOnOneBotContestActive = false
            botPullBack = 0
            kickBlockedBallAwayFromHoop(state: state, geometry: geometry, strength: 0.72)
            oneOnOneBlockEventListener?(false)
            triggerRimShake(impactSpeed: 0)
            invalidate()
        }
    }

    func applyOneOnOneHumanBlockToBotShot(
        state: TripleShotPhysics.ShotState,
        geometry: TripleShotPhysics.Geometry
    ) {
        if !oneOnOneEnabled ||
            oneOnOneBotShotBlocked ||
            ASystem.nanoTime() > oneOnOneHumanBlockUntilNanos ||
            state.elapsedSeconds > Self.ONE_ON_ONE_BLOCK_COLLISION_MAX_SECONDS {
            return
        }

        let ball = botShotPresentation.sample(state: state, geometry: geometry, hoop: worldHoop(), verticalScale: worldVerticalScale())
        // The person's raised hand, by the same rule as the computer's block above.
        let handWorld = oneOnOneBlockHandWorld(blockerHuman: true, atNanos: ASystem.nanoTime(), ballY: ball.y)
        let reachMetres = oneOnOneBlockTouchWorldM(blockerHuman: true)
        let distance = ksqrt((ball.x - handWorld.x) * (ball.x - handWorld.x) + (ball.y - handWorld.y) * (ball.y - handWorld.y) +
                             (ball.z - handWorld.z) * (ball.z - handWorld.z))
        if distance > reachMetres { return }
        let hand = botShotPresentation.planePoint(point: handWorld, geometry: geometry, hoop: worldHoop(), scale: worldVerticalScale())
        if reflectBallFromDefenderHand(state: state, handX: hand.0, handY: hand.1,
                                       collisionRadius: reachMetres * geometry.ballRadius / Float(0.21)) {
            oneOnOneBotShotBlocked = true
            oneOnOneHumanBlockUntilNanos = 0
            let contact = blockContact(human: true, ball: ball, decided: handWorld)
            ALog.i("TRIPLE_BLOCK", "person blocked the bot's shot \(contact)")
            kickBlockedBallAwayFromHoop(state: state, geometry: geometry, strength: 0.82)
            oneOnOneBlockEventListener?(true)
            invalidate()
        }
    }

    /**
     * A block just happened ([human]: the person blocked): the drawn ball bounces from the drawn (high) hand
     * (game/BlockBallDrawing, drawing only). For the log: how far the real ball is from the hand that decided the block
     * (game/BlockHand) and from the drawn hand, and the drawn ball from the drawn hand, in metres.
     */
    func blockContact(human: Bool, ball: CourtPoint, decided: CourtPoint) -> String {
        let drawn = releaseSocket(human: human, motion: TripleShotPlayerRenderer.Motion.BLOCK)
        let drawing = human ? botShotBlockDrawing : humanShotBlockDrawing
        let nowS = blockDrawingClockS(blockerHuman: human)
        drawing.contact(nowS: nowS, toX: drawn.x - ball.x, toY: drawn.y - ball.y, toZ: drawn.z - ball.z)
        let o = drawing.offset(nowS: nowS)
        let shown = CourtPoint(x: ball.x + o[0], y: ball.y + o[1], z: ball.z + o[2])
        func d(_ a: CourtPoint, _ p: CourtPoint) -> String {
            return AFormat.format(ALocale.US, "%.2f",
                                  ksqrt((a.x - p.x) * (a.x - p.x) + (a.y - p.y) * (a.y - p.y) + (a.z - p.z) * (a.z - p.z)))
        }
        var line = "ballToHandM=\(d(ball, decided)) handToDrawnHandM=\(d(decided, drawn)) ballToDrawnHandM=\(d(ball, drawn))"
        line += " drawnBallToDrawnHandM=\(d(shown, drawn))"
        line += " handM=\(AFormat.format(ALocale.US, "%.2f,%.2f,%.2f", decided.x, decided.y, decided.z))"
        line += " drawnHandM=\(AFormat.format(ALocale.US, "%.2f,%.2f,%.2f", drawn.x, drawn.y, drawn.z))"
        return line
    }

    /** Seconds on the clock of the block drawing of the shot that [blockerHuman] (the person, or the computer) contests. */
    func blockDrawingClockS(blockerHuman: Bool) -> Float {
        return (Double(ASystem.nanoTime() &- (blockerHuman ? botShotBlockClockNanos : humanShotBlockClockNanos)) / 1e9).toFloat()
    }

    /** Where to draw a 1-on-1 ball that is really at [p]: eased toward a blocking hand, or back from it (drawing only). */
    func blockDrawn(_ p: CourtPoint, _ drawings: (first: BlockBallDrawing, second: Bool)...) -> CourtPoint {
        var x = p.x; var y = p.y; var z = p.z
        for (drawing, blockerHuman) in drawings where drawing.active {
            let o = drawing.offset(nowS: blockDrawingClockS(blockerHuman: blockerHuman)); x += o[0]; y += o[1]; z += o[2]
        }
        return x == p.x && y == p.y && z == p.z ? p : CourtPoint(x: x, y: y, z: z)
    }

    /**
     * Drawing only (game/BlockBallDrawing, lead 2026-12-06): looks up to BlockBallDrawing.EASE_IN_S ahead for the moment
     * this 1-on-1 shot will be blocked, with the same test as the block itself (the ball within reach of the blocker's
     * hand, game/BlockHand, which rises and falls with his jump; then touching it on the shot's plane), so the drawn ball
     * can ease into the drawn raised hand by then. The shot itself is a copy: nothing real changes.
     */
    func lookAheadForBlock(blockerHuman: Bool, state: TripleShotPhysics.ShotState, geometry: TripleShotPhysics.Geometry) {
        let drawing = blockerHuman ? botShotBlockDrawing : humanShotBlockDrawing
        let nowS = blockDrawingClockS(blockerHuman: blockerHuman)
        let now = ASystem.nanoTime()
        let until: Int64 = blockerHuman ? oneOnOneHumanBlockUntilNanos : Int64.max
        let contestOpen: Bool = blockerHuman ? !oneOnOneBotShotBlocked && now <= until
            : !oneOnOneHumanShotBlocked && oneOnOneBotContestActive
        if !contestOpen || state.elapsedSeconds > Self.ONE_ON_ONE_BLOCK_COLLISION_MAX_SECONDS { drawing.expectNone(nowS: nowS); return }
        let presentation = blockerHuman ? botShotPresentation : humanShotPresentation
        let reachMetres = oneOnOneBlockTouchWorldM(blockerHuman: blockerHuman)
        let raw = blockerHuman ? humanRendererState() : botRendererState()
        var pose = raw
        pose.motion = TripleShotPlayerRenderer.Motion.BLOCK
        let foot = blockerHuman ? playerFootY : botFootY
        var lifted = worldGround(x: pose.x, y: foot)
        lifted.y = (foot - pose.footY) / density * Float(0.012)
        let actor = TripleShotWorldActor(id: blockerHuman ? "human" : "bot", position: lifted, state: pose)
        let inFront = pose.facing != TripleShotPlayerRenderer.Facing.BACK
        let drawn = gpuWorld.actorSocket(actor: actor, inFront: inFront)
        let hoop = worldHoop(); let scale = worldVerticalScale()
        let radius = reachMetres * geometry.ballRadius / Float(0.21)
        let ahead = state.copy()
        var aheadS: Float = 0
        while aheadS < BlockBallDrawing.EASE_IN_S {
            TripleShotPhysics.step(state: ahead, geometry: geometry, dtSeconds: Self.MAX_PHYSICS_SUBSTEP_SECONDS)
            aheadS += Self.MAX_PHYSICS_SUBSTEP_SECONDS
            let at = now &+ (aheadS * Float(1e9)).toLong()
            if ahead.elapsedSeconds > Self.ONE_ON_ONE_BLOCK_COLLISION_MAX_SECONDS || at > until { break }
            let ball = presentation.peek(state: ahead, geometry: geometry, hoop: hoop, verticalScale: scale)
            let hand = oneOnOneBlockHandWorld(blockerHuman: blockerHuman, atNanos: at, ballY: ball.y)
            let dx = ball.x - hand.x; let dy = ball.y - hand.y; let dz = ball.z - hand.z
            if dx * dx + dy * dy + dz * dz > reachMetres * reachMetres { continue }
            let plane = presentation.planePoint(point: hand, geometry: geometry, hoop: hoop, scale: scale)
            let px = ahead.x - plane.0; let py = ahead.y - plane.1
            if px * px + py * py > radius * radius { continue }
            // The drawn hand rises or falls with the drawn jump until then.
            let liftPx: Float = blockerHuman ? oneOnOneHumanJumpOffsetPx(now: at) - oneOnOneHumanJumpOffsetPx(now: now)
                : oneOnOneBotJumpOffsetPx(now: at) - oneOnOneBotJumpOffsetPx(now: now)
            let lift = liftPx * Self.ONE_ON_ONE_BLOCK_RENDER_EXTRA_MULTIPLIER / density * Float(0.012)
            drawing.expect(nowS: nowS, inS: aheadS, toX: drawn.x - ball.x, toY: drawn.y + lift - ball.y, toZ: drawn.z - ball.z)
            return
        }
        drawing.expectNone(nowS: nowS)
    }

    func kickBlockedBallAwayFromHoop(
        state: TripleShotPhysics.ShotState,
        geometry: TripleShotPhysics.Geometry,
        strength: Float
    ) {
        let dx = state.x - geometry.hoopCenterX
        let dy = state.y - geometry.hoopY
        let len = ksqrt(dx * dx + dy * dy).coerceAtLeast(1)
        let ux = dx / len
        let uy = dy / len
        let kick = dp(v: 78) * strength.coerceIn(0.25, 1)
        state.vx += ux * kick
        state.vy += uy * kick - dp(v: 18)
        state.previousX = state.x
        state.previousY = state.y
    }

    /** Elastic-ish hand collision. Direction comes from the actual contact normal. */
    func reflectBallFromDefenderHand(
        state: TripleShotPhysics.ShotState,
        handX: Float,
        handY: Float,
        collisionRadius: Float
    ) -> Bool {
        let dx = state.x - handX
        let dy = state.y - handY
        let distSq = dx * dx + dy * dy
        if distSq > collisionRadius * collisionRadius { return false }

        let dist = ksqrt(distSq).coerceAtLeast(0.5)
        let nx = dx / dist
        let ny = dy / dist
        let dot = state.vx * nx + state.vy * ny
        let impact: Float = dot < -1 ? dot : -ksqrt(state.vx * state.vx + state.vy * state.vy) * 0.42
        let restitution: Float = 0.50
        state.vx -= (1 + restitution) * impact * nx
        state.vy -= (1 + restitution) * impact * ny
        state.vx += nx * dp(v: 28)
        state.vy += ny * dp(v: 20)
        // Blocks should create recoverable scrambles far more often than sideline rockets.
        state.vx += nx >= 0 ? dp(v: 14) : -dp(v: 14)
        state.previousX = state.x
        state.previousY = state.y
        return true
    }

    // MARK: - "Last shot blocked" flags, shot zones (Kotlin 5245-5290)

    func wasLastOneOnOneBotShotBlockedByHuman() -> Bool {
        return oneOnOneEnabled && oneOnOneBotShotBlocked
    }

    func wasLastOneOnOneHumanShotBlockedByBot() -> Bool {
        return oneOnOneEnabled && oneOnOneHumanShotBlocked
    }

    /** Who knocked the last loose ball out of the dribble: true the person, false the bot, null a rebound. */
    func oneOnOneLastLooseBallStealerHuman() -> Bool? {
        return oneOnOneEnabled ? oneOnOneLooseBallStealerHuman : nil
    }

    /**
     * Current bot distance band. Character bots use this only to choose which fixed shooting
     * rating (inside / mid / three) controls release precision.
     */
    func currentBotShotZone() -> ShotZone {
        if width <= 0 || height <= 0 {
            return zoneForDifficulty(difficulty: botCurrentStation?.distanceDifficulty ?? 0.50)
        }
        if oneOnOneEnabled { return oneOnOneZone(human: false) }
        let t = backgroundTransform()
        let sourceX = ((botX - t.offsetX) / t.scaleX).coerceIn(0, Self.BACKGROUND_WIDTH)
        let sourceY = ((botFootY - t.offsetY) / t.scaleY).coerceIn(0, Self.BACKGROUND_HEIGHT)
        let dx = sourceX - Self.SRC_HOOP_CENTER_X
        let dy = sourceY - Self.SRC_HOOP_DEPTH_FOOT_Y
        let distance = ksqrt(dx * dx + dy * dy)
        if distance <= Self.HUMAN_INSIDE_DISTANCE_SRC { return .INSIDE }
        if distance <= Self.HUMAN_MID_DISTANCE_SRC { return .MID_RANGE }
        return .THREE_POINT
    }

    func currentHumanShotZone() -> ShotZone {
        if oneOnOneEnabled && width > 0 && height > 0 { return oneOnOneZone(human: true) }
        let source = currentPlayerSourcePosition()
        let dx = source.x - Self.SRC_HOOP_CENTER_X
        let dy = source.y - Self.SRC_HOOP_DEPTH_FOOT_Y
        let distance = ksqrt(dx * dx + dy * dy)

        if distance <= Self.HUMAN_INSIDE_DISTANCE_SRC { return .INSIDE }
        if distance <= Self.HUMAN_MID_DISTANCE_SRC { return .MID_RANGE }
        return .THREE_POINT
    }

    /** Shooting Challenge uses the same answer -> court mapping for human and bot. */
    func shotZoneForAnswer(index: Int, answerCount: Int) -> ShotZone {
        return zoneForDifficulty(difficulty: stationForAnswer(index: index, count: answerCount).distanceDifficulty)
    }

    // MARK: - Shooting Challenge turn helpers (Kotlin 5292-5373)

    /**
     * At the beginning of every local-bot challenge question the human owns the one visible
     * ball. The bot waits empty-handed until its response turn.
     */
    func prepareHumanChallengeTurn() {
        if !botEnabled { return }
        humanWaitingForTurn = false
        botAimAnimator?.cancel()
        botPullBack = 0
        botFineAim = 0
        botBallVisible = false
        ballVisible = true
        let held = heldBallPosition(motionOverride: .IDLE)
        ballX = held.x
        ballY = held.y
        ballRotationDeg = 0
        invalidate()
    }

    /** Moves the bot to the exact station represented by its chosen answer. */
    func moveBotToAnswerStation(
        index: Int,
        answerCount: Int,
        animate: Bool = true,
        onEnd: (() -> Void)? = nil
    ) {
        if !botEnabled {
            onEnd?()
            return
        }
        if width <= 0 || height <= 0 {
            post { [weak self] in
                self?.moveBotToAnswerStation(index: index, answerCount: answerCount, animate: animate, onEnd: onEnd)
            }
            return
        }

        let station = stationForAnswer(index: index, count: answerCount)
        botCurrentStation = station
        // Its own answer's spot: it stays there for its shot (keepBotOffAnswerSpots leaves it alone until new spots).
        botOnItsAnswerSpot = true
        removeCallbacks(botClearanceRecheck)
        let point = stationScreenPoint(index: index, count: answerCount)
        botBallVisible = true
        setBotPosition(x: point.x, y: point.y, animate: animate, onEnd: onEnd)
    }

    /**
     * Clears the answer station before the bot walks into it. This is Challenge-only; HORSE
     * keeps its separate single-possession/waiting-spot machinery.
     */
    func moveHumanToChallengeWaitingSpot(
        avoidAnswerIndex: Int,
        answerCount: Int,
        seed: Int64,
        animate: Bool = true,
        onEnd: (() -> Void)? = nil
    ) {
        if width <= 0 || height <= 0 {
            post { [weak self] in
                self?.moveHumanToChallengeWaitingSpot(
                    avoidAnswerIndex: avoidAnswerIndex,
                    answerCount: answerCount,
                    seed: seed,
                    animate: animate,
                    onEnd: onEnd
                )
            }
            return
        }

        humanWaitingForTurn = true
        cancelHumanIdleDribble()
        ballVisible = false
        botBallVisible = botEnabled
        selectedStation = -1
        shotGuidesVisible = false

        let avoid = stationForAnswer(index: avoidAnswerIndex, count: answerCount)
        let station = chooseChallengeWaitingStation(avoid: avoid, seed: seed)
        let point = botStationScreenPoint(station: station)
        setPlayerPosition(x: point.x, y: point.y, animate: animate, onEnd: onEnd)
        invalidate()
    }

    func zoneForDifficulty(difficulty: Float) -> ShotZone {
        if difficulty < 0.34 { return .INSIDE }
        if difficulty < 0.68 { return .MID_RANGE }
        return .THREE_POINT
    }

    // MARK: - Bot enable/disable, hot hand, random spot (Kotlin 5375-5453)

    /// Kotlin `label: String = botLabel`: a Swift default cannot read an instance property, so `nil` stands for
    /// "the current botLabel", resolved first thing (where Kotlin evaluates the default).
    func setBotOpponentEnabled(
        enabled: Bool,
        seed: Int64 = ASystem.currentTimeMillis(),
        label: String? = nil
    ) {
        let label = label ?? botLabel
        if !enabled {
            botEnabled = false
            sharedHorseBallOwner = nil
            cancelHumanIdleDribble()
            botMoveAnimator?.cancel()
            botMoveAnimator = nil
            cancelBotShotSimulation(callEnd: false)
            botCurrentStation = nil
            recentBotSpotIds.removeAll()
            botBallVisible = false
            botHotHand = false
            invalidate()
            return
        }

        botEnabled = true
        botLabel = label

        if width <= 0 || height <= 0 {
            post { [weak self] in
                guard let self = self else { return }
                if botEnabled {
                    setBotOpponentEnabled(enabled: true, seed: seed, label: label)
                }
            }
            return
        }

        let station = chooseBotStation(seed: seed)
        botCurrentStation = station
        rememberBotSpot(id: station.id)
        botOnItsAnswerSpot = false

        let p = botStationScreenPoint(station: station)
        setBotPosition(x: p.x, y: p.y, animate: false)
        // The first answer spots are often chosen before the bot has a place (it waits for the layout).
        keepBotOffAnswerSpots(animate: false)

        botFineAim = 0
        botPullBack = 0
        botBallVisible = true
        let held = heldBotBallPosition()
        botBallX = held.x
        botBallY = held.y
        botBallRotationDeg = 0
        invalidate()
    }

    func setBotHotHand(active: Bool) {
        botHotHand = active
        invalidate()
    }

    /**
     * After each bot attempt it walks/dribbles to a new legal grounded location.
     * The new spot avoids the human's current feet position and the bot's own recent spots.
     *
     * Unused in Android too (no callers); kept for API parity.
     */
    func moveBotToRandomSpot(
        seed: Int64,
        animate: Bool = true,
        onEnd: (() -> Void)? = nil
    ) {
        if !botEnabled {
            onEnd?()
            return
        }

        if width <= 0 || height <= 0 {
            post { [weak self] in self?.moveBotToRandomSpot(seed: seed, animate: animate, onEnd: onEnd) }
            return
        }

        let station = chooseBotStation(seed: seed)
        botCurrentStation = station
        rememberBotSpot(id: station.id)
        let p = botStationScreenPoint(station: station)
        setBotPosition(x: p.x, y: p.y, animate: animate, onEnd: onEnd)
    }

    // MARK: - Bot shot launcher (Kotlin 5455-5630)

    /**
     * Launches the visible bot ball through the very same TripleShotPhysics engine used by
     * the human. Only the bot state is touched; the human player's shot state is not reused.
     */
    func animateBotShot(
        skill: ShotSkill,
        pullBackAtRelease: Float,
        hot: Bool,
        oneOnOneFinish: OneOnOneDriveFinish = .JUMPER,
        onEnd: @escaping (ShotResult) -> Void
    ) {
        if !botEnabled { return }

        cancelBotShotSimulation(callEnd: false)
        if oneOnOneEnabled {
            oneOnOneBotShotBlocked = false
        }

        if width <= 0 || height <= 0 {
            post { [weak self] in
                self?.animateBotShot(
                    skill: skill,
                    pullBackAtRelease: pullBackAtRelease,
                    hot: hot,
                    oneOnOneFinish: oneOnOneFinish,
                    onEnd: onEnd
                )
            }
            return
        }

        let station: Station
        if oneOnOneEnabled {
            // 1v1 shoots from the body's actual live location. Never teleport the attacker to
            // one of the trivia/HORSE bot stations when the possession reaches release.
            let t = backgroundTransform()
            let sourceX = ((botX - t.offsetX) / t.scaleX).coerceIn(0, Self.BACKGROUND_WIDTH)
            let sourceY = ((botFootY - t.offsetY) / t.scaleY).coerceIn(0, Self.BACKGROUND_HEIGHT)
            let dx = sourceX - Self.SRC_HOOP_CENTER_X
            let dy = sourceY - Self.SRC_HOOP_DEPTH_FOOT_Y
            let distance = ksqrt(dx * dx + dy * dy)
            let liveStation = Station(
                id: "ONE_ON_ONE_BOT",
                sourceX: sourceX,
                sourceY: sourceY,
                distanceDifficulty: ((distance - 280) / 820).coerceIn(0.12, 0.96),
                zone: "one_on_one"
            )
            botCurrentStation = liveStation
            station = liveStation
        } else if let current = botCurrentStation {
            station = current
        } else {
            let chosen = chooseBotStation(seed: ASystem.nanoTime())
            botCurrentStation = chosen
            rememberBotSpot(id: chosen.id)
            let p = botStationScreenPoint(station: chosen)
            setBotPosition(x: p.x, y: p.y, animate: false)
            station = chosen
        }

        botHotHand = hot
        botFineAim = skill.aimError.coerceIn(-1.30, 1.30)
        botBallVisible = true
        botShotOnEnd = onEnd
        botShotMadeAtSeconds = nil

        let releasePull = pullBackAtRelease.coerceIn(0.22, 1.20)
        oneOnOneBotActiveFinish = oneOnOneEnabled ? oneOnOneFinish : .JUMPER
        botAimAnimator?.cancel()

        /*
         * Give a visible character time to build the shot. V18 jumped directly to SET/RELEASE,
         * so Maya looked like a still image. Over ~0.55s the renderer now naturally visits
         * LOW -> MID -> SET while the same dynamic ball follows each authored hand socket.
         * No interpolator is set: Android's default AccelerateDecelerate applies.
         */
        // 1-on-1 (owner items 6/7 for the computer too): a jump shot is a real jump, released at its top;
        // a layup arrives here already in the air at the top of its jump and lets go at once.
        let oneOnOneJumper = oneOnOneEnabled && oneOnOneFinish == .JUMPER
        let oneOnOneLayup = oneOnOneEnabled && oneOnOneFinish == .LAYUP
        let aimMs: Int64
        if oneOnOneLayup {
            aimMs = 1
        } else if oneOnOneJumper {
            aimMs = ShotRelease.apexMs(jumping: oneOnOneBotJumpRating)
        } else {
            aimMs = Self.BOT_VISIBLE_AIM_MS
        }
        if oneOnOneJumper {
            startOneOnOneJump(
                human: false,
                startNanos: ASystem.nanoTime() + ShotRelease.GATHER_MS * 1_000_000,
                airMs: ShotRelease.airMs(jumping: oneOnOneBotJumpRating),
                multiplier: Self.ONE_ON_ONE_JUMPER_LIFT_MULTIPLIER
            )
        }
        let gatherFraction: Float = oneOnOneJumper ? ShotRelease.GATHER_MS.toFloat() / aimMs.toFloat() : 0.27
        let aimAnimator = AValueAnimator.ofFloat(0, 1)
        aimAnimator.duration = aimMs
        aimAnimator.addUpdateListener { [weak self] animator in
            guard let self = self else { return }
            let t = animator.animatedValueFloat
            if oneOnOneLayup {
                botPullBack = kmax(0.62, releasePull)
            } else if oneOnOneJumper && t < gatherFraction {
                botPullBack = 0.03
            } else if oneOnOneJumper {
                botPullBack = lerp(a: 0.12, b: kmax(0.62, releasePull),
                                   t: ((t - gatherFraction) / (1 - gatherFraction)).coerceIn(0, 1))
            } else if t < 0.27 {
                // Hold LOW long enough to read as an intentional load, not one frame.
                botPullBack = 0.03
            } else if t < 0.68 {
                // MID owns the largest part of the aiming beat.
                botPullBack = lerp(a: 0.08, b: 0.42, t: (t - 0.27) / 0.41)
            } else {
                // Finish visibly in SET before the physical release begins.
                botPullBack = kmax(0.50, releasePull)
            }
            let held = heldBotBallPosition()
            botBallX = held.x
            botBallY = held.y
            invalidate()
        }
        // Kotlin `object : AnimatorListenerAdapter() { private var cancelled = false ... }`.
        var cancelled = false
        aimAnimator.addListener(AAnimatorListenerAdapter(
            onEnd: { [weak self] _ in
                guard let self = self else { return }
                if cancelled || !botEnabled { return }

                botPullBack = releasePull
                let rawStart = heldBotBallPosition()
                let socket: CourtPoint? = oneOnOneEnabled ? releaseSocket(human: false) : nil
                if let socket = socket { logOneOnOneRelease(human: false, socket: socket) }
                let base = buildPhysicsGeometry()
                let geometry = socket != nil
                    ? TripleShotRadialShot.geometry(base: base, release: socket!, hoop: worldHoop(), scale: worldVerticalScale())
                    : base
                let start: APointF
                if let socket = socket {
                    botShotPresentation.prepareWorldRelease(point: socket, scale: worldVerticalScale())
                    let point = TripleShotRadialShot.start(release: socket, hoop: worldHoop(), geometry: geometry, scale: worldVerticalScale())
                    start = APointF(point.0, point.1)
                } else {
                    start = rawStart
                }
                let targetX =
                    geometry.hoopCenterX +
                        skill.aimError.coerceIn(-1.30, 1.30) * aimRangePx()

                let state = TripleShotPhysics.createLaunch(
                    skill: skill,
                    startX: start.x,
                    startY: start.y,
                    targetX: targetX,
                    targetY: geometry.hoopY,
                    pullBack01: releasePull,
                    geometry: geometry,
                    distanceDifficulty: station.distanceDifficulty,
                    neutralPowerHitsTarget: oneOnOneEnabled,
                    compactOneOnOneArc: oneOnOneEnabled || horseJumpShot,
                    rejectUpwardBasketEntry:
                        oneOnOneEnabled && oneOnOneFinish != .JUMPER,
                    oneOnOneFlightSeconds: socket.map { self.oneOnOneFlightSecondsFrom(release: $0, finish: oneOnOneFinish) }
                )
                if let socket = socket {
                    ALog.i(
                        "TRIPLE_PLAY",
                        "botLaunch finish=\(oneOnOneFinish.name) releaseY=\(javaString(socket.y)) " +
                            "distanceM=\(javaString(khypot(socket.x - worldHoop().x, socket.z - worldHoop().z))) " +
                            "flight=\(javaString(state.expectedFlightSeconds))"
                    )
                }

                botAimAnimator = nil
                botPullBack = 0
                botPhysicsState = state
                botShotBlockDrawing.reset(); botShotBlockClockNanos = ASystem.nanoTime()
                botPhysicsGeometry = geometry
                botBallX = state.x
                botBallY = state.y
                botShotLastFrameNanos = 0
                settlingBalls.remove("bot")
                botShotFrameRunning = true

                removeCallbacks(botPhysicsFrameRunnable)
                postOnAnimation(botPhysicsFrameRunnable)
                invalidate()
            },
            onCancel: { _ in
                cancelled = true
            }
        ))
        aimAnimator.start()
        botAimAnimator = aimAnimator
    }

    // MARK: - Solo, Practice and Challenge human (Kotlin 5632-5717)

    /**
     * index is the logical answer index (A=0, B=1...). The Kotlin doc comment says stationForAnswer()
     * mirrors the stations in RTL; the code does not (spec 09 §8.13), and neither does this port.
     */
    func setStation(index: Int, animate: Bool = true) {
        humanWaitingForTurn = false
        let safe = index.coerceIn(0, answerCount - 1)
        selectedStation = safe
        let point = stationScreenPoint(index: safe, count: answerCount)
        setPlayerPosition(x: point.x, y: point.y, animate: animate)
        shotGuidesVisible = true
        invalidate()
    }

    /**
     * Starts a real physics shot.
     *
     * pullBackAtRelease is the MAXIMUM pull-back reached during the gesture, not the
     * current phone angle after the hand has already returned forward.
     */
    func animateShot(
        skill: ShotSkill,
        stationIndex: Int,
        answerCount: Int,
        pullBackAtRelease: Float,
        hot: Bool,
        onEnd: @escaping (ShotResult) -> Void
    ) {
        cancelShotSimulation(callEnd: false)

        if width <= 0 || height <= 0 {
            post { [weak self] in
                self?.animateShot(
                    skill: skill,
                    stationIndex: stationIndex,
                    answerCount: answerCount,
                    pullBackAtRelease: pullBackAtRelease,
                    hot: hot,
                    onEnd: onEnd
                )
            }
            return
        }

        hotHand = hot
        ballVisible = true
        let releaseMotion = preReleaseHumanMotionForPull(pull: pullBackAtRelease)
        let start = heldBallPosition(motionOverride: releaseMotion)
        shotGuidesVisible = false
        humanReleaseStartedAtNanos = ASystem.nanoTime()
        shotOnEnd = onEnd
        shotMadeAtSeconds = nil
        beginLiveReplayCapture()

        let geometry = buildPhysicsGeometry()
        let station = stationForAnswer(index: stationIndex, count: answerCount)

        // Aim can travel well outside the rim. The user sees the same target before release.
        let targetX =
            geometry.hoopCenterX +
                skill.aimError.coerceIn(-1.30, 1.30) * aimRangePx()
        let targetY = geometry.hoopY

        // Physics automatically chooses NORMAL / SIDE_ARC / HIGH_LOB from this spot.
        // The player keeps the exact same controls; no extra "hook" gesture is required.
        let state = TripleShotPhysics.createLaunch(
            skill: skill,
            startX: start.x,
            startY: start.y,
            targetX: targetX,
            targetY: targetY,
            pullBack01: pullBackAtRelease.coerceIn(0.22, 1.20),
            geometry: geometry,
            distanceDifficulty: station.distanceDifficulty
        )

        physicsState = state
        humanShotBlockDrawing.reset(); humanShotBlockClockNanos = ASystem.nanoTime()
        physicsGeometry = geometry
        ballX = state.x
        ballY = state.y
        shotLastFrameNanos = 0
        settlingBalls.remove("human")
        shotFrameRunning = true

        removeCallbacks(physicsFrameRunnable)
        postOnAnimation(physicsFrameRunnable)
    }
}
