import CoreText
import UIKit

/// Android ARGB int (0xAARRGGBB) as a UIColor.
func argbColor(_ value: UInt32) -> UIColor {
    let a = CGFloat((value >> 24) & 0xff) / 255
    let r = CGFloat((value >> 16) & 0xff) / 255
    let g = CGFloat((value >> 8) & 0xff) / 255
    let b = CGFloat(value & 0xff) / 255
    return UIColor(red: r, green: g, blue: b, alpha: a)
}

/// `hypot` on CGFloat values, computed in Double.
func distance2D(_ dx: CGFloat, _ dy: CGFloat) -> CGFloat {
    return CGFloat(hypot(Double(dx), Double(dy)))
}

/// Monotonic milliseconds (Android `SystemClock.uptimeMillis()`).
func uptimeMs() -> Int64 {
    return Int64(ProcessInfo.processInfo.systemUptime * 1000)
}

/// Android `postDelayed`: runs on the main thread after `seconds`; cancel the returned item to remove it.
@MainActor func afterDelay(_ seconds: Double, _ action: @escaping @MainActor () -> Void) -> DispatchWorkItem {
    let item = DispatchWorkItem {
        MainActor.assumeIsolated { action() }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    return item
}

@MainActor private final class DisplayLinkProxy: NSObject {
    weak var target: ArenaView?

    @objc func step(_ link: CADisplayLink) {
        target?.frameTick()
    }
}

/// Draws the arena every frame (Android `onDraw`), into a transparent layer above the world renderer.
private final class ArenaCanvas: UIView {
    var renderer: ((CGContext, CGRect) -> Void)?

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        renderer?(ctx, bounds)
    }
}

/// Android `AmuduView`: the camera-projected arena over the world renderer, HUD, stable name tags, lighting, the frame
/// loop and the exact touch arbitration (190 ms double tap, held catch, drag to run, swipe toss/throw). Sizes are in
/// points (Android dp). A view wider than tall uses Android's landscape layout (side column + wide court).
final class ArenaView: UIView {
    let engine: AmuduEngine
    let ownId: String
    let art: ArtStore
    let hebrew: Bool
    /// Android `rankPoints`: the local player's colour-rank total; their own name tag uses that rank's colours.
    var rankPoints = 0
    /// Android `receptionZoomEnabled` / `followHumanZoomEnabled` (Settings & feedback switches).
    var receptionZoomEnabled = true
    var followHumanZoomEnabled = true
    private let receptionZoom = SpudReceptionZoom()
    func receptionZoomAmount() -> Double { return receptionZoom.amount }
    private(set) var receptionBallLocatorVisible = false
    /// Android `sceneReady`: a practice starts only after the world's first frame.
    var sceneReady: Bool
    var onRotate: (@MainActor () -> Void)?
    var onBack: (@MainActor () -> Void)?
    var onResult: (@MainActor (Outcome) -> Void)?
    var onHuddle: (@MainActor () -> Void)?
    var onReturnVote: (@MainActor () -> Void)?
    var onStatus: (@MainActor () -> Void)?
    var onChoose: (@MainActor (GameActor) -> Void)?
    var onRoster: (@MainActor () -> Void)?
    var onSay: (@MainActor () -> Void)?
    var onEvent: (@MainActor (GameEvent) -> Void)?
    var sendCommand: (@MainActor (GameCommand) -> Void)?
    var remote = false
    var remoteUpdate: (@MainActor () -> Void)?
    /// Android `networkWaiting`: the room's connection is lost (or a guest's snapshots stopped); input is blocked, but a
    /// guest keeps playing back the known ball path.
    var networkWaiting = false
    /// Android `readyWaiting` (5925fa6): the Ready screen is up, so the waiting time is not play time. Android uses it to
    /// leave the wait out of the ads' active time; iOS has no ads (its own payment model), so nothing reads it yet.
    var readyWaiting = false
    /// Android TABLET_HINT_PADDING: above and below the hint text on a tablet in portrait, before the 1.3x (a phone's,
    /// around three lines).
    static let TABLET_HINT_PADDING: CGFloat = 14
    /// Android `sideColumnDp`: the landscape side column (the hint and the boxes under it), 23% of the width, 158 to
    /// 210 points on an iPhone; on an iPad (ui 1.3) 1.3x like its text, so it wraps as on an iPhone (0.41: at 210 the
    /// Hebrew hint was 9 lines).
    static func sideColumnWidth(_ width: CGFloat, ui: CGFloat) -> CGFloat { return min(max(width * 0.23, 158), 210) * ui }
    /// Android `keepMarksWithWords`: no line starts with "=" or "·" (0.41: "= חזק יותר." began a line); the space
    /// before them does not break.
    static func keepMarksWithWords(_ s: String) -> String {
        return s.replacingOccurrences(of: " =", with: "\u{00A0}=").replacingOccurrences(of: " ·", with: "\u{00A0}·")
    }
    /// Android `portraitHintBottom`: the portrait hint box's height from 72 points down. A phone keeps its box (to 21.5%
    /// of the height, or its text if taller); an iPad's fits its text with the padding above and below it, x1.3, and is
    /// never taller than a phone's. Never past `most` (6 points above the field).
    static func portraitHintHeight(height: CGFloat, text: CGFloat, need: CGFloat, most: CGFloat, ui: CGFloat) -> CGFloat {
        let usual = max(height * 0.215 - 72, need)
        let fitted = text + 2 * TABLET_HINT_PADDING * ui
        return min(ui > 1 ? max(min(usual, fitted), need) : usual, most)
    }
    /// Android 0.41 `LOW_CONTROLS`: the controls along the bottom (controlBounds' names) that a landscape catch keeps the
    /// catcher clear of.
    static let LOW_CONTROLS: Set<String> = ["jump", "duck", "catch", "shout", "chat", "joystick", "pad", "throw"]
    /// Android `STATUS_AFTER` (3ef1ec6): seconds into a scoring pause before Players & Points opens (owner, 2026-12-18:
    /// it closed too soon to read).
    static let STATUS_AFTER = 1.0
    /// Android 0.38 `GAME_OVER_MS`: how long "Game over!" stays on the field before the scores open, ms: 4 s since
    /// 0.38, when the box began to show every player with their score (2.4 s before, enough for the title only).
    static let GAME_OVER_MS: Int64 = 4000
    /// Android 0.37 `BUBBLE_MS`: a phrase's bubble over its player's head, ms.
    static let BUBBLE_MS: Int64 = 3800
    /// Android 0.37 `STICK_DEAD` / `CATCH_HOLD_MS`: the joystick's dead centre (part of its radius), and how long it
    /// waits after Catch before it runs again (ms).
    static let STICK_DEAD = 0.14
    static let CATCH_HOLD_MS: Int64 = 550
    /// Android 0.40: the light (AimLight): warm white on the ground, an orange ring on the player it is on, orange Aim
    /// and Throw.
    static let LIGHT_BEAM_NEAR: UInt32 = 0x1cfff3b0
    static let LIGHT_BEAM_FAR: UInt32 = 0x8cfff8d6
    static let LIGHT_POOL: UInt32 = 0xd9fffbe6
    static let LIGHT_EDGE: UInt32 = 0xffffffff
    static let LIGHT_TARGET: UInt32 = 0xffffffff
    static let LIGHT_TARGET_EDGE: UInt32 = 0xffff7a00
    static let LIGHT_KNOB: UInt32 = 0xffff9f1c
    static let LIGHT_THROW: UInt32 = 0xffffb347
    /// Android `speechAvailable`: the "…" phrase button shows only while the speech engine works.
    var speechAvailable = false

    /// Shown only when Metal is unavailable (Android always has the world renderer).
    private let backgroundView = UIImageView()
    private let world = ArenaWorldView(frame: .zero)
    private let canvas = ArenaCanvas()
    private var link: CADisplayLink?
    private let proxy = DisplayLinkProxy()
    private(set) var running = false
    private var lastMs: Int64 = 0
    private var eventCursor: Int
    private var shownResult = false
    private var shownHuddle = -1
    private var shownReturn = -1
    private var shownStatus = -1
    private var lastSize = CGSize.zero
    private(set) var actorRects: [String: CGRect] = [:]
    private(set) var handPoints: [String: CGPoint] = [:]
    /// Android `tagRects` (a LinkedHashMap): name-tag rectangles in drawing order, own tag first.
    private(set) var tagRects: [(String, CGRect)] = []
    private let stableLabels = StableLabels()
    private var aimedAt: String?
    private var playerCamera = false
    private(set) var arenaCamera: ArenaCamera
    private var normalCamera: ArenaCamera
    private var cameraAt: Int64 = 0
    private var gestureCamera: ArenaCamera?
    private var gestureOrigin: V?
    private var activeTouches = Set<UITouch>()
    private var pointer: UITouch?
    private var startX: CGFloat = 0
    private var startY: CGFloat = 0
    private var startAt: Int64 = 0
    private var dragged = false
    private var gesture = ""
    private var heldCatch: DispatchWorkItem?
    private var catchCommitted = false
    private var secondTap = false
    private var pendingTap: DispatchWorkItem?
    private var pendingTapAction: (@MainActor () -> Void)?
    private var tapAt: Int64 = 0
    private var tapX: CGFloat = 0
    private var tapY: CGFloat = 0
    private(set) var backRect = CGRect.zero
    private(set) var rotateRect = CGRect.zero
    private(set) var shoutRect = CGRect.zero
    private(set) var chatRect = CGRect.zero
    private(set) var returnRect = CGRect.zero
    private(set) var cameraRect = CGRect.zero
    private(set) var rosterRect = CGRect.zero
    private(set) var jumpRect = CGRect.zero
    /// Android `catchButton` / `duckButton`: the match action bar (Catch, Jump ↑, Duck) while the ball is loose.
    private(set) var catchRect = CGRect.zero
    private(set) var duckRect = CGRect.zero
    private var practiceObstacle: CGRect?
    private let paintEffects = PaintEffects()
    /// Android `displayedAim`: the moving target dot of the Standard (timed target) control, as last drawn.
    private var displayedAim: TargetThrow.Aim?
    /// Android `attackFlight` / `attackTarget`: the defender an attack is heading for (camera framing only).
    private var attackFlight = ""
    private var attackTarget: String?
    /// Android 0.37 `hudRects`: the panels drawn over the field in the last frame; names keep clear of them, also when
    /// pinned to the edge for a player out of view (Android's Pixel 3, 2026-12-23: names stacked under the message panel).
    private var hudRects: [CGRect] = []
    /// Android 0.37 `autoCamera`: the camera the game chooses (eased); `arenaCamera` is what is shown: this, moved by the
    /// player's look (`lookCamera`).
    private var autoCamera: ArenaCamera
    // Looking around (the owner, 2026-12-23, and the two example videos): the joystick moves the view when the player may
    // not run, two fingers drag and pinch it at any time. An offset from the game's camera, and a zoom factor.
    private var manualActive = false
    private var manualX = 0.0
    private var manualY = 0.0
    private var manualZoom = 1.0
    private var pinchA: UITouch?
    private var pinchB: UITouch?
    private var pinchMid = CGPoint.zero
    private var pinchDist: CGFloat = 1
    private var pinchCamera: ArenaCamera?
    private var pinchX = 0.0
    private var pinchY = 0.0
    private var pinchZoom = 1.0
    private var lastPhase: Phase
    // The joystick: fixed at the bottom left; its centre, radius, finger and the knob's offset from the centre.
    private var stick = CGPoint.zero
    private var stickR: CGFloat = 0
    private var stickTouch: UITouch?
    private var knob = CGPoint.zero
    /// Android 0.37 `stickForRun`: the thumb went down to run: it stays a running thumb until lifted, so a short stop (a
    /// catch, SPUD!) never turns the view away under it (Android's Pixel 3, 2026-12-23: Catch with the thumb on the
    /// joystick slid the view off the ball).
    private var stickForRun = false
    // Android 0.40: the ball's controls on the right, the same place as the joystick on the left (the owner, 2026-12-29):
    // the left stick always moves the player or the view, the right side is always the ball. Your throw up: the ↑ pad
    // (swipe up on it, as from the ball). Your throw at the others: the Aim stick moves a light on the field, Throw throws
    // there. Each with its own finger, as the joystick.
    private var pad = CGPoint.zero
    private var padR: CGFloat = 0
    private var padTouch: UITouch?
    private var padKnob = CGPoint.zero
    private var padStart = CGPoint.zero
    private var padStartAt: Int64 = 0
    private var padAiming = false
    private var throwRect = CGRect.zero
    private var throwTouch: UITouch?
    private var throwStart = CGPoint.zero
    private var throwStartAt: Int64 = 0
    /// The finger's way for Pro's flick (FlickSpeed: how fast it was going when it let go), on Throw and from the ball.
    private var throwWay: [FlickSpeed.Sample] = []
    private var ballWay: [FlickSpeed.Sample] = []
    /// Android 0.40 `aimSpot` / `aimLocked`: the light (AimLight), on the thrower's own screen only: where the throw
    /// goes, and the player it is on.
    private var aimSpot: V?
    private var aimLocked: String?
    private var aimPhaseAt = -1.0
    private var aimPhase: Phase?
    private var lastStick = V.zero
    private var lastStickAt: Int64 = 0
    private var catchPressedAt: Int64 = 0
    /// What each player said with Phrases, over their head until the time (uptime ms), in the order first said.
    private var bubbles: [(id: String, text: String, until: Int64)] = []
    /// QA screenshots only (the "game.bubble" scene): a phrase's bubble stays until the picture is taken, which is
    /// later than `BUBBLE_MS` after the phrase.
    var qaHoldBubbles = false
    /// QA screenshots only (the "game.over.letters" and "game.over.ten" scenes): "Game over!" stays until the picture
    /// is taken (the run check's waits vary by more than its 4 s).
    var qaHoldGameOver = false
    private var gameOverAt: Int64 = 0

    private struct Tag {
        let actor: GameActor
        let text: String
        let base: CGPoint
        let width: CGFloat
    }

    private var tags: [Tag] = []
    private var cachedLayouts: [String: (NSAttributedString, CGFloat)] = [:]

