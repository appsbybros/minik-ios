import XCTest
@testable import MinikPlus

final class ActivityCatalogTests: XCTestCase {
    func testMinikPlusUsesSharedLanguageCatalogAndNoMathCatalog() {
        let configuration = ProductConfiguration.configuration(for: .minikPlus)

        XCTAssertEqual(configuration.contentDomain, .language)
        XCTAssertTrue(configuration.allowsLearnedLanguage(.english))
        XCTAssertTrue(configuration.allowsLearnedLanguage(.hebrew))
        XCTAssertEqual(
            languageActivityKinds(in: ActivityCatalog.languageSections(for: configuration)),
            Set(LanguageActivityKind.productionKinds)
        )
        XCTAssertEqual(
            ActivityCatalog.languageSections(for: configuration).map(\.id),
            LanguageActivityKind.sections.map(\.id)
        )
        XCTAssertEqual(
            ActivityCatalog.languageSections(for: configuration).map(\.activities),
            LanguageActivityKind.sections.map(\.activities)
        )
        XCTAssertTrue(ActivityCatalog.mathSections(for: configuration, levelID: .m3).isEmpty)
    }

    func testMinikPlusEnglishUsesSameSharedLanguageCatalogAndNoMathCatalog() {
        let configuration = ProductConfiguration.configuration(for: .minikPlusEnglish)
        let plusConfiguration = ProductConfiguration.configuration(for: .minikPlus)

        XCTAssertEqual(configuration.contentDomain, .language)
        XCTAssertTrue(configuration.allowsLearnedLanguage(.english))
        XCTAssertFalse(configuration.allowsLearnedLanguage(.hebrew))
        XCTAssertEqual(
            languageActivityKinds(in: ActivityCatalog.languageSections(for: configuration)),
            Set(LanguageActivityKind.productionKinds)
        )
        XCTAssertEqual(
            ActivityCatalog.languageSections(for: configuration).map(\.activities),
            ActivityCatalog.languageSections(for: plusConfiguration).map(\.activities)
        )
        XCTAssertTrue(ActivityCatalog.mathSections(for: configuration, levelID: .m3).isEmpty)
    }

    func testTicTacToeIsAJustForFunGameInBothLanguageProductsOnly() throws {
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let configuration = ProductConfiguration.configuration(for: product)
            let games = try XCTUnwrap(
                ActivityCatalog.languageSections(for: configuration).first { $0.id == "games" }
            )

            XCTAssertTrue(games.activities.contains(.ticTacToe))
            XCTAssertEqual(LanguageActivityKind.ticTacToe.title, "Tic-Tac-Toe")
            XCTAssertEqual(LanguageActivityKind.ticTacToe.subtitle, "Just for Fun")
        }

        let mathConfiguration = ProductConfiguration.configuration(for: .minikMath)
        XCTAssertTrue(ActivityCatalog.languageSections(for: mathConfiguration).isEmpty)
        XCTAssertFalse(
            ActivityCatalog.productGameSections(for: mathConfiguration)
                .flatMap(\.activities)
                .isEmpty
        )

