import Foundation

// Port of view/BasketballAudio.kt (Android 69f01a4), statement by statement (spec 07 §3.7, §4.10, §8 item 15).
// Android a3f8ec2 (rebounds and basket sounds): five streams; the net swish, rim and backboard sounds are loaded from
// basket_net_swish / basket_rim / basket_backboard (CC0 .ogg on Android, .caf here); `contact(kind, strength01)` plays
// a ball contact at the moment it happens (the swish no longer follows the net sway in `frame`), at most once per
// 90 ms for each kind, and logs it under TRIPLE_AUDIO.
// Kotlin Long arithmetic never traps, so the debounce differences use wrapping `&-`.
// Android quirks kept: catch also plays on release (owner -> null while the ball is still in the scene) and on the
// first presented frame that shows a held ball; the owner change resets the phase, so a catch and a bounce can share a
// frame; only the owner of the FIRST ball counts; the debounce timestamps advance even when the "sound" preference
// mutes the play; a failed load is never played. The SoundPool load listener runs on the main thread (Android: the
// main looper), so `ready` needs no lock.

/** Quiet real-time court foley; follows the media-volume setting and the app sound preference. */
final class BasketballAudio {
    /** Ball sounds the match plays at the moment they happen: the net of a basket, the rim, the glass, the floor. */
    enum Contact: String, KotlinEnum {
        case SWISH
        case RIM
        case BOARD
        case FLOOR
    }

    private let prefs: ASharedPreferences
    private let pool: ASoundPool
    private var ready = Set<Int>()
    private var bounce = 0
    private var `catch` = 0
    // Sources and licences of these three: ASSET_MANIFEST.md, "Audio" (Android repo).
    private var swish = 0
    private var rim = 0
    private var board = 0
    private var owner: String? = nil
    private var previousPhase: Float = 0
    private var lastBounce: Int64 = 0
    private var lastContact = [Int64](repeating: 0, count: Contact.allCases.count)
    /// `SystemClock.uptimeMillis()` (injectable for tests).
    private let uptimeMillis: () -> Int64

    /// Kotlin `BasketballAudio(context)`; the arguments are test seams, evaluated in the Kotlin property order
    /// (prefs, then the pool).
    init(prefs: ASharedPreferences = getSharedPreferences("basketball_journey", 0),
         pool: ASoundPool = ASoundPool.Builder().setMaxStreams(5).setAudioAttributes(
            AAudioAttributes.Builder().setUsage(AAudioAttributes.USAGE_GAME)
                .setContentType(AAudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build(),
         uptimeMillis: @escaping () -> Int64 = ASystemClock.uptimeMillis) {
        self.prefs = prefs
        self.pool = pool
        self.uptimeMillis = uptimeMillis
        pool.setOnLoadCompleteListener { [weak self] _, id, status in if status == 0 { self?.ready.insert(id) } }
        bounce = pool.load(R.raw.basket_bounce, 1)
        `catch` = pool.load(R.raw.basket_catch, 1)
        swish = pool.load(R.raw.basket_net_swish, 1)
        rim = pool.load(R.raw.basket_rim, 1)
        board = pool.load(R.raw.basket_backboard, 1)
    }

    private func play(_ id: Int, _ volume: Float) {
        if prefs.getBoolean("sound", true) && ready.contains(id) { pool.play(id, volume, volume, 1, 0, 1) }
    }

    func frame(_ scene: TripleShotWorldSnapshot) {
        let ball = scene.balls.first; let now = uptimeMillis()
        let actor = scene.actors.first { $0.id == ball?.owner }
        if ball?.owner != owner { if ball != nil { play(`catch`, 0.55) }; owner = ball?.owner; previousPhase = 0 }
        if let actor = actor, actor.state.motion == TripleShotPlayerRenderer.Motion.DRIBBLE {
            let phase = actor.state.dribblePhase01
            if previousPhase < 0.5 && phase >= 0.5 && now &- lastBounce > 300 { play(bounce, 0.5); lastBounce = now }
            previousPhase = phase
        }
    }

    /**
     * One ball contact, [strength01] = how hard (0 = a touch, 1 = full). The net plays for a basket, the rim and the
     * glass when the ball hits them (a bank shot that goes in: the glass, then the net), the floor for a loose ball.
     */
    func contact(kind: Contact, strength01: Float) {
        let now = uptimeMillis()
        if now &- lastContact[kind.ordinal] < BasketballAudio.CONTACT_GAP_MS { return }
        lastContact[kind.ordinal] = now
        let s = strength01.coerceIn(0, 1)
        switch kind {
        case .SWISH: play(swish, 0.8)
        case .RIM: play(rim, 0.3 + 0.55 * s)
        case .BOARD: play(board, 0.3 + 0.55 * s)
        case .FLOOR: play(bounce, 0.12 + 0.43 * s)
        }
        ALog.i("TRIPLE_AUDIO", "contact=\(kind.name) strength=\(String(format: "%.2f", Double(s)))")
    }

    /// Kotlin positional call form `contact(kind, strength01)`.
    func contact(_ kind: Contact, _ strength01: Float) {
        contact(kind: kind, strength01: strength01)
    }

    func close() { pool.release() }

    private static let CONTACT_GAP_MS: Int64 = 90
}
