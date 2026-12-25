import XCTest
@testable import MinikMultiPingPong

// Android multiplayer/NicknameRulesTest.kt (MinikCrossPong 711a4c7, 0e834a7).
// Name map: Kotlin `BotRoster.selected(id)` -> `MPRoster.find(id) ?? MPRoster.all[0]`; `BotCharacter.nicknameName(he)` ->
// `MPHousePlayer.nicknameName(hebrew:)`; `Nicknames.candidate(i, he, suffix, c)` -> `MPNames.candidate(i, hebrew:, suffix:,
// character:)`; `Nicknames.base(i, he, c)` -> `MPNames.candidate(i, hebrew:, character:)` (no suffix); `Nicknames.count`,
// `Nicknames.matches` and `Nicknames.allowed` -> `NicknameMirror` below (Swift has no nickname validator);
// `Participant.displayName(he)` -> `MPParticipant.name(hebrew:)`; `MatchText` -> `MPMatchText`; `MatchResultWords` ->
// `MPResultWords`; `AppText.configure` -> `MPText.configure`; `Nicknames.shown` -> `MPNames.shown`; `Participant(Identity(...))`
// -> `MPParticipant(identity: MPIdentity(...))`.

/// Fix 1207: Flare is ברק in Hebrew (owner, 2026-12-07), but the production Firebase rules accept only a fixed list of nicknames
/// and may not be changed, so every nickname the app can make must still be in that list (the `nicknames` rule's
/// `$name.matches(...)`), read here from the rules mirror Tests/MultiPongFirebase/rules/crosspong.fragment.json, which the audit
/// keeps byte for byte equal to Android's firebase/crosspong.rules.fragment.json.
final class NicknameRulesTests: XCTestCase {
    override func tearDown() {
        MPText.configure("en")   // Kotlin @After reset
        super.tearDown()
    }

