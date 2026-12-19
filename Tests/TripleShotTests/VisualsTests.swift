import ImageIO
import XCTest
@testable import MinikTripleShot

// Area t-visuals parity tests: TripleShotPlayerRenderer, TripleShotCharacterVisuals (catalog), BasketballSpriteCompletion,
// BasketballSupplement, BasketballFeedbackArt and TripleShotShotPresentation (spec 07).
// 1. TripleShotShotPresentationTest.kt (app/src/test/.../view) ported 1:1 with the same assertions.
// 2. RefinementTest.everyCharacterHasRealDecodedDirectionalActionFrames (androidTest) ported.
// 3. JVM golden vectors. work/t-visuals/src/Main.kt compiles the snapshot's own Kotlin (dd722e5: the six files of this
//    area plus TripleShotPhysics/TripleShotCharacters/TripleShotModels) against stub Android classes and prints
//    golden.txt; work/t-visuals/gen_tests.py embeds it at the end of this file. Regenerated for Android 6c38131
//    (the same harness and generator over the 6c38131 copies of those nine files: coach67 frames, playfulHold, bob
//    heights, the renderer's crossover fields). Regenerated for Android 2ba5512 by a JVM harness that compiles the
//    2ba5512 Kotlin of TripleShotCharacterVisuals, BasketballSpriteCompletion, BasketballSupplement,
//    BasketballFeedbackArt and TripleShotPlayerRenderer against stub Android classes (drawable sizes from
//    TripleShot/Res/drawable-sizes.json) and prints the rows for the keys below; the same harness over the 69f01a4
//    Kotlin reproduced every previous row bit for bit. 2ba5512 (0d923d8, 4b3a52a) changed the heights of Maya's steal
//    and rebound, Mia's block and rebound, Coach's releases, Flare's block, rebound and end pictures, Rooza's
//    raised-arm pictures, Bob's extras and Kyra's block and side rebound: their SLOT, RAW and held rows are the new
//    ones. The RAW digests are of the 2ba5512 tables (f5bc7f9's steal sizes included, so the old lines are no longer
//    put back). Regenerated for Android fea74ed by the same harness over the fea74ed Kotlin (the 8720cf8 Kotlin
//    reproduced every previous row): 091a554 set the heights of round 3 (running side pictures, dunks of Maya, Mia,
//    Coach 67 and Comet, Mia's jump and rebound, and some sitting, celebrating and shooting pictures); their SLOT,
//    RAW and held rows are the new ones, and so are the spec 07 section 4.5 rows of Bob's set (basket_bob_12, 182 dp),
//    Gaya's dribble (basket_gaya_ground_21, 178 dp) and Maya's side dunk (woman_dark_dunk_side_reverse_gather, 202 dp),
//    printed by the same harness over the fea74ed TripleShotPlayerRenderer (the 8720cf8 run gave the old rows).
//    Regenerated for Android 6b21d6b by that harness over the 6b21d6b Kotlin (plus BasketballDiagonalArt,
//    BasketballLeftArt, game/SpriteSet, SpriteFacing, PlayerSize, PlayerBody, DribbleMoves, ShotForm and
//    model/TripleShotCharacters); every unchanged catalog row of fea74ed came out bit for bit. 6b21d6b changed the
//    shooting set slots of every set (the new shooting form, BasketballDiagonalArt.apply), Maya's front and side shooting
//    heights, three BasketballSpriteCompletion heights, and every held/spec row through the characters' real heights
//    (PlayerSize.characterScale in spritePixelScale). New rows: `fr` names the shooting palm (",palm=x:y", only when a
//    frame has one), `setEncoding` lists the three-quarter views ("diag.<pose>..."), and the catalog block has DIAGS /
//    DIAG (every three-quarter frame), LEFT (every drawn left-side frame of the atlas lists, its hands and ball point),
//    KEEP (BasketballLeftArt.keepUnflipped), REACH and HAND rows (TripleShotHandSockets' 6b21d6b tables); the held block
//    has the four `dg=` diagonals; visualsViewGolden pins BasketballDiagonalArt.withView.
//    Regenerated for Android b0a04a9 by that harness over the b0a04a9 Kotlin (plus BasketballSpreadWings and
//    game/FrameFit; the stub R from the b0a04a9 drawable-sizes.json): round 4 of the picture heights (b9f70d8, 3276ae1:
//    about 160 pictures in TripleShotCharacterVisuals, BasketballSpriteCompletion, BasketballSupplement,
//    BasketballFeedbackArt and BasketballDiagonalArt), Comet's redrawn pictures (ac2206a: new anchors, ball points and
//    heights) and Gaya's and Comet's spread wings in the air (c5ff414: `find` passes every set through
//    BasketballSpreadWings.apply, so their block, rebound, dunk, set-point and follow-through slots, three-quarter shot
//    frames and held rows show the basket_*_wings_* pictures). New catalog rows: WINGBOX, the body box of every picture
//    with spread wings (BasketballSpreadWings.bodyBox01); the drawables list has the 29 spread-wing pictures.
//    Regenerated for Android 35474fa by that harness over the 35474fa Kotlin (plus view/BasketballBlockArt; the stub R
//    from the 35474fa drawable-sizes.json); the same harness over the 111205e Kotlin reproduced every previous row bit
//    for bit. 270341b gave Dunkicorn, Ace 23, Buddy 23, Rooza, BOB, Kyra and Gaya block pictures with one hand higher
//    (game/SpriteSet.ONE_HAND_HIGHER_BLOCKS, `find` passes every set through BasketballBlockArt.apply): their block SLOT
//    rows, their RAW catalog digests, the LEFT rows of the four side pictures with writing, their BLOCK held and VIEW rows
//    are the new ones, Gaya's three spread-wing block pictures have WINGBOX rows, and the drawables list has the 28 new
//    pictures (the old block pictures stay: the switch brings them back).
//    Regenerated for Android 890dd28 by the same harness over the 890dd28 Kotlin (the 35474fa Kotlin reproduced every
//    previous row bit for bit): Maya's, Mia's, Coach 67's, Comet's and Flare's block pictures got the middle of their
//    high hand as ball point, so their block SLOT rows, their RAW digests, Coach 67's side block LEFT row, Maya's BLOCK
//    held rows and the maya-block-front-legacy SPEC row are the new ones; the drawables list is unchanged (972 names).
//    Regenerated for Android 26e145b (90c1a97, 54cc52f, 4add0ad). That JVM harness is no longer at hand, so the changed
//    rows were recomputed from the 26e145b tables by Python scripts that rebuild them with the same statements (float32
//    with the Kotlin order of operations for the held rows, the same setEncoding and FNV-1a for the digests); over the
//    previous tables they give every previous HAND, LEFT, RAW catalog / completion and PRO held row bit for bit. New
//    rows: the HAND rows of the re-measured dribbling hands (53 three-quarter pictures, Comet's, Gaya's and Kyra's
//    ground pictures) and of Dunkicorn's two middle shot pictures, whose ball point left TripleShotHandSockets.shotBall
//    (their ball is now between the two palms, TripleShotHandSockets.shotPalms, which ShotGripPicturesTests check), the
//    LEFT row of Dunkicorn's left-side middle shot, the SLOT, RAW and held rows of BOB's front middle shot (160.8 dp),
//    Comet's front set point (269.7 dp) and Kyra's front set point (232.6 dp), and the 80 PRO held rows of Ace 23,
//    whose pictures are drawn 0.92 of the size his height gives (PlayerSize.PICTURE_FIT).
//    Regenerated for Android 01d5c69 (eaae06b) by the same Python scripts, which over the previous tables give every
//    previous PRO held row and RAW catalog digest bit for bit, and the RAW womanDark hand-table digest from the Swift
//    source of TripleShotCharacterVisualCatalog.womanDark: Maya's front middle shot picture now holds the ball above
//    her forehead (ball point 250, 72; 221 dp instead of 264, 260; 207 dp), so its SLOT row, the RAW|hand|womanDark
//    and RAW|catalog|woman_dark digests and its four held rows are the new ones. Buddy 23's front block picture
//    (5638829) and Maya's new picture keep their pixel sizes (367 x 517, 527 x 1236).
//    Floats are compared by bit pattern
//    (`%08x` of floatToRawIntBits). Covered: the fully resolved catalog of the 12 roster ids (every slot: drawable,
//    anchors, socket, display height, foreground rect), digests of the raw tables (including the frames that the
//    catalog composition overrides), heldBallPosition / worldFrame / visualTopY for 1500 states at densities 1, 2
//    and 3, the spec 07 section 4.5 table, winnerJumpOffsetPx and the shot bridge.
// 4. Every drawable the catalog files reference is a drawable-nodpi image with the recorded pixel size.
// 5. The vector fallback (the 512 x 512 texture GpuWorldView rasterises for ids without sprites) and the legacy
//    Canvas paths are drawn into bitmaps and probed at points well inside each shape.

// MARK: - Encodings shared with the Kotlin harness

/// Kotlin `String.format("%08x", java.lang.Float.floatToRawIntBits(f))`.
private func fb(_ f: Float) -> String {
    return String(format: "%08x", f.bitPattern)
}

private func fbo(_ f: Float?) -> String {
    guard let f = f else { return "-" }
    return fb(f)
}

/// Harness `fr(frame)`: drawable, anchors, socket, display height, foreground rect.
private func fr(_ f: CharacterSpriteFrame?) -> String {
    guard let f = f else { return "-" }
    let rect: String
    if let r = f.ballForegroundRect01 {
        rect = "\(fb(r.left)):\(fb(r.top)):\(fb(r.right)):\(fb(r.bottom))"
    } else {
        rect = "-"
    }
    // Android 6b21d6b: the shooting palm, only for the frames that name one (the older rows keep their text).
    let palm = f.palmSourceX != nil || f.palmSourceY != nil ? ",palm=\(fbo(f.palmSourceX)):\(fbo(f.palmSourceY))" : ""
    return "\(f.resId),\(fb(f.anchorX01)),\(fb(f.anchorY01)),\(fbo(f.ballSourceX)),\(fbo(f.ballSourceY)),"
        + "\(fbo(f.targetHeightDp)),\(rect)" + palm
}

/// Harness `diagPaths(d)`: every three-quarter frame by its path ("front.idle", "back.run1", "frontLeft.shot.set", ...);
/// a missing drawn-left view is one entry with no frame.
private func diagPaths(_ d: CharacterDiagonalSprites) -> [(String, CharacterSpriteFrame?)] {
    var out: [(String, CharacterSpriteFrame?)] = []
    let poses: [(String, CharacterDiagonalPoses?)] = [("front", d.front), ("back", d.back), ("frontLeft", d.frontLeft),
                                                      ("backLeft", d.backLeft)]
    for (n, pose) in poses {
        guard let p = pose else {
            out.append((n, nil))
            continue
        }
        out.append(("\(n).idle", p.idle))
        for (i, f) in p.run.enumerated() { out.append(("\(n).run\(i)", f)) }
        out.append(("\(n).shot.low", p.shot?.low))
        out.append(("\(n).shot.mid", p.shot?.mid))
        out.append(("\(n).shot.set", p.shot?.set))
        out.append(("\(n).shot.release", p.shot?.release))
        out.append(("\(n).dribble", p.dribble))
    }
    return out
}

/// `[Float]` as the harness prints a FloatArray: bit patterns joined by ":", or "-".
private func fa(_ a: [Float]?) -> String {
    guard let a = a else { return "-" }
    return a.map { fb($0) }.joined(separator: ":")
}

/// Harness `setEncoding(set)`: every field of a set, one line per slot, in a fixed order.
private func setEncoding(_ s: CharacterSpriteSet) -> String {
    var l: [String] = []
    l.append("set=\(s.characterId),\(fb(s.referenceHeightPx)),\(fb(s.referenceHeightDp))")
    l.append("idleBack=\(fr(s.idleBack))")
    l.append("idleFront=\(fr(s.idleFront))")
    l.append("idleSide=\(fr(s.idleSide))")
    let shots: [(String, CharacterShotSprites)] = [("shotBack", s.shotBack), ("shotSide", s.shotSide), ("shotFront", s.shotFront)]
    for (n, sh) in shots {
        l.append("\(n).low=\(fr(sh.low))")
        l.append("\(n).mid=\(fr(sh.mid))")
        l.append("\(n).set=\(fr(sh.set))")
        l.append("\(n).release=\(fr(sh.release))")
    }
    let actions: [(String, CharacterDirectionalActionSprites?)] = [("steal", s.steal), ("block", s.block), ("rebound", s.rebound)]
    for (n, a) in actions {
        l.append("\(n).back=\(fr(a?.back))")
        l.append("\(n).side=\(fr(a?.side))")
        l.append("\(n).front=\(fr(a?.front))")
    }
    for (i, a) in s.locomotion.enumerated() {
        l.append("locomotion\(i).back=\(fr(a.back))")
        l.append("locomotion\(i).side=\(fr(a.side))")
        l.append("locomotion\(i).front=\(fr(a.front))")
    }
    for (i, d) in s.dunks.enumerated() {
        l.append("dunk\(i)=\(d.facing.name),\(fb(d.preferredSpeed01)),\(fb(d.weight)),\(fb(d.contactLiftDp)),"
            + "\(fb(d.contactOutwardDp)),\(d.playerInFrontOfHoop),\(fr(d.frame))")
    }
    l.append("winner=\(fr(s.winner))")
    l.append("loser=\(fr(s.loser))")
    l.append("spectator=\(fr(s.spectator))")
    if let d = s.diagonals {
        for (p, f) in diagPaths(d) { l.append("diag.\(p)=\(fr(f))") }
    }
    return l.joined(separator: "\n")
}

/// FNV-1a 64 over UTF-8, printed like java.lang.Long.toHexString.
private func fnv(_ s: String) -> String {
    var h: UInt64 = 0xcbf2_9ce4_8422_2325
    for b in s.utf8 {
        h ^= UInt64(b)
        h = h &* 0x0000_0100_0000_01b3
    }
    return String(h, radix: 16)
}

/// The frame at a harness slot path ("idleBack", "shotSide.mid", "locomotion1.front", ...).
private func slotFrame(_ s: CharacterSpriteSet, _ path: String) -> Result<CharacterSpriteFrame?, VisualsTestError> {
    func shot(_ x: CharacterShotSprites, _ part: String) -> Result<CharacterSpriteFrame?, VisualsTestError> {
        switch part {
        case "low": return .success(x.low)
        case "mid": return .success(x.mid)
        case "set": return .success(x.set)
        case "release": return .success(x.release)
        default: return .failure(VisualsTestError(message: "unknown slot \(path)"))
        }
    }
    func dir(_ x: CharacterDirectionalActionSprites?, _ part: String) -> Result<CharacterSpriteFrame?, VisualsTestError> {
        switch part {
        case "back": return .success(x?.back)
        case "side": return .success(x?.side)
        case "front": return .success(x?.front)
        default: return .failure(VisualsTestError(message: "unknown slot \(path)"))
        }
    }
    switch path {
    case "idleBack": return .success(s.idleBack)
    case "idleFront": return .success(s.idleFront)
    case "idleSide": return .success(s.idleSide)
    case "winner": return .success(s.winner)
    case "loser": return .success(s.loser)
    case "spectator": return .success(s.spectator)
    default: break
    }
    let parts = path.components(separatedBy: ".")
    guard parts.count == 2 else { return .failure(VisualsTestError(message: "unknown slot \(path)")) }
    switch parts[0] {
    case "shotBack": return shot(s.shotBack, parts[1])
    case "shotSide": return shot(s.shotSide, parts[1])
    case "shotFront": return shot(s.shotFront, parts[1])
    case "steal": return dir(s.steal, parts[1])
    case "block": return dir(s.block, parts[1])
    case "rebound": return dir(s.rebound, parts[1])
    case "locomotion0": return dir(s.locomotion.count > 0 ? s.locomotion[0] : nil, parts[1])
    case "locomotion1": return dir(s.locomotion.count > 1 ? s.locomotion[1] : nil, parts[1])
    default: return .failure(VisualsTestError(message: "unknown slot \(path)"))
    }
}

private struct VisualsTestError: Error {
    let message: String
}

/// Golden block lines split at `|` (empty fields kept, like Kotlin `split`).
private func goldenRows(_ block: String) -> [[String]] {
    return block.split(separator: "\n").map { $0.split(separator: "|", omittingEmptySubsequences: false).map(String.init) }
}

/// The 12 roster ids, in RefinementTest order.
private let refinementIds = ["woman_dark", "nova", "coach_67", "zephyr", "flare", "bob", "rooza", "unicorn_32", "kyra",
                             "ace_23", "buddy_23", "kyra_original"]

// MARK: - TripleShotShotPresentationTest.kt

final class TripleShotShotPresentationTest: XCTestCase {
    private let geometry = TripleShotPhysics.Geometry(1200, 750, 340, 655, 845, 5, 860, 215, 397, 505, 704, 792, 20)
    private let hoop = CourtPoint(3, 3.35, 0)

    private func state() -> TripleShotPhysics.ShotState {
        return TripleShotPhysics.ShotState(430, 700, 0, -500, 430, 700, 750, 340, 0, -500, 1200, 1,
                                           TripleShotPhysics.ShotPathMode.NORMAL, 0)
    }

    func testReleaseStartsAtTheActualWorldHand() {
        let bridge = TripleShotShotPresentation()
        bridge.held = CourtPoint(-1.5, 1.8, 5.2)
        let p = bridge.sample(state(), geometry, hoop, 0.0055)
        XCTAssertEqual(bridge.held.x, p.x, accuracy: 0.0001)
        XCTAssertEqual(bridge.held.y, p.y, accuracy: 0.0001)
        XCTAssertEqual(bridge.held.z, p.z, accuracy: 0.0001)
    }

    func testRimContactsAndMakeUseTheBasketCrossSection() {
        let bridge = TripleShotShotPresentation()
        let s = state()
        s.elapsedSeconds = 1; s.y = 340; s.x = 655; s.rimHits = 1
        XCTAssertEqual(0.55, bridge.sample(s, geometry, hoop, 0.0055).z, accuracy: 0.0001)
        s.x = 845
        XCTAssertEqual(-0.55, bridge.sample(s, geometry, hoop, 0.0055).z, accuracy: 0.0001)
        s.x = 750; s.made = true
        let p = bridge.sample(s, geometry, hoop, 0.0055)
        XCTAssertEqual(hoop, p)
    }

    func testBackboardLivesBehindTheRimInsteadOfBesideIt() {
        let bridge = TripleShotShotPresentation()
        let s = state()
        s.elapsedSeconds = 1; s.x = 840; s.y = 280; s.backboardHits = 1
        let p = bridge.sample(s, geometry, hoop, 0.0055)
        XCTAssertEqual(hoop.x, p.x, accuracy: 0.0001)
        XCTAssertEqual(-0.46, p.z, accuracy: 0.002)
        XCTAssertTrue(p.y > hoop.y)
    }

    func testRestingBallTouchesTheMeshDespiteLegacyImageStretch() {
        let bridge = TripleShotShotPresentation()
        let s = state()
        s.elapsedSeconds = 2; s.x = 655; s.y = 315; s.rimHits = 100
        let p = bridge.sample(s, geometry, hoop, 0.014)
        XCTAssertEqual(hoop.y + 0.21 + 0.045, p.y, accuracy: 0.0001)
        XCTAssertEqual(0.55, p.z, accuracy: 0.0001)
        XCTAssertFalse(s.made)
        XCTAssertEqual(100, s.rimHits)
    }

    func testRecordedReplayStartsInHandAndReachesTheSameRimPlane() {
        let bridge = TripleShotShotPresentation()
        bridge.held = CourtPoint(-2, 1.7, 4)
        XCTAssertEqual(bridge.held, bridge.sampleRecorded(430, 700, 430, 700, 0, hoop, 750, 340, 190, 0.0055))
        let rim = bridge.sampleRecorded(655, 340, 430, 700, 1, hoop, 750, 340, 190, 0.0055)
        XCTAssertEqual(hoop.x, rim.x, accuracy: 0.0001)
        XCTAssertEqual(hoop.y, rim.y, accuracy: 0.0001)
        XCTAssertEqual(0.55, rim.z, accuracy: 0.0001)
    }
}

// MARK: - Shot bridge golden vectors (harness `presentation()`)

final class TripleShotShotPresentationGoldenTests: XCTestCase {
    private let g = TripleShotPhysics.Geometry(1200, 750, 340, 655, 845, 5, 860, 215, 397, 505, 704, 792, 20)
    private let hoop = CourtPoint(3, 3.35, 0)

    private func st() -> TripleShotPhysics.ShotState {
        return TripleShotPhysics.ShotState(430, 700, 0, -500, 430, 700, 750, 340, 0, -500, 1200, 1,
                                           TripleShotPhysics.ShotPathMode.NORMAL, 0)
    }

    private func pt(_ c: CourtPoint) -> String {
        return "\(fb(c.x)),\(fb(c.y)),\(fb(c.z))"
    }

    /// Kotlin `fs(f)`: Float.toString without a trailing ".0".
    private func fs(_ f: Float) -> String {
        let s = javaString(f)
        return s.hasSuffix(".0") ? String(s.dropLast(2)) : s
    }

    func testShotBridgeMatchesTheJvmBitForBit() {
        var out: [String] = []
        let br = TripleShotShotPresentation()
        br.held = CourtPoint(-1.5, 1.8, 5.2)
        let s = st()
        for t: Float in [0, 0.25, 0.5, 0.75, 1] {
            s.elapsedSeconds = t
            s.x = 430 + (750 - 430) * t
            s.y = 700 - 360 * t * (2 - t)
            out.append("PRESENT_FLIGHT|\(fs(t))|\(fb(s.x))|\(fb(s.y))|\(pt(br.sample(s, g, hoop, 0.0055)))")
        }
        let r = st()
        r.elapsedSeconds = 2; r.x = 655; r.y = 315; r.rimHits = 100
        out.append("PRESENT_REST|\(pt(TripleShotShotPresentation().sample(r, g, hoop, 0.014)))")
        let bb = st()
        bb.elapsedSeconds = 1; bb.x = 840; bb.y = 280; bb.backboardHits = 1
        out.append("PRESENT_BOARD|\(pt(TripleShotShotPresentation().sample(bb, g, hoop, 0.0055)))")
        let rec = TripleShotShotPresentation()
        rec.held = CourtPoint(-2, 1.7, 4)
        for t: Float in [0, 0.5, 1] {
            let p = rec.sampleRecorded(430 + 225 * t, 700 - 360 * t, 430, 700, t, hoop, 750, 340, 190, 0.0055)
            out.append("PRESENT_REC|\(fs(t))|\(pt(p))")
        }
        // Identity latch: the release point is captured only when a new ShotState instance arrives.
        let br2 = TripleShotShotPresentation()
        br2.held = CourtPoint(1, 2, 3)
        let a = st()
        a.elapsedSeconds = 0.4; a.x = 520; a.y = 480
        out.append("PRESENT_X1|\(pt(br2.sample(a, g, hoop, 0.0055)))")
        br2.held = CourtPoint(9, 9, 9)
        a.elapsedSeconds = 0.6; a.x = 600; a.y = 420
        out.append("PRESENT_X2|\(pt(br2.sample(a, g, hoop, 0.0055)))")
        let a2 = a.copy()
        out.append("PRESENT_X3|\(pt(br2.sample(a2, g, hoop, 0.0055)))")
        let far = st()
        far.elapsedSeconds = 1.2; far.x = 870; far.y = 300; far.backboardHits = 2
        out.append("PRESENT_X4|\(pt(TripleShotShotPresentation().sample(far, g, hoop, 0.0055)))")
        let net = st()
        net.elapsedSeconds = 0.9; net.x = 760; net.y = 420; net.touchingNet = true
        let netBridge = TripleShotShotPresentation()
        netBridge.held = CourtPoint(-1, 1.2, 2)
        out.append("PRESENT_X5|\(pt(netBridge.sample(net, g, hoop, 0.0055)))")
        let quick = TripleShotPhysics.ShotState(430, 700, 0, -500, 430, 700, 750, 340, 0, -500, 1200, 0.05,
                                                TripleShotPhysics.ShotPathMode.NORMAL, 0)
        quick.elapsedSeconds = 0.03; quick.x = 450; quick.y = 690
        let quickBridge = TripleShotShotPresentation()
        quickBridge.held = CourtPoint(-1, 1.2, 2)
        out.append("PRESENT_X6|\(pt(quickBridge.sample(quick, g, hoop, 0.0055)))")
        let rimFar = st()
        rimFar.elapsedSeconds = 1.1; rimFar.x = 870; rimFar.y = 330; rimFar.rimHits = 1
        out.append("PRESENT_X7|\(pt(TripleShotShotPresentation().sample(rimFar, g, hoop, 0.0055)))")
        let low = st()
        low.elapsedSeconds = 1.5; low.x = 600; low.y = 900
        let lowBridge = TripleShotShotPresentation()
        lowBridge.held = CourtPoint(0, 0.2, 0)
        out.append("PRESENT_X8|\(pt(lowBridge.sample(low, g, hoop, 0.0055)))")
        let rec9 = TripleShotShotPresentation()
        rec9.held = CourtPoint(-2, 1.7, 4)
        out.append("PRESENT_X9|\(pt(rec9.sampleRecorded(500, 900, 430, 700, 1.4, hoop, 750, 340, 0.5, 0.0055)))")
        let rec10 = TripleShotShotPresentation()
        rec10.held = CourtPoint(-2, 1.7, 4)
        let p10 = rec10.sampleRecorded(600, 500, 430, 700, 0.3, CourtPoint(-3, 3.35, -1), 760, 350, 210, 0.0061)
        out.append("PRESENT_X10|\(pt(p10))")

        let expected = visualsPresentationGolden.split(separator: "\n").map(String.init)
        XCTAssertEqual(expected.count, out.count)
        for (e, o) in zip(expected, out) {
            XCTAssertEqual(e, o)
        }
    }
}

// MARK: - Catalog

final class TripleShotCharacterVisualCatalogTests: XCTestCase {
    /// RefinementTest.everyCharacterHasRealDecodedDirectionalActionFrames.
    func testEveryCharacterHasRealDecodedDirectionalActionFrames() {
        for id in refinementIds {
            guard let s = TripleShotCharacterVisualCatalog.find(characterId: id) else {
                XCTFail("\(id): no sprite set")
                continue
            }
            XCTAssertEqual(s.idleFront.resId, TripleShotCharacterVisualCatalog.previewResId(characterId: id),
                           "Roster portrait must use the authored gameplay identity")
            XCTAssertNotNil(s.idleSide)
            XCTAssertEqual(2, s.locomotion.count)
            XCTAssertTrue(s.dunks.count >= 3)
            guard let steal = s.steal, let block = s.block, let rebound = s.rebound, let idleSide = s.idleSide,
                  let backRelease = s.shotBack.release, let sideRelease = s.shotSide.release,
                  let frontRelease = s.shotFront.release else {
                XCTFail("\(id): an action or release frame is missing")
                continue
            }
            let actions = [steal, block, rebound] + s.locomotion
            let shots = [s.shotBack, s.shotSide, s.shotFront]
            let releases = [backRelease, sideRelease, frontRelease]
            var frames = [s.idleBack, s.idleFront, idleSide, s.winner, s.loser, s.spectator]
            frames += actions.flatMap { [$0.front, $0.back, $0.side] }
            for (shot, release) in zip(shots, releases) {
                frames += [shot.low, shot.mid, shot.set, release]
            }
            frames += s.dunks.map { $0.frame }
            var seen = Set<String>()
            for f in frames where seen.insert(f.resId).inserted {
                guard let image = AResources.cgImage(f.resId) else {
                    XCTFail("\(id):\(f.resId) does not decode")
                    continue
                }
                XCTAssertTrue(image.width > 32 && image.height > 32, "\(id):\(f.resId)")
                let alpha = image.alphaInfo
                XCTAssertTrue(alpha != .none && alpha != .noneSkipFirst && alpha != .noneSkipLast, "\(id):\(f.resId) has no alpha")
            }
        }
    }

    func testEveryRosterCharacterHasVisuals() {
        let roster = TripleShotCharacterRoster.all.map { $0.id }
        XCTAssertEqual(Set(roster), Set(refinementIds))
        for id in roster {
            XCTAssertTrue(TripleShotCharacterVisualCatalog.hasVisuals(characterId: id), id)
        }
        // The legacy roster id is normalised by the roster, not by the catalog.
        XCTAssertFalse(TripleShotCharacterVisualCatalog.hasVisuals(characterId: "minik"))
        XCTAssertFalse(TripleShotCharacterVisualCatalog.hasVisuals(characterId: nil))
    }

    /// Spec 07 Appendix A: every slot of the 12 resolved sets, the dunk tuning, the standing-dribble frames,
    /// portraits, unknown ids and playableCharacterIds(), as printed on the JVM.
    func testResolvedCatalogMatchesTheJvm() {
        var checked = 0
        var leftRows: [String: [String]] = [:]
        var handRows = Set<String>()
        var wingRows = Set<String>()
        for f in goldenRows(visualsCatalogGolden) {
            checked += 1
            switch f[0] {
            case "SET":
                guard let s = TripleShotCharacterVisualCatalog.find(characterId: f[1]) else {
                    XCTFail("no set for \(f[1])")
                    continue
                }
                let got = "\(s.characterId)|\(fb(s.referenceHeightPx))|\(fb(s.referenceHeightDp))|\(s.dunks.count)|\(s.locomotion.count)"
                XCTAssertEqual(f[2...6].joined(separator: "|"), got, f[1])
            case "SLOT":
                guard let s = TripleShotCharacterVisualCatalog.find(characterId: f[1]) else {
                    XCTFail("no set for \(f[1])")
                    continue
                }
                switch slotFrame(s, f[2]) {
                case .success(let frame): XCTAssertEqual(f[3], fr(frame), "\(f[1]) \(f[2])")
                case .failure(let error): XCTFail(error.message)
                }
            case "DUNK":
                guard let s = TripleShotCharacterVisualCatalog.find(characterId: f[1]), let i = Int(f[2]), i < s.dunks.count else {
                    XCTFail("no dunk \(f[2]) for \(f[1])")
                    continue
                }
                let d = s.dunks[i]
                let got = "\(d.facing.name)|\(fb(d.preferredSpeed01))|\(fb(d.weight))|\(fb(d.contactLiftDp))|"
                    + "\(fb(d.contactOutwardDp))|\(d.playerInFrontOfHoop)|\(fr(d.frame))"
                XCTAssertEqual(f[3...9].joined(separator: "|"), got, "\(f[1]) dunk \(i)")
            case "DRIBBLE":
                guard let facing = TripleShotPlayerRenderer.Facing.named(f[2]) else {
                    XCTFail("bad facing \(f[2])")
                    continue
                }
                XCTAssertEqual(f[3], fr(BasketballFeedbackArt.dribble(id: f[1], facing: facing)), "\(f[1]) \(f[2])")
            case "PREVIEW":
                XCTAssertEqual(f[2], TripleShotCharacterVisualCatalog.previewResId(characterId: f[1]) ?? "-", f[1])
            case "NOSET":
                let id: String? = f[1] == "<null>" ? nil : f[1]
                let got = "\(TripleShotCharacterVisualCatalog.find(characterId: id) == nil)|"
                    + "\(TripleShotCharacterVisualCatalog.hasVisuals(characterId: id))|"
                    + "\(TripleShotCharacterVisualCatalog.previewResId(characterId: id) ?? "-")"
                XCTAssertEqual(f[2...4].joined(separator: "|"), got, f[1])
            case "PLAYABLE":
                XCTAssertEqual(f[1], TripleShotCharacterVisualCatalog.playableCharacterIds().elements.joined(separator: ","))
            case "DIAGS":
                let s = TripleShotCharacterVisualCatalog.find(characterId: f[1])
                let got = "\(BasketballDiagonalArt.hasDiagonals(characterId: f[1]))|\(s?.diagonals?.frontLeft != nil)|"
                    + "\(s?.diagonals?.backLeft != nil)"
                XCTAssertEqual(f[2...4].joined(separator: "|"), got, f[1])
            case "DIAG":
                guard let d = TripleShotCharacterVisualCatalog.find(characterId: f[1])?.diagonals,
                      let entry = diagPaths(d).first(where: { $0.0 == f[2] }) else {
                    XCTFail("no three-quarter frame \(f[1]) \(f[2])")
                    continue
                }
                XCTAssertEqual(f[3], fr(entry.1), "\(f[1]) \(f[2])")
            case "LEFT":
                guard let s = TripleShotCharacterVisualCatalog.find(characterId: f[1]),
                      let frame = TripleShotTextureFactory.spriteFrames(set: s, id: f[1]).first(where: { $0.resId == f[2] }),
                      let left = BasketballLeftArt.instead(frame: frame, flipped: true) else {
                    XCTFail("no left-side picture \(f[1]) \(f[2])")
                    continue
                }
                leftRows[f[1], default: []].append(f[2])
                XCTAssertEqual(f[3], fr(left), "\(f[1]) \(f[2])")
                XCTAssertEqual(f[4], fa(TripleShotHandSockets.hands(resId: left.resId)), "\(f[1]) \(f[2]) hands")
                XCTAssertEqual(f[5], fa(TripleShotHandSockets.shotBall(resId: left.resId)), "\(f[1]) \(f[2]) ball")
                XCTAssertNil(BasketballLeftArt.instead(frame: frame, flipped: false), "\(f[1]) \(f[2])")
            case "KEEP":
                guard let facing = TripleShotPlayerRenderer.Facing.named(f[2]),
                      let diagonal = TripleShotPlayerRenderer.Diagonal.named(f[3]) else {
                    XCTFail("bad KEEP row \(f.joined(separator: "|"))")
                    continue
                }
                var s = TripleShotPlayerRenderer.State(0, 0, 0, 0, 0, false, facing: facing, characterId: f[1])
                s.diagonal = diagonal
                XCTAssertEqual(f[4], "\(BasketballLeftArt.keepUnflipped(state: s))", "\(f[1]) \(f[2]) \(f[3])")
            case "REACH":
                let got = TripleShotPlayerRenderer.Facing.allCases
                    .map { "\(TripleShotHandSockets.stealReachSide(characterId: f[1], facing: $0))" }.joined(separator: ":")
                XCTAssertEqual(f[2], got, f[1])
            case "WINGBOX":
                // Android b0a04a9 (ac2206a): the body box of a picture with spread wings, for taps (actorBounds).
                wingRows.insert(f[1])
                XCTAssertEqual(f[2], BasketballSpreadWings.bodyBox01(resId: f[1]).map { "\(fb($0.left)):\(fb($0.top)):\(fb($0.right)):\(fb($0.bottom))" } ?? "-", f[1])
            case "HAND":
                handRows.insert(f[1])
                let got = "\(fa(TripleShotHandSockets.hands(resId: f[1])))|\(fa(TripleShotHandSockets.shotBall(resId: f[1])))|"
                    + "\(TripleShotHandSockets.stealReachSide(resId: f[1]))|\(TripleShotHandSockets.drawnFacingLeft(resId: f[1]))"
                XCTAssertEqual(f[2...5].joined(separator: "|"), got, f[1])
            default:
                XCTFail("unknown golden row \(f[0])")
            }
        }
        XCTAssertEqual(VISUALS_CATALOG_ROWS, checked)
        // Every other drawable of the catalog files has no body box (its whole picture counts for a tap).
        for line in visualsDrawables.split(separator: "\n") {
            let name = String(line.split(separator: " ")[0])
            if !wingRows.contains(name) { XCTAssertNil(BasketballSpreadWings.bodyBox01(resId: name), name) }
        }
        // Android 35474fa (270341b): + Gaya's three block pictures with one hand higher and her wings spread.
        XCTAssertEqual(52, wingRows.count)
        // Every left-side picture of the atlas lists has its row, in the atlas order; every frame with a hand-table entry
        // has its HAND row.
        var allFrames: [CharacterSpriteFrame] = []
        for id in refinementIds {
            guard let s = TripleShotCharacterVisualCatalog.find(characterId: id) else { continue }
            let frames = TripleShotTextureFactory.spriteFrames(set: s, id: id).kDistinctBy { $0.resId }
            allFrames += frames
            let expected = frames.filter { BasketballLeftArt.instead(frame: $0, flipped: true) != nil }.map { $0.resId }
            XCTAssertEqual(leftRows[id] ?? [], expected, id)
        }
        for f in allFrames where TripleShotHandSockets.hands(resId: f.resId) != nil
            || TripleShotHandSockets.shotBall(resId: f.resId) != nil || TripleShotHandSockets.stealReachSide(resId: f.resId) != 0
            || TripleShotHandSockets.drawnFacingLeft(resId: f.resId) {
            XCTAssertTrue(handRows.contains(f.resId), "no HAND row for \(f.resId)")
        }
    }

    /// Digests of every table: the five hand-authored sets as written, the 11 Completion packs (with the
    /// Supplement), BasketballFeedbackArt.kyra and the 12 resolved sets.
    func testRawTablesMatchTheJvm() {
        var checked = 0
        for f in goldenRows(visualsRawGolden) {
            checked += 1
            let set: CharacterSpriteSet?
            switch f[1] {
            case "hand":
                switch f[2] {
                case "womanDark": set = TripleShotCharacterVisualCatalog.womanDark
                case "miaEssenceSkies": set = TripleShotCharacterVisualCatalog.miaEssenceSkies
                case "coach67": set = TripleShotCharacterVisualCatalog.coach67
                case "zephyr": set = TripleShotCharacterVisualCatalog.zephyr
                case "flare": set = TripleShotCharacterVisualCatalog.flare
                default: set = nil
                }
            case "completion": set = BasketballSpriteCompletion.find(id: f[2])
            case "feedback": set = BasketballFeedbackArt.kyra
            case "catalog": set = TripleShotCharacterVisualCatalog.find(characterId: f[2])
            case "fnv-check":
                XCTAssertEqual(f[3], fnv(f[2]))
                continue
            case "nulls":
                XCTAssertEqual(f[2], "\(BasketballSpriteCompletion.find(id: nil) == nil)")
                XCTAssertEqual(f[3], "\(BasketballSpriteCompletion.find(id: "kyra_original") == nil)")
                XCTAssertEqual(f[4], "\(BasketballFeedbackArt.dribble(id: nil, facing: .FRONT) == nil)")
                continue
            default:
                set = nil
            }
            guard let s = set else {
                XCTFail("no table for \(f[1]) \(f[2])")
                continue
            }
            let e = setEncoding(s)
            XCTAssertEqual(f[3], fnv(e), "\(f[1]) \(f[2])")
            XCTAssertEqual(f[4], "\(e.split(separator: "\n", omittingEmptySubsequences: false).count)", "\(f[1]) \(f[2])")
        }
        XCTAssertEqual(VISUALS_RAW_ROWS, checked)
    }

    /// The iOS catalog is composed once; Android's `find()` re-composes six sets on every call. Re-running the
    /// Kotlin `find` expression with the public pieces must give the same sets.
    func testPrecomputedCatalogEqualsThePerCallComposition() throws {
        let hand: [String: CharacterSpriteSet] = [
            TripleShotCharacterVisualCatalog.womanDark.characterId: TripleShotCharacterVisualCatalog.womanDark,
            TripleShotCharacterVisualCatalog.miaEssenceSkies.characterId: TripleShotCharacterVisualCatalog.miaEssenceSkies,
            TripleShotCharacterVisualCatalog.coach67.characterId: TripleShotCharacterVisualCatalog.coach67,
            TripleShotCharacterVisualCatalog.zephyr.characterId: TripleShotCharacterVisualCatalog.zephyr,
            TripleShotCharacterVisualCatalog.flare.characterId: TripleShotCharacterVisualCatalog.flare
        ]
        func kotlinFind(_ characterId: String?) -> CharacterSpriteSet? {
            guard let it = characterId else { return nil }
            if it == "kyra_original" { return BasketballFeedbackArt.kyra }
            if let set = hand[it] {
                return BasketballFeedbackArt.folded(old: BasketballSpriteCompletion.enrich(old: set))
            }
            return BasketballSpriteCompletion.find(id: it).map { BasketballFeedbackArt.folded(old: $0) }
        }
        let ids: [String?] = refinementIds + [nil, "", "minik", "Bob", "kyra_originalx", "character_preview_bob", "mia_angel"]
        for id in ids {
            let base = kotlinFind(id)
            let found = TripleShotCharacterVisualCatalog.find(characterId: id)
            XCTAssertEqual(base == nil, found == nil, id ?? "nil")
            XCTAssertEqual(TripleShotCharacterVisualCatalog.find(characterId: id), TripleShotCharacterVisualCatalog.find(characterId: id))
            guard let it = id, var expected = base, let found = found else { continue }
            // Android 6b21d6b: `find` also runs BasketballDiagonalArt.apply, which (with game/SpriteSet's switches on)
            // puts in the new shooting set pictures and the three-quarter views and leaves every other slot alone.
            // apply keeps the set it finished (Kotlin `finished`): a second call does not compose again.
            let beforeWings = try XCTUnwrap(BasketballDiagonalArt.apply(characterId: it, base: { nil }), it)
            XCTAssertEqual("basket_\(it)_form_front_set", beforeWings.shotFront.set.resId, it)
            XCTAssertEqual("basket_\(it)_form_side_set", beforeWings.shotSide.set.resId, it)
            XCTAssertEqual("basket_\(it)_form_back_set", beforeWings.shotBack.set.resId, it)
            XCTAssertNotNil(beforeWings.diagonals, it)
            XCTAssertNil(expected.diagonals, it)
            expected.shotFront.set = beforeWings.shotFront.set
            expected.shotSide.set = beforeWings.shotSide.set
            expected.shotBack.set = beforeWings.shotBack.set
            expected.diagonals = beforeWings.diagonals
            XCTAssertEqual(expected, beforeWings, it)
            // Android 35474fa (270341b): BasketballBlockArt.apply (game/SpriteSet.ONE_HAND_HIGHER_BLOCKS on) comes between
            // them and changes only the block pictures of Dunkicorn, Ace 23, Buddy 23, Rooza, BOB, Kyra and Gaya; it keeps
            // the set it finished (Kotlin `finished`), like the other two.
            let withBlocks = try XCTUnwrap(BasketballBlockArt.apply(characterId: it, set: beforeWings), it)
            var expectedBlocks = beforeWings
            if let block = BasketballBlockArt.block(characterId: it) {
                XCTAssertNotEqual(beforeWings.block, block, it)
                expectedBlocks.block = block
            }
            XCTAssertEqual(expectedBlocks, withBlocks, it)
            // Android b0a04a9 (c5ff414): `find` is BasketballSpreadWings.apply(it, BasketballBlockArt.apply(it,
            // BasketballDiagonalArt.apply(it) { ... })) since 35474fa. With SpriteSet.SPREAD_WINGS_IN_AIR on, only Gaya ("kyra")
            // and Comet ("zephyr") change: their airborne pictures, the shooting form's set pictures and Gaya's new block
            // pictures among them, are the spread-wing copies; every other set is the one BasketballBlockArt.apply gave.
            XCTAssertEqual(found, BasketballSpreadWings.apply(characterId: it, set: withBlocks), it)
            if it == "kyra" || it == "zephyr" {
                XCTAssertNotEqual(found, beforeWings, it)
                XCTAssertEqual("basket_\(it)_wings_set_front", found.shotFront.set.resId, it)
                XCTAssertEqual("basket_\(it)_wings_set_side", found.shotSide.set.resId, it)
                XCTAssertEqual("basket_\(it)_wings_set_back", found.shotBack.set.resId, it)
                XCTAssertEqual(beforeWings.idleFront, found.idleFront, it)
                XCTAssertEqual(beforeWings.steal, found.steal, it)
                XCTAssertEqual(beforeWings.locomotion, found.locomotion, it)
                XCTAssertEqual(beforeWings.winner, found.winner, it)
                if it == "kyra" {
                    XCTAssertEqual("basket_kyra_wings_highblock_front", found.block?.front.resId, it)
                    XCTAssertEqual("basket_kyra_wings_highblock_back", found.block?.back.resId, it)
                    XCTAssertEqual("basket_kyra_wings_highblock_side", found.block?.side.resId, it)
                } else {
                    XCTAssertEqual(withBlocks.block, found.block, it)
                }
            } else {
                XCTAssertEqual(found, withBlocks, it)
            }
        }
        XCTAssertNil(BasketballDiagonalArt.apply(characterId: "mia_angel", base: { nil }))
    }

    func testCompositionTransformsKeepTheirInputsForOtherIds() {
        let bob = BasketballSpriteCompletion.find(id: "bob")!
        XCTAssertEqual(bob, BasketballFeedbackArt.folded(old: bob))
        XCTAssertEqual(bob, BasketballSupplement.enrich(old: bob))
        XCTAssertEqual(BasketballFeedbackArt.kyra, BasketballSpriteCompletion.enrich(old: BasketballFeedbackArt.kyra))
        XCTAssertEqual(BasketballFeedbackArt.kyra, BasketballSupplement.enrich(old: BasketballFeedbackArt.kyra))
        XCTAssertNil(BasketballFeedbackArt.dribble(id: "kyra_original", facing: .FRONT))
        XCTAssertEqual("basket_gaya_ground_21", BasketballFeedbackArt.dribble(id: "kyra", facing: .FRONT)?.resId)
        XCTAssertEqual("basket_gaya_ground_22", BasketballFeedbackArt.dribble(id: "kyra", facing: .BACK)?.resId)
        XCTAssertEqual("basket_comet_ground_23", BasketballFeedbackArt.dribble(id: "zephyr", facing: .SIDE)?.resId)
    }

    func testDataClassDefaults() {
        let f = CharacterSpriteFrame(resId: R.drawable.basket_bob_00)
        XCTAssertEqual(0.5, f.anchorX01)
        XCTAssertEqual(1, f.anchorY01)
        XCTAssertNil(f.ballSourceX)
        XCTAssertNil(f.ballSourceY)
        XCTAssertNil(f.targetHeightDp)
        XCTAssertNil(f.ballForegroundRect01)
        XCTAssertFalse(f.hasBallAnchor)
        XCTAssertFalse(CharacterSpriteFrame(resId: R.drawable.basket_bob_00, ballSourceX: 1).hasBallAnchor)
        XCTAssertFalse(CharacterSpriteFrame(resId: R.drawable.basket_bob_00, ballSourceY: 1).hasBallAnchor)
        XCTAssertTrue(CharacterSpriteFrame(resId: R.drawable.basket_bob_00, ballSourceX: 0, ballSourceY: 0).hasBallAnchor)
        let d = CharacterDunkSprite(f, TripleShotPlayerRenderer.Facing.SIDE)
        XCTAssertEqual(fb(0.82), fb(d.preferredSpeed01))
        XCTAssertEqual(1, d.weight)
        XCTAssertEqual(0, d.contactLiftDp)
        XCTAssertEqual(0, d.contactOutwardDp)
        XCTAssertFalse(d.playerInFrontOfHoop)
        let shot = CharacterShotSprites(f, f, f)
        XCTAssertNil(shot.release)
        // Positional order of CharacterDirectionalActionSprites is BACK, SIDE, FRONT.
        let a = CharacterSpriteFrame(resId: "a"), b = CharacterSpriteFrame(resId: "b"), c = CharacterSpriteFrame(resId: "c")
        let dir = CharacterDirectionalActionSprites(a, b, c)
        XCTAssertEqual(["a", "b", "c"], [dir.back.resId, dir.side.resId, dir.front.resId])
        // Android 6b21d6b: the palm, the three-quarter poses and views.
        XCTAssertNil(f.palmSourceX)
        XCTAssertNil(f.palmSourceY)
        let positional = CharacterSpriteFrame("p", 0.4, 1, 1, 2, 3, nil, 4, 5)
        XCTAssertEqual(4, positional.palmSourceX)
        XCTAssertEqual(5, positional.palmSourceY)
        let poses = CharacterDiagonalPoses(idle: a, run: [b, c])
        XCTAssertNil(poses.shot)
        XCTAssertNil(poses.dribble)
        XCTAssertEqual(["a", "b", "c"], poses.frames.map { $0.resId })
        let fourth = CharacterSpriteFrame(resId: "d"), fifth = CharacterSpriteFrame(resId: "e")
        let full = CharacterDiagonalPoses(idle: a, run: [b], shot: CharacterShotSprites(c, fourth, fifth), dribble: a)
        XCTAssertEqual(["a", "b", "c", "d", "e", "a"], full.frames.map { $0.resId })
        let views = CharacterDiagonalSprites(front: poses, back: full)
        XCTAssertNil(views.frontLeft)
        XCTAssertNil(views.backLeft)
        XCTAssertEqual(["a", "b", "c", "a", "b", "c", "d", "e", "a"], views.frames.map { $0.resId })
        XCTAssertEqual(["a", "b", "c", "a", "b", "c", "d", "e", "a", "a", "b", "c"],
                       CharacterDiagonalSprites(front: poses, back: full, frontLeft: nil, backLeft: poses).frames.map { $0.resId })
        XCTAssertNil(BasketballSpriteCompletion.find(id: "bob")!.diagonals)
    }

    /// Every drawable the catalog files reference (TripleShotCharacterVisuals, BasketballSpriteCompletion,
    /// BasketballSupplement, BasketballFeedbackArt, since Android 6b21d6b BasketballDiagonalArt and BasketballLeftArt, and
    /// since b0a04a9 BasketballSpreadWings, since 35474fa BasketballBlockArt: 972 names) is a drawable-nodpi image of this
    /// pixel size, and the Swift tables reference exactly these names.
    func testEveryReferencedDrawableIsADrawableNodpiImage() {
        var expected: [String: (Int, Int)] = [:]
        for line in visualsDrawables.split(separator: "\n") {
            let p = line.split(separator: " ").map(String.init)
            expected[p[0]] = (Int(p[1])!, Int(p[2])!)
        }
        XCTAssertEqual(VISUALS_DRAWABLE_COUNT, expected.count)
        for (name, size) in expected.sorted(by: { $0.key < $1.key }) {
            XCTAssertEqual(name, AResources.getIdentifier(name, "drawable"), name)
            XCTAssertTrue(AResources.drawableExists(name), name)
            let table = AResources.drawablePixelSize(name)
            XCTAssertEqual(size.0, table.width, name)
            XCTAssertEqual(size.1, table.height, name)
            let intrinsic = AResources.drawableIntrinsicSize(name)
            XCTAssertEqual(size.0, intrinsic.width, name)
            XCTAssertEqual(size.1, intrinsic.height, name)
            guard let url = AResources.drawableURL(name) else {
                XCTFail("\(name): no file")
                continue
            }
            XCTAssertEqual("drawable-nodpi", url.deletingLastPathComponent().lastPathComponent, name)
            XCTAssertTrue(FileManager.default.fileExists(atPath: url.path), name)
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
                XCTFail("\(name): not an image")
                continue
            }
            XCTAssertEqual(size.0, props[kCGImagePropertyPixelWidth] as? Int, name)
            XCTAssertEqual(size.1, props[kCGImagePropertyPixelHeight] as? Int, name)
        }

        // Names reachable through the Swift tables: the hand-authored sets, the Completion packs (with the
        // Supplement), the feedback sets and the standing-dribble frames. Only the never-shown portrait
        // fallbacks (previewDrawables) are private.
        var reachable = Set<String>()
        func add(_ s: CharacterSpriteSet) {
            for line in setEncoding(s).split(separator: "\n") {
                guard let eq = line.firstIndex(of: "=") else { continue }
                let value = line[line.index(after: eq)...]
                let fields = value.split(separator: ",", omittingEmptySubsequences: false)
                if line.hasPrefix("set=") { continue }
                let nameField = line.hasPrefix("dunk") ? fields[6] : fields[0]
                if nameField != "-" { reachable.insert(String(nameField)) }
            }
            // `playfulHold` (Android 6c38131, Coach 67's coach_67_shot_back_low) is not part of setEncoding (whose
            // digests predate it), but it is drawn: count it here.
            if let hold = s.playfulHold { reachable.insert(hold.resId) }
        }
        [TripleShotCharacterVisualCatalog.womanDark, TripleShotCharacterVisualCatalog.miaEssenceSkies,
         TripleShotCharacterVisualCatalog.coach67, TripleShotCharacterVisualCatalog.zephyr,
         TripleShotCharacterVisualCatalog.flare, BasketballFeedbackArt.kyra].forEach(add)
        for id in ["buddy_23", "ace_23", "rooza", "unicorn_32", "kyra", "bob", "woman_dark", "nova", "coach_67", "zephyr", "flare"] {
            add(BasketballSpriteCompletion.find(id: id)!)
            // Android 6b21d6b: with game/SpriteSet.NEW_SHOT_FORM on, BasketballDiagonalArt.apply replaces the shooting set
            // pictures that BasketballFeedbackArt.folded gives Gaya and Comet (basket_gaya_ground_15..17,
            // basket_comet_ground_15..17); they stay in the tables (the switch brings them back), so count the sets
            // before apply too.
            add(BasketballFeedbackArt.folded(old: BasketballSpriteCompletion.find(id: id)!))
        }
        for hand in [TripleShotCharacterVisualCatalog.womanDark, TripleShotCharacterVisualCatalog.miaEssenceSkies,
                     TripleShotCharacterVisualCatalog.coach67, TripleShotCharacterVisualCatalog.zephyr,
                     TripleShotCharacterVisualCatalog.flare] {
            add(BasketballFeedbackArt.folded(old: BasketballSpriteCompletion.enrich(old: hand)))
        }
        for id in refinementIds {
            add(TripleShotCharacterVisualCatalog.find(characterId: id)!)
            for facing in TripleShotPlayerRenderer.Facing.allCases {
                if let frame = BasketballFeedbackArt.dribble(id: id, facing: facing) { reachable.insert(frame.resId) }
            }
            // Android 6b21d6b: the drawn left-side pictures (BasketballLeftArt) join the atlas lists.
            for frame in TripleShotTextureFactory.spriteFrames(set: TripleShotCharacterVisualCatalog.find(characterId: id)!, id: id) {
                reachable.insert(frame.resId)
            }
            // Android b0a04a9: with game/SpriteSet.SPREAD_WINGS_IN_AIR on, BasketballSpreadWings.apply replaces Gaya's and
            // Comet's airborne pictures (among them the shooting form's set pictures and the three-quarter set and
            // follow-through ones); they stay in the tables (the switch brings them back), so count the set before the
            // wings too: BasketballDiagonalArt.apply keeps it (`find` above has resolved every id through it).
            if let beforeWings = BasketballDiagonalArt.apply(characterId: id, base: { nil }) {
                add(beforeWings)
                for frame in TripleShotTextureFactory.spriteFrames(set: beforeWings, id: id) { reachable.insert(frame.resId) }
                // Android 35474fa (270341b): with game/SpriteSet.ONE_HAND_HIGHER_BLOCKS on, BasketballBlockArt.apply puts
                // in the block pictures with one hand higher (Gaya's before her wings are spread too); the old block
                // pictures stay in the tables (the switch brings them back, Gaya's with their wings spread by
                // BasketballSpreadWings), so count both. Android 890dd28 removed BasketballBlockArt.decidedBy, which
                // reached the old spread-wing copies (basket_kyra_wings_block_*) until then: they are reached here as
                // the switch brings them back, through BasketballSpreadWings.spreadOf.
                if let withBlocks = BasketballBlockArt.apply(characterId: id, set: beforeWings) { add(withBlocks) }
                if BasketballBlockArt.block(characterId: id) != nil, let old = beforeWings.block {
                    for frame in [old.front, old.back, old.side] {
                        reachable.insert(BasketballSpreadWings.spreadOf(frame: frame).resId)
                    }
                }
            }
        }
        let previews: Set<String> = ["character_preview_bob", "character_preview_rooza", "character_preview_nova",
                                     "character_preview_unicorn_32", "character_preview_coach_67", "character_preview_kyra",
                                     "character_preview_zephyr", "character_preview_flare", "character_preview_ace_23",
                                     "character_preview_buddy_23"]
        XCTAssertEqual(Set(expected.keys), reachable.union(previews))
        XCTAssertTrue(reachable.isDisjoint(with: previews))
    }
}

// MARK: - Renderer

final class TripleShotPlayerRendererTests: XCTestCase {
    func testEnumsKeepKotlinNamesAndOrdinals() {
        XCTAssertEqual(["HUMAN", "BOT"], TripleShotPlayerRenderer.Style.allCases.map { $0.name })
        XCTAssertEqual(["NORMAL", "WINNER", "LOSER", "SPECTATOR"], TripleShotPlayerRenderer.Pose.allCases.map { $0.name })
        XCTAssertEqual(["PRO", "GRANNY"], TripleShotPlayerRenderer.ShotStyle.allCases.map { $0.name })
        XCTAssertEqual(["BACK", "SIDE", "FRONT"], TripleShotPlayerRenderer.Facing.allCases.map { $0.name })
        XCTAssertEqual([0, 1, 2], TripleShotPlayerRenderer.Facing.allCases.map { $0.ordinal })
        XCTAssertEqual(["IDLE", "WAITING", "WALK", "DRIBBLE", "STEAL", "BLOCK", "REBOUND", "DUNK", "SHOT_LOW", "SHOT_MID",
                        "SHOT_SET", "RELEASE"], TripleShotPlayerRenderer.Motion.allCases.map { $0.name })
        XCTAssertEqual(TripleShotPlayerRenderer.Motion.DUNK, TripleShotPlayerRenderer.Motion.named("DUNK"))
        XCTAssertEqual(7, TripleShotPlayerRenderer.Motion.DUNK.ordinal)
        XCTAssertEqual(["NONE", "FRONT", "BACK", "FRONT_LEFT", "BACK_LEFT"], TripleShotPlayerRenderer.Diagonal.allCases.map { $0.name })
    }

    func testStateDefaultsAndDataClassEquality() {
        let s = TripleShotPlayerRenderer.State(x: 1, footY: 2, fineAim: 3, pullBack: 4, dribbleBouncePx: 5, hotHand: true)
        XCTAssertEqual(TripleShotPlayerRenderer.Style.HUMAN, s.style)
        XCTAssertEqual(TripleShotPlayerRenderer.Pose.NORMAL, s.pose)
        XCTAssertEqual(0, s.celebrationProgress)
        XCTAssertEqual(TripleShotPlayerRenderer.ShotStyle.GRANNY, s.shotStyle)
        XCTAssertEqual(TripleShotPlayerRenderer.Facing.BACK, s.facing)
        XCTAssertEqual(TripleShotPlayerRenderer.Motion.IDLE, s.motion)
        XCTAssertEqual(0, s.dribblePhase01)
        XCTAssertEqual(1, s.dribbleHandSign)
        XCTAssertFalse(s.moving)
        XCTAssertFalse(s.movingFast)
        XCTAssertEqual(-1, s.locomotionFrameIndex)
        XCTAssertNil(s.characterId)
        XCTAssertFalse(s.mirrorX)
        XCTAssertEqual(-1, s.actionFrameIndex)
        XCTAssertEqual(1, s.visualScale)
        // Android 6c38131: crossoverProgress = 1, crossoverFrom = 1, crossoverBehind = false, playfulHold = false.
        XCTAssertEqual(1, s.crossoverProgress)
        XCTAssertEqual(1, s.crossoverFrom)
        XCTAssertFalse(s.crossoverBehind)
        XCTAssertFalse(s.playfulHold)
        // Android 6b21d6b: dribbleSpeedMps = 0, diagonal = NONE; both take part in the data-class equality.
        XCTAssertEqual(0, s.dribbleSpeedMps)
        XCTAssertEqual(TripleShotPlayerRenderer.Diagonal.NONE, s.diagonal)
        var faster = s
        faster.dribbleSpeedMps = 1
        XCTAssertNotEqual(s, faster)
        var turned = s
        turned.diagonal = .FRONT
        XCTAssertNotEqual(s, turned)
        XCTAssertEqual(s, TripleShotPlayerRenderer.State(1, 2, 3, 4, 5, true))
        // Kotlin data-class equality compares Float properties with Float.compare (harness DATAEQ: true, false).
        var nan = s
        nan.x = Float.nan
        XCTAssertEqual(nan, nan)
        var zero = s
        zero.x = 0
        var negativeZero = s
        negativeZero.x = -0.0
        XCTAssertNotEqual(zero, negativeZero)
    }

    /// Spec 07 section 4.5 golden table (density 1), every unspecified field at its State default.
    func testSpecHeldBallTable() {
        let r = TripleShotPlayerRenderer(density: 1)
        r.uptimeMillis = { 0 }
        typealias S = TripleShotPlayerRenderer.State
        func pro(_ x: Float, _ footY: Float, _ id: String) -> S {
            var s = S(x: x, footY: footY, fineAim: 0, pullBack: 0, dribbleBouncePx: 0, hotHand: false)
            s.shotStyle = .PRO
            s.characterId = id
            return s
        }
        var cases: [String: S] = [:]
        cases["maya-idle-back"] = pro(500, 900, "woman_dark")
        var s = pro(500, 900, "woman_dark"); s.dribbleHandSign = -1
        cases["maya-idle-back-left-hand"] = s
        s = pro(500, 900, "woman_dark"); s.facing = .SIDE; s.motion = .SHOT_SET; s.mirrorX = true; s.visualScale = 1.10
        cases["maya-set-side-mirror-1v1"] = s
        s = pro(200, 600, "bob"); s.facing = .FRONT; s.motion = .SHOT_SET
        cases["bob-set-front"] = s
        s = pro(300, 700, "kyra"); s.dribbleBouncePx = 24.5; s.facing = .FRONT; s.motion = .DRIBBLE; s.dribblePhase01 = 0.25
        cases["gaya-dribble-front-025"] = s
        s.dribblePhase01 = 0.75
        cases["gaya-dribble-front-075"] = s
        s = pro(400, 800, "nova"); s.dribbleBouncePx = 49; s.facing = .BACK; s.motion = .DRIBBLE; s.dribbleHandSign = -1
        s.moving = true; s.movingFast = true; s.locomotionFrameIndex = 1
        cases["mia-fast-dribble-back"] = s
        s = pro(500, 900, "woman_dark"); s.fineAim = 0.2; s.pullBack = 0.5; s.facing = .FRONT; s.motion = .BLOCK
        // The spec's name: since Android 890dd28 this picture has a ball point, so the row is no longer the legacy point
        // (testHeldBallQuirksAreKept covers that with a steal picture).
        cases["maya-block-front-legacy"] = s
        s = pro(500, 900, "woman_dark"); s.facing = .SIDE; s.motion = .DUNK; s.actionFrameIndex = 7
        cases["maya-dunk-side-7"] = s
        cases["granny-no-id"] = S(x: 100, footY: 300, fineAim: -1, pullBack: 1.4, dribbleBouncePx: 5, hotHand: false)

        let rows = goldenRows(visualsSpecGolden)
        XCTAssertEqual(10, rows.count)
        for f in rows {
            guard let state = cases[f[1]] else {
                XCTFail("no case \(f[1])")
                continue
            }
            let held = r.heldBallPosition(state)
            XCTAssertEqual(f[2], r.worldFrame(state)?.second.resId ?? "-", f[1])
            XCTAssertEqual(f[3], fb(held.x), f[1])
            XCTAssertEqual(f[4], fb(held.y), f[1])
            // The decimal values of the spec table.
            XCTAssertEqual(Double(f[5])!, Double(held.x), accuracy: 0.001, f[1])
            XCTAssertEqual(Double(f[6])!, Double(held.y), accuracy: 0.001, f[1])
        }
    }

    /// heldBallPosition, worldFrame and visualTopY against the JVM for 2064 states (Android 6b21d6b: the 1500 older keys
    /// plus 564 states with a three-quarter picture, `dg=`): every id (12 roster ids, null and
    /// "minik") x motion x facing at density 1, the per-branch variants (mirror, hand sign, locomotion index, fast
    /// dribble, dribble phase and bounce clamps, outcome poses, GRANNY, dunk index, visual scale, wall clock) for
    /// woman_dark, kyra, kyra_original and null, and densities 2 and 3.
    /// Row: `density id MOTION FACING [field=value ...] > worldFrame heldX heldY visualTopY`; every field not
    /// listed has the harness default below.
    func testHeldBallWorldFrameAndVisualTopMatchTheJvm() {
        var failures: [String] = []
        var count = 0
        for line in visualsHeldGolden.split(separator: "\n") {
            count += 1
            let halves = line.components(separatedBy: " > ")
            let key = halves[0].split(separator: " ").map(String.init)
            let expected = halves[1].split(separator: " ").map(String.init)
            guard key.count >= 4, expected.count == 4, let density = Float(key[0]),
                  let motion = TripleShotPlayerRenderer.Motion.named(key[2]),
                  let facing = TripleShotPlayerRenderer.Facing.named(key[3]) else {
                failures.append("bad row: \(line)")
                continue
            }
            var s = TripleShotPlayerRenderer.State(x: 500, footY: 900, fineAim: 0.2, pullBack: 0.5, dribbleBouncePx: 24.5,
                                                   hotHand: false)
            s.shotStyle = .PRO
            s.dribblePhase01 = 0.25
            s.characterId = key[1] == "-" ? nil : key[1]
            s.motion = motion
            s.facing = facing
            var uptime: Int64 = 0
            var bad = false
            for option in key.dropFirst(4) {
                let kv = option.split(separator: "=", maxSplits: 1).map(String.init)
                let v = kv.count == 2 ? kv[1] : ""
                switch kv[0] {
                case "pose": if let p = TripleShotPlayerRenderer.Pose.named(v) { s.pose = p } else { bad = true }
                case "style": if let p = TripleShotPlayerRenderer.Style.named(v) { s.style = p } else { bad = true }
                case "shot": if let p = TripleShotPlayerRenderer.ShotStyle.named(v) { s.shotStyle = p } else { bad = true }
                case "x": if let f = Float(v) { s.x = f } else { bad = true }
                case "y": if let f = Float(v) { s.footY = f } else { bad = true }
                case "aim": if let f = Float(v) { s.fineAim = f } else { bad = true }
                case "pull": if let f = Float(v) { s.pullBack = f } else { bad = true }
                case "b": if let f = Float(v) { s.dribbleBouncePx = f } else { bad = true }
                case "hot": s.hotHand = v == "1"
                case "cel": if let f = Float(v) { s.celebrationProgress = f } else { bad = true }
                case "ph": if let f = Float(v) { s.dribblePhase01 = f } else { bad = true }
                case "hs": if let f = Float(v) { s.dribbleHandSign = f } else { bad = true }
                case "mv": s.moving = v == "1"
                case "fast": s.movingFast = v == "1"
                case "loco": if let i = Int(v) { s.locomotionFrameIndex = i } else { bad = true }
                case "mir": s.mirrorX = v == "1"
                case "act": if let i = Int(v) { s.actionFrameIndex = i } else { bad = true }
                case "vs": if let f = Float(v) { s.visualScale = f } else { bad = true }
                case "dg": if let d = TripleShotPlayerRenderer.Diagonal.named(v) { s.diagonal = d } else { bad = true }
                case "up": if let u = Int64(v) { uptime = u } else { bad = true }
                default: bad = true
                }
            }
            if bad {
                failures.append("bad row: \(line)")
                continue
            }
            let r = TripleShotPlayerRenderer(density: density)
            r.uptimeMillis = { uptime }
            let world = r.worldFrame(s)?.second.resId ?? "-"
            let held = r.heldBallPosition(s)
            let top = r.visualTopY(s)
            let got = [world, fb(held.x), fb(held.y), fb(top)]
            if got != expected {
                failures.append("\(halves[0]): expected \(expected.joined(separator: " ")), got \(got.joined(separator: " "))")
            }
        }
        XCTAssertEqual(VISUALS_HELD_ROWS, count)
        XCTAssertEqual([], Array(failures.prefix(25)), "\(failures.count) mismatching rows")
    }

    /// BasketballDiagonalArt.withView (Android 6b21d6b) for the 12 roster ids and "minik", the eight views, eight
    /// actions, standing and running (a mirrored PRO side picture as input), and the states it leaves alone (GRANNY, a
    /// pose, a playful hold): the resulting diagonal, facing, mirror and drawn picture, as on the JVM.
    func testDiagonalViewsMatchTheJvm() {
        let r = TripleShotPlayerRenderer(density: 1)
        r.uptimeMillis = { 0 }
        var failures: [String] = []
        var count = 0
        for f in goldenRows(visualsViewGolden) {
            count += 1
            switch f[0] {
            case "VIEW":
                guard let view8 = SpriteFacing.View8.named(f[2]), let motion = TripleShotPlayerRenderer.Motion.named(f[3]) else {
                    failures.append("bad row \(f.joined(separator: "|"))")
                    continue
                }
                var s = TripleShotPlayerRenderer.State(500, 900, 0, 0, 0, false, shotStyle: .PRO, facing: .SIDE, motion: motion,
                                                       characterId: f[1], mirrorX: true)
                s.moving = f[4] == "1"
                s.locomotionFrameIndex = s.moving ? 1 : -1
                let v = BasketballDiagonalArt.withView(state: s, view8: view8)
                let got = "\(v.diagonal.name)|\(v.facing.name)|\(v.mirrorX)|\(r.worldFrame(v)?.second.resId ?? "-")"
                if got != f[5...8].joined(separator: "|") {
                    failures.append("\(f[1...4].joined(separator: " ")): expected \(f[5...8].joined(separator: "|")), got \(got)")
                }
            case "VIEWX":
                var s = TripleShotPlayerRenderer.State(500, 900, 0, 0, 0, false, characterId: "nova")
                switch f[1] {
                case "granny": break
                case "winner": s.shotStyle = .PRO; s.pose = .WINNER
                case "playful": s.shotStyle = .PRO; s.playfulHold = true
                default: failures.append("bad row \(f.joined(separator: "|"))")
                }
                let v = BasketballDiagonalArt.withView(state: s, view8: SpriteFacing.View8.TOWARD_RIGHT)
                XCTAssertEqual(f[2...4].joined(separator: "|"), "\(v.diagonal.name)|\(v.facing.name)|\(v.mirrorX)", f[1])
                XCTAssertEqual(s, v, f[1])
            default:
                failures.append("unknown row \(f[0])")
            }
        }
        XCTAssertEqual(VISUALS_VIEW_ROWS, count)
        XCTAssertEqual([], Array(failures.prefix(25)), "\(failures.count) mismatching rows")
    }

    func testWorldFrameFollowsPoseAndIgnoresShotStyle() {
        let r = TripleShotPlayerRenderer(density: 1)
        var s = TripleShotPlayerRenderer.State(x: 0, footY: 0, fineAim: 0, pullBack: 0, dribbleBouncePx: 0, hotHand: false,
                                               characterId: "flare")
        XCTAssertEqual(TripleShotPlayerRenderer.ShotStyle.GRANNY, s.shotStyle)
        XCTAssertEqual("flare_back_standing", r.worldFrame(s)?.second.resId)
        XCTAssertEqual("flare", r.worldFrame(s)?.first.characterId)
        s.pose = .WINNER
        XCTAssertEqual("flare_front_celebrate", r.worldFrame(s)?.second.resId)
        s.pose = .LOSER
        XCTAssertEqual("flare_front_sitting_sad", r.worldFrame(s)?.second.resId)
        s.pose = .SPECTATOR
        XCTAssertEqual("flare_front_sitting", r.worldFrame(s)?.second.resId)
        s.characterId = nil
        XCTAssertNil(r.worldFrame(s))
        s.characterId = "minik"
        XCTAssertNil(r.worldFrame(s))
    }

    /// The Android quirks spec 07 sections 4.5 and 8 says to keep, written out (the golden rows cover them bit for bit).
    func testHeldBallQuirksAreKept() {
        let r = TripleShotPlayerRenderer(density: 1)
        func maya(_ motion: TripleShotPlayerRenderer.Motion, _ facing: TripleShotPlayerRenderer.Facing) -> TripleShotPlayerRenderer.State {
            var s = TripleShotPlayerRenderer.State(x: 500, footY: 900, fineAim: 0, pullBack: 0, dribbleBouncePx: 0, hotHand: false)
            s.shotStyle = .PRO
            s.characterId = "woman_dark"
            s.motion = motion
            s.facing = facing
            return s
        }
        // IDLE socket: woman_dark_back_standing at the reference scale 200 dp / 500 px = 0.4, times Maya's real-height
        // scale since Android 6b21d6b (PlayerSize.characterScale; JVM 6b21d6b: 541.635 / 804.0869, fea74ed: 538.2 / 812.0).
        var s = maya(.IDLE, .BACK)
        XCTAssertEqual(541.635, r.heldBallPosition(s).x, accuracy: 0.001)
        XCTAssertEqual(804.0869, r.heldBallPosition(s).y, accuracy: 0.001)
        s.mirrorX = true
        XCTAssertEqual(458.365, r.heldBallPosition(s).x, accuracy: 0.001)
        // A mirrored pose whose ball is in the left hand mirrors twice (back to the unmirrored side).
        s.dribbleHandSign = -1
        XCTAssertEqual(541.635, r.heldBallPosition(s).x, accuracy: 0.001)
        // Socket-less hand-authored frames use the legacy point, mirrored only for PRO sprites. Maya's steal pictures still
        // have no ball point (JVM 4ca74e4: woman_dark_steal_front 518 / 836, mirrored 482, GRANNY 518); her block
        // pictures had none until Android 890dd28.
        s = maya(.STEAL, .FRONT)
        XCTAssertEqual("woman_dark_steal_front", r.worldFrame(s)?.second.resId)
        XCTAssertEqual(518, r.heldBallPosition(s).x, accuracy: 0.001)
        XCTAssertEqual(836, r.heldBallPosition(s).y, accuracy: 0.001)
        s.mirrorX = true
        XCTAssertEqual(482, r.heldBallPosition(s).x, accuracy: 0.001)
        s.shotStyle = .GRANNY
        XCTAssertEqual(518, r.heldBallPosition(s).x, accuracy: 0.001)
        // Since Android 890dd28 Maya's front block picture holds the ball at the middle of her raised hand (ball point
        // 177.6 / 19.9; JVM 4ca74e4: 550.3929 / 694.7741, mirrored 449.60712); a GRANNY shooter still gets the legacy
        // point, unmirrored.
        s = maya(.BLOCK, .FRONT)
        XCTAssertEqual("woman_dark_block_front", r.worldFrame(s)?.second.resId)
        XCTAssertEqual(550.3929, r.heldBallPosition(s).x, accuracy: 0.001)
        XCTAssertEqual(694.7741, r.heldBallPosition(s).y, accuracy: 0.001)
        s.mirrorX = true
        XCTAssertEqual(449.60712, r.heldBallPosition(s).x, accuracy: 0.001)
        s.shotStyle = .GRANNY
        XCTAssertEqual(518, r.heldBallPosition(s).x, accuracy: 0.001)
        XCTAssertEqual(836, r.heldBallPosition(s).y, accuracy: 0.001)
        // visualScale moves the canvas socket (the GPU body ignores it).
        s = maya(.IDLE, .BACK)
        s.visualScale = 1.1
        XCTAssertEqual(545.7985, r.heldBallPosition(s).x, accuracy: 0.001)
        s.visualScale = 3
        XCTAssertEqual(552.04376, r.heldBallPosition(s).x, accuracy: 0.001)
        // DUNK: the action index wins over the facing; without an index the first dunk of the facing is used.
        s = maya(.DUNK, .SIDE)
        s.actionFrameIndex = 0
        XCTAssertEqual("woman_dark_dunk_back_one_hand", r.worldFrame(s)?.second.resId)
        s.actionFrameIndex = -1
        XCTAssertEqual("woman_dark_dunk_side_two_hand_gather", r.worldFrame(s)?.second.resId)
        s.actionFrameIndex = 99
        XCTAssertEqual("woman_dark_dunk_side_two_hand_gather", r.worldFrame(s)?.second.resId)
        // RELEASE: every set has a front follow-through after Completion.enrich (the Kotlin comment is stale).
        s = maya(.RELEASE, .FRONT)
        XCTAssertEqual("basket_woman_dark_15", r.worldFrame(s)?.second.resId)
        s.facing = .BACK
        XCTAssertEqual("woman_dark_back_after_throw", r.worldFrame(s)?.second.resId)
        // Standing-dribble art exists only for the winged characters, and only while not moving.
        var gaya = TripleShotPlayerRenderer.State(x: 300, footY: 700, fineAim: 0, pullBack: 0, dribbleBouncePx: 24.5, hotHand: false)
        gaya.shotStyle = .PRO
        gaya.characterId = "kyra"
        gaya.motion = .DRIBBLE
        gaya.facing = .FRONT
        XCTAssertEqual("basket_gaya_ground_21", r.worldFrame(gaya)?.second.resId)
        gaya.moving = true
        gaya.locomotionFrameIndex = 0
        XCTAssertEqual("basket_gaya_ground_03", r.worldFrame(gaya)?.second.resId)
        gaya.locomotionFrameIndex = 3
        XCTAssertEqual("basket_gaya_ground_04", r.worldFrame(gaya)?.second.resId)
        gaya.motion = .IDLE
        XCTAssertEqual("basket_gaya_ground_04", r.worldFrame(gaya)?.second.resId, "a lingering moving flag shows locomotion")
        // Wall-clock locomotion (no index): 250 ms per step, 205 ms when moving fast.
        gaya.locomotionFrameIndex = -1
        r.uptimeMillis = { 249 }
        XCTAssertEqual("basket_gaya_ground_03", r.worldFrame(gaya)?.second.resId)
        r.uptimeMillis = { 250 }
        XCTAssertEqual("basket_gaya_ground_04", r.worldFrame(gaya)?.second.resId)
        gaya.movingFast = true
        r.uptimeMillis = { 205 }
        XCTAssertEqual("basket_gaya_ground_04", r.worldFrame(gaya)?.second.resId)
        r.uptimeMillis = { 410 }
        XCTAssertEqual("basket_gaya_ground_03", r.worldFrame(gaya)?.second.resId)
    }

    func testFeedbackArtSocketQuirkFollowsTheCellIndex() {
        // Socket x is 0.7 * width for every cell index % 3 == 2: the BACK walk cell 05 gets it, the SIDE walk cell 07 not.
        let kyra = TripleShotCharacterVisualCatalog.find(characterId: "kyra_original")!
        XCTAssertEqual("basket_kyra_original_05", kyra.locomotion[0].back.resId)
        XCTAssertEqual(146.3, kyra.locomotion[0].back.ballSourceX!, accuracy: 0.0001)
        XCTAssertEqual("basket_kyra_original_07", kyra.locomotion[0].side.resId)
        XCTAssertEqual(104.5, kyra.locomotion[0].side.ballSourceX!, accuracy: 0.0001)
        XCTAssertEqual(146.3, kyra.idleSide!.ballSourceX!, accuracy: 0.0001)
        // flare's FRONT pack dunk keeps its 0.77 hand (all other packs 0.28): 135 px * 0.77.
        let flarePack = BasketballSpriteCompletion.find(id: "flare")!
        XCTAssertEqual(135 * Float(0.77), flarePack.dunks[0].frame.ballSourceX)
        // Composition order: Gaya's shot MID comes from the folded-wing art, her block/winner from the supplement.
        // Android b0a04a9 (c5ff414, SpriteSet.SPREAD_WINGS_IN_AIR): then BasketballSpreadWings swaps the airborne
        // pictures for their spread-wing copies; the set before the wings is the one BasketballDiagonalArt.apply keeps.
        // Android 35474fa (270341b): her block pictures are the ones with one hand higher (BasketballBlockArt), with their
        // own spread-wing copies.
        let gaya = TripleShotCharacterVisualCatalog.find(characterId: "kyra")!
        XCTAssertEqual("basket_gaya_ground_12", gaya.shotFront.mid.resId)
        XCTAssertEqual("basket_kyra_wings_highblock_front", gaya.block?.front.resId)
        XCTAssertEqual("basket_kyra_extra_09", gaya.winner.resId)
        XCTAssertEqual("basket_kyra_wings_release_front", gaya.shotFront.release?.resId)
        let gayaBeforeWings = BasketballDiagonalArt.apply(characterId: "kyra", base: { nil })!
        XCTAssertEqual("basket_kyra_extra_03", gayaBeforeWings.block?.front.resId)
        XCTAssertEqual("basket_kyra_15", gayaBeforeWings.shotFront.release?.resId)
        XCTAssertEqual(gayaBeforeWings.winner, gaya.winner, "the bench and celebration pictures keep their pictures")
        // Comet uses only frames 15 and 17 of his pack; his idle front is the folded-wing art.
        let comet = TripleShotCharacterVisualCatalog.find(characterId: "zephyr")!
        XCTAssertEqual("basket_comet_ground_00", comet.idleFront.resId)
        XCTAssertEqual("basket_zephyr_wings_release_front", comet.shotFront.release?.resId)
        XCTAssertEqual("basket_zephyr_wings_release_side", comet.shotSide.release?.resId)
        XCTAssertEqual("basket_zephyr_wings_release_back", comet.shotBack.release?.resId)
        let cometBeforeWings = BasketballDiagonalArt.apply(characterId: "zephyr", base: { nil })!
        XCTAssertEqual("basket_zephyr_15", cometBeforeWings.shotFront.release?.resId)
        XCTAssertEqual("basket_zephyr_17", cometBeforeWings.shotSide.release?.resId)
        XCTAssertEqual("zephyr_back_after_throw", cometBeforeWings.shotBack.release?.resId)
        XCTAssertEqual(10, comet.dunks.count)
        // Comet's own block, rebound and dunk pictures already have their wings spread: they stay.
        XCTAssertEqual(cometBeforeWings.block, comet.block)
        XCTAssertEqual(cometBeforeWings.rebound, comet.rebound)
        XCTAssertEqual(cometBeforeWings.dunks, comet.dunks)
    }

    func testWinnerJumpOffsetMatchesTheJvm() {
        let rows = goldenRows(visualsJumpGolden)
        XCTAssertEqual(27, rows.count)
        for f in rows {
            let r = TripleShotPlayerRenderer(density: Float(f[1])!)
            XCTAssertEqual(f[3], fb(r.winnerJumpOffsetPx(Float(f[2])!)), "density \(f[1]) progress \(f[2])")
        }
    }

    func testDefaultInitUsesTheDisplayDensity() {
        var s = TripleShotPlayerRenderer.State(x: 400, footY: 800, fineAim: 0.3, pullBack: 0.4, dribbleBouncePx: 3, hotHand: false)
        XCTAssertEqual(TripleShotPlayerRenderer(density: AResources.density).heldBallPosition(s), TripleShotPlayerRenderer().heldBallPosition(s))
        s.shotStyle = .PRO
        s.characterId = "rooza"
        s.motion = .SHOT_MID
        XCTAssertEqual(TripleShotPlayerRenderer(density: AResources.density).heldBallPosition(s), TripleShotPlayerRenderer(nil).heldBallPosition(s))
    }

    // MARK: Canvas paths (pixel probes)

    private func assertPixel(_ bitmap: ABitmap, _ x: Int, _ y: Int, _ color: Int, _ what: String,
                             file: StaticString = #filePath, line: UInt = #line) {
        let p = bitmap.getPixel(x, y)
        let got = [AColor.alpha(p), AColor.red(p), AColor.green(p), AColor.blue(p)]
        let want = [AColor.alpha(color), AColor.red(color), AColor.green(color), AColor.blue(color)]
        let close = zip(got, want).allSatisfy { abs($0 - $1) <= 3 }
        XCTAssertTrue(close, "\(what) at (\(x), \(y)): got ARGB \(got), want \(want)", file: file, line: line)
    }

    /// GpuWorldView.prepareActor: the vector figure rasterised for an id without sprites. With
    /// `scale = 400 / (density * 120)` the texture is the same on every density: 1 dp = 10/3 texture px, feet at
    /// (256, 480) (spec 07 section 4.7).
    func testVectorFallbackRasterIsDensityIndependent() {
        let skin = AColor.rgb(242, 190, 145), jersey = AColor.rgb(8, 126, 112), pants = AColor.rgb(32, 55, 71)
        for density: Float in [1, 2, 3] {
            let bitmap = ABitmap.createBitmap(512, 512, .ARGB_8888)
            let canvas = ACanvas(bitmap)
            let scale = Float(400) / (density * 120)
            canvas.scale(scale, scale)
            TripleShotPlayerRenderer(density: density).draw(
                canvas, TripleShotPlayerRenderer.State(256 / scale, 480 / scale, 0, 0, 0, false, characterId: "minik"))
            let d = "density \(density)"
            assertPixel(bitmap, 256, 140, skin, "head, \(d)")
            assertPixel(bitmap, 256, 320, jersey, "jersey, \(d)")
            assertPixel(bitmap, 258, 252, skin, "left arm, \(d)")
            assertPixel(bitmap, 223, 420, pants, "left leg, \(d)")
            assertPixel(bitmap, 291, 420, pants, "right leg, \(d)")
            assertPixel(bitmap, 256, 498, AColor.argb(70, 0, 0, 0), "shadow, \(d)")
            assertPixel(bitmap, 20, 20, AColor.TRANSPARENT, "outside, \(d)")
            assertPixel(bitmap, 256, 30, AColor.TRANSPARENT, "above the head, \(d)")
            assertPixel(bitmap, 400, 300, AColor.TRANSPARENT, "beside the body, \(d)")
        }
    }

    func testLegacyVectorPosesAndHotHand() {
        let skin = AColor.rgb(242, 190, 145)
        func draw(_ configure: (inout TripleShotPlayerRenderer.State) -> Void) -> ABitmap {
            let bitmap = ABitmap.createBitmap(300, 300, .ARGB_8888)
            let canvas = ACanvas(bitmap)
            var s = TripleShotPlayerRenderer.State(x: 150, footY: 250, fineAim: 0, pullBack: 0, dribbleBouncePx: 0, hotHand: false)
            configure(&s)
            TripleShotPlayerRenderer(density: 1).draw(canvas, s)
            return bitmap
        }
        let bot = draw { $0.style = .BOT; $0.hotHand = true }
        assertPixel(bot, 150, 190, AColor.rgb(118, 73, 167), "BOT jersey")
        assertPixel(bot, 140, 232, AColor.rgb(53, 43, 92), "BOT leg")
        assertPixel(bot, 150, 148, skin, "BOT head")
        assertPixel(bot, 150, 255, AColor.argb(70, 0, 0, 0), "shadow")
        assertPixel(bot, 126, 162, AColor.argb(175, 255, 90, 20), "hot-hand flame")
        let winner = draw { $0.pose = .WINNER }
        assertPixel(winner, 150, 146, skin, "winner head")
        assertPixel(winner, 121, 126, skin, "winner raised hand")
        assertPixel(winner, 150, 189, AColor.rgb(8, 126, 112), "winner jersey")
        let loser = draw { $0.pose = .LOSER }
        assertPixel(loser, 153, 162, skin, "loser head")
        assertPixel(loser, 150, 210, AColor.rgb(8, 126, 112), "loser jersey")
        let spectator = draw { $0.pose = .SPECTATOR }
        assertPixel(spectator, 150, 158, skin, "spectator head")
        assertPixel(spectator, 150, 205, AColor.rgb(8, 126, 112), "spectator jersey")
    }

    /// Legacy Canvas sprite path (no production caller): the drawable lands inside the bounds the harness
    /// recorded (bob WALK FRONT at density 2: 202,258,397,698; woman_dark SHOT_SET SIDE mirrored around x 300:
    /// 181,260,399,700 -> 201..419).
    func testLegacySpriteDrawingStaysInsideTheRecordedBounds() {
        func check(_ id: String, _ motion: TripleShotPlayerRenderer.Motion, _ facing: TripleShotPlayerRenderer.Facing,
                   _ mirror: Bool, _ left: Int, _ top: Int, _ right: Int) {
            let bitmap = ABitmap.createBitmap(800, 800, .ARGB_8888)
            let canvas = ACanvas(bitmap)
            var s = TripleShotPlayerRenderer.State(x: 300, footY: 700, fineAim: 0.7, pullBack: 0.6, dribbleBouncePx: 30,
                                                   hotHand: false)
            s.shotStyle = .PRO
            s.motion = motion
            s.facing = facing
            s.characterId = id
            s.mirrorX = mirror
            s.visualScale = 1.1
            TripleShotPlayerRenderer(density: 2).draw(canvas, s)
            var inside = 0
            for y in stride(from: 0, to: 800, by: 4) {
                for x in stride(from: 0, to: 800, by: 4) {
                    let a = AColor.alpha(bitmap.getPixel(x, y))
                    let inBox = x >= left - 2 && x <= right + 2 && y >= top - 2
                    if !inBox && y < 690 {
                        if a != 0 {
                            XCTFail("\(id): pixel (\(x), \(y)) drawn outside the sprite bounds")
                            return
                        }
                    } else if inBox && y < 690 && a > 200 {
                        inside += 1
                    }
                }
            }
            XCTAssertTrue(inside > 50, "\(id): sprite not drawn (\(inside) opaque samples)")
        }
        // The sprite rectangles of the 6b21d6b Kotlin draw (Drawable.setBounds, mirrored about x = 300 for Maya): Maya's
        // side set is now the new shooting-form picture (basket_woman_dark_form_side_set, 225 dp) at her real height;
        // fea74ed drew woman_dark_shot_side_set in (201, 260, 419) and Bob in (214, 311, 385).
        check("bob", .WALK, .FRONT, false, 214, 312, 385)
        check("woman_dark", .SHOT_SET, .SIDE, true, 172, 160, 429)
    }
}

// MARK: - Golden data (generated by work/t-visuals/gen_tests.py from golden.txt)

private let VISUALS_CATALOG_ROWS = 1340
private let VISUALS_RAW_ROWS = 31
private let VISUALS_HELD_ROWS = 2064
private let VISUALS_DRAWABLE_COUNT = 972
private let VISUALS_VIEW_ROWS = 1667

/// TripleShotShotPresentation golden rows (harness `presentation()`).
private let visualsPresentationGolden = """
PRESENT_FLIGHT|0|43d70000|442f0000|bfc00000,3fe66666,40a66666
PRESENT_FLIGHT|0.25|43ff0000|4407a000|bec00000,401abae1,40334e26
PRESENT_FLIGHT|0.5|44138000|43d70000|3f400000,403a28f6,3fac2056
PRESENT_FLIGHT|0.75|44278000|43b54000|3ff00000,404ee8f5,3f03f538
PRESENT_FLIGHT|1|443b8000|43aa0000|40400000,40566666,00000000
PRESENT_REST|40400000,4066b852,3f0ccccd
PRESENT_BOARD|40400000,406b851e,beeb8520
PRESENT_REC|0|c0000000,3fd9999a,40800000
PRESENT_REC|0.5|3f000000,4019ae14,3fbc2056
PRESENT_REC|1|40400000,40566666,3f0ccccd
PRESENT_X1|3fe66666,402dd441,3fca2a20
PRESENT_X2|400ccccd,403cd20a,3f711d41
PRESENT_X3|40accccc,40597e12,3fa9b58a
PRESENT_X4|40400000,40647ae1,bf6147ae
PRESENT_X5|40400000,403a3aa7,bd6c8881
PRESENT_X6|3e4cccc0,3faeefb3,3fe4c92e
PRESENT_X7|40400000,405c760a,bf496935
PRESENT_X8|40400000,3e8a3d70,3f5e50d8
PRESENT_X9|40400000,3e8a3d70,43898000
PRESENT_X10|c0133333,40267c9a,3f75cf5b
"""

/// winnerJumpOffsetPx: `JUMP|density|progress|bits`.
private let visualsJumpGolden = """
JUMP|1|0|00000000
JUMP|1|0.05|413c175e
JUMP|1|0.125|41a00000
JUMP|1|0.3|413c1764
JUMP|1|0.5|366aac7a
JUMP|1|0.77|409f295f
JUMP|1|1|36eaac7a
JUMP|1|1.5|36eaac7a
JUMP|1|-0.5|00000000
JUMP|2|0|00000000
JUMP|2|0.05|41bc175e
JUMP|2|0.125|42200000
JUMP|2|0.3|41bc1764
JUMP|2|0.5|36eaac7a
JUMP|2|0.77|411f295f
JUMP|2|1|376aac7a
JUMP|2|1.5|376aac7a
JUMP|2|-0.5|00000000
JUMP|3|0|00000000
JUMP|3|0.05|420d1186
JUMP|3|0.125|42700000
JUMP|3|0.3|420d118b
JUMP|3|0.5|3730015b
JUMP|3|0.77|416ebe0e
JUMP|3|1|37b0015b
JUMP|3|1.5|37b0015b
JUMP|3|-0.5|00000000
"""

/// Spec 07 section 4.5: `SPEC|case|worldFrame|heldX|heldY|x|y`.
private let visualsSpecGolden = """
SPEC|maya-idle-back|woman_dark_back_standing|440768a4|44490590|541.635|804.0869
SPEC|maya-idle-back-left-hand|woman_dark_back_standing|43e52eb8|44490590|458.365|804.0869
SPEC|maya-set-side-mirror-1v1|basket_woman_dark_form_side_set|43e9a7fc|4421375e|467.31238|644.8651
SPEC|bob-set-front|basket_bob_form_front_set|433c2d58|43c7c980|188.17712|399.57422
SPEC|gaya-dribble-front-025|basket_gaya_ground_21|43990000|4422c75e|306.0|651.1151
SPEC|gaya-dribble-front-075|basket_gaya_ground_21|43930000|4422c75e|294.0|651.1151
SPEC|mia-fast-dribble-back|basket_nova_06|43c18000|443d98e7|387.0|758.3891
SPEC|maya-block-front-legacy|woman_dark_block_front|44099925|442db18b|550.3929|694.7741
SPEC|maya-dunk-side-7|woman_dark_dunk_side_reverse_gather|4407e4bf|442ffaa3|543.57416|703.9162
SPEC|granny-no-id|-|42e00000|43818000|112.0|259.0
"""

/// Raw-table digests: `RAW|source|name|fnv1a64(setEncoding)|lines`.
private let visualsRawGolden = """
RAW|hand|womanDark|8d3ec2fd4db5c50f|38
RAW|hand|miaEssenceSkies|a2dc50bac8f35576|38
RAW|hand|coach67|c36ee6f3200b8201|38
RAW|hand|zephyr|54567b699ee12fd4|38
RAW|hand|flare|68e6b960694da9de|38
RAW|completion|buddy_23|95888b645efefe3b|37
RAW|completion|ace_23|2a9c71030042f908|37
RAW|completion|rooza|a8d25c60e8c27b3d|37
RAW|completion|unicorn_32|a6770ee6b6b77b3|37
RAW|completion|kyra|ad065363e735879e|37
RAW|completion|bob|5a40dc7c0fe26b6f|37
RAW|completion|woman_dark|8d3ea5154fe895b|37
RAW|completion|nova|94306ac8cca5484e|37
RAW|completion|coach_67|753c3d36b4014aa7|37
RAW|completion|zephyr|9cf7fd96b19946f1|37
RAW|completion|flare|1201038fdc1d29db|37
RAW|feedback|kyra|5b035c5932739dcc|37
RAW|catalog|bob|a1a476266a4ff09|55
RAW|catalog|woman_dark|cb13716b7e460554|62
RAW|catalog|rooza|81d8910926536e90|69
RAW|catalog|nova|4b888946e72c7009|62
RAW|catalog|unicorn_32|61d8c060a830e926|69
RAW|catalog|coach_67|c54b4fe5e6576539|76
RAW|catalog|zephyr|65402218ca04fedf|62
RAW|catalog|kyra|5f9a5c3f40c83aa9|55
RAW|catalog|kyra_original|3b31ab7f760c3af0|55
RAW|catalog|flare|87c3e2ae1644c788|62
RAW|catalog|ace_23|e09036e3e6bb965a|69
RAW|catalog|buddy_23|86811129421c57fd|69
RAW|fnv-check|abc|e71fa2190541574b|1
RAW|nulls|true|true|true
"""

/// Resolved catalog: `SET|id|characterId|refPx|refDp|dunks|locomotion`, `SLOT|id|slot|frame`,
/// `DUNK|id|i|facing|speed|weight|lift|outward|inFront|frame`, `DRIBBLE|id|facing|frame`, `PREVIEW|id|drawable`,
/// `NOSET|id|findIsNull|hasVisuals|preview`, `PLAYABLE|ids`. frame = drawable,anchorX,anchorY,ballX,ballY,height,rect.
private let visualsCatalogGolden = """
SET|bob|bob|43700000|43480000|3|2
SLOT|bob|idleBack|basket_bob_01,3f000000,3f800000,429e5c29,4302e667,43300000,-
SLOT|bob|idleFront|basket_bob_00,3f000000,3f800000,429b6667,4302e667,43300000,-
SLOT|bob|idleSide|basket_bob_02,3f000000,3f800000,4231999a,43037333,43300000,-
SLOT|bob|shotBack.low|basket_bob_10,3f000000,3f800000,4294eb85,43002e14,431bc28f,-
SLOT|bob|shotBack.mid|basket_bob_extra_01,3f000000,3f800000,42ae0000,42f4cccd,43228000,-
SLOT|bob|shotBack.set|basket_bob_form_back_set,3f000000,3f800000,42a1c433,41af0832,43344ccd,3ee00000:3d48b439:3f500000:3e315b57,palm=42a90ff9:424b0fc6
SLOT|bob|shotBack.release|basket_bob_16,3f000000,3f800000,42af70a4,410f5c29,43460000,-
SLOT|bob|shotSide.low|basket_bob_11,3f000000,3f800000,42e5147b,42c43333,431bc28f,-
SLOT|bob|shotSide.mid|basket_bob_extra_02,3f000000,3f800000,429c0000,42f0cccd,43224ccd,-
SLOT|bob|shotSide.set|basket_bob_form_side_set,3f000000,3f800000,42bf52bd,41a9c0ec,434d8000,3f000000:3d535a86:3f4fc505:3e189375,palm=42b6b646:42490624
SLOT|bob|shotSide.release|basket_bob_17,3f000000,3f800000,4296f5c3,410e3d71,43460000,-
SLOT|bob|shotFront.low|basket_bob_09,3f000000,3f800000,42990000,42fa8f5c,431bc28f,-
SLOT|bob|shotFront.mid|basket_bob_extra_00,3f000000,3f800000,42bc0000,42f66666,4320cccd,-
SLOT|bob|shotFront.set|basket_bob_form_front_set,3f000000,3f800000,422f3da6,41a4bc6a,43573333,3e7bcd36:3d2acd9f:3f12e48f:3e276c8b,palm=421ee48e:4245aee6
SLOT|bob|shotFront.release|basket_bob_15,3f000000,3f800000,4208a3d7,4111999a,43460000,-
SLOT|bob|steal.back|basket_bob_19,3f000000,3f800000,430547ae,40d4cccd,4313d70a,-
SLOT|bob|steal.side|basket_bob_20,3f000000,3f800000,43033d71,40d70a3e,4313d70a,-
SLOT|bob|steal.front|basket_bob_18,3f000000,3f800000,430c147b,40dca3d7,4313d70a,-
SLOT|bob|block.back|basket_bob_highblock_back,3f1c49ba,3f7e7d56,4382e71b,41d566cf,43536666,-
SLOT|bob|block.side|basket_bob_highblock_side,3eff559b,3f7e69ad,4358c9bb,41c3ec57,43588000,-
SLOT|bob|block.front|basket_bob_highblock_front,3f252bd4,3f7e69ad,4389cc5a,41c4bb99,43478000,-
SLOT|bob|rebound.back|basket_bob_extra_07,3f000000,3f800000,42bd3333,4155c28f,4332999a,-
SLOT|bob|rebound.side|basket_bob_extra_08,3f000000,3f800000,429e6666,415147ae,433b4ccd,-
SLOT|bob|rebound.front|basket_bob_extra_06,3f000000,3f800000,42cdb333,41570a3d,433b0000,-
SLOT|bob|locomotion0.back|basket_bob_05,3f000000,3f800000,429ce148,43037333,43300000,-
SLOT|bob|locomotion0.side|basket_bob_07,3f000000,3f800000,430ed1ec,42f78000,431c0000,-
SLOT|bob|locomotion0.front|basket_bob_03,3f000000,3f800000,429870a4,43037333,43300000,-
SLOT|bob|locomotion1.back|basket_bob_06,3f000000,3f800000,429fd70a,42fbe667,43300000,-
SLOT|bob|locomotion1.side|basket_bob_08,3f000000,3f800000,430d570a,42f20000,431d0000,-
SLOT|bob|locomotion1.front|basket_bob_04,3f000000,3f800000,42910a3e,43014000,43300000,-
DUNK|bob|0|FRONT|3f51eb85|3f800000|00000000|00000000|false|basket_bob_21,3f000000,3f800000,4223851f,4104b852,433d3333,-
DUNK|bob|1|BACK|3f51eb85|3f800000|00000000|00000000|false|basket_bob_22,3f000000,3f800000,42af70a4,4105d70a,433d3333,-
DUNK|bob|2|SIDE|3f51eb85|3f800000|00000000|00000000|false|basket_bob_23,3f000000,3f800000,4299ae15,4108a3d7,43460000,-
SLOT|bob|winner|basket_bob_extra_09,3f000000,3f800000,42c7199a,414ae148,43200000,-
SLOT|bob|loser|basket_bob_extra_10,3f000000,3f800000,42b58000,414ccccd,43300000,-
SLOT|bob|spectator|basket_bob_extra_11,3f000000,3f800000,42b58000,414c28f6,43300000,-
DRIBBLE|bob|BACK|-
DRIBBLE|bob|SIDE|-
DRIBBLE|bob|FRONT|-
PREVIEW|bob|basket_bob_00
SET|woman_dark|woman_dark|43fa0000|43480000|10|2
SLOT|woman_dark|idleBack|woman_dark_back_standing,3f000000,3f800000,43560000,438b0000,-,-
SLOT|woman_dark|idleFront|woman_dark_front_defense,3f000000,3f800000,436e0000,43770000,-,-
SLOT|woman_dark|idleSide|basket_woman_dark_02,3f000000,3f800000,4299eb85,43150ccd,43480000,-
SLOT|woman_dark|shotBack.low|woman_dark_shot_back_low,3efd70a4,3f800000,43930000,4400c000,43350000,-
SLOT|woman_dark|shotBack.mid|woman_dark_shot_back_mid,3f008312,3f800000,438b8000,43250000,43350000,-
SLOT|woman_dark|shotBack.set|basket_woman_dark_form_back_set,3f000000,3f800000,42ad9bf4,4150cccd,434ccccd,3f1ea4a9:3d98fc50:3f42b6ae:3df14120,palm=42b90ded:421c0b0f
SLOT|woman_dark|shotBack.release|woman_dark_back_after_throw,3f000000,3f800000,-,-,-,-
SLOT|woman_dark|shotSide.low|woman_dark_shot_side_low,3ef3b646,3f800000,4409c000,440ac000,43470000,-
SLOT|woman_dark|shotSide.mid|woman_dark_shot_side_mid,3ef33333,3f800000,4426c000,43c40000,434d0000,3f19999a:3e3851ec:3f800000:3ec7ae14
SLOT|woman_dark|shotSide.set|basket_woman_dark_form_side_set,3f000000,3f800000,430968f6,41a6119d,43610000,3f21c433:3d4b295f:3f66ae7d:3e0b0f28,palm=4307d845:42477766
SLOT|woman_dark|shotSide.release|basket_woman_dark_17,3f000000,3f800000,42ae147b,4114f5c3,43610000,-
SLOT|woman_dark|shotFront.low|woman_dark_shot_front_low,3f000000,3f800000,439f0000,44110000,43470000,-
SLOT|woman_dark|shotFront.mid|woman_dark_shot_front_mid,3f000000,3f800000,437a0000,42900000,435d0000,-
SLOT|woman_dark|shotFront.set|basket_woman_dark_form_front_set,3f000000,3f800000,425bcac0,419cfaad,4361b333,3e9e4f76:3cff9724:3f06bb99:3e055326,palm=424c1b09:424075f8
SLOT|woman_dark|shotFront.release|basket_woman_dark_15,3f000000,3f800000,41eb3333,411ccccd,4348b333,-
SLOT|woman_dark|steal.back|woman_dark_steal_back,3f000000,3f800000,-,-,431b0000,-
SLOT|woman_dark|steal.side|woman_dark_steal_side,3f000000,3f800000,-,-,43190000,-
SLOT|woman_dark|steal.front|woman_dark_steal_front,3f000000,3f8ae148,-,-,430e0000,-
SLOT|woman_dark|block.back|woman_dark_block_back,3f000000,3f800000,43450000,41bd999a,434b0000,-
SLOT|woman_dark|block.side|woman_dark_block_side,3f000000,3f800000,43454ccd,41a9999a,43660000,-
SLOT|woman_dark|block.front|woman_dark_block_front,3f000000,3f800000,4331999a,419f3333,43480000,-
SLOT|woman_dark|rebound.back|woman_dark_rebound_back,3f000000,3f800000,-,-,43550000,-
SLOT|woman_dark|rebound.side|woman_dark_rebound_side,3f000000,3f800000,-,-,434e0000,-
SLOT|woman_dark|rebound.front|woman_dark_rebound_front,3f000000,3f800000,-,-,435e0000,-
SLOT|woman_dark|locomotion0.back|basket_woman_dark_05,3f000000,3f800000,4296f5c3,43148000,43480000,-
SLOT|woman_dark|locomotion0.side|basket_woman_dark_07,3f000000,3f800000,4303b852,43037333,43340000,-
SLOT|woman_dark|locomotion0.front|basket_woman_dark_03,3f000000,3f800000,42940000,4313f333,43374ccd,-
SLOT|woman_dark|locomotion1.back|basket_woman_dark_06,3f000000,3f800000,429ce148,4305a667,43480000,-
SLOT|woman_dark|locomotion1.side|basket_woman_dark_08,3f000000,3f800000,43023d71,4300b333,43360000,-
SLOT|woman_dark|locomotion1.front|basket_woman_dark_04,3f000000,3f800000,4296f5c3,4313f333,43358000,-
DUNK|woman_dark|0|BACK|3f70a3d7|3f99999a|40c00000|00000000|false|woman_dark_dunk_back_one_hand,3f000000,3f800000,441a4000,42540000,43520000,-
DUNK|woman_dark|1|BACK|3f570a3d|3f866666|41900000|40000000|true|woman_dark_dunk_back_two_hand_power,3f000000,3f800000,43f28000,422c0000,434e0000,-
DUNK|woman_dark|2|BACK|3f428f5c|3f6b851f|41a00000|40800000|true|woman_dark_dunk_back_two_hand_hang,3f000000,3f800000,43f28000,42200000,43430000,-
DUNK|woman_dark|3|FRONT|3f570a3d|3f866666|40a00000|00000000|false|woman_dark_dunk_front_two_hand_power,3f000000,3f800000,43f50000,42340000,43450000,-
DUNK|woman_dark|4|FRONT|3f400000|3f6b851f|41600000|40800000|true|woman_dark_dunk_front_two_hand_hang,3f000000,3f800000,43e38000,42000000,43450000,-
DUNK|woman_dark|5|FRONT|3f75c28f|3f970a3d|40c00000|40000000|false|woman_dark_dunk_front_statue,3f000000,3f800000,44200000,42700000,434d0000,-
DUNK|woman_dark|6|SIDE|3f3851ec|3f6147ae|41900000|41400000|true|woman_dark_dunk_side_two_hand_gather,3f000000,3f800000,440c0000,425c0000,434c0000,-
DUNK|woman_dark|7|SIDE|3f4ccccd|3f666666|41b00000|41700000|true|woman_dark_dunk_side_reverse_gather,3f000000,3f800000,44098000,42d20000,434a0000,-
DUNK|woman_dark|8|SIDE|3f5c28f6|3f866666|41980000|41500000|true|woman_dark_dunk_side_two_hand_hang,3f000000,3f800000,44068000,42340000,43430000,-
DUNK|woman_dark|9|SIDE|3f7ae148|3f9c28f6|40e00000|40800000|false|woman_dark_dunk_side_statue,3f000000,3f800000,441cc000,42600000,43680000,-
SLOT|woman_dark|winner|woman_dark_front_celebrate,3f07ae14,3f800000,-,-,43320000,-
SLOT|woman_dark|loser|woman_dark_front_sitting_sad,3f000000,3f800000,-,-,42e2999a,-
SLOT|woman_dark|spectator|woman_dark_front_sitting,3f000000,3f800000,-,-,4310b333,-
DRIBBLE|woman_dark|BACK|-
DRIBBLE|woman_dark|SIDE|-
DRIBBLE|woman_dark|FRONT|-
PREVIEW|woman_dark|woman_dark_front_defense
SET|rooza|rooza|43700000|43480000|3|2
SLOT|rooza|idleBack|basket_rooza_01,3f000000,3f800000,42b7851f,4306c000,43480000,-
SLOT|rooza|idleFront|basket_rooza_00,3f000000,3f800000,42beeb85,43048ccd,43480000,-
SLOT|rooza|idleSide|basket_rooza_02,3f000000,3f800000,42c651ec,4307d99a,43480000,-
SLOT|rooza|shotBack.low|basket_rooza_10,3f000000,3f800000,42a53d70,4301eb85,43310000,-
SLOT|rooza|shotBack.mid|basket_rooza_extra_01,3f000000,3f800000,42e10000,43053333,434d0000,-
SLOT|rooza|shotBack.set|basket_rooza_form_back_set,3f000000,3f800000,42d585f0,41b9c28f,4353e666,3eeb9f56:3d4154ca:3f400000:3e05bc02,palm=42e782aa:424eed92
SLOT|rooza|shotBack.release|basket_rooza_16,3f000000,3f800000,42aa0000,4108a3d7,434a0000,-
SLOT|rooza|shotSide.low|basket_rooza_11,3f000000,3f800000,4305a148,42d29999,43310000,-
SLOT|rooza|shotSide.mid|basket_rooza_extra_02,3f000000,3f800000,42e30000,43073333,433e0000,-
SLOT|rooza|shotSide.set|basket_rooza_form_side_set,3f000000,3f800000,43113de6,41b0c84c,434f999a,3f0e5c92:3d2e147b:3f48f5c3:3e19b3d0,palm=43103c6b:424e935b
SLOT|rooza|shotSide.release|basket_rooza_17,3f000000,3f800000,42c7eb85,41066666,4351199a,-
SLOT|rooza|shotFront.low|basket_rooza_09,3f000000,3f800000,42a128f6,43043d70,43310000,-
SLOT|rooza|shotFront.mid|basket_rooza_extra_00,3f000000,3f800000,42e90000,43073333,434d0000,-
SLOT|rooza|shotFront.set|basket_rooza_form_front_set,3f000000,3f800000,428582c4,41f9a29c,43550000,-,palm=427a566d:427e44d1
SLOT|rooza|shotFront.release|basket_rooza_15,3f000000,3f800000,421ccccd,410a51ec,43554ccd,-
SLOT|rooza|steal.back|basket_rooza_19,3f000000,3f800000,42fcf5c3,40e7d70a,4330b333,-
SLOT|rooza|steal.side|basket_rooza_20,3f000000,3f800000,4300851f,40ed70a4,43280000,-
SLOT|rooza|steal.front|basket_rooza_18,3f000000,3f800000,4304999a,40e5999a,43280000,-
SLOT|rooza|block.back|basket_rooza_highblock_back,3f127bb3,3f7e978d,439dd9cb,41da6667,436ee666,-
SLOT|rooza|block.side|basket_rooza_highblock_side,3efcd35b,3f7f6fd2,43868c12,41b65326,43554ccd,-
SLOT|rooza|block.front|basket_rooza_highblock_front,3f0f5c29,3f7f1412,4397be3c,41e64ed9,4383599a,-
SLOT|rooza|rebound.back|basket_rooza_extra_07,3f000000,3f800000,42d9cccd,4158f5c3,4354e666,-
SLOT|rooza|rebound.side|basket_rooza_extra_08,3f000000,3f800000,42d68000,4160a3d7,4350b333,-
SLOT|rooza|rebound.front|basket_rooza_extra_06,3f000000,3f800000,42d8b333,4158f5c3,4356199a,-
SLOT|rooza|locomotion0.back|basket_rooza_05,3f000000,3f800000,429ce148,43086667,43480000,-
SLOT|rooza|locomotion0.side|basket_rooza_07,3f000000,3f800000,430828f6,4301cccd,43480000,-
SLOT|rooza|locomotion0.front|basket_rooza_03,3f000000,3f800000,42abae15,4308f333,43480000,-
SLOT|rooza|locomotion1.back|basket_rooza_06,3f000000,3f800000,42a151ec,43048ccd,43480000,-
SLOT|rooza|locomotion1.side|basket_rooza_08,3f000000,3f800000,430ed1ec,4301cccd,43480000,-
SLOT|rooza|locomotion1.front|basket_rooza_04,3f000000,3f800000,42a2cccd,43098000,43480000,-
DUNK|rooza|0|FRONT|3f51eb85|3f800000|00000000|00000000|false|basket_rooza_21,3f000000,3f800000,421deb85,410428f6,43590000,-
DUNK|rooza|1|BACK|3f51eb85|3f800000|00000000|00000000|false|basket_rooza_22,3f000000,3f800000,42af70a4,410ae148,43570000,-
DUNK|rooza|2|SIDE|3f51eb85|3f800000|00000000|00000000|false|basket_rooza_23,3f000000,3f800000,42bd0a3e,41030a3d,4355199a,-
SLOT|rooza|winner|basket_rooza_extra_09,3f000000,3f800000,42f20000,4159999a,433a0000,-
SLOT|rooza|loser|basket_rooza_extra_10,3f000000,3f800000,42d56666,415ccccd,43480000,-
SLOT|rooza|spectator|basket_rooza_extra_11,3f000000,3f800000,42e3b333,415f5c29,43540000,-
DRIBBLE|rooza|BACK|-
DRIBBLE|rooza|SIDE|-
DRIBBLE|rooza|FRONT|-
PREVIEW|rooza|basket_rooza_00
SET|nova|nova|44610000|43480000|10|2
SLOT|nova|idleBack|nova_idle_back,3f000000,3f800000,43a6c000,43f87333,-,-
SLOT|nova|idleFront|nova_idle_front,3f000000,3f800000,440ae666,43ef4000,-,-
SLOT|nova|idleSide|basket_nova_02,3f000000,3f800000,42406667,430f8ccd,43480000,-
SLOT|nova|shotBack.low|nova_shot_back_low,3f000000,3f800000,43354ccd,43bba666,43430000,-
SLOT|nova|shotBack.mid|nova_shot_back_mid,3f000000,3f800000,43378000,42f0cccd,433c0000,-
SLOT|nova|shotBack.set|basket_nova_form_back_set,3f000000,3f800000,42812a99,417b2b01,4344999a,3ef460aa:3d7559b4:3f745a1d:3e09eecc,palm=42818db9:422cbeab
SLOT|nova|shotBack.release|nova_release_back,3f000000,3f800000,-,-,-,-
SLOT|nova|shotSide.low|nova_shot_side_low,3f000000,3f800000,43db599a,43cd4000,43430000,-
SLOT|nova|shotSide.mid|nova_shot_side_mid,3f000000,3f800000,43c2a666,436e8000,434d3333,-
SLOT|nova|shotSide.set|basket_nova_form_side_set,3f000000,3f800000,43189e01,41aa1a6b,436e4ccd,3f3f4880:3dd7a787:3f6bda51:3e1374bc,palm=43144f42:42492632
SLOT|nova|shotSide.release|basket_nova_17,3f000000,3f800000,429b0a3e,411e7ae1,434d0000,-
SLOT|nova|shotFront.low|nova_shot_front_low,3f000000,3f800000,4344cccd,43d4cccd,4347999a,-
SLOT|nova|shotFront.mid|nova_shot_front_mid,3f000000,3f800000,433c6666,433d3333,4350b333,-
SLOT|nova|shotFront.set|basket_nova_form_front_set,3f000000,3f800000,422b8fc5,418eb127,43822666,-,palm=4229315c:42385e35
SLOT|nova|shotFront.release|basket_nova_15,3f000000,3f800000,41fae148,411d5c29,434d0000,-
SLOT|nova|steal.back|nova_steal_back,3f000000,3f800000,-,-,43020000,-
SLOT|nova|steal.side|nova_steal_side,3f000000,3f800000,-,-,43080000,-
SLOT|nova|steal.front|nova_steal_front,3f000000,3f800000,-,-,43110000,-
SLOT|nova|block.back|nova_block_back,3f000000,3f800000,4403e000,423ccccd,436c0000,-
SLOT|nova|block.side|nova_block_side,3f000000,3f800000,441ba666,423b3333,435ae666,-
SLOT|nova|block.front|nova_block_front,3f000000,3f800000,43dc3333,42380000,4364e666,-
SLOT|nova|rebound.back|nova_rebound_back,3f000000,3f800000,-,-,434f0000,-
SLOT|nova|rebound.side|nova_rebound_side,3f000000,3f800000,-,-,43640000,-
SLOT|nova|rebound.front|nova_rebound_front,3f000000,3f800000,-,-,4381a666,-
SLOT|nova|locomotion0.back|basket_nova_05,3f000000,3f800000,42853333,4310199a,43480000,-
SLOT|nova|locomotion0.side|basket_nova_07,3f000000,3f800000,43018000,4302599a,43340000,-
SLOT|nova|locomotion0.front|basket_nova_03,3f000000,3f800000,4286ae15,4310199a,43480000,-
SLOT|nova|locomotion1.back|basket_nova_06,3f000000,3f800000,42940000,43074ccd,43480000,-
SLOT|nova|locomotion1.side|basket_nova_08,3f000000,3f800000,431aa8f6,43048ccd,43350000,-
SLOT|nova|locomotion1.front|basket_nova_04,3f000000,3f800000,4286ae15,4310a667,43480000,-
DUNK|nova|0|BACK|3f70a3d7|3f99999a|40c00000|00000000|false|nova_dunk_back_one_hand,3f000000,3f800000,43f40000,42520000,43550000,-
DUNK|nova|1|BACK|3f570a3d|3f866666|41900000|40000000|true|nova_dunk_back_two_hand_power,3f000000,3f800000,43dacccd,42320000,434c0000,-
DUNK|nova|2|BACK|3f428f5c|3f6b851f|41a00000|40800000|true|nova_dunk_back_two_hand_hang,3f000000,3f800000,43ae0ccd,4210cccd,43558000,-
DUNK|nova|3|FRONT|3f570a3d|3f866666|40a00000|00000000|false|nova_dunk_front_two_hand_power,3f000000,3f800000,43a2b333,4227999a,435acccd,-
DUNK|nova|4|FRONT|3f400000|3f6b851f|41600000|40800000|true|nova_dunk_front_two_hand_hang,3f000000,3f800000,438e0000,41fb3333,435fcccd,-
DUNK|nova|5|FRONT|3f75c28f|3f970a3d|40c00000|40000000|false|nova_dunk_front_statue,3f000000,3f800000,4417a000,42646666,4367b333,-
DUNK|nova|6|SIDE|3f3851ec|3f6147ae|41900000|41400000|true|nova_dunk_side_two_hand_gather,3f000000,3f800000,43f3599a,425a6666,434f8000,-
DUNK|nova|7|SIDE|3f4ccccd|3f666666|41b00000|41700000|true|nova_dunk_side_reverse_gather,3f000000,3f800000,43e04ccd,42d20000,43566666,-
DUNK|nova|8|SIDE|3f5c28f6|3f866666|41980000|41500000|true|nova_dunk_side_two_hand_hang,3f000000,3f800000,43ca4000,420f3333,43778000,-
DUNK|nova|9|SIDE|3f7ae148|3f9c28f6|40e00000|40800000|false|nova_dunk_side_statue,3f000000,3f800000,43e7e666,42686666,434b0000,-
SLOT|nova|winner|nova_winner,3f000000,3f800000,-,-,433e0000,-
SLOT|nova|loser|nova_loser,3f000000,3f800000,-,-,43000000,-
SLOT|nova|spectator|nova_spectator,3f000000,3f800000,-,-,43200000,-
DRIBBLE|nova|BACK|-
DRIBBLE|nova|SIDE|-
DRIBBLE|nova|FRONT|-
PREVIEW|nova|nova_idle_front
SET|unicorn_32|unicorn_32|43700000|43480000|3|2
SLOT|unicorn_32|idleBack|basket_unicorn_32_01,3f000000,3f800000,43076b85,4308f333,43480000,-
SLOT|unicorn_32|idleFront|basket_unicorn_32_00,3f000000,3f800000,4308e667,4308f333,43480000,-
SLOT|unicorn_32|idleSide|basket_unicorn_32_02,3f000000,3f800000,42cf3333,430a999a,43480000,-
SLOT|unicorn_32|shotBack.low|basket_unicorn_32_10,3f000000,3f800000,42d52e14,4305fae1,433a999a,-
SLOT|unicorn_32|shotBack.mid|basket_unicorn_32_extra_01,3f000000,3f800000,42eb0000,43006666,434d0000,-
SLOT|unicorn_32|shotBack.set|basket_unicorn_32_form_back_set,3f000000,3f800000,43098945,4219a3a3,436b0000,3eed35a8:3db4a234:3f441f21:3e47e282,palm=430efc78:428ede35
SLOT|unicorn_32|shotBack.release|basket_unicorn_32_16,3f000000,3f800000,42d428f6,411b1eb8,43610000,-
SLOT|unicorn_32|shotSide.low|basket_unicorn_32_11,3f000000,3f800000,43198ccd,42d0cccc,43310000,-
SLOT|unicorn_32|shotSide.mid|basket_unicorn_32_extra_02,3f000000,3f800000,42f10000,43020000,434d0000,-
SLOT|unicorn_32|shotSide.set|basket_unicorn_32_form_side_set,3f000000,3f800000,431ae148,420ede35,435c0000,3f266666:3e0bac71:3f628f5c:3e425aee,palm=43136147:4288a8db
SLOT|unicorn_32|shotSide.release|basket_unicorn_32_17,3f000000,3f800000,42ceb852,4112b852,43524ccd,-
SLOT|unicorn_32|shotFront.low|basket_unicorn_32_09,3f000000,3f800000,42c8f0a4,43043d70,43310000,-
SLOT|unicorn_32|shotFront.mid|basket_unicorn_32_extra_00,3f000000,3f800000,43038000,4302cccd,434d0000,-
SLOT|unicorn_32|shotFront.set|basket_unicorn_32_form_front_set,3f000000,3f800000,42c11eb8,422989a0,43660000,3e8d288d:3d7b7e91:3f00f27c:3e49a027,palm=42b04f76:429598bb
SLOT|unicorn_32|shotFront.release|basket_unicorn_32_15,3f000000,3f800000,4230f5c3,410547ae,43610000,-
SLOT|unicorn_32|steal.back|basket_unicorn_32_19,3f000000,3f800000,431dc28f,40dee148,43280000,-
SLOT|unicorn_32|steal.side|basket_unicorn_32_20,3f000000,3f800000,431a5c29,40e6b852,43280000,-
SLOT|unicorn_32|steal.front|basket_unicorn_32_18,3f000000,3f800000,431bb852,40e6b852,43280000,-
SLOT|unicorn_32|block.back|basket_unicorn_32_highblock_back,3f0d0e56,3f7e1b09,439598c1,41d9999a,439ca666,-
SLOT|unicorn_32|block.side|basket_unicorn_32_highblock_side,3efad42c,3f7ed917,43749b57,41b66041,4370cccd,-
SLOT|unicorn_32|block.front|basket_unicorn_32_highblock_front,3f18c7e3,3f7df3b6,43a4e859,41c8cc2f,4389cccd,-
SLOT|unicorn_32|rebound.back|basket_unicorn_32_extra_07,3f000000,3f800000,42dae666,41566666,437a8000,-
SLOT|unicorn_32|rebound.side|basket_unicorn_32_extra_08,3f000000,3f800000,42f20000,4163d70a,436d0000,-
SLOT|unicorn_32|rebound.front|basket_unicorn_32_extra_06,3f000000,3f800000,42cfe666,415c28f6,436d0000,-
SLOT|unicorn_32|locomotion0.back|basket_unicorn_32_05,3f000000,3f800000,42f43333,43098000,43480000,-
SLOT|unicorn_32|locomotion0.side|basket_unicorn_32_07,3f000000,3f800000,431b6667,42f9b334,43310000,-
SLOT|unicorn_32|locomotion0.front|basket_unicorn_32_03,3f000000,3f800000,42e85c29,430c4000,43480000,-
SLOT|unicorn_32|locomotion1.back|basket_unicorn_32_06,3f000000,3f800000,42f2b852,43048ccd,43480000,-
SLOT|unicorn_32|locomotion1.side|basket_unicorn_32_08,3f000000,3f800000,4312851f,42f9b334,43310000,-
SLOT|unicorn_32|locomotion1.front|basket_unicorn_32_04,3f000000,3f800000,42fa1eb9,430a0ccd,43480000,-
DUNK|unicorn_32|0|FRONT|3f51eb85|3f800000|00000000|00000000|false|basket_unicorn_32_21,3f000000,3f800000,423b0a3d,4106f5c3,436d199a,-
DUNK|unicorn_32|1|BACK|3f51eb85|3f800000|00000000|00000000|false|basket_unicorn_32_22,3f000000,3f800000,42e9eb85,40fd1eb8,43570000,-
DUNK|unicorn_32|2|SIDE|3f51eb85|3f800000|00000000|00000000|false|basket_unicorn_32_23,3f000000,3f800000,42d0147b,4107851f,43570000,-
SLOT|unicorn_32|winner|basket_unicorn_32_extra_09,3f000000,3f800000,43040000,41570a3d,435a8000,-
SLOT|unicorn_32|loser|basket_unicorn_32_extra_10,3f000000,3f800000,42facccd,415c28f6,43480000,-
SLOT|unicorn_32|spectator|basket_unicorn_32_extra_11,3f000000,3f800000,42ff3333,415b851f,435fb333,-
DRIBBLE|unicorn_32|BACK|-
DRIBBLE|unicorn_32|SIDE|-
DRIBBLE|unicorn_32|FRONT|-
PREVIEW|unicorn_32|basket_unicorn_32_00
SET|coach_67|coach_67|43ee8000|43480000|10|2
SLOT|coach_67|idleBack|coach_67_back_standing,3f000000,3f800000,435d199a,43838ccd,-,-
SLOT|coach_67|idleFront|coach_67_front_defense,3f000000,3f800000,4391199a,43666666,434d0000,-
SLOT|coach_67|idleSide|basket_coach_67_02,3f000000,3f800000,428828f6,430d599a,43480000,-
SLOT|coach_67|shotBack.low|coach_67_shot_back_mid,3f000000,3f800000,43050000,42780000,434a0000,3e75c28f:3d6147ae:3f428f5c:3e3851ec
SLOT|coach_67|shotBack.mid|coach_67_shot_back_mid,3f000000,3f800000,43050000,42893333,434a0000,3e75c28f:3d6147ae:3f428f5c:3e3851ec
SLOT|coach_67|shotBack.set|basket_coach_67_form_back_set,3f000000,3f800000,42ed3d08,41a60e56,435bcccd,3ef58e22:3d243fe6:3f1b6ae8:3e0bac71,palm=42fea4aa:42427ae1
SLOT|coach_67|shotBack.release|coach_67_back_after_throw,3f000000,3f800000,-,-,437f0000,-
SLOT|coach_67|shotSide.low|coach_67_shot_side_low,3f000000,3f800000,43633333,435bcccd,43610000,-
SLOT|coach_67|shotSide.mid|coach_67_shot_side_mid,3f000000,3f800000,4373b333,4302199a,43520000,3f266666:3e3851ec:3f7d70a4:3eb851ec
SLOT|coach_67|shotSide.set|basket_coach_67_form_side_set,3f000000,3f800000,432b9917,41cf7ae2,434de666,3f36ae7d:3d75c28f:3f774bc7:3e26cf42,palm=4328f612:425d9eb8
SLOT|coach_67|shotSide.release|basket_coach_67_17,3f000000,3f800000,42ba51ec,411ccccd,43610000,-
SLOT|coach_67|shotFront.low|coach_67_shot_front_low,3f000000,3f800000,43233333,4348b333,43350000,-
SLOT|coach_67|shotFront.mid|coach_67_shot_front_mid,3f000000,3f800000,43033333,42d70000,43500000,3e800000:3e23d70a:3f400000:3ea8f5c3
SLOT|coach_67|shotFront.set|basket_coach_67_form_front_set,3f000000,3f800000,428c5183,41bfecf4,437ce666,3ec0aa65:3d22339c:3f06e2eb:3e1758e2,palm=427e0069:4255c189
SLOT|coach_67|shotFront.release|basket_coach_67_15,3f000000,3f800000,423b0a3d,4105d70a,433e0000,-
SLOT|coach_67|steal.back|coach_67_steal_back,3f000000,3f800000,-,-,432eb333,-
SLOT|coach_67|steal.side|coach_67_steal_side,3f000000,3f800000,-,-,43320000,-
SLOT|coach_67|steal.front|coach_67_steal_front,3f000000,3f7ae148,-,-,4335199a,-
SLOT|coach_67|block.back|coach_67_block_back,3f000000,3f800000,43630000,41fe6666,43640000,-
SLOT|coach_67|block.side|coach_67_block_side,3f000000,3f800000,437c3333,41d40000,43812666,-
SLOT|coach_67|block.front|coach_67_block_front,3f000000,3f800000,437c0000,41f8cccd,43666666,-
SLOT|coach_67|rebound.back|coach_67_rebound_back,3f000000,3f800000,-,-,43650000,-
SLOT|coach_67|rebound.side|coach_67_rebound_side,3f000000,3f800000,-,-,43827333,-
SLOT|coach_67|rebound.front|coach_67_rebound_front,3f000000,3f800000,-,-,4385b333,-
SLOT|coach_67|locomotion0.back|basket_coach_67_05,3f000000,3f800000,42c35c29,430bb333,4319cccd,-
SLOT|coach_67|locomotion0.side|basket_coach_67_07,3f000000,3f800000,4319eb85,43002667,43310000,-
SLOT|coach_67|locomotion0.front|basket_coach_67_03,3f000000,3f800000,42b7851f,430f8ccd,43336666,-
SLOT|coach_67|locomotion1.back|basket_coach_67_06,3f000000,3f800000,42beeb85,43037333,4319cccd,-
SLOT|coach_67|locomotion1.side|basket_coach_67_08,3f000000,3f800000,4317b333,43002667,43360000,-
SLOT|coach_67|locomotion1.front|basket_coach_67_04,3f000000,3f800000,42ba7ae1,430f8ccd,43344ccd,-
DUNK|coach_67|0|BACK|3f70a3d7|3f99999a|40c00000|00000000|false|coach_67_dunk_back_one_hand,3f000000,3f800000,437e999a,42060000,43660000,-
DUNK|coach_67|1|BACK|3f570a3d|3f866666|41900000|40000000|true|coach_67_dunk_back_two_hand_power,3f000000,3f800000,433d4ccd,41e4cccd,43680000,-
DUNK|coach_67|2|BACK|3f428f5c|3f6b851f|41a00000|40800000|true|coach_67_dunk_back_two_hand_hang,3f000000,3f800000,4360b333,41a80000,43480000,-
DUNK|coach_67|3|FRONT|3f570a3d|3f866666|40a00000|00000000|false|coach_67_dunk_front_two_hand_power,3f000000,3f800000,432eb333,41d4cccd,43660000,-
DUNK|coach_67|4|FRONT|3f400000|3f6b851f|41600000|40800000|true|coach_67_dunk_front_two_hand_hang,3f000000,3f800000,43250000,41a33333,43596666,-
DUNK|coach_67|5|FRONT|3f75c28f|3f970a3d|40c00000|40000000|false|coach_67_dunk_front_statue,3f000000,3f800000,438ad99a,421a0000,4382f333,-
DUNK|coach_67|6|SIDE|3f3851ec|3f6147ae|41900000|41400000|true|coach_67_dunk_side_two_hand_gather,3f000000,3f800000,4374199a,42086666,43620000,-
DUNK|coach_67|7|SIDE|3f4ccccd|3f666666|41b00000|41700000|true|coach_67_dunk_side_reverse_gather,3f000000,3f800000,435e6666,4277999a,43640000,-
DUNK|coach_67|8|SIDE|3f5c28f6|3f866666|41980000|41500000|true|coach_67_dunk_side_two_hand_hang,3f000000,3f800000,43664ccd,41d00000,4358e666,-
DUNK|coach_67|9|SIDE|3f7ae148|3f9c28f6|40e00000|40800000|false|coach_67_dunk_side_statue,3f000000,3f800000,4391d99a,42133333,437ab333,-
SLOT|coach_67|winner|coach_67_front_celebrate,3f000000,3f800000,-,-,434d999a,-
SLOT|coach_67|loser|coach_67_front_sitting_sad,3f000000,3f800000,-,-,-,-
SLOT|coach_67|spectator|coach_67_front_sitting,3f000000,3f800000,-,-,-,-
DRIBBLE|coach_67|BACK|-
DRIBBLE|coach_67|SIDE|-
DRIBBLE|coach_67|FRONT|-
PREVIEW|coach_67|coach_67_front_defense
SET|zephyr|zephyr|43a10000|43480000|10|2
SLOT|zephyr|idleBack|basket_comet_ground_01,3f000000,3f778b59,42d00000,432d28f6,435b1439,-
SLOT|zephyr|idleFront|basket_comet_ground_00,3f000000,3f791490,42d00000,432d28f6,435b1439,-
SLOT|zephyr|idleSide|basket_comet_ground_02,3f000000,3f791490,4311999a,432d28f6,435b1439,-
SLOT|zephyr|shotBack.low|basket_comet_ground_10,3f000000,3f7417ec,42d00000,43258ccd,43460000,-
SLOT|zephyr|shotBack.mid|basket_comet_ground_13,3f000000,3f7ce076,42d00000,42df0a3d,4357c9fc,-
SLOT|zephyr|shotBack.set|basket_zephyr_wings_set_back,3efed289,3f7ebee0,439d1773,420cd26e,435f3333,3eedab9f:3d7f2e49:3f1182aa:3e3126e9,palm=43a2196f:42886d29
SLOT|zephyr|shotBack.release|basket_zephyr_wings_release_back,3f00624e,3f7e1b09,43a51868,417ff5c3,4363cccd,-
SLOT|zephyr|shotSide.low|basket_comet_ground_11,3f000000,3f7ae5de,4311999a,43258ccd,43540000,-
SLOT|zephyr|shotSide.mid|basket_comet_ground_14,3f000000,3f7f381d,4311999a,42df0a3d,4357c9fc,-
SLOT|zephyr|shotSide.set|basket_zephyr_wings_set_side,3f51d14e,3f7e76c9,43bcbe56,42e68f6a,4390199a,3f5b5dcc:3e7df3b6:3f6f27bb:3e978d50,palm=43b9f49c:4311b0d8
SLOT|zephyr|shotSide.release|basket_zephyr_wings_release_side,3f3ded29,3f7e353f,43a1d7ec,421bf694,4370cccd,-
SLOT|zephyr|shotFront.low|basket_comet_ground_09,3f000000,3f7417ec,42cf0000,43258ccd,434606a8,-
SLOT|zephyr|shotFront.mid|basket_comet_ground_12,3f000000,3f7f381d,42d00000,42df0a3d,4357c9fc,-
SLOT|zephyr|shotFront.set|basket_zephyr_wings_set_front,3effb15b,3f7e425b,439f3127,4265a9c7,4386d99a,3eef0069:3dfbb2ff:3f039c0f:3e514e3c,palm=439d9581:42afd3de
SLOT|zephyr|shotFront.release|basket_zephyr_wings_release_front,3effd8ae,3f7ebee0,4381b000,41b022d1,4366999a,-
SLOT|zephyr|steal.back|basket_comet_ground_19,3f000000,3f5b2f45,42d00000,431b7ae1,43570000,-
SLOT|zephyr|steal.side|basket_comet_ground_20,3f000000,3f62085b,4311999a,431b7ae1,43520000,-
SLOT|zephyr|steal.front|basket_comet_ground_18,3f000000,3f5a53b9,42d00000,431b7ae1,4344b604,-
SLOT|zephyr|block.back|zephyr_block_back,3f000000,3f800000,4388c000,41df3333,434b0000,-
SLOT|zephyr|block.side|zephyr_block_side,3f000000,3f800000,4383a666,41de6666,43500000,-
SLOT|zephyr|block.front|zephyr_block_front,3ef71759,3f800000,430a4ccd,41b00000,43848000,-
SLOT|zephyr|rebound.back|zephyr_rebound_back,3f000000,3f800000,-,-,434e0000,-
SLOT|zephyr|rebound.side|zephyr_rebound_side,3f174bc7,3f800000,-,-,43870000,-
SLOT|zephyr|rebound.front|zephyr_rebound_front,3f000000,3f800000,-,-,43610000,-
SLOT|zephyr|locomotion0.back|basket_comet_ground_05,3f000000,3f791490,4311999a,432d28f6,435b1439,-
SLOT|zephyr|locomotion0.side|basket_comet_ground_07,3f000000,3f7ae5de,42d00000,431c851f,434606a8,-
SLOT|zephyr|locomotion0.front|basket_comet_ground_03,3f000000,3f7b630b,42cf0000,432d28f6,435b1439,-
SLOT|zephyr|locomotion1.back|basket_comet_ground_06,3f000000,3f800000,42d00000,431c851f,434606a8,-
SLOT|zephyr|locomotion1.side|basket_comet_ground_08,3f000000,3f7bbf72,4311999a,431c851f,434606a8,-
SLOT|zephyr|locomotion1.front|basket_comet_ground_04,3f000000,3f800000,42d00000,432d28f6,435b1439,-
DUNK|zephyr|0|BACK|3f70a3d7|3f99999a|40c00000|00000000|false|zephyr_dunk_back_one_hand,3ef02de0,3f800000,4395a666,41ee6666,439b0000,-
DUNK|zephyr|1|BACK|3f570a3d|3f866666|41900000|40000000|true|zephyr_dunk_back_two_hand_power,3f000000,3f800000,436f8000,41af3333,43598000,-
DUNK|zephyr|2|BACK|3f428f5c|3f6b851f|41a00000|40800000|true|zephyr_dunk_back_two_hand_hang,3ef381d8,3f800000,4352999a,41e9999a,439d8000,-
DUNK|zephyr|3|FRONT|3f570a3d|3f866666|40a00000|00000000|false|zephyr_dunk_front_two_hand_power,3efc01a3,3f800000,43a77333,42013333,437f0000,-
DUNK|zephyr|4|FRONT|3f400000|3f6b851f|41600000|40800000|true|zephyr_dunk_front_two_hand_hang,3f000000,3f800000,43426666,41900000,434d0000,-
DUNK|zephyr|5|FRONT|3f75c28f|3f970a3d|40c00000|40000000|false|zephyr_dunk_front_statue,3f000000,3f800000,439bcccd,41cf3333,434e0000,-
DUNK|zephyr|6|SIDE|3f3851ec|3f6147ae|41900000|41400000|true|zephyr_dunk_side_two_hand_gather,3f000000,3f800000,437cb333,41cf3333,43620000,-
DUNK|zephyr|7|SIDE|3f4ccccd|3f666666|41b00000|41700000|true|zephyr_dunk_side_reverse_gather,3f000000,3f800000,4377cccd,423c6666,43640000,-
DUNK|zephyr|8|SIDE|3f5c28f6|3f866666|41980000|41500000|true|zephyr_dunk_side_two_hand_hang,3f000000,3f800000,4342b333,41a0cccd,43680000,-
DUNK|zephyr|9|SIDE|3f7ae148|3f9c28f6|40e00000|40800000|false|zephyr_dunk_side_statue,3f11b717,3f800000,43c22666,4217999a,43820000,-
SLOT|zephyr|winner|zephyr_front_celebrate,3ef1d14e,3f800000,-,-,436b0000,-
SLOT|zephyr|loser|zephyr_front_sitting_sad,3f000000,3f800000,-,-,433a0000,-
SLOT|zephyr|spectator|zephyr_front_sitting,3f000000,3f800000,-,-,432b0000,-
DRIBBLE|zephyr|BACK|basket_comet_ground_22,3f000000,3f6fbb30,42d00000,431b7ae1,4344b604,-
DRIBBLE|zephyr|SIDE|basket_comet_ground_23,3f000000,3f649a56,4311999a,431b7ae1,43520000,-
DRIBBLE|zephyr|FRONT|basket_comet_ground_21,3f000000,3f6a9889,42cf0000,431b7ae1,4355199a,-
PREVIEW|zephyr|basket_comet_ground_00
SET|kyra|kyra|43700000|43480000|3|2
SLOT|kyra|idleBack|basket_gaya_ground_01,3f000000,3f789b52,43000000,43100a3d,4351d917,-
SLOT|kyra|idleFront|basket_gaya_ground_00,3f000000,3f7a747e,43000000,43100a3d,4351d917,-
SLOT|kyra|idleSide|basket_gaya_ground_02,3f000000,3f7b6113,43333333,43100a3d,4351d917,-
SLOT|kyra|shotBack.low|basket_gaya_ground_10,3f000000,3f6fae14,43000000,430a0ccd,433e26e9,-
SLOT|kyra|shotBack.mid|basket_gaya_ground_13,3f000000,3f7c432d,43000000,42ba51ec,434f9375,-
SLOT|kyra|shotBack.set|basket_kyra_wings_set_back,3efd8adb,3f7d4fdf,43c759f3,42b6c951,4377999a,3efd8adb:3e3c9eed:3f0ff972:3e867382,palm=43cc220f:42f38e62
SLOT|kyra|shotBack.release|basket_kyra_wings_release_back,3efff2e5,3f7e425b,43be0f7d,4253fbb3,4378999a,-
SLOT|kyra|shotSide.low|basket_gaya_ground_11,3f000000,3f78dc33,43333333,430a0ccd,4336e666,-
SLOT|kyra|shotSide.mid|basket_gaya_ground_14,3f000000,3f7f10cb,43333333,42ba51ec,434f9375,-
SLOT|kyra|shotSide.set|basket_kyra_wings_set_side,3f52a993,3f7f0069,43d34f77,42ff62b7,4382f333,3f622681:3e8e2eb2:3f72f1aa:3ea1bda5,palm=43d124f7:431eecc0
SLOT|kyra|shotSide.release|basket_kyra_wings_release_side,3f51d14e,3f7eecc0,43c45b33,42ae0a3e,4385999a,-
SLOT|kyra|shotFront.low|basket_gaya_ground_09,3f000000,3f78dc33,43000000,430a0ccd,433e26e9,-
SLOT|kyra|shotFront.mid|basket_gaya_ground_12,3f000000,3f7e2196,43000000,42ba51ec,434f9375,-
SLOT|kyra|shotFront.set|basket_kyra_wings_set_front,3f01e4f7,3f7e5c92,43a7e714,42b65f07,4381cccd,3eecbfb1:3e2f9db2:3f036e2f:3e888ce7,palm=43a42265:42f59453
SLOT|kyra|shotFront.release|basket_kyra_wings_release_front,3f00068e,3f7d9e84,437ea0df,4223f3d1,43726666,-
SLOT|kyra|steal.back|basket_gaya_ground_19,3f000000,3f6c6541,43000000,42e6e148,4327e666,-
SLOT|kyra|steal.side|basket_gaya_ground_20,3f000000,3f6fdb4d,43333333,42e6e148,431d3333,-
SLOT|kyra|steal.front|basket_gaya_ground_18,3f000000,3f6eb3bc,43000000,42e6e148,43282e98,-
SLOT|kyra|block.back|basket_kyra_wings_highblock_back,3effe5c9,3f7d4fdf,43c07e5d,41cb3f14,4368199a,-
SLOT|kyra|block.side|basket_kyra_wings_highblock_side,3f3c91d1,3f7e0ded,43e5e742,42fe9581,439bd99a,-
SLOT|kyra|block.front|basket_kyra_wings_highblock_front,3effd8ae,3f7d5cfb,43cd841b,41ca680a,4399d99a,-
SLOT|kyra|rebound.back|basket_kyra_wings_rebound_back,3efff2e5,3f7e1b09,439c73f8,419801a3,4370999a,-
SLOT|kyra|rebound.side|basket_kyra_wings_rebound_side,3f48e8a7,3f7e2196,43b19738,431e032d,4391599a,-
SLOT|kyra|rebound.front|basket_kyra_wings_rebound_front,3efff2e5,3f7e353f,43c0a333,422c0000,4384e666,-
SLOT|kyra|locomotion0.back|basket_gaya_ground_05,3f000000,3f7f136a,43333333,43100a3d,4351d917,-
SLOT|kyra|locomotion0.side|basket_gaya_ground_07,3f000000,3f800000,43000000,4302851f,433e26e9,-
SLOT|kyra|locomotion0.front|basket_gaya_ground_03,3f000000,3f7e26d5,43000000,43100a3d,4351d917,-
SLOT|kyra|locomotion1.back|basket_gaya_ground_06,3f000000,3f800000,43000000,4302851f,433e26e9,-
SLOT|kyra|locomotion1.side|basket_gaya_ground_08,3f000000,3f800000,43333333,4302851f,433e26e9,-
SLOT|kyra|locomotion1.front|basket_gaya_ground_04,3f000000,3f800000,43000000,43100a3d,4351d917,-
DUNK|kyra|0|FRONT|3f51eb85|3f800000|00000000|00000000|false|basket_kyra_wings_dunk_front,3efab9f5,3f7d7dbf,4370b5dd,418819ce,435acccd,-
DUNK|kyra|1|BACK|3f51eb85|3f800000|00000000|00000000|false|basket_kyra_wings_dunk_back,3eff4880,3f7c985f,43b755fa,426bf694,43726666,-
DUNK|kyra|2|SIDE|3f51eb85|3f800000|00000000|00000000|false|basket_kyra_wings_dunk_side,3f332ca5,3f7e83e4,43c1f4f0,42fdf9a6,4373cccd,-
SLOT|kyra|winner|basket_kyra_extra_09,3f000000,3f800000,42eb6666,41666666,4369cccd,-
SLOT|kyra|loser|basket_kyra_extra_10,3f000000,3f800000,42de3333,41666666,4368999a,-
SLOT|kyra|spectator|basket_kyra_extra_11,3f000000,3f800000,42f66666,41666666,4367b333,-
DRIBBLE|kyra|BACK|basket_gaya_ground_22,3f000000,3f6d8cd2,43000000,42e6e148,4320e666,-
DRIBBLE|kyra|SIDE|basket_gaya_ground_23,3f000000,3f7350b1,43333333,42e6e148,4327cccd,-
DRIBBLE|kyra|FRONT|basket_gaya_ground_21,3f000000,3f6eb3bc,43000000,42e6e148,43320000,-
PREVIEW|kyra|basket_gaya_ground_00
SET|kyra_original|kyra_original|43700000|43480000|3|2
SLOT|kyra_original|idleBack|basket_kyra_original_01,3f000000,3f7b72c5,42d10000,42ea0000,43514d50,-
SLOT|kyra_original|idleFront|basket_kyra_original_00,3f000000,3f7c9668,42d10000,42ea0000,43514d50,-
SLOT|kyra_original|idleSide|basket_kyra_original_02,3f000000,3f7edd05,43124ccd,42ea0000,43514d50,-
SLOT|kyra_original|shotBack.low|basket_kyra_original_10,3f000000,3f786595,42d10000,42de3333,433be831,-
SLOT|kyra_original|shotBack.mid|basket_kyra_original_25,3f000000,3f7abfdb,42d10000,4284999a,4335651f,-
SLOT|kyra_original|shotBack.set|basket_kyra_original_form_back_set,3f000000,3f800000,42daa994,41846e98,43518000,3f000000:3d43c9ef:3f3d14e4:3e044d01,palm=42e56f00:422f0275
SLOT|kyra_original|shotBack.release|basket_kyra_original_16,3f000000,3f7ee8d1,42d10000,4161999a,435a9ae1,-
SLOT|kyra_original|shotSide.low|basket_kyra_original_11,3f000000,3f7ebb99,43124ccd,42de3333,433be831,-
SLOT|kyra_original|shotSide.mid|basket_kyra_original_26,3f000000,3f7c100e,43124ccd,4284999a,43460000,-
SLOT|kyra_original|shotSide.set|basket_kyra_original_form_side_set,3f000000,3f800000,42c4bc85,4184e632,434d999a,3f185f07:3d810625:3f5b6ae8:3e06f694,palm=42bc17c2:4230091d
SLOT|kyra_original|shotSide.release|basket_kyra_original_17,3f000000,3f800000,43124ccd,4161999a,435a9ae1,-
SLOT|kyra_original|shotFront.low|basket_kyra_original_09,3f000000,3f75dcc6,42d10000,42de3333,433be831,-
SLOT|kyra_original|shotFront.mid|basket_kyra_original_24,3f000000,3f796fa8,42d10000,4284999a,4335651f,-
SLOT|kyra_original|shotFront.set|basket_kyra_original_form_front_set,3f000000,3f800000,42839811,41d5727c,4368999a,3eb73eab:3d2786c2:3f015b57:3e24a8c1,palm=427270a4:42654d36
SLOT|kyra_original|shotFront.release|basket_kyra_original_15,3f000000,3f7ee8d1,42d10000,4161999a,435a9ae1,-
SLOT|kyra_original|steal.back|basket_kyra_original_19,3f000000,3f66a401,42d10000,42dc7ae1,43334ccd,-
SLOT|kyra_original|steal.side|basket_kyra_original_20,3f000000,3f6a4357,43124ccd,42dc7ae1,43453581,-
SLOT|kyra_original|steal.front|basket_kyra_original_18,3f000000,3f656f54,42d10000,42dc7ae1,4330199a,-
SLOT|kyra_original|block.back|basket_kyra_original_highblock_back,3f36dc5d,3f7b15b5,435881aa,41ab0f27,436b199a,-
SLOT|kyra_original|block.side|basket_kyra_original_highblock_side,3f3ba5e3,3f7b851f,4328e6bc,41a570a4,43793333,-
SLOT|kyra_original|block.front|basket_kyra_original_highblock_front,3f16e2eb,3f7d4952,436c3347,419da9fc,4356199a,-
SLOT|kyra_original|rebound.back|basket_kyra_original_31,3f000000,3f791490,42d10000,42c06666,432c17cf,-
SLOT|kyra_original|rebound.side|basket_kyra_original_32,3f000000,3f791490,43124ccd,42c06666,43554ccd,-
SLOT|kyra_original|rebound.front|basket_kyra_original_30,3f000000,3f74ee39,42d10000,42c06666,4343cccd,-
SLOT|kyra_original|locomotion0.back|basket_kyra_original_05,3f000000,3f7edd05,43124ccd,42ea0000,43514d50,-
SLOT|kyra_original|locomotion0.side|basket_kyra_original_07,3f000000,3f7d7732,42d10000,42d2147b,433be831,-
SLOT|kyra_original|locomotion0.front|basket_kyra_original_03,3f000000,3f7edd05,42d10000,42ea0000,43514d50,-
SLOT|kyra_original|locomotion1.back|basket_kyra_original_06,3f000000,3f800000,42d10000,42d2147b,433be831,-
SLOT|kyra_original|locomotion1.side|basket_kyra_original_08,3f000000,3f7d7732,43124ccd,42d2147b,433be831,-
SLOT|kyra_original|locomotion1.front|basket_kyra_original_04,3f000000,3f800000,42d10000,42ea0000,43514d50,-
DUNK|kyra_original|0|FRONT|3f51eb85|3f800000|00000000|00000000|false|basket_kyra_original_21,3f000000,3f800000,42d10000,414b851f,43578000,-
DUNK|kyra_original|1|BACK|3f51eb85|3f800000|00000000|00000000|false|basket_kyra_original_22,3f000000,3f800000,42d10000,414b851f,43453581,-
DUNK|kyra_original|2|SIDE|3f51eb85|3f800000|00000000|00000000|false|basket_kyra_original_23,3f000000,3f800000,43124ccd,414b851f,43453581,-
SLOT|kyra_original|winner|basket_kyra_original_33,3f000000,3f7a771d,42d10000,42c06666,43374ccd,-
SLOT|kyra_original|loser|basket_kyra_original_34,3f000000,3f7bd902,42d10000,42c06666,433e0000,-
SLOT|kyra_original|spectator|basket_kyra_original_35,3f000000,3f7a771d,43124ccd,42c06666,43420000,-
DRIBBLE|kyra_original|BACK|-
DRIBBLE|kyra_original|SIDE|-
DRIBBLE|kyra_original|FRONT|-
PREVIEW|kyra_original|basket_kyra_original_00
SET|flare|flare|43b00000|43480000|10|2
SLOT|flare|idleBack|flare_back_standing,3f000000,3f800000,4342999a,434c4ccd,-,-
SLOT|flare|idleFront|flare_front_defense,3f000000,3f800000,437f3333,432f4ccd,43460000,-
SLOT|flare|idleSide|basket_flare_02,3f000000,3f800000,426ccccd,43074ccd,43480000,-
SLOT|flare|shotBack.low|flare_shot_back_low,3f000000,3f800000,4304b333,43024ccd,43350000,-
SLOT|flare|shotBack.mid|flare_shot_back_mid,3f000000,3f800000,42f10000,425b999a,43350000,-
SLOT|flare|shotBack.set|basket_flare_form_back_set,3f000000,3f800000,42d8e858,41852de0,43720000,3ef4bc6a:3d21cac1:3f3844d0:3e0f27bb,palm=42e4a0de:422f4a8c
SLOT|flare|shotBack.release|flare_back_after_throw,3f000000,3f800000,-,-,43698000,-
SLOT|flare|shotSide.low|flare_shot_side_low,3f000000,3f800000,4342cccd,43156666,43520000,-
SLOT|flare|shotSide.mid|flare_shot_side_mid,3f000000,3f800000,4327e666,42b80000,434d0000,-
SLOT|flare|shotSide.set|basket_flare_form_side_set,3f000000,3f800000,433b170a,41a54bfb,4357cccd,3f43a29c:3d3da512:3f7c5d64:3e1119ce,palm=433b994b:42473525
SLOT|flare|shotSide.release|basket_flare_17,3f000000,3f800000,42bd0a3e,410c8f5c,43610000,-
SLOT|flare|shotFront.low|flare_shot_front_low,3f000000,3f800000,4309b333,43144ccd,43350000,-
SLOT|flare|shotFront.mid|flare_shot_front_mid,3f000000,3f800000,42f96666,4296cccd,43540000,-
SLOT|flare|shotFront.set|basket_flare_form_front_set,3f000000,3f800000,42af1374,41914432,435f3333,3eb33333:3d1eecc0:3f0126e9:3e083127,palm=429e0c4a:42345b08
SLOT|flare|shotFront.release|basket_flare_15,3f000000,3f800000,42368f5c,4113d70a,43610000,-
SLOT|flare|steal.back|flare_steal_back,3f000000,3f800000,-,-,43320000,-
SLOT|flare|steal.side|flare_steal_side,3f000000,3f800000,-,-,43190000,-
SLOT|flare|steal.front|flare_steal_front,3f000000,3f800000,-,-,43160000,-
SLOT|flare|block.back|flare_block_back,3f000000,3f800000,43334ccd,41e40000,43780000,-
SLOT|flare|block.side|flare_block_side,3f000000,3f800000,4347199a,41d73333,43808000,-
SLOT|flare|block.front|flare_block_front,3f000000,3f800000,43558000,41db3333,435d0000,-
SLOT|flare|rebound.back|flare_rebound_back,3f000000,3f800000,-,-,4372999a,-
SLOT|flare|rebound.side|flare_rebound_side,3f000000,3f800000,-,-,43818000,-
SLOT|flare|rebound.front|flare_rebound_front,3f000000,3f800000,-,-,438b8000,-
SLOT|flare|locomotion0.back|basket_flare_05,3f000000,3f800000,42b90000,4306c000,43480000,-
SLOT|flare|locomotion0.side|basket_flare_07,3f000000,3f800000,431fd70a,43002667,432e0000,-
SLOT|flare|locomotion0.front|basket_flare_03,3f000000,3f800000,42beeb85,43086667,43480000,-
SLOT|flare|locomotion1.back|basket_flare_06,3f000000,3f800000,42bbf5c3,43014000,43480000,-
SLOT|flare|locomotion1.side|basket_flare_08,3f000000,3f800000,4325051f,42facccd,432d0000,-
SLOT|flare|locomotion1.front|basket_flare_04,3f000000,3f800000,42c06667,43086667,43480000,-
DUNK|flare|0|BACK|3f70a3d7|3f99999a|40c00000|00000000|false|flare_dunk_back_one_hand,3f000000,3f800000,4399999a,41da6666,43660000,-
DUNK|flare|1|BACK|3f570a3d|3f866666|41900000|40000000|true|flare_dunk_back_two_hand_power,3f000000,3f800000,43464ccd,41f0cccd,43680000,-
DUNK|flare|2|BACK|3f428f5c|3f6b851f|41a00000|40800000|true|flare_dunk_back_two_hand_hang,3f000000,3f800000,4386999a,41c0cccd,436a0000,-
DUNK|flare|3|FRONT|3f570a3d|3f866666|40a00000|00000000|false|flare_dunk_front_two_hand_power,3f000000,3f800000,43370000,41fa6666,43660000,-
DUNK|flare|4|FRONT|3f400000|3f6b851f|41600000|40800000|true|flare_dunk_front_two_hand_hang,3f000000,3f800000,43220000,41c66666,436a0000,-
DUNK|flare|5|FRONT|3f75c28f|3f970a3d|40c00000|40000000|false|flare_dunk_front_statue,3f000000,3f800000,43a77333,42073333,43680000,-
DUNK|flare|6|SIDE|3f3851ec|3f6147ae|41900000|41400000|true|flare_dunk_side_two_hand_gather,3f000000,3f800000,43a4f333,4236cccd,43620000,-
DUNK|flare|7|SIDE|3f4ccccd|3f666666|41b00000|41700000|true|flare_dunk_side_reverse_gather,3f000000,3f800000,4391a666,4285999a,43640000,-
DUNK|flare|8|SIDE|3f5c28f6|3f866666|41980000|41500000|true|flare_dunk_side_two_hand_hang,3f000000,3f800000,43800ccd,42086666,43680000,-
DUNK|flare|9|SIDE|3f7ae148|3f9c28f6|40e00000|40800000|false|flare_dunk_side_statue,3f000000,3f800000,43b0599a,42426666,43680000,-
SLOT|flare|winner|flare_front_celebrate,3f000000,3f800000,-,-,43200000,-
SLOT|flare|loser|flare_front_sitting_sad,3f000000,3f800000,-,-,430bb333,-
SLOT|flare|spectator|flare_front_sitting,3f000000,3f800000,-,-,430b199a,-
DRIBBLE|flare|BACK|-
DRIBBLE|flare|SIDE|-
DRIBBLE|flare|FRONT|-
PREVIEW|flare|flare_front_defense
SET|ace_23|ace_23|43700000|43480000|3|2
SLOT|ace_23|idleBack|basket_ace_23_01,3f000000,3f800000,42cf3333,430f0000,43480000,-
SLOT|ace_23|idleFront|basket_ace_23_00,3f000000,3f800000,42e270a4,430e7333,43480000,-
SLOT|ace_23|idleSide|basket_ace_23_02,3f000000,3f800000,4263eb85,430f8ccd,43570000,-
SLOT|ace_23|shotBack.low|basket_ace_23_10,3f000000,3f800000,42a951eb,4301570a,43310000,-
SLOT|ace_23|shotBack.mid|basket_ace_23_extra_01,3f000000,3f800000,42e70000,43073333,434d0000,-
SLOT|ace_23|shotBack.set|basket_ace_23_form_back_set,3f000000,3f800000,42f6308a,41ef27bc,4361b333,3efd3c36:3d78a090:3f513405:3e3a786c,palm=4302fb30:4273dc5e
SLOT|ace_23|shotBack.release|basket_ace_23_16,3f000000,3f800000,42acb852,410dae15,43610000,-
SLOT|ace_23|shotSide.low|basket_ace_23_11,3f000000,3f800000,42db1eb8,42ce1999,43310000,-
SLOT|ace_23|shotSide.mid|basket_ace_23_extra_02,3f000000,3f800000,42bc0000,430a6666,434d0000,-
SLOT|ace_23|shotSide.set|basket_ace_23_form_side_set,3f000000,3f800000,42e9d289,420484b6,43700000,3f0db8bb:3df5f6fd:3f449518:3e2ab368,palm=42da9168:4283367a
SLOT|ace_23|shotSide.release|basket_ace_23_17,3f000000,3f800000,42a5eb85,4116a3d7,43610000,-
SLOT|ace_23|shotFront.low|basket_ace_23_09,3f000000,3f800000,42ae6b85,4300c28f,43310000,-
SLOT|ace_23|shotFront.mid|basket_ace_23_extra_00,3f000000,3f800000,42e40000,4307999a,434d0000,-
SLOT|ace_23|shotFront.set|basket_ace_23_form_front_set,3f000000,3f800000,42936113,4200f0a4,4367999a,-,palm=4290c0d2:428268f6
SLOT|ace_23|shotFront.release|basket_ace_23_15,3f000000,3f800000,420f5c29,410ae148,43460000,-
SLOT|ace_23|steal.back|basket_ace_23_19,3f000000,3f800000,4315999a,40e23d71,43280000,-
SLOT|ace_23|steal.side|basket_ace_23_20,3f000000,3f800000,43123333,40e23d71,43280000,-
SLOT|ace_23|steal.front|basket_ace_23_18,3f000000,3f800000,4306a3d7,40e23d71,431bb333,-
SLOT|ace_23|block.back|basket_ace_23_highblock_back,3f1978d5,3f7e76c9,4388a7e3,41c7fcb9,4384cccd,-
SLOT|ace_23|block.side|basket_ace_23_highblock_side,3ed295ea,3f7e48e9,4374998d,41bf28f6,43726666,-
SLOT|ace_23|block.front|basket_ace_23_highblock_front,3f1ab9f5,3f7e5604,4381b2b7,41c4bc6a,4379e666,-
SLOT|ace_23|rebound.back|basket_ace_23_extra_07,3f000000,3f800000,42dc0000,4159999a,43560000,-
SLOT|ace_23|rebound.side|basket_ace_23_extra_08,3f000000,3f800000,42d2199a,415f5c29,43550000,-
SLOT|ace_23|rebound.front|basket_ace_23_extra_06,3f000000,3f800000,42e2999a,4159999a,436d0000,-
SLOT|ace_23|locomotion0.back|basket_ace_23_05,3f000000,3f800000,42ba7ae1,4310199a,43480000,-
SLOT|ace_23|locomotion0.side|basket_ace_23_07,3f000000,3f800000,42fb999a,42fd0000,43480000,-
SLOT|ace_23|locomotion0.front|basket_ace_23_03,3f000000,3f800000,42b3147b,4310a667,43480000,-
SLOT|ace_23|locomotion1.back|basket_ace_23_06,3f000000,3f800000,42b01eb8,4301cccd,43480000,-
SLOT|ace_23|locomotion1.side|basket_ace_23_08,3f000000,3f800000,4306ae15,42fbe667,43480000,-
SLOT|ace_23|locomotion1.front|basket_ace_23_04,3f000000,3f800000,42b01eb8,4310a667,43480000,-
DUNK|ace_23|0|FRONT|3f51eb85|3f800000|00000000|00000000|false|basket_ace_23_21,3f000000,3f800000,42333333,410b70a4,43570000,-
DUNK|ace_23|1|BACK|3f51eb85|3f800000|00000000|00000000|false|basket_ace_23_22,3f000000,3f800000,42c53333,410f5c29,43570000,-
DUNK|ace_23|2|SIDE|3f51eb85|3f800000|00000000|00000000|false|basket_ace_23_23,3f000000,3f800000,42d0147b,4109c28f,43570000,-
SLOT|ace_23|winner|basket_ace_23_extra_09,3f000000,3f800000,42e18000,415851ec,43570000,-
SLOT|ace_23|loser|basket_ace_23_extra_10,3f000000,3f800000,42ca6666,4155c28f,43480000,-
SLOT|ace_23|spectator|basket_ace_23_extra_11,3f000000,3f800000,42c7199a,41566666,43480000,-
DRIBBLE|ace_23|BACK|-
DRIBBLE|ace_23|SIDE|-
DRIBBLE|ace_23|FRONT|-
PREVIEW|ace_23|basket_ace_23_00
SET|buddy_23|buddy_23|43700000|43480000|3|2
SLOT|buddy_23|idleBack|basket_buddy_23_01,3f000000,3f800000,42cdb852,4307d99a,43480000,-
SLOT|buddy_23|idleFront|basket_buddy_23_00,3f000000,3f800000,43053333,43074ccd,43480000,-
SLOT|buddy_23|idleSide|basket_buddy_23_02,3f000000,3f800000,43053333,43086667,43480000,-
SLOT|buddy_23|shotBack.low|basket_buddy_23_10,3f000000,3f800000,42a951eb,4303147b,43310000,-
SLOT|buddy_23|shotBack.mid|basket_buddy_23_extra_01,3f000000,3f800000,42cf0000,42fa6666,435bb333,-
SLOT|buddy_23|shotBack.set|basket_buddy_23_form_back_set,3f000000,3f800000,430a0a3d,41ce3405,43713333,3f0ccccd:3d62eb1c:3f547ae1:3e248e8a,palm=4313947b:425c5aba
SLOT|buddy_23|shotBack.release|basket_buddy_23_16,3f000000,3f800000,42e06667,4108a3d7,43610000,-
SLOT|buddy_23|shotSide.low|basket_buddy_23_11,3f000000,3f800000,42f25c29,42cfe666,43430000,-
SLOT|buddy_23|shotSide.mid|basket_buddy_23_extra_02,3f000000,3f800000,42cb0000,42fccccd,434d0000,-
SLOT|buddy_23|shotSide.set|basket_buddy_23_form_side_set,3f000000,3f800000,434e5930,41f2f319,4358e666,3f2ca57a:3da0f909:3f623a2a:3e318fc5,palm=434be5bc:427aeb85
SLOT|buddy_23|shotSide.release|basket_buddy_23_17,3f000000,3f800000,42d83d71,410d1eb8,43610000,-
SLOT|buddy_23|shotFront.low|basket_buddy_23_09,3f000000,3f800000,42ab5c29,4301570a,43310000,-
SLOT|buddy_23|shotFront.mid|basket_buddy_23_extra_00,3f000000,3f800000,42d50000,42fb3333,436be666,-
SLOT|buddy_23|shotFront.set|basket_buddy_23_form_front_set,3f000000,3f800000,428ee090,421dbf49,4385d99a,-,palm=42888e22:4291844d
SLOT|buddy_23|shotFront.release|basket_buddy_23_15,3f000000,3f800000,421deb85,4108a3d7,43610000,-
SLOT|buddy_23|steal.back|basket_buddy_23_19,3f000000,3f800000,431e70a4,40e11eb8,43280000,-
SLOT|buddy_23|steal.side|basket_buddy_23_20,3f000000,3f800000,4325eb85,40dee148,43280000,-
SLOT|buddy_23|steal.front|basket_buddy_23_18,3f000000,3f800000,4310d70a,40e35c29,43280000,-
SLOT|buddy_23|block.back|basket_buddy_23_highblock_back,3f0eecc0,3f7e83e4,43925a7f,41ce6c23,438a7333,-
SLOT|buddy_23|block.side|basket_buddy_23_highblock_side,3ee9930c,3f7de69b,43630189,41c3f0a4,438a8ccd,-
SLOT|buddy_23|block.front|basket_buddy_23_highblock_front,3f1c01a3,3f7e075f,439b181e,41d7126f,4394c000,-
SLOT|buddy_23|rebound.back|basket_buddy_23_extra_07,3f000000,3f800000,42d8b333,41547ae1,436d0000,-
SLOT|buddy_23|rebound.side|basket_buddy_23_extra_08,3f000000,3f800000,42ca6666,4153d70a,437ce666,-
SLOT|buddy_23|rebound.front|basket_buddy_23_extra_06,3f000000,3f800000,42cc999a,4153d70a,436d0000,-
SLOT|buddy_23|locomotion0.back|basket_buddy_23_05,3f000000,3f800000,42cc3d71,430a0ccd,43480000,-
SLOT|buddy_23|locomotion0.side|basket_buddy_23_07,3f000000,3f800000,4313428f,42f66667,43340000,-
SLOT|buddy_23|locomotion0.front|basket_buddy_23_03,3f000000,3f800000,42d0ae15,4305a667,43480000,-
SLOT|buddy_23|locomotion1.back|basket_buddy_23_06,3f000000,3f800000,42c947ae,42ff3334,43480000,-
SLOT|buddy_23|locomotion1.side|basket_buddy_23_08,3f000000,3f800000,4311c7ae,42f54ccd,43340000,-
SLOT|buddy_23|locomotion1.front|basket_buddy_23_04,3f000000,3f800000,42d0ae15,43074ccd,43480000,-
DUNK|buddy_23|0|FRONT|3f51eb85|3f800000|00000000|00000000|false|basket_buddy_23_21,3f000000,3f800000,421deb85,4105d70a,436c4ccd,-
DUNK|buddy_23|1|BACK|3f51eb85|3f800000|00000000|00000000|false|basket_buddy_23_22,3f000000,3f800000,42d6e148,41027ae1,43570000,-
DUNK|buddy_23|2|SIDE|3f51eb85|3f800000|00000000|00000000|false|basket_buddy_23_23,3f000000,3f800000,42e88f5c,4103999a,43570000,-
SLOT|buddy_23|winner|basket_buddy_23_extra_09,3f000000,3f800000,42e4cccd,4149999a,43686666,-
SLOT|buddy_23|loser|basket_buddy_23_extra_10,3f000000,3f800000,42e06666,414a3d71,4364e666,-
SLOT|buddy_23|spectator|basket_buddy_23_extra_11,3f000000,3f800000,42d7999a,414b851f,436b999a,-
DRIBBLE|buddy_23|BACK|-
DRIBBLE|buddy_23|SIDE|-
DRIBBLE|buddy_23|FRONT|-
PREVIEW|buddy_23|basket_buddy_23_00
NOSET|<null>|true|false|-
NOSET|minik|true|false|-
NOSET||true|false|-
NOSET|Bob|true|false|-
NOSET|kyra_originalx|true|false|-
NOSET|character_preview_bob|true|false|-
PLAYABLE|woman_dark,nova,coach_67,zephyr,flare,kyra_original,bob,rooza,unicorn_32,kyra,ace_23,buddy_23
DIAGS|woman_dark|true|false|false
DIAG|woman_dark|front.idle|basket_woman_dark_diag_front_idle,3f000000,3f800000,42e5f1aa,4330e831,43403333,-
DIAG|woman_dark|front.run0|basket_woman_dark_diag_front_run1,3f000000,3f800000,43696041,4308970a,4321999a,-
DIAG|woman_dark|front.run1|basket_woman_dark_diag_front_run2,3f000000,3f800000,4358f1aa,42eefdf3,431fb333,-
DIAG|woman_dark|front.shot.low|basket_woman_dark_diag_front_low,3f000000,3f800000,42c25b8c,4314d6a2,43340000,3f1ad42c:3ede83e4:3f79ce07:3f0d6388
DIAG|woman_dark|front.shot.mid|basket_woman_dark_diag_front_low,3f000000,3f800000,42c25b8c,4314d6a2,43340000,3f1ad42c:3ede83e4:3f79ce07:3f0d6388
DIAG|woman_dark|front.shot.set|basket_woman_dark_diag_front_set,3f000000,3f800000,42c9425b,419cf837,43438000,3f128f5c:3d81a36e:3f69ba5e:3e1a36e3,palm=42c1dcc7:4240d35a
DIAG|woman_dark|front.shot.release|basket_woman_dark_diag_front_release,3f000000,3f800000,425271aa,4122b852,4347999a,-
DIAG|woman_dark|back.idle|basket_woman_dark_diag_back_idle,3f000000,3f800000,4302f7cf,43325063,4347999a,-
DIAG|woman_dark|back.run0|basket_woman_dark_diag_back_run1,3f000000,3f800000,4358170b,437208b4,4328b333,-
DIAG|woman_dark|back.run1|basket_woman_dark_diag_back_run2,3f000000,3f800000,433dec8b,437b8084,43310000,-
DIAG|woman_dark|back.shot.low|basket_woman_dark_diag_back_low,3f000000,3f800000,432590e5,430469ad,432b3333,3f3f559b:3eb2e48f:3f800000:3f00d1b7
DIAG|woman_dark|back.shot.mid|basket_woman_dark_diag_back_low,3f000000,3f800000,432590e5,430469ad,432b3333,3f3f559b:3eb2e48f:3f800000:3f00d1b7
DIAG|woman_dark|back.shot.set|basket_woman_dark_diag_back_set,3f000000,3f800000,430dbaa0,41bc28f6,43458000,3f2bac71:3d1e83e4:3f727525:3e27a0f9,palm=430e8b85:42563bcd
DIAG|woman_dark|back.shot.release|basket_woman_dark_diag_back_release,3f000000,3f800000,430dfe35,4122b852,43473333,-
DIAGS|nova|true|false|false
DIAG|nova|front.idle|basket_nova_diag_front_idle,3f000000,3f800000,42ec978d,433354bc,4347199a,-
DIAG|nova|front.run0|basket_nova_diag_front_run1,3f000000,3f800000,43312f1b,42f0a3d6,432f0000,-
DIAG|nova|front.run1|basket_nova_diag_front_run2,3f000000,3f800000,42ceab02,4324f4bc,4332999a,-
DIAG|nova|front.shot.low|basket_nova_diag_front_low,3f000000,3f800000,42fbc9ef,43198419,4333999a,3f18adac:3ed49518:3f6d7dbf:3f095183
DIAG|nova|front.shot.mid|basket_nova_diag_front_low,3f000000,3f800000,42fbc9ef,43198419,4333999a,3f18adac:3ed49518:3f6d7dbf:3f095183
DIAG|nova|front.shot.set|basket_nova_diag_front_set,3f000000,3f800000,41cd182b,41a651eb,434de666,3e000000:3d80d1b7:3ef24745:3e182a99,palm=41ded5cf:42478000
DIAG|nova|front.shot.release|basket_nova_diag_front_release,3f000000,3f800000,42d8be28,4127851e,434d3333,-
DIAG|nova|back.idle|basket_nova_diag_back_idle,3f000000,3f800000,42e2cccd,4336d127,4343e666,-
DIAG|nova|back.run0|basket_nova_diag_back_run1,3f000000,3f800000,431e7c6a,43397df4,433a199a,-
DIAG|nova|back.run1|basket_nova_diag_back_run2,3f000000,3f800000,430df333,434b9db2,43458000,-
DIAG|nova|back.shot.low|basket_nova_diag_back_low,3f000000,3f800000,43357ae1,4303cf01,433a4ccd,3f3ec56d:3ed1f8a1:3f7d8adb:3f013405
DIAG|nova|back.shot.mid|basket_nova_diag_back_low,3f000000,3f800000,43357ae1,4303cf01,433a4ccd,3f3ec56d:3ed1f8a1:3f7d8adb:3f013405
DIAG|nova|back.shot.set|basket_nova_diag_back_set,3f000000,3f800000,4302de50,41907c85,4343199a,3f2f9724:3d5e00d2:3f74816f:3e141206,palm=4303f5dd:42396388
DIAG|nova|back.shot.release|basket_nova_diag_back_release,3f000000,3f800000,43275b8c,412428f6,4349199a,-
DIAGS|coach_67|true|true|true
DIAG|coach_67|front.idle|basket_coach_67_diag_front_idle,3f000000,3f800000,4316624e,435a6042,43463333,-
DIAG|coach_67|front.run0|basket_coach_67_diag_front_run1,3f000000,3f800000,43614c4a,42f672b0,432be666,-
DIAG|coach_67|front.run1|basket_coach_67_diag_front_run2,3f000000,3f800000,433e51eb,43044ccd,432d199a,-
DIAG|coach_67|front.shot.low|basket_coach_67_diag_front_low,3f000000,3f800000,42f8cb43,43425048,4337cccd,3f016873:3f0aacda:3f5cd35b:3f3a43fe
DIAG|coach_67|front.shot.mid|basket_coach_67_diag_front_low,3f000000,3f800000,42f8cb43,43425048,4337cccd,3f016873:3f0aacda:3f5cd35b:3f3a43fe
DIAG|coach_67|front.shot.set|basket_coach_67_diag_front_set,3f000000,3f800000,42f12f84,41c0f5c2,4344cccd,3f17b4a2:3dc39581:3f69e1b1:3e2b367a,palm=42e9ab36:4258f22d
DIAG|coach_67|front.shot.release|basket_coach_67_diag_front_release,3f000000,3f800000,42da37cf,41223d70,4346e666,-
DIAG|coach_67|back.idle|basket_coach_67_diag_back_idle,3f000000,3f800000,43318f5c,4350b47b,43454ccd,-
DIAG|coach_67|back.run0|basket_coach_67_diag_back_run1,3f000000,3f800000,43675604,42e33333,4327199a,-
DIAG|coach_67|back.run1|basket_coach_67_diag_back_run2,3f000000,3f800000,43027021,42ed6c8c,43274ccd,-
DIAG|coach_67|back.shot.low|basket_coach_67_diag_back_low,3f000000,3f800000,434345a2,431d7d84,433b999a,3f46fd22:3ee24dd3:3f800000:3f12de01
DIAG|coach_67|back.shot.mid|basket_coach_67_diag_back_low,3f000000,3f800000,434345a2,431d7d84,433b999a,3f46fd22:3ee24dd3:3f800000:3f12de01
DIAG|coach_67|back.shot.set|basket_coach_67_diag_back_set,3f000000,3f800000,43381461,41c6339c,4343cccd,3f3c5d64:3d8d844d:3f78c155:3e2f4f0e,palm=4339292a:425d60df
DIAG|coach_67|back.shot.release|basket_coach_67_diag_back_release,3f000000,3f800000,431b8adb,411f5c29,43430000,-
DIAG|coach_67|frontLeft.idle|basket_coach_67_diag_front_left_idle,3f000000,3f800000,43106666,4361722d,4346b333,-
DIAG|coach_67|frontLeft.run0|basket_coach_67_diag_front_left_run1,3f000000,3f800000,435f8625,431c2b43,432c999a,-
DIAG|coach_67|frontLeft.run1|basket_coach_67_diag_front_left_run2,3f000000,3f800000,436551ec,435e2290,432d6666,-
DIAG|coach_67|frontLeft.shot.low|basket_coach_67_diag_front_left_low,3f000000,3f800000,4267b4a2,4342bfa4,4337e666,3e0aa64c:3f0a36e3:3ef2b021:3f38d4fe
DIAG|coach_67|frontLeft.shot.mid|basket_coach_67_diag_front_left_low,3f000000,3f800000,4267b4a2,4342bfa4,4337e666,3e0aa64c:3f0a36e3:3ef2b021:3f38d4fe
DIAG|coach_67|frontLeft.shot.set|basket_coach_67_diag_front_left_set,3f000000,3f800000,42241db2,41c3a3d7,43450000,3daca57a:3dc9ba5e:3ec0b780:3e2e2eb2,palm=42336c8b:425a8dd3
DIAG|coach_67|frontLeft.shot.release|basket_coach_67_diag_front_left_release,3f000000,3f800000,429f4bc7,4122b852,43473333,-
DIAG|coach_67|backLeft.idle|basket_coach_67_diag_back_left_idle,3f000000,3f800000,4316a8f6,434da1ca,4345b333,-
DIAG|coach_67|backLeft.run0|basket_coach_67_diag_back_left_run1,3f000000,3f800000,4352de35,43167ae1,4327999a,-
DIAG|coach_67|backLeft.run1|basket_coach_67_diag_back_left_run2,3f000000,3f800000,43035cac,42eb68f5,43276666,-
DIAG|coach_67|backLeft.shot.low|basket_coach_67_diag_back_left_low,3f000000,3f800000,41c6339c,431d9168,433c8000,3b96bb99:3edb2fec:3e6d0e56:3f119ce0
DIAG|coach_67|backLeft.shot.mid|basket_coach_67_diag_back_left_low,3f000000,3f800000,41c6339c,431d9168,433c8000,3b96bb99:3edb2fec:3e6d0e56:3f119ce0
DIAG|coach_67|backLeft.shot.set|basket_coach_67_diag_back_left_set,3f000000,3f800000,41e879a7,41c8aacd,43443333,3d037b4a:3d690ff9:3e8a8c15:3e2ecbfb,palm=41e0cd36:425f1cac
DIAG|coach_67|backLeft.shot.release|basket_coach_67_diag_back_left_release,3f000000,3f800000,4246dbf4,411f5c29,43436666,-
DIAGS|zephyr|true|false|false
DIAG|zephyr|front.idle|basket_zephyr_diag_front_idle,3f000000,3f800000,43154ac1,434d1d2f,4349999a,-
DIAG|zephyr|front.run0|basket_zephyr_diag_front_run1,3f000000,3f800000,4321f3b6,4303f333,433f0000,-
DIAG|zephyr|front.run1|basket_zephyr_diag_front_run2,3f000000,3f800000,43155ba6,4305370a,433d0000,-
DIAG|zephyr|front.shot.low|basket_zephyr_diag_front_low,3f000000,3f800000,42f488ce,4331caa7,432f3333,3f074539:3eec8b44:3f5e8a72:3f1df3b6
DIAG|zephyr|front.shot.mid|basket_zephyr_diag_front_low,3f000000,3f800000,42f488ce,4331caa7,432f3333,3f074539:3eec8b44:3f5e8a72:3f1df3b6
DIAG|zephyr|front.shot.set|basket_zephyr_wings_dset_front,3ef9b3d0,3f7e69ad,43c5847e,42ce923b,438ac000,3ef8fc50:3e526e98:3f0e147b:3e8f34d7,palm=43c32890:43053262
DIAG|zephyr|front.shot.release|basket_zephyr_wings_drel_front,3f0b295f,3f7e703b,439366cf,42c3fdbf,4394e666,-
DIAG|zephyr|front.dribble|basket_zephyr_diag_front_dribble,3f000000,3f800000,43337d70,4338b3b6,4344999a,-
DIAG|zephyr|back.idle|basket_zephyr_diag_back_idle,3f000000,3f800000,42f84ccd,43486979,43490000,-
DIAG|zephyr|back.run0|basket_zephyr_diag_back_run1,3f000000,3f800000,4322428f,42f9a9fb,43438000,-
DIAG|zephyr|back.run1|basket_zephyr_diag_back_run2,3f000000,3f800000,431947ae,43253d71,43483333,-
DIAG|zephyr|back.shot.low|basket_zephyr_diag_back_low,3f000000,3f800000,4329ad5d,4311dec6,4333cccd,3f3c154d:3ecc2268:3f800000:3f0fe5c9
DIAG|zephyr|back.shot.mid|basket_zephyr_diag_back_low,3f000000,3f800000,4329ad5d,4311dec6,4333cccd,3f3c154d:3ecc2268:3f800000:3f0fe5c9
DIAG|zephyr|back.shot.set|basket_zephyr_wings_dset_back,3ef013a9,3f7dbf48,43bfe3b7,42955db2,43826666,3f035a86:3e181062:3f144d01:3e71f8a1,palm=43be76fa:42d1d6bb
DIAG|zephyr|back.shot.release|basket_zephyr_wings_drel_back,3ef71759,3f7e1b09,43a0c2e7,41603540,435e3333,-
DIAG|zephyr|back.dribble|basket_zephyr_diag_back_dribble,3f000000,3f800000,4343d70a,43150000,433fcccd,-
DIAGS|flare|true|false|false
DIAG|flare|front.idle|basket_flare_diag_front_idle,3f000000,3f800000,42dccccd,433af5c2,43410000,-
DIAG|flare|front.run0|basket_flare_diag_front_run1,3f000000,3f800000,43622e98,42e5e560,431be666,-
DIAG|flare|front.run1|basket_flare_diag_front_run2,3f000000,3f800000,433e9062,42d60831,4318cccd,-
DIAG|flare|front.shot.low|basket_flare_diag_front_low,3f000000,3f800000,4301deb8,4314df90,4320cccd,3eefdf3b:3edde69b:3f350b0f:3f172474
DIAG|flare|front.shot.mid|basket_flare_diag_front_low,3f000000,3f800000,4301deb8,4314df90,4320cccd,3eefdf3b:3edde69b:3f350b0f:3f172474
DIAG|flare|front.shot.set|basket_flare_diag_front_set,3f000000,3f800000,42ead94a,41c15b23,4354cccd,3f077319:3d45d639:3f594af5:3e11eb85,palm=42e6e48e:4259e114
DIAG|flare|front.shot.release|basket_flare_diag_front_release,3f000000,3f800000,41cd61e5,4138cccd,43626666,-
DIAG|flare|back.idle|basket_flare_diag_back_idle,3f000000,3f800000,4326ddb2,434191aa,43476666,-
DIAG|flare|back.run0|basket_flare_diag_back_run1,3f000000,3f800000,43320083,42ec7b64,433ab333,-
DIAG|flare|back.run1|basket_flare_diag_back_run2,3f000000,3f800000,432ba042,431051ec,433c6666,-
DIAG|flare|back.shot.low|basket_flare_diag_back_low,3f000000,3f800000,4337ae14,4320f8e2,43314ccd,3f300000:3ecaf4f1:3f736e2f:3f12d773
DIAG|flare|back.shot.mid|basket_flare_diag_back_low,3f000000,3f800000,4337ae14,4320f8e2,43314ccd,3f300000:3ecaf4f1:3f736e2f:3f12d773
DIAG|flare|back.shot.set|basket_flare_diag_back_set,3f000000,3f800000,43274f0e,419688ce,434a8000,3f4d566d:3dd04817:3f755326:3e11d14e,palm=43254fdf:423cecc0
DIAG|flare|back.shot.release|basket_flare_diag_back_release,3f000000,3f800000,433964dd,4133851e,435be666,-
DIAGS|bob|true|false|false
DIAG|bob|front.idle|basket_bob_diag_front_idle,3f000000,3f800000,42e4b852,433ff540,43300000,-
DIAG|bob|front.run0|basket_bob_diag_front_run1,3f000000,3f800000,4344f7ce,42d2a5e4,431de666,-
DIAG|bob|front.run1|basket_bob_diag_front_run2,3f000000,3f800000,43333333,42bb9c29,43170000,-
DIAG|bob|front.shot.low|basket_bob_diag_front_low,3f000000,3f800000,42c1a6b5,431394fe,431f0000,3ef8e219:3ef6872b:3f5e3bcd:3f24f766
DIAG|bob|front.shot.mid|basket_bob_diag_front_low,3f000000,3f800000,42c1a6b5,431394fe,431f0000,3ef8e219:3ef6872b:3f5e3bcd:3f24f766
DIAG|bob|front.shot.set|basket_bob_diag_front_set,3f000000,3f800000,42dfdd98,41ae56d6,4330cccd,3f15e354:3d87fcb9:3f6a1cac:3e34538f,palm=42daa306:424d0a8d
DIAG|bob|front.shot.release|basket_bob_diag_front_release,3f000000,3f800000,41f3fec6,411fd70a,43443333,-
DIAG|bob|back.idle|basket_bob_diag_back_idle,3f000000,3f800000,42fff0a4,4342f2b0,43300000,-
DIAG|bob|back.run0|basket_bob_diag_back_run1,3f000000,3f800000,43379cac,42d71062,4319b333,-
DIAG|bob|back.run1|basket_bob_diag_back_run2,3f000000,3f800000,4329a24e,43367062,4319b333,-
DIAG|bob|back.shot.low|basket_bob_diag_back_low,3f000000,3f800000,4302e64c,42f96c8b,430c199a,3f32de01:3edfbe77:3f7cb924:3f1e1b09
DIAG|bob|back.shot.mid|basket_bob_diag_back_low,3f000000,3f800000,4302e64c,42f96c8b,430c199a,3f32de01:3edfbe77:3f7cb924:3f1e1b09
DIAG|bob|back.shot.set|basket_bob_diag_back_set,3f000000,3f800000,43141d22,41d4c8b5,4348999a,3f2b22d1:3d8a0903:3f78ce70:3e3126e9,palm=43138234:4266a704
DIAG|bob|back.shot.release|basket_bob_diag_back_release,3f000000,3f800000,42ecacc0,412051eb,4344b333,-
DIAGS|rooza|true|true|true
DIAG|rooza|front.idle|basket_rooza_diag_front_idle,3f000000,3f800000,432c7ae1,4338f5c2,432a0000,-
DIAG|rooza|front.run0|basket_rooza_diag_front_run1,3f000000,3f800000,434ea3d7,4308cccd,43278000,-
DIAG|rooza|front.run1|basket_rooza_diag_front_run2,3f000000,3f800000,43451eb8,432b999a,43284ccd,-
DIAG|rooza|front.shot.low|basket_rooza_diag_front_low,3f000000,3f800000,430c8113,434b14c9,4328e666,3efb7e91:3f1faace:3f41b08a:3f4ef34d
DIAG|rooza|front.shot.mid|basket_rooza_diag_front_low,3f000000,3f800000,430c8113,434b14c9,4328e666,3efb7e91:3f1faace:3f41b08a:3f4ef34d
DIAG|rooza|front.shot.set|basket_rooza_diag_front_set,3f000000,3f800000,4304c000,4237621a,43283333,3f182a99:3e211340:3f666666:3e8b9f56,palm=43010ac0:42989c0e
DIAG|rooza|front.shot.release|basket_rooza_diag_front_release,3f000000,3f800000,42fd9ce0,4108cccd,4327999a,-
DIAG|rooza|back.idle|basket_rooza_diag_back_idle,3f000000,3f800000,43066666,433e6666,43480000,-
DIAG|rooza|back.run0|basket_rooza_diag_back_run1,3f000000,3f800000,43346666,43000f5c,43460000,-
DIAG|rooza|back.run1|basket_rooza_diag_back_run2,3f000000,3f800000,432aa3d7,43251eb8,434a3333,-
DIAG|rooza|back.shot.low|basket_rooza_diag_back_low,3f000000,3f800000,431cd732,432f0edf,4343999a,3f1a511a:3ee5119d:3f5e83e4:3f1cd35b
DIAG|rooza|back.shot.mid|basket_rooza_diag_back_low,3f000000,3f800000,431cd732,432f0edf,4343999a,3f1a511a:3ee5119d:3f5e83e4:3f1cd35b
DIAG|rooza|back.shot.set|basket_rooza_diag_back_set,3f000000,3f800000,432acfab,421576c8,43483333,3f316f00:3dc6dc5d:3f771de7:3e55cfab,palm=4328f916:4289e76d
DIAG|rooza|back.shot.release|basket_rooza_diag_back_release,3f000000,3f800000,4303f0a4,4124a3d7,4349b333,-
DIAG|rooza|frontLeft.idle|basket_rooza_diag_front_left_idle,3f000000,3f800000,431f0a3d,433ebd71,432a0000,-
DIAG|rooza|frontLeft.run0|basket_rooza_diag_front_left_run1,3f000000,3f800000,433851ec,4312e148,43298000,-
DIAG|rooza|frontLeft.run1|basket_rooza_diag_front_left_run2,3f000000,3f800000,431ff5c3,430b3333,432ab333,-
DIAG|rooza|frontLeft.shot.low|basket_rooza_diag_front_left_low,3f000000,3f800000,42aa5048,434b2ad4,4329199a,3e793dd9:3f1faace:3f0367a1:3f48b439
DIAG|rooza|frontLeft.shot.mid|basket_rooza_diag_front_left_low,3f000000,3f800000,42aa5048,434b2ad4,4329199a,3e793dd9:3f1faace:3f0367a1:3f48b439
DIAG|rooza|frontLeft.shot.set|basket_rooza_diag_front_left_set,3f000000,3f800000,426eee2f,42385e6a,4328cccd,3e23a29c:3e20902e:3ee2f838:3e8b295f,palm=427cf9db:4299420c
DIAG|rooza|frontLeft.shot.release|basket_rooza_diag_front_left_release,3f000000,3f800000,42bb648f,4109c28f,4328e666,-
DIAG|rooza|backLeft.idle|basket_rooza_diag_back_left_idle,3f000000,3f800000,4300a3d7,43453333,43480000,-
DIAG|rooza|backLeft.run0|basket_rooza_diag_back_left_run1,3f000000,3f800000,433b0000,431447ae,43460000,-
DIAG|rooza|backLeft.run1|basket_rooza_diag_back_left_run2,3f000000,3f800000,431b851f,4302b852,434a3333,-
DIAG|rooza|backLeft.shot.low|basket_rooza_diag_back_left_low,3f000000,3f800000,42653c9f,432f0edf,4343999a,3e0f9097:3ee5119d:3ecdc5d6:3f1cd35b
DIAG|rooza|backLeft.shot.mid|basket_rooza_diag_back_left_low,3f000000,3f800000,42653c9f,432f0edf,4343999a,3e0f9097:3ee5119d:3ecdc5d6:3f1cd35b
DIAG|rooza|backLeft.shot.set|basket_rooza_diag_back_left_set,3f000000,3f800000,41f80e57,421576c8,43483333,3d36ae7d:3dc6dc5d:3e9fb15b:3e55cfab,palm=42027df4:4289e76d
DIAG|rooza|backLeft.shot.release|basket_rooza_diag_back_left_release,3f000000,3f800000,42861eb8,4124a3d7,4349b333,-
DIAGS|unicorn_32|true|true|true
DIAG|unicorn_32|front.idle|basket_unicorn_32_diag_front_idle,3f000000,3f800000,4343a2d1,43672667,434b0000,-
DIAG|unicorn_32|front.run0|basket_unicorn_32_diag_front_run1,3f000000,3f800000,433c28f5,4335fae2,43460000,-
DIAG|unicorn_32|front.run1|basket_unicorn_32_diag_front_run2,3f000000,3f800000,43450f5c,43465c29,43490000,-
DIAG|unicorn_32|front.shot.low|basket_unicorn_32_diag_front_low,3f000000,3f800000,4304ef00,434b50a3,4347cccd,3ee8f5c3:3f11205c:3f3f6944:3f4068dc
DIAG|unicorn_32|front.shot.mid|basket_unicorn_32_diag_front_low,3f000000,3f800000,4304ef00,434b50a3,4347cccd,3ee8f5c3:3f11205c:3f3f6944:3f4068dc
DIAG|unicorn_32|front.shot.set|basket_unicorn_32_diag_front_set,3f000000,3f800000,42c263a3,422ddfa4,436c0000,-,palm=42b7451f:4298f0ff
DIAG|unicorn_32|front.shot.release|basket_unicorn_32_diag_front_release,3f000000,3f800000,42f8cb29,412ccccd,43540000,-
DIAG|unicorn_32|back.idle|basket_unicorn_32_diag_back_idle,3f000000,3f800000,43471b23,435d570a,43520000,-
DIAG|unicorn_32|back.run0|basket_unicorn_32_diag_back_run1,3f000000,3f800000,43666666,42e66667,433c8000,-
DIAG|unicorn_32|back.run1|basket_unicorn_32_diag_back_run2,3f000000,3f800000,4344fae2,43333333,433c8000,-
DIAG|unicorn_32|back.shot.low|basket_unicorn_32_diag_back_low,3f000000,3f800000,432f2787,43266c43,43463333,3f2cac08:3ee5a1cb:3f7b295f:3f2a1cac
DIAG|unicorn_32|back.shot.mid|basket_unicorn_32_diag_back_low,3f000000,3f800000,432f2787,43266c43,43463333,3f2cac08:3ee5a1cb:3f7b295f:3f2a1cac
DIAG|unicorn_32|back.shot.set|basket_unicorn_32_diag_back_set,3f000000,3f800000,4314d1b7,421240ec,43570000,3f1e9e1b:3d762b6b:3f74dd2f:3e496bba,palm=4317abd4:428bf55a
DIAG|unicorn_32|back.shot.release|basket_unicorn_32_diag_back_release,3f000000,3f800000,43180e8a,412ccccd,43540000,-
DIAG|unicorn_32|frontLeft.idle|basket_unicorn_32_diag_front_left_idle,3f000000,3f800000,433cbbe7,43718000,434b0000,-
DIAG|unicorn_32|frontLeft.run0|basket_unicorn_32_diag_front_left_run1,3f000000,3f800000,433fced9,434375c2,43460000,-
DIAG|unicorn_32|frontLeft.run1|basket_unicorn_32_diag_front_left_run2,3f000000,3f800000,430b79db,4319e666,43490000,-
DIAG|unicorn_32|frontLeft.shot.low|basket_unicorn_32_diag_front_left_low,3f000000,3f800000,42b216a2,434b50a3,4347cccd,3e837b4a:3f0c3c9f:3f0cac08:3f3b851f
DIAG|unicorn_32|frontLeft.shot.mid|basket_unicorn_32_diag_front_left_low,3f000000,3f800000,42b216a2,434b50a3,4347cccd,3e837b4a:3f0c3c9f:3f0cac08:3f3b851f
DIAG|unicorn_32|frontLeft.shot.set|basket_unicorn_32_diag_front_left_set,3f000000,3f800000,43158b1d,422ddfa4,436c0000,-,palm=431b5fa5:4298c7f0
DIAG|unicorn_32|frontLeft.shot.release|basket_unicorn_32_diag_front_left_release,3f000000,3f800000,42cb381e,412ccccd,43540000,-
DIAG|unicorn_32|backLeft.idle|basket_unicorn_32_diag_back_left_idle,3f000000,3f800000,434bda1d,436b9eb9,43520000,-
DIAG|unicorn_32|backLeft.run0|basket_unicorn_32_diag_back_left_run1,3f000000,3f800000,4351eb85,43133333,433c8000,-
DIAG|unicorn_32|backLeft.run1|basket_unicorn_32_diag_back_left_run2,3f000000,3f800000,4376f5c2,42c00000,433c8000,-
DIAG|unicorn_32|backLeft.shot.low|basket_unicorn_32_diag_back_left_low,3f000000,3f800000,42125d64,43266c43,43463333,3c9ad42c:3ee3f141:3ea90ff9:3f2a1cac
DIAG|unicorn_32|backLeft.shot.mid|basket_unicorn_32_diag_back_left_low,3f000000,3f800000,42125d64,43266c43,43463333,3c9ad42c:3ee3f141:3ea90ff9:3f2a1cac
DIAG|unicorn_32|backLeft.shot.set|basket_unicorn_32_diag_back_left_set,3f000000,3f800000,420b65fe,421240ec,43570000,3d322d0e:3d6b1c43:3ec594af:3e496bba,palm=41fa6320:428bcfdf
DIAG|unicorn_32|backLeft.shot.release|basket_unicorn_32_diag_back_left_release,3f000000,3f800000,42c5ded3,412ccccd,43540000,-
DIAGS|kyra|true|false|false
DIAG|kyra|front.idle|basket_kyra_diag_front_idle,3f000000,3f800000,43145b23,43398107,4348cccd,-
DIAG|kyra|front.run0|basket_kyra_diag_front_run1,3f000000,3f800000,4318b958,4326d2f2,43430000,-
DIAG|kyra|front.run1|basket_kyra_diag_front_run2,3f000000,3f800000,432ab3b6,430bc5a2,4343199a,-
DIAG|kyra|front.shot.low|basket_kyra_diag_front_low,3f000000,3f800000,42f2089a,431f4f42,4341199a,3f0161e5:3ee89a02:3f50b0f2:3f112d77
DIAG|kyra|front.shot.mid|basket_kyra_diag_front_low,3f000000,3f800000,42f2089a,431f4f42,4341199a,3f0161e5:3ee89a02:3f50b0f2:3f112d77
DIAG|kyra|front.shot.set|basket_kyra_wings_dset_front,3effe5c9,3f7e5c92,43c0c08a,42b10028,4385f333,3f022d0e:3e43afb8:3f15119d:3e84a8c1,palm=43bf301b:42ef009d
DIAG|kyra|front.shot.release|basket_kyra_wings_drel_front,3f0425af,3f7e7d56,43b375e3,42ebf8f0,4397c000,-
DIAG|kyra|front.dribble|basket_kyra_diag_front_dribble,3f000000,3f800000,437645a2,43181063,431e4ccd,-
DIAG|kyra|back.idle|basket_kyra_diag_back_idle,3f000000,3f800000,430f8ccd,43356979,43486666,-
DIAG|kyra|back.run0|basket_kyra_diag_back_run1,3f000000,3f800000,430c645a,4378d1ec,4341e666,-
DIAG|kyra|back.run1|basket_kyra_diag_back_run2,3f000000,3f800000,43356b85,4358c873,4343b333,-
DIAG|kyra|back.shot.low|basket_kyra_diag_back_low,3f000000,3f800000,4321c2f9,4306e22d,433ab333,3f4a8c15:3ec1cac1:3f7d2f1b:3ef8bac7
DIAG|kyra|back.shot.mid|basket_kyra_diag_back_low,3f000000,3f800000,4321c2f9,4306e22d,433ab333,3f4a8c15:3ec1cac1:3f7d2f1b:3ef8bac7
DIAG|kyra|back.shot.set|basket_kyra_wings_dset_back,3ef6c8b4,3f7e69ad,43d580aa,42c1680a,43750000,3f05c91d:3e5c91d1:3f14c986:3e895e9e,palm=43d65072:42ff8d50
DIAG|kyra|back.shot.release|basket_kyra_wings_drel_back,3eef0d84,3f7e69ad,43c6902e,42bff9b4,43877333,-
DIAG|kyra|back.dribble|basket_kyra_diag_back_dribble,3f000000,3f800000,434da76d,4325f74c,43314ccd,-
DIAGS|ace_23|true|true|true
DIAG|ace_23|front.idle|basket_ace_23_diag_front_idle,3f000000,3f800000,4320d1eb,436a09fc,434f8000,-
DIAG|ace_23|front.run0|basket_ace_23_diag_front_run1,3f000000,3f800000,434d2f1b,43092c08,433d8000,-
DIAG|ace_23|front.run1|basket_ace_23_diag_front_run2,3f000000,3f800000,434bbd70,43024979,433a6666,-
DIAG|ace_23|front.shot.low|basket_ace_23_diag_front_low,3f000000,3f800000,42ef5461,43539f07,43504ccd,3ed77319:3f07381d:3f45b574:3f329c78
DIAG|ace_23|front.shot.mid|basket_ace_23_diag_front_low,3f000000,3f800000,42ef5461,43539f07,43504ccd,3ed77319:3f07381d:3f45b574:3f329c78
DIAG|ace_23|front.shot.set|basket_ace_23_diag_front_set,3f000000,3f800000,430364a9,420ae219,4365cccd,-,palm=42fcef69:4287c155
DIAG|ace_23|front.shot.release|basket_ace_23_diag_front_release,3f000000,3f800000,420b9e1b,4138cccd,43626666,-
DIAG|ace_23|back.idle|basket_ace_23_diag_back_idle,3f000000,3f800000,432d8313,4367ebc7,434f8000,-
DIAG|ace_23|back.run0|basket_ace_23_diag_back_run1,3f000000,3f800000,4344bae1,430caccd,4342999a,-
DIAG|ace_23|back.run1|basket_ace_23_diag_back_run2,3f000000,3f800000,43269ba6,4336b645,4342e666,-
DIAG|ace_23|back.shot.low|basket_ace_23_diag_back_low,3f000000,3f800000,4348a233,4325c19d,4340199a,3f3b98c8:3ed4f0d8:3f7ee632:3f1a36e3
DIAG|ace_23|back.shot.mid|basket_ace_23_diag_back_low,3f000000,3f800000,4348a233,4325c19d,4340199a,3f3b98c8:3ed4f0d8:3f7ee632:3f1a36e3
DIAG|ace_23|back.shot.set|basket_ace_23_diag_back_set,3f000000,3f800000,433c6a8c,421c76c9,43626666,3f2c2f83:3d549518:3f75cfab:3e44d014,palm=433a61d8:42911168
DIAG|ace_23|back.shot.release|basket_ace_23_diag_back_release,3f000000,3f800000,43332bd4,41328f5c,435b0000,-
DIAG|ace_23|frontLeft.idle|basket_ace_23_diag_front_left_idle,3f000000,3f800000,43200625,436ab3b6,43504ccd,-
DIAG|ace_23|frontLeft.run0|basket_ace_23_diag_front_left_run1,3f000000,3f800000,4351374c,432f2b03,433d8000,-
DIAG|ace_23|frontLeft.run1|basket_ace_23_diag_front_left_run2,3f000000,3f800000,4359cccc,436f22d0,433b4ccd,-
DIAG|ace_23|frontLeft.shot.low|basket_ace_23_diag_front_left_low,3f000000,3f800000,42a62440,435463bd,43514ccd,3e7d566d:3f05c28f:3f1d07c8:3f325461
DIAG|ace_23|frontLeft.shot.mid|basket_ace_23_diag_front_left_low,3f000000,3f800000,42a62440,435463bd,43514ccd,3e7d566d:3f05c28f:3f1d07c8:3f325461
DIAG|ace_23|frontLeft.shot.set|basket_ace_23_diag_front_left_set,3f000000,3f800000,425e0625,420ce4f7,4367cccd,-,palm=42714d9f:4288b7cf
DIAG|ace_23|frontLeft.shot.release|basket_ace_23_diag_front_left_release,3f000000,3f800000,43063b65,413947ae,43630000,-
DIAG|ace_23|backLeft.idle|basket_ace_23_diag_back_left_idle,3f000000,3f800000,431ec083,4364be77,434fcccd,-
DIAG|ace_23|backLeft.run0|basket_ace_23_diag_back_left_run1,3f000000,3f800000,43312f1a,4326a666,43426666,-
DIAG|ace_23|backLeft.run1|basket_ace_23_diag_back_left_run2,3f000000,3f800000,4326420c,4304cccd,43433333,-
DIAG|ace_23|backLeft.shot.low|basket_ace_23_diag_back_left_low,3f000000,3f800000,41faf34d,4325b0de,43404ccd,3c102de0:3ed35a86:3e8ebee0:3f1b020c
DIAG|ace_23|backLeft.shot.mid|basket_ace_23_diag_back_left_low,3f000000,3f800000,41faf34d,4325b0de,43404ccd,3c102de0:3ed35a86:3e8ebee0:3f1b020c
DIAG|ace_23|backLeft.shot.set|basket_ace_23_diag_back_left_set,3f000000,3f800000,421657a8,421c4f5c,43624ccd,3d450481:3d4a57a8:3eb8a090:3e44d014,palm=421e9446:42911168
DIAG|ace_23|backLeft.shot.release|basket_ace_23_diag_back_left_release,3f000000,3f800000,41d86738,41330a3d,435b3333,-
DIAGS|buddy_23|true|true|true
DIAG|buddy_23|front.idle|basket_buddy_23_diag_front_idle,3f000000,3f800000,432c3852,433e6666,43480000,-
DIAG|buddy_23|front.run0|basket_buddy_23_diag_front_run1,3f000000,3f800000,433c9999,4308bd71,433b0000,-
DIAG|buddy_23|front.run1|basket_buddy_23_diag_front_run2,3f000000,3f800000,434efae2,4321ab85,433a3333,-
DIAG|buddy_23|front.shot.low|basket_buddy_23_diag_front_low,3f000000,3f800000,43103cd3,435b66e9,43480000,3ef2e48f:3f114e3c:3f43d70a:3f3e7d56
DIAG|buddy_23|front.shot.mid|basket_buddy_23_diag_front_low,3f000000,3f800000,43103cd3,435b66e9,43480000,3ef2e48f:3f114e3c:3f43d70a:3f3e7d56
DIAG|buddy_23|front.shot.set|basket_buddy_23_diag_front_set,3f000000,3f800000,431a70a4,41fe0418,43574ccd,3f2b851f:3d985f07:3f70a3d7:3e491d15,palm=4318570a:42811759
DIAG|buddy_23|front.shot.release|basket_buddy_23_diag_front_release,3f000000,3f800000,42b74ff9,4122b852,4358e666,-
DIAG|buddy_23|back.idle|basket_buddy_23_diag_back_idle,3f000000,3f800000,432c3333,4337999a,43480000,-
DIAG|buddy_23|back.run0|basket_buddy_23_diag_back_run1,3f000000,3f800000,435d0000,43054000,433f3333,-
DIAG|buddy_23|back.run1|basket_buddy_23_diag_back_run2,3f000000,3f800000,4360ae14,432ccccd,433c6666,-
DIAG|buddy_23|back.shot.low|basket_buddy_23_diag_back_low,3f000000,3f800000,432eb852,4326c831,4334e666,3f31f8a1:3ee710cb:3f78adac:3f22eb1c
DIAG|buddy_23|back.shot.mid|basket_buddy_23_diag_back_low,3f000000,3f800000,432eb852,4326c831,4334e666,3f31f8a1:3ee710cb:3f78adac:3f22eb1c
DIAG|buddy_23|back.shot.set|basket_buddy_23_diag_back_set,3f000000,3f800000,4333efec,421db6af,434c8000,3f27ef9e:3d98fc50:3f71eb85:3e59b3d0,palm=4332b1d1:4291e1b1
DIAG|buddy_23|back.shot.release|basket_buddy_23_diag_back_release,3f000000,3f800000,4310217c,4123ae14,4348b333,-
DIAG|buddy_23|frontLeft.idle|basket_buddy_23_diag_front_left_idle,3f000000,3f800000,43268000,4345c7ae,4348b333,-
DIAG|buddy_23|frontLeft.run0|basket_buddy_23_diag_front_left_run1,3f000000,3f800000,433c051f,43092b85,433bcccd,-
DIAG|buddy_23|frontLeft.run1|basket_buddy_23_diag_front_left_run2,3f000000,3f800000,42dc147a,43084f5c,433a999a,-
DIAG|buddy_23|frontLeft.shot.low|basket_buddy_23_diag_front_left_low,3f000000,3f800000,42aafb64,435bd811,43484ccd,3e6786c2:3f10902e:3f058e22:3f3f41f2
DIAG|buddy_23|frontLeft.shot.mid|basket_buddy_23_diag_front_left_low,3f000000,3f800000,42aafb64,435bd811,43484ccd,3e6786c2:3f10902e:3f058e22:3f3f41f2
DIAG|buddy_23|frontLeft.shot.set|basket_buddy_23_diag_front_left_set,3f000000,3f800000,422e7a44,42005a1d,4358cccd,3d63bcd3:3dc91d15:3ead42c4:3e4c2f83,palm=4238c60b:4281c361
DIAG|buddy_23|frontLeft.shot.release|basket_buddy_23_diag_front_left_release,3f000000,3f800000,42e94f5b,4122b852,43584ccd,-
DIAG|buddy_23|backLeft.idle|basket_buddy_23_diag_back_left_idle,3f000000,3f800000,43194290,4345c7ae,4348b333,-
DIAG|buddy_23|backLeft.run0|basket_buddy_23_diag_back_left_run1,3f000000,3f800000,436e0000,42eb70a4,4340199a,-
DIAG|buddy_23|backLeft.run1|basket_buddy_23_diag_back_left_run2,3f000000,3f800000,43560f5c,42da47ae,433ccccd,-
DIAG|buddy_23|backLeft.shot.low|basket_buddy_23_diag_back_left_low,3f000000,3f800000,423d5255,4326813b,43353333,3daf4f0e:3ee710cb:3eaf41f2:3f22eb1c
DIAG|buddy_23|backLeft.shot.mid|basket_buddy_23_diag_back_left_low,3f000000,3f800000,423d5255,4326813b,43353333,3daf4f0e:3ee710cb:3eaf41f2:3f22eb1c
DIAG|buddy_23|backLeft.shot.set|basket_buddy_23_diag_back_left_set,3f000000,3f800000,4214432d,4221a824,434d6666,3d63bcd3:3d989375:3eb1c433:3e5c0ebf,palm=421a2339:4293b262
DIAG|buddy_23|backLeft.shot.release|basket_buddy_23_diag_back_left_release,3f000000,3f800000,42be3958,412428f6,43493333,-
DIAGS|kyra_original|true|false|false
DIAG|kyra_original|front.idle|basket_kyra_original_diag_front_idle,3f000000,3f800000,42fd9cac,4335428f,43496666,-
DIAG|kyra_original|front.run0|basket_kyra_original_diag_front_run1,3f000000,3f800000,4303b852,4377bcac,4341b333,-
DIAG|kyra_original|front.run1|basket_kyra_original_diag_front_run2,3f000000,3f800000,4322dc29,4319ea3e,43426666,-
DIAG|kyra_original|front.shot.low|basket_kyra_original_diag_front_low,3f000000,3f800000,42c88313,431a1845,432a0000,3eeccccd:3ef47ae1:3f4ccccd:3f1e9100
DIAG|kyra_original|front.shot.mid|basket_kyra_original_diag_front_low,3f000000,3f800000,42c88313,431a1845,432a0000,3eeccccd:3ef47ae1:3f4ccccd:3f1e9100
DIAG|kyra_original|front.shot.set|basket_kyra_original_diag_front_set,3f000000,3f800000,4296923a,41db5916,436e4ccd,3ea1b08a:3d4a57a8:3f3288ce:3e17a787,palm=428a3a92:42687852
DIAG|kyra_original|front.shot.release|basket_kyra_original_diag_front_release,3f000000,3f800000,423823d7,413b3333,43653333,-
DIAG|kyra_original|back.idle|basket_kyra_original_diag_back_idle,3f000000,3f800000,4307c083,43346395,43488000,-
DIAG|kyra_original|back.run0|basket_kyra_original_diag_back_run1,3f000000,3f800000,430f9916,437abfbf,4344199a,-
DIAG|kyra_original|back.run1|basket_kyra_original_diag_back_run2,3f000000,3f800000,430b4ed9,431aa45a,4344b333,-
DIAG|kyra_original|back.shot.low|basket_kyra_original_diag_back_low,3f000000,3f800000,4317cfdf,4309ea09,4326b333,3f34a234:3ebd14e4:3f7bb98c:3f0930be
DIAG|kyra_original|back.shot.mid|basket_kyra_original_diag_back_low,3f000000,3f800000,4317cfdf,4309ea09,4326b333,3f34a234:3ebd14e4:3f7bb98c:3f0930be
DIAG|kyra_original|back.shot.set|basket_kyra_original_diag_back_set,3f000000,3f800000,42f3c04f,419b74bd,434be666,3f22eb1c:3d77ced9:3f6db8bb:3e138ef3,palm=43001100:423de0df
DIAG|kyra_original|back.shot.release|basket_kyra_original_diag_back_release,3f000000,3f800000,42f7ca8c,41259999,434ab333,-
KEEP|woman_dark|BACK|NONE|false
KEEP|woman_dark|BACK|FRONT|false
KEEP|woman_dark|BACK|BACK|false
KEEP|woman_dark|BACK|FRONT_LEFT|false
KEEP|woman_dark|BACK|BACK_LEFT|false
KEEP|woman_dark|SIDE|NONE|false
KEEP|woman_dark|SIDE|FRONT|false
KEEP|woman_dark|SIDE|BACK|false
KEEP|woman_dark|SIDE|FRONT_LEFT|false
KEEP|woman_dark|SIDE|BACK_LEFT|false
KEEP|woman_dark|FRONT|NONE|false
KEEP|woman_dark|FRONT|FRONT|false
KEEP|woman_dark|FRONT|BACK|false
KEEP|woman_dark|FRONT|FRONT_LEFT|false
KEEP|woman_dark|FRONT|BACK_LEFT|false
REACH|woman_dark|-1:0:1
KEEP|nova|BACK|NONE|false
KEEP|nova|BACK|FRONT|false
KEEP|nova|BACK|BACK|false
KEEP|nova|BACK|FRONT_LEFT|false
KEEP|nova|BACK|BACK_LEFT|false
KEEP|nova|SIDE|NONE|false
KEEP|nova|SIDE|FRONT|false
KEEP|nova|SIDE|BACK|false
KEEP|nova|SIDE|FRONT_LEFT|false
KEEP|nova|SIDE|BACK_LEFT|false
KEEP|nova|FRONT|NONE|false
KEEP|nova|FRONT|FRONT|false
KEEP|nova|FRONT|BACK|false
KEEP|nova|FRONT|FRONT_LEFT|false
KEEP|nova|FRONT|BACK_LEFT|false
REACH|nova|1:0:-1
LEFT|coach_67|coach_67_shot_side_low|coach_67_shot_side_low_left,3f000000,3f800000,414cccd0,435bcccd,43610000,-|-|-
LEFT|coach_67|coach_67_shot_side_mid|coach_67_shot_side_mid_left,3f000000,3f800000,41f26668,4302199a,43520000,3c23d700:3e3851ec:3eb33334:3eb851ec|-|-
LEFT|coach_67|basket_coach_67_form_side_set|basket_coach_67_form_side_set_left,3f000000,3f800000,42099ba4,41cf7ae2,434de666,3d0b4390:3d75c28f:3e92a306:3e26cf42,palm=421427b8:425d9eb8|-|-
LEFT|coach_67|basket_coach_67_17|basket_coach_67_17_left,3f000000,3f800000,422f5c28,411ccccd,43610000,-|-|-
LEFT|coach_67|coach_67_steal_back|coach_67_steal_back_left,3f000000,3f800000,-,-,432eb333,-|-|-
LEFT|coach_67|coach_67_steal_side|coach_67_steal_side_left,3f000000,3f800000,-,-,43320000,-|-|-
LEFT|coach_67|coach_67_steal_front|coach_67_steal_front_left,3f000000,3f7ae148,-,-,4335199a,-|-|-
LEFT|coach_67|coach_67_block_side|coach_67_block_side_left,3f000000,3f800000,42133334,41d40000,43812666,-|-|-
LEFT|coach_67|coach_67_rebound_side|coach_67_rebound_side_left,3f000000,3f800000,-,-,43827333,-|-|-
LEFT|coach_67|coach_67_dunk_side_two_hand_gather|coach_67_dunk_side_two_hand_gather_left,3f000000,3f800000,423b9998,42086666,43620000,-|-|-
LEFT|coach_67|coach_67_dunk_side_reverse_gather|coach_67_dunk_side_reverse_gather_left,3f000000,3f800000,42813334,4277999a,43640000,-|-|-
LEFT|coach_67|coach_67_dunk_side_two_hand_hang|coach_67_dunk_side_two_hand_hang_left,3f000000,3f800000,42916666,41d00000,4358e666,-|-|-
LEFT|coach_67|coach_67_dunk_side_statue|coach_67_dunk_side_statue_left,3f000000,3f800000,42253330,42133333,437ab333,-|-|-
LEFT|coach_67|basket_coach_67_02|basket_coach_67_02_left,3f000000,3f800000,41bf5c28,430d599a,43480000,-|3ddf3b68:3f1851ec:3f6147ae:3f1eb852|-
LEFT|coach_67|basket_coach_67_07|basket_coach_67_07_left,3f000000,3f800000,425851ec,43002667,43310000,-|3db22d10:3ee6e979:3f4d9168:3f158106|-
LEFT|coach_67|basket_coach_67_08|basket_coach_67_08_left,3f000000,3f800000,42553334,43002667,43360000,-|3def9db0:3ee8f5c3:3f5e3540:3f0c8b44|-
KEEP|coach_67|BACK|NONE|true
KEEP|coach_67|BACK|FRONT|false
KEEP|coach_67|BACK|BACK|false
KEEP|coach_67|BACK|FRONT_LEFT|false
KEEP|coach_67|BACK|BACK_LEFT|false
KEEP|coach_67|SIDE|NONE|false
KEEP|coach_67|SIDE|FRONT|false
KEEP|coach_67|SIDE|BACK|false
KEEP|coach_67|SIDE|FRONT_LEFT|false
KEEP|coach_67|SIDE|BACK_LEFT|false
KEEP|coach_67|FRONT|NONE|true
KEEP|coach_67|FRONT|FRONT|false
KEEP|coach_67|FRONT|BACK|false
KEEP|coach_67|FRONT|FRONT_LEFT|false
KEEP|coach_67|FRONT|BACK_LEFT|false
REACH|coach_67|0:0:0
KEEP|zephyr|BACK|NONE|false
KEEP|zephyr|BACK|FRONT|false
KEEP|zephyr|BACK|BACK|false
KEEP|zephyr|BACK|FRONT_LEFT|false
KEEP|zephyr|BACK|BACK_LEFT|false
KEEP|zephyr|SIDE|NONE|false
KEEP|zephyr|SIDE|FRONT|false
KEEP|zephyr|SIDE|BACK|false
KEEP|zephyr|SIDE|FRONT_LEFT|false
KEEP|zephyr|SIDE|BACK_LEFT|false
KEEP|zephyr|FRONT|NONE|false
KEEP|zephyr|FRONT|FRONT|false
KEEP|zephyr|FRONT|BACK|false
KEEP|zephyr|FRONT|FRONT_LEFT|false
KEEP|zephyr|FRONT|BACK_LEFT|false
REACH|zephyr|0:0:0
KEEP|flare|BACK|NONE|false
KEEP|flare|BACK|FRONT|false
KEEP|flare|BACK|BACK|false
KEEP|flare|BACK|FRONT_LEFT|false
KEEP|flare|BACK|BACK_LEFT|false
KEEP|flare|SIDE|NONE|false
KEEP|flare|SIDE|FRONT|false
KEEP|flare|SIDE|BACK|false
KEEP|flare|SIDE|FRONT_LEFT|false
KEEP|flare|SIDE|BACK_LEFT|false
KEEP|flare|FRONT|NONE|false
KEEP|flare|FRONT|FRONT|false
KEEP|flare|FRONT|BACK|false
KEEP|flare|FRONT|FRONT_LEFT|false
KEEP|flare|FRONT|BACK_LEFT|false
REACH|flare|0:0:0
KEEP|bob|BACK|NONE|false
KEEP|bob|BACK|FRONT|false
KEEP|bob|BACK|BACK|false
KEEP|bob|BACK|FRONT_LEFT|false
KEEP|bob|BACK|BACK_LEFT|false
KEEP|bob|SIDE|NONE|false
KEEP|bob|SIDE|FRONT|false
KEEP|bob|SIDE|BACK|false
KEEP|bob|SIDE|FRONT_LEFT|false
KEEP|bob|SIDE|BACK_LEFT|false
KEEP|bob|FRONT|NONE|false
KEEP|bob|FRONT|FRONT|false
KEEP|bob|FRONT|BACK|false
KEEP|bob|FRONT|FRONT_LEFT|false
KEEP|bob|FRONT|BACK_LEFT|false
REACH|bob|0:0:0
LEFT|rooza|basket_rooza_11|basket_rooza_11_left,3f000000,3f800000,41daf5c0,42d29999,43310000,-|-|-
LEFT|rooza|basket_rooza_extra_02|basket_rooza_extra_02_left,3f000000,3f800000,42e30000,43073333,433e0000,-|-|-
LEFT|rooza|basket_rooza_form_side_set|basket_rooza_form_side_set_left,3f000000,3f800000,42898434,41b0c84c,434f999a,3e5c28f4:3d2e147b:3ee346dc:3e19b3d0,palm=428b872a:424e935b|-|-
LEFT|rooza|basket_rooza_17|basket_rooza_17_left,3f000000,3f800000,423c28f6,41066666,4351199a,-|-|-
LEFT|rooza|basket_rooza_20|basket_rooza_20_left,3f000000,3f800000,4271eb84,40ed70a4,43280000,-|-|-
LEFT|rooza|basket_rooza_18|basket_rooza_18_left,3f000000,3f800000,42799998,40e5999a,43280000,-|-|-
LEFT|rooza|basket_rooza_highblock_side|basket_rooza_highblock_side_left,3f019652,3f7f6fd2,42079f70,41b65326,43554ccd,-|-|-
LEFT|rooza|basket_rooza_extra_08|basket_rooza_extra_08_left,3f000000,3f800000,42af8000,4160a3d7,4350b333,-|-|-
LEFT|rooza|basket_rooza_23|basket_rooza_23_left,3f000000,3f800000,4231eb84,41030a3d,4355199a,-|-|-
LEFT|rooza|basket_rooza_02|basket_rooza_02_left,3f000000,3f800000,420b5c28,4307d99a,43480000,-|3ec28f5c:3f266666:3f0ccccd:3f2b851f|-
LEFT|rooza|basket_rooza_07|basket_rooza_07_left,3f000000,3f800000,423f5c28,4301cccd,43480000,-|3ddf3b68:3f0d0e56:3f0ccccd:3f1eb852|-
LEFT|rooza|basket_rooza_08|basket_rooza_08_left,3f000000,3f800000,4248b850,4301cccd,43480000,-|3ddf3b68:3f07ae14:3f0ccccd:3f1eb852|-
KEEP|rooza|BACK|NONE|false
KEEP|rooza|BACK|FRONT|false
KEEP|rooza|BACK|BACK|false
KEEP|rooza|BACK|FRONT_LEFT|false
KEEP|rooza|BACK|BACK_LEFT|false
KEEP|rooza|SIDE|NONE|false
KEEP|rooza|SIDE|FRONT|false
KEEP|rooza|SIDE|BACK|false
KEEP|rooza|SIDE|FRONT_LEFT|false
KEEP|rooza|SIDE|BACK_LEFT|false
KEEP|rooza|FRONT|NONE|true
KEEP|rooza|FRONT|FRONT|false
KEEP|rooza|FRONT|BACK|false
KEEP|rooza|FRONT|FRONT_LEFT|false
KEEP|rooza|FRONT|BACK_LEFT|false
REACH|rooza|0:0:0
LEFT|unicorn_32|basket_unicorn_32_11|basket_unicorn_32_11_left,3f000000,3f800000,41fb9998,42d0cccc,43310000,-|-|-
LEFT|unicorn_32|basket_unicorn_32_extra_02|basket_unicorn_32_extra_02_left,3f000000,3f800000,42f10000,43020000,434d0000,-|-|-
LEFT|unicorn_32|basket_unicorn_32_form_side_set|basket_unicorn_32_form_side_set_left,3f000000,3f800000,42347ae0,420ede35,435c0000,3deb8520:3e0bac71:3eb33334:3e425aee,palm=42527ae4:4288a8db|-|-
LEFT|unicorn_32|basket_unicorn_32_17|basket_unicorn_32_17_left,3f000000,3f800000,42428f5c,4112b852,43524ccd,-|-|-
LEFT|unicorn_32|basket_unicorn_32_19|basket_unicorn_32_19_left,3f000000,3f800000,42947ae2,40dee148,43280000,-|-|-
LEFT|unicorn_32|basket_unicorn_32_20|basket_unicorn_32_20_left,3f000000,3f800000,429147ae,40e6b852,43280000,-|-|-
LEFT|unicorn_32|basket_unicorn_32_highblock_side|basket_unicorn_32_highblock_side_left,3f0295ea,3f7ed917,421592a4,41b66041,4370cccd,-|-|-
LEFT|unicorn_32|basket_unicorn_32_extra_08|basket_unicorn_32_extra_08_left,3f000000,3f800000,42c60000,4163d70a,436d0000,-|-|-
LEFT|unicorn_32|basket_unicorn_32_23|basket_unicorn_32_23_left,3f000000,3f800000,4243d70a,4107851f,43570000,-|-|-
LEFT|unicorn_32|basket_unicorn_32_02|basket_unicorn_32_02_left,3f000000,3f800000,4211999a,430a999a,43480000,-|3ec28f5c:3f28f5c3:3f0ccccd:3f333333|-
LEFT|unicorn_32|basket_unicorn_32_07|basket_unicorn_32_07_left,3f000000,3f800000,425a6664,42f9b334,43310000,-|3dc28f60:3efef9db:3f147ae2:3f1eb852|-
LEFT|unicorn_32|basket_unicorn_32_08|basket_unicorn_32_08_left,3f000000,3f800000,424deb84,42f9b334,43310000,-|3cf5c280:3ef851ec:3f147ae2:3f1eb852|-
KEEP|unicorn_32|BACK|NONE|true
KEEP|unicorn_32|BACK|FRONT|false
KEEP|unicorn_32|BACK|BACK|false
KEEP|unicorn_32|BACK|FRONT_LEFT|false
KEEP|unicorn_32|BACK|BACK_LEFT|false
KEEP|unicorn_32|SIDE|NONE|false
KEEP|unicorn_32|SIDE|FRONT|false
KEEP|unicorn_32|SIDE|BACK|false
KEEP|unicorn_32|SIDE|FRONT_LEFT|false
KEEP|unicorn_32|SIDE|BACK_LEFT|false
KEEP|unicorn_32|FRONT|NONE|false
KEEP|unicorn_32|FRONT|FRONT|false
KEEP|unicorn_32|FRONT|BACK|false
KEEP|unicorn_32|FRONT|FRONT_LEFT|false
KEEP|unicorn_32|FRONT|BACK_LEFT|false
REACH|unicorn_32|0:0:0
KEEP|kyra|BACK|NONE|false
KEEP|kyra|BACK|FRONT|false
KEEP|kyra|BACK|BACK|false
KEEP|kyra|BACK|FRONT_LEFT|false
KEEP|kyra|BACK|BACK_LEFT|false
KEEP|kyra|SIDE|NONE|false
KEEP|kyra|SIDE|FRONT|false
KEEP|kyra|SIDE|BACK|false
KEEP|kyra|SIDE|FRONT_LEFT|false
KEEP|kyra|SIDE|BACK_LEFT|false
KEEP|kyra|FRONT|NONE|false
KEEP|kyra|FRONT|FRONT|false
KEEP|kyra|FRONT|BACK|false
KEEP|kyra|FRONT|FRONT_LEFT|false
KEEP|kyra|FRONT|BACK_LEFT|false
REACH|kyra|0:0:0
LEFT|ace_23|basket_ace_23_11|basket_ace_23_11_left,3f000000,3f800000,41b38520,42ce1999,43310000,-|-|-
LEFT|ace_23|basket_ace_23_extra_02|basket_ace_23_extra_02_left,3f000000,3f800000,42bc0000,430a6666,434d0000,-|-|-
LEFT|ace_23|basket_ace_23_form_side_set|basket_ace_23_form_side_set_left,3f000000,3f800000,424c5aee,420484b6,43700000,3e6daba0:3df5f6fd:3ee48e8a:3e2ab368,palm=426add30:4283367a|-|-
LEFT|ace_23|basket_ace_23_17|basket_ace_23_17_left,3f000000,3f800000,421c28f6,4116a3d7,43610000,-|-|-
LEFT|ace_23|basket_ace_23_19|basket_ace_23_19_left,3f000000,3f800000,428ccccc,40e23d71,43280000,-|-|-
LEFT|ace_23|basket_ace_23_20|basket_ace_23_20_left,3f000000,3f800000,4289999a,40e23d71,43280000,-|-|-
LEFT|ace_23|basket_ace_23_18|basket_ace_23_18_left,3f000000,3f800000,427d70a4,40e23d71,431bb333,-|-|-
LEFT|ace_23|basket_ace_23_highblock_side|basket_ace_23_highblock_side_left,3f16b50b,3f7e48e9,41eb3398,41bf28f6,43726666,-|-|-
LEFT|ace_23|basket_ace_23_extra_08|basket_ace_23_extra_08_left,3f000000,3f800000,42abe666,415f5c29,43550000,-|-|-
LEFT|ace_23|basket_ace_23_23|basket_ace_23_23_left,3f000000,3f800000,4243d70a,4109c28f,43570000,-|-|-
LEFT|ace_23|basket_ace_23_02|basket_ace_23_02_left,3f000000,3f800000,41a028f6,430f8ccd,43570000,-|3ec28f5c:3f19999a:3f19999a:3f2147ae|-
LEFT|ace_23|basket_ace_23_07|basket_ace_23_07_left,3f000000,3f800000,4230cccc,42fd0000,43480000,-|3d851eb8:3ee76c8b:3f58d4fe:3f2147ae|-
LEFT|ace_23|basket_ace_23_08|basket_ace_23_08_left,3f000000,3f800000,423d47ac,42fbe667,43480000,-|3e1db22c:3ee66666:3f51a9fc:3f126e98|-
KEEP|ace_23|BACK|NONE|true
KEEP|ace_23|BACK|FRONT|false
KEEP|ace_23|BACK|BACK|false
KEEP|ace_23|BACK|FRONT_LEFT|false
KEEP|ace_23|BACK|BACK_LEFT|false
KEEP|ace_23|SIDE|NONE|false
KEEP|ace_23|SIDE|FRONT|false
KEEP|ace_23|SIDE|BACK|false
KEEP|ace_23|SIDE|FRONT_LEFT|false
KEEP|ace_23|SIDE|BACK_LEFT|false
KEEP|ace_23|FRONT|NONE|true
KEEP|ace_23|FRONT|FRONT|false
KEEP|ace_23|FRONT|BACK|false
KEEP|ace_23|FRONT|FRONT_LEFT|false
KEEP|ace_23|FRONT|BACK_LEFT|false
REACH|ace_23|0:0:0
LEFT|buddy_23|basket_buddy_23_11|basket_buddy_23_11_left,3f000000,3f800000,41c68f5c,42cfe666,43430000,-|-|-
LEFT|buddy_23|basket_buddy_23_form_side_set|basket_buddy_23_form_side_set_left,3f000000,3f800000,424e9b40,41f2f319,4358e666,3dee2eb0:3da0f909:3ea6b50c:3e318fc5,palm=42586910:427aeb85|-|-
LEFT|buddy_23|basket_buddy_23_17|basket_buddy_23_17_left,3f000000,3f800000,424b851e,410d1eb8,43610000,-|-|-
LEFT|buddy_23|basket_buddy_23_19|basket_buddy_23_19_left,3f000000,3f800000,42951eb8,40e11eb8,43280000,-|-|-
LEFT|buddy_23|basket_buddy_23_20|basket_buddy_23_20_left,3f000000,3f800000,429c28f6,40dee148,43280000,-|-|-
LEFT|buddy_23|basket_buddy_23_18|basket_buddy_23_18_left,3f000000,3f800000,428851ec,40e35c29,43280000,-|-|-
LEFT|buddy_23|basket_buddy_23_highblock_side|basket_buddy_23_highblock_side_left,3f0b367a,3f7de69b,4203f9dc,41c3f0a4,438a8ccd,-|-|-
LEFT|buddy_23|basket_buddy_23_extra_08|basket_buddy_23_extra_08_left,3f000000,3f800000,42a5999a,4153d70a,437ce666,-|-|-
LEFT|buddy_23|basket_buddy_23_23|basket_buddy_23_23_left,3f000000,3f800000,425ae148,4103999a,43570000,-|-|-
LEFT|buddy_23|basket_buddy_23_02|basket_buddy_23_02_left,3f000000,3f800000,423b3334,43086667,43480000,-|3ec28f5c:3f19999a:3f0ccccd:3f1eb852|-
LEFT|buddy_23|basket_buddy_23_07|basket_buddy_23_07_left,3f000000,3f800000,424ef5c4,42f66667,43340000,-|3cf5c280:3ef22d0e:3f0ccccd:3f19999a|-
LEFT|buddy_23|basket_buddy_23_08|basket_buddy_23_08_left,3f000000,3f800000,424ce148,42f54ccd,43340000,-|3d872b00:3ef126e9:3f0ccccd:3f19999a|-
KEEP|buddy_23|BACK|NONE|true
KEEP|buddy_23|BACK|FRONT|false
KEEP|buddy_23|BACK|BACK|false
KEEP|buddy_23|BACK|FRONT_LEFT|false
KEEP|buddy_23|BACK|BACK_LEFT|false
KEEP|buddy_23|SIDE|NONE|false
KEEP|buddy_23|SIDE|FRONT|false
KEEP|buddy_23|SIDE|BACK|false
KEEP|buddy_23|SIDE|FRONT_LEFT|false
KEEP|buddy_23|SIDE|BACK_LEFT|false
KEEP|buddy_23|FRONT|NONE|true
KEEP|buddy_23|FRONT|FRONT|false
KEEP|buddy_23|FRONT|BACK|false
KEEP|buddy_23|FRONT|FRONT_LEFT|false
KEEP|buddy_23|FRONT|BACK_LEFT|false
REACH|buddy_23|0:0:0
KEEP|kyra_original|BACK|NONE|false
KEEP|kyra_original|BACK|FRONT|false
KEEP|kyra_original|BACK|BACK|false
KEEP|kyra_original|BACK|FRONT_LEFT|false
KEEP|kyra_original|BACK|BACK_LEFT|false
KEEP|kyra_original|SIDE|NONE|false
KEEP|kyra_original|SIDE|FRONT|false
KEEP|kyra_original|SIDE|BACK|false
KEEP|kyra_original|SIDE|FRONT_LEFT|false
KEEP|kyra_original|SIDE|BACK_LEFT|false
KEEP|kyra_original|FRONT|NONE|false
KEEP|kyra_original|FRONT|FRONT|false
KEEP|kyra_original|FRONT|BACK|false
KEEP|kyra_original|FRONT|FRONT_LEFT|false
KEEP|kyra_original|FRONT|BACK_LEFT|false
REACH|kyra_original|0:0:0
HAND|woman_dark_back_standing|3d9374bc:3f0f5c29:3f61cac1:3f0d4fdf|-|0|false
HAND|woman_dark_front_defense|3da9fbe7:3f158106:3f7b22d1:3f158106|-|0|false
HAND|woman_dark_steal_back|-|-|-1|false
HAND|woman_dark_steal_front|-|-|1|false
HAND|basket_woman_dark_02|3e99999a:3f11eb85:3f6c49ba:3f116873|-|0|false
HAND|basket_woman_dark_05|3d1fbe77:3f0978d5:3f66e979:3f1a9fbe|-|0|false
HAND|basket_woman_dark_07|3ed70a3d:3f147ae1:3f71a9fc:3ee76c8b|-|0|false
HAND|basket_woman_dark_03|3d75c28f:3f1c28f6:3f6147ae:3f1a1cac|-|0|false
HAND|basket_woman_dark_06|3d1ba5e3:3f17ced9:3f6ccccd:3f1be76d|-|0|false
HAND|basket_woman_dark_08|3ed70a3d:3f147ae1:3f672b02:3ee7ef9e|-|0|false
HAND|basket_woman_dark_04|3d48b439:3f1a1cac:3f666666:3f0f5c29|-|0|false
HAND|basket_woman_dark_diag_front_idle|3de56042:3f189375:3f6353f8:3f14bc6a|-|0|false
HAND|basket_woman_dark_diag_front_run1|3e810625:3f1126e9:3f589375:3ef33333|-|0|false
HAND|basket_woman_dark_diag_front_run2|3e9eb852:3ef851ec:3f420c4a:3ed89375|-|0|false
HAND|basket_woman_dark_diag_back_idle|3de147ae:3f1020c5:3f7e353f:3f10e560|-|0|false
HAND|basket_woman_dark_diag_back_run1|3e353f7d:3f0ac083:3f48f5c3:3eb851ec|-|0|false
HAND|basket_woman_dark_diag_back_run2|3e6a7efa:3f11a9fc:3f39999a:3eb5c28f|-|0|false
HAND|nova_idle_back|3ddd2f1b:3f160419:3f4b851f:3f178d50|-|0|false
HAND|nova_idle_front|3cf5c28f:3f0c0831:3f5851ec:3ef645a2|-|0|false
HAND|nova_steal_back|-|-|1|false
HAND|nova_steal_front|-|-|-1|false
HAND|basket_nova_02|3eb33333:3f0f5c29:3f266666:3f0f5c29|-|0|false
HAND|basket_nova_05|3d75c28f:3ef5c28f:3f60c49c:3f147ae1|-|0|false
HAND|basket_nova_07|3eac8b44:3ed81062:3f69fbe7:3eb33333|-|0|false
HAND|basket_nova_03|3cb43958:3ef43958:3f6978d5:3f12b021|-|0|false
HAND|basket_nova_06|3d23d70a:3f14bc6a:3f666666:3f191687|-|0|false
HAND|basket_nova_08|3ed0624e:3efced91:3f63d70a:3eb4bc6a|-|0|false
HAND|basket_nova_04|3d9db22d:3f11eb85:3f6e147b:3ef0a3d7|-|0|false
HAND|basket_nova_diag_front_idle|00000000:3f13f7cf:3f7be76d:3f11a9fc|-|0|false
HAND|basket_nova_diag_front_run1|3e1fbe77:3f04dd2f:3f522d0e:3ed4fdf4|-|0|false
HAND|basket_nova_diag_front_run2|3c9ba5e3:3ed58106:3f666666:3eab851f|-|0|false
HAND|basket_nova_diag_back_idle|3d99999a:3f13b646:3f79999a:3f16c8b4|-|0|false
HAND|basket_nova_diag_back_run1|3e408312:3ef7ced9:3f5c28f6:3ea3d70a|-|0|false
HAND|basket_nova_diag_back_run2|3de56042:3ee45a1d:3f733333:3e8a3d71|-|0|false
HAND|coach_67_back_standing|3d99999a:3f245a1d:3f6ac083:3f228f5c|-|0|false
HAND|coach_67_front_defense|3d89374c:3f15c28f:3f75c28f:3f181062|-|0|false
HAND|basket_coach_67_02|3df5c28f:3f1eb852:3f641893:3f1851ec|-|0|false
HAND|basket_coach_67_05|3d1ba5e3:3f2f5c29:3f70624e:3f122d0e|-|0|false
HAND|basket_coach_67_07|3e49ba5e:3f158106:3f69ba5e:3ee6e979|-|0|false
HAND|basket_coach_67_03|3da5e354:3f14fdf4:3f73b646:3f25e354|-|0|false
HAND|basket_coach_67_06|3d5d2f1b:3f272b02:3f6c0831:3f160419|-|0|false
HAND|basket_coach_67_08|3e072b02:3f0c8b44:3f620c4a:3ee8f5c3|-|0|false
HAND|basket_coach_67_04|3d03126f:3f1ced91:3f65a1cb:3f170a3d|-|0|false
HAND|basket_coach_67_diag_front_idle|3d3851ec:3f33f7cf:3f7e76c9:3f3020c5|-|0|false
HAND|basket_coach_67_diag_front_run1|3da1cac1:3f126e98:3f6ac083:3eec8b44|-|0|false
HAND|basket_coach_67_diag_front_run2|3e5c28f6:3f0a3d71:3f43126f:3efae148|-|0|false
HAND|basket_coach_67_diag_back_idle|3e1ba5e3:3f26a7f0:3f7eb852:3f29ba5e|-|0|false
HAND|basket_coach_67_diag_back_run1|3e126e98:3f1126e9:3f72b021:3ee147ae|-|0|false
HAND|basket_coach_67_diag_back_run2|3dfbe76d:3ee4dd2f:3f608312:3eea7efa|-|0|false
HAND|basket_coach_67_diag_front_left_idle|3be56042:3f30624e:3f7ae148:3f34fdf4|-|0|false
HAND|basket_coach_67_diag_front_left_run1|3d916873:3ee9fbe7:3f6ac083:3f12b021|-|0|false
HAND|basket_coach_67_diag_front_left_run2|3e52f1aa:3ef9db23:3f43d70a:3f0a3d71|-|0|false
HAND|basket_coach_67_diag_back_left_idle|3bc49ba6:3f29fbe7:3f5df3b6:3f26e979|-|0|false
HAND|basket_coach_67_diag_back_left_run1|3d810625:3edd2f1b:3f6a7efa:3f116873|-|0|false
HAND|basket_coach_67_diag_back_left_run2|3dfbe76d:3ee5e354:3f620c4a:3ee7ef9e|-|0|false
HAND|basket_coach_67_02_left|3ddf3b68:3f1851ec:3f6147ae:3f1eb852|-|0|false
HAND|basket_coach_67_07_left|3db22d10:3ee6e979:3f4d9168:3f158106|-|0|false
HAND|basket_coach_67_08_left|3def9db0:3ee8f5c3:3f5e3540:3f0c8b44|-|0|false
HAND|basket_comet_ground_01|3e6b851f:3f200000:3f3eb852:3f1f3b64|-|0|false
HAND|basket_comet_ground_00|3e591687:3f29374c:3f428f5c:3f29fbe7|-|0|false
HAND|basket_comet_ground_22|3e3126e9:3f251eb8:3f600000:3f0fdf3b|-|0|false
HAND|basket_comet_ground_23|3ee66666:3f19999a:3f54fdf4:3f178d50|-|0|false
HAND|basket_comet_ground_21|3e010625:3f1e76c9:3f4c0831:3f16c8b4|-|0|false
HAND|basket_comet_ground_02|3edc28f6:3f1eb852:3f028f5c:3f1a9fbe|-|0|false
HAND|basket_comet_ground_05|3e851eb8:3f133333:3f3eb852:3f27ae14|-|0|false
HAND|basket_comet_ground_07|3ed70a3d:3f147ae1:3f3d70a4:3f14bc6a|-|0|false
HAND|basket_comet_ground_03|3df5c28f:3f2147ae:3f220c4a:3f27ae14|-|0|false
HAND|basket_comet_ground_06|3e624dd3:3f241893:3f2e147b:3f0ccccd|-|0|false
HAND|basket_comet_ground_08|3ed70a3d:3f147ae1:3f3020c5:3f0ed917|-|0|false
HAND|basket_comet_ground_04|3df5c28f:3f249ba6:3f051eb8:3f19999a|-|0|false
HAND|basket_zephyr_diag_front_idle|3e2e147b:3f23d70a:3f7cac08:3f2353f8|-|0|false
HAND|basket_zephyr_diag_front_run1|3da9fbe7:3f133333:3f7e76c9:3ee45a1d|-|0|false
HAND|basket_zephyr_diag_front_run2|3e23d70a:3f051eb8:3f553f7d:3ee8f5c3|-|0|false
HAND|basket_zephyr_diag_front_dribble|3e408312:3f0d0e56:3f7eb852:3f17ced9|-|0|false
HAND|basket_zephyr_diag_back_idle|3ddd2f1b:3f1c6a7f:3f7c28f6:3f204189|-|0|false
HAND|basket_zephyr_diag_back_run1|3e1cac08:3ef9db23:3f624dd3:3ed4fdf4|-|0|false
HAND|basket_zephyr_diag_back_run2|3e75c28f:3e8f5c29:3f7ced91:3f06a7f0|-|0|false
HAND|basket_zephyr_diag_back_dribble|3e2b020c:3f08b439:3f7d70a4:3f0a3d71|-|0|false
HAND|flare_back_standing|3df1a9fc:3f1f3b64:3f574bc7:3f200000|-|0|false
HAND|flare_front_defense|3d9ba5e3:3f19db23:3f7020c5:3f1db22d|-|0|false
HAND|basket_flare_17|-|-|0|true
HAND|basket_flare_02|3e92f1aa:3f16c8b4:3f6978d5:3ee4dd2f|-|0|false
HAND|basket_flare_05|3d75c28f:3f0ccccd:3f6b851f:3f1eb852|-|0|false
HAND|basket_flare_07|3e2b020c:3edba5e3:3f71a9fc:3eb43958|-|0|false
HAND|basket_flare_03|3d75c28f:3f0ccccd:3f683127:3f220c4a|-|0|false
HAND|basket_flare_06|3d8f5c29:3f0ccccd:3f6bc6a8:3f2353f8|-|0|false
HAND|basket_flare_08|3e87ae14:3ea872b0:3f6b4396:3eb3b646|-|0|false
HAND|basket_flare_04|3d5d2f1b:3f010625:3f628f5c:3f200000|-|0|false
HAND|basket_flare_diag_front_idle|3d8f5c29:3f0147ae:3f733333:3f1c28f6|-|0|false
HAND|basket_flare_diag_front_run1|3dced917:3ed89375:3f49fbe7:3ee76c8b|-|0|false
HAND|basket_flare_diag_front_run2|3e7ae148:3ef0a3d7:3f3374bc:3edd2f1b|-|0|false
HAND|basket_flare_diag_back_idle|3ddf3b64:3f1a1cac:3f7d2f1b:3f1c6a7f|-|0|false
HAND|basket_flare_diag_back_run1|3d916873:3ee24dd3:3f6dd2f2:3ed374bc|-|0|false
HAND|basket_flare_diag_back_run2|3dd4fdf4:3f04dd2f:3f791687:3efb645a|-|0|false
HAND|basket_bob_01|3d656042:3f1e353f:3f6f5c29:3f1126e9|-|0|false
HAND|basket_bob_00|3d449ba6:3f1020c5:3f716873:3f1126e9|-|0|false
HAND|basket_bob_02|3ed70a3d:3f266666:3f5126e9:3f11a9fc|-|0|false
HAND|basket_bob_05|3dae147b:3f2624dd:3f6ccccd:3ee76c8b|-|0|false
HAND|basket_bob_07|3e872b02:3f0c0831:3f618937:3ed16873|-|0|false
HAND|basket_bob_03|3db22d0e:3f20c49c:3f672b02:3f008312|-|0|false
HAND|basket_bob_06|3d851eb8:3eed0e56:3f639581:3f2d4fdf|-|0|false
HAND|basket_bob_08|3e76c8b4:3f05e354:3f67ef9e:3ed60419|-|0|false
HAND|basket_bob_04|3dbc6a7f:3f0b851f:3f60c49c:3f26a7f0|-|0|false
HAND|basket_bob_diag_front_idle|3ccccccd:3f2e978d:3f7ba5e3:3f2e978d|-|0|false
HAND|basket_bob_diag_front_run1|3dba5e35:3f05a1cb:3f610625:3eddb22d|-|0|false
HAND|basket_bob_diag_front_run2|3e6147ae:3f03d70a:3f547ae1:3ecf5c29|-|0|false
HAND|basket_bob_diag_back_idle|3db851ec:3f2b4396:3f7c28f6:3f3126e9|-|0|false
HAND|basket_bob_diag_back_run1|3dac0831:3f0b4396:3f6353f8:3ee76c8b|-|0|false
HAND|basket_bob_diag_back_run2|3df1a9fc:3f1ae148:3f5c28f6:3ecccccd|-|0|false
HAND|basket_rooza_01|3d23d70a:3f2f9db2:3f6d4fdf:3f2f9db2|-|0|false
HAND|basket_rooza_00|3d9fbe77:3f30624e:3f641893:3f2e147b|-|0|false
HAND|basket_rooza_02|3ee66666:3f2b851f:3f1eb852:3f266666|-|0|false
HAND|basket_rooza_05|3d408312:3f283127:3f6f1aa0:3f272b02|-|0|false
HAND|basket_rooza_07|3ee66666:3f1eb852:3f641893:3f0d0e56|-|0|false
HAND|basket_rooza_03|3db020c5:3f1a1cac:3f6e5604:3f2dd2f2|-|0|false
HAND|basket_rooza_06|3d6147ae:3f30624e:3f6624dd:3f2e147b|-|0|false
HAND|basket_rooza_08|3ee66666:3f1eb852:3f641893:3f07ae14|-|0|false
HAND|basket_rooza_04|3d1374bc:3f072b02:3f6b020c:3f2d0e56|-|0|false
HAND|basket_rooza_diag_front_idle|3e99999a:3f3851ec:3f3851ec:3f30a3d7|-|0|false
HAND|basket_rooza_diag_front_run1|3e4ccccd:3f200000:3f400000:3f0ccccd|-|0|false
HAND|basket_rooza_diag_front_run2|3e6147ae:3f147ae1:3edc28f6:3f0ccccd|-|0|false
HAND|basket_rooza_diag_back_idle|3e947ae1:3f251eb8:3f51eb85:3f333333|-|0|false
HAND|basket_rooza_diag_back_run1|3e570a3d:3f0ccccd:3f4ccccd:3ef0a3d7|-|0|false
HAND|basket_rooza_diag_back_run2|3e8a3d71:3ee147ae:3f4a3d71:3f19999a|-|0|false
HAND|basket_rooza_diag_front_left_idle|3e851eb8:3f35c28f:3f30a3d7:3f3851ec|-|0|false
HAND|basket_rooza_diag_front_left_run1|3e851eb8:3f0ccccd:3f4a3d71:3f1eb852|-|0|false
HAND|basket_rooza_diag_front_left_run2|3f07ae14:3f0ccccd:3f47ae14:3f15c28f|-|0|false
HAND|basket_rooza_diag_back_left_idle|3e428f5c:3f2e147b:3f35c28f:3f23d70a|-|0|false
HAND|basket_rooza_diag_back_left_run1|3e3851ec:3efae148:3f4ccccd:3f0e147b|-|0|false
HAND|basket_rooza_diag_back_left_run2|3e570a3d:3f1c28f6:3f3d70a4:3edc28f6|-|0|false
HAND|basket_rooza_02_left|3ec28f5c:3f266666:3f0ccccd:3f2b851f|-|0|false
HAND|basket_rooza_07_left|3ddf3b68:3f0d0e56:3f0ccccd:3f1eb852|-|0|false
HAND|basket_rooza_08_left|3ddf3b68:3f07ae14:3f0ccccd:3f1eb852|-|0|false
HAND|basket_unicorn_32_01|3d48b439:3f2ccccd:3f70a3d7:3f2ed917|-|0|false
HAND|basket_unicorn_32_00|3d48b439:3f2dd2f2:3f6f5c29:3f27ae14|-|0|false
HAND|basket_unicorn_32_extra_01|-|-|0|false
HAND|basket_unicorn_32_extra_02|-|-|0|false
HAND|basket_unicorn_32_02|3ee66666:3f333333:3f1eb852:3f28f5c3|-|0|false
HAND|basket_unicorn_32_05|3d6147ae:3f2c0831:3f753f7d:3f010625|-|0|false
HAND|basket_unicorn_32_07|3ed70a3d:3f1eb852:3f67ae14:3efef9db|-|0|false
HAND|basket_unicorn_32_03|3d50e560:3f27ae14:3f77ced9:3efae148|-|0|false
HAND|basket_unicorn_32_06|3cc49ba6:3ef645a2:3f70624e:3f30624e|-|0|false
HAND|basket_unicorn_32_08|3ed70a3d:3f1eb852:3f7851ec:3ef851ec|-|0|false
HAND|basket_unicorn_32_04|3d71a9fc:3f2e5604:3f6ac083:3f191687|-|0|false
HAND|basket_unicorn_32_diag_front_idle|3e353f7d:3f3d70a4:3f5a1cac:3f35c28f|-|0|false
HAND|basket_unicorn_32_diag_front_run1|3ddf3b64:3f1eb852:3f5eb852:3f147ae1|-|0|false
HAND|basket_unicorn_32_diag_front_run2|3ec20c4a:3efae148:3f5d70a4:3f1eb852|-|0|false
HAND|basket_unicorn_32_diag_back_idle|3d9374bc:3f333333:3f6b851f:3f3ae148|-|0|false
HAND|basket_unicorn_32_diag_back_run1|3e23d70a:3f0ccccd:3f6e147b:3eeb851f|-|0|false
HAND|basket_unicorn_32_diag_back_run2|3df5c28f:3ec28f5c:3f3ae148:3f2b851f|-|0|false
HAND|basket_unicorn_32_diag_front_left_idle|3e178d50:3f35c28f:3f52b021:3f3d70a4|-|0|false
HAND|basket_unicorn_32_diag_front_left_run1|3e020c4a:3f147ae1:3f64dd2f:3f1eb852|-|0|false
HAND|basket_unicorn_32_diag_front_left_run2|3e0a3d71:3f1eb852:3f1ef9db:3efae148|-|0|false
HAND|basket_unicorn_32_diag_back_left_idle|3da3d70a:3f3ae148:3f6e978d:3f333333|-|0|false
HAND|basket_unicorn_32_diag_back_left_run1|3d8f5c29:3ee66666:3f547ae1:3f0e147b|-|0|false
HAND|basket_unicorn_32_diag_back_left_run2|3e851eb8:3f2b851f:3f5eb852:3ec28f5c|-|0|false
HAND|basket_unicorn_32_extra_02_left|-|-|0|false
HAND|basket_unicorn_32_02_left|3ec28f5c:3f28f5c3:3f0ccccd:3f333333|-|0|false
HAND|basket_unicorn_32_07_left|3dc28f60:3efef9db:3f147ae2:3f1eb852|-|0|false
HAND|basket_unicorn_32_08_left|3cf5c280:3ef851ec:3f147ae2:3f1eb852|-|0|false
HAND|basket_gaya_ground_01|3ea3d70a:3f11eb85:3f441893:3f1126e9|-|0|false
HAND|basket_gaya_ground_00|3eac0831:3f189375:3f4c0831:3f195810|-|0|false
HAND|basket_gaya_ground_22|3dd70a3d:3f024dd3:3f46e979:3f2624dd|-|0|false
HAND|basket_gaya_ground_23|3ee66666:3f19999a:3f3ae148:3f2ac083|-|0|false
HAND|basket_gaya_ground_21|3ea3d70a:3f160419:3f4e147b:3f083127|-|0|false
HAND|basket_gaya_ground_02|3ee66666:3f0f5c29:3f19999a:3f0f5c29|-|0|false
HAND|basket_gaya_ground_05|3e7be76d:3f11eb85:3f2147ae:3ef0a3d7|-|0|false
HAND|basket_gaya_ground_07|3ed70a3d:3f0f5c29:3f3be76d:3f0dd2f2|-|0|false
HAND|basket_gaya_ground_03|3e960419:3f178d50:3f2b851f:3ef5c28f|-|0|false
HAND|basket_gaya_ground_06|3edc28f6:3f15c28f:3f410625:3f181062|-|0|false
HAND|basket_gaya_ground_08|3ed70a3d:3f0f5c29:3f370a3d:3f0ac083|-|0|false
HAND|basket_gaya_ground_04|3e800000:3f0c8b44:3f2e147b:3f1020c5|-|0|false
HAND|basket_kyra_diag_front_idle|3e0f5c29:3f10a3d7:3f7b22d1:3f158106|-|0|false
HAND|basket_kyra_diag_front_run1|3da1cac1:3ef126e9:3f6353f8:3f0b4396|-|0|false
HAND|basket_kyra_diag_front_run2|3d0b4396:3f0ac083:3f7d2f1b:3eec0831|-|0|false
HAND|basket_kyra_diag_front_dribble|3e27ef9e:3f076c8b:3f7df3b6:3f0d4fdf|-|0|false
HAND|basket_kyra_diag_back_idle|3da3d70a:3f0e978d:3f7cac08:3f126e98|-|0|false
HAND|basket_kyra_diag_back_run1|3dcccccd:3ef0a3d7:3f6e147b:3e8f5c29|-|0|false
HAND|basket_kyra_diag_back_run2|3ecccccd:3f000000:3f428f5c:3e8f5c29|-|0|false
HAND|basket_kyra_diag_back_dribble|3ddb22d1:3ef33333:3f7db22d:3f23126f|-|0|false
HAND|basket_ace_23_01|3d1374bc:3f245a1d:3f716873:3f2c49ba|-|0|false
HAND|basket_ace_23_00|3cd4fdf4:3f2e147b:3f760419:3f2ed917|-|0|false
HAND|basket_ace_23_02|3ecccccd:3f2147ae:3f1eb852:3f19999a|-|0|false
HAND|basket_ace_23_05|3d810625:3f12b021:3f73b646:3f2624dd|-|0|false
HAND|basket_ace_23_07|3e1cac08:3f2147ae:3f6f5c29:3ee76c8b|-|0|false
HAND|basket_ace_23_03|3dba5e35:3f0b4396:3f6f1aa0:3f2872b0|-|0|false
HAND|basket_ace_23_06|3d71a9fc:3f1e76c9:3f6872b0:3f0e147b|-|0|false
HAND|basket_ace_23_08|3e395810:3f126e98:3f589375:3ee66666|-|0|false
HAND|basket_ace_23_04|3dac0831:3f09374c:3f6a7efa:3f2e5604|-|0|false
HAND|basket_ace_23_diag_front_idle|3d71a9fc:3f33f7cf:3f79db23:3f33f7cf|-|0|false
HAND|basket_ace_23_diag_front_run1|3cdd2f1b:3f14bc6a:3f722d0e:3eee978d|-|0|false
HAND|basket_ace_23_diag_front_run2|3e23d70a:3f0e147b:3f5d70a4:3ee6e979|-|0|false
HAND|basket_ace_23_diag_back_idle|3ddf3b64:3f2f9db2:3f791687:3f326e98|-|0|false
HAND|basket_ace_23_diag_back_run1|3dd0e560:3f0b4396:3f7c28f6:3eee147b|-|0|false
HAND|basket_ace_23_diag_back_run2|3df1a9fc:3ee04189:3f774bc7:3f178d50|-|0|false
HAND|basket_ace_23_diag_front_left_idle|3d5d2f1b:3f32b021:3f7e76c9:3f33f7cf|-|0|false
HAND|basket_ace_23_diag_front_left_run1|3d3851ec:3eed0e56:3f76c8b4:3f158106|-|0|false
HAND|basket_ace_23_diag_front_left_run2|3e072b02:3ee4dd2f:3f51eb85:3f0f5c29|-|0|false
HAND|basket_ace_23_diag_back_left_idle|3cbc6a7f:3f326e98:3f6e978d:3f3020c5|-|0|false
HAND|basket_ace_23_diag_back_left_run1|3c23d70a:3eec0831:3f6f1aa0:3f0b851f|-|0|false
HAND|basket_ace_23_diag_back_left_run2|3dd2f1aa:3f170a3d:3f63126f:3ee147ae|-|0|false
HAND|basket_ace_23_02_left|3ec28f5c:3f19999a:3f19999a:3f2147ae|-|0|false
HAND|basket_ace_23_07_left|3d851eb8:3ee76c8b:3f58d4fe:3f2147ae|-|0|false
HAND|basket_ace_23_08_left|3e1db22c:3ee66666:3f51a9fc:3f126e98|-|0|false
HAND|basket_buddy_23_01|3d9374bc:3f23d70a:3f69fbe7:3f22d0e5|-|0|false
HAND|basket_buddy_23_00|3e6147ae:3f147ae1:3f47ae14:3f147ae1|-|0|false
HAND|basket_buddy_23_02|3ee66666:3f1eb852:3f1eb852:3f19999a|-|0|false
HAND|basket_buddy_23_05|3d851eb8:3f251eb8:3f6624dd:3f008312|-|0|false
HAND|basket_buddy_23_07|3ee66666:3f19999a:3f7851ec:3ef22d0e|-|0|false
HAND|basket_buddy_23_03|3d6978d5:3f018937:3f51eb85:3f19999a|-|0|false
HAND|basket_buddy_23_06|3d978d50:3f28b439:3f65a1cb:3ef74bc7|-|0|false
HAND|basket_buddy_23_08|3ee66666:3f19999a:3f6f1aa0:3ef126e9|-|0|false
HAND|basket_buddy_23_04|3dcac083:3f051eb8:3f6a3d71:3f256042|-|0|false
HAND|basket_buddy_23_diag_front_idle|3ef5c28f:3f2147ae:3f51eb85:3f200000|-|0|false
HAND|basket_buddy_23_diag_front_run1|3e19999a:3f11eb85:3f68f5c3:3f028f5c|-|0|false
HAND|basket_buddy_23_diag_front_run2|3ee66666:3f0a3d71:3f400000:3f15c28f|-|0|false
HAND|basket_buddy_23_diag_back_idle|3e8a3d71:3f2b851f:3f5c28f6:3f2f5c29|-|0|false
HAND|basket_buddy_23_diag_back_run1|3e570a3d:3f0a3d71:3f6147ae:3ee66666|-|0|false
HAND|basket_buddy_23_diag_back_run2|3e4ccccd:3ec28f5c:3f47ae14:3f2a3d71|-|0|false
HAND|basket_buddy_23_diag_front_left_idle|3e428f5c:3f2147ae:3f051eb8:3f23d70a|-|0|false
HAND|basket_buddy_23_diag_front_left_run1|3df5c28f:3efae148:3f59999a:3f11eb85|-|0|false
HAND|basket_buddy_23_diag_front_left_run2|3e8a3d71:3f15c28f:3f028f5c:3f07ae14|-|0|false
HAND|basket_buddy_23_diag_back_left_idle|3df5c28f:3f2b851f:3f428f5c:3f2b851f|-|0|false
HAND|basket_buddy_23_diag_back_left_run1|3df5c28f:3ee66666:3f333333:3f028f5c|-|0|false
HAND|basket_buddy_23_diag_back_left_run2|3e4ccccd:3f27ae14:3f4ccccd:3ec28f5c|-|0|false
HAND|basket_buddy_23_02_left|3ec28f5c:3f19999a:3f0ccccd:3f1eb852|-|0|false
HAND|basket_buddy_23_07_left|3cf5c280:3ef22d0e:3f0ccccd:3f19999a|-|0|false
HAND|basket_buddy_23_08_left|3d872b00:3ef126e9:3f0ccccd:3f19999a|-|0|false
HAND|basket_kyra_original_01|3edcac08:3f1a9fbe:3f49fbe7:3f1be76d|-|0|false
HAND|basket_kyra_original_00|3ed78d50:3f1a9fbe:3f4b4396:3f1a9fbe|-|0|false
HAND|basket_kyra_original_02|3f11eb85:3f15c28f:3f1eb852:3f15c28f|-|0|false
HAND|basket_kyra_original_05|3e5c28f6:3f189375:3f045a1d:3f1be76d|-|0|false
HAND|basket_kyra_original_07|3f000000:3f0f5c29:3f48f5c3:3f16c8b4|-|0|false
HAND|basket_kyra_original_03|3ecccccd:3f07ae14:3f31a9fc:3f174bc7|-|0|false
HAND|basket_kyra_original_06|3edcac08:3f1fbe77:3f3df3b6:3f195810|-|0|false
HAND|basket_kyra_original_08|3f000000:3f0f5c29:3f33f7cf:3f0dd2f2|-|0|false
HAND|basket_kyra_original_04|3e89374c:3f174bc7:3f1df3b6:3f174bc7|-|0|false
HAND|basket_kyra_original_diag_front_idle|3dae147b:3f11eb85:3f6c49ba:3f11eb85|-|0|false
HAND|basket_kyra_original_diag_front_run1|3de56042:3f14bc6a:3f0ccccd:3f07ae14|-|0|false
HAND|basket_kyra_original_diag_front_run2|3d9ba5e3:3f116873:3f7ced91:3f0147ae|-|0|false
HAND|basket_kyra_original_diag_back_idle|3df5c28f:3f0e978d:3f7c6a7f:3f11a9fc|-|0|false
HAND|basket_kyra_original_diag_back_run1|3e343958:3ef2b021:3f70a3d7:3eb0a3d7|-|0|false
HAND|basket_kyra_original_diag_back_run2|3e2e147b:3e9eb852:3f6c49ba:3f00c49c|-|0|false
WINGBOX|basket_kyra_wings_block_back|3eb1c433:3be56042:3f24e3bd:3f7ecbfb
WINGBOX|basket_kyra_wings_block_front|3ebdbf48:3bebedfa:3f26b50b:3f7ec56d
WINGBOX|basket_kyra_wings_block_side|3f0a0f91:3bbac711:3f800000:3f7e8a72
WINGBOX|basket_kyra_wings_drel_back|3e9b8bac:3bcb295f:3f1ae7d5:3f7ef34d
WINGBOX|basket_kyra_wings_drel_front|3eb5cfab:3bc154ca:3f286c22:3f7e7d56
WINGBOX|basket_kyra_wings_dset_back|3eb7ced9:3bcb295f:3f21b08a:3f7ef34d
WINGBOX|basket_kyra_wings_dset_front|3ebe76c9:3bd1b717:3f28bac7:3f7ee632
WINGBOX|basket_kyra_wings_dunk_back|3ea46738:3c11d14e:3f1e2196:3f7db8bb
WINGBOX|basket_kyra_wings_dunk_front|3ea58794:3bf27bb3:3f1e69ad:3f7e1b09
WINGBOX|basket_kyra_wings_dunk_side|3ec3e426:3bbe0ded:3f591d15:3f7e83e4
WINGBOX|basket_kyra_wings_highblock_back|3ead4fdf:3bcb295f:3f2793de:3f7e69ad
WINGBOX|basket_kyra_wings_highblock_front|3eb318fc:3bc49ba6:3f2b089a:3f7ef9db
WINGBOX|basket_kyra_wings_highblock_side|3f016f00:3bbac711:3f79374c:3f7e8a72
WINGBOX|basket_kyra_wings_rebound_back|3eb4af4f:3bf27bb3:3f29096c:3f7ebee0
WINGBOX|basket_kyra_wings_rebound_front|3eb837b5:3be56042:3f2318fc:3f7e353f
WINGBOX|basket_kyra_wings_rebound_side|3f0c5d64:3b727bb3:3f800000:3f7f0d84
WINGBOX|basket_kyra_wings_release_back|3eb5dcc6:3bded289:3f224745:3f7ed917
WINGBOX|basket_kyra_wings_release_front|3eaf0d84:3be56042:3f2793de:3f7e353f
WINGBOX|basket_kyra_wings_release_side|3f18ef35:3c09a027:3f800000:3f7eecc0
WINGBOX|basket_kyra_wings_set_back|3ebb2fec:3c09a027:3f230be1:3f7d4fdf
WINGBOX|basket_kyra_wings_set_front|3ea21965:3bd1b717:3f2fbe77:3f7e5c92
WINGBOX|basket_kyra_wings_set_side|3f0bf488:3bff9724:3f800000:3f7f0069
WINGBOX|basket_zephyr_15|3dc18937:00000000:3f537b4a:3f800000
WINGBOX|basket_zephyr_17|3e0240b8:00000000:3f800000:3f800000
WINGBOX|basket_zephyr_wings_drel_back|3e9d566d:3ba0902e:3f242c3d:3f7e1b09
WINGBOX|basket_zephyr_wings_drel_front|3eb67a10:3bc7e282:3f31a36e:3f7ef34d
WINGBOX|basket_zephyr_wings_dset_back|3eaf5c29:3c102de0:3f2020c5:3f7e4f76
WINGBOX|basket_zephyr_wings_dset_front|3eb6d5d0:3bcb295f:3f224dd3:3f7ef34d
WINGBOX|basket_zephyr_wings_release_back|3eabe0df:3bf27bb3:3f24ea4b:3f7e1b09
WINGBOX|basket_zephyr_wings_release_front|3eaf9db2:3c20902e:3f209d49:3f7ebee0
WINGBOX|basket_zephyr_wings_release_side|3f0c6a7f:3b9a0275:3f800000:3f7e353f
WINGBOX|basket_zephyr_wings_set_back|3eb60419:3d02a993:3f238ef3:3f7e1b09
WINGBOX|basket_zephyr_wings_set_front|3eb69446:3bded289:3f249ba6:3f7e425b
WINGBOX|basket_zephyr_wings_set_side|3f113405:3bc49ba6:3f800000:3f7ef9db
WINGBOX|zephyr_back_after_throw|3df03afb:00000000:3f532618:3f800000
WINGBOX|zephyr_block_back|3e0f9097:3cb9f55a:3f450b0f:3f7a3055
WINGBOX|zephyr_block_front|3e594af5:3b16bb99:3f328f5c:3f800000
WINGBOX|zephyr_block_side|3e8c985f:3cc22681:3f644d01:3f7b22d1
WINGBOX|zephyr_dunk_back_one_hand|3e516873:3d15182b:3f16c227:3f7ed917
WINGBOX|zephyr_dunk_back_two_hand_hang|3e1e9e1b:3cb9f55a:3f19e83e:3f7f6944
WINGBOX|zephyr_dunk_back_two_hand_power|3e8b6ae8:3d086595:3f417c1c:3f7e703b
WINGBOX|zephyr_dunk_front_statue|3e8c710d:3c59e83e:3f3c0ebf:3f7a8c15
WINGBOX|zephyr_dunk_front_two_hand_hang|3e7765fe:3cd1b717:3f5573eb:3f780347
WINGBOX|zephyr_dunk_front_two_hand_power|3eb0cb29:3c5ed289:3f20f909:3f7f6944
WINGBOX|zephyr_dunk_side_reverse_gather|3e1d4952:3c5013a9:3f5cb296:3f78e219
WINGBOX|zephyr_dunk_side_statue|3e008312:3b16bb99:3f6902de:3f7f6944
WINGBOX|zephyr_dunk_side_two_hand_gather|3e055326:3cd77319:3f355326:3f77c1be
WINGBOX|zephyr_dunk_side_two_hand_hang|3e3b98c8:3cdc5d64:3f4e48e9:3f791d15
WINGBOX|zephyr_front_celebrate|3e52a305:3b9374bc:3f2bd3c3:3f800000
WINGBOX|zephyr_rebound_back|3e81a36e:3baa64c3:3f42ca58:3f7aacda
WINGBOX|zephyr_rebound_front|3e9dbf48:3cc08312:3f524dd3:3f795183
WINGBOX|zephyr_rebound_side|3ea8240b:00000000:3f4cfaad:3f7f6944
"""

/// heldBallPosition / worldFrame / visualTopY. Defaults of the fields not listed: pose NORMAL, style HUMAN,
/// shot PRO, x 500, y (footY) 900, aim 0.2, pull 0.5, b (bounce) 24.5, hot 0, cel 0, ph (phase) 0.25, hs (hand
/// sign) 1, mv (moving) 0, fast 0, loco -1, mir (mirrorX) 0, act -1, vs (visualScale) 1, up (uptimeMillis) 0.
private let visualsHeldGolden = """
1 bob IDLE BACK > basket_bob_01 4401bbec 444d419a 44352000
1 bob IDLE SIDE > basket_bob_02 43ff497a 444d4199 44352000
1 bob IDLE FRONT > basket_bob_00 4401a545 444d419a 44352000
1 bob WAITING BACK > basket_bob_01 4401bbec 444d419a 44352000
1 bob WAITING SIDE > basket_bob_02 43ff497a 444d4199 44352000
1 bob WAITING FRONT > basket_bob_00 4401a545 444d419a 44352000
1 bob WALK BACK > basket_bob_01 4401bbec 444d419a 44352000
1 bob WALK SIDE > basket_bob_02 43ff497a 444d4199 44352000
1 bob WALK FRONT > basket_bob_00 4401a545 444d419a 44352000
1 bob DRIBBLE BACK > basket_bob_01 43febbec 4453619a 44352000
1 bob DRIBBLE SIDE > basket_bob_02 43fd0000 44536199 44352000
1 bob DRIBBLE FRONT > basket_bob_00 43fea545 4453619a 44352000
1 bob STEAL BACK > basket_bob_19 4403d7e9 443d6f58 443c251f
1 bob STEAL SIDE > basket_bob_20 4403ab20 443d6f58 443c251f
1 bob STEAL FRONT > basket_bob_18 4403efdd 443d6f58 443c251f
1 bob BLOCK BACK > basket_bob_highblock_back 440548d4 442f5b54 442c9c70
1 bob BLOCK SIDE > basket_bob_highblock_side 4406b72a 442e1826 442b5d07
1 bob BLOCK FRONT > basket_bob_highblock_front 44048961 44321770 442f9336
1 bob REBOUND BACK > basket_bob_extra_07 43fc4af6 443641fe 44347a13
1 bob REBOUND SIDE > basket_bob_extra_08 43fc0e61 44342cfb 44324edb
1 bob REBOUND FRONT > basket_bob_extra_06 43fc982f 44343f5c 44326200
1 bob DUNK BACK > basket_bob_22 44019516 44337c35 4431d59a
1 bob DUNK SIDE > basket_bob_23 44011d58 44315e43 442fa400
1 bob DUNK FRONT > basket_bob_21 43ed372d 44337c35 4431d59a
1 bob SHOT_LOW BACK > basket_bob_10 43fa8357 4450b110 443a2bae
1 bob SHOT_LOW SIDE > basket_bob_11 44051c86 444ba4d3 443a2bae
1 bob SHOT_LOW FRONT > basket_bob_09 43fa8a0f 4450b110 443a2bae
1 bob SHOT_MID BACK > basket_bob_extra_01 43fa0000 4448b1ba 44387d8c
1 bob SHOT_MID SIDE > basket_bob_extra_02 43fa0000 4448b962 44388a4f
1 bob SHOT_MID FRONT > basket_bob_extra_00 43fa0000 4448f2d3 4438ea0a
1 bob SHOT_SET BACK > basket_bob_form_back_set 43fef5b5 4437444a 44340d95
1 bob SHOT_SET SIDE > basket_bob_form_side_set 4400e9e2 4430e2bd 442dc55e
1 bob SHOT_SET FRONT > basket_bob_form_front_set 43f416ac 442ee4c0 442b5a54
1 bob RELEASE BACK > basket_bob_16 44017a20 44315e43 442fa400
1 bob RELEASE SIDE > basket_bob_17 4400e1f7 44315e43 442fa400
1 bob RELEASE FRONT > basket_bob_15 43efcf27 44315e43 442fa400
1 woman_dark IDLE BACK > woman_dark_back_standing 440768a4 44490590 442ab8ce
1 woman_dark IDLE SIDE > basket_woman_dark_02 440204ef 44487a0d 442a8100
1 woman_dark IDLE FRONT > woman_dark_front_defense 44088d9d 4449acf8 442ec12d
1 woman_dark WAITING BACK > woman_dark_back_standing 440768a4 44490590 442ab8ce
1 woman_dark WAITING SIDE > basket_woman_dark_02 440204ef 44487a0d 442a8100
1 woman_dark WAITING FRONT > woman_dark_front_defense 44088d9d 4449acf8 442ec12d
1 woman_dark WALK BACK > woman_dark_back_standing 440768a4 44490590 442ab8ce
1 woman_dark WALK SIDE > basket_woman_dark_02 440204ef 44487a0d 442a8100
1 woman_dark WALK FRONT > woman_dark_front_defense 44088d9d 4449acf8 442ec12d
1 woman_dark DRIBBLE BACK > woman_dark_back_standing 44023452 444f2590 442ab8ce
1 woman_dark DRIBBLE SIDE > basket_woman_dark_02 43ff04ef 444e9a0d 442a8100
1 woman_dark DRIBBLE FRONT > woman_dark_front_defense 4402c6ce 444fccf8 442ec12d
1 woman_dark STEAL BACK > woman_dark_steal_back 4401cccd 44596000 4436c3f9
1 woman_dark STEAL SIDE > woman_dark_steal_side 4401cccd 44596000 44374f7c
1 woman_dark STEAL FRONT > woman_dark_steal_front 4401cccd 44596000 443704d8
1 woman_dark BLOCK BACK > woman_dark_block_back 4408e1d6 442cec5f 4429afbc
1 woman_dark BLOCK SIDE > woman_dark_block_side 440a1392 442585f5 44225459
1 woman_dark BLOCK FRONT > woman_dark_block_front 44099925 442db18b 442a8100
1 woman_dark REBOUND BACK > woman_dark_rebound_back 4401cccd 44596000 4426f62f
1 woman_dark REBOUND SIDE > woman_dark_rebound_side 4401cccd 44596000 4428de78
1 woman_dark REBOUND FRONT > woman_dark_rebound_front 4401cccd 44596000 44248264
1 woman_dark DUNK BACK > woman_dark_dunk_back_one_hand 440c518a 442af02c 4427c773
1 woman_dark DUNK SIDE > woman_dark_dunk_side_two_hand_gather 44089496 442c993d 442969fa
1 woman_dark DUNK FRONT > woman_dark_dunk_front_two_hand_power 440444dc 442dd669 442b5244
1 woman_dark SHOT_LOW BACK > woman_dark_shot_back_low 43fa3ca7 44446e9c 442fae58
1 woman_dark SHOT_LOW SIDE > woman_dark_shot_side_low 4409917e 44436c69 442ac6c1
1 woman_dark SHOT_LOW FRONT > woman_dark_shot_front_low 43fa0b4e 4444630b 442ac6c1
1 woman_dark SHOT_MID BACK > woman_dark_shot_back_mid 43f9e91b 44364aa7 442fae58
1 woman_dark SHOT_MID SIDE > woman_dark_shot_side_mid 4408d2c5 44379d1f 44292439
1 woman_dark SHOT_MID FRONT > woman_dark_shot_front_mid 43f8af3f 44284a28 4424c825
1 woman_dark SHOT_SET BACK > basket_woman_dark_form_back_set 43ff1198 442b49e5 4429322d
1 woman_dark SHOT_SET SIDE > basket_woman_dark_form_side_set 44046dd3 442703ca 4423b120
1 woman_dark SHOT_SET FRONT > basket_woman_dark_form_front_set 43f341c5 4426a4cd 4423804c
1 woman_dark RELEASE BACK > woman_dark_back_after_throw 4401cccd 44596000 4428a6aa
1 woman_dark RELEASE SIDE > basket_woman_dark_17 44024f70 4425d672 4423b120
1 woman_dark RELEASE FRONT > basket_woman_dark_15 43f0fa07 442c3a2a 442a502c
1 rooza IDLE BACK > basket_rooza_01 44023a97 444da102 4435f403
1 rooza IDLE SIDE > basket_rooza_02 44029ad5 444da101 4435f403
1 rooza IDLE FRONT > basket_rooza_00 440287ae 444da102 4435f403
1 rooza WAITING BACK > basket_rooza_01 44023a97 444da102 4435f403
1 rooza WAITING SIDE > basket_rooza_02 44029ad5 444da101 4435f403
1 rooza WAITING FRONT > basket_rooza_00 440287ae 444da102 4435f403
1 rooza WALK BACK > basket_rooza_01 44023a97 444da102 4435f403
1 rooza WALK SIDE > basket_rooza_02 44029ad5 444da101 4435f403
1 rooza WALK FRONT > basket_rooza_00 440287ae 444da102 4435f403
1 rooza DRIBBLE BACK > basket_rooza_01 43ff3a97 4453c102 4435f403
1 rooza DRIBBLE SIDE > basket_rooza_02 43ff9ad5 4453c101 4435f403
1 rooza DRIBBLE FRONT > basket_rooza_00 43ff87ae 4453c102 4435f403
1 rooza STEAL BACK > basket_rooza_19 440326b8 443c4c9b 443af7d7
1 rooza STEAL SIDE > basket_rooza_20 4402cd74 443e1b33 443cd736
1 rooza STEAL FRONT > basket_rooza_18 440330f2 443e1b33 443cd736
1 rooza BLOCK BACK > basket_rooza_highblock_back 440799ef 44306f31 442ddd06
1 rooza BLOCK SIDE > basket_rooza_highblock_side 44094c4d 4435899c 4433310a
1 rooza BLOCK FRONT > basket_rooza_highblock_front 44080ac0 442b92cd 4428a95a
1 rooza REBOUND BACK > basket_rooza_extra_07 43fcad29 44350274 44332d39
1 rooza REBOUND SIDE > basket_rooza_extra_08 43fc7edb 4435e09d 443414a4
1 rooza REBOUND FRONT > basket_rooza_extra_06 43fcad8b 4434c2fa 4432eb1a
1 rooza DUNK BACK > basket_rooza_22 4401552d 44345824 4432b983
1 rooza DUNK SIDE > basket_rooza_23 4401e778 4434bd2b 44332234
1 rooza DUNK FRONT > basket_rooza_21 43edb8d0 4433edcc 44324b50
1 rooza SHOT_LOW BACK > basket_rooza_10 43fa8d11 4450ffde 443ae74f
1 rooza SHOT_LOW SIDE > basket_rooza_11 4405a65c 444c0c06 443ae750
1 rooza SHOT_LOW FRONT > basket_rooza_09 43fa872b 4450ffde 443ae74f
1 rooza SHOT_MID BACK > basket_rooza_extra_01 43fa0000 444686b5 4434e083
1 rooza SHOT_MID SIDE > basket_rooza_extra_02 43fa0000 4448769c 44381b03
1 rooza SHOT_MID FRONT > basket_rooza_extra_00 43fa0000 444686b5 4434e083
1 rooza SHOT_SET BACK > basket_rooza_form_back_set 43fec0f8 44365567 44336452
1 rooza SHOT_SET SIDE > basket_rooza_form_side_set 4401d734 44371d51 44345140
1 rooza SHOT_SET FRONT > basket_rooza_form_front_set 43f256e6 44371b61 443327b6
1 rooza RELEASE BACK > basket_rooza_16 44010259 44370b5e 443585d0
1 rooza RELEASE SIDE > basket_rooza_17 4401f63c 443591da 4433fe9a
1 rooza RELEASE FRONT > basket_rooza_15 43ee8cef 4434b287 4433172e
1 nova IDLE BACK > nova_idle_back 4404ff95 444a741c 442ea91f
1 nova IDLE SIDE > basket_nova_02 44000240 444a58e8 442ea920
1 nova IDLE FRONT > nova_idle_front 440a8a92 44496ca5 442ea91f
1 nova WAITING BACK > nova_idle_back 4404ff95 444a741c 442ea91f
1 nova WAITING SIDE > basket_nova_02 44000240 444a58e8 442ea920
1 nova WAITING FRONT > nova_idle_front 440a8a92 44496ca5 442ea91f
1 nova WALK BACK > nova_idle_back 4404ff95 444a741c 442ea91f
1 nova WALK SIDE > basket_nova_02 44000240 444a58e8 442ea920
1 nova WALK FRONT > nova_idle_front 440a8a92 44496ca5 442ea91f
1 nova DRIBBLE BACK > nova_idle_back 4400ffca 4450941c 442ea91f
1 nova DRIBBLE SIDE > basket_nova_02 43fd0240 445078e8 442ea920
1 nova DRIBBLE FRONT > nova_idle_front 4403c549 444f8ca5 442ea91f
1 nova STEAL BACK > nova_steal_back 4401cccd 44596000 44404788
1 nova STEAL SIDE > nova_steal_side 4401cccd 44596000 443ec4ec
1 nova STEAL FRONT > nova_steal_front 4401cccd 44596000 443c8104
1 nova BLOCK BACK > nova_block_back 440cbdba 4428b6fb 4425997c
1 nova BLOCK SIDE > nova_block_side 440e83b9 442cc4c2 4429e750
1 nova BLOCK FRONT > nova_block_front 44091fda 442a54cf 442762f8
1 nova REBOUND BACK > nova_rebound_back 4401cccd 44596000 442ce615
1 nova REBOUND SIDE > nova_rebound_side 4401cccd 44596000 44279cf6
1 nova REBOUND FRONT > nova_rebound_front 4401cccd 44596000 441fbc2a
1 nova DUNK BACK > nova_dunk_back_one_hand 44099538 442e84f7 442b637a
1 nova DUNK SIDE > nova_dunk_side_two_hand_gather 440887d4 442ff0fd 442cc5de
1 nova DUNK FRONT > nova_dunk_front_two_hand_power 44036365 442c7e1c 4429edc2
1 nova SHOT_LOW BACK > nova_shot_back_low 43fa244c 444462c7 442feb4c
1 nova SHOT_LOW SIDE > nova_shot_side_low 44086f94 44464e33 442feb4c
1 nova SHOT_LOW FRONT > nova_shot_front_low 43f9ddb4 444684c6 442ec2e6
1 nova SHOT_MID BACK > nova_shot_back_mid 43fa0d76 443802e0 4431ae56
1 nova SHOT_MID SIDE > nova_shot_side_mid 4406d493 443b09e0 442d5a10
1 nova SHOT_MID FRONT > nova_shot_front_mid 43fa29d6 4437837f 442c788b
1 nova SHOT_SET BACK > basket_nova_form_back_set 44000cac 4431d796 442f8433
1 nova SHOT_SET SIDE > basket_nova_form_side_set 440791e2 44288dae 44250549
1 nova SHOT_SET FRONT > basket_nova_form_front_set 43f25cbc 4422dedb 441f7bbb
1 nova RELEASE BACK > nova_release_back 4401cccd 44596000 442ea91f
1 nova RELEASE SIDE > basket_nova_17 4400bdc6 442f3544 442d66f3
1 nova RELEASE FRONT > basket_nova_15 43f0f37b 442f3544 442d66f3
1 unicorn_32 IDLE BACK > basket_unicorn_32_01 44064764 444953d5 442c64f6
1 unicorn_32 IDLE SIDE > basket_unicorn_32_02 4404039b 444953d6 442c64f6
1 unicorn_32 IDLE FRONT > basket_unicorn_32_00 4406615a 444953d5 442c64f6
1 unicorn_32 WAITING BACK > basket_unicorn_32_01 44064764 444953d5 442c64f6
1 unicorn_32 WAITING SIDE > basket_unicorn_32_02 4404039b 444953d6 442c64f6
1 unicorn_32 WAITING FRONT > basket_unicorn_32_00 4406615a 444953d5 442c64f6
1 unicorn_32 WALK BACK > basket_unicorn_32_01 44064764 444953d5 442c64f6
1 unicorn_32 WALK SIDE > basket_unicorn_32_02 4404039b 444953d6 442c64f6
1 unicorn_32 WALK FRONT > basket_unicorn_32_00 4406615a 444953d5 442c64f6
1 unicorn_32 DRIBBLE BACK > basket_unicorn_32_01 4401a3b2 444f73d5 442c64f6
1 unicorn_32 DRIBBLE SIDE > basket_unicorn_32_02 440081ce 444f73d6 442c64f6
1 unicorn_32 DRIBBLE FRONT > basket_unicorn_32_00 4401b0ad 444f73d5 442c64f6
1 unicorn_32 STEAL BACK > basket_unicorn_32_19 440645e1 44365b9e 4434cfb0
1 unicorn_32 STEAL SIDE > basket_unicorn_32_20 4405c3cb 44365b9d 4434cfaf
1 unicorn_32 STEAL FRONT > basket_unicorn_32_18 4405d790 44365b9d 4434cfaf
1 unicorn_32 BLOCK BACK > basket_unicorn_32_highblock_back 440ddc44 441352cc 440f33fe
1 unicorn_32 BLOCK SIDE > basket_unicorn_32_highblock_side 440c1582 44252d93 4421f2a5
1 unicorn_32 BLOCK FRONT > basket_unicorn_32_highblock_front 440ca93e 441cbc53 441916e1
1 unicorn_32 REBOUND BACK > basket_unicorn_32_extra_07 43fde9fa 4421bf3b 441f1c88
1 unicorn_32 REBOUND SIDE > basket_unicorn_32_extra_08 43fdda32 442527e4 4422a98e
1 unicorn_32 REBOUND FRONT > basket_unicorn_32_extra_06 43fd6cc9 442527e4 4422a98e
1 unicorn_32 DUNK BACK > basket_unicorn_32_22 4404bf3b 442a6da1 442872ee
1 unicorn_32 DUNK SIDE > basket_unicorn_32_23 44036f84 442a6da1 442872ee
1 unicorn_32 DUNK FRONT > basket_unicorn_32_21 43e6fc47 4424d19a 4422a2d2
1 unicorn_32 SHOT_LOW BACK > basket_unicorn_32_10 43fae35c 444c62ce 442feb40
1 unicorn_32 SHOT_LOW SIDE > basket_unicorn_32_11 44094044 444764eb 443271ab
1 unicorn_32 SHOT_LOW FRONT > basket_unicorn_32_09 43facdf5 444d724d 443271ab
1 unicorn_32 SHOT_MID BACK > basket_unicorn_32_extra_01 43fa0000 4440a5c4 442b1448
1 unicorn_32 SHOT_MID SIDE > basket_unicorn_32_extra_02 43fa0000 4440a5c5 442b1448
1 unicorn_32 SHOT_MID FRONT > basket_unicorn_32_extra_00 43fa0000 4440a5c5 442b1448
1 unicorn_32 SHOT_SET BACK > basket_unicorn_32_form_back_set 4401b75a 44298954 4423303a
1 unicorn_32 SHOT_SET SIDE > basket_unicorn_32_form_side_set 44057dbd 442ca8f7 44272241
1 unicorn_32 SHOT_SET FRONT > basket_unicorn_32_form_front_set 43edcba6 442b0fb4 442480e7
1 unicorn_32 RELEASE BACK > basket_unicorn_32_16 4402ffd4 4427e3d8 4425d194
1 unicorn_32 RELEASE SIDE > basket_unicorn_32_17 4402c6c2 442b9f07 4429af68
1 unicorn_32 RELEASE FRONT > basket_unicorn_32_15 43e8b68c 4427e3d8 4425d194
1 coach_67 IDLE BACK > coach_67_back_standing 440833cb 4447cdbb 4428cfcf
1 coach_67 IDLE SIDE > basket_coach_67_02 4401d3cf 4447b71c 4428cfce
1 coach_67 IDLE FRONT > coach_67_front_defense 440dcbfe 444631ce 44276833
1 coach_67 WAITING BACK > coach_67_back_standing 440833cb 4447cdbb 4428cfcf
1 coach_67 WAITING SIDE > basket_coach_67_02 4401d3cf 4447b71c 4428cfce
1 coach_67 WAITING FRONT > coach_67_front_defense 440dcbfe 444631ce 44276833
1 coach_67 WALK BACK > coach_67_back_standing 440833cb 4447cdbb 4428cfcf
1 coach_67 WALK SIDE > basket_coach_67_02 4401d3cf 4447b71c 4428cfce
1 coach_67 WALK FRONT > coach_67_front_defense 440dcbfe 444631ce 44276833
1 coach_67 DRIBBLE BACK > coach_67_back_standing 440299e6 444dedbb 4428cfcf
1 coach_67 DRIBBLE SIDE > basket_coach_67_02 43fed3cf 444dd71c 4428cfce
1 coach_67 DRIBBLE FRONT > coach_67_front_defense 440565ff 444c51ce 44276833
1 coach_67 STEAL BACK > coach_67_steal_back 4401cccd 44596000 442feb68
1 coach_67 STEAL SIDE > coach_67_steal_side 4401cccd 44596000 442efe12
1 coach_67 STEAL FRONT > coach_67_steal_front 4401cccd 44596000 442f239c
1 coach_67 BLOCK BACK > coach_67_block_back 44093c04 442504ee 4420f205
1 coach_67 BLOCK SIDE > coach_67_block_side 440c79e8 441c3da9 44186ed1
1 coach_67 BLOCK FRONT > coach_67_block_front 440c16dc 4424a82b 44204569
1 coach_67 REBOUND BACK > coach_67_rebound_back 4401cccd 44596000 4420aa1a
1 coach_67 REBOUND SIDE > coach_67_rebound_side 4401cccd 44596000 4417b3d2
1 coach_67 REBOUND FRONT > coach_67_rebound_front 4401cccd 44596000 4415e056
1 coach_67 DUNK BACK > coach_67_dunk_back_one_hand 440ae096 4424a507 4420622e
1 coach_67 DUNK SIDE > coach_67_dunk_side_two_hand_gather 4409c012 4425eab6 442181dc
1 coach_67 DUNK FRONT > coach_67_dunk_front_two_hand_power 4404afe8 4424167c 4420622e
1 coach_67 SHOT_LOW BACK > coach_67_shot_back_mid 43fa0000 442fc49e 44283ff7
1 coach_67 SHOT_LOW SIDE > coach_67_shot_side_low 440b0f08 443e9d24 4421c9c8
1 coach_67 SHOT_LOW FRONT > coach_67_shot_front_low 43fa0c47 44463838 442e264e
1 coach_67 SHOT_MID BACK > coach_67_shot_back_mid 43fa0000 44309180 44283ff7
1 coach_67 SHOT_MID SIDE > coach_67_shot_side_mid 4409c4d4 4435924e 44260099
1 coach_67 SHOT_MID FRONT > coach_67_shot_front_mid 43fa0c3c 44336918 44269070
1 coach_67 SHOT_SET BACK > basket_coach_67_form_back_set 44006788 4426ad21 44233fc6
1 coach_67 SHOT_SET SIDE > basket_coach_67_form_side_set 44085663 442b70ca 4427277a
1 coach_67 SHOT_SET FRONT > basket_coach_67_form_front_set 43f16faa 441e728a 4419f330
1 coach_67 RELEASE BACK > coach_67_back_after_throw 4401cccd 44596000 44195c28
1 coach_67 RELEASE SIDE > basket_coach_67_17 44029131 44240029 4421c9c8
1 coach_67 RELEASE FRONT > basket_coach_67_15 43e996bc 442d7d4a 442b9f04
1 zephyr IDLE BACK > basket_comet_ground_01 43fa0000 44477f3a 4429d3b9
1 zephyr IDLE SIDE > basket_comet_ground_02 440420bf 44472796 44297c15
1 zephyr IDLE FRONT > basket_comet_ground_00 43fa0000 44472796 44297c15
1 zephyr WAITING BACK > basket_comet_ground_01 43fa0000 44477f3a 4429d3b9
1 zephyr WAITING SIDE > basket_comet_ground_02 440420bf 44472796 44297c15
1 zephyr WAITING FRONT > basket_comet_ground_00 43fa0000 44472796 44297c15
1 zephyr WALK BACK > basket_comet_ground_01 43fa0000 44477f3a 4429d3b9
1 zephyr WALK SIDE > basket_comet_ground_02 440420bf 44472796 44297c15
1 zephyr WALK FRONT > basket_comet_ground_00 43fa0000 44472796 44297c15
1 zephyr DRIBBLE BACK > basket_comet_ground_22 43fd0000 4451ca18 44310618
1 zephyr DRIBBLE SIDE > basket_comet_ground_23 4400ce03 4452b9c1 44302905
1 zephyr DRIBBLE FRONT > basket_comet_ground_21 43fd0000 4451200d 442e23d7
1 zephyr STEAL BACK > basket_comet_ground_19 43fa0000 444e2cca 44310eb5
1 zephyr STEAL SIDE > basket_comet_ground_20 44049c06 444d2654 4430b598
1 zephyr STEAL FRONT > basket_comet_ground_18 43fa0000 444ff2ac 44354eac
1 zephyr BLOCK BACK > zephyr_block_back 440d1d2f 442fd87b 442c214d
1 zephyr BLOCK SIDE > zephyr_block_side 440c5085 442e6585 442ad3f0
1 zephyr BLOCK FRONT > zephyr_block_front 43e9214a 441f6efa 441bfb8e
1 zephyr REBOUND BACK > zephyr_rebound_back 4401cccd 44596000 442b5948
1 zephyr REBOUND SIDE > zephyr_rebound_side 4401cccd 44596000 441aae30
1 zephyr REBOUND FRONT > zephyr_rebound_front 4401cccd 44596000 4426667d
1 zephyr DUNK BACK > zephyr_dunk_back_one_hand 440a5833 4415bb17 44104340
1 zephyr DUNK SIDE > zephyr_dunk_side_two_hand_gather 440e96d5 442a98f1 442623d0
1 zephyr DUNK FRONT > zephyr_dunk_front_two_hand_power 43fb4010 4423765f 441e964a
1 zephyr SHOT_LOW BACK > basket_comet_ground_10 43fa0000 444c3165 442fd4aa
1 zephyr SHOT_LOW SIDE > basket_comet_ground_11 4404a182 44494111 442ae2f3
1 zephyr SHOT_LOW FRONT > basket_comet_ground_09 43fa0000 444c30b2 442fd302
1 zephyr SHOT_MID BACK > basket_comet_ground_13 43fa0000 443c97da 44297c24
1 zephyr SHOT_MID SIDE > basket_comet_ground_14 440420be 443c1435 4428f87f
1 zephyr SHOT_MID FRONT > basket_comet_ground_12 43fa0000 443c1435 4428f87f
1 zephyr SHOT_SET BACK > basket_zephyr_wings_set_back 43fd7354 442c2eac 4427276c
1 zephyr SHOT_SET SIDE > basket_zephyr_wings_set_side 440335ce 4427a974 44166405
1 zephyr SHOT_SET FRONT > basket_zephyr_wings_set_front 43f4d8bd 44245c4c 441b3c76
1 zephyr RELEASE BACK > basket_zephyr_wings_release_back 44039178 44287421 44261c32
1 zephyr RELEASE SIDE > basket_zephyr_wings_release_side 44022433 4428700a 4422b96f
1 zephyr RELEASE FRONT > basket_zephyr_wings_release_front 43ea7db8 44287616 44253c74
1 kyra IDLE BACK > basket_gaya_ground_01 43fa0000 4449579e 442e1281
1 kyra IDLE SIDE > basket_gaya_ground_02 4406b17c 4448c638 442d811c
1 kyra IDLE FRONT > basket_gaya_ground_00 43fa0000 4448f6b0 442db193
1 kyra WAITING BACK > basket_gaya_ground_01 43fa0000 4449579e 442e1281
1 kyra WAITING SIDE > basket_gaya_ground_02 4406b17c 4448c638 442d811c
1 kyra WAITING FRONT > basket_gaya_ground_00 43fa0000 4448f6b0 442db193
1 kyra WALK BACK > basket_gaya_ground_01 43fa0000 4449579e 442e1281
1 kyra WALK SIDE > basket_gaya_ground_02 4406b17c 4448c638 442d811c
1 kyra WALK FRONT > basket_gaya_ground_00 43fa0000 4448f6b0 442db193
1 kyra DRIBBLE BACK > basket_gaya_ground_22 43fd0000 4456b8e2 443bb026
1 kyra DRIBBLE SIDE > basket_gaya_ground_23 4401d5ee 4455130e 443924c6
1 kyra DRIBBLE FRONT > basket_gaya_ground_21 43fd0000 4454c75e 443785c2
1 kyra STEAL BACK > basket_gaya_ground_19 43fa0000 445012a5 443a4109
1 kyra STEAL SIDE > basket_gaya_ground_20 44060f74 44509ed4 443c312f
1 kyra STEAL FRONT > basket_gaya_ground_18 43fa0000 444faa6b 4439cf6e
1 kyra BLOCK BACK > basket_kyra_wings_highblock_back 44036110 442aa827 44279b1b
1 kyra BLOCK SIDE > basket_kyra_wings_highblock_side 440bc04f 44268c0f 4413b244
1 kyra BLOCK FRONT > basket_kyra_wings_highblock_front 44076047 4418c585 4414e560
1 kyra REBOUND BACK > basket_kyra_wings_rebound_back 43fd19a1 442821ae 4425514e
1 kyra REBOUND SIDE > basket_kyra_wings_rebound_side 43fc6ae2 442de82c 4418e1f8
1 kyra REBOUND FRONT > basket_kyra_wings_rebound_front 43fd329a 4425aeb9 441f0a3e
1 kyra DUNK BACK > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK SIDE > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK FRONT > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra SHOT_LOW BACK > basket_gaya_ground_10 43fa0000 444ea536 44348262
1 kyra SHOT_LOW SIDE > basket_gaya_ground_11 440652dc 444db4d0 44349128
1 kyra SHOT_LOW FRONT > basket_gaya_ground_09 43fa0000 444cf0f8 4432ce24
1 kyra SHOT_MID BACK > basket_gaya_ground_13 43fa0000 443f852d 442de206
1 kyra SHOT_MID SIDE > basket_gaya_ground_14 4406b17e 443ef3c3 442d509c
1 kyra SHOT_MID FRONT > basket_gaya_ground_12 43fa0000 443f243c 442d8115
1 kyra SHOT_SET BACK > basket_kyra_wings_set_back 43ffed5a 442fa0eb 4423c5e4
1 kyra SHOT_SET SIDE > basket_kyra_wings_set_side 44030e78 443020d4 441fce0f
1 kyra SHOT_SET FRONT > basket_kyra_wings_set_front 43f32007 442d197c 44208a26
1 kyra RELEASE BACK > basket_kyra_wings_release_back 4401f23c 442abeae 44234bbe
1 kyra RELEASE SIDE > basket_kyra_wings_release_side 4400ef53 442abd20 441e8170
1 kyra RELEASE FRONT > basket_kyra_wings_release_front 43ed82a4 442abf41 4424fc77
1 kyra_original IDLE BACK > basket_kyra_original_01 43fa0000 444a0a80 44303648
1 kyra_original IDLE SIDE > basket_kyra_original_02 44063a50 444960e0 442f8ca8
1 kyra_original IDLE FRONT > basket_kyra_original_00 43fa0000 4449d1ea 442ffdb2
1 kyra_original WAITING BACK > basket_kyra_original_01 43fa0000 444a0a80 44303648
1 kyra_original WAITING SIDE > basket_kyra_original_02 44063a50 444960e0 442f8ca8
1 kyra_original WAITING FRONT > basket_kyra_original_00 43fa0000 4449d1ea 442ffdb2
1 kyra_original WALK BACK > basket_kyra_original_01 43fa0000 444a0a80 44303648
1 kyra_original WALK SIDE > basket_kyra_original_02 44063a50 444960e0 442f8ca8
1 kyra_original WALK FRONT > basket_kyra_original_00 43fa0000 4449d1ea 442ffdb2
1 kyra_original DRIBBLE BACK > basket_kyra_original_01 43fd0000 44502a80 44303648
1 kyra_original DRIBBLE SIDE > basket_kyra_original_02 44019d28 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT > basket_kyra_original_00 43fd0000 444ff1ea 442ffdb2
1 kyra_original STEAL BACK > basket_kyra_original_19 43fa0000 4450ca63 443aa9fc
1 kyra_original STEAL SIDE > basket_kyra_original_20 44063a50 444e8262 44362c34
1 kyra_original STEAL FRONT > basket_kyra_original_18 43fa0000 445146d7 443b8b88
1 kyra_original BLOCK BACK > basket_kyra_original_highblock_back 440290fb 442d2545 442a471e
1 kyra_original BLOCK SIDE > basket_kyra_original_highblock_side 440145c8 4429f3ee 4426e534
1 kyra_original BLOCK FRONT > basket_kyra_original_highblock_front 4407e261 44315ef5 442eba94
1 kyra_original REBOUND BACK > basket_kyra_original_31 43fa0000 444e8018 4439435f
1 kyra_original REBOUND SIDE > basket_kyra_original_32 44086ff7 444a121a 442fbf94
1 kyra_original REBOUND FRONT > basket_kyra_original_30 43fa0000 444cb484 44348ada
1 kyra_original DUNK BACK > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK SIDE > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK FRONT > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original SHOT_LOW BACK > basket_kyra_original_10 43fa0000 444e41dd 4435bb12
1 kyra_original SHOT_LOW SIDE > basket_kyra_original_11 44063a51 444d2751 4434a086
1 kyra_original SHOT_LOW FRONT > basket_kyra_original_09 43fa0000 444eb2e1 44362c16
1 kyra_original SHOT_MID BACK > basket_kyra_original_25 43fa0000 44457897 4436d5ab
1 kyra_original SHOT_MID SIDE > basket_kyra_original_26 4407128f 4442b5c1 4432bbd6
1 kyra_original SHOT_MID FRONT > basket_kyra_original_24 43fa0000 4445b120 44370e34
1 kyra_original SHOT_SET BACK > basket_kyra_original_form_back_set 43fff548 44319802 442f482a
1 kyra_original SHOT_SET SIDE > basket_kyra_original_form_side_set 4401f1d9 443287ac 4430351b
1 kyra_original SHOT_SET FRONT > basket_kyra_original_form_front_set 43f13718 442dd01a 4429ccc3
1 kyra_original RELEASE BACK > basket_kyra_original_16 43fa0000 44307471 442d5795
1 kyra_original RELEASE SIDE > basket_kyra_original_17 44063a52 44303bde 442d1f02
1 kyra_original RELEASE FRONT > basket_kyra_original_15 43fa0000 44307471 442d5795
1 flare IDLE BACK > flare_back_standing 440aa428 44469ab8 4425a98a
1 flare IDLE SIDE > basket_flare_02 44016e0d 44477580 44283dff
1 flare IDLE FRONT > flare_front_defense 440ff6d6 4446d738 4428cf4c
1 flare WAITING BACK > flare_back_standing 440aa428 44469ab8 4425a98a
1 flare WAITING SIDE > basket_flare_02 44016e0d 44477580 44283dff
1 flare WAITING FRONT > flare_front_defense 440ff6d6 4446d738 4428cf4c
1 flare WALK BACK > flare_back_standing 440aa428 44469ab8 4425a98a
1 flare WALK SIDE > basket_flare_02 44016e0d 44477580 44283dff
1 flare WALK FRONT > flare_front_defense 440ff6d6 4446d738 4428cf4c
1 flare DRIBBLE BACK > flare_back_standing 4403d214 444cbab8 4425a98a
1 flare DRIBBLE SIDE > basket_flare_02 43fe6e0d 444d9580 44283dff
1 flare DRIBBLE FRONT > flare_front_defense 44067b6b 444cf738 4428cf4c
1 flare STEAL BACK > flare_steal_back 4401cccd 44596000 442e7c4c
1 flare STEAL SIDE > flare_steal_side 4401cccd 44596000 4435948c
1 flare STEAL FRONT > flare_steal_front 4401cccd 44596000 44366e7f
1 flare BLOCK BACK > flare_block_back 440bedad 4420453f 441a9ecb
1 flare BLOCK SIDE > flare_block_side 440e717f 441d8417 441810f2
1 flare BLOCK FRONT > flare_block_front 440dc2bc 4427387f 44224858
1 flare REBOUND BACK > flare_rebound_back 4401cccd 44596000 441c271a
1 flare REBOUND SIDE > flare_rebound_side 4401cccd 44596000 44177fa4
1 flare REBOUND FRONT > flare_rebound_front 4401cccd 44596000 4411d2a4
1 flare DUNK BACK > flare_dunk_back_one_hand 440e43ef 44235230 441fba7e
1 flare DUNK SIDE > flare_dunk_side_two_hand_gather 440b2a4b 4425b763 4420dd18
1 flare DUNK FRONT > flare_dunk_front_two_hand_power 4404c6d9 4423e3af 441fba7f
1 flare SHOT_LOW BACK > flare_shot_back_low 43fa1122 44436f74 442da259
1 flare SHOT_LOW SIDE > flare_shot_side_low 440dd259 4440a1e6 4425677f
1 flare SHOT_LOW FRONT > flare_shot_front_low 43fa10ce 4445f8ad 442da258
1 flare SHOT_MID BACK > flare_shot_back_mid 43fa0000 4435721c 442da258
1 flare SHOT_MID SIDE > flare_shot_side_mid 440985c3 443684dd 4426d2be
1 flare SHOT_MID FRONT > flare_shot_front_mid 43fa121e 44322dc6 4424d632
1 flare SHOT_SET BACK > basket_flare_form_back_set 4400a4b5 441fcc4f 441c52b2
1 flare SHOT_SET SIDE > basket_flare_form_side_set 440a8816 442734ca 4423c220
1 flare SHOT_SET FRONT > basket_flare_form_front_set 43f21e17 4424d828 4421a884
1 flare RELEASE BACK > flare_back_after_throw 4401cccd 44596000 441ebc38
1 flare RELEASE SIDE > basket_flare_17 44035d6b 442361dc 442125be
1 flare RELEASE FRONT > basket_flare_15 43e8a744 442361dc 442125be
1 ace_23 IDLE BACK > basket_ace_23_01 4402cb7d 444cd248 443428a0
1 ace_23 IDLE SIDE > basket_ace_23_02 440069c1 444b4eda 4430cbab
1 ace_23 IDLE FRONT > basket_ace_23_00 44035b80 444cd248 443428a0
1 ace_23 WAITING BACK > basket_ace_23_01 4402cb7d 444cd248 443428a0
1 ace_23 WAITING SIDE > basket_ace_23_02 440069c1 444b4eda 4430cbab
1 ace_23 WAITING FRONT > basket_ace_23_00 44035b80 444cd248 443428a0
1 ace_23 WALK BACK > basket_ace_23_01 4402cb7d 444cd248 443428a0
1 ace_23 WALK SIDE > basket_ace_23_02 440069c1 444b4eda 4430cbab
1 ace_23 WALK FRONT > basket_ace_23_00 44035b80 444cd248 443428a0
1 ace_23 DRIBBLE BACK > basket_ace_23_01 43ffcb7d 4452f248 443428a0
1 ace_23 DRIBBLE SIDE > basket_ace_23_02 43fd69c1 44516eda 4430cbab
1 ace_23 DRIBBLE FRONT > basket_ace_23_00 44002dc0 4452f248 443428a0
1 ace_23 STEAL BACK > basket_ace_23_19 44046259 443ca6d1 443b5553
1 ace_23 STEAL SIDE > basket_ace_23_20 44043762 443ca6d1 443b5553
1 ace_23 STEAL FRONT > basket_ace_23_18 440328c0 443f5017 443e174e
1 ace_23 BLOCK BACK > basket_ace_23_highblock_back 44074905 4428cf2e 4425ceda
1 ace_23 BLOCK SIDE > basket_ace_23_highblock_side 440cee2b 442de6fe 442b0436
1 ace_23 BLOCK FRONT > basket_ace_23_highblock_front 4405fd71 442c4df4 442955c0
1 ace_23 REBOUND BACK > basket_ace_23_extra_07 43fcd287 4432f062 44310511
1 ace_23 REBOUND SIDE > basket_ace_23_extra_08 43fc9d14 4433277c 44313e76
1 ace_23 REBOUND FRONT > basket_ace_23_extra_06 43fd382f 442dfd0f 442bdcf0
1 ace_23 DUNK BACK > basket_ace_23_22 4401ea22 44327b95 4430cbac
1 ace_23 DUNK SIDE > basket_ace_23_23 44026584 44327b95 4430cbac
1 ace_23 DUNK FRONT > basket_ace_23_21 43ec5f01 44327b95 4430cbac
1 ace_23 SHOT_LOW BACK > basket_ace_23_10 43fa9740 4450551d 443950c0
1 ace_23 SHOT_LOW SIDE > basket_ace_23_11 44048c7a 444b2c69 443950c0
1 ace_23 SHOT_LOW FRONT > basket_ace_23_09 43fa9c82 4450551d 443950c0
1 ace_23 SHOT_MID BACK > basket_ace_23_extra_01 43fa0000 44456c2f 443309a4
1 ace_23 SHOT_MID SIDE > basket_ace_23_extra_02 43fa0000 44456c2f 443309a4
1 ace_23 SHOT_MID FRONT > basket_ace_23_extra_00 43fa0000 44456c30 443309a4
1 ace_23 SHOT_SET BACK > basket_ace_23_form_back_set 440166c5 4432c4ca 442e6586
1 ace_23 SHOT_SET SIDE > basket_ace_23_form_side_set 4401572d 442f8f4c 442b30bf
1 ace_23 SHOT_SET FRONT > basket_ace_23_form_front_set 43f1e57c 4431db2e 442d12e2
1 ace_23 RELEASE BACK > basket_ace_23_16 44018ee2 443051b4 442e8db4
1 ace_23 RELEASE SIDE > basket_ace_23_17 44011e44 443051b4 442e8db4
1 ace_23 RELEASE FRONT > basket_ace_23_15 43efeb24 4436292e 44349b6b
1 buddy_23 IDLE BACK > basket_buddy_23_01 44022d94 444fbf63 443aa94e
1 buddy_23 IDLE SIDE > basket_buddy_23_02 4403ada8 444fbf63 443aa94e
1 buddy_23 IDLE FRONT > basket_buddy_23_00 4403bb8e 444fbf63 443aa94e
1 buddy_23 WAITING BACK > basket_buddy_23_01 44022d94 444fbf63 443aa94e
1 buddy_23 WAITING SIDE > basket_buddy_23_02 4403ada8 444fbf63 443aa94e
1 buddy_23 WAITING FRONT > basket_buddy_23_00 4403bb8e 444fbf63 443aa94e
1 buddy_23 WALK BACK > basket_buddy_23_01 44022d94 444fbf63 443aa94e
1 buddy_23 WALK SIDE > basket_buddy_23_02 4403ada8 444fbf63 443aa94e
1 buddy_23 WALK FRONT > basket_buddy_23_00 4403bb8e 444fbf63 443aa94e
1 buddy_23 DRIBBLE BACK > basket_buddy_23_01 43ff2d94 4455df63 443aa94e
1 buddy_23 DRIBBLE SIDE > basket_buddy_23_02 440056d4 4455df63 443aa94e
1 buddy_23 DRIBBLE FRONT > basket_buddy_23_00 44005dc7 4455df63 443aa94e
1 buddy_23 STEAL BACK > basket_buddy_23_19 4403b83d 4441ec35 4440cba8
1 buddy_23 STEAL SIDE > basket_buddy_23_20 44041b8e 4441ec35 4440cba8
1 buddy_23 STEAL FRONT > basket_buddy_23_18 44031516 4441ec35 4440cba8
1 buddy_23 BLOCK BACK > basket_buddy_23_highblock_back 44080741 442ee482 442c3a5e
1 buddy_23 BLOCK SIDE > basket_buddy_23_highblock_side 4408df1d 442efff5 442c513f
1 buddy_23 BLOCK FRONT > basket_buddy_23_highblock_front 44068bbb 442b6039 4428690e
1 buddy_23 REBOUND BACK > basket_buddy_23_extra_07 43fcb21e 443562cd 44339196
1 buddy_23 REBOUND SIDE > basket_buddy_23_extra_08 43fcb1e6 443275bf 44308552
1 buddy_23 REBOUND FRONT > basket_buddy_23_extra_06 43fc8d8d 443562cd 44339196
1 buddy_23 DUNK BACK > basket_buddy_23_22 440207d5 44393a7b 4437c934
1 buddy_23 DUNK SIDE > basket_buddy_23_23 440265ee 44393a7b 4437c934
1 buddy_23 DUNK FRONT > basket_buddy_23_21 43ee3de0 443549cd 4433b3f0
1 buddy_23 SHOT_LOW BACK > basket_buddy_23_10 43fa7f9a 4452bfe1 443f11ff
1 buddy_23 SHOT_LOW SIDE > basket_buddy_23_11 4404cbe3 444c70de 443b9eac
1 buddy_23 SHOT_LOW FRONT > basket_buddy_23_09 43fa82df 4452bfe1 443f11ff
1 buddy_23 SHOT_MID BACK > basket_buddy_23_extra_01 43fa0000 4447bb23 4436e28f
1 buddy_23 SHOT_MID SIDE > basket_buddy_23_extra_02 43fa0000 44496bf6 4439b3f0
1 buddy_23 SHOT_MID FRONT > basket_buddy_23_extra_00 43fa0000 4445de24 4433c791
1 buddy_23 SHOT_SET BACK > basket_buddy_23_form_back_set 4401df43 4436109b 4432c37a
1 buddy_23 SHOT_SET SIDE > basket_buddy_23_form_side_set 4405b72a 443ad7f8 44376bf7
1 buddy_23 SHOT_SET FRONT > basket_buddy_23_form_front_set 43f0bbae 44328c6a 442daf08
1 buddy_23 RELEASE BACK > basket_buddy_23_16 44023ffd 443760ec 4435de78
1 buddy_23 RELEASE SIDE > basket_buddy_23_17 4401e601 443760ec 4435de78
1 buddy_23 RELEASE FRONT > basket_buddy_23_15 43ef088e 443760ec 4435de78
1 - IDLE BACK > - 4401cccd 44596000 44450000
1 - IDLE SIDE > - 4401cccd 44596000 44450000
1 - IDLE FRONT > - 4401cccd 44596000 44450000
1 - WAITING BACK > - 4401cccd 44596000 44450000
1 - WAITING SIDE > - 4401cccd 44596000 44450000
1 - WAITING FRONT > - 4401cccd 44596000 44450000
1 - WALK BACK > - 4401cccd 44596000 44450000
1 - WALK SIDE > - 4401cccd 44596000 44450000
1 - WALK FRONT > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT > - 4401cccd 44596000 44450000
1 - STEAL BACK > - 4401cccd 44596000 44450000
1 - STEAL SIDE > - 4401cccd 44596000 44450000
1 - STEAL FRONT > - 4401cccd 44596000 44450000
1 - BLOCK BACK > - 4401cccd 44596000 44450000
1 - BLOCK SIDE > - 4401cccd 44596000 44450000
1 - BLOCK FRONT > - 4401cccd 44596000 44450000
1 - REBOUND BACK > - 4401cccd 44596000 44450000
1 - REBOUND SIDE > - 4401cccd 44596000 44450000
1 - REBOUND FRONT > - 4401cccd 44596000 44450000
1 - DUNK BACK > - 4401cccd 44596000 44450000
1 - DUNK SIDE > - 4401cccd 44596000 44450000
1 - DUNK FRONT > - 4401cccd 44596000 44450000
1 - SHOT_LOW BACK > - 4401cccd 44596000 44450000
1 - SHOT_LOW SIDE > - 4401cccd 44596000 44450000
1 - SHOT_LOW FRONT > - 4401cccd 44596000 44450000
1 - SHOT_MID BACK > - 4401cccd 44596000 44450000
1 - SHOT_MID SIDE > - 4401cccd 44596000 44450000
1 - SHOT_MID FRONT > - 4401cccd 44596000 44450000
1 - SHOT_SET BACK > - 4401cccd 44596000 44450000
1 - SHOT_SET SIDE > - 4401cccd 44596000 44450000
1 - SHOT_SET FRONT > - 4401cccd 44596000 44450000
1 - RELEASE BACK > - 4401cccd 44596000 44450000
1 - RELEASE SIDE > - 4401cccd 44596000 44450000
1 - RELEASE FRONT > - 4401cccd 44596000 44450000
1 minik IDLE BACK > - 4401cccd 44596000 44450000
1 minik IDLE SIDE > - 4401cccd 44596000 44450000
1 minik IDLE FRONT > - 4401cccd 44596000 44450000
1 minik WAITING BACK > - 4401cccd 44596000 44450000
1 minik WAITING SIDE > - 4401cccd 44596000 44450000
1 minik WAITING FRONT > - 4401cccd 44596000 44450000
1 minik WALK BACK > - 4401cccd 44596000 44450000
1 minik WALK SIDE > - 4401cccd 44596000 44450000
1 minik WALK FRONT > - 4401cccd 44596000 44450000
1 minik DRIBBLE BACK > - 4401cccd 44596000 44450000
1 minik DRIBBLE SIDE > - 4401cccd 44596000 44450000
1 minik DRIBBLE FRONT > - 4401cccd 44596000 44450000
1 minik STEAL BACK > - 4401cccd 44596000 44450000
1 minik STEAL SIDE > - 4401cccd 44596000 44450000
1 minik STEAL FRONT > - 4401cccd 44596000 44450000
1 minik BLOCK BACK > - 4401cccd 44596000 44450000
1 minik BLOCK SIDE > - 4401cccd 44596000 44450000
1 minik BLOCK FRONT > - 4401cccd 44596000 44450000
1 minik REBOUND BACK > - 4401cccd 44596000 44450000
1 minik REBOUND SIDE > - 4401cccd 44596000 44450000
1 minik REBOUND FRONT > - 4401cccd 44596000 44450000
1 minik DUNK BACK > - 4401cccd 44596000 44450000
1 minik DUNK SIDE > - 4401cccd 44596000 44450000
1 minik DUNK FRONT > - 4401cccd 44596000 44450000
1 minik SHOT_LOW BACK > - 4401cccd 44596000 44450000
1 minik SHOT_LOW SIDE > - 4401cccd 44596000 44450000
1 minik SHOT_LOW FRONT > - 4401cccd 44596000 44450000
1 minik SHOT_MID BACK > - 4401cccd 44596000 44450000
1 minik SHOT_MID SIDE > - 4401cccd 44596000 44450000
1 minik SHOT_MID FRONT > - 4401cccd 44596000 44450000
1 minik SHOT_SET BACK > - 4401cccd 44596000 44450000
1 minik SHOT_SET SIDE > - 4401cccd 44596000 44450000
1 minik SHOT_SET FRONT > - 4401cccd 44596000 44450000
1 minik RELEASE BACK > - 4401cccd 44596000 44450000
1 minik RELEASE SIDE > - 4401cccd 44596000 44450000
1 minik RELEASE FRONT > - 4401cccd 44596000 44450000
1 woman_dark IDLE BACK mir=1 > woman_dark_back_standing 43e52eb8 44490590 442ab8ce
1 woman_dark IDLE SIDE mir=1 > basket_woman_dark_02 43eff622 44487a0d 442a8100
1 woman_dark IDLE FRONT mir=1 > woman_dark_front_defense 43e2e4c6 4449acf8 442ec12d
1 woman_dark DRIBBLE BACK mir=1 > woman_dark_back_standing 44023452 444f2590 442ab8ce
1 woman_dark DRIBBLE SIDE mir=1 > basket_woman_dark_02 43ff04ef 444e9a0d 442a8100
1 woman_dark DRIBBLE FRONT mir=1 > woman_dark_front_defense 4402c6ce 444fccf8 442ec12d
1 woman_dark SHOT_SET BACK mir=1 > basket_woman_dark_form_back_set 43f4ee68 442b49e5 4429322d
1 woman_dark SHOT_SET SIDE mir=1 > basket_woman_dark_form_side_set 43eb245a 442703ca 4423b120
1 woman_dark SHOT_SET FRONT mir=1 > basket_woman_dark_form_front_set 44005f1e 4426a4cd 4423804c
1 woman_dark STEAL BACK mir=1 > woman_dark_steal_back 43f06666 44596000 4436c3f9
1 woman_dark STEAL SIDE mir=1 > woman_dark_steal_side 43f06666 44596000 44374f7c
1 woman_dark STEAL FRONT mir=1 > woman_dark_steal_front 43f06666 44596000 443704d8
1 woman_dark DUNK BACK mir=1 > woman_dark_dunk_back_one_hand 43db5cec 442af02c 4427c773
1 woman_dark DUNK SIDE mir=1 > woman_dark_dunk_side_two_hand_gather 43e2d6d4 442c993d 442969fa
1 woman_dark DUNK FRONT mir=1 > woman_dark_dunk_front_two_hand_power 43eb7648 442dd669 442b5244
1 woman_dark RELEASE BACK mir=1 > woman_dark_back_after_throw 43f06666 44596000 4428a6aa
1 woman_dark RELEASE SIDE mir=1 > basket_woman_dark_17 43ef6120 4425d672 4423b120
1 woman_dark RELEASE FRONT mir=1 > basket_woman_dark_15 440182fc 442c3a2a 442a502c
1 woman_dark IDLE BACK hs=-1 > woman_dark_back_standing 43e52eb8 44490590 442ab8ce
1 woman_dark IDLE SIDE hs=-1 > basket_woman_dark_02 43eff622 44487a0d 442a8100
1 woman_dark IDLE FRONT hs=-1 > woman_dark_front_defense 43e2e4c6 4449acf8 442ec12d
1 woman_dark DRIBBLE BACK hs=-1 > woman_dark_back_standing 43ef975c 444f2590 442ab8ce
1 woman_dark DRIBBLE SIDE hs=-1 > basket_woman_dark_02 43f4fb11 444e9a0d 442a8100
1 woman_dark DRIBBLE FRONT hs=-1 > woman_dark_front_defense 43ee7263 444fccf8 442ec12d
1 woman_dark SHOT_LOW BACK hs=-1 > woman_dark_shot_back_low 43fa3ca7 44446e9c 442fae58
1 woman_dark SHOT_LOW SIDE hs=-1 > woman_dark_shot_side_low 4409917e 44436c69 442ac6c1
1 woman_dark SHOT_LOW FRONT hs=-1 > woman_dark_shot_front_low 43fa0b4e 4444630b 442ac6c1
1 woman_dark IDLE BACK mv=1 loco=0 > basket_woman_dark_05 4401f0e4 44487a0d 442a8100
1 woman_dark IDLE BACK mv=1 loco=1 > basket_woman_dark_06 4402b48d 44487a0d 442a8100
1 woman_dark IDLE BACK mv=1 loco=2 > basket_woman_dark_05 4401f0e4 44487a0d 442a8100
1 woman_dark IDLE BACK mv=1 loco=5 > basket_woman_dark_06 4402b48d 44487a0d 442a8100
1 woman_dark IDLE SIDE mv=1 loco=0 > basket_woman_dark_07 4405c44d 444aedd9 442ff41a
1 woman_dark IDLE SIDE mv=1 loco=1 > basket_woman_dark_08 4405f3af 444aaf11 442f6897
1 woman_dark IDLE SIDE mv=1 loco=2 > basket_woman_dark_07 4405c44d 444aedd9 442ff41a
1 woman_dark IDLE SIDE mv=1 loco=5 > basket_woman_dark_08 4405f3af 444aaf11 442f6897
1 woman_dark IDLE FRONT mv=1 loco=0 > basket_woman_dark_03 440174c4 444a8642 442f0de8
1 woman_dark IDLE FRONT mv=1 loco=1 > basket_woman_dark_04 44018028 444abec3 442f8b78
1 woman_dark IDLE FRONT mv=1 loco=2 > basket_woman_dark_03 440174c4 444a8642 442f0de8
1 woman_dark IDLE FRONT mv=1 loco=5 > basket_woman_dark_04 44018028 444abec3 442f8b78
1 woman_dark WALK BACK mv=1 loco=0 > basket_woman_dark_05 4401f0e4 44487a0d 442a8100
1 woman_dark WALK BACK mv=1 loco=1 > basket_woman_dark_06 4402b48d 44487a0d 442a8100
1 woman_dark WALK BACK mv=1 loco=2 > basket_woman_dark_05 4401f0e4 44487a0d 442a8100
1 woman_dark WALK BACK mv=1 loco=5 > basket_woman_dark_06 4402b48d 44487a0d 442a8100
1 woman_dark WALK SIDE mv=1 loco=0 > basket_woman_dark_07 4405c44d 444aedd9 442ff41a
1 woman_dark WALK SIDE mv=1 loco=1 > basket_woman_dark_08 4405f3af 444aaf11 442f6897
1 woman_dark WALK SIDE mv=1 loco=2 > basket_woman_dark_07 4405c44d 444aedd9 442ff41a
1 woman_dark WALK SIDE mv=1 loco=5 > basket_woman_dark_08 4405f3af 444aaf11 442f6897
1 woman_dark WALK FRONT mv=1 loco=0 > basket_woman_dark_03 440174c4 444a8642 442f0de8
1 woman_dark WALK FRONT mv=1 loco=1 > basket_woman_dark_04 44018028 444abec3 442f8b78
1 woman_dark WALK FRONT mv=1 loco=2 > basket_woman_dark_03 440174c4 444a8642 442f0de8
1 woman_dark WALK FRONT mv=1 loco=5 > basket_woman_dark_04 44018028 444abec3 442f8b78
1 woman_dark DRIBBLE BACK mv=1 loco=0 > basket_woman_dark_05 43fef0e4 444e9a0d 442a8100
1 woman_dark DRIBBLE BACK mv=1 loco=1 > basket_woman_dark_06 43ffb48d 444e9a0d 442a8100
1 woman_dark DRIBBLE BACK mv=1 loco=2 > basket_woman_dark_05 43fef0e4 444e9a0d 442a8100
1 woman_dark DRIBBLE BACK mv=1 loco=5 > basket_woman_dark_06 43ffb48d 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE mv=1 loco=0 > basket_woman_dark_07 44016226 44510dd9 442ff41a
1 woman_dark DRIBBLE SIDE mv=1 loco=1 > basket_woman_dark_08 440179d8 4450cf11 442f6897
1 woman_dark DRIBBLE SIDE mv=1 loco=2 > basket_woman_dark_07 44016226 44510dd9 442ff41a
1 woman_dark DRIBBLE SIDE mv=1 loco=5 > basket_woman_dark_08 440179d8 4450cf11 442f6897
1 woman_dark DRIBBLE FRONT mv=1 loco=0 > basket_woman_dark_03 43fe74c4 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 loco=1 > basket_woman_dark_04 43fe8028 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 loco=2 > basket_woman_dark_03 43fe74c4 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 loco=5 > basket_woman_dark_04 43fe8028 4450dec3 442f8b78
1 woman_dark WAITING BACK mv=1 loco=0 > basket_woman_dark_05 4401f0e4 44487a0d 442a8100
1 woman_dark WAITING BACK mv=1 loco=1 > basket_woman_dark_06 4402b48d 44487a0d 442a8100
1 woman_dark WAITING BACK mv=1 loco=2 > basket_woman_dark_05 4401f0e4 44487a0d 442a8100
1 woman_dark WAITING BACK mv=1 loco=5 > basket_woman_dark_06 4402b48d 44487a0d 442a8100
1 woman_dark WAITING SIDE mv=1 loco=0 > basket_woman_dark_07 4405c44d 444aedd9 442ff41a
1 woman_dark WAITING SIDE mv=1 loco=1 > basket_woman_dark_08 4405f3af 444aaf11 442f6897
1 woman_dark WAITING SIDE mv=1 loco=2 > basket_woman_dark_07 4405c44d 444aedd9 442ff41a
1 woman_dark WAITING SIDE mv=1 loco=5 > basket_woman_dark_08 4405f3af 444aaf11 442f6897
1 woman_dark WAITING FRONT mv=1 loco=0 > basket_woman_dark_03 440174c4 444a8642 442f0de8
1 woman_dark WAITING FRONT mv=1 loco=1 > basket_woman_dark_04 44018028 444abec3 442f8b78
1 woman_dark WAITING FRONT mv=1 loco=2 > basket_woman_dark_03 440174c4 444a8642 442f0de8
1 woman_dark WAITING FRONT mv=1 loco=5 > basket_woman_dark_04 44018028 444abec3 442f8b78
1 woman_dark DRIBBLE BACK mv=1 fast=1 loco=1 > basket_woman_dark_06 44017a46 444e9a0d 442a8100
1 woman_dark DRIBBLE BACK hs=-1 mv=1 fast=1 loco=1 > basket_woman_dark_06 43f10b73 444e9a0d 442a8100
1 woman_dark DRIBBLE BACK hs=0 mv=1 fast=1 loco=1 > basket_woman_dark_06 44017a46 444e9a0d 442a8100
1 woman_dark DRIBBLE BACK hs=-0.3 mv=1 fast=1 loco=1 > basket_woman_dark_06 43f10b73 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE mv=1 fast=1 loco=1 > basket_woman_dark_08 440319d8 4450cf11 442f6897
1 woman_dark DRIBBLE SIDE hs=-1 mv=1 fast=1 loco=1 > basket_woman_dark_08 43edcc51 4450cf11 442f6897
1 woman_dark DRIBBLE SIDE hs=0 mv=1 fast=1 loco=1 > basket_woman_dark_08 440319d8 4450cf11 442f6897
1 woman_dark DRIBBLE SIDE hs=-0.3 mv=1 fast=1 loco=1 > basket_woman_dark_08 43edcc51 4450cf11 442f6897
1 woman_dark DRIBBLE FRONT mv=1 fast=1 loco=1 > basket_woman_dark_04 4400e014 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT hs=-1 mv=1 fast=1 loco=1 > basket_woman_dark_04 43f23fd8 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT hs=0 mv=1 fast=1 loco=1 > basket_woman_dark_04 4400e014 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT hs=-0.3 mv=1 fast=1 loco=1 > basket_woman_dark_04 43f23fd8 4450dec3 442f8b78
1 woman_dark DRIBBLE BACK ph=0 > woman_dark_back_standing 440768a4 444f2590 442ab8ce
1 woman_dark DRIBBLE BACK ph=0.5 > woman_dark_back_standing 43fa0000 444f2590 442ab8ce
1 woman_dark DRIBBLE BACK ph=0.75 > woman_dark_back_standing 43ef975c 444f2590 442ab8ce
1 woman_dark DRIBBLE BACK ph=1 > woman_dark_back_standing 43e52eb8 444f2590 442ab8ce
1 woman_dark DRIBBLE BACK ph=1.3 > woman_dark_back_standing 43e52eb8 444f2590 442ab8ce
1 woman_dark DRIBBLE BACK ph=-0.2 > woman_dark_back_standing 440768a4 444f2590 442ab8ce
1 woman_dark DRIBBLE BACK ph=0.499 > woman_dark_back_standing 43fa0aa8 444f2590 442ab8ce
1 woman_dark DRIBBLE BACK ph=0.501 > woman_dark_back_standing 43f9f557 444f2590 442ab8ce
1 woman_dark DRIBBLE SIDE ph=0 > basket_woman_dark_02 440204ef 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE ph=0.5 > basket_woman_dark_02 43fa0000 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE ph=0.75 > basket_woman_dark_02 43f4fb11 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE ph=1 > basket_woman_dark_02 43eff622 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE ph=1.3 > basket_woman_dark_02 43eff622 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE ph=-0.2 > basket_woman_dark_02 440204ef 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE ph=0.499 > basket_woman_dark_02 43fa0524 444e9a0d 442a8100
1 woman_dark DRIBBLE SIDE ph=0.501 > basket_woman_dark_02 43f9fadc 444e9a0d 442a8100
1 woman_dark DRIBBLE FRONT ph=0 > woman_dark_front_defense 44088d9d 444fccf8 442ec12d
1 woman_dark DRIBBLE FRONT ph=0.5 > woman_dark_front_defense 43fa0000 444fccf8 442ec12d
1 woman_dark DRIBBLE FRONT ph=0.75 > woman_dark_front_defense 43ee7263 444fccf8 442ec12d
1 woman_dark DRIBBLE FRONT ph=1 > woman_dark_front_defense 43e2e4c6 444fccf8 442ec12d
1 woman_dark DRIBBLE FRONT ph=1.3 > woman_dark_front_defense 43e2e4c6 444fccf8 442ec12d
1 woman_dark DRIBBLE FRONT ph=-0.2 > woman_dark_front_defense 44088d9d 444fccf8 442ec12d
1 woman_dark DRIBBLE FRONT ph=0.499 > woman_dark_front_defense 43fa0bd4 444fccf8 442ec12d
1 woman_dark DRIBBLE FRONT ph=0.501 > woman_dark_front_defense 43f9f42b 444fccf8 442ec12d
1 woman_dark DRIBBLE FRONT b=0 ph=0.75 > woman_dark_front_defense 43ee7263 4449acf8 442ec12d
1 woman_dark DRIBBLE SIDE b=0 mv=1 fast=1 loco=0 > basket_woman_dark_07 4405c44d 444aedd9 442ff41a
1 woman_dark DRIBBLE FRONT b=49 ph=0.75 > woman_dark_front_defense 43ee7263 4455ecf8 442ec12d
1 woman_dark DRIBBLE SIDE b=49 mv=1 fast=1 loco=0 > basket_woman_dark_07 44004000 44572dd9 442ff41a
1 woman_dark DRIBBLE FRONT b=60 ph=0.75 > woman_dark_front_defense 43ee7263 4458acf8 442ec12d
1 woman_dark DRIBBLE SIDE b=60 mv=1 fast=1 loco=0 > basket_woman_dark_07 44004000 4459edd9 442ff41a
1 woman_dark DRIBBLE FRONT b=-5 ph=0.75 > woman_dark_front_defense 43ee7263 4449acf8 442ec12d
1 woman_dark DRIBBLE SIDE b=-5 mv=1 fast=1 loco=0 > basket_woman_dark_07 4405c44d 444aedd9 442ff41a
1 woman_dark DRIBBLE FRONT b=12.3 ph=0.75 > woman_dark_front_defense 43ee7263 444cc02b 442ec12d
1 woman_dark DRIBBLE SIDE b=12.3 mv=1 fast=1 loco=0 > basket_woman_dark_07 440461c9 444e010c 442ff41a
1 woman_dark IDLE BACK pose=WINNER aim=-1 pull=1.4 b=5 > woman_dark_front_celebrate 44000000 4456c000 44450000
1 woman_dark IDLE BACK pose=WINNER aim=-1 pull=1.4 b=5 mir=1 > woman_dark_front_celebrate 43f40000 4456c000 44450000
1 woman_dark IDLE BACK pose=LOSER aim=-1 pull=1.4 b=5 > woman_dark_front_sitting_sad 44000000 4456c000 44450000
1 woman_dark IDLE BACK pose=LOSER aim=-1 pull=1.4 b=5 mir=1 > woman_dark_front_sitting_sad 43f40000 4456c000 44450000
1 woman_dark IDLE BACK pose=SPECTATOR aim=-1 pull=1.4 b=5 > woman_dark_front_sitting 44000000 4456c000 44450000
1 woman_dark IDLE BACK pose=SPECTATOR aim=-1 pull=1.4 b=5 mir=1 > woman_dark_front_sitting 43f40000 4456c000 44450000
1 woman_dark IDLE FRONT style=BOT shot=GRANNY > woman_dark_front_defense 4401cccd 44596000 44450000
1 woman_dark IDLE FRONT style=BOT shot=GRANNY mir=1 > woman_dark_front_defense 4401cccd 44596000 44450000
1 woman_dark SHOT_SET FRONT style=BOT shot=GRANNY > basket_woman_dark_form_front_set 4401cccd 44596000 44450000
1 woman_dark SHOT_SET FRONT style=BOT shot=GRANNY mir=1 > basket_woman_dark_form_front_set 4401cccd 44596000 44450000
1 woman_dark DUNK BACK > woman_dark_dunk_back_one_hand 440c518a 442af02c 4427c773
1 woman_dark DUNK BACK act=0 > woman_dark_dunk_back_one_hand 440c518a 442af02c 4427c773
1 woman_dark DUNK BACK act=1 > woman_dark_dunk_back_two_hand_power 44044f08 442b621b 4428de78
1 woman_dark DUNK BACK act=2 > woman_dark_dunk_back_two_hand_hang 4403eb1f 442e1488 442bddc6
1 woman_dark DUNK BACK act=3 > woman_dark_dunk_front_two_hand_power 440444dc 442dd669 442b5244
1 woman_dark DUNK BACK act=4 > woman_dark_dunk_front_two_hand_hang 44024fdc 442d1c53 442b5244
1 woman_dark DUNK BACK act=5 > woman_dark_dunk_front_statue 440d4ac5 442ca1f5 44292439
1 woman_dark DUNK BACK act=6 > woman_dark_dunk_side_two_hand_gather 44089496 442c993d 442969fa
1 woman_dark DUNK BACK act=7 > woman_dark_dunk_side_reverse_gather 4407e4bf 442ffaa3 4429f57d
1 woman_dark DUNK BACK act=8 > woman_dark_dunk_side_two_hand_hang 4406da14 442e5b61 442bddc6
1 woman_dark DUNK BACK act=9 > woman_dark_dunk_side_statue 440e94f1 442578dc 4421c8d7
1 woman_dark DUNK BACK act=10 > woman_dark_dunk_back_one_hand 440c518a 442af02c 4427c773
1 woman_dark DUNK SIDE > woman_dark_dunk_side_two_hand_gather 44089496 442c993d 442969fa
1 woman_dark DUNK SIDE act=0 > woman_dark_dunk_back_one_hand 440c518a 442af02c 4427c773
1 woman_dark DUNK SIDE act=1 > woman_dark_dunk_back_two_hand_power 44044f08 442b621b 4428de78
1 woman_dark DUNK SIDE act=2 > woman_dark_dunk_back_two_hand_hang 4403eb1f 442e1488 442bddc6
1 woman_dark DUNK SIDE act=3 > woman_dark_dunk_front_two_hand_power 440444dc 442dd669 442b5244
1 woman_dark DUNK SIDE act=4 > woman_dark_dunk_front_two_hand_hang 44024fdc 442d1c53 442b5244
1 woman_dark DUNK SIDE act=5 > woman_dark_dunk_front_statue 440d4ac5 442ca1f5 44292439
1 woman_dark DUNK SIDE act=6 > woman_dark_dunk_side_two_hand_gather 44089496 442c993d 442969fa
1 woman_dark DUNK SIDE act=7 > woman_dark_dunk_side_reverse_gather 4407e4bf 442ffaa3 4429f57d
1 woman_dark DUNK SIDE act=8 > woman_dark_dunk_side_two_hand_hang 4406da14 442e5b61 442bddc6
1 woman_dark DUNK SIDE act=9 > woman_dark_dunk_side_statue 440e94f1 442578dc 4421c8d7
1 woman_dark DUNK SIDE act=10 > woman_dark_dunk_side_two_hand_gather 44089496 442c993d 442969fa
1 woman_dark DUNK FRONT > woman_dark_dunk_front_two_hand_power 440444dc 442dd669 442b5244
1 woman_dark DUNK FRONT act=0 > woman_dark_dunk_back_one_hand 440c518a 442af02c 4427c773
1 woman_dark DUNK FRONT act=1 > woman_dark_dunk_back_two_hand_power 44044f08 442b621b 4428de78
1 woman_dark DUNK FRONT act=2 > woman_dark_dunk_back_two_hand_hang 4403eb1f 442e1488 442bddc6
1 woman_dark DUNK FRONT act=3 > woman_dark_dunk_front_two_hand_power 440444dc 442dd669 442b5244
1 woman_dark DUNK FRONT act=4 > woman_dark_dunk_front_two_hand_hang 44024fdc 442d1c53 442b5244
1 woman_dark DUNK FRONT act=5 > woman_dark_dunk_front_statue 440d4ac5 442ca1f5 44292439
1 woman_dark DUNK FRONT act=6 > woman_dark_dunk_side_two_hand_gather 44089496 442c993d 442969fa
1 woman_dark DUNK FRONT act=7 > woman_dark_dunk_side_reverse_gather 4407e4bf 442ffaa3 4429f57d
1 woman_dark DUNK FRONT act=8 > woman_dark_dunk_side_two_hand_hang 4406da14 442e5b61 442bddc6
1 woman_dark DUNK FRONT act=9 > woman_dark_dunk_side_statue 440e94f1 442578dc 4421c8d7
1 woman_dark DUNK FRONT act=10 > woman_dark_dunk_front_two_hand_power 440444dc 442dd669 442b5244
1 woman_dark SHOT_SET SIDE mir=1 vs=0.5 > basket_woman_dark_form_side_set 43ed5ee6 442fb66b 442ce35b
1 woman_dark IDLE FRONT vs=0.5 > woman_dark_front_defense 4406d1f8 444d2ca0 44364a9a
1 woman_dark SHOT_SET SIDE mir=1 vs=1.1 > basket_woman_dark_form_side_set 43e9a7fc 4421375e 441d8fa3
1 woman_dark IDLE FRONT vs=1.1 > woman_dark_front_defense 4409b560 444757de 4429bae5
1 woman_dark SHOT_SET SIDE mir=1 vs=2 > basket_woman_dark_form_side_set 43e76d70 441884bc 44145d68
1 woman_dark IDLE FRONT vs=2 > woman_dark_front_defense 440b7104 4443d837 44223179
1 woman_dark SHOT_SET SIDE mir=1 vs=0.9 > basket_woman_dark_form_side_set 43eca0b6 442cd036 4429d29d
1 woman_dark IDLE FRONT vs=0.9 > woman_dark_front_defense 440765da 444c0213 4433c776
1 woman_dark DRIBBLE FRONT mv=1 > basket_woman_dark_03 43fe74c4 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 fast=1 > basket_woman_dark_03 4400da62 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 up=204 > basket_woman_dark_03 43fe74c4 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=204 > basket_woman_dark_03 4400da62 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 up=205 > basket_woman_dark_03 43fe74c4 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=205 > basket_woman_dark_04 4400e014 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 up=249 > basket_woman_dark_03 43fe74c4 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=249 > basket_woman_dark_04 4400e014 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 up=250 > basket_woman_dark_04 43fe8028 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=250 > basket_woman_dark_04 4400e014 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 up=409 > basket_woman_dark_04 43fe8028 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=409 > basket_woman_dark_04 4400e014 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 up=410 > basket_woman_dark_04 43fe8028 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=410 > basket_woman_dark_03 4400da62 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 up=499 > basket_woman_dark_04 43fe8028 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=499 > basket_woman_dark_03 4400da62 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 up=500 > basket_woman_dark_03 43fe74c4 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=500 > basket_woman_dark_03 4400da62 4450a642 442f0de8
1 woman_dark DRIBBLE FRONT mv=1 up=123456789 > basket_woman_dark_04 43fe8028 4450dec3 442f8b78
1 woman_dark DRIBBLE FRONT mv=1 fast=1 up=123456789 > basket_woman_dark_03 4400da62 4450a642 442f0de8
1 kyra IDLE BACK mir=1 > basket_gaya_ground_01 43fa0000 4449579e 442e1281
1 kyra IDLE SIDE mir=1 > basket_gaya_ground_02 43e69d08 4448c638 442d811c
1 kyra IDLE FRONT mir=1 > basket_gaya_ground_00 43fa0000 4448f6b0 442db193
1 kyra DRIBBLE BACK mir=1 > basket_gaya_ground_22 43fd0000 4456b8e2 443bb026
1 kyra DRIBBLE SIDE mir=1 > basket_gaya_ground_23 4401d5ee 4455130e 443924c6
1 kyra DRIBBLE FRONT mir=1 > basket_gaya_ground_21 43fd0000 4454c75e 443785c2
1 kyra SHOT_SET BACK mir=1 > basket_kyra_wings_set_back 43f412a6 442fa0eb 4423c5e4
1 kyra SHOT_SET SIDE mir=1 > basket_kyra_wings_set_side 43ede310 443020d4 441fce0f
1 kyra SHOT_SET FRONT mir=1 > basket_kyra_wings_set_front 44006ffc 442d197c 44208a26
1 kyra STEAL BACK mir=1 > basket_gaya_ground_19 43fa0000 445012a5 443a4109
1 kyra STEAL SIDE mir=1 > basket_gaya_ground_20 43e7e118 44509ed4 443c312f
1 kyra STEAL FRONT mir=1 > basket_gaya_ground_18 43fa0000 444faa6b 4439cf6e
1 kyra DUNK BACK mir=1 > basket_kyra_wings_dunk_back 43ef7fa8 442d26e9 44253a7f
1 kyra DUNK SIDE mir=1 > basket_kyra_wings_dunk_side 43ee0f4c 44336ba4 44246d24
1 kyra DUNK FRONT mir=1 > basket_kyra_wings_dunk_front 4403f012 442d245e 442adb41
1 kyra RELEASE BACK mir=1 > basket_kyra_wings_release_back 43f01b88 442abeae 44234bbe
1 kyra RELEASE SIDE mir=1 > basket_kyra_wings_release_side 43f2215a 442abd20 441e8170
1 kyra RELEASE FRONT mir=1 > basket_kyra_wings_release_front 44033eae 442abf41 4424fc77
1 kyra IDLE BACK hs=-1 > basket_gaya_ground_01 43fa0000 4449579e 442e1281
1 kyra IDLE SIDE hs=-1 > basket_gaya_ground_02 43e69d08 4448c638 442d811c
1 kyra IDLE FRONT hs=-1 > basket_gaya_ground_00 43fa0000 4448f6b0 442db193
1 kyra DRIBBLE BACK hs=-1 > basket_gaya_ground_22 43f70000 4456b8e2 443bb026
1 kyra DRIBBLE SIDE hs=-1 > basket_gaya_ground_23 43f05425 4455130e 443924c6
1 kyra DRIBBLE FRONT hs=-1 > basket_gaya_ground_21 43f70000 4454c75e 443785c2
1 kyra SHOT_LOW BACK hs=-1 > basket_gaya_ground_10 43fa0000 444ea536 44348262
1 kyra SHOT_LOW SIDE hs=-1 > basket_gaya_ground_11 440652dc 444db4d0 44349128
1 kyra SHOT_LOW FRONT hs=-1 > basket_gaya_ground_09 43fa0000 444cf0f8 4432ce24
1 kyra IDLE BACK mv=1 loco=0 > basket_gaya_ground_05 4406b17c 4448045c 442cbf40
1 kyra IDLE BACK mv=1 loco=1 > basket_gaya_ground_06 43fa0000 444a30bb 44317adb
1 kyra IDLE BACK mv=1 loco=2 > basket_gaya_ground_05 4406b17c 4448045c 442cbf40
1 kyra IDLE BACK mv=1 loco=5 > basket_gaya_ground_06 43fa0000 444a30bb 44317adb
1 kyra IDLE SIDE mv=1 loco=0 > basket_gaya_ground_07 43fa0000 444a30bb 44317adb
1 kyra IDLE SIDE mv=1 loco=1 > basket_gaya_ground_08 4406b17f 444a30bb 44317adb
1 kyra IDLE SIDE mv=1 loco=2 > basket_gaya_ground_07 43fa0000 444a30bb 44317adb
1 kyra IDLE SIDE mv=1 loco=5 > basket_gaya_ground_08 4406b17f 444a30bb 44317adb
1 kyra IDLE FRONT mv=1 loco=0 > basket_gaya_ground_03 43fa0000 444834d4 442cefb7
1 kyra IDLE FRONT mv=1 loco=1 > basket_gaya_ground_04 43fa0000 4447d3e6 442c8ec9
1 kyra IDLE FRONT mv=1 loco=2 > basket_gaya_ground_03 43fa0000 444834d4 442cefb7
1 kyra IDLE FRONT mv=1 loco=5 > basket_gaya_ground_04 43fa0000 4447d3e6 442c8ec9
1 kyra WALK BACK mv=1 loco=0 > basket_gaya_ground_05 4406b17c 4448045c 442cbf40
1 kyra WALK BACK mv=1 loco=1 > basket_gaya_ground_06 43fa0000 444a30bb 44317adb
1 kyra WALK BACK mv=1 loco=2 > basket_gaya_ground_05 4406b17c 4448045c 442cbf40
1 kyra WALK BACK mv=1 loco=5 > basket_gaya_ground_06 43fa0000 444a30bb 44317adb
1 kyra WALK SIDE mv=1 loco=0 > basket_gaya_ground_07 43fa0000 444a30bb 44317adb
1 kyra WALK SIDE mv=1 loco=1 > basket_gaya_ground_08 4406b17f 444a30bb 44317adb
1 kyra WALK SIDE mv=1 loco=2 > basket_gaya_ground_07 43fa0000 444a30bb 44317adb
1 kyra WALK SIDE mv=1 loco=5 > basket_gaya_ground_08 4406b17f 444a30bb 44317adb
1 kyra WALK FRONT mv=1 loco=0 > basket_gaya_ground_03 43fa0000 444834d4 442cefb7
1 kyra WALK FRONT mv=1 loco=1 > basket_gaya_ground_04 43fa0000 4447d3e6 442c8ec9
1 kyra WALK FRONT mv=1 loco=2 > basket_gaya_ground_03 43fa0000 444834d4 442cefb7
1 kyra WALK FRONT mv=1 loco=5 > basket_gaya_ground_04 43fa0000 4447d3e6 442c8ec9
1 kyra DRIBBLE BACK mv=1 loco=0 > basket_gaya_ground_05 4401d8be 444e245c 442cbf40
1 kyra DRIBBLE BACK mv=1 loco=1 > basket_gaya_ground_06 43fd0000 445050bb 44317adb
1 kyra DRIBBLE BACK mv=1 loco=2 > basket_gaya_ground_05 4401d8be 444e245c 442cbf40
1 kyra DRIBBLE BACK mv=1 loco=5 > basket_gaya_ground_06 43fd0000 445050bb 44317adb
1 kyra DRIBBLE SIDE mv=1 loco=0 > basket_gaya_ground_07 43fd0000 445050bb 44317adb
1 kyra DRIBBLE SIDE mv=1 loco=1 > basket_gaya_ground_08 4401d8c0 445050bb 44317adb
1 kyra DRIBBLE SIDE mv=1 loco=2 > basket_gaya_ground_07 43fd0000 445050bb 44317adb
1 kyra DRIBBLE SIDE mv=1 loco=5 > basket_gaya_ground_08 4401d8c0 445050bb 44317adb
1 kyra DRIBBLE FRONT mv=1 loco=0 > basket_gaya_ground_03 43fd0000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 loco=1 > basket_gaya_ground_04 43fd0000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 loco=2 > basket_gaya_ground_03 43fd0000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 loco=5 > basket_gaya_ground_04 43fd0000 444df3e6 442c8ec9
1 kyra WAITING BACK mv=1 loco=0 > basket_gaya_ground_05 4406b17c 4448045c 442cbf40
1 kyra WAITING BACK mv=1 loco=1 > basket_gaya_ground_06 43fa0000 444a30bb 44317adb
1 kyra WAITING BACK mv=1 loco=2 > basket_gaya_ground_05 4406b17c 4448045c 442cbf40
1 kyra WAITING BACK mv=1 loco=5 > basket_gaya_ground_06 43fa0000 444a30bb 44317adb
1 kyra WAITING SIDE mv=1 loco=0 > basket_gaya_ground_07 43fa0000 444a30bb 44317adb
1 kyra WAITING SIDE mv=1 loco=1 > basket_gaya_ground_08 4406b17f 444a30bb 44317adb
1 kyra WAITING SIDE mv=1 loco=2 > basket_gaya_ground_07 43fa0000 444a30bb 44317adb
1 kyra WAITING SIDE mv=1 loco=5 > basket_gaya_ground_08 4406b17f 444a30bb 44317adb
1 kyra WAITING FRONT mv=1 loco=0 > basket_gaya_ground_03 43fa0000 444834d4 442cefb7
1 kyra WAITING FRONT mv=1 loco=1 > basket_gaya_ground_04 43fa0000 4447d3e6 442c8ec9
1 kyra WAITING FRONT mv=1 loco=2 > basket_gaya_ground_03 43fa0000 444834d4 442cefb7
1 kyra WAITING FRONT mv=1 loco=5 > basket_gaya_ground_04 43fa0000 4447d3e6 442c8ec9
1 kyra DRIBBLE BACK mv=1 fast=1 loco=1 > basket_gaya_ground_06 44002000 445050bb 44317adb
1 kyra DRIBBLE BACK hs=-1 mv=1 fast=1 loco=1 > basket_gaya_ground_06 43f3c000 445050bb 44317adb
1 kyra DRIBBLE BACK hs=0 mv=1 fast=1 loco=1 > basket_gaya_ground_06 44002000 445050bb 44317adb
1 kyra DRIBBLE BACK hs=-0.3 mv=1 fast=1 loco=1 > basket_gaya_ground_06 43f3c000 445050bb 44317adb
1 kyra DRIBBLE SIDE mv=1 fast=1 loco=1 > basket_gaya_ground_08 440378c0 445050bb 44317adb
1 kyra DRIBBLE SIDE hs=-1 mv=1 fast=1 loco=1 > basket_gaya_ground_08 43ed0e81 445050bb 44317adb
1 kyra DRIBBLE SIDE hs=0 mv=1 fast=1 loco=1 > basket_gaya_ground_08 440378c0 445050bb 44317adb
1 kyra DRIBBLE SIDE hs=-0.3 mv=1 fast=1 loco=1 > basket_gaya_ground_08 43ed0e81 445050bb 44317adb
1 kyra DRIBBLE FRONT mv=1 fast=1 loco=1 > basket_gaya_ground_04 44002000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT hs=-1 mv=1 fast=1 loco=1 > basket_gaya_ground_04 43f3c000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT hs=0 mv=1 fast=1 loco=1 > basket_gaya_ground_04 44002000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT hs=-0.3 mv=1 fast=1 loco=1 > basket_gaya_ground_04 43f3c000 444df3e6 442c8ec9
1 kyra DRIBBLE BACK ph=0 > basket_gaya_ground_22 44000000 4456b8e2 443bb026
1 kyra DRIBBLE BACK ph=0.5 > basket_gaya_ground_22 43fa0000 4456b8e2 443bb026
1 kyra DRIBBLE BACK ph=0.75 > basket_gaya_ground_22 43f70000 4456b8e2 443bb026
1 kyra DRIBBLE BACK ph=1 > basket_gaya_ground_22 43f40000 4456b8e2 443bb026
1 kyra DRIBBLE BACK ph=1.3 > basket_gaya_ground_22 43f40000 4456b8e2 443bb026
1 kyra DRIBBLE BACK ph=-0.2 > basket_gaya_ground_22 44000000 4456b8e2 443bb026
1 kyra DRIBBLE BACK ph=0.499 > basket_gaya_ground_22 43fa0312 4456b8e2 443bb026
1 kyra DRIBBLE BACK ph=0.501 > basket_gaya_ground_22 43f9fcee 4456b8e2 443bb026
1 kyra DRIBBLE SIDE ph=0 > basket_gaya_ground_23 4406abdb 4455130e 443924c6
1 kyra DRIBBLE SIDE ph=0.5 > basket_gaya_ground_23 43fa0000 4455130e 443924c6
1 kyra DRIBBLE SIDE ph=0.75 > basket_gaya_ground_23 43f05425 4455130e 443924c6
1 kyra DRIBBLE SIDE ph=1 > basket_gaya_ground_23 43e6a84a 4455130e 443924c6
1 kyra DRIBBLE SIDE ph=1.3 > basket_gaya_ground_23 43e6a84a 4455130e 443924c6
1 kyra DRIBBLE SIDE ph=-0.2 > basket_gaya_ground_23 4406abdb 4455130e 443924c6
1 kyra DRIBBLE SIDE ph=0.499 > basket_gaya_ground_23 43fa09e7 4455130e 443924c6
1 kyra DRIBBLE SIDE ph=0.501 > basket_gaya_ground_23 43f9f619 4455130e 443924c6
1 kyra DRIBBLE FRONT ph=0 > basket_gaya_ground_21 44000000 4454c75e 443785c2
1 kyra DRIBBLE FRONT ph=0.5 > basket_gaya_ground_21 43fa0000 4454c75e 443785c2
1 kyra DRIBBLE FRONT ph=0.75 > basket_gaya_ground_21 43f70000 4454c75e 443785c2
1 kyra DRIBBLE FRONT ph=1 > basket_gaya_ground_21 43f40000 4454c75e 443785c2
1 kyra DRIBBLE FRONT ph=1.3 > basket_gaya_ground_21 43f40000 4454c75e 443785c2
1 kyra DRIBBLE FRONT ph=-0.2 > basket_gaya_ground_21 44000000 4454c75e 443785c2
1 kyra DRIBBLE FRONT ph=0.499 > basket_gaya_ground_21 43fa0312 4454c75e 443785c2
1 kyra DRIBBLE FRONT ph=0.501 > basket_gaya_ground_21 43f9fcee 4454c75e 443785c2
1 kyra DRIBBLE FRONT b=0 ph=0.75 > basket_gaya_ground_21 43f70000 444ea75e 443785c2
1 kyra DRIBBLE SIDE b=0 mv=1 fast=1 loco=0 > basket_gaya_ground_07 44000000 444a30bb 44317adb
1 kyra DRIBBLE FRONT b=49 ph=0.75 > basket_gaya_ground_21 43f70000 445ae75e 443785c2
1 kyra DRIBBLE SIDE b=49 mv=1 fast=1 loco=0 > basket_gaya_ground_07 44004000 445670bb 44317adb
1 kyra DRIBBLE FRONT b=60 ph=0.75 > basket_gaya_ground_21 43f70000 445da75e 443785c2
1 kyra DRIBBLE SIDE b=60 mv=1 fast=1 loco=0 > basket_gaya_ground_07 44004000 445930bb 44317adb
1 kyra DRIBBLE FRONT b=-5 ph=0.75 > basket_gaya_ground_21 43f70000 444ea75e 443785c2
1 kyra DRIBBLE SIDE b=-5 mv=1 fast=1 loco=0 > basket_gaya_ground_07 44000000 444a30bb 44317adb
1 kyra DRIBBLE FRONT b=12.3 ph=0.75 > basket_gaya_ground_21 43f70000 4451ba91 443785c2
1 kyra DRIBBLE SIDE b=12.3 mv=1 fast=1 loco=0 > basket_gaya_ground_07 44001011 444d43ee 44317adb
1 kyra IDLE BACK pose=WINNER aim=-1 pull=1.4 b=5 > basket_kyra_extra_09 44000000 4456c000 44450000
1 kyra IDLE BACK pose=WINNER aim=-1 pull=1.4 b=5 mir=1 > basket_kyra_extra_09 43f40000 4456c000 44450000
1 kyra IDLE BACK pose=LOSER aim=-1 pull=1.4 b=5 > basket_kyra_extra_10 44000000 4456c000 44450000
1 kyra IDLE BACK pose=LOSER aim=-1 pull=1.4 b=5 mir=1 > basket_kyra_extra_10 43f40000 4456c000 44450000
1 kyra IDLE BACK pose=SPECTATOR aim=-1 pull=1.4 b=5 > basket_kyra_extra_11 44000000 4456c000 44450000
1 kyra IDLE BACK pose=SPECTATOR aim=-1 pull=1.4 b=5 mir=1 > basket_kyra_extra_11 43f40000 4456c000 44450000
1 kyra IDLE FRONT style=BOT shot=GRANNY > basket_gaya_ground_00 4401cccd 44596000 44450000
1 kyra IDLE FRONT style=BOT shot=GRANNY mir=1 > basket_gaya_ground_00 4401cccd 44596000 44450000
1 kyra SHOT_SET FRONT style=BOT shot=GRANNY > basket_kyra_wings_set_front 4401cccd 44596000 44450000
1 kyra SHOT_SET FRONT style=BOT shot=GRANNY mir=1 > basket_kyra_wings_set_front 4401cccd 44596000 44450000
1 kyra DUNK BACK > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=0 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK BACK act=1 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=2 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK BACK act=3 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=4 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=5 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=6 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=7 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=8 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=9 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK BACK act=10 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK SIDE > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=0 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK SIDE act=1 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK SIDE act=2 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=3 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=4 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=5 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=6 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=7 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=8 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=9 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK SIDE act=10 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK FRONT > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=0 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=1 > basket_kyra_wings_dunk_back 4402402c 442d26e9 44253a7f
1 kyra DUNK FRONT act=2 > basket_kyra_wings_dunk_side 4402f85a 44336ba4 44246d24
1 kyra DUNK FRONT act=3 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=4 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=5 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=6 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=7 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=8 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=9 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra DUNK FRONT act=10 > basket_kyra_wings_dunk_front 43ec1fdd 442d245e 442adb41
1 kyra SHOT_SET SIDE mir=1 vs=0.5 > basket_kyra_wings_set_side 43efb434 44377580 4429958c
1 kyra IDLE FRONT vs=0.5 > basket_gaya_ground_00 43fa0000 444c91af 443563bd
1 kyra SHOT_SET SIDE mir=1 vs=1.1 > basket_kyra_wings_set_side 43ecacfa 442b3db5 44194910
1 kyra IDLE FRONT vs=1.1 > basket_gaya_ground_00 43fa0000 44468f5b 44289022
1 kyra SHOT_SET SIDE mir=1 vs=2 > basket_kyra_wings_set_side 43eadbd4 4423e908 440f8192
1 kyra IDLE FRONT vs=2 > basket_gaya_ground_00 43fa0000 4442f45c 4420ddf8
1 kyra SHOT_SET SIDE mir=1 vs=0.9 > basket_kyra_wings_set_side 43ef1928 443503f1 4426530d
1 kyra IDLE FRONT vs=0.9 > basket_gaya_ground_00 43fa0000 444b5e05 4432d305
1 kyra DRIBBLE FRONT mv=1 > basket_gaya_ground_03 43fd0000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 fast=1 > basket_gaya_ground_03 44002000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 up=204 > basket_gaya_ground_03 43fd0000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 fast=1 up=204 > basket_gaya_ground_03 44002000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 up=205 > basket_gaya_ground_03 43fd0000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 fast=1 up=205 > basket_gaya_ground_04 44002000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 up=249 > basket_gaya_ground_03 43fd0000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 fast=1 up=249 > basket_gaya_ground_04 44002000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 up=250 > basket_gaya_ground_04 43fd0000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 fast=1 up=250 > basket_gaya_ground_04 44002000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 up=409 > basket_gaya_ground_04 43fd0000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 fast=1 up=409 > basket_gaya_ground_04 44002000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 up=410 > basket_gaya_ground_04 43fd0000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 fast=1 up=410 > basket_gaya_ground_03 44002000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 up=499 > basket_gaya_ground_04 43fd0000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 fast=1 up=499 > basket_gaya_ground_03 44002000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 up=500 > basket_gaya_ground_03 43fd0000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 fast=1 up=500 > basket_gaya_ground_03 44002000 444e54d4 442cefb7
1 kyra DRIBBLE FRONT mv=1 up=123456789 > basket_gaya_ground_04 43fd0000 444df3e6 442c8ec9
1 kyra DRIBBLE FRONT mv=1 fast=1 up=123456789 > basket_gaya_ground_03 44002000 444e54d4 442cefb7
1 kyra_original IDLE BACK mir=1 > basket_kyra_original_01 43fa0000 444a0a80 44303648
1 kyra_original IDLE SIDE mir=1 > basket_kyra_original_02 43e78b60 444960e0 442f8ca8
1 kyra_original IDLE FRONT mir=1 > basket_kyra_original_00 43fa0000 4449d1ea 442ffdb2
1 kyra_original DRIBBLE BACK mir=1 > basket_kyra_original_01 43fd0000 44502a80 44303648
1 kyra_original DRIBBLE SIDE mir=1 > basket_kyra_original_02 44019d28 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mir=1 > basket_kyra_original_00 43fd0000 444ff1ea 442ffdb2
1 kyra_original SHOT_SET BACK mir=1 > basket_kyra_original_form_back_set 43f40ab8 44319802 442f482a
1 kyra_original SHOT_SET SIDE mir=1 > basket_kyra_original_form_side_set 43f01c4e 443287ac 4430351b
1 kyra_original SHOT_SET FRONT mir=1 > basket_kyra_original_form_front_set 44016474 442dd01a 4429ccc3
1 kyra_original STEAL BACK mir=1 > basket_kyra_original_19 43fa0000 4450ca63 443aa9fc
1 kyra_original STEAL SIDE mir=1 > basket_kyra_original_20 43e78b60 444e8262 44362c34
1 kyra_original STEAL FRONT mir=1 > basket_kyra_original_18 43fa0000 445146d7 443b8b88
1 kyra_original DUNK BACK mir=1 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK SIDE mir=1 > basket_kyra_original_23 43e78b60 443501c1 443232e3
1 kyra_original DUNK FRONT mir=1 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original RELEASE BACK mir=1 > basket_kyra_original_16 43fa0000 44307471 442d5795
1 kyra_original RELEASE SIDE mir=1 > basket_kyra_original_17 43e78b5c 44303bde 442d1f02
1 kyra_original RELEASE FRONT mir=1 > basket_kyra_original_15 43fa0000 44307471 442d5795
1 kyra_original IDLE BACK hs=-1 > basket_kyra_original_01 43fa0000 444a0a80 44303648
1 kyra_original IDLE SIDE hs=-1 > basket_kyra_original_02 43e78b60 444960e0 442f8ca8
1 kyra_original IDLE FRONT hs=-1 > basket_kyra_original_00 43fa0000 4449d1ea 442ffdb2
1 kyra_original DRIBBLE BACK hs=-1 > basket_kyra_original_01 43f70000 44502a80 44303648
1 kyra_original DRIBBLE SIDE hs=-1 > basket_kyra_original_02 43f0c5b0 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT hs=-1 > basket_kyra_original_00 43f70000 444ff1ea 442ffdb2
1 kyra_original SHOT_LOW BACK hs=-1 > basket_kyra_original_10 43fa0000 444e41dd 4435bb12
1 kyra_original SHOT_LOW SIDE hs=-1 > basket_kyra_original_11 44063a51 444d2751 4434a086
1 kyra_original SHOT_LOW FRONT hs=-1 > basket_kyra_original_09 43fa0000 444eb2e1 44362c16
1 kyra_original IDLE BACK mv=1 loco=0 > basket_kyra_original_05 44063a50 444960e0 442f8ca8
1 kyra_original IDLE BACK mv=1 loco=1 > basket_kyra_original_06 43fa0000 444b9854 44346804
1 kyra_original IDLE BACK mv=1 loco=2 > basket_kyra_original_05 44063a50 444960e0 442f8ca8
1 kyra_original IDLE BACK mv=1 loco=5 > basket_kyra_original_06 43fa0000 444b9854 44346804
1 kyra_original IDLE SIDE mv=1 loco=0 > basket_kyra_original_07 43fa0000 444c0958 4434d908
1 kyra_original IDLE SIDE mv=1 loco=1 > basket_kyra_original_08 44063a51 444c0958 4434d908
1 kyra_original IDLE SIDE mv=1 loco=2 > basket_kyra_original_07 43fa0000 444c0958 4434d908
1 kyra_original IDLE SIDE mv=1 loco=5 > basket_kyra_original_08 44063a51 444c0958 4434d908
1 kyra_original IDLE FRONT mv=1 loco=0 > basket_kyra_original_03 43fa0000 444960e0 442f8ca8
1 kyra_original IDLE FRONT mv=1 loco=1 > basket_kyra_original_04 43fa0000 4449286a 442f5432
1 kyra_original IDLE FRONT mv=1 loco=2 > basket_kyra_original_03 43fa0000 444960e0 442f8ca8
1 kyra_original IDLE FRONT mv=1 loco=5 > basket_kyra_original_04 43fa0000 4449286a 442f5432
1 kyra_original WALK BACK mv=1 loco=0 > basket_kyra_original_05 44063a50 444960e0 442f8ca8
1 kyra_original WALK BACK mv=1 loco=1 > basket_kyra_original_06 43fa0000 444b9854 44346804
1 kyra_original WALK BACK mv=1 loco=2 > basket_kyra_original_05 44063a50 444960e0 442f8ca8
1 kyra_original WALK BACK mv=1 loco=5 > basket_kyra_original_06 43fa0000 444b9854 44346804
1 kyra_original WALK SIDE mv=1 loco=0 > basket_kyra_original_07 43fa0000 444c0958 4434d908
1 kyra_original WALK SIDE mv=1 loco=1 > basket_kyra_original_08 44063a51 444c0958 4434d908
1 kyra_original WALK SIDE mv=1 loco=2 > basket_kyra_original_07 43fa0000 444c0958 4434d908
1 kyra_original WALK SIDE mv=1 loco=5 > basket_kyra_original_08 44063a51 444c0958 4434d908
1 kyra_original WALK FRONT mv=1 loco=0 > basket_kyra_original_03 43fa0000 444960e0 442f8ca8
1 kyra_original WALK FRONT mv=1 loco=1 > basket_kyra_original_04 43fa0000 4449286a 442f5432
1 kyra_original WALK FRONT mv=1 loco=2 > basket_kyra_original_03 43fa0000 444960e0 442f8ca8
1 kyra_original WALK FRONT mv=1 loco=5 > basket_kyra_original_04 43fa0000 4449286a 442f5432
1 kyra_original DRIBBLE BACK mv=1 loco=0 > basket_kyra_original_05 44019d28 444f80e0 442f8ca8
1 kyra_original DRIBBLE BACK mv=1 loco=1 > basket_kyra_original_06 43fd0000 4451b854 44346804
1 kyra_original DRIBBLE BACK mv=1 loco=2 > basket_kyra_original_05 44019d28 444f80e0 442f8ca8
1 kyra_original DRIBBLE BACK mv=1 loco=5 > basket_kyra_original_06 43fd0000 4451b854 44346804
1 kyra_original DRIBBLE SIDE mv=1 loco=0 > basket_kyra_original_07 43fd0000 44522958 4434d908
1 kyra_original DRIBBLE SIDE mv=1 loco=1 > basket_kyra_original_08 44019d28 44522958 4434d908
1 kyra_original DRIBBLE SIDE mv=1 loco=2 > basket_kyra_original_07 43fd0000 44522958 4434d908
1 kyra_original DRIBBLE SIDE mv=1 loco=5 > basket_kyra_original_08 44019d28 44522958 4434d908
1 kyra_original DRIBBLE FRONT mv=1 loco=0 > basket_kyra_original_03 43fd0000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 loco=1 > basket_kyra_original_04 43fd0000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 loco=2 > basket_kyra_original_03 43fd0000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 loco=5 > basket_kyra_original_04 43fd0000 444f486a 442f5432
1 kyra_original WAITING BACK mv=1 loco=0 > basket_kyra_original_05 44063a50 444960e0 442f8ca8
1 kyra_original WAITING BACK mv=1 loco=1 > basket_kyra_original_06 43fa0000 444b9854 44346804
1 kyra_original WAITING BACK mv=1 loco=2 > basket_kyra_original_05 44063a50 444960e0 442f8ca8
1 kyra_original WAITING BACK mv=1 loco=5 > basket_kyra_original_06 43fa0000 444b9854 44346804
1 kyra_original WAITING SIDE mv=1 loco=0 > basket_kyra_original_07 43fa0000 444c0958 4434d908
1 kyra_original WAITING SIDE mv=1 loco=1 > basket_kyra_original_08 44063a51 444c0958 4434d908
1 kyra_original WAITING SIDE mv=1 loco=2 > basket_kyra_original_07 43fa0000 444c0958 4434d908
1 kyra_original WAITING SIDE mv=1 loco=5 > basket_kyra_original_08 44063a51 444c0958 4434d908
1 kyra_original WAITING FRONT mv=1 loco=0 > basket_kyra_original_03 43fa0000 444960e0 442f8ca8
1 kyra_original WAITING FRONT mv=1 loco=1 > basket_kyra_original_04 43fa0000 4449286a 442f5432
1 kyra_original WAITING FRONT mv=1 loco=2 > basket_kyra_original_03 43fa0000 444960e0 442f8ca8
1 kyra_original WAITING FRONT mv=1 loco=5 > basket_kyra_original_04 43fa0000 4449286a 442f5432
1 kyra_original DRIBBLE BACK mv=1 fast=1 loco=1 > basket_kyra_original_06 44002000 4451b854 44346804
1 kyra_original DRIBBLE BACK hs=-1 mv=1 fast=1 loco=1 > basket_kyra_original_06 43f3c000 4451b854 44346804
1 kyra_original DRIBBLE BACK hs=0 mv=1 fast=1 loco=1 > basket_kyra_original_06 44002000 4451b854 44346804
1 kyra_original DRIBBLE BACK hs=-0.3 mv=1 fast=1 loco=1 > basket_kyra_original_06 43f3c000 4451b854 44346804
1 kyra_original DRIBBLE SIDE mv=1 fast=1 loco=1 > basket_kyra_original_08 44033d28 44522958 4434d908
1 kyra_original DRIBBLE SIDE hs=-1 mv=1 fast=1 loco=1 > basket_kyra_original_08 43ed85af 44522958 4434d908
1 kyra_original DRIBBLE SIDE hs=0 mv=1 fast=1 loco=1 > basket_kyra_original_08 44033d28 44522958 4434d908
1 kyra_original DRIBBLE SIDE hs=-0.3 mv=1 fast=1 loco=1 > basket_kyra_original_08 43ed85af 44522958 4434d908
1 kyra_original DRIBBLE FRONT mv=1 fast=1 loco=1 > basket_kyra_original_04 44002000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT hs=-1 mv=1 fast=1 loco=1 > basket_kyra_original_04 43f3c000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT hs=0 mv=1 fast=1 loco=1 > basket_kyra_original_04 44002000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT hs=-0.3 mv=1 fast=1 loco=1 > basket_kyra_original_04 43f3c000 444f486a 442f5432
1 kyra_original DRIBBLE BACK ph=0 > basket_kyra_original_01 44000000 44502a80 44303648
1 kyra_original DRIBBLE BACK ph=0.5 > basket_kyra_original_01 43fa0000 44502a80 44303648
1 kyra_original DRIBBLE BACK ph=0.75 > basket_kyra_original_01 43f70000 44502a80 44303648
1 kyra_original DRIBBLE BACK ph=1 > basket_kyra_original_01 43f40000 44502a80 44303648
1 kyra_original DRIBBLE BACK ph=1.3 > basket_kyra_original_01 43f40000 44502a80 44303648
1 kyra_original DRIBBLE BACK ph=-0.2 > basket_kyra_original_01 44000000 44502a80 44303648
1 kyra_original DRIBBLE BACK ph=0.499 > basket_kyra_original_01 43fa0312 44502a80 44303648
1 kyra_original DRIBBLE BACK ph=0.501 > basket_kyra_original_01 43f9fcee 44502a80 44303648
1 kyra_original DRIBBLE SIDE ph=0 > basket_kyra_original_02 44063a50 444f80e0 442f8ca8
1 kyra_original DRIBBLE SIDE ph=0.5 > basket_kyra_original_02 43fa0000 444f80e0 442f8ca8
1 kyra_original DRIBBLE SIDE ph=0.75 > basket_kyra_original_02 43f0c5b0 444f80e0 442f8ca8
1 kyra_original DRIBBLE SIDE ph=1 > basket_kyra_original_02 43e78b60 444f80e0 442f8ca8
1 kyra_original DRIBBLE SIDE ph=1.3 > basket_kyra_original_02 43e78b60 444f80e0 442f8ca8
1 kyra_original DRIBBLE SIDE ph=-0.2 > basket_kyra_original_02 44063a50 444f80e0 442f8ca8
1 kyra_original DRIBBLE SIDE ph=0.499 > basket_kyra_original_02 43fa0973 444f80e0 442f8ca8
1 kyra_original DRIBBLE SIDE ph=0.501 > basket_kyra_original_02 43f9f68d 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT ph=0 > basket_kyra_original_00 44000000 444ff1ea 442ffdb2
1 kyra_original DRIBBLE FRONT ph=0.5 > basket_kyra_original_00 43fa0000 444ff1ea 442ffdb2
1 kyra_original DRIBBLE FRONT ph=0.75 > basket_kyra_original_00 43f70000 444ff1ea 442ffdb2
1 kyra_original DRIBBLE FRONT ph=1 > basket_kyra_original_00 43f40000 444ff1ea 442ffdb2
1 kyra_original DRIBBLE FRONT ph=1.3 > basket_kyra_original_00 43f40000 444ff1ea 442ffdb2
1 kyra_original DRIBBLE FRONT ph=-0.2 > basket_kyra_original_00 44000000 444ff1ea 442ffdb2
1 kyra_original DRIBBLE FRONT ph=0.499 > basket_kyra_original_00 43fa0312 444ff1ea 442ffdb2
1 kyra_original DRIBBLE FRONT ph=0.501 > basket_kyra_original_00 43f9fcee 444ff1ea 442ffdb2
1 kyra_original DRIBBLE FRONT b=0 ph=0.75 > basket_kyra_original_00 43f70000 4449d1ea 442ffdb2
1 kyra_original DRIBBLE SIDE b=0 mv=1 fast=1 loco=0 > basket_kyra_original_07 44000000 444c0958 4434d908
1 kyra_original DRIBBLE FRONT b=49 ph=0.75 > basket_kyra_original_00 43f70000 445611ea 442ffdb2
1 kyra_original DRIBBLE SIDE b=49 mv=1 fast=1 loco=0 > basket_kyra_original_07 44004000 44584958 4434d908
1 kyra_original DRIBBLE FRONT b=60 ph=0.75 > basket_kyra_original_00 43f70000 4458d1ea 442ffdb2
1 kyra_original DRIBBLE SIDE b=60 mv=1 fast=1 loco=0 > basket_kyra_original_07 44004000 445b0958 4434d908
1 kyra_original DRIBBLE FRONT b=-5 ph=0.75 > basket_kyra_original_00 43f70000 4449d1ea 442ffdb2
1 kyra_original DRIBBLE SIDE b=-5 mv=1 fast=1 loco=0 > basket_kyra_original_07 44000000 444c0958 4434d908
1 kyra_original DRIBBLE FRONT b=12.3 ph=0.75 > basket_kyra_original_00 43f70000 444ce51d 442ffdb2
1 kyra_original DRIBBLE SIDE b=12.3 mv=1 fast=1 loco=0 > basket_kyra_original_07 44001011 444f1c8b 4434d908
1 kyra_original IDLE BACK pose=WINNER aim=-1 pull=1.4 b=5 > basket_kyra_original_33 44000000 4456c000 44450000
1 kyra_original IDLE BACK pose=WINNER aim=-1 pull=1.4 b=5 mir=1 > basket_kyra_original_33 43f40000 4456c000 44450000
1 kyra_original IDLE BACK pose=LOSER aim=-1 pull=1.4 b=5 > basket_kyra_original_34 44000000 4456c000 44450000
1 kyra_original IDLE BACK pose=LOSER aim=-1 pull=1.4 b=5 mir=1 > basket_kyra_original_34 43f40000 4456c000 44450000
1 kyra_original IDLE BACK pose=SPECTATOR aim=-1 pull=1.4 b=5 > basket_kyra_original_35 44000000 4456c000 44450000
1 kyra_original IDLE BACK pose=SPECTATOR aim=-1 pull=1.4 b=5 mir=1 > basket_kyra_original_35 43f40000 4456c000 44450000
1 kyra_original IDLE FRONT style=BOT shot=GRANNY > basket_kyra_original_00 4401cccd 44596000 44450000
1 kyra_original IDLE FRONT style=BOT shot=GRANNY mir=1 > basket_kyra_original_00 4401cccd 44596000 44450000
1 kyra_original SHOT_SET FRONT style=BOT shot=GRANNY > basket_kyra_original_form_front_set 4401cccd 44596000 44450000
1 kyra_original SHOT_SET FRONT style=BOT shot=GRANNY mir=1 > basket_kyra_original_form_front_set 4401cccd 44596000 44450000
1 kyra_original DUNK BACK > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=0 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK BACK act=1 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=2 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK BACK act=3 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=4 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=5 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=6 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=7 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=8 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=9 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK BACK act=10 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK SIDE > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=0 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK SIDE act=1 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK SIDE act=2 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=3 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=4 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=5 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=6 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=7 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=8 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=9 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK SIDE act=10 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK FRONT > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=0 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=1 > basket_kyra_original_22 43fa0000 443501c1 443232e3
1 kyra_original DUNK FRONT act=2 > basket_kyra_original_23 44063a50 443501c1 443232e3
1 kyra_original DUNK FRONT act=3 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=4 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=5 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=6 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=7 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=8 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=9 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original DUNK FRONT act=10 > basket_kyra_original_21 43fa0000 4430ed31 442ddba6
1 kyra_original SHOT_SET SIDE mir=1 vs=0.5 > basket_kyra_original_form_side_set 43f19810 4439801f 443786bd
1 kyra_original IDLE FRONT vs=0.5 > basket_kyra_original_00 43fa0000 444d4c07 443757a4
1 kyra_original SHOT_SET SIDE mir=1 vs=1.1 > basket_kyra_original_form_side_set 43ef1f22 442de20a 442b5404
1 kyra_original IDLE FRONT vs=1.1 > basket_kyra_original_00 43fa0000 44478082 442b1711
1 kyra_original SHOT_SET SIDE mir=1 vs=2 > basket_kyra_original_form_side_set 43eda362 4426e996 44240261
1 kyra_original IDLE FRONT vs=2 > basket_kyra_original_00 43fa0000 44440665 4423bd1f
1 kyra_original SHOT_SET SIDE mir=1 vs=0.9 > basket_kyra_original_form_side_set 43f1197a 44372d4e 44351632
1 kyra_original IDLE FRONT vs=0.9 > basket_kyra_original_00 43fa0000 444c2353 4434e454
1 kyra_original DRIBBLE FRONT mv=1 > basket_kyra_original_03 43fd0000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 fast=1 > basket_kyra_original_03 44002000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 up=204 > basket_kyra_original_03 43fd0000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=204 > basket_kyra_original_03 44002000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 up=205 > basket_kyra_original_03 43fd0000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=205 > basket_kyra_original_04 44002000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 up=249 > basket_kyra_original_03 43fd0000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=249 > basket_kyra_original_04 44002000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 up=250 > basket_kyra_original_04 43fd0000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=250 > basket_kyra_original_04 44002000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 up=409 > basket_kyra_original_04 43fd0000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=409 > basket_kyra_original_04 44002000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 up=410 > basket_kyra_original_04 43fd0000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=410 > basket_kyra_original_03 44002000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 up=499 > basket_kyra_original_04 43fd0000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=499 > basket_kyra_original_03 44002000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 up=500 > basket_kyra_original_03 43fd0000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=500 > basket_kyra_original_03 44002000 444f80e0 442f8ca8
1 kyra_original DRIBBLE FRONT mv=1 up=123456789 > basket_kyra_original_04 43fd0000 444f486a 442f5432
1 kyra_original DRIBBLE FRONT mv=1 fast=1 up=123456789 > basket_kyra_original_03 44002000 444f80e0 442f8ca8
1 - IDLE BACK mir=1 > - 4401cccd 44596000 44450000
1 - IDLE SIDE mir=1 > - 4401cccd 44596000 44450000
1 - IDLE FRONT mir=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK mir=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE mir=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mir=1 > - 4401cccd 44596000 44450000
1 - SHOT_SET BACK mir=1 > - 4401cccd 44596000 44450000
1 - SHOT_SET SIDE mir=1 > - 4401cccd 44596000 44450000
1 - SHOT_SET FRONT mir=1 > - 4401cccd 44596000 44450000
1 - STEAL BACK mir=1 > - 4401cccd 44596000 44450000
1 - STEAL SIDE mir=1 > - 4401cccd 44596000 44450000
1 - STEAL FRONT mir=1 > - 4401cccd 44596000 44450000
1 - DUNK BACK mir=1 > - 4401cccd 44596000 44450000
1 - DUNK SIDE mir=1 > - 4401cccd 44596000 44450000
1 - DUNK FRONT mir=1 > - 4401cccd 44596000 44450000
1 - RELEASE BACK mir=1 > - 4401cccd 44596000 44450000
1 - RELEASE SIDE mir=1 > - 4401cccd 44596000 44450000
1 - RELEASE FRONT mir=1 > - 4401cccd 44596000 44450000
1 - IDLE BACK hs=-1 > - 4401cccd 44596000 44450000
1 - IDLE SIDE hs=-1 > - 4401cccd 44596000 44450000
1 - IDLE FRONT hs=-1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK hs=-1 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE hs=-1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT hs=-1 > - 4401cccd 44596000 44450000
1 - SHOT_LOW BACK hs=-1 > - 4401cccd 44596000 44450000
1 - SHOT_LOW SIDE hs=-1 > - 4401cccd 44596000 44450000
1 - SHOT_LOW FRONT hs=-1 > - 4401cccd 44596000 44450000
1 - IDLE BACK mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - IDLE BACK mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - IDLE BACK mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - IDLE BACK mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - IDLE SIDE mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - IDLE SIDE mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - IDLE SIDE mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - IDLE SIDE mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - IDLE FRONT mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - IDLE FRONT mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - IDLE FRONT mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - IDLE FRONT mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - WALK BACK mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - WALK BACK mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - WALK BACK mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - WALK BACK mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - WALK SIDE mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - WALK SIDE mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - WALK SIDE mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - WALK SIDE mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - WALK FRONT mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - WALK FRONT mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - WALK FRONT mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - WALK FRONT mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - WAITING BACK mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - WAITING BACK mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - WAITING BACK mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - WAITING BACK mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - WAITING SIDE mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - WAITING SIDE mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - WAITING SIDE mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - WAITING SIDE mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - WAITING FRONT mv=1 loco=0 > - 4401cccd 44596000 44450000
1 - WAITING FRONT mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - WAITING FRONT mv=1 loco=2 > - 4401cccd 44596000 44450000
1 - WAITING FRONT mv=1 loco=5 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK hs=-1 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK hs=0 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK hs=-0.3 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE hs=-1 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE hs=0 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE hs=-0.3 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT hs=-1 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT hs=0 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT hs=-0.3 mv=1 fast=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK ph=0 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK ph=0.5 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK ph=0.75 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK ph=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK ph=1.3 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK ph=-0.2 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK ph=0.499 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK ph=0.501 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE ph=0 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE ph=0.5 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE ph=0.75 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE ph=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE ph=1.3 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE ph=-0.2 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE ph=0.499 > - 4401cccd 44596000 44450000
1 - DRIBBLE SIDE ph=0.501 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT ph=0 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT ph=0.5 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT ph=0.75 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT ph=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT ph=1.3 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT ph=-0.2 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT ph=0.499 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT ph=0.501 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT b=0 ph=0.75 > - 4401cccd 44534000 44450000
1 - DRIBBLE SIDE b=0 mv=1 fast=1 loco=0 > - 4401cccd 44534000 44450000
1 - DRIBBLE FRONT b=49 ph=0.75 > - 4401cccd 445f8000 44450000
1 - DRIBBLE SIDE b=49 mv=1 fast=1 loco=0 > - 4401cccd 445f8000 44450000
1 - DRIBBLE FRONT b=60 ph=0.75 > - 4401cccd 44624000 44450000
1 - DRIBBLE SIDE b=60 mv=1 fast=1 loco=0 > - 4401cccd 44624000 44450000
1 - DRIBBLE FRONT b=-5 ph=0.75 > - 4401cccd 44520000 44450000
1 - DRIBBLE SIDE b=-5 mv=1 fast=1 loco=0 > - 4401cccd 44520000 44450000
1 - DRIBBLE FRONT b=12.3 ph=0.75 > - 4401cccd 44565333 44450000
1 - DRIBBLE SIDE b=12.3 mv=1 fast=1 loco=0 > - 4401cccd 44565333 44450000
1 - IDLE BACK pose=WINNER aim=-1 pull=1.4 b=5 > - 44000000 4456c000 44450000
1 - IDLE BACK pose=WINNER aim=-1 pull=1.4 b=5 mir=1 > - 44000000 4456c000 44450000
1 - IDLE BACK pose=LOSER aim=-1 pull=1.4 b=5 > - 44000000 4456c000 44450000
1 - IDLE BACK pose=LOSER aim=-1 pull=1.4 b=5 mir=1 > - 44000000 4456c000 44450000
1 - IDLE BACK pose=SPECTATOR aim=-1 pull=1.4 b=5 > - 44000000 4456c000 44450000
1 - IDLE BACK pose=SPECTATOR aim=-1 pull=1.4 b=5 mir=1 > - 44000000 4456c000 44450000
1 - IDLE FRONT style=BOT shot=GRANNY > - 4401cccd 44596000 44450000
1 - IDLE FRONT style=BOT shot=GRANNY mir=1 > - 4401cccd 44596000 44450000
1 - SHOT_SET FRONT style=BOT shot=GRANNY > - 4401cccd 44596000 44450000
1 - SHOT_SET FRONT style=BOT shot=GRANNY mir=1 > - 4401cccd 44596000 44450000
1 - DUNK BACK > - 4401cccd 44596000 44450000
1 - DUNK BACK act=0 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=1 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=2 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=3 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=4 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=5 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=6 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=7 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=8 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=9 > - 4401cccd 44596000 44450000
1 - DUNK BACK act=10 > - 4401cccd 44596000 44450000
1 - DUNK SIDE > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=0 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=1 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=2 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=3 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=4 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=5 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=6 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=7 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=8 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=9 > - 4401cccd 44596000 44450000
1 - DUNK SIDE act=10 > - 4401cccd 44596000 44450000
1 - DUNK FRONT > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=0 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=1 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=2 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=3 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=4 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=5 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=6 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=7 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=8 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=9 > - 4401cccd 44596000 44450000
1 - DUNK FRONT act=10 > - 4401cccd 44596000 44450000
1 - SHOT_SET SIDE mir=1 vs=0.5 > - 4401cccd 44596000 44493333
1 - IDLE FRONT vs=0.5 > - 4401cccd 44596000 44493333
1 - SHOT_SET SIDE mir=1 vs=1.1 > - 4401cccd 44596000 44423333
1 - IDLE FRONT vs=1.1 > - 4401cccd 44596000 44423333
1 - SHOT_SET SIDE mir=1 vs=2 > - 4401cccd 44596000 443e0000
1 - IDLE FRONT vs=2 > - 4401cccd 44596000 443e0000
1 - SHOT_SET SIDE mir=1 vs=0.9 > - 4401cccd 44596000 4447cccd
1 - IDLE FRONT vs=0.9 > - 4401cccd 44596000 4447cccd
1 - DRIBBLE FRONT mv=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=204 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=204 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=205 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=205 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=249 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=249 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=250 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=250 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=409 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=409 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=410 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=410 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=499 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=499 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=500 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=500 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 up=123456789 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT mv=1 fast=1 up=123456789 > - 4401cccd 44596000 44450000
2 woman_dark IDLE BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_standing 444db636 44c6efb7 44a59b48
2 woman_dark IDLE SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_02 4441dadb 44c65641 44a55de6
2 woman_dark IDLE FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_front_defense 44503abf 44c7a7de 44aa0ae5
2 woman_dark WAITING BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_standing 444db636 44c6efb7 44a59b48
2 woman_dark WAITING SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_02 4441dadb 44c65641 44a55de6
2 woman_dark WAITING FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_front_defense 44503abf 44c7a7de 44aa0ae5
2 woman_dark WALK BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_standing 444db636 44c6efb7 44a59b48
2 woman_dark WALK SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_02 4441dadb 44c65641 44a55de6
2 woman_dark WALK FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_front_defense 44503abf 44c7a7de 44aa0ae5
2 woman_dark DRIBBLE BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_standing 4442431b 44c9ffb7 44a59b48
2 woman_dark DRIBBLE SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_02 443c556e 44c96641 44a55de6
2 woman_dark DRIBBLE FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_front_defense 44438560 44cab7de 44aa0ae5
2 woman_dark STEAL BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_steal_back 4440699a 44d6a000 44b2dac6
2 woman_dark STEAL SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_steal_side 4440699a 44d6a000 44b3743c
2 woman_dark STEAL FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_steal_front 4440699a 44d6a000 44b32222
2 woman_dark BLOCK BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_block_back 4450f40a 44a80735 44a477b5
2 woman_dark BLOCK SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_block_side 445394a8 449fe35b 449c5ffc
2 woman_dark BLOCK FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_block_front 44528751 44a8e019 44a55de6
2 woman_dark REBOUND BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_rebound_back 4440699a 44d6a000 44a17867
2 woman_dark REBOUND SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_rebound_side 4440699a 44d6a000 44a39184
2 woman_dark REBOUND FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_rebound_front 4440699a 44d6a000 449ec5d4
2 woman_dark DUNK BACK x=731.25 y=1802.5 > woman_dark_dunk_back_one_hand 44557314 44ab402c 44a81773
2 woman_dark DUNK SIDE x=731.25 y=1802.5 > woman_dark_dunk_side_two_hand_gather 444df92d 44ace93d 44a9b9fa
2 woman_dark DUNK FRONT x=731.25 y=1802.5 > woman_dark_dunk_front_two_hand_power 444559b9 44ae2669 44aba244
2 woman_dark SHOT_LOW BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_back_low 443712b8 44c1e345 44ab0fc7
2 woman_dark SHOT_LOW SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_side_low 4452767c 44c0c741 44a5aaa1
2 woman_dark SHOT_LOW FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_front_low 4436dc70 44c1d68c 44a5aaa1
2 woman_dark SHOT_MID BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_back_mid 4436b6d1 44b25551 44ab0fc7
2 woman_dark SHOT_MID SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_side_mid 4450d2e5 44b3c9a3 44a3de3f
2 woman_dark SHOT_MID FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_front_mid 44355d92 44a2ee5f 449f128f
2 woman_dark SHOT_SET BACK x=731.25 y=1802.5 mir=1 vs=1.1 > basket_woman_dark_form_back_set 44313ca6 44a63ae2 44a3ed98
2 woman_dark SHOT_SET SIDE x=731.25 y=1802.5 mir=1 vs=1.1 > basket_woman_dark_form_side_set 442677fc 44a1875e 449ddfa3
2 woman_dark SHOT_SET FRONT x=731.25 y=1802.5 mir=1 vs=1.1 > basket_woman_dark_form_front_set 443e3ada 44a11ee0 449da9ec
2 woman_dark RELEASE BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_after_throw 4440699a 44d6a000 44a35422
2 woman_dark RELEASE SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_17 44427ec2 44a03be3 449ddfa2
2 woman_dark RELEASE FRONT x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_15 442ce308 44a7432e 44a52830
2 kyra IDLE BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_01 4436d000 44c749fa 44a94ac1
2 kyra IDLE SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_02 444c2344 44c6aa0b 44a8aad2
2 kyra IDLE FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_00 4436d000 44c6df5b 44a8e022
2 kyra WAITING BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_01 4436d000 44c749fa 44a94ac1
2 kyra WAITING SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_02 444c2344 44c6aa0b 44a8aad2
2 kyra WAITING FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_00 4436d000 44c6df5b 44a8e022
2 kyra WALK BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_01 4436d000 44c749fa 44a94ac1
2 kyra WALK SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_02 444c2344 44c6aa0b 44a8aad2
2 kyra WALK FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_00 4436d000 44c6df5b 44a8e022
2 kyra DRIBBLE BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_22 4439d000 44d254f8 44b844f6
2 kyra DRIBBLE SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_23 44417371 44d084f5 44b57873
2 kyra DRIBBLE FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_21 4439d000 44d031b3 44b3afee
2 kyra STEAL BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_19 4436d000 44ceb14e 44b6b123
2 kyra STEAL SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_20 444abecd 44cf4b83 44b8d2e7
2 kyra STEAL FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_18 4436d000 44ce3ea9 44b6342c
2 kyra BLOCK BACK x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_highblock_back 4444d8bc 44a588f8 44a22dd1
2 kyra BLOCK SIDE x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_highblock_side 445743e0 44a103a9 448c474a
2 kyra BLOCK FRONT x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_highblock_front 444da3d0 4491dc78 448d991c
2 kyra REBOUND BACK x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_rebound_back 443a38fe 44a2c1d9 449fa970
2 kyra REBOUND SIDE x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_rebound_side 443978c4 44a91c30 4491fbc4
2 kyra REBOUND FRONT x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_rebound_front 443a5476 44a01031 4498c1aa
2 kyra DUNK BACK x=731.25 y=1802.5 > basket_kyra_wings_dunk_back 44415058 44ad76e9 44a58a7f
2 kyra DUNK SIDE x=731.25 y=1802.5 > basket_kyra_wings_dunk_side 4442c0b4 44b3bba4 44a4bd24
2 kyra DUNK FRONT x=731.25 y=1802.5 > basket_kyra_wings_dunk_front 4428efdd 44ad745e 44ab2b41
2 kyra SHOT_LOW BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_10 4436d000 44cd1f56 44b05f6c
2 kyra SHOT_LOW SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_11 444b5316 44cc16e5 44b06fac
2 kyra SHOT_LOW FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_09 4436d000 44cb3f78 44ae7f8e
2 kyra SHOT_MID BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_13 4436d000 44bc7c18 44a9156d
2 kyra SHOT_MID SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_14 444c2348 44bbdc23 44a87578
2 kyra SHOT_MID FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_12 4436d000 44bc1175 44a8aaca
2 kyra SHOT_SET BACK x=731.25 y=1802.5 mir=1 vs=1.1 > basket_kyra_wings_set_back 44304ae9 44ab0102 449df67a
2 kyra SHOT_SET SIDE x=731.25 y=1802.5 mir=1 vs=1.1 > basket_kyra_wings_set_side 44297cfa 44ab8db5 44999910
2 kyra SHOT_SET FRONT x=731.25 y=1802.5 mir=1 vs=1.1 > basket_kyra_wings_set_front 443e5ffa 44a838d6 449a67f7
2 kyra RELEASE BACK x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_release_back 4441b1b8 44a5a1c0 449d701e
2 kyra RELEASE SIDE x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_release_side 443f781e 44a5a009 44982b2e
2 kyra RELEASE FRONT x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_release_front 442912e7 44a5a260 449f4c1c
2 - IDLE BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - IDLE SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - IDLE FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - WAITING BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - WAITING SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - WAITING FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - WALK BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - WALK SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - WALK FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - DRIBBLE BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - DRIBBLE SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - DRIBBLE FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - STEAL BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - STEAL SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - STEAL FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - BLOCK BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - BLOCK SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - BLOCK FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - REBOUND BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - REBOUND SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - REBOUND FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - DUNK BACK x=731.25 y=1802.5 > - 4440699a 44d6a000 44c55000
2 - DUNK SIDE x=731.25 y=1802.5 > - 4440699a 44d6a000 44c55000
2 - DUNK FRONT x=731.25 y=1802.5 > - 4440699a 44d6a000 44c55000
2 - SHOT_LOW BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - SHOT_LOW SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - SHOT_LOW FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - SHOT_MID BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - SHOT_MID SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - SHOT_MID FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - SHOT_SET BACK x=731.25 y=1802.5 mir=1 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - SHOT_SET SIDE x=731.25 y=1802.5 mir=1 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - SHOT_SET FRONT x=731.25 y=1802.5 mir=1 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - RELEASE BACK x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - RELEASE SIDE x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
2 - RELEASE FRONT x=731.25 y=1802.5 vs=1.1 > - 4440699a 44d6a000 44c28333
3 woman_dark IDLE BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_standing 44592951 44b9bf93 4487c0ed
3 woman_dark IDLE SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_02 44476048 44b8d962 448764d9
3 woman_dark IDLE FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_front_defense 445cf01e 44bad3ce 448e6858
3 woman_dark WAITING BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_standing 44592951 44b9bf93 4487c0ed
3 woman_dark WAITING SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_02 44476048 44b8d962 448764d9
3 woman_dark WAITING FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_front_defense 445cf01e 44bad3ce 448e6858
3 woman_dark WALK BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_standing 44592951 44b9bf93 4487c0ed
3 woman_dark WALK SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_02 44476048 44b8d962 448764d9
3 woman_dark WALK FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_front_defense 445cf01e 44bad3ce 448e6858
3 woman_dark DRIBBLE BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_standing 4447fca8 44bccf93 4487c0ed
3 woman_dark DRIBBLE SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_02 443f1824 44bbe962 448764d9
3 woman_dark DRIBBLE FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_front_defense 4449e00f 44bde3ce 448e6858
3 woman_dark STEAL BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_steal_back 44453666 44cfc000 449ba028
3 woman_dark STEAL SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_steal_side 44453666 44cfc000 449c8659
3 woman_dark STEAL FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_steal_front 44453666 44cfc000 449c0b32
3 woman_dark BLOCK BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_block_back 445e060e 448b62d1 44860b90
3 woman_dark BLOCK SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_block_side 4461f6fb 447e5a10 4473cff4
3 woman_dark BLOCK FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_block_front 446062f9 448ca825 448764d9
3 woman_dark REBOUND BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_rebound_back 44453666 44cfc000 44818c9a
3 woman_dark REBOUND SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_rebound_side 44453666 44cfc000 4484b246
3 woman_dark REBOUND FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_rebound_front 44453666 44cfc000 447b017c
3 woman_dark DUNK BACK x=731.25 y=1802.5 > woman_dark_dunk_back_one_hand 4464c49e 44903841 448b7b2c
3 woman_dark DUNK SIDE x=731.25 y=1802.5 > woman_dark_dunk_side_two_hand_gather 44598dc4 4492b5dc 448deef8
3 woman_dark DUNK FRONT x=731.25 y=1802.5 > woman_dark_dunk_front_two_hand_power 444c9e95 4494919c 4490cb65
3 woman_dark SHOT_LOW BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_back_low 44373414 44b22ce7 448fefaa
3 woman_dark SHOT_LOW SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_side_low 446049ba 44b082e2 4487d7f2
3 woman_dark SHOT_LOW FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_front_low 4436e2a6 44b219d2 4487d7f2
3 woman_dark SHOT_MID BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_back_mid 4436aa3b 449ad7fa 448fefaa
3 woman_dark SHOT_MID SIDE x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_side_mid 445dd457 449d0674 4485255f
3 woman_dark SHOT_MID FRONT x=731.25 y=1802.5 vs=1.1 > woman_dark_shot_front_mid 4434a45b 4483bd8e 447be7ac
3 woman_dark SHOT_SET BACK x=731.25 y=1802.5 mir=1 vs=1.1 > basket_woman_dark_form_back_set 442e72f7 4488b052 44853c63
3 woman_dark SHOT_SET SIDE x=731.25 y=1802.5 mir=1 vs=1.1 > basket_woman_dark_form_side_set 441e4bfa 4481a30c 44784ee9
3 woman_dark SHOT_SET FRONT x=731.25 y=1802.5 mir=1 vs=1.1 > basket_woman_dark_form_front_set 4441f049 44810651 4477adc6
3 woman_dark RELEASE BACK x=731.25 y=1802.5 vs=1.1 > woman_dark_back_after_throw 44453666 44cfc000 44845632
3 woman_dark RELEASE SIDE x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_17 44485624 447f63aa 44784ee8
3 woman_dark RELEASE FRONT x=731.25 y=1802.5 vs=1.1 > basket_woman_dark_15 4427ec8c 448a3cc5 44871448
3 kyra IDLE BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_01 4436d000 44ba46f7 448d4822
3 kyra IDLE SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_02 4456cce6 44b95711 448c583c
3 kyra IDLE FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_00 4436d000 44b9a708 448ca833
3 kyra WAITING BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_01 4436d000 44ba46f7 448d4822
3 kyra WAITING SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_02 4456cce6 44b95711 448c583c
3 kyra WAITING FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_00 4436d000 44b9a708 448ca833
3 kyra WALK BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_01 4436d000 44ba46f7 448d4822
3 kyra WALK SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_02 4456cce6 44b95711 448c583c
3 kyra WALK FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_00 4436d000 44b9a708 448ca833
3 kyra DRIBBLE BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_22 443b5000 44c94f74 44a3bf71
3 kyra DRIBBLE SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_23 4446c52a 44c69770 449f8cac
3 kyra DRIBBLE FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_21 443b5000 44c61a8e 449cdfe6
3 kyra STEAL BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_19 4436d000 44c561f6 44a161b5
3 kyra STEAL SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_20 4454b634 44c64944 44a4945a
3 kyra STEAL FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_18 4436d000 44c4b5fe 44a0a642
3 kyra BLOCK BACK x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_highblock_back 444bdd1b 4487a573 44829cb9
3 kyra BLOCK SIDE x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_highblock_side 44677dd1 4480dd7f 444385e1
3 kyra BLOCK FRONT x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_highblock_front 44590db8 44544569 44477b56
3 kyra REBOUND BACK x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_rebound_back 443bed7c 44837ac4 447dac4d
3 kyra REBOUND SIDE x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_rebound_side 443acd26 448d0249 4454a34d
3 kyra REBOUND FRONT x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_rebound_front 443c16b1 447ee093 4468f4fe
3 kyra DUNK BACK x=731.25 y=1802.5 > basket_kyra_wings_dunk_back 44469084 44938a5d 4487a7be
3 kyra DUNK SIDE x=731.25 y=1802.5 > basket_kyra_wings_dunk_side 4448b90c 449cf177 448673b6
3 kyra DUNK FRONT x=731.25 y=1802.5 > basket_kyra_wings_dunk_front 4421ffcc 4493868d 449018e1
3 kyra SHOT_LOW BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_10 4436d000 44c30700 4497e722
3 kyra SHOT_LOW SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_11 445594a0 44c17a57 4497ff82
3 kyra SHOT_LOW FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_09 4436d000 44c03734 44951755
3 kyra SHOT_MID BACK x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_13 4436d000 44aa1225 448cf824
3 kyra SHOT_MID SIDE x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_14 4456ccec 44a92235 448c0834
3 kyra SHOT_MID FRONT x=731.25 y=1802.5 vs=1.1 > basket_gaya_ground_12 4436d000 44a97231 448c5830
3 kyra SHOT_SET BACK x=731.25 y=1802.5 mir=1 vs=1.1 > basket_kyra_wings_set_back 442d085d 448fd984 44789370
3 kyra SHOT_SET SIDE x=731.25 y=1802.5 mir=1 vs=1.1 > basket_kyra_wings_set_side 4422d376 4490ac90 446b7b31
3 kyra SHOT_SET FRONT x=731.25 y=1802.5 mir=1 vs=1.1 > basket_kyra_wings_set_front 444227f6 448bad40 446de7e4
3 kyra RELEASE BACK x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_release_back 44472294 4487ca9e 44770056
3 kyra RELEASE SIDE x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_release_side 4443cc2d 4487c80d 44673189
3 kyra RELEASE FRONT x=731.25 y=1802.5 vs=1.1 > basket_kyra_wings_release_front 4422345a 4487cb91 447c9456
3 - IDLE BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - IDLE SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - IDLE FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - WAITING BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - WAITING SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - WAITING FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - WALK BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - WALK SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - WALK FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - DRIBBLE BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - DRIBBLE SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - DRIBBLE FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - STEAL BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - STEAL SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - STEAL FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - BLOCK BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - BLOCK SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - BLOCK FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - REBOUND BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - REBOUND SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - REBOUND FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - DUNK BACK x=731.25 y=1802.5 > - 44453666 44cfc000 44b75000
3 - DUNK SIDE x=731.25 y=1802.5 > - 44453666 44cfc000 44b75000
3 - DUNK FRONT x=731.25 y=1802.5 > - 44453666 44cfc000 44b75000
3 - SHOT_LOW BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - SHOT_LOW SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - SHOT_LOW FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - SHOT_MID BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - SHOT_MID SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - SHOT_MID FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - SHOT_SET BACK x=731.25 y=1802.5 mir=1 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - SHOT_SET SIDE x=731.25 y=1802.5 mir=1 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - SHOT_SET FRONT x=731.25 y=1802.5 mir=1 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - RELEASE BACK x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - RELEASE SIDE x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
3 - RELEASE FRONT x=731.25 y=1802.5 vs=1.1 > - 44453666 44cfc000 44b31ccd
1 woman_dark IDLE FRONT dg=FRONT > basket_woman_dark_diag_front_idle 4404aed7 4448f63a 442ca116
1 woman_dark DRIBBLE FRONT dg=FRONT > basket_woman_dark_diag_front_idle 4400d76c 444f163a 442ca116
1 woman_dark SHOT_LOW FRONT dg=FRONT > basket_woman_dark_diag_front_low 4402a378 4447cf4a 442ff419
1 woman_dark SHOT_MID FRONT dg=FRONT > basket_woman_dark_diag_front_low 4402a378 4447cf4a 442ff419
1 woman_dark SHOT_SET FRONT dg=FRONT > basket_woman_dark_diag_front_set 44021335 442ee0d9 442bbae5
1 woman_dark RELEASE FRONT dg=FRONT > basket_woman_dark_diag_front_release 43f4197d 442c3e97 442a9ce6
1 woman_dark STEAL FRONT dg=FRONT > woman_dark_steal_front 4401cccd 44596000 443704d8
1 woman_dark WALK FRONT dg=FRONT mv=1 loco=1 > basket_woman_dark_diag_front_run2 440679ec 444626b2 44357c20
1 woman_dark DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_woman_dark_diag_front_run1 43ff11c7 444e3f16 4434f797
1 nova IDLE FRONT dg=FRONT > basket_nova_diag_front_idle 4405526e 44496598 442ee31d
1 nova DRIBBLE FRONT dg=FRONT > basket_nova_diag_front_idle 44012937 444f8598 442ee31d
1 nova SHOT_LOW FRONT dg=FRONT > basket_nova_diag_front_low 4402e038 4448d313 4433cb96
1 nova SHOT_MID FRONT dg=FRONT > basket_nova_diag_front_low 4402e038 4448d313 4433cb96
1 nova SHOT_SET FRONT dg=FRONT > basket_nova_diag_front_set 43f1021d 44304106 442d2cf6
1 nova RELEASE FRONT dg=FRONT > basket_nova_diag_front_release 4402d398 442ee6b8 442d5a10
1 nova STEAL FRONT dg=FRONT > nova_steal_front 4401cccd 44596000 443c8104
1 nova WALK FRONT dg=FRONT mv=1 loco=1 > basket_nova_diag_front_run2 4400a19b 444acb0f 44340c05
1 nova DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_nova_diag_front_run1 43fd96c5 444ba3c4 4434f3fc
1 coach_67 IDLE FRONT dg=FRONT > basket_coach_67_diag_front_idle 4408f5c4 444d6656 44295144
1 coach_67 DRIBBLE FRONT dg=FRONT > basket_coach_67_diag_front_idle 4402fae2 44538656 44295144
1 coach_67 SHOT_LOW FRONT dg=FRONT > basket_coach_67_diag_front_low 440286fe 444d85c4 442d5ced
1 coach_67 SHOT_MID FRONT dg=FRONT > basket_coach_67_diag_front_low 440286fe 444d85c4 442d5ced
1 coach_67 SHOT_SET FRONT dg=FRONT > basket_coach_67_diag_front_set 440388d5 442db10b 4429b5f4
1 coach_67 RELEASE FRONT dg=FRONT > basket_coach_67_diag_front_release 43fffcd8 442acc13 44291eec
1 coach_67 STEAL FRONT dg=FRONT > coach_67_steal_front 4401cccd 44596000 442f239c
1 coach_67 WALK FRONT dg=FRONT mv=1 loco=1 > basket_coach_67_diag_front_run2 4406fa45 444640c4 44305e7b
1 coach_67 DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_coach_67_diag_front_run1 44004062 444b3610 4430b4c9
1 zephyr IDLE FRONT dg=FRONT > basket_zephyr_diag_front_idle 4407e9c4 444be493 442c7ea5
1 zephyr DRIBBLE FRONT dg=FRONT > basket_zephyr_diag_front_dribble 4403a12c 44503cba 442dcc03
1 zephyr SHOT_LOW FRONT dg=FRONT > basket_zephyr_diag_front_low 4401c0a9 444c0755 44335ed3
1 zephyr SHOT_MID FRONT dg=FRONT > basket_zephyr_diag_front_low 4401c0a9 444c0755 44335ed3
1 zephyr SHOT_SET FRONT dg=FRONT > basket_zephyr_wings_dset_front 44009173 44289924 44192cd8
1 zephyr RELEASE FRONT dg=FRONT > basket_zephyr_wings_drel_front 43eab518 442374cb 4413e9c9
1 zephyr STEAL FRONT dg=FRONT > basket_comet_ground_18 43fa0000 444ff2ac 44354eac
1 zephyr WALK FRONT dg=FRONT mv=1 loco=1 > basket_zephyr_diag_front_run2 4405a468 44443442 442fc6bb
1 zephyr DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_zephyr_diag_front_run1 43fec5c6 444993a3 442f4162
1 flare IDLE FRONT dg=FRONT > basket_flare_diag_front_idle 44056a84 444972c6 442a3a8c
1 flare DRIBBLE FRONT dg=FRONT > basket_flare_diag_front_idle 44013542 444f92c6 442a3a8c
1 flare SHOT_LOW FRONT dg=FRONT > basket_flare_diag_front_low 43ffe0b8 444a8d90 44335de0
1 flare SHOT_MID FRONT dg=FRONT > basket_flare_diag_front_low 43ffe0b8 444a8d90 44335de0
1 flare SHOT_SET FRONT dg=FRONT > basket_flare_diag_front_set 4401d42e 442852dc 44249c13
1 flare RELEASE FRONT dg=FRONT > basket_flare_diag_front_release 43e933d8 4422ad79 4420c009
1 flare STEAL FRONT dg=FRONT > flare_steal_front 4401cccd 44596000 44366e7f
1 flare WALK FRONT dg=FRONT mv=1 loco=1 > basket_flare_diag_front_run2 4404b6be 4446a2a3 4435a313
1 flare DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_flare_diag_front_run1 43fee54c 444d1c3a 4434c1dc
1 bob IDLE FRONT dg=FRONT > basket_bob_diag_front_idle 4404fa0b 44514af2 44352000
1 bob DRIBBLE FRONT dg=FRONT > basket_bob_diag_front_idle 4400fd06 44576af2 44352000
1 bob SHOT_LOW FRONT dg=FRONT > basket_bob_diag_front_low 4400a4fe 444f074f 44395ce9
1 bob SHOT_MID FRONT dg=FRONT > basket_bob_diag_front_low 4400a4fe 444f074f 44395ce9
1 bob SHOT_SET FRONT dg=FRONT > basket_bob_diag_front_set 440242f3 44381dd7 4434ecf2
1 bob RELEASE FRONT dg=FRONT > basket_bob_diag_front_release 43ed83df 44318e82 443016e0
1 bob STEAL FRONT dg=FRONT > basket_bob_18 4403efdd 443d6f58 443c251f
1 bob WALK FRONT dg=FRONT mv=1 loco=1 > basket_bob_diag_front_run2 4406d7c0 444918cc 443b5b75
1 bob DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_bob_diag_front_run1 43fec1c5 444f3b54 4439a31c
1 rooza IDLE FRONT dg=FRONT > basket_rooza_diag_front_idle 4404a843 4453d3e2 443c6902
1 rooza DRIBBLE FRONT dg=FRONT > basket_rooza_diag_front_idle 4400d422 4459f3e2 443c6902
1 rooza SHOT_LOW FRONT dg=FRONT > basket_rooza_diag_front_low 44007bdd 44565ed1 443ca59f
1 rooza SHOT_MID FRONT dg=FRONT > basket_rooza_diag_front_low 44007bdd 44565ed1 443ca59f
1 rooza SHOT_SET FRONT dg=FRONT > basket_rooza_diag_front_set 44026950 444299d1 443ccc30
1 rooza RELEASE FRONT dg=FRONT > basket_rooza_diag_front_release 43fdbf88 443e024b 443ced40
1 rooza STEAL FRONT dg=FRONT > basket_rooza_18 440330f2 443e1b33 443cd736
1 rooza WALK FRONT dg=FRONT mv=1 loco=1 > basket_rooza_diag_front_run2 4405c129 445282ac 443cc6ae
1 rooza DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_rooza_diag_front_run1 43fe148e 445460cb 443cf2c2
1 unicorn_32 IDLE FRONT dg=FRONT > basket_unicorn_32_diag_front_idle 4408dc5a 444f6137 442b9af4
1 unicorn_32 DRIBBLE FRONT dg=FRONT > basket_unicorn_32_diag_front_idle 4402ee2d 44558137 442b9af4
1 unicorn_32 SHOT_LOW FRONT dg=FRONT > basket_unicorn_32_diag_front_low 4400abc3 444e799e 442c726d
1 unicorn_32 SHOT_MID FRONT dg=FRONT > basket_unicorn_32_diag_front_low 4400abc3 444e799e 442c726d
1 unicorn_32 SHOT_SET FRONT dg=FRONT > basket_unicorn_32_diag_front_set 43f202bb 4429a77d 4422ece4
1 unicorn_32 RELEASE FRONT dg=FRONT > basket_unicorn_32_diag_front_release 43fd3887 442ae930 44293cf0
1 unicorn_32 STEAL FRONT dg=FRONT > basket_unicorn_32_18 4405d790 44365b9d 4434cfaf
1 unicorn_32 WALK FRONT dg=FRONT mv=1 loco=1 > basket_unicorn_32_diag_front_run2 440938bc 444acb90 442c21a0
1 unicorn_32 DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_unicorn_32_diag_front_run1 43feb537 444f2b1c 442ceba1
1 kyra IDLE FRONT dg=FRONT > basket_kyra_diag_front_idle 44075a7e 444a1e10 442ed1a4
1 kyra DRIBBLE FRONT dg=FRONT > basket_kyra_diag_front_dribble 4404e07a 4453d1d6 4439709d
1 kyra SHOT_LOW FRONT dg=FRONT > basket_kyra_diag_front_low 440144e3 44482e78 4430be41
1 kyra SHOT_MID FRONT dg=FRONT > basket_kyra_diag_front_low 440144e3 44482e78 4430be41
1 kyra SHOT_SET FRONT dg=FRONT > basket_kyra_wings_dset_front 44014dac 442b1cb4 441e7a8c
1 kyra RELEASE FRONT dg=FRONT > basket_kyra_wings_drel_front 43f48294 44272eaa 441599e0
1 kyra STEAL FRONT dg=FRONT > basket_gaya_ground_18 43fa0000 444faa6b 4439cf6e
1 kyra WALK FRONT dg=FRONT mv=1 loco=1 > basket_kyra_diag_front_run2 4408ffa0 4444c51a 44303e4e
1 kyra DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_kyra_diag_front_run1 43fdc0b2 444ef440 443044b3
1 ace_23 IDLE FRONT dg=FRONT > basket_ace_23_diag_front_idle 4406fe16 44515262 44327a26
1 ace_23 DRIBBLE FRONT dg=FRONT > basket_ace_23_diag_front_idle 4401ff0b 44577262 44327a26
1 ace_23 SHOT_LOW FRONT dg=FRONT > basket_ace_23_diag_front_low 43feecbf 444e3763 44324c3a
1 ace_23 SHOT_MID FRONT dg=FRONT > basket_ace_23_diag_front_low 43feecbf 444e3763 44324c3a
1 ace_23 SHOT_SET FRONT dg=FRONT > basket_ace_23_diag_front_set 4401ed67 44320d73 442d7a32
1 ace_23 RELEASE FRONT dg=FRONT > basket_ace_23_diag_front_release 43ec434d 442fc32f 442e3d58
1 ace_23 STEAL FRONT dg=FRONT > basket_ace_23_18 440328c0 443f5017 443e174e
1 ace_23 WALK FRONT dg=FRONT mv=1 loco=1 > basket_ace_23_diag_front_run2 4407c6bb 4448626b 44373538
1 ace_23 DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_ace_23_diag_front_run1 43feeb0d 444ebcc4 4436834a
1 buddy_23 IDLE FRONT dg=FRONT > basket_buddy_23_diag_front_idle 440420f4 44502189 443aa94e
1 buddy_23 DRIBBLE FRONT dg=FRONT > basket_buddy_23_diag_front_idle 4400907a 44564189 443aa94e
1 buddy_23 SHOT_LOW FRONT dg=FRONT > basket_buddy_23_diag_front_low 44001243 445366ba 443aa94e
1 buddy_23 SHOT_MID FRONT dg=FRONT > basket_buddy_23_diag_front_low 44001243 445366ba 443aa94e
1 buddy_23 SHOT_SET FRONT dg=FRONT > basket_buddy_23_diag_front_set 4403afde 443ba0ec 4437ba7b
1 buddy_23 RELEASE FRONT dg=FRONT > basket_buddy_23_diag_front_release 43f63c75 4438ab48 44376bf6
1 buddy_23 STEAL FRONT dg=FRONT > basket_buddy_23_18 44031516 4441ec35 4440cba8
1 buddy_23 WALK FRONT dg=FRONT mv=1 loco=1 > basket_buddy_23_diag_front_run2 44058e1d 444f82a2 443d4e85
1 buddy_23 DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_buddy_23_diag_front_run1 43fd5192 4452b143 443d2743
1 kyra_original IDLE FRONT dg=FRONT > basket_kyra_original_diag_front_idle 4404cc92 444a8935 44313445
1 kyra_original DRIBBLE FRONT dg=FRONT > basket_kyra_original_diag_front_idle 4400e649 4450a935 44313445
1 kyra_original SHOT_LOW FRONT dg=FRONT > basket_kyra_original_diag_front_low 43ffa7ca 444e2adb 4438a7ed
1 kyra_original SHOT_MID FRONT dg=FRONT > basket_kyra_original_diag_front_low 43ffa7ca 444e2adb 4438a7ed
1 kyra_original SHOT_SET FRONT dg=FRONT > basket_kyra_original_diag_front_set 43f9cced 442c4699 44287278
1 kyra_original RELEASE FRONT dg=FRONT > basket_kyra_original_diag_front_release 43f1eba6 442c3d11 442a9b53
1 kyra_original STEAL FRONT dg=FRONT > basket_kyra_original_18 43fa0000 445146d7 443b8b88
1 kyra_original WALK FRONT dg=FRONT mv=1 loco=1 > basket_kyra_original_diag_front_run2 4407da22 44485168 4432dd8b
1 kyra_original DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > basket_kyra_original_diag_front_run1 43fc6338 445bc552 44330812
1 - IDLE FRONT dg=FRONT > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT dg=FRONT > - 4401cccd 44596000 44450000
1 - SHOT_LOW FRONT dg=FRONT > - 4401cccd 44596000 44450000
1 - SHOT_MID FRONT dg=FRONT > - 4401cccd 44596000 44450000
1 - SHOT_SET FRONT dg=FRONT > - 4401cccd 44596000 44450000
1 - RELEASE FRONT dg=FRONT > - 4401cccd 44596000 44450000
1 - STEAL FRONT dg=FRONT > - 4401cccd 44596000 44450000
1 - WALK FRONT dg=FRONT mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT dg=FRONT mv=1 loco=0 hs=-1 ph=0.6 > - 4401cccd 44596000 44450000
2 woman_dark SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_woman_dark_diag_front_set 43e3ab7e 43e576ee 43d79cbd
3 woman_dark RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_woman_dark_diag_front_release 443fa9c4 44922de4 448fbb5a
2 nova SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_nova_diag_front_set 4406e412 43eb847f 43ddf906
3 nova RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_nova_diag_front_release 44255538 44962a15 4493d718
2 coach_67 SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_coach_67_diag_front_set 43dd3f8c 43e03e32 43ceba32
3 coach_67 RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_coach_67_diag_front_release 442dd4bc 4490021c 448d7e62
2 zephyr SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_zephyr_wings_dset_front 43ea4cd2 43c9d50b 4385f888
3 zephyr RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_zephyr_wings_drel_front 444dc05c 4484ff30 445b5d5a
2 flare SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_flare_diag_front_set 43e4c0ce 43c89fc9 43b84854
3 flare RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_flare_diag_front_release 4450023c 4483d437 4480f00e
2 bob SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_bob_diag_front_set 43e2d96c 44070e72 44000948
3 bob RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_bob_diag_front_release 44498a31 449a25c3 4497f250
2 rooza SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_rooza_diag_front_set 43e230a2 441e1f35 44115ad2
3 rooza RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_rooza_diag_front_release 443130b3 44acd370 44ab33e0
2 unicorn_32 SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_unicorn_32_diag_front_set 4405c9cc 43ce7a8a 43b0df1e
3 unicorn_32 RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_unicorn_32_diag_front_release 4431fb36 44902dc9 448dab68
2 kyra SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_kyra_wings_dset_front 43e710a4 43d4e4b2 439d4e68
3 kyra RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_kyra_wings_drel_front 443f0c20 448a95fe 44606d9f
2 ace_23 SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_ace_23_diag_front_set 43e451d2 43f36e62 43df4cdd
3 ace_23 RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_ace_23_diag_front_release 444b6b0c 449774c7 44952c05
2 buddy_23 SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_buddy_23_diag_front_set 43dc93ca 440ec86e 440633dc
3 buddy_23 RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_buddy_23_diag_front_release 443c7550 44a4d0ed 44a2f1f2
2 kyra_original SHOT_SET FRONT dg=FRONT mir=1 vs=1.1 > basket_kyra_original_diag_front_set 43fa705e 43da036e 43c92add
3 kyra_original RELEASE FRONT dg=FRONT mir=1 x=731.25 y=1802.5 > basket_kyra_original_diag_front_release 4442ee86 44922b99 448fb8fd
1 woman_dark IDLE BACK dg=BACK > basket_woman_dark_diag_back_idle 44071a2a 44473873 442a9ce6
1 woman_dark DRIBBLE BACK dg=BACK > basket_woman_dark_diag_back_idle 44020d15 444d5873 442a9ce6
1 woman_dark SHOT_LOW BACK dg=BACK > basket_woman_dark_diag_back_low 44078cf9 44462627 443259f2
1 woman_dark SHOT_MID BACK dg=BACK > basket_woman_dark_diag_back_low 44078cf9 44462627 443259f2
1 woman_dark SHOT_SET BACK dg=BACK > basket_woman_dark_diag_back_set 440615fe 442ef3c0 442b2f63
1 woman_dark RELEASE BACK dg=BACK > basket_woman_dark_diag_back_release 4406c407 442c59a9 442ab8ce
1 woman_dark STEAL BACK dg=BACK > woman_dark_steal_back 4401cccd 44596000 4436c3f9
1 woman_dark WALK BACK dg=BACK mv=1 loco=1 > basket_woman_dark_diag_back_run2 44053840 44551662 4430c55d
1 woman_dark DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_woman_dark_diag_back_run1 43fdf51e 445bd128 44330855
1 nova IDLE BACK dg=BACK > basket_nova_diag_back_idle 4404e82e 444ac32a 442fb14e
1 nova DRIBBLE BACK dg=BACK > basket_nova_diag_back_idle 4400f417 4450e32a 442fb14e
1 nova SHOT_LOW BACK dg=BACK > basket_nova_diag_back_low 44087601 44459b31 44321be0
1 nova SHOT_MID BACK dg=BACK > basket_nova_diag_back_low 44087601 44459b31 44321be0
1 nova SHOT_SET BACK dg=BACK > basket_nova_diag_back_set 4404d1db 443290b9 442fe4da
1 nova RELEASE BACK dg=BACK > basket_nova_diag_back_release 4407db63 442fe6fa 442e623e
1 nova STEAL BACK dg=BACK > nova_steal_back 4401cccd 44596000 44404788
1 nova WALK BACK dg=BACK mv=1 loco=1 > basket_nova_diag_back_run2 44056cf2 444d6a0a 442f4a35
1 nova DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_nova_diag_back_run1 43fcef23 4453c79f 443228c3
1 coach_67 IDLE BACK dg=BACK > basket_coach_67_diag_back_idle 440b282c 444c1a5e 442991fe
1 coach_67 DRIBBLE BACK dg=BACK > basket_coach_67_diag_back_idle 44041416 44523a5e 442991fe
1 coach_67 SHOT_LOW BACK dg=BACK > basket_coach_67_diag_back_low 440b16a6 444650cf 442c4ba0
1 coach_67 SHOT_MID BACK dg=BACK > basket_coach_67_diag_back_low 440b16a6 444650cf 442c4ba0
1 coach_67 SHOT_SET BACK dg=BACK > basket_coach_67_diag_back_set 4409e5e2 442e1596 4429fde0
1 coach_67 RELEASE BACK dg=BACK > basket_coach_67_diag_back_release 4405814b 442bdc26 442a3769
1 coach_67 STEAL BACK dg=BACK > coach_67_steal_back 4401cccd 44596000 442feb68
1 coach_67 WALK BACK dg=BACK mv=1 loco=1 > basket_coach_67_diag_back_run2 4405d809 4445a528 4431ff9f
1 coach_67 DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_coach_67_diag_back_run1 44007b80 444af534 44320e02
1 zephyr IDLE BACK dg=BACK > basket_zephyr_diag_back_idle 44060dce 444b53d7 442ca6a6
1 zephyr DRIBBLE BACK dg=BACK > basket_zephyr_diag_back_dribble 4404dd76 444e2605 442f0c0b
1 zephyr SHOT_LOW BACK dg=BACK > basket_zephyr_diag_back_low 4407f808 44487ebf 44322c20
1 zephyr SHOT_MID BACK dg=BACK > basket_zephyr_diag_back_low 4407f808 44487ebf 44322c20
1 zephyr SHOT_SET BACK dg=BACK > basket_zephyr_wings_dset_back 4405a95a 4428d8ff 441dac9a
1 zephyr RELEASE BACK dg=BACK > basket_zephyr_wings_drel_back 440699e4 44298f66 44278ece
1 zephyr STEAL BACK dg=BACK > basket_comet_ground_19 43fa0000 444e2cca 44310eb5
1 zephyr WALK BACK dg=BACK mv=1 loco=1 > basket_zephyr_diag_back_run2 44083ce4 4446331f 442cdbfd
1 zephyr DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_zephyr_diag_back_run1 43fe2047 44475a61 442e155a
1 flare IDLE BACK dg=BACK > basket_flare_diag_back_idle 440a54e6 4448b954 44286996
1 flare DRIBBLE BACK dg=BACK > basket_flare_diag_back_idle 4403aa73 444ed954 44286996
1 flare SHOT_LOW BACK dg=BACK > basket_flare_diag_back_low 4407d4ac 444701c0 442eaf26
1 flare SHOT_MID BACK dg=BACK > basket_flare_diag_back_low 4407d4ac 444701c0 442eaf26
1 flare SHOT_SET BACK dg=BACK > basket_flare_diag_back_set 4408e99f 442aad18 4427885e
1 flare RELEASE BACK dg=BACK > basket_flare_diag_back_release 440a3f63 44247789 44229843
1 flare STEAL BACK dg=BACK > flare_steal_back 4401cccd 44596000 442e7c4c
1 flare WALK BACK dg=BACK mv=1 loco=1 > basket_flare_diag_back_run2 440a7897 4443a5b1 442b88bc
1 flare DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_flare_diag_back_run1 43ff4822 4445e786 442c043e
1 bob IDLE BACK dg=BACK > basket_bob_diag_back_idle 4405f25a 4451bb44 44352000
1 bob DRIBBLE BACK dg=BACK > basket_bob_diag_back_idle 4401792d 4457db44 44352000
1 bob SHOT_LOW BACK dg=BACK > basket_bob_diag_back_low 4404c346 4450601f 443e1313
1 bob SHOT_MID BACK dg=BACK > basket_bob_diag_back_low 4404c346 4450601f 443e1313
1 bob SHOT_SET BACK dg=BACK > basket_bob_diag_back_set 4405ab45 4432e49f 442efe12
1 bob RELEASE BACK dg=BACK > basket_bob_diag_back_release 440199c8 44316f8e 442ff6f7
1 bob STEAL BACK dg=BACK > basket_bob_19 4403d7e9 443d6f58 443c251f
1 bob WALK BACK dg=BACK mv=1 loco=1 > basket_bob_diag_back_run2 4408d65f 44557789 443aaf26
1 bob DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_bob_diag_back_run1 43fe7fb0 44509865 443aaf26
1 rooza IDLE BACK dg=BACK > basket_rooza_diag_back_idle 4401dc9c 444e0f34 4435f402
1 rooza DRIBBLE BACK dg=BACK > basket_rooza_diag_back_idle 43fedc9c 44542f34 4435f402
1 rooza SHOT_LOW BACK dg=BACK > basket_rooza_diag_back_low 44034d18 444d0835 4436e673
1 rooza SHOT_MID BACK dg=BACK > basket_rooza_diag_back_low 44034d18 444d0835 4436e673
1 rooza SHOT_SET BACK dg=BACK > basket_rooza_diag_back_set 4405d8f7 443aa54d 4435e8fe
1 rooza RELEASE BACK dg=BACK > basket_rooza_diag_back_release 44010ae6 4436e3c1 44359658
1 rooza STEAL BACK dg=BACK > basket_rooza_19 440326b8 443c4c9b 443af7d7
1 rooza WALK BACK dg=BACK mv=1 loco=1 > basket_rooza_diag_back_run2 4404ecbd 444a5e93 44357acb
1 rooza DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_rooza_diag_back_run1 43fd8fa2 444cb3ee 44366236
1 unicorn_32 IDLE BACK dg=BACK > basket_unicorn_32_diag_back_idle 440a5291 444c02a7 4429c39c
1 unicorn_32 DRIBBLE BACK dg=BACK > basket_unicorn_32_diag_back_idle 4403a948 445222a7 4429c39c
1 unicorn_32 SHOT_LOW BACK dg=BACK > basket_unicorn_32_diag_back_low 4408fa31 4449b114 442cde2a
1 unicorn_32 SHOT_MID BACK dg=BACK > basket_unicorn_32_diag_back_low 4408fa31 4449b114 442cde2a
1 unicorn_32 SHOT_SET BACK dg=BACK > basket_unicorn_32_diag_back_set 4405c779 442e1930 442872ee
1 unicorn_32 RELEASE BACK dg=BACK > basket_unicorn_32_diag_back_release 4401093a 442ae930 44293cf0
1 unicorn_32 STEAL BACK dg=BACK > basket_unicorn_32_19 440645e1 44365b9e 4434cfb0
1 unicorn_32 WALK BACK dg=BACK mv=1 loco=1 > basket_unicorn_32_diag_back_run2 4404be70 444b2f38 442f6b50
1 unicorn_32 DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_unicorn_32_diag_back_run1 44002c55 444764ae 442f6b50
1 kyra IDLE BACK dg=BACK > basket_kyra_diag_back_idle 44071150 44498fe1 442eeb3b
1 kyra DRIBBLE BACK dg=BACK > basket_kyra_diag_back_dribble 4404dca3 445544cc 4434b112
1 kyra SHOT_LOW BACK dg=BACK > basket_kyra_diag_back_low 44076a3e 44463200 443257b3
1 kyra SHOT_MID BACK dg=BACK > basket_kyra_diag_back_low 44076a3e 44463200 443257b3
1 kyra SHOT_SET BACK dg=BACK > basket_kyra_wings_dset_back 4403e256 443062c5 44242716
1 kyra RELEASE BACK dg=BACK > basket_kyra_wings_drel_back 44068334 442b1056 441db862
1 kyra STEAL BACK dg=BACK > basket_gaya_ground_19 43fa0000 445012a5 443a4109
1 kyra WALK BACK dg=BACK mv=1 loco=1 > basket_kyra_diag_back_run2 4409d6ce 444fee7e 443017eb
1 kyra DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_kyra_diag_back_run1 43fcd7a2 445b3464 44308b13
1 ace_23 IDLE BACK dg=BACK > basket_ace_23_diag_back_idle 4407be21 44510aec 44327a26
1 ace_23 DRIBBLE BACK dg=BACK > basket_ace_23_diag_back_idle 44025f10 44572aec 44327a26
1 ace_23 SHOT_LOW BACK dg=BACK > basket_ace_23_diag_back_low 440825b7 444bc31c 4435ee0f
1 ace_23 SHOT_MID BACK dg=BACK > basket_ace_23_diag_back_low 440825b7 444bc31c 4435ee0f
1 ace_23 SHOT_SET BACK dg=BACK > basket_ace_23_diag_back_set 4406f179 4433659a 442e3d58
1 ace_23 RELEASE BACK dg=BACK > basket_ace_23_diag_back_release 4406ec0b 44315f2e 442fe615
1 ace_23 STEAL BACK dg=BACK > basket_ace_23_19 44046259 443ca6d1 443b5553
1 ace_23 WALK BACK dg=BACK mv=1 loco=1 > basket_ace_23_diag_back_run2 44073ee2 444d6c61 44354d59
1 ace_23 DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_ace_23_diag_back_run1 43fef126 444e0994 44355e91
1 buddy_23 IDLE BACK dg=BACK > basket_buddy_23_diag_back_idle 440493d9 444f5d3e 443aa94e
1 buddy_23 DRIBBLE BACK dg=BACK > basket_buddy_23_diag_back_idle 4400c9ec 44557d3e 443aa94e
1 buddy_23 SHOT_LOW BACK dg=BACK > basket_buddy_23_diag_back_low 4404d985 445119b7 443e529c
1 buddy_23 SHOT_MID BACK dg=BACK > basket_buddy_23_diag_back_low 4404d985 445119b7 443e529c
1 buddy_23 SHOT_SET BACK dg=BACK > basket_buddy_23_diag_back_set 4404fdab 443e3d80 4439cc7a
1 buddy_23 RELEASE BACK dg=BACK > basket_buddy_23_diag_back_release 43fefe67 443bae6d 443a86f4
1 buddy_23 STEAL BACK dg=BACK > basket_buddy_23_19 4403b83d 4441ec35 4440cba8
1 buddy_23 WALK BACK dg=BACK mv=1 loco=1 > basket_buddy_23_diag_back_run2 4406e540 44506319 443ce28f
1 buddy_23 DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_buddy_23_diag_back_run1 43fe1ae1 4451801f 443c5927
1 kyra_original IDLE BACK dg=BACK > basket_kyra_original_diag_back_idle 4406090b 444a96b9 44316af2
1 kyra_original DRIBBLE BACK dg=BACK > basket_kyra_original_diag_back_idle 44018486 4450b6b9 44316af2
1 kyra_original SHOT_LOW BACK dg=BACK > basket_kyra_original_diag_back_low 4404fdc6 444b44ea 44397069
1 kyra_original SHOT_MID BACK dg=BACK > basket_kyra_original_diag_back_low 4404fdc6 444b44ea 44397069
1 kyra_original SHOT_SET BACK dg=BACK > basket_kyra_original_diag_back_set 44034206 44335218 44309c63
1 kyra_original RELEASE BACK dg=BACK > basket_kyra_original_diag_back_release 440418b6 443256bb 4430e54a
1 kyra_original STEAL BACK dg=BACK > basket_kyra_original_19 43fa0000 4450ca63 443aa9fc
1 kyra_original WALK BACK dg=BACK mv=1 loco=1 > basket_kyra_original_diag_back_run2 4405918a 4447eebf 443251cf
1 kyra_original DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > basket_kyra_original_diag_back_run1 43fcf0b8 445ba14f 44327643
1 - IDLE BACK dg=BACK > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK dg=BACK > - 4401cccd 44596000 44450000
1 - SHOT_LOW BACK dg=BACK > - 4401cccd 44596000 44450000
1 - SHOT_MID BACK dg=BACK > - 4401cccd 44596000 44450000
1 - SHOT_SET BACK dg=BACK > - 4401cccd 44596000 44450000
1 - RELEASE BACK dg=BACK > - 4401cccd 44596000 44450000
1 - STEAL BACK dg=BACK > - 4401cccd 44596000 44450000
1 - WALK BACK dg=BACK mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK dg=BACK mv=1 loco=0 hs=-1 ph=0.6 > - 4401cccd 44596000 44450000
2 woman_dark SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_woman_dark_diag_back_set 43d205a2 43e5ca18 43d536e5
3 woman_dark RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_woman_dark_diag_back_release 441983ea 4492567d 448fe534
2 nova SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_nova_diag_back_set 43d797d4 43f5affa 43e9eef2
3 nova RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_nova_diag_back_release 44163dd8 4497aa77 4495635e
2 coach_67 SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_coach_67_diag_back_set 43c13fb8 43e1f893 43cff6a6
3 coach_67 RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_coach_67_diag_back_release 441d4c20 44919a39 448f231e
2 zephyr SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_zephyr_wings_dset_back 43d3e3a8 43caedfa 4399c43e
3 zephyr RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_zephyr_wings_drel_back 441a0256 448e2718 448b2634
2 flare SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_flare_diag_back_set 43c595ae 43d2f99f 43c524d3
3 flare RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_flare_diag_back_release 440f11d8 4486834d 4483b464
2 bob SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_bob_diag_back_set 43d3db38 43f72124 43e5f785
3 bob RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_bob_diag_back_release 442902a6 4499f755 4497c272
2 rooza SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_rooza_diag_back_set 43d31228 440c9edc 440233c8
3 rooza RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_rooza_diag_back_release 442aaf4e 44a225a0 44a03183
2 unicorn_32 SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_unicorn_32_diag_back_set 43d35f1e 43e20870 43c92ce6
3 unicorn_32 RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_unicorn_32_diag_back_release 442ab450 44902dc9 448dab68
2 kyra SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_kyra_wings_dset_back 43dbb5b8 43ec18fb 43b64592
3 kyra RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_kyra_wings_drel_back 441a4664 44906881 4478c926
2 ace_23 SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_ace_23_diag_back_set 43ce3fec 43f958a6 43e2a784
3 ace_23 RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_ace_23_diag_back_release 44190be0 4499dec5 4497a920
2 buddy_23 SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_buddy_23_diag_back_set 43d6d710 4414874d 440ac1d8
3 buddy_23 RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_buddy_23_diag_back_release 442f5266 44a955a3 44a79a6e
2 kyra_original SHOT_SET BACK dg=BACK mir=1 vs=1.1 > basket_kyra_original_diag_back_set 43de771a 43f902ce 43ed167f
3 kyra_original RELEASE BACK dg=BACK mir=1 x=731.25 y=1802.5 > basket_kyra_original_diag_back_release 442185e0 449b5218 449927ef
1 woman_dark IDLE FRONT dg=FRONT_LEFT > woman_dark_front_defense 44088d9d 4449acf8 442ec12d
1 woman_dark DRIBBLE FRONT dg=FRONT_LEFT > woman_dark_front_defense 4402c6ce 444fccf8 442ec12d
1 woman_dark SHOT_LOW FRONT dg=FRONT_LEFT > woman_dark_shot_front_low 43fa0b4e 4444630b 442ac6c1
1 woman_dark SHOT_MID FRONT dg=FRONT_LEFT > woman_dark_shot_front_mid 43f8af3f 44284a28 4424c825
1 woman_dark SHOT_SET FRONT dg=FRONT_LEFT > basket_woman_dark_form_front_set 43f341c5 4426a4cd 4423804c
1 woman_dark RELEASE FRONT dg=FRONT_LEFT > basket_woman_dark_15 43f0fa07 442c3a2a 442a502c
1 woman_dark STEAL FRONT dg=FRONT_LEFT > woman_dark_steal_front 4401cccd 44596000 443704d8
1 woman_dark WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_woman_dark_04 44018028 444abec3 442f8b78
1 woman_dark DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_woman_dark_03 43fbc84e 4450a642 442f0de8
1 nova IDLE FRONT dg=FRONT_LEFT > nova_idle_front 440a8a92 44496ca5 442ea91f
1 nova DRIBBLE FRONT dg=FRONT_LEFT > nova_idle_front 4403c549 444f8ca5 442ea91f
1 nova SHOT_LOW FRONT dg=FRONT_LEFT > nova_shot_front_low 43f9ddb4 444684c6 442ec2e6
1 nova SHOT_MID FRONT dg=FRONT_LEFT > nova_shot_front_mid 43fa29d6 4437837f 442c788b
1 nova SHOT_SET FRONT dg=FRONT_LEFT > basket_nova_form_front_set 43f25cbc 4422dedb 441f7bbb
1 nova RELEASE FRONT dg=FRONT_LEFT > basket_nova_15 43f0f37b 442f3544 442d66f3
1 nova STEAL FRONT dg=FRONT_LEFT > nova_steal_front 4401cccd 44596000 443c8104
1 nova WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_nova_04 44012e26 444a58e8 442ea91f
1 nova DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_nova_03 43fbadb2 445078e8 442ea920
1 coach_67 IDLE FRONT dg=FRONT_LEFT > basket_coach_67_diag_front_left_idle 44084bf6 444e6933 44292d4e
1 coach_67 DRIBBLE FRONT dg=FRONT_LEFT > basket_coach_67_diag_front_left_idle 4402a5fb 44548933 44292d4e
1 coach_67 SHOT_LOW FRONT dg=FRONT_LEFT > basket_coach_67_diag_front_left_low 43ed6e4b 444d7b1e 442d55bc
1 coach_67 SHOT_MID FRONT dg=FRONT_LEFT > basket_coach_67_diag_front_left_low 43ed6e4b 444d7b1e 442d55bc
1 coach_67 SHOT_SET FRONT dg=FRONT_LEFT > basket_coach_67_diag_front_left_set 43ea263f 442db1de 4429a792
1 coach_67 RELEASE FRONT dg=FRONT_LEFT > basket_coach_67_diag_front_left_release 43f4ee68 442ab725 44290958
1 coach_67 STEAL FRONT dg=FRONT_LEFT > coach_67_steal_front 4401cccd 44596000 442f239c
1 coach_67 WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_coach_67_diag_front_left_run2 440e0fd8 4454f7a4 443048e8
1 coach_67 DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_coach_67_diag_front_left_run1 44003a5d 44507add 44308270
1 zephyr IDLE FRONT dg=FRONT_LEFT > basket_comet_ground_00 43fa0000 44472796 44297c15
1 zephyr DRIBBLE FRONT dg=FRONT_LEFT > basket_comet_ground_21 43fd0000 4451200d 442e23d7
1 zephyr SHOT_LOW FRONT dg=FRONT_LEFT > basket_comet_ground_09 43fa0000 444c30b2 442fd302
1 zephyr SHOT_MID FRONT dg=FRONT_LEFT > basket_comet_ground_12 43fa0000 443c1435 4428f87f
1 zephyr SHOT_SET FRONT dg=FRONT_LEFT > basket_zephyr_wings_set_front 43f4d8bd 44245c4c 441b3c76
1 zephyr RELEASE FRONT dg=FRONT_LEFT > basket_zephyr_wings_release_front 43ea7db8 44287616 44253c74
1 zephyr STEAL FRONT dg=FRONT_LEFT > basket_comet_ground_18 43fa0000 444ff2ac 44354eac
1 zephyr WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_comet_ground_04 43fa0000 44459cc4 4427f143
1 zephyr DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_comet_ground_03 43fb3333 444cc3fb 4428f87a
1 flare IDLE FRONT dg=FRONT_LEFT > flare_front_defense 440ff6d6 4446d738 4428cf4c
1 flare DRIBBLE FRONT dg=FRONT_LEFT > flare_front_defense 44067b6b 444cf738 4428cf4c
1 flare SHOT_LOW FRONT dg=FRONT_LEFT > flare_shot_front_low 43fa10ce 4445f8ad 442da258
1 flare SHOT_MID FRONT dg=FRONT_LEFT > flare_shot_front_mid 43fa121e 44322dc6 4424d632
1 flare SHOT_SET FRONT dg=FRONT_LEFT > basket_flare_form_front_set 43f21e17 4424d828 4421a884
1 flare RELEASE FRONT dg=FRONT_LEFT > basket_flare_15 43e8a744 442361dc 442125be
1 flare STEAL FRONT dg=FRONT_LEFT > flare_steal_front 4401cccd 44596000 44366e7f
1 flare WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_flare_04 440423f8 44477580 44283dff
1 flare DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_flare_03 43fcd590 444d9580 44283dff
1 bob IDLE FRONT dg=FRONT_LEFT > basket_bob_00 4401a545 444d419a 44352000
1 bob DRIBBLE FRONT dg=FRONT_LEFT > basket_bob_00 43fea545 4453619a 44352000
1 bob SHOT_LOW FRONT dg=FRONT_LEFT > basket_bob_09 43fa8a0f 4450b110 443a2bae
1 bob SHOT_MID FRONT dg=FRONT_LEFT > basket_bob_extra_00 43fa0000 4448f2d3 4438ea0a
1 bob SHOT_SET FRONT dg=FRONT_LEFT > basket_bob_form_front_set 43f416ac 442ee4c0 442b5a54
1 bob RELEASE FRONT dg=FRONT_LEFT > basket_bob_15 43efcf27 44315e43 442fa400
1 bob STEAL FRONT dg=FRONT_LEFT > basket_bob_18 4403efdd 443d6f58 443c251f
1 bob WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_bob_04 44016428 444d419a 44352000
1 bob DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_bob_03 43fbd0b2 44536199 44352000
1 rooza IDLE FRONT dg=FRONT_LEFT > basket_rooza_diag_front_left_idle 4402f4a6 44548f39 443c6902
1 rooza DRIBBLE FRONT dg=FRONT_LEFT > basket_rooza_diag_front_left_idle 43fff4a6 445aaf39 443c6902
1 rooza SHOT_LOW FRONT dg=FRONT_LEFT > basket_rooza_diag_front_left_low 43f2f027 44565e63 443c9a99
1 rooza SHOT_MID FRONT dg=FRONT_LEFT > basket_rooza_diag_front_left_low 43f2f027 44565e63 443c9a99
1 rooza SHOT_SET FRONT dg=FRONT_LEFT > basket_rooza_diag_front_left_set 43f09089 444280d9 443cab21
1 rooza RELEASE FRONT dg=FRONT_LEFT > basket_rooza_diag_front_left_release 43f61f85 443dbcd0 443ca59f
1 rooza STEAL FRONT dg=FRONT_LEFT > basket_rooza_18 440330f2 443e1b33 443cd736
1 rooza WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_rooza_diag_front_left_run2 4400ec20 444de51c 443c4271
1 rooza DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_rooza_diag_front_left_run1 43fcda8d 44553fac 443c848f
1 unicorn_32 IDLE FRONT dg=FRONT_LEFT > basket_unicorn_32_diag_front_left_idle 4407cae4 4450fb49 442b9af4
1 unicorn_32 DRIBBLE FRONT dg=FRONT_LEFT > basket_unicorn_32_diag_front_left_idle 44026572 44571b49 442b9af4
1 unicorn_32 SHOT_LOW FRONT dg=FRONT_LEFT > basket_unicorn_32_diag_front_left_low 43f2a693 444e799e 442c726d
1 unicorn_32 SHOT_MID FRONT dg=FRONT_LEFT > basket_unicorn_32_diag_front_left_low 43f2a693 444e799e 442c726d
1 unicorn_32 SHOT_SET FRONT dg=FRONT_LEFT > basket_unicorn_32_diag_front_left_set 44011be2 4429a77d 4422ece4
1 unicorn_32 RELEASE FRONT dg=FRONT_LEFT > basket_unicorn_32_diag_front_left_release 43f678ad 442ae930 44293cf0
1 unicorn_32 STEAL FRONT dg=FRONT_LEFT > basket_unicorn_32_18 4405d790 44365b9d 4434cfaf
1 unicorn_32 WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_unicorn_32_diag_front_left_run2 440051e5 4443ec18 442c21a0
1 unicorn_32 DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_unicorn_32_diag_front_left_run1 43fefec5 44514067 442ceba1
1 kyra IDLE FRONT dg=FRONT_LEFT > basket_gaya_ground_00 43fa0000 4448f6b0 442db193
1 kyra DRIBBLE FRONT dg=FRONT_LEFT > basket_gaya_ground_21 43fd0000 4454c75e 443785c2
1 kyra SHOT_LOW FRONT dg=FRONT_LEFT > basket_gaya_ground_09 43fa0000 444cf0f8 4432ce24
1 kyra SHOT_MID FRONT dg=FRONT_LEFT > basket_gaya_ground_12 43fa0000 443f243c 442d8115
1 kyra SHOT_SET FRONT dg=FRONT_LEFT > basket_kyra_wings_set_front 43f32007 442d197c 44208a26
1 kyra RELEASE FRONT dg=FRONT_LEFT > basket_kyra_wings_release_front 43ed82a4 442abf41 4424fc77
1 kyra STEAL FRONT dg=FRONT_LEFT > basket_gaya_ground_18 43fa0000 444faa6b 4439cf6e
1 kyra WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_gaya_ground_04 43fa0000 4447d3e6 442c8ec9
1 kyra DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_gaya_ground_03 43fb3333 444e54d4 442cefb7
1 ace_23 IDLE FRONT dg=FRONT_LEFT > basket_ace_23_diag_front_left_idle 4407295c 445142e7 44324c3a
1 ace_23 DRIBBLE FRONT dg=FRONT_LEFT > basket_ace_23_diag_front_left_idle 440214ae 445762e7 44324c3a
1 ace_23 SHOT_LOW FRONT dg=FRONT_LEFT > basket_ace_23_diag_front_left_low 43f653ed 444e11e3 443212d5
1 ace_23 SHOT_MID FRONT dg=FRONT_LEFT > basket_ace_23_diag_front_left_low 43f653ed 444e11e3 443212d5
1 ace_23 SHOT_SET FRONT dg=FRONT_LEFT > basket_ace_23_diag_front_left_set 43f1b106 4431acd5 442d0767
1 ace_23 RELEASE FRONT dg=FRONT_LEFT > basket_ace_23_diag_front_left_release 44037dc8 442fa1c7 442e1ae8
1 ace_23 STEAL FRONT dg=FRONT_LEFT > basket_ace_23_18 440328c0 443f5017 443e174e
1 ace_23 WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_ace_23_diag_front_left_run2 4409c876 445695e4 44370190
1 ace_23 DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_ace_23_diag_front_left_run1 43ff2187 4453c038 4436834a
1 buddy_23 IDLE FRONT dg=FRONT_LEFT > basket_buddy_23_diag_front_left_idle 440342ff 4450d766 443a86f4
1 buddy_23 DRIBBLE FRONT dg=FRONT_LEFT > basket_buddy_23_diag_front_left_idle 44002180 4456f766 443a86f4
1 buddy_23 SHOT_LOW FRONT dg=FRONT_LEFT > basket_buddy_23_diag_front_left_low 43f355c9 44536e48 443a9a95
1 buddy_23 SHOT_MID FRONT dg=FRONT_LEFT > basket_buddy_23_diag_front_left_low 43f355c9 44536e48 443a9a95
1 buddy_23 SHOT_SET FRONT dg=FRONT_LEFT > basket_buddy_23_diag_front_left_set 43ec4cd9 443b68e8 443770df
1 buddy_23 RELEASE FRONT dg=FRONT_LEFT > basket_buddy_23_diag_front_left_release 43fcd9df 4438c7d8 44378968
1 buddy_23 STEAL FRONT dg=FRONT_LEFT > basket_buddy_23_18 44031516 4441ec35 4440cba8
1 buddy_23 WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_buddy_23_diag_front_left_run2 43f54511 444c9c73 443d3ae4
1 buddy_23 DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_buddy_23_diag_front_left_run1 43fd1d9a 44529ae1 443d0000
1 kyra_original IDLE FRONT dg=FRONT_LEFT > basket_kyra_original_00 43fa0000 4449d1ea 442ffdb2
1 kyra_original DRIBBLE FRONT dg=FRONT_LEFT > basket_kyra_original_00 43fd0000 444ff1ea 442ffdb2
1 kyra_original SHOT_LOW FRONT dg=FRONT_LEFT > basket_kyra_original_09 43fa0000 444eb2e1 44362c16
1 kyra_original SHOT_MID FRONT dg=FRONT_LEFT > basket_kyra_original_24 43fa0000 4445b120 44370e34
1 kyra_original SHOT_SET FRONT dg=FRONT_LEFT > basket_kyra_original_form_front_set 43f13718 442dd01a 4429ccc3
1 kyra_original RELEASE FRONT dg=FRONT_LEFT > basket_kyra_original_15 43fa0000 44307471 442d5795
1 kyra_original STEAL FRONT dg=FRONT_LEFT > basket_kyra_original_18 43fa0000 445146d7 443b8b88
1 kyra_original WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > basket_kyra_original_04 43fa0000 4449286a 442f5432
1 kyra_original DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_kyra_original_03 43fb3333 444f80e0 442f8ca8
1 - IDLE FRONT dg=FRONT_LEFT > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT dg=FRONT_LEFT > - 4401cccd 44596000 44450000
1 - SHOT_LOW FRONT dg=FRONT_LEFT > - 4401cccd 44596000 44450000
1 - SHOT_MID FRONT dg=FRONT_LEFT > - 4401cccd 44596000 44450000
1 - SHOT_SET FRONT dg=FRONT_LEFT > - 4401cccd 44596000 44450000
1 - RELEASE FRONT dg=FRONT_LEFT > - 4401cccd 44596000 44450000
1 - STEAL FRONT dg=FRONT_LEFT > - 4401cccd 44596000 44450000
1 - WALK FRONT dg=FRONT_LEFT mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE FRONT dg=FRONT_LEFT mv=1 loco=0 hs=-1 ph=0.6 > - 4401cccd 44596000 44450000
2 woman_dark SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_woman_dark_form_front_set 44046adb 43c13b83 43b367b2
3 woman_dark RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_woman_dark_15 444458f5 44922740 448f4842
2 nova SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_nova_form_front_set 440566cc 43b0a15f 43a1ba04
3 nova RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_nova_15 444462c8 44969fe8 4493ea6e
2 coach_67 SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_coach_67_diag_front_left_set 440e6f88 43e041ce 43ce7ae7
3 coach_67 RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_coach_67_diag_front_left_release 443e6a66 448fe2b7 448d5e04
2 zephyr SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_zephyr_wings_set_front 4402ab30 43b72fb9 438f0a0a
3 zephyr RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_zephyr_wings_release_front 444e136c 448c8120 4487aaae
2 flare SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_flare_form_front_set 4405abb3 43b950ac 43ab4bdc
3 flare RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_flare_15 4450d51a 4484e2cc 4481889e
2 bob SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_bob_form_front_set 440380a8 43e5881b 43d5f3d9
3 bob RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_bob_15 44461945 4499dd64 44974600
2 rooza SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_rooza_diag_front_left_set 44076103 441de845 44111216
3 rooza RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_rooza_diag_front_left_release 443ca0b9 44ac6b37 44aac86e
2 unicorn_32 SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_unicorn_32_diag_front_left_set 43e7ebba 43ce7a8a 43b0df1e
3 unicorn_32 RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_unicorn_32_diag_front_left_release 443c1afd 44902dc9 448dab68
2 kyra SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_kyra_wings_set_front 44048ffa 43dda357 43a65fdc
3 kyra RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_kyra_wings_release_front 44498c0b 448feee2 44874ab3
2 ace_23 SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_ace_23_diag_front_left_set 440623ae 43f1c542 43dd53c3
3 ace_23 RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_ace_23_diag_front_left_release 442356a7 449742ab 4494f85c
2 buddy_23 SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_buddy_23_diag_front_left_set 440c11de 440e4d32 440591ea
3 buddy_23 RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_buddy_23_diag_front_left_release 44328932 44a4fbc4 44a31e1c
2 kyra_original SHOT_SET FRONT dg=FRONT_LEFT mir=1 vs=1.1 > basket_kyra_original_form_front_set 4406a9cc 43e0c6dc 43cf1e8f
3 kyra_original RELEASE FRONT dg=FRONT_LEFT mir=1 x=731.25 y=1802.5 > basket_kyra_original_15 4436d000 44987eaa 4493d360
1 woman_dark IDLE BACK dg=BACK_LEFT > woman_dark_back_standing 440768a4 44490590 442ab8ce
1 woman_dark DRIBBLE BACK dg=BACK_LEFT > woman_dark_back_standing 44023452 444f2590 442ab8ce
1 woman_dark SHOT_LOW BACK dg=BACK_LEFT > woman_dark_shot_back_low 43fa3ca7 44446e9c 442fae58
1 woman_dark SHOT_MID BACK dg=BACK_LEFT > woman_dark_shot_back_mid 43f9e91b 44364aa7 442fae58
1 woman_dark SHOT_SET BACK dg=BACK_LEFT > basket_woman_dark_form_back_set 43ff1198 442b49e5 4429322d
1 woman_dark RELEASE BACK dg=BACK_LEFT > woman_dark_back_after_throw 4401cccd 44596000 4428a6aa
1 woman_dark STEAL BACK dg=BACK_LEFT > woman_dark_steal_back 4401cccd 44596000 4436c3f9
1 woman_dark WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_woman_dark_06 4402b48d 44487a0d 442a8100
1 woman_dark DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_woman_dark_05 43fbf9f5 444e9a0d 442a8100
1 nova IDLE BACK dg=BACK_LEFT > nova_idle_back 4404ff95 444a741c 442ea91f
1 nova DRIBBLE BACK dg=BACK_LEFT > nova_idle_back 4400ffca 4450941c 442ea91f
1 nova SHOT_LOW BACK dg=BACK_LEFT > nova_shot_back_low 43fa244c 444462c7 442feb4c
1 nova SHOT_MID BACK dg=BACK_LEFT > nova_shot_back_mid 43fa0d76 443802e0 4431ae56
1 nova SHOT_SET BACK dg=BACK_LEFT > basket_nova_form_back_set 44000cac 4431d796 442f8433
1 nova RELEASE BACK dg=BACK_LEFT > nova_release_back 4401cccd 44596000 442ea91f
1 nova STEAL BACK dg=BACK_LEFT > nova_steal_back 4401cccd 44596000 44404788
1 nova WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_nova_06 4401e941 444a58e7 442ea91f
1 nova DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_nova_05 43fba8f9 445078e8 442ea920
1 coach_67 IDLE BACK dg=BACK_LEFT > basket_coach_67_diag_back_left_idle 440706ff 444b731e 4429753a
1 coach_67 DRIBBLE BACK dg=BACK_LEFT > basket_coach_67_diag_back_left_idle 44020380 4451931e 4429753a
1 coach_67 SHOT_LOW BACK dg=BACK_LEFT > basket_coach_67_diag_back_left_low 43de7435 44461e6a 442c0ae6
1 coach_67 SHOT_MID BACK dg=BACK_LEFT > basket_coach_67_diag_back_left_low 43de7435 44461e6a 442c0ae6
1 coach_67 SHOT_SET BACK dg=BACK_LEFT > basket_coach_67_diag_back_left_set 43df9d50 442e04d6 4429e11c
1 coach_67 RELEASE BACK dg=BACK_LEFT > basket_coach_67_diag_back_left_release 43e8b599 442bc03f 442a1aa5
1 coach_67 STEAL BACK dg=BACK_LEFT > coach_67_steal_back 4401cccd 44596000 442feb68
1 coach_67 WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_coach_67_diag_back_left_run2 4405f879 444564c6 4431f86e
1 coach_67 DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_coach_67_diag_back_left_run1 4400091b 4450e689 4431ea0c
1 zephyr IDLE BACK dg=BACK_LEFT > basket_comet_ground_01 43fa0000 44477f3a 4429d3b9
1 zephyr DRIBBLE BACK dg=BACK_LEFT > basket_comet_ground_22 43fd0000 4451ca18 44310618
1 zephyr SHOT_LOW BACK dg=BACK_LEFT > basket_comet_ground_10 43fa0000 444c3165 442fd4aa
1 zephyr SHOT_MID BACK dg=BACK_LEFT > basket_comet_ground_13 43fa0000 443c97da 44297c24
1 zephyr SHOT_SET BACK dg=BACK_LEFT > basket_zephyr_wings_set_back 43fd7354 442c2eac 4427276c
1 zephyr RELEASE BACK dg=BACK_LEFT > basket_zephyr_wings_release_back 44039178 44287421 44261c32
1 zephyr STEAL BACK dg=BACK_LEFT > basket_comet_ground_19 43fa0000 444e2cca 44310eb5
1 zephyr WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_comet_ground_06 43fa0000 44483e88 442d6cf0
1 zephyr DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_comet_ground_05 43fcd9e6 444d4796 44297c15
1 flare IDLE BACK dg=BACK_LEFT > flare_back_standing 440aa428 44469ab8 4425a98a
1 flare DRIBBLE BACK dg=BACK_LEFT > flare_back_standing 4403d214 444cbab8 4425a98a
1 flare SHOT_LOW BACK dg=BACK_LEFT > flare_shot_back_low 43fa1122 44436f74 442da259
1 flare SHOT_MID BACK dg=BACK_LEFT > flare_shot_back_mid 43fa0000 4435721c 442da258
1 flare SHOT_SET BACK dg=BACK_LEFT > basket_flare_form_back_set 4400a4b5 441fcc4f 441c52b2
1 flare RELEASE BACK dg=BACK_LEFT > flare_back_after_throw 4401cccd 44596000 441ebc38
1 flare STEAL BACK dg=BACK_LEFT > flare_steal_back 4401cccd 44596000 442e7c4c
1 flare WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_flare_06 44045c92 4447757f 44283dfe
1 flare DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_flare_05 43fcc7ac 444d957f 44283dfe
1 bob IDLE BACK dg=BACK_LEFT > basket_bob_01 4401bbec 444d419a 44352000
1 bob DRIBBLE BACK dg=BACK_LEFT > basket_bob_01 43febbec 4453619a 44352000
1 bob SHOT_LOW BACK dg=BACK_LEFT > basket_bob_10 43fa8357 4450b110 443a2bae
1 bob SHOT_MID BACK dg=BACK_LEFT > basket_bob_extra_01 43fa0000 4448b1ba 44387d8c
1 bob SHOT_SET BACK dg=BACK_LEFT > basket_bob_form_back_set 43fef5b5 4437444a 44340d95
1 bob RELEASE BACK dg=BACK_LEFT > basket_bob_16 44017a20 44315e43 442fa400
1 bob STEAL BACK dg=BACK_LEFT > basket_bob_19 4403d7e9 443d6f58 443c251f
1 bob WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_bob_06 4401f753 444d419a 44352000
1 bob DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_bob_05 43fbde3b 44536199 44352000
1 rooza IDLE BACK dg=BACK_LEFT > basket_rooza_diag_back_left_idle 440121eb 444eeb9a 4435f402
1 rooza DRIBBLE BACK dg=BACK_LEFT > basket_rooza_diag_back_left_idle 43fe21eb 44550b9a 4435f402
1 rooza SHOT_LOW BACK dg=BACK_LEFT > basket_rooza_diag_back_left_low 43ed6f83 444d0835 4436e673
1 rooza SHOT_MID BACK dg=BACK_LEFT > basket_rooza_diag_back_left_low 43ed6f83 444d0835 4436e673
1 rooza SHOT_SET BACK dg=BACK_LEFT > basket_rooza_diag_back_left_set 43e84246 443aa54d 4435e8fe
1 rooza RELEASE BACK dg=BACK_LEFT > basket_rooza_diag_back_left_release 43f1a967 4436e3c1 44359658
1 rooza STEAL BACK dg=BACK_LEFT > basket_rooza_19 440326b8 443c4c9b 443af7d7
1 rooza WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_rooza_diag_back_left_run2 4403030b 44460474 44357acb
1 rooza DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_rooza_diag_back_left_run1 43fde519 444f4285 44366236
1 unicorn_32 IDLE BACK dg=BACK_LEFT > basket_unicorn_32_diag_back_left_idle 440b0e8d 444e3845 4429c39c
1 unicorn_32 DRIBBLE BACK dg=BACK_LEFT > basket_unicorn_32_diag_back_left_idle 44040746 44545845 4429c39c
1 unicorn_32 SHOT_LOW BACK dg=BACK_LEFT > basket_unicorn_32_diag_back_left_low 43e1f50f 4449b114 442cde2a
1 unicorn_32 SHOT_MID BACK dg=BACK_LEFT > basket_unicorn_32_diag_back_left_low 43e1f50f 4449b114 442cde2a
1 unicorn_32 SHOT_SET BACK dg=BACK_LEFT > basket_unicorn_32_diag_back_left_set 43e856da 442e1930 442872ee
1 unicorn_32 RELEASE BACK dg=BACK_LEFT > basket_unicorn_32_diag_back_left_release 43f19d99 442ae930 44293cf0
1 unicorn_32 STEAL BACK dg=BACK_LEFT > basket_unicorn_32_19 440645e1 44365b9e 4434cfb0
1 unicorn_32 WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_unicorn_32_diag_back_left_run2 440c7ce1 443e4b1e 442f6b50
1 unicorn_32 DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_unicorn_32_diag_back_left_run1 43ff13bb 444c59f3 442f6b50
1 kyra IDLE BACK dg=BACK_LEFT > basket_gaya_ground_01 43fa0000 4449579e 442e1281
1 kyra DRIBBLE BACK dg=BACK_LEFT > basket_gaya_ground_22 43fd0000 4456b8e2 443bb026
1 kyra SHOT_LOW BACK dg=BACK_LEFT > basket_gaya_ground_10 43fa0000 444ea536 44348262
1 kyra SHOT_MID BACK dg=BACK_LEFT > basket_gaya_ground_13 43fa0000 443f852d 442de206
1 kyra SHOT_SET BACK dg=BACK_LEFT > basket_kyra_wings_set_back 43ffed5a 442fa0eb 4423c5e4
1 kyra RELEASE BACK dg=BACK_LEFT > basket_kyra_wings_release_back 4401f23c 442abeae 44234bbe
1 kyra STEAL BACK dg=BACK_LEFT > basket_gaya_ground_19 43fa0000 445012a5 443a4109
1 kyra WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_gaya_ground_06 43fa0000 444a30bb 44317adb
1 kyra DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_gaya_ground_05 43fde098 444e245c 442cbf40
1 ace_23 IDLE BACK dg=BACK_LEFT > basket_ace_23_diag_back_left_idle 4406568d 445099ab 443268ed
1 ace_23 DRIBBLE BACK dg=BACK_LEFT > basket_ace_23_diag_back_left_idle 4401ab46 4456b9ab 443268ed
1 ace_23 SHOT_LOW BACK dg=BACK_LEFT > basket_ace_23_diag_back_left_low 43e4794f 444bbb3d 4435e294
1 ace_23 SHOT_MID BACK dg=BACK_LEFT > basket_ace_23_diag_back_left_low 43e4794f 444bbb3d 4435e294
1 ace_23 SHOT_SET BACK dg=BACK_LEFT > basket_ace_23_diag_back_left_set 43e87eb3 44336976 442e4316
1 ace_23 RELEASE BACK dg=BACK_LEFT > basket_ace_23_diag_back_left_release 43e63fdc 4431540b 442fda9a
1 ace_23 STEAL BACK dg=BACK_LEFT > basket_ace_23_19 44046259 443ca6d1 443b5553
1 ace_23 WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_ace_23_diag_back_left_run2 44062139 4446bdae 44353c21
1 ace_23 DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_ace_23_diag_back_left_run1 43fe2ef2 44518cd0 44356a0c
1 buddy_23 IDLE BACK dg=BACK_LEFT > basket_buddy_23_diag_back_left_idle 440358f3 4450d766 443a86f4
1 buddy_23 DRIBBLE BACK dg=BACK_LEFT > basket_buddy_23_diag_back_left_idle 44002c7a 4456f766 443a86f4
1 buddy_23 SHOT_LOW BACK dg=BACK_LEFT > basket_buddy_23_diag_back_left_low 43eba3a8 44510af7 443e43e3
1 buddy_23 SHOT_MID BACK dg=BACK_LEFT > basket_buddy_23_diag_back_left_low 43eba3a8 44510af7 443e43e3
1 buddy_23 SHOT_SET BACK dg=BACK_LEFT > basket_buddy_23_diag_back_left_set 43e9fe99 443e2f89 4439a04f
1 buddy_23 RELEASE BACK dg=BACK_LEFT > basket_buddy_23_diag_back_left_release 43f462f6 443b96a0 443a6e6b
1 buddy_23 STEAL BACK dg=BACK_LEFT > basket_buddy_23_19 4403b83d 4441ec35 4440cba8
1 buddy_23 WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_buddy_23_diag_back_left_run2 44057678 44491d0e 443cceee
1 buddy_23 DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_buddy_23_diag_back_left_run1 43fe6a16 444f8eb6 443c2cfc
1 kyra_original IDLE BACK dg=BACK_LEFT > basket_kyra_original_01 43fa0000 444a0a80 44303648
1 kyra_original DRIBBLE BACK dg=BACK_LEFT > basket_kyra_original_01 43fd0000 44502a80 44303648
1 kyra_original SHOT_LOW BACK dg=BACK_LEFT > basket_kyra_original_10 43fa0000 444e41dd 4435bb12
1 kyra_original SHOT_MID BACK dg=BACK_LEFT > basket_kyra_original_25 43fa0000 44457897 4436d5ab
1 kyra_original SHOT_SET BACK dg=BACK_LEFT > basket_kyra_original_form_back_set 43fff548 44319802 442f482a
1 kyra_original RELEASE BACK dg=BACK_LEFT > basket_kyra_original_16 43fa0000 44307471 442d5795
1 kyra_original STEAL BACK dg=BACK_LEFT > basket_kyra_original_19 43fa0000 4450ca63 443aa9fc
1 kyra_original WALK BACK dg=BACK_LEFT mv=1 loco=1 > basket_kyra_original_06 43fa0000 444b9854 44346804
1 kyra_original DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > basket_kyra_original_05 43fdb0ed 444f80e0 442f8ca8
1 - IDLE BACK dg=BACK_LEFT > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK dg=BACK_LEFT > - 4401cccd 44596000 44450000
1 - SHOT_LOW BACK dg=BACK_LEFT > - 4401cccd 44596000 44450000
1 - SHOT_MID BACK dg=BACK_LEFT > - 4401cccd 44596000 44450000
1 - SHOT_SET BACK dg=BACK_LEFT > - 4401cccd 44596000 44450000
1 - RELEASE BACK dg=BACK_LEFT > - 4401cccd 44596000 44450000
1 - STEAL BACK dg=BACK_LEFT > - 4401cccd 44596000 44450000
1 - WALK BACK dg=BACK_LEFT mv=1 loco=1 > - 4401cccd 44596000 44450000
1 - DRIBBLE BACK dg=BACK_LEFT mv=1 loco=0 hs=-1 ph=0.6 > - 4401cccd 44596000 44450000
2 woman_dark SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_woman_dark_form_back_set 43eed94a 43d5ab87 43cc765e
3 woman_dark RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > woman_dark_back_after_throw 4428699a 44cfc000 448cc9ff
2 nova SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_nova_form_back_set 43ec950e 43f28161 43e845ae
3 nova RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > nova_release_back 4428699a 44cfc000 4495cdaf
2 coach_67 SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_coach_67_diag_back_left_set 441a0628 43e1aee1 43cf7813
3 coach_67 RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_coach_67_diag_back_left_release 4450bf9a 4491705e 448ef7f7
2 zephyr SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_zephyr_wings_set_back 43f268ac 43d99a24 43c37a3e
3 zephyr RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_zephyr_wings_release_back 44231b96 448c7e31 4488fa4a
2 flare SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_flare_form_back_set 43e9f818 43a31c8d 4393d240
3 flare RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > flare_back_after_throw 4428699a 44cfc000 447bd4a9
2 bob SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_bob_form_back_set 43ef16a6 44052fd8 43fc3bc4
3 bob RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_bob_16 442961a0 4499dd64 44974600
2 rooza SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_rooza_diag_back_left_set 441083e6 440c9edc 440233c8
3 rooza RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_rooza_diag_back_left_release 444351e7 44a225a0 44a03183
2 unicorn_32 SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_unicorn_32_diag_back_left_set 44106d44 43e20870 43c92ce6
3 unicorn_32 RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_unicorn_32_diag_back_left_release 44436399 44902dc9 448dab68
2 kyra SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_kyra_wings_set_back 43ecf5d2 43e8c408 43b499ea
3 kyra RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_kyra_wings_release_back 4427f94b 448fee04 4484c19c
2 ace_23 SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_ace_23_diag_back_left_set 4410416f 43f969a0 43e2c0c6
3 ace_23 RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_ace_23_diag_back_left_release 44547037 4499ce12 449797e8
2 buddy_23 SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_buddy_23_diag_back_left_set 440e9b25 44146895 440a60ae
3 buddy_23 RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_buddy_23_diag_back_left_release 443f3b90 44a931f0 44a775a0
2 kyra_original SHOT_SET BACK dg=BACK_LEFT mir=1 vs=1.1 > basket_kyra_original_form_back_set 43ece460 43f169a5 43e73d88
3 kyra_original RELEASE BACK dg=BACK_LEFT mir=1 x=731.25 y=1802.5 > basket_kyra_original_16 4436d000 44987eaa 4493d360
"""

/// BasketballDiagonalArt.withView (Android 6b21d6b): `VIEW|id|view8|motion|moving|diagonal|facing|mirrorX|worldFrame`,
/// `VIEWX|case|diagonal|facing|mirrorX`.
private let visualsViewGolden = """
VIEW|woman_dark|AWAY|IDLE|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|AWAY|IDLE|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|AWAY|WALK|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|AWAY|WALK|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|AWAY|SHOT_LOW|0|NONE|SIDE|true|woman_dark_shot_side_low
VIEW|woman_dark|AWAY|SHOT_LOW|1|NONE|SIDE|true|woman_dark_shot_side_low
VIEW|woman_dark|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_woman_dark_form_side_set
VIEW|woman_dark|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_woman_dark_form_side_set
VIEW|woman_dark|AWAY|RELEASE|0|NONE|SIDE|true|basket_woman_dark_17
VIEW|woman_dark|AWAY|RELEASE|1|NONE|SIDE|true|basket_woman_dark_17
VIEW|woman_dark|AWAY|STEAL|0|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|AWAY|STEAL|1|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|AWAY|BLOCK|0|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|AWAY|BLOCK|1|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_woman_dark_diag_back_idle
VIEW|woman_dark|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_woman_dark_diag_back_run2
VIEW|woman_dark|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_woman_dark_diag_back_idle
VIEW|woman_dark|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_woman_dark_diag_back_run2
VIEW|woman_dark|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_woman_dark_diag_back_idle
VIEW|woman_dark|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_woman_dark_diag_back_run2
VIEW|woman_dark|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_woman_dark_diag_back_low
VIEW|woman_dark|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_woman_dark_diag_back_low
VIEW|woman_dark|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_woman_dark_diag_back_set
VIEW|woman_dark|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_woman_dark_diag_back_set
VIEW|woman_dark|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_woman_dark_diag_back_release
VIEW|woman_dark|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_woman_dark_diag_back_release
VIEW|woman_dark|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|RIGHT|IDLE|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|RIGHT|IDLE|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|RIGHT|WALK|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|RIGHT|WALK|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|RIGHT|SHOT_LOW|0|NONE|SIDE|true|woman_dark_shot_side_low
VIEW|woman_dark|RIGHT|SHOT_LOW|1|NONE|SIDE|true|woman_dark_shot_side_low
VIEW|woman_dark|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_woman_dark_form_side_set
VIEW|woman_dark|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_woman_dark_form_side_set
VIEW|woman_dark|RIGHT|RELEASE|0|NONE|SIDE|true|basket_woman_dark_17
VIEW|woman_dark|RIGHT|RELEASE|1|NONE|SIDE|true|basket_woman_dark_17
VIEW|woman_dark|RIGHT|STEAL|0|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|RIGHT|STEAL|1|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|RIGHT|BLOCK|0|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|RIGHT|BLOCK|1|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_woman_dark_diag_front_idle
VIEW|woman_dark|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_woman_dark_diag_front_run2
VIEW|woman_dark|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_woman_dark_diag_front_idle
VIEW|woman_dark|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_woman_dark_diag_front_run2
VIEW|woman_dark|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_woman_dark_diag_front_idle
VIEW|woman_dark|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_woman_dark_diag_front_run2
VIEW|woman_dark|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_woman_dark_diag_front_low
VIEW|woman_dark|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_woman_dark_diag_front_low
VIEW|woman_dark|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_woman_dark_diag_front_set
VIEW|woman_dark|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_woman_dark_diag_front_set
VIEW|woman_dark|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_woman_dark_diag_front_release
VIEW|woman_dark|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_woman_dark_diag_front_release
VIEW|woman_dark|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|TOWARD|IDLE|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|TOWARD|IDLE|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|TOWARD|WALK|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|TOWARD|WALK|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|TOWARD|SHOT_LOW|0|NONE|SIDE|true|woman_dark_shot_side_low
VIEW|woman_dark|TOWARD|SHOT_LOW|1|NONE|SIDE|true|woman_dark_shot_side_low
VIEW|woman_dark|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_woman_dark_form_side_set
VIEW|woman_dark|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_woman_dark_form_side_set
VIEW|woman_dark|TOWARD|RELEASE|0|NONE|SIDE|true|basket_woman_dark_17
VIEW|woman_dark|TOWARD|RELEASE|1|NONE|SIDE|true|basket_woman_dark_17
VIEW|woman_dark|TOWARD|STEAL|0|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|TOWARD|STEAL|1|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|TOWARD|BLOCK|0|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|TOWARD|BLOCK|1|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|TOWARD_LEFT|IDLE|0|FRONT|FRONT|true|basket_woman_dark_diag_front_idle
VIEW|woman_dark|TOWARD_LEFT|IDLE|1|FRONT|FRONT|true|basket_woman_dark_diag_front_run2
VIEW|woman_dark|TOWARD_LEFT|DRIBBLE|0|FRONT|FRONT|true|basket_woman_dark_diag_front_idle
VIEW|woman_dark|TOWARD_LEFT|DRIBBLE|1|FRONT|FRONT|true|basket_woman_dark_diag_front_run2
VIEW|woman_dark|TOWARD_LEFT|WALK|0|FRONT|FRONT|true|basket_woman_dark_diag_front_idle
VIEW|woman_dark|TOWARD_LEFT|WALK|1|FRONT|FRONT|true|basket_woman_dark_diag_front_run2
VIEW|woman_dark|TOWARD_LEFT|SHOT_LOW|0|FRONT|FRONT|true|basket_woman_dark_diag_front_low
VIEW|woman_dark|TOWARD_LEFT|SHOT_LOW|1|FRONT|FRONT|true|basket_woman_dark_diag_front_low
VIEW|woman_dark|TOWARD_LEFT|SHOT_SET|0|FRONT|FRONT|true|basket_woman_dark_diag_front_set
VIEW|woman_dark|TOWARD_LEFT|SHOT_SET|1|FRONT|FRONT|true|basket_woman_dark_diag_front_set
VIEW|woman_dark|TOWARD_LEFT|RELEASE|0|FRONT|FRONT|true|basket_woman_dark_diag_front_release
VIEW|woman_dark|TOWARD_LEFT|RELEASE|1|FRONT|FRONT|true|basket_woman_dark_diag_front_release
VIEW|woman_dark|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|LEFT|IDLE|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|LEFT|IDLE|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|LEFT|WALK|0|NONE|SIDE|true|basket_woman_dark_02
VIEW|woman_dark|LEFT|WALK|1|NONE|SIDE|true|basket_woman_dark_08
VIEW|woman_dark|LEFT|SHOT_LOW|0|NONE|SIDE|true|woman_dark_shot_side_low
VIEW|woman_dark|LEFT|SHOT_LOW|1|NONE|SIDE|true|woman_dark_shot_side_low
VIEW|woman_dark|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_woman_dark_form_side_set
VIEW|woman_dark|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_woman_dark_form_side_set
VIEW|woman_dark|LEFT|RELEASE|0|NONE|SIDE|true|basket_woman_dark_17
VIEW|woman_dark|LEFT|RELEASE|1|NONE|SIDE|true|basket_woman_dark_17
VIEW|woman_dark|LEFT|STEAL|0|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|LEFT|STEAL|1|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|LEFT|BLOCK|0|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|LEFT|BLOCK|1|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|AWAY_LEFT|IDLE|0|BACK|BACK|true|basket_woman_dark_diag_back_idle
VIEW|woman_dark|AWAY_LEFT|IDLE|1|BACK|BACK|true|basket_woman_dark_diag_back_run2
VIEW|woman_dark|AWAY_LEFT|DRIBBLE|0|BACK|BACK|true|basket_woman_dark_diag_back_idle
VIEW|woman_dark|AWAY_LEFT|DRIBBLE|1|BACK|BACK|true|basket_woman_dark_diag_back_run2
VIEW|woman_dark|AWAY_LEFT|WALK|0|BACK|BACK|true|basket_woman_dark_diag_back_idle
VIEW|woman_dark|AWAY_LEFT|WALK|1|BACK|BACK|true|basket_woman_dark_diag_back_run2
VIEW|woman_dark|AWAY_LEFT|SHOT_LOW|0|BACK|BACK|true|basket_woman_dark_diag_back_low
VIEW|woman_dark|AWAY_LEFT|SHOT_LOW|1|BACK|BACK|true|basket_woman_dark_diag_back_low
VIEW|woman_dark|AWAY_LEFT|SHOT_SET|0|BACK|BACK|true|basket_woman_dark_diag_back_set
VIEW|woman_dark|AWAY_LEFT|SHOT_SET|1|BACK|BACK|true|basket_woman_dark_diag_back_set
VIEW|woman_dark|AWAY_LEFT|RELEASE|0|BACK|BACK|true|basket_woman_dark_diag_back_release
VIEW|woman_dark|AWAY_LEFT|RELEASE|1|BACK|BACK|true|basket_woman_dark_diag_back_release
VIEW|woman_dark|AWAY_LEFT|STEAL|0|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|AWAY_LEFT|STEAL|1|NONE|SIDE|true|woman_dark_steal_side
VIEW|woman_dark|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|woman_dark_block_side
VIEW|woman_dark|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|woman_dark_block_side
VIEW|nova|AWAY|IDLE|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|AWAY|IDLE|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|AWAY|WALK|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|AWAY|WALK|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|AWAY|SHOT_LOW|0|NONE|SIDE|true|nova_shot_side_low
VIEW|nova|AWAY|SHOT_LOW|1|NONE|SIDE|true|nova_shot_side_low
VIEW|nova|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_nova_form_side_set
VIEW|nova|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_nova_form_side_set
VIEW|nova|AWAY|RELEASE|0|NONE|SIDE|true|basket_nova_17
VIEW|nova|AWAY|RELEASE|1|NONE|SIDE|true|basket_nova_17
VIEW|nova|AWAY|STEAL|0|NONE|SIDE|true|nova_steal_side
VIEW|nova|AWAY|STEAL|1|NONE|SIDE|true|nova_steal_side
VIEW|nova|AWAY|BLOCK|0|NONE|SIDE|true|nova_block_side
VIEW|nova|AWAY|BLOCK|1|NONE|SIDE|true|nova_block_side
VIEW|nova|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_nova_diag_back_idle
VIEW|nova|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_nova_diag_back_run2
VIEW|nova|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_nova_diag_back_idle
VIEW|nova|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_nova_diag_back_run2
VIEW|nova|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_nova_diag_back_idle
VIEW|nova|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_nova_diag_back_run2
VIEW|nova|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_nova_diag_back_low
VIEW|nova|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_nova_diag_back_low
VIEW|nova|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_nova_diag_back_set
VIEW|nova|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_nova_diag_back_set
VIEW|nova|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_nova_diag_back_release
VIEW|nova|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_nova_diag_back_release
VIEW|nova|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|nova_steal_side
VIEW|nova|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|nova_steal_side
VIEW|nova|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|nova_block_side
VIEW|nova|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|nova_block_side
VIEW|nova|RIGHT|IDLE|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|RIGHT|IDLE|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|RIGHT|WALK|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|RIGHT|WALK|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|RIGHT|SHOT_LOW|0|NONE|SIDE|true|nova_shot_side_low
VIEW|nova|RIGHT|SHOT_LOW|1|NONE|SIDE|true|nova_shot_side_low
VIEW|nova|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_nova_form_side_set
VIEW|nova|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_nova_form_side_set
VIEW|nova|RIGHT|RELEASE|0|NONE|SIDE|true|basket_nova_17
VIEW|nova|RIGHT|RELEASE|1|NONE|SIDE|true|basket_nova_17
VIEW|nova|RIGHT|STEAL|0|NONE|SIDE|true|nova_steal_side
VIEW|nova|RIGHT|STEAL|1|NONE|SIDE|true|nova_steal_side
VIEW|nova|RIGHT|BLOCK|0|NONE|SIDE|true|nova_block_side
VIEW|nova|RIGHT|BLOCK|1|NONE|SIDE|true|nova_block_side
VIEW|nova|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_nova_diag_front_idle
VIEW|nova|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_nova_diag_front_run2
VIEW|nova|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_nova_diag_front_idle
VIEW|nova|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_nova_diag_front_run2
VIEW|nova|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_nova_diag_front_idle
VIEW|nova|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_nova_diag_front_run2
VIEW|nova|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_nova_diag_front_low
VIEW|nova|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_nova_diag_front_low
VIEW|nova|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_nova_diag_front_set
VIEW|nova|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_nova_diag_front_set
VIEW|nova|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_nova_diag_front_release
VIEW|nova|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_nova_diag_front_release
VIEW|nova|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|nova_steal_side
VIEW|nova|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|nova_steal_side
VIEW|nova|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|nova_block_side
VIEW|nova|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|nova_block_side
VIEW|nova|TOWARD|IDLE|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|TOWARD|IDLE|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|TOWARD|WALK|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|TOWARD|WALK|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|TOWARD|SHOT_LOW|0|NONE|SIDE|true|nova_shot_side_low
VIEW|nova|TOWARD|SHOT_LOW|1|NONE|SIDE|true|nova_shot_side_low
VIEW|nova|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_nova_form_side_set
VIEW|nova|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_nova_form_side_set
VIEW|nova|TOWARD|RELEASE|0|NONE|SIDE|true|basket_nova_17
VIEW|nova|TOWARD|RELEASE|1|NONE|SIDE|true|basket_nova_17
VIEW|nova|TOWARD|STEAL|0|NONE|SIDE|true|nova_steal_side
VIEW|nova|TOWARD|STEAL|1|NONE|SIDE|true|nova_steal_side
VIEW|nova|TOWARD|BLOCK|0|NONE|SIDE|true|nova_block_side
VIEW|nova|TOWARD|BLOCK|1|NONE|SIDE|true|nova_block_side
VIEW|nova|TOWARD_LEFT|IDLE|0|FRONT|FRONT|true|basket_nova_diag_front_idle
VIEW|nova|TOWARD_LEFT|IDLE|1|FRONT|FRONT|true|basket_nova_diag_front_run2
VIEW|nova|TOWARD_LEFT|DRIBBLE|0|FRONT|FRONT|true|basket_nova_diag_front_idle
VIEW|nova|TOWARD_LEFT|DRIBBLE|1|FRONT|FRONT|true|basket_nova_diag_front_run2
VIEW|nova|TOWARD_LEFT|WALK|0|FRONT|FRONT|true|basket_nova_diag_front_idle
VIEW|nova|TOWARD_LEFT|WALK|1|FRONT|FRONT|true|basket_nova_diag_front_run2
VIEW|nova|TOWARD_LEFT|SHOT_LOW|0|FRONT|FRONT|true|basket_nova_diag_front_low
VIEW|nova|TOWARD_LEFT|SHOT_LOW|1|FRONT|FRONT|true|basket_nova_diag_front_low
VIEW|nova|TOWARD_LEFT|SHOT_SET|0|FRONT|FRONT|true|basket_nova_diag_front_set
VIEW|nova|TOWARD_LEFT|SHOT_SET|1|FRONT|FRONT|true|basket_nova_diag_front_set
VIEW|nova|TOWARD_LEFT|RELEASE|0|FRONT|FRONT|true|basket_nova_diag_front_release
VIEW|nova|TOWARD_LEFT|RELEASE|1|FRONT|FRONT|true|basket_nova_diag_front_release
VIEW|nova|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|nova_steal_side
VIEW|nova|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|nova_steal_side
VIEW|nova|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|nova_block_side
VIEW|nova|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|nova_block_side
VIEW|nova|LEFT|IDLE|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|LEFT|IDLE|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|LEFT|WALK|0|NONE|SIDE|true|basket_nova_02
VIEW|nova|LEFT|WALK|1|NONE|SIDE|true|basket_nova_08
VIEW|nova|LEFT|SHOT_LOW|0|NONE|SIDE|true|nova_shot_side_low
VIEW|nova|LEFT|SHOT_LOW|1|NONE|SIDE|true|nova_shot_side_low
VIEW|nova|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_nova_form_side_set
VIEW|nova|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_nova_form_side_set
VIEW|nova|LEFT|RELEASE|0|NONE|SIDE|true|basket_nova_17
VIEW|nova|LEFT|RELEASE|1|NONE|SIDE|true|basket_nova_17
VIEW|nova|LEFT|STEAL|0|NONE|SIDE|true|nova_steal_side
VIEW|nova|LEFT|STEAL|1|NONE|SIDE|true|nova_steal_side
VIEW|nova|LEFT|BLOCK|0|NONE|SIDE|true|nova_block_side
VIEW|nova|LEFT|BLOCK|1|NONE|SIDE|true|nova_block_side
VIEW|nova|AWAY_LEFT|IDLE|0|BACK|BACK|true|basket_nova_diag_back_idle
VIEW|nova|AWAY_LEFT|IDLE|1|BACK|BACK|true|basket_nova_diag_back_run2
VIEW|nova|AWAY_LEFT|DRIBBLE|0|BACK|BACK|true|basket_nova_diag_back_idle
VIEW|nova|AWAY_LEFT|DRIBBLE|1|BACK|BACK|true|basket_nova_diag_back_run2
VIEW|nova|AWAY_LEFT|WALK|0|BACK|BACK|true|basket_nova_diag_back_idle
VIEW|nova|AWAY_LEFT|WALK|1|BACK|BACK|true|basket_nova_diag_back_run2
VIEW|nova|AWAY_LEFT|SHOT_LOW|0|BACK|BACK|true|basket_nova_diag_back_low
VIEW|nova|AWAY_LEFT|SHOT_LOW|1|BACK|BACK|true|basket_nova_diag_back_low
VIEW|nova|AWAY_LEFT|SHOT_SET|0|BACK|BACK|true|basket_nova_diag_back_set
VIEW|nova|AWAY_LEFT|SHOT_SET|1|BACK|BACK|true|basket_nova_diag_back_set
VIEW|nova|AWAY_LEFT|RELEASE|0|BACK|BACK|true|basket_nova_diag_back_release
VIEW|nova|AWAY_LEFT|RELEASE|1|BACK|BACK|true|basket_nova_diag_back_release
VIEW|nova|AWAY_LEFT|STEAL|0|NONE|SIDE|true|nova_steal_side
VIEW|nova|AWAY_LEFT|STEAL|1|NONE|SIDE|true|nova_steal_side
VIEW|nova|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|nova_block_side
VIEW|nova|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|nova_block_side
VIEW|coach_67|AWAY|IDLE|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|AWAY|IDLE|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|AWAY|WALK|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|AWAY|WALK|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|AWAY|SHOT_LOW|0|NONE|SIDE|true|coach_67_shot_side_low
VIEW|coach_67|AWAY|SHOT_LOW|1|NONE|SIDE|true|coach_67_shot_side_low
VIEW|coach_67|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_coach_67_form_side_set
VIEW|coach_67|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_coach_67_form_side_set
VIEW|coach_67|AWAY|RELEASE|0|NONE|SIDE|true|basket_coach_67_17
VIEW|coach_67|AWAY|RELEASE|1|NONE|SIDE|true|basket_coach_67_17
VIEW|coach_67|AWAY|STEAL|0|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|AWAY|STEAL|1|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|AWAY|BLOCK|0|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|AWAY|BLOCK|1|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_coach_67_diag_back_idle
VIEW|coach_67|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_coach_67_diag_back_run2
VIEW|coach_67|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_coach_67_diag_back_idle
VIEW|coach_67|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_coach_67_diag_back_run2
VIEW|coach_67|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_coach_67_diag_back_idle
VIEW|coach_67|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_coach_67_diag_back_run2
VIEW|coach_67|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_coach_67_diag_back_low
VIEW|coach_67|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_coach_67_diag_back_low
VIEW|coach_67|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_coach_67_diag_back_set
VIEW|coach_67|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_coach_67_diag_back_set
VIEW|coach_67|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_coach_67_diag_back_release
VIEW|coach_67|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_coach_67_diag_back_release
VIEW|coach_67|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|RIGHT|IDLE|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|RIGHT|IDLE|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|RIGHT|WALK|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|RIGHT|WALK|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|RIGHT|SHOT_LOW|0|NONE|SIDE|true|coach_67_shot_side_low
VIEW|coach_67|RIGHT|SHOT_LOW|1|NONE|SIDE|true|coach_67_shot_side_low
VIEW|coach_67|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_coach_67_form_side_set
VIEW|coach_67|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_coach_67_form_side_set
VIEW|coach_67|RIGHT|RELEASE|0|NONE|SIDE|true|basket_coach_67_17
VIEW|coach_67|RIGHT|RELEASE|1|NONE|SIDE|true|basket_coach_67_17
VIEW|coach_67|RIGHT|STEAL|0|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|RIGHT|STEAL|1|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|RIGHT|BLOCK|0|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|RIGHT|BLOCK|1|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_coach_67_diag_front_idle
VIEW|coach_67|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_coach_67_diag_front_run2
VIEW|coach_67|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_coach_67_diag_front_idle
VIEW|coach_67|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_coach_67_diag_front_run2
VIEW|coach_67|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_coach_67_diag_front_idle
VIEW|coach_67|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_coach_67_diag_front_run2
VIEW|coach_67|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_coach_67_diag_front_low
VIEW|coach_67|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_coach_67_diag_front_low
VIEW|coach_67|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_coach_67_diag_front_set
VIEW|coach_67|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_coach_67_diag_front_set
VIEW|coach_67|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_coach_67_diag_front_release
VIEW|coach_67|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_coach_67_diag_front_release
VIEW|coach_67|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|TOWARD|IDLE|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|TOWARD|IDLE|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|TOWARD|WALK|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|TOWARD|WALK|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|TOWARD|SHOT_LOW|0|NONE|SIDE|true|coach_67_shot_side_low
VIEW|coach_67|TOWARD|SHOT_LOW|1|NONE|SIDE|true|coach_67_shot_side_low
VIEW|coach_67|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_coach_67_form_side_set
VIEW|coach_67|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_coach_67_form_side_set
VIEW|coach_67|TOWARD|RELEASE|0|NONE|SIDE|true|basket_coach_67_17
VIEW|coach_67|TOWARD|RELEASE|1|NONE|SIDE|true|basket_coach_67_17
VIEW|coach_67|TOWARD|STEAL|0|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|TOWARD|STEAL|1|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|TOWARD|BLOCK|0|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|TOWARD|BLOCK|1|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|TOWARD_LEFT|IDLE|0|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_idle
VIEW|coach_67|TOWARD_LEFT|IDLE|1|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_run2
VIEW|coach_67|TOWARD_LEFT|DRIBBLE|0|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_idle
VIEW|coach_67|TOWARD_LEFT|DRIBBLE|1|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_run2
VIEW|coach_67|TOWARD_LEFT|WALK|0|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_idle
VIEW|coach_67|TOWARD_LEFT|WALK|1|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_run2
VIEW|coach_67|TOWARD_LEFT|SHOT_LOW|0|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_low
VIEW|coach_67|TOWARD_LEFT|SHOT_LOW|1|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_low
VIEW|coach_67|TOWARD_LEFT|SHOT_SET|0|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_set
VIEW|coach_67|TOWARD_LEFT|SHOT_SET|1|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_set
VIEW|coach_67|TOWARD_LEFT|RELEASE|0|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_release
VIEW|coach_67|TOWARD_LEFT|RELEASE|1|FRONT_LEFT|FRONT|false|basket_coach_67_diag_front_left_release
VIEW|coach_67|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|LEFT|IDLE|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|LEFT|IDLE|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|LEFT|WALK|0|NONE|SIDE|true|basket_coach_67_02
VIEW|coach_67|LEFT|WALK|1|NONE|SIDE|true|basket_coach_67_08
VIEW|coach_67|LEFT|SHOT_LOW|0|NONE|SIDE|true|coach_67_shot_side_low
VIEW|coach_67|LEFT|SHOT_LOW|1|NONE|SIDE|true|coach_67_shot_side_low
VIEW|coach_67|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_coach_67_form_side_set
VIEW|coach_67|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_coach_67_form_side_set
VIEW|coach_67|LEFT|RELEASE|0|NONE|SIDE|true|basket_coach_67_17
VIEW|coach_67|LEFT|RELEASE|1|NONE|SIDE|true|basket_coach_67_17
VIEW|coach_67|LEFT|STEAL|0|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|LEFT|STEAL|1|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|LEFT|BLOCK|0|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|LEFT|BLOCK|1|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|AWAY_LEFT|IDLE|0|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_idle
VIEW|coach_67|AWAY_LEFT|IDLE|1|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_run2
VIEW|coach_67|AWAY_LEFT|DRIBBLE|0|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_idle
VIEW|coach_67|AWAY_LEFT|DRIBBLE|1|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_run2
VIEW|coach_67|AWAY_LEFT|WALK|0|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_idle
VIEW|coach_67|AWAY_LEFT|WALK|1|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_run2
VIEW|coach_67|AWAY_LEFT|SHOT_LOW|0|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_low
VIEW|coach_67|AWAY_LEFT|SHOT_LOW|1|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_low
VIEW|coach_67|AWAY_LEFT|SHOT_SET|0|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_set
VIEW|coach_67|AWAY_LEFT|SHOT_SET|1|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_set
VIEW|coach_67|AWAY_LEFT|RELEASE|0|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_release
VIEW|coach_67|AWAY_LEFT|RELEASE|1|BACK_LEFT|BACK|false|basket_coach_67_diag_back_left_release
VIEW|coach_67|AWAY_LEFT|STEAL|0|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|AWAY_LEFT|STEAL|1|NONE|SIDE|true|coach_67_steal_side
VIEW|coach_67|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|coach_67_block_side
VIEW|coach_67|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|coach_67_block_side
VIEW|zephyr|AWAY|IDLE|0|NONE|SIDE|true|basket_comet_ground_02
VIEW|zephyr|AWAY|IDLE|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_comet_ground_23
VIEW|zephyr|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|AWAY|WALK|0|NONE|SIDE|true|basket_comet_ground_02
VIEW|zephyr|AWAY|WALK|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|AWAY|SHOT_LOW|0|NONE|SIDE|true|basket_comet_ground_11
VIEW|zephyr|AWAY|SHOT_LOW|1|NONE|SIDE|true|basket_comet_ground_11
VIEW|zephyr|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_zephyr_wings_set_side
VIEW|zephyr|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_zephyr_wings_set_side
VIEW|zephyr|AWAY|RELEASE|0|NONE|SIDE|true|basket_zephyr_wings_release_side
VIEW|zephyr|AWAY|RELEASE|1|NONE|SIDE|true|basket_zephyr_wings_release_side
VIEW|zephyr|AWAY|STEAL|0|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|AWAY|STEAL|1|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|AWAY|BLOCK|0|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|AWAY|BLOCK|1|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_zephyr_diag_back_idle
VIEW|zephyr|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_zephyr_diag_back_run2
VIEW|zephyr|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_zephyr_diag_back_dribble
VIEW|zephyr|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_zephyr_diag_back_run2
VIEW|zephyr|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_zephyr_diag_back_idle
VIEW|zephyr|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_zephyr_diag_back_run2
VIEW|zephyr|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_zephyr_diag_back_low
VIEW|zephyr|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_zephyr_diag_back_low
VIEW|zephyr|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_zephyr_wings_dset_back
VIEW|zephyr|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_zephyr_wings_dset_back
VIEW|zephyr|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_zephyr_wings_drel_back
VIEW|zephyr|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_zephyr_wings_drel_back
VIEW|zephyr|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|RIGHT|IDLE|0|NONE|SIDE|true|basket_comet_ground_02
VIEW|zephyr|RIGHT|IDLE|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_comet_ground_23
VIEW|zephyr|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|RIGHT|WALK|0|NONE|SIDE|true|basket_comet_ground_02
VIEW|zephyr|RIGHT|WALK|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|RIGHT|SHOT_LOW|0|NONE|SIDE|true|basket_comet_ground_11
VIEW|zephyr|RIGHT|SHOT_LOW|1|NONE|SIDE|true|basket_comet_ground_11
VIEW|zephyr|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_zephyr_wings_set_side
VIEW|zephyr|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_zephyr_wings_set_side
VIEW|zephyr|RIGHT|RELEASE|0|NONE|SIDE|true|basket_zephyr_wings_release_side
VIEW|zephyr|RIGHT|RELEASE|1|NONE|SIDE|true|basket_zephyr_wings_release_side
VIEW|zephyr|RIGHT|STEAL|0|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|RIGHT|STEAL|1|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|RIGHT|BLOCK|0|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|RIGHT|BLOCK|1|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_zephyr_diag_front_idle
VIEW|zephyr|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_zephyr_diag_front_run2
VIEW|zephyr|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_zephyr_diag_front_dribble
VIEW|zephyr|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_zephyr_diag_front_run2
VIEW|zephyr|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_zephyr_diag_front_idle
VIEW|zephyr|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_zephyr_diag_front_run2
VIEW|zephyr|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_zephyr_diag_front_low
VIEW|zephyr|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_zephyr_diag_front_low
VIEW|zephyr|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_zephyr_wings_dset_front
VIEW|zephyr|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_zephyr_wings_dset_front
VIEW|zephyr|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_zephyr_wings_drel_front
VIEW|zephyr|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_zephyr_wings_drel_front
VIEW|zephyr|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|TOWARD|IDLE|0|NONE|SIDE|true|basket_comet_ground_02
VIEW|zephyr|TOWARD|IDLE|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_comet_ground_23
VIEW|zephyr|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|TOWARD|WALK|0|NONE|SIDE|true|basket_comet_ground_02
VIEW|zephyr|TOWARD|WALK|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|TOWARD|SHOT_LOW|0|NONE|SIDE|true|basket_comet_ground_11
VIEW|zephyr|TOWARD|SHOT_LOW|1|NONE|SIDE|true|basket_comet_ground_11
VIEW|zephyr|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_zephyr_wings_set_side
VIEW|zephyr|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_zephyr_wings_set_side
VIEW|zephyr|TOWARD|RELEASE|0|NONE|SIDE|true|basket_zephyr_wings_release_side
VIEW|zephyr|TOWARD|RELEASE|1|NONE|SIDE|true|basket_zephyr_wings_release_side
VIEW|zephyr|TOWARD|STEAL|0|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|TOWARD|STEAL|1|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|TOWARD|BLOCK|0|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|TOWARD|BLOCK|1|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|TOWARD_LEFT|IDLE|0|FRONT|FRONT|true|basket_zephyr_diag_front_idle
VIEW|zephyr|TOWARD_LEFT|IDLE|1|FRONT|FRONT|true|basket_zephyr_diag_front_run2
VIEW|zephyr|TOWARD_LEFT|DRIBBLE|0|FRONT|FRONT|true|basket_zephyr_diag_front_dribble
VIEW|zephyr|TOWARD_LEFT|DRIBBLE|1|FRONT|FRONT|true|basket_zephyr_diag_front_run2
VIEW|zephyr|TOWARD_LEFT|WALK|0|FRONT|FRONT|true|basket_zephyr_diag_front_idle
VIEW|zephyr|TOWARD_LEFT|WALK|1|FRONT|FRONT|true|basket_zephyr_diag_front_run2
VIEW|zephyr|TOWARD_LEFT|SHOT_LOW|0|FRONT|FRONT|true|basket_zephyr_diag_front_low
VIEW|zephyr|TOWARD_LEFT|SHOT_LOW|1|FRONT|FRONT|true|basket_zephyr_diag_front_low
VIEW|zephyr|TOWARD_LEFT|SHOT_SET|0|FRONT|FRONT|true|basket_zephyr_wings_dset_front
VIEW|zephyr|TOWARD_LEFT|SHOT_SET|1|FRONT|FRONT|true|basket_zephyr_wings_dset_front
VIEW|zephyr|TOWARD_LEFT|RELEASE|0|FRONT|FRONT|true|basket_zephyr_wings_drel_front
VIEW|zephyr|TOWARD_LEFT|RELEASE|1|FRONT|FRONT|true|basket_zephyr_wings_drel_front
VIEW|zephyr|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|LEFT|IDLE|0|NONE|SIDE|true|basket_comet_ground_02
VIEW|zephyr|LEFT|IDLE|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_comet_ground_23
VIEW|zephyr|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|LEFT|WALK|0|NONE|SIDE|true|basket_comet_ground_02
VIEW|zephyr|LEFT|WALK|1|NONE|SIDE|true|basket_comet_ground_08
VIEW|zephyr|LEFT|SHOT_LOW|0|NONE|SIDE|true|basket_comet_ground_11
VIEW|zephyr|LEFT|SHOT_LOW|1|NONE|SIDE|true|basket_comet_ground_11
VIEW|zephyr|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_zephyr_wings_set_side
VIEW|zephyr|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_zephyr_wings_set_side
VIEW|zephyr|LEFT|RELEASE|0|NONE|SIDE|true|basket_zephyr_wings_release_side
VIEW|zephyr|LEFT|RELEASE|1|NONE|SIDE|true|basket_zephyr_wings_release_side
VIEW|zephyr|LEFT|STEAL|0|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|LEFT|STEAL|1|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|LEFT|BLOCK|0|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|LEFT|BLOCK|1|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|AWAY_LEFT|IDLE|0|BACK|BACK|true|basket_zephyr_diag_back_idle
VIEW|zephyr|AWAY_LEFT|IDLE|1|BACK|BACK|true|basket_zephyr_diag_back_run2
VIEW|zephyr|AWAY_LEFT|DRIBBLE|0|BACK|BACK|true|basket_zephyr_diag_back_dribble
VIEW|zephyr|AWAY_LEFT|DRIBBLE|1|BACK|BACK|true|basket_zephyr_diag_back_run2
VIEW|zephyr|AWAY_LEFT|WALK|0|BACK|BACK|true|basket_zephyr_diag_back_idle
VIEW|zephyr|AWAY_LEFT|WALK|1|BACK|BACK|true|basket_zephyr_diag_back_run2
VIEW|zephyr|AWAY_LEFT|SHOT_LOW|0|BACK|BACK|true|basket_zephyr_diag_back_low
VIEW|zephyr|AWAY_LEFT|SHOT_LOW|1|BACK|BACK|true|basket_zephyr_diag_back_low
VIEW|zephyr|AWAY_LEFT|SHOT_SET|0|BACK|BACK|true|basket_zephyr_wings_dset_back
VIEW|zephyr|AWAY_LEFT|SHOT_SET|1|BACK|BACK|true|basket_zephyr_wings_dset_back
VIEW|zephyr|AWAY_LEFT|RELEASE|0|BACK|BACK|true|basket_zephyr_wings_drel_back
VIEW|zephyr|AWAY_LEFT|RELEASE|1|BACK|BACK|true|basket_zephyr_wings_drel_back
VIEW|zephyr|AWAY_LEFT|STEAL|0|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|AWAY_LEFT|STEAL|1|NONE|SIDE|true|basket_comet_ground_20
VIEW|zephyr|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|zephyr_block_side
VIEW|zephyr|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|zephyr_block_side
VIEW|flare|AWAY|IDLE|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|AWAY|IDLE|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|AWAY|WALK|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|AWAY|WALK|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|AWAY|SHOT_LOW|0|NONE|SIDE|true|flare_shot_side_low
VIEW|flare|AWAY|SHOT_LOW|1|NONE|SIDE|true|flare_shot_side_low
VIEW|flare|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_flare_form_side_set
VIEW|flare|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_flare_form_side_set
VIEW|flare|AWAY|RELEASE|0|NONE|SIDE|true|basket_flare_17
VIEW|flare|AWAY|RELEASE|1|NONE|SIDE|true|basket_flare_17
VIEW|flare|AWAY|STEAL|0|NONE|SIDE|true|flare_steal_side
VIEW|flare|AWAY|STEAL|1|NONE|SIDE|true|flare_steal_side
VIEW|flare|AWAY|BLOCK|0|NONE|SIDE|true|flare_block_side
VIEW|flare|AWAY|BLOCK|1|NONE|SIDE|true|flare_block_side
VIEW|flare|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_flare_diag_back_idle
VIEW|flare|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_flare_diag_back_run2
VIEW|flare|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_flare_diag_back_idle
VIEW|flare|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_flare_diag_back_run2
VIEW|flare|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_flare_diag_back_idle
VIEW|flare|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_flare_diag_back_run2
VIEW|flare|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_flare_diag_back_low
VIEW|flare|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_flare_diag_back_low
VIEW|flare|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_flare_diag_back_set
VIEW|flare|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_flare_diag_back_set
VIEW|flare|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_flare_diag_back_release
VIEW|flare|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_flare_diag_back_release
VIEW|flare|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|flare_steal_side
VIEW|flare|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|flare_steal_side
VIEW|flare|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|flare_block_side
VIEW|flare|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|flare_block_side
VIEW|flare|RIGHT|IDLE|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|RIGHT|IDLE|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|RIGHT|WALK|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|RIGHT|WALK|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|RIGHT|SHOT_LOW|0|NONE|SIDE|true|flare_shot_side_low
VIEW|flare|RIGHT|SHOT_LOW|1|NONE|SIDE|true|flare_shot_side_low
VIEW|flare|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_flare_form_side_set
VIEW|flare|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_flare_form_side_set
VIEW|flare|RIGHT|RELEASE|0|NONE|SIDE|true|basket_flare_17
VIEW|flare|RIGHT|RELEASE|1|NONE|SIDE|true|basket_flare_17
VIEW|flare|RIGHT|STEAL|0|NONE|SIDE|true|flare_steal_side
VIEW|flare|RIGHT|STEAL|1|NONE|SIDE|true|flare_steal_side
VIEW|flare|RIGHT|BLOCK|0|NONE|SIDE|true|flare_block_side
VIEW|flare|RIGHT|BLOCK|1|NONE|SIDE|true|flare_block_side
VIEW|flare|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_flare_diag_front_idle
VIEW|flare|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_flare_diag_front_run2
VIEW|flare|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_flare_diag_front_idle
VIEW|flare|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_flare_diag_front_run2
VIEW|flare|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_flare_diag_front_idle
VIEW|flare|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_flare_diag_front_run2
VIEW|flare|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_flare_diag_front_low
VIEW|flare|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_flare_diag_front_low
VIEW|flare|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_flare_diag_front_set
VIEW|flare|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_flare_diag_front_set
VIEW|flare|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_flare_diag_front_release
VIEW|flare|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_flare_diag_front_release
VIEW|flare|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|flare_steal_side
VIEW|flare|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|flare_steal_side
VIEW|flare|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|flare_block_side
VIEW|flare|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|flare_block_side
VIEW|flare|TOWARD|IDLE|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|TOWARD|IDLE|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|TOWARD|WALK|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|TOWARD|WALK|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|TOWARD|SHOT_LOW|0|NONE|SIDE|true|flare_shot_side_low
VIEW|flare|TOWARD|SHOT_LOW|1|NONE|SIDE|true|flare_shot_side_low
VIEW|flare|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_flare_form_side_set
VIEW|flare|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_flare_form_side_set
VIEW|flare|TOWARD|RELEASE|0|NONE|SIDE|true|basket_flare_17
VIEW|flare|TOWARD|RELEASE|1|NONE|SIDE|true|basket_flare_17
VIEW|flare|TOWARD|STEAL|0|NONE|SIDE|true|flare_steal_side
VIEW|flare|TOWARD|STEAL|1|NONE|SIDE|true|flare_steal_side
VIEW|flare|TOWARD|BLOCK|0|NONE|SIDE|true|flare_block_side
VIEW|flare|TOWARD|BLOCK|1|NONE|SIDE|true|flare_block_side
VIEW|flare|TOWARD_LEFT|IDLE|0|FRONT|FRONT|true|basket_flare_diag_front_idle
VIEW|flare|TOWARD_LEFT|IDLE|1|FRONT|FRONT|true|basket_flare_diag_front_run2
VIEW|flare|TOWARD_LEFT|DRIBBLE|0|FRONT|FRONT|true|basket_flare_diag_front_idle
VIEW|flare|TOWARD_LEFT|DRIBBLE|1|FRONT|FRONT|true|basket_flare_diag_front_run2
VIEW|flare|TOWARD_LEFT|WALK|0|FRONT|FRONT|true|basket_flare_diag_front_idle
VIEW|flare|TOWARD_LEFT|WALK|1|FRONT|FRONT|true|basket_flare_diag_front_run2
VIEW|flare|TOWARD_LEFT|SHOT_LOW|0|FRONT|FRONT|true|basket_flare_diag_front_low
VIEW|flare|TOWARD_LEFT|SHOT_LOW|1|FRONT|FRONT|true|basket_flare_diag_front_low
VIEW|flare|TOWARD_LEFT|SHOT_SET|0|FRONT|FRONT|true|basket_flare_diag_front_set
VIEW|flare|TOWARD_LEFT|SHOT_SET|1|FRONT|FRONT|true|basket_flare_diag_front_set
VIEW|flare|TOWARD_LEFT|RELEASE|0|FRONT|FRONT|true|basket_flare_diag_front_release
VIEW|flare|TOWARD_LEFT|RELEASE|1|FRONT|FRONT|true|basket_flare_diag_front_release
VIEW|flare|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|flare_steal_side
VIEW|flare|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|flare_steal_side
VIEW|flare|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|flare_block_side
VIEW|flare|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|flare_block_side
VIEW|flare|LEFT|IDLE|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|LEFT|IDLE|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|LEFT|WALK|0|NONE|SIDE|true|basket_flare_02
VIEW|flare|LEFT|WALK|1|NONE|SIDE|true|basket_flare_08
VIEW|flare|LEFT|SHOT_LOW|0|NONE|SIDE|true|flare_shot_side_low
VIEW|flare|LEFT|SHOT_LOW|1|NONE|SIDE|true|flare_shot_side_low
VIEW|flare|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_flare_form_side_set
VIEW|flare|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_flare_form_side_set
VIEW|flare|LEFT|RELEASE|0|NONE|SIDE|true|basket_flare_17
VIEW|flare|LEFT|RELEASE|1|NONE|SIDE|true|basket_flare_17
VIEW|flare|LEFT|STEAL|0|NONE|SIDE|true|flare_steal_side
VIEW|flare|LEFT|STEAL|1|NONE|SIDE|true|flare_steal_side
VIEW|flare|LEFT|BLOCK|0|NONE|SIDE|true|flare_block_side
VIEW|flare|LEFT|BLOCK|1|NONE|SIDE|true|flare_block_side
VIEW|flare|AWAY_LEFT|IDLE|0|BACK|BACK|true|basket_flare_diag_back_idle
VIEW|flare|AWAY_LEFT|IDLE|1|BACK|BACK|true|basket_flare_diag_back_run2
VIEW|flare|AWAY_LEFT|DRIBBLE|0|BACK|BACK|true|basket_flare_diag_back_idle
VIEW|flare|AWAY_LEFT|DRIBBLE|1|BACK|BACK|true|basket_flare_diag_back_run2
VIEW|flare|AWAY_LEFT|WALK|0|BACK|BACK|true|basket_flare_diag_back_idle
VIEW|flare|AWAY_LEFT|WALK|1|BACK|BACK|true|basket_flare_diag_back_run2
VIEW|flare|AWAY_LEFT|SHOT_LOW|0|BACK|BACK|true|basket_flare_diag_back_low
VIEW|flare|AWAY_LEFT|SHOT_LOW|1|BACK|BACK|true|basket_flare_diag_back_low
VIEW|flare|AWAY_LEFT|SHOT_SET|0|BACK|BACK|true|basket_flare_diag_back_set
VIEW|flare|AWAY_LEFT|SHOT_SET|1|BACK|BACK|true|basket_flare_diag_back_set
VIEW|flare|AWAY_LEFT|RELEASE|0|BACK|BACK|true|basket_flare_diag_back_release
VIEW|flare|AWAY_LEFT|RELEASE|1|BACK|BACK|true|basket_flare_diag_back_release
VIEW|flare|AWAY_LEFT|STEAL|0|NONE|SIDE|true|flare_steal_side
VIEW|flare|AWAY_LEFT|STEAL|1|NONE|SIDE|true|flare_steal_side
VIEW|flare|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|flare_block_side
VIEW|flare|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|flare_block_side
VIEW|bob|AWAY|IDLE|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|AWAY|IDLE|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|AWAY|WALK|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|AWAY|WALK|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|AWAY|SHOT_LOW|0|NONE|SIDE|true|basket_bob_11
VIEW|bob|AWAY|SHOT_LOW|1|NONE|SIDE|true|basket_bob_11
VIEW|bob|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_bob_form_side_set
VIEW|bob|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_bob_form_side_set
VIEW|bob|AWAY|RELEASE|0|NONE|SIDE|true|basket_bob_17
VIEW|bob|AWAY|RELEASE|1|NONE|SIDE|true|basket_bob_17
VIEW|bob|AWAY|STEAL|0|NONE|SIDE|true|basket_bob_20
VIEW|bob|AWAY|STEAL|1|NONE|SIDE|true|basket_bob_20
VIEW|bob|AWAY|BLOCK|0|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|AWAY|BLOCK|1|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_bob_diag_back_idle
VIEW|bob|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_bob_diag_back_run2
VIEW|bob|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_bob_diag_back_idle
VIEW|bob|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_bob_diag_back_run2
VIEW|bob|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_bob_diag_back_idle
VIEW|bob|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_bob_diag_back_run2
VIEW|bob|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_bob_diag_back_low
VIEW|bob|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_bob_diag_back_low
VIEW|bob|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_bob_diag_back_set
VIEW|bob|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_bob_diag_back_set
VIEW|bob|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_bob_diag_back_release
VIEW|bob|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_bob_diag_back_release
VIEW|bob|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|basket_bob_20
VIEW|bob|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|basket_bob_20
VIEW|bob|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|RIGHT|IDLE|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|RIGHT|IDLE|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|RIGHT|WALK|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|RIGHT|WALK|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|RIGHT|SHOT_LOW|0|NONE|SIDE|true|basket_bob_11
VIEW|bob|RIGHT|SHOT_LOW|1|NONE|SIDE|true|basket_bob_11
VIEW|bob|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_bob_form_side_set
VIEW|bob|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_bob_form_side_set
VIEW|bob|RIGHT|RELEASE|0|NONE|SIDE|true|basket_bob_17
VIEW|bob|RIGHT|RELEASE|1|NONE|SIDE|true|basket_bob_17
VIEW|bob|RIGHT|STEAL|0|NONE|SIDE|true|basket_bob_20
VIEW|bob|RIGHT|STEAL|1|NONE|SIDE|true|basket_bob_20
VIEW|bob|RIGHT|BLOCK|0|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|RIGHT|BLOCK|1|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_bob_diag_front_idle
VIEW|bob|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_bob_diag_front_run2
VIEW|bob|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_bob_diag_front_idle
VIEW|bob|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_bob_diag_front_run2
VIEW|bob|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_bob_diag_front_idle
VIEW|bob|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_bob_diag_front_run2
VIEW|bob|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_bob_diag_front_low
VIEW|bob|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_bob_diag_front_low
VIEW|bob|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_bob_diag_front_set
VIEW|bob|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_bob_diag_front_set
VIEW|bob|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_bob_diag_front_release
VIEW|bob|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_bob_diag_front_release
VIEW|bob|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|basket_bob_20
VIEW|bob|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|basket_bob_20
VIEW|bob|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|TOWARD|IDLE|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|TOWARD|IDLE|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|TOWARD|WALK|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|TOWARD|WALK|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|TOWARD|SHOT_LOW|0|NONE|SIDE|true|basket_bob_11
VIEW|bob|TOWARD|SHOT_LOW|1|NONE|SIDE|true|basket_bob_11
VIEW|bob|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_bob_form_side_set
VIEW|bob|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_bob_form_side_set
VIEW|bob|TOWARD|RELEASE|0|NONE|SIDE|true|basket_bob_17
VIEW|bob|TOWARD|RELEASE|1|NONE|SIDE|true|basket_bob_17
VIEW|bob|TOWARD|STEAL|0|NONE|SIDE|true|basket_bob_20
VIEW|bob|TOWARD|STEAL|1|NONE|SIDE|true|basket_bob_20
VIEW|bob|TOWARD|BLOCK|0|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|TOWARD|BLOCK|1|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|TOWARD_LEFT|IDLE|0|FRONT|FRONT|true|basket_bob_diag_front_idle
VIEW|bob|TOWARD_LEFT|IDLE|1|FRONT|FRONT|true|basket_bob_diag_front_run2
VIEW|bob|TOWARD_LEFT|DRIBBLE|0|FRONT|FRONT|true|basket_bob_diag_front_idle
VIEW|bob|TOWARD_LEFT|DRIBBLE|1|FRONT|FRONT|true|basket_bob_diag_front_run2
VIEW|bob|TOWARD_LEFT|WALK|0|FRONT|FRONT|true|basket_bob_diag_front_idle
VIEW|bob|TOWARD_LEFT|WALK|1|FRONT|FRONT|true|basket_bob_diag_front_run2
VIEW|bob|TOWARD_LEFT|SHOT_LOW|0|FRONT|FRONT|true|basket_bob_diag_front_low
VIEW|bob|TOWARD_LEFT|SHOT_LOW|1|FRONT|FRONT|true|basket_bob_diag_front_low
VIEW|bob|TOWARD_LEFT|SHOT_SET|0|FRONT|FRONT|true|basket_bob_diag_front_set
VIEW|bob|TOWARD_LEFT|SHOT_SET|1|FRONT|FRONT|true|basket_bob_diag_front_set
VIEW|bob|TOWARD_LEFT|RELEASE|0|FRONT|FRONT|true|basket_bob_diag_front_release
VIEW|bob|TOWARD_LEFT|RELEASE|1|FRONT|FRONT|true|basket_bob_diag_front_release
VIEW|bob|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|basket_bob_20
VIEW|bob|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|basket_bob_20
VIEW|bob|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|LEFT|IDLE|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|LEFT|IDLE|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|LEFT|WALK|0|NONE|SIDE|true|basket_bob_02
VIEW|bob|LEFT|WALK|1|NONE|SIDE|true|basket_bob_08
VIEW|bob|LEFT|SHOT_LOW|0|NONE|SIDE|true|basket_bob_11
VIEW|bob|LEFT|SHOT_LOW|1|NONE|SIDE|true|basket_bob_11
VIEW|bob|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_bob_form_side_set
VIEW|bob|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_bob_form_side_set
VIEW|bob|LEFT|RELEASE|0|NONE|SIDE|true|basket_bob_17
VIEW|bob|LEFT|RELEASE|1|NONE|SIDE|true|basket_bob_17
VIEW|bob|LEFT|STEAL|0|NONE|SIDE|true|basket_bob_20
VIEW|bob|LEFT|STEAL|1|NONE|SIDE|true|basket_bob_20
VIEW|bob|LEFT|BLOCK|0|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|LEFT|BLOCK|1|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|AWAY_LEFT|IDLE|0|BACK|BACK|true|basket_bob_diag_back_idle
VIEW|bob|AWAY_LEFT|IDLE|1|BACK|BACK|true|basket_bob_diag_back_run2
VIEW|bob|AWAY_LEFT|DRIBBLE|0|BACK|BACK|true|basket_bob_diag_back_idle
VIEW|bob|AWAY_LEFT|DRIBBLE|1|BACK|BACK|true|basket_bob_diag_back_run2
VIEW|bob|AWAY_LEFT|WALK|0|BACK|BACK|true|basket_bob_diag_back_idle
VIEW|bob|AWAY_LEFT|WALK|1|BACK|BACK|true|basket_bob_diag_back_run2
VIEW|bob|AWAY_LEFT|SHOT_LOW|0|BACK|BACK|true|basket_bob_diag_back_low
VIEW|bob|AWAY_LEFT|SHOT_LOW|1|BACK|BACK|true|basket_bob_diag_back_low
VIEW|bob|AWAY_LEFT|SHOT_SET|0|BACK|BACK|true|basket_bob_diag_back_set
VIEW|bob|AWAY_LEFT|SHOT_SET|1|BACK|BACK|true|basket_bob_diag_back_set
VIEW|bob|AWAY_LEFT|RELEASE|0|BACK|BACK|true|basket_bob_diag_back_release
VIEW|bob|AWAY_LEFT|RELEASE|1|BACK|BACK|true|basket_bob_diag_back_release
VIEW|bob|AWAY_LEFT|STEAL|0|NONE|SIDE|true|basket_bob_20
VIEW|bob|AWAY_LEFT|STEAL|1|NONE|SIDE|true|basket_bob_20
VIEW|bob|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|basket_bob_highblock_side
VIEW|bob|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|basket_bob_highblock_side
VIEW|rooza|AWAY|IDLE|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|AWAY|IDLE|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|AWAY|WALK|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|AWAY|WALK|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|AWAY|SHOT_LOW|0|NONE|SIDE|true|basket_rooza_11
VIEW|rooza|AWAY|SHOT_LOW|1|NONE|SIDE|true|basket_rooza_11
VIEW|rooza|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_rooza_form_side_set
VIEW|rooza|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_rooza_form_side_set
VIEW|rooza|AWAY|RELEASE|0|NONE|SIDE|true|basket_rooza_17
VIEW|rooza|AWAY|RELEASE|1|NONE|SIDE|true|basket_rooza_17
VIEW|rooza|AWAY|STEAL|0|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|AWAY|STEAL|1|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|AWAY|BLOCK|0|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|AWAY|BLOCK|1|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_rooza_diag_back_idle
VIEW|rooza|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_rooza_diag_back_run2
VIEW|rooza|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_rooza_diag_back_idle
VIEW|rooza|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_rooza_diag_back_run2
VIEW|rooza|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_rooza_diag_back_idle
VIEW|rooza|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_rooza_diag_back_run2
VIEW|rooza|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_rooza_diag_back_low
VIEW|rooza|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_rooza_diag_back_low
VIEW|rooza|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_rooza_diag_back_set
VIEW|rooza|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_rooza_diag_back_set
VIEW|rooza|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_rooza_diag_back_release
VIEW|rooza|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_rooza_diag_back_release
VIEW|rooza|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|RIGHT|IDLE|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|RIGHT|IDLE|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|RIGHT|WALK|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|RIGHT|WALK|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|RIGHT|SHOT_LOW|0|NONE|SIDE|true|basket_rooza_11
VIEW|rooza|RIGHT|SHOT_LOW|1|NONE|SIDE|true|basket_rooza_11
VIEW|rooza|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_rooza_form_side_set
VIEW|rooza|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_rooza_form_side_set
VIEW|rooza|RIGHT|RELEASE|0|NONE|SIDE|true|basket_rooza_17
VIEW|rooza|RIGHT|RELEASE|1|NONE|SIDE|true|basket_rooza_17
VIEW|rooza|RIGHT|STEAL|0|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|RIGHT|STEAL|1|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|RIGHT|BLOCK|0|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|RIGHT|BLOCK|1|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_rooza_diag_front_idle
VIEW|rooza|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_rooza_diag_front_run2
VIEW|rooza|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_rooza_diag_front_idle
VIEW|rooza|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_rooza_diag_front_run2
VIEW|rooza|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_rooza_diag_front_idle
VIEW|rooza|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_rooza_diag_front_run2
VIEW|rooza|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_rooza_diag_front_low
VIEW|rooza|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_rooza_diag_front_low
VIEW|rooza|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_rooza_diag_front_set
VIEW|rooza|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_rooza_diag_front_set
VIEW|rooza|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_rooza_diag_front_release
VIEW|rooza|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_rooza_diag_front_release
VIEW|rooza|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|TOWARD|IDLE|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|TOWARD|IDLE|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|TOWARD|WALK|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|TOWARD|WALK|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|TOWARD|SHOT_LOW|0|NONE|SIDE|true|basket_rooza_11
VIEW|rooza|TOWARD|SHOT_LOW|1|NONE|SIDE|true|basket_rooza_11
VIEW|rooza|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_rooza_form_side_set
VIEW|rooza|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_rooza_form_side_set
VIEW|rooza|TOWARD|RELEASE|0|NONE|SIDE|true|basket_rooza_17
VIEW|rooza|TOWARD|RELEASE|1|NONE|SIDE|true|basket_rooza_17
VIEW|rooza|TOWARD|STEAL|0|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|TOWARD|STEAL|1|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|TOWARD|BLOCK|0|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|TOWARD|BLOCK|1|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|TOWARD_LEFT|IDLE|0|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_idle
VIEW|rooza|TOWARD_LEFT|IDLE|1|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_run2
VIEW|rooza|TOWARD_LEFT|DRIBBLE|0|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_idle
VIEW|rooza|TOWARD_LEFT|DRIBBLE|1|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_run2
VIEW|rooza|TOWARD_LEFT|WALK|0|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_idle
VIEW|rooza|TOWARD_LEFT|WALK|1|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_run2
VIEW|rooza|TOWARD_LEFT|SHOT_LOW|0|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_low
VIEW|rooza|TOWARD_LEFT|SHOT_LOW|1|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_low
VIEW|rooza|TOWARD_LEFT|SHOT_SET|0|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_set
VIEW|rooza|TOWARD_LEFT|SHOT_SET|1|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_set
VIEW|rooza|TOWARD_LEFT|RELEASE|0|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_release
VIEW|rooza|TOWARD_LEFT|RELEASE|1|FRONT_LEFT|FRONT|false|basket_rooza_diag_front_left_release
VIEW|rooza|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|LEFT|IDLE|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|LEFT|IDLE|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|LEFT|WALK|0|NONE|SIDE|true|basket_rooza_02
VIEW|rooza|LEFT|WALK|1|NONE|SIDE|true|basket_rooza_08
VIEW|rooza|LEFT|SHOT_LOW|0|NONE|SIDE|true|basket_rooza_11
VIEW|rooza|LEFT|SHOT_LOW|1|NONE|SIDE|true|basket_rooza_11
VIEW|rooza|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_rooza_form_side_set
VIEW|rooza|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_rooza_form_side_set
VIEW|rooza|LEFT|RELEASE|0|NONE|SIDE|true|basket_rooza_17
VIEW|rooza|LEFT|RELEASE|1|NONE|SIDE|true|basket_rooza_17
VIEW|rooza|LEFT|STEAL|0|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|LEFT|STEAL|1|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|LEFT|BLOCK|0|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|LEFT|BLOCK|1|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|AWAY_LEFT|IDLE|0|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_idle
VIEW|rooza|AWAY_LEFT|IDLE|1|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_run2
VIEW|rooza|AWAY_LEFT|DRIBBLE|0|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_idle
VIEW|rooza|AWAY_LEFT|DRIBBLE|1|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_run2
VIEW|rooza|AWAY_LEFT|WALK|0|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_idle
VIEW|rooza|AWAY_LEFT|WALK|1|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_run2
VIEW|rooza|AWAY_LEFT|SHOT_LOW|0|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_low
VIEW|rooza|AWAY_LEFT|SHOT_LOW|1|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_low
VIEW|rooza|AWAY_LEFT|SHOT_SET|0|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_set
VIEW|rooza|AWAY_LEFT|SHOT_SET|1|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_set
VIEW|rooza|AWAY_LEFT|RELEASE|0|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_release
VIEW|rooza|AWAY_LEFT|RELEASE|1|BACK_LEFT|BACK|false|basket_rooza_diag_back_left_release
VIEW|rooza|AWAY_LEFT|STEAL|0|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|AWAY_LEFT|STEAL|1|NONE|SIDE|true|basket_rooza_20
VIEW|rooza|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|rooza|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|basket_rooza_highblock_side
VIEW|unicorn_32|AWAY|IDLE|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|AWAY|IDLE|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|AWAY|WALK|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|AWAY|WALK|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|AWAY|SHOT_LOW|0|NONE|SIDE|true|basket_unicorn_32_11
VIEW|unicorn_32|AWAY|SHOT_LOW|1|NONE|SIDE|true|basket_unicorn_32_11
VIEW|unicorn_32|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_unicorn_32_form_side_set
VIEW|unicorn_32|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_unicorn_32_form_side_set
VIEW|unicorn_32|AWAY|RELEASE|0|NONE|SIDE|true|basket_unicorn_32_17
VIEW|unicorn_32|AWAY|RELEASE|1|NONE|SIDE|true|basket_unicorn_32_17
VIEW|unicorn_32|AWAY|STEAL|0|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|AWAY|STEAL|1|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|AWAY|BLOCK|0|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|AWAY|BLOCK|1|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_unicorn_32_diag_back_idle
VIEW|unicorn_32|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_unicorn_32_diag_back_run2
VIEW|unicorn_32|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_unicorn_32_diag_back_idle
VIEW|unicorn_32|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_unicorn_32_diag_back_run2
VIEW|unicorn_32|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_unicorn_32_diag_back_idle
VIEW|unicorn_32|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_unicorn_32_diag_back_run2
VIEW|unicorn_32|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_unicorn_32_diag_back_low
VIEW|unicorn_32|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_unicorn_32_diag_back_low
VIEW|unicorn_32|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_unicorn_32_diag_back_set
VIEW|unicorn_32|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_unicorn_32_diag_back_set
VIEW|unicorn_32|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_unicorn_32_diag_back_release
VIEW|unicorn_32|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_unicorn_32_diag_back_release
VIEW|unicorn_32|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|RIGHT|IDLE|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|RIGHT|IDLE|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|RIGHT|WALK|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|RIGHT|WALK|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|RIGHT|SHOT_LOW|0|NONE|SIDE|true|basket_unicorn_32_11
VIEW|unicorn_32|RIGHT|SHOT_LOW|1|NONE|SIDE|true|basket_unicorn_32_11
VIEW|unicorn_32|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_unicorn_32_form_side_set
VIEW|unicorn_32|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_unicorn_32_form_side_set
VIEW|unicorn_32|RIGHT|RELEASE|0|NONE|SIDE|true|basket_unicorn_32_17
VIEW|unicorn_32|RIGHT|RELEASE|1|NONE|SIDE|true|basket_unicorn_32_17
VIEW|unicorn_32|RIGHT|STEAL|0|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|RIGHT|STEAL|1|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|RIGHT|BLOCK|0|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|RIGHT|BLOCK|1|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_unicorn_32_diag_front_idle
VIEW|unicorn_32|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_unicorn_32_diag_front_run2
VIEW|unicorn_32|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_unicorn_32_diag_front_idle
VIEW|unicorn_32|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_unicorn_32_diag_front_run2
VIEW|unicorn_32|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_unicorn_32_diag_front_idle
VIEW|unicorn_32|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_unicorn_32_diag_front_run2
VIEW|unicorn_32|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_unicorn_32_diag_front_low
VIEW|unicorn_32|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_unicorn_32_diag_front_low
VIEW|unicorn_32|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_unicorn_32_diag_front_set
VIEW|unicorn_32|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_unicorn_32_diag_front_set
VIEW|unicorn_32|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_unicorn_32_diag_front_release
VIEW|unicorn_32|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_unicorn_32_diag_front_release
VIEW|unicorn_32|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|TOWARD|IDLE|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|TOWARD|IDLE|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|TOWARD|WALK|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|TOWARD|WALK|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|TOWARD|SHOT_LOW|0|NONE|SIDE|true|basket_unicorn_32_11
VIEW|unicorn_32|TOWARD|SHOT_LOW|1|NONE|SIDE|true|basket_unicorn_32_11
VIEW|unicorn_32|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_unicorn_32_form_side_set
VIEW|unicorn_32|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_unicorn_32_form_side_set
VIEW|unicorn_32|TOWARD|RELEASE|0|NONE|SIDE|true|basket_unicorn_32_17
VIEW|unicorn_32|TOWARD|RELEASE|1|NONE|SIDE|true|basket_unicorn_32_17
VIEW|unicorn_32|TOWARD|STEAL|0|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|TOWARD|STEAL|1|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|TOWARD|BLOCK|0|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|TOWARD|BLOCK|1|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|TOWARD_LEFT|IDLE|0|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_idle
VIEW|unicorn_32|TOWARD_LEFT|IDLE|1|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_run2
VIEW|unicorn_32|TOWARD_LEFT|DRIBBLE|0|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_idle
VIEW|unicorn_32|TOWARD_LEFT|DRIBBLE|1|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_run2
VIEW|unicorn_32|TOWARD_LEFT|WALK|0|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_idle
VIEW|unicorn_32|TOWARD_LEFT|WALK|1|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_run2
VIEW|unicorn_32|TOWARD_LEFT|SHOT_LOW|0|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_low
VIEW|unicorn_32|TOWARD_LEFT|SHOT_LOW|1|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_low
VIEW|unicorn_32|TOWARD_LEFT|SHOT_SET|0|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_set
VIEW|unicorn_32|TOWARD_LEFT|SHOT_SET|1|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_set
VIEW|unicorn_32|TOWARD_LEFT|RELEASE|0|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_release
VIEW|unicorn_32|TOWARD_LEFT|RELEASE|1|FRONT_LEFT|FRONT|false|basket_unicorn_32_diag_front_left_release
VIEW|unicorn_32|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|LEFT|IDLE|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|LEFT|IDLE|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|LEFT|WALK|0|NONE|SIDE|true|basket_unicorn_32_02
VIEW|unicorn_32|LEFT|WALK|1|NONE|SIDE|true|basket_unicorn_32_08
VIEW|unicorn_32|LEFT|SHOT_LOW|0|NONE|SIDE|true|basket_unicorn_32_11
VIEW|unicorn_32|LEFT|SHOT_LOW|1|NONE|SIDE|true|basket_unicorn_32_11
VIEW|unicorn_32|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_unicorn_32_form_side_set
VIEW|unicorn_32|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_unicorn_32_form_side_set
VIEW|unicorn_32|LEFT|RELEASE|0|NONE|SIDE|true|basket_unicorn_32_17
VIEW|unicorn_32|LEFT|RELEASE|1|NONE|SIDE|true|basket_unicorn_32_17
VIEW|unicorn_32|LEFT|STEAL|0|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|LEFT|STEAL|1|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|LEFT|BLOCK|0|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|LEFT|BLOCK|1|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|AWAY_LEFT|IDLE|0|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_idle
VIEW|unicorn_32|AWAY_LEFT|IDLE|1|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_run2
VIEW|unicorn_32|AWAY_LEFT|DRIBBLE|0|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_idle
VIEW|unicorn_32|AWAY_LEFT|DRIBBLE|1|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_run2
VIEW|unicorn_32|AWAY_LEFT|WALK|0|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_idle
VIEW|unicorn_32|AWAY_LEFT|WALK|1|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_run2
VIEW|unicorn_32|AWAY_LEFT|SHOT_LOW|0|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_low
VIEW|unicorn_32|AWAY_LEFT|SHOT_LOW|1|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_low
VIEW|unicorn_32|AWAY_LEFT|SHOT_SET|0|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_set
VIEW|unicorn_32|AWAY_LEFT|SHOT_SET|1|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_set
VIEW|unicorn_32|AWAY_LEFT|RELEASE|0|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_release
VIEW|unicorn_32|AWAY_LEFT|RELEASE|1|BACK_LEFT|BACK|false|basket_unicorn_32_diag_back_left_release
VIEW|unicorn_32|AWAY_LEFT|STEAL|0|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|AWAY_LEFT|STEAL|1|NONE|SIDE|true|basket_unicorn_32_20
VIEW|unicorn_32|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|unicorn_32|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|basket_unicorn_32_highblock_side
VIEW|kyra|AWAY|IDLE|0|NONE|SIDE|true|basket_gaya_ground_02
VIEW|kyra|AWAY|IDLE|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_gaya_ground_23
VIEW|kyra|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|AWAY|WALK|0|NONE|SIDE|true|basket_gaya_ground_02
VIEW|kyra|AWAY|WALK|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|AWAY|SHOT_LOW|0|NONE|SIDE|true|basket_gaya_ground_11
VIEW|kyra|AWAY|SHOT_LOW|1|NONE|SIDE|true|basket_gaya_ground_11
VIEW|kyra|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_kyra_wings_set_side
VIEW|kyra|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_kyra_wings_set_side
VIEW|kyra|AWAY|RELEASE|0|NONE|SIDE|true|basket_kyra_wings_release_side
VIEW|kyra|AWAY|RELEASE|1|NONE|SIDE|true|basket_kyra_wings_release_side
VIEW|kyra|AWAY|STEAL|0|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|AWAY|STEAL|1|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|AWAY|BLOCK|0|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|AWAY|BLOCK|1|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_kyra_diag_back_idle
VIEW|kyra|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_kyra_diag_back_run2
VIEW|kyra|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_kyra_diag_back_dribble
VIEW|kyra|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_kyra_diag_back_run2
VIEW|kyra|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_kyra_diag_back_idle
VIEW|kyra|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_kyra_diag_back_run2
VIEW|kyra|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_kyra_diag_back_low
VIEW|kyra|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_kyra_diag_back_low
VIEW|kyra|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_kyra_wings_dset_back
VIEW|kyra|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_kyra_wings_dset_back
VIEW|kyra|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_kyra_wings_drel_back
VIEW|kyra|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_kyra_wings_drel_back
VIEW|kyra|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|RIGHT|IDLE|0|NONE|SIDE|true|basket_gaya_ground_02
VIEW|kyra|RIGHT|IDLE|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_gaya_ground_23
VIEW|kyra|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|RIGHT|WALK|0|NONE|SIDE|true|basket_gaya_ground_02
VIEW|kyra|RIGHT|WALK|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|RIGHT|SHOT_LOW|0|NONE|SIDE|true|basket_gaya_ground_11
VIEW|kyra|RIGHT|SHOT_LOW|1|NONE|SIDE|true|basket_gaya_ground_11
VIEW|kyra|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_kyra_wings_set_side
VIEW|kyra|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_kyra_wings_set_side
VIEW|kyra|RIGHT|RELEASE|0|NONE|SIDE|true|basket_kyra_wings_release_side
VIEW|kyra|RIGHT|RELEASE|1|NONE|SIDE|true|basket_kyra_wings_release_side
VIEW|kyra|RIGHT|STEAL|0|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|RIGHT|STEAL|1|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|RIGHT|BLOCK|0|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|RIGHT|BLOCK|1|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_kyra_diag_front_idle
VIEW|kyra|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_kyra_diag_front_run2
VIEW|kyra|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_kyra_diag_front_dribble
VIEW|kyra|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_kyra_diag_front_run2
VIEW|kyra|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_kyra_diag_front_idle
VIEW|kyra|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_kyra_diag_front_run2
VIEW|kyra|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_kyra_diag_front_low
VIEW|kyra|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_kyra_diag_front_low
VIEW|kyra|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_kyra_wings_dset_front
VIEW|kyra|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_kyra_wings_dset_front
VIEW|kyra|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_kyra_wings_drel_front
VIEW|kyra|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_kyra_wings_drel_front
VIEW|kyra|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|TOWARD|IDLE|0|NONE|SIDE|true|basket_gaya_ground_02
VIEW|kyra|TOWARD|IDLE|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_gaya_ground_23
VIEW|kyra|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|TOWARD|WALK|0|NONE|SIDE|true|basket_gaya_ground_02
VIEW|kyra|TOWARD|WALK|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|TOWARD|SHOT_LOW|0|NONE|SIDE|true|basket_gaya_ground_11
VIEW|kyra|TOWARD|SHOT_LOW|1|NONE|SIDE|true|basket_gaya_ground_11
VIEW|kyra|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_kyra_wings_set_side
VIEW|kyra|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_kyra_wings_set_side
VIEW|kyra|TOWARD|RELEASE|0|NONE|SIDE|true|basket_kyra_wings_release_side
VIEW|kyra|TOWARD|RELEASE|1|NONE|SIDE|true|basket_kyra_wings_release_side
VIEW|kyra|TOWARD|STEAL|0|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|TOWARD|STEAL|1|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|TOWARD|BLOCK|0|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|TOWARD|BLOCK|1|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|TOWARD_LEFT|IDLE|0|FRONT|FRONT|true|basket_kyra_diag_front_idle
VIEW|kyra|TOWARD_LEFT|IDLE|1|FRONT|FRONT|true|basket_kyra_diag_front_run2
VIEW|kyra|TOWARD_LEFT|DRIBBLE|0|FRONT|FRONT|true|basket_kyra_diag_front_dribble
VIEW|kyra|TOWARD_LEFT|DRIBBLE|1|FRONT|FRONT|true|basket_kyra_diag_front_run2
VIEW|kyra|TOWARD_LEFT|WALK|0|FRONT|FRONT|true|basket_kyra_diag_front_idle
VIEW|kyra|TOWARD_LEFT|WALK|1|FRONT|FRONT|true|basket_kyra_diag_front_run2
VIEW|kyra|TOWARD_LEFT|SHOT_LOW|0|FRONT|FRONT|true|basket_kyra_diag_front_low
VIEW|kyra|TOWARD_LEFT|SHOT_LOW|1|FRONT|FRONT|true|basket_kyra_diag_front_low
VIEW|kyra|TOWARD_LEFT|SHOT_SET|0|FRONT|FRONT|true|basket_kyra_wings_dset_front
VIEW|kyra|TOWARD_LEFT|SHOT_SET|1|FRONT|FRONT|true|basket_kyra_wings_dset_front
VIEW|kyra|TOWARD_LEFT|RELEASE|0|FRONT|FRONT|true|basket_kyra_wings_drel_front
VIEW|kyra|TOWARD_LEFT|RELEASE|1|FRONT|FRONT|true|basket_kyra_wings_drel_front
VIEW|kyra|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|LEFT|IDLE|0|NONE|SIDE|true|basket_gaya_ground_02
VIEW|kyra|LEFT|IDLE|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_gaya_ground_23
VIEW|kyra|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|LEFT|WALK|0|NONE|SIDE|true|basket_gaya_ground_02
VIEW|kyra|LEFT|WALK|1|NONE|SIDE|true|basket_gaya_ground_08
VIEW|kyra|LEFT|SHOT_LOW|0|NONE|SIDE|true|basket_gaya_ground_11
VIEW|kyra|LEFT|SHOT_LOW|1|NONE|SIDE|true|basket_gaya_ground_11
VIEW|kyra|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_kyra_wings_set_side
VIEW|kyra|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_kyra_wings_set_side
VIEW|kyra|LEFT|RELEASE|0|NONE|SIDE|true|basket_kyra_wings_release_side
VIEW|kyra|LEFT|RELEASE|1|NONE|SIDE|true|basket_kyra_wings_release_side
VIEW|kyra|LEFT|STEAL|0|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|LEFT|STEAL|1|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|LEFT|BLOCK|0|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|LEFT|BLOCK|1|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|AWAY_LEFT|IDLE|0|BACK|BACK|true|basket_kyra_diag_back_idle
VIEW|kyra|AWAY_LEFT|IDLE|1|BACK|BACK|true|basket_kyra_diag_back_run2
VIEW|kyra|AWAY_LEFT|DRIBBLE|0|BACK|BACK|true|basket_kyra_diag_back_dribble
VIEW|kyra|AWAY_LEFT|DRIBBLE|1|BACK|BACK|true|basket_kyra_diag_back_run2
VIEW|kyra|AWAY_LEFT|WALK|0|BACK|BACK|true|basket_kyra_diag_back_idle
VIEW|kyra|AWAY_LEFT|WALK|1|BACK|BACK|true|basket_kyra_diag_back_run2
VIEW|kyra|AWAY_LEFT|SHOT_LOW|0|BACK|BACK|true|basket_kyra_diag_back_low
VIEW|kyra|AWAY_LEFT|SHOT_LOW|1|BACK|BACK|true|basket_kyra_diag_back_low
VIEW|kyra|AWAY_LEFT|SHOT_SET|0|BACK|BACK|true|basket_kyra_wings_dset_back
VIEW|kyra|AWAY_LEFT|SHOT_SET|1|BACK|BACK|true|basket_kyra_wings_dset_back
VIEW|kyra|AWAY_LEFT|RELEASE|0|BACK|BACK|true|basket_kyra_wings_drel_back
VIEW|kyra|AWAY_LEFT|RELEASE|1|BACK|BACK|true|basket_kyra_wings_drel_back
VIEW|kyra|AWAY_LEFT|STEAL|0|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|AWAY_LEFT|STEAL|1|NONE|SIDE|true|basket_gaya_ground_20
VIEW|kyra|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|kyra|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|basket_kyra_wings_highblock_side
VIEW|ace_23|AWAY|IDLE|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|AWAY|IDLE|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|AWAY|WALK|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|AWAY|WALK|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|AWAY|SHOT_LOW|0|NONE|SIDE|true|basket_ace_23_11
VIEW|ace_23|AWAY|SHOT_LOW|1|NONE|SIDE|true|basket_ace_23_11
VIEW|ace_23|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_ace_23_form_side_set
VIEW|ace_23|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_ace_23_form_side_set
VIEW|ace_23|AWAY|RELEASE|0|NONE|SIDE|true|basket_ace_23_17
VIEW|ace_23|AWAY|RELEASE|1|NONE|SIDE|true|basket_ace_23_17
VIEW|ace_23|AWAY|STEAL|0|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|AWAY|STEAL|1|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|AWAY|BLOCK|0|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|AWAY|BLOCK|1|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_ace_23_diag_back_idle
VIEW|ace_23|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_ace_23_diag_back_run2
VIEW|ace_23|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_ace_23_diag_back_idle
VIEW|ace_23|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_ace_23_diag_back_run2
VIEW|ace_23|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_ace_23_diag_back_idle
VIEW|ace_23|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_ace_23_diag_back_run2
VIEW|ace_23|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_ace_23_diag_back_low
VIEW|ace_23|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_ace_23_diag_back_low
VIEW|ace_23|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_ace_23_diag_back_set
VIEW|ace_23|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_ace_23_diag_back_set
VIEW|ace_23|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_ace_23_diag_back_release
VIEW|ace_23|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_ace_23_diag_back_release
VIEW|ace_23|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|RIGHT|IDLE|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|RIGHT|IDLE|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|RIGHT|WALK|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|RIGHT|WALK|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|RIGHT|SHOT_LOW|0|NONE|SIDE|true|basket_ace_23_11
VIEW|ace_23|RIGHT|SHOT_LOW|1|NONE|SIDE|true|basket_ace_23_11
VIEW|ace_23|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_ace_23_form_side_set
VIEW|ace_23|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_ace_23_form_side_set
VIEW|ace_23|RIGHT|RELEASE|0|NONE|SIDE|true|basket_ace_23_17
VIEW|ace_23|RIGHT|RELEASE|1|NONE|SIDE|true|basket_ace_23_17
VIEW|ace_23|RIGHT|STEAL|0|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|RIGHT|STEAL|1|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|RIGHT|BLOCK|0|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|RIGHT|BLOCK|1|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_ace_23_diag_front_idle
VIEW|ace_23|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_ace_23_diag_front_run2
VIEW|ace_23|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_ace_23_diag_front_idle
VIEW|ace_23|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_ace_23_diag_front_run2
VIEW|ace_23|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_ace_23_diag_front_idle
VIEW|ace_23|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_ace_23_diag_front_run2
VIEW|ace_23|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_ace_23_diag_front_low
VIEW|ace_23|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_ace_23_diag_front_low
VIEW|ace_23|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_ace_23_diag_front_set
VIEW|ace_23|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_ace_23_diag_front_set
VIEW|ace_23|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_ace_23_diag_front_release
VIEW|ace_23|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_ace_23_diag_front_release
VIEW|ace_23|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|TOWARD|IDLE|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|TOWARD|IDLE|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|TOWARD|WALK|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|TOWARD|WALK|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|TOWARD|SHOT_LOW|0|NONE|SIDE|true|basket_ace_23_11
VIEW|ace_23|TOWARD|SHOT_LOW|1|NONE|SIDE|true|basket_ace_23_11
VIEW|ace_23|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_ace_23_form_side_set
VIEW|ace_23|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_ace_23_form_side_set
VIEW|ace_23|TOWARD|RELEASE|0|NONE|SIDE|true|basket_ace_23_17
VIEW|ace_23|TOWARD|RELEASE|1|NONE|SIDE|true|basket_ace_23_17
VIEW|ace_23|TOWARD|STEAL|0|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|TOWARD|STEAL|1|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|TOWARD|BLOCK|0|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|TOWARD|BLOCK|1|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|TOWARD_LEFT|IDLE|0|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_idle
VIEW|ace_23|TOWARD_LEFT|IDLE|1|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_run2
VIEW|ace_23|TOWARD_LEFT|DRIBBLE|0|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_idle
VIEW|ace_23|TOWARD_LEFT|DRIBBLE|1|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_run2
VIEW|ace_23|TOWARD_LEFT|WALK|0|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_idle
VIEW|ace_23|TOWARD_LEFT|WALK|1|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_run2
VIEW|ace_23|TOWARD_LEFT|SHOT_LOW|0|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_low
VIEW|ace_23|TOWARD_LEFT|SHOT_LOW|1|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_low
VIEW|ace_23|TOWARD_LEFT|SHOT_SET|0|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_set
VIEW|ace_23|TOWARD_LEFT|SHOT_SET|1|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_set
VIEW|ace_23|TOWARD_LEFT|RELEASE|0|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_release
VIEW|ace_23|TOWARD_LEFT|RELEASE|1|FRONT_LEFT|FRONT|false|basket_ace_23_diag_front_left_release
VIEW|ace_23|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|LEFT|IDLE|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|LEFT|IDLE|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|LEFT|WALK|0|NONE|SIDE|true|basket_ace_23_02
VIEW|ace_23|LEFT|WALK|1|NONE|SIDE|true|basket_ace_23_08
VIEW|ace_23|LEFT|SHOT_LOW|0|NONE|SIDE|true|basket_ace_23_11
VIEW|ace_23|LEFT|SHOT_LOW|1|NONE|SIDE|true|basket_ace_23_11
VIEW|ace_23|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_ace_23_form_side_set
VIEW|ace_23|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_ace_23_form_side_set
VIEW|ace_23|LEFT|RELEASE|0|NONE|SIDE|true|basket_ace_23_17
VIEW|ace_23|LEFT|RELEASE|1|NONE|SIDE|true|basket_ace_23_17
VIEW|ace_23|LEFT|STEAL|0|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|LEFT|STEAL|1|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|LEFT|BLOCK|0|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|LEFT|BLOCK|1|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|AWAY_LEFT|IDLE|0|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_idle
VIEW|ace_23|AWAY_LEFT|IDLE|1|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_run2
VIEW|ace_23|AWAY_LEFT|DRIBBLE|0|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_idle
VIEW|ace_23|AWAY_LEFT|DRIBBLE|1|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_run2
VIEW|ace_23|AWAY_LEFT|WALK|0|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_idle
VIEW|ace_23|AWAY_LEFT|WALK|1|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_run2
VIEW|ace_23|AWAY_LEFT|SHOT_LOW|0|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_low
VIEW|ace_23|AWAY_LEFT|SHOT_LOW|1|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_low
VIEW|ace_23|AWAY_LEFT|SHOT_SET|0|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_set
VIEW|ace_23|AWAY_LEFT|SHOT_SET|1|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_set
VIEW|ace_23|AWAY_LEFT|RELEASE|0|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_release
VIEW|ace_23|AWAY_LEFT|RELEASE|1|BACK_LEFT|BACK|false|basket_ace_23_diag_back_left_release
VIEW|ace_23|AWAY_LEFT|STEAL|0|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|AWAY_LEFT|STEAL|1|NONE|SIDE|true|basket_ace_23_20
VIEW|ace_23|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|ace_23|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|basket_ace_23_highblock_side
VIEW|buddy_23|AWAY|IDLE|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|AWAY|IDLE|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|AWAY|WALK|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|AWAY|WALK|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|AWAY|SHOT_LOW|0|NONE|SIDE|true|basket_buddy_23_11
VIEW|buddy_23|AWAY|SHOT_LOW|1|NONE|SIDE|true|basket_buddy_23_11
VIEW|buddy_23|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_buddy_23_form_side_set
VIEW|buddy_23|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_buddy_23_form_side_set
VIEW|buddy_23|AWAY|RELEASE|0|NONE|SIDE|true|basket_buddy_23_17
VIEW|buddy_23|AWAY|RELEASE|1|NONE|SIDE|true|basket_buddy_23_17
VIEW|buddy_23|AWAY|STEAL|0|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|AWAY|STEAL|1|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|AWAY|BLOCK|0|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|AWAY|BLOCK|1|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_buddy_23_diag_back_idle
VIEW|buddy_23|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_buddy_23_diag_back_run2
VIEW|buddy_23|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_buddy_23_diag_back_idle
VIEW|buddy_23|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_buddy_23_diag_back_run2
VIEW|buddy_23|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_buddy_23_diag_back_idle
VIEW|buddy_23|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_buddy_23_diag_back_run2
VIEW|buddy_23|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_buddy_23_diag_back_low
VIEW|buddy_23|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_buddy_23_diag_back_low
VIEW|buddy_23|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_buddy_23_diag_back_set
VIEW|buddy_23|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_buddy_23_diag_back_set
VIEW|buddy_23|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_buddy_23_diag_back_release
VIEW|buddy_23|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_buddy_23_diag_back_release
VIEW|buddy_23|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|RIGHT|IDLE|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|RIGHT|IDLE|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|RIGHT|WALK|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|RIGHT|WALK|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|RIGHT|SHOT_LOW|0|NONE|SIDE|true|basket_buddy_23_11
VIEW|buddy_23|RIGHT|SHOT_LOW|1|NONE|SIDE|true|basket_buddy_23_11
VIEW|buddy_23|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_buddy_23_form_side_set
VIEW|buddy_23|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_buddy_23_form_side_set
VIEW|buddy_23|RIGHT|RELEASE|0|NONE|SIDE|true|basket_buddy_23_17
VIEW|buddy_23|RIGHT|RELEASE|1|NONE|SIDE|true|basket_buddy_23_17
VIEW|buddy_23|RIGHT|STEAL|0|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|RIGHT|STEAL|1|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|RIGHT|BLOCK|0|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|RIGHT|BLOCK|1|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_buddy_23_diag_front_idle
VIEW|buddy_23|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_buddy_23_diag_front_run2
VIEW|buddy_23|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_buddy_23_diag_front_idle
VIEW|buddy_23|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_buddy_23_diag_front_run2
VIEW|buddy_23|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_buddy_23_diag_front_idle
VIEW|buddy_23|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_buddy_23_diag_front_run2
VIEW|buddy_23|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_buddy_23_diag_front_low
VIEW|buddy_23|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_buddy_23_diag_front_low
VIEW|buddy_23|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_buddy_23_diag_front_set
VIEW|buddy_23|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_buddy_23_diag_front_set
VIEW|buddy_23|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_buddy_23_diag_front_release
VIEW|buddy_23|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_buddy_23_diag_front_release
VIEW|buddy_23|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|TOWARD|IDLE|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|TOWARD|IDLE|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|TOWARD|WALK|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|TOWARD|WALK|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|TOWARD|SHOT_LOW|0|NONE|SIDE|true|basket_buddy_23_11
VIEW|buddy_23|TOWARD|SHOT_LOW|1|NONE|SIDE|true|basket_buddy_23_11
VIEW|buddy_23|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_buddy_23_form_side_set
VIEW|buddy_23|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_buddy_23_form_side_set
VIEW|buddy_23|TOWARD|RELEASE|0|NONE|SIDE|true|basket_buddy_23_17
VIEW|buddy_23|TOWARD|RELEASE|1|NONE|SIDE|true|basket_buddy_23_17
VIEW|buddy_23|TOWARD|STEAL|0|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|TOWARD|STEAL|1|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|TOWARD|BLOCK|0|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|TOWARD|BLOCK|1|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|TOWARD_LEFT|IDLE|0|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_idle
VIEW|buddy_23|TOWARD_LEFT|IDLE|1|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_run2
VIEW|buddy_23|TOWARD_LEFT|DRIBBLE|0|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_idle
VIEW|buddy_23|TOWARD_LEFT|DRIBBLE|1|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_run2
VIEW|buddy_23|TOWARD_LEFT|WALK|0|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_idle
VIEW|buddy_23|TOWARD_LEFT|WALK|1|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_run2
VIEW|buddy_23|TOWARD_LEFT|SHOT_LOW|0|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_low
VIEW|buddy_23|TOWARD_LEFT|SHOT_LOW|1|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_low
VIEW|buddy_23|TOWARD_LEFT|SHOT_SET|0|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_set
VIEW|buddy_23|TOWARD_LEFT|SHOT_SET|1|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_set
VIEW|buddy_23|TOWARD_LEFT|RELEASE|0|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_release
VIEW|buddy_23|TOWARD_LEFT|RELEASE|1|FRONT_LEFT|FRONT|false|basket_buddy_23_diag_front_left_release
VIEW|buddy_23|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|LEFT|IDLE|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|LEFT|IDLE|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|LEFT|WALK|0|NONE|SIDE|true|basket_buddy_23_02
VIEW|buddy_23|LEFT|WALK|1|NONE|SIDE|true|basket_buddy_23_08
VIEW|buddy_23|LEFT|SHOT_LOW|0|NONE|SIDE|true|basket_buddy_23_11
VIEW|buddy_23|LEFT|SHOT_LOW|1|NONE|SIDE|true|basket_buddy_23_11
VIEW|buddy_23|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_buddy_23_form_side_set
VIEW|buddy_23|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_buddy_23_form_side_set
VIEW|buddy_23|LEFT|RELEASE|0|NONE|SIDE|true|basket_buddy_23_17
VIEW|buddy_23|LEFT|RELEASE|1|NONE|SIDE|true|basket_buddy_23_17
VIEW|buddy_23|LEFT|STEAL|0|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|LEFT|STEAL|1|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|LEFT|BLOCK|0|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|LEFT|BLOCK|1|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|AWAY_LEFT|IDLE|0|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_idle
VIEW|buddy_23|AWAY_LEFT|IDLE|1|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_run2
VIEW|buddy_23|AWAY_LEFT|DRIBBLE|0|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_idle
VIEW|buddy_23|AWAY_LEFT|DRIBBLE|1|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_run2
VIEW|buddy_23|AWAY_LEFT|WALK|0|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_idle
VIEW|buddy_23|AWAY_LEFT|WALK|1|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_run2
VIEW|buddy_23|AWAY_LEFT|SHOT_LOW|0|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_low
VIEW|buddy_23|AWAY_LEFT|SHOT_LOW|1|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_low
VIEW|buddy_23|AWAY_LEFT|SHOT_SET|0|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_set
VIEW|buddy_23|AWAY_LEFT|SHOT_SET|1|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_set
VIEW|buddy_23|AWAY_LEFT|RELEASE|0|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_release
VIEW|buddy_23|AWAY_LEFT|RELEASE|1|BACK_LEFT|BACK|false|basket_buddy_23_diag_back_left_release
VIEW|buddy_23|AWAY_LEFT|STEAL|0|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|AWAY_LEFT|STEAL|1|NONE|SIDE|true|basket_buddy_23_20
VIEW|buddy_23|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|buddy_23|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|basket_buddy_23_highblock_side
VIEW|kyra_original|AWAY|IDLE|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|AWAY|IDLE|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|AWAY|DRIBBLE|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|AWAY|DRIBBLE|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|AWAY|WALK|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|AWAY|WALK|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|AWAY|SHOT_LOW|0|NONE|SIDE|true|basket_kyra_original_11
VIEW|kyra_original|AWAY|SHOT_LOW|1|NONE|SIDE|true|basket_kyra_original_11
VIEW|kyra_original|AWAY|SHOT_SET|0|NONE|SIDE|true|basket_kyra_original_form_side_set
VIEW|kyra_original|AWAY|SHOT_SET|1|NONE|SIDE|true|basket_kyra_original_form_side_set
VIEW|kyra_original|AWAY|RELEASE|0|NONE|SIDE|true|basket_kyra_original_17
VIEW|kyra_original|AWAY|RELEASE|1|NONE|SIDE|true|basket_kyra_original_17
VIEW|kyra_original|AWAY|STEAL|0|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|AWAY|STEAL|1|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|AWAY|BLOCK|0|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|AWAY|BLOCK|1|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|AWAY_RIGHT|IDLE|0|BACK|BACK|false|basket_kyra_original_diag_back_idle
VIEW|kyra_original|AWAY_RIGHT|IDLE|1|BACK|BACK|false|basket_kyra_original_diag_back_run2
VIEW|kyra_original|AWAY_RIGHT|DRIBBLE|0|BACK|BACK|false|basket_kyra_original_diag_back_idle
VIEW|kyra_original|AWAY_RIGHT|DRIBBLE|1|BACK|BACK|false|basket_kyra_original_diag_back_run2
VIEW|kyra_original|AWAY_RIGHT|WALK|0|BACK|BACK|false|basket_kyra_original_diag_back_idle
VIEW|kyra_original|AWAY_RIGHT|WALK|1|BACK|BACK|false|basket_kyra_original_diag_back_run2
VIEW|kyra_original|AWAY_RIGHT|SHOT_LOW|0|BACK|BACK|false|basket_kyra_original_diag_back_low
VIEW|kyra_original|AWAY_RIGHT|SHOT_LOW|1|BACK|BACK|false|basket_kyra_original_diag_back_low
VIEW|kyra_original|AWAY_RIGHT|SHOT_SET|0|BACK|BACK|false|basket_kyra_original_diag_back_set
VIEW|kyra_original|AWAY_RIGHT|SHOT_SET|1|BACK|BACK|false|basket_kyra_original_diag_back_set
VIEW|kyra_original|AWAY_RIGHT|RELEASE|0|BACK|BACK|false|basket_kyra_original_diag_back_release
VIEW|kyra_original|AWAY_RIGHT|RELEASE|1|BACK|BACK|false|basket_kyra_original_diag_back_release
VIEW|kyra_original|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|RIGHT|IDLE|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|RIGHT|IDLE|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|RIGHT|DRIBBLE|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|RIGHT|DRIBBLE|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|RIGHT|WALK|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|RIGHT|WALK|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|RIGHT|SHOT_LOW|0|NONE|SIDE|true|basket_kyra_original_11
VIEW|kyra_original|RIGHT|SHOT_LOW|1|NONE|SIDE|true|basket_kyra_original_11
VIEW|kyra_original|RIGHT|SHOT_SET|0|NONE|SIDE|true|basket_kyra_original_form_side_set
VIEW|kyra_original|RIGHT|SHOT_SET|1|NONE|SIDE|true|basket_kyra_original_form_side_set
VIEW|kyra_original|RIGHT|RELEASE|0|NONE|SIDE|true|basket_kyra_original_17
VIEW|kyra_original|RIGHT|RELEASE|1|NONE|SIDE|true|basket_kyra_original_17
VIEW|kyra_original|RIGHT|STEAL|0|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|RIGHT|STEAL|1|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|RIGHT|BLOCK|0|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|RIGHT|BLOCK|1|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|TOWARD_RIGHT|IDLE|0|FRONT|FRONT|false|basket_kyra_original_diag_front_idle
VIEW|kyra_original|TOWARD_RIGHT|IDLE|1|FRONT|FRONT|false|basket_kyra_original_diag_front_run2
VIEW|kyra_original|TOWARD_RIGHT|DRIBBLE|0|FRONT|FRONT|false|basket_kyra_original_diag_front_idle
VIEW|kyra_original|TOWARD_RIGHT|DRIBBLE|1|FRONT|FRONT|false|basket_kyra_original_diag_front_run2
VIEW|kyra_original|TOWARD_RIGHT|WALK|0|FRONT|FRONT|false|basket_kyra_original_diag_front_idle
VIEW|kyra_original|TOWARD_RIGHT|WALK|1|FRONT|FRONT|false|basket_kyra_original_diag_front_run2
VIEW|kyra_original|TOWARD_RIGHT|SHOT_LOW|0|FRONT|FRONT|false|basket_kyra_original_diag_front_low
VIEW|kyra_original|TOWARD_RIGHT|SHOT_LOW|1|FRONT|FRONT|false|basket_kyra_original_diag_front_low
VIEW|kyra_original|TOWARD_RIGHT|SHOT_SET|0|FRONT|FRONT|false|basket_kyra_original_diag_front_set
VIEW|kyra_original|TOWARD_RIGHT|SHOT_SET|1|FRONT|FRONT|false|basket_kyra_original_diag_front_set
VIEW|kyra_original|TOWARD_RIGHT|RELEASE|0|FRONT|FRONT|false|basket_kyra_original_diag_front_release
VIEW|kyra_original|TOWARD_RIGHT|RELEASE|1|FRONT|FRONT|false|basket_kyra_original_diag_front_release
VIEW|kyra_original|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|TOWARD|IDLE|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|TOWARD|IDLE|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|TOWARD|DRIBBLE|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|TOWARD|DRIBBLE|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|TOWARD|WALK|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|TOWARD|WALK|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|TOWARD|SHOT_LOW|0|NONE|SIDE|true|basket_kyra_original_11
VIEW|kyra_original|TOWARD|SHOT_LOW|1|NONE|SIDE|true|basket_kyra_original_11
VIEW|kyra_original|TOWARD|SHOT_SET|0|NONE|SIDE|true|basket_kyra_original_form_side_set
VIEW|kyra_original|TOWARD|SHOT_SET|1|NONE|SIDE|true|basket_kyra_original_form_side_set
VIEW|kyra_original|TOWARD|RELEASE|0|NONE|SIDE|true|basket_kyra_original_17
VIEW|kyra_original|TOWARD|RELEASE|1|NONE|SIDE|true|basket_kyra_original_17
VIEW|kyra_original|TOWARD|STEAL|0|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|TOWARD|STEAL|1|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|TOWARD|BLOCK|0|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|TOWARD|BLOCK|1|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|TOWARD_LEFT|IDLE|0|FRONT|FRONT|true|basket_kyra_original_diag_front_idle
VIEW|kyra_original|TOWARD_LEFT|IDLE|1|FRONT|FRONT|true|basket_kyra_original_diag_front_run2
VIEW|kyra_original|TOWARD_LEFT|DRIBBLE|0|FRONT|FRONT|true|basket_kyra_original_diag_front_idle
VIEW|kyra_original|TOWARD_LEFT|DRIBBLE|1|FRONT|FRONT|true|basket_kyra_original_diag_front_run2
VIEW|kyra_original|TOWARD_LEFT|WALK|0|FRONT|FRONT|true|basket_kyra_original_diag_front_idle
VIEW|kyra_original|TOWARD_LEFT|WALK|1|FRONT|FRONT|true|basket_kyra_original_diag_front_run2
VIEW|kyra_original|TOWARD_LEFT|SHOT_LOW|0|FRONT|FRONT|true|basket_kyra_original_diag_front_low
VIEW|kyra_original|TOWARD_LEFT|SHOT_LOW|1|FRONT|FRONT|true|basket_kyra_original_diag_front_low
VIEW|kyra_original|TOWARD_LEFT|SHOT_SET|0|FRONT|FRONT|true|basket_kyra_original_diag_front_set
VIEW|kyra_original|TOWARD_LEFT|SHOT_SET|1|FRONT|FRONT|true|basket_kyra_original_diag_front_set
VIEW|kyra_original|TOWARD_LEFT|RELEASE|0|FRONT|FRONT|true|basket_kyra_original_diag_front_release
VIEW|kyra_original|TOWARD_LEFT|RELEASE|1|FRONT|FRONT|true|basket_kyra_original_diag_front_release
VIEW|kyra_original|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|LEFT|IDLE|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|LEFT|IDLE|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|LEFT|DRIBBLE|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|LEFT|DRIBBLE|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|LEFT|WALK|0|NONE|SIDE|true|basket_kyra_original_02
VIEW|kyra_original|LEFT|WALK|1|NONE|SIDE|true|basket_kyra_original_08
VIEW|kyra_original|LEFT|SHOT_LOW|0|NONE|SIDE|true|basket_kyra_original_11
VIEW|kyra_original|LEFT|SHOT_LOW|1|NONE|SIDE|true|basket_kyra_original_11
VIEW|kyra_original|LEFT|SHOT_SET|0|NONE|SIDE|true|basket_kyra_original_form_side_set
VIEW|kyra_original|LEFT|SHOT_SET|1|NONE|SIDE|true|basket_kyra_original_form_side_set
VIEW|kyra_original|LEFT|RELEASE|0|NONE|SIDE|true|basket_kyra_original_17
VIEW|kyra_original|LEFT|RELEASE|1|NONE|SIDE|true|basket_kyra_original_17
VIEW|kyra_original|LEFT|STEAL|0|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|LEFT|STEAL|1|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|LEFT|BLOCK|0|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|LEFT|BLOCK|1|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|AWAY_LEFT|IDLE|0|BACK|BACK|true|basket_kyra_original_diag_back_idle
VIEW|kyra_original|AWAY_LEFT|IDLE|1|BACK|BACK|true|basket_kyra_original_diag_back_run2
VIEW|kyra_original|AWAY_LEFT|DRIBBLE|0|BACK|BACK|true|basket_kyra_original_diag_back_idle
VIEW|kyra_original|AWAY_LEFT|DRIBBLE|1|BACK|BACK|true|basket_kyra_original_diag_back_run2
VIEW|kyra_original|AWAY_LEFT|WALK|0|BACK|BACK|true|basket_kyra_original_diag_back_idle
VIEW|kyra_original|AWAY_LEFT|WALK|1|BACK|BACK|true|basket_kyra_original_diag_back_run2
VIEW|kyra_original|AWAY_LEFT|SHOT_LOW|0|BACK|BACK|true|basket_kyra_original_diag_back_low
VIEW|kyra_original|AWAY_LEFT|SHOT_LOW|1|BACK|BACK|true|basket_kyra_original_diag_back_low
VIEW|kyra_original|AWAY_LEFT|SHOT_SET|0|BACK|BACK|true|basket_kyra_original_diag_back_set
VIEW|kyra_original|AWAY_LEFT|SHOT_SET|1|BACK|BACK|true|basket_kyra_original_diag_back_set
VIEW|kyra_original|AWAY_LEFT|RELEASE|0|BACK|BACK|true|basket_kyra_original_diag_back_release
VIEW|kyra_original|AWAY_LEFT|RELEASE|1|BACK|BACK|true|basket_kyra_original_diag_back_release
VIEW|kyra_original|AWAY_LEFT|STEAL|0|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|AWAY_LEFT|STEAL|1|NONE|SIDE|true|basket_kyra_original_20
VIEW|kyra_original|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|kyra_original|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|basket_kyra_original_highblock_side
VIEW|minik|AWAY|IDLE|0|NONE|SIDE|true|-
VIEW|minik|AWAY|IDLE|1|NONE|SIDE|true|-
VIEW|minik|AWAY|DRIBBLE|0|NONE|SIDE|true|-
VIEW|minik|AWAY|DRIBBLE|1|NONE|SIDE|true|-
VIEW|minik|AWAY|WALK|0|NONE|SIDE|true|-
VIEW|minik|AWAY|WALK|1|NONE|SIDE|true|-
VIEW|minik|AWAY|SHOT_LOW|0|NONE|SIDE|true|-
VIEW|minik|AWAY|SHOT_LOW|1|NONE|SIDE|true|-
VIEW|minik|AWAY|SHOT_SET|0|NONE|SIDE|true|-
VIEW|minik|AWAY|SHOT_SET|1|NONE|SIDE|true|-
VIEW|minik|AWAY|RELEASE|0|NONE|SIDE|true|-
VIEW|minik|AWAY|RELEASE|1|NONE|SIDE|true|-
VIEW|minik|AWAY|STEAL|0|NONE|SIDE|true|-
VIEW|minik|AWAY|STEAL|1|NONE|SIDE|true|-
VIEW|minik|AWAY|BLOCK|0|NONE|SIDE|true|-
VIEW|minik|AWAY|BLOCK|1|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|IDLE|0|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|IDLE|1|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|DRIBBLE|0|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|DRIBBLE|1|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|WALK|0|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|WALK|1|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|SHOT_LOW|0|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|SHOT_LOW|1|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|SHOT_SET|0|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|SHOT_SET|1|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|RELEASE|0|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|RELEASE|1|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|STEAL|0|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|STEAL|1|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|BLOCK|0|NONE|SIDE|true|-
VIEW|minik|AWAY_RIGHT|BLOCK|1|NONE|SIDE|true|-
VIEW|minik|RIGHT|IDLE|0|NONE|SIDE|true|-
VIEW|minik|RIGHT|IDLE|1|NONE|SIDE|true|-
VIEW|minik|RIGHT|DRIBBLE|0|NONE|SIDE|true|-
VIEW|minik|RIGHT|DRIBBLE|1|NONE|SIDE|true|-
VIEW|minik|RIGHT|WALK|0|NONE|SIDE|true|-
VIEW|minik|RIGHT|WALK|1|NONE|SIDE|true|-
VIEW|minik|RIGHT|SHOT_LOW|0|NONE|SIDE|true|-
VIEW|minik|RIGHT|SHOT_LOW|1|NONE|SIDE|true|-
VIEW|minik|RIGHT|SHOT_SET|0|NONE|SIDE|true|-
VIEW|minik|RIGHT|SHOT_SET|1|NONE|SIDE|true|-
VIEW|minik|RIGHT|RELEASE|0|NONE|SIDE|true|-
VIEW|minik|RIGHT|RELEASE|1|NONE|SIDE|true|-
VIEW|minik|RIGHT|STEAL|0|NONE|SIDE|true|-
VIEW|minik|RIGHT|STEAL|1|NONE|SIDE|true|-
VIEW|minik|RIGHT|BLOCK|0|NONE|SIDE|true|-
VIEW|minik|RIGHT|BLOCK|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|IDLE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|IDLE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|DRIBBLE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|DRIBBLE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|WALK|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|WALK|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|SHOT_LOW|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|SHOT_LOW|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|SHOT_SET|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|SHOT_SET|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|RELEASE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|RELEASE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|STEAL|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|STEAL|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|BLOCK|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_RIGHT|BLOCK|1|NONE|SIDE|true|-
VIEW|minik|TOWARD|IDLE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD|IDLE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD|DRIBBLE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD|DRIBBLE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD|WALK|0|NONE|SIDE|true|-
VIEW|minik|TOWARD|WALK|1|NONE|SIDE|true|-
VIEW|minik|TOWARD|SHOT_LOW|0|NONE|SIDE|true|-
VIEW|minik|TOWARD|SHOT_LOW|1|NONE|SIDE|true|-
VIEW|minik|TOWARD|SHOT_SET|0|NONE|SIDE|true|-
VIEW|minik|TOWARD|SHOT_SET|1|NONE|SIDE|true|-
VIEW|minik|TOWARD|RELEASE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD|RELEASE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD|STEAL|0|NONE|SIDE|true|-
VIEW|minik|TOWARD|STEAL|1|NONE|SIDE|true|-
VIEW|minik|TOWARD|BLOCK|0|NONE|SIDE|true|-
VIEW|minik|TOWARD|BLOCK|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|IDLE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|IDLE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|DRIBBLE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|DRIBBLE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|WALK|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|WALK|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|SHOT_LOW|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|SHOT_LOW|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|SHOT_SET|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|SHOT_SET|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|RELEASE|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|RELEASE|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|STEAL|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|STEAL|1|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|BLOCK|0|NONE|SIDE|true|-
VIEW|minik|TOWARD_LEFT|BLOCK|1|NONE|SIDE|true|-
VIEW|minik|LEFT|IDLE|0|NONE|SIDE|true|-
VIEW|minik|LEFT|IDLE|1|NONE|SIDE|true|-
VIEW|minik|LEFT|DRIBBLE|0|NONE|SIDE|true|-
VIEW|minik|LEFT|DRIBBLE|1|NONE|SIDE|true|-
VIEW|minik|LEFT|WALK|0|NONE|SIDE|true|-
VIEW|minik|LEFT|WALK|1|NONE|SIDE|true|-
VIEW|minik|LEFT|SHOT_LOW|0|NONE|SIDE|true|-
VIEW|minik|LEFT|SHOT_LOW|1|NONE|SIDE|true|-
VIEW|minik|LEFT|SHOT_SET|0|NONE|SIDE|true|-
VIEW|minik|LEFT|SHOT_SET|1|NONE|SIDE|true|-
VIEW|minik|LEFT|RELEASE|0|NONE|SIDE|true|-
VIEW|minik|LEFT|RELEASE|1|NONE|SIDE|true|-
VIEW|minik|LEFT|STEAL|0|NONE|SIDE|true|-
VIEW|minik|LEFT|STEAL|1|NONE|SIDE|true|-
VIEW|minik|LEFT|BLOCK|0|NONE|SIDE|true|-
VIEW|minik|LEFT|BLOCK|1|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|IDLE|0|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|IDLE|1|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|DRIBBLE|0|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|DRIBBLE|1|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|WALK|0|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|WALK|1|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|SHOT_LOW|0|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|SHOT_LOW|1|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|SHOT_SET|0|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|SHOT_SET|1|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|RELEASE|0|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|RELEASE|1|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|STEAL|0|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|STEAL|1|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|BLOCK|0|NONE|SIDE|true|-
VIEW|minik|AWAY_LEFT|BLOCK|1|NONE|SIDE|true|-
VIEWX|granny|NONE|BACK|false
VIEWX|winner|NONE|BACK|false
VIEWX|playful|NONE|BACK|false
"""

/// The 972 drawables referenced by the catalog files: `name width height` (drawable-nodpi pixels).
private let visualsDrawables = """
woman_dark_back_standing 237 498
woman_dark_front_defense 264 461
woman_dark_shot_back_low 588 1224
woman_dark_shot_back_mid 558 1231
woman_dark_shot_back_set 483 1215
woman_dark_back_after_throw 186 517
woman_dark_shot_side_low 563 1221
woman_dark_shot_side_mid 730 1513
woman_dark_shot_side_set 611 1235
woman_dark_front_throw 174 488
woman_dark_shot_front_low 635 1228
woman_dark_shot_front_mid 527 1236
woman_dark_shot_front_set 476 1230
woman_dark_steal_back 272 355
woman_dark_steal_side 356 306
woman_dark_steal_front 225 220
woman_dark_block_back 220 405
woman_dark_block_side 221 416
woman_dark_block_front 198 340
woman_dark_rebound_back 126 337
woman_dark_rebound_side 207 412
woman_dark_rebound_front 151 366
woman_dark_dunk_back_one_hand 720 960
woman_dark_dunk_back_two_hand_power 720 960
woman_dark_dunk_back_two_hand_hang 720 960
woman_dark_dunk_front_two_hand_power 720 960
woman_dark_dunk_front_two_hand_hang 720 960
woman_dark_dunk_front_statue 720 960
woman_dark_dunk_side_two_hand_gather 720 960
woman_dark_dunk_side_reverse_gather 720 960
woman_dark_dunk_side_two_hand_hang 720 960
woman_dark_dunk_side_statue 720 960
woman_dark_front_celebrate 220 390
woman_dark_front_sitting_sad 182 287
woman_dark_front_sitting 150 361
nova_idle_back 381 900
nova_idle_front 627 900
nova_shot_back_low 360 900
nova_shot_back_mid 366 900
nova_shot_back_set 368 900
nova_release_back 455 900
nova_shot_side_low 458 900
nova_shot_side_mid 436 900
nova_shot_side_set 422 900
nova_release_side 421 900
nova_shot_front_low 396 900
nova_shot_front_mid 374 900
nova_shot_front_set 368 900
nova_release_front 421 900
nova_steal_back 900 762
nova_steal_side 900 607
nova_steal_front 900 713
nova_block_back 578 900
nova_block_side 673 900
nova_block_front 502 900
nova_rebound_back 367 900
nova_rebound_side 414 900
nova_rebound_front 386 900
nova_dunk_back_one_hand 554 899
nova_dunk_back_two_hand_power 549 900
nova_dunk_back_two_hand_hang 473 900
nova_dunk_front_two_hand_power 442 900
nova_dunk_front_two_hand_hang 411 900
nova_dunk_front_statue 673 900
nova_dunk_side_two_hand_gather 576 900
nova_dunk_side_reverse_gather 575 900
nova_dunk_side_two_hand_hang 530 900
nova_dunk_side_statue 527 900
nova_winner 483 900
nova_loser 552 900
nova_spectator 386 900
coach_67_back_standing 252 477
coach_67_front_defense 329 431
coach_67_shot_back_low 327 409
coach_67_shot_back_mid 266 468
coach_67_shot_back_set 255 510
coach_67_back_after_throw 177 525
coach_67_shot_side_low 240 482
coach_67_shot_side_mid 274 493
coach_67_shot_side_set 261 492
coach_67_front_throw 211 539
coach_67_shot_front_low 326 424
coach_67_shot_front_mid 262 489
coach_67_shot_front_set 260 531
coach_67_steal_back 365 465
coach_67_steal_side 413 367
coach_67_steal_front 324 351
coach_67_block_back 263 500
coach_67_block_side 289 505
coach_67_block_front 290 459
coach_67_rebound_back 199 497
coach_67_rebound_side 226 519
coach_67_rebound_front 232 510
coach_67_dunk_back_one_hand 291 508
coach_67_dunk_back_two_hand_power 240 512
coach_67_dunk_back_two_hand_hang 306 451
coach_67_dunk_front_two_hand_power 239 464
coach_67_dunk_front_two_hand_hang 240 431
coach_67_dunk_front_statue 310 523
coach_67_dunk_side_two_hand_gather 291 491
coach_67_dunk_side_reverse_gather 287 505
coach_67_dunk_side_two_hand_hang 303 488
coach_67_dunk_side_statue 333 522
coach_67_front_celebrate 283 462
coach_67_front_sitting_sad 228 432
coach_67_front_sitting 235 396
zephyr_back_standing 351 322
zephyr_front_defense 346 373
zephyr_shot_back_low 345 366
zephyr_shot_back_mid 333 326
zephyr_shot_back_set 336 372
zephyr_back_after_throw 176 283
zephyr_shot_side_low 268 340
zephyr_shot_side_mid 263 360
zephyr_shot_side_set 287 363
zephyr_front_throw 334 338
zephyr_shot_front_low 357 350
zephyr_shot_front_mid 299 408
zephyr_shot_front_set 337 334
zephyr_steal_back 342 343
zephyr_steal_side 392 382
zephyr_steal_front 395 374
zephyr_block_back 305 397
zephyr_block_side 288 422
zephyr_block_front 398 440
zephyr_rebound_back 325 385
zephyr_rebound_side 409 440
zephyr_rebound_front 312 383
zephyr_dunk_back_one_hand 483 440
zephyr_dunk_back_two_hand_power 302 330
zephyr_dunk_back_two_hand_hang 423 440
zephyr_dunk_front_two_hand_power 672 440
zephyr_dunk_front_two_hand_hang 282 352
zephyr_dunk_front_statue 347 376
zephyr_dunk_side_two_hand_gather 301 342
zephyr_dunk_side_reverse_gather 319 395
zephyr_dunk_side_two_hand_hang 257 335
zephyr_dunk_side_statue 418 440
zephyr_front_celebrate 414 440
zephyr_front_sitting_sad 310 440
zephyr_front_sitting 377 440
flare_back_standing 220 368
flare_front_defense 289 328
flare_shot_back_low 265 307
flare_shot_back_mid 241 361
flare_shot_back_set 200 348
flare_back_after_throw 197 376
flare_shot_side_low 205 327
flare_shot_side_mid 189 341
flare_shot_side_set 155 349
flare_front_throw 240 375
flare_shot_front_low 275 313
flare_shot_front_mid 249 340
flare_shot_front_set 223 351
flare_steal_back 284 285
flare_steal_side 341 258
flare_steal_front 289 247
flare_block_back 208 355
flare_block_side 226 360
flare_block_front 241 348
flare_rebound_back 138 348
flare_rebound_side 163 341
flare_rebound_front 165 352
flare_dunk_back_one_hand 352 496
flare_dunk_back_two_hand_power 250 483
flare_dunk_back_two_hand_hang 366 476
flare_dunk_front_two_hand_power 249 491
flare_dunk_front_two_hand_hang 235 485
flare_dunk_front_statue 373 490
flare_dunk_side_two_hand_gather 393 604
flare_dunk_side_reverse_gather 375 560
flare_dunk_side_two_hand_hang 338 568
flare_dunk_side_statue 403 614
flare_front_celebrate 436 601
flare_front_sitting_sad 310 513
flare_front_sitting 345 567
character_preview_bob 480 480
character_preview_rooza 480 480
character_preview_nova 512 512
character_preview_unicorn_32 480 480
character_preview_coach_67 512 512
character_preview_kyra 337 480
character_preview_zephyr 512 512
character_preview_flare 289 328
character_preview_ace_23 480 480
character_preview_buddy_23 480 480
basket_buddy_23_00 180 246
basket_buddy_23_01 139 247
basket_buddy_23_02 180 248
basket_buddy_23_03 141 243
basket_buddy_23_04 141 246
basket_buddy_23_05 138 251
basket_buddy_23_06 136 232
basket_buddy_23_07 199 224
basket_buddy_23_08 197 223
basket_buddy_23_09 168 223
basket_buddy_23_10 166 226
basket_buddy_23_11 146 231
basket_buddy_23_12 144 253
basket_buddy_23_13 133 253
basket_buddy_23_14 161 252
basket_buddy_23_15 141 244
basket_buddy_23_16 165 244
basket_buddy_23_17 159 252
basket_buddy_23_18 213 203
basket_buddy_23_19 233 201
basket_buddy_23_20 244 199
basket_buddy_23_21 141 239
basket_buddy_23_22 158 233
basket_buddy_23_23 171 235
basket_ace_23_00 153 259
basket_ace_23_01 140 260
basket_ace_23_02 77 261
basket_ace_23_03 121 263
basket_ace_23_04 119 263
basket_ace_23_05 126 262
basket_ace_23_06 119 236
basket_ace_23_07 170 230
basket_ace_23_08 182 229
basket_ace_23_09 171 222
basket_ace_23_10 166 223
basket_ace_23_11 132 229
basket_ace_23_12 153 259
basket_ace_23_13 138 258
basket_ace_23_14 97 262
basket_ace_23_15 128 248
basket_ace_23_16 127 253
basket_ace_23_17 122 269
basket_ace_23_18 198 202
basket_ace_23_19 220 202
basket_ace_23_20 215 202
basket_ace_23_21 160 249
basket_ace_23_22 145 256
basket_ace_23_23 153 246
basket_rooza_00 129 241
basket_rooza_01 124 245
basket_rooza_02 134 247
basket_rooza_03 116 249
basket_rooza_04 110 250
basket_rooza_05 106 248
basket_rooza_06 109 241
basket_rooza_07 184 236
basket_rooza_08 193 236
basket_rooza_09 158 228
basket_rooza_10 162 224
basket_rooza_11 161 234
basket_rooza_12 130 249
basket_rooza_13 124 249
basket_rooza_14 118 250
basket_rooza_15 140 247
basket_rooza_16 125 244
basket_rooza_17 147 240
basket_rooza_18 195 205
basket_rooza_19 186 207
basket_rooza_20 189 212
basket_rooza_21 141 236
basket_rooza_22 129 248
basket_rooza_23 139 234
basket_unicorn_32_00 185 249
basket_unicorn_32_01 183 249
basket_unicorn_32_02 140 252
basket_unicorn_32_03 157 255
basket_unicorn_32_04 169 251
basket_unicorn_32_05 165 250
basket_unicorn_32_06 164 241
basket_unicorn_32_07 210 227
basket_unicorn_32_08 198 227
basket_unicorn_32_09 197 228
basket_unicorn_32_10 209 231
basket_unicorn_32_11 185 232
basket_unicorn_32_12 171 252
basket_unicorn_32_13 159 253
basket_unicorn_32_14 129 256
basket_unicorn_32_15 158 238
basket_unicorn_32_16 156 277
basket_unicorn_32_17 152 262
basket_unicorn_32_18 229 206
basket_unicorn_32_19 232 199
basket_unicorn_32_20 227 206
basket_unicorn_32_21 167 241
basket_unicorn_32_22 172 226
basket_unicorn_32_23 153 242
basket_kyra_00 162 254
basket_kyra_01 159 253
basket_kyra_02 91 258
basket_kyra_03 149 256
basket_kyra_04 151 255
basket_kyra_05 158 255
basket_kyra_06 156 240
basket_kyra_07 186 235
basket_kyra_08 186 236
basket_kyra_09 156 230
basket_kyra_10 157 238
basket_kyra_11 134 241
basket_kyra_12 143 285
basket_kyra_13 141 287
basket_kyra_14 88 292
basket_kyra_15 142 281
basket_kyra_16 140 286
basket_kyra_17 115 296
basket_kyra_18 236 189
basket_kyra_19 208 194
basket_kyra_20 238 185
basket_kyra_21 149 254
basket_kyra_22 133 245
basket_kyra_23 167 238
basket_bob_00 105 238
basket_bob_01 107 238
basket_bob_02 60 239
basket_bob_03 103 239
basket_bob_04 98 235
basket_bob_05 106 239
basket_bob_06 108 229
basket_bob_07 193 225
basket_bob_08 191 220
basket_bob_09 150 216
basket_bob_10 146 221
basket_bob_11 138 218
basket_bob_12 105 258
basket_bob_13 107 258
basket_bob_14 87 260
basket_bob_15 122 260
basket_bob_16 129 256
basket_bob_17 111 254
basket_bob_18 206 197
basket_bob_19 196 190
basket_bob_20 193 192
basket_bob_21 146 237
basket_bob_22 129 239
basket_bob_23 113 244
basket_woman_dark_00 160 271
basket_woman_dark_01 142 271
basket_woman_dark_02 104 271
basket_woman_dark_03 100 269
basket_woman_dark_04 102 269
basket_woman_dark_05 102 270
basket_woman_dark_06 106 243
basket_woman_dark_07 178 239
basket_woman_dark_08 176 234
basket_woman_dark_09 128 222
basket_woman_dark_10 133 224
basket_woman_dark_11 123 233
basket_woman_dark_12 137 276
basket_woman_dark_13 132 278
basket_woman_dark_14 86 282
basket_woman_dark_15 105 280
basket_woman_dark_16 112 278
basket_woman_dark_17 128 266
basket_woman_dark_18 195 206
basket_woman_dark_19 197 201
basket_woman_dark_20 176 207
basket_woman_dark_21 125 242
basket_woman_dark_22 128 224
basket_woman_dark_23 138 239
basket_nova_00 104 259
basket_nova_01 103 259
basket_nova_02 65 261
basket_nova_03 91 262
basket_nova_04 91 263
basket_nova_05 90 262
basket_nova_06 100 246
basket_nova_07 175 237
basket_nova_08 209 241
basket_nova_09 174 215
basket_nova_10 178 220
basket_nova_11 119 225
basket_nova_12 111 275
basket_nova_13 108 273
basket_nova_14 66 275
basket_nova_15 112 281
basket_nova_16 118 288
basket_nova_17 114 283
basket_nova_18 221 193
basket_nova_19 207 193
basket_nova_20 229 197
basket_nova_21 126 228
basket_nova_22 134 239
basket_nova_23 103 248
basket_coach_67_00 177 255
basket_coach_67_01 181 254
basket_coach_67_02 92 257
basket_coach_67_03 124 261
basket_coach_67_04 126 261
basket_coach_67_05 132 254
basket_coach_67_06 129 239
basket_coach_67_07 208 233
basket_coach_67_08 205 233
basket_coach_67_09 179 218
basket_coach_67_10 194 220
basket_coach_67_11 140 241
basket_coach_67_12 171 267
basket_coach_67_13 164 267
basket_coach_67_14 90 276
basket_coach_67_15 167 239
basket_coach_67_16 160 250
basket_coach_67_17 137 280
basket_coach_67_18 220 207
basket_coach_67_19 224 207
basket_coach_67_20 215 214
basket_coach_67_21 159 265
basket_coach_67_22 146 242
basket_coach_67_23 142 244
basket_zephyr_00 192 243
basket_zephyr_01 193 243
basket_zephyr_02 114 247
basket_zephyr_03 177 247
basket_zephyr_04 178 248
basket_zephyr_05 189 251
basket_zephyr_06 185 238
basket_zephyr_07 216 233
basket_zephyr_08 223 226
basket_zephyr_09 184 216
basket_zephyr_10 198 217
basket_zephyr_11 175 248
basket_zephyr_12 176 272
basket_zephyr_13 176 271
basket_zephyr_14 130 275
basket_zephyr_15 166 276
basket_zephyr_16 176 283
basket_zephyr_17 142 291
basket_zephyr_18 213 203
basket_zephyr_19 228 198
basket_zephyr_20 219 209
basket_zephyr_21 183 257
basket_zephyr_22 170 250
basket_zephyr_23 175 246
basket_flare_00 162 245
basket_flare_01 164 242
basket_flare_02 80 246
basket_flare_03 129 248
basket_flare_04 130 248
basket_flare_05 125 245
basket_flare_06 127 235
basket_flare_07 216 233
basket_flare_08 223 228
basket_flare_09 189 223
basket_flare_10 185 212
basket_flare_11 131 230
basket_flare_12 154 264
basket_flare_13 151 263
basket_flare_14 95 268
basket_flare_15 163 264
basket_flare_16 159 258
basket_flare_17 139 251
basket_flare_18 234 180
basket_flare_19 224 176
basket_flare_20 215 173
basket_flare_21 135 265
basket_flare_22 123 256
basket_flare_23 144 252
basket_buddy_23_extra_00 213 314
basket_buddy_23_extra_01 207 313
basket_buddy_23_extra_02 203 316
basket_buddy_23_extra_03 208 330
basket_buddy_23_extra_04 184 332
basket_buddy_23_extra_05 173 335
basket_buddy_23_extra_06 186 331
basket_buddy_23_extra_07 197 332
basket_buddy_23_extra_08 184 331
basket_buddy_23_extra_09 208 315
basket_buddy_23_extra_10 204 316
basket_buddy_23_extra_11 196 318
basket_ace_23_extra_00 228 339
basket_ace_23_extra_01 231 338
basket_ace_23_extra_02 188 346
basket_ace_23_extra_03 207 340
basket_ace_23_extra_04 185 346
basket_ace_23_extra_05 175 351
basket_ace_23_extra_06 206 340
basket_ace_23_extra_07 200 340
basket_ace_23_extra_08 191 349
basket_ace_23_extra_09 205 338
basket_ace_23_extra_10 184 334
basket_ace_23_extra_11 181 335
basket_rooza_extra_00 233 338
basket_rooza_extra_01 225 333
basket_rooza_extra_02 227 338
basket_rooza_extra_03 263 350
basket_rooza_extra_04 257 321
basket_rooza_extra_05 211 321
basket_rooza_extra_06 197 339
basket_rooza_extra_07 198 339
basket_rooza_extra_08 195 351
basket_rooza_extra_09 220 340
basket_rooza_extra_10 194 345
basket_rooza_extra_11 207 349
basket_unicorn_32_extra_00 263 327
basket_unicorn_32_extra_01 235 321
basket_unicorn_32_extra_02 241 325
basket_unicorn_32_extra_03 252 336
basket_unicorn_32_extra_04 219 328
basket_unicorn_32_extra_05 191 344
basket_unicorn_32_extra_06 189 344
basket_unicorn_32_extra_07 199 335
basket_unicorn_32_extra_08 220 356
basket_unicorn_32_extra_09 240 336
basket_unicorn_32_extra_10 228 344
basket_unicorn_32_extra_11 232 343
basket_kyra_extra_00 222 350
basket_kyra_extra_01 214 352
basket_kyra_extra_02 181 358
basket_kyra_extra_03 188 360
basket_kyra_extra_04 191 360
basket_kyra_extra_05 175 360
basket_kyra_extra_06 187 360
basket_kyra_extra_07 188 360
basket_kyra_extra_08 164 360
basket_kyra_extra_09 214 360
basket_kyra_extra_10 202 360
basket_kyra_extra_11 224 360
basket_bob_extra_00 188 308
basket_bob_extra_01 174 306
basket_bob_extra_02 156 301
basket_bob_extra_03 172 335
basket_bob_extra_04 168 332
basket_bob_extra_05 175 330
basket_bob_extra_06 187 336
basket_bob_extra_07 172 334
basket_bob_extra_08 144 327
basket_bob_extra_09 181 317
basket_bob_extra_10 165 320
basket_bob_extra_11 165 319
basket_kyra_original_00 209 225
basket_kyra_original_01 209 225
basket_kyra_original_02 209 225
basket_kyra_original_03 209 225
basket_kyra_original_04 209 225
basket_kyra_original_05 209 225
basket_kyra_original_06 209 202
basket_kyra_original_07 209 202
basket_kyra_original_08 209 202
basket_kyra_original_09 209 202
basket_kyra_original_10 209 202
basket_kyra_original_11 209 202
basket_kyra_original_12 209 235
basket_kyra_original_13 209 235
basket_kyra_original_14 209 235
basket_kyra_original_15 209 235
basket_kyra_original_16 209 235
basket_kyra_original_17 209 235
basket_kyra_original_18 209 212
basket_kyra_original_19 209 212
basket_kyra_original_20 209 212
basket_kyra_original_21 209 212
basket_kyra_original_22 209 212
basket_kyra_original_23 209 212
basket_kyra_original_24 209 195
basket_kyra_original_25 209 195
basket_kyra_original_26 209 195
basket_kyra_original_27 209 195
basket_kyra_original_28 209 195
basket_kyra_original_29 209 195
basket_kyra_original_30 209 185
basket_kyra_original_31 209 185
basket_kyra_original_32 209 185
basket_kyra_original_33 209 185
basket_kyra_original_34 209 185
basket_kyra_original_35 209 185
basket_gaya_ground_00 256 277
basket_gaya_ground_01 256 277
basket_gaya_ground_02 256 277
basket_gaya_ground_03 256 277
basket_gaya_ground_04 256 277
basket_gaya_ground_05 256 277
basket_gaya_ground_06 256 251
basket_gaya_ground_07 256 251
basket_gaya_ground_08 256 251
basket_gaya_ground_09 256 251
basket_gaya_ground_10 256 251
basket_gaya_ground_11 256 251
basket_gaya_ground_12 256 274
basket_gaya_ground_13 256 274
basket_gaya_ground_14 256 274
basket_gaya_ground_15 256 274
basket_gaya_ground_16 256 274
basket_gaya_ground_17 256 274
basket_gaya_ground_18 256 222
basket_gaya_ground_19 256 222
basket_gaya_ground_20 256 222
basket_gaya_ground_21 256 222
basket_gaya_ground_22 256 222
basket_gaya_ground_23 256 222
basket_comet_ground_00 208 333
basket_comet_ground_01 208 333
basket_comet_ground_02 208 333
basket_comet_ground_03 207 333
basket_comet_ground_04 208 333
basket_comet_ground_05 208 333
basket_comet_ground_06 208 301
basket_comet_ground_07 208 301
basket_comet_ground_08 208 301
basket_comet_ground_09 207 301
basket_comet_ground_10 208 301
basket_comet_ground_11 208 301
basket_comet_ground_12 208 328
basket_comet_ground_13 208 328
basket_comet_ground_14 208 328
basket_comet_ground_15 207 328
basket_comet_ground_16 208 328
basket_comet_ground_17 208 328
basket_comet_ground_18 208 299
basket_comet_ground_19 208 299
basket_comet_ground_20 208 299
basket_comet_ground_21 207 299
basket_comet_ground_22 208 299
basket_comet_ground_23 208 299
basket_ace_23_02_left 77 261
basket_ace_23_07_left 170 230
basket_ace_23_08_left 182 229
basket_ace_23_11_left 132 229
basket_ace_23_17_left 122 269
basket_ace_23_18_left 198 202
basket_ace_23_19_left 220 202
basket_ace_23_20_left 215 202
basket_ace_23_23_left 153 246
basket_ace_23_diag_back_idle 184 353
basket_ace_23_diag_back_left_idle 176 353
basket_ace_23_diag_back_left_low 226 327
basket_ace_23_diag_back_left_release 204 373
basket_ace_23_diag_back_left_run1 196 330
basket_ace_23_diag_back_left_run2 194 332
basket_ace_23_diag_back_left_set 208 385
basket_ace_23_diag_back_low 232 327
basket_ace_23_diag_back_release 208 372
basket_ace_23_diag_back_run1 206 331
basket_ace_23_diag_back_run2 178 331
basket_ace_23_diag_back_set 226 385
basket_ace_23_diag_front_idle 170 353
basket_ace_23_diag_front_left_idle 166 354
basket_ace_23_diag_front_left_low 194 356
basket_ace_23_diag_front_left_release 170 386
basket_ace_23_diag_front_left_run1 224 322
basket_ace_23_diag_front_left_run2 242 318
basket_ace_23_diag_front_left_set 174 394
basket_ace_23_diag_front_low 202 354
basket_ace_23_diag_front_release 174 385
basket_ace_23_diag_front_run1 224 322
basket_ace_23_diag_front_run2 244 317
basket_ace_23_diag_front_set 188 391
basket_ace_23_extra_02_left 188 346
basket_ace_23_extra_05_left 175 351
basket_ace_23_extra_08_left 191 349
basket_ace_23_form_back_set 186 346
basket_ace_23_form_front_set 202 350
basket_ace_23_form_side_set 168 408
basket_ace_23_form_side_set_left 168 408
basket_bob_diag_back_idle 134 299
basket_bob_diag_back_low 156 238
basket_bob_diag_back_release 174 334
basket_bob_diag_back_run1 214 261
basket_bob_diag_back_run2 178 261
basket_bob_diag_back_set 178 341
basket_bob_diag_front_idle 120 299
basket_bob_diag_front_low 144 270
basket_bob_diag_front_release 146 333
basket_bob_diag_front_run1 232 268
basket_bob_diag_front_run2 224 257
basket_bob_diag_front_set 152 301
basket_bob_form_back_set 128 306
basket_bob_form_front_set 122 312
basket_bob_form_side_set 138 349
basket_buddy_23_02_left 180 248
basket_buddy_23_07_left 199 224
basket_buddy_23_08_left 197 223
basket_buddy_23_11_left 146 231
basket_buddy_23_17_left 159 252
basket_buddy_23_18_left 213 203
basket_buddy_23_19_left 233 201
basket_buddy_23_20_left 244 199
basket_buddy_23_23_left 171 235
basket_buddy_23_diag_back_idle 210 340
basket_buddy_23_diag_back_left_idle 194 341
basket_buddy_23_diag_back_left_low 222 308
basket_buddy_23_diag_back_left_release 240 342
basket_buddy_23_diag_back_left_run1 280 327
basket_buddy_23_diag_back_left_run2 278 321
basket_buddy_23_diag_back_left_set 216 349
basket_buddy_23_diag_back_low 210 308
basket_buddy_23_diag_back_release 244 341
basket_buddy_23_diag_back_run1 260 325
basket_buddy_23_diag_back_run2 274 320
basket_buddy_23_diag_back_set 218 348
basket_buddy_23_diag_front_idle 218 340
basket_buddy_23_diag_front_left_idle 222 341
basket_buddy_23_diag_front_left_low 230 340
basket_buddy_23_diag_front_left_release 210 339
basket_buddy_23_diag_front_left_run1 238 319
basket_buddy_23_diag_front_left_run2 262 317
basket_buddy_23_diag_front_left_set 198 336
basket_buddy_23_diag_front_low 234 340
basket_buddy_23_diag_front_release 214 339
basket_buddy_23_diag_front_run1 230 318
basket_buddy_23_diag_front_run2 262 317
basket_buddy_23_diag_front_set 200 336
basket_buddy_23_extra_05_left 173 335
basket_buddy_23_extra_08_left 184 331
basket_buddy_23_form_back_set 200 361
basket_buddy_23_form_front_set 218 416
basket_buddy_23_form_side_set 258 369
basket_buddy_23_form_side_set_left 258 369
basket_coach_67_02_left 92 257
basket_coach_67_07_left 208 233
basket_coach_67_08_left 205 233
basket_coach_67_17_left 137 280
basket_coach_67_diag_back_idle 184 335
basket_coach_67_diag_back_left_idle 180 336
basket_coach_67_diag_back_left_low 216 320
basket_coach_67_diag_back_left_release 204 332
basket_coach_67_diag_back_left_run1 238 285
basket_coach_67_diag_back_left_run2 154 285
basket_coach_67_diag_back_left_set 218 334
basket_coach_67_diag_back_low 220 319
basket_coach_67_diag_back_release 208 332
basket_coach_67_diag_back_run1 252 284
basket_coach_67_diag_back_run2 154 284
basket_coach_67_diag_back_set 212 333
basket_coach_67_diag_front_idle 156 337
basket_coach_67_diag_front_left_idle 152 338
basket_coach_67_diag_front_left_low 192 313
basket_coach_67_diag_front_left_release 190 339
basket_coach_67_diag_front_left_run1 252 293
basket_coach_67_diag_front_left_run2 252 295
basket_coach_67_diag_front_left_set 178 335
basket_coach_67_diag_front_low 182 312
basket_coach_67_diag_front_release 182 338
basket_coach_67_diag_front_run1 254 292
basket_coach_67_diag_front_run2 260 294
basket_coach_67_diag_front_set 162 335
basket_coach_67_form_back_set 196 374
basket_coach_67_form_front_set 186 379
basket_coach_67_form_side_set 206 350
basket_coach_67_form_side_set_left 206 350
basket_flare_diag_back_idle 174 339
basket_flare_diag_back_low 224 333
basket_flare_diag_back_release 212 374
basket_flare_diag_back_run1 198 317
basket_flare_diag_back_run2 182 320
basket_flare_diag_back_set 192 344
basket_flare_diag_front_idle 120 328
basket_flare_diag_front_low 222 293
basket_flare_diag_front_release 152 385
basket_flare_diag_front_run1 298 279
basket_flare_diag_front_run2 284 273
basket_flare_diag_front_set 172 393
basket_flare_form_back_set 182 329
basket_flare_form_front_set 220 361
basket_flare_form_side_set 212 367
basket_kyra_diag_back_dribble 214 278
basket_kyra_diag_back_idle 150 341
basket_kyra_diag_back_low 182 317
basket_kyra_diag_back_release 160 349
basket_kyra_diag_back_run1 184 330
basket_kyra_diag_back_run2 188 333
basket_kyra_diag_back_set 142 344
basket_kyra_diag_front_dribble 256 297
basket_kyra_diag_front_idle 156 341
basket_kyra_diag_front_low 184 328
basket_kyra_diag_front_release 150 383
basket_kyra_diag_front_run1 178 331
basket_kyra_diag_front_run2 178 332
basket_kyra_diag_front_set 168 389
basket_kyra_form_back_set 178 353
basket_kyra_form_front_set 202 375
basket_kyra_form_side_set 124 348
basket_kyra_original_diag_back_idle 142 341
basket_kyra_original_diag_back_low 180 306
basket_kyra_original_diag_back_release 146 345
basket_kyra_original_diag_back_run1 182 333
basket_kyra_original_diag_back_run2 156 334
basket_kyra_original_diag_back_set 154 347
basket_kyra_original_diag_front_idle 142 342
basket_kyra_original_diag_front_low 160 289
basket_kyra_original_diag_front_release 150 390
basket_kyra_original_diag_front_run1 178 329
basket_kyra_original_diag_front_run2 170 331
basket_kyra_original_diag_front_set 152 405
basket_kyra_original_form_back_set 176 356
basket_kyra_original_form_front_set 190 367
basket_kyra_original_form_side_set 126 349
basket_nova_diag_back_idle 120 333
basket_nova_diag_back_low 208 317
basket_nova_diag_back_release 188 342
basket_nova_diag_back_run1 218 316
basket_nova_diag_back_run2 170 336
basket_nova_diag_back_set 156 332
basket_nova_diag_front_idle 124 339
basket_nova_diag_front_low 166 330
basket_nova_diag_front_release 138 349
basket_nova_diag_front_run1 224 320
basket_nova_diag_front_run2 154 326
basket_nova_diag_front_set 112 350
basket_nova_form_back_set 88 334
basket_nova_form_front_set 126 345
basket_nova_form_side_set 178 361
basket_rooza_02_left 134 247
basket_rooza_07_left 184 236
basket_rooza_08_left 193 236
basket_rooza_11_left 161 234
basket_rooza_17_left 147 240
basket_rooza_18_left 195 205
basket_rooza_20_left 189 212
basket_rooza_23_left 139 234
basket_rooza_diag_back_idle 192 340
basket_rooza_diag_back_left_idle 192 340
basket_rooza_diag_back_left_low 214 333
basket_rooza_diag_back_left_release 200 343
basket_rooza_diag_back_left_run1 220 337
basket_rooza_diag_back_left_run2 216 344
basket_rooza_diag_back_left_set 202 340
basket_rooza_diag_back_low 214 333
basket_rooza_diag_back_release 200 343
basket_rooza_diag_back_run1 220 337
basket_rooza_diag_back_run2 216 344
basket_rooza_diag_back_set 202 340
basket_rooza_diag_front_idle 224 289
basket_rooza_diag_front_left_idle 224 289
basket_rooza_diag_front_left_low 226 287
basket_rooza_diag_front_left_release 218 287
basket_rooza_diag_front_left_run1 256 288
basket_rooza_diag_front_left_run2 258 290
basket_rooza_diag_front_left_set 194 287
basket_rooza_diag_front_low 226 287
basket_rooza_diag_front_release 224 285
basket_rooza_diag_front_run1 252 285
basket_rooza_diag_front_run2 256 286
basket_rooza_diag_front_set 180 286
basket_rooza_extra_02_left 227 338
basket_rooza_extra_05_left 211 321
basket_rooza_extra_08_left 195 351
basket_rooza_form_back_set 176 360
basket_rooza_form_front_set 194 362
basket_rooza_form_side_set 214 353
basket_rooza_form_side_set_left 214 353
basket_unicorn_32_02_left 140 252
basket_unicorn_32_07_left 210 227
basket_unicorn_32_08_left 198 227
basket_unicorn_32_11_left 185 232
basket_unicorn_32_17_left 152 262
basket_unicorn_32_19_left 232 199
basket_unicorn_32_20_left 227 206
basket_unicorn_32_23_left 153 242
basket_unicorn_32_diag_back_idle 226 357
basket_unicorn_32_diag_back_left_idle 226 357
basket_unicorn_32_diag_back_left_low 212 301
basket_unicorn_32_diag_back_left_release 252 360
basket_unicorn_32_diag_back_left_run1 256 320
basket_unicorn_32_diag_back_left_run2 294 320
basket_unicorn_32_diag_back_left_set 184 366
basket_unicorn_32_diag_back_low 212 301
basket_unicorn_32_diag_back_release 252 360
basket_unicorn_32_diag_back_run1 256 320
basket_unicorn_32_diag_back_run2 294 320
basket_unicorn_32_diag_back_set 184 366
basket_unicorn_32_diag_front_idle 238 345
basket_unicorn_32_diag_front_left_idle 238 345
basket_unicorn_32_diag_front_left_low 222 314
basket_unicorn_32_diag_front_left_release 226 360
basket_unicorn_32_diag_front_left_run1 222 337
basket_unicorn_32_diag_front_left_run2 236 342
basket_unicorn_32_diag_front_left_set 246 401
basket_unicorn_32_diag_front_low 222 314
basket_unicorn_32_diag_front_release 228 360
basket_unicorn_32_diag_front_run1 224 337
basket_unicorn_32_diag_front_run2 236 342
basket_unicorn_32_diag_front_set 246 401
basket_unicorn_32_extra_02_left 241 325
basket_unicorn_32_extra_05_left 191 344
basket_unicorn_32_extra_08_left 220 356
basket_unicorn_32_form_back_set 218 374
basket_unicorn_32_form_front_set 272 391
basket_unicorn_32_form_side_set 200 374
basket_unicorn_32_form_side_set_left 200 374
basket_woman_dark_diag_back_idle 136 339
basket_woman_dark_diag_back_low 190 312
basket_woman_dark_diag_back_release 162 339
basket_woman_dark_diag_back_run1 294 321
basket_woman_dark_diag_back_run2 266 334
basket_woman_dark_diag_back_set 170 336
basket_woman_dark_diag_front_idle 134 327
basket_woman_dark_diag_front_low 124 306
basket_woman_dark_diag_front_release 142 339
basket_woman_dark_diag_front_run1 286 314
basket_woman_dark_diag_front_run2 298 312
basket_woman_dark_diag_front_set 138 332
basket_woman_dark_form_back_set 142 348
basket_woman_dark_form_front_set 152 384
basket_woman_dark_form_side_set 182 383
basket_zephyr_diag_back_dribble 204 298
basket_zephyr_diag_back_idle 130 342
basket_zephyr_diag_back_low 196 306
basket_zephyr_diag_back_release 162 351
basket_zephyr_diag_back_run1 190 332
basket_zephyr_diag_back_run2 160 340
basket_zephyr_diag_back_set 166 391
basket_zephyr_diag_front_dribble 186 334
basket_zephyr_diag_front_idle 156 343
basket_zephyr_diag_front_low 176 329
basket_zephyr_diag_front_release 144 379
basket_zephyr_diag_front_run1 168 325
basket_zephyr_diag_front_run2 186 321
basket_zephyr_diag_front_set 164 390
basket_zephyr_form_back_set 114 373
basket_zephyr_form_front_set 142 366
basket_zephyr_form_side_set 130 366
coach_67_block_side_left 289 505
coach_67_dunk_side_reverse_gather_left 287 505
coach_67_dunk_side_statue_left 333 522
coach_67_dunk_side_two_hand_gather_left 291 491
coach_67_dunk_side_two_hand_hang_left 303 488
coach_67_rebound_side_left 226 519
coach_67_shot_side_low_left 240 482
coach_67_shot_side_mid_left 274 493
coach_67_steal_back_left 365 465
coach_67_steal_front_left 324 351
coach_67_steal_side_left 413 367
basket_kyra_wings_block_front 646 417
basket_kyra_wings_block_back 640 427
basket_kyra_wings_block_side 459 522
basket_kyra_wings_rebound_front 750 430
basket_kyra_wings_rebound_back 605 406
basket_kyra_wings_rebound_side 441 546
basket_kyra_wings_dunk_front 597 407
basket_kyra_wings_dunk_back 657 451
basket_kyra_wings_dunk_side 482 516
basket_kyra_wings_release_front 598 431
basket_kyra_wings_release_back 690 442
basket_kyra_wings_release_side 445 475
basket_kyra_wings_set_front 711 471
basket_kyra_wings_set_side 456 512
basket_kyra_wings_set_back 759 477
basket_kyra_wings_dset_front 711 469
basket_kyra_wings_dset_back 773 484
basket_kyra_wings_drel_front 731 509
basket_kyra_wings_drel_back 704 487
basket_zephyr_wings_release_front 625 410
basket_zephyr_wings_release_side 389 428
basket_zephyr_wings_release_back 569 405
basket_zephyr_wings_set_front 670 442
basket_zephyr_wings_set_side 410 501
basket_zephyr_wings_set_back 607 407
basket_zephyr_wings_dset_front 761 484
basket_zephyr_wings_dset_back 695 454
basket_zephyr_wings_drel_front 631 489
basket_zephyr_wings_drel_back 527 405
basket_ace_23_highblock_back 313 496
basket_ace_23_highblock_front 306 464
basket_ace_23_highblock_side 274 450
basket_ace_23_highblock_side_left 274 450
basket_bob_highblock_back 297 512
basket_bob_highblock_front 313 486
basket_bob_highblock_side 260 484
basket_buddy_23_highblock_back 333 514
basket_buddy_23_highblock_front 367 517
basket_buddy_23_highblock_side 260 485
basket_buddy_23_highblock_side_left 260 485
basket_kyra_highblock_back 318 529
basket_kyra_highblock_front 275 490
basket_kyra_highblock_side 235 449
basket_kyra_original_highblock_back 245 416
basket_kyra_original_highblock_front 263 379
basket_kyra_original_highblock_side 191 400
basket_kyra_wings_highblock_back 664 483
basket_kyra_wings_highblock_front 687 502
basket_kyra_wings_highblock_side 489 526
basket_rooza_highblock_back 355 546
basket_rooza_highblock_front 347 559
basket_rooza_highblock_side 303 446
basket_rooza_highblock_side_left 303 446
basket_unicorn_32_highblock_back 341 544
basket_unicorn_32_highblock_front 372 499
basket_unicorn_32_highblock_side 282 447
basket_unicorn_32_highblock_side_left 282 447
"""
