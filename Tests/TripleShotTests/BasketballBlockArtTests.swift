import XCTest
@testable import MinikTripleShot

// Port of the Android unit test view/BasketballBlockArtTest.kt (Android 35474fa; new in 270341b, the deciding-point cases
// in 521cb6c): the same cases and numbers.
// iOS differences, all in how the test reads the pictures, none in what it checks:
// - A drawable id is its Android resource name (R.drawable.x is a String), so `name(resId)` is the id itself and
//   "R.drawable has a field with this name" is `AResources.drawableExists`.
// - Kotlin reads each picture's width and height from its WebP header in app/src/main/res/drawable-nodpi. The iOS bundle
//   has the same synced files and their pixel sizes in TripleShot/Res/drawable-sizes.json (AResources.drawablePixelSize;
//   VisualsTests.testEveryReferencedDrawableIsADrawableNodpiImage checks that table against every file's real pixels with
//   ImageIO), so `size` reads the table and fails for a picture that has no file.
// - `assertSame` on the set is `XCTAssertEqual` (CharacterSpriteSet is a value type here); Kotlin's `Pair`s are tuples;
//   `kotlin.math.sqrt` on Float is `ksqrt`; `String.format` is AFormat.format with the US locale; Float maths in the Kotlin
//   operation order.

/** The block pictures with one hand higher (owner 2026-12-05, view/BasketballBlockArt, game/SpriteSet.ONE_HAND_HIGHER_BLOCKS). */
final class BasketballBlockArtTests: XCTestCase {

    private let BLOCKER_LIFT_M: Float = 0.8
    private let REACH_M: Float = 0.45

    /** The characters that blocked with both arms straight up side by side. */
    private let remade = ["unicorn_32", "ace_23", "buddy_23", "rooza", "bob", "kyra_original", "kyra"]

    /** The characters whose own block pictures already reach up with one arm higher. */
    private let ownBlocks = ["woman_dark", "nova", "coach_67", "zephyr", "flare"]

    /** Side pictures with a number or a word on them (view/BasketballLeftArt). */
    private let writingOnTheSide = ["unicorn_32", "ace_23", "buddy_23", "rooza"]

    /// iOS only: BasketballBlockArt.apply keeps the first set it finishes for a character (Kotlin `finished`), and the iOS
    /// catalog is composed once for every character (TripleShotCharacterVisualCatalog). Compose it before these tests call
    /// apply with their own sets, so the app's sets (with the three-quarter views) are the ones kept, whatever order the
    /// test classes run in.
    override func setUp() {
        super.setUp()
        XCTAssertNotNil(TripleShotCharacterVisualCatalog.find(characterId: "bob"))
    }

    /** The character's pictures before this file, as TripleShotCharacterVisualCatalog.find builds them. */
    private func base(_ id: String) -> CharacterSpriteSet {
        return id == "kyra_original" ? BasketballFeedbackArt.kyra
            : BasketballFeedbackArt.folded(old: BasketballSpriteCompletion.find(id: id)!)
    }

    private func newBlock(_ id: String) -> CharacterDirectionalActionSprites {
        return BasketballBlockArt.apply(characterId: id, set: base(id), enabled: true)!.block!
    }

    private func views(_ a: CharacterDirectionalActionSprites) -> [(first: String, second: CharacterSpriteFrame)] {
        return [(first: "front", second: a.front), (first: "back", second: a.back), (first: "side", second: a.side)]
    }

    /** Kotlin looks the name up in R.drawable's fields; here the id is the name. */
    private func name(_ resId: ADrawableRes) -> String {
        XCTAssertTrue(AResources.drawableExists(resId), "no drawable \(resId)")
        return resId
    }

    /** Width and height of a picture in pixels (drawable-sizes.json, checked against the files by VisualsTests). */
    private func size(_ resId: ADrawableRes) -> (first: Int, second: Int) {
        let s = AResources.drawablePixelSize(name(resId))
        XCTAssertTrue(s.width > 0 && s.height > 0, "no file for \(resId)")
        return (first: s.width, second: s.height)
    }

    func testEveryCharacterBlocksWithOneHandHigherInEveryView() {
        for id in remade {
            let old = base(id).block!
            let new = newBlock(id)
            for (view, frame) in views(new) {
                XCTAssertTrue(name(frame.resId).hasSuffix("_highblock_\(view)"), "\(id) \(view): \(name(frame.resId))")
            }
            for (view, frame) in views(old) {
                let n = name(frame.resId)
                XCTAssertTrue(n.contains("_extra_0") || n.contains("kyra_original_2"), "\(id) \(view) was a both-arms-up picture")
            }
        }
        for id in ownBlocks {
            XCTAssertNil(BasketballBlockArt.block(characterId: id), id)
            for view in ["front", "back", "side"] {
                XCTAssertTrue(AResources.drawableExists("\(id)_block_\(view)"), "\(id)_block_\(view)")
            }
        }
    }

