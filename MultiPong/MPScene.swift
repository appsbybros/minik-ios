import SpriteKit
import UIKit

final class MPScene: SKScene {
    var engine: MPEngine
    var onFrame: (([MPEvent]) -> Void)?
    var remoteCharacter: String?
    var remoteIcon = "🐱"
    var guidePoint: MPPoint?
    var guideDirection: Double?
    /// Ball assistance (Android `reception_assistance`): slow motion for this player's return and the reception zoom.
    var preferences = MPPreferences()
    private var receptionView = CrossReceptionCamera()
    private let cameraNode = SKCameraNode()
    private var previousTime: TimeInterval = 0, accumulator = 0.0
    private var activeTouch: UITouch?, previousTouch: MPPoint?, previousTouchTime = 0.0
    /// Android fcfd6b2 ModernCourt `standardGesture`: Standard (tap control without automatic contact) away from a serve separates
    /// footwork from aiming. A finger that has not moved 12 points is a tap (one return from the current stance at finger-up); a
    /// drag moves the player, or, once the incoming ball is reachable (`canAimReturn`), aims the return from where aiming began.
    private var standardGesture = false, standardDragged = false, standardAiming = false, standardStarted = false
    private var standardAnchor = MPPoint(0.5, 0.87), standardDown = CGPoint.zero, standardAimX: CGFloat = 0
    private var standardSamples: [(time: TimeInterval, point: CGPoint)] = []
    private var arenaOrigin = CGPoint.zero, worldScale = 1.0
    /// Android 5d4719b `arena.height() / 1672`: the arena's (the table's length on screen) vertical scale. The landscape strip plan
    /// may show the table shorter than the players' scale (`worldScale`, Android `actorScale`): a lower camera.
    private var verticalScale = 1.0
    /// Android 5d4719b `keepOuts` (ReservedArea.keepOut): the landscape strip over the court (view coordinates); empty in portrait.
    private var keepOuts: [CGRect] = []
    /// Android LocalizedActivity's illustrated setting: modern_surround fills the whole screen behind the court.
    private let backdropNode = SKSpriteNode()
    private let floorNode = SKSpriteNode(), actorNode = SKSpriteNode(), paddleNode = SKSpriteNode()
    /// Android 3b52d51 `tabletop`: the arena painting is drawn only inside its authored table and net, not its old oval rug.
    private let floorCrop = SKCropNode(), floorMask = SKShapeNode()
    /// The tabletop in scene coordinates.
    private var tabletopScene: CGPath = CGMutablePath()
    private let actorCrop = SKCropNode(), actorMask = SKShapeNode()
    private let frontCrop = SKCropNode(), frontMask = SKShapeNode(), armCrop = SKCropNode(), armMask = SKShapeNode(), armNode = SKSpriteNode()
    /// Android a9140c3/4969038 `drawMinik`: the far Minik (atlas FRONT pose) and its shadow outside the tabletop, and its traced
    /// hands and paddle over it.
    private let farCrop = SKCropNode(), farMask = SKShapeNode(), farShadow = SKShapeNode(), farBody = SKSpriteNode()
    private let farHandsCrop = SKCropNode(), farHandsMask = SKShapeNode(), farHands = SKSpriteNode()
    /// Android 3b52d51 `SunsetTerrace.foreground`: the terrace's foreground foliage over the court (with the backdrop, unzoomed).
    private let foliageCrop = SKCropNode(), foliageMask = SKShapeNode(), foliage = SKSpriteNode()
    private let ballNode = SKShapeNode(circleOfRadius: 1), shadowNode = SKShapeNode(ellipseOf: CGSize(width: 2, height: 1))
    private let bounceNode = SKShapeNode(), guideNode = SKShapeNode(), iconNode = SKLabelNode()
    private var textures: [String: SKTexture] = [:]
    /// Android 7254ab2 `localCharacterId`: the player's own avatar, drawn whole from behind in a classic one-on-one match; Flare
    /// until the player chooses a character (Android cd336d3 ProfileAvatar.DEFAULT).
    var localCharacterId = MPProfileAvatar.defaultCharacter { didSet { if localCharacterId != oldValue { playerFoot = nil; layoutCourt() } } }
    /// Android `tutorial != null`: the guide keeps the paddle-only court.
    var tutorial = false { didSet { if tutorial != oldValue { layoutCourt() } } }
    private let atlas = MPXPoseAtlas.shared
    private var selectedLocalCharacter: String { MPRoster.find(localCharacterId)?.id ?? MPProfileAvatar.defaultCharacter }
    /// Android `showsLocalAvatar` (needs the bundled pose art).
    var showsLocalAvatar: Bool { !tutorial && atlas.has(selectedLocalCharacter) }
    /// The table's horizontal scale: the long table keeps its length and gets wider (Android e7fb968: portrait ×1.3, landscape
    /// ×1.85, within the screen), not the players.
    private var horizontalScale = 1.0
    /// Android e7fb968 `unit`: the size unit for the ball, rings and marks: the table width before its sideways widening, so they
    /// stay round.
    private var unit = 754.0
    /// Android 0a88c47 `footwork`: one drag reaches the whole footwork range (.02–.98).
    private let footwork = MPFootworkDrag()
    /// Android `PORTRAIT_WIDENING`, `LANDSCAPE_GROWTH`, `HAND_SIDE` and `HAND_BAND`: the table x where the racket hand changes
    /// (forehand right of it) and the half-width of the band that keeps the current hand.
    static let portraitWidening = 1.3, landscapeGrowth = 1.3, handSide = 0.38, handBand = 0.03
    private var playerHeight = 0.0
    /// The avatar's foot in view coordinates (y down), eased toward the paddle.
    private var playerFoot: CGPoint?
    private var playerMirror = false, playerStrokeId = -1, observedContact = -1, contactAge = 10.0
    private let gait = MPGait()
    private let playerNode = SKSpriteNode(), playerShadow = SKShapeNode(), compactFrame = SKSpriteNode()
    private(set) var localPlayerGeometry: MPXPoseAtlas.Geometry?
    init(engine: MPEngine) {
        self.engine = engine
        super.init(size: CGSize(width: 430, height: 760))
        scaleMode = .resizeFill; backgroundColor = UIColor(red: 0.92, green: 0.68, blue: 0.45, alpha: 1)
        // Android 5c1aa4d: the evening terrace (SunsetTerrace) is the setting around the classic table too. Android draws it as its
        // own view, outside the reception zoom, so it is a child of the camera here (with the foreground foliage).
        backdropNode.texture = SKTexture(imageNamed: "mpx_sunset_portrait"); backdropNode.zPosition = -1
        // Android 3b52d51: the arena painting clipped to its tabletop (the earlier faded floor is gone).
        floorNode.anchorPoint = CGPoint(x: 0, y: 1); floorNode.texture = texture("ping_pong_arena")
        floorCrop.maskNode = floorMask; floorCrop.addChild(floorNode); floorCrop.zPosition = 0
        // Android 5375378 order: arena, table frame, bounce, ball shadow, (the ball when behind the far player), the far player,
        // the ball in front of it, the local player or paddle, then the ball nearest the viewer.
        floorNode.zPosition = 0; actorNode.zPosition = 1; bounceNode.zPosition = 2; shadowNode.zPosition = 3; paddleNode.zPosition = 4; ballNode.zPosition = 5; guideNode.zPosition = 6; iconNode.zPosition = 3.2
        ballNode.fillColor = .white; ballNode.strokeColor = .lightGray; ballNode.lineWidth = 0.8
        shadowNode.fillColor = .black; shadowNode.strokeColor = .clear; shadowNode.alpha = 0.22
        bounceNode.fillColor = .clear; bounceNode.strokeColor = .white; bounceNode.lineWidth = 2
        guideNode.fillColor = .clear; guideNode.strokeColor = .yellow; guideNode.lineWidth = 4
        iconNode.fontSize = 38
        compactFrame.anchorPoint = CGPoint(x: 0, y: 1); compactFrame.zPosition = 0.5; compactFrame.isHidden = true
        playerShadow.fillColor = UIColor(red: 7 / 255, green: 28 / 255, blue: 39 / 255, alpha: 85 / 255); playerShadow.strokeColor = .clear
        playerShadow.zPosition = 3.5; playerShadow.isHidden = true; playerNode.zPosition = 4; playerNode.isHidden = true
        actorCrop.maskNode = actorMask; actorCrop.addChild(actorNode); actorCrop.zPosition = 3.2
        frontCrop.maskNode = frontMask; frontCrop.addChild(armCrop); armCrop.maskNode = armMask; armCrop.addChild(armNode); frontCrop.zPosition = 3.3
        farShadow.fillColor = UIColor(red: 7 / 255, green: 28 / 255, blue: 39 / 255, alpha: 85 / 255); farShadow.strokeColor = .clear
        farCrop.maskNode = farMask; farCrop.addChild(farShadow); farCrop.addChild(farBody); farCrop.zPosition = 3.2; farBody.zPosition = 0.01
        farHandsCrop.maskNode = farHandsMask; farHandsCrop.addChild(farHands); farHandsCrop.zPosition = 3.3
        farCrop.isHidden = true; farHandsCrop.isHidden = true
        // Android 0e834a7 ModernCourt (owner's report 4.1, 13 December 2026): the foreground plants stand between the players and
        // the camera, drawn after both players (the far player 3.2-3.3, the local player and paddle 4) and before a ball coming
        // towards the near player (5) and the guide (6); a ball behind the far player or short of the near one (3.1, 3.4) goes
        // behind them.
        foliageCrop.maskNode = foliageMask; foliageCrop.addChild(foliage); foliageCrop.zPosition = 4.5
        [actorMask, frontMask, armMask, farMask, farHandsMask, floorMask, foliageMask].forEach { $0.fillColor = .white; $0.strokeColor = .clear; $0.lineWidth = 0 }
        let nodes: [SKNode] = [floorCrop, compactFrame, actorCrop, frontCrop, farCrop, farHandsCrop, bounceNode, shadowNode, playerShadow, playerNode, paddleNode, ballNode, guideNode, iconNode]
        nodes.forEach(addChild)
        // Android ReceptionCamera: a camera that zooms about a fixed pivot; touches map back through it.
        addChild(cameraNode); camera = cameraNode
        cameraNode.addChild(backdropNode); cameraNode.addChild(foliageCrop)
    }
    required init?(coder: NSCoder) { return nil }
    override func didMove(to view: SKView) { view.isMultipleTouchEnabled = false; layoutCourt() }
    override func didChangeSize(_ oldSize: CGSize) { layoutCourt() }
    func setActive(_ active: Bool) { engine.paused = !active; isPaused = !active; previousTime = 0; accumulator = 0; if !active { cancelTouch() } }
    func replaceEngine(_ engine: MPEngine) { cancelTouch(); self.engine = engine; previousTime = 0; accumulator = 0; render() }
    private func texture(_ name: String) -> SKTexture {
        if let existing = textures[name] { return existing }
        // Multi Ping Pong keeps the Minik frames its Android twin (MinikCrossPong) ships; the shared catalog now holds
        // Ping Pong's newer drawings, so these come from the Multi-only mpx_ copies.
        let frozen = (name.hasPrefix("minik_left_") || name.hasPrefix("minik_motion_")) && name != "minik_motion_body"
        let value = SKTexture(imageNamed: (frozen ? "mpx_" : "mp_") + name); value.filteringMode = .linear; textures[name] = value; return value
    }
    /// Android 7254ab2 `ModernCourt.onSizeChanged`: the ordinary Pong full-avatar framing. Both feet and the table legs get real
    /// floor space; changing the view never changes match physics. The guide keeps the paddle-only framing.
    private func layoutCourt() {
        let w = Double(size.width), h = Double(size.height)
        guard w > 1, h > 1 else { return }
        let top: Double
        let wide = w > h
        var x = 0.0
        verticalScale = 0
        if wide && showsLocalAvatar && !keepOuts.isEmpty, let p = stripPlan(w, h) {
            // Android 5d4719b: under the strip, the court centred with the players at least as big as with nothing over it.
            worldScale = p.scale; verticalScale = p.scale * p.depth; horizontalScale = p.table
            x = p.x; top = p.y
        } else if showsLocalAvatar {
            let fitted = min((h - 24) / 2180, (w - 16) / 1120)
            if wide {
                // Android e7fb968: landscape: the largest table that still shows the far player's head and the near player's shoes.
                // With the landscape strip over the court (`keepOuts`) the strip plan above applies; this is the court with nothing
                // over it (before the strip is laid out).
                let unitRacket = Double(atlas.geometry(selectedLocalCharacter, .rear, mirror: false, foot: .zero, height: 550, phase: 2)?.racket.y ?? 0)
                let foot = max(1627, MPNearPlayerProjection.imageY(0.87) - unitRacket)
                worldScale = max(0.01, max(fitted, min(fitted * MPScene.landscapeGrowth, (h - 10) / (254 + foot))))
            } else { worldScale = max(0.01, fitted) }
            playerHeight = 550 * worldScale
            horizontalScale = max(worldScale, min(worldScale * (wide ? 1.85 : MPScene.portraitWidening), (w - 32) / 941))
            // Android 0a88c47: the user's drawn body stays on screen over the whole footwork range (.02–.98) with the racket hand the
            // player really uses there (handAt): the table first slides sideways, and narrows only if it must.
            let fore = bodyAround(false), back = bodyAround(true)
            func paddle(_ u: Double, _ hs: Double) -> Double { (93 + u * 754) * hs }
            func extent(_ hs: Double) -> (l: Double, r: Double) {
                (min(93 * hs, paddle(0.02, hs) + back.l, paddle(MPScene.handSide - MPScene.handBand, hs) + fore.l),
                 max(847 * hs, paddle(0.98, hs) + fore.r, paddle(MPScene.handSide + MPScene.handBand, hs) + back.r))
            }
            let lo = 8.0, hi = w - 8
            while horizontalScale > worldScale * 0.6, extent(horizontalScale).r - extent(horizontalScale).l > hi - lo { horizontalScale *= 0.98 }
            x = (w - 941 * horizontalScale) / 2
            let reach = extent(horizontalScale)
            if reach.r - reach.l > hi - lo || (x + reach.l < lo && x + reach.r > hi) { x = (lo + hi) / 2 - (reach.l + reach.r) / 2 }
            else if x + reach.l < lo { x = lo - reach.l }
            else if x + reach.r > hi { x = hi - reach.r }
            if wide {
                // Android 3b52d51: in landscape the neutral player's shoes are anchored to the floor near the bottom; the accepted
                // table scale stays, only its placement changes.
                let racket = atlas.geometry(selectedLocalCharacter, .rear, mirror: false, foot: .zero, height: 550 * worldScale, phase: 2)?.racket.y ?? 0
                let footOffset = max(1627 * worldScale, MPNearPlayerProjection.imageY(0.87) * worldScale - Double(racket))
                top = max(254 * worldScale, h - 10 - footOffset)
            } else { top = max(254 * worldScale, h - 24 - 1827 * worldScale) }
        } else {
            worldScale = max(0.01, min((h - 24) / 1793, (w - 16) / MPProjection.tableWidth))
            horizontalScale = worldScale
            x = (w - 941 * horizontalScale) / 2
            top = h - 24 - 1437 * worldScale
        }
        if verticalScale <= 0 { verticalScale = worldScale }
        playerHeight = 550 * worldScale; playerFoot = nil; unit = 754 * worldScale
        // Cover the whole scene, top aligned, keeping the art's proportions (Android SunsetTerrace).
        let landscape = size.width > size.height
        let art = landscape ? (width: 1794.0, height: 877.0) : (width: 941.0, height: 1672.0)
        backdropNode.texture = SKTexture(imageNamed: landscape ? "mpx_sunset_landscape" : "mpx_sunset_portrait")
        let cover = max(Double(size.width) / art.width, Double(size.height) / art.height)
        // In the camera's coordinates (its centre is the view's centre).
        backdropNode.size = CGSize(width: art.width * cover, height: art.height * cover)
        backdropNode.position = CGPoint(x: 0, y: Double(size.height) / 2 - art.height * cover / 2)
        // Android 3b52d51 `SunsetTerrace.drawForeground`: the same painting's foreground foliage, over the court.
        let painting = CGRect(x: -art.width * cover / 2, y: -Double(size.height) / 2, width: art.width * cover, height: art.height * cover)
        // Android 0e834a7 `SunsetTerrace.plantsCut`: the colour cut-out of the leaves and flowers, unmasked; without it the
        // painting inside the traced outline, as before.
        if let cut = UIImage(named: landscape ? "mpx_sunset_landscape_plants" : "mpx_sunset_portrait_plants"), cut.size == CGSize(width: art.width, height: art.height) {
            foliageCrop.maskNode = nil
            foliage.texture = SKTexture(image: cut)
        } else {
            let foliagePath = CGMutablePath()
            foliagePath.addPath(MPXTerraceFoliage.path(portrait: !landscape, in: painting), transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 0))
            foliageMask.path = foliagePath
            foliageCrop.maskNode = foliageMask
            foliage.texture = backdropNode.texture
        }
        foliage.size = backdropNode.size; foliage.position = backdropNode.position
        placeCamera()
        arenaOrigin = CGPoint(x: x, y: h - top)
        floorNode.position = arenaOrigin; floorNode.size = CGSize(width: 941 * horizontalScale, height: 1672 * verticalScale)
        // Android 3b52d51 `tabletop` (arena pixels, y down): the table outline with its rounded corners, the two net posts and the
        // net band; scaled by the table's horizontal and vertical scales and moved to the arena.
        let outline = CGMutablePath()
        outline.move(to: CGPoint(x: 155, y: 186)); outline.addLine(to: CGPoint(x: 785, y: 186)); outline.addQuadCurve(to: CGPoint(x: 821, y: 222), control: CGPoint(x: 820, y: 186))
        outline.addLine(to: CGPoint(x: 849, y: 1406)); outline.addQuadCurve(to: CGPoint(x: 804, y: 1457), control: CGPoint(x: 850, y: 1457))
        outline.addLine(to: CGPoint(x: 133, y: 1457)); outline.addQuadCurve(to: CGPoint(x: 91, y: 1409), control: CGPoint(x: 91, y: 1457))
        outline.addLine(to: CGPoint(x: 122, y: 222)); outline.addQuadCurve(to: CGPoint(x: 155, y: 186), control: CGPoint(x: 122, y: 186)); outline.closeSubpath()
        let leftPost = CGPath(roundedRect: CGRect(x: 73, y: 694, width: 39, height: 110), cornerWidth: 18, cornerHeight: 18, transform: nil)
        let rightPost = CGPath(roundedRect: CGRect(x: 829, y: 694, width: 39, height: 110), cornerWidth: 18, cornerHeight: 18, transform: nil)
        let net = CGPath(rect: CGRect(x: 96, y: 727, width: 750, height: 59), transform: nil)
        let authored = outline.union(leftPost).union(rightPost).union(net)
        let placed = CGMutablePath(), scenePath = CGMutablePath()
        placed.addPath(authored, transform: CGAffineTransform(a: horizontalScale, b: 0, c: 0, d: verticalScale, tx: Double(arenaOrigin.x), ty: top))
        scenePath.addPath(placed, transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: size.height))
        tabletopScene = scenePath
        floorMask.path = scenePath
        // The far player is drawn outside the tabletop.
        farMask.path = CGPath(rect: CGRect(x: -w, y: -h, width: 3 * w, height: 3 * h), transform: nil).subtracting(scenePath)
        renderCompactFrame()
        render()
    }
    // ---- landscape strip (Android 5d4719b ModernCourt.keepOut / stripPlan / cornerPlan) ------------------------------------------
    /// The strip's box over the court (empty in portrait); the classic score is the strip's own text, so `scores` is not used here.
    func strip(keepOut: [CGRect], scores: CGRect?) {
        if keepOut == keepOuts { return }
        keepOuts = keepOut
        layoutCourt()
    }
    /// The classic court draws no score cells of its own (the strip shows the score line).
    func stripScores(height: Double, maxWidth: Double) -> CGSize? { nil }
    /// Android `CORNER_MIN_DEPTH`, `NEAR_SHOWN`, `FAR_HEAD`, `STRIP_MIN_DEPTH`, `STRIP_NEAR_SHOWN`: the lowest camera (share of the
    /// table's authored length on screen), the share of the user's drawn height (from the head) kept on screen, the far player's
    /// head above the table (arena pixels), and the same two under the strip (only as far as the players need, from the head to
    /// the hands).
    static let cornerMinDepth = 0.42, nearShown = 0.62, farHead = 470.0, stripMinDepth = 0.25, stripNearShown = 0.55
    /// `scale`: players, ball and marks; `depth`: the table's length on screen against that (a lower camera); `table`: the table's
    /// width scale; `x`, `y`: the arena's corner (view coordinates).
    private struct CornerPlan { let scale: Double, depth: Double, table: Double, x: Double, y: Double }
    /// Android `cornerPlan`: the biggest players (and ball) for which the far player's head over their whole sideways range, the
    /// table, and the user from the head to `nearShown` over the whole footwork range fit the screen clear of `keep`. The table
    /// first gets shorter on screen (a lower camera, down to `minDepth`) and narrower (down to portrait's widening), then
    /// everything gets smaller; never bigger than `most`.
    private func cornerPlan(_ w: Double, _ h: Double, _ keep: [CGRect], nearShown: Double = MPScene.nearShown, minDepth: Double = MPScene.cornerMinDepth,
                            most: Double = .greatestFiniteMagnitude) -> CornerPlan? {
        let m = 8.0, clear = 4.0
        let avoid = keep.map { $0.insetBy(dx: -clear, dy: -clear) }
        guard let unitPose = atlas.geometry(selectedLocalCharacter, .rear, mirror: false, foot: .zero, height: 550, phase: 2) else { return nil }
        let fore = bodyAround(false, height: 550), back = bodyAround(true, height: 550)
        let bounds = unitPose.bounds, racketY = Double(unitPose.racket.y)
        func paddle(_ u: Double, _ hs: Double) -> Double { (93 + u * 754) * hs }
        func extent(_ s: Double, _ hs: Double) -> (l: Double, r: Double) {
            (min(93 * hs, paddle(0.02, hs) + back.l * s, paddle(MPScene.handSide - MPScene.handBand, hs) + fore.l * s),
             max(847 * hs, paddle(0.98, hs) + fore.r * s, paddle(MPScene.handSide + MPScene.handBand, hs) + back.r * s))
        }
        func placeAt(_ s: Double, _ depth: Double, _ hs: Double, _ x: Double, _ l: Double, _ r: Double) -> CornerPlan? {
            let v = s * depth
            // Parts relative to the arena's top: left, right, top, bottom.
            let farHalf = 0.5 * 540 * s
            let far = [x + 93 * hs - farHalf, x + 847 * hs + farHalf, 186 * v - MPScene.farHead * s, 186 * v + 190 * s]
            let tableBox = [x + 93 * hs, x + 847 * hs, 186 * v, 1627 * v]
            let floor = 1627 * v
            let footRest = max(floor, MPNearPlayerProjection.imageY(0.87) * v - racketY * s)
            let near = [x + l, x + r, floor + Double(bounds.minY) * s, footRest + (Double(bounds.minY) + Double(bounds.height) * nearShown) * s]
            let parts = [far, tableBox, near]
            let lo = m - far[2], hi = h - m - near[3]
            if lo > hi { return nil }
            var banned: [(low: Double, high: Double)] = []
            for p in parts {
                for o in avoid where p[1] > Double(o.minX) && p[0] < Double(o.maxX) { banned.append((low: Double(o.minY) - p[3], high: Double(o.maxY) - p[2])) }
            }
            let want = ((lo + hi) / 2).mpClamp(lo, hi)
            var candidates = [want, lo, hi]
            for b in banned { candidates.append(b.low); candidates.append(b.high) }
            let free = candidates.filter { c in c >= lo && c <= hi && !banned.contains { c > $0.low + 0.01 && c < $0.high - 0.01 } }
            guard let y = free.min(by: { abs($0 - want) < abs($1 - want) }) else { return nil }
            return CornerPlan(scale: s, depth: depth, table: hs, x: x, y: y)
        }
        func attempt(_ s: Double, _ depth: Double, _ hs: Double) -> CornerPlan? {
            let reach = extent(s, hs)
            if reach.r - reach.l > w - 2 * m { return nil }
            // Centred, or moved sideways just enough for the user's range to pass a box (or between two of them).
            let centred = (w - 941 * hs) / 2
            var xs = [centred]
            for o in avoid { xs.append(Double(o.maxX) - reach.l); xs.append(Double(o.minX) - reach.r) }
            for a in avoid { for b in avoid where a.maxX < b.minX { xs.append(Double(a.maxX + b.minX) / 2 - (reach.l + reach.r) / 2) } }
            var distinct: [Double] = []
            for x in xs.map({ $0.mpClamp(m - reach.l, w - m - reach.r) }) where !distinct.contains(x) { distinct.append(x) }
            // Kotlin `sortedBy` (stable): nearest the centre first, ties in their order.
            let order = distinct.indices.sorted { a, b in
                let da = abs(distinct[a] - centred), db = abs(distinct[b] - centred)
                return da != db ? da < db : a < b
            }
            for i in order { if let p = placeAt(s, depth, hs, distinct[i], reach.l, reach.r) { return p } }
            return nil
        }
        // For each player size: the widest table (from landscape's x1.85 down to portrait's own widening) that fits clear of the
        // boxes, at the least foreshortening. No size above what the height allows at the lowest camera.
        var s = min(1.6, most, 1.02 * (h - 2 * m) / max(1, (MPNearPlayerProjection.imageY(0.87) - 186) * minDepth - racketY +
            Double(bounds.minY) + Double(bounds.height) * nearShown + MPScene.farHead))
        while s > 0.2 {
            let widest = max(s, min(s * 1.85, (w - 32) / 941)), narrowest = min(widest, s * MPScene.portraitWidening)
            var hs = widest
            // The most room this size can get (the narrowest table, the lowest camera): if even that fails, so do the rest.
            while attempt(s, minDepth, narrowest) != nil {
                var depth = 1.0
                while depth >= minDepth - 1e-4 {
                    if let p = attempt(s, depth, hs) { return p }
                    depth -= 0.05
                }
                if hs <= narrowest { break }
                hs = max(narrowest, hs * 0.96)
            }
            s *= 0.98
        }
        return nil
    }
    /// Android `stripPlan` (v36 owner: "players ... look like it's inside the table"): the players at least as big as with nothing
    /// over the court, the camera going lower (down to `stripMinDepth`) and the user shown from the head to the hands
    /// (`stripNearShown`) only as far as that needs.
    private func stripPlan(_ w: Double, _ h: Double) -> CornerPlan? {
        let plan = cornerPlan(w, h, keepOuts)
        guard let free = cornerPlan(w, h, []) else { return plan }
        if let plan, plan.scale >= free.scale * 0.999 { return plan }
        return cornerPlan(w, h, keepOuts, nearShown: MPScene.stripNearShown, minDepth: MPScene.stripMinDepth, most: free.scale) ?? plan
    }
    /// A table point at a height, in scene coordinates (y up). The full avatar uses the near-side perspective. As Android `sceneY`, a
    /// height below the table plane (the loose ball falling to the floor after a point, 5375378) is drawn below it.
    private func screen(_ p: MPPoint, height: Double = 0) -> CGPoint {
        let ground = showsLocalAvatar ? MPNearPlayerProjection.imageY(p.y) : MPProjection.imageY(p.y)
        let y = ground - height * (MPProjection.bottom - MPProjection.top) * 0.075
        return CGPoint(x: arenaOrigin.x + (MPProjection.left + p.x * MPProjection.tableWidth) * horizontalScale, y: arenaOrigin.y - y * verticalScale)
    }
    private func table(_ point: CGPoint) -> MPPoint {
        let h = engine.level.pro ? max(engine.flight?.height ?? 0, 0) : 0
        let image = (arenaOrigin.y - point.y) / verticalScale + h * (MPProjection.bottom - MPProjection.top) * 0.075
        return .init((point.x - arenaOrigin.x - MPProjection.left * horizontalScale) / (MPProjection.tableWidth * horizontalScale),
                     showsLocalAvatar ? MPNearPlayerProjection.tableY(image) : MPProjection.tableY(image))
    }
    /// View coordinates (y down) ↔ scene coordinates (y up).
    private func flip(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: size.height - p.y) }
    /// Android `nearFloorY`: the floor 190 source pixels below the near table edge, in view coordinates.
    private var nearFloorY: CGFloat { flip(screen(MPPoint(0, 1))).y + 190 * verticalScale }
    /// Android `drawCompactFrame`: the legs, the floor shadow and the near rail of the table under the full avatar.
    private func renderCompactFrame() {
        guard showsLocalAvatar else { compactFrame.isHidden = true; return }
        let scale = verticalScale, drop = 190 * scale
        let tableTop = Double(size.height) - Double(arenaOrigin.y) + 186 * scale
        let table = CGRect(x: Double(arenaOrigin.x) + 93 * horizontalScale, y: tableTop, width: 754 * horizontalScale, height: 1251 * scale)
        let w = unit * 0.027
        let bounds = CGRect(x: table.minX - table.width * 0.05, y: table.maxY - 20 * scale, width: table.width * 1.1, height: 20 * scale + drop * 1.3 + 24 * scale)
        guard bounds.width > 1, bounds.height > 1 else { compactFrame.isHidden = true; return }
        func color(_ argb: UInt32) -> CGColor {
            UIColor(red: CGFloat((argb >> 16) & 0xff) / 255, green: CGFloat((argb >> 8) & 0xff) / 255, blue: CGFloat(argb & 0xff) / 255,
                    alpha: CGFloat((argb >> 24) & 0xff) / 255).cgColor
        }
        let image = UIGraphicsImageRenderer(size: bounds.size).image { context in
            let c = context.cgContext; c.translateBy(x: -bounds.minX, y: -bounds.minY)
            c.setFillColor(color(0x35091e28))
            c.fillEllipse(in: CGRect(x: table.minX - table.width * 0.04, y: table.maxY + drop * 0.55, width: table.width * 1.08, height: drop * 0.73))
            for x in [table.minX + w * 2, table.maxX - w * 2] {
                let leg = CGPath(roundedRect: CGRect(x: x - w, y: table.maxY - 20 * scale, width: 2 * w, height: drop + 20 * scale), cornerWidth: w * 0.4, cornerHeight: w * 0.4, transform: nil)
                c.saveGState(); c.addPath(leg); c.clip()
                let colors = [color(0xff1c4050), color(0xff8fb7bd), color(0xff20485a)] as CFArray
                if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: nil) {
                    c.drawLinearGradient(g, start: CGPoint(x: x - w, y: 0), end: CGPoint(x: x + w, y: 0), options: [])
                }
                c.restoreGState()
                c.setFillColor(color(0xff142e3c))
                c.fillEllipse(in: CGRect(x: x - w * 1.6, y: table.maxY + drop - w * 0.4, width: w * 3.2, height: w * 0.8))
            }
            // Android d376d64: a slim rounded table rim (a vertical gradient, clamped), not a heavy rectangular bar across the knees,
            // and its light top line.
            let rim = CGPath(roundedRect: CGRect(x: table.minX + 3 * scale, y: table.maxY - 3 * scale, width: table.width - 6 * scale, height: 11 * scale),
                             cornerWidth: 5 * scale, cornerHeight: 5 * scale, transform: nil)
            c.saveGState(); c.addPath(rim); c.clip()
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [color(0xffd7f4ed), color(0xff6ba9af)] as CFArray, locations: nil) {
                c.drawLinearGradient(g, start: CGPoint(x: 0, y: table.maxY), end: CGPoint(x: 0, y: table.maxY + 8 * scale), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            c.restoreGState()
            c.setStrokeColor(color(0xfff4fff9)); c.setLineWidth(3 * scale); c.setLineCap(.round)
            c.move(to: CGPoint(x: table.minX + 8 * scale, y: table.maxY - 2 * scale)); c.addLine(to: CGPoint(x: table.maxX - 8 * scale, y: table.maxY - 2 * scale)); c.strokePath()
        }
        compactFrame.isHidden = false; compactFrame.texture = SKTexture(image: image); compactFrame.size = bounds.size; compactFrame.position = flip(bounds.origin)
    }
    // ---- the full avatar (Android 7254ab2 ModernCourt.updateLocalPlayer / drawLocalPlayer) -------------------------------------
    private func targetFoot() -> CGPoint {
        let s = engine.childStroke
        let (p, z) = s.active ? (s.point, s.height) : (engine.paddle ?? engine.restingPaddle, engine.restingHeight)
        let racket = atlas.geometry(selectedLocalCharacter, .rear, mirror: playerMirror, foot: .zero, height: playerHeight, phase: 2)?.racket ?? .zero
        // Finger/paddle depth is not permission to step through the end of the table: idle movement, empty swings and
        // contact snaps alike.
        let at = flip(screen(p, height: z))
        return CGPoint(x: at.x - racket.x, y: max(nearFloorY, at.y - racket.y))
    }
    private func updateLocalPlayer(_ dt: Double) {
        guard playerHeight > 0 else { return }
        let stroke = engine.childStroke
        // Choose a side at the start of a stroke, never alternate poses as the ball crosses the middle.
        if stroke.id != playerStrokeId { playerStrokeId = stroke.id; playerMirror = handAt(stroke.point.x) }
        // Android 0a88c47: footwork takes the hand of the side the player is on, so a swing there starts without a hop.
        if !stroke.active { playerMirror = handAt((engine.paddle ?? engine.restingPaddle).x) }
        contactAge += dt
        if stroke.contacted && observedContact != stroke.id { observedContact = stroke.id; contactAge = 0 }
        let target = targetFoot()
        guard let previous = playerFoot else { playerFoot = target; return }
        let factor = CGFloat(1 - exp(-dt / (stroke.active ? 0.018 : 0.075)))
        let x = previous.x + (target.x - previous.x) * factor, y = previous.y + (target.y - previous.y) * factor
        gait.update(dt, travel: Double(hypot(x - previous.x, y - previous.y)) / max(1, playerHeight), stroke: stroke.active)
        playerFoot = CGPoint(x: x, y: y)
    }
    private func renderLocalPlayer() {
        guard showsLocalAvatar else { playerNode.isHidden = true; playerShadow.isHidden = true; localPlayerGeometry = nil; return }
        if playerFoot == nil { updateLocalPlayer(0) }
        guard var foot = playerFoot else { return }
        let s = engine.childStroke
        let phase = !s.active ? 0 : !s.contacted ? (selectedLocalCharacter == "minik" ? 0 : 1) : contactAge < 0.085 ? 2 : contactAge < 0.27 ? 3 : 0
        // At impact the engine's actual contact is authoritative; later frames keep the same floor anchor.
        if s.active && s.contacted && contactAge < 0.04 { foot = targetFoot(); playerFoot = foot }
        playerShadow.isHidden = false; playerShadow.position = flip(foot)
        playerShadow.path = CGPath(ellipseIn: CGRect(x: -playerHeight * 0.24, y: -playerHeight * 0.035, width: playerHeight * 0.48, height: playerHeight * 0.06), transform: nil)
        let walkingNow = gait.walking && !s.active
        let walk = selectedLocalCharacter + "-walk"
        let id = walkingNow && atlas.has(walk) ? walk : selectedLocalCharacter
        localPlayerGeometry = atlas.place(playerNode, id, .rear, mirror: playerMirror, foot: foot, height: playerHeight,
                                          phase: walkingNow ? gait.phase : phase, sk: { [unowned self] in self.flip($0) })
    }
    override func update(_ currentTime: TimeInterval) {
        let cameraElapsed = previousTime == 0 ? 0 : min(0.1, max(0, currentTime - previousTime))
        let elapsed = previousTime == 0 ? 0 : min(1.0 / 30, max(0, currentTime - previousTime)); previousTime = currentTime
        if !engine.networked { engine.reception.enabled = true; engine.reception.slow[0] = preferences.receptionSlow }
        accumulator += elapsed
        while accumulator >= 1.0 / 120 { engine.advance(1.0 / 120); accumulator -= 1.0 / 120 }
        if showsLocalAvatar { updateLocalPlayer(elapsed) }
        // Android 5375378: the reception zoom has a fixed pivot; it never pans toward the receiver or the ball.
        // Android e7fb968: about the table's centre, which may sit off the screen's centre (the slid table).
        receptionView.update(cameraElapsed, assist: engine.reception, local: 0, width: Double(size.width), height: Double(size.height),
                             holding: activeTouch != nil, zoomOwn: preferences.receptionZoom, follow: preferences.receptionFollow,
                             pivotX: Double(arenaOrigin.x) + 470 * horizontalScale)
        placeCamera()
        onFrame?(engine.drainEvents()); render()
    }
    /// The camera shows the scene at the reception zoom: a point p appears at focus + (p − focus) × zoom.
    private func placeCamera() {
        let z = receptionView.zoom, focus = receptionView.focus
        let fx = Double(focus.x), fy = Double(size.height) - Double(focus.y)
        let cx = (Double(size.width) / 2 - fx * (1 - z)) / z
        let cy = (Double(size.height) / 2 - fy * (1 - z)) / z
        cameraNode.setScale(CGFloat(1 / z))
        cameraNode.position = receptionView.amount == 0 ? CGPoint(x: size.width / 2, y: size.height / 2) : CGPoint(x: cx, y: cy)
    }
    private func render() {
        // Android 5375378 `renderHeight`: the loose ball's height after a point, which may fall below the table plane.
        let p = engine.renderedBall, drawnHeight = engine.renderHeight, height = max(0, drawnHeight)
        let radius = unit * 0.017 * (1 + min(height, 0.4) * 0.55)
        // Android df0d02f: around the remote player's hit the ball is drawn eased onto and away from that player's racket (its
        // shadow stays on the true flight).
        if remoteHuman { updateNetworkBall() }
        let drawn = screen(p, height: drawnHeight), offset = networkBallOffset() ?? .zero
        ballNode.position = CGPoint(x: drawn.x + offset.x, y: drawn.y + offset.y); ballNode.setScale(radius)
        // Android 5375378 order: the loose ball after a point behind the far end (y < -0.10) under the far player; a ball short of
        // y 1.12 over the far player but under the local player and the paddle; a nearer ball over everything.
        let behindFar = engine.postPointBall && p.y < -0.10, behindNear = p.y < 1.12
        ballNode.zPosition = behindFar ? 3.1 : behindNear ? 3.4 : 5
        // No ball before a serve, and none under the tabletop (Android `ballVisible`, `renderHeight < 0 && ball.inside`).
        ballNode.isHidden = !engine.ballVisible || (drawnHeight < 0 && p.inside)
        shadowNode.isHidden = !(engine.ballVisible && drawnHeight >= 0 && p.inside)
        shadowNode.position = screen(p); shadowNode.xScale = radius * (0.85 + min(height / 0.5, 1) * 0.6); shadowNode.yScale = radius * 0.6
        shadowNode.alpha = 0.3 - min(height / 0.5, 1) * 0.18
        if let bounce = engine.bouncePoint, engine.bounceAge < 0.38 {
            bounceNode.isHidden = false; bounceNode.position = screen(bounce)
            let r = unit * (0.035 + engine.bounceAge * 0.10)
            bounceNode.path = CGPath(ellipseIn: CGRect(x: -r, y: -r / 2, width: 2 * r, height: r), transform: nil)
            bounceNode.alpha = 1 - engine.bounceAge / 0.38
        } else { bounceNode.isHidden = true }
        let stroke = engine.childStroke
        let resting = engine.paddle ?? engine.restingPaddle
        // Android ModernCourt: the drawn paddle follows the player's position except for a brief impact frame.
        let atContact = stroke.active && stroke.contacted && stroke.age < stroke.contactAt + 0.07
        let position = atContact ? stroke.point : resting
        let left = stroke.active ? stroke.left : position.x < 0.5
        let levelName: String
        switch engine.level {
        case .beginner, .easy: levelName = "starter"
        case .medium: levelName = "easy"
        case .hard: levelName = "medium"
        case .superHard: levelName = "hard"
        }
        let name = levelName == "starter" ? "ping_pong_player_starter_paddle" : "ping_pong_player_" + levelName + (left ? "_backhand" : "_forehand")
        let image = texture(name), imageSize = image.size()
        paddleNode.texture = image
        let factor = min(MPProjection.tableWidth * worldScale * 0.31 / max(1, imageSize.width), (1437 - 186) * verticalScale * 0.16 / max(1, imageSize.height))
        paddleNode.size = CGSize(width: imageSize.width * factor, height: imageSize.height * factor)
        paddleNode.anchorPoint = CGPoint(x: levelName == "starter" ? 0.5 : left ? 0.28 : 0.76, y: 0.72)
        paddleNode.position = screen(position, height: atContact ? stroke.height : engine.paddle != nil && engine.level.pro ? max(0, engine.flight?.height ?? 0.055) : engine.restingHeight)
        // Android 7254ab2: the full avatar holds the paddle; the bare paddle is the guide's.
        paddleNode.isHidden = showsLocalAvatar || !(position.strikeZone || stroke.active)
        renderLocalPlayer()
        // Aiming a serve does not move the racket to the selected remote target.
        // Android rotates clockwise by (tilt + swing angle) degrees; SpriteKit's zRotation is counter-clockwise.
        paddleNode.zRotation = -(engine.paddleTilt + stroke.angle) * .pi / 180
        renderOpponent()
        guideNode.isHidden = guidePoint == nil
        if let point = guidePoint {
            guideNode.position = screen(point, height: height)
            let path = CGMutablePath()
            if let direction = guideDirection {
                let dx = 35 * direction; path.move(to: CGPoint(x: -dx / 2, y: -25)); path.addLine(to: CGPoint(x: dx, y: 25))
                path.addLine(to: CGPoint(x: dx - 12 * direction, y: 20)); path.move(to: CGPoint(x: dx, y: 25)); path.addLine(to: CGPoint(x: dx, y: 10))
            } else { path.addEllipse(in: CGRect(x: -22, y: -22, width: 44, height: 44)) }
            guideNode.path = path
        }
    }
    private func renderOpponent() {
        // Android ActorPresentation: keep the last swing's hand until a new swing starts, including
        // through recovery and footwork. Footwork translates the ready pose; there is no walk cycle.
        let motion = engine.motion, stroke = engine.minikStroke, facingLeft = farFacingLeft()
        // Android df0d02f: while the ball waits for the remote player's hit, that player is drawn swinging toward it, the racket
        // moving across to where it meets the ball; the hit then starts from where the ball waited.
        let wait = farWait(), waiting = waitingPhase()
        let departing = remoteHuman && stroke.active && stroke.id == departStroke
        let meetPoint = wait.map { _ in screen(MPPoint(holdMeet.x, holdMeet.y), height: holdMeet.height) }
        let edge = screen(.init(0, 0)).y
        frontCrop.isHidden = true; farCrop.isHidden = true; farHandsCrop.isHidden = true; actorNode.alpha = 1
        actorMask.path = CGPath(rect: CGRect(x: 0, y: 0, width: size.width, height: size.height), transform: nil)
        let character = remoteCharacter ?? engine.bot?.characterId ?? "minik"
        if remoteCharacter == "" { actorNode.isHidden = true; iconNode.isHidden = false; iconNode.text = remoteIcon; iconNode.position = screen(.init(engine.ball.x.mpClamp(0.1, 0.9), 0.04)); return }
        actorNode.isHidden = false; iconNode.isHidden = true
        let phase: Int = waiting ?? (stroke.active ? (stroke.age < 0.11 ? 2 : stroke.age < 0.20 ? 3 : stroke.age <= 0.27 ? 4 : stroke.age < 0.44 ? 5 : 0) : 0)
        if character != "minik", MPRoster.find(character) != nil {
            let sheet = texture("bot_" + character)
            let cell = [0, 0, facingLeft ? 5 : 2, facingLeft ? 6 : 3, facingLeft ? 6 : 3, facingLeft ? 7 : 4][phase]
            let key = character + "/" + String(cell)
            let frame = textures[key] ?? SKTexture(rect: CGRect(x: Double(cell % 4) / 4, y: cell < 4 ? 0.5 : 0, width: 0.25, height: 0.5), in: sheet)
            textures[key] = frame; actorNode.texture = frame
            let imageHeight = min(540 * worldScale, max(1, (Double(size.height) - screen(.init(0, 0)).y - 8) / 0.86))
            let imageWidth = imageHeight * frame.size().width / max(1, frame.size().height)
            let face = MPArt.face(character, left: facingLeft)
            // Android drawBot: waiting, the racket leans to where the ball waits; that hit then leaves from there.
            let contactPoint = meetPoint ?? (departing ? departStart : screen(stroke.point, height: stroke.height))
            let contactX = contactPoint.x - face.x * imageWidth, contactY = contactPoint.y + face.y * imageHeight
            let restX = arenaOrigin.x + motion.body.x * horizontalScale - imageWidth * 0.5
            let restY = min(Double(size.height) - 8, max(screen(.init(0, 0)).y + imageHeight * 0.72, arenaOrigin.y - motion.body.y * verticalScale + imageHeight * 0.65))
            let blend = !stroke.active ? 0 : stroke.age <= 0.27 ? (stroke.age / 0.20).mpClamp(0, 1) : ((stroke.total - stroke.age) / (stroke.total - 0.27)).mpClamp(0, 1)
            let lean = wait?.weight ?? blend * blend * (3 - 2 * blend)
            actorNode.anchorPoint = CGPoint(x: 0, y: 1); actorNode.size = CGSize(width: imageWidth, height: imageHeight)
            actorNode.position = CGPoint(x: restX + (contactX - restX) * lean, y: restY + (contactY - restY) * lean)
            actorMask.path = CGPath(rect: CGRect(x: 0, y: edge, width: size.width, height: max(0, size.height - edge)), transform: nil)
            if phase == 3 || phase == 4 {
                frontCrop.isHidden = false; frontMask.path = CGPath(rect: CGRect(x: 0, y: 0, width: size.width, height: max(0, edge)), transform: nil)
                armNode.texture = actorNode.texture; armNode.size = actorNode.size; armNode.anchorPoint = actorNode.anchorPoint; armNode.position = actorNode.position
                let path = CGMutablePath(), x = actorNode.position.x, y = actorNode.position.y
                for (index, p) in MPArt.arm(character, left: facingLeft).enumerated() {
                    let point = CGPoint(x: x + p.x * imageWidth, y: y - p.y * imageHeight)
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }; path.closeSubpath()
                let radius = MPArt.radius(character, left: facingLeft), grip = MPArt.grip(character, left: facingLeft)
                for (center, r) in [(face, radius), (grip, MPPoint(0.06, 0.065))] {
                    path.addEllipse(in: CGRect(x: x + (center.x - r.x) * imageWidth, y: y - (center.y + r.y) * imageHeight, width: 2 * r.x * imageWidth, height: 2 * r.y * imageHeight))
                }; armMask.path = path
            }
        } else {
            // Android a9140c3, 3b52d51, 4969038 `drawMinik`: the non-winking Minik atlas (FRONT) stands on the terrace behind the
            // table, its contact racket over the engine's racket centre. The tabletop hides the body at its actual far edge; only
            // the traced hands and paddle overlap it, never a slice of the belly.
            actorNode.isHidden = true
            let phase = waiting.map { $0 == 4 ? 2 : 1 } ?? (!stroke.active ? 0 : !stroke.contacted ? 1 : stroke.age < 0.36 ? 2 : stroke.age < 0.52 ? 3 : 0)
            let tableTop = Double(size.height) - Double(arenaOrigin.y) + 186 * verticalScale
            let height = min(520 * worldScale, max(1, (tableTop - 8) / 0.82))
            // Android ActorPresentation.racketCentre: the body plus the contact face offset.
            let offset = MPProjection.offset(facingLeft)
            guard let reference = atlas.geometry("minik", .front, mirror: facingLeft, foot: .zero, height: height, phase: 2) else { return }
            // Android drawMinik: waiting for the remote hit, the racket goes to the ball; after it, the racket stays where the ball
            // left until the recovery. (Android blends with `recoveryBlend`, which is 1 before the follow-through ends, so its
            // racket stood at rest during that hit and jumped to where the ball left at 0.44 s; here it stays there until then.)
            let resting = motion.body.x + offset.x
            var physical = resting
            if let wait { physical = resting + (wait.x - resting) * wait.weight }
            else if departing {
                let at = imageX(departStart), r = stroke.age >= 0.44 ? stroke.recoveryBlend : 0
                physical = at + (resting - at) * r
            }
            let foot = CGPoint(x: Double(arenaOrigin.x) + physical * horizontalScale - Double(reference.racket.x), y: tableTop + 190 * worldScale)
            farCrop.isHidden = false
            farShadow.path = CGPath(ellipseIn: CGRect(x: Double(foot.x) - height * 0.24, y: Double(size.height) - (Double(foot.y) + height * 0.035),
                                                      width: height * 0.48, height: height * 0.06), transform: nil)
            let skPoint: (CGPoint) -> CGPoint = { [unowned self] in self.flip($0) }
            atlas.place(farBody, "minik", .front, mirror: facingLeft, foot: foot, height: height, phase: phase, sk: skPoint)
            if let hands = atlas.frontHands("minik", mirror: facingLeft, foot: foot, height: height, phase: phase) {
                let handsPath = CGMutablePath()
                handsPath.addPath(hands, transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: size.height))
                farHandsMask.path = tabletopScene.intersection(handsPath)
                farHandsCrop.isHidden = false
                atlas.place(farHands, "minik", .front, mirror: facingLeft, foot: foot, height: height, phase: phase, sk: skPoint)
            }
        }
    }
    // ---- the remote player's hit, drawing only (Android df0d02f ModernCourt; RemoteHitEase) -----------------------------------
    // That hit reaches this phone 0.1-0.4 s late: the ball going to the far player eases onto where that player meets it and
    // waits there; the hit's ball then leaves from there and rejoins its true flight by the first bounce. Engine untouched.
    /// Android `FAR_LINE`, `MIN_EASE`, `RECON_BLEND`: the far player's contact line (table y), the shortest ease (s), and the
    /// engine's network correction blend (s).
    static let farLine = 0.16, minEase = 0.08, reconBlend = 0.12
    private let netTrail = BallTrail()
    private var netNow = 0.0, netDrawn: CGPoint?
    private var netStrokeId = -1, childStrokeSeen = -1
    private var holdOn = false, holdLeft = Double.nan, holdLine = Double.nan, holdWindow = RemoteHitEase.approach, holdSoft = 0.0
    /// Where the far player meets the waiting ball: table x, y (the far contact line) and height.
    private var holdMeet = (x: 0.5, y: MPScene.farLine, height: 0.12)
    private var netWait = RemoteHitEase.firstWait
    private var releaseAt = Double.nan, releaseOffset = CGPoint.zero
    private var departOn = false, departStroke = -1, departStart = CGPoint.zero, departOffset = CGPoint.zero
    private var departAt = 0.0, departDuration = 0.0
    private var departRecon = MPPoint(0, 0), departFrozenAt = Double.nan, departHr = MPPoint(0, 0)
    /// Android `remoteHumanName != null` on a networked engine: an online opponent (a character id is set for one).
    private var remoteHuman: Bool { engine.networked && remoteCharacter != nil }
    private func trueBall() -> CGPoint { screen(engine.ball, height: engine.renderHeight) }
    private func renderBall() -> CGPoint { screen(engine.renderedBall, height: engine.renderHeight) }
    private func reconOf() -> MPPoint { engine.renderedBall - engine.ball }
    /// Android `updateNetworkBall`: once per drawn frame, before the ball and the far player are drawn.
    private func updateNetworkBall() {
        let now = CACurrentMediaTime()
        netNow = now
        let previous = netDrawn
        if engine.ballVisible { let p = engine.renderedBall; netTrail.add(now, p.x, p.y, engine.renderHeight) } else { netTrail.clear() }
        let m = engine.minikStroke, c = engine.childStroke
        if c.active && c.contacted && c.id != childStrokeSeen { childStrokeSeen = c.id; departOn = false }
        if m.active && m.contacted && m.id != netStrokeId {
            netStrokeId = m.id
            if holdOn && !holdLeft.isNaN { netWait = RemoteHitEase.learn(netWait, holdLine.isNaN ? 0 : now - holdLine) }
            holdOn = false; holdLeft = .nan; releaseAt = .nan; departOn = false
            if engine.ballVisible && !engine.postPointBall {
                let truth = trueBall(), start = previous ?? truth
                departOn = true; departStroke = m.id; departStart = start
                departOffset = CGPoint(x: start.x - truth.x, y: start.y - truth.y); departAt = now
                let g0 = engine.tuning.gravity
                departDuration = engine.flight.map { f in (f.lift + sqrt(f.lift * f.lift + 2 * g0 * max(f.height, 0))) / g0 } ?? 0
                departRecon = reconOf(); departHr = departRecon; departFrozenAt = .nan
            }
        }
        if departOn {
            if engine.postPointBall || !engine.ballVisible {
                let o = departureOffset()
                departOn = false
                if let o, engine.ballVisible { releaseOffset = o; releaseAt = now }
            } else {
                let rc = reconOf()
                if departFrozenAt.isNaN {
                    let l0 = departRecon.length, l1 = rc.length, s = l0 > 1e-9 ? l1 / l0 : 0
                    if l1 <= l0 + 1e-6 && (rc - departRecon * s).length <= 1e-4 { departRecon = rc; departHr = rc }
                    else { departFrozenAt = now; departHr = departRecon }
                } else { departHr = departRecon * max(0, 1 - (now - departFrozenAt) * engine.reception.scale / MPScene.reconBlend) }
                if departWeight() <= 0 && departHr.length < 1e-6 { departOn = false }
            }
        }
        if let f = engine.flight, f.striker == .child, f.receiver, engine.ballVisible, !engine.postPointBall {
            let speed = -f.velocity.y * engine.reception.scale
            let ahead = f.resolved ? nil : RemoteHitEase.timeToLine(-f.position.y, speed, -MPScene.farLine)
            if !holdOn {
                holdOn = true; holdLine = .nan; holdLeft = .nan; releaseAt = .nan; holdSoft = RemoteHitEase.soft(netWait)
                if let ahead, ahead >= MPScene.minEase { holdWindow = min(RemoteHitEase.approach, ahead) }
                else { holdLine = now + MPScene.minEase; holdWindow = MPScene.minEase }
                meet(f, max(0, ahead ?? 0))
            }
            let left: Double? = !holdLine.isNaN ? holdLine - now : ahead
            if let left {
                if holdLine.isNaN { meet(f, max(0, left)); if left <= 0 { holdLine = now + left } }
                holdLeft = left
            } else if holdLine.isNaN { holdLine = now; holdLeft = 0 }
            if !holdLeft.isNaN && holdLeft < -RemoteHitEase.holdLimit { releaseHold(now) }
        } else if holdOn { releaseHold(now) }
        if !releaseAt.isNaN && (now - releaseAt >= RemoteHitEase.release || !engine.ballVisible) { releaseAt = .nan }
        if engine.ballVisible {
            let b = renderBall(), o = networkBallOffset() ?? .zero
            netDrawn = CGPoint(x: b.x + o.x, y: b.y + o.y)
        } else { netDrawn = nil }
    }
    /// The far player's contact with the waiting ball, `t` s ahead on its flight.
    private func meet(_ f: MPFlight, _ t: Double) {
        holdMeet = (x: (f.position.x + f.velocity.x * t).mpClamp(0, 1), y: MPScene.farLine,
                    height: max(0.02, f.height + f.lift * t - 0.5 * engine.tuning.gravity * t * t))
    }
    private func releaseHold(_ now: Double) {
        let shown = holdOffset()
        holdOn = false; holdLeft = .nan; holdLine = .nan
        if let shown, engine.ballVisible { releaseOffset = shown; releaseAt = now }
    }
    private func holdWeight() -> Double {
        !holdOn || holdLeft.isNaN ? 0 : RemoteHitEase.approachWeight(RemoteHitEase.shownLeft(holdLeft, holdSoft), holdWindow)
    }
    private func holdOffset() -> CGPoint? {
        let w = holdWeight()
        if w <= 0 { return nil }
        let shownLeft = RemoteHitEase.shownLeft(holdLeft, holdSoft)
        let render = renderBall(), meetAt = screen(MPPoint(holdMeet.x, holdMeet.y), height: holdMeet.height)
        var path = render
        if shownLeft > holdLeft + 1e-9, let past = netTrail.at(netNow + holdLeft - shownLeft) { path = screen(MPPoint(past[0], past[1]), height: past[2]) }
        return CGPoint(x: Double(path.x) + Double(meetAt.x - path.x) * w - Double(render.x), y: Double(path.y) + Double(meetAt.y - path.y) * w - Double(render.y))
    }
    private func departWeight() -> Double { RemoteHitEase.departWeight((netNow - departAt) * engine.reception.scale, 0, departDuration) }
    private func departureOffset() -> CGPoint? {
        if !departOn { return nil }
        let k = departWeight(), render = renderBall()
        let base = screen(engine.renderedBall - departHr, height: engine.renderHeight)
        return CGPoint(x: Double(base.x) + Double(departOffset.x) * k - Double(render.x), y: Double(base.y) + Double(departOffset.y) * k - Double(render.y))
    }
    /// Android `networkBallOffset`: the drawn ball's offset around the remote player's hit; nil when the engine's drawing applies.
    private func networkBallOffset() -> CGPoint? {
        guard remoteHuman else { return nil }
        if let o = departureOffset() { return o }
        if let o = holdOffset() { return o }
        if !releaseAt.isNaN {
            let w = RemoteHitEase.releaseWeight(netNow - releaseAt)
            return CGPoint(x: Double(releaseOffset.x) * w, y: Double(releaseOffset.y) * w)
        }
        return nil
    }
    /// A scene point's x in arena image pixels (Android `imageOf`).
    private func imageX(_ p: CGPoint) -> Double { (Double(p.x) - Double(arenaOrigin.x)) / max(1e-9, horizontalScale) }
    /// Android `farWait`: while the ball waits for the far player's hit, where that player meets it (arena image x) and how far the
    /// ease has come; nil otherwise.
    private func farWait() -> (x: Double, weight: Double)? {
        if engine.minikStroke.active || !remoteHuman { return nil }
        let w = holdWeight()
        if w <= 0 { return nil }
        return (x: imageX(screen(MPPoint(holdMeet.x, holdMeet.y), height: holdMeet.height)), weight: w)
    }
    /// Android `waitingFrame`: the far player's swing while it waits: back swing (2), accelerating (3), contact (4); nil otherwise.
    private func waitingPhase() -> Int? {
        if farWait() == nil { return nil }
        let left = RemoteHitEase.shownLeft(holdLeft, holdSoft)
        return left > 0.08 ? 2 : (left > 0.04 ? 3 : 4)
    }
    private func farFacingLeft() -> Bool { farWait() != nil ? holdMeet.x < 0.5 : engine.minikStroke.left }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard activeTouch == nil, let touch = touches.first else { return }
        activeTouch = touch; let p = table(touch.location(in: self)); previousTouch = p; previousTouchTime = touch.timestamp
        let location = touch.location(in: self)
        standardGesture = !engine.level.pro && !engine.automaticContact && !engine.awaitingServe
        standardDragged = false; standardStarted = false; standardAiming = engine.canAimReturn()
        standardAnchor = engine.restingPaddle; standardDown = location; standardAimX = location.x
        standardSamples = [(touch.timestamp, location)]
        startDrag(location.x)
        // Android fcfd6b2: a Standard gesture first tells a tap from footwork; its finger-down is not yet input.
        if standardGesture { return }
        engine.touch(p)
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = activeTouch, touches.contains(touch) else { return }
        let samples = event?.coalescedTouches(for: touch) ?? [touch]
        if standardGesture {
            for sample in samples { standardSamples.append((sample.timestamp, sample.location(in: self))) }
            standardTouch(touch.location(in: self), up: false)
            return
        }
        for sample in samples {
            let p = table(sample.location(in: self)), old = previousTouch ?? p, dt = max(1.0 / 120, sample.timestamp - previousTouchTime)
            guard sample.timestamp > previousTouchTime, p.distance(old) > 0.00001 else { continue }
            engine.touch(p, movement: .init((p.x - old.x) / dt, (p.y - old.y) / dt), down: false)
            previousTouch = p; previousTouchTime = sample.timestamp
        }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if standardGesture, let touch = activeTouch, touches.contains(touch) {
            let location = touch.location(in: self)
            standardSamples.append((touch.timestamp, location))
            standardTouch(location, up: true)
        } else { touchesMoved(touches, with: event) }
        engine.endTouch(); activeTouch = nil; previousTouch = nil; standardSamples = []
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { cancelTouch() }
    private func cancelTouch() { engine.release(); activeTouch = nil; previousTouch = nil; standardSamples = [] }
    /// Android fcfd6b2 ModernCourt `standardTouch` (`location` in scene points, y up). Distances and speeds are measured against the
    /// table rectangle (Android `table`: 754 arena pixels wide, 1251 high), with the finger's y speed downward as on Android.
    private func standardTouch(_ location: CGPoint, up: Bool) {
        let tableWidth = MPProjection.tableWidth * horizontalScale, tableHeight = (MPProjection.bottom - MPProjection.top) * verticalScale
        standardDragged = standardDragged || hypot(location.x - standardDown.x, location.y - standardDown.y) > 12
        if standardDragged {
            // Android 2039041 (as in the cross game): once the aimed ball has gone (returned, missed or the point over) and the
            // swing has finished, the same drag moves the player again from where the finger is now (v36 report item 6.1).
            if standardAiming && engine.aimOver {
                standardAiming = false; standardStarted = false; standardDown.x = location.x; standardAnchor = engine.restingPaddle; startDrag(location.x)
            }
            if !standardAiming && engine.canAimReturn() { standardAiming = true; standardAimX = location.x }
            if standardAiming {
                let speed = standardVelocity()
                let movement = MPPoint(Double(speed.dx) / max(1, tableWidth), -Double(speed.dy) / max(1, tableHeight))
                let displacement = Double(location.x - standardAimX) / max(1, tableWidth)
                if !standardStarted { standardStarted = engine.aimReturn(displacement, movement: movement, start: true) }
                else { engine.aimReturn(displacement, movement: movement, start: false) }
            } else {
                engine.moveOnly(MPPoint(footwork.at(Double(location.x)), standardAnchor.y))
            }
        } else if up { engine.aimReturn(0, movement: .zero, start: true) }
    }
    /// Android 0a88c47 `startDrag`: footwork from the finger at `x` (scene points): 1:1 with the table while the screen has room, so
    /// one drag reaches .02–.98 (MPFootworkDrag). The screen edges are mapped through the reception camera's zoom.
    private func startDrag(_ x: CGFloat) {
        let edge = CGFloat(MPFootworkDrag.edgeInset)
        let left = convertPoint(fromView: CGPoint(x: edge, y: 0)).x, right = convertPoint(fromView: CGPoint(x: size.width - edge, y: 0)).x
        footwork.start(standardAnchor.x, Double(x), MPProjection.tableWidth * horizontalScale, Double(left), Double(right), 0.02, 0.98)
    }
    /// Android 0a88c47 `handAt`: the racket hand at table x `x`: the backhand (mirrored art, body right of the racket) on the left of
    /// the table, the forehand on the right; inside the band the hand stays as it is, so it does not flicker.
    private func handAt(_ x: Double) -> Bool {
        if x < MPScene.handSide - MPScene.handBand { return true }
        if x > MPScene.handSide + MPScene.handBand { return false }
        return playerMirror
    }
    /// Android 0a88c47 `bodyAround`: the drawn body's reach left (negative) and right of the racket, the engine's paddle x, over
    /// every pose (stand, swing and walk) for one racket hand.
    private func bodyAround(_ mirror: Bool, height: Double? = nil) -> (l: Double, r: Double) {
        let id = selectedLocalCharacter, tall = height ?? playerHeight
        guard let racket = atlas.geometry(id, .rear, mirror: mirror, foot: .zero, height: tall, phase: 2)?.racket.x else { return (0, 0) }
        var l = 0.0, r = 0.0
        for art in [id, id + "-walk"] where atlas.has(art) {
            for phase in 0...3 {
                guard let b = atlas.geometry(art, .rear, mirror: mirror, foot: .zero, height: tall, phase: phase)?.bounds else { continue }
                l = min(l, Double(b.minX - racket)); r = max(r, Double(b.maxX - racket))
            }
        }
        return (l, r)
    }
    /// Android VelocityTracker: the finger's speed over the last few samples (scene points per second, y up).
    private func standardVelocity() -> CGVector {
        guard let last = standardSamples.last else { return .zero }
        standardSamples = standardSamples.filter { last.time - $0.time <= 0.08 }
        guard let first = standardSamples.first, last.time - first.time > 0.004 else { return .zero }
        let dt = CGFloat(last.time - first.time)
        return CGVector(dx: (last.point.x - first.point.x) / dt, dy: (last.point.y - first.point.y) / dt)
    }
}
enum MPArt {
    private static func originalGrip(_ id: String, left: Bool) -> MPPoint {
        let values: [String: [Double]] = ["miniko": [0.278,0.532,0.742,0.520], "coach67": [0.245,0.553,0.760,0.630], "flare": [0.27,0.70,0.63,0.75], "kyra": [0.28,0.70,0.63,0.75], "gaya": [0.31,0.67,0.70,0.74], "mia": [0.265,0.688,0.71,0.75], "amber": [0.335,0.715,0.67,0.815], "comet": [0.265,0.684,0.69,0.81], "june": [0.225,0.64,0.71,0.79]]
        let p = values[id] ?? [0.28,0.718,0.57,0.70], i = left ? 0 : 2; return .init(p[i], p[i + 1])
    }
    private static func padded(_ p: MPPoint) -> MPPoint { .init((p.x * 384 + 32) / 448, p.y) }
    static func grip(_ id: String, left: Bool) -> MPPoint { padded(originalGrip(id, left: left)) }
    static func arm(_ id: String, left: Bool) -> [MPPoint] {
        let g = originalGrip(id, left: left)
        return (left ? [MPPoint(0.27,0.31), .init(0.49,0.33), .init(0.43,0.54), .init(g.x+0.06,g.y-0.035), .init(g.x+0.055,g.y+0.04), .init(g.x-0.055,g.y+0.035), .init(0.26,0.51)] : [MPPoint(0.27,0.30), .init(0.51,0.33), .init(0.54,0.58), .init(g.x+0.06,g.y-0.035), .init(g.x+0.055,g.y+0.04), .init(g.x-0.055,g.y+0.035), .init(0.38,0.54)]).map(padded)
    }
    static func radius(_ id: String, left: Bool) -> MPPoint {
        let p = id == "amber" ? MPPoint(0.105,0.08) : id == "kyra" ? .init(0.108,left ? 0.10 : 0.085) : id == "moshiko" ? .init(0.100,0.08) : .init(0.12,0.087)
        return .init(p.x * 384 / 448, p.y)
    }
    static func face(_ id: String, left: Bool) -> MPPoint {
        let values: [String: [Double]] = ["miniko": [0.176,0.563,0.875,0.528], "coach67": [0.115,0.565,0.867,0.682], "flare": [0.104,0.686,0.768,0.805], "kyra": [0.352,0.768,0.762,0.807], "gaya": [0.143,0.704,0.846,0.772], "mia": [0.122,0.684,0.856,0.767], "amber": [0.164,0.718,0.815,0.835], "comet": [0.075,0.720,0.835,0.862], "june": [0.110,0.713,0.828,0.814], "moshiko": [0.154,0.723,0.667,0.770]]
        let p = values[id] ?? [0.2,0.6,0.67,0.6], i = left ? 0 : 2
        return .init((p[i] * 384 + 32) / 448, p[i + 1])
    }
}
