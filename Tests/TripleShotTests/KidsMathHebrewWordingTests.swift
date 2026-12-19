import XCTest
@testable import MinikTripleShot

// Port of the Android unit test data/KidsMathHebrewWordingTest.kt (Android 35474fa, new in d1b80ca): the same cases,
// words and counts, on the same raw XML text (the Kotlin regexes run on the file's text, not on parsed questions).
// - Android reads src/main/assets/question_banks; here the same files are the bundle's assets (AResources.openAsset).
// - Kotlin `Regex` is NSRegularExpression (ICU), `DOT_MATCHES_ALL` is .dotMatchesLineSeparators, and
//   `removePrefix` keeps the text whole when it does not start with the prefix.
// - Not ported: `theBankLocalizerKnowsThePluralWords`, which reads the Android repository's tools/localize_banks.py
//   (the script that writes the English twins); it is not part of this repository. The twins it writes are checked
//   by `testCalculateAndSolveArePluralAndMatchTheEnglishTwins`.
// - The Hebrew words are \u{...} escapes.

/**
 * The Hebrew kids-math questions speak to every player in the plural or impersonally (the owner's rule; 2026-12-05: kids
 * arithmetic said "calculate:" and "solve:" in the masculine singular; now in the plural). The other prompts are
 * already questions ("how much is...?", "what is the value of...?") or impersonal ("dividing...", "there are...").
 */
final class KidsMathHebrewWordingTests: XCTestCase {
    /** The kids-math banks: QuestionCategory.KIDS_ARITHMETIC and QuestionCategory.MATH (model/QuestionTopics). */
    private let kidsMath = ["arithmetic.xml", "mathematics.xml"]

    /** Singular imperatives a maths question could give, masculine and feminine. */
    private let singular: [String] = [
        "\u{05D7}\u{05E9}\u{05D1}", "\u{05D7}\u{05E9}\u{05D1}\u{05D9}", "\u{05E4}\u{05EA}\u{05D5}\u{05E8}",
        "\u{05E4}\u{05EA}\u{05E8}\u{05D9}", "\u{05D1}\u{05D7}\u{05E8}", "\u{05D1}\u{05D7}\u{05E8}\u{05D9}",
        "\u{05DE}\u{05E6}\u{05D0}", "\u{05DE}\u{05E6}\u{05D0}\u{05D9}", "\u{05DB}\u{05EA}\u{05D5}\u{05D1}",
        "\u{05DB}\u{05EA}\u{05D1}\u{05D9}", "\u{05D4}\u{05E9}\u{05DC}\u{05DD}",
        "\u{05D4}\u{05E9}\u{05DC}\u{05D9}\u{05DE}\u{05D9}", "\u{05E7}\u{05D1}\u{05E2}",
        "\u{05E7}\u{05D1}\u{05E2}\u{05D9}", "\u{05E2}\u{05E0}\u{05D4}", "\u{05E2}\u{05E0}\u{05D9}",
        "\u{05D7}\u{05E9}\u{05D5}\u{05D1}", "\u{05E1}\u{05E4}\u{05D5}\u{05E8}", "\u{05E1}\u{05E4}\u{05E8}\u{05D9}",
        "\u{05D4}\u{05E9}\u{05D5}\u{05D5}\u{05D4}", "\u{05D4}\u{05E9}\u{05D5}\u{05D5}\u{05D9}",
        "\u{05E1}\u{05D3}\u{05E8}", "\u{05E1}\u{05D3}\u{05E8}\u{05D9}", "\u{05DE}\u{05D9}\u{05D9}\u{05DF}",
        "\u{05DE}\u{05D9}\u{05D9}\u{05E0}\u{05D9}", "\u{05E2}\u{05D2}\u{05DC}", "\u{05E2}\u{05D2}\u{05DC}\u{05D9}",
        "\u{05D4}\u{05DE}\u{05E8}", "\u{05D4}\u{05DE}\u{05D9}\u{05E8}\u{05D9}", "\u{05E4}\u{05E9}\u{05D8}",
        "\u{05E4}\u{05E9}\u{05D8}\u{05D9}", "\u{05D4}\u{05E6}\u{05D1}", "\u{05D4}\u{05E6}\u{05D9}\u{05D1}\u{05D9}",
        "\u{05D1}\u{05D3}\u{05D5}\u{05E7}", "\u{05D1}\u{05D3}\u{05E7}\u{05D9}", "\u{05E8}\u{05E9}\u{05D5}\u{05DD}",
        "\u{05E8}\u{05E9}\u{05DE}\u{05D9}", "\u{05E0}\u{05E1}\u{05D4}", "\u{05E0}\u{05E1}\u{05D9}",
        "\u{05D4}\u{05DB}\u{05E4}\u{05DC}", "\u{05D4}\u{05DB}\u{05E4}\u{05D9}\u{05DC}\u{05D9}",
        "\u{05D7}\u{05DC}\u{05E7}", "\u{05D7}\u{05D1}\u{05E8}", "\u{05D7}\u{05E1}\u{05E8}",
        "\u{05D4}\u{05D5}\u{05E1}\u{05E3}", "\u{05D4}\u{05D5}\u{05E1}\u{05D9}\u{05E4}\u{05D9}",
        "\u{05D4}\u{05D5}\u{05E8}\u{05D3}", "\u{05D4}\u{05D5}\u{05E8}\u{05D9}\u{05D3}\u{05D9}",
        "\u{05E1}\u{05DE}\u{05DF}", "\u{05E1}\u{05DE}\u{05E0}\u{05D9}", "\u{05D4}\u{05E7}\u{05E3}",
        "\u{05D4}\u{05E7}\u{05D9}\u{05E4}\u{05D9}", "\u{05D4}\u{05E1}\u{05D1}\u{05E8}",
        "\u{05D4}\u{05E1}\u{05D1}\u{05D9}\u{05E8}\u{05D9}", "\u{05D4}\u{05D5}\u{05DB}\u{05D7}",
        "\u{05D4}\u{05D5}\u{05DB}\u{05D9}\u{05D7}\u{05D9}", "\u{05EA}\u{05DF}", "\u{05EA}\u{05E0}\u{05D9}",
        "\u{05E9}\u{05D9}\u{05DD}", "\u{05E9}\u{05D9}\u{05DE}\u{05D9}"
    ]

