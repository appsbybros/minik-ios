import XCTest
@testable import MinikTripleShot

// Port of the Android unit test view/BasketballBlockArtTest.kt (Android 890dd28; new in 270341b): the same cases and
// numbers. 890dd28 removed the deciding-point cases of 521cb6c (blocksAreDecidedAsWithTheOldPictures,
// theSameShotsAreBlocked and their helpers): a 1-on-1 block is decided by game/BlockHand (BlockHandTests).
// iOS differences, all in how the test reads the pictures, none in what it checks:
// - A drawable id is its Android resource name (R.drawable.x is a String), so `name(resId)` is the id itself and
//   "R.drawable has a field with this name" is `AResources.drawableExists`.
// - Kotlin reads each picture's width and height from its WebP header in app/src/main/res/drawable-nodpi. The iOS bundle
//   has the same synced files and their pixel sizes in TripleShot/Res/drawable-sizes.json (AResources.drawablePixelSize;
//   VisualsTests.testEveryReferencedDrawableIsADrawableNodpiImage checks that table against every file's real pixels with
//   ImageIO), so `size` reads the table and fails for a picture that has no file.
// - `assertSame` on the set is `XCTAssertEqual` (CharacterSpriteSet is a value type here); Kotlin's `Pair`s are tuples.

/** The block pictures with one hand higher (owner 2026-12-05, view/BasketballBlockArt, game/SpriteSet.ONE_HAND_HIGHER_BLOCKS). */
final class BasketballBlockArtTests: XCTestCase {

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
