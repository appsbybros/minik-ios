import XCTest
@testable import MinikMultiPingPong

// Android GuideFitTest.kt (MinikCrossPong 7a00c49). Kotlin's Int heights are kept: `Int(...)` truncates as Kotlin's toInt().

/// v36 final QA: a landscape guide card's text was cut mid-line at the fold. It now takes the largest size that fits.
final class GuideFitTests: XCTestCase {
    /// A text of `lines` lines at 18 pt whose height scales with the size (about 1.5 lines of height per point).
    private func text(_ lines: Int) -> (Double) -> Double {
        { sp in Double(Int(Float(lines) * 18 / 18 * Float(sp) * 3.4)) }
    }

    // Kotlin: theLargestSizeThatFits
    func testTheLargestSizeThatFits() {
        // Fits at the full size: unchanged.
        XCTAssertEqual(18, GuideFit.size(18, 14, 0.5, 1000, text(8)), accuracy: 0)
        // Needs a little less: the first step that fits.
        let room = text(8)(16.5)
        XCTAssertEqual(16.5, GuideFit.size(18, 14, 0.5, room, text(8)), accuracy: 0)
        // Never below the least size: the rest scrolls.
        XCTAssertEqual(14, GuideFit.size(18, 14, 0.5, 10, text(8)), accuracy: 0)
    }
}
