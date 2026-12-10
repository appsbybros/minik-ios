import XCTest
@testable import MinikMultiPingPong

// Android cross/RallyMessagesTest.kt (MinikCrossPong 0a88c47; right-to-left isolates 5d4719b, no-break point lines 7a00c49).
/// Owner report v36 items 1, 18.1, 18.2 and 21.1: every rally message says exactly what the scoreboard did.
final class RallyMessagesTests: XCTestCase {
    override func tearDown() {
        MPText.configure("en")
        super.tearDown()
    }

    /// Kotlin `o(kind, striker, receiver, faultOwner, deltas, after, floored)`.
    private func outcomeOf(_ kind: CrossRallyKind, _ striker: Int, _ receiver: Int?, _ faultOwner: Int?, _ deltas: [Int], _ after: [Int],
                           floored: Bool = false) -> CrossRallyOutcome {
        CrossRallyOutcome(rallyId: 1, kind: kind, striker: striker, receiver: receiver, faultOwner: faultOwner, deltas: deltas,
                          scoresAfter: after, floored: floored, nextServer: 1, winner: nil)
    }
    private let duel = ["You", "Minik"]
    private let duelHe = ["אתם", "מיניק"]
    private let table = ["You", "Minik", "Kyra", "Flare"]
    private let tableHe = ["אתם", "מיניק", "קיירה", "פלייר"]

    // Kotlin: theFinalDuelExplainsThePointThatWasAwardedAndNeverADeduction
    func testTheFinalDuelExplainsThePointThatWasAwardedAndNeverADeduction() {
        let badServe = outcomeOf(.badServe, 0, nil, 0, [0, 1], [2, 3])
        let missed = outcomeOf(.missed, 1, 0, nil, [0, 1], [2, 3])
        let out = outcomeOf(.out, 1, nil, 1, [1, 0], [3, 2])
        let net = outcomeOf(.net, 0, nil, 0, [0, 1], [2, 3])
        XCTAssertEqual("Your serve was not legal: Minik\u{00A0}+1", CrossText.outcome(badServe, names: duel, local: 0, hebrew: false, classic: true))
        XCTAssertEqual("You missed Minik's shot: Minik\u{00A0}+1", CrossText.outcome(missed, names: duel, local: 0, hebrew: false, classic: true))
        XCTAssertEqual("Minik's shot landed out: You\u{00A0}+1", CrossText.outcome(out, names: duel, local: 0, hebrew: false, classic: true))
        XCTAssertEqual("You hit the net: Minik\u{00A0}+1", CrossText.outcome(net, names: duel, local: 0, hebrew: false, classic: true))
        XCTAssertEqual("ההגשה שלכם לא חוקית: מיניק\u{00A0}\u{200E}+1", CrossText.outcome(badServe, names: duelHe, local: 0, hebrew: true, classic: true))
        XCTAssertEqual("החמצתם את החבטה של מיניק: מיניק\u{00A0}\u{200E}+1", CrossText.outcome(missed, names: duelHe, local: 0, hebrew: true, classic: true))
        XCTAssertEqual("הכדור של מיניק יצא מהשולחן: אתם\u{00A0}\u{200E}+1", CrossText.outcome(out, names: duelHe, local: 0, hebrew: true, classic: true))
        for lang in ["es", "ar", "hi", "nl"] {
            MPText.configure(lang)
            for x in [badServe, missed, out, net] {
                let text = CrossText.outcome(x, names: duel, local: 0, hebrew: false, classic: true)
                XCTAssertFalse(text.contains("\u{2212}1") || text.contains("0 "), "\(lang): \(text)")
                XCTAssertTrue(text.hasSuffix("+1"), "\(lang): \(text)")
            }
        }
        // Right-to-left text keeps the sign on the left of the digit (a left-to-right mark before it); left-to-right text has none.
        XCTAssertEqual("\u{200E}+1", CrossText.signed(1, hebrew: true))
        XCTAssertEqual("\u{200E}\u{2212}1", CrossText.signed(-1, hebrew: true))
        MPText.configure("en")
        XCTAssertEqual("+1", CrossText.signed(1, hebrew: false))
        XCTAssertEqual("\u{2212}1", CrossText.signed(-1, hebrew: false))
        MPText.configure("ar")
        XCTAssertEqual("\u{200E}+1", CrossText.signed(1, hebrew: false))
        MPText.configure("en")
        // The player who lost the rally gets no floating "0": nothing was taken from them.
        XCTAssertEqual([1: "+1"], CrossScoreFeedback.notes(badServe, classic: true))
        XCTAssertEqual([1: "+1", 0: "0"], CrossScoreFeedback.notes(badServe, classic: false))
    }