        // The session API has no LanguageIdentifier input. Learned-language
        // selection therefore cannot alter game rules, marks, or difficulty.
        let session = TicTacToeSession()
        XCTAssertEqual(session.level, .adaptive)
        XCTAssertEqual(session.childMark, .cross)
    }

    /// Android dfa827a (PlusMenu): the categories in order, a category with no cards left out
    /// (Learning to Read waits for the Magic Lab), Games as it was, and Letter Bridge, Letter Tower,
    /// Letter Soccer and the Toy Store also in their categories.
    func testThePlusMenuHasAndroidsCategoriesWithTheCopiedGames() throws {
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let configuration = ProductConfiguration.configuration(for: product)
            let sections = ActivityCatalog.languageSections(for: configuration)
            XCTAssertEqual(sections.map(\.id), ["letters", "words", "math", "thinking", "games"])
            XCTAssertEqual(sections.map(\.activities), [
                [.learn, .firstLetterPictures, .firstLetterChoices, .letterPairs, .letterBridge, .rhymes, .syllables],
                [.imageToWord, .wordToImage, .wordBuild, .tower, .soccer],
                [.toyStore],
                [.oddOneOut, .opposites],
                [.letterBridge, .toyStore, .soccer, .tower, .wordMemory, .ticTacToe]
            ])
            // Flash Cards and Mixed Practice left the menu; their code stays.
            XCTAssertFalse(sections.flatMap(\.activities).contains(.wordCards))
            XCTAssertFalse(sections.flatMap(\.activities).contains(.mixed))
            XCTAssertFalse(ActivityCatalog.isLanguageActivity(.wordCards, availableIn: configuration))
            XCTAssertFalse(ActivityCatalog.isLanguageActivity(.mixed, availableIn: configuration))
            XCTAssertTrue(configuration.isOn(.playReminders))
        }
        XCTAssertEqual(PlusMenu.Section.allCases.map(\.rawValue), ["letters", "words", "reading", "math", "thinking", "games"])
        XCTAssertTrue(PlusMenu.reading.isEmpty)
    }

    /// Android PLUS_FEATURES: each switched practice leaves every place it is in (its category and
    /// Games); a category left with nothing is not shown; Flash Cards and Mixed Practice come back
    /// at the end of Words when their switch is on.
    func testEachPlusSwitchTakesItsPracticeOutOfEveryPlace() throws {
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let configuration = ProductConfiguration.configuration(for: product)
            XCTAssertTrue(configuration.showsLetterBridge)
            XCTAssertTrue(configuration.showsToyStore)

            let noBridge = configuration.settingNewGames(letterBridge: false, toyStore: true)
            XCTAssertFalse(ActivityCatalog.languageSections(for: noBridge).flatMap(\.activities).contains(.letterBridge))
            XCTAssertEqual(
                ActivityCatalog.languageSections(for: noBridge).first { $0.id == "games" }?.activities,
                [.toyStore, .soccer, .tower, .wordMemory, .ticTacToe]
            )
            XCTAssertFalse(ActivityCatalog.isLanguageActivity(.letterBridge, availableIn: noBridge))
            XCTAssertTrue(ActivityCatalog.isLanguageActivity(.toyStore, availableIn: noBridge))

            let noStore = configuration.settingNewGames(letterBridge: true, toyStore: false)
            let noStoreSections = ActivityCatalog.languageSections(for: noStore)
            XCTAssertEqual(noStoreSections.map(\.id), ["letters", "words", "thinking", "games"])
            XCTAssertEqual(
                noStoreSections.first { $0.id == "games" }?.activities,
                [.letterBridge, .soccer, .tower, .wordMemory, .ticTacToe]
            )
            XCTAssertFalse(ActivityCatalog.isLanguageActivity(.toyStore, availableIn: noStore))

            let noThinking = configuration.setting(.oddOneOut, on: false).setting(.opposites, on: false)
            XCTAssertEqual(ActivityCatalog.languageSections(for: noThinking).map(\.id), ["letters", "words", "math", "games"])

            let noLetterGames = configuration.setting(.rhymes, on: false).setting(.syllables, on: false)
            XCTAssertEqual(
                ActivityCatalog.languageSections(for: noLetterGames).first?.activities,
                [.learn, .firstLetterPictures, .firstLetterChoices, .letterPairs, .letterBridge]
            )

            let withOldCards = configuration.setting(.mixedPractice, on: true).setting(.flashCards, on: true)
            XCTAssertEqual(
                ActivityCatalog.languageSections(for: withOldCards).first { $0.id == "words" }?.activities,
                [.imageToWord, .wordToImage, .wordBuild, .tower, .soccer, .mixed, .wordCards]
            )
        }
        for product in [ProductVariant.minikMath, .minikPingPong] {
            let configuration = ProductConfiguration.configuration(for: product)
            XCTAssertFalse(configuration.showsLetterBridge)
            XCTAssertFalse(configuration.showsToyStore)
            XCTAssertTrue(configuration.plusFeatures.isEmpty)
            XCTAssertTrue(ActivityCatalog.languageSections(for: configuration).isEmpty)
        }
        XCTAssertEqual(LanguageActivityKind.letterBridge.rawValue, "letterBridge")
        XCTAssertEqual(LanguageActivityKind.toyStore.rawValue, "toyStore")
        XCTAssertEqual(LanguageActivityKind.rhymes.rawValue, "rhymes")
        XCTAssertEqual(LanguageActivityKind.opposites.rawValue, "opposites")
        XCTAssertEqual(LanguageActivityKind.oddOneOut.rawValue, "oddOneOut")
        XCTAssertEqual(LanguageActivityKind.syllables.rawValue, "syllables")
        XCTAssertEqual(LanguageActivityKind.letterBridge.title, "Minik's Letter Bridge")
        XCTAssertEqual(LanguageActivityKind.toyStore.title, "Minik's Toy Store")
    }

    /// The letter forms' place depends on the learned language (Android PlusMenu.letters); until
    /// that game is on iOS both lists are the same.
    func testTheLettersListIsTheSameForBothLearnersUntilLetterFormsArrive() {
        XCTAssertEqual(PlusMenu.letters(learnsEnglish: true), PlusMenu.letters(learnsEnglish: false))
    }

    func testMinikMathExposesPingPongOutsideMathCurriculumCatalog() {
        let configuration = ProductConfiguration.configuration(for: .minikMath)
        let productGames = ActivityCatalog.productGameSections(for: configuration)
            .flatMap(\.activities)

        XCTAssertEqual(productGames, [.pingPong])
        XCTAssertEqual(ProductGameKind.pingPong.title, "Ping Pong")
        XCTAssertFalse(MathActivityKind.allCases.map(\.rawValue).contains("pingPong"))
        XCTAssertTrue(ActivityCatalog.productGameSections(
            for: ProductConfiguration.configuration(for: .minikPlus)
        ).isEmpty)
    }

    func testMinikMathCatalogUsesTheCentralStageCapabilityPolicy() {
        let configuration = ProductConfiguration.configuration(for: .minikMath)

        XCTAssertEqual(configuration.contentDomain, .math)
        XCTAssertTrue(ActivityCatalog.languageSections(for: configuration).isEmpty)

        for level in MathCurriculumPolicy.runnableLevels {
            let sections = ActivityCatalog.mathSections(
                for: configuration,
                levelID: level.id
            )
            XCTAssertEqual(
                mathActivityKinds(in: sections),
                Set(MathProductionActivityID.allCases.filter {
                    $0.curriculumRole == .curriculum
                })
            )
            XCTAssertTrue(sections.allSatisfy { !$0.activities.isEmpty })
        }
    }

    func testMinikMathCatalogPreservesAllTwelveEducationalIdentitiesAtEveryLevel() {
        let configuration = ProductConfiguration.configuration(for: .minikMath)

        XCTAssertEqual(
            mathActivityKinds(in: ActivityCatalog.mathSections(
                for: configuration,
                levelID: .m1
            )),
            Set(MathProductionActivityID.allCases.filter { $0.curriculumRole == .curriculum })
        )
        XCTAssertEqual(
            mathActivityKinds(in: ActivityCatalog.mathSections(
                for: configuration,
                levelID: .m2
            )),
            Set(MathProductionActivityID.allCases.filter { $0.curriculumRole == .curriculum })
        )
    }

    func testMinikMathM3CatalogPreservesEveryProductIdentity() {
        let configuration = ProductConfiguration.configuration(for: .minikMath)

        XCTAssertEqual(
            mathActivityKinds(in: ActivityCatalog.mathSections(
                for: configuration,
                levelID: .m3
            )),
            Set(MathProductionActivityID.allCases.filter { $0.curriculumRole == .curriculum })
        )
    }

    func testEveryCanonicalMathLevelKeepsAllProductIdentitiesVisible() {
        let configuration = ProductConfiguration.configuration(for: .minikMath)
        for level in MathCurriculumPolicy.levels {
            XCTAssertEqual(
                mathActivityKinds(in: ActivityCatalog.mathSections(
                    for: configuration,
                    levelID: level.id
                )),
                Set(MathProductionActivityID.allCases.filter { $0.curriculumRole == .curriculum })
            )
        }
    }

    private func languageActivityKinds(
        in sections: [ActivitySection<LanguageActivityKind>]
    ) -> Set<LanguageActivityKind> {
        Set(sections.flatMap(\.activities))
    }

    private func mathActivityKinds(
        in sections: [ActivitySection<MathProductionActivityID>]
    ) -> Set<MathProductionActivityID> {
        Set(sections.flatMap(\.activities))
    }
}
