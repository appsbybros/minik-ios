import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../ui/PlayerTextTest.kt (Android 8720cf8, new in 5cfe963 / f18906f): the
// same checks on the strings the iOS app ships. Android reads res/values (Hebrew) and res/values-en (English) XML;
// iOS ships the same strings, synced from them, in strings/he.json and strings/en.json (AResources.hebrew / .english,
// named "values/<name>" and "values-en/<name>" here as in the Kotlin test). The JSON holds the decoded text, so the
// paragraphs of the privacy text are split at real line breaks where the Kotlin test splits the XML's "\n\n".

final class PlayerTextTests: XCTestCase {
    private let folders: [(name: String, table: AResources.StringTable)] = [
        ("values", AResources.hebrew),
        ("values-en", AResources.english),
    ]

    /** Every string the app ships in Hebrew (values) and English (values-en). */
    private func strings() -> [(first: String, second: String)] {
        var all: [(first: String, second: String)] = []
        for folder in folders {
            for name in folder.table.strings.keys.sorted() {
                all.append((first: "\(folder.name)/\(name)", second: folder.table.strings[name] ?? ""))
            }
        }
        return all
    }

    func testNoStringTellsTheTeamWhatToDoBeforeRelease() {
        let notes = ["before store release", "before release", "before play release", "לפני פרסום בחנות", "todo", "fixme",
                     "lorem ipsum"]
        let found = strings().filter { pair in notes.contains { pair.second.lowercased().contains($0) } }
        XCTAssertTrue(found.isEmpty, found.map { "\($0.first) \($0.second)" }.joined(separator: "\n"))
    }

    /** Owner, 2026-12-02: failed online actions show a short message, never Firebase's own text or its name. */
    func testOnlineProblemMessagesExistInBothLanguagesWithoutTheServersName() {
        let names = ["offline", "room_unavailable", "server_not_answering", "something_wrong"].map { "minik_swish_online_\($0)" }
        let all = strings()
        for folder in folders {
            for name in names {
                let text = all.first { $0.first == "\(folder.name)/\(name)" }?.second
                let shown = text ?? ""
                XCTAssertTrue(!shown.kotlinIsBlank && shown.range(of: "Firebase", options: .caseInsensitive) == nil,
                              "\(folder.name)/\(name)")
            }
        }
    }

    func testInformationAndPrivacyHasTheSameParagraphsInBothLanguages() {
        let body = strings().filter { $0.first.hasSuffix("/minik_swish_info_privacy_body") }
        XCTAssertEqual(body.count, 2)
        guard body.count == 2 else { return }
        XCTAssertEqual(body[0].second.components(separatedBy: "\n\n").count,
                       body[1].second.components(separatedBy: "\n\n").count)
    }
}
