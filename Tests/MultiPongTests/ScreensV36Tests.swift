import XCTest
import UIKit
@testable import MinikMultiPingPong

// Android ScreensV36Test.kt (MinikCrossPong 0a88c47).
// Name map: Kotlin `PongTextInk` -> `MPTextInk`, `ProfileAvatar` -> `MPProfileAvatar` (`DEFAULT` -> `defaultCharacter`),
// `Nicknames.base` -> `MPNames.candidate`, `NicknameLayout` -> `MPNicknameLayout`, `PongAlignedBlock` -> `MPAlignedBlock`,
// `PortraitCleanup` -> `MPPortraitCleanup`, `EliminationStages` -> `MPEliminationStages`, `StageRow` -> `MPStageRow`,
// `MatchState` -> `CrossMatchState`, `StageStart` -> `CrossStageStart`, `MatchRecord` -> `MPFixture`, `BotRoster` -> `MPRoster`,
// `CrossLink.PROTOCOL` -> `CrossLink.protocolVersion`.
// The portrait test reads the bundled pose art (Resources/ModernPongArt/pong-poses, the same PNGs and first frames as Android);
// Coach67 (המאמן in Hebrew since Android 0e834a7) is in MPRoster as in Android BotRoster.

/// Pure rules behind the Multi Ping Pong v36 screen fixes (owner's report items 2-21), shared with Android.
final class ScreensV36Tests: XCTestCase {
    // Kotlin: labelsAreCentredOnTheLettersBodyNotOnTheirTails
    func testLabelsAreCentredOnTheLettersBodyNotOnTheirTails() {
        XCTAssertEqual(MPTextInk.Mode.body, MPTextInk.mode("Play again"))
        XCTAssertEqual(MPTextInk.Mode.body, MPTextInk.mode("Opponent 1: Минь"))
        XCTAssertEqual(MPTextInk.Mode.weighted, MPTextInk.mode("שחקו שוב"))
        XCTAssertEqual(MPTextInk.Mode.full, MPTextInk.mode("+"))
        XCTAssertEqual(MPTextInk.Mode.full, MPTextInk.mode("‹"))
        XCTAssertEqual(MPTextInk.Mode.full, MPTextInk.mode("फिर से खेलें"))
        XCTAssertEqual(MPTextInk.Mode.full, MPTextInk.mode("العب مجددًا"))
        // "Play again": ink 10..44, baseline 36 → the body's middle is 23, not the full ink's 27.5.
        XCTAssertEqual(23, MPTextInk.middle(.body, first: 10, last: 44, weighted: 0, lastBaseline: 36), accuracy: 0)
        XCTAssertEqual(27.5, MPTextInk.middle(.full, first: 10, last: 44, weighted: 0, lastBaseline: 36), accuracy: 0)
        XCTAssertEqual(21.25, MPTextInk.middle(.weighted, first: 10, last: 44, weighted: 21.25, lastBaseline: 36), accuracy: 0)
        // A symbol below the baseline (an underscore) keeps its own ink box.
        XCTAssertEqual(40.5, MPTextInk.middle(.body, first: 38, last: 42, weighted: 0, lastBaseline: 36), accuracy: 0)
    }

    // Kotlin: flareIsTheDefaultCharacterAndAChosenOneStays
    func testFlareIsTheDefaultCharacterAndAChosenOneStays() {
        XCTAssertEqual("flare", MPProfileAvatar.defaultCharacter)
        XCTAssertEqual("flare", MPProfileAvatar.character(nil))
        XCTAssertEqual("flare", MPProfileAvatar.character(""))
        XCTAssertEqual("flare", MPProfileAvatar.character("not_a_character"))
        XCTAssertEqual("mia", MPProfileAvatar.character("mia"))
        XCTAssertEqual("miniko", MPProfileAvatar.character("miniko"))
        let names = (0..<10).map { MPNames.candidate($0, hebrew: false, character: MPProfileAvatar.defaultCharacter) }
        XCTAssertEqual(10, Set(names).count)
        XCTAssertTrue(MPNames.candidate(0, hebrew: false, character: MPProfileAvatar.defaultCharacter).contains("Flare"))
    }

    // Kotlin: nicknameArrowsGoBesideTheNameWhenItFits
    func testNicknameArrowsGoBesideTheNameWhenItFits() {
        XCTAssertTrue(MPNicknameLayout.beside(available: 330, widestName: 180, arrow: 56, gap: 8))
        XCTAssertTrue(MPNicknameLayout.beside(available: 308, widestName: 180, arrow: 56, gap: 8))
        XCTAssertFalse(MPNicknameLayout.beside(available: 307, widestName: 180, arrow: 56, gap: 8))
        // Android NicknameRow's sizes: 56 beside the name, 76 below it, 8 from the name.
        XCTAssertEqual(56, MPNicknameLayout.arrowBeside)
        XCTAssertEqual(76, MPNicknameLayout.arrowBelow)
        XCTAssertEqual(8, MPNicknameLayout.gap)
    }