    func testTheSwitchBringsTheOldPicturesBack() {
        for id in remade {
            let set = base(id)
            XCTAssertEqual(set, BasketballBlockArt.apply(characterId: id, set: set, enabled: false), id)
        }
        for id in ownBlocks { XCTAssertNil(BasketballBlockArt.apply(characterId: id, set: nil, enabled: true)) }
    }

    func testFramesMatchTheirPictureFiles() {
        var frames: [CharacterSpriteFrame] = remade.flatMap { views(newBlock($0)).map { v in v.second } }
        for view in ["front", "back", "side"] {
            let b = newBlock("kyra")
            let f: CharacterSpriteFrame
            switch view {
            case "front": f = b.front
            case "back": f = b.back
            default: f = b.side
            }
            frames.append(BasketballBlockArt.spreadWings(resId: f.resId)!)
        }
        for f in frames {
            let (w, h) = size(f.resId)
            let n = name(f.resId)
            XCTAssertTrue((0...Float(w)).contains(f.ballSourceX!) && (0...Float(h)).contains(f.ballSourceY!), n)
            XCTAssertTrue((Float(0.2)...Float(0.8)).contains(f.anchorX01), n)
            // The feet at the bottom of the picture, like the old block pictures.
            XCTAssertTrue((Float(0.97)...Float(1)).contains(f.anchorY01), "\(n) anchorY01=\(f.anchorY01)")
            XCTAssertNotNil(f.targetHeightDp, n)
        }
    }

    func testTheBodyIsDrawnAsBigAsInTheOldBlockPicture() {
        for id in remade {
            let old = base(id).block!
            let new = newBlock(id)
            for (view, o) in views(old) {
                let n = views(new).first(where: { $0.first == view })!.second
                let (oldRes, scale) = BasketballBlockArt.madeFrom[n.resId]!
                XCTAssertEqual(name(o.resId), name(oldRes), "\(id) \(view) made from")
                // dp per pixel of the old picture: the same body, the same drawn size (round 4 sizes of 2026-12-04).
                let newDpPerOldPx = n.targetHeightDp! / Float(size(n.resId).second) * scale
                let oldDpPerOldPx = o.targetHeightDp! / Float(size(o.resId).second)
                XCTAssertEqual(1, newDpPerOldPx / oldDpPerOldPx, accuracy: 0.01, "\(id) \(view)")
            }
        }
    }

    func testTheBallPointIsTheHighHand() {
        for id in remade {
            for (view, f) in views(newBlock(id)) {
                let (w, h) = size(f.resId)
                // The high hand is at the top of the picture ...
                XCTAssertTrue(f.ballSourceY! / Float(h) < 0.10, "\(id) \(view)")
                // ... on the picture's right of the feet: the raised arm in the front and back views, toward the shooter
                // in the side view (side pictures face right and are mirrored for the left).
                XCTAssertTrue(f.ballSourceX! / Float(w) > f.anchorX01, "\(id) \(view)")
            }
        }
    }

    func testSidePicturesWithWritingHaveDrawnLeftCopies() {
        for id in remade {
            let side = newBlock(id).side
            let left = BasketballLeftArt.instead(frame: side, flipped: true)
            if !writingOnTheSide.contains(id) { XCTAssertNil(left, id); continue }
            XCTAssertNotNil(left, id)
            guard let left = left else { continue }
            XCTAssertEqual(name(side.resId) + "_left", name(left.resId))
            XCTAssertEqual(size(side.resId).first, size(left.resId).first, id)
            XCTAssertEqual(size(side.resId).second, size(left.resId).second, id)
            XCTAssertEqual(1 - side.anchorX01, left.anchorX01, accuracy: 1e-4)
            XCTAssertEqual(Float(size(side.resId).first) - side.ballSourceX!, left.ballSourceX!, accuracy: 0.01)
            XCTAssertEqual(side.targetHeightDp, left.targetHeightDp)
        }
    }

