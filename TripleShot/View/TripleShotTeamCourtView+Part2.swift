import Foundation

// Port of view/TripleShotTeamCourtView.kt (Android 01d5c69), LINES 4587-7698 at 01d5c69 (4576-7547 at 26e145b, 4506-7067
// at 35474fa and 4ca74e4, 4500-7038 at 111205e, 4455-6930
// at b0a04a9, 4390-6792 at 6b21d6b, 4267-6568 at fea74ed, 4008-6007 at 2ba5512, 3940-5926 at 69f01a4), statement by
// statement (spec 12-team2).
// 01d5c69 (owner 2026-12-10, "I think in real game a throw-in can be stolen"; 4366215, ca17c01, 682bb08): the throw-in
// pass goes through the same pass-steal rule as every pass (part 1's likeliestInterceptor, with a computer passer's aim
// error drawn as in passBall); a stolen or deflected throw-in is the defending team's ball at once with "Pass
// intercepted!" (stealInbound: no whistle, the clocks start at that touch). The defence guards during the inbound
// (game/InboundDefense: startInbound rebuilds the defensive assignments and, after a basket, picks the presser; Inbound
// has presserId and passToId; inboundJob, inboundDefenderSpot; updateInbound moves each guarding defender to his spot,
// INBOUND_GUARD_SCALE / INBOUND_GUARD_AT_M, a denier coming from behind going round the receiver, denyApproach; a
// placed inbound puts them there at once). The inbounder throws to the usual receiver when he is open, else to the most
// open teammate (chooseInboundReceiver, InboundRules.chooseReceiver; inboundAimDeg looks at passToId), and walks round
// the players in his way to the ball and out (InboundRules.wayRound). Debug-only: Kotlin's qaStealForced reads
// `qaForceInboundSteal`, set only by the debug InboundLab; iOS has no debug launch extras (DESIGN 3), so qaStealForced
// is always the release value, false, and throwInbound's forced branch never runs (kept statement by statement, like
// debugForceAlley). The TRIPLE_INBOUND logs ("defence=", "choose", "stolen") are ALog (DEBUG builds only).
// 26e145b (see part 1's header; the owner's review of 2026-12-09, items 7.2-7.5): the ball stays drawn on every whistle
// (turnover drops it where it was: dropDeadBall; an out-of-bounds loose ball becomes the dead ball; onDraw draws it,
// spinning as it rolls, and logBallDrawn); after a basket the ball drops through the net and bounces under the basket
// (startScoredDeadBall); the inbound (DeadBall / Inbound, followDeadBall, startInbound, updateInbound, throwInbound,
// finishInbound, inboundAimDeg, game/InboundRules: the inbounder walks to the ball, dribbles it out of bounds and
// throws it in, the pass is never stolen, the clocks start at the catch, and the inbounder may step back onto the court
// for INBOUNDER_RETURN_MS in clampActorToPlayableArea); the camera follows the dead ball (updateCamera's local is
// renamed `followsDeadBall` so that it does not shadow the method followDeadBall) and, during an inbound or while the
// dead ball waits, frames the basket at the end where the ball is (framedHoopIndex); only players who can reach the ball jump for a rebound and the others wait at spots
// that do not move from frame to frame (game/ReboundJumpRules: updateShotReboundAnticipation, updateAiLooseBallChase,
// reboundWaitSpot); a shooter in his follow-through stays put and keeps facing the basket (advancePlannedMovement,
// refreshLiveFacing, game/ShotFollowThrough). TRIPLE_INBOUND / TRIPLE_REBOUND / TRIPLE_BALL / TRIPLE_FACING logs are
// ALog (DEBUG builds only). Companion: INBOUND_WALK_SCALE, INBOUND_RECEIVER_SCALE, INBOUND_OTHERS_SCALE,
// INBOUND_OTHERS_REACH_M, INBOUNDER_RETURN_MS.
// 35474fa (see part 1's header): beginBlockJump turns a blocker to the shooter at take-off (game/BlockFacing, 521cb6c)
// and refreshLiveFacing keeps that view until he lands; the pump fake's defender jumps with it; updateOffBallOffense
// drops a screen whose ball handler has passed (TeamOffBallRules.keepsScreenTarget, yieldScreen "passed", f081296),
// so a set screen no longer sends a player without the ball on a cut.
// 111205e (see part 1's header): 982b3c9 real-basketball spacing for both teams after each player's own move
// (keepTeamSpacing: attackers keep TeamSpacing.GAP_M, every defender but the handler's own guard stays outside
// TeamSpacing.HANDLER_ROOM_M) and help defenders sag toward the paint and the ball in floor metres
// (TeamSpacing.offBallDefenderSpot in updateAiDefender); cf2dcd8 / a864c05 the screener runs to
// TeamOffBallRules.screenSpot beside the guard, flat out while farther than SCREEN_SPRINT_FROM_M, has
// screenReachMs for the run, and the screen is set when screenTouches (floor metres) instead of the screen ellipse;
// the "screen start" / "screen gaveUp" TRIPLE_OFFBALL logs (ALog, DEBUG builds only); a268ead one screen at a time
// per team (decideOffBallMove's canScreen is TeamOffBallRules.mayScreen, the later of two screeners yields by
// keepsScreen, screenOverAt is stamped when the screen is set, giveBall clears every screen at a change of possession
// and the catcher's own). The debug position tags SCREEN / SCREEN_OUT belong to offBallPlanTag (not ported).
// b0a04a9: a computer reach against the person's team takes the ball by the level's share
// (StealOdds.computerReachChance, c8a39a6); players without the ball keep TeamSpacing.GAP_M from their teammates round
// the basket (spacedFromTeammates for the spacing target, the pop after a screen, the drift, the outside spots and the
// pop-out of a V-cut; moveToSpotAndWait's `spread`; 66bd3b9, 1fd5ccf). The debug-only spacing tags (debugHelperId,
// offBallPlanTag) feed debugLogPositions, which is not ported. 6b21d6b (see part 1's header):
// the defence score, the off-ball guard and the post-up step weigh sizeRating; a computer reach takes the ball by
// StealOdds.teamReachChance; defenders box out their man while a shot is up (game/BoxOut); rebounds by each player's
// reach and jump (reboundReachM, jumpAirMs, PlayerBody); the contest counts the defender's reach (BlockRules); the
// eight-view aim of every player and the defenders' facing (refreshLiveFacing, teamDefenseView, teamDefenseTarget,
// game/DefenderFacing); the picture state through the three-quarter pictures (rendererState / rendererState4,
// BasketballDiagonalArt.withView), the follow-through only when its arm fits (shownMotion, game/ShotForm), the bounce
// speed and the person's reach mirror; TEAM_DRIBBLE_PERIOD_MS and REBOUND_JUMP_MS are gone. fea74ed: the rim helper
// (rimHelperId), no computer reach on a ball just caught and computer-on-computer steals scaled (maybeAttemptAiSteal),
// the off-ball decisions of both teams (OffBallPlan, decideOffBallMove, runOffBallPlan, catch shots and open catches;
// the stored maps live in part 1), dribbleWay, the catch bookkeeping in giveBall, the dunk push, the ball dropping
// through the reacting nets (netClocks, netSettleRemainingMs), the four camera views (facingForVelocity, spriteView,
// applySpriteView, shotFacing) and the new companion constants; TEAM_FULL_COURT_STYLE_IDS, NEON_FALLS_GEOMETRY,
// TEAM_OFF_BALL_DECISION_MS and the screen-request constants are gone. 2ba5512 (feed623): a computer pump fake ends the dribble
// (dribbleHold.pickUp; the faker stops and keeps the two-hand hold), giveBall gives a fresh dribble, a player who ended
// the dribble does not travel, and the companion has CROSSOVER_MS and PICKED_UP_HOLD_MOTION. Part 2 of the split class (DESIGN 2.9/2.10): the class, every stored property, the nested types of
// lines 1-3939 and the `override func onDraw(_:) { onDraw_impl(_:) }` stub live in TripleShotTeamCourtView.swift
// (part 1). This file holds only methods, the nested `Transform` type (Kotlin L5560) and the companion object as
// static members. The `L...` numbers in the MARKs and notes below are the Kotlin line numbers of the earlier port
// (8cbb29e); the code is the 69f01a4 code.
// 69f01a4 changes here (see part 1's header): a cut after a screen may become an alley-oop run, and in the alley-oop
// practice stage any cut; the loose ball follows a ReboundPhysics path (knocked balls, missed shots, missed dunks and
// lobs), is out of bounds at a floor bounce beyond the court, plays its rim / glass / floor contacts, and is taken by
// the nearest player whose hands reach it (higher in a jump); the computer runs to where the ball can be taken and
// jumps as it comes down; the receiver of an off-line pass runs to the ball; giveBall can keep the person on the
// passer (pass and cut); the net sound of a basket; the alley-oop and "jump" markers; the spinning loose ball.
//
// Units are Android pixels (DESIGN 2.5): `width`/`height`, `dp()`, every view-space point and `jumpPx` are px, so
// `dp(gap) / transform().scaleX` and every other formula keep Android's density handling.
//
// Fidelity notes (code wins over comments and over the spec text):
// * Kotlin `Float` maths stays `Float` in the same operation order; kotlin.math functions on Float go through the
//   AndroidKit k-functions (computed in Double like the JVM): `ksqrt`, `khypot`, `kpow`, `ksin`, `kexp`, `kmax`/`kmin`
//   (Math.max/min on Float).
// * `Int * Float` promotes the Int (`.toFloat()`), `Long - Float` is a Float operation, `Long / Float` converts the
//   Long first.
// * Kotlin `minByOrNull/maxByOrNull` = AndroidKit `kMinBy/kMaxBy` (first extreme wins); `sortedBy` = `kSortedBy`
//   (stable); `String < String` = `javaPrecedes`.
// * Every `random.nextFloat()` is drawn exactly where Kotlin's short-circuit evaluation draws it.
// * `chooseHelpDefender` (L3166-3171): Kotlin parses `assignmentThreat * if (stat) 54f else 44f - distance * 0.035f`
//   as `assignmentThreat * (if (stat) 54f else (44f - distance * 0.035f))` (the else branch takes the rest of the
//   expression; verified with kotlinc 2.3.21). Spec 12 §4.6/§7.3 reads it as separate terms; the Kotlin parse is
//   ported.
// * `postAction` callbacks are never cancelled; their guards are kept exactly (spec 12 §4.4).
// * Animator end point (f5bc7f9 L4256-4260): Kotlin's trailing `.let { it.copy(y = it.y + worldEndLiftM) }` binds to
//   the inner `if` of `if (worldEndOverride != null) .. else if (..) {..} else {..}.let {..}`, so only a computed end
//   point is lifted (the only caller with an override, the alley-oop, passes no lift: same result either way).

extension TripleShotTeamCourtView {

    // MARK: - Opponent ball-handler helpers (L2993-3107)

    func startAiPumpFake(handler: Actor, defender: Actor, now: Int64) {
        if !handler.hasBall || ballInFlight { return }
        handler.motion = TripleShotPlayerRenderer.Motion.SHOT_LOW
        handler.actionLockUntil = now + 520
        // The fake ends the dribble (owner 2026-12-02): from now on this player passes, shoots or pivots, and the
        // picture stays the two-hand hold instead of going back to a dribble (updateOpponentOffense).
        dribbleHold.pickUp(holderId: handler.id, now: now)
        handler.travelScale = 0
        handler.targetX = handler.x
        handler.targetY = handler.y
        ALog.i("TRIPLE_PLAY", "pumpFake actor=\(handler.id) pickedUp=true")
        let fakeRead: Float =
            (defender.profile.ratings.defense.toFloat() * 0.42 + defender.profile.ratings.agility.toFloat() * 0.32) / 100
        if random.nextFloat() < (0.52 - fakeRead * 0.22).coerceIn(0.18, 0.48) {
            beginBlockJump(actor: defender, targetX: handler.x, targetY: handler.y)
            defender.screenedUntil = max(defender.screenedUntil, now + 420)
        }
        postAction(action: { [self] in
            if handler.hasBall && !ballInFlight && handler.motion == TripleShotPlayerRenderer.Motion.SHOT_LOW {
                handler.motion = withBallMotion(actor: handler)
                invalidate()
            }
        }, delay: 430)
    }

    func aiShotQuality(actor: Actor) -> Float {
        let dist = metresToHoop(actor: actor)
        let line = threeLineM(actor: actor)
        let shootingRating: Float = zoneRating(actor: actor).toFloat() / 100
        let offense: Float = actor.profile.ratings.offense.toFloat() / 100
        let openness: Float = 1 - contest01(shooter: actor)
        // Further out is harder; every metre past just-behind-the-line costs more (no half-court looks).
        let distancePenalty: Float
        if dist < TeamCourtMetres.INSIDE_RANGE_M {
            distancePenalty = 0
        } else if !AiShotPolicy.isThree(distanceM: dist, threeLineM: line) {
            distancePenalty = 0.04
        } else {
            distancePenalty = 0.08 + beyondLinePenalty(actor: actor) / 100
        }
        let quality: Float =
            0.08 + shootingRating * 0.58 + offense * 0.13 + openness * 0.27 - distancePenalty
        return quality.coerceIn(0.08, 0.95)
    }

    /**
     * The current character model has no dedicated PASSING/VISION field. Ball handling, offense and
     * agility therefore form a local proxy until the roster model is deliberately extended.
     */
    func passingSkillProxy(actor: Actor) -> Float {
        let ratings = actor.profile.ratings
        let sum: Float =
            ratings.ballHandling.toFloat() * 0.48 + ratings.offense.toFloat() * 0.30 + ratings.agility.toFloat() * 0.22
        return sum / 100
    }

    /** Local ownership hook: H0 is the real player in bot-team matches. */
    func isHumanOwned(actor: Actor) -> Bool { return actor.id == "H0" }

    func aiPassScore(from: Actor, to: Actor) -> Float {
        let receiverDefenderDistance: Float =
            nearestDefender(actor: to, maxSource: 1000).map { distance(a: to, b: $0) } ?? 999
        let openness: Float = ((receiverDefenderDistance - 65) / 180).coerceIn(0, 1)
        let receiverShot = aiShotQuality(actor: to)
        let lane = passLaneSafety(from: from, to: to)
        let progress: Float = (1 - distanceToHoop(a: to) / 520).coerceIn(0, 1)
        let humanInvolvement: Float = (to.team == from.team && isHumanOwned(actor: to)) ? 0.16 : 0
        let roleFit: Float
        switch to.role {
        case .POINT_GUARD: roleFit = from.role != .POINT_GUARD ? 0.055 : 0
        case .WING: roleFit = (to.profile.ratings.threePoint >= 72 && openness > 0.55) ? 0.045 : 0
        case .INTERIOR: roleFit = distanceToHoop(a: to) < 210 ? 0.055 : 0
        }
        let score: Float =
            receiverShot * 0.34 + openness * 0.27 + lane * 0.24 + progress * 0.11 + humanInvolvement + roleFit
        return score.coerceIn(0, 1)
    }

    func passLaneSafety(from: Actor, to: Actor) -> Float {
        let start = APointF(from.x, from.y)
        let end = APointF(to.x, to.y)
        let nearestPathDefender: Float = teamCourtPart2MinOrNull(
            actors
                .filter { $0.team != from.team }
                .map { distancePointToSegment(p: APointF($0.x, $0.y), a: start, b: end) }
        ) ?? 180
        let geometric: Float = ((nearestPathDefender - 28) / 125).coerceIn(0, 1)
        let skill = passingSkillProxy(actor: from)
        return (geometric * 0.82 + skill * 0.18).coerceIn(0, 1)
    }

    func driveAdvantage(attacker: Actor, defender: Actor?) -> Float {
        guard let defender = defender else { return 0.35 }
        let a = attacker.profile.ratings
        let attack: Float =
            a.speed.toFloat() * 0.18 +
            a.agility.toFloat() * 0.22 +
            a.strength.toFloat() * 0.18 +
            a.inside.toFloat() * 0.20 +
            a.offense.toFloat() * 0.22
        let d = defender.profile.ratings
        let defense: Float =
            d.speed.toFloat() * 0.12 +
            d.agility.toFloat() * 0.18 +
            d.strength.toFloat() * 0.15 +
            d.sizeRating.toFloat() * 0.10 +
            d.defense.toFloat() * 0.30 +
            d.blocking.toFloat() * 0.15
        return ((attack - defense) / 100).coerceIn(-0.35, 0.35)
    }

    func primaryDefenderFor(offense: Actor) -> Actor? {
        guard let id = defensiveAssignments.first(where: { $0.value == offense.id })?.key else { return nil }
        return actors.first(where: { $0.id == id })
    }

    // MARK: - Defense (L3108-3520)

    func updateOffBallAndDefense(now: Int64) {
        guard let liveOffense = possession else { return }
        let handler = currentBallHandler()

        let expectedDefenders = actors.filter { $0.team != liveOffense }.count
        let expectedDefendingTeam: Team = liveOffense == .HUMAN ? .OPPONENT : .HUMAN
        if defendingTeam != expectedDefendingTeam ||
            defensiveAssignments.count != expectedDefenders ||
            defensiveAssignments.values.contains(where: { id in
                !actors.contains(where: { $0.id == id && $0.team == liveOffense })
            }) {
            prepareDefenseForPossession(offenseTeam: liveOffense, now: now)
        }

        let assignments = assignmentActors()
        let helperId: String? =
            activeDefenseScheme == .MAN_TO_MAN ? chooseHelpDefender(assignments: assignments, handler: handler, now: now)
            : nil
        // Kotlin `debugHelperId = helperId`: the debug-only spacing tag, not ported (see the header).

        let handlersGuardId: String? = (handler?.hasBall == true ? handler : nil).flatMap { h in
            activeDefenseScheme == .ZONE ? zoneOnBallDefenderId(handler: h) : primaryDefenderFor(offense: h)?.id
        }
        for actor in actors {
            if possession != liveOffense { return }
            if actor.controlled || actor.hasBall { continue }

            if actor.team == liveOffense {
                updateOffBallOffense(actor: actor, handler: handler, now: now)
            } else {
                guard let assigned = assignments[actor.id] else { continue }
                updateAiDefender(defender: actor, assigned: assigned, handler: handler, helping: helperId == actor.id,
                                 now: now)
            }
            if let handler = handler, handler.hasBall {
                keepTeamSpacing(actor: actor, handler: handler, handlersGuardId: handlersGuardId, now: now)
            }
        }
    }

    /**
     * Real-basketball spacing after each player's own move (lead 2026-12-04; the store pictures had another player within
     * 2.5-3 m of the action in 67 of 75 steal moments). An attacker without the ball who is not screening, cutting or
     * posting up keeps TeamSpacing.GAP_M from the handler and his teammates (sliding round the basket to a corner, wing,
     * the top or the short corner); every defender but the handler's own guard stays outside TeamSpacing.HANDLER_ROOM_M
     * of the handler, so help defence sags toward the paint without crowding the ball. Both teams.
     */
    func keepTeamSpacing(actor: Actor, handler: Actor, handlersGuardId: String?, now: Int64) {
        if !TeamSpacing.ENABLED || actor.controlled || actor.hasBall || actor.shot != nil { return }
        if actor.team == handler.team {
            if actor.screenTargetId != nil || actor.cutUntil > now || actor.id == alleyRunId { return }
            let plan = livePlan(actor: actor, now: now)
            if plan?.move == TeamOffBallRules.Move.POST_UP { return }
            if let plan = plan, plan.move == TeamOffBallRules.Move.V_CUT && (plan.phase == 0 || plan.reverse) { return }
            let spot = spacedFromTeammates(actor: actor, target: APointF(actor.targetX, actor.targetY))
            if spot.x != actor.targetX || spot.y != actor.targetY {
                moveAiToward(actor: actor, tx: spot.x, ty: spot.y, speedScale: actor.travelScale)
            }
        } else {
            if actor.id == handlersGuardId { return }
            let hoop = attackingHoop(team: handler.team)
            let (x, z) = TeamSpacing.outsideHandlerRoom(
                TeamCourtMetres.metresX(actor.targetX), TeamCourtMetres.metresZ(actor.targetY),
                TeamCourtMetres.metresX(handler.x), TeamCourtMetres.metresZ(handler.y),
                TeamCourtMetres.metresX(hoop.footX), TeamCourtMetres.metresZ(hoop.footY)
            )
            let sx = TeamCourtMetres.sourceX(x)
            let sy = TeamCourtMetres.sourceY(z)
            if sx != actor.targetX || sy != actor.targetY {
                moveAiToward(actor: actor, tx: sx, ty: sy, speedScale: actor.travelScale)
            }
        }
    }

    func chooseHelpDefender(assignments: KLinkedMap<String, Actor>, handler: Actor?, now: Int64) -> String? {
        guard let handler = handler else { return nil }
        let handlerDefender = assignments.first(where: { $0.value.id == handler.id })?.key
        let primary = handlerDefender.flatMap { id in actors.first(where: { $0.id == id }) }
        let beaten: Bool
        if let primary = primary {
            beaten = distance(a: primary, b: handler) > 150
        } else {
            beaten = true
        }
        let rimPressure = distanceToHoop(a: handler) < 220
        let idleMs = handlerIdleMs(handler: handler, now: now)
        let doubleTeamAfterMs = defenseAgainst(attacker: handler).doubleTeamAfterMs
        let stationaryDoubleTeam: Bool
        if handler.team == .HUMAN, let doubleTeamAfterMs = doubleTeamAfterMs {
            stationaryDoubleTeam = idleMs >= doubleTeamAfterMs &&
                abs(handler.vx) + abs(handler.vy) <= Self.STATIONARY_HANDLER_SOURCE_EPS
        } else {
            stationaryDoubleTeam = false
        }
        if !beaten && !rimPressure && !stationaryDoubleTeam { return nil }

        let scored: [(String, Float)] = assignments
            .filter { entry in entry.key != handlerDefender && !entry.value.hasBall }
            .compactMap { entry -> (String, Float)? in
                let defenderId = entry.key
                let assignment = entry.value
                guard let defender = actors.first(where: { $0.id == defenderId }) else { return nil }
                if defender.controlled { return nil }
                let assignmentThreat = aiShotQuality(actor: assignment)
                let doubleTeamBonus: Float = stationaryDoubleTeam ? 24 : 0
                let defenseTerm: Float = defender.profile.ratings.defense.toFloat() * 0.48
                let agilityTerm: Float = defender.profile.ratings.agility.toFloat() * 0.28
                // Kotlin: `assignmentThreat * if (stationaryDoubleTeam) 54f else 44f - distance(defender, handler) * 0.035f`
                // = `assignmentThreat * (if (stationaryDoubleTeam) 54f else (44f - distance(defender, handler) * 0.035f))`.
                let threatWeight: Float = stationaryDoubleTeam ? 54 : 44 - distance(a: defender, b: handler) * 0.035
                let score: Float = defenseTerm + agilityTerm + doubleTeamBonus - assignmentThreat * threatWeight
                return (defenderId, score)
            }
        guard let best = scored.kMaxBy({ $0.1 }) else { return nil }
        let threshold: Float = stationaryDoubleTeam ? 3 : 9
        return best.1 > threshold ? best.0 : nil
    }

    func handlerIdleMs(handler: Actor, now: Int64) -> Int64 {
        let since = max(handler.possessionReceivedAt, handler.lastMeaningfulMovementAt)
        return (now - since).coerceAtLeast(0)
    }

