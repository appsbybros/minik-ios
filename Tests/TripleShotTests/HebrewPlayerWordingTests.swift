import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ui/HebrewPlayerWordingTest.kt (Android f5bc7f9).
// - Android reads every <string> of res/values/*.xml; here the same strings are the synced Res/strings/he.json
//   ("strings": the plain strings, plurals and arrays are separate objects there and are skipped, as the Kotlin
//   `<string ...>` pattern skips them). JSON decodes "\n" to a line break, so a line break also counts as the
//   separator the XML spells as the two characters `\n`.
// - Android scans the Kotlin string literals of the ui package; here the Swift ports of those files (TripleShot/UI,
//   found next to this test file through #filePath). Where the sources are not on disk (a test run on a device), that
//   check is skipped.

final class HebrewPlayerWordingTests: XCTestCase {
    /** Masculine-singular imperatives. As instructions they open a string or follow a separator. */
    private let masculineImperatives = [
        "בחר", "לחץ", "גרור", "הקש", "זרוק", "כוון", "שחרר", "התחל", "נסה", "החזק", "הכנס", "צור", "הצטרף",
        "סגור", "פתח", "שחק", "תן", "הטה", "בצע", "כדרר", "קבע", "הזז", "חשוב"
    ]

    private var instruction: NSRegularExpression {
        // Kotlin: (^|[.!?•—–:;«„"(]\s*|\\n)(words)(?=$|[^א-ת])
        let words = masculineImperatives.joined(separator: "|")
        let pattern = "(^|[.!?\u{2022}\u{2014}\u{2013}:;\u{00AB}\u{201E}\"(]\\s*|\\\\n|\\n)(" + words +
            ")(?=$|[^\u{05D0}-\u{05EA}])"
        return try! NSRegularExpression(pattern: pattern)
    }

    private var masculineYou: NSRegularExpression {
        return try! NSRegularExpression(pattern: "(^|[^\u{05D0}-\u{05EA}])(אתה|תענה)(?=$|[^\u{05D0}-\u{05EA}])")
    }

    private func matches(_ regex: NSRegularExpression, _ text: String) -> Bool {
        return regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    /// (name, value) of every plain Hebrew string.
    private func hebrewStrings() throws -> [(String, String)] {
        let url = AResources.resURL.appendingPathComponent("strings/he.json")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let strings = try XCTUnwrap(json?["strings"] as? [String: Any])
        return strings.compactMap { key, value in (value as? String).map { (key, $0) } }.sorted { $0.0 < $1.0 }
    }

    func testHebrewInstructionsAreNotMasculineSingular() throws {
        let strings = try hebrewStrings()
        XCTAssertTrue(strings.count > 100)
        let instruction = self.instruction
        let masculineYou = self.masculineYou
        let bad = strings.filter { matches(instruction, $0.1) || matches(masculineYou, $0.1) }
        XCTAssertTrue(bad.isEmpty, "masculine-singular Hebrew: \(bad.map { "\($0.0): \($0.1)" }.joined(separator: "\n"))")
    }

    func testHebrewUiCodeTextIsNotMasculineSingular() throws {
        // Tests/TripleShotTests/<this file> -> the repository root -> TripleShot/UI.
        let root = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let ui = root.appendingPathComponent("TripleShot/UI", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(atPath: ui.path), !files.isEmpty else {
            throw XCTSkip("The Swift sources are not on this machine (\(ui.path)).")
        }
        // A Swift string literal holding a Hebrew letter (Kotlin: "((?:[^"\\]|\\.)*[א-ת](?:[^"\\]|\\.)*)").
        let literal = try NSRegularExpression(pattern: "\"((?:[^\"\\\\]|\\\\.)*[\u{05D0}-\u{05EA}](?:[^\"\\\\]|\\\\.)*)\"")
        let instruction = self.instruction
        let masculineYou = self.masculineYou
        var bad: [String] = []
        for file in files.sorted() where file.hasSuffix(".swift") {
            let text = try String(contentsOf: ui.appendingPathComponent(file), encoding: .utf8)
            for (index, line) in text.components(separatedBy: "\n").enumerated() {
                let range = NSRange(line.startIndex..., in: line)
                for match in literal.matches(in: line, range: range) {
                    guard let r = Range(match.range(at: 1), in: line) else { continue }
                    let value = String(line[r])
                    if matches(instruction, value) || matches(masculineYou, value) {
                        bad.append("\(file):\(index + 1): \(value)")
                    }
                }
            }
        }
        XCTAssertTrue(bad.isEmpty, "masculine-singular Hebrew in ui code: \(bad.joined(separator: "\n"))")
    }

    func testTutorialNamesTheCharacterNeutrally() throws {
        let tutorial = try hebrewStrings().filter { $0.0.hasPrefix("minik_swish_tutorial_") }
        XCTAssertTrue(tutorial.count >= 10)
        let bad = tutorial.filter { $0.1.contains("שחקן") || $0.1.contains("שחקנית") }
        XCTAssertTrue(bad.isEmpty, "tutorial must say הדמות: \(bad)")
        let choose = tutorial.filter { $0.0 == "minik_swish_tutorial_choose_body" }
        XCTAssertEqual(1, choose.count)   // Kotlin `single`
        XCTAssertTrue(choose.first?.1.contains("הדמות שלכם") ?? false, choose.first?.1 ?? "")
    }
}