    /// The repository root, from this file's path (the simulator reads the Mac's file system, as in SpudAccessTests).
    private func repoRoot(file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    /// Kotlin `rules`: the `nicknames` rule's pattern from the rules file, ^(...)([1-9][0-9]{0,3})?$.
    private func readRules() throws -> NSRegularExpression {
        let url = repoRoot().appendingPathComponent("Tests/MultiPongFirebase/rules/crosspong.fragment.json")
        let text = try String(contentsOf: url, encoding: .utf8)
        let block = try XCTUnwrap(text.range(of: "\"nicknames\": {"), "no nicknames rule in \(url.path)")
        let open = try XCTUnwrap(text.range(of: "matches(/^(", range: block.lowerBound..<text.endIndex), "no nickname pattern")
        let start = text.index(open.lowerBound, offsetBy: "matches(/".count)
        let close = try XCTUnwrap(text.range(of: "$/)", range: start..<text.endIndex), "the nickname pattern has no end")
        let pattern = String(text[start...close.lowerBound])
        return try NSRegularExpression(pattern: pattern)
    }

    /// Kotlin `accepted(name)`: `Regex.matches`, the whole name.
    private func accepted(_ name: String, _ rules: NSRegularExpression) -> Bool {
        let whole = NSRange(name.startIndex..<name.endIndex, in: name)
        return rules.firstMatch(in: name, options: [], range: whole)?.range == whole
    }

    // Kotlin: theRulesListIsReadFromTheRulesFile
    func testTheRulesListIsReadFromTheRulesFile() throws {
        let rules = try readRules()
        XCTAssertTrue(accepted("GreenFrog", rules)); XCTAssertTrue(accepted("צפרדע ירוקה22", rules)); XCTAssertTrue(accepted("Coach67 בכתר", rules))
        XCTAssertFalse(accepted("Free text", rules)); XCTAssertFalse(accepted("GreenFrog0", rules))
    }

    // Kotlin: everyNicknameTheAppCanMakeIsAcceptedOnline
    func testEveryNicknameTheAppCanMakeIsAcceptedOnline() throws {
        let rules = try readRules()
        var checked = 0
        for character in [""] + MPRoster.all.map({ $0.id }) {
            for hebrew in [false, true] {
                for i in 0..<NicknameMirror.count(character) {
                    for suffix in [0, 1, 22, 9999] {
                        let name = MPNames.candidate(i, hebrew: hebrew, suffix: suffix, character: character)
                        XCTAssertTrue(accepted(name, rules), "\(character) \(hebrew) \(name)")
                        XCTAssertTrue(NicknameMirror.allowed(name), name)
                        checked += 1
                    }
                }
            }
        }
        XCTAssertEqual((100 + MPRoster.all.count * 10) * 2 * 4, checked)
    }

    /// The trap: a nickname made from the shown Hebrew name would be refused by the server.
    // Kotlin: flareShowsBarakButItsHebrewNicknamesKeepFlare
    func testFlareShowsBarakButItsHebrewNicknamesKeepFlare() throws {
        let rules = try readRules()
        let flare = MPRoster.find("flare") ?? MPRoster.all[0]
        XCTAssertEqual("ברק", flare.name(hebrew: true)); XCTAssertEqual("Flare", flare.name(hebrew: false))
        XCTAssertEqual("Flare", flare.nicknameName(hebrew: true)); XCTAssertEqual("Flare", flare.nicknameName(hebrew: false))
        XCTAssertEqual("Flare בכתר", MPNames.candidate(0, hebrew: true, character: "flare"))
        XCTAssertEqual("BestFlare", MPNames.candidate(0, hebrew: false, character: "flare"))
        // Until the owner adds them to the rules: when this fails, the rules accept "ברק ..." and the stem may follow.
        XCTAssertFalse(accepted("ברק בכתר", rules))
        // Coach67 is המאמן in Hebrew (owner's report 13 December 2026); its nicknames keep "Coach67" for the same rules.
        let coach = try XCTUnwrap(MPRoster.find("coach67"))
        XCTAssertEqual("המאמן", coach.name(hebrew: true)); XCTAssertEqual("Coach67", coach.name(hebrew: false)); XCTAssertEqual("Coach67", coach.nicknameName(hebrew: true))
        XCTAssertTrue(accepted(MPNames.candidate(0, hebrew: true, character: "coach67"), rules))
        // Every other character's nickname uses its shown name.
        for c in MPRoster.all where !["flare", "coach67"].contains(c.id) { XCTAssertEqual(c.name(hebrew: true), c.nicknameName(hebrew: true), c.id) }
        // Old saved nicknames stay valid for their avatar.
        XCTAssertTrue(NicknameMirror.matches("Flare בנצנוץ", hebrew: true, character: "flare"))
        XCTAssertTrue(NicknameMirror.matches("Flare בכתר12", hebrew: true, character: "flare"))
    }

    /// The screen never shows "Flare" or "Coach67" in a Hebrew nickname (owner's report 13 December 2026, section 1): the stored
    /// nickname stays as the rules accept it, the shown one uses the Hebrew name.
    // Kotlin: hebrewNicknamesShowTheHebrewNames
    func testHebrewNicknamesShowTheHebrewNames() {
        XCTAssertEqual("ברק בכתר", MPNames.shown("Flare בכתר")); XCTAssertEqual("ברק בנצנוץ4556", MPNames.shown("Flare בנצנוץ4556"))
        XCTAssertEqual("המאמן בכיף", MPNames.shown("Coach67 בכיף")); XCTAssertEqual("המאמן בשמש12", MPNames.shown("Coach67 בשמש12"))
        // English nicknames, other names and anything not made by the picker are shown as they are.
        for name in ["BestFlare", "HappyCoach67", "Flare", "Coach67", "צפרדע ירוקה", "Flare Flare", "GreenFrog"] { XCTAssertEqual(name, MPNames.shown(name)) }
        // Every Hebrew nickname of every character shows without a Latin name.
        for c in MPRoster.all {
            for i in 0..<NicknameMirror.count(c.id) {
                let shown = MPNames.shown(MPNames.candidate(i, hebrew: true, character: c.id))
                XCTAssertFalse(shown.unicodeScalars.contains { ("A"..."Z").contains($0) || ("a"..."z").contains($0) }, shown)
                XCTAssertTrue(shown.hasPrefix(c.name(hebrew: true) + " "), shown)
            }
        }
        // A person's nickname shows the same way wherever a room lists it.
        XCTAssertEqual("ברק בכתר", MPParticipant(identity: MPIdentity(id: "u1", name: "Flare בכתר")).name(hebrew: true))
        XCTAssertEqual("ברק בכתר", MPParticipant(identity: MPIdentity(id: "u1", name: "Flare בכתר")).name(hebrew: false))
    }

    /// Names in mixed scripts keep working: a Latin + Hebrew nickname ("Coach67 בכתר", the kept "Flare בכתר") and Flare's new
    /// all-Hebrew name.
    // Kotlin: mixedScriptNamesAndTheNewHebrewName
    func testMixedScriptNamesAndTheNewHebrewName() {
        XCTAssertEqual("\u{2067}Coach67 בכתר\u{2069}", MPMatchText.inText("Coach67 בכתר", rtl: true))
        XCTAssertEqual("\u{2066}Flare בכתר\u{2069}", MPMatchText.inText("Flare בכתר", rtl: false))
        MPText.configure("he")
        XCTAssertEqual("\u{2068}Coach67\u{00A0}בכתר\u{2069} ו\u{2060}\u{2068}ברק\u{2069}", CrossText.teamName(["Coach67 בכתר", "ברק"]))
        XCTAssertEqual("\u{2068}ברק\u{2069} ו־\u{2060}\u{2068}Flare\u{00A0}בכתר\u{2069}", CrossText.teamName(["ברק", "Flare בכתר"]))
        XCTAssertEqual("\u{2068}ברק\u{2069} ניצח במשחק הזה!", MPResultWords.winner("ברק", houseCharacter: "flare", language: "he"))
        let profile = MPRoster.find("flare")?.profile
        let bot = MPParticipant(identity: MPIdentity(id: "bot_a", name: "Flare"), bot: profile)
        XCTAssertEqual("ברק", bot.name(hebrew: true)); XCTAssertEqual("Flare", bot.name(hebrew: false))
        XCTAssertEqual("ברק 2", MPParticipant(identity: MPIdentity(id: "bot_b", name: "Flare 2"), bot: profile).name(hebrew: true))
    }
}

/// Kotlin `Nicknames.count`, `choices`, `matches` and `allowed`, over `MPNames.candidate`. iOS makes nicknames only with
/// `MPNames.candidate` and has no validator (RoomPolicyTests), so the Kotlin checks of a name run on this mirror
/// (NicknameRulesTests, ProfileAvatarTests).
enum NicknameMirror {
    /// Kotlin `Nicknames.count` (ModernPongView `nicknameCount`): ten names for a character, a hundred without one.
    static func count(_ character: String) -> Int { MPRoster.find(character) == nil ? 100 : 10 }