    func updateAiDefender(
        defender: Actor,
        assigned: Actor,
        handler: Actor?,
        helping: Bool,
        now: Int64
    ) {
        if practiceQuiet { return }
        if let handler = handler, defender.id == rimHelperId(handler: handler) {
            // TeamDefenseLevels.RIM_HELP_M: step into the way to the rim of a computer handler's drive.
            let h = hoopLocalM(team: handler.team, x: handler.x, y: handler.y)
            let spot = TeamDefenseLevels.rimHelpSpot(handlerLat: h[0], handlerToward: h[1])
            let p = sourceFromHoopM(team: handler.team, lateralM: spot[0], towardM: spot[1])
            moveAiToward(actor: defender, tx: p.x, ty: p.y, speedScale: 1)
            return
        }
        if activeDefenseScheme == .ZONE {
            /*
             * Zone still needs a real on-ball defender. The closest zone defender steps up and
             * applies the same screen-space pressure as man defense; the other two keep distinct
             * left/right/paint responsibilities instead of collapsing into the middle.
             */
            let liveHandler: Actor? = (handler?.hasBall == true) ? handler : nil
            let onBallId: String? = liveHandler.flatMap { zoneOnBallDefenderId(handler: $0) }
            if let liveHandler = liveHandler, onBallId == defender.id {
                let tuning = defenseFor(defender: defender)
                let protectedHoop = attackingHoop(team: liveHandler.team)
                let hoopDx = protectedHoop.footX - liveHandler.x
                let hoopDy = protectedHoop.footY - liveHandler.y
                let hoopLen = ksqrt(hoopDx * hoopDx + hoopDy * hoopDy).coerceAtLeast(1)
                let shooterThreat: Float =
                    max(liveHandler.profile.ratings.midRange, liveHandler.profile.ratings.threePoint).toFloat() / 100
                let idleMs = handlerIdleMs(handler: liveHandler, now: now)
                let idlePressure01: Float =
                    ((idleMs - Self.TEAM_PRESSURE_TIGHTEN_START_MS).toFloat() /
                        (Self.TEAM_PRESSURE_TIGHTEN_FULL_MS - Self.TEAM_PRESSURE_TIGHTEN_START_MS).coerceAtLeast(1).toFloat())
                        .coerceIn(0, 1)
                let pressure01 = idlePressure01 * tuning.idlePressureScale
                let baseGapDp: Float = (61 - shooterThreat * 13).coerceIn(45, 61)
                let desiredGapDp: Float =
                    tuning.onBallGapDp(
                        defenseRating: defender.profile.ratings.defense,
                        baseGapDp: baseGapDp,
                        idlePressure01: idlePressure01,
                        idleCloseDp: 16,
                        toughMinGapDp: 30
                    )
                let sourceGap = dp(v: desiredGapDp) / transform().scaleX.coerceAtLeast(0.001)
                let targetX = liveHandler.x + hoopDx / hoopLen * sourceGap
                let targetY = liveHandler.y + hoopDy / hoopLen * sourceGap
                let visualDistance = distanceView(a: viewPoint(actor: defender), b: viewPoint(actor: liveHandler))
                let urgencyBase: Float = (visualDistance > dp(v: 150) ? 1.22 : 1.04) + pressure01 * 0.14
                let urgency: Float = urgencyBase * tuning.urgencyScale
                moveAiToward(actor: defender, tx: targetX, ty: targetY, speedScale: urgency)
                maybeAttemptAiSteal(defender: defender, handler: liveHandler, now: now, aggression01: pressure01)
            } else {
                let idleMs: Int64 = liveHandler.map { handlerIdleMs(handler: $0, now: now) } ?? 0
                let doubleTeamAfterMs: Int64? = liveHandler.flatMap { defenseAgainst(attacker: $0).doubleTeamAfterMs }
                let secondPressureId: String?
                if let liveHandler = liveHandler,
                   liveHandler.team == .HUMAN,
                   let doubleTeamAfterMs = doubleTeamAfterMs,
                   idleMs >= doubleTeamAfterMs {
                    secondPressureId = zoneSecondPressureDefenderId(handler: liveHandler, onBallId: onBallId)
                } else {
                    secondPressureId = nil
                }
                if let liveHandler = liveHandler, secondPressureId == defender.id {
                    let handlerView = viewPoint(actor: liveHandler)
                    let primary = onBallId.flatMap { id in actors.first(where: { $0.id == id }) }
                    let primaryView = primary.map { viewPoint(actor: $0) }
                    var vx: Float = primaryView.map { $0.x - handlerView.x } ?? 0
                    var vy: Float = primaryView.map { $0.y - handlerView.y } ?? -1
                    var len = ksqrt(vx * vx + vy * vy)
                    if len < 1 { vx = 0; vy = -1; len = 1 }
                    let gapPx = dp(v: 42)
                    let targetView = APointF(
                        handlerView.x - vx / len * gapPx,
                        handlerView.y - vy / len * gapPx
                    )
                    let sourceTarget = viewToSource(x: targetView.x, y: targetView.y)
                    moveAiToward(actor: defender, tx: sourceTarget.x, ty: sourceTarget.y,
                                 speedScale: 1.02 * defenseFor(defender: defender).urgencyScale)
                    defender.facing = stableIdleFacingTowardPoint(actor: defender, targetX: liveHandler.x,
                                                                  targetY: liveHandler.y)
                    maybeAttemptAiSteal(defender: defender, handler: liveHandler, now: now, aggression01: 0.55)
                } else {
                    let target = zoneDefenseTarget(defender: defender, assigned: assigned, handler: liveHandler)
                    let screenedScale: Float = defender.screenedUntil > now ? 0.40 : 0.86
                    moveAiToward(actor: defender, tx: target.x, ty: target.y, speedScale: screenedScale)
                }
            }
            return
        }

        let protectedHoop = attackingHoop(team: assigned.team)

        // The primary on-ball defender must actually GUARD the ball. Source-space gaps became
        // visually huge once the camera zoomed in, which is why a human handler could stand still
        // for seconds while the bot watched from several body lengths away. Keep the basketball
        // gap in screen dp, convert it back to court coordinates, and close it assertively.
        if assigned.hasBall {
            let tuning = defenseFor(defender: defender)
            let hoopDxLive = protectedHoop.footX - assigned.x
            let hoopDyLive = protectedHoop.footY - assigned.y
            let hoopLenLive = ksqrt(hoopDxLive * hoopDxLive + hoopDyLive * hoopDyLive).coerceAtLeast(1)
            let shooterThreat: Float =
                max(assigned.profile.ratings.midRange, assigned.profile.ratings.threePoint).toFloat() / 100
            let idleMs = handlerIdleMs(handler: assigned, now: now)
            let idlePressure01: Float =
                ((idleMs - Self.TEAM_PRESSURE_TIGHTEN_START_MS).toFloat() /
                    (Self.TEAM_PRESSURE_TIGHTEN_FULL_MS - Self.TEAM_PRESSURE_TIGHTEN_START_MS).coerceAtLeast(1).toFloat())
                    .coerceIn(0, 1)
            // Easier computer defense: standing still invites less pressure (TOUGH x1 = original).
            let pressure01 = idlePressure01 * tuning.idlePressureScale
            // A stationary dribbler gradually loses cushion. We do NOT jump immediately to a steal;
            // the defender first closes the gap, then reaches more often if the handler keeps doing
            // nothing. This creates the requested basketball escalation instead of an arcade trap.
            // The cushion, its minimum and the rating spread come from the defender level.
            let baseGapDp: Float = (58 - shooterThreat * 12).coerceIn(44, 58)
            let desiredGapDp: Float =
                tuning.onBallGapDp(
                    defenseRating: defender.profile.ratings.defense,
                    baseGapDp: baseGapDp,
                    idlePressure01: idlePressure01
                )
            let sourceGap = dp(v: desiredGapDp) / transform().scaleX.coerceAtLeast(0.001)
            let targetX = assigned.x + hoopDxLive / hoopLenLive * sourceGap
            let targetY = assigned.y + hoopDyLive / hoopLenLive * sourceGap
            let visualDistance = distanceView(a: viewPoint(actor: defender), b: viewPoint(actor: assigned))
            let closeUrgencyBase: Float = (visualDistance > dp(v: 150) ? 1.22 : 1.06) + pressure01 * 0.16
            let closeUrgency: Float = closeUrgencyBase * tuning.urgencyScale
            moveAiToward(actor: defender, tx: targetX, ty: targetY, speedScale: closeUrgency)
            maybeAttemptAiSteal(defender: defender, handler: assigned, now: now, aggression01: pressure01)
            return
        }

        if helping, let handler = handler, handler.hasBall {
            let idleMs = handlerIdleMs(handler: handler, now: now)
            let doubleTeamAfterMs = defenseFor(defender: defender).doubleTeamAfterMs
            if handler.team == .HUMAN,
               let doubleTeamAfterMs = doubleTeamAfterMs,
               idleMs >= doubleTeamAfterMs &&
                abs(handler.vx) + abs(handler.vy) <= Self.STATIONARY_HANDLER_SOURCE_EPS {
                let handlerView = viewPoint(actor: handler)
                let primary = primaryDefenderFor(offense: handler)
                let primaryView = primary.map { viewPoint(actor: $0) }
                var vx: Float = primaryView.map { $0.x - handlerView.x } ?? 0
                var vy: Float = primaryView.map { $0.y - handlerView.y } ?? -1
                var len = ksqrt(vx * vx + vy * vy)
                if len < 1 { vx = 0; vy = -1; len = 1 }
                // Arrive from the opposite shoulder so the double-team looks purposeful rather than
                // like two defenders stacking on one pixel.
                let gapPx = dp(v: 39)
                let targetView = APointF(
                    handlerView.x - vx / len * gapPx,
                    handlerView.y - vy / len * gapPx
                )
                let sourceTarget = viewToSource(x: targetView.x, y: targetView.y)
                moveAiToward(actor: defender, tx: sourceTarget.x, ty: sourceTarget.y,
                             speedScale: 1.10 * defenseFor(defender: defender).urgencyScale)
                defender.facing = stableIdleFacingTowardPoint(actor: defender, targetX: handler.x, targetY: handler.y)
                let aggression: Float =
                    ((idleMs - doubleTeamAfterMs).toFloat() / 1800).coerceIn(0.45, 1)
                maybeAttemptAiSteal(defender: defender, handler: handler, now: now, aggression01: aggression)
                return
            }
        }

        let shooterThreat: Float =
            max(assigned.profile.ratings.midRange, assigned.profile.ratings.threePoint).toFloat() / 100
        // Off the ball the defender sags toward the paint and the ball, in floor metres, more against a poor shooter
        // (TeamSpacing.offBallDefenderSpot, lead 2026-12-04; the old screen-dp denial stood 0.9 m off the man).
        let ballSource: Actor = (handler?.hasBall == true ? handler : nil) ?? assigned
        let shooter01: Float = ((shooterThreat - 0.6) / 0.35).coerceIn(0, 1)
        let (sagX, sagZ) = TeamSpacing.offBallDefenderSpot(
            TeamCourtMetres.metresX(assigned.x), TeamCourtMetres.metresZ(assigned.y),
            TeamCourtMetres.metresX(protectedHoop.footX), TeamCourtMetres.metresZ(protectedHoop.footY),
            TeamCourtMetres.metresX(ballSource.x), TeamCourtMetres.metresZ(ballSource.y), shooter01
        )
        var targetX = TeamCourtMetres.sourceX(sagX)
        var targetY = TeamCourtMetres.sourceY(sagZ)

        // One helper only. The helper still keeps a foot in its own matchup so an ordinary drive does
        // not collapse all three defenders into the same pixel.
        if helping, let handler = handler {
            let helpHoop = attackingHoop(team: handler.team)
            let helpDx = helpHoop.footX - handler.x
            let helpDy = helpHoop.footY - handler.y
            let helpLen = ksqrt(helpDx * helpDx + helpDy * helpDy).coerceAtLeast(1)
            let helpX = handler.x + helpDx / helpLen * 82
            let helpY = handler.y + helpDy / helpLen * 82
            targetX = targetX * 0.62 + helpX * 0.38
            targetY = targetY * 0.62 + helpY * 0.38
        }

        let separated = applyTeammateSpacing(actor: defender, target: APointF(targetX, targetY), defenseSpacing: true)
        let screenedScale: Float = defender.screenedUntil > now ? 0.36 : 0.90
        moveAiToward(actor: defender, tx: separated.x, ty: separated.y, speedScale: screenedScale)

        // Unreachable on Android too (assigned.hasBall returned above); kept statement by statement.
        if assigned.hasBall { maybeAttemptAiSteal(defender: defender, handler: assigned, now: now) }
    }

    /**
     * The person's computer teammate who helps at the rim against a computer ball handler's drive
     * (TeamDefenseLevels.needsRimHelp): the one nearest the basket who is not guarding the handler; null otherwise.
     */
    func rimHelperId(handler: Actor) -> String? {
        if handler.team != .OPPONENT || !handler.hasBall { return nil }
        if !TeamDefenseLevels.needsRimHelp(handlerIsComputer: !handler.controlled,
                                           handlerToRimM: metresToHoop(actor: handler)) { return nil }
        let onBall = primaryDefenderFor(offense: handler)?.id
        let hoop = attackingHoop(team: handler.team)
        return actors.filter { $0.team == .HUMAN && !$0.controlled && $0.id != onBall }
            .kMinBy { TeamCourtMetres.distance(sourceDx: hoop.footX - $0.x, sourceDy: hoop.footY - $0.y) }?
            .id
    }

    func zoneBaseAnchor(defender: Actor) -> APointF {
        let hoop = defendingHoop(team: defender.team)
        let towardCenter = towardCenterSign(hoop: hoop)
        let mirror: Float = defender.team == .HUMAN ? 1 : -1
        let anchor: APointF
        switch defender.role {
        case .INTERIOR:
            anchor = APointF(hoop.footX, hoop.footY + towardCenter * 96)
        case .WING:
            anchor = APointF(hoop.footX + mirror * 165, hoop.footY + towardCenter * 162)
        case .POINT_GUARD:
            anchor = APointF(hoop.footX - mirror * 205, hoop.footY + towardCenter * 220)
        }
        return clampPointToPlayable(point: anchor)
    }

    func zoneOnBallDefenderId(handler: Actor) -> String? {
        return actors
            .filter { $0.team != handler.team }
            .kMinBy { defender -> Float in
                let anchor = zoneBaseAnchor(defender: defender)
                let dx = handler.x - anchor.x
                let dy = (handler.y - anchor.y) * 0.78
                return dx * dx + dy * dy
            }?
            .id
    }

    func zoneSecondPressureDefenderId(handler: Actor, onBallId: String?) -> String? {
        return actors
            .filter { $0.team != handler.team && $0.id != onBallId && !$0.controlled }
            .kMinBy { distanceView(a: viewPoint(actor: $0), b: viewPoint(actor: handler)) }?
            .id
    }

    /**
     * 3v3 2-1 zone shell:
     * - INTERIOR protects the paint,
     * - WING owns one elbow/side,
     * - POINT_GUARD owns the opposite higher side/perimeter.
     *
     * The whole shell slides toward the live ball only a limited amount, so three defenders never
     * turn into one pile in the middle. The closest defender is separately promoted to on-ball
     * pressure by [zoneOnBallDefenderId].
     */
    func zoneDefenseTarget(defender: Actor, assigned: Actor, handler: Actor?) -> APointF {
        let anchor = zoneBaseAnchor(defender: defender)

        var x = anchor.x
        var y = anchor.y

        if let live = handler {
            // Slide the shell, but cap the movement so the three zone lanes remain visibly distinct.
            x += (live.x - anchor.x).coerceIn(-120, 120) * 0.36
            y += (live.y - anchor.y).coerceIn(-95, 95) * 0.32
        }

        // Shade a nearby assigned threat without abandoning the defender's zone.
        let assignedDx = assigned.x - anchor.x
        let assignedDy = assigned.y - anchor.y
        if ksqrt(assignedDx * assignedDx + assignedDy * assignedDy) < 245 {
            x += assignedDx * 0.14
            y += assignedDy * 0.12
        }

        return clampPointToPlayable(point: APointF(x, y))
    }

    func maybeAttemptAiSteal(
        defender: Actor,
        handler: Actor,
        now: Int64,
        aggression01: Float = 0
    ) {
        // Nobody strips a shooter who is already in the air; the ball is his until it leaves the hand.
        if handler.shot != nil { return }
        // ... nor a ball that was caught a moment ago (BallHandlerRules.CATCH_PROTECT_MS).
        if !BallHandlerRules.mayStrip(msSinceCatch: now - handler.possessionReceivedAt) { return }
        // A person gets a moment after the question (or after winning the ball) before anyone reaches in.
        if handler.team == .HUMAN && now - possessionStartedAt < DefenseTuning.CHECK_BALL_GRACE_MS { return }
        let tuning = defenseFor(defender: defender)
        let aggression = aggression01.coerceIn(0, 1)
        // Easier computer defenders wait longer between reaches; better stealers wait less.
        let toughRetryMs: Int64 = (Self.TEAM_STEAL_RETRY_MS.toFloat() - aggression * 360).toLong().coerceAtLeast(560)
        let retryMs: Int64 = tuning.stealRetryMs(stealRating: defender.profile.ratings.stealing, toughRetryMs: toughRetryMs)
        if now - defender.lastStealAttempt < retryMs { return }

        // Reach is in court metres, like collision. Camera zoom never changes the rules.
        let gap = floorDistance(a: defender, b: handler)
        let idleMs = handlerIdleMs(handler: handler, now: now)
        if handler.team == .HUMAN && idleMs < Self.TEAM_STEAL_PATIENCE_MS && gap > 0.9 { return }
        let reachBase: Float = 1.15 + defender.profile.ratings.stealing.toFloat() * 0.003 + aggression * 0.15
        let reach: Float = reachBase * tuning.stealReachScale
        if gap > reach { return }

        defender.lastStealAttempt = now
        defender.facing = facingTowardActor(actor: defender, target: handler)
        defender.motion = TripleShotPlayerRenderer.Motion.STEAL
        defender.actionLockUntil = now + 390

        // Whether the reach takes the ball: the defender's Stealing against the handler's Ball handling (StealOdds, owner
        // 2026-12-03). Against the person's team the Defender level also sets how well the ball is protected, the
        // mirror of the person's own reaches (StealOdds.computerReachShare, lead 2026-12-04).
        let reachChance: Float = handler.team == Team.HUMAN
            ? StealOdds.computerReachChance(stealing: defender.profile.ratings.stealing,
                                            ballHandling: handler.profile.ratings.ballHandling, level: defenseLevel)
            : StealOdds.teamReachChance(stealing: defender.profile.ratings.stealing,
                                        ballHandling: handler.profile.ratings.ballHandling)
        let chance: Float =
            reachChance * TeamDefenseLevels.stealScale(defenderIsComputer: true, ballIsComputers: !handler.controlled)
        let success = random.nextFloat() < chance
        ALog.i("TRIPLE_STEAL", "ai reach defender=\(defender.characterId) handler=\(handler.characterId) " +
            "handlerTeam=\(handler.team.name) person=\(handler.controlled) level=\(tuning.level.name) stealing=\(defender.profile.ratings.stealing) " +
            "handling=\(handler.profile.ratings.ballHandling) chance=\(fmt2(value: chance)) success=\(success)")

        if success {
            // Show the steal action before transferring the ball. This makes the cause of the
            // turnover readable instead of making the ball suddenly appear in another sprite.
            handler.actionLockUntil = max(handler.actionLockUntil, now + 190)
            postAction(action: { [self] in
                if handler.hasBall && possession == handler.team {
                    handler.hasBall = false
                    giveBall(actor: defender)
                    listener?.onStatus(
                        message: context.getString(
                            defender.team == .HUMAN ? R.string.minik_swish_team_steal_success
                            : R.string.minik_swish_team_opponent_steal_success
                        ),
                        team: defender.team
                    )
                }
            }, delay: Self.STEAL_TRANSFER_DELAY_MS)
        } else {
            postAction(action: {
                if !defender.hasBall && defender.motion == TripleShotPlayerRenderer.Motion.STEAL {
                    defender.motion = TripleShotPlayerRenderer.Motion.IDLE
                }
            }, delay: 390)
        }
    }

    // MARK: - Off-ball offense (L3522-3780)

    func beginCut(actor: Actor, now: Int64) {
        actor.screenTargetId = nil
        actor.screenHoldUntil = 0
        let hoop = attackingHoop(team: actor.team)
        let side: Float = actor.x < hoop.footX ? -1 : 1
        let depth: Float = actor.role == .INTERIOR ? 54 : 78
        actor.cutUntil = max(actor.cutUntil, now + BasketballMovement.cutDurationMillis(
            dx: hoop.footX + side * 72 - actor.x,
            dy: hoop.footY + towardCenterSign(hoop: hoop) * depth - actor.y,
            speed: actor.profile.ratings.speed, agility: actor.profile.ratings.agility))
    }

    func updateOffBallOffense(actor: Actor, handler: Actor?, now: Int64) {
        guard let handler = handler else { return }

        // A screen is for the player with the ball (TeamOffBallRules.keepsScreenTarget): once he has passed, the
        // screener drops it and decides another move on the next frame.
        if let screenTargetId = actor.screenTargetId,
           !TeamOffBallRules.keepsScreenTarget(targetId: screenTargetId, ballHandlerId: handler.id) {
            requestedPracticeScreens.remove(actor.id)
            yieldScreen(actor: actor, reason: "passed")
            return
        }
        // A screen decided off the ball (TeamOffBallRules) that could not be set in time is given up.
        if let p = offBallPlans[actor.id] {
            if p.move == TeamOffBallRules.Move.SCREEN && p.phase == 0 && now >= p.until && actor.screenTargetId != nil {
                let target = actors.first(where: { $0.id == actor.screenTargetId })
                let toTargetM: String = target.map { fmt2(value: floorDistance(a: actor, b: $0)) } ?? "null"
                let targetHasBall: String = target.map { String($0.hasBall) } ?? "null"
                ALog.i("TRIPLE_OFFBALL", "screen gaveUp actor=\(actor.id) team=\(actor.team.name) " +
                    "toTargetM=\(toTargetM) targetHasBall=\(targetHasBall)")
                actor.screenTargetId = nil
                actor.screenPlantedAt = 0
            }
        }
        // One screen at a time (TeamOffBallRules.keepsScreen): two on the way at once (after a pass, a restored game),
        // the later one stops and decides another move on the next frame.
        if actor.screenTargetId != nil &&
            !TeamOffBallRules.keepsScreen(me: mateScreen(a: actor), mates: mateScreens(actor: actor), now: now) {
            yieldScreen(actor: actor, reason: "mate")
            return
        }
        if let screenTargetId = actor.screenTargetId {
            let foundTarget = actors.first(where: { $0.id == screenTargetId })
            if foundTarget == nil || foundTarget?.team != actor.team {
                actor.screenTargetId = nil
            } else if let target = foundTarget {
                let defender = actors.filter({ $0.team != target.team }).kMinBy { floorDistance(a: target, b: $0) }
                if let defender = defender {
                    // Shoulder to shoulder beside the guard, on the screener's side (TeamOffBallRules.screenSpot); from
                    // far away (real spacing) the screener hurries.
                    let (spotX, spotZ) = TeamOffBallRules.screenSpot(
                        TeamCourtMetres.metresX(defender.x), TeamCourtMetres.metresZ(defender.y),
                        TeamCourtMetres.metresX(target.x), TeamCourtMetres.metresZ(target.y),
                        TeamCourtMetres.metresX(actor.x), TeamCourtMetres.metresZ(actor.y)
                    )
                    let tx = TeamCourtMetres.sourceX(spotX)
                    let ty = TeamCourtMetres.sourceY(spotZ)
                    let far = TeamCourtMetres.distance(tx - actor.x, ty - actor.y) > TeamOffBallRules.SCREEN_SPRINT_FROM_M
                    moveAiToward(actor: actor, tx: tx, ty: ty, speedScale: far ? 1 : 0.78)
                    // Set when the screener's body touches the guard's, judged on the floor in metres (the old test
                    // was an ellipse on the screen, which a screener beside the guard in depth never met).
                    if TeamOffBallRules.screenTouches(floorDistance(a: actor, b: defender)) {
                        if actor.screenPlantedAt == 0 { actor.screenPlantedAt = now }
                        actor.travelScale = 0
                        actor.motion = TripleShotPlayerRenderer.Motion.IDLE
                        if now - actor.screenPlantedAt < 180 { return }
                        // A planted screen is brief physical obstruction, not a moving stun.
                        actor.screenHoldUntil = now + TeamOffBallRules.SCREEN_HOLD_MS
                        actor.screenOverAt = TeamOffBallRules.screenOverAt(now)
                        actor.screenPlantedAt = 0
                        let success = random.nextFloat() < BasketballMoves.screenChance(defense: defender.profile.ratings.defense)
                        if success { defender.screenedUntil = now + 1100 + random.nextInt(501).toLong() }
                        ALog.i("TRIPLE_PLAY", "screen actor=\(actor.id) frees=\(target.id)")
                        // Kotlin `if (requestedPracticeScreens.remove(actor.id)) practiceEvent(SCREEN)`:
                        // remove() is true exactly when the id was present.
                        if requestedPracticeScreens.contains(actor.id) {
                            requestedPracticeScreens.remove(actor.id)
                            practiceEvent(skill: BasketballSkill.SCREEN)
                        }
                        actor.screenTargetId = nil
                        actor.screenCooldownUntil = now + Self.TEAM_SCREEN_COOLDOWN_MS
                        if success {
                            maybeSwitchAssignmentsForScreen(screener: actor, ballHandler: target, screenedDefender: defender,
                                                            now: now)
                        }

                        // A real screen should create a second action, not end with the screener
                        // becoming a statue. Strong finishers often roll; others pop back into space.
                        let rollSkill: Float =
                            (actor.profile.ratings.inside.toFloat() * 0.34 +
                                actor.profile.ratings.speed.toFloat() * 0.18 +
                                actor.profile.ratings.agility.toFloat() * 0.18 +
                                actor.profile.ratings.offense.toFloat() * 0.18 +
                                actor.profile.ratings.jumping.toFloat() * 0.12) / 100
                        // The screen is always for the ball handler (keepsScreenTarget above): there is no off-ball
                        // screen that sends its target on a cut any more.
                        if random.nextFloat() < (0.34 + rollSkill * 0.34).coerceIn(0.36, 0.70) {
                            postAction(action: { [self] in
                                if possession != nil && actors.contains(actor) {
                                    beginCut(actor: actor, now: gameTime())
                                    maybeStartAlleyRun(cutter: actor, now: gameTime())
                                }
                            }, delay: 650)
                        }
                    } else {
                        actor.screenPlantedAt = 0
                    }
                    return
                }
            }
        }

        if actor.cutUntil > now {
            let hoop = attackingHoop(team: actor.team)
            let side: Float = actor.x < hoop.footX ? -1 : 1
            let finishDepth: Float = actor.role == .INTERIOR ? 54 : 78
            let target = applyTeammateSpacing(
                actor: actor,
                target: APointF(
                    hoop.footX + side * 72,
                    hoop.footY + towardCenterSign(hoop: hoop) * finishDepth
                )
            )
            moveAiToward(actor: actor, tx: target.x, ty: target.y, speedScale: 1.02)
            return
        }

        runOffBallPlan(actor: actor, handler: handler, now: now)
    }

    /*
     * Off-ball offense (owner, 2026-12-02; rules in TeamOffBallRules). Every few seconds each player without the ball
     * decides once - screen for the ball handler, drift and wait, a V-cut, a corner or wing three spot, the elbow, or
     * a cut and post-up - and carries it out until the next decision. Both teams' players use it.
     */

    /// Kotlin `private class OffBallPlan` (a mutable reference kept in `offBallPlans`, part 1).
    final class OffBallPlan {
        let move: TeamOffBallRules.Move
        let possessionAt: Int64
        var until: Int64
        /** Where the move goes (source units); a V-cut's second leg and a screener's pop go to [x2]/[y2]. */
        var x: Float
        var y: Float
        var x2: Float
        var y2: Float
        let spot: TeamOffBallRules.Spot?
        let reverse: Bool
        var phase: Int
        var phaseAt: Int64
        var arrived: Bool