    // Kotlin: threeAndFourPlayerMessagesNameEveryPointChange
    func testThreeAndFourPlayerMessagesNameEveryPointChange() {
        func en(_ x: CrossRallyOutcome) -> String { CrossText.outcome(x, names: table, local: 0, hebrew: false) }
        func he(_ x: CrossRallyOutcome) -> String { CrossText.outcome(x, names: tableHe, local: 0, hebrew: true) }
        let badReturn = outcomeOf(.out, 1, nil, 1, [1, -1, 0, 0], [3, 1, 0, 0])
        XCTAssertEqual("Minik's shot landed out: You\u{00A0}+1, Minik\u{00A0}\u{2212}1", en(badReturn))
        XCTAssertEqual("הכדור של מיניק יצא מהשולחן: \u{2067}אתם\u{00A0}\u{200E}+1\u{2069}, \u{2067}מיניק\u{00A0}\u{200E}\u{2212}1\u{2069}", he(badReturn))
        let badReturnAtZero = outcomeOf(.net, 1, nil, 1, [1, 0, 0, 0], [3, 0, 0, 0], floored: true)
        XCTAssertEqual("Minik hit the net: You\u{00A0}+1, Minik stays at 0", en(badReturnAtZero))
        XCTAssertEqual("פגיעה ברשת של מיניק: \u{2067}אתם\u{00A0}\u{200E}+1\u{2069}, \u{2067}מיניק נשאר/ת ב־0\u{2069}", he(badReturnAtZero))
        let mineAtZero = outcomeOf(.ownSide, 0, nil, 0, [0, 0, 1, 0], [0, 0, 1, 0], floored: true)
        XCTAssertEqual("Your shot landed on your own side: Kyra\u{00A0}+1, You stay at 0", en(mineAtZero))
        XCTAssertEqual("הכדור שלכם נחת בצד שלכם: \u{2067}קיירה\u{00A0}\u{200E}+1\u{2069}, \u{2067}אתם נשארים ב־0\u{2069}", he(mineAtZero))
        let badServe = outcomeOf(.badServe, 2, nil, 2, [0, 0, -1, 0], [0, 0, 1, 0])
        XCTAssertEqual("Kyra's serve was not legal: \u{2212}1", en(badServe))
        let badServeAtZero = outcomeOf(.badServe, 0, nil, 0, [0, 0, 0, 0], [0, 0, 0, 0], floored: true)
        XCTAssertEqual("Your serve was not legal (already at 0 — no change)", en(badServeAtZero))
        XCTAssertEqual("ההגשה שלכם לא חוקית (כבר ב־0, ללא שינוי)", he(badServeAtZero))
        XCTAssertEqual("Flare missed your shot: You\u{00A0}+1, Flare\u{00A0}\u{2212}1", en(outcomeOf(.missed, 0, 3, nil, [1, 0, 0, -1], [1, 0, 0, 0])))
        XCTAssertEqual("You missed Kyra's shot: Kyra\u{00A0}+1, You\u{00A0}\u{2212}1", en(outcomeOf(.missed, 2, 0, nil, [-1, 0, 1, 0], [0, 0, 1, 0])))
        XCTAssertEqual("Flare missed Kyra's shot: Kyra\u{00A0}+1, Flare stays at 0",
                       en(outcomeOf(.missed, 2, 3, nil, [0, 0, 1, 0], [0, 0, 1, 0], floored: true)))
        MPText.configure("ar")
        XCTAssertTrue(CrossText.outcome(badReturn, names: table, local: 0, hebrew: false).contains("\u{060C} "))
        // Each "name ±1" is its own right-to-left isolate: Latin names never join the two parts into one run.
        XCTAssertTrue(CrossText.outcome(badReturn, names: table, local: 0, hebrew: false)
            .hasSuffix(": \u{2067}You\u{00A0}\u{200E}+1\u{2069}\u{060C} \u{2067}Minik\u{00A0}\u{200E}\u{2212}1\u{2069}"))
    }