    init(engine: AmuduEngine, ownId: String, art: ArtStore, hebrew: Bool) {
        self.engine = engine
        self.ownId = ownId
        self.art = art
        self.hebrew = hebrew
        eventCursor = engine.events.map { $0.id }.max() ?? 0
        // Android: ArenaCamera(width / 2, depth / 2, if (PRO_EDITION) 24.0 else 34.0); this is the standard edition.
        let camera = ArenaCamera(x: engine.config.width / 2, y: engine.config.depth / 2, distance: 34.0)
        arenaCamera = camera
        normalCamera = camera
        autoCamera = camera
        lastPhase = engine.phase
        sceneReady = engine.practice == nil
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        semanticContentAttribute = .forceLeftToRight
        backgroundColor = argbColor(0xff10263c)
        backgroundView.image = art.scene(engine.config.scene)
        backgroundView.contentMode = .scaleAspectFill
        backgroundView.clipsToBounds = true
        backgroundView.isUserInteractionEnabled = false
        backgroundView.isHidden = world.ready
        // The world view is opaque: if its art did not load (bug report 2026-11-22: the park, grass and sky were all
        // missing because the five world textures were not in the Spud bundle), the arena picture shows, never navy.
        world.isHidden = !world.ready
        canvas.isOpaque = false
        canvas.backgroundColor = .clear
        canvas.contentMode = .redraw
        canvas.isUserInteractionEnabled = false
        addSubview(backgroundView)
        addSubview(world)
        addSubview(canvas)
        proxy.target = self
        canvas.renderer = { [weak self] ctx, area in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.render(ctx, area)
            }
        }
        isAccessibilityElement = true
        accessibilityLabel = GameText.t("Amudu playing arena")
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// Android `ArenaWorldView.onFirstFrame` (the world view belongs to this view on iOS).
    var onFirstFrame: (@MainActor () -> Void)? {
        get { return world.onFirstFrame }
        set { world.onFirstFrame = newValue }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        backgroundView.frame = bounds
        world.frame = bounds
        canvas.frame = bounds
        if bounds.size != lastSize {
            // Android `onSizeChanged` (also a rotation).
            lastSize = bounds.size
            cancelInput()
            stableLabels.clear()
            tagRects.removeAll()
            cachedLayouts.removeAll()
            actorRects.removeAll()
            handPoints.removeAll()
            cameraAt = 0
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        // Drawn content is redrawn every frame; two pixels per point keeps it sharp without overloading older phones.
        let scale = max(traitCollection.displayScale, 1)
        canvas.contentScaleFactor = min(scale, 2)
    }

    // MARK: Layout (Android `wide`, `sideWidth`, `fieldLeft/Top/Bottom`)

    private var wide: Bool { return bounds.width > bounds.height }

    private var sideWidth: CGFloat { return ArenaView.sideColumnWidth(bounds.width, ui: ui) }

    private func fieldLeft() -> CGFloat { return wide ? sideWidth + 18 : 8 }

    private func fieldTop() -> CGFloat { return wide ? 64 : bounds.height * 0.24 }

    /// Android 0.37: in a match, the portrait field ends at the band with the joystick, Phrases and the action buttons.
    private func fieldBottom() -> CGFloat {
        if wide { return bounds.height - 70 }
        return engine.practice == nil ? bounds.height - bandHeight() : bounds.height * 0.845
    }

    /// Android 0.37 `ui`: controls are a third larger on a tablet.
    private var ui: CGFloat { return min(bounds.width, bounds.height) >= 600 ? 1.3 : 1 }

    /// Android 0.37 `bandHeight`: portrait, the band at the bottom with the joystick, Phrases and the action buttons.
    private func bandHeight() -> CGFloat { return 148 * ui }

    /// Android 0.37 `controlBounds()`: every control of the last frame (tests and the name tags read it).
    func controlBounds() -> [String: CGRect] {
        let joystick = stickR > 0 ? CGRect(x: stick.x - stickR, y: stick.y - stickR, width: stickR * 2, height: stickR * 2) : .zero
        let padBounds = padR > 0 ? CGRect(x: pad.x - padR, y: pad.y - padR, width: padR * 2, height: padR * 2) : .zero
        return ["jump": jumpRect, "duck": duckRect, "catch": catchRect, "back": backRect, "rotate": rotateRect, "shout": shoutRect,
                "roster": rosterRect, "camera": cameraRect, "chat": chatRect, "joystick": joystick, "pad": padBounds, "throw": throwRect]
    }

    /// Android 0.40 `aimLight()` / `aimLightTarget()`.
    func aimLight() -> V? { return aimSpot }
    func aimLightTarget() -> String? { return aimLocked }

    /// Android 0.37 `lookingAround()`.
    func lookingAround() -> Bool { return manualActive }

    /// Android 0.37 `bubbleText(id)`.
    func bubbleText(_ id: String) -> String? { return bubbles.first { $0.id == id }?.text }

    // MARK: Frame loop

    func start() {
        if running || !sceneReady { return }
        running = true
        lastMs = 0
        let displayLink = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.step(_:)))
        displayLink.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        displayLink.add(to: .main, forMode: .common)
        link = displayLink
    }

    func stop() {
        running = false
        link?.invalidate()
        link = nil
        cancelInput()
    }

    func frameTick() {
        if !running { return }
        let now = uptimeMs()
        let ms = lastMs == 0 ? 16 : now - lastMs
        lastMs = now
        LagDiagnostics.frame(numericCast(ms))
        // A late packet does not stop a known ballistic path. Input remains blocked by the reconnect overlay.
        if remote {
            remoteUpdate?()
        } else if !networkWaiting {
            engine.tick(Double(ms) / 1000.0)
        }
        let fresh = engine.events.filter { $0.id > eventCursor }
        for e in fresh {
            eventCursor = e.id
            if e.kind == "say" { say(e) }
            onEvent?(e)
        }
        if stickTouch != nil { sendStick() }
        if engine.phase == .huddle && shownHuddle != engine.huddleSerial {
            shownHuddle = engine.huddleSerial
            onHuddle?()
        }
        if engine.phase == .returnVote && shownReturn != engine.returnSerial {
            shownReturn = engine.returnSerial
            onReturnVote?()
        }
        if engine.phase == .resolve && engine.statusSerial > 0 && engine.time - engine.phaseAt >= ArenaView.STATUS_AFTER && shownStatus != engine.statusSerial {
            shownStatus = engine.statusSerial
            onStatus?()
        }
        // "Game over!" on the field first, then the scores (the owner, 2026-12-23). A challenge goes straight to its result.
        if let r = engine.result {
            if gameOverAt == 0 { gameOverAt = now }
            if !shownResult && !qaHoldGameOver && (engine.practice != nil || now - gameOverAt >= ArenaView.GAME_OVER_MS) {
                shownResult = true
                onResult?(r)
            }
        }
        canvas.setNeedsDisplay()
    }

    func command(_ cmd: GameCommand) {
        // A catch stops the player; a thumb still on the joystick would undo it, so the joystick waits a moment.
        if cmd == .catchBall {
            catchPressedAt = uptimeMs()
            lastStick = V.zero
        }
        if let send = sendCommand {
            send(cmd)
        } else {
            engine.command(ownId, UUID().uuidString.lowercased(), cmd)
        }
    }

    private static func trimBang(_ s: String) -> String {
        var t = s
        while t.hasSuffix("!") { t.removeLast() }
        return t
    }

    /// Android `tr`: the localized text ("balloon" for "ball" with the paint balloon) with the stop call replaced by this
    /// rule set's call (SPUD letters word).
    private func tr(_ en: String, _ he: String) -> String {
        let stop = ArenaView.trimBang(GameText.stopCall())
        let call = ArenaView.trimBang(RuleText.call(engine.config.rules))
        let text = ProjectileText.apply(GameText.t(en, he, hebrew: hebrew), kind: engine.config.ball, language: hebrew ? "he" : AppText.language)
        if stop.isEmpty || stop == call { return text }
        return text.replacingOccurrences(of: stop, with: call)
    }

    // MARK: Camera (Android `updateWorld`, `aimedCamera`, `targetCamera`, `framedCamera`)

    private func updateWorld() {
        let now = uptimeMs()
        let initial = cameraAt == 0
        let dt = initial ? 0.0 : Double(now - cameraAt) / 1000.0
        cameraAt = now
        let action = attackCamera()
        if engine.phase != lastPhase {
            if engine.phase == .air || engine.phase == .flight || engine.phase == .resolve || engine.phase == .circle { resetLook() }
            lastPhase = engine.phase
        }
        if engine.result != nil { resetLook() }
        updateLight(dt)
        let base = practiceCamera() ?? action ?? aimedCamera() ?? everyoneCamera() ?? framedCamera(targetCamera())
        normalCamera = base
        // Ground-only framing can lose a tall name-call toss above the screen. Anticipate
        // the ascent for smooth zoom-out, then contain the actual ball after camera easing.
        let target = frameAirborneBall(action != nil ? base : receptionCamera(base, dt), 0.35)
        let eased = initial ? target : autoCamera.toward(target, min(dt, 0.033))
        autoCamera = frameAirborneBall(eased, 0.0)
        // The joystick looks around when its player may not run: the view moves at a speed that suits its distance.
        if stickTouch != nil && !stickRuns() && !stickForRun && stickR > 0 {
            let kx = Double(knob.x / stickR)
            let ky = Double(knob.y / stickR)
            if hypot(kx, ky) > ArenaView.STICK_DEAD {
                manualActive = true
                let speed = arenaCamera.distance * 0.6 * min(dt, 0.05)
                manualX += kx * speed
                manualY -= ky * speed
            }
        }
        arenaCamera = lookCamera(autoCamera)
        let night: Float
        switch engine.config.daylight {
        case .morning: night = 0.15
        case .evening: night = 0.46
        case .night: night = 0.78
        case .noon: night = 0
        }
        world.submit(ArenaFrame(camera: arenaCamera, scene: engine.config.scene.rawValue.lowercased(), width: engine.config.width,
                                depth: engine.config.depth, time: engine.time, night: night))
    }

    /// Android `frameAirborneBall`: backs the camera off just enough to keep a loose airborne ball (and, with `lead`, where
    /// it is rising to) on screen. Presentation only.
    private func frameAirborneBall(_ base: ArenaCamera, _ lead: Double) -> ArenaCamera {
        let b = engine.ball
        if engine.practice != nil || b.holder != nil || !(engine.phase == .air || engine.phase == .flight || engine.phase == .retrieve) {
            return base
        }
        let gravity = engine.config.scene.gravity
        let ahead = min(lead, max(0.0, b.vz) / gravity)
        let futureHeight = max(b.height, b.height + b.vz * ahead - 0.5 * gravity * ahead * ahead)
        let points: [(Double, Double, Double)] = [(b.position.x, b.position.y, b.height * 2),
                                                  (b.position.x + b.velocity.x * ahead, b.position.y + b.velocity.y * ahead, futureHeight * 2)]
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        return AirborneFraming.fit(base, points, w, h, Double(fieldLeft()) + 16, w - 24, Double(fieldTop()) + 20, Double(fieldBottom()) - 12)
    }

    /// Android `incomingFocus`: in landscape the called player's own zoom starts earlier (`SpudReceptionZoom.EARLY_LEAD`).
    private func incomingFocus() -> SpudReceptionZoom.Focus? {
        return receptionZoom.incoming(engine, ownId, receptionZoomEnabled, followHumanZoomEnabled, early: bounds.width > bounds.height)
    }

    /// Android `receptionCamera`: eases toward a close view of a human receiver and the incoming ball.
    private func receptionCamera(_ base: ArenaCamera, _ dt: Double) -> ArenaCamera {
        guard let focus = receptionZoom.step(incomingFocus(), dt) else {
            return base
        }
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        var left = Double(fieldLeft()) + 18
        var right = w - 20
        let top = Double(fieldTop()) + 10
        // Android 0.41, landscape (the owner, 2026-12-29, andromeda_landscape2.png: "the ball is not at the top of the
        // screen, so there's no reason why it would be so small"): the catcher stands low, down to the bottom controls'
        // band, and the view looks down more steeply, so the players are bigger while the ball, drawn at twice its height,
        // stays just under the top bar. The catcher and the landing ring stay clear of Phrases, the joystick and the
        // action buttons.
        let bottom = wide ? h - 56 : Double(fieldBottom()) - 25
        if wide {
            for (name, r) in controlBounds() where ArenaView.LOW_CONTROLS.contains(name) && !r.isEmpty
                && Double(r.minY) < bottom && Double(r.maxY) > (top + bottom) / 2 {
                if Double(r.midX) < w / 2 { left = max(left, Double(r.maxX) + 8) } else { right = min(right, Double(r.minX) - 8) }
            }
        }
        if w < 1 || h < 1 || right <= left || bottom <= top { return base }
        let receiver = engine.actor(focus.receiver)?.position ?? focus.position
        let ball = receptionZoom.live(focus, engine)
        let nearBall = ball.position
        let middle = receiver * 0.8 + nearBall * 0.2
        var close = base.copy(x: middle.x, y: middle.y, distance: min(base.distance, 16.0), focusHeight: 1.1, centerX: (left + right) / 2.0 / w,
                              centerY: (top + (bottom - top) * (wide ? 0.7 : 0.58)) / h, tilt: wide ? 1.0 : 0.68)
        // Fit the receiver's whole body, the actual airborne ball (drawn at twice its height) and where it comes down (in
        // landscape with its ring): as close as they allow. With the ball high up the view looks higher, so the player
        // stands lower on the screen and is bigger (the owner, 2026-12-29: in Andromeda the players stayed tiny while the
        // ball came down).
        var points: [(Double, Double, Double)] = [(receiver.x, receiver.y, 0.0), (receiver.x, receiver.y, 4.0), (nearBall.x, nearBall.y, ball.height * 2)]
        if let landing = focus.landing {
            if wide {
                points += [(landing.x - 0.8, landing.y, 0.0), (landing.x + 0.8, landing.y, 0.0), (landing.x, landing.y - 0.8, 0.0), (landing.x, landing.y + 0.8, 0.0)]
            } else {
                points.append((landing.x, landing.y, 0.0))
            }
        }
        let drawn = ball.height * 2
        let start = close
        // Landscape: never closer than about a third of the screen's height for the catcher, as the ball arrives.
        let nearest = wide ? 10.5 : 4.0
        close = (wide ? [0.0, 0.1, 0.2, 0.3, 0.4, 0.5] : [0.0, 0.12, 0.24, 0.36]).map { k in
            AirborneFraming.fit(start.copy(distance: nearest, focusHeight: 1.1 + drawn * k), points, w, h, left, right, top, bottom)
        }.min { $0.distance < $1.distance } ?? close
        close = close.copy(distance: min(base.distance, close.distance))
        let a = receptionZoom.amount
        return base.copy(x: base.x + (close.x - base.x) * a, y: base.y + (close.y - base.y) * a,
                         distance: base.distance + (close.distance - base.distance) * a,
                         focusHeight: base.focusHeight + (close.focusHeight - base.focusHeight) * a,
                         centerX: base.centerX + (close.centerX - base.centerX) * a, centerY: base.centerY + (close.centerY - base.centerY) * a,
                         tilt: base.tilt + (close.tilt - base.tilt) * a)
    }

    /// Android `practiceCamera`: the smallest distance that shows every actor and the target, head to feet.
    private func practiceCamera() -> ArenaCamera? {
        guard let d = engine.practice else { return nil }
        let shown = engine.actors.filter { !$0.member.bot || d.stage.cooperative || d.stage.defence || d.stage.skill == .tag }
        // Android 0.41: each shown player's drawn body: feet, head and the sides of the picture with the ball in its hand
        // (about 1.1 m left and 1.8 m right of the feet as drawn), so Throw or the up pad beside it never covers the ball
        // in the hand.
        let points: [(Double, Double, Double)] = shown.flatMap { a -> [(Double, Double, Double)] in
            let p = a.position
            return [(p.x, p.y, 0.0), (p.x, p.y, 4.0), (p.x - 1.1, p.y, 2.0), (p.x + 1.8, p.y, 2.4)]
        } + [(d.target.x, d.target.y, 0.0), (d.target.x, d.target.y, 4.0)]
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let left = Double(fieldLeft()) + 15
        // Android 0.41: left of the ball's controls where a challenge shows them.
        layoutPracticeBall()
        let controls = !throwRect.isEmpty ? Double(throwRect.minX) - 10 : (padR > 0 ? Double(pad.x - padR) - 10 : Double.greatestFiniteMagnitude)
        let right = min(w - 18, controls)
        let top = Double(fieldTop()) + 8
        let bottom = Double(fieldBottom()) - 20
        if w < 1 || h < 1 || right <= left || bottom <= top { return autoCamera }
        var cam = autoCamera.copy(x: 8.0, y: 8.0, distance: 12.0, focusHeight: 1.3, centerX: (left + right) / 2.0 / w,
                                   centerY: (top + (bottom - top) * 0.58) / h, tilt: 0.78)
        for _ in 0..<140 {
            let inside = points.allSatisfy { q in
                let pt = cam.project(q.0, q.1, q.2, w, h)
                return pt.x >= left && pt.x <= right && pt.y >= top && pt.y <= bottom
            }
            if inside { return cam }
            cam = cam.copy(distance: cam.distance + 0.4)
        }
        return cam
    }

    /// Android `attackCamera`: during an attack and its first 2.1 s of outcome, frame the defender the ball is heading for
    /// (chosen once per flight), the players near them and the ball.
    private func attackCamera() -> ArenaCamera? {
        if engine.practice != nil { return nil }
        let flight = engine.phase == .flight
        let aftermath = engine.phase == .resolve && engine.time - engine.phaseAt < 2.1
        if !flight && !aftermath {
            attackFlight = ""
            attackTarget = nil
            return nil
        }
        let b = engine.ball
        if flight && attackFlight != b.flightId {
            attackFlight = b.flightId
            let direction = b.velocity.unit()
            var best: GameActor?
            var bestScore = Double.infinity
            for a in engine.activeActors where a.member.id != engine.thrower {
                let d = a.position - b.position
                let along = d.x * direction.x + d.y * direction.y
                let score = along < 0 ? 1000.0 + d.length() : abs(d.x * direction.y - d.y * direction.x) * 4 + along * 0.15
                if best == nil || score < bestScore {
                    best = a
                    bestScore = score
                }
            }
            attackTarget = best?.member.id
        }
        guard let id = b.holder ?? attackTarget, let target = engine.actor(id)?.position else { return nil }
        let vicinity = engine.activeActors.filter { ($0.position - target).length() < 4 }.map { $0.position }
        var points: [(Double, Double, Double)] = []
        for p in vicinity + [target] {
            points.append((p.x, p.y, 0.0))
            points.append((p.x, p.y, 4.0))
        }
        points.append((b.position.x, b.position.y, b.height * 2))
        let mid = target * 0.72 + b.position * 0.28
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let left = Double(fieldLeft()) + 12
        let right = w - 20
        let top = Double(fieldTop()) + 8
        let bottom = Double(fieldBottom()) - 8
        if right <= left || bottom <= top { return nil }
        return TightFraming.fit(autoCamera.copy(x: mid.x, y: mid.y, focusHeight: 1.0, tilt: 0.86), points, w, h, left, right, top, bottom, 16.0)
    }

    /// While aiming at a tapped player, frame the thrower and that player together.
    private func aimedCamera() -> ArenaCamera? {
        if !engine.canAim(ownId) {
            aimedAt = nil
            return nil
        }
        guard let id = aimedAt, let me = engine.actor(ownId)?.position else { return nil }
        guard let otherActor = engine.actor(id), otherActor.active else { return nil }
        let other = otherActor.position
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let left = Double(fieldLeft()) + 18
        let right = w - 24
        let top = Double(fieldTop()) + 12
        let bottom = Double(fieldBottom()) - 35
        if right <= left || bottom <= top { return nil }
        let middle = (me + other) * 0.5
        let base = autoCamera.copy(x: middle.x, y: middle.y, distance: 20.0, focusHeight: 0.0, centerX: (left + right) / 2 / w,
                                   centerY: (top + (bottom - top) * 0.62) / h, tilt: 0.9)
        return LandscapeFraming.fit(base, [(me.x, me.y), (other.x, other.y)], w, h, left, right, top, bottom, 4.2)
    }

    /// Android 0.37 `choosingPlayer`: the player chooses whom to call or whom to throw at.
    private func choosingPlayer() -> Bool {
        guard engine.practice == nil, engine.actor(ownId)?.active == true else { return false }
        return (engine.phase == .circle && engine.thrower == ownId && Kotlin.isBlank(engine.selected)) || (engine.canAim(ownId) && aimedAt == nil)
    }

    /// Android 0.37 `everyoneCamera`: while choosing, everyone in play is in view (the owner, 2026-12-23: the players must
    /// see everyone; the children did not know they could tap a player to see them).
    private func everyoneCamera() -> ArenaCamera? {
        // Android 0.40: while the Aim stick is held, everyone and the light are in view, also from "Your view" (it comes
        // back after).
        if (playerCamera && !(padTouch != nil && padAiming)) || !choosingPlayer() || (engine.phase == .circle && engine.circleFormation) { return nil }
        let players = engine.activeActors.map { $0.position }
        if players.count < 2 { return nil }
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let left = Double(fieldLeft()) + 14
        let right = w - 16
        let top = Double(fieldTop()) + 12
        let bottom = Double(fieldBottom()) - 12
        if right <= left || bottom <= top { return nil }
        let middle = V(players.map { $0.x }.reduce(0, +) / Double(players.count), players.map { $0.y }.reduce(0, +) / Double(players.count))
        let base = autoCamera.copy(x: middle.x, y: middle.y, focusHeight: 0.0, centerX: (left + right) / 2.0 / w, centerY: (top + bottom) / 2.0 / h,
                                   tilt: wide ? 0.76 : 0.9)
        var points: [(Double, Double, Double)] = []
        for p in players {
            points.append((p.x, p.y, 0.0))
            points.append((p.x, p.y, 4.0))
        }
        // The light stays in view too (it never goes far past the players: AimLight.MARGIN).
        if let spot = aimSpot { points.append((spot.x, spot.y, 0.0)) }
        return TightFraming.fit(base, points, w, h, left, right, top, bottom)
    }

    /// Android 0.37 `lookCamera`: the game's camera moved by the player's look, kept over the court.
    private func lookCamera(_ auto: ArenaCamera) -> ArenaCamera {
        if !manualActive { return auto }
        let x = Kotlin.clamp(auto.x + manualX, -1.0, engine.config.width + 1)
        let y = Kotlin.clamp(auto.y + manualY, -1.0, engine.config.depth + 1)
        manualX = x - auto.x
        manualY = y - auto.y
        return auto.copy(x: x, y: y, distance: Kotlin.clamp(auto.distance * manualZoom, 5.0, 75.0))
    }

    private func resetLook() {
        manualActive = false
        manualX = 0.0
        manualY = 0.0
        manualZoom = 1.0
        endPinch()
    }

    /// Android 0.40 `updateLight`: the light comes on the nearest other player when this player's throw begins (after
    /// SPUD!), the Aim stick moves it, a tapped name puts it on that player; it goes away with the throw.
    private func updateLight(_ dt: Double) {
        if !aimControls() {
            aimSpot = nil
            aimLocked = nil
            aimPhaseAt = -1.0
            aimPhase = nil
            if padTouch != nil && padAiming {
                padTouch = nil
                padKnob = .zero
            }
            padAiming = false
            if throwTouch != nil { throwTouch = nil }
            return
        }
        // SPUD! called with the light already out (it was allowed before the call): the light stays where it was.
        let carried = engine.phase == .aim && aimPhase == .shout
        if aimSpot == nil || (aimPhaseAt != engine.phaseAt && !carried) { aimSpot = AimLight.start(engine, ownId) }
        aimPhaseAt = engine.phaseAt
        aimPhase = engine.phase
        if padTouch == nil, let id = aimedAt, let a = engine.actor(id), a.active { aimSpot = a.position }
        // Before SPUD! the others still run: the light goes with the player it is on until the stick moves it off them.
        if padTouch == nil && aimedAt == nil && engine.phase == .shout, let id = aimLocked, let a = engine.actor(id), a.active {
            aimSpot = AimLight.clamp(a.position, engine, ownId)
        }
        guard var spot = aimSpot else { return }
        if padTouch != nil && padAiming && padR > 0 && bounds.width > 0 && bounds.height > 0 {
            let kx = Double(padKnob.x / padR)
            let ky = Double(padKnob.y / padR)
            let tilt = hypot(kx, ky)
            if tilt > ArenaView.STICK_DEAD {
                // Up on the stick is away on the screen: the same directions as the joystick's.
                let w = Double(bounds.width)
                let h = Double(bounds.height)
                let p = arenaCamera.project(spot.x, spot.y, 0.0, w, h)
                let end = arenaCamera.ground(p.x + kx * 40, p.y + ky * 40, w, h)
                spot = AimLight.move(spot, V(end.x - spot.x, end.y - spot.y), (tilt - ArenaView.STICK_DEAD) / (1 - ArenaView.STICK_DEAD), dt, engine, ownId)
            }
        }
        aimSpot = spot
        aimLocked = AimLight.locked(engine, ownId, spot)
    }

    /// Android 0.40 `throwAtLight`: Throw: Easy at the player the light is on (or the light), Standard at the moving dot
    /// over the light.
    private func throwAtLight() {
        if !aimControls() { return }
        guard let spot = aimSpot else { return }
        switch engine.config.throwMode {
        case .target:
            guard let aim = displayedAim else { return }
            command(.pointThrow(point: aim.position, height: aim.height))
            displayedAim = nil
        case .easy:
            command(.pointThrow(point: AimLight.throwPoint(engine, ownId, spot), height: AimLight.throwHeight(engine, ownId, spot)))
        case .standard:
            break
        }
    }

    /// Android 0.40 `flickAtLight`: Pro: a flick up on Throw throws toward the light, as hard as the flick.
    private func flickAtLight(_ power: Double) {
        if !aimControls() { return }
        guard let spot = aimSpot, let me = engine.actor(ownId) else { return }
        let onTarget = engine.practice.flatMap { AimLight.onTarget(engine, spot) ? $0.target : nil }
        let at = aimLocked.flatMap { engine.actor($0)?.position } ?? onTarget ?? spot
        if (at - me.position).length() > 0.05 { command(.aim(at - me.position)) }
        command(.throwBall(power: power))
    }

    private func targetCamera() -> ArenaCamera {
        let cfg = engine.config
        let me = engine.actor(ownId)?.position ?? V(cfg.width / 2, cfg.depth / 2)
        if engine.phase == .circle && engine.circleFormation && !playerCamera {
            return normalCamera.copy(x: cfg.width / 2, y: cfg.depth / 2, distance: 24.0, focusHeight: 0.0)
        }
        if playerCamera { return normalCamera.copy(x: me.x, y: me.y, distance: 20.0, focusHeight: 0.0) }
        let followed = engine.ball.holder ?? ((engine.phase == .air || engine.phase == .retrieve || engine.phase == .resolve) ? engine.called : engine.thrower)
        let actor = engine.actor(followed)?.position ?? me
        let ball = engine.ball
        let focus: V
        switch engine.phase {
        case .air: focus = ball.vz > 0 ? ball.position : actor * 0.7 + ball.position * 0.3
        case .retrieve: focus = actor * 0.5 + ball.position * 0.5
        case .shout, .aim, .flight: focus = actor * 0.5 + ball.position * 0.5
        default: focus = engine.ball.holder != nil ? actor : ball.position
        }
        let distance: Double
        switch engine.phase {
        case .air: distance = 24.0 + ball.height * 0.48
        case .aim, .shout: distance = 27.0
        default: distance = 24.0
        }
        let middle = engine.phase == .resolve ? focus : me * 0.30 + focus * 0.70
        let base = normalCamera.copy(x: middle.x, y: middle.y, distance: Kotlin.clamp(distance, 20.0, 40.0),
                                     focusHeight: engine.phase == .air ? ball.height * 0.30 : 0.0)
        var framed: [(Double, Double)] = engine.phase == .resolve ? [] : [(me.x, me.y)]
        framed.append((actor.x, actor.y))
        framed.append((ball.position.x, ball.position.y))
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        return LandscapeFraming.fit(base, framed, w, h, Double(fieldLeft()), w - 16, Double(fieldTop()), Double(fieldBottom()), 4.2)
    }

    private func framedCamera(_ base: ArenaCamera) -> ArenaCamera {
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let cfg = engine.config
        if !wide {
            let camera = base.copy(centerX: 0.5, centerY: 0.61, tilt: engine.circleFormation ? 0.86 : 1.02)
            if engine.phase == .circle && engine.circleFormation {
                return LandscapeFraming.fit(camera, engine.activeActors.map { ($0.position.x, $0.position.y) }, w, h, 30, w - 30,
                                            Double(fieldTop()), Double(fieldBottom()) - 28, 4.2)
            }
            return camera
        }
        let left = Double(fieldLeft())
        let right = w - 12
        let top = Double(fieldTop())
        let bottom = Double(fieldBottom())
        // Action view centres on the players (owner's request 2026-11-22), not on the middle of the field.
        let actors = engine.activeActors.map { $0.position }
        let middle = actors.count >= 2
            ? V((actors.map { $0.x }.min()! + actors.map { $0.x }.max()!) / 2, (actors.map { $0.y }.min()! + actors.map { $0.y }.max()!) / 2)
            : V(cfg.width / 2, cfg.depth / 2)
        // Only while everyone stands in the circle does Action view fit all the players; once play starts it follows
        // the action (the thrower, the called player, you and the ball, as `targetCamera` frames them), as portrait
        // does, so the players stay large instead of the whole field shrinking them (owner's request 2026-11-22).
        let fitEveryone = engine.phase == .circle
        var camera = base.copy(x: playerCamera || !fitEveryone ? base.x : middle.x, y: playerCamera || !fitEveryone ? base.y : middle.y,
                               distance: base.distance * 0.78,
                               focusHeight: playerCamera || !fitEveryone ? base.focusHeight : 0.0, centerX: (left + right) / 2 / w,
                               centerY: (top + bottom) / 2 / h, tilt: 0.76)
        if !playerCamera && !fitEveryone {
            // `targetCamera` already fitted you, the followed player and the ball into the field area; keep its
            // distance and only centre it on the field area beside the side column.
            // The camera never pulls back beyond the arena's standard distance (26): players far apart stay large and
            // the ones out of view keep their name tag at the screen's edge.
            return base.copy(distance: min(base.distance, 26.0), centerX: (left + right) / 2 / w, centerY: (top + bottom) / 2 / h)
        }
        if !playerCamera {
            // Owner's request 2026-11-22 (players too small): landscape Action view frames the players head to toe,
            // not the four field corners as well, so the players fill the view (Android still adds the corners).
            var points: [(Double, Double, Double)] = []
            if engine.activeActors.count < 2 {
                points = [V(0.5, 0.5), V(cfg.width - 0.5, 0.5), V(0.5, cfg.depth - 0.5),
                          V(cfg.width - 0.5, cfg.depth - 0.5)].map { ($0.x, $0.y, 0.0) }
            }
            for a in engine.activeActors {
                points.append((a.position.x, a.position.y, 0.0))
                points.append((a.position.x, a.position.y, 4.0))
            }
            camera = TightFraming.fit(camera, points, w, h, left + 10, right - 10, top + 8, bottom - 8)
        } else if engine.phase == .circle && engine.circleFormation {
            camera = LandscapeFraming.fit(camera, engine.activeActors.map { ($0.position.x, $0.position.y) }, w, h, left, right, top, bottom, 3.8)
        }
        return camera
    }

    /// Android `drawLandingRing` (Spud 0.35): where the ball will land (or lies), a thick ring with four triangles
    /// pointing into it, bobbing gently. Vivid blue on the beach's sand, where the faint yellow ring was hard to see (the
    /// owner, 2026-12-22); yellow on grass and in space. A darker edge keeps it clear on light and dark ground.
    static let landingBlue: UInt32 = 0xff1f8fff, landingBlueEdge: UInt32 = 0xff0a4aa6
    static let landingYellow: UInt32 = 0xffffe14a, landingYellowEdge: UInt32 = 0xff7a5600

    private func drawLandingRing(_ ctx: CGContext, _ spot: V, glow: Bool = true) {
        let sand = engine.config.scene == .beach
        let color = sand ? Self.landingBlue : Self.landingYellow
        let edge = sand ? Self.landingBlueEdge : Self.landingYellowEdge
        let p = project(spot)
        // Full size in the close view; smaller with the camera far away (the wide view), never under 65%.
        let q = project(V(spot.x + 1.0, spot.y))
        let s = min(max(hypot(q.x - p.x, q.y - p.y) * 0.55 / 25, 0.65), 1)
        let rx: CGFloat = 25 * s, ry: CGFloat = 11 * s
        let oval = CGRect(x: p.x - rx, y: p.y - ry, width: 2 * rx, height: 2 * ry)
        ctx.saveGState()
        // A soft white glow inside (a blue fill turned grey on the sand).
        if glow {
            ctx.setFillColor(argbColor(0x47ffffff).cgColor)
            ctx.fillEllipse(in: oval)
        }
        ctx.setStrokeColor(argbColor(edge).cgColor)
        ctx.setLineWidth(7.5 * s)
        ctx.strokeEllipse(in: oval)
        ctx.setStrokeColor(argbColor(color).cgColor)
        ctx.setLineWidth(4.5 * s)
        ctx.strokeEllipse(in: oval)
        // Four triangles outside the ring, their tips toward it, moving in and out a little (0.9 s).
        let bob = 3 * s * (0.5 + 0.5 * CGFloat(sin(CACurrentMediaTime() / 0.9 * 2 * .pi)))
        let gap = 6 * s + bob, length: CGFloat = 10 * s, half: CGFloat = 6.5 * s
        ctx.setLineJoin(.round)
        for (dx, dy) in [(CGFloat(1), CGFloat(0)), (0, 1), (-1, 0), (0, -1)] {
            let tip = CGPoint(x: p.x + dx * (rx + gap), y: p.y + dy * (ry + gap))
            let base = CGPoint(x: tip.x + dx * length, y: tip.y + dy * length)
            let tri = CGMutablePath()
            tri.move(to: tip)
            tri.addLine(to: CGPoint(x: base.x - dy * half, y: base.y + dx * half))
            tri.addLine(to: CGPoint(x: base.x + dy * half, y: base.y - dx * half))
            tri.closeSubpath()
            ctx.addPath(tri)
            ctx.setFillColor(argbColor(color).cgColor)
            ctx.fillPath()
            ctx.addPath(tri)
            ctx.setStrokeColor(argbColor(edge).cgColor)
            ctx.setLineWidth(1.6)
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: Projection

    func project(_ v: V, _ z: Double = 0.0) -> CGPoint {
        let p = arenaCamera.project(v.x, v.y, z, max(Double(bounds.width), 1), max(Double(bounds.height), 1))
        return CGPoint(x: p.x, y: p.y)
    }

    /// A screen drag from the player's feet, mapped onto the ground through the camera of the touch-down moment.
    private func inverseVector(_ dx: CGFloat, _ dy: CGFloat) -> V {
        let cfg = engine.config
        let me = gestureOrigin ?? engine.actor(ownId)?.position ?? V(cfg.width / 2, cfg.depth / 2)
        let camera = gestureCamera ?? arenaCamera
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let p = camera.project(me.x, me.y, 0.0, w, h)
        let end = camera.ground(p.x + Double(dx), p.y + Double(dy), w, h)
        return V(end.x - me.x, end.y - me.y).unit()
    }

    // MARK: Drawing helpers

    private func font(_ size: CGFloat) -> UIFont {
        return UIFont.boldSystemFont(ofSize: size)
    }

    private func measure(_ s: String, _ size: CGFloat) -> CGFloat {
        return (s as NSString).size(withAttributes: [.font: font(size)]).width
    }

    /// Android `drawText` at a baseline, centered, right-aligned or left-aligned.
    private func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: UInt32 = 0xffffffff, right: Bool = false,
                      left: Bool = false) {
        let f = font(size)
        let attributes: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: argbColor(color)]
        let string = s as NSString
        let width = string.size(withAttributes: attributes).width
        let originX = left ? x : (right ? x - width : x - width / 2)
        string.draw(at: CGPoint(x: originX, y: y - f.ascender), withAttributes: attributes)
    }

    /// Android 0.40 `instructionFit`: the instruction text's size for its text and the screen (it shrinks a little to fit
    /// its box), kept between frames.
    private var instructionFit: (key: String, size: CGFloat)?

    /// Android `paragraphHeight`: the height of `s` laid out in a box `w` wide (minus the 12-point side insets).
    private func paragraphHeight(_ text: String, _ w: CGFloat, _ size: CGFloat) -> CGFloat {
        let attributed = NSAttributedString(string: ArenaView.keepMarksWithWords(text), attributes: [.font: font(size)])
        let bounding = attributed.boundingRect(with: CGSize(width: max(w - 24, 1), height: CGFloat.greatestFiniteMagnitude),
                                               options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        return ceil(bounding.height)
    }

    /// Android `paragraph`: a `StaticLayout` inset in `box` (6 points each side when centered, 12 when start-aligned),
    /// vertically centered, written in the language's direction.
    ///
    /// Bug report 2026-11-22 (3.2, 4.1, 4.2, 5.1, 5.3): a text taller than its box used to be centred on it, so its
    /// first line rose above the box (onto the dark top bar, where the dark ink vanished: "name to bring the target…"
    /// with the start of the sentence missing) and its last line fell under the next control. Now a text that does not
    /// fit first shrinks, down to 75% (never under 11 points); if it still does not fit it starts at the box's top and
    /// is clipped at the box, so the beginning of a sentence is always shown.
    private func paragraph(_ s: String, _ box: CGRect, _ size: CGFloat, _ color: UInt32 = 0xffffffff, center: Bool = true) {
        let rect = box.insetBy(dx: center ? 6 : 12, dy: 3)
        let w = max(rect.width, 1)
        let smallest = max(11, size * 0.75)
        var fitted = size
        var entry = paragraphLayout(s, w, fitted, color, center)
        while entry.1 > rect.height && fitted - 0.5 >= smallest {
            fitted -= 0.5
            entry = paragraphLayout(s, w, fitted, color, center)
        }
        let top = entry.1 > rect.height ? rect.minY : rect.minY + (rect.height - entry.1) / 2
        let context = UIGraphicsGetCurrentContext()
        context?.saveGState()
        context?.clip(to: box)
        entry.0.draw(with: CGRect(x: rect.minX, y: top, width: w, height: entry.1), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        context?.restoreGState()
    }

    /// The shaped paragraph and its height (cached like Android's `StaticLayout`s).
    private func paragraphLayout(_ text: String, _ w: CGFloat, _ size: CGFloat, _ color: UInt32, _ center: Bool) -> (NSAttributedString, CGFloat) {
        let s = ArenaView.keepMarksWithWords(text)
        let key = "\(s)/\(Int(w))/\(Double(size))/\(color)/\(center)"
        if let cached = cachedLayouts[key] { return cached }
        if cachedLayouts.count > 90 { cachedLayouts.removeAll() }
        let style = NSMutableParagraphStyle()
        style.alignment = center ? .center : .natural
        style.baseWritingDirection = AppText.rtl ? .rightToLeft : .leftToRight
        style.lineBreakMode = .byWordWrapping
        let attributed = NSAttributedString(string: s, attributes: [.font: font(size), .foregroundColor: argbColor(color), .paragraphStyle: style])
        let bounding = attributed.boundingRect(with: CGSize(width: w, height: CGFloat.greatestFiniteMagnitude),
                                               options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        let entry = (attributed, ceil(bounding.height))
        cachedLayouts[key] = entry
        return entry
    }

    private func panel(_ ctx: CGContext, _ r: CGRect, _ color: UInt32 = 0xe6173049) {
        ctx.setFillColor(argbColor(color).cgColor)
        ctx.addPath(UIBezierPath(roundedRect: r, cornerRadius: 18).cgPath)
        ctx.fillPath()
    }

    private func line(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint, _ color: UInt32, _ width: CGFloat) {
        ctx.setStrokeColor(argbColor(color).cgColor)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.move(to: a)
        ctx.addLine(to: b)
        ctx.strokePath()
    }

    private func radialGradient(_ colors: [UInt32], _ locations: [CGFloat]) -> CGGradient? {
        let cgColors = colors.map { argbColor($0).cgColor } as CFArray
        return CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cgColors, locations: locations)
    }

    private func fillRadial(_ ctx: CGContext, _ center: CGPoint, _ radius: CGFloat, _ colors: [UInt32], _ locations: [CGFloat]) {
        guard radius > 0, let gradient = radialGradient(colors, locations) else { return }
        ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }

    // MARK: Frame

    private func render(_ ctx: CGContext, _ rect: CGRect) {
        let width = rect.width
        let height = rect.height
        if width <= 1 || height <= 1 { return }
        updateWorld()
        let cfg = engine.config
        // Painted field outline and a circle are grounded in the same projection as actors.
        let corners = [V(0.5, 0.5), V(cfg.width - 0.5, 0.5), V(cfg.width - 0.5, cfg.depth - 0.5), V(0.5, cfg.depth - 0.5)].map { project($0) }
        ctx.setLineCap(.butt)
        ctx.setStrokeColor(argbColor(0x60ffffff).cgColor)
        ctx.setLineWidth(1.5)
        ctx.move(to: corners[0])
        for p in corners.dropFirst() { ctx.addLine(to: p) }
        ctx.closePath()
        ctx.strokePath()
        if engine.phase == .circle && engine.circleFormation {
            for i in 0...64 {
                let a = Double(i) * 2 * Double.pi / 64
                let pt = project(V(cfg.width / 2 + cos(a) * 4.5, cfg.depth / 2 + sin(a) * 4.5))
                if i == 0 { ctx.move(to: pt) } else { ctx.addLine(to: pt) }
            }
            ctx.setStrokeColor(argbColor(0x99ffffff).cgColor)
            ctx.setLineWidth(2)
            ctx.strokePath()
        }
        // Only on the called player's own screen; everyone else follows the ball's shadow (LandingRing).
        if LandingRing.visible(engine, ownId) {
            drawLandingRing(ctx, engine.phase == .air ? engine.landing : engine.ball.position)
        }
        let pixel = 1 / max(traitCollection.displayScale, 1)
        for splash in engine.paintSplashes {
            paintEffects.ground(ctx, splash, engine.time, pixel: pixel) { v, z in self.ballPoint(v, z) }
        }
        drawPractice(ctx)
        actorRects.removeAll()
        handPoints.removeAll()
        tags.removeAll()
        let loose = engine.ball.holder == nil && !engine.ball.burst
        if !engine.ball.burst { drawBallShadow(ctx) }
        if let practice = engine.practice {
            for shot in practice.shots where shot.ball.flightId != engine.ball.flightId && !shot.ball.burst {
                drawBallShadow(ctx, shot.ball)
            }
        }
        drawLight(ctx)
        var ballDrawn = false
        let choices = choiceRingsShown()
        let pulse = 0.5 + 0.5 * sin(Double(uptimeMs()) / 700.0 * 2 * Double.pi)
        // Eliminated players stay visible while they walk off; practice hides house players a lesson does not use.
        let shown = engine.actors.filter { a in
            if !EliminationExit.visible(a, engine.time) { return false }
            guard let d = engine.practice else { return true }
            return !a.member.bot || d.stage.cooperative || d.stage.defence || d.stage.skill == .tag || d.stage.skill == .freeze
        }
        let ordered = Kotlin.stableSorted(shown) { EliminationExit.position($0, engine.time).y < EliminationExit.position($1, engine.time).y }
        for a in ordered {
            if loose && !ballDrawn && engine.ball.position.y < EliminationExit.position(a, engine.time).y {
                drawFlyingBall(ctx)
                ballDrawn = true
            }
            // Android 0.40: a ring on the ground goes with its player in depth order: a nearer player hides part of it
            // (the owner, 2026-12-29: the yellow ring was drawn over the player in front, over his hand and hair).
            if choices && a.active && a.member.id != ownId { drawChoiceRing(ctx, a, pulse) }
            if a.member.id == aimLocked && aimSpot != nil { drawLightTarget(ctx, a) }
            drawActor(ctx, a, width, height)
        }
        if loose && !ballDrawn { drawFlyingBall(ctx) }
        // Kotlin draws every practice ball that is not the engine's ball object; flights have unique IDs.
        if let practice = engine.practice {
            for shot in practice.shots where shot.ball.flightId != engine.ball.flightId {
                drawFlyingBall(ctx, shot.ball)
            }
        }
        // During reception zoom, show a translucent locator at the actual ball position
        // if a nearer avatar hides it. This is presentation only: no catch radius or physics change.
        receptionBallLocatorVisible = false
        if loose && receptionZoom.amount > 0.1 && incomingFocus() != nil {
            let ball = engine.ball
            let point = ballPoint(ball.position, ball.height)
            let size = ballSize(ball.position, ball.height)
            let hidden = engine.actors.filter { EliminationExit.visible($0, engine.time) }.contains { actor in
                EliminationExit.position(actor, engine.time).y > ball.position.y && (actorRects[actor.member.id]?.contains(point) ?? false)
            }
            if hidden {
                receptionBallLocatorVisible = true
                let r = size * 0.62
                ctx.setStrokeColor(argbColor(0xffbafff4).cgColor)
                ctx.setLineWidth(2)
                ctx.strokeEllipse(in: CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2))
                ballArt(CGRect(x: point.x - size / 2, y: point.y - size / 2, width: size, height: size), alpha: 195.0 / 255.0)
            }
        }
        // Arena lighting of the ground is drawn by the world renderer; this tints the actors, not the HUD.
        drawLighting(ctx, width, height)
        // Android Spud 0.35: in the morning, evening and night the shade dims the landing ring, so it is drawn again
        // above the shade, but not over the players.
        if engine.config.daylight != .noon && LandingRing.visible(engine, ownId) {
            ctx.saveGState()
            for body in actorRects.values {
                ctx.addRect(rect)
                ctx.addRect(body)
                ctx.clip(using: .evenOdd)
            }
            drawLandingRing(ctx, engine.phase == .air ? engine.landing : engine.ball.position, glow: false)
            ctx.restoreGState()
        }
        drawAim(ctx, rect)
        drawTags(ctx, width, height)
        drawTarget(ctx)
        drawHud(ctx, width, height)
    }

    /// Android `drawPractice`: the tree, ring or island target, the partner's star, the cue above each thrower and the
    /// landing marker of an incoming pass.
    private func drawPractice(_ ctx: CGContext) {
        practiceObstacle = nil
        guard let d = engine.practice else { return }
        let t = d.target
        let skill = d.stage.skill
        if skill == .ring || skill == .ground || skill == .tree || skill == .rebound {
            if skill == .tree || skill == .rebound {
                // The practice tree artwork, 6 m tall, standing on the target point, with drifting glow motes.
                let ground = project(t)
                let top = project(t, 6.0)
                let tall = ground.y - top.y
                let treeSize = art.practiceTree.size
                let treeWidth = treeSize.height > 0 ? tall * treeSize.width / treeSize.height : 0
                art.practiceTree.draw(in: CGRect(x: ground.x - treeWidth / 2, y: top.y, width: treeWidth, height: tall))
                ctx.setFillColor(argbColor(0xbaffec93).cgColor)
                for i in 0...7 {
                    let phase = engine.time * 0.8 + Double(i)
                    let glow = project(V(t.x + sin(phase) * 1.3, t.y), 2.5 + cos(phase * 0.7) * 1.1)
                    ctx.fillEllipse(in: CGRect(x: glow.x - 1.5, y: glow.y - 1.5, width: 3, height: 3))
                }
            }
        }
        if skill == .ring || skill == .ground {
            let isGround = skill == .ground
            let radius = (skill == .tree || skill == .rebound) ? 0.5 : d.radius
            let path = CGMutablePath()
            for i in 0...48 {
                let angle = Double(i) * 2 * Double.pi / 48
                let point = V(t.x + cos(angle) * radius, t.y + (isGround ? sin(angle) * radius : 0.0))
                let pt = project(point, isGround ? 0.24 : (d.targetHeight + sin(angle) * radius) * 2)
                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            practiceObstacle = path.boundingBoxOfPath.insetBy(dx: -5, dy: -5)
            ctx.setLineCap(.butt)
            ctx.setStrokeColor(argbColor(0xff173f55).cgColor)
            ctx.setLineWidth(8)
            ctx.addPath(path)
            ctx.strokePath()
            ctx.setStrokeColor(argbColor(engine.time - d.lastSuccess < 0.6 ? 0xffa5ffd7 : 0xffffdf70).cgColor)
            ctx.setLineWidth(4)
            ctx.addPath(path)
            ctx.strokePath()
        }
        if d.stage.cooperative || d.stage.skill == .tag {
            let at = project(d.partner(engine).position, 3.8)
            text("★", at.x, at.y, 23, 0xffffdf70)
        }
        if d.releaseAt > engine.time {
            for id in d.cue {
                guard let a = engine.actor(id) else { continue }
                let at = project(a.position, 3.7)
                let cue: String
                if d.stage.defence {
                    cue = d.cueHigh ? tr("DUCK ↓", "להתכופף ↓") : tr("JUMP ↑", "לקפוץ ↑")
                } else {
                    cue = tr("Ready!", "מוכנים!")
                }
                text(cue, at.x, at.y, 15, 0xffffdf70)
            }
        }
        if d.shots.contains(where: { $0.incoming }) && !d.stage.defence {
            let pt = project(engine.landing)
            ctx.setStrokeColor(argbColor(0xffa4ffdc).cgColor)
            ctx.setLineWidth(3)
            ctx.strokeEllipse(in: CGRect(x: pt.x - 18, y: pt.y - 7, width: 36, height: 14))
        }
    }

    /// Android `practiceInstruction`: the briefing names the lesson and the top HUD shows goal and hearts, so the live
    /// coach names the control mode and ball, then only the gesture (it fits even short landscape screens).
    func practiceInstruction(_ d: SpudPractice) -> String {
        let action: String
        if engine.time < engine.infoUntil && !Kotlin.isBlank(engine.infoEn) {
            action = tr(engine.infoEn, engine.infoHe)
        } else if d.stage.skill == .freeze {
            action = d.freezeReady ? tr("SPUD · stay still", "עמודו · עצרו במקום") : tr("RUN · drag to move", "רוצו · גררו לתנועה")
        } else if d.stage.skill == .call && engine.ball.holder == ownId {
            action = tr("Tap the starred partner, then swipe up from your ball or on ↑", "געו בשותף המסומן ואז החליקו מעלה מהכדור או על ↑")
        } else if d.stage.defence {
            switch d.stage.skill {
            case .duck: action = tr("Double-tap to duck", "נגיעה כפולה לכיפוף")
            case .jump: action = tr("Tap Jump at the right moment", "געו בקפיצה ברגע הנכון")
            case .move: action = tr("Drag to move aside", "גררו כדי לזוז הצדה")
            default: action = tr("Move, jump or duck", "זוזו, קפצו או התכופפו")
            }
        } else if d.stage.throwing && engine.ball.holder == ownId {
            action = tr(PracticeGuidance.live(d.stage, engine.config.throwMode, false), PracticeGuidance.live(d.stage, engine.config.throwMode, true))
        } else if d.stage.skill == .catching && d.stage.moving {
            action = tr("Drag to the marker, then tap Catch as the ball arrives.", "גררו לסימון וגעו בתפיסה כשהכדור מגיע.")
        } else if [DrillSkill.tree, .ring, .ground, .tag, .call].contains(d.stage.skill) {
            action = tr("Watch where your throw goes. Adjust your next throw.", "עקבו אחרי הכדור והתאימו את הזריקה הבאה.")
        } else {
            // Bug report 2026-11-22 (10.2): no promised duration (the window is `CatchPhysics.HUMAN_WINDOW`).
            action = tr(SpudIOSText.catchBrief, "געו בתפיסה כשהכדור מגיע, לפני שהוא נוגע בקרקע.")
        }
        return tr(engine.config.throwMode.en, engine.config.throwMode.he) + " · " + tr(engine.config.ball.en, engine.config.ball.he) + "\n" + action
    }

    /// The aim line, kept off every character (Android `clipOutRect` of each actor).
    private func drawAim(_ ctx: CGContext, _ area: CGRect) {
        // Android 0.40: not while the light shows where the throw goes.
        guard engine.canAim(ownId), let mine = engine.actor(ownId), engine.practice == nil, engine.config.throwMode == .standard, aimSpot == nil else { return }
        ctx.saveGState()
        for body in actorRects.values {
            ctx.addRect(area)
            ctx.addRect(body)
            ctx.clip(using: .evenOdd)
        }
        let origin = handPoints[ownId] ?? project(mine.position, 1.2)
        let end = ballPoint(mine.position + mine.direction * 4.5, 1.1)
        ctx.setStrokeColor(argbColor(0xffffe466).cgColor)
        ctx.setLineWidth(3)
        ctx.setLineCap(.round)
        ctx.setLineDash(phase: 0, lengths: [8, 6])
        ctx.move(to: origin)
        ctx.addLine(to: end)
        ctx.strokePath()
        ctx.setLineDash(phase: 0, lengths: [])
        ctx.restoreGState()
    }

    private func drawHud(_ ctx: CGContext, _ width: CGFloat, _ height: CGFloat) {
        let mine = engine.actor(ownId)
        let cfg = engine.config
        let rules = cfg.rules
        let top = CGRect(x: 12, y: 7, width: width - 24, height: (wide ? 53 : 62) - 7)
        panel(ctx, top)
        let rtl = AppText.rtl
        backRect = CGRect(x: rtl ? top.maxX - 52 : top.minX, y: top.minY, width: 52, height: top.height)
        rotateRect = CGRect(x: rtl ? backRect.minX - 50 : backRect.maxX + 2, y: top.minY, width: 48, height: top.height)
        // Bug report 2026-11-22 (3.4): the touch area stays the bar's height, but the drawn button is a compact face
        // inside it (room above and below), with the rotate symbol centred on it both ways.
        let rotateFace = rotateRect.insetBy(dx: 5, dy: wide ? 6 : 8)
        ctx.setFillColor(argbColor(0xe01b5668).cgColor)
        ctx.addPath(UIBezierPath(roundedRect: rotateFace, cornerRadius: 12).cgPath)
        ctx.fillPath()
        if let symbol = UIImage(systemName: "arrow.clockwise", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .bold))?
            .withTintColor(.white, renderingMode: .alwaysOriginal) {
            let s = symbol.size
            symbol.draw(in: CGRect(x: rotateFace.midX - s.width / 2, y: rotateFace.midY - s.height / 2, width: s.width, height: s.height))
        }
        let cx = backRect.midX
        let cy = backRect.midY
        let arrow: CGFloat = rtl ? -5 : 5
        for outline in [true, false] {
            let color: UInt32 = outline ? 0xfffff6df : 0xffff5b86
            let stroke: CGFloat = outline ? 6 : 3.5
            line(ctx, CGPoint(x: cx + arrow, y: cy - 9), CGPoint(x: cx - arrow, y: cy), color, stroke)
            line(ctx, CGPoint(x: cx - arrow, y: cy), CGPoint(x: cx + arrow, y: cy + 9), color, stroke)
        }
        let turnText: String
        if let practice = engine.practice {
            turnText = "\(practice.successes) / \(practice.goal)"
        } else if cfg.turns == 0 {
            turnText = tr("Turn \(engine.turn) · ∞", "תור \u{2066}\(engine.turn) · ∞\u{2069}")
        } else {
            turnText = tr("Turn \(engine.turn) / \(cfg.turns)", "תור \u{2066}\(engine.turn) / \(cfg.turns)\u{2069}")
        }
        let penaltyText: String
        if let practice = engine.practice {
            penaltyText = "♥ \(3 - practice.mistakes)"
        } else {
            penaltyText = mine.map { tr("Penalty: ", "חובה: ") + RuleText.score($0, rules) } ?? "—"
        }
        // Reserve the real translated score width instead of letting it collide with
        // the centered turn counter on compact Spanish/Dutch displays.
        let textLeft = rtl ? top.minX + 15 : rotateRect.maxX + 8
        let textRight = rtl ? rotateRect.minX - 8 : top.maxX - 15
        let available = max(textRight - textLeft - 10, 1)
        let needed = measure(turnText, 17) + measure(penaltyText, 17)
        let hudSize = 17 * min(1, available / max(needed, 1))
        let turnWidth = measure(turnText, hudSize)
        let penaltyWidth = measure(penaltyText, hudSize)
        let turnLeft = rtl ? textLeft + penaltyWidth + 10 : textLeft
        let turnRight = rtl ? textRight : textRight - penaltyWidth - 10
        let low = turnLeft + turnWidth / 2
        let high = max(turnRight - turnWidth / 2, low)
        let turnCenter = min(max(width / 2, low), high)
        text(turnText, turnCenter, top.midY + 6, hudSize)
        text(penaltyText, rtl ? textLeft : textRight, top.midY + 6, hudSize, 0xffffc6cb, right: !rtl, left: rtl)
        var instructionText = instruction()
        // The result of a throw is shown once: when the instruction box already says it (the throw is being resolved,
        // or this player is out), the boxes under it keep their own text (Android AmuduView, 2026-11-29: the store
        // picture showed "You caught the ball! The thrower gets a penalty." twice).
        let feedback = feedbackText()
        let resultAbove = !feedback.isEmpty && instructionText.contains(feedback)
        let seconds = engine.countdownSeconds()
        if seconds >= 0 && seconds <= 5 {
            instructionText += "\n" + (engine.actor(engine.actionActor).map { RuleText.name($0, ownId) } ?? "") + " · " + String(seconds)
        }
        if engine.phase == .aim && engine.thrower == ownId && cfg.stepsAfterCall > 0 {
            let steps = engine.stepRemaining / (min(cfg.width, cfg.depth) * cfg.stepLengthFraction)
            instructionText += "\n" + stepsLeftText(steps)
        }
        // Bug report 2026-11-22: landscape boxes are as tall as their text plus a little (5.2: "You are watching" had
        // 13 points above and below its one line); the portrait box may grow to the top of the field for a long text.
        // Android 0.40 (45d4976): a long text is a little smaller, in 0.5 steps down to 12, until it fits its box: in
        // landscape under the box's lowest bottom, in portrait in the usual box (the Aim and Throw texts and the Hebrew
        // "choose a player" text were cut at the top and the bottom on a phone in landscape). Kept per text and screen.
        let boxBottom = height - (engine.practice == nil ? 196 * ui : 166)
        let fitKey = "\(instructionText)/\(width)/\(height)/\(wide)/\(boxBottom)"
        let instructionSize: CGFloat
        if let fit = instructionFit, fit.key == fitKey {
            instructionSize = fit.size
        } else {
            // Android 0.41: on a tablet (ui, the short side 600 points or more: an iPad at regular width, never an
            // iPhone) the text is 1.3x like the controls, and in portrait the box fits its text with a phone's padding.
            var size: CGFloat = 16 * ui
            if wide {
                while size > 12 && 64 + paragraphHeight(instructionText, sideWidth - 12, size) + 14 > boxBottom { size -= 0.5 }
            } else {
                while size > 12 && paragraphHeight(instructionText, width - 28, size) + 10 > height * 0.215 - 72 { size -= 0.5 }
            }
            instructionFit = (fitKey, size)
            instructionSize = size
        }
        let instructionBox: CGRect
        if wide {
            // Android 0.37: in a match it ends above the return button and the joystick's caption.
            let bottom = min(boxBottom, 64 + paragraphHeight(instructionText, sideWidth - 12, instructionSize) + 12)
            instructionBox = CGRect(x: 12, y: 64, width: sideWidth - 12, height: max(bottom - 64, 1))
        } else {
            let need = paragraphHeight(instructionText, width - 28, instructionSize) + 8
            let most = max(fieldTop() - 6 - 72, 1)
            let textHeight = paragraphHeight(instructionText, width - 28, instructionSize)
            instructionBox = CGRect(x: 14, y: 72, width: width - 28,
                                    height: ArenaView.portraitHintHeight(height: height, text: textHeight, need: need, most: most, ui: ui))
        }
        // Android 0.38: under "Game over!" no instructions: in landscape their box showed beside it.
        if engine.result == nil || engine.practice != nil {
            panel(ctx, instructionBox, 0xf066b9ef)
            paragraph(instructionText, instructionBox, instructionSize, 0xff102940, center: false)
        }
        hudRects.removeAll()
        hud(instructionBox)
        if engine.practice != nil {
            drawPracticeControls(ctx, width, height, instructionBox, resultAbove, mine)
        } else {
            drawGameControls(ctx, width, height, instructionBox, resultAbove, mine)
        }
        drawBubbles(ctx, width)
        drawGameOver(ctx, width, height)
    }

    private func hud(_ r: CGRect) {
        if !r.isEmpty { hudRects.append(r) }
    }

    /// Android 0.41 `layoutPracticeBall`: where a challenge's ball controls go (the ↑ pad, or Aim with Throw beside it),
    /// bottom right, in portrait above the line at the bottom. Set before the view is framed, also on the first frame, so
    /// the player never starts under them and slides out.
    private func layoutPracticeBall() {
        let width = bounds.width
        let height = bounds.height
        let s = ui
        let tossing = tossControls()
        let aiming = aimControls()
        padR = tossing || aiming ? 48 * s : 0
        pad = CGPoint(x: width - 14 * s - padR, y: (wide ? height - 14 * s : height * 0.865 - 10) - padR)
        throwRect = .zero
        if aiming {
            let r = 28 * s
            let d = (padR + r + 24 * s) * 0.7071
            throwRect = CGRect(x: pad.x - d - r, y: pad.y - d - r, width: r * 2, height: r * 2)
        }
    }

    /// Android 0.37 `drawPracticeControls`: challenges keep their own controls: drag to run, tap to catch, a Jump button
    /// where the view switch is.
    private func drawPracticeControls(_ ctx: CGContext, _ width: CGFloat, _ height: CGFloat, _ instructionBox: CGRect, _ resultAbove: Bool,
                                      _ mine: GameActor?) {
        let cfg = engine.config
        let rules = cfg.rules
        stickR = 0
        // Android 0.41: the game's own ball controls where a challenge teaches them (the owner, 2026-12-29): the ↑ pad for
        // the call, Aim and Throw for a throw at the target.
        layoutPracticeBall()
        let tossing = tossControls()
        let aiming = aimControls()
        if engine.phase == .shout && engine.called == ownId {
            shoutRect = wide ? CGRect(x: 12, y: height - 122, width: sideWidth - 12, height: 52)
                : CGRect(x: width * 0.2, y: height * 0.86, width: width * 0.6, height: height * 0.08)
            panel(ctx, shoutRect, 0xffffe05e)
            text(RuleText.call(rules), shoutRect.midX, shoutRect.midY + 9, 26, 0xff173047)
        } else {
            shoutRect = .zero
            let status: String
            if !cfg.practiceLesson.isEmpty {
                status = LearningCopy.get("lesson_status")
            } else if engine.practice != nil {
                status = tr("Practice at your own pace · progress is saved", "מתאמנים בקצב שלכם · ההתקדמות נשמרת")
            } else if engine.time < engine.infoUntil && !resultAbove {
                status = feedbackText()
            } else if mine?.active == false {
                // A player who is out cannot run or catch: no running hint (bug report 2026-11-22, 5.x).
                status = ""
            } else {
                status = tr("Drag to run · Time your catch\nJump low balls · Duck high balls", "גררו לריצה · תזמנו את התפיסה\nקפצו מעל כדור נמוך · התכופפו מתחת לגבוה")
            }
            let r: CGRect
            if wide {
                // Bug report 2026-11-22 (5.1, 5.3): the status ends above the box drawn at height - 122 (the "Out"
                // box, the call or "Choose player"), which used to cover its last lines.
                let lowerBoxShown = mine?.active == false || (engine.phase == .circle && engine.thrower == ownId)
                let limit = lowerBoxShown ? height - 130 : height - 66
                let statusTop = instructionBox.maxY + 8
                let statusBottom = min(limit, instructionBox.maxY + 20 + paragraphHeight(status, sideWidth - 12, 14 * ui))
                r = CGRect(x: 12, y: statusTop, width: sideWidth - 12, height: max(statusBottom - statusTop, 0))
            } else {
                // Bug report 2026-11-22 (3.2): the box ends 6 points above the view button and grows upwards to hold
                // its text (never above the action bar's top).
                let bottom = height - 50
                let need = paragraphHeight(status, width - 24, 14 * ui) + 8
                let topEdge = max(min(height * 0.865, bottom - need), height * 0.795)
                r = CGRect(x: 12, y: topEdge, width: width - 24, height: max(bottom - topEdge, 1))
            }
            // In landscape the thrower's "Choose player" button takes this place.
            if !status.isEmpty && r.height > 8 && !(wide && engine.phase == .circle && engine.thrower == ownId) {
                panel(ctx, r)
                paragraph(status, r, 14 * ui, center: false)
            }
        }
        returnRect = .zero
        if let mine, !mine.active {
            shoutRect = .zero
            // Bug report 2026-11-22 (5.4): the same 14-point, reading-edge text as the status above it; in landscape the
            // box is as tall as its text and ends above the view button.
            let showResult = engine.time < engine.infoUntil && !resultAbove
            // Android 0.37: an empty feedback text (a pick-up note that ended) falls back to the panel's own label.
            let shownFeedback = showResult ? feedbackText() : ""
            let outText = shownFeedback.isEmpty ? (rules == .spud ? RuleText["spudOut"] : RuleText["askReturn"]) : shownFeedback
            let outHeight = wide ? max(44, paragraphHeight(outText, sideWidth - 12, 14) + 14) : 0
            let box = wide ? CGRect(x: 12, y: height - 66 - outHeight, width: sideWidth - 12, height: outHeight)
                : CGRect(x: 12, y: height * 0.855, width: width - 24, height: height - 50 - height * 0.855)
            let canRequest = rules == .nicknames && mine.returnAttempts < cfg.returnAttemptLimit && !mine.returnQueued && engine.returnTarget != ownId
            let label: String
            if rules == .spud {
                label = RuleText["spudOut"]
            } else if mine.returnQueued || engine.returnTarget == ownId {
                label = RuleText["queued"]
            } else if !canRequest {
                label = RuleText["noRequests"]
            } else {
                label = RuleText["askReturn"]
            }
            panel(ctx, box, canRequest ? 0xffe91e63 : 0xff173047)
            paragraph(shownFeedback.isEmpty ? label : shownFeedback, box, 14, center: false)
            returnRect = canRequest ? box : .zero
        }
        // Bug report 2026-11-22 (3.3): 8 points under the bottom buttons in portrait (3 before).
        cameraRect = CGRect(x: 12, y: height - (wide ? 60 : 44), width: (wide ? sideWidth - 49 : width - 70) - 12, height: wide ? 48 : 36)
        if engine.practice == nil {
            panel(ctx, cameraRect, 0xe01b5668)
            paragraph(playerCamera ? tr("Your view · switch", "המבט שלכם · החלפה") : tr("Action view · switch", "מבט כללי · החלפה"), cameraRect, 13)
        }
        jumpRect = .zero
        catchRect = .zero
        duckRect = .zero
        let actionPhases: [Phase] = [.retrieve, .shout, .aim, .flight]
        // Only buttons that can help now (owner, 2026-12-18): the called player gets one Catch or Pick up button; the
        // thrower has nothing to catch once the ball is away; nobody else can pick up the called player's ball.
        let callerAction = (engine.phase == .air || engine.phase == .retrieve) && engine.called == ownId
        let defending = engine.phase == .shout || engine.phase == .aim || (engine.phase == .flight && engine.thrower != ownId)
        if engine.practice == nil, let mine, mine.active, engine.ball.holder != ownId, callerAction || defending {
            let bar = wide ? CGRect(x: sideWidth + 12, y: height - 60, width: width - 12 - (sideWidth + 12), height: 48)
                : CGRect(x: 12, y: height * 0.795, width: width - 24, height: height * 0.855 - height * 0.795)
            let actionEnabled = (engine.phase == .air || actionPhases.contains(engine.phase)) && engine.ball.holder != ownId
            let callCatch = callerAction
            let count = callCatch ? 1 : 3
            let cell = (bar.width - 6 * CGFloat(count - 1)) / CGFloat(count)
            var cells: [CGRect] = []
            for i in 0..<count {
                cells.append(CGRect(x: bar.minX + CGFloat(i) * (cell + 6), y: bar.minY, width: cell, height: bar.height))
            }
            catchRect = cells[0]
            if !callCatch {
                jumpRect = cells[1]
                duckRect = cells[2]
            }
            for r in cells { panel(ctx, r, actionEnabled ? 0xffffdf70 : 0xff93a0a8) }
            paragraph(engine.phase == .retrieve ? tr("Pick up", "איסוף") : tr("Catch", "תפיסה"), catchRect, 16, 0xff173047)
            if !callCatch {
                paragraph(tr("Jump ↑", "קפיצה ↑"), jumpRect, 16, 0xff173047)
                paragraph(tr("Duck", "כיפוף"), duckRect, 16, 0xff173047)
            }
            if !actionEnabled {
                jumpRect = .zero
                catchRect = .zero
                duckRect = .zero
            }
        }
        if let d = engine.practice {
            if d.allowsJump {
                var r = cameraRect
                if !wide { r = CGRect(x: r.minX, y: r.maxY - 52, width: r.width, height: 52) }
                jumpRect = r
                panel(ctx, jumpRect, 0xffffdf70)
                paragraph(tr("Jump ↑", "קפיצה ↑"), jumpRect, 18, 0xff173047)
            }
            cameraRect = .zero
        }
        if engine.phase == .circle && engine.thrower == ownId {
            rosterRect = wide ? CGRect(x: 12, y: height - 122, width: sideWidth - 12, height: 48)
                : CGRect(x: width - 137, y: height * 0.235, width: 125, height: 38)
            panel(ctx, rosterRect, 0xee20777c)
            text(tr("Choose player", "בחירת שחקן"), rosterRect.midX, rosterRect.midY + 5, 13)
        } else {
            rosterRect = .zero
        }
        if engine.practice == nil && speechAvailable {
            chatRect = wide ? CGRect(x: sideWidth - 44, y: height - 60, width: 44, height: 48) : CGRect(x: width - 57, y: height - 44, width: 45, height: 36)
            panel(ctx, chatRect, 0xc5173049)
            ctx.setFillColor(UIColor.white.cgColor)
            for i in -1...1 {
                let dotX = chatRect.midX + CGFloat(i) * 6
                ctx.fillEllipse(in: CGRect(x: dotX - 1.8, y: chatRect.midY - 1.8, width: 3.6, height: 3.6))
            }
        } else {
            chatRect = .zero
        }
        if tossing { drawTossPad(ctx) }
        if aiming { drawAimPad(ctx) }
        if padR > 0 { hud(CGRect(x: pad.x - padR, y: pad.y - padR - 22 * ui, width: padR * 2, height: padR * 2 + 22 * ui)) }
        hud(throwRect)
    }

    /// Android 0.37 `centred`: one line of text centred on its glyphs (not on the font's line box) in `r`, smaller if it
    /// would not fit, with an optional outline.
    private func centred(_ ctx: CGContext, _ s: String, _ r: CGRect, _ size: CGFloat, _ color: UInt32 = 0xffffffff, outline: UInt32 = 0) {
        if s.isEmpty || r.isEmpty { return }
        let room = r.width - 10
        var fitted = size
        let natural = measure(s, size)
        if natural > room && natural > 0 { fitted = size * max(0.62, room / natural) }
        let f = font(fitted)
        let shaped = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f]) as CFAttributedString)
        let ink = CTLineGetBoundsWithOptions(shaped, .useGlyphPathBounds)
        if ink.isNull || ink.isEmpty { return }
        // The ink is measured up from the baseline: its middle goes on the middle of the rectangle.
        let baseline = r.midY + (ink.minY + ink.maxY) / 2
        let width = measure(s, fitted)
        let origin = CGPoint(x: r.midX - width / 2, y: baseline - f.ascender)
        if outline != 0 {
            let stroke: [NSAttributedString.Key: Any] = [.font: f, .strokeColor: argbColor(outline), .strokeWidth: 3 / fitted * 100]
            (s as NSString).draw(at: origin, withAttributes: stroke)
        }
        (s as NSString).draw(at: origin, withAttributes: [.font: f, .foregroundColor: argbColor(color)])
    }

    /// Android 0.37 `roundButton`.
    private func roundButton(_ ctx: CGContext, _ r: CGRect, _ fill: UInt32) {
        let radius = r.width / 2
        ctx.setFillColor(argbColor(0x66000000).cgColor)
        ctx.fillEllipse(in: CGRect(x: r.midX - radius, y: r.midY + 2.5 - radius, width: radius * 2, height: radius * 2))
        ctx.setFillColor(argbColor(fill).cgColor)
        ctx.fillEllipse(in: r)
        ctx.setStrokeColor(argbColor(0xff173047).cgColor)
        ctx.setLineWidth(2.5)
        ctx.strokeEllipse(in: r.insetBy(dx: 1.25, dy: 1.25))
    }

    /// Android 0.37 `RectF.hit`: round buttons of a match are hit within their circle (a little beyond it).
    private func hit(_ r: CGRect, _ p: CGPoint) -> Bool {
        if r.isEmpty { return false }
        if engine.practice == nil && abs(r.width - r.height) < 1 { return distance2D(p.x - r.midX, p.y - r.midY) <= r.width * 0.56 }
        return r.contains(p)
    }

    /// Android 0.37 `stickRuns`: whether the joystick runs (or looks around): the player may run now.
    private func stickRuns() -> Bool {
        return engine.practice == nil && engine.actor(ownId)?.active == true && engine.canMove(ownId) && !networkWaiting && !readyWaiting &&
            engine.result == nil
    }

    private func stickVisible() -> Bool { return engine.practice == nil && engine.result == nil }

    /// Android 0.37 `drawGameControls`: the game's controls, like the games in the owner's two example videos
    /// (2026-12-23): a fixed joystick at the bottom left, Catch big at the bottom right with Jump and Duck smaller beside
    /// it, Phrases between them; the view switch at the top of the field, and "Back to auto view" there after looking
    /// around.
    private func drawGameControls(_ ctx: CGContext, _ width: CGFloat, _ height: CGFloat, _ instructionBox: CGRect, _ resultAbove: Bool,
                                  _ mine: GameActor?) {
        // Android 0.38: after the end only the "Game over!" box: the buttons can do nothing now (and Phrases showed
        // under the box).
        if engine.result != nil {
            shoutRect = .zero; returnRect = .zero; chatRect = .zero; cameraRect = .zero
            catchRect = .zero; jumpRect = .zero; duckRect = .zero; throwRect = .zero
            padR = 0
            return
        }
        let cfg = engine.config
        let rules = cfg.rules
        let s = ui
        let margin = 14 * s
        stickR = 48 * s
        stick = CGPoint(x: margin + stickR, y: height - margin - stickR)
        let big = 40 * s
        let small = 27 * s
        let reach = 78 * s
        let cx = width - margin - big
        let cy = height - margin - big
        let clusterLeft = cx - reach - small
        // Android 0.40: the ball's pad on the right, as big and as high as the joystick on the left; Throw up and to its left.
        let tossing = tossControls()
        let aiming = aimControls()
        padR = tossing || aiming ? stickR : 0
        pad = CGPoint(x: width - margin - stickR, y: stick.y)
        throwRect = .zero
        if aiming {
            let r = 28 * s
            let d = (stickR + r + 24 * s) * 0.7071
            throwRect = CGRect(x: pad.x - d - r, y: pad.y - d - r, width: r * 2, height: r * 2)
        }
        // Phrases, between the joystick and the buttons on the right (portrait), beside the side column (landscape).
        let phraseLabel = tr("Phrases", "משפטים")
        let phraseW = measure(phraseLabel, 14 * s) + 26 * s
        let phraseH = 40 * s
        chatRect = .zero
        if mine?.active == true {
            if wide {
                chatRect = CGRect(x: sideWidth + 12, y: height - 12 - phraseH, width: phraseW, height: phraseH)
            } else {
                let left = stick.x + stickR + 8
                let right = clusterLeft - 8
                let mid = (left + right) / 2
                let half = min(phraseW, right - left) / 2
                chatRect = CGRect(x: mid - half, y: cy - phraseH / 2, width: half * 2, height: phraseH)
            }
        }
        // SPUD! for the called player (Android 0.41, the owner, 2026-12-29): as wide as its word, never over Phrases. When
        // the throw may come before it (Aim and Throw are out), it stands above them, in the empty space there; otherwise
        // where Catch is.
        shoutRect = .zero
        if engine.phase == .shout && engine.called == ownId && mine?.active == true {
            let word = RuleText.call(rules)
            let size = 22 * s
            let room = width - margin - (chatRect.isEmpty ? margin : chatRect.maxX + 10 * s)
            let w = min(measure(word, size) + 32 * s, aiming ? width * 0.5 : room)
            let h = 50 * s
            if aiming {
                let bottom = min(throwRect.minY, pad.y - padR - 22 * s) - 12 * s
                shoutRect = CGRect(x: width - margin - w, y: bottom - h, width: w, height: h)
            } else {
                shoutRect = CGRect(x: width - margin - w, y: height - margin - h, width: w, height: h)
            }
            panel(ctx, shoutRect, 0xffffe05e)
            centred(ctx, word, shoutRect, size, 0xff173047)
            hud(shoutRect)
        }
        returnRect = .zero
        if let mine, !mine.active {
            let box = wide ? CGRect(x: 12, y: height - 190 * s, width: sideWidth - 12, height: 52 * s)
                : CGRect(x: 12, y: height - bandHeight() - 64, width: width - 24, height: 58)
            let canRequest = rules == .nicknames && mine.returnAttempts < cfg.returnAttemptLimit && !mine.returnQueued && engine.returnTarget != ownId
            let label: String
            if rules == .spud {
                label = RuleText["spudOut"]
            } else if mine.returnQueued || engine.returnTarget == ownId {
                label = RuleText["queued"]
            } else if !canRequest {
                label = RuleText["noRequests"]
            } else {
                label = RuleText["askReturn"]
            }
            panel(ctx, box, canRequest ? 0xffe91e63 : 0xff173047)
            // An empty feedback text (a pick-up note that ended) falls back to the panel's own label.
            let shownFeedback = engine.time < engine.infoUntil && !resultAbove ? feedbackText() : ""
            paragraph(shownFeedback.isEmpty ? label : shownFeedback, box, 15)
            hud(box)
            returnRect = canRequest ? box : .zero
        }
        // What just happened (a miss, a penalty): over the bottom of the field in portrait, under the instructions in
        // landscape.
        let feedback = engine.time < engine.infoUntil && !resultAbove ? feedbackText() : ""
        if !feedback.isEmpty && mine?.active != false {
            if wide {
                let r = CGRect(x: 12, y: instructionBox.maxY + 8, width: sideWidth - 12, height: 20 + paragraphHeight(feedback, sideWidth - 12, 14 * s))
                if r.maxY <= height - 196 * s && !(engine.phase == .circle && engine.thrower == ownId) {
                    panel(ctx, r)
                    paragraph(feedback, r, 14 * s, center: false)
                    hud(r)
                }
            } else {
                // Android 0.40: above Throw when it is there.
                let bottom = min(height - bandHeight() - 6, throwRect.isEmpty ? .greatestFiniteMagnitude : throwRect.minY - 6,
                                 shoutRect.isEmpty ? .greatestFiniteMagnitude : shoutRect.minY - 6)
                let need = paragraphHeight(feedback, width - 24, 14 * s) + 20
                let r = CGRect(x: 12, y: bottom - need, width: width - 24, height: need)
                panel(ctx, r, 0xe6173049)
                paragraph(feedback, r, 14 * s, center: false)
                hud(r)
            }
        }
        // The view: switch it, or come back to the game's own view after looking around.
        let cameraLabel = manualActive ? tr("Back to auto view", "חזרה למבט האוטומטי")
            : (playerCamera ? tr("Your view · switch", "המבט שלכם · החלפה") : tr("Action view · switch", "מבט כללי · החלפה"))
        let cameraWidth = min(measure(cameraLabel, 13 * s) + 28 * s, width * 0.62)
        let pill = 36 * s
        cameraRect = wide ? CGRect(x: width - 12 - cameraWidth, y: 64, width: cameraWidth, height: pill)
            : CGRect(x: 12, y: fieldTop() + 6, width: cameraWidth, height: pill)
        panel(ctx, cameraRect, manualActive ? 0xf2ffd166 : 0xe01b5668)
        centred(ctx, cameraLabel, cameraRect, 13 * s, manualActive ? 0xff173047 : 0xffffffff)
        // Phrases: always there for a player in the game (the owner, 2026-12-23: "we didn't see the sentences"); placed above.
        if !chatRect.isEmpty {
            panel(ctx, chatRect, 0xe6173049)
            ctx.setStrokeColor(argbColor(0x99ffffff).cgColor)
            ctx.setLineWidth(1.5)
            ctx.addPath(UIBezierPath(roundedRect: chatRect, cornerRadius: 18).cgPath)
            ctx.strokePath()
            centred(ctx, phraseLabel, chatRect, 14 * s)
        }
        // Catch, and Jump and Duck when a ball may come at this player; only Catch (or Pick up) for the called player.
        jumpRect = .zero
        catchRect = .zero
        duckRect = .zero
        let callerAction = (engine.phase == .air || engine.phase == .retrieve) && engine.called == ownId
        let defending = engine.phase == .shout || engine.phase == .aim || (engine.phase == .flight && engine.thrower != ownId)
        if let mine, mine.active, engine.ball.holder != ownId, callerAction || defending {
            catchRect = CGRect(x: cx - big, y: cy - big, width: big * 2, height: big * 2)
            roundButton(ctx, catchRect, 0xffffdf70)
            centred(ctx, engine.phase == .retrieve ? tr("Pick up", "איסוף") : tr("Catch", "תפיסה"), catchRect, 16 * s, 0xff173047)
            if !callerAction {
                let jx = cx - reach * 0.7071
                let jy = cy - reach * 0.7071
                jumpRect = CGRect(x: jx - small, y: jy - small, width: small * 2, height: small * 2)
                let dx = cx - reach
                duckRect = CGRect(x: dx - small, y: cy - small, width: small * 2, height: small * 2)
                roundButton(ctx, jumpRect, 0xffffeaa0)
                centred(ctx, tr("Jump ↑", "קפיצה ↑"), jumpRect, 12 * s, 0xff173047)
                roundButton(ctx, duckRect, 0xffffeaa0)
                centred(ctx, tr("Duck", "כיפוף"), duckRect, 12 * s, 0xff173047)
            }
        }
        if engine.phase == .circle && engine.thrower == ownId {
            rosterRect = wide ? CGRect(x: 12, y: height - 190 * s, width: sideWidth - 12, height: 48 * s)
                : CGRect(x: width - 137, y: height * 0.235, width: 125, height: 38)
            panel(ctx, rosterRect, 0xee20777c)
            centred(ctx, tr("Choose player", "בחירת שחקן"), rosterRect, 13)
        } else {
            rosterRect = .zero
        }
        if tossing { drawTossPad(ctx) }
        if aiming { drawAimPad(ctx) }
        if padR > 0 { hud(CGRect(x: pad.x - padR, y: pad.y - padR - 22 * ui, width: padR * 2, height: padR * 2 + 22 * ui)) }
        hud(throwRect)
        drawStick(ctx)
    }

    /// Android 0.40 `tossControls`: your throw up: in the circle, with the ball. Before a player is chosen the ↑ pad is
    /// dim, as a swipe does nothing yet.
    /// Also in the challenges that teach it (the call), so they teach the game's own controls (Android 0.41, the owner,
    /// 2026-12-29).
    private func tossControls() -> Bool {
        let taught = engine.practice == nil || (engine.practice?.stage.skill == .call && engine.ball.holder == ownId)
        return engine.result == nil && engine.phase == .circle && engine.thrower == ownId &&
            engine.actor(ownId)?.active == true && !networkWaiting && !readyWaiting && taught
    }

    /// Android 0.41 `aimControls`: Aim and Throw: your throw at the others, after SPUD!, and before it when SPUD! is not
    /// required (you may throw at once: the owner, 2026-12-29). Also in the challenges that teach throwing, at their target.
    private func aimControls() -> Bool {
        let phaseOK = engine.phase == .aim || (engine.phase == .shout && engine.practice == nil && !engine.config.requireCall)
        let taught = engine.practice.map { $0.stage.throwing && $0.stage.skill != .call } ?? true
        return engine.result == nil && engine.canAim(ownId) && !networkWaiting && !readyWaiting && phaseOK && taught
    }

    /// Android 0.40 `padBase`: the base of a stick or pad: the same look as the joystick's.
    private func padBase(_ ctx: CGContext, _ alpha: CGFloat) {
        let r = padR
        ctx.setFillColor(argbColor(0x00102840 | (UInt32(0x66 * alpha) << 24)).cgColor)
        ctx.fillEllipse(in: CGRect(x: pad.x - r, y: pad.y - r, width: r * 2, height: r * 2))
        ctx.setStrokeColor(argbColor(0x00ffffff | (UInt32(0xb8 * alpha) << 24)).cgColor)
        ctx.setLineWidth(2.5)
        ctx.strokeEllipse(in: CGRect(x: pad.x - r + 1.25, y: pad.y - r + 1.25, width: r * 2 - 2.5, height: r * 2 - 2.5))
    }

    /// Android 0.40 `padCaption`: where the joystick's caption is, on the other side.
    private func padCaption(_ ctx: CGContext, _ text: String, _ alpha: CGFloat) {
        let box = CGRect(x: pad.x - padR * 1.4, y: pad.y - padR - 22 * ui, width: padR * 2.8, height: 18 * ui)
        centred(ctx, text, box, 12 * ui, 0x00ffffff | (UInt32(255 * alpha) << 24), outline: 0x00102840 | (UInt32(0xcc * alpha) << 24))
    }

    /// Android 0.40 `upArrow`: an arrow up, its tip at `tipY`, `size` tall.
    private func upArrow(_ ctx: CGContext, _ x: CGFloat, _ tipY: CGFloat, _ size: CGFloat, _ fill: UInt32, _ edge: UInt32) {
        let w = size * 0.62
        let shaft = size * 0.26
        let head = size * 0.52
        let path = CGMutablePath()
        path.move(to: CGPoint(x: x, y: tipY))
        path.addLine(to: CGPoint(x: x + w / 2, y: tipY + head))
        path.addLine(to: CGPoint(x: x + shaft / 2, y: tipY + head))
        path.addLine(to: CGPoint(x: x + shaft / 2, y: tipY + size))
        path.addLine(to: CGPoint(x: x - shaft / 2, y: tipY + size))
        path.addLine(to: CGPoint(x: x - shaft / 2, y: tipY + head))
        path.addLine(to: CGPoint(x: x - w / 2, y: tipY + head))
        path.closeSubpath()
        ctx.setFillColor(argbColor(fill).cgColor)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.setStrokeColor(argbColor(edge).cgColor)
        ctx.setLineWidth(2)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.setLineJoin(.miter)
    }

    /// Android 0.40 `drawTossPad`: the ↑ pad: swipe up on it to throw the ball up, as from the ball; the arrow follows
    /// the finger up.
    private func drawTossPad(_ ctx: CGContext) {
        let ready = !Kotlin.isBlank(engine.selected)
        let alpha: CGFloat = ready ? 1 : 0.45
        padBase(ctx, alpha)
        let lift = padTouch != nil && !padAiming ? min(max(-padKnob.y, 0), padR * 0.5) : 0
        let size = padR * 1.05
        let a = UInt32(255 * alpha) << 24
        upArrow(ctx, pad.x, pad.y - size / 2 - lift, size, 0x00ffdf70 | a, 0x00173047 | a)
        padCaption(ctx, tr("Throw up", "זריקה למעלה"), alpha)
    }

    /// Android 0.40 `drawAimPad`: the Aim stick, the same as the joystick (a target on its knob), and Throw beside it.
    private func drawAimPad(_ ctx: CGContext) {
        padBase(ctx, 1)
        let r0 = padR
        ctx.setFillColor(argbColor(0x99ffffff).cgColor)
        let dxs: [CGFloat] = [1, 0, -1, 0]
        let dys: [CGFloat] = [0, 1, 0, -1]
        for k in 0..<4 {
            let dx = dxs[k]
            let dy = dys[k]
            let tx = pad.x + dx * r0 * 0.86
            let ty = pad.y + dy * r0 * 0.86
            let bx = pad.x + dx * r0 * 0.70
            let by = pad.y + dy * r0 * 0.70
            let h = r0 * 0.10
            ctx.move(to: CGPoint(x: tx, y: ty))
            ctx.addLine(to: CGPoint(x: bx - dy * h, y: by + dx * h))
            ctx.addLine(to: CGPoint(x: bx + dy * h, y: by - dx * h))
            ctx.closePath()
            ctx.fillPath()
        }
        let r = r0 * 0.46
        let k = padTouch != nil && padAiming ? CGPoint(x: padKnob.x * (1 - 0.46), y: padKnob.y * (1 - 0.46)) : .zero
        let kx = pad.x + k.x
        let ky = pad.y + k.y
        ctx.setFillColor(argbColor(0x55000000).cgColor)
        ctx.fillEllipse(in: CGRect(x: kx - r, y: ky + 2 - r, width: r * 2, height: r * 2))
        ctx.setFillColor(argbColor(ArenaView.LIGHT_KNOB).cgColor)
        ctx.fillEllipse(in: CGRect(x: kx - r, y: ky - r, width: r * 2, height: r * 2))
        ctx.setStrokeColor(UIColor.white.cgColor)
        ctx.setLineWidth(2.5)
        ctx.strokeEllipse(in: CGRect(x: kx - r + 1.25, y: ky - r + 1.25, width: r * 2 - 2.5, height: r * 2 - 2.5))
        ctx.setStrokeColor(argbColor(0xff173047).cgColor)
        ctx.setLineWidth(2)
        ctx.strokeEllipse(in: CGRect(x: kx - r * 0.42, y: ky - r * 0.42, width: r * 0.84, height: r * 0.84))
        ctx.setLineCap(.butt)
        let inner = r * 0.2
        let outer = r * 0.72
        let ticks: [(CGPoint, CGPoint)] = [
            (CGPoint(x: kx - outer, y: ky), CGPoint(x: kx - inner, y: ky)), (CGPoint(x: kx + inner, y: ky), CGPoint(x: kx + outer, y: ky)),
            (CGPoint(x: kx, y: ky - outer), CGPoint(x: kx, y: ky - inner)), (CGPoint(x: kx, y: ky + inner), CGPoint(x: kx, y: ky + outer)),
        ]
        for (a, b) in ticks {
            ctx.move(to: a)
            ctx.addLine(to: b)
        }
        ctx.strokePath()
        padCaption(ctx, tr("Aim", "כיוון"), 1)
        // Pro throws with a flick up on Throw (as from the ball), so its button has the arrow.
        if throwRect.isEmpty { return }
        roundButton(ctx, throwRect, ArenaView.LIGHT_THROW)
        let label = tr("Throw", "זריקה")
        if engine.config.throwMode == .standard {
            let h = throwRect.height
            upArrow(ctx, throwRect.midX, throwRect.minY + h * 0.13, h * 0.27, 0xff173047, 0xff173047)
            centred(ctx, label, CGRect(x: throwRect.minX, y: throwRect.minY + h * 0.40, width: throwRect.width, height: h * (1 - 0.40 - 0.14)), 13 * ui, 0xff173047)
        } else {
            centred(ctx, label, throwRect, 14 * ui, 0xff173047)
        }
    }

    /// Android 0.37 `drawStick`.
    private func drawStick(_ ctx: CGContext) {
        if !stickVisible() || stickR <= 0 { return }
        let runs = stickRuns() || (stickTouch != nil && stickForRun)
        let r = stickR
        ctx.setFillColor(argbColor(0x66102840).cgColor)
        ctx.fillEllipse(in: CGRect(x: stick.x - r, y: stick.y - r, width: r * 2, height: r * 2))
        ctx.setStrokeColor(argbColor(0xb8ffffff).cgColor)
        ctx.setLineWidth(2.5)
        ctx.strokeEllipse(in: CGRect(x: stick.x - r + 1.25, y: stick.y - r + 1.25, width: r * 2 - 2.5, height: r * 2 - 2.5))
        // Four small arrows on the base say "move me".
        ctx.setFillColor(argbColor(0x99ffffff).cgColor)
        let dxs: [CGFloat] = [1, 0, -1, 0]
        let dys: [CGFloat] = [0, 1, 0, -1]
        for k in 0..<4 {
            let dx = dxs[k]
            let dy = dys[k]
            let tx = stick.x + dx * r * 0.86
            let ty = stick.y + dy * r * 0.86
            let bx = stick.x + dx * r * 0.70
            let by = stick.y + dy * r * 0.70
            let h = r * 0.10
            ctx.move(to: CGPoint(x: tx, y: ty))
            ctx.addLine(to: CGPoint(x: bx - dy * h, y: by + dx * h))
            ctx.addLine(to: CGPoint(x: bx + dy * h, y: by - dx * h))
            ctx.closePath()
            ctx.fillPath()
        }
        // The knob stays inside its ring (it went past the screen edge when pushed fully left), in the finger's direction.
        let kr = r * 0.46
        let k = stickTouch != nil ? CGPoint(x: knob.x * (1 - 0.46), y: knob.y * (1 - 0.46)) : .zero
        ctx.setFillColor(argbColor(0x55000000).cgColor)
        ctx.fillEllipse(in: CGRect(x: stick.x + k.x - kr, y: stick.y + k.y + 2 - kr, width: kr * 2, height: kr * 2))
        ctx.setFillColor(argbColor(runs ? 0xff3d8bff : 0xff22a596).cgColor)
        ctx.fillEllipse(in: CGRect(x: stick.x + k.x - kr, y: stick.y + k.y - kr, width: kr * 2, height: kr * 2))
        ctx.setStrokeColor(UIColor.white.cgColor)
        ctx.setLineWidth(2.5)
        ctx.strokeEllipse(in: CGRect(x: stick.x + k.x - kr + 1.25, y: stick.y + k.y - kr + 1.25, width: kr * 2 - 2.5, height: kr * 2 - 2.5))
        let caption = runs ? tr("Run", "ריצה") : tr("Look around", "מבט מסביב")
        let box = CGRect(x: stick.x - r * 1.4, y: stick.y - r - 22 * ui, width: r * 2.8, height: 18 * ui)
        centred(ctx, caption, box, 12 * ui, 0xffffffff, outline: 0xcc102840)
    }

    /// Android 0.40 `choiceRingsShown`: rings under the players who can be chosen, so children see they can tap them
    /// (the owner, 2026-12-23). Not while the light is out: then the light's own ring shows the player it is on.
    private func choiceRingsShown() -> Bool {
        return choosingPlayer() && !(engine.phase == .shout && engine.config.requireCall) && aimSpot == nil
    }

    /// Android 0.40 `drawChoiceRing`: drawn just before its player (the frame sorts by depth), so a player nearer the
    /// camera covers it.
    private func drawChoiceRing(_ ctx: CGContext, _ a: GameActor, _ pulse: Double) {
        let p = project(a.position)
        let q = project(V(a.position.x + 0.75, a.position.y))
        let rx = min(max(abs(q.x - p.x), 10), 34)
        let ry = rx * 0.42
        ctx.setStrokeColor(UIColor(red: 1, green: 236 / 255, blue: 120 / 255, alpha: CGFloat(Int(120 + 110 * pulse)) / 255).cgColor)
        ctx.setLineWidth(3)
        ctx.strokeEllipse(in: CGRect(x: p.x - rx, y: p.y - ry, width: rx * 2, height: ry * 2))
    }

    /// Android 0.40 `drawLight`: the light on the field (AimLight): a soft beam along the ground from the thrower to the
    /// spot and a pool of light there. Drawn on the ground before the players, so whoever stands in it stands on it.
    private func drawLight(_ ctx: CGContext) {
        guard let spot = aimSpot, let me = engine.actor(ownId) else { return }
        let from = me.position
        let along = spot - from
        let length = along.length()
        if length > 0.6 {
            let d = along.unit()
            let side = V(-d.y, d.x)
            let a = from + d * 0.45
            let near = 0.12
            let far = 0.55
            let pts = [a + side * near, a - side * near, spot - side * far, spot + side * far].map { project($0) }
            let s = project(a)
            let e = project(spot)
            if let gradient = radialGradient([ArenaView.LIGHT_BEAM_NEAR, ArenaView.LIGHT_BEAM_FAR], [0, 1]) {
                ctx.saveGState()
                ctx.move(to: pts[0])
                ctx.addLine(to: pts[1])
                ctx.addLine(to: pts[2])
                ctx.addLine(to: pts[3])
                ctx.closePath()
                ctx.clip()
                ctx.drawLinearGradient(gradient, start: s, end: e, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                ctx.restoreGState()
            }
        }
        let p = project(spot)
        let q = project(V(spot.x + 0.9, spot.y))
        let rx = min(max(abs(q.x - p.x), 14), 46)
        let ry = rx * 0.42
        let pool = ArenaView.LIGHT_POOL
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.scaleBy(x: 1, y: ry / rx)
        fillRadial(ctx, .zero, rx, [pool, (pool & 0x00ffffff) | 0x66000000, pool & 0x00ffffff], [0, 0.6, 1])
        ctx.restoreGState()
        ctx.setStrokeColor(argbColor(ArenaView.LIGHT_EDGE).cgColor)
        ctx.setLineWidth(2.5)
        ctx.strokeEllipse(in: CGRect(x: p.x - rx * 0.62, y: p.y - ry * 0.62, width: rx * 1.24, height: ry * 1.24))
    }

    /// Android 0.40 `drawLightTarget`: the player the light is on: a bright ring at their feet, under them like every ring.
    private func drawLightTarget(_ ctx: CGContext, _ a: GameActor) {
        let p = project(a.position)
        let q = project(V(a.position.x + 0.8, a.position.y))
        let rx = min(max(abs(q.x - p.x), 12), 36)
        let ry = rx * 0.42
        let oval = CGRect(x: p.x - rx, y: p.y - ry, width: rx * 2, height: ry * 2)
        ctx.setStrokeColor(argbColor(ArenaView.LIGHT_TARGET_EDGE).cgColor)
        ctx.setLineWidth(5)
        ctx.strokeEllipse(in: oval)
        ctx.setStrokeColor(argbColor(ArenaView.LIGHT_TARGET).cgColor)
        ctx.setLineWidth(3)
        ctx.strokeEllipse(in: oval)
    }

    /// Android 0.37 `say`: a phrase said with Phrases shows over its player's head on every screen.
    private func say(_ e: GameEvent) {
        guard let i = Int(e.text) else { return }
        let text: String
        if hebrew {
            text = i >= 0 && i < Words.phrasesHe.count ? Words.phrasesHe[i] : ""
        } else {
            text = i >= 0 && i < Words.phrasesEn.count ? AppText.t(Words.phrasesEn[i]) : ""
        }
        if Kotlin.isBlank(text) { return }
        let until = qaHoldBubbles ? Int64.max : uptimeMs() + ArenaView.BUBBLE_MS
        if let index = bubbles.firstIndex(where: { $0.id == e.actor }) {
            bubbles[index] = (id: e.actor, text: text, until: until)
        } else {
            bubbles.append((id: e.actor, text: text, until: until))
        }
    }

    /// Android 0.37 `drawBubbles`: a phrase in a speech bubble over its player's head.
    private func drawBubbles(_ ctx: CGContext, _ width: CGFloat) {
        let now = uptimeMs()
        bubbles.removeAll { $0.until < now }
        for b in bubbles {
            guard let a = engine.actor(b.id), EliminationExit.visible(a, engine.time) else { continue }
            let body = actorRects[b.id]
            let head = project(a.position, 4.0)
            let ax = body?.midX ?? head.x
            let ay = body?.minY ?? head.y
            let size = 14 * ui
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            style.baseWritingDirection = AppText.rtl ? .rightToLeft : .leftToRight
            style.lineBreakMode = .byWordWrapping
            let attributed = NSAttributedString(string: b.text, attributes: [.font: font(size), .foregroundColor: argbColor(0xff14324a),
                                                                             .paragraphStyle: style])
            let layoutWidth = max(min(190 * ui, measure(b.text, size) + 2), 1)
            let layoutHeight = ceil(attributed.boundingRect(with: CGSize(width: layoutWidth, height: CGFloat.greatestFiniteMagnitude),
                                                            options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).height)
            let bw = layoutWidth + 22
            let bh = layoutHeight + 14
            let left = min(max(ax - bw / 2, 6), width - 6 - bw)
            var bottom = ay - 12
            if bottom - bh < fieldTop() { bottom = fieldTop() + bh }
            let r = CGRect(x: left, y: bottom - bh, width: bw, height: bh)
            ctx.setFillColor(argbColor(0x55000000).cgColor)
            ctx.addPath(UIBezierPath(roundedRect: r.offsetBy(dx: 0, dy: 2), cornerRadius: 14).cgPath)
            ctx.fillPath()
            ctx.setFillColor(UIColor.white.cgColor)
            ctx.addPath(UIBezierPath(roundedRect: r, cornerRadius: 14).cgPath)
            ctx.fillPath()
            let tail = min(max(ax, r.minX + 16), r.maxX - 16)
            ctx.move(to: CGPoint(x: tail - 7, y: r.maxY - 1))
            ctx.addLine(to: CGPoint(x: tail + 7, y: r.maxY - 1))
            ctx.addLine(to: CGPoint(x: tail, y: r.maxY + 9))
            ctx.closePath()
            ctx.fillPath()
            attributed.draw(with: CGRect(x: r.minX + (bw - layoutWidth) / 2, y: r.minY + (bh - layoutHeight) / 2, width: layoutWidth, height: layoutHeight),
                            options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        }
    }

    /// Android 0.38 `drawGameOver`: the "Game over!" box: the title, who won and every player standing together with
    /// their score (GameOverBoard).
    private func drawGameOver(_ ctx: CGContext, _ width: CGFloat, _ height: CGFloat) {
        guard let b = gameOverBoard(width, height) else { return }
        let box = b.box.rect
        // Opaque: the players' name labels on the field no longer show through it.
        panel(ctx, box, 0xff173049)
        ctx.setStrokeColor(argbColor(0xffffe49a).cgColor)
        ctx.setLineWidth(3)
        ctx.addPath(UIBezierPath(roundedRect: box, cornerRadius: 18).cgPath)
        ctx.strokePath()
        centred(ctx, tr("Game over!", "המשחק נגמר!"), b.title.rect, b.titleSize, 0xffffe49a)
        for (i, line) in b.winners.enumerated() {
            textLine(line, b.box.centerX, b.winnersTop + CGFloat(i) * b.winnersLineHeight, b.winnersLineHeight, b.winnersSize, 0xffffffff)
        }
        for cell in b.cells {
            let f = cell.figure
            let feet = f.top + f.height * GameOverBoard.FEET
            let pw = f.height * GameOverBoard.ASPECT
            if cell.player.winner {
                let ring = CGRect(x: f.centerX - pw * 0.36, y: feet - pw * 0.075, width: pw * 0.72, height: pw * 0.15)
                // A gold ring only: a see-through gold fill looked grey on the dark blue.
                ctx.setStrokeColor(argbColor(0xffffe49a).cgColor)
                ctx.setLineWidth(3 * ui)
                ctx.strokeEllipse(in: ring)
            }
            art.portrait(cell.player.character).draw(in: CGRect(x: f.centerX - pw / 2, y: f.top, width: pw, height: f.height))
            for (i, line) in cell.names.enumerated() {
                textLine(line, f.centerX, cell.nameTop + CGFloat(i) * b.lineHeight, b.lineHeight, b.nameSize, 0xffffffff)
            }
            centred(ctx, cell.player.score, cell.score.rect, b.scoreSize, 0xffffe49a)
        }
    }

    private var boardKey = ""
    private var board: GameOverBoard.Board?
    /// Android 0.38 `gameOverBoard`: the box's layout, worked out once per result and screen size. Also read by the
    /// screenshot scenes.
    func gameOverBoard(_ width: CGFloat, _ height: CGFloat) -> GameOverBoard.Board? {
        guard let r = engine.result, engine.practice == nil else { return nil }
        let key = "\(r.id)/\(width)/\(height)/\(AppText.language)"
        if key == boardKey { return board }
        let names = r.winners.compactMap { id in engine.actor(id).map { RuleText.name($0, ownId) } }.joined(separator: ", ")
        let winners = Kotlin.isBlank(names) ? "" : (r.winners.count == 1 ? tr("Winner: ", "המנצח/ת: ") : tr("Winners: ", "המנצחים: ")) + names
        let players = GameOverBoard.order(engine.actors.map {
            GameOverBoard.Player(id: $0.member.id, character: $0.member.character, name: RuleText.name($0, ownId),
                                 score: RuleText.score($0, engine.config.rules), winner: r.winners.contains($0.member.id))
        }, r.penalties)
        board = GameOverBoard.layout(width, height, ui, rtl: AppText.rtl, title: tr("Game over!", "המשחק נגמר!"), winners: winners,
                                     players, topLimit: wide ? 53 : 62) { [unowned self] s, size in self.measure(s, size) }
        boardKey = key
        return board
    }

    /// Android 0.38 `textLine`: one line of bold text, centred on `x`, in a line `lineHeight` tall starting at `top`.
    private func textLine(_ s: String, _ x: CGFloat, _ top: CGFloat, _ lineHeight: CGFloat, _ size: CGFloat, _ color: UInt32) {
        let f = font(size)
        let baseline = top + lineHeight / 2 + (f.ascender + f.descender) / 2
        text(s, x, baseline, size, color)
    }

    /// Android 0.37 `stickVector`: the knob's direction on the screen, as the ground direction from the player, and how
    /// far it is pushed.
    private func stickVector() -> V {
        if stickR <= 0 { return V.zero }
        let len = Double(distance2D(knob.x, knob.y) / stickR)
        if len < ArenaView.STICK_DEAD { return V.zero }
        guard let me = engine.actor(ownId)?.position else { return V.zero }
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let p = arenaCamera.project(me.x, me.y, 0.0, w, h)
        let end = arenaCamera.ground(p.x + Double(knob.x), p.y + Double(knob.y), w, h)
        return V(end.x - me.x, end.y - me.y).unit() * Kotlin.clamp((len - ArenaView.STICK_DEAD) / 0.56, 0.25, 1.0)
    }

    private func moveStick(_ x: CGFloat, _ y: CGFloat) {
        var dx = x - stick.x
        var dy = y - stick.y
        let len = distance2D(dx, dy)
        if len > stickR && len > 0 {
            dx *= stickR / len
            dy *= stickR / len
        }
        knob = CGPoint(x: dx, y: dy)
        sendStick()
    }

    /// Android 0.37 `sendStick`: runs while held; sends again now and then, so a pause in the game (a SPUD!, a catch)
    /// does not leave it standing.
    private func sendStick() {
        if stickTouch == nil { return }
        if !stickRuns() {
            lastStick = V.zero
            return
        }
        let now = uptimeMs()
        if now - catchPressedAt < ArenaView.CATCH_HOLD_MS { return }
        let v = stickVector()
        if (v - lastStick).length() < 0.04 && (v.length() == 0.0 || now - lastStickAt < 400) { return }
        lastStick = v
        lastStickAt = now
        command(.move(v))
    }

    /// Android 0.40 `movePad`: the pad's knob: from the centre for the Aim stick (as the joystick), from where the finger
    /// went down for the ↑ pad.
    private func movePad(_ x: CGFloat, _ y: CGFloat) {
        var dx = x - (padAiming ? pad.x : padStart.x)
        var dy = y - (padAiming ? pad.y : padStart.y)
        let len = distance2D(dx, dy)
        if len > padR && len > 0 {
            dx *= padR / len
            dy *= padR / len
        }
        padKnob = CGPoint(x: dx, y: dy)
    }

    /// Android 0.40 `releasePad`: lifting the finger: the ↑ pad throws up as a swipe from the ball does; the Aim stick
    /// leaves the light there (in Easy right on the player it is on).
    private func releasePad(_ point: CGPoint, _ time: TimeInterval) {
        let aiming = padAiming
        padTouch = nil
        padKnob = .zero
        padAiming = false
        if aiming {
            if engine.config.throwMode == .easy, let id = aimLocked, let a = engine.actor(id) { aimSpot = a.position }
            return
        }
        let dx = point.x - padStart.x
        let dy = point.y - padStart.y
        if tossControls() && dy < -18 {
            let power = TossGesture.power(Double(-dy), Int64(time * 1000) - padStartAt)
            command(.toss(power: power, drift: Kotlin.clamp(Double(dx / max(abs(dy), 30)), -1, 1)))
        }
    }

    /// Android 0.40 `releaseThrow`: Pro: a flick up on Throw, as fast as a flick from the ball, throws toward the light.
    /// Its speed is the finger's as it let go (FlickSpeed), not since it touched the button: a resting finger made every
    /// throw weak (the owner, 2026-12-29).
    private func releaseThrow(_ point: CGPoint, _ time: TimeInterval) {
        throwTouch = nil
        let dy = point.y - throwStart.y
        if dy < -18 { flickAtLight(AimLight.flickPower(FlickSpeed.speed(throwWay))) }
    }

    /// The finger's places since the last frame (the coalesced touches), for FlickSpeed.
    private func follow(_ way: inout [FlickSpeed.Sample], _ touch: UITouch, _ event: UIEvent?) {
        let points = event?.coalescedTouches(for: touch) ?? [touch]
        for t in (points.isEmpty ? [touch] : points) {
            let p = t.location(in: self)
            way.append(FlickSpeed.Sample(at: Int64(t.timestamp * 1000), x: Double(p.x), y: Double(p.y)))
        }
        if way.count > 96 { way.removeFirst(way.count - 96) }
    }

    private func startWay(_ way: inout [FlickSpeed.Sample], _ point: CGPoint, _ time: TimeInterval) {
        way = [FlickSpeed.Sample(at: Int64(time * 1000), x: Double(point.x), y: Double(point.y))]
    }

    private func releaseStick() {
        stickTouch = nil
        knob = .zero
        if lastStick.length() > 0 || stickRuns() {
            lastStick = V.zero
            if engine.result == nil { command(.move(V.zero)) }
        }
    }

    private func startPinch(_ a: UITouch, _ b: UITouch) {
        heldCatch?.cancel()
        heldCatch = nil
        pendingTap?.cancel()
        pendingTap = nil
        pendingTapAction = nil
        secondTap = false
        if gesture == "move" && dragged { command(.move(V.zero)) }
        pointer = nil
        dragged = false
        gesture = ""
        let pa = a.location(in: self)
        let pb = b.location(in: self)
        pinchA = a
        pinchB = b
        pinchMid = CGPoint(x: (pa.x + pb.x) / 2, y: (pa.y + pb.y) / 2)
        pinchDist = max(distance2D(pa.x - pb.x, pa.y - pb.y), 24)
        pinchCamera = arenaCamera
        pinchX = manualX
        pinchY = manualY
        pinchZoom = manualZoom
        manualActive = true
    }

    /// Android 0.37 `updatePinch`: two fingers: the ground under them follows them, and pinching zooms (out up to about
    /// twice as far).
    private func updatePinch() {
        guard let a = pinchA, let b = pinchB, let cam = pinchCamera else {
            endPinch()
            return
        }
        let pa = a.location(in: self)
        let pb = b.location(in: self)
        let mx = Double((pa.x + pb.x) / 2)
        let my = Double((pa.y + pb.y) / 2)
        let d = max(distance2D(pa.x - pb.x, pa.y - pb.y), 24)
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        let g0 = cam.ground(Double(pinchMid.x), Double(pinchMid.y), w, h)
        let g1 = cam.ground(mx, my, w, h)
        manualX = pinchX + Kotlin.clamp(g0.x - g1.x, -30.0, 30.0)
        manualY = pinchY + Kotlin.clamp(g0.y - g1.y, -30.0, 30.0)
        manualZoom = Kotlin.clamp(pinchZoom * Double(pinchDist / d), 0.45, 2.2)
    }

    private func endPinch() {
        pinchA = nil
        pinchB = nil
        pinchCamera = nil
    }

    private func drawLighting(_ ctx: CGContext, _ width: CGFloat, _ height: CGFloat) {
        let daylight = engine.config.daylight
        let area = CGRect(x: 0, y: 0, width: width, height: height)
        switch daylight {
        case .noon:
            return
        case .morning:
            ctx.setFillColor(argbColor(0x3d7c6238).cgColor)
            ctx.fill(area)
            return
        case .evening:
            ctx.setFillColor(argbColor(0x8f202542).cgColor)
            ctx.fill(area)
            return
        case .night:
            break
        }
        let cfg = engine.config
        let lamps = [project(V(0.7, 2.2)), project(V(cfg.width - 0.7, 6.5)), project(V(1.2, cfg.depth - 1.0))]
        var spots: [CGPoint] = []
        for i in 0...2 {
            let x = cfg.width * (0.5 + 0.36 * sin(engine.time * 0.32 + Double(i) * 2.1))
            let y = cfg.depth * (0.52 + 0.36 * cos(engine.time * 0.24 + Double(i) * 2.0))
            spots.append(project(V(x, y)))
        }
        ctx.saveGState()
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        ctx.setFillColor(argbColor(0xd10a1329).cgColor)
        ctx.fill(area)
        ctx.setBlendMode(.destinationOut)
        for (i, p) in (lamps + spots).enumerated() {
            let radius = width * (i < 3 ? 0.26 : 0.21)
            fillRadial(ctx, p, radius, [0xddffffff, 0x88ffffff, 0x00ffffff], [0, 0.42, 1])
        }
        ctx.setBlendMode(.normal)
        ctx.endTransparencyLayer()
        ctx.restoreGState()
        for p in lamps {
            line(ctx, p, CGPoint(x: p.x, y: p.y - 60), 0xff667782, 4)
            ctx.setFillColor(argbColor(0xffffe7a0).cgColor)
            ctx.addPath(UIBezierPath(roundedRect: CGRect(x: p.x - 6, y: p.y - 68, width: 12, height: 13), cornerRadius: 3).cgPath)
            ctx.fillPath()
            fillRadial(ctx, CGPoint(x: p.x, y: p.y - 61), 30, [0x99ffe493, 0x00000000], [0, 1])
        }
        let colors: [UInt32] = [0x7756dfff, 0x77f556cd, 0x77bfef69]
        for (i, p) in spots.enumerated() {
            let oval = CGRect(x: p.x - width * 0.20, y: p.y - height * 0.085, width: width * 0.40, height: height * 0.17)
            ctx.saveGState()
            ctx.addEllipse(in: oval)
            ctx.clip()
            fillRadial(ctx, p, width * 0.20, [colors[i], 0x00000000], [0, 1])
            ctx.restoreGState()
            let source = lamps[i]
            ctx.setFillColor(argbColor((colors[i] & 0x00ffffff) | 0x18000000).cgColor)
            ctx.move(to: CGPoint(x: source.x, y: source.y - 60))
            ctx.addLine(to: CGPoint(x: p.x - width * 0.14, y: p.y))
            ctx.addLine(to: CGPoint(x: p.x + width * 0.14, y: p.y))
            ctx.closePath()
            ctx.fillPath()
        }
    }

    /// Android `visible(a)`: "You" for the local player, everyone else by their current (nick)name.
    private func visibleName(_ a: GameActor?) -> String {
        guard let a else { return "" }
        if a.member.id == ownId { return tr("You", "אתם") }
        return a.fullName(hebrew: hebrew)
    }

    /// Android `instruction()`.
    func instruction() -> String {
        if networkWaiting { return RuleText["connectionLost"] }
        if let practice = engine.practice { return practiceInstruction(practice) }
        let owner = engine.actor(engine.thrower)
        let target = engine.actor(engine.called)
        if engine.sharedPause { return tr("Your game is paused.", "המשחק מושהה.") }
        if engine.actor(ownId)?.active == false && engine.phase != .returnVote {
            return engine.time < engine.infoUntil ? feedbackText() : RuleText["spectating"]
        }
        switch engine.phase {
        case .circle:
            if engine.thrower == ownId {
                if Kotlin.isBlank(engine.selected) {
                    return tr("Tap a player to choose them.\nThen swipe your ball upward!", "בחרו שחקן על ידי לחיצה עליו.\nואז החליקו את הכדור שלכם כלפי מעלה!")
                }
                return tr("Swipe up from your ball or on ↑.\nFaster swipe → higher throw!", "החליקו מעלה מהכדור שלכם או על ↑.\nהחלקה מהירה → זריקה גבוהה!")
            }
            let name = visibleName(owner)
            return tr("\(name) is choosing who to call.", "הגיע התור של \(name) לבחור למי לקרוא.")
        case .air:
            if engine.called == ownId && engine.actor(ownId)?.member.autoCatch == true {
                return tr("Your ball! Run to the landing ring.\nIt is caught for you when you are under it.",
                          "הכדור שלכם! רוצו לטבעת הנחיתה.\nהוא נתפס בשבילכם כשאתם מתחתיו.")
            }
            if engine.called == ownId {
                return tr("Your ball! Run to the landing ring.\nTo catch it, tap your player or Catch just before it arrives.",
                          "הכדור שלכם! רוצו לטבעת הנחיתה.\nלתפיסה, לחצו על השחקן שלכם או על \"תפיסה\" רגע לפני שהכדור מגיע.")
            }
            let name = visibleName(target)
            return tr("Run! \(name) is trying to catch.", "רוצו! עכשיו התור של \(name) לתפוס.")
        case .retrieve:
            if engine.called == ownId { return (missReason().map { $0 + "\n" } ?? "") + pickupPrompt() }
            return tr("Keep running until SPUD!", "המשיכו לרוץ עד עמודו!")
        case .shout:
            if engine.called == ownId {
                if engine.config.requireCall { return RuleText.format(RuleText["mustCall"], RuleText.call(engine.config.rules)) }
                return attackInstruction()
            }
            return tr("Keep running, or stop and prepare to catch.", "המשיכו לרוץ, או עצרו והתכוננו לתפוס.")
        case .aim:
            if engine.thrower == ownId { return attackInstruction() }
            return tr("SPUD! Stay still.\nTap to catch · Double-tap to duck", "עמודו! עמדו במקום.\nנגיעה לתפיסה · נגיעה כפולה להתכופפות")
        case .flight:
            if engine.thrower == ownId { return tr("Watch your throw!", "עקבו אחרי הזריקה שלכם!") }
            return tr("Catch, jump or duck!", "תפסו, קפצו או התכופפו!")
        case .resolve:
            return feedbackText()
        case .huddle:
            if engine.huddleTarget == ownId {
                return tr("The other players are choosing a nickname for you.\nThe game will continue when they finish.",
                          "השחקנים האחרים בוחרים לכם כינוי.\nהמשחק ימשיך כשיסיימו.")
            }
            return tr("Choose one funny word privately.", "בוחרים בסוד מילה מצחיקה אחת.")
        case .returnVote:
            return RuleText["pausedVote"]
        case .waiting:
            return RuleText["waiting"]
        case .finished:
            return tr("What a game!", "איזה משחק!")
        }
    }

    /// Android `drawActor`: every character stands on its feet with the same visible height for its depth (from its
    /// art's opaque bounds), and the touch target is that visible body.
    private func drawActor(_ ctx: CGContext, _ a: GameActor, _ width: CGFloat, _ height: CGFloat) {
        let displayPosition = EliminationExit.position(a, engine.time)
        let floor = project(displayPosition)
        let p = project(displayPosition, a.jumpHeight * 2)
        let head = project(displayPosition, a.jumpHeight * 2 + engine.config.standingHeight * 2)
        let visibleHeight = min(max(p.y - head.y, 14), height * 0.34)
        let visual = art.visual(a, engine)
        let f = visual.frame
        let anchor = art.anchor(a.member.character, visual)
        let rect = anchor.destination(p.x, p.y, visibleHeight, f.rect.width, f.rect.height, mirrored: visual.mirrored)
        let w = rect.width
        let h = rect.height
        ctx.setFillColor(argbColor(0x40091326).cgColor)
        ctx.fillEllipse(in: CGRect(x: floor.x - w * 0.3, y: floor.y - h * 0.05, width: w * 0.6, height: h * 0.095))
        let id = a.member.id
        if id == ownId || id == engine.selected || id == engine.called {
            ctx.setStrokeColor(argbColor(id == ownId ? 0xff00e5ff : 0xffffea00).cgColor)
            ctx.setLineWidth(2.5)
            ctx.strokeEllipse(in: CGRect(x: floor.x - w * 0.4, y: floor.y - h * 0.03, width: w * 0.8, height: h * 0.075))
        }
        let palm = CGPoint(x: rect.minX + w * (visual.mirrored ? 1 - f.handX : f.handX), y: rect.minY + h * f.handY)
        let b = ballSize(a.position, 1.2 + a.jumpHeight)
        // The hand supports the lower edge, rather than a sphere being pasted over
        // its centre. Back/side fingers and forearms naturally occlude the sphere.
        let minik = a.member.character == "minik"
        let offsetX: CGFloat
        switch visual.facing {
        case "front": offsetX = 0.18
        case "back": offsetX = minik ? 0.35 : -0.12
        default: offsetX = minik ? 0.40 : 0.25
        }
        let holding = engine.ball.holder == id
        let hand = holding ? CGPoint(x: palm.x + b * offsetX * (visual.mirrored ? -1 : 1),
                                     y: palm.y - b * (minik && visual.facing != "front" ? 0.20 : 0.34)) : palm
        handPoints[id] = hand
        let sx = visibleHeight / anchor.height
        let half = (anchor.right - anchor.left) * sx / 2
        actorRects[id] = CGRect(x: p.x - half, y: p.y - visibleHeight, width: half * 2, height: visibleHeight)
        /// The sprite, with its paint patches composited onto its own pixels (Android `saveLayer` + `SRC_ATOP`).
        func sprite() {
            let painted = !a.paintHits.isEmpty
            ctx.saveGState()
            if painted { ctx.beginTransparencyLayer(in: rect, auxiliaryInfo: nil) }
            ctx.saveGState()
            if visual.mirrored {
                ctx.translateBy(x: rect.midX, y: rect.midY)
                ctx.scaleBy(x: -1, y: 1)
                ctx.translateBy(x: -rect.midX, y: -rect.midY)
            }
            visual.image.draw(in: rect)
            paintEffects.body(ctx, rect, a, engine.config.rules, visual.image, f.face)
            ctx.restoreGState()
            if painted { ctx.endTransparencyLayer() }
            ctx.restoreGState()
        }
        func heldBall() {
            ballArt(CGRect(x: hand.x - b / 2, y: hand.y - b / 2, width: b, height: b))
        }
        if holding && visual.facing != "front" { heldBall() }
        sprite()
        if holding && visual.facing == "front" {
            heldBall()
            // Reuse actual foreground palm pixels, sized from the artwork (not from
            // the ball). Torso stays behind it; fingers support the lower rim.
            let paw = a.member.character == "minik" || a.member.character == "miniko"
            let rx = w * (paw ? 0.046 : 0.028)
            let ry = h * (paw ? 0.032 : 0.023)
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: palm.x - rx, y: palm.y - ry, width: rx * 2, height: ry * 2))
            ctx.clip()
            sprite()
            ctx.restoreGState()
        }
        let label = id == ownId ? tr("You", "אתם") : a.fullName(hebrew: hebrew)
        // Kotlin `label.split(" ")`: at most four words, then "…".
        let words = label.components(separatedBy: " ")
        let shown = words.count > 4 ? words.prefix(4).joined(separator: " ") + "…" : label
        let score = a.penalties == 0 ? "" : " · " + RuleText.score(a, engine.config.rules)
        tags.append(Tag(actor: a, text: shown + score, base: p, width: w * 1.24))
        if engine.time < a.catchUntil {
            let fraction = Kotlin.clamp((a.catchUntil - engine.time) / CatchPhysics.window(a, engine.config), 0.0, 1.0)
            let sweep = CGFloat(2 * Double.pi * fraction)
            let arc = UIBezierPath(arcCenter: hand, radius: w * 0.25, startAngle: -CGFloat.pi / 2, endAngle: -CGFloat.pi / 2 + sweep, clockwise: true)
            ctx.setStrokeColor(argbColor(0xb2ffe96a).cgColor)
            ctx.setLineWidth(2)
            ctx.addPath(arc.cgPath)
            ctx.strokePath()
        }
    }

    /// Android `ballPoint`: the ball's drawing height is doubled to match the doubled sprite scale.
    private func ballPoint(_ v: V, _ z: Double) -> CGPoint {
        return project(v, z * 2.0)
    }

    /// Android `ballSize`: one physical-looking diameter for possession, flight and shadows. Never enlarge a held ball to
    /// make its touch target easier; input has its own hit tolerance.
    ///
    /// Bug report 2026-11-22 (3.1, 6.1): the beach ball and the paint balloon are drawn larger (`BallKind.drawScale`),
    /// in proportion to the players; catching and hitting still use `BallContact.radius`, so the game plays the same.
    private func ballSize(_ v: V, _ z: Double) -> CGFloat {
        let r = BallContact.radius(engine.config.ball)
        let a = project(V(v.x - r, v.y), z * 2)
        let b = project(V(v.x + r, v.y), z * 2)
        return abs(b.x - a.x) * CGFloat(engine.config.ball.drawScale)
    }

    /// Android `ballArt`: the paint balloon in the current paint colour, or the ball artwork.
    private func ballArt(_ r: CGRect, alpha: CGFloat = 1) {
        let image = engine.config.ball == .paint ? art.paintBalloon(engine.paintColor) : art.ball(engine.config.ball)
        image.draw(in: r, blendMode: .normal, alpha: alpha)
    }

    /// Android `drawTags`: stable slots (StableLabels) near the feet, kept off bodies and other tags inside the field;
    /// the local player's tag wears their colour rank.
    private func drawTags(_ ctx: CGContext, _ width: CGFloat, _ height: CGFloat) {
        var used: [LabelBox] = []
        tagRects.removeAll()
        let obstacles = Array(actorRects.values) + (practiceObstacle.map { [$0] } ?? [])
        // Android 0.37: and of the panels and controls drawn over the field in the last frame (names of players out of view
        // stacked under the message panel and behind Catch).
        let huds = (hudRects + controlBounds().values.filter { !$0.isEmpty })
            .map { LabelBox(x: Float($0.minX - 4), y: Float($0.minY - 4), w: Float($0.width + 8), h: Float($0.height + 8)) }
        let bodies = obstacles.map { LabelBox(x: Float($0.minX - 3), y: Float($0.minY - 3), w: Float($0.width + 6), h: Float($0.height + 6)) } + huds
        let left = fieldLeft()
        // Bug report 2026-11-22 (4.3): in portrait a tag never goes under the Catch / Jump / Duck bar drawn over the field.
        // While the view is zoomed in on a catch, a player out of the view has no label pinned to the screen's edge (the
        // owner, 2026-12-29, Andromeda: a far player's label hung at the top). In landscape the catcher then stands low, so
        // the labels may go down to the bottom controls' band (they keep clear of the controls themselves; Android 0.41).
        let zoomed = receptionZoom.amount > 0.3
        let lowest = wide ? height - (zoomed ? 30 : 70) : min(fieldBottom(), catchRect == .zero ? fieldBottom() : catchRect.minY - 4)
        let bounds = LabelBox(x: Float(left), y: Float(fieldTop()), w: Float(width - left - 5), h: Float(lowest - fieldTop()))
        let shown = tags.filter { t in
            !zoomed || t.actor.member.id == ownId || (t.base.x >= 0 && t.base.x <= width && t.base.y >= fieldTop() && t.base.y <= height)
        }
        let ordered = shown.sorted { l, r in
            let lo = l.actor.member.id == ownId ? 0 : 1
            let ro = r.actor.member.id == ownId ? 0 : 1
            if lo != ro { return lo < ro }
            return Kotlin.less(l.actor.member.id, r.actor.member.id)
        }
        let size: CGFloat = engine.actors.count >= 9 ? 10 : 11
        let rank = ProgressRanks.at(rankPoints)
        for tag in ordered {
            let w = min(max(measure(tag.text, size) + 16, 45), min(CGFloat(bounds.w), 220))
            let mine = tag.actor.member.id == ownId
            // The thrower's chosen caller target is highlighted in yellow.
            let selected = engine.phase == .circle && engine.thrower == ownId && tag.actor.member.id == engine.selected
            let ink: UInt32 = selected ? 0xff122e43 : (mine ? rank.ink : 0xffffffff)
            let shaped = tagLayout(tag.text, w - 12, size, ink)
            let tagH = max(22, shaped.1 + 6)
            // Bug report 2026-11-22 (4.3): a tag sits beside its own player (below, above, right or left), never over
            // another player; a player without a drawn body keeps the old search around the feet.
            let id = tag.actor.member.id
            let b: LabelBox
            if let own = actorRects[id] {
                let body = LabelBox(x: Float(own.minX), y: Float(own.minY), w: Float(own.width), h: Float(own.height))
                let others = obstacles.enumerated().filter { $0.element != own }.map { bodies[$0.offset] } + huds
                b = stableLabels.placeNear(id, body: body, Float(w), Float(tagH), bounds, others, used)
            } else {
                b = stableLabels.place(id, Float(tag.base.x), Float(tag.base.y + 5), Float(w), Float(tagH), bounds, bodies, used, 24)
            }
            let rect = CGRect(x: CGFloat(b.x), y: CGFloat(b.y), width: CGFloat(b.w), height: CGFloat(b.h))
            used.append(b)
            if tag.actor.active { tagRects.append((tag.actor.member.id, rect)) }
            // A leader line only when the tag is away from its player (pinned at the edge, or pushed off by others).
            let besideOwner = actorRects[id].map { $0.insetBy(dx: -14, dy: -14).intersects(rect) } ?? false
            if !besideOwner && distance2D(CGFloat(b.cx) - tag.base.x, CGFloat(b.y) - tag.base.y) > 28 {
                line(ctx, tag.base, CGPoint(x: CGFloat(b.cx), y: CGFloat(b.cy)), 0x88122e43, 1)
            }
            panel(ctx, rect, selected ? 0xffffea00 : (mine ? rank.color : 0xf0153043))
            if selected {
                ctx.setStrokeColor(UIColor.white.cgColor)
                ctx.setLineWidth(2)
                ctx.addPath(UIBezierPath(roundedRect: rect, cornerRadius: 14).cgPath)
                ctx.strokePath()
            }
            let layoutWidth = max(w - 12, 1)
            shaped.0.draw(with: CGRect(x: CGFloat(b.cx) - layoutWidth / 2, y: CGFloat(b.cy) - shaped.1 / 2, width: layoutWidth, height: shaped.1),
                          options: [.usesLineFragmentOrigin, .usesFontLeading, .truncatesLastVisibleLine], context: nil)
        }
    }

    /// Android's tag `StaticLayout`: centered, at most two lines, ellipsized at the end (cached like `cachedLayouts`).
    private func tagLayout(_ s: String, _ width: CGFloat, _ size: CGFloat, _ ink: UInt32) -> (NSAttributedString, CGFloat) {
        let w = max(width, 1)
        let key = "tag/\(s)/\(Double(w))/\(Double(size))/\(ink)"
        if let cached = cachedLayouts[key] { return cached }
        if cachedLayouts.count > 90 { cachedLayouts.removeAll() }
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.baseWritingDirection = AppText.rtl ? .rightToLeft : .leftToRight
        style.lineBreakMode = .byWordWrapping
        let f = font(size)
        let attributed = NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: argbColor(ink), .paragraphStyle: style])
        let bounding = attributed.boundingRect(with: CGSize(width: w, height: CGFloat.greatestFiniteMagnitude),
                                               options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        let entry = (attributed, min(ceil(bounding.height), ceil(f.lineHeight * 2)))
        cachedLayouts[key] = entry
        return entry
    }

    /// Android `drawBallShadow`: soft footprints projected on the ground plane — perspective, penumbra and light direction
    /// follow the same world coordinates as the ball, never its future landing marker.
    private func drawBallShadow(_ ctx: CGContext, _ ball: Ball? = nil) {
        let b = ball ?? engine.ball
        if b.burst { return }
        for s in BallShadow.project(b, engine.config, engine.time) {
            for layer in stride(from: 5, through: 0, by: -1) {
                let t = Double(layer) / 5.0
                let rx = s.radiusX + s.softness * t
                let ry = s.radiusY + s.softness * t
                for i in 0...24 {
                    let angle = Double(i) * 2 * Double.pi / 24
                    let x = cos(angle) * rx
                    let y = sin(angle) * ry
                    let p = project(s.center + V(x * cos(s.angle) - y * sin(s.angle), x * sin(s.angle) + y * cos(s.angle)))
                    if i == 0 { ctx.move(to: p) } else { ctx.addLine(to: p) }
                }
                ctx.closePath()
                let alpha = UInt32(min(max(Kotlin.toInt(255 * s.opacity / 6), 0), 255))
                ctx.setFillColor(argbColor((alpha << 24) | 0x000c111c).cgColor)
                ctx.fillPath()
            }
        }
    }

    private func drawFlyingBall(_ ctx: CGContext, _ ball: Ball? = nil) {
        let b = ball ?? engine.ball
        if b.burst { return }
        let p = ballPoint(b.position, b.height)
        let size = ballSize(b.position, b.height)
        // No altitude clamp: a powerful lob can leave the viewport and return naturally.
        if engine.ballWithinReach(ownId) {
            let r = size * 0.72
            fillRadial(ctx, p, r * 1.45, [0xb200e5ff, 0x00000000], [0, 1])
            ctx.setStrokeColor(argbColor(0xffbafff4).cgColor)
            ctx.setLineWidth(2.5)
            ctx.strokeEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
        }
        // Bug report 2026-11-22 (6.2): a paint balloon lying on the ground lies on its side, a little squashed,
        // instead of standing upright on its knot.
        if engine.config.ball == .paint && b.holder == nil && b.height <= 0.24 && abs(b.vz) < 0.7 {
            let ground = ballPoint(b.position, 0)
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: max(p.y, ground.y - size * 0.3))
            ctx.rotate(by: (b.position.x < engine.config.width / 2 ? 1 : -1) * .pi / 2)
            ctx.scaleBy(x: 0.82, y: 1)
            ballArt(CGRect(x: -size / 2, y: -size / 2, width: size, height: size))
            ctx.restoreGState()
            return
        }
        ballArt(CGRect(x: p.x - size / 2, y: p.y - size / 2, width: size, height: size))
    }

    /// Android `outcomeExplanation()`: the explanation the result/score pages repeat.
    func outcomeExplanation() -> String { return feedbackText() }

    /// Android `pickupPrompt()` (3ef1ec6): names the button.
    private func pickupPrompt() -> String {
        return tr("Pick up the ball: get close to it and tap Pick up.", "אספו את הכדור: התקרבו אליו ולחצו על \"איסוף\".")
    }

    /// Android `missReason()` (3ef1ec6): why this player's name-call catch just failed (`AmuduEngine.missReason`), while
    /// the message lasts.
    private func missReason() -> String? {
        if engine.infoActor != ownId || engine.time >= engine.infoUntil { return nil }
        switch engine.infoCode {
        case "pickup_early": return tr("Missed: you tapped too early.", "לא תפסתם: לחצתם מוקדם מדי.")
        case "pickup_late": return tr("Missed: you tapped too late.", "לא תפסתם: לחצתם מאוחר מדי.")
        case "pickup_far": return tr("Missed: the ball was too far from you.", "לא תפסתם: הכדור היה רחוק מדי מכם.")
        case "pickup_slipped": return tr("Missed: the ball slipped out of your hands.", "לא תפסתם: הכדור חמק לכם מהידיים.")
        default: return nil
        }
    }

    /// Android `stepsLeftText` (3ef1ec6): "You can take 4 more steps": whole numbers without ".0" (owner, 2026-12-18),
    /// one step in the singular.
    func stepsLeftText(_ steps: Double) -> String {
        let shown = StepCount.shown(steps)
        switch shown {
        case "0": return tr("You can't take any more steps", "לא ניתן ללכת יותר")
        case "1": return tr("You can take 1 more step", "ניתן ללכת עוד צעד אחד")
        default: return tr("You can take {0} more steps", "ניתן ללכת עוד {0} צעדים").replacingOccurrences(of: "{0}", with: shown)
        }
    }

    /// Android 0.37 `waiting`: "X needs to pick up the ball" only while the ball still waits on the ground.
    private func waiting(_ text: String) -> String {
        return engine.phase == .retrieve ? text : ""
    }

    /// Android `feedbackText()`: names the actor ("You" only for the local player, nicknames as they are now).
    func feedbackText() -> String {
        let actor = engine.actor(engine.infoActor)
        let name = actor.map { RuleText.name($0, ownId) } ?? tr("That player", "השחקן הזה")
        let you = engine.infoActor == ownId
        switch engine.infoCode {
        case "timeout":
            return RuleText.format(RuleText["timeout"], name)
        case "air_catch":
            return you ? tr("You caught the ball! Your turn to call.", "תפסתם את הכדור! תורכם לקרוא.")
                : tr("\(name) caught the ball! Their turn to call.", "תפיסה של \(name)! עכשיו התור של \(name) לקרוא.")
        case "tag_catch":
            return you ? tr("You caught the ball! The thrower gets a penalty.", "תפסתם את הכדור! נקודת חובה לזורק.")
                : tr("\(name) caught the ball! The thrower gets a penalty.", "הכדור נתפס על ידי \(name)! נקודת חובה לזורק.")
        case "tagged":
            return you ? tr("The ball hit you. One penalty.", "הכדור פגע בכם. נקודת חובה אחת.")
                : tr("The ball hit \(name). One penalty.", "הכדור פגע ב\(name). נקודת חובה אחת.")
        // Who must pick the ball up, not whether it touched them (owner, 2026-12-18).
        case "air_hit", "pickup":
            return you ? pickupPrompt() : waiting(tr("\(name) needs to pick up the ball.", "על \(name) לאסוף את הכדור."))
        case "pickup_early", "pickup_late":
            return you ? tr("Next time, tap just before the ball reaches you.", "בפעם הבאה לחצו רגע לפני שהכדור מגיע אליכם.")
                : waiting(tr("\(name) needs to pick up the ball.", "על \(name) לאסוף את הכדור."))
        case "pickup_far":
            return you ? tr("Next time, stand inside the landing ring.", "בפעם הבאה עמדו בתוך טבעת הנחיתה.")
                : waiting(tr("\(name) needs to pick up the ball.", "על \(name) לאסוף את הכדור."))
        case "pickup_slipped":
            return you ? tr("Standing still and facing the ball makes catching easier.", "קל יותר לתפוס כשעומדים במקום ומסתכלים אל הכדור.")
                : waiting(tr("\(name) needs to pick up the ball.", "על \(name) לאסוף את הכדור."))
        case "miss":
            return you ? tr("Your throw missed. One penalty.", "הזריקה שלכם החטיאה. נקודת חובה אחת.")
                : tr("\(name) missed. One penalty.", "הזריקה של \(name) החטיאה. נקודת חובה אחת.")
        case "wrong_nickname":
            return you ? tr("Incorrect nickname: one penalty.", "כינוי שגוי: נקודת חובה אחת.")
                : tr("\(name) used the wrong nickname. One penalty.", "כינוי שגוי מצד \(name). נקודת חובה אחת.")
        default:
            return tr(engine.infoEn, engine.infoHe)
        }
    }

    // MARK: Accessibility (Android `onInitializeAccessibilityNodeInfo` / `performAccessibilityAction`)

    override var accessibilityLabel: String? {
        get {
            if let d = engine.practice { return practiceInstruction(d) }
            return super.accessibilityLabel
        }
        set { super.accessibilityLabel = newValue }
    }

    override var accessibilityCustomActions: [UIAccessibilityCustomAction]? {
        get {
            guard let d = engine.practice else { return super.accessibilityCustomActions }
            var actions: [UIAccessibilityCustomAction] = []
            if d.allowsJump {
                actions.append(UIAccessibilityCustomAction(name: tr("Jump", "קפיצה")) { [weak self] _ in
                    self?.command(.jump)
                    return true
                })
            }
            if d.allowsDuck {
                actions.append(UIAccessibilityCustomAction(name: tr("Duck", "כיפוף")) { [weak self] _ in
                    self?.command(.duck)
                    return true
                })
            }
            if !d.stage.defence {
                actions.append(UIAccessibilityCustomAction(name: tr("Catch", "תפיסה")) { [weak self] _ in
                    self?.command(.catchBall)
                    return true
                })
            }
            return actions
        }
        set { super.accessibilityCustomActions = newValue }
    }

    // MARK: Touch (Android onTouchEvent)

    /// Name tags first (they are what players see), then the nearest visible body under the finger.
    private func hitActor(_ x: CGFloat, _ y: CGFloat) -> String? {
        let point = CGPoint(x: x, y: y)
        if let tag = tagRects.first(where: { $0.1.contains(point) }) { return tag.0 }
        var best: String?
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for (id, rect) in actorRects where rect.contains(point) {
            let d = distance2D(rect.midX - x, rect.midY - y)
            if d < bestDistance {
                bestDistance = d
                best = id
            }
        }
        return best
    }

    // Android 0.37: every finger counts: a thumb on the joystick and another on Catch, or two fingers moving the view.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let first = activeTouches.isEmpty
            activeTouches.insert(touch)
            actionDown(touch, touch.location(in: self), first: first)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let s = stickTouch, touches.contains(s) {
            let p = s.location(in: self)
            moveStick(p.x, p.y)
        }
        if let t = padTouch, touches.contains(t) {
            let p = t.location(in: self)
            movePad(p.x, p.y)
        }
        if let t = throwTouch, touches.contains(t) { follow(&throwWay, t, event) }
        if let t = pointer, touches.contains(t), gesture == "throw" { follow(&ballWay, t, event) }
        if pinchA != nil {
            updatePinch()
            return
        }
        guard let primary = pointer, touches.contains(primary), gesture != "look" else { return }
        actionMove(primary.location(in: self))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            activeTouches.remove(touch)
            if touch === stickTouch {
                releaseStick()
                continue
            }
            if touch === padTouch {
                releasePad(touch.location(in: self), touch.timestamp)
                continue
            }
            if touch === throwTouch {
                follow(&throwWay, touch, event)
                releaseThrow(touch.location(in: self), touch.timestamp)
                continue
            }
            if touch === pinchA || touch === pinchB {
                endPinch()
                continue
            }
            guard let primary = pointer, primary === touch else { continue }
            if gesture == "look" {
                pointer = nil
                continue
            }
            if gesture == "throw" { follow(&ballWay, touch, event) }
            actionUp(touch.location(in: self), touch.timestamp)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        activeTouches.subtract(touches)
        cancelInput()
    }

    private func actionDown(_ touch: UITouch, _ point: CGPoint, first: Bool) {
        let x = point.x
        let y = point.y
        if first {
            stickTouch = nil
            knob = .zero
            endPinch()
            pointer = nil
            padTouch = nil
            padKnob = .zero
            padAiming = false
            throwTouch = nil
        }
        if hit(jumpRect, point) {
            command(.jump)
            return
        }
        if hit(catchRect, point) {
            command(.catchBall)
            return
        }
        if hit(duckRect, point) {
            command(.duck)
            return
        }
        // Android 0.40: Throw: a tap in Easy and Standard; in Pro a flick up on it (followed on lifting the finger).
        if throwTouch == nil && hit(throwRect, point) {
            if engine.config.throwMode == .standard {
                throwTouch = touch
                throwStart = point
                throwStartAt = Int64(touch.timestamp * 1000)
                startWay(&throwWay, point, touch.timestamp)
            } else {
                throwAtLight()
            }
            return
        }
        // The ball's pad on the right: the ↑ pad (a swipe up) or the Aim stick, with its own finger like the joystick.
        if padR > 0 && padTouch == nil && distance2D(x - pad.x, y - pad.y) <= padR * 1.3 {
            padTouch = touch
            padAiming = aimControls()
            padStart = point
            padStartAt = Int64(touch.timestamp * 1000)
            padKnob = .zero
            if padAiming {
                aimedAt = nil
                if manualActive { resetLook() }
                movePad(x, y)
            }
            return
        }
        if rotateRect.contains(point) {
            cancelInput()
            onRotate?()
            return
        }
        if rosterRect.contains(point) {
            onRoster?()
            return
        }
        if cameraRect.contains(point) {
            if manualActive { resetLook() } else { playerCamera = !playerCamera }
            return
        }
        if returnRect.contains(point) {
            command(.requestReturn)
            return
        }
        if backRect.contains(point) {
            onBack?()
            return
        }
        if engine.actor(ownId)?.active == true && chatRect.contains(point) {
            onSay?()
            return
        }
        // The joystick, also for a player who is out: it looks around.
        if stickVisible() && stickR > 0 && stickTouch == nil && distance2D(x - stick.x, y - stick.y) <= stickR * 1.6 {
            stickTouch = touch
            stickForRun = stickRuns()
            moveStick(x, y)
            return
        }
        if pinchA != nil { return }
        if let held = pointer {
            if engine.practice == nil { startPinch(held, touch) }
            return
        }
        if networkWaiting || engine.actor(ownId)?.active == false {
            if engine.practice == nil {
                pointer = touch
                gesture = "look"
                startX = x
                startY = y
                dragged = false
            }
            return
        }
        if shoutRect.contains(point) {
            command(.shout)
            return
        }
        gestureCamera = arenaCamera
        gestureOrigin = engine.actor(ownId)?.position
        pointer = touch
        startX = x
        startY = y
        startAt = Int64(touch.timestamp * 1000)
        startWay(&ballWay, point, touch.timestamp)
        dragged = false
        catchCommitted = false
        secondTap = pendingTap != nil && startAt - tapAt <= Int64(engine.config.doubleTapMs) && distance2D(x - tapX, y - tapY) < 42
        if secondTap {
            pendingTap?.cancel()
            pendingTap = nil
            pendingTapAction = nil
        }
        var onBall = false
        if let hand = handPoints[ownId] { onBall = distance2D(x - hand.x, y - hand.y) < 45 }
        if engine.thrower == ownId && engine.phase == .circle && onBall {
            gesture = "toss"
        } else if engine.canAim(ownId) && engine.config.throwMode == .standard && onBall {
            gesture = "throw"
        } else {
            gesture = "move"
        }
        let catchPhase = (engine.phase == .air && engine.called == ownId) || (engine.phase == .flight && engine.thrower != ownId)
        if !secondTap && catchPhase {
            heldCatch = afterDelay(Double(engine.config.doubleTapMs) / 1000.0) { [weak self] in
                guard let self else { return }
                self.heldCatch = nil
                if self.pointer != nil && !self.dragged {
                    self.command(.catchBall)
                    self.catchCommitted = true
                }
            }
        }
    }

    private func actionMove(_ point: CGPoint) {
        let dx = point.x - startX
        let dy = point.y - startY
        let distance = distance2D(dx, dy)
        if distance > 10 {
            dragged = true
            heldCatch?.cancel()
            heldCatch = nil
            pendingTap?.cancel()
            pendingTap = nil
            pendingTapAction = nil
        }
        if dragged {
            switch gesture {
            case "move":
                command(.move(inverseVector(dx, dy) * min(1.0, Double(distance / 40))))
            case "throw":
                if engine.config.throwMode == .standard {
                    aimedAt = nil
                    command(.aim(inverseVector(dx, dy)))
                }
            default:
                break
            }
        }
    }

    private func actionUp(_ point: CGPoint, _ time: TimeInterval) {
        if pointer == nil { return }
        heldCatch?.cancel()
        heldCatch = nil
        pointer = nil
        let x = point.x
        let y = point.y
        let now = Int64(time * 1000)
        let dx = x - startX
        let dy = y - startY
        if dragged {
            if gesture == "toss" && dy < -18 {
                // Physical points and gesture time (Android dp and milliseconds).
                let power = TossGesture.power(Double(-dy), numericCast(now - startAt))
                let drift = Double(dx / max(abs(dy), 30))
                command(.toss(power: power, drift: Kotlin.clamp(drift, -1, 1)))
            }
            if gesture == "throw" {
                command(.throwBall(power: AimLight.flickPower(FlickSpeed.speed(ballWay))))
            }
            command(.move(V.zero))
            return
        }
        if engine.canAim(ownId) && engine.config.throwMode != .standard {
            singleTap(x, y)
            return
        }
        if secondTap {
            secondTap = false
            command(.duck)
            return
        }
        if catchCommitted { return }
        // Catch-only lessons have no double-tap duck to disambiguate. Respond to
        // the tap now; movement drags already returned above.
        if engine.ball.holder != ownId {
            singleTap(x, y)
            tapAt = now
            tapX = x
            tapY = y
            // Remember a possible second tap without delaying the first catch.
            let forget: @MainActor () -> Void = { [weak self] in
                guard let self else { return }
                self.pendingTap = nil
                self.pendingTapAction = nil
            }
            pendingTapAction = forget
            pendingTap = afterDelay(Double(engine.config.doubleTapMs) / 1000.0) { forget() }
            return
        }
        if let previous = pendingTapAction {
            pendingTap?.cancel()
            pendingTap = nil
            pendingTapAction = nil
            previous()
        }
        tapAt = now
        tapX = x
        tapY = y
        let action: @MainActor () -> Void = { [weak self] in
            guard let self else { return }
            self.pendingTap = nil
            self.pendingTapAction = nil
            self.singleTap(x, y)
        }
        pendingTapAction = action
        pendingTap = afterDelay(Double(engine.config.doubleTapMs) / 1000.0) { action() }
    }

    private func singleTap(_ x: CGFloat, _ y: CGFloat) {
        let target = hitActor(x, y)
        if engine.phase == .circle && engine.thrower == ownId {
            if let t = target, t != ownId, let chosen = engine.actor(t) {
                if let choose = onChoose { choose(chosen) } else { command(.select(target: t)) }
            }
            return
        }
        if engine.canAim(ownId) && engine.config.throwMode != .standard {
            tapThrow(x, y, target)
            return
        }
        if let d = engine.practice, engine.canAim(ownId) {
            guard let me = engine.actor(ownId) else { return }
            let marked = ballPoint(d.target, d.stage.skill == .ground ? 0.0 : d.targetHeight)
            if distance2D(x - marked.x, y - marked.y) < 80 || target != nil {
                let aimAt = target.flatMap { engine.actor($0)?.position } ?? d.target
                command(.aim(aimAt - me.position))
                return
            }
            // Android inverts the projected 16 m square at the target's (ball-scaled) height (Matrix.setPolyToPoly); the
            // camera's own inverse at that height is the same mapping.
            let at = arenaCamera.ground(Double(x), Double(y), max(Double(bounds.width), 1), max(Double(bounds.height), 1), d.targetHeight * 2)
            command(.aim(V(at.x, at.y) - me.position))
            return
        }
        if engine.canAim(ownId) {
            if let t = target, t != ownId, let other = engine.actor(t), let me = engine.actor(ownId) {
                aimedAt = t
                playerCamera = false
                command(.aim((other.position - me.position).unit()))
            }
            return
        }
        command(.catchBall)
    }

    // MARK: Tap and timed-target throws (Android `aimCentre`, `drawTarget`, `pointAt`, `tapThrow`)

    private func aimCentre() -> V? {
        if let p = engine.practice, p.stage.throwing && p.stage.skill != .call { return aimSpot ?? p.target }
        if let id = aimedAt, let a = engine.actor(id), a.active { return a.position }
        // Android 0.40: Standard: the moving dot goes round the light (on the player the light is on), as it went round a
        // chosen player.
        if engine.practice == nil && engine.config.throwMode == .target {
            if let id = aimLocked, let a = engine.actor(id), a.active { return a.position }
            return aimSpot
        }
        return nil
    }

    private func aimSide(_ target: V) -> V {
        let from = engine.actor(ownId)?.position ?? target
        let d = (target - from).unit()
        return V(-d.y, d.x)
    }

    /// The Standard control's moving dot over the chosen player (or practice target), in the player's rank colour.
    private func drawTarget(_ ctx: CGContext) {
        displayedAim = nil
        if !engine.canAim(ownId) || engine.config.throwMode != .target || networkWaiting { return }
        guard let centre = aimCentre(), let me = engine.actor(ownId) else { return }
        let dot = TargetThrow.dot(engine.time, (centre - me.position).length())
        let base = engine.practice?.targetHeight ?? 1.03
        let aim = TargetThrow.Aim(position: centre + aimSide(centre) * dot.0, height: dot.1 + base - 1.03)
        displayedAim = aim
        let p = ballPoint(aim.position, aim.height)
        let color = ProgressRanks.at(me.member.points ?? rankPoints).color
        for (radius, fill) in [(CGFloat(9), UInt32(0xff17283f)), (7.5, 0xffffffff), (5.5, color)] {
            ctx.setFillColor(argbColor(fill).cgColor)
            ctx.fillEllipse(in: CGRect(x: p.x - radius, y: p.y - radius, width: radius * 2, height: radius * 2))
        }
    }

    /// Invert the projected vertical target plane, preserving foot/face and side taps.
    private func pointAt(_ x: CGFloat, _ y: CGFloat, _ centre: V) -> TargetThrow.Aim? {
        let side = aimSide(centre)
        let source: [Double] = [-2, -0.6, 2, -0.6, 2, 3.4, -2, 3.4]
        let camera = gestureCamera ?? arenaCamera
        let w = Double(bounds.width)
        let h = Double(bounds.height)
        var screen: [Double] = []
        for i in 0...3 {
            let v = centre + side * source[2 * i]
            let p = camera.project(v.x, v.y, source[2 * i + 1] * 2.0, w, h)
            screen.append(p.x)
            screen.append(p.y)
        }
        guard let mapped = ArenaView.mapThroughQuad(screen, source, Double(x), Double(y)) else { return nil }
        let aim = TargetThrow.Aim(position: centre + side * mapped.0, height: mapped.1)
        return TargetThrow.valid(aim.position, aim.height, engine.config) ? aim : nil
    }

    /// Android `Matrix.setPolyToPoly(src, 0, dst, 0, 4)` + `mapPoints`: the perspective transform taking the four `from`
    /// points (x0, y0, …, x3, y3) to the four `to` points, applied to (x, y).
    static func mapThroughQuad(_ from: [Double], _ to: [Double], _ x: Double, _ y: Double) -> (Double, Double)? {
        // Unknowns h0…h7 of u = (h0 x + h1 y + h2) / (h6 x + h7 y + 1), v = (h3 x + h4 y + h5) / (h6 x + h7 y + 1).
        var m = [[Double]](repeating: [Double](repeating: 0, count: 9), count: 8)
        for i in 0...3 {
            let sx = from[2 * i]
            let sy = from[2 * i + 1]
            let u = to[2 * i]
            let v = to[2 * i + 1]
            m[2 * i] = [sx, sy, 1, 0, 0, 0, -sx * u, -sy * u, u]
            m[2 * i + 1] = [0, 0, 0, sx, sy, 1, -sx * v, -sy * v, v]
        }
        for col in 0..<8 {
            var pivot = col
            for row in col..<8 where abs(m[row][col]) > abs(m[pivot][col]) { pivot = row }
            if abs(m[pivot][col]) < 1e-12 { return nil }
            m.swapAt(col, pivot)
            for row in 0..<8 where row != col {
                let factor = m[row][col] / m[col][col]
                if factor == 0 { continue }
                for k in col..<9 { m[row][k] -= factor * m[col][k] }
            }
        }
        let hm = (0..<8).map { m[$0][8] / m[$0][$0] }
        let d = hm[6] * x + hm[7] * y + 1
        if abs(d) < 1e-12 { return nil }
        return ((hm[0] * x + hm[1] * y + hm[2]) / d, (hm[3] * x + hm[4] * y + hm[5]) / d)
    }

    /// Android `tapThrow`: Easy throws at the exact tapped point; Standard first picks a target, then throws at the
    /// moving dot when tapped.
    private func tapThrow(_ x: CGFloat, _ y: CGFloat, _ target: String?) {
        var other: String?
        if let t = target, t != ownId, engine.actor(t)?.active == true { other = t }
        let point = CGPoint(x: x, y: y)
        let label = other.flatMap { id in tagRects.first(where: { $0.0 == id })?.1.contains(point) } ?? false
        if engine.config.throwMode == .target {
            if let o = other, aimedAt == nil || (label && o != aimedAt), engine.practice == nil {
                aimedAt = o
                playerCamera = false
                displayedAim = nil
                return
            }
            if let aim = displayedAim {
                command(.pointThrow(point: aim.position, height: aim.height))
                displayedAim = nil
            }
            return
        }
        if label {
            aimedAt = other
            playerCamera = false
            return
        }
        var centre: V?
        if let p = engine.practice {
            centre = p.target
        } else if let o = other, let a = engine.actor(o) {
            centre = a.position
        } else if let c = aimCentre() {
            centre = c
        } else {
            var best: GameActor?
            var bestDistance = CGFloat.greatestFiniteMagnitude
            for a in engine.activeActors where a.member.id != ownId {
                let p = ballPoint(a.position, 1.0)
                let d = distance2D(x - p.x, y - p.y)
                if best == nil || d < bestDistance {
                    best = a
                    bestDistance = d
                }
            }
            centre = best?.position
        }
        guard let c = centre, let aim = pointAt(x, y, c) else { return }
        command(.pointThrow(point: aim.position, height: aim.height))
    }

    private func attackInstruction() -> String {
        if aimControls() { return lightInstruction() }
        switch engine.config.throwMode {
        case .easy:
            // Everyone is in view while choosing (everyoneCamera): tapping a player throws at them.
            if aimedAt == nil {
                return tr("Tap a player to throw at them.\nTap a name to see that player up close.",
                          "געו בשחקן כדי לזרוק עליו.\nגעו בשם כדי לראות את השחקן מקרוב.")
            }
            return tr("Tap the exact spot to throw. Tap a name to bring the target into view.", "געו במקום המדויק כדי לזרוק. געו בשם כדי לראות את המטרה.")
        case .target:
            if aimCentre() == nil {
                return tr("Choose a player or name to show the moving target.", "בחרו שחקן או שם כדי להציג את הנקודה הנעה.")
            }
            return tr("Tap when the dot is where you want to hit. Farther means faster.", "געו כשהנקודה במקום שבו רוצים לפגוע. רחוק יותר פירושו מהר יותר.")
        case .standard:
            return tr("Aim by tapping a player or their name label.\nFlick from your ball to throw.", "כוונו בנגיעה בשחקן או בתווית השם שלו.\nהחליקו מהכדור כדי לזרוק.")
        }
    }

    /// Android 0.40 `lightInstruction`: after SPUD!, with Aim and Throw on the screen: the same words as the buttons.
    /// Before the stop call, when it is not required, the call is there too, above Aim and Throw (Android 0.41, the owner,
    /// 2026-12-29).
    private func lightInstruction() -> String {
        let how = lightHow()
        if engine.phase != .shout { return how }
        return how + "\n" + tr("Or first tap Stop! to stop the runners.", "או קודם לחצו עמודו! כדי לעצור את הרצים.")
    }

    private func lightHow() -> String {
        switch engine.config.throwMode {
        case .easy:
            return tr("Tap a player to throw at them,\nor move the light with Aim and tap Throw.",
                      "געו בשחקן כדי לזרוק עליו,\nאו הזיזו את האור עם \"כיוון\" ולחצו \"זריקה\".")
        case .target:
            return tr("Move the light with Aim.\nTap Throw when the dot is where you want to hit.",
                      "הזיזו את האור עם \"כיוון\".\nלחצו \"זריקה\" כשהנקודה במקום שבו רוצים לפגוע.")
        case .standard:
            return tr("Move the light with Aim, or tap a player.\nFlick up on Throw: faster is stronger.",
                      "הזיזו את האור עם \"כיוון\", או געו בשחקן.\nהחליקו מעלה על \"זריקה\": מהר יותר = חזק יותר.")
        }
    }

    private func cancelInput() {
        padTouch = nil
        padKnob = .zero
        padAiming = false
        throwTouch = nil
        heldCatch?.cancel()
        heldCatch = nil
        catchCommitted = false
        secondTap = false
        pendingTap?.cancel()
        pendingTap = nil
        pendingTapAction = nil
        pointer = nil
        gestureCamera = nil
        gestureOrigin = nil
        stickTouch = nil
        knob = .zero
        lastStick = V.zero
        endPinch()
        if engine.result == nil { command(.move(V.zero)) }
    }
}