        init(move: TeamOffBallRules.Move, possessionAt: Int64, until: Int64, x: Float, y: Float, x2: Float = 0,
             y2: Float = 0, spot: TeamOffBallRules.Spot? = nil, reverse: Bool = false, phase: Int = 0,
             phaseAt: Int64 = 0, arrived: Bool = false) {
            self.move = move
            self.possessionAt = possessionAt
            self.until = until
            self.x = x
            self.y = y
            self.x2 = x2
            self.y2 = y2
            self.spot = spot
            self.reverse = reverse
            self.phase = phase
            self.phaseAt = phaseAt
            self.arrived = arrived
        }
    }

    /** The off-ball move a player was making when he caught the ball, for a catch shot that fits it. */
    final class CatchMove {
        let move: TeamOffBallRules.Move
        let at: Int64

        init(move: TeamOffBallRules.Move, at: Int64) {
            self.move = move
            self.at = at
        }
    }

    func livePlan(actor: Actor, now: Int64) -> OffBallPlan? {
        guard let p = offBallPlans[actor.id] else { return nil }
        return p.possessionAt == possessionStartedAt && now < p.until ? p : nil
    }

    /** A point as floor metres from the basket [team] attacks: (lateral, toward mid-court). */
    func hoopLocalM(team: Team, x: Float, y: Float) -> [Float] {
        let hoop = attackingHoop(team: team)
        return [TeamCourtMetres.metresX(sourceDx: x - hoop.footX),
                TeamCourtMetres.metresZ(sourceDy: y - hoop.footY) * towardCenterSign(hoop: hoop)]
    }

    func sourceFromHoopM(team: Team, lateralM: Float, towardM: Float) -> APointF {
        let hoop = attackingHoop(team: team)
        return clampPointToPlayable(
            point: APointF(hoop.footX + TeamCourtMetres.sourceX(metresDx: lateralM),
                           hoop.footY + towardCenterSign(hoop: hoop) * TeamCourtMetres.sourceY(metresDz: towardM))
        )
    }

    func spotSource(team: Team, spot: TeamOffBallRules.Spot) -> APointF {
        let m = TeamOffBallRules.spotM(spot: spot, courtId: currentCourtStyleId)
        return sourceFromHoopM(team: team, lateralM: m[0], towardM: m[1])
    }

    /** Teammates, the ball and the spots teammates are going to, as floor metres from the basket: spots to avoid. */
    func crowdedPointsM(actor: Actor, now: Int64) -> [[Float]] {
        var out: [[Float]] = []
        for mate in actors.filter({ $0.team == actor.team && $0.id != actor.id }) {
            out.append(hoopLocalM(team: actor.team, x: mate.x, y: mate.y))
            if let p = livePlan(actor: mate, now: now) {
                out.append(hoopLocalM(team: actor.team, x: p.x, y: p.y))
                if p.x2 != 0 || p.y2 != 0 { out.append(hoopLocalM(team: actor.team, x: p.x2, y: p.y2)) }
            }
        }
        return out
    }

    func pickSpotFor(
        actor: Actor,
        move: TeamOffBallRules.Move,
        fromM: [Float],
        now: Int64,
        awayFromM: [Float]? = nil
    ) -> TeamOffBallRules.Spot? {
        return TeamOffBallRules.pickSpot(
            candidates: TeamOffBallRules.spotsFor(move: move), courtId: currentCourtStyleId, fromLat: fromM[0],
            fromToward: fromM[1], avoid: crowdedPointsM(actor: actor, now: now),
            awayFromLat: awayFromM?[0], awayFromToward: awayFromM?[1]
        )
    }

    func runOffBallPlan(actor: Actor, handler: Actor, now: Int64) {
        // No set plays while the ball is still being brought up, or right after the possession started.
        if now - possessionStartedAt < Self.TEAM_OFF_BALL_SETUP_GRACE_MS || metresToHoop(actor: handler) > Self.OFF_BALL_FRONT_COURT_M {
            let target = spacedFromTeammates(actor: actor, target: offBallSpacingTarget(actor: actor, handler: handler))
            moveAiToward(actor: actor, tx: target.x, ty: target.y, speedScale: 0.54)
            return
        }
        let plan = livePlan(actor: actor, now: now) ?? decideOffBallMove(actor: actor, handler: handler, now: now)
        // A screen just chosen starts on the next frame (screenTargetId, above).
        if actor.screenTargetId != nil || actor.cutUntil > now { return }
        switch plan.move {
        case .SCREEN:
            // The screen itself ran above (screenTargetId); afterwards a roll is a cut, otherwise pop out.
            if plan.phase == 0 {
                plan.phase = 1
                plan.until = now + TeamOffBallRules.AFTER_SCREEN_MS
                let pop = pickSpotFor(actor: actor, move: TeamOffBallRules.Move.V_CUT,
                                      fromM: hoopLocalM(team: actor.team, x: actor.x, y: actor.y), now: now)
                    ?? TeamOffBallRules.Spot.TOP
                let p = spotSource(team: actor.team, spot: pop)
                plan.x2 = p.x
                plan.y2 = p.y
            }
            // The pop after the screen gets free of the crowd at the ball (TeamSpacing).
            let pop = spacedFromTeammates(actor: actor, target: APointF(plan.x2, plan.y2))
            moveAiToward(actor: actor, tx: pop.x, ty: pop.y, speedScale: 0.8)
        case .DRIFT:
            let drift = spacedFromTeammates(actor: actor, target: APointF(plan.x, plan.y))
            moveAiToward(actor: actor, tx: drift.x, ty: drift.y, speedScale: 0.45)
        case .SPOT_UP, .ELBOW, .POST_UP:
            // A post-up goes close on purpose; the outside spots keep their room.
            moveToSpotAndWait(actor: actor, plan: plan, now: now,
                              speed: plan.move == TeamOffBallRules.Move.POST_UP ? 0.7 : 0.88,
                              spread: plan.move != TeamOffBallRules.Move.POST_UP)
        case .V_CUT:
            if plan.phase == 0 {
                moveAiToward(actor: actor, tx: plan.x, ty: plan.y, speedScale: 0.9)
                let there = TeamCourtMetres.distance(sourceDx: plan.x - actor.x, sourceDy: plan.y - actor.y) <=
                    TeamOffBallRules.ARRIVED_M
                if there || now - plan.phaseAt >= TeamOffBallRules.DIP_MAX_MS {
                    changeVCutDirection(actor: actor, plan: plan, now: now)
                }
            } else {
                // The pop-out keeps its room; a back-door cut into the post goes close on purpose.
                moveToSpotAndWait(actor: actor, plan: plan, now: now, speed: 1, useSecond: true, spread: !plan.reverse)
            }
        }
    }

    func moveToSpotAndWait(
        actor: Actor,
        plan: OffBallPlan,
        now: Int64,
        speed: Float,
        useSecond: Bool = false,
        spread: Bool = false
    ) {
        let spot = APointF(useSecond ? plan.x2 : plan.x, useSecond ? plan.y2 : plan.y)
        let target = spread ? spacedFromTeammates(actor: actor, target: spot) : spot
        let tx = target.x
        let ty = target.y
        if !plan.arrived && TeamCourtMetres.distance(sourceDx: tx - actor.x, sourceDy: ty - actor.y) <= TeamOffBallRules.ARRIVED_M {
            plan.arrived = true
            plan.until = min(plan.until, now + TeamOffBallRules.HOLD_AT_SPOT_MS)
        }
        // On the spot: stand ready for the catch (no drifting about).
        moveAiToward(actor: actor, tx: tx, ty: ty, speedScale: plan.arrived ? 0.35 : speed)
    }

    /** The V-cut's sharp change of direction: pop out the other way (or, for the reverse, cut to the basket). */
    func changeVCutDirection(actor: Actor, plan: OffBallPlan, now: Int64) {
        plan.phase = 1
        plan.phaseAt = now
        plan.until = now + TeamOffBallRules.MAX_TRAVEL_MS
        let guardian = primaryDefenderFor(offense: actor) ?? nearestDefender(actor: actor, maxSource: 1000)
        var lag: Int64 = 0
        if let guardian = guardian, !guardian.controlled {
            // The guard bit on the first step: a moment late after the change of direction.
            lag = TeamOffBallRules.vCutLagMs(
                agility: actor.profile.ratings.agility, offense: actor.profile.ratings.offense,
                guardAgility: guardian.profile.ratings.agility, guardDefense: guardian.profile.ratings.defense,
                random01: random.nextFloat(), guardOnPersonsTeam: guardian.team == .HUMAN, backdoor: plan.reverse)
            guardian.screenedUntil = max(guardian.screenedUntil, now + lag)
        }
        if plan.reverse {
            beginCut(actor: actor, now: now)
            plan.until = actor.cutUntil + TeamOffBallRules.HOLD_AT_SPOT_MS
            let post = pickSpotFor(actor: actor, move: TeamOffBallRules.Move.POST_UP,
                                   fromM: hoopLocalM(team: actor.team, x: actor.x, y: actor.y), now: now)
                ?? TeamOffBallRules.Spot.POST_RIGHT
            let p = spotSource(team: actor.team, spot: post)
            plan.x2 = p.x
            plan.y2 = p.y
            if practiceAlleyFocus?() == true || debugForceAlley() { maybeStartAlleyRun(cutter: actor, now: now) }
        }
        ALog.i("TRIPLE_OFFBALL", "vcutTurn actor=\(actor.id) team=\(actor.team.name) reverse=\(plan.reverse) " +
            "guard=\(guardian?.id ?? "null") lagMs=\(lag)")
    }

    /**
     * Spacing (owner 2026-12-04: "6 players on the same 2-3 meters ... They should try to get free for a throw"): the
     * spot a player without the ball goes to, moved so it keeps TeamSpacing.GAP_M from every teammate, the ball handler
     * included. Screens, cuts and post-ups do not use it (they go close on purpose). Both teams.
     */
    func spacedFromTeammates(actor: Actor, target: APointF) -> APointF {
        if !TeamSpacing.ENABLED { return target }
        let mates = actors.filter { $0.team == actor.team && $0.id != actor.id }
        if mates.isEmpty { return target }
        var others = [Float](repeating: 0, count: mates.count * 2)
        for (i, mate) in mates.enumerated() {
            others[i * 2] = TeamCourtMetres.metresX(sourceDx: mate.x)
            others[i * 2 + 1] = TeamCourtMetres.metresZ(sourceDy: mate.y)
        }
        // Slide along the ring round the basket this team attacks, inside the court (TeamSpacing.spreadAroundBasket).
        let hoop = attackingHoop(team: actor.team)
        let spread = TeamSpacing.spreadAroundBasket(
            targetX: TeamCourtMetres.metresX(sourceDx: target.x), targetZ: TeamCourtMetres.metresZ(sourceDy: target.y), othersXZ: others,
            hoopX: TeamCourtMetres.metresX(sourceDx: hoop.footX), hoopZ: TeamCourtMetres.metresZ(sourceDy: hoop.footY),
            minX: TeamCourtMetres.metresX(sourceDx: playableMinX()), maxX: TeamCourtMetres.metresX(sourceDx: playableMaxX()),
            minZ: TeamCourtMetres.metresZ(sourceDy: Self.SOURCE_PLAY_MIN_Y), maxZ: TeamCourtMetres.metresZ(sourceDy: Self.SOURCE_PLAY_MAX_Y)
        )
        return clampPointToPlayable(point: APointF(TeamCourtMetres.sourceX(metresDx: spread.first),
                                                   TeamCourtMetres.sourceY(metresDz: spread.second)))
    }

    /** One decision (TeamOffBallRules): what this player does for the next few seconds. */
    func decideOffBallMove(actor: Actor, handler: Actor, now: Int64) -> OffBallPlan {
        let mates = actors.filter { $0.team == actor.team && $0.id != actor.id }
        let handlerGuard = primaryDefenderFor(offense: handler) ?? nearestDefender(actor: handler, maxSource: 1000)
        let pressured = handlerGuard.map { floorDistance(a: handler, b: $0) < TeamOffBallRules.PRESSURED_M } == true
        // One screen at a time per team (owner 2026-12-04): not while a teammate is on his way to one or still in one.
        let canScreen = TeamOffBallRules.mayScreen(now: now, ownCooldownUntil: actor.screenCooldownUntil,
                                                   mates: mateScreens(actor: actor))
        // In 3x3 the two players without the ball never both drift, nor both go into the post.
        // (Kotlin `mutableSetOf`: insertion order kept for the log.)
        var excludedOrder: [TeamOffBallRules.Move] = []
        for mate in mates {
            guard let p = livePlan(actor: mate, now: now) else { continue }
            if (p.move == TeamOffBallRules.Move.DRIFT || p.move == TeamOffBallRules.Move.POST_UP) &&
                !excludedOrder.contains(p.move) {
                excludedOrder.append(p.move)
            }
        }
        let excluded = Set(excludedOrder)
        let guardRatings = (primaryDefenderFor(offense: actor) ?? nearestDefender(actor: actor, maxSource: 1000))?.profile.ratings
        let guardian: TeamOffBallRules.Guard? = guardRatings.map { TeamOffBallRules.Guard(height: $0.sizeRating, agility: $0.agility) }
        let shares = TeamOffBallRules.shares(r: actor.profile.ratings, guard: guardian, canScreen: canScreen,
                                             handlerPressured: pressured, excluded: excluded,
                                             threeOnThree: teamSize == 3)
        let move = TeamOffBallRules.choose(shares: shares, random01: random.nextFloat())
        let here = hoopLocalM(team: actor.team, x: actor.x, y: actor.y)
        let plan: OffBallPlan
        var spot: TeamOffBallRules.Spot? = nil
        switch move {
        case .SCREEN:
            startScreenRun(actor: actor, targetId: handler.id, now: now)
            actor.actionLockUntil = now + 950
            plan = OffBallPlan(move: move, possessionAt: possessionStartedAt,
                               until: now + TeamOffBallRules.screenReachMs(floorDistance(a: actor, b: handler)),
                               x: actor.x, y: actor.y)
            ALog.i("TRIPLE_OFFBALL", "screen start actor=\(actor.id) team=\(actor.team.name) " +
                "toHandlerM=\(fmt2(value: floorDistance(a: actor, b: handler)))")
        case .DRIFT:
            // Sideways from the usual spacing spot, away from the nearest teammate.
            let base = offBallSpacingTarget(actor: actor, handler: handler)
            let nearest = mates.kMinBy { floorDistance(a: actor, b: $0) }
            let side: Float = nearest == nil || nearest!.x <= actor.x ? 1 : -1
            let target = clampPointToPlayable(
                point: APointF(base.x + side * TeamCourtMetres.sourceX(metresDx: TeamOffBallRules.DRIFT_M), base.y))
            plan = OffBallPlan(move: move, possessionAt: possessionStartedAt,
                               until: now + TeamOffBallRules.driftMs(random01: random.nextFloat()), x: target.x, y: target.y)
        case .V_CUT:
            let reverse = random.nextFloat() < TeamOffBallRules.reverseVCutChance(r: actor.profile.ratings)
            let turn = TeamOffBallRules.vCutTurn(fromLat: here[0], fromToward: here[1], reverse: reverse)
            let turnSource = sourceFromHoopM(team: actor.team, lateralM: turn[0], towardM: turn[1])
            plan = OffBallPlan(move: move, possessionAt: possessionStartedAt,
                               until: now + TeamOffBallRules.DIP_MAX_MS + TeamOffBallRules.MAX_TRAVEL_MS,
                               x: turnSource.x, y: turnSource.y, reverse: reverse, phaseAt: now)
            if !reverse {
                let chosen = pickSpotFor(actor: actor, move: move, fromM: turn, now: now, awayFromM: here)
                    ?? TeamOffBallRules.Spot.TOP
                spot = chosen
                let p = spotSource(team: actor.team, spot: chosen)
                plan.x2 = p.x
                plan.y2 = p.y
            }
        case .SPOT_UP, .ELBOW, .POST_UP:
            let chosen = pickSpotFor(actor: actor, move: move, fromM: here, now: now) ?? TeamOffBallRules.Spot.TOP
            spot = chosen
            let p = spotSource(team: actor.team, spot: chosen)
            plan = OffBallPlan(move: move, possessionAt: possessionStartedAt,
                               until: now + TeamOffBallRules.MAX_TRAVEL_MS + TeamOffBallRules.HOLD_AT_SPOT_MS,
                               x: p.x, y: p.y, spot: chosen)
            if move == TeamOffBallRules.Move.POST_UP && postCutOpen(actor: actor) {
                // Cut inside first (a cutter the passer looks for), then seal in the post.
                beginCut(actor: actor, now: now)
                plan.until = actor.cutUntil + TeamOffBallRules.HOLD_AT_SPOT_MS
                if practiceAlleyFocus?() == true || debugForceAlley() { maybeStartAlleyRun(cutter: actor, now: now) }
            }
            // A denied post-up walks to the post and seals there (no cut the passer looks for).
        }
        offBallPlans[actor.id] = plan
        let sharesText = TeamOffBallRules.Move.allCases.map { "\(String($0.name.prefix(2))):\(fmt2(value: shares[$0.ordinal]))" }
            .joined(separator: ",")
        let excludedText = "[" + excludedOrder.map { $0.name }.joined(separator: ", ") + "]"
        let guardHeightText = guardian.map { "\($0.height)" } ?? "null"
        ALog.i(
            "TRIPLE_OFFBALL",
            "decide actor=\(actor.id) team=\(actor.team.name) char=\(actor.characterId) size=\(teamSize) handler=\(handler.id) " +
                "move=\(move.name) spot=\(spot?.name ?? "null") canScreen=\(canScreen) pressured=\(pressured) " +
                "excluded=\(excludedText) guardH=\(guardHeightText) " +
                "hereM=\(fmt2(value: here[0])),\(fmt2(value: here[1])) shares=\(sharesText)"
        )
        return plan
    }

    // `giveAndGoSince` (Kotlin declares it here) is a stored property in part 1.

    /**
     * A ball just caught after an off-ball move gets the shot that fits it (TeamOffBallRules.catchShot): a free
     * corner or wing three, an elbow jumper or fadeaway, a layup or dunk from the post. [force]: the holder has
     * already decided to shoot (give and go), so no chance to swing the ball instead.
     */
    func maybeCatchAndShoot(handler: Actor, now: Int64, force: Bool = false) -> Bool {
        guard let caught = catchMoves[handler.id] else { return false }
        let age = now - caught.at
        if age < Self.CATCH_SHOT_SETTLE_MS && !force { return false }
        catchMoves.removeValue(forKey: handler.id)
        if age > Self.CATCH_SHOT_WINDOW_MS { return false }
        let shot = catchShotFor(handler: handler, move: caught.move)
        let take = shot != TeamOffBallRules.CatchShot.NONE && (force || random.nextFloat() < Self.CATCH_SHOT_TAKE_CHANCE)
        ALog.i(
            "TRIPLE_OFFBALL",
            "catch actor=\(handler.id) team=\(handler.team.name) move=\(caught.move.name) shot=\(shot.name) take=\(take) " +
                "ageMs=\(age) distM=\(fmt2(value: metresToHoop(actor: handler))) " +
                "lineM=\(fmt2(value: threeLineM(actor: handler))) open=\(fmt2(value: 1 - contest01(shooter: handler)))"
        )
        if !take { return false }
        let quality = (aiShotQuality(actor: handler) * 100).toInt().coerceIn(20, 94)
        switch shot {
        case .RIM:
            startAiShot(actor: handler, percent: aiRimFinishPercent(handler: handler), closeFinish: true,
                        reason: "catch_\(caught.move.name)")
        case .FADEAWAY:
            let (toX, toZ) = hoopVectorM(actor: handler)
            let percent = (quality - 6).coerceIn(5, 96)
            ALog.i(
                "TRIPLE_AI_SHOT",
                "actor=\(handler.id) team=\(handler.team.name) reason=catch_\(caught.move.name) finish=FADEAWAY " +
                    "contest=\(fmt2(value: contest01(shooter: handler))) " +
                    "distM=\(fmt2(value: metresToHoop(actor: handler))) percent=\(percent)"
            )
            _ = startShot(actor: handler, plan: TeamOffBallRules.fadeawayPlan(toHoopXM: toX, toHoopZM: toZ),
                          aiPercent: percent)
        default:
            startAiShot(actor: handler, percent: quality, reason: "catch_\(caught.move.name)")
        }
        return true
    }

    /** TeamOffBallRules.postCutOpen for this player and his guard. */
    func postCutOpen(actor: Actor) -> Bool {
        guard let guardian = primaryDefenderFor(offense: actor) ?? nearestDefender(actor: actor, maxSource: 1000) else {
            return true
        }
        let hoop = attackingHoop(team: actor.team)
        return TeamOffBallRules.postCutOpen(
            guardGapM: floorDistance(a: actor, b: guardian),
            guardToRimM: TeamCourtMetres.distance(sourceDx: hoop.footX - guardian.x, sourceDy: hoop.footY - guardian.y),
            playerToRimM: metresToHoop(actor: actor))
    }

    // `openCatchJudged` (Kotlin declares it here) is a stored property in part 1.

    /** OpenShotRules: judged once per catch, just after it settles. */
    func maybeOpenCatchJumper(handler: Actor, now: Int64) -> Bool {
        let caughtAt = handler.possessionReceivedAt
        let age = now - caughtAt
        if age < Self.CATCH_SHOT_SETTLE_MS || age > Self.CATCH_SHOT_WINDOW_MS || openCatchJudged[handler.id] == caughtAt {
            return false
        }
        openCatchJudged[handler.id] = caughtAt
        // Kotlin `minOfOrNull { .. } ?: 9f` (Math.min fold).
        let defenders = actors.filter { $0.team != handler.team }
        var nearestM: Float = 9
        if !defenders.isEmpty {
            nearestM = defenders.kMinOf { (d: Actor) -> Float in floorDistance(a: handler, b: d) }
        }
        let chance = OpenShotRules.earlyShotChance(distM: metresToHoop(actor: handler), lineM: threeLineM(actor: handler),
                                                   nearestDefenderM: nearestM,
                                                   threePoint: handler.profile.ratings.threePoint,
                                                   midRange: handler.profile.ratings.midRange)
        if chance <= 0 { return false }
        let take = random.nextFloat() < chance
        ALog.i("TRIPLE_OFFBALL", "openCatch actor=\(handler.id) team=\(handler.team.name) nearestM=\(fmt2(value: nearestM)) " +
            "distM=\(fmt2(value: metresToHoop(actor: handler))) chance=\(fmt2(value: chance)) take=\(take)")
        if take {
            startAiShot(actor: handler, percent: (aiShotQuality(actor: handler) * 100).toInt().coerceIn(20, 94),
                        reason: "openCatch")
        }
        return take
    }

    func catchShotFor(handler: Actor, move: TeamOffBallRules.Move) -> TeamOffBallRules.CatchShot {
        return TeamOffBallRules.catchShot(
            move: move, distM: metresToHoop(actor: handler), lineM: threeLineM(actor: handler),
            open01: 1 - contest01(shooter: handler), r: handler.profile.ratings, clockSecondsLeft: aiClockSecondsLeft(),
            rimFree: TeamDunkRules.isFree(rimContest01: rimContest01(attacker: handler)))
    }

    /**
     * Stable role spacing for players who are currently off the ball.
     *
     * This target must NOT animate every frame. The previous implementation used a sine wave based
     * on `now`, so an otherwise-open teammate was permanently chasing a moving point by a few source
     * pixels. At ~31fps that looked like the player was trembling / rapidly swapping direction even
     * while they were meant to be standing available for a pass.
     *
     * Real movement is already supplied by cuts, screens, defensive rotations and handler-relative
     * spacing. Here we keep the same average formation positions, but make the neutral target fixed
     * until basketball context actually changes.
     */
    func offBallSpacingTarget(actor: Actor, handler: Actor) -> APointF {
        let home = roleHomeSpot(team: actor.team, role: actor.role, attacking: true)
        let minX = playableMinX()
        let maxX = playableMaxX()
        let span = (maxX - minX).coerceAtLeast(180)

        let raw: APointF
        switch actor.role {
        case .POINT_GUARD:
            // Off-ball PG stays outside as the reset valve, offset from the current handler.
            let opposite: Float =
                handler.x > (minX + maxX) * 0.5 ? minX + span * 0.28
                : minX + span * 0.43
            raw = APointF(opposite, home.y)
        case .WING:
            // Hold the authored wide/corner home spot until a real cut or screen is planned.
            raw = APointF(home.x, home.y)
        case .INTERIOR:
            // Keep the previous animation's average short-seal depth, but make it stable.
            let insideIntent: Float =
                (actor.profile.ratings.inside +
                    actor.profile.ratings.sizeRating +
                    actor.profile.ratings.strength).toFloat() / 300
            let stepIn: Float = (34 + insideIntent * 46) * 0.5
            raw = APointF(home.x - stepIn * 0.35, home.y - stepIn)
        }
        return applyTeammateSpacing(actor: actor, target: raw)
    }

    /**
     * Steering-level separation complements physical collision. It starts before sprites overlap, so
     * teammates choose different lanes instead of waiting until resolveActorCollisions pushes them.
     */
    func applyTeammateSpacing(
        actor: Actor,
        target: APointF,
        defenseSpacing: Bool = false
    ) -> APointF {
        var x = target.x
        var y = target.y
        let desired: Float = defenseSpacing ? 102 : 118
        for mate in actors.filter({ $0.team == actor.team && $0.id != actor.id }) {
            let dx = actor.x - mate.x
            let dy = (actor.y - mate.y) * 0.72
            let d = ksqrt(dx * dx + dy * dy).coerceAtLeast(1)
            if d < desired {
                let strength = (desired - d) / desired
                x += dx / d * 74 * strength
                y += (dy / d) / 0.72 * 58 * strength
            }
        }
        return clampPointToPlayable(point: APointF(x, y))
    }

    func clampPointToPlayable(point: APointF) -> APointF {
        return APointF(
            point.x.coerceIn(playableMinX(), playableMaxX()),
            point.y.coerceIn(Self.SOURCE_PLAY_MIN_Y, Self.SOURCE_PLAY_MAX_Y)
        )
    }