    // Kotlin: eliminationMessagesSpeakToTheLocalPlayerAndNameThePointWon
    func testEliminationMessagesSpeakToTheLocalPlayerAndNameThePointWon() {
        let three = Array(table.prefix(3))
        let threeHe = Array(tableHe.prefix(3))
        let out = CrossRallyOutcome(rallyId: 3, kind: .out, striker: 0, receiver: nil, faultOwner: 0, deltas: [0, 1, 0], scoresAfter: [0, 2, 1],
                                    floored: true, nextServer: 1, winner: nil, eliminated: 0)
        XCTAssertEqual("You dropped below zero and are out! (error at 0) · Minik\u{00A0}+1", CrossText.outcome(out, names: three, local: 0, hebrew: false))
        XCTAssertEqual("ירדתם מתחת לאפס ויצאתם מהמשחק! (טעות ב־0) · מיניק\u{00A0}\u{200E}+1", CrossText.outcome(out, names: threeHe, local: 0, hebrew: true))
        var kyraOut = out
        kyraOut.striker = 2
        kyraOut.faultOwner = 2
        kyraOut.eliminated = 2
        XCTAssertEqual("Kyra dropped below zero and is out! (error at 0) · Minik\u{00A0}+1", CrossText.outcome(kyraOut, names: three, local: 0, hebrew: false))
        let reached = CrossRallyOutcome(rallyId: 4, kind: .missed, striker: 0, receiver: 1, faultOwner: nil, deltas: [1, -1, 0], scoresAfter: [5, 1, 0],
                                        floored: false, nextServer: 1, winner: nil, targetReached: 0)
        XCTAssertEqual("You reached 5! The player with the fewest points is out", CrossText.outcome(reached, names: three, local: 0, hebrew: false))
        XCTAssertEqual("הגעתם ל־5! מי שיש לו/ה הכי מעט נקודות יוצא/ת", CrossText.outcome(reached, names: threeHe, local: 0, hebrew: true))
        MPText.configure("nl")
        XCTAssertEqual("Je zakte onder nul en ligt eruit! (fout bij 0) · Minik\u{00A0}+1", CrossText.outcome(out, names: three, local: 0, hebrew: false))
    }

    // Kotlin: aFinalDuelFixtureSaysSoUntilItsFirstPoint
    func testAFinalDuelFixtureSaysSoUntilItsFirstPoint() {
        // A friendly elimination table's last two play their duel as a fixture of its own, opened right after the table.
        let m = CrossMatch(roster: localTable("flare"), control: .beginner, target: 3, seed: 5, mode: .elimination)
        let names = ["You", "Flare"]
        let opening = CrossText.matchStatus(m, names: names, last: nil, hebrew: false, finalDuel: true)
        XCTAssertTrue(opening.hasPrefix("Final duel: You vs Flare. First to 3!\n"), opening)
        XCTAssertTrue(CrossText.matchStatus(m, names: ["אתם", "Flare"], last: nil, hebrew: true, finalDuel: true)
            .hasPrefix("קרב גמר: אתם מול Flare. הראשון ל־3!\n"))
        XCTAssertFalse(CrossText.matchStatus(m, names: names, last: nil, hebrew: false).hasPrefix("Final duel"), "another two-player fixture has no duel line")
        let script = BeginnerScript(m.engine, seed: 3)
        var last: CrossRallyOutcome? = nil
        var during = 0
        for _ in 0..<(120 * 90) {
            if last != nil { break }
            script.step()
            m.advance(CrossEngine.step)
            last = m.drainEvents().rallies().last
            if last == nil && CrossText.matchStatus(m, names: names, last: nil, hebrew: false, finalDuel: true).hasPrefix("Final duel: ") { during += 1 }
        }
        XCTAssertNotNil(last)
        XCTAssertTrue(during > 120, "the line stays through the first rally: \(during)")
        XCTAssertFalse(CrossText.matchStatus(m, names: names, last: last, hebrew: false, finalDuel: true).hasPrefix("Final duel"))
    }