    /**
     * The ball point the world renderer finds for [frame] (TripleShotPremiumRenderer.sprite and socket, a block picture):
     * metres to the screen's right of the feet, up, and toward the camera; [size] gives a picture's pixels. A mirrored
     * picture with writing is drawn from its left-side file (BasketballLeftArt). Front and back block pictures are never
     * mirrored (game/BlockFacing; 1-on-1 mirrors only the side view).
     */
    private func point(_ id: String, _ frame: CharacterSpriteFrame, _ mirrored: Bool, _ inFront: Bool,
                       _ size: (ADrawableRes) -> (first: Int, second: Int)) -> [Float] {
        let left = BasketballLeftArt.instead(frame: frame, flipped: mirrored != TripleShotHandSockets.drawnFacingLeft(resId: frame.resId))
        let f = left ?? frame
        let (w, h) = size(f.resId)
        let height = PlayerSize.pictureHeightM(heightDp: f.targetHeightDp!) * PlayerSize.characterScale(characterId: id)
        let width = height * Float(w) / Float(h)
        var x = (f.ballSourceX! / Float(w) - f.anchorX01) * width
        var y = (f.anchorY01 - f.ballSourceY! / Float(h)) * height
        if let it = TripleShotHandSockets.shotBall(resId: f.resId) { x = (it[0] - f.anchorX01) * width; y = (f.anchorY01 - it[1]) * height }
        if mirrored != (left != nil || TripleShotHandSockets.drawnFacingLeft(resId: f.resId)) { x = -x }
        return [x, y, inFront ? Float(0.2) : Float(-0.2)]
    }

    /** The old picture's region size, as the renderer takes it for the deciding point. */
    private func oldRegionSize(_ r: ADrawableRes) -> (first: Int, second: Int) {
        let region = BasketballBlockArt.oldRegion(resId: r)!
        return (first: region.sourceWidth, second: region.sourceHeight)
    }

    /** Every way a 1-on-1 player shows a block picture: (view, mirrored). */
    private let shownBlocks: [(first: String, second: Bool)] =
        [(first: "front", second: false), (first: "back", second: false), (first: "side", second: false), (first: "side", second: true)]

    private func pick(_ a: CharacterDirectionalActionSprites, _ view: String) -> CharacterSpriteFrame {
        switch view {
        case "front": return a.front
        case "back": return a.back
        default: return a.side
        }
    }

    /** Gaya's block pictures are drawn with her wings spread (BasketballSpreadWings), with [wings] on. */
    private func drawn(_ id: String, _ frame: CharacterSpriteFrame, _ wings: Bool, new: Bool) -> CharacterSpriteFrame {
        if id != "kyra" || !wings { return frame }
        return new ? BasketballBlockArt.spreadWings(resId: frame.resId)! : BasketballSpreadWings.spreadOf(frame: frame)
    }

    func testBlocksAreDecidedAsWithTheOldPictures() {
        // Lead 2026-12-05: "1-on-1 block odds must not change. The owner asked only for the look." With the switch on, the
        // block is decided at the point the old picture gave (same picture numbers, same size): exactly the old point.
        var checked = 0
        for id in remade { for wings in [true, false] { for (view, mirrored) in shownBlocks {
            let old = drawn(id, pick(base(id).block!, view), wings, new: false)
            let new = drawn(id, pick(newBlock(id), view), wings, new: true)
            let decided = BasketballBlockArt.decidedBy(frame: new)
            XCTAssertEqual(old, decided, "\(id) \(view) wings=\(wings)")
            guard let decidedFrame = decided else { continue }
            let left = BasketballLeftArt.instead(frame: decidedFrame, flipped: mirrored)
            for res in [decidedFrame.resId, left?.resId].compactMap({ $0 }) {
                let region = BasketballBlockArt.oldRegion(resId: res)
                XCTAssertNotNil(region, name(res))
                guard let region = region else { continue }
                XCTAssertEqual(size(res).first, region.sourceWidth, name(res))
                XCTAssertEqual(size(res).second, region.sourceHeight, name(res))
            }
            let inFront = view != "back"
            let before = point(id, old, mirrored, inFront, size)
            let after = point(id, decidedFrame, mirrored, inFront, oldRegionSize)
            XCTAssertEqual(before, after, "\(id) \(view) mirrored=\(mirrored) wings=\(wings)")
            checked += 1
        } } }
        XCTAssertEqual(7 * 2 * 4, checked)
        // Old pictures and other characters' pictures are decided where they are drawn.
        for id in remade {
            for view in ["front", "back", "side"] { XCTAssertNil(BasketballBlockArt.decidedBy(frame: pick(base(id).block!, view))) }
        }
        for id in ownBlocks {
            for view in ["front", "back", "side"] {
                guard let own = BasketballSpriteCompletion.find(id: id)?.block else { continue }
                XCTAssertNil(BasketballBlockArt.decidedBy(frame: pick(own, view)), id)
            }
        }
    }