    // MARK: - Rebounding (L3782-3899)

    func reboundRankScore(actor: Actor, targetX: Float, targetY: Float) -> Float {
        let dx = actor.x - targetX
        let dy = (actor.y - targetY) * 0.72
        let geometric = ksqrt(dx * dx + dy * dy)
        let reboundEdge = reboundSkillProxy(actor: actor) * 150
        let roleBonus: Float
        switch actor.role {
        case .INTERIOR: roleBonus = 38
        case .WING: roleBonus = 12
        case .POINT_GUARD: roleBonus = -10
        }
        return geometric - reboundEdge - roleBonus
    }

    /**
     * React while a shot is in the air. The two strongest/closest defenders normally crash the
     * glass in 3v3, the shooting team sends one offensive rebounder, and the remaining perimeter
     * player starts becoming an outlet/transition option. This is intentionally role-aware rather
     * than making all six sprites run under the rim.
     */
    func updateShotReboundAnticipation(now: Int64) {
        guard let shootingTeam = possession else { return }
        let hoop = attackingHoop(team: shootingTeam)
        let towardCenter = towardCenterSign(hoop: hoop)

        for team in Team.allCases {
            // Not the shooter while he is still in his shot or its follow-through (review 7.5): turning him to the rim
            // from under it showed him facing away from the basket as he laid the ball up; he joins after the hold.
            let candidates = actors.filter { $0.team == team && !$0.controlled && $0.shot == nil && !followingThrough(actor: $0, now: now) }
            if candidates.isEmpty { continue }
            let ranked = candidates.kSortedBy { reboundRankScore(actor: $0, targetX: hoop.footX, targetY: hoop.footY) }
            let teamCount = actors.filter { $0.team == team }.count
            let crashCount: Int =
                (teamCount <= 2 ? 1 : team != shootingTeam ? 2 : 1).coerceAtMost(ranked.count)
            // Only a player who can get there in time crashes (game/ReboundJumpRules, review 7.4); the rest wait for the
            // outlet pass (defence) or get open for the kick-out (offence).
            let crashers = Set(ranked.enumerated().filter { rank, it in
                ReboundJumpRules.crashes(rank: rank, crashCount: crashCount,
                                         feetToRingM: TeamCourtMetres.distance(sourceDx: it.x - hoop.footX, sourceDy: it.y - hoop.footY))
            }.map { $0.element.id })

            for actor in candidates {
                // Owner 2026-12-03: while the ball is still on its way up, a defender first boxes out his own man (steps
                // between him and the basket, back to him: game/BoxOut); near the rim the rebound roles below take over.
                if team != shootingTeam && abs(ballSourceY - hoop.rimY) >= 88 {
                    let man = actors.first(where: { $0.id == defensiveAssignments[actor.id] && $0.team == shootingTeam })
                    let spot = man.flatMap {
                        BoxOut.spot(manX: 0, manZ: 0, basketX: TeamCourtMetres.metresX(sourceDx: hoop.footX - $0.x),
                                    basketZ: TeamCourtMetres.metresZ(sourceDy: hoop.footY - $0.y))
                    }
                    if let man = man, let spot = spot {
                        moveAiToward(actor: actor, tx: man.x + TeamCourtMetres.sourceX(metresDx: spot.first),
                                     ty: man.y + TeamCourtMetres.sourceY(metresDz: spot.second),
                                     speedScale: 0.94 + reboundSkillProxy(actor: actor) * 0.14)
                        continue
                    }
                }
                if crashers.contains(actor.id) {
                    let rankIndex = (ranked.firstIndex(where: { $0.id == actor.id }) ?? -1).coerceAtLeast(0)
                    let side: Float = rankIndex % 2 == 0 ? -1 : 1
                    let target = APointF(
                        hoop.footX + side * (50 + rankIndex.toFloat() * 28),
                        hoop.footY + towardCenter * (54 + rankIndex.toFloat() * 24)
                    )
                    moveAiToward(actor: actor, tx: target.x, ty: target.y,
                                 speedScale: 0.94 + reboundSkillProxy(actor: actor) * 0.14)
                    actor.facing = stableIdleFacingTowardPoint(actor: actor, targetX: hoop.rimX, targetY: hoop.rimY)
                    // Up only when the feet are near the ring and the hands reach a ball coming off it (floor metres and
                    // the player's own reach, game/ReboundJumpRules); everyone else waits for the ball to come down.
                    let toRingM = TeamCourtMetres.distance(sourceDx: actor.x - hoop.footX, sourceDy: actor.y - hoop.footY)
                    // Not the shooter himself while he is still in his shot or its follow-through (a second jump in the air).
                    if abs(ballSourceY - hoop.rimY) < 88 && actor.jumpUntil <= now && actor.shot == nil &&
                        !followingThrough(actor: actor, now: now) &&
                        ReboundJumpRules.mayJumpAtRim(feetToRingM: toRingM, standingReachM: reboundReachM(actor: actor),
                                                      jumpLiftM: PlayerBody.jumpLiftWorldM(jumping: actor.profile.ratings.jumping)) {
                        ALog.i("TRIPLE_REBOUND", "jumpAtRim actor=\(actor.id) who=\(actor.characterId) team=\(actor.team.name) " +
                            "ringM=\(fmt2(value: toRingM)) reachM=\(fmt2(value: reboundReachM(actor: actor))) " +
                            "liftM=\(fmt2(value: PlayerBody.jumpLiftWorldM(jumping: actor.profile.ratings.jumping)))")
                        beginDefensiveJump(actor: actor, motion: TripleShotPlayerRenderer.Motion.REBOUND)
                    }
                } else {
                    // Do not stand behind the rebounders: the defence spreads for the outlet pass of a fast break, the
                    // offence gets open for a three or a mid-range shot if a teammate takes the rebound (review 7.4).
                    let spot = reboundWaitSpot(actor: actor, shootingTeam: shootingTeam)
                    moveAiToward(actor: actor, tx: spot.x, ty: spot.y, speedScale: 0.62)
                    actor.facing = stableIdleFacingTowardPoint(actor: actor, targetX: hoop.rimX, targetY: hoop.rimY)
                }
            }
        }
    }

    /**
     * Where [actor] waits while the shot or the rebound is decided (game/ReboundJumpRules.waitSpotM), chosen once per
     * shot so the player does not hop between two spots; source coordinates.
     */
    func reboundWaitSpot(actor: Actor, shootingTeam: Team) -> APointF {
        if let kept = reboundWaitSpots[actor.id] { return sourceFromHoopM(team: shootingTeam, lateralM: kept[0], towardM: kept[1]) }
        let from = hoopLocalM(team: shootingTeam, x: actor.x, y: actor.y)
        // Kotlin `buildList`: the teammates' places, then the spots teammates are already going to.
        var avoid: [[Float]] = []
        for it in actors.filter({ $0.team == actor.team && $0.id != actor.id }) { avoid.append(hoopLocalM(team: shootingTeam, x: it.x, y: it.y)) }
        for it in actors.filter({ $0.team == actor.team && $0.id != actor.id }).compactMap({ reboundWaitSpots[$0.id] }) { avoid.append(it) }
        let spot = ReboundJumpRules.waitSpotM(shootingTeam: actor.team == shootingTeam, fromLateralM: from[0], fromTowardM: from[1],
                                              threePoint: actor.profile.ratings.threePoint, midRange: actor.profile.ratings.midRange,
                                              courtId: currentCourtStyleId, avoid: avoid)
        reboundWaitSpots[actor.id] = spot
        ALog.i("TRIPLE_REBOUND", "wait actor=\(actor.id) who=\(actor.characterId) team=\(actor.team.name) " +
            "shooting=\(actor.team == shootingTeam) ringM=\(fmt2(value: khypot(from[0], from[1]))) " +
            "spot=(\(fmt2(value: spot[0])),\(fmt2(value: spot[1])))")
        return sourceFromHoopM(team: shootingTeam, lateralM: spot[0], towardM: spot[1])
    }

    /** Rebound chase balances distance with jump/size/strength instead of sending a whole team. */
    func updateAiLooseBallChase(now: Int64) {
        if !ballVisible { return }
        guard let path = loosePath else { return }
        let shootingTeam = possession
        let t = looseElapsedS(now: now)

        for team in Team.allCases {
            let candidates = actors.filter { $0.team == team && !$0.controlled }
            if candidates.isEmpty { continue }
            let ranked = candidates.kSortedBy { reboundRankScore(actor: $0, targetX: ballSourceX, targetY: ballSourceY) }
            let teamCount = actors.filter { $0.team == team }.count
            let chaseCount: Int =
                (teamCount <= 2 ? 1 : team != shootingTeam ? 2 : 1).coerceAtMost(ranked.count)
            let chasers = Array(ranked.prefix(chaseCount))

            for chaser in chasers {
                // Run to where the ball will first be low enough to take and this player can be there in time
                // (or where it stops), not to where it is now; jump when it comes down just above the hands.
                let feet = TripleShotWorldCoordinates.team(sourceX: chaser.x, sourceY: chaser.y)
                let runMps = TeamMovementRules.topSpeedMps(speed: chaser.profile.ratings.speed,
                                                           agility: chaser.profile.ratings.agility,
                                                           scale: TeamMovementRules.aiScale(travelScale: 1,
                                                                                            boost01: chaser.boost01))
                let reach = reboundReachM(actor: chaser)
                let meet = path.interceptPoint(nowS: t, fromX: feet.x, fromZ: feet.z, speedMps: runMps, reachM: reach)
                if chaser.jumpUntil <= now &&
                    ReboundPhysics.shouldJump(path: path, nowS: t, footX: feet.x, footZ: feet.z,
                                              maxJumpM: PlayerBody.jumpLiftWorldM(jumping: chaser.profile.ratings.jumping),
                                              riseS: jumpAirMs(actor: chaser, contested: true).toFloat() / 2000,
                                              reachM: reach) {
                    let ball = path.position(timeS: t)
                    ALog.i("TRIPLE_REBOUND", "jumpForBall actor=\(chaser.id) who=\(chaser.characterId) team=\(chaser.team.name) " +
                        "t=\(fmt2(value: t))s ballM=\(fmt2(value: khypot(ball.x - feet.x, ball.z - feet.z))) ballY=\(fmt2(value: ball.y)) " +
                        "reachM=\(fmt2(value: reach)) liftM=\(fmt2(value: PlayerBody.jumpLiftWorldM(jumping: chaser.profile.ratings.jumping)))")
                    beginDefensiveJump(actor: chaser, motion: TripleShotPlayerRenderer.Motion.REBOUND)
                }
                moveAiToward(
                    actor: chaser,
                    tx: TripleShotWorldCoordinates.teamSourceX(x: meet.x),
                    ty: TripleShotWorldCoordinates.teamSourceY(z: meet.z),
                    speedScale: 1.08 + reboundSkillProxy(actor: chaser) * 0.14
                )
            }

            for outlet in ranked.dropFirst(chaseCount) {
                // The same waiting spots as while the shot was up (game/ReboundJumpRules): outlet / fast break for the
                // defence, open for a three or a mid-range shot for the offence.
                let target = reboundWaitSpot(actor: outlet, shootingTeam: shootingTeam ?? (team == Team.HUMAN ? Team.OPPONENT : Team.HUMAN))
                moveAiToward(actor: outlet, tx: target.x, ty: target.y, speedScale: 0.58)
            }
        }
    }

    // MARK: - Movement, collisions, turnover (L3901-4008)

    func moveAiToward(actor: Actor, tx: Float, ty: Float, speedScale: Float) {
        if actor.shot != nil { return }
        actor.targetX = tx.coerceIn(Self.SOURCE_PLAY_MIN_X, Self.SOURCE_PLAY_MAX_X)
        actor.targetY = ty.coerceIn(Self.SOURCE_PLAY_MIN_Y, Self.SOURCE_PLAY_MAX_Y)
        // Urgency above 1 used to mean "faster than a person can run"; full speed is the limit now.
        actor.travelScale = speedScale.coerceIn(0, 1)
    }

    func advancePlannedMovement(now: Int64) {
        let dt: Float = movementAt == 0 ? Self.TEAM_FRAME_MS.toFloat() / 1000
            : ((now - movementAt).toFloat() / 1000).coerceIn(0, 0.08)
        movementAt = now
        for actor in actors {
            // During an inbound the person's player walks to his spot by himself (the touch controls wait for the catch).
            if actor.controlled && inbound == nil { continue }
            if actor.shot != nil { continue }
            // A shooter's follow-through: no running off before he has finished facing the basket (ShotFollowThrough).
            if followingThrough(actor: actor, now: now) { actor.vx = 0; actor.vy = 0; continue }
            let actionPose: Bool
            switch actor.motion {
            case .DUNK, .RELEASE, .SHOT_LOW, .SHOT_MID, .SHOT_SET, .BLOCK, .REBOUND: actionPose = true
            default: actionPose = false
            }
            // A player who ended the dribble may pivot but not travel with the ball.
            if actor.travelScale <= 0 || now < actor.screenedUntil || now < actor.screenHoldUntil ||
                (actionPose && now < actor.actionLockUntil) || (actor.hasBall && !dribbleHold.mayDribble(holderId: actor.id)) ||
                (ballFlightKind == .PASS && actor.id == passReceiverId && !(passReceiverRuns && now >= passReactAt)) {
                actor.vx = 0; actor.vy = 0
                continue
            }
            // Never faster than a person with the same ratings: the urgency of a defender closing out or a
            // rebound chase is capped at full speed, and the quiz boost counts the same as for the player.
            let (wayX, wayY) = dribbleWay(actor: actor)
            let step = BasketballMovement.step(
                dx: wayX, dy: wayY,
                speed: actor.profile.ratings.speed, agility: actor.profile.ratings.agility,
                scale: TeamMovementRules.aiScale(travelScale: actor.travelScale, boost01: actor.boost01),
                dtSeconds: dt)
            let oldX = actor.x; let oldY = actor.y
            actor.x += step.x; actor.y += step.y
            clampActorToPlayableArea(actor: actor)
            resolveActorCollisions(moved: actor)
            actor.vx = actor.x - oldX; actor.vy = actor.y - oldY
            // The run itself (collision pushes from other bodies are not running).
            if dt > 0.005 {
                actor.recentMaxMps = kmax(actor.recentMaxMps,
                                          TeamCourtMetres.distance(sourceDx: step.x, sourceDy: step.y) / dt)
            }
            let moving = abs(actor.vx) + abs(actor.vy) > 0.1
            if moving { actor.lastMeaningfulMovementAt = now }
            actor.trail.add(now: now, px: actor.x, py: actor.y)
            if now - actor.lastStealAttempt > 360 && actor.jumpUntil <= now {
                actor.motion = actor.hasBall ? withBallMotion(actor: actor)
                    : moving ? TripleShotPlayerRenderer.Motion.WALK : TripleShotPlayerRenderer.Motion.IDLE
            }
            // basketballFacing sets the side picture's mirror from the run as the camera sees it.
            actor.facing = basketballFacing(actor: actor, moveDx: actor.vx, moveDy: actor.vy)
        }
        logSpeeds(now: now)
    }

    /**
     * Where a computer player moves this frame (source units, relative to him): to his target, except that a computer
     * ball handler dribbles around a guard standing square in his way (BallHandlerRules) instead of walking into him.
     */
    func dribbleWay(actor: Actor) -> (first: Float, second: Float) {
        let dx = actor.targetX - actor.x
        let dy = actor.targetY - actor.y
        if !actor.hasBall { return (first: dx, second: dy) }
        guard let guardian = primaryDefenderFor(offense: actor) ?? nearestDefender(actor: actor, maxSource: 1000) else {
            return (first: dx, second: dy)
        }
        let way = BallHandlerRules.steerAroundGuard(
            toTargetX: TeamCourtMetres.metresX(sourceDx: dx), toTargetZ: TeamCourtMetres.metresZ(sourceDy: dy),
            toGuardX: TeamCourtMetres.metresX(sourceDx: guardian.x - actor.x),
            toGuardZ: TeamCourtMetres.metresZ(sourceDy: guardian.y - actor.y),
            fromRimM: metresToHoop(actor: actor))
        return (first: TeamCourtMetres.sourceX(metresDx: way[0]), second: TeamCourtMetres.sourceY(metresDz: way[1]))
    }

    // `lastSpeedLogAt` (Kotlin declares it here) is a stored property in part 1.

    /** Evidence for the speed rule: each computer player's fastest run against a person's top speed. */
    func logSpeeds(now: Int64) {
        if now - lastSpeedLogAt < 5000 { return }
        lastSpeedLogAt = now
        let parts = actors.filter { !$0.controlled }.map { a -> String in
            let top = TeamMovementRules.topSpeedMps(speed: a.profile.ratings.speed, agility: a.profile.ratings.agility,
                                                    scale: TeamMovementRules.humanScale(boost01: a.boost01))
            return "\(a.id)=\(fmt2(value: a.recentMaxMps))/\(fmt2(value: top))"
        }
        ALog.i("TRIPLE_SPEED", parts.joined(separator: " "))
        for actor in actors { actor.recentMaxMps = 0 }
    }

    func floorDistance(a: Actor, b: Actor) -> Float { return khypot((a.x - b.x) * 0.014, (a.y - b.y) * 0.034) }

    func resolveActorCollisions(moved: Actor) {
        // Stable floor footprints, independent of sprite frame, perspective and zoom.
        for _ in kuntil(0, 2) {
            for other in actors.filter({ $0.id != moved.id }) {
                var dx = (moved.x - other.x) * 0.014
                let dz = (moved.y - other.y) * 0.034
                var d = khypot(dx, dz)
                if d < 0.001 { dx = moved.id.javaPrecedes(other.id) ? 0.001 : -0.001; d = 0.001 }
                let gap: Float = 0.88
                if d < gap {
                    moved.x += dx / d * (gap - d) / 0.014
                    moved.y += dz / d * (gap - d) / 0.034
                }
            }
            clampActorToPlayableArea(actor: moved)
        }
    }

    func turnover(team: Team, english: String, hebrew: String) {
        BasketballSoundscape.effect(context: context, kind: BasketballSoundscape.Effect.WHISTLE)
        // The ball stays in the picture: it drops from the hands (or rolls on) until the other team fetches it and
        // throws it in (review 7.2: it used to vanish here and appear in the other team's hands).
        dropDeadBall(reason: "whistle")
        clearForQuestion()
        questionCoveredCourt = false   // no question yet: the fragment's own clearForQuestion says when one is shown
        let message = ["he", "iw"].contains(resources.configuration.locales[0].language) ? hebrew : english
        listener?.onStatus(message: message, team: team)
        listener?.onDeadBall(defaultNextTeam: team == .HUMAN ? .OPPONENT : .HUMAN)
    }

    /*
     * Dead ball and inbound (owner's review 2026-12-09, items 7.2 and 7.3; the rules are game/InboundRules).
     * After a basket the ball falls through the net and bounces to rest under the basket; after a whistle it drops from
     * the hands; out of bounds it rolls on. It is drawn all the time. The team that gets the ball then fetches it,
     * steps out of bounds and throws it in; the catch starts the possession and the shot clock.
     * 01d5c69 (owner 2026-12-10): the throw-in can be stolen (game/InboundDefense; chooseInboundReceiver, throwInbound,
     * stealInbound).
     * (Kotlin 01d5c69 L5991-6420, 26e145b L5980-6276; the stored `deadBall`, `inbound`, `returningInbounderId`,
     * `questionCoveredCourt` and `returningInbounderUntil` are in part 1, and Kotlin's debug-only `qaForceInboundSteal`
     * is not ported: qaStealForced.)
     */

    /** The ball while nobody may play it, moving along [path] from [startedAt] (game time). */
    final class DeadBall {
        let path: ReboundPhysics.Path
        let startedAt: Int64

        init(path: ReboundPhysics.Path, startedAt: Int64) {
            self.path = path
            self.startedAt = startedAt
        }
    }

    final class Inbound {
        let team: Team
        let inbounderId: String
        let receiverId: String
        let spot: InboundRules.Spot
        let afterBasket: Bool
        var phase: InboundRules.Phase
        var phaseAt: Int64
        /** After a basket, the defender who picks up the receiver (InboundDefense.presser); null = all run back. */
        let presserId: String?
        /** Who the pass went to (InboundRules.chooseReceiver), once thrown. */
        var passToId: String? = nil

        init(team: Team, inbounderId: String, receiverId: String, spot: InboundRules.Spot, afterBasket: Bool,
             phase: InboundRules.Phase, phaseAt: Int64, presserId: String?) {
            self.team = team
            self.inbounderId = inbounderId
            self.receiverId = receiverId
            self.spot = spot
            self.afterBasket = afterBasket
            self.phase = phase
            self.phaseAt = phaseAt
            self.presserId = presserId
        }
    }

    func deadBallElapsedS(d: DeadBall, now: Int64) -> Float { return ((now - d.startedAt).toFloat() / 1000).coerceAtLeast(0) }

    /** Where the dead ball is now (world metres), kept near the court (InboundRules.keepNearCourt). */
    func deadBallWorld(now: Int64) -> ReboundPhysics.Vec3? {
        guard let d = deadBall else { return nil }
        let p = d.path.position(timeS: deadBallElapsedS(d: d, now: now))
        let kept = InboundRules.keepNearCourt(x: p.x, z: p.z)
        return ReboundPhysics.Vec3(x: kept.x, y: p.y, z: kept.z)
    }

    /// Kotlin default argument `now: Long = gameTime()`.
    func deadBallWorld() -> ReboundPhysics.Vec3? { return deadBallWorld(now: gameTime()) }

    /** The camera's ball focus eases to the dead ball's point on the floor (updateCamera follows it). */
    func followDeadBall(now: Int64) {
        guard let d = deadBall else { return }
        let p: ReboundPhysics.Vec3
        if now < d.startedAt {
            p = ReboundPhysics.Vec3(x: premiumScoredPosition.x, y: 0, z: premiumScoredPosition.z)
        } else {
            guard let w = deadBallWorld(now: now) else { return }
            p = w
        }
        ballCameraFocusX += (TripleShotWorldCoordinates.teamSourceX(x: p.x) - ballCameraFocusX) * 0.25
        ballCameraFocusY += (TripleShotWorldCoordinates.teamSourceY(z: p.z) - ballCameraFocusY) * 0.18
    }

    /** Where the dead ball comes to rest (world metres, floor). */
    func deadBallRest() -> InboundRules.Point? {
        guard let rest = deadBall?.path.restPosition else { return nil }
        return InboundRules.keepNearCourt(x: rest.x, z: rest.z)
    }

    /// The TRIPLE_INBOUND logs' `rest=` text: Kotlin `deadBallRest()?.let { "(x,z)" }` ("null" when there is none).
    func deadBallRestText() -> String {
        guard let it = deadBallRest() else { return "null" }
        return "(\(fmt2(value: it.x)),\(fmt2(value: it.z)))"
    }

    func deadBallSpinDegrees(now: Int64) -> Float {
        guard let d = deadBall else { return 0 }
        let sign: Float = d.path.restPosition.x < d.path.position(timeS: 0).x ? -1 : 1
        return d.path.rolled(timeS: deadBallElapsedS(d: d, now: now)) / ReboundPhysics.BALL_RADIUS * 180 / Float(Double.pi) * sign
    }

    /// Kotlin default argument `now: Long = gameTime()`.
    func deadBallSpinDegrees() -> Float { return deadBallSpinDegrees(now: gameTime()) }

    /** The ball dies where it is drawn now: from a player's hands it drops at his feet; a loose ball rolls on. */
    func dropDeadBall(reason: String) {
        let now = gameTime()
        let path = loosePath
        let handler = currentBallHandler()
        if looseBall, let path = path {
            deadBall = DeadBall(path: path, startedAt: looseStartedAt)
        } else if let handler = handler {
            let hands = gpuWorld.actorSocket(actor: worldActor(actor: handler), inFront: handler.facing != TripleShotPlayerRenderer.Facing.BACK)
            deadBall = DeadBall(path: ReboundPhysics.simulate(start: ReboundPhysics.Vec3(x: hands.x, y: kmax(hands.y, ReboundPhysics.BALL_RADIUS), z: hands.z),
                                                              velocity: ReboundPhysics.Vec3(x: 0, y: 0, z: 0), basket: nil),
                                startedAt: now)
        } else if ballVisible && ballInFlight {
            deadBall = DeadBall(path: ReboundPhysics.simulate(start: ReboundPhysics.Vec3(x: premiumFlightBall.x,
                                                                                         y: kmax(premiumFlightBall.y, ReboundPhysics.BALL_RADIUS),
                                                                                         z: premiumFlightBall.z),
                                                              velocity: ReboundPhysics.Vec3(x: 0, y: 0, z: 0), basket: nil),
                                startedAt: now)
        }
        // (Kotlin `else -> deadBall`: an earlier dead ball stays as it is.)
        possessionStartedAt = 0
        let from = handler?.id ?? (looseBall ? "loose" : "air")
        let at = deadBallWorld(now: now).map { fmtWorld(p: $0) } ?? "null"
        ALog.i("TRIPLE_INBOUND", "deadBall reason=\(reason) from=\(from) at=\(at) rest=\(deadBallRestText())")
    }

    /**
     * A basket: the ball falls through the net (drawn by onDraw, game/NetReaction) and from the floor bounces on, a
     * little toward the court, to rest under the basket.
     */
    func startScoredDeadBall(scoredAt: CourtPoint, entryMps: Float) {
        let fallM = scoredAt.y - ReboundPhysics.BALL_RADIUS
        let dropS = NetReaction.ballDropS(fallM: fallM, entrySpeedMps: entryMps)
        let downMps = (NetReaction.ballDropM(ageS: dropS, entrySpeedMps: entryMps) -
            NetReaction.ballDropM(ageS: dropS - 0.02, entrySpeedMps: entryMps)) / 0.02
        let towardCourt: Float = scoredAt.z > 0 ? -1 : 1
        let sideways = (reboundRandom.nextFloat() - 0.5) * 0.8
        let path = ReboundPhysics.simulate(start: ReboundPhysics.Vec3(x: scoredAt.x, y: ReboundPhysics.BALL_RADIUS, z: scoredAt.z),
                                           velocity: ReboundPhysics.Vec3(x: sideways, y: -downMps, z: towardCourt * 0.55), basket: nil)
        deadBall = DeadBall(path: path, startedAt: gameTime() + (dropS * 1000).toLong())
        ALog.i("TRIPLE_INBOUND", "deadBall reason=basket floorAfterMs=\((dropS * 1000).toLong()) " +
            "downMps=\(fmt2(value: downMps)) rest=\(deadBallRestText())")
    }