    /// Plays `m` with a scripted local player until it is finished; returns the last rally outcome.
    private func playOut(_ m: CrossMatch, _ seed: Int32) -> CrossRallyOutcome? {
        var script = BeginnerScript(m.engine, seed: seed)
        var engine = m.engine
        var last: CrossRallyOutcome? = nil
        for _ in 0..<(120 * 900) {
            if m.finished { return last }
            if m.engine !== engine {
                engine = m.engine
                script = BeginnerScript(engine, seed: seed)
            }
            script.step()
            m.advance(CrossEngine.step)
            if let outcome = m.drainEvents().rallies().last { last = outcome }
        }
        return last
    }

    // Kotlin: aFinishedEliminationTableSaysWhoWentOutAndThatTheDuelFollows
    func testAFinishedEliminationTableSaysWhoWentOutAndThatTheDuelFollows() throws {
        let names = ["You", "Minik", "Flare"]
        let m = CrossMatch(roster: localTable("minik", "flare"), control: .beginner, target: 3, seed: 8, mode: .elimination, goal: .topTwo)
        XCTAssertNil(CrossText.finishedStatus(m, names: names, last: nil, hebrew: false, duelNext: true))
        let last = playOut(m, 4)
        XCTAssertTrue(m.finished)
        let gone = try XCTUnwrap(m.eliminated.last)
        let who = gone == 0 ? "You are out!" : "\(names[gone]) is out!"
        XCTAssertEqual("\(who) Final duel next: first to 3 wins.", CrossText.finishedStatus(m, names: names, last: last, hebrew: false, duelNext: true))
        XCTAssertEqual(who, CrossText.finishedStatus(m, names: names, last: last, hebrew: false, duelNext: false))
        let he = try XCTUnwrap(CrossText.finishedStatus(m, names: ["אתם", "מיניק", "Flare"], last: last, hebrew: true, duelNext: true))
        XCTAssertTrue(he.hasSuffix(" עכשיו קרב גמר: הראשון ל־3 מנצח."), he)
        for lang in ["es", "ar", "hi", "nl"] {
            MPText.configure(lang)
            let text = try XCTUnwrap(CrossText.finishedStatus(m, names: names, last: last, hebrew: false, duelNext: true))
            XCTAssertFalse(text.contains("Final duel next") || text.contains(" is out!"), "\(lang): \(text)")
        }
    }

    // Kotlin: aFinishedMatchKeepsTheDecidingPointsMessage
    func testAFinishedMatchKeepsTheDecidingPointsMessage() throws {
        let names = ["You", "Minik", "Flare"]
        let m = CrossMatch(roster: localTable("minik", "flare"), control: .beginner, target: 3, seed: 8)
        let last = try XCTUnwrap(playOut(m, 5))
        XCTAssertTrue(m.finished)
        XCTAssertNotNil(last.winner)
        XCTAssertEqual(CrossText.outcome(last, names: names, local: 0, hebrew: false),
                       CrossText.finishedStatus(m, names: names, last: last, hebrew: false, duelNext: false))
        let duel = CrossMatch(roster: localTable("flare"), control: .beginner, target: 2, seed: 8, mode: .elimination)
        let point = try XCTUnwrap(playOut(duel, 6))
        let text = try XCTUnwrap(CrossText.finishedStatus(duel, names: ["You", "Flare"], last: point, hebrew: false, duelNext: false))
        XCTAssertEqual(CrossText.outcome(point, names: ["You", "Flare"], local: 0, hebrew: false, classic: true), text)
        XCTAssertTrue(text.hasSuffix("\u{00A0}+1") && !text.contains("\u{2212}1"), text)
    }

