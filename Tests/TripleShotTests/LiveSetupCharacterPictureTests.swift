import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ui/LiveSetupCharacterPictureTest.kt (Android 35474fa, new in d1323d4): the same cases.
// - A drawable here is its resource name (ADrawableRes is a String), so Android's reflection over the R.drawable
//   fields (`names`) is the name itself, and "every R.drawable" is the bundle's drawable table (AResources.drawables,
//   from Res/drawable-sizes.json) plus the generated TripleShot/Res/R.swift.
// - The screen check reads the Swift port of ui/TripleShotLiveSetupFragment.kt and the folder check walks the Res/
//   folder of the repository, both found through #filePath (skipped where the sources are not on disk); the bundle's
//   Res/ folder (AResources.resURL) is walked as well.
// - `characterPicture(profile.id)?.let(::setImageResource)` is
//   `if let picture = TripleShotLiveSetupFragment.characterPicture(characterId: profile.id) { image.setImageResource(picture) }`.

/**
 * Every character card in Create Live room shows the character's real picture, the same one as the other character
 * lists (2026-12-05: Maya and Rooza showed the letters "M" and "R", from placeholder portraits).
 */
final class LiveSetupCharacterPictureTests: XCTestCase {
    private let placeholderPrefix = "live_character_"

    /** The repository's root, three folders up from this file. */
    private var repositoryRoot: URL {
        return URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func files(under folder: URL) -> [URL] {
        guard let walk = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil) else { return [] }
        return walk.compactMap { $0 as? URL }
    }

    func testEveryCardShowsTheCharactersOwnPicture() throws {
        let cards = TripleShotCharacterRoster.humanSelectable()
        let ids = cards.map { $0.id }
        XCTAssertTrue(ids.contains("woman_dark") && ids.contains("rooza"), "\(ids)")
        for profile in cards {
            let picture = try XCTUnwrap(TripleShotLiveSetupFragment.characterPicture(characterId: profile.id), profile.id)
            XCTAssertEqual(TripleShotCharacterVisualCatalog.previewResId(characterId: profile.id), picture, profile.id)
            XCTAssertTrue(AResources.drawableExists(picture), "\(profile.id) shows \(picture), which is not in the bundle")
            XCTAssertFalse(picture.hasPrefix(placeholderPrefix), "\(profile.id) shows the placeholder \(picture)")
        }
    }

    func testNoTwoCharactersShareAPicture() {
        var owners: [String: [String]] = [:]
        for profile in TripleShotCharacterRoster.humanSelectable() {
            let picture = TripleShotLiveSetupFragment.characterPicture(characterId: profile.id) ?? "nil"
            owners[picture, default: []].append(profile.id)
        }
        let shared = owners.filter { $0.value.count > 1 }
        XCTAssertTrue(shared.isEmpty, "characters with the same picture: \(shared)")
    }

    func testTheScreenNoLongerUsesThePlaceholderPortraits() throws {
        let url = repositoryRoot.appendingPathComponent("TripleShot/UI/TripleShotLiveSetupFragment.swift")
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw XCTSkip("The Swift sources are not on this machine (\(url.path)).")
        }
        let source = try String(contentsOf: url, encoding: .utf8)
        XCTAssertFalse(source.contains("R.drawable.\(placeholderPrefix)"))
        XCTAssertFalse(source.contains("placeholderDrawable"))
        XCTAssertTrue(source.contains(
            "if let picture = TripleShotLiveSetupFragment.characterPicture(characterId: profile.id) { image.setImageResource(picture) }"
        ))
        // The whole figure in the square, not its middle cut out.
        XCTAssertTrue(source.contains("image.scaleType = AImageView.ScaleType.FIT_CENTER"))
    }

    func testThePlaceholderPortraitsAreDeleted() throws {
        // The ten live_character_*.webp files (letters "M", "R", "32", ... and four copies of real art) had no user left.
        XCTAssertTrue(AResources.drawables.keys.filter { $0.hasPrefix(placeholderPrefix) }.isEmpty)
        let bundled = files(under: AResources.resURL).filter { $0.lastPathComponent.hasPrefix(placeholderPrefix) }
        XCTAssertTrue(bundled.isEmpty, "left in the bundle: \(bundled)")
        let res = repositoryRoot.appendingPathComponent("TripleShot/Res", isDirectory: true)
        let rSwift = res.appendingPathComponent("R.swift")
        guard FileManager.default.fileExists(atPath: rSwift.path) else {
            throw XCTSkip("The Swift sources are not on this machine (\(rSwift.path)).")
        }
        XCTAssertFalse(try String(contentsOf: rSwift, encoding: .utf8).contains(placeholderPrefix))
        let left = files(under: res).filter { $0.lastPathComponent.hasPrefix(placeholderPrefix) }
        XCTAssertTrue(left.isEmpty, "left: \(left)")
    }
}