    /** A player's feet in world metres. */
    func feetWorld(actor: Actor) -> CourtPoint { return TripleShotWorldCoordinates.team(sourceX: actor.x, sourceY: actor.y) }

    /**
     * [team] gets the ball after a dead ball: a player fetches it, steps out of bounds (behind the end line of his own
     * basket after a basket, [afterBasket]; else the nearest point outside the lines) and throws it in to a teammate.
     * The person's team: a computer teammate throws it in and the person's own player catches it.
     */
    func startInbound(team: Team, afterBasket: Bool) {
        let now = gameTime()
        possession = nil
        possessionStartedAt = 0
        lastLiveTick = 0
        ballVisible = false
        reboundWaitSpots.removeAll()
        let mates = actors.filter { $0.team == team }
        if mates.isEmpty { return }
        // The person's team: a computer teammate throws in to the person's player. The computer's team: its point
        // guard catches, unless he is the nearest to the ball himself (InboundRules.choosePair).
        let preferred: Actor = team == Team.HUMAN ? (mates.first(where: { $0.id == "H0" }) ?? mates[0])
            : (mates.first(where: { $0.role == TeamRole.POINT_GUARD }) ?? mates[0])
        let rest = deadBallRest()
        let ballPoint: InboundRules.Point
        if let rest = rest {
            ballPoint = rest
        } else {
            let it = TripleShotWorldCoordinates.team(sourceX: defendingHoop(team: team).footX, sourceY: defendingHoop(team: team).footY)
            ballPoint = InboundRules.Point(x: it.x, z: it.z)
        }
        let distances: [Float] = mates.map { mate -> Float in
            let f = feetWorld(actor: mate)
            return InboundRules.distanceM(ax: f.x, az: f.z, bx: ballPoint.x, bz: ballPoint.z)
        }
        // Kotlin `mates.indexOf(preferred)`: the data-class Actor is told by identity here (ids are unique).
        let pair = InboundRules.choosePair(distancesToBallM: distances, preferredReceiver: mates.firstIndex(where: { $0 === preferred }) ?? -1,
                                           receiverFixed: team == Team.HUMAN)
        let inbounder = mates[pair[0]]
        let receiver = mates[pair[1]]
        let courtWasCovered = questionCoveredCourt
        questionCoveredCourt = false
        let ownRing = TripleShotWorldCoordinates.team(sourceX: defendingHoop(team: team).footX, sourceY: defendingHoop(team: team).footY)
        let spot: InboundRules.Spot
        if afterBasket || rest == nil {
            let side = abs(ballPoint.x) > 0.3 ? ballPoint.x : feetWorld(actor: inbounder).x
            spot = InboundRules.afterBasket(ringZ: ownRing.z, side: side)
        } else {
            spot = InboundRules.afterWhistle(ballX: ballPoint.x, ballZ: ballPoint.z)
        }
        let feet = feetWorld(actor: inbounder)
        let walk = rest != nil && inbounder.id != receiver.id &&
            InboundRules.walks(inbounderToBallM: InboundRules.distanceM(ax: feet.x, az: feet.z, bx: ballPoint.x, bz: ballPoint.z),
                               ballToSpotM: InboundRules.distanceM(ax: ballPoint.x, az: ballPoint.z, bx: spot.inbounder.x, bz: spot.inbounder.z),
                               courtWasCovered: courtWasCovered)
        // The defence (InboundDefense): each defender his own man; after a basket only one near the catch spot presses.
        rebuildDefensiveAssignments(offenseTeam: team)
        let defenders = actors.filter { $0.team != team }
        let presser: Actor?
        if afterBasket {
            let toCatchSpot: [Float] = defenders.map { d -> Float in
                let f = feetWorld(actor: d)
                return InboundRules.distanceM(ax: f.x, az: f.z, bx: spot.receiver.x, bz: spot.receiver.z)
            }
            presser = defenders.getOrNull(InboundDefense.presser(distancesToCatchSpotM: toCatchSpot))
        } else {
            presser = nil
        }
        let ib = Inbound(team: team, inbounderId: inbounder.id, receiverId: receiver.id, spot: spot, afterBasket: afterBasket,
                         phase: walk ? InboundRules.Phase.FETCH : InboundRules.Phase.READY, phaseAt: now,
                         presserId: presser?.id)
        inbound = ib
        returningInbounderId = nil
        for it in actors {
            it.hasBall = false
            it.travelScale = 0
            it.vx = 0
            it.vy = 0
            it.motion = TripleShotPlayerRenderer.Motion.IDLE
        }
        if !walk {
            // The court was covered by the question: he is at the spot with the ball, his teammate at the catch spot.
            deadBall = nil
            inbounder.x = TripleShotWorldCoordinates.teamSourceX(x: spot.inbounder.x)
            inbounder.y = TripleShotWorldCoordinates.teamSourceY(z: spot.inbounder.z)
            receiver.x = TripleShotWorldCoordinates.teamSourceX(x: spot.receiver.x)
            receiver.y = TripleShotWorldCoordinates.teamSourceY(z: spot.receiver.z)
            inbounder.hasBall = true
            dribbleHold.ballCaught()
            inbounder.motion = Self.PICKED_UP_HOLD_MOTION
            ballVisible = true
            // ... and each guarding defender at his spot.
            for d in defenders {
                if let p = inboundDefenderSpot(defender: d, ib: ib, receiver: receiver, placing: true) {
                    d.x = TripleShotWorldCoordinates.teamSourceX(x: p.x)
                    d.y = TripleShotWorldCoordinates.teamSourceY(z: p.z)
                }
            }
        }
        if team == Team.HUMAN { setControlled(id: receiver.id) }
        lastClockSeconds = Int(Self.SHOT_CLOCK_MS / 1000)
        listener?.onShotClock(seconds: lastClockSeconds)
        ALog.i("TRIPLE_INBOUND", "start team=\(team.name) afterBasket=\(afterBasket) mode=\(walk ? "walk" : "placed") afterQuestion=\(courtWasCovered) " +
            "inbounder=\(inbounder.id)/\(inbounder.characterId) receiver=\(receiver.id)/\(receiver.characterId) " +
            "ball=(\(fmt2(value: ballPoint.x)),\(fmt2(value: ballPoint.z))) inbounderFeet=(\(fmt2(value: feet.x)),\(fmt2(value: feet.z))) " +
            "throwFrom=(\(fmt2(value: spot.inbounder.x)),\(fmt2(value: spot.inbounder.z))) catchAt=(\(fmt2(value: spot.receiver.x)),\(fmt2(value: spot.receiver.z))) " +
            "outside=\(InboundRules.outside(x: spot.inbounder.x, z: spot.inbounder.z)) defence=" +
            defenceText(defenders: defenders, ib: ib))
        updateCamera(force: !cameraInitialized)
        if inbounder.hasBall { updateHeldBall() }
        invalidate()
    }

    /** One frame of the inbound: everybody moves (the person's player too), then the next phase (InboundRules.next). */
    func updateInbound(now: Int64) {
        guard let ib = inbound else { return }
        let inbounderOrNil = actors.first(where: { $0.id == ib.inbounderId })
        let receiverOrNil = actors.first(where: { $0.id == ib.receiverId })
        guard let inbounder = inbounderOrNil, let receiver = receiverOrNil else { inbound = nil; return }
        let ball = deadBallWorld(now: now)
        switch ib.phase {
        // Outside the lines on purpose: the target is set directly (moveAiToward keeps targets on the court). He
        // walks to the ball, then to the throw-in spot, round the other players in his way (InboundRules.wayRound).
        case .FETCH, .STEP_OUT:
            let walkTo: InboundRules.Point?
            if ib.phase == InboundRules.Phase.STEP_OUT {
                walkTo = ib.spot.inbounder
            } else {
                walkTo = ball.map { InboundRules.Point($0.x, $0.z) }
            }
            if let walkTo = walkTo {
                let feetNow = feetWorld(actor: inbounder)
                let bodies: [InboundRules.Point] = actors.filter { $0.id != inbounder.id }.map { a -> InboundRules.Point in
                    let f = feetWorld(actor: a)
                    return InboundRules.Point(f.x, f.z)
                }
                let way = InboundRules.wayRound(walker: InboundRules.Point(feetNow.x, feetNow.z), target: walkTo, bodies: bodies)
                inbounder.targetX = TripleShotWorldCoordinates.teamSourceX(x: way.x)
                inbounder.targetY = TripleShotWorldCoordinates.teamSourceY(z: way.z)
                inbounder.travelScale = Self.INBOUND_WALK_SCALE
            }
        default:
            inbounder.travelScale = 0
            inbounder.vx = 0
            inbounder.vy = 0
        }
        let receiverFeet = feetWorld(actor: receiver)
        let receiverToSpot = InboundRules.distanceM(ax: receiverFeet.x, az: receiverFeet.z, bx: ib.spot.receiver.x, bz: ib.spot.receiver.z)
        if ib.phase == InboundRules.Phase.PASS || receiverToSpot <= InboundRules.AT_SPOT_M {
            receiver.travelScale = 0
        } else {
            moveAiToward(actor: receiver, tx: TripleShotWorldCoordinates.teamSourceX(x: ib.spot.receiver.x),
                         ty: TripleShotWorldCoordinates.teamSourceY(z: ib.spot.receiver.z), speedScale: Self.INBOUND_RECEIVER_SCALE)
        }
        // Everybody else: the inbounding team runs up the court; the defence guards its men (InboundDefense), or after a
        // basket mostly gets back to its basket. Not further than INBOUND_OTHERS_REACH_M up the court from the throw-in,
        // so the inbound stays in the picture.
        for other in actors.filter({ $0.id != inbounder.id && $0.id != receiver.id }) {
            let guardSpot: InboundRules.Point? = other.team != ib.team
                ? inboundDefenderSpot(defender: other, ib: ib, receiver: receiver, placing: false) : nil
            if let guardSpot = guardSpot {
                let gx = TripleShotWorldCoordinates.teamSourceX(x: guardSpot.x)
                let gy = TripleShotWorldCoordinates.teamSourceY(z: guardSpot.z)
                if TeamCourtMetres.distance(sourceDx: other.x - gx, sourceDy: other.y - gy) <= Self.INBOUND_GUARD_AT_M {
                    other.travelScale = 0
                } else {
                    moveAiToward(actor: other, tx: gx, ty: gy, speedScale: Self.INBOUND_GUARD_SCALE)
                }
                continue
            }
            let home = roleHomeSpot(team: other.team, role: other.role, attacking: other.team == ib.team)
            let homeZ = TripleShotWorldCoordinates.team(sourceX: home.x, sourceY: home.y).z
            let nearZ = homeZ.coerceIn(ib.spot.inbounder.z - Self.INBOUND_OTHERS_REACH_M, ib.spot.inbounder.z + Self.INBOUND_OTHERS_REACH_M)
            let targetY = TripleShotWorldCoordinates.teamSourceY(z: nearZ)
            if TeamCourtMetres.distance(sourceDx: other.x - home.x, sourceDy: other.y - targetY) <= 0.4 {
                other.travelScale = 0
            } else {
                moveAiToward(actor: other, tx: home.x, ty: targetY, speedScale: Self.INBOUND_OTHERS_SCALE)
            }
        }
        advancePlannedMovement(now: now)

        let feet = feetWorld(actor: inbounder)
        let toBall: Float = ball.map { InboundRules.distanceM(ax: feet.x, az: feet.z, bx: $0.x, bz: $0.z) } ?? 0
        let toSpot = InboundRules.distanceM(ax: feet.x, az: feet.z, bx: ib.spot.inbounder.x, bz: ib.spot.inbounder.z)
        let receiverNow = feetWorld(actor: receiver)
        // A basket's ball still dropping through the net cannot be taken yet.
        let stillInNet = deadBall.map { now < $0.startedAt } == true
        let ballHeight: Float = stillInNet ? InboundRules.PICK_UP_HEIGHT_M + 1 : (ball?.y ?? 0)
        let receiverToSpotNow = InboundRules.distanceM(ax: receiverNow.x, az: receiverNow.z, bx: ib.spot.receiver.x, bz: ib.spot.receiver.z)
        let next = InboundRules.next(phase: ib.phase, msInPhase: now - ib.phaseAt, inbounderToBallM: toBall, ballHeightM: ballHeight,
                                     inbounderToSpotM: toSpot, receiverToSpotM: receiverToSpotNow)
        if next != ib.phase {
            ALog.i("TRIPLE_INBOUND", "phase \(ib.phase.name)->\(next.name) afterMs=\(now - ib.phaseAt) inbounder=\(inbounder.id) " +
                "feet=(\(fmt2(value: feet.x)),\(fmt2(value: feet.z))) outside=\(InboundRules.outside(x: feet.x, z: feet.z)) toBallM=\(fmt2(value: toBall)) " +
                "ballY=\(fmt2(value: ball?.y ?? 0)) toSpotM=\(fmt2(value: toSpot)) receiverToSpotM=\(fmt2(value: receiverToSpotNow))")
            ib.phase = next
            ib.phaseAt = now
            switch next {
            case .STEP_OUT:
                // He picks the ball up and dribbles it out to the spot.
                deadBall = nil
                inbounder.hasBall = true
                dribbleHold.ballCaught()
                inbounder.possessionReceivedAt = now
                inbounder.motion = TripleShotPlayerRenderer.Motion.DRIBBLE
                ballVisible = true
            case .READY:
                inbounder.travelScale = 0
                inbounder.vx = 0
                inbounder.vy = 0
                inbounder.motion = Self.PICKED_UP_HOLD_MOTION
            case .PASS:
                throwInbound(from: inbounder, to: chooseInboundReceiver(ib: ib, inbounder: inbounder, receiver: receiver))
            default:
                break
            }
        }
        // The camera stays with the ball: on the floor until it is picked up (followDeadBall), then with the inbounder.
        updateCamera()
        if inbounder.hasBall { updateHeldBall() }
    }

    /**
     * Where a player taking part in the inbound looks (degrees, SpriteFacing): the inbounder at the spot at his
     * receiver, the receiver at his spot at the inbounder; NaN = by the run; null = not in the inbound.
     */
    func inboundAimDeg(actor: Actor) -> Float? {
        guard let ib = inbound else { return nil }
        if actor.id == ib.inbounderId {
            if ib.phase == InboundRules.Phase.READY || ib.phase == InboundRules.Phase.PASS {
                let target = ib.passToId ?? ib.receiverId
                return actors.first(where: { $0.id == target }).map { aimTowardDeg(actor: actor, targetX: $0.x, targetY: $0.y) }
            }
            return Float.nan
        }
        if actor.id == ib.receiverId {
            if actor.travelScale <= 0 {
                return actors.first(where: { $0.id == ib.inbounderId }).map { aimTowardDeg(actor: actor, targetX: $0.x, targetY: $0.y) }
            }
            return Float.nan
        }
        return nil
    }

    /** What [defender] does during the inbound [ib] (InboundDefense.job), by his man in defensiveAssignments. */
    func inboundJob(defender: Actor, ib: Inbound) -> InboundDefense.Job {
        let man = defensiveAssignments[defender.id]
        return InboundDefense.job(afterBasket: ib.afterBasket, guardsReceiver: man == ib.receiverId,
                                  guardsInbounder: man == ib.inbounderId, presses: defender.id == ib.presserId)
    }

    /// The TRIPLE_INBOUND start log's `defence=` text: Kotlin
    /// `defenders.joinToString(",") { "${it.id}:${inboundJob(it, ib)}/${defensiveAssignments[it.id]}" }`.
    func defenceText(defenders: [Actor], ib: Inbound) -> String {
        return defenders.map { d -> String in
            let man = defensiveAssignments[d.id] ?? "null"
            return "\(d.id):\(inboundJob(defender: d, ib: ib).name)/\(man)"
        }.joined(separator: ",")
    }

    /**
     * Where [defender] goes during the inbound [ib] (floor metres, InboundDefense), the ball being at the throw-in
     * spot; null when he runs back to his half as before (InboundDefense.Job.RETREAT, or a man he cannot find).
     * [placing]: he is put there at once (the court was covered), so a denial is his spot itself, not the way round
     * the receiver to it (InboundDefense.denyApproach).
     */
    func inboundDefenderSpot(defender: Actor, ib: Inbound, receiver: Actor, placing: Bool) -> InboundRules.Point? {
        let ball = ib.spot.inbounder
        switch inboundJob(defender: defender, ib: ib) {
        case .DENY:
            let receiverFeet = feetWorld(actor: receiver)
            let r = InboundRules.Point(receiverFeet.x, receiverFeet.z)
            if placing { return InboundDefense.denySpot(receiver: r, ball: ball) }
            let defenderFeet = feetWorld(actor: defender)
            return InboundDefense.denyApproach(defender: InboundRules.Point(defenderFeet.x, defenderFeet.z), receiver: r, ball: ball)
        case .GUARD_INBOUNDER:
            let hoop = TripleShotWorldCoordinates.team(sourceX: attackingHoop(team: ib.team).footX,
                                                       sourceY: attackingHoop(team: ib.team).footY)
            return InboundDefense.guardInbounderSpot(inbounder: ball, hoop: InboundRules.Point(hoop.x, hoop.z))
        case .MARK:
            let manId = defensiveAssignments[defender.id]
            guard let man = actors.first(where: { $0.id == manId }) else { return nil }
            let manFeet = feetWorld(actor: man)
            let hoop = TripleShotWorldCoordinates.team(sourceX: attackingHoop(team: ib.team).footX,
                                                       sourceY: attackingHoop(team: ib.team).footY)
            // As updateAiDefender's off-ball defender: more sag against a poor shooter.
            let bestShot: Float = max(man.profile.ratings.midRange, man.profile.ratings.threePoint).toFloat()
            let shooter01: Float = ((bestShot / 100 - 0.6) / 0.35).coerceIn(0, 1)
            let (x, z) = TeamSpacing.offBallDefenderSpot(manX: manFeet.x, manZ: manFeet.z, hoopX: hoop.x, hoopZ: hoop.z,
                                                         ballX: ball.x, ballZ: ball.z, shooter01: shooter01)
            return InboundDefense.keepInside(p: InboundRules.Point(x, z))
        case .RETREAT:
            return nil
        }
    }

    /**
     * Who the inbounder throws to (InboundRules.chooseReceiver): the usual receiver when he is open, else the most open
     * teammate, each judged by the normal pass rule (likeliestInterceptor) for a clean pass to where he stands now.
     */
    func chooseInboundReceiver(ib: Inbound, inbounder: Actor, receiver: Actor) -> Actor {
        let mates = actors.filter { $0.team == ib.team }
        let passing01 = passingSkillProxy(actor: inbounder).coerceIn(0, 1)
        let risks: [Float] = mates.map { m -> Float in
            if m.id == inbounder.id { return 1 }
            return likeliestInterceptor(from: inbounder, endXM: TeamCourtMetres.metresX(sourceDx: m.x - inbounder.x),
                                        endZM: TeamCourtMetres.metresZ(sourceDy: m.y - inbounder.y), aimErrorM: 0,
                                        passing01: passing01).second
        }
        // Kotlin `mates.indexOf(receiver)` / `mates.indexOf(inbounder)`: the data-class Actor is told by identity here
        // (ids are unique).
        let pick = mates[InboundRules.chooseReceiver(risks: risks, preferred: mates.firstIndex(where: { $0 === receiver }) ?? -1,
                                                     inbounder: mates.firstIndex(where: { $0 === inbounder }) ?? -1)]
        ib.passToId = pick.id
        // Kotlin `mates.filter { it.id != inbounder.id }.joinToString(",") { "${it.id}:${fmt2(risks[mates.indexOf(it)])}" }`.
        var riskTexts: [String] = []
        for (i, m) in mates.enumerated() where m.id != inbounder.id {
            riskTexts.append("\(m.id):\(fmt2(value: risks[i]))")
        }
        ALog.i("TRIPLE_INBOUND", "choose team=\(ib.team.name) afterBasket=\(ib.afterBasket) usual=\(receiver.id) to=\(pick.id) risks=" +
            riskTexts.joined(separator: ","))
        return pick
    }

    /**
     * Debug builds only: is this throw-in forced to be stolen (qaForceInboundSteal)? Kotlin reads the debug-only
     * `qaForceInboundSteal`, set only by the debug InboundLab (TripleShotQaActivity extra "forceInboundSteal"); iOS has
     * no debug launch extras (DESIGN 3), so this is always the release value, false (as debugForceAlley).
     */
    func qaStealForced(team: Team) -> Bool { return false }

    /**
     * The throw-in pass: the same pass-steal rule as every other pass (likeliestInterceptor, with a computer passer's aim
     * error drawn as in passBall). Stolen or deflected, it is the defending team's ball at once (stealInbound: no
     * whistle, the clocks start at that touch); otherwise the receiver, standing and waiting for it, catches it.
     */
    func throwInbound(from: Actor, to: Actor) {
        let now = gameTime()
        let passing01 = passingSkillProxy(actor: from).coerceIn(0, 1)
        let aimErrorM = TeamPassRules.aimErrorM(tapOffsetDp: TeamPassRules.botTapOffsetDp(passing01: passing01, random01: random.nextFloat()))
        let endXM = TeamCourtMetres.metresX(sourceDx: to.x - from.x)
        let endZM = TeamCourtMetres.metresZ(sourceDy: to.y - from.y)
        let (likeliest, chance) = likeliestInterceptor(from: from, endXM: endXM, endZM: endZM, aimErrorM: aimErrorM,
                                                       passing01: passing01)
        let forced = qaStealForced(team: from.team)
        // Debug: with nobody near the path, the defender nearest to it takes the forced steal.
        let interceptor: Actor?
        if forced {
            if let likeliest = likeliest {
                interceptor = likeliest
            } else {
                interceptor = actors.filter { $0.team != from.team }.kMinBy { d -> Float in
                    TeamPassRules.laneDistanceM(pointXM: TeamCourtMetres.metresX(sourceDx: d.x - from.x),
                                                pointZM: TeamCourtMetres.metresZ(sourceDy: d.y - from.y), endXM: endXM, endZM: endZM)
                }
            }
        } else {
            interceptor = likeliest
        }
        let stolen = interceptor != nil && (forced || random.nextFloat() < chance)
        let gatherWorld = gpuWorld.actorSocket(actor: worldActor(actor: from), inFront: from.facing != TripleShotPlayerRenderer.Facing.BACK)
        let start = heldBallSourceFor(actor: from)
        let end: APointF
        if stolen, let interceptor = interceptor {
            end = heldBallSourceFor(actor: interceptor)
        } else {
            end = heldBallSourceFor(actor: to)
        }
        from.hasBall = false
        from.motion = TripleShotPlayerRenderer.Motion.SHOT_MID
        from.actionLockUntil = now + 600
        ballVisible = true
        ballInFlight = true
        ballFlightKind = BallFlightKind.PASS
        passReceiverId = to.id
        setBallSource(sourceX: start.x, sourceY: start.y)
        let dx = end.x - start.x
        let dy = end.y - start.y
        let duration = (245 + ksqrt(dx * dx + dy * dy) * 0.21).toLong().coerceIn(245, 430)
        // Kotlin `afterBasket=${inbound?.afterBasket}` ("null" without an inbound).
        let afterBasketText = inbound.map { String($0.afterBasket) } ?? "null"
        ALog.i("TRIPLE_INBOUND", "pass team=\(from.team.name) afterBasket=\(afterBasketText) from=\(from.id) to=\(to.id) " +
            "distM=\(fmt2(value: TeamCourtMetres.distance(sourceDx: to.x - from.x, sourceDy: to.y - from.y))) ms=\(duration) " +
            "aimErrM=\(fmt2(value: aimErrorM)) passing=\(fmt2(value: passing01)) interceptor=\(interceptor?.id ?? "null") " +
            "interceptChance=\(fmt2(value: chance)) forced=\(forced) stolen=\(stolen)")
        animateBallArcSource(start: start, end: end, durationMs: duration, apexSource: 38, cameraArcFollow01: 0.04,
                             worldStartOverride: gatherWorld, onEnd: { [self] in
            ballInFlight = false
            ballFlightKind = BallFlightKind.NONE
            passReceiverId = nil
            if stolen, let interceptor = interceptor {
                stealInbound(catcher: interceptor)
            } else {
                finishInbound(receiver: to)
            }
        })
    }

    /**
     * A stolen or deflected throw-in: the defending team's ball at once, no whistle, with the message of any stolen pass
     * (passBall); the possession, the game clock and the shot clock start at this touch (giveBall).
     */
    func stealInbound(catcher: Actor) {
        guard let ib = inbound else { return }
        inbound = nil
        returningInbounderId = ib.inbounderId
        returningInbounderUntil = gameTime() + Self.INBOUNDER_RETURN_MS
        possessionStartedAt = 0
        lastLiveTick = 0
        giveBall(actor: catcher)
        listener?.onStatus(message: context.getString(R.string.minik_swish_team_pass_intercepted), team: catcher.team)
        let feet = feetWorld(actor: catcher)
        ALog.i("TRIPLE_INBOUND", "stolen team=\(ib.team.name) afterBasket=\(ib.afterBasket) by=\(catcher.id)/\(catcher.team.name) " +
            "controlled=\(catcher.controlled) at=(\(fmt2(value: feet.x)),\(fmt2(value: feet.z))) " +
            "possession=\(possession?.name ?? "null") shotClockFrom=\(possessionStartedAt)")
    }

