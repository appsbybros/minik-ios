import XCTest
@testable import MinikMultiPingPong

// Android cross/TeamNameTest.kt (MinikCrossPong 0a88c47).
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
    /// Kotlin `String.bare()`: the text without the directional isolates U+2066 to U+2069.
    private func bare(_ text: String) -> String {
        var scalars = String.UnicodeScalarView()
        scalars.append(contentsOf: text.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) })
        return String(scalars)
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

    /// Each name is isolated in the reader's direction, so a Hebrew or Arabic team name that starts with a Latin nickname still
    /// reads right to left, with the names in order.
    // Kotlin: namesAreIsolatedInTheReadersDirection
    func testNamesAreIsolatedInTheReadersDirection() {
        MPText.configure("he")
        XCTAssertEqual("\u{2067}Flare\u{2069} ו\u{2067}מיה\u{2069}", CrossText.teamName(["Flare", "מיה"]))
        MPText.configure("ar")
        XCTAssertTrue(CrossText.teamName(["Flare", "Mia"]).hasPrefix("\u{2067}Flare\u{2069} و "))
        MPText.configure("es")
        XCTAssertEqual("\u{2066}Tú\u{2069} y \u{2066}Mia\u{2069}", CrossText.teamName(["Tú", "Mia"]))
        MPText.configure("en")
        XCTAssertEqual("A and B and C", bare(CrossText.teamName(["A", "B", "C"])))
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
