import XCTest
@testable import MinikTripleShot

// Port of the Android unit test view/ShotGripPicturesTest.kt (Android 01d5c69, new in 90c1a97; 01d5c69 (eaae06b) adds
// mayaHoldsTheFrontMidBallAboveHerForehead): the same cases, numbers and tolerances. iOS differences, all in how the
// test reads the pictures, none in what it checks:
// - A drawable id is its Android resource name (R.drawable.x is a String), so Kotlin's `names[resId]` is the id itself,
//   and the drawn-left copy "<name>_left" of a picture is the one R.drawable has (`AResources.drawableExists`).
// - Kotlin reads each picture's width and height from its WebP header in app/src/main/res/drawable-nodpi. The iOS bundle
//   has the same synced files and their pixel sizes in TripleShot/Res/drawable-sizes.json (AResources.drawablePixelSize;
//   VisualsTests.testEveryReferencedDrawableIsADrawableNodpiImage checks that table against every file's real pixels with
//   ImageIO), so `size` reads the table and fails for a picture that has no file.
// - Kotlin `f.copy(resId = it, ballForegroundRect01 = null)` is a mutated copy of the frame (a value type here);
//   `x in a..b` on Float is `a <= x && x <= b`; `"%.2f".format(d)` is String(format:); kotlin.math hypot on Float is
//   `khypot`; an Int times or over a Float converts the Int first.

/**
 * Every shot picture before the release names its palms, and the ball game/ShotGrip puts in them is held by them
 * (owner 2026-12-09, review S3: "From the start of the shooting motion until the release, the ball must be visibly in
 * the player's hands"; view/TripleShotHandSockets.shotPalms).
 */
final class ShotGripPicturesTests: XCTestCase {

    /** Pictures whose two hands are drawn spread wider than the ball: the ball sits in the middle between them. */
    private let handsWiderThanTheBall: Set<ADrawableRes> = [
        R.drawable.coach_67_shot_front_low, R.drawable.flare_shot_front_low, R.drawable.basket_unicorn_32_extra_01
    ]

    private struct Shot {
        let id: String
        let set: CharacterSpriteSet
        let view: String
        let frame: CharacterSpriteFrame
        let side: Bool
    }

    /** The low and mid pictures of every character in every view, with the drawn-left copies the renderer uses. */
    private lazy var shots: [Shot] = self.makeShots()

    private func makeShots() -> [Shot] {
        var out: [Shot] = []
        for id in TripleShotCharacterVisualCatalog.playableCharacterIds().elements.sorted() {
            guard let set = TripleShotCharacterVisualCatalog.find(characterId: id) else {
                XCTFail("no pictures for \(id)")
                continue
            }
            var views: [(String, CharacterShotSprites)] = [("back", set.shotBack), ("side", set.shotSide), ("front", set.shotFront)]
            let diagonal: [(String, CharacterShotSprites?)] = [
                ("diagonal front", set.diagonals?.front.shot), ("diagonal back", set.diagonals?.back.shot),
                ("diagonal front left", set.diagonals?.frontLeft?.shot), ("diagonal back left", set.diagonals?.backLeft?.shot)
            ]
            for (view, s) in diagonal {
                if let s = s { views.append((view, s)) }
            }
            for (view, s) in views {
                for f in [s.low, s.mid] {
                    out.append(Shot(id: id, set: set, view: view, frame: f, side: view == "side"))
                    if let left = leftCopy(f.resId) {
                        var copy = f
                        copy.resId = left
                        copy.ballForegroundRect01 = nil
                        out.append(Shot(id: id, set: set, view: "\(view) (left)", frame: copy, side: view == "side"))
                    }
                }
            }
        }
        return out
    }

    /** The drawn-left copy (view/BasketballLeftArt, "<name>_left") of a picture that has one. */
    private func leftCopy(_ resId: ADrawableRes) -> ADrawableRes? {
        let left = resId + "_left"
        return AResources.drawableExists(left) ? left : nil
    }

    /** Width and height of a picture in pixels (Kotlin: its WebP header). */
    private func size(_ resId: ADrawableRes) -> (first: Int, second: Int) {
        let s = AResources.drawablePixelSize(resId)
        XCTAssertTrue(s.width > 0 && s.height > 0, "no file for \(resId)")
        return (first: s.width, second: s.height)
    }