    /** An instruction opens the text or follows a separator. */
    private var instruction: NSRegularExpression {
        return try! NSRegularExpression(
            pattern: "(?:^|[.?!:;\u{2022}]\\s*|\\(\\s*)(" + singular.joined(separator: "|") + ")(?=$|[^\\u05D0-\\u05EA])"
        )
    }

    private func groups(_ regex: NSRegularExpression, _ text: String) -> [[String]] {
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { match in
            (0..<match.numberOfRanges).map { i in
                Range(match.range(at: i), in: text).map { String(text[$0]) } ?? ""
            }
        }
    }

    /** (question id, text) of every `<tag lang="he|en">` of the bank, in file order. */
    private func texts(_ file: String, _ tag: String) throws -> [(String, String)] {
        let text = String(decoding: try AResources.openAsset("question_banks/\(file)"), as: UTF8.self)
        let question = try NSRegularExpression(
            pattern: "<question id=\"([^\"]+)\"(.*?)</question>", options: [.dotMatchesLineSeparators]
        )
        let entry = try NSRegularExpression(pattern: "<\(tag) lang=\"(?:he|en)\">(.*?)</\(tag)>")
        return groups(question, text).flatMap { q in groups(entry, q[2]).map { (q[1], $0[1]) } }
    }

    /** Kotlin `List<Pair>.toMap()`: a later id replaces an earlier one. */
    private func byId(_ pairs: [(String, String)]) -> [String: String] {
        var map: [String: String] = [:]
        for (id, text) in pairs { map[id] = text }
        return map
    }

    private func removePrefix(_ text: String, _ prefix: String) -> String {
        return text.hasPrefix(prefix) ? String(text.dropFirst(prefix.count)) : text
    }

    func testKidsMathHebrewHasNoSingularImperative() throws {
        XCTAssertEqual(60, singular.count)
        let instruction = self.instruction
        for bank in kidsMath {
            let all = try texts(bank, "prompt") + texts(bank, "explanation") + texts(bank, "answer")
            XCTAssertTrue(all.count > 300, bank)
            let bad = all.filter { instruction.firstMatch(in: $0.1, range: NSRange($0.1.startIndex..., in: $0.1)) != nil }
            let listed = bad.map { "\($0.0): \($0.1)" }.joined(separator: "\n")
            XCTAssertTrue(bad.isEmpty, "\(bank): singular imperative in \(listed)")
        }
    }

    func testCalculateAndSolveArePluralAndMatchTheEnglishTwins() throws {
        let hebrew = byId(try texts("arithmetic.xml", "prompt"))
        let english = byId(try texts("en/arithmetic.xml", "prompt"))
        // "Calculate: " and "Solve: " in the plural.
        let calculatePrefix = "\u{05D7}\u{05E9}\u{05D1}\u{05D5}: "
        let solvePrefix = "\u{05E4}\u{05EA}\u{05E8}\u{05D5}: "
        let calculate = hebrew.filter { $0.value.hasPrefix(calculatePrefix) }
        let solve = hebrew.filter { $0.value.hasPrefix(solvePrefix) }
        XCTAssertEqual(115, calculate.count)
        XCTAssertEqual(30, solve.count)
        for (id, prompt) in calculate {
            let twin = try XCTUnwrap(english[id], id)
            XCTAssertEqual(removePrefix(prompt, calculatePrefix), removePrefix(twin, "Calculate: "), id)
        }
        for (id, prompt) in solve {
            let twin = try XCTUnwrap(english[id], id)
            XCTAssertEqual(removePrefix(prompt, solvePrefix), removePrefix(twin, "Solve: "), id)
        }
    }
}