    /** The catch: the possession and the shot clock start now (giveBall). */
    func finishInbound(receiver: Actor) {
        guard let ib = inbound else { return }
        inbound = nil
        returningInbounderId = ib.inbounderId
        returningInbounderUntil = gameTime() + Self.INBOUNDER_RETURN_MS
        possessionStartedAt = 0
        lastLiveTick = 0
        giveBall(actor: receiver)
        let feet = feetWorld(actor: receiver)
        ALog.i("TRIPLE_INBOUND", "caught team=\(ib.team.name) receiver=\(receiver.id) at=(\(fmt2(value: feet.x)),\(fmt2(value: feet.z))) " +
            "possession=\(possession?.name ?? "null") shotClockFrom=\(possessionStartedAt)")
    }

    func collisionHalfWidthDp(actor: Actor) -> Float {
        switch actor.characterId {
        // Lateral protection is deliberately wider than front/back depth. The previous values
        // stopped center-on-center overlap but still let shoes/legs visually pass through each
        // other when approaching from the side.
        case "flare": return 49
        case "coach_67": return 43
        case "zephyr": return 45
        case "kyra": return 45
        default: return 44.5
        }
    }

    func collisionHalfDepthDp(actor: Actor) -> Float {
        switch actor.characterId {
        case "coach_67": return 29
        default: return 30
        }
    }

    // MARK: - Ball lifecycle (L4010-4143)

    func startLooseBall(x: Float, y: Float, vx: Float, vy: Float) {
        let source = viewToSource(x: x, y: y)
        let t = transform()
        startLooseBallSource(
            sourceX: source.x,
            sourceY: source.y,
            vxSource: vx / t.scaleX.coerceAtLeast(0.001),
            vySource: vy / t.scaleY.coerceAtLeast(0.001)
        )
    }

    /**
     * A ball knocked loose (a block): it leaves from where it is drawn now, pushed sideways by [vxSource] and in
     * depth by [vySource] (source units per second, the old picture's directions) and popping up a little.
     * From there real physics moves it (game/ReboundPhysics), like a rebound.
     * (Kotlin keeps the `sourceX`/`sourceY` parameters although the start is the drawn ball.)
     */
    func startLooseBallSource(
        sourceX: Float,
        sourceY: Float,
        vxSource: Float,
        vySource: Float
    ) {
        let drawn: CourtPoint = worldScene?.balls.first?.owner == nil ? premiumFlightBall
            : (worldScene?.balls.first?.position ?? premiumFlightBall)
        let start = ReboundPhysics.Vec3(x: drawn.x, y: kmax(drawn.y, ReboundPhysics.BALL_RADIUS), z: drawn.z)
        let push = ReboundPhysics.Vec3(x: vxSource * TeamCourtMetres.METRES_PER_SOURCE_X, y: Self.KNOCKED_BALL_POP_MPS,
                                       z: vySource * TeamCourtMetres.METRES_PER_SOURCE_X)
        beginLoosePath(plan: ReboundPhysics.reboundFrom(basket: nearestReboundBasket(z: start.z), at: start, incoming: push),
                       reason: "knocked")
    }

    /** One of the two baskets for the rebound physics, exactly where the 3D world draws it. */
    func reboundBasket(hoop: HoopGeometry) -> ReboundPhysics.Basket {
        let rim = TripleShotWorldCoordinates.team(sourceX: hoop.footX, sourceY: hoop.footY,
                                                  lift: TripleShotWorldCoordinates.RIM_HEIGHT)
        return ReboundPhysics.Basket(rim: ReboundPhysics.Vec3(x: rim.x, y: rim.y, z: rim.z),
                                     towardCourtZ: rim.z > 0 ? -1 : 1)
    }

    func nearestReboundBasket(z: Float) -> ReboundPhysics.Basket {
        return [topHoop(), bottomHoop()].map { reboundBasket(hoop: $0) }.kMinBy { abs($0.rim.z - z) }!
    }

    /** Where a missed jump shot or layup will touch the basket, and the whole rebound after it. */
    func planMissRebound(hoop: HoopGeometry, from: CourtPoint, flightMs: Int64,
                         finish: TeamShotPlanner.Finish) -> ReboundPhysics.MissPlan {
        return ReboundPhysics.planMiss(basket: reboundBasket(hoop: hoop),
                                       from: ReboundPhysics.Vec3(x: from.x, y: from.y, z: from.z),
                                       flightS: flightMs.toFloat() / 1000,
                                       layup: finish == TeamShotPlanner.Finish.LAYUP) { self.reboundRandom.nextFloat() }
    }

    /** The shot has reached the basket and missed: the planned rebound, or for a missed dunk the bounce off the rim. */
    func startMissRebound(plan: ReboundPhysics.MissPlan?, hoop: HoopGeometry, flightMs: Int64, gravityArc: Bool) {
        let rebound: ReboundPhysics.MissPlan
        if let plan = plan {
            rebound = plan
        } else {
            let from = ReboundPhysics.Vec3(x: premiumFlightStart.x, y: premiumFlightStart.y, z: premiumFlightStart.z)
            let to = ReboundPhysics.Vec3(x: premiumFlightEnd.x, y: premiumFlightEnd.y, z: premiumFlightEnd.z)
            let seconds = (flightMs.toFloat() / 1000).coerceAtLeast(0.05)
            let incoming: ReboundPhysics.Vec3 = gravityArc
                ? ReboundPhysics.incomingVelocity(from: from, to: to, flightS: seconds)
                : (to - from) * (1 / seconds)
            rebound = ReboundPhysics.reboundFrom(basket: reboundBasket(hoop: hoop), at: to, incoming: incoming)
        }
        beginLoosePath(plan: rebound, reason: plan != nil ? "miss" : "missedDunk")
    }

    func beginLoosePath(plan: ReboundPhysics.MissPlan, reason: String) {
        for it in actors { it.hasBall = false }
        ballVisible = true
        ballInFlight = false
        ballFlightKind = .NONE
        looseBall = true
        loosePath = plan.path
        looseStartedAt = gameTime()
        looseContactsPlayed = 0
        let start = plan.path.position(timeS: 0)
        ballSourceX = TripleShotWorldCoordinates.teamSourceX(x: start.x)
        ballSourceY = TripleShotWorldCoordinates.teamSourceY(z: start.z)
        updateCamera()
        syncBallViewFromSource()
        logLoosePath(plan: plan, reason: reason)
        listener?.onStatus(message: context.getString(R.string.minik_swish_team_ball_loose), team: nil)
    }

    /// Kotlin `looseElapsedS(now: Long = gameTime())`.
    func looseElapsedS(now: Int64? = nil) -> Float {
        let at = now ?? gameTime()
        return (at - looseStartedAt).coerceAtLeast(0).toFloat() / 1000
    }

    /** Where the loose ball is now, in world metres (the rebound physics path at the match clock). */
    func looseBallWorld(now: Int64? = nil) -> CourtPoint? {
        return loosePath.map { path in
            let p = path.position(timeS: looseElapsedS(now: now))
            return CourtPoint(x: p.x, y: p.y, z: p.z)
        }
    }

    func updateLooseBall(now: Int64) {
        guard let path = loosePath else { return }
        let t = looseElapsedS(now: now)
        let ball = path.position(timeS: t)
        // Out of bounds when it touches the floor beyond the court, past where a player inside could reach it:
        // at a bounce since the last frame, or now while it rolls.
        let minPoint = TripleShotWorldCoordinates.team(sourceX: Self.SOURCE_PLAY_MIN_X, sourceY: Self.SOURCE_PLAY_MIN_Y)
        let maxPoint = TripleShotWorldCoordinates.team(sourceX: Self.SOURCE_PLAY_MAX_X, sourceY: Self.SOURCE_PLAY_MAX_Y)
        func outside(_ p: ReboundPhysics.Vec3) -> Bool {
            return ReboundPhysics.outOfBounds(x: p.x, z: p.z, minX: minPoint.x, maxX: maxPoint.x, minZ: minPoint.z, maxZ: maxPoint.z)
        }
        var outAt: ReboundPhysics.Vec3? = nil
        while looseContactsPlayed < path.contacts.count && path.contacts[looseContactsPlayed].timeS <= t {
            let contact = path.contacts[looseContactsPlayed]
            looseContactsPlayed += 1
            playBallContact(surface: contact.surface, speedMps: contact.speed)
            if outAt == nil && contact.surface == ReboundPhysics.Surface.FLOOR && outside(contact.position) {
                outAt = contact.position
            }
        }
        if outAt == nil && ball.y <= ReboundPhysics.BALL_RADIUS + 0.02 && outside(ball) { outAt = ball }
        if let outAt = outAt {
            ALog.i("TRIPLE_REBOUND", "out t=\(fmt2(value: t))s floor=\(fmtWorld(p: outAt))")
            // It rolls on out of bounds and stays in the picture until it is fetched for the inbound (review 7.2).
            deadBall = DeadBall(path: path, startedAt: looseStartedAt)
            possessionStartedAt = 0
            ALog.i("TRIPLE_INBOUND", "deadBall reason=out rest=\(deadBallRestText())")
            looseBall = false
            loosePath = nil
            ballVisible = false
            listener?.onDeadBall(defaultNextTeam: possession == .HUMAN ? .OPPONENT : .HUMAN)
            return
        }
        ballSourceX = TripleShotWorldCoordinates.teamSourceX(x: ball.x)
        ballSourceY = TripleShotWorldCoordinates.teamSourceY(z: ball.z)
        // The camera follows the ball's point on the floor, eased, so the view does not bounce with the ball.
        ballCameraFocusX += (ballSourceX - ballCameraFocusX) * 0.30
        ballCameraFocusY += (ballSourceY - ballCameraFocusY) * 0.20
        updateCamera()
        syncBallViewFromSource()

        // The nearest player who can reach it takes it: close enough on the floor, and the ball low enough for
        // the hands (higher during a jump).
        var claimant: Actor? = nil
        var claimDistance = Float.greatestFiniteMagnitude
        for actor in actors {
            let horizontal = TeamCourtMetres.distance(sourceDx: actor.x - ballSourceX, sourceDy: actor.y - ballSourceY)
            // Each player's own reach: his height (standing reach) plus his jump in the air (PlayerBody).
            if horizontal < claimDistance &&
                ReboundPhysics.canGrab(ballHeightM: ball.y, horizontalM: horizontal, liftM: actor.liftM,
                                       reachM: reboundReachM(actor: actor)) {
                claimant = actor
                claimDistance = horizontal
            }
        }
        if let claimant = claimant {
            let contenders = actors.filter {
                $0.id != claimant.id &&
                    TeamCourtMetres.distance(sourceDx: $0.x - ballSourceX, sourceDy: $0.y - ballSourceY) < 2.5
            }.map { "\($0.characterId):\(fmt2(value: reboundReachM(actor: $0) + $0.liftM))" }.joined(separator: ",")
            ALog.i("TRIPLE_REBOUND", "claim actor=\(claimant.id) who=\(claimant.characterId) team=\(claimant.team.name) " +
                "t=\(fmt2(value: t))s ball=\(fmtWorld(p: ball)) distM=\(fmt2(value: claimDistance)) " +
                "liftM=\(fmt2(value: claimant.liftM)) reachM=\(fmt2(value: reboundReachM(actor: claimant))) " +
                "contenders=" + contenders)
            looseBall = false
            loosePath = nil
            giveBall(actor: claimant, fromRebound: true)
        }
    }

    func fmtWorld(p: ReboundPhysics.Vec3) -> String {
        return "(\(fmt2(value: p.x)),\(fmt2(value: p.y)),\(fmt2(value: p.z)))"
    }

    func logLoosePath(plan: ReboundPhysics.MissPlan, reason: String) {
        let path = plan.path
        let landings = path.contacts.filter { $0.surface == ReboundPhysics.Surface.FLOOR && $0.speed > 0.3 }
        let contactsText = path.contacts.filter { $0.surface != ReboundPhysics.Surface.FLOOR }.prefix(4)
            .map { "\($0.surface)@\(fmt2(value: $0.timeS))s/\(fmt2(value: $0.speed))" }.joined(separator: ",")
        let landingsText = landings.prefix(5)
            .map { "(\(fmt2(value: $0.position.x)),\(fmt2(value: $0.position.z)))@\(fmt2(value: $0.timeS))s" }
            .joined(separator: ",")
        let heightsText = path.bounceHeights().prefix(5).map { fmt2(value: $0) }.joined(separator: "/")
        ALog.i("TRIPLE_REBOUND", "start reason=\(reason) kind=\(plan.kind) hit=\(fmtWorld(p: plan.contact)) " +
            "inMps=\(fmt2(value: plan.incoming.length())) contacts=" + contactsText +
            " landings=" + landingsText +
            " bounceHeights=" + heightsText +
            " rest=\(fmtWorld(p: path.restPosition))@\(fmt2(value: path.durationS))s")
    }

    func giveBall(actor: Actor, fromRebound: Bool = false, switchControl: Bool = true) {
        let previousTeam = possession
        let now = gameTime()
        // A pass caught during an off-ball move: remember the move for a catch shot that fits it.
        let plan = offBallPlans.removeValue(forKey: actor.id)
        if previousTeam != actor.team || fromRebound {
            offBallPlans.removeAll()
            catchMoves.removeAll()
            // Screens of the last possession end with it (a stale one restarted at the next and made a second screener).
            for it in actors { it.screenTargetId = nil; it.screenPlantedAt = 0; it.screenOverAt = 0 }
        } else if let plan = plan, plan.possessionAt == possessionStartedAt {
            catchMoves[actor.id] = CatchMove(move: plan.move, at: now)
        }
        // The give and go ends when the ball is back with the person, at a rebound or when the other team has it.
        if actor.team != .HUMAN || actor.controlled || fromRebound { giveAndGoSince = 0 }
        reboundWaitSpots.removeAll()
        for it in actors { it.hasBall = false }
        actor.hasBall = true
        // A screener who catches the ball screens nobody (his old target stayed and he ran a screen after his pass).
        actor.screenTargetId = nil
        actor.screenPlantedAt = 0
        dribbleHold.ballCaught()
        actor.motion = TripleShotPlayerRenderer.Motion.DRIBBLE
        actor.facing = facingTowardAttackingHoop(actor: actor)
        actor.possessionReceivedAt = now
        actor.lastMeaningfulMovementAt = now
        if fromRebound { actor.lastReboundClaimAt = now }
        possession = actor.team
        ballVisible = true
        trackedHandlerId = actor.id
        trackedHandlerSince = now

        if previousTeam != actor.team || fromRebound || possessionStartedAt == 0 {
            possessionStartedAt = now
            prepareDefenseForPossession(offenseTeam: actor.team, now: now)
        }

        if actor.team == .HUMAN && switchControl { setControlled(id: actor.id) }
        updateCamera()
        updateHeldBall()
        if previousTeam != actor.team { listener?.onPossessionChanged(team: actor.team) }
        invalidate()
    }

    func currentBallHandler() -> Actor? { return actors.first(where: { $0.hasBall }) }

    func updateHeldBall() {
        guard let handler = currentBallHandler() else { return }
        let held = heldBallFor(actor: handler)
        ballX = held.x
        ballY = held.y
    }

    func heldBallFor(actor: Actor) -> APointF {
        let p = sourceToView(x: actor.x, y: actor.y)
        let state = rendererState(actor: actor, p: p)
        return renderer.heldBallPosition(state: state)
    }

    func heldBallSourceFor(actor: Actor) -> APointF {
        let view = heldBallFor(actor: actor)
        return viewToSource(x: view.x, y: view.y)
    }

    // MARK: - Spatial queries and jumps (L4145-4229)

    /**
     * Pass/switch hit testing must follow the BODY, not just the feet anchor. The old 56dp circle
     * around the shoes made a perfectly natural tap on a teammate's torso/head miss completely.
     */
    func actorAt(x: Float, y: Float) -> Actor? {
        return actors
            .compactMap { actor -> (Actor, Float)? in
                guard let bounds = gpuWorld.actorBounds(actor: worldActor(actor: actor)) else { return nil }
                let nx = (x - bounds.centerX()) / (bounds.width() * 0.5 + dp(v: 8))
                let ny = (y - bounds.centerY()) / (bounds.height() * 0.5 + dp(v: 8))
                let score = nx * nx + ny * ny
                let controlledPenalty: Float = actor.controlled ? 2 : 0
                return abs(nx) <= 1 && abs(ny) <= 1 ? (actor, score + controlledPenalty) : nil
            }
            .kMinBy { $0.1 }?
            .0
    }

    func nearestDefender(actor: Actor, maxSource: Float) -> Actor? {
        return actors
            .filter { $0.team != actor.team }
            .map { ($0, distance(a: actor, b: $0)) }
            .filter { $0.1 <= maxSource }
            .kMinBy { $0.1 }?
            .0
    }

    /// No caller on Android (dead code, spec 12 §8.15); ported for a mechanical diff.
    func nearestDefenderToViewPoint(attackingTeam: Team, point: APointF, maxDp: Float) -> Actor? {
        return actors
            .filter { $0.team != attackingTeam }
            .map { ($0, distanceView(a: viewPoint(actor: $0), b: point)) }
            .filter { $0.1 <= dp(v: maxDp) }
            .kMinBy { $0.1 }?
            .0
    }

    func nearestDefenderToSourcePoint(attackingTeam: Team, point: APointF, maxSource: Float) -> Actor? {
        return actors
            .filter { $0.team != attackingTeam }
            .map { actor -> (Actor, Float) in
                let dx = actor.x - point.x
                let dy = actor.y - point.y
                return (actor, ksqrt(dx * dx + dy * dy))
            }
            .filter { $0.1 <= maxSource }
            .kMinBy { $0.1 }?
            .0
    }

    func interceptionChance(actor: Actor) -> Float {
        let sum: Float =
            actor.profile.ratings.stealing.toFloat() * 0.55 +
            actor.profile.ratings.agility.toFloat() * 0.25 +
            actor.profile.ratings.defense.toFloat() * 0.20
        return (sum / 100).coerceIn(0.10, 0.94)
    }

    func contest01(shooter: Actor) -> Float {
        guard let defender = nearestDefender(actor: shooter, maxSource: 260) else { return 0 }
        let d = distance(a: shooter, b: defender)
        let raw: Float = (1 - (d - 55) / 185).coerceIn(0, 1)
        let defense: Float = defender.profile.ratings.defense.toFloat() / 100
        // A defender whose hand cannot get up to this shooter's release bothers the shot less (BlockRules).
        let size = BlockRules.jumpShotContestSize(reach01: BlockRules.reach01(
            shooterHeightM: shooter.profile.ratings.heightM, shooterJumping: shooter.profile.ratings.jumping,
            defenderHeightM: defender.profile.ratings.heightM, defenderJumping: defender.profile.ratings.jumping))
        return (raw * (0.55 + defense * 0.45) * size).coerceIn(0, 1)
    }

    /**
     * A block jump facing the shooter (or the ball in the air) at [targetX], [targetY] as the camera sees him, from take-off
     * to landing (game/BlockFacing, lead 2026-12-05): a side picture's raised hand reaches toward him.
     */
    func beginBlockJump(actor: Actor, targetX: Float, targetY: Float) {
        let (right, toward) = cameraDeltaM(dxM: TeamCourtMetres.metresX(sourceDx: targetX - actor.x),
                                           dzM: TeamCourtMetres.metresZ(sourceDy: targetY - actor.y))
        let view = BlockFacing.view(rightM: right, towardM: toward, current: spriteView(actor: actor))
        actor.facing = applySpriteView(actor: actor, view: view)
        beginDefensiveJump(actor: actor, motion: TripleShotPlayerRenderer.Motion.BLOCK)
        actor.blockFacing.start(view: view, jumpStartedMs: actor.jumpStarted, landsAtMs: actor.jumpUntil)
        ALog.i("TRIPLE_BLOCK", "block jump by=\(actor.id) \(actor.characterId) view=\(view.name) " +
            "shooterRightM=\(fmt2(value: right)) towardM=\(fmt2(value: toward)) landsInMs=\(actor.jumpUntil &- actor.jumpStarted)")
    }

    func beginDefensiveJump(actor: Actor, motion: TripleShotPlayerRenderer.Motion) {
        actor.motion = motion
        beginActorJump(actor: actor, contested: true)
        actor.actionLockUntil = actor.jumpUntil
        let started = actor.jumpStarted
        postAction(action: {
            if actor.jumpStarted == started && actor.motion == motion {
                actor.motion = actor.hasBall ? self.withBallMotion(actor: actor)
                    : TripleShotPlayerRenderer.Motion.IDLE
                actor.actionLockUntil = 0
            }
        }, delay: actor.jumpUntil - started + 20)
    }

    /**
     * Defensive and rebound jumps. The height follows real gravity for the air time (g·T²/8), so a jump that
     * lasts longer also goes higher, at a human pace. Shots and dunks have their own timeline (ShotMotion).
     */
    func beginActorJump(actor: Actor, contested: Bool) {
        let now = gameTime()
        actor.jumpStarted = now
        actor.jumpUntil = now + jumpAirMs(actor: actor, contested: contested)
        actor.jumpAirMs = actor.jumpUntil - now
    }

    /**
     * Air time of a defensive or rebound jump: as high as the player's Jumping lets him go (PlayerBody, owner
     * 2026-12-03), a little lower when he only hops ([contested] false). Real gravity, so a higher jump also lasts
     * longer. Rooza, Gaya, Comet and Ace (95) rise about 1.1 m and hang about a second; Dunkicorn (65) about 0.5 m.
     */
    func jumpAirMs(actor: Actor, contested: Bool) -> Int64 {
        let share: Float = contested ? 1 : 0.75
        return TeamShotPlanner.airMsForHeight(
            heightM: PlayerBody.jumpLiftWorldM(jumping: actor.profile.ratings.jumping) * share)
    }

    /** Standing grab height of this player for a loose ball (ball centre, world metres): his height (PlayerBody). */
    func reboundReachM(actor: Actor) -> Float {
        return ReboundPhysics.reachFor(heightM: actor.profile.ratings.heightM)
    }

    func updateJump(actor: Actor, now: Int64) {
        if actor.shot != nil { return }
        if actor.jumpUntil <= now {
            actor.jumpPx = 0
            actor.liftM = 0
            return
        }
        let duration = (actor.jumpUntil - actor.jumpStarted).coerceAtLeast(1)
        actor.liftM = TeamShotPlanner.jumpHeightM(elapsedMs: now - actor.jumpStarted, airMs: duration)
        actor.jumpPx = dp(v: actor.liftM / Self.WORLD_METRES_PER_DP)
    }

    // MARK: - Ball flight animator (L4231-4316)

    func animateBallArcSource(
        start: APointF,
        end: APointF,
        durationMs: Int64,
        apexSource: Float,
        cameraArcFollow01: Float = 0,
        worldStartOverride: CourtPoint? = nil,
        /** Shots and lobs: the 3D ball follows real gravity for this flight time (arc g·T²/8 above the line). */
        gravityArc: Bool = false,
        /** Moves the 3D end point up or down (a dunk ends below the rim, through the net). */
        worldEndLiftM: Float = 0,
        /** Exact 3D end point (an alley-oop ends in the catcher's hand). */
        worldEndOverride: CourtPoint? = nil,
        /** A dunk pushed down through the rim from the hand: across the ring first, then down. */
        dunkPush: Bool = false,
        onFrame: ((Float, APointF) -> Void)? = nil,
        onEnd: @escaping () -> Void
    ) {
        cancelBallAnimator()
        let handler = currentBallHandler() ?? actors.kMinBy { actor -> Float in
            let held = heldBallSourceFor(actor: actor)
            return (held.x - start.x) * (held.x - start.x) + (held.y - start.y) * (held.y - start.y)
        }
        premiumFlightStart = worldStartOverride
            ?? handler.map {
                gpuWorld.actorSocket(actor: worldActor(actor: $0),
                                     inFront: $0.facing != TripleShotPlayerRenderer.Facing.BACK)
            }
            ?? premiumFlightBall
        let nearestHoop = [topHoop(), bottomHoop()].kMinBy { abs($0.rimY - end.y) }!
        // Kotlin `if (override != null) override else if (shot) {..} else {..}.let { it.copy(y = it.y + lift) }`: the
        // trailing `.let` belongs to the inner `if` (Kotlin parses `else if ...` as one expression), so an override is
        // used as given and only a computed end point is lifted.
        if let worldEndOverride = worldEndOverride {
            premiumFlightEnd = worldEndOverride
        } else {
            let computedEnd: CourtPoint
            if ballFlightKind == .SHOT || ballFlightKind == .ALLEY_OOP {
                let h = TripleShotWorldCoordinates.team(sourceX: nearestHoop.footX, sourceY: nearestHoop.footY,
                                                        lift: TripleShotWorldCoordinates.RIM_HEIGHT)
                computedEnd = CourtPoint(x: h.x + (end.x - nearestHoop.rimX) * 0.013,
                                         y: h.y - (end.y - nearestHoop.rimY) * 0.015,
                                         z: h.z)
            } else {
                let receiver = actors.kMinBy { a -> Float in
                    let held = heldBallSourceFor(actor: a)
                    return (held.x - end.x) * (held.x - end.x) + (held.y - end.y) * (held.y - end.y)
                }
                computedEnd = receiver.map {
                    gpuWorld.actorSocket(actor: worldActor(actor: $0),
                                         inFront: $0.facing != TripleShotPlayerRenderer.Facing.BACK)
                } ?? TripleShotWorldCoordinates.team(sourceX: end.x, sourceY: end.y, lift: 1.4)
            }
            premiumFlightEnd = computedEnd.copy(y: computedEnd.y + worldEndLiftM)
        }
        // Kotlin `ballAnimator = ValueAnimator.ofFloat(0f, 1f).apply { ...; start() }`: the apply block (including the
        // synchronous t = 0 update of start()) runs before the assignment, so ballAnimator is still null then.
        let animator = AValueAnimator.ofFloat(0, 1)
        animator.duration = durationMs
        animator.interpolator = ALinearInterpolator()
        animator.addUpdateListener { [self] animation in
            let t = animation.animatedValueFloat
            let sourceX = start.x + (end.x - start.x) * t
            let linearY = start.y + (end.y - start.y) * t
            let arc = 4 * t * (1 - t) * apexSource
            let lift: Float = gravityArc ? TeamShotPlanner.arcLiftM(t01: t, flightMs: durationMs) : arc * 0.014
            // A dunk's push: over the ring's opening first, then down through it (game/DunkPath).
            var across: Float = t
            var down: Float = t
            if dunkPush {
                let (pushAcross, pushDown) = DunkPath.push01(t01: t)
                across = pushAcross
                down = pushDown
            }
            premiumFlightBall = CourtPoint(
                x: premiumFlightStart.x + (premiumFlightEnd.x - premiumFlightStart.x) * across,
                y: premiumFlightStart.y + (premiumFlightEnd.y - premiumFlightStart.y) * down + lift,
                z: premiumFlightStart.z + (premiumFlightEnd.z - premiumFlightStart.z) * across)
            ballSourceX = sourceX
            ballSourceY = linearY - arc
            ballCameraFocusX = sourceX
            // Passes mostly follow their ground projection to avoid camera bobbing. Shots are
            // different: the viewer must actually see the ball rise. Blend part of the arc into
            // the camera focus so the frame lifts gently with the shot instead of letting the
            // ball or jumping shooter disappear out of the top edge.
            ballCameraFocusY = linearY - arc * cameraArcFollow01.coerceIn(0, 0.80)
            updateCamera()
            syncBallViewFromSource()
            onFrame?(t, APointF(ballSourceX, ballSourceY))
            invalidate()
        }
        // The Kotlin `object : AnimatorListenerAdapter() { private var cancelled = false ... }`.
        var cancelled = false
        animator.addListener(AAnimatorListenerAdapter(
            onEnd: { [self] _ in
                ballAnimator = nil
                if !cancelled { onEnd() }
            },
            onCancel: { _ in cancelled = true }
        ))
        animator.start()
        ballAnimator = animator
    }

