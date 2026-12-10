import Foundation

// Port of game/GiveAndGoRules.kt (Android fea74ed, new in 90221c6; 51d6a7f, cac5bf8, fc99fd6), statement by statement.
// Kotlin `object`s are Swift enums with static members; the Kotlin parameter names are the labels (DESIGN 2.1), and
// every function also has its Kotlin positional call form. `enum class` = `String, KotlinEnum` enums; `data class`
// = a struct with the Kotlin defaults and a data-class `copy(...)`; `Long` is `Int64`.
// Numbers: Float maths in the Kotlin operation order.

/**
 * Give and go ("תן ולך", owner, 2026-12-02): a double tap on a teammate passes to him while the person keeps
 * playing their own player - "the only chance I have to pass the ball without the control being passed ... so I can
 * pass the ball and go to the corner, for example, to try and get a free shot". The computer teammate with the ball
 * reads the person's run:
 * - the person cuts to the basket and is open: the lob (jump in time for the alley-oop; otherwise it is caught near
 *   the basket);
 * - the person goes somewhere else (a corner, a wing, the top, the free-throw line) and is open there: a normal pass;
 * - in 3x3 a third teammate who is clearly more open may get the ball instead (the computer players move it between
 *   themselves and look for the person first whenever the person is open);
 * - the person is covered everywhere: keep the ball, dribble and wait, or shoot a good shot - never a blind pass into a
 *   defender.
 */
enum GiveAndGoRules {
    /**
     * Who the person controls while a computer teammate has the ball (decided 2026-12-02, the owner left it open):
     * true = the person keeps their own player until the ball comes back to them, a shot goes up or the possession
     * ends; false = control jumps to whoever catches the ball after the first pass.
     */
    static let PERSON_KEEPS_OWN_PLAYER = true

    /** A receiver whose nearest defender is at least this far (floor metres) is open for a pass. */
    static let OPEN_M: Float = 2.0
    /** ... and the pass lane must be at least this safe (0..1). */
    static let LANE_OK: Float = 0.45
    /** A third teammate this much more open (floor metres) than the person is "clearly more open". */
    static let CLEARLY_MORE_OPEN_M: Float = 1.2
    /** How often the ball goes to a clearly more open third teammate although the person is open too. */
    static let MATE_INSTEAD_CHANCE: Float = 0.5
    /** The catch and a look before any decision. */
    static let MIN_HOLD_MS: Int64 = 350
    /** A computer teammate keeps a ball from the other computer teammate at least this long (no ping-pong). */
    static let MATE_MIN_HOLD_MS: Int64 = 800
    /** The person gets this long (from the give and go) to get open before a holder settles for his own jump shot. */
    static let JUMPER_AFTER_MS: Int64 = 2400
    /** A person still running faster than this (m/s) is on the way somewhere: the pass waits for the arrival. */
    static let PASS_MAX_SPEED_MPS: Float = 2.4
    /**
     * A lob goes over a guard who is level with the cutter or behind him; only a guard more than this much nearer the
     * rim (floor metres) - between the cutter and the basket - takes it away (unless he is far enough not to matter).
     */
    static let LOB_GUARD_AHEAD_M: Float = 0.5
    /** ... and only when he is this close to the cutter (floor metres): a guard a step or more away is lobbed over. */
    static let LOB_GUARD_TIGHT_M: Float = 0.95
    /**
     * A pass from a computer teammate reaches the person's hands even when the person changed direction while it was in
     * the air: the person steps this far (floor metres) to a ball that arrives off their hands.
     */
    static let PERSON_CATCH_STEP_M: Float = 0.6

    enum Action: String, KotlinEnum {
        case LOB_TO_PERSON
        case PASS_TO_PERSON
        case PASS_TO_MATE
        case SHOOT
        case HOLD
    }

    /** The holder's own shot right now, by the existing computer shot rules. */
    enum OwnShot: String, KotlinEnum {
        case NONE
        case JUMPER
        case RIM
    }

    /**
     * One possible receiver. [openM]: floor metres to his nearest defender. [laneSafety]: 0 (a defender on the line)
     * .. 1. [speedMps]: how fast he is running. [cuttingToRim]: running hard at the basket, close enough for a lob.
     * [rimOpen]: no defender between him and the rim who could take or bother the lob.
     */
    struct Receiver: Hashable {
        var openM: Float
        var laneSafety: Float
        var speedMps: Float
        var cuttingToRim: Bool
        var rimOpen: Bool

        init(openM: Float, laneSafety: Float, speedMps: Float = 0, cuttingToRim: Bool = false, rimOpen: Bool = false) {
            self.openM = openM
            self.laneSafety = laneSafety
            self.speedMps = speedMps
            self.cuttingToRim = cuttingToRim
            self.rimOpen = rimOpen
        }

        /// Kotlin data-class `copy(...)`: every property not given keeps its current value.
        func copy(openM: Float? = nil, laneSafety: Float? = nil, speedMps: Float? = nil, cuttingToRim: Bool? = nil,
                  rimOpen: Bool? = nil) -> Receiver {
            return Receiver(
                openM: openM ?? self.openM,
                laneSafety: laneSafety ?? self.laneSafety,
                speedMps: speedMps ?? self.speedMps,
                cuttingToRim: cuttingToRim ?? self.cuttingToRim,
                rimOpen: rimOpen ?? self.rimOpen
            )
        }
    }