    // Kotlin: roomInformationLinesShareTheHeadingsStartEdge
    func testRoomInformationLinesShareTheHeadingsStartEdge() {
        XCTAssertEqual(50, MPAlignedBlock.blockStart(available: 300, widest: 200))
        XCTAssertEqual(0, MPAlignedBlock.blockStart(available: 300, widest: 300))
        XCTAssertEqual(0, MPAlignedBlock.blockStart(available: 300, widest: 420))
    }

    /// The alpha channel of `image`, row-major, with its size.
    private func alphaOf(_ image: CGImage) -> (alpha: [Int], w: Int, h: Int)? {
        let w = image.width, h = image.height
        guard w > 0, h > 0 else { return nil }
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drawn else { return nil }
        return ((0..<(w * h)).map { Int(pixels[$0 * 4 + 3]) }, w, h)
    }

    // Kotlin: miasPortraitLosesTheStrayPatchAndNoOtherPortraitChanges
    func testMiasPortraitLosesTheStrayPatchAndNoOtherPortraitChanges() throws {
        let atlas = MPXPoseAtlas.shared
        try XCTSkipUnless(atlas.portrait("mia")?.cgImage != nil, "pose art not bundled")
        for id in MPRoster.all.map({ $0.id }) {
            let image = try XCTUnwrap(atlas.portrait(id)?.cgImage, "\(id) has no portrait")
            let read = try XCTUnwrap(alphaOf(image), id)
            let stray = MPPortraitCleanup.strayAtBottom(read.alpha, w: read.w, h: read.h)
            let removed = stray.indices.filter { stray[$0] && read.alpha[$0] >= 16 }.count
            if id == "mia" {
                XCTAssertTrue((100...400).contains(removed), "Mia's stray patch is removed (\(removed) px)")
                XCTAssertTrue(stray.indices.filter { stray[$0] }.allSatisfy { $0 / read.w >= read.h - 12 }, "Only near the lower edge")
            } else {
                XCTAssertEqual(0, removed, "\(id) keeps every pixel")
            }
        }
    }

    // Kotlin: strayPatchRuleKeepsTheFigureAndItsFeet
    func testStrayPatchRuleKeepsTheFigureAndItsFeet() {
        let w = 20, h = 20
        var alpha = [Int](repeating: 0, count: w * h)
        for y in 0..<19 { for x in 5...14 { alpha[y * w + x] = 255 } } // the figure (touches the lower edge through its feet below)
        for x in 5...14 { alpha[19 * w + x] = 255 }
        for x in 0...1 { alpha[19 * w + x] = 255 } // a 2-pixel patch at the lower edge, not touching the figure
        let stray = MPPortraitCleanup.strayAtBottom(alpha, w: w, h: h)
        XCTAssertTrue(stray[19 * w + 0] && stray[19 * w + 1])
        XCTAssertFalse((0..<(19 * w)).contains { stray[$0] && alpha[$0] > 0 })
        XCTAssertFalse(stray[19 * w + 10])
    }

    /// Kotlin `seats(n)`: house seats "p0", "p1"… with the roster's first characters.
    private func seats(_ n: Int) -> [CrossSeat] {
        (0..<n).map { CrossSeat(index: $0, kind: .house, id: "p\($0)", name: "P\($0)", bot: MPRoster.all[$0].profile, characterId: MPRoster.all[$0].id) }
    }

    /// Kotlin `state(players, active, eliminated, finals, stageScores, finished, next)`: a checkpoint whose current stage engine
    /// has `stageScores`.
    private func state(_ players: Int, _ active: [Int], _ eliminated: [Int], _ finals: [Int], _ stageScores: [Int],
                       finished: Bool = false, next: CrossStageStart? = nil) -> CrossMatchState {
        var engine = CrossMatch(roster: seats(active.count), control: .beginner, target: 7, seed: 3).exportState().engine
        engine.referee.scores = stageScores
        return CrossMatchState(stage: eliminated.count, active: active, eliminated: eliminated, finals: finals, pending: false, finished: finished,
                               placement: [], transition: nil, next: next, engine: engine)
    }

    /// Kotlin `MatchRecord(id, players, seed, phase = …, scores = …, placement = …, goal = …)`.
    private func record(_ id: String, _ players: [String], _ seed: Int64, phase: MPMatchPhase, scores: [Int]? = nil,
                        placement: [String] = [], goal: MPMatchGoal = .win) -> MPFixture {
        var f = MPFixture(id: id, players: players, seed: seed, goal: goal)
        f.phase = phase
        if let scores { f.scores = scores }
        f.placement = placement
        return f
    }

