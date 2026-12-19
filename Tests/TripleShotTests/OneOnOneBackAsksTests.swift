import XCTest
@testable import MinikTripleShot

// iOS-only check of Android 828407f (TripleShotOneOnOneFragment.kt has no unit test for it): in 1-on-1 the phone's Back
// opens the "Leave the game?" window (confirmLeaveGame, the window of "Exit game") instead of leaving at once, and the
// iOS-only exit control, which plays the role of Android's Back, runs that same Back. Hosting the whole 1-on-1 screen
// needs the court's Metal world, so this reads the Swift source, as BotTurnMessageTests does; the window's texts
// (minik_swish_one_on_one_leave_title / _leave_message / _leave_stay, minik_swish_one_on_one_exit_game) exist in Hebrew
// and English (ResourcesTests), and AActivity.onBackPressed gives Back to a showing window first, which closes it.

final class OneOnOneBackAsksTests: XCTestCase {
    private func source(_ path: String) throws -> String {
        let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent(path)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw XCTSkip("The Swift sources are not on this machine (\(url.path)).")
        }
        return try String(contentsOf: url, encoding: .utf8)
    }

    func testBackAndTheIosExitControlAskBeforeLeaving() throws {
        let part1 = try source("TripleShot/UI/TripleShotOneOnOneFragment.swift")
        XCTAssertTrue(part1.contains("AOnBackPressedCallback(true) { [weak self] _ in self?.confirmLeaveGame() }"))
        XCTAssertFalse(part1.contains("AOnBackPressedCallback(true) { [weak self] _ in self?.leaveToHome() }"))
        XCTAssertTrue(part1.contains("iosExitControl?.setOnClickListener { [weak self] _ in self?.activity?.onBackPressed() }"))
        // After the game Back still goes home; a second Back while the window shows does not open another one.
        let part2 = try source("TripleShot/UI/TripleShotOneOnOneFragment+Part2.swift")
        XCTAssertTrue(part2.contains("if ended { leaveToHome(); return }"))
        XCTAssertTrue(part2.contains("if leaveDialog?.isShowing == true { return }"))
    }

    func testTheLeaveWindowHasItsTextsInBothLanguages() {
        for key in [R.string.minik_swish_one_on_one_leave_title, R.string.minik_swish_one_on_one_leave_message,
                    R.string.minik_swish_one_on_one_leave_stay, R.string.minik_swish_one_on_one_exit_game] {
            XCTAssertFalse((AResources.hebrew.strings[key] ?? "").isEmpty, key)
            XCTAssertFalse((AResources.english.strings[key] ?? "").isEmpty, key)
        }
    }
}
