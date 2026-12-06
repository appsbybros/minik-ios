import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ProgressLoadTest.kt (Android 2ba5512, app/src/test/.../model): the same cases. The
// Kotlin test reads res/values(-en)/strings_progress.xml; here the synced string tables (TripleShot/Res/strings,
// values = Hebrew, values-en = English) are read. Plus the My progress layout's "Try again" button
// (fragment_triple_shot_progress.xml, Android 2ba5512).

final class ProgressLoadTests: XCTestCase {
    func testTheMessageNamesTheRealCause() {
        XCTAssertEqual(ProgressLoad.Problem.OFFLINE, ProgressLoad.problem(online: false, timedOut: true))
        XCTAssertEqual(ProgressLoad.Problem.OFFLINE, ProgressLoad.problem(online: false, timedOut: false))
        XCTAssertEqual(ProgressLoad.Problem.NO_ANSWER, ProgressLoad.problem(online: true, timedOut: true))
        XCTAssertEqual(ProgressLoad.Problem.FAILED, ProgressLoad.problem(online: true, timedOut: false))
        XCTAssertEqual(ProgressLoad.TIMEOUT_MS, 12_000)
    }

    func testEveryMessageAndTheRetryButtonExistInHebrewAndEnglish() {
        let keys = ["minik_swish_progress_offline", "minik_swish_progress_no_answer", "minik_swish_progress_load_error", "minik_swish_progress_retry"]
        for table in [AResources.hebrew, AResources.english] {
            for key in keys {
                XCTAssertNotNil(table.strings[key], "\(table.language): \(key)")
                XCTAssertFalse((table.strings[key] ?? "").isEmpty, "\(table.language): \(key)")
            }
        }
    }

    func testTheRetryButtonFollowsTheErrorTextInTheLayout() throws {
        let px = { (dp: Float) -> Int in ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_DIP, dp) }
        let root = TripleShotProgressFragment.Layout.inflate(ALayoutInflater(nil))
        let error: ATextView = try XCTUnwrap(root.findViewById(R.id.progressError))
        let retry: AButton = try XCTUnwrap(root.findViewById(R.id.progressRetryButton))
        XCTAssertTrue(retry is TripleShotButton)
        let shell = try XCTUnwrap(error.parentGroup)
        XCTAssertTrue(retry.parentGroup === shell)
        XCTAssertEqual(shell.indexOfChild(retry), shell.indexOfChild(error) + 1)
        XCTAssertEqual(retry.visibility, AView.GONE)
        XCTAssertEqual(retry.text, AResources.getString(R.string.minik_swish_progress_retry))
        XCTAssertFalse(retry.isAllCaps)
        XCTAssertEqual(retry.textSize, Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 17)))
        XCTAssertEqual(retry.minimumWidth, px(160))
        XCTAssertEqual(retry.paddingLeft, px(24))
        XCTAssertEqual(retry.paddingRight, px(24))
        XCTAssertEqual(retry.cornerRadius, px(18))
        let params = try XCTUnwrap(retry.layoutParams as? ALinearLayout.LayoutParams)
        XCTAssertEqual(params.width, AViewGroup.LayoutParams.WRAP_CONTENT)
        XCTAssertEqual(params.height, px(52))
        XCTAssertEqual(params.gravity, AGravity.CENTER_HORIZONTAL)
        XCTAssertEqual(params.topMargin, px(12))
    }
}