    func setBallSource(sourceX: Float, sourceY: Float) {
        ballSourceX = sourceX
        ballSourceY = sourceY
        ballCameraFocusX = sourceX
        ballCameraFocusY = sourceY
        syncBallViewFromSource()
    }

    func syncBallViewFromSource() {
        if !ballVisible { return }
        let view = sourceToView(x: ballSourceX, y: ballSourceY)
        ballX = view.x
        ballY = view.y
    }

    func cancelBallAnimator() {
        ballAnimator?.cancel()
        ballAnimator = nil
    }

    // MARK: - Presentation (L4318-4395)

    /// Kotlin `leagueLabelColors = ownColor to rivalColor` (part 1 stores the Pair as `(first: Int, second: Int)?`).
    func setLeagueLabels(ownColor: Int, rivalColor: Int) {
        leagueLabelColors = (first: ownColor, second: rivalColor); invalidate()
    }

    func worldActor(actor: Actor) -> TripleShotWorldActor {
        let p = sourceToView(x: actor.x, y: actor.y)
        return TripleShotWorldActor(
            id: actor.id,
            position: TripleShotWorldCoordinates.team(sourceX: actor.x, sourceY: actor.y, lift: actor.liftM),
            state: rendererState(actor: actor, p: p),
            controlled: actor.controlled,
            team: actor.team == .HUMAN ? 1 : 2,
            label: leagueLabelColors != nil ? actor.profile.displayName : "",
            labelColor: leagueLabelColors.map { actor.team == .HUMAN ? $0.first : $0.second } ?? AColor.WHITE)
    }

    /// Body of the Kotlin `override fun onDraw(canvas: Canvas)` (L4328-4356); part 1's override forwards here
    /// (DESIGN 2.10). It draws nothing itself: it builds the world snapshot and presents it.
    func onDraw_impl(_ canvas: ACanvas) {
        super.onDraw(canvas)
        if width <= 0 || height <= 0 { return }
        let worldActors = actors.map { worldActor(actor: $0) }
        var worldBalls: [TripleShotWorldBall] = []
        worldBalls.reserveCapacity(1)
        let handler = currentBallHandler()
        if ballVisible {
            let actor = worldActors.first(where: { $0.id == handler?.id })
            let point: CourtPoint
            if ballInFlight {
                point = premiumFlightBall
            } else if looseBall {
                // Rebound physics in world metres (height included); the renderer draws its floor shadow.
                point = looseBallWorld()
                    ?? TripleShotWorldCoordinates.team(sourceX: ballSourceX, sourceY: ballSourceY, lift: ReboundPhysics.BALL_RADIUS)
            } else if let actor = actor {
                point = gpuWorld.actorSocket(actor: actor, inFront: actor.state.facing != TripleShotPlayerRenderer.Facing.BACK)
            } else {
                point = TripleShotWorldCoordinates.team(sourceX: ballSourceX, sourceY: ballSourceY, lift: 0.17)
            }
            worldBalls.append(TripleShotWorldBall(
                position: point,
                resource: currentBallSkinResId,
                owner: !ballInFlight && !looseBall ? handler?.id : nil,
                rotation: looseBall ? looseSpinDegrees() : 0,
                inFront: actor?.state.facing != TripleShotPlayerRenderer.Facing.BACK))
        }
        let hoops = [topHoop(), bottomHoop()].map {
            TripleShotWorldCoordinates.team(sourceX: $0.footX, sourceY: $0.footY, lift: TripleShotWorldCoordinates.RIM_HEIGHT)
        }
        let now = ASystem.nanoTime()
        let scoredAge: Float = (now - premiumScoredAt).toFloat() / 1e9
        // A basket's ball drops through the net (slowed by it) and on to the floor (game/NetReaction).
        let dropFallM: Float = premiumScoredPosition.y - ReboundPhysics.BALL_RADIUS
        let scoredDropDrawn = !ballVisible && scoredAge < NetReaction.ballDropS(fallM: dropFallM, entrySpeedMps: premiumScoredEntryMps)
        if scoredDropDrawn {
            let dropM = NetReaction.ballDropM(ageS: scoredAge, entrySpeedMps: premiumScoredEntryMps)
            worldBalls.append(TripleShotWorldBall(
                position: premiumScoredPosition.copy(y: premiumScoredPosition.y - dropM),
                resource: currentBallSkinResId,
                rotation: scoredAge * 240))
        }
        // The dead ball after a basket or a whistle stays in the picture until a player picks it up (review 7.2).
        if !ballVisible && !scoredDropDrawn, let it = deadBallWorld() {
            worldBalls.append(TripleShotWorldBall(position: CourtPoint(x: it.x, y: it.y, z: it.z), resource: currentBallSkinResId,
                                                  rotation: deadBallSpinDegrees()))
        }
        logBallDrawn(ball: worldBalls.first)
        // The net sound of a basket, once, as the net starts to swing.
        if premiumScoredAt != swishPlayedFor && scoredAge < 0.5 { swishPlayedFor = premiumScoredAt; playBallSwish() }
        present(scene: TripleShotWorldSnapshot(
            timeNanos: now,
            courtId: currentCourtStyleId,
            teamSize: teamSize,
            actors: worldActors,
            balls: worldBalls,
            hoops: hoops,
            atmosphere: courtAtmosphere,
            markers: alleyMarkers(worldActors: worldActors),
            nets: netClocks.map { $0.pose(nowNanos: now) },
            activeHoopIndex: framedHoopIndex()))
    }

    /**
     * The basket the 3D camera keeps in the frame: the one being attacked; during an inbound (and while a dead ball
     * waits for it) the one at the end where the ball is, so a throw-in under the far basket is not framed together
     * with the other end of the court.
     */
    func framedHoopIndex() -> Int {
        if let it = inbound { return it.spot.inbounder.z < 0 ? 0 : 1 }
        if possession == nil, let it = deadBallWorld() { return it.z < 0 ? 0 : 1 }
        return possession == Team.HUMAN ? 0 : 1
    }

    // `lastBallDrawnKey` (Kotlin declares it here) is a stored property in part 1.

    /** Evidence for review 7.2: every change of where the ball is drawn (a hand, the air, the floor, or nowhere). */
    func logBallDrawn(ball: TripleShotWorldBall?) {
        let key: String
        if ball == nil {
            key = "none"
        } else if let owner = ball?.owner {
            key = "hand:\(owner)"
        } else if ballInFlight {
            key = "flight"
        } else if looseBall {
            key = "loose"
        } else if !ballVisible && deadBall != nil {
            key = "deadBall"
        } else if !ballVisible {
            key = "netDrop"
        } else {
            key = "free"
        }
        if key == lastBallDrawnKey { return }
        lastBallDrawnKey = key
        let at = ball.map { "(\(fmt2(value: $0.position.x)),\(fmt2(value: $0.position.y)),\(fmt2(value: $0.position.z)))" } ?? "null"
        ALog.i("TRIPLE_BALL", "drawn=\(key) at=\(at) possession=\(possession?.name ?? "null") inbound=\(inbound?.phase.name ?? "null")")
    }

    // `premiumScoredAt`, `premiumScoredPosition`, `premiumScoredEntryMps`, `swishPlayedFor` and `netClocks` (Kotlin
    // declares them here) are stored properties in part 1.

    /** Milliseconds until the last basket's net has stopped moving (game/NetReaction); 0 when no net is moving. */
    func netSettleRemainingMs() -> Int64 {
        let now = ASystem.nanoTime()
        // Kotlin `netClocks.maxOf { it.basketRemainingMs(now) }` (two clocks, never empty).
        return netClocks.map { $0.basketRemainingMs(nowNanos: now) }.max() ?? 0
    }

    /** The loose ball turns as it travels (rolled distance / radius), so a rolling ball does not slide. */
    func looseSpinDegrees() -> Float {
        guard let path = loosePath else { return 0 }
        // One turning direction per rebound (the way it travels across the picture), so the spin never jumps.
        let sign: Float = path.restPosition.x < path.position(timeS: 0).x ? -1 : 1
        // Kotlin `rolled / BALL_RADIUS * 180f / Math.PI.toFloat() * sign`, left to right.
        return path.rolled(timeS: looseElapsedS()) / ReboundPhysics.BALL_RADIUS * 180 / Float(Double.pi) * sign
    }

    /**
     * The picture's motion: a back or front follow-through whose arm would point away from where the ball really flies
     * keeps the set picture (both arms up) instead (game/ShotForm, owner 2026-12-03). Presentation only.
     */
    func shownMotion(actor: Actor) -> TripleShotPlayerRenderer.Motion {
        if actor.motion != TripleShotPlayerRenderer.Motion.RELEASE { return actor.motion }
        let arm: Int
        switch TripleShotPlayerRenderer.Facing.allCases[actor.visual.facing] {
        case .BACK: arm = ShotForm.BACK_RELEASE_ARM
        case .FRONT: arm = ShotForm.FRONT_RELEASE_ARM
        case .SIDE: arm = 0
        }
        let (toX, toZ) = hoopVectorM(actor: actor)
        let (right, toward) = cameraDeltaM(dxM: toX, dzM: toZ)
        let diagonal = BasketballDiagonalArt.hasDiagonals(characterId: actor.characterId) && SpriteSet.NEW_SHOT_FORM
        return ShotForm.releasePictureFits(armSide: arm, rightM: right, towardM: toward, diagonalPictures: diagonal)
            ? actor.motion : TripleShotPlayerRenderer.Motion.SHOT_SET
    }

    func rendererState(actor: Actor, p: APointF) -> TripleShotPlayerRenderer.State {
        // Three-quarter pictures (owner 2026-12-03) follow the eight-view turn, except during a spin move.
        let sinceSpin = gameTime() &- actor.spinAt
        if sinceSpin >= 0 && sinceSpin <= 479 { return rendererState4(actor: actor, p: p) }
        return BasketballDiagonalArt.withView(state: rendererState4(actor: actor, p: p), view8: actor.visual.view8)
    }

    func rendererState4(actor: Actor, p: APointF) -> TripleShotPlayerRenderer.State {
        let pullBack: Float
        switch actor.motion {
        case .SHOT_LOW: pullBack = 0.08
        case .SHOT_MID: pullBack = 0.38
        case .SHOT_SET, .RELEASE: pullBack = 0.78
        default: pullBack = 0
        }
        // Kotlin passes pose after crossoverBehind and locomotionFrameIndex before movingFast; every argument is a plain
        // read (gameTime() has no side effects), so Swift's declaration order is used.
        let sinceSpin = gameTime() &- actor.spinAt
        let spinning = sinceSpin >= 0 && sinceSpin <= 479
        let facing: TripleShotPlayerRenderer.Facing
        if spinning {
            switch (sinceSpin / 120).toInt() {
            case 0, 2: facing = TripleShotPlayerRenderer.Facing.SIDE
            case 1: facing = TripleShotPlayerRenderer.Facing.FRONT
            default: facing = TripleShotPlayerRenderer.Facing.BACK
            }
        } else {
            facing = TripleShotPlayerRenderer.Facing.allCases[actor.visual.facing]
        }
        let mirrorX: Bool
        if spinning {
            mirrorX = (sinceSpin / 120 == 2) != (actor.spinSign < 0)
        } else if actor.controlled && actor.motion == TripleShotPlayerRenderer.Motion.STEAL &&
                    actor.visual.facing != TripleShotPlayerRenderer.Facing.SIDE.ordinal {
            // The person's front or back reach turns its reaching arm to the ball's side (game/StealReach).
            mirrorX = StealReach.mirrorToward(
                pictureSide: TripleShotHandSockets.stealReachSide(characterId: actor.characterId,
                                                                  facing: TripleShotPlayerRenderer.Facing.allCases[actor.visual.facing]),
                ballDx: stealReachBallDx)
        } else {
            mirrorX = actor.visual.mirror
        }
        return TripleShotPlayerRenderer.State(
            x: p.x,
            footY: p.y - actor.jumpPx,
            fineAim: 0,
            pullBack: pullBack,
            dribbleBouncePx: dp(v: actor.dribbleBounce),
            hotHand: false,
            style: actor.team == .HUMAN ? TripleShotPlayerRenderer.Style.HUMAN : TripleShotPlayerRenderer.Style.BOT,
            pose: gameTime() < actor.fallenUntil ? TripleShotPlayerRenderer.Pose.LOSER : TripleShotPlayerRenderer.Pose.NORMAL,
            shotStyle: TripleShotPlayerRenderer.ShotStyle.PRO,
            facing: facing,
            motion: shownMotion(actor: actor),
            dribblePhase01: actor.dribblePhase,
            dribbleHandSign: actor.dribbleHandSign,
            crossoverProgress: ((gameTime() &- actor.crossAt).toFloat() / Self.CROSSOVER_MS.toFloat()).coerceIn(0, 1),
            crossoverFrom: actor.crossFrom, crossoverBehind: actor.crossBehind,
            moving: actor.visual.moving && gameTime() >= actor.fallenUntil,
            movingFast: abs(actor.vx) + abs(actor.vy) > 11,
            locomotionFrameIndex: actor.visual.frameIndex,
            characterId: actor.characterId,
            mirrorX: mirrorX,
            actionFrameIndex: actor.motion == TripleShotPlayerRenderer.Motion.DUNK ? actor.dunkFrameIndex : -1,
            // Camera zoom belongs to the WORLD, not to the sprite. Coupling these values was the
            // reason the court became larger but the people became larger too, preserving the
            // "giants on a tiny court" look. Keep player screen scale essentially stable.
            visualScale: Self.PLAYER_SCREEN_SCALE,
            dribbleSpeedMps: actor.dribbleClock.speedMps
        )
    }

    // MARK: - Legacy virtual camera and transforms (L4397-4613)

    /**
     * Full-court game camera. The focus is the LIVE BALL, not only the current handler.
     * Because airborne/loose balls now live in source coordinates the court can pan and zoom
     * underneath a pass, shot or transition without visually detaching the ball from its path.
     */
    func updateCamera(force: Bool = false) {
        if width <= 0 || height <= 0 { return }

        let handler = currentBallHandler()
        let followLiveBall = ballVisible && (ballInFlight || looseBall)
        // A dead ball on the floor (after a basket or a whistle, until it is picked up) keeps the camera with it.
        // (Kotlin's local `followDeadBall`; renamed so it does not shadow the method followDeadBall(now:).)
        let followsDeadBall = handler == nil && !ballInFlight && deadBall != nil
        let sourceX: Float = followLiveBall || followsDeadBall ? ballCameraFocusX : handler?.x ?? Self.FULL_COURT_CENTER_X
        let sourceY: Float = followLiveBall || followsDeadBall ? ballCameraFocusY : handler?.y ?? Self.FULL_COURT_CENTER_Y
        let portrait = resources.configuration.orientation != AConfiguration.ORIENTATION_LANDSCAPE

        // Follow lateral movement, but keep enough central court around the play that a pass does
        // not cause seasick side-to-side hunting. Y is followed much more strongly because that is
        // the full-court travel direction between baskets.
        let lateralFollow: Float = portrait ? 0.88 : 0.68
        let targetX = Self.FULL_COURT_CENTER_X + (sourceX - Self.FULL_COURT_CENTER_X) * lateralFollow

        // Optical framing: anchoring the actor's FEET exactly at 50% screen height makes the whole
        // body live too high. Move the camera center a small amount toward the top baseline so the
        // predicted landing/feet point sits just below center. Keep it subtle -- this is the
        // requested sweet spot, not another large zoom/pan change.
        let offense = possession
        let opticalLiftSource: Float
        if portrait {
            opticalLiftSource = offense == .HUMAN ? 20 : 12
        } else {
            // Keep the controlled offense lower in frame so there is real headroom for a jump
            // shot. Opponent offense keeps a more neutral framing and only receives extra room
            // when an actual shot arc rises.
            opticalLiftSource = offense == .HUMAN ? 52 : 20
        }
        var targetY = sourceY - opticalLiftSource

        // Show only the relevant part of the oversized court. Landscape needs a much stronger
        // optical crop than portrait because its base fit otherwise exposes almost the whole court.
        // This is intentionally closer to an action-game camera than a TV broadcast camera.
        let halfCourtProgress: Float =
            (abs(sourceY - Self.FULL_COURT_CENTER_Y) / 285).coerceIn(0, 1)
        // These values are intentionally close. Even at mid-court we no longer show a TV-style
        // overview; the camera should show a useful local window and physically travel to the next
        // area of play. Near a basket it closes in further.
        let transitionZoom: Float = portrait ? 1.92 : 2.58
        /*
         * The photographed far/top basket is physically much smaller in the source perspective than
         * the near/bottom basket. A symmetric numeric zoom therefore makes the user's attacking rim
         * look toy-sized. Increase only the top-half settled zoom; player sprites remain screen-sized,
         * so the court/hoop grows without turning the players into giants.
         */
        let approachingTopHoop = sourceY < Self.FULL_COURT_CENTER_Y
        let settledZoom: Float
        if approachingTopHoop {
            settledZoom = portrait ? 3.55 : 5.15
        } else {
            settledZoom = portrait ? 2.48 : 3.38
        }
        let topHoopProximity: Float
        if approachingTopHoop {
            topHoopProximity = (1 - abs(sourceY - topHoop().footY) / 350).coerceIn(0, 1)
        } else {
            topHoopProximity = 0
        }
        // The far basket is optically tiny in the photograph. Ramp its perspective correction by
        // actual basket proximity, not only by distance from mid-court; otherwise a handler already
        // near the top arc still saw a toy-sized rim.
        let zoomProgress = approachingTopHoop ? kmax(halfCourtProgress, topHoopProximity) : halfCourtProgress
        var targetZoom = transitionZoom + (settledZoom - transitionZoom) * zoomProgress

        /*
         * Far/top basket framing. Portrait intentionally keeps the exact P15 behaviour.
         * Landscape uses two visual anchors so the photographed far rim cannot stay toy-sized while
         * the player sprites remain screen-sized: keep the rim high in frame and the handler's feet
         * lower in frame, then solve the required world scale from those two points.
         */
        if possession == .HUMAN && !followLiveBall && sourceY < Self.FULL_COURT_CENTER_Y + 70 {
            let hoop = topHoop()
            let baseScaleForFraming =
                kmax(width.toFloat() / Self.SOURCE_W, height.toFloat() / Self.SOURCE_H).coerceAtLeast(0.001)

            if portrait {
                // Preserve P15 portrait camera exactly; this patch is only for the far-hoop
                // proportion problem seen in LANDSCAPE.
                let topEdge = hoop.rimY - 105
                let trailingEdge = sourceY + 145
                let desiredSpan = (trailingEdge - topEdge).coerceAtLeast(255)
                let fitZoom: Float =
                    (height.toFloat() / (baseScaleForFraming * desiredSpan) * 0.90)
                        .coerceIn(1.72, 2.58)
                targetZoom = kmin(targetZoom, fitZoom)
                targetY = (topEdge + trailingEdge) * 0.5
            } else {
                /*
                 * LANDSCAPE ONLY. Solve framing instead of guessing a zoom constant.
                 * Rim target: 15% down from the top.
                 * Handler-feet target: 76% down from the top.
                 * As the handler approaches the hoop, this naturally enlarges the photographed
                 * basket while still leaving visible court behind the handler.
                 */
                let rimScreenY: Float = height.toFloat() * 0.15
                let handlerFeetScreenY: Float = height.toFloat() * 0.76
                let sourceAnchorSpan = (sourceY - hoop.rimY).coerceAtLeast(82)
                let screenAnchorSpan =
                    (handlerFeetScreenY - rimScreenY).coerceAtLeast(dp(v: 120))

                let solvedWorldScale = screenAnchorSpan / sourceAnchorSpan
                targetZoom =
                    (solvedWorldScale / baseScaleForFraming)
                        .coerceIn(2.72, 5.05)

                let solvedScale = baseScaleForFraming * targetZoom
                targetY =
                    hoop.rimY +
                    ((height.toFloat() * 0.5 - rimScreenY) / solvedScale.coerceAtLeast(0.001))
            }
        }

        if force || !cameraInitialized {
            cameraCenterX = targetX
            cameraCenterY = targetY
            cameraZoom = targetZoom
            cameraInitialized = true
            if followLiveBall { syncBallViewFromSource() }
            return
        }

        // More obvious than Playtest 2, while still easing rather than snapping. At ~31fps a long
        // transition visibly travels across the court in roughly 0.4-0.6s.
        let panEase: Float = followLiveBall ? 0.21 : 0.14
        let zoomEase: Float = 0.12
        cameraCenterX += (targetX - cameraCenterX) * panEase
        cameraCenterY += (targetY - cameraCenterY) * panEase
        cameraZoom += (targetZoom - cameraZoom) * zoomEase

        if followLiveBall { syncBallViewFromSource() }
    }

    /// Kotlin `private data class Transform` (L4537-4542).
    struct Transform: Hashable {
        var scaleX: Float
        var scaleY: Float
        var offsetX: Float
        var offsetY: Float

        init(scaleX: Float, scaleY: Float, offsetX: Float, offsetY: Float) {
            self.scaleX = scaleX
            self.scaleY = scaleY
            self.offsetX = offsetX
            self.offsetY = offsetY
        }

        /// Kotlin positional form `Transform(1f, 1f, 0f, 0f)`.
        init(_ scaleX: Float, _ scaleY: Float, _ offsetX: Float, _ offsetY: Float) {
            self.init(scaleX: scaleX, scaleY: scaleY, offsetX: offsetX, offsetY: offsetY)
        }
    }

    func transform() -> Transform {
        if width <= 0 || height <= 0 { return Transform(1, 1, 0, 0) }

        // Uniform scale is intentional: stretching X/Y independently changes perceived speed and
        // disconnects player positions from the photographed hoop geometry. The camera crops/pans
        // the oversized full court instead.
        let baseScale = kmax(width.toFloat() / Self.SOURCE_W, height.toFloat() / Self.SOURCE_H).coerceAtLeast(0.001)
        let scale = baseScale * cameraZoom.coerceIn(Self.CAMERA_MIN_ZOOM, Self.CAMERA_MAX_ZOOM)
        let halfVisibleW: Float = width.toFloat() * 0.5 / scale
        let halfVisibleH: Float = height.toFloat() * 0.5 / scale

        let minCx = halfVisibleW
        let maxCx = Self.SOURCE_W - halfVisibleW
        let minCy = halfVisibleH
        let maxCy = Self.SOURCE_H - halfVisibleH
        let cx = minCx <= maxCx ? cameraCenterX.coerceIn(minCx, maxCx) : Self.FULL_COURT_CENTER_X
        let cy = minCy <= maxCy ? cameraCenterY.coerceIn(minCy, maxCy) : Self.FULL_COURT_CENTER_Y

        return Transform(
            scaleX: scale,
            scaleY: scale,
            offsetX: width.toFloat() * 0.5 - cx * scale,
            offsetY: height.toFloat() * 0.5 - cy * scale
        )
    }

    func sourceToView(x: Float, y: Float) -> APointF {
        let t = transform()
        return APointF(t.offsetX + x * t.scaleX, t.offsetY + y * t.scaleY)
    }

    func viewToSource(x: Float, y: Float) -> APointF {
        let t = transform()
        return APointF(
            ((x - t.offsetX) / t.scaleX.coerceAtLeast(0.001)).coerceIn(0, Self.SOURCE_W),
            ((y - t.offsetY) / t.scaleY.coerceAtLeast(0.001)).coerceIn(0, Self.SOURCE_H)
        )
    }

    /** Players live on the whole court; the camera, not actor clamping, decides what is visible. */
    func playableMinX() -> Float { return Self.SOURCE_PLAY_MIN_X }

    func playableMaxX() -> Float { return Self.SOURCE_PLAY_MAX_X }