    /**
     * How often a 1-on-1 block meets the ball: a fixed set of shots past a blocker at the top of his jump (the blocker
     * [BLOCKER_LIFT_M] up, the shooter 0.9 to 1.8 m in front of him, the ball let go 3.0 or 3.6 m up, three arcs, 0.8 m to
     * either side of him in 0.1 m steps, toward a rim 4.5 m behind him), each blocked when the ball's centre passes
     * within [REACH_M] of the deciding point (TripleShotCourtView.applyOneOnOneBotBlockToHumanShot). The shots blocked
     * with the old pictures and with the new ones (switch on) are the same shots; with the high hand deciding (095ca1f)
     * they were not.
     */
    func testTheSameShotsAreBlocked() {
        var report = ""
        var changedBefore = 0
        for id in remade {
            var shots = 0; var blockedOld = 0; var blockedHighHand = 0; var blockedNow = 0; var differentHighHand = 0
            for (view, mirrored) in shownBlocks {
                let old = drawn(id, pick(base(id).block!, view), SpriteSet.SPREAD_WINGS_IN_AIR, new: false)
                let new = drawn(id, pick(newBlock(id), view), SpriteSet.SPREAD_WINGS_IN_AIR, new: true)
                let inFront = view != "back"
                let oldPoint = point(id, old, mirrored, inFront, size)
                let highHand = point(id, new, mirrored, inFront, size)
                let nowPoint = point(id, BasketballBlockArt.decidedBy(frame: new)!, mirrored, inFront, oldRegionSize)
                // The shooter's side: toward the camera for the front picture, away for the back, the side picture's facing.
                let toShooter: [Float]
                switch view {
                case "front": toShooter = [0, 0, 1]
                case "back": toShooter = [0, 0, -1]
                default: toShooter = [mirrored ? -1 : 1, 0, 0]
                }
                let across: [Float] = [toShooter[2], 0, -toShooter[0]]
                for gap in [Float(0.9), 1.2, 1.5, 1.8] { for release in [Float(3.0), 3.6] { for arc in [Float(1.2), 1.8, 2.4] {
                    for k in -8...8 {
                        let side = Float(k) * Float(0.1)
                        var start: [Float] = (0..<3).map { toShooter[$0] * gap + across[$0] * side }
                        start[1] = release
                        var rim: [Float] = (0..<3).map { -toShooter[$0] * Float(4.5) }
                        rim[1] = 3.35
                        func blocked(_ hand: [Float]) -> Bool {
                            let h: [Float] = [hand[0], hand[1] + BLOCKER_LIFT_M, hand[2]]
                            var t: Float = 0
                            while t <= 1 {
                                var b: [Float] = (0..<3).map { start[$0] + (rim[$0] - start[$0]) * t }
                                b[1] += 4 * arc * t * (1 - t)
                                let d = ksqrt((b[0] - h[0]) * (b[0] - h[0]) + (b[1] - h[1]) * (b[1] - h[1]) + (b[2] - h[2]) * (b[2] - h[2]))
                                if d <= REACH_M { return true }
                                t += 0.002
                            }
                            return false
                        }
                        let o = blocked(oldPoint); let hh = blocked(highHand); let n = blocked(nowPoint)
                        shots += 1
                        if o { blockedOld += 1 }
                        if hh { blockedHighHand += 1 }
                        if n { blockedNow += 1 }
                        if hh != o { differentHighHand += 1 }
                        XCTAssertEqual(o, n, "\(id) \(view) mirrored=\(mirrored) gap=\(gap) release=\(release) arc=\(arc) side=\(side)")
                    }
                } } }
            }
            changedBefore += differentHighHand
            report += AFormat.format(ALocale.US,
                "%-13s shots=%d blocked: old pictures %d (%.1f%%), high hand deciding %d (%.1f%%, %d shots decided differently), now %d (%.1f%%)\n",
                id, shots, blockedOld, Float(100) * Float(blockedOld) / Float(shots), blockedHighHand,
                Float(100) * Float(blockedHighHand) / Float(shots), differentHighHand, blockedNow,
                Float(100) * Float(blockedNow) / Float(shots))
        }
        print(report)
        // The test can tell: deciding at the drawn high hand changed which shots were blocked.
        XCTAssertTrue(changedBefore > 0, report)
    }

    func testGayaKeepsHerWings() {
        for (view, f) in views(newBlock("kyra")) {
            let spread = BasketballBlockArt.spreadWings(resId: f.resId)
            XCTAssertNotNil(spread, view)
            guard let spread = spread else { continue }
            XCTAssertEqual("basket_kyra_wings_highblock_\(view)", name(spread.resId))
            XCTAssertNotEqual(f.resId, spread.resId)
        }
        for id in remade where id != "kyra" {
            for (_, f) in views(newBlock(id)) { XCTAssertNil(BasketballBlockArt.spreadWings(resId: f.resId)) }
        }
    }
}
