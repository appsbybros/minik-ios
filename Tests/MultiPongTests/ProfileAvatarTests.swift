import XCTest
@testable import MinikMultiPingPong

// Android app/src/test/.../ProfileAvatarTest.kt (MinikCrossPong 711a4c7): the case 711a4c7 changed, a character's nicknames
// hold its nickname name (`nicknameName`: "Flare בכתר" while Flare shows ברק in Hebrew). The file's other cases (the codec and
// the classic engine) stay not ported, as docs/multi-pong-ios-handoff.md says.
// Name map: Kotlin `Nicknames.choices` and `Nicknames.allowed` -> `NicknameMirror` (NicknameRulesTests.swift; Swift has no
// nickname validator); `Nicknames.candidate(i, he, suffix, c)` -> `MPNames.candidate(i, hebrew:, suffix:, character:)`;
// `Nicknames.base(i, he, c)` -> `MPNames.candidate(i, hebrew:, character:)`; `BotCharacter.nicknameName(he)` ->
// `MPHousePlayer.nicknameName(hebrew:)`; Kotlin `String.length` -> `utf16.count`.
final class ProfileAvatarTests: XCTestCase {
    // Kotlin: everyCharacterHasCuratedLocalizedNamesAndCollisionSuffixes
    func testEveryCharacterHasCuratedLocalizedNamesAndCollisionSuffixes() {
        for c in MPRoster.all {
            for he in [false, true] {
                let choices = NicknameMirror.choices(hebrew: he, character: c.id)
                XCTAssertEqual(10, Set(choices).count, c.id)
                let stem = c.nicknameName(hebrew: he)
                for choice in choices {
                    XCTAssertTrue(choice.contains(stem.replacingOccurrences(of: " ", with: "")) || choice.contains(stem), choice)
                }
                for i in choices.indices {
                    for suffix in [0, 1, 22, 9999] {
                        let n = MPNames.candidate(i, hebrew: he, suffix: suffix, character: c.id)
                        XCTAssertTrue(NicknameMirror.allowed(n), n)
                        XCTAssertTrue(n.utf16.count <= 18, n)
                    }
                }
            }
        }
        XCTAssertEqual("HappyJune", MPNames.candidate(1, hebrew: false, character: "june"))
        XCTAssertEqual("HappyJune22", MPNames.candidate(1, hebrew: false, suffix: 22, character: "june"))
        for n in ["נמר ממוזל", "צפרדע ממוזלת", "JollyFrog", "CozyCub", "JuneWhatever"] { XCTAssertFalse(NicknameMirror.allowed(n), n) }
    }
}