    /**
     * What the holder sees: the [person], the third teammate ([mate], null in 2x2), how long he has held the ball
     * ([heldMs]) and how long ago the person gave it away ([sinceGiveMs]), his own shot, the shot clock and whether
     * a lob can be thrown now ([canLob]: none in the air, not just tried). [fromMate]: the holder caught it from the
     * third teammate (not from the person).
     */
    struct Read: Hashable {
        var person: Receiver
        var mate: Receiver?
        var heldMs: Int64
        var sinceGiveMs: Int64
        var ownShot: OwnShot
        var clockSecondsLeft: Float?
        var canLob: Bool
        var fromMate: Bool

        init(person: Receiver, mate: Receiver?, heldMs: Int64, sinceGiveMs: Int64, ownShot: OwnShot,
             clockSecondsLeft: Float?, canLob: Bool = true, fromMate: Bool = false) {
            self.person = person
            self.mate = mate
            self.heldMs = heldMs
            self.sinceGiveMs = sinceGiveMs
            self.ownShot = ownShot
            self.clockSecondsLeft = clockSecondsLeft
            self.canLob = canLob
            self.fromMate = fromMate
        }

        /// Kotlin positional constructor form `Read(person, mate, heldMs, sinceGiveMs, ownShot, clock, canLob, fromMate)`.
        init(_ person: Receiver, _ mate: Receiver?, _ heldMs: Int64, _ sinceGiveMs: Int64, _ ownShot: OwnShot,
             _ clockSecondsLeft: Float?, _ canLob: Bool = true, _ fromMate: Bool = false) {
            self.init(person: person, mate: mate, heldMs: heldMs, sinceGiveMs: sinceGiveMs, ownShot: ownShot,
                      clockSecondsLeft: clockSecondsLeft, canLob: canLob, fromMate: fromMate)
        }
    }

    static func isOpen(r: Receiver) -> Bool { return r.openM >= OPEN_M && r.laneSafety >= LANE_OK }

    /** The person cutting to the basket ahead of their guard: the lob. */
    static func openForLob(r: Receiver) -> Bool { return r.cuttingToRim && r.rimOpen }

    /**
     * The lob is on when no guard bothers the rim ([rimFree], the existing dunk contest rule), when the cutter's guard
     * is not between him and the basket ([guardToRimM] and [cutterToRimM] are floor metres to the rim), or when that
     * guard is a step or more away from the cutter ([guardGapM]).
     */
    static func lobOpen(rimFree: Bool, guardToRimM: Float, cutterToRimM: Float, guardGapM: Float = 0) -> Bool {
        return rimFree || guardToRimM >= cutterToRimM - LOB_GUARD_AHEAD_M || guardGapM > LOB_GUARD_TIGHT_M
    }

    /** How far from the person's hands a computer teammate's pass really is, after the person's step to it. */
    static func personMissM(missM: Float) -> Float { return (missM - PERSON_CATCH_STEP_M).coerceAtLeast(0) }

    /** The person is open where they are (not still sprinting there): a normal pass. */
    static func openForPass(r: Receiver) -> Bool {
        return !r.cuttingToRim && isOpen(r: r) && r.speedMps <= PASS_MAX_SPEED_MPS
    }

    /** [random01] is uniform in 0..1 (whether a clearly more open third teammate gets it instead). */
    static func decide(read: Read, random01: Float) -> Action {
        if let clockSecondsLeft = read.clockSecondsLeft, clockSecondsLeft <= AiShotPolicy.LAST_SECONDS {
            return Action.SHOOT
        }
        if read.heldMs < MIN_HOLD_MS { return Action.HOLD }
        let person = read.person
        if read.canLob && openForLob(r: person) { return Action.LOB_TO_PERSON }
        let mate = read.mate
        var mateOpen = false
        if let m = mate { mateOpen = isOpen(r: m) && (!read.fromMate || read.heldMs >= MATE_MIN_HOLD_MS) }
        var mateClearlyMoreOpen = false
        if mateOpen, let m = mate { mateClearlyMoreOpen = m.openM >= person.openM + CLEARLY_MORE_OPEN_M }
        if openForPass(r: person) {
            return mateClearlyMoreOpen && random01 < MATE_INSTEAD_CHANCE ? Action.PASS_TO_MATE : Action.PASS_TO_PERSON
        }
        // The person is covered (or still on the way): a free finish at the rim at once, a jumper only after the
        // person had time to get open, otherwise the open third teammate, otherwise keep the ball and wait.
        if read.ownShot == OwnShot.RIM { return Action.SHOOT }
        if read.ownShot == OwnShot.JUMPER && read.sinceGiveMs >= JUMPER_AFTER_MS { return Action.SHOOT }
        if mateClearlyMoreOpen { return Action.PASS_TO_MATE }
        return Action.HOLD
    }

    /// Kotlin positional call forms.
    static func isOpen(_ r: Receiver) -> Bool { return isOpen(r: r) }
    static func openForLob(_ r: Receiver) -> Bool { return openForLob(r: r) }
    static func lobOpen(_ rimFree: Bool, _ guardToRimM: Float, _ cutterToRimM: Float, _ guardGapM: Float = 0) -> Bool {
        return lobOpen(rimFree: rimFree, guardToRimM: guardToRimM, cutterToRimM: cutterToRimM, guardGapM: guardGapM)
    }
    static func personMissM(_ missM: Float) -> Float { return personMissM(missM: missM) }
    static func openForPass(_ r: Receiver) -> Bool { return openForPass(r: r) }
    static func decide(_ read: Read, _ random01: Float) -> Action { return decide(read: read, random01: random01) }
}
