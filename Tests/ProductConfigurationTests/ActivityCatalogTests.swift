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

    /// Android dfa827a (PlusMenu) with every game the ports brought: the categories in order, Games as it
    /// was, and Letter Bridge, Letter Tower, Letter Soccer and the Toy Store also in their categories.
    func testThePlusMenuHasAndroidsCategoriesWithTheCopiedGames() throws {
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let configuration = ProductConfiguration.configuration(for: product)
            let sections = ActivityCatalog.languageSections(for: configuration)
            XCTAssertEqual(sections.map(\.id), ["letters", "words", "reading", "math", "thinking", "games"])
            XCTAssertEqual(sections.map(\.activities), [
                [.learn, .catchLetters, .firstLetterPictures, .firstLetterChoices, .letterPairs, .letterBridge, .rhymes,
                 .syllables, .letterForms],
                [.imageToWord, .wordToImage, .wordBuild, .tower, .soccer],
                [.magicLab],
                [.catchNumbers, .numberBridge, .shapeBridge, .bigSmallEqual, .toyStore, .catchShapes],
                [.oddOneOut, .opposites, .cinema],
                [.letterBridge, .toyStore, .soccer, .tower, .wordMemory, .ticTacToe]
            ])
            // Twenty-six practices, thirty cards (four games copied into their categories).
            XCTAssertEqual(Set(sections.flatMap(\.activities)).count, 26)
            XCTAssertEqual(sections.flatMap(\.activities).count, 30)
            // Flash Cards and Mixed Practice left the menu; their code stays.
            XCTAssertFalse(sections.flatMap(\.activities).contains(.wordCards))
            XCTAssertFalse(sections.flatMap(\.activities).contains(.mixed))
            XCTAssertFalse(ActivityCatalog.isLanguageActivity(.wordCards, availableIn: configuration))
            XCTAssertFalse(ActivityCatalog.isLanguageActivity(.mixed, availableIn: configuration))
            XCTAssertTrue(configuration.isOn(.playReminders))
        }
        XCTAssertEqual(PlusMenu.Section.allCases.map(\.rawValue), ["letters", "words", "reading", "math", "thinking", "games"])
        XCTAssertEqual(PlusMenu.reading, [.magicLab])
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
            XCTAssertEqual(
                noStoreSections.first { $0.id == "math" }?.activities,
                [.catchNumbers, .numberBridge, .shapeBridge, .bigSmallEqual, .catchShapes]
            )
            XCTAssertEqual(
                noStoreSections.first { $0.id == "games" }?.activities,
                [.letterBridge, .soccer, .tower, .wordMemory, .ticTacToe]
            )
            XCTAssertFalse(ActivityCatalog.isLanguageActivity(.toyStore, availableIn: noStore))

            // A category left with nothing is not shown.
            let noMath = [PlusFeature.catchNumbers, .numberBridge, .shapeBridge, .bigSmallEqual, .catchShapes]
                .reduce(noStore) { $0.setting($1, on: false) }
            XCTAssertEqual(ActivityCatalog.languageSections(for: noMath).map(\.id), ["letters", "words", "reading", "thinking", "games"])

            let noThinking = configuration.setting(.oddOneOut, on: false).setting(.opposites, on: false)
                .setting(.cinema, on: false)
            XCTAssertEqual(ActivityCatalog.languageSections(for: noThinking).map(\.id), ["letters", "words", "reading", "math", "games"])

            let noReading = configuration.setting(.magicLab, on: false)
            XCTAssertEqual(ActivityCatalog.languageSections(for: noReading).map(\.id), ["letters", "words", "math", "thinking", "games"])
            XCTAssertFalse(ActivityCatalog.isLanguageActivity(.magicLab, availableIn: noReading))

            let noLetterGames = [PlusFeature.rhymes, .syllables, .catchLetters, .letterForms]
                .reduce(configuration) { $0.setting($1, on: false) }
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
        // The new games' activity ids are the ones their progress reporting uses.
        for game in CatchGameKind.allCases {
            let activity = LanguageActivityKind(rawValue: String(CatchGameProgressReporting.activityID(game).rawValue.dropFirst(9)))
            XCTAssertNotNil(activity, "\(game)")
        }
        XCTAssertEqual(BigSmallEqualProgressReporting.activityID.rawValue, "language." + LanguageActivityKind.bigSmallEqual.rawValue)
        XCTAssertEqual(SequenceBridgeProgressReporting.activityID(for: .numbers).rawValue, "language." + LanguageActivityKind.numberBridge.rawValue)
        XCTAssertEqual(SequenceBridgeProgressReporting.activityID(for: .shapes).rawValue, "language." + LanguageActivityKind.shapeBridge.rawValue)
        XCTAssertEqual(LanguageActivityKind.magicLab.rawValue, "magicLab")
        XCTAssertEqual(LanguageActivityKind.cinema.rawValue, "cinema")
        XCTAssertEqual(LanguageActivityKind.letterBridge.title, "Minik's Letter Bridge")
        XCTAssertEqual(LanguageActivityKind.toyStore.title, "Minik's Toy Store")
    }

    /// The letter forms' place depends on the learned language (Android PlusMenu.letters): UPPER and lower case
    /// right after Catch the Letters for a child who learns English, print and cursive last for one who learns
    /// Hebrew.
    func testTheLetterFormsFollowTheLearnedLanguage() {
        XCTAssertEqual(PlusMenu.letters(learnsEnglish: true), [
            .learn, .catchLetters, .letterForms, .firstLetterPictures, .firstLetterChoices, .letterPairs, .letterBridge,
            .rhymes, .syllables
        ])
        XCTAssertEqual(PlusMenu.letters(learnsEnglish: false), [
            .learn, .catchLetters, .firstLetterPictures, .firstLetterChoices, .letterPairs, .letterBridge, .rhymes,
            .syllables, .letterForms
        ])
        let english = ActivityCatalog.languageSections(for: .configuration(for: .minikPlusEnglish), learnsEnglish: true)
        XCTAssertEqual(english.first.map { Array($0.activities.prefix(3)) }, [.learn, .catchLetters, .letterForms])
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
