import XCTest
@testable import MinikPlus

/// The shared wiring of the plus-catch games (Sources/PlusCatch): each child keeps their own place in every game,
/// in each learned language apart (Android a9a3f88), because ChildProfileStore swaps these keys with the learner.
final class PlusCatchHubTests: XCTestCase {
    func testEveryGameKeepsItsPlacePerChildAndLanguage() {
        let names = PlusCatchGames.learnerKeys.map(\.name)
        XCTAssertEqual(names.count, Set(names).count, "no key twice")
        XCTAssertEqual(names.count, 8 + 2 + 8, "catch games 4x2, Big · Small · Equal 2, the bridges 2x2x2")
        for language in ["he", "en"] {
            XCTAssertEqual(names.filter { $0.hasSuffix(".\(language)") }.count, 9, language)
        }
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let keys = Set(ChildProfileStoredKey.learnerKeys(for: product))
            XCTAssertTrue(keys.isSuperset(of: CatchGameStoredKeys.learnerKeys), "\(product)")
            XCTAssertTrue(keys.isSuperset(of: BigSmallEqualStoredKeys.learnerKeys), "\(product)")
            XCTAssertTrue(keys.isSuperset(of: SequenceBridgeStoredKeys.learnerKeys), "\(product)")
        }
    }
}