    /// Kotlin `Nicknames.choices`: the names without a suffix.
    static func choices(hebrew: Bool, character: String) -> [String] {
        (0..<count(character)).map { MPNames.candidate($0, hebrew: hebrew, character: character) }
    }

    /// Kotlin `Nicknames.matches`: one of the choices, or one followed by a number 1 to 9999 (`[1-9][0-9]{0,3}`).
    static func matches(_ name: String, hebrew: Bool, character: String) -> Bool {
        choices(hebrew: hebrew, character: character).contains { fits(name, $0) }
    }

    /// Kotlin `Nicknames.allowed`: a name of either language, for no character or any character.
    static func allowed(_ name: String) -> Bool { NicknameMirror.everyChoice.contains { fits(name, $0) } }

    private static let everyChoice: [String] = {
        var names: [String] = []
        for hebrew in [false, true] {
            for character in [""] + MPRoster.all.map({ $0.id }) { names += NicknameMirror.choices(hebrew: hebrew, character: character) }
        }
        return names
    }()

    private static func fits(_ name: String, _ base: String) -> Bool {
        if name == base { return true }
        guard name.hasPrefix(base) else { return false }
        let digits = Array(name.dropFirst(base.count))
        guard (1...4).contains(digits.count), let first = digits.first, first != "0" else { return false }
        return digits.allSatisfy { ("0"..."9").contains($0) }
    }
}