    // Kotlin: teamMessagesNameWhoMissedOrErredAndWhichTeamScored
    func testTeamMessagesNameWhoMissedOrErredAndWhichTeamScored() throws {
        let names = ["You", "Minik", "Kyra", "Flare"]
        let e = CrossEngine(seats: localTable("minik", "kyra", "flare"), control: .beginner, target: 99, seed: 3,
                            teams: CrossTeams([0, 1, 0, 1])!, tapTargets: true)
        let script = BeginnerScript(e, seed: 7, missRate: 0.3)
        var seen: [String: String] = [:]
        for _ in 0..<(120 * 400) {
            if seen.count >= 2 { break }
            script.step()
            e.advance(CrossEngine.step)
            guard let o = e.drainEvents().rallies().last else { continue }
            let text = try XCTUnwrap(CrossText.teamOutcome(e, local: 0, names: names, false))
            let teams = try XCTUnwrap(e.teams)
            let scorer = try XCTUnwrap(e.geometry.seats.first(where: { o.deltas[$0] > 0 }))
            let ours = teams.same(0, scorer)
            XCTAssertTrue(text.hasSuffix(ours ? ": your team\u{00A0}+1" : ": the other team\u{00A0}+1"), text)
            let failed = o.loser ?? o.striker
            XCTAssertTrue(failed == 0 ? text.hasPrefix("You") : text.contains(names[failed]), text)
            let he = try XCTUnwrap(CrossText.teamOutcome(e, local: 0, names: ["אתם", "מיניק", "קיירה", "פלייר"], true))
            XCTAssertTrue(he.hasSuffix(ours ? ": הקבוצה שלכם\u{00A0}\u{200E}+1" : ": הקבוצה היריבה\u{00A0}\u{200E}+1"), he)
            MPText.configure("es")
            let es = try XCTUnwrap(CrossText.teamOutcome(e, local: 0, names: names, false))
            XCTAssertTrue(es.hasSuffix(ours ? ": tu equipo\u{00A0}+1" : ": el otro equipo\u{00A0}+1"), es)
            MPText.configure("en")
            seen[ours ? "ours" : "theirs"] = text
        }
        XCTAssertEqual(2, seen.count, "both teams scored at least once: \(seen)")
    }

    /// Kotlin `Regex("\\{\\d}").findAll(text).map { it.value }.toSet()`.
    private func placeholders(_ text: String) -> Set<String> {
        Set((0...9).map { "{\($0)}" }.filter { text.contains($0) })
    }