    func clampActorToPlayableArea(actor: Actor) {
        // The inbounder steps out of bounds to throw the ball in, and walks back in afterwards (InboundRules).
        if actor.id == returningInbounderId && (gameTime() >= returningInbounderUntil ||
            (playableMinX() <= actor.x && actor.x <= playableMaxX() &&
                Self.SOURCE_PLAY_MIN_Y <= actor.y && actor.y <= Self.SOURCE_PLAY_MAX_Y)) {
            returningInbounderId = nil
        }
        if actor.id == inbound?.inbounderId || actor.id == returningInbounderId {
            let outX = TeamCourtMetres.sourceX(metresDx: InboundRules.OUTSIDE_M + 0.3)
            let outY = TeamCourtMetres.sourceY(metresDz: InboundRules.OUTSIDE_M + 0.3)
            actor.x = actor.x.coerceIn(playableMinX() - outX, playableMaxX() + outX)
            actor.y = actor.y.coerceIn(Self.SOURCE_PLAY_MIN_Y - outY, Self.SOURCE_PLAY_MAX_Y + outY)
            return
        }
        actor.x = actor.x.coerceIn(playableMinX(), playableMaxX())
        actor.y = actor.y.coerceIn(Self.SOURCE_PLAY_MIN_Y, Self.SOURCE_PLAY_MAX_Y)
    }

    func viewPoint(actor: Actor) -> APointF { return sourceToView(x: actor.x, y: actor.y) }

    func distance(a: Actor, b: Actor) -> Float {
        return ksqrt(kpow(a.x - b.x, 2) + kpow((a.y - b.y) * 0.72, 2))
    }

    func distanceToHoop(a: Actor) -> Float {
        let hoop = attackingHoop(team: a.team)
        return ksqrt(kpow(a.x - hoop.footX, 2) + kpow(a.y - hoop.footY, 2))
    }

    func distanceView(a: APointF, b: APointF) -> Float {
        return ksqrt(kpow(a.x - b.x, 2) + kpow(a.y - b.y, 2))
    }

    func distancePointToSegment(p: APointF, a: APointF, b: APointF) -> Float {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let len2 = dx * dx + dy * dy
        if len2 <= 0.001 { return distanceView(a: p, b: a) }
        let t: Float = (((p.x - a.x) * dx + (p.y - a.y) * dy) / len2).coerceIn(0, 1)
        return distanceView(a: p, b: APointF(a.x + dx * t, a.y + dy * t))
    }

    // MARK: - Facing (L4615-4757)

    /**
     * The view of a run as the camera sees it (the court is drawn at an angle): the nearest of the four pictures, kept
     * until the run is clearly in another view's quarter, and the side picture mirrored for the left (game/SpriteFacing,
     * owner 2026-12-02: no sudden left / right / straight flips). Source x and y are not screen directions.
     */
    func facingForVelocity(actor: Actor, dx: Float, dy: Float) -> TripleShotPlayerRenderer.Facing {
        let (right, toward) = cameraDeltaM(dxM: TeamCourtMetres.metresX(sourceDx: dx), dzM: TeamCourtMetres.metresZ(sourceDy: dy))
        let view = SpriteFacing.nearestWithHysteresis(angleDeg: SpriteFacing.angleDeg(right: right, toward: toward),
                                                      current: spriteView(actor: actor))
        return applySpriteView(actor: actor, view: view)
    }

    /** The actor's facing and mirror as one of the four views. */
    func spriteView(actor: Actor) -> SpriteFacing.View {
        switch actor.facing {
        case .BACK: return SpriteFacing.View.AWAY
        case .FRONT: return SpriteFacing.View.TOWARD
        case .SIDE: return actor.mirror ? SpriteFacing.View.LEFT : SpriteFacing.View.RIGHT
        }
    }

    /** Sets the mirror for a side view and returns the facing to draw. */
    func applySpriteView(actor: Actor, view: SpriteFacing.View) -> TripleShotPlayerRenderer.Facing {
        switch view {
        case .AWAY: return .BACK
        case .TOWARD: return .FRONT
        default:
            actor.mirror = view == SpriteFacing.View.LEFT
            return .SIDE
        }
    }

    /**
     * Shots, dunks and alley-oops face the basket at the real angle as the camera sees it: the nearest of the four
     * pictures (owner 2026-12-02: "the throw is sometimes diagonal to the basket but they throw right, left or straight").
     */
    func shotFacing(actor: Actor) -> TripleShotPlayerRenderer.Facing {
        let (toX, toZ) = hoopVectorM(actor: actor)
        let (right, toward) = cameraDeltaM(dxM: toX, dzM: toZ)
        if khypot(right, toward) < Self.SHOT_FACING_MIN_M { return facingTowardAttackingHoop(actor: actor) }
        return applySpriteView(actor: actor, view: SpriteFacing.nearest(angleDeg: SpriteFacing.angleDeg(right: right, toward: toward)))
    }

    func facingTowardAttackingHoop(actor: Actor) -> TripleShotPlayerRenderer.Facing {
        /*
         * Team court has a fixed world orientation by design: humans always attack the TOP basket
         * and opponents always attack the BOTTOM basket. Do not infer facing from whether a player
         * happened to drift a few source pixels past the hoop foot -- that made a dribbler suddenly
         * turn around under the rim.
         */
        return actor.team == .HUMAN ? .BACK : .FRONT
    }

    func facingTowardPoint(
        actor: Actor,
        targetX: Float,
        targetY: Float
    ) -> TripleShotPlayerRenderer.Facing {
        let dx = targetX - actor.x
        let dy = targetY - actor.y
        if abs(dx) > abs(dy) * 0.92 {
            return .SIDE
        } else if dy < 0 {
            return .BACK
        } else {
            return .FRONT
        }
    }

    func facingTowardActor(actor: Actor, target: Actor) -> TripleShotPlayerRenderer.Facing {
        return facingTowardPoint(actor: actor, targetX: target.x, targetY: target.y)
    }

    /**
     * The current runtime pack has FRONT/BACK standing art but no true SIDE idle/defensive stance.
     * Returning SIDE during tiny lateral shuffles therefore renders as the back-standing frame and
     * looks like the player suddenly turned away from the ball. Keep idle orientation vertical and
     * hysteretic; explicit steal/block/shot actions still use facingTowardPoint() and therefore get
     * the real SIDE action sprite when the geometry calls for it.
     */
    func stableIdleFacingTowardPoint(
        actor: Actor,
        targetX: Float,
        targetY: Float
    ) -> TripleShotPlayerRenderer.Facing {
        let dy = targetY - actor.y
        if abs(dy) <= Self.IDLE_FACING_VERTICAL_DEADBAND_SOURCE {
            switch actor.facing {
            case .FRONT: return .FRONT
            case .BACK: return .BACK
            case .SIDE: return actor.team == .HUMAN ? .BACK : .FRONT
            }
        }
        return dy < 0 ? .BACK : .FRONT
    }

    /** Basketball-facing is intent-aware, not just the direction of the last tiny movement. */
    func refreshLiveFacing(now: Int64) {
        for actor in actors {
            // Do not rotate a sprite out from underneath a committed action pose. For normal
            // dribble/walk/idle states, however, facing is refreshed every frame so a defender who
            // has already arrived beside the handler still turns toward the live ball.
            // After a shot the shooter keeps facing the basket he shot at for a moment (game/ShotFollowThrough).
            let followThrough = followingThrough(actor: actor, now: now)
            // In the shot and its follow-through: the facing he had toward the basket as the shot began.
            let shotStart = followThrough || actor.shot != nil ? shotStartFacing[actor.id] : nil
            if followThrough { actor.facing = shotStart?.first ?? shotFacing(actor: actor) }
            let committed: Bool
            switch actor.motion {
            case .STEAL, .BLOCK, .REBOUND, .DUNK, .SHOT_LOW, .SHOT_MID, .SHOT_SET, .RELEASE: committed = true
            default: committed = followThrough
            }
            if !committed {
                actor.facing = basketballFacing(actor: actor, moveDx: actor.vx, moveDy: actor.vy)
            }
            // A blocker keeps the view he took off with until he lands, whatever else turned him (game/BlockFacing).
            if actor.motion == TripleShotPlayerRenderer.Motion.BLOCK,
               let it = actor.blockFacing.view(nowMs: now, jumpStartedMs: actor.jumpStarted) {
                actor.facing = applySpriteView(actor: actor, view: it)
            }
            let shooting = actor.motion == TripleShotPlayerRenderer.Motion.SHOT_LOW ||
                actor.motion == TripleShotPlayerRenderer.Motion.SHOT_MID ||
                actor.motion == TripleShotPlayerRenderer.Motion.SHOT_SET ||
                actor.motion == TripleShotPlayerRenderer.Motion.RELEASE
            // The real direction the player looks (eight views, owner 2026-12-03): a shooter and the ball handler at
            // the basket, a defender of the handler at the handler; anyone else by the run.
            let handler: Actor? = shooting || committed ? nil : currentBallHandler()
            // A defender looks where game/DefenderFacing turns him: his own man, the basket while a shot is up, the loose ball.
            let defenseAim: (first: Float, second: Float)? = shooting || committed || actor.hasBall ? nil : teamDefenseTarget(actor: actor)
            let inboundAim = inboundAimDeg(actor: actor)
            let aim: Float
            if let inboundAim = inboundAim {
                aim = inboundAim
            } else if followThrough || shooting || actor.hasBall {
                aim = ShotFollowThrough.aimDeg(startAimDeg: shotStart?.second ?? Float.nan, liveAimDeg: shotAimDeg(actor: actor),
                                               inShotOrHold: shotStart != nil && (followThrough || shooting))
            } else if let defenseAim = defenseAim,
                      khypot(defenseAim.first, defenseAim.second) >= DefenderFacing.MIN_DISTANCE_M {
                aim = SpriteFacing.angleDeg(right: defenseAim.first, toward: defenseAim.second)
            } else if let handler = handler, handler.team != actor.team {
                aim = aimTowardDeg(actor: actor, targetX: handler.x, targetY: handler.y)
            } else {
                aim = Float.nan
            }
            actor.visual.update(now: now, nextX: actor.x, nextY: actor.y, wantedFacing: actor.facing.ordinal,
                                sideFacing: TripleShotPlayerRenderer.Facing.SIDE.ordinal, wantedMirror: actor.mirror,
                                committedAction: committed, aimAngleDeg: aim,
                                diagonals: BasketballDiagonalArt.hasDiagonals(characterId: actor.characterId))
            // Evidence for the follow-through: every view a shooter shows from his shot until shortly after the hold.
            if let logUntil = facingLogUntil[actor.id] {
                if now < logUntil && followThroughLoggedView[actor.id] != actor.visual.view8 {
                    followThroughLoggedView[actor.id] = actor.visual.view8
                    let until = followThroughUntil[actor.id] ?? 0
                    ALog.i("TRIPLE_FACING", "shooter actor=\(actor.id) " +
                        (logUntil == Int64.max ? "inShot" : "msAfterHoldEnd=\(now - until)") +
                        " holding=\(followThrough) view=\(actor.visual.view8.name) motion=\(actor.motion.name)")
                }
            }
        }
    }

    // `followThroughLoggedView` and `facingLogUntil` (Kotlin declares them here) are stored properties in part 1.

    /**
     * The view of a defender (the team without the ball): his matchup, or the ball handler when he has none; the
     * basket being shot at while a shot or an alley-oop is in the air; the ball while it is loose. Null for the team
     * with the ball and when nobody has it yet.
     */
    func teamDefenseView(actor: Actor) -> SpriteFacing.View? {
        guard let target = teamDefenseTarget(actor: actor) else { return nil }
        let right = target.first, towardCamera = target.second
        return DefenderFacing.view(rightM: right, towardM: towardCamera, current: spriteView(actor: actor))
    }

    /** What [teamDefenseView] faces, as the camera sees it (right, toward, metres), or null. */
    func teamDefenseTarget(actor: Actor) -> (first: Float, second: Float)? {
        guard let offense = possession else { return nil }
        if actor.team == offense { return nil }
        let phase: DefenderFacing.Phase
        if looseBall {
            phase = DefenderFacing.Phase.LOOSE_BALL
        } else if ballInFlight && (ballFlightKind == BallFlightKind.SHOT || ballFlightKind == BallFlightKind.ALLEY_OOP) {
            phase = DefenderFacing.Phase.SHOT_UP
        } else {
            phase = DefenderFacing.Phase.GUARDING
        }
        let assigned = actors.first(where: { $0.id == defensiveAssignments[actor.id] && $0.team == offense })
        let man: Actor? = assigned ?? currentBallHandler().flatMap { $0.team == offense ? $0 : nil }
        if man == nil && phase == DefenderFacing.Phase.GUARDING { return nil }
        let hoop = attackingHoop(team: offense)
        func toward(_ x: Float, _ y: Float) -> (first: Float, second: Float) {
            return cameraDeltaM(dxM: TeamCourtMetres.metresX(sourceDx: x - actor.x),
                                dzM: TeamCourtMetres.metresZ(sourceDy: y - actor.y))
        }
        let manDelta: (first: Float, second: Float) = man.map { toward($0.x, $0.y) } ?? (first: 0, second: 0)
        return DefenderFacing.target(phase: phase, man: manDelta, basket: toward(hoop.footX, hoop.footY),
                                     ball: toward(ballSourceX, ballSourceY))
    }

    func basketballFacing(actor: Actor, moveDx: Float, moveDy: Float) -> TripleShotPlayerRenderer.Facing {
        /*
         * Until true run/dribble sheets exist, orientation should communicate basketball intent, not
         * every one-pixel steering correction. That avoids FRONT/BACK tremor while players slowly
         * adjust spacing.
         */
        if actor.hasBall {
            return facingTowardAttackingHoop(actor: actor)
        }

        // A defender faces his own man at the real angle, the basket while a shot is up, the loose ball while it is
        // fought for (owner 2026-12-03; game/DefenderFacing).
        if let view = teamDefenseView(actor: actor) { return applySpriteView(actor: actor, view: view) }

        let handler = currentBallHandler()
        let now = gameTime()

        // A screener approaches the ball action looking at it, not alternating with velocity.
        if actor.screenTargetId != nil, let handler = handler, handler.team == actor.team {
            return stableIdleFacingTowardPoint(actor: actor, targetX: handler.x, targetY: handler.y)
        }

        // Cuts/rebounds are committed travel actions; movement direction may intentionally dominate.
        let committedTravel =
            actor.cutUntil > now ||
            actor.motion == TripleShotPlayerRenderer.Motion.REBOUND

        if !committedTravel {
            // Every defender near live half-court play should read the ball-handler, even after they
            // have stopped moving. Turning away from the player with the ball is never the neutral
            // defensive pose.
            if let handler = handler, handler.team != actor.team {
                return stableIdleFacingTowardPoint(actor: actor, targetX: handler.x, targetY: handler.y)
            }

            if ballVisible && (ballInFlight || looseBall) {
                let actorView = sourceToView(x: actor.x, y: actor.y)
                let liveBallView = sourceToView(x: ballSourceX, y: ballSourceY)
                if distanceView(a: actorView, b: liveBallView) <= dp(v: Self.BALL_FACING_PROXIMITY_DP) {
                    return stableIdleFacingTowardPoint(actor: actor, targetX: ballSourceX, targetY: ballSourceY)
                }
            }

            // Ordinary off-ball offense always presents body/hands to the passer. Previously the
            // same player could face the handler while idle, then flip away for one tiny spacing
            // step, then face back again -- the visible "shaking" reported in testing.
            if let handler = handler, handler.team == actor.team, handler.id != actor.id {
                return stableIdleFacingTowardPoint(actor: actor, targetX: handler.x, targetY: handler.y)
            }
        }

        if abs(moveDx) + abs(moveDy) < Self.FACING_MOVEMENT_EPSILON_SOURCE {
            return actor.facing
        }
        return facingForVelocity(actor: actor, dx: moveDx, dy: moveDy)
    }

    /// Kotlin `private fun dp(v: Float) = v * resources.displayMetrics.density` (px, DESIGN 2.5; the density is the
    /// constant UIScreen scale).
    func dp(v: Float) -> Float { return v * AResources.density }

    /// Unlabelled form: inside this class the member `dp(v:)` shadows AndroidKit's global `dp(_:)`, so callers that
    /// write the AndroidKit form still resolve (same value).
    func dp(_ v: Float) -> Float { return dp(v: v) }

    // MARK: - Companion object (L4759-4863)

    /*
     * 170ms: short enough that the jump follows the press closely (owner, 2026-11-30), while swipe detection
     * uses Android's scaledTouchSlop and therefore cancels this timer as soon as movement is
     * unambiguous.
     */
    static let SHOT_HOLD_DELAY_MS: Int64 = 170

    // ~31fps keeps the dynamic ball/dribble readable without running six-player AI at 60Hz.
    static let TEAM_FRAME_MS: Int64 = 32

    /** Length of a crossover / behind-the-back bounce from one hand to the other. */
    static let CROSSOVER_MS: Int64 = 420
    /** Two hands on the ball at the waist (the low shot-gather picture): the hold after an ended dribble. */
    static let PICKED_UP_HOLD_MOTION = TripleShotPlayerRenderer.Motion.SHOT_LOW
    static let TEAM_DRIBBLE_AMPLITUDE_DP: Float = 46

    // Independent AI heartbeats/cooldowns. Team possessions are deliberately readable, not
    // arcade-fast; open-rim exceptions are handled explicitly in the decision loop.
    static let TEAM_BALL_HANDLER_DECISION_MS: Int64 = 360
    static let TEAM_STEAL_RETRY_MS: Int64 = 980
    static let TEAM_SCREEN_COOLDOWN_MS: Int64 = 2200
    static let TEAM_EARLY_ACTION_GRACE_MS: Int64 = 850
    static let TEAM_OFF_BALL_SETUP_GRACE_MS: Int64 = 700
    static let TEAM_MIN_FAST_FINISH_MS: Int64 = 1800
    static let TEAM_MIN_NORMAL_SHOT_MS: Int64 = 2400
    static let TEAM_MIN_PASS_HOLD_MS: Int64 = 760
    static let TEAM_MIN_DRIVE_HOLD_MS: Int64 = 980
    static let TEAM_STUCK_HANDLER_MS: Int64 = 2700
    static let TEAM_REBOUND_PUTBACK_WINDOW_MS: Int64 = 1150
    static let TEAM_FORCED_BALL_MOVEMENT_MS: Int64 = 1850
    static let TEAM_ABSOLUTE_STALL_MS: Int64 = 3000
    static let TEAM_PRESSURE_TIGHTEN_START_MS: Int64 = 1400
    static let TEAM_PRESSURE_TIGHTEN_FULL_MS: Int64 = 3600
    // The stationary double-team trigger (4200 ms on TOUGH) lives in game/DefenseTuning.kt.
    static let TEAM_STEAL_PATIENCE_MS: Int64 = 900
    static let STATIONARY_HANDLER_SOURCE_EPS: Float = 1.25
    static let HUMAN_STEAL_REACH_DP: Float = 82
    static let AI_STEAL_BASE_REACH_DP: Float = 54
    static let AI_STEAL_MAX_REACH_DP: Float = 76
    static let STEAL_TRANSFER_DELAY_MS: Int64 = 150

    // Calibrated against triple_shot_court_sunset_pulse_landscape.webp (1672 x 941).
    // The playable team courts are TripleShotCourtCatalog.teamCourtIds; the four magical courts of
    // 2026-12-02 share this Phoenix Beach layout (SUNSET_GEOMETRY).
    static let FULL_COURT_STYLE_ID = TripleShotCourtCatalog.TEAM_DEFAULT_ID
    static let SOURCE_W: Float = 1672
    static let SOURCE_H: Float = 941
    static let FULL_COURT_CENTER_X: Float = SOURCE_W * 0.5
    static let FULL_COURT_CENTER_Y: Float = SOURCE_H * 0.5

    static let SUNSET_GEOMETRY = CourtGeometryProfile(
        top: HoopGeometry(rimX: 834, rimY: 210, footX: 834, footY: 304),
        bottom: HoopGeometry(rimX: 834, rimY: 620, footX: 834, footY: 758),
        nearHoopLayerY: 715
    )

    static let SOURCE_PLAY_MIN_X: Float = 309
    static let SOURCE_PLAY_MAX_X: Float = 1359
    static let SOURCE_PLAY_MIN_Y: Float = 255
    static let SOURCE_PLAY_MAX_Y: Float = 805
    /** A computer player this close to the basket (floor metres) finishes at the rim. */
    static let AI_CLOSE_FINISH_M: Float = 2.6
    /** A computer ball handler out of shooting range attacks the basket after this long in the possession. */
    static let AI_OUT_OF_RANGE_DRIVE_MS: Int64 = 5000

    static let CAMERA_MIN_ZOOM: Float = 1.0
    static let CAMERA_MAX_ZOOM: Float = 5.25
    static let QUESTION_CAMERA_ZOOM: Float = 2.15
    static let PLAYER_SCREEN_SCALE: Float = 1.0
    // Collision dimensions are now character-aware lower-body half-width/depth values.
    static let COLLISION_PUSH_FRACTION: Float = 0.96
    static let FOOT_COLLISION_BAND_DP: Float = 24
    static let FOOT_COLLISION_PUSH_FRACTION: Float = 1.0
    static let BALL_FACING_PROXIMITY_DP: Float = 280
    static let FACING_MOVEMENT_EPSILON_SOURCE: Float = 0.55
    static let IDLE_FACING_VERTICAL_DEADBAND_SOURCE: Float = 18
    /** A knocked-away (blocked) ball pops up this fast (m/s). */
    static let KNOCKED_BALL_POP_MPS: Float = 1.2
    static let REBOUND_SEED_SALT: Int64 = 0x5EB0D0

    /** Sprite/jump conversion used by the 3D world: one dp of the old 2D renderer is 0.012 m. */
    static let WORLD_METRES_PER_DP: Float = 0.012
    static let SHOT_CLOCK_MS: Int64 = 24_000
    /** Inbound walking speeds (shares of full speed): the inbounder, the receiver, everybody else. */
    static let INBOUND_WALK_SCALE: Float = 0.72
    static let INBOUND_RECEIVER_SCALE: Float = 0.86
    static let INBOUND_OTHERS_SCALE: Float = 0.74
    /** A defender guarding during an inbound (InboundDefense) moves as an off-ball defender does, and stops this near his spot. */
    static let INBOUND_GUARD_SCALE: Float = 0.9
    static let INBOUND_GUARD_AT_M: Float = 0.3
    /** During an inbound the other players go no further than this up the court from the throw-in (floor metres). */
    static let INBOUND_OTHERS_REACH_M: Float = 9
    /** After the catch the inbounder may still stand outside the lines this long while he steps back in. */
    static let INBOUNDER_RETURN_MS: Int64 = 1500
    /**
     * At the top of a dunk the ball in the hand is this far in front of / above the middle of the rim: the whole ball
     * above the rim, so it comes down through the ring instead of up into it (game/DunkPath, owner 2026-12-02).
     */
    static let DUNK_HAND_IN_FRONT_M: Float = DunkPath.HAND_IN_FRONT_M
    static let DUNK_HAND_ABOVE_RIM_M: Float = DunkPath.HAND_ABOVE_RIM_M
    /** A dunk jump rises 0.55-1.25 m (about 0.67-1.0 s in the air). */
    static let DUNK_MIN_LIFT_M: Float = 0.55
    static let DUNK_MAX_LIFT_M: Float = 1.25
    /** The alley-oop catcher glides the last metre to the rim on the way up. */
    static let ALLEY_OOP_GLIDE_M: Float = 1.0
    /** Closer to the basket than this (floor metres) a shot keeps the team's straight facing. */
    static let SHOT_FACING_MIN_M: Float = 0.6
    /** A drawn player's body for pass taps: feet to head, and half a shoulder width (metres; drawn size, game/PlayerSize). */
    static let BODY_HEIGHT_M: Float = 1.85 * PlayerSize.WORLD_SCALE
    static let BODY_HALF_WIDTH_M: Float = 0.30 * PlayerSize.WORLD_SCALE
    /** The person's knees bend this long before an alley-oop jump leaves the floor. */
    static let HUMAN_LOB_GATHER_MS: Int64 = 60
    /** A pass that misses the receiver's hands carries on this fast along its line (floor metres per second). */
    static let MISSED_PASS_CARRY_MPS: Float = 3.5
    /** A lob to the person is thrown only inside this distance from the rim (floor metres), so it can arrive in time. */
    static let HUMAN_CUT_LOB_MAX_M: Float = 5.2
    /** Extra time a lob to the person leaves for pressing the jump. */
    static let HUMAN_LOB_REACTION_MS: Int64 = 250
    /** Off-ball set plays start once the ball handler is this close to the basket (floor metres): the front court. */
    static let OFF_BALL_FRONT_COURT_M: Float = 10.5
    /** A catch shot (TeamOffBallRules.catchShot) waits this long for the catch to settle ... */
    static let CATCH_SHOT_SETTLE_MS: Int64 = 300
    /** ... and is only a catch shot this soon after the catch. */
    static let CATCH_SHOT_WINDOW_MS: Int64 = 1600
    /** How often a computer player takes the catch shot that fits (otherwise the possession plays on). */
    static let CATCH_SHOT_TAKE_CHANCE: Float = 0.85
    /** A lob nobody went up for is still caught on the floor by a person this close to where it comes down. */
    static let LOB_FLOOR_CATCH_M: Float = 1.6
    /** A pass to the person running leads them by this share of their run during the flight. */
    static let PERSON_PASS_LEAD_SHARE: Float = 0.5
    static let PERSON_PASS_MAX_LEAD_M: Float = 1.0
    /** A pass lane with no defender within this many floor metres of the ball's path is fully safe. */
    static let GIVE_AND_GO_SAFE_LANE_M: Float = 1.5
}

/// Kotlin `Sequence<Float>.minOrNull()`: nil when empty, else a fold with `minOf` (Math.min, NaN-propagating).
private func teamCourtPart2MinOrNull(_ values: [Float]) -> Float? {
    guard var minimum = values.first else { return nil }
    for value in values.dropFirst() { minimum = kmin(minimum, value) }
    return minimum
}