    func testEveryShotPictureBeforeTheReleaseNamesItsPalms() {
        XCTAssertTrue(shots.count >= 100, "found \(shots.count)")
        for s in shots {
            let name = s.frame.resId
            guard let p = TripleShotHandSockets.shotPalms(resId: name) else {
                XCTFail("\(s.id) \(s.view): \(name) has no palms")
                continue
            }
            XCTAssertEqual(5, p.count)
            guard p.count == 5 else { continue }
            for i in 0...3 { XCTAssertTrue(p[i] >= 0 && p[i] <= 1, "\(name): \(p)") }
            XCTAssertTrue(p[1] <= 0.72 && p[3] <= 0.72, "\(name): a palm on the feet \(p)")
            XCTAssertTrue(p[0] <= p[2], "\(name): image-left palm first")
            let expectedSide: Float = s.side ? 1 : 0
            XCTAssertEqual(expectedSide, p[4], "\(name): side views hold the ball in front of both hands")
        }
    }

    func testBothPalmsHoldTheBallAtItsDrawnSize() {
        for s in shots {
            guard let p = TripleShotHandSockets.shotPalms(resId: s.frame.resId), p.count == 5 else {
                XCTFail("\(s.id) \(s.view): \(s.frame.resId) has no palms")
                continue
            }
            let wh = size(s.frame.resId)
            let w = Float(wh.first), h = Float(wh.second)
            let dp: Float = s.frame.targetHeightDp ?? (h / s.set.referenceHeightPx * s.set.referenceHeightDp)
            let metresPerPx: Float = PlayerSize.pictureHeightM(dp) * PlayerSize.characterScale(s.id) / h
            let r: Float = DribbleBall.RADIUS_M / metresPerPx
            let ax = p[0] * w, ay = p[1] * h, bx = p[2] * w, by = p[3] * h
            let (cx, cy) = ShotGrip.ballCentre(ax, ay, bx, by, r, p[4] > 0.5 ? 1 : 0, 0)
            let reach: Float = handsWiderThanTheBall.contains(s.frame.resId) ? 2.7 : 1.2
            for point in [(first: ax, second: ay), (first: bx, second: by)] {
                let d = khypot(point.first - cx, point.second - cy) / r
                XCTAssertTrue(d <= reach, "\(s.id) \(s.view) \(s.frame.resId): a palm \(String(format: "%.2f", Double(d))) radii from the ball")
            }
        }
    }

    func testMiaHoldsTheBallUpInHerHandsInTheSideGather() {
        // Review S3: her ball sat on her forearms (0.89, 0.27 of the picture) while both hands were up at the top.
        guard let p = TripleShotHandSockets.shotPalms(resId: R.drawable.nova_shot_side_mid) else {
            XCTFail("no palms")
            return
        }
        XCTAssertTrue(p[1] < 0.15 && p[3] < 0.15)
        XCTAssertEqual(1, p[4])
    }

    func testMayaHoldsTheFrontMidBallAboveHerForehead() {
        // Owner 2026-12-10: the ball was drawn over her mouth and chin (her hands were at her chin, 0.22 of the picture).
        guard let frame = TripleShotCharacterVisualCatalog.find(characterId: "woman_dark")?.shotFront.mid,
              let p = TripleShotHandSockets.shotPalms(resId: frame.resId),
              let dp = frame.targetHeightDp else {
            XCTFail("no front mid picture, palms or height for woman_dark")
            return
        }
        let wh = size(frame.resId)
        let w = Float(wh.first), h = Float(wh.second)
        let r: Float = DribbleBall.RADIUS_M / (PlayerSize.pictureHeightM(dp) * PlayerSize.characterScale("woman_dark") / h)
        let (_, cy) = ShotGrip.ballCentre(p[0] * w, p[1] * h, p[2] * w, p[3] * h, r, 0, 0)
        // Her eyes are 0.16 of the way down the picture: the whole ball is above them.
        XCTAssertTrue((cy + r) / h < 0.155, "ball bottom at \((cy + r) / h)")
        // The picture is the old front set pose (1230 px drawn at 220 dp) on a 1236 px canvas: the same dp per pixel.
        XCTAssertEqual(220 * h / 1230, dp, accuracy: 0.5)
    }

    func testADrawnLeftPictureHasTheMirroredPalms() {
        guard let p = TripleShotHandSockets.shotPalms(resId: R.drawable.basket_ace_23_extra_02),
              let l = TripleShotHandSockets.shotPalms(resId: R.drawable.basket_ace_23_extra_02_left) else {
            XCTFail("no palms")
            return
        }
        XCTAssertEqual(1 - p[2], l[0], accuracy: 1e-6); XCTAssertEqual(p[3], l[1], accuracy: 1e-6)
        XCTAssertEqual(1 - p[0], l[2], accuracy: 1e-6); XCTAssertEqual(p[1], l[3], accuracy: 1e-6)
        XCTAssertEqual(p[4], l[4], accuracy: 1e-6)
    }
}