    // Kotlin: everyNewRallyTextIsTranslatedForEachLanguage
    func testEveryNewRallyTextIsTranslatedForEachLanguage() {
        let keys = ["You hit the net", "{0} hit the net", "Your shot landed out", "{0}'s shot landed out",
                    "Your shot landed on your own side", "{0}'s shot landed on their own side", "Your serve was not legal",
                    "{0}'s serve was not legal", "You missed {0}'s shot", "{0} missed your shot", "{0} missed {1}'s shot",
                    "{0} stays at 0", "You stay at 0", "Your serve is on its way", "{0}'s serve is on its way",
                    "Your shot is on its way", "{0}'s shot is on its way", "(already at 0 — no change)",
                    "You dropped below zero and are out! ({0})", "You reached {0}! The player with the fewest points is out",
                    "your team {0}", "the other team {0}"]
        for lang in ["es", "ar", "hi", "nl"] {
            for key in keys {
                let text = MPText.translated(key, lang)
                XCTAssertFalse((text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(lang): \(key)")
                XCTAssertEqual(placeholders(key), placeholders(text ?? ""), "\(lang): \(key)")
            }
        }
        // Spanish, picked from the exact key: "You missed {0}'s shot" is never read as "{0} missed {1}'s shot".
        MPText.configure("es")
        XCTAssertEqual("No devolviste el tiro de Minik: Minik\u{00A0}+1, You\u{00A0}\u{2212}1",
                       CrossText.outcome(outcomeOf(.missed, 1, 0, nil, [-1, 1, 0], [0, 1, 0]), names: ["You", "Minik", "Kyra"], local: 0, hebrew: false))
    }

    /// Item 18.2: while a doomed serve or shot is in the air there is no receiver to name; the status says whose ball it is
    /// instead of the old generic "Rally".
    // Kotlin: aBallInTheAirIsNamedInsteadOfRally
    func testABallInTheAirIsNamedInsteadOfRally() {
        XCTAssertEqual("Your serve is on its way", CrossText.inFlight(striker: 0, local: 0, serve: true, names: duel, hebrew: false))
        XCTAssertEqual("Minik's shot is on its way", CrossText.inFlight(striker: 1, local: 0, serve: false, names: duel, hebrew: false))
        XCTAssertEqual("ההגשה של מיניק בדרך", CrossText.inFlight(striker: 1, local: 0, serve: true, names: duelHe, hebrew: true))
        XCTAssertEqual("החבטה שלכם בדרך", CrossText.inFlight(striker: 0, local: 0, serve: false, names: duelHe, hebrew: true))
        let names = ["Kyra", "Mia", "June"]
        let e = CrossEngine(seats: houseTable("kyra", "mia", "june"), control: .beginner, target: 99, seed: 5)
        var unnamed = 0
        for _ in 0..<(120 * 600) {
            e.advance(CrossEngine.step)
            _ = e.drainEvents()
            if e.status == .inPlay {
                let text = CrossText.status(e, names: names, last: e.referee.lastOutcome, hebrew: false)
                XCTAssertNotEqual("Rally", text)
                if e.predictedReceiver == nil {
                    unnamed += 1
                    XCTAssertTrue(text.hasPrefix(names[e.referee.striker] + "'s ") && text.hasSuffix(" is on its way"), text)
                }
            }
        }
        XCTAssertTrue(unnamed > 0, "doomed balls in ten minutes: \(unnamed)")
    }

    /// Item 21.1: a team table marks only the team that scored.
    // Kotlin: teamTablesOutlineOnlyTheScoringTeam
    func testTeamTablesOutlineOnlyTheScoringTeam() {
        let teamPoint = outcomeOf(.missed, 0, 1, nil, [1, 0, 1, 0], [2, 1, 2, 1])
        let expected: [Int: CrossScoreFeedback.Change] = [0: .gain, 2: .gain]
        XCTAssertEqual(expected, CrossScoreFeedback.changes(teamPoint, teams: true))
        let f = CrossScoreFeedback()
        f.record(teamPoint, now: 0, teams: true)
        // Kotlin compares the outline colour (GAIN at full alpha); iOS checks the change and that an outline is drawn.
        XCTAssertEqual(CrossScoreFeedback.Change.gain, f.change(0, now: 0))
        XCTAssertEqual(CrossScoreFeedback.Change.gain, f.change(2, now: 0))
        XCTAssertNotNil(f.color(0, now: 0))
        XCTAssertNotNil(f.color(2, now: 0))
        XCTAssertNil(f.color(1, now: 0))
        XCTAssertNil(f.color(3, now: 0))
        // Without teams the player who lost the rally is still marked.
        XCTAssertEqual(CrossScoreFeedback.Change.loss, CrossScoreFeedback.changes(teamPoint, teams: false)[1])
    }
}