    // Kotlin: eliminationStagesShowTheThreeWhoWentOnAndThenTheFinalists
    func testEliminationStagesShowTheThreeWhoWentOnAndThenTheFinalists() {
        let ids = ["a", "b", "c", "d"]
        let table = record("T1", ids, 1, phase: .playing, goal: .win)
        // Nobody out yet: only the first row (pictures and names) is shown.
        XCTAssertEqual([], MPEliminationStages.rows(table, live: state(4, [0, 1, 2, 3], [], [0, 0, 0, 0], [2, 1, 0, 3]), duel: nil, duelLive: nil))
        // 4 → 3 (the owner's missing update): c went out; the three play on with their current stage scores.
        let three = state(4, [0, 1, 3], [2], [0, 0, 0, 0], [1, 2, 0])
        XCTAssertEqual([MPStageRow(players: ["a", "b", "d"], scores: [1, 2, 0])], MPEliminationStages.rows(table, live: three, duel: nil, duelLive: nil))
        // During the pause after the elimination the three show their start scores for the next stage.
        let pause = state(4, [0, 1, 2, 3], [2], [3, 1, 0, 2], [3, 1, 0, 2], next: CrossStageStart(active: [0, 1, 3], scores: [0, 0, 0], server: 0))
        XCTAssertEqual([MPStageRow(players: ["a", "b", "d"], scores: [0, 0, 0])], MPEliminationStages.rows(table, live: pause, duel: nil, duelLive: nil))
        // 3 → 2: the table is stored; placement = survivors, then the last out to the first. The duel starts at 0:0.
        let done = record("T1", ids, 1, phase: .finished, scores: [4, 1, 0, 5], placement: ["d", "a", "b", "c"], goal: .win)
        let duel = record("T1_D", ["d", "a"], 2, phase: .playing)
        XCTAssertEqual([MPStageRow(players: ["a", "b", "d"], scores: [4, 1, 5]), MPStageRow(players: ["a", "d"], scores: [0, 0])],
                       MPEliminationStages.rows(done, live: nil, duel: duel, duelLive: nil))
        // The duel's live score, in the duel's own seat order (d is seat 0, a is seat 1).
        let live = state(2, [0, 1], [], [0, 0], [3, 2])
        XCTAssertEqual(MPStageRow(players: ["a", "d"], scores: [2, 3]), MPEliminationStages.rows(done, live: nil, duel: duel, duelLive: live).last)
        var over = duel
        over.phase = .finished
        over.scores = [7, 5]
        XCTAssertEqual(MPStageRow(players: ["a", "d"], scores: [5, 7]), MPEliminationStages.rows(done, live: nil, duel: over, duelLive: live).last)
    }

    // Kotlin: aThreePlayerTableHasOnlyTheFinalistsRow
    func testAThreePlayerTableHasOnlyTheFinalistsRow() {
        let table = record("T1", ["a", "b", "c"], 1, phase: .finished, scores: [2, 0, 3], placement: ["c", "a", "b"])
        XCTAssertEqual([MPStageRow(players: ["a", "c"], scores: [2, 3])], MPEliminationStages.rows(table, live: nil, duel: nil, duelLive: nil))
    }

    /// Device check 2026-12-06: at 4 → 3 the stage row gave the player's point to another seat. A real match, read back from its
    /// checkpoint at every step, must give each seat the score the court shows (`CrossMatch.scores()`).
    // Kotlin: stageScoresFromRealCheckpointsMatchTheCourt
    func testStageScoresFromRealCheckpointsMatchTheCourt() throws {
        for seed: Int64 in [823, 5, 77] {
            let m = CrossMatch(roster: houseTable("minik", "flare", "amber", "kyra"), control: .standard, target: 3, seed: seed,
                               mode: .elimination, goal: .topTwo)
            var steps = 0, checked = 0
            while !m.finished && steps < 200_000 {
                steps += 1
                m.advance(0.025); m.discardEvents()
                if steps % 40 != 0 && m.transition == nil { continue }
                let read = try CrossMatchState.read(m.exportState().wire())
                let court = m.scores()
                for seat in 0..<4 where !m.eliminated.contains(seat) || m.transition != nil {
                    XCTAssertEqual(court[seat], MPEliminationStages.seatScore(read, seat),
                                   "seed \(seed) step \(steps) seat \(seat) state \(m.active) \(m.eliminated) next \(String(describing: m.next))")
                }
                checked += 1
            }
            XCTAssertTrue(m.finished, "seed \(seed)")
            XCTAssertGreaterThan(checked, 10, "seed \(seed)")
        }
    }

    // Kotlin: onlyCurrentCheckpointsAreRead
    func testOnlyCurrentCheckpointsAreRead() throws {
        XCTAssertNil(MPEliminationStages.checkpoint([:]))
        XCTAssertNil(MPEliminationStages.checkpoint(["protocol": Int64(1), "engine": MPWire()]))
        let wire = CrossMatch(roster: seats(4), control: .beginner, target: 7, seed: 3, mode: .elimination, goal: .topTwo).exportState().wire()
        let read = try XCTUnwrap(MPEliminationStages.checkpoint(["protocol": Int64(CrossLink.protocolVersion), "engine": wire]))
        XCTAssertEqual([0, 1, 2, 3], read.active)
    }
}
