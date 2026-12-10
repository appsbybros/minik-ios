import XCTest
@testable import MinikMultiPingPong

// Android cross/TeamNameTest.kt (MinikCrossPong 0a88c47; f1ec8ee and 86b9e6b: first-strong names that break only between names;
// 711a4c7: Flare's Hebrew name ברק).
/// Team names joined in every interface language (the landscape dock, the portrait team scoreboard, the online result).
final class TeamNameTests: XCTestCase {
    override func tearDown() {
        MPText.configure("en")
        super.tearDown()
    }

    /// Kotlin `name(lang, vararg names)` (renamed: XCTestCase already has a `name` property).
    private func joined(_ lang: String, _ names: String...) -> String {
        MPText.configure(lang)
        return bare(CrossText.teamName(names))
    }
    /// Kotlin `String.bare()`: the visible text: without isolates and word joiners, with no-break spaces shown as spaces.
    private func bare(_ text: String) -> String {
        var scalars = String.UnicodeScalarView()
        scalars.append(contentsOf: text.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) && $0.value != 0x2060 })
        return String(scalars).replacingOccurrences(of: "\u{00A0}", with: " ")
    }
    /// Kotlin `substringAfter(' ')`: the text after the first ordinary space (the whole text when there is none).
    private func after(_ text: String) -> String {
        guard let space = text.firstIndex(of: " ") else { return text }
        return String(text[text.index(after: space)...])
    }

    // Kotlin: everyLanguageJoinsThroughTheCatalog
    func testEveryLanguageJoinsThroughTheCatalog() {
        XCTAssertEqual("You and Mia", joined("en", "You", "Mia"))
        XCTAssertEqual("Tú y Mia", joined("es", "Tú", "Mia"))
        XCTAssertEqual("Flare و Mia", joined("ar", "Flare", "Mia"))
        XCTAssertEqual("आप और Mia", joined("hi", "आप", "Mia"))
        XCTAssertEqual("Jij en Mia", joined("nl", "Jij", "Mia"))
        XCTAssertEqual("אתם ומיה", joined("he", "אתם", "מיה"))
    }

    /// Hebrew writes its ו on the next name; a maqaf separates it only from a name in another script or a number.
    // Kotlin: hebrewVavAttachesToHebrewAndLatinNames
    func testHebrewVavAttachesToHebrewAndLatinNames() {
        XCTAssertEqual("אתם ומיניק", joined("he", "אתם", "מיניק"))
        XCTAssertEqual("אתם ו־Flare", joined("he", "אתם", "Flare"))
        XCTAssertEqual("אתם וברק", joined("he", "אתם", "ברק"))   // Flare's Hebrew name (owner, 2026-12-07)
        XCTAssertEqual("Flare ואתם", joined("he", "Flare", "אתם"))
        XCTAssertEqual("מיה ו־7even", joined("he", "מיה", "7even"))
        XCTAssertEqual("מיה ו־🙂Dan", joined("he", "מיה", "🙂Dan"))
    }

    // Kotlin: arabicWawJoinsAnArabicName
    func testArabicWawJoinsAnArabicName() {
        XCTAssertEqual("Mia وأنت", joined("ar", "Mia", "أنت"))
        XCTAssertEqual("أنت و Kyra", joined("ar", "أنت", "Kyra"))
    }

    // Kotlin: spanishSaysEBeforeAnISound
    func testSpanishSaysEBeforeAnISound() {
        XCTAssertEqual("Mia e Isabel", joined("es", "Mia", "Isabel"))
        XCTAssertEqual("Mia e Hilda", joined("es", "Mia", "Hilda"))
        XCTAssertEqual("Mia e Íñigo", joined("es", "Mia", "Íñigo"))
        XCTAssertEqual("Mia y Hielo", joined("es", "Mia", "Hielo"))
        XCTAssertEqual("Mia y Iara", joined("es", "Mia", "Iara"))
        XCTAssertEqual("Mia y Kyra", joined("es", "Mia", "Kyra"))
    }

    /// Each name is a first-strong isolate, so a Hebrew or Arabic team name that starts with a Latin nickname still reads right to
    /// left, with the names in order; the joining word stays with the next name.
    // Kotlin: namesAreFirstStrongIsolates
    func testNamesAreFirstStrongIsolates() {
        MPText.configure("he")
        XCTAssertEqual("\u{2068}Flare\u{2069} ו\u{2060}\u{2068}מיה\u{2069}", CrossText.teamName(["Flare", "מיה"]))
        MPText.configure("ar")
        XCTAssertTrue(CrossText.teamName(["Flare", "Mia"]).hasPrefix("\u{2068}Flare\u{2069} و\u{00A0}"))
        MPText.configure("es")
        XCTAssertEqual("\u{2068}Tú\u{2069} y\u{00A0}\u{2068}Mia\u{2069}", CrossText.teamName(["Tú", "Mia"]))
        MPText.configure("en")
        XCTAssertEqual("A and B and C", bare(CrossText.teamName(["A", "B", "C"])))
    }

    /// v36 QA re-check: a mixed Latin/Hebrew nickname keeps its own order inside a Hebrew or Arabic team name, as on its name tag
    /// ("Flare בקיץ", not "בקיץ Flare"), also when it arrives isolated right to left from online play.
    // Kotlin: aMixedNicknameKeepsItsOwnOrder
    func testAMixedNicknameKeepsItsOwnOrder() {
        MPText.configure("he")
        XCTAssertEqual("\u{2068}SuperFlare\u{2069} ו־\u{2060}\u{2068}Flare\u{00A0}בקיץ\u{2069}", CrossText.teamName(["SuperFlare", "Flare בקיץ"]))
        XCTAssertEqual(CrossText.teamName(["SuperFlare", "Flare בקיץ"]), CrossText.teamName(["\u{2067}SuperFlare\u{2069}", "\u{2067}Flare בקיץ\u{2069}"]))
        MPText.configure("ar")
        XCTAssertEqual("\u{2068}أنت\u{2069} و\u{00A0}\u{2068}Flare\u{00A0}בקיץ\u{2069}", CrossText.teamName(["أنت", "Flare בקיץ"]))
        // No right-to-left isolate is left to turn the nickname around.
        XCTAssertFalse(CrossText.teamName(["\u{2067}Flare בקיץ\u{2069}", "מיה"]).unicodeScalars.contains { $0.value == 0x2067 })
    }

    /// v36 QA re-check: a team name wraps only between names, never inside one; the joining word goes with the next name
    /// ("SuperFlare / and Flare בקיץ", "SuperFlare / ו־Flare בקיץ").
    // Kotlin: aTeamNameBreaksOnlyBeforeTheJoiningWord
    func testATeamNameBreaksOnlyBeforeTheJoiningWord() {
        let cases: [(lang: String, first: String, second: String, joining: Character)] = [
            ("en", "SuperFlare", "Flare בקיץ", "a"), ("he", "SuperFlare", "Flare בקיץ", "ו"), ("ar", "Flare בקיץ", "Mia Rose", "و"),
            ("es", "Ana María", "Isabel", "e"), ("he", "אתם", "מיה כהן", "ו"),
        ]
        for c in cases {
            MPText.configure(c.lang)
            let team = CrossText.teamName([c.first, c.second])
            // Exactly one ordinary (breakable) space, and the joining word starts right after it.
            XCTAssertEqual(1, team.unicodeScalars.filter { $0 == " " }.count, c.lang + ": " + team)
            XCTAssertEqual(c.joining, after(team).first, c.lang + ": " + team)
            XCTAssertEqual(c.first + " " + bare(after(team)), bare(team))
        }
    }

    /// Online names arrive already isolated (MatchText.inText): the joining word still sees the name's first letter.
    // Kotlin: alreadyIsolatedNamesStillJoinByTheirFirstLetter
    func testAlreadyIsolatedNamesStillJoinByTheirFirstLetter() {
        MPText.configure("he")
        XCTAssertEqual("אתם ומיה", bare(CrossText.teamName(["\u{2067}אתם\u{2069}", "\u{2067}מיה\u{2069}"])))
        XCTAssertEqual("אתם ו־Flare", bare(CrossText.teamName(["\u{2067}אתם\u{2069}", "\u{2067}Flare\u{2069}"])))
        MPText.configure("ar")
        XCTAssertEqual("Mia وأنت", bare(CrossText.teamName(["\u{2067}Mia\u{2069}", "\u{2067}أنت\u{2069}"])))
        MPText.configure("es")
        XCTAssertEqual("Mia e Isabel", bare(CrossText.teamName(["\u{2066}Mia\u{2069}", "\u{2066}Isabel\u{2069}"])))
    }
}
