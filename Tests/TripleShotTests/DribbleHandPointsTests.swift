import XCTest
@testable import MinikTripleShot

// Port of the Android unit test view/DribbleHandPointsTest.kt (Android 26e145b, new in 90c1a97): the same cases and
// numbers. Kotlin walks every field of R.drawable; a drawable id here is its Android resource name, and R.drawable's
// names are the bitmaps of Res/drawable-sizes.json (AResources.drawables) and the XML drawables ported in Swift
// (AResourceIndex.xmlDrawables). `v in 0f..1f` is `0 <= v && v <= 1`.

/**
 * The dribbling hands of every picture (view/TripleShotHandSockets, view/BasketballDiagonalArt, view/BasketballLeftArt).
 * The top of a dribbled ball meets the hand point at the top of every bounce (game/DribbleBall), so a point on a shoe
 * keeps the ball at the feet (owner 2026-12-09, video 0:00-0:02: Maya's ball never came up to her hand while she ran).
 */
final class DribbleHandPointsTests: XCTestCase {

    private var drawables: [ADrawableRes] {
        return Set(AResources.drawables.keys).union(AResourceIndex.xmlDrawables).sorted()
    }

    func testEveryHandPointIsInsideItsPictureAndAboveTheShoes() {
        var checked = 0
        for name in drawables {
            guard let h = TripleShotHandSockets.hands(resId: name) else { continue }
            checked += 1
            XCTAssertTrue(h.count == 4, "\(name): four numbers")
            guard h.count == 4 else { continue }
            for v in h { XCTAssertTrue(v >= 0 && v <= 1, "\(name): \(v) outside the picture") }
            // The shoes and ankles are the bottom quarter of every standing, running or dribbling picture; the lowest
            // real hands (the short-armed characters standing) are at 0.75.
            XCTAssertTrue(h[1] <= 0.76, "\(name): image-left hand at y \(h[1]) is on the feet")
            XCTAssertTrue(h[3] <= 0.76, "\(name): image-right hand at y \(h[3]) is on the feet")
        }
        XCTAssertTrue(checked > 200, "hand tables read (\(checked))")
    }

    func testTheRunningPicturesOfTheReviewHaveBothHandsAboveTheKnees() {
        // The three-quarter running pictures whose second hand had been measured on a shoe (2026-12-09).
        let running: [ADrawableRes] = [
            R.drawable.basket_woman_dark_diag_back_run1, R.drawable.basket_woman_dark_diag_back_run2,
            R.drawable.basket_woman_dark_diag_front_run2, R.drawable.basket_kyra_diag_back_run1,
            R.drawable.basket_kyra_diag_back_run2, R.drawable.basket_kyra_original_diag_back_run1,
            R.drawable.basket_kyra_original_diag_front_run1, R.drawable.basket_ace_23_diag_front_run2,
            R.drawable.basket_ace_23_diag_front_left_run2, R.drawable.basket_bob_diag_back_run2,
            R.drawable.basket_bob_diag_front_run2, R.drawable.basket_coach_67_diag_front_run2,
            R.drawable.basket_coach_67_diag_front_left_run2, R.drawable.basket_flare_diag_front_run2,
            R.drawable.basket_zephyr_diag_back_run2, R.drawable.basket_zephyr_diag_front_run2
        ]
        for id in running {
            let h = TripleShotHandSockets.hands(resId: id)
            XCTAssertNotNil(h)
            guard let hands = h else { continue }
            // Knee height in these pictures is about 0.65-0.70 of the way down.
            XCTAssertTrue(hands[1] <= 0.62 && hands[3] <= 0.62, "hands \(hands.map { "\($0)" }.joined(separator: ", ")) of \(id)")
        }
    }

    func testAMirroredLeftSidePictureHasTheMirroredHands() {
        let left = R.drawable.basket_ace_23_07_left
        let h = TripleShotHandSockets.hands(resId: left)
        let o = TripleShotHandSockets.hands(resId: R.drawable.basket_ace_23_07)
        XCTAssertNotNil(h); XCTAssertNotNil(o)
        guard let hl = h, let ho = o else { return }
        XCTAssertTrue(abs(hl[0] - (1 - ho[2])) < 1e-6 && hl[1] == ho[3])
    }
}
