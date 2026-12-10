import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/QuestionTopicCatalogTest.kt (Android 35474fa: Bagrut's topics, Psychometric, SAT,
// the "every topic" setting, the exam button names, 200 questions in every packaged bank; 3f61e74 / 57034b1: the
// "New AI fields" heading under Programming with its seven topics): the same cases and numbers.
// `File("src/main/assets", path).isFile` is AResources.assetExists(path) (the app's Res/assets folder, synced from
// Android's assets), and `File(assets, "question_banks/topics").listFiles()` is AResources.listAssets. Kotlin sets are
// KLinkedSets (compared as sets); `setOf(...)` of subjects is compared as a Swift Set.

final class QuestionTopicCatalogTests: XCTestCase {
    private typealias Catalog = QuestionTopicCatalog

    private func keys(_ keys: String...) -> KLinkedSet<String> { return KLinkedSet(keys) }
    private func topics(_ keys: String...) -> [QuestionTopic] { return keys.map { Catalog.find($0)! } }
    private var programmingKeys: [String] { return Catalog.all.filter { $0.category == .PROGRAMMING }.map { $0.key } }
    private var scienceKeys: [String] { return Catalog.all.filter { $0.category == .SCIENCE }.map { $0.key } }

    private let bagrutKeys = ["matriculation_math", "bagrut_english", "bagrut_hebrew", "bagrut_literature",
                              "bagrut_bible", "bagrut_history", "bagrut_civics", "bagrut_geography"]
    private let psychometricKeys = ["psy_verbal", "psy_quantitative", "psy_english"]
    private let satKeys = ["sat_math", "sat_reading_writing"]
    private let aiJobKeys = ["prog_aijob_orchestrator", "prog_aijob_guardian", "prog_aijob_inference_economics",
                             "prog_aijob_physical_ai", "prog_aijob_loop_engineer", "prog_aijob_gtm_engineer", "prog_aijob_fde"]

    /** Subjects' banks from before topics existed (not under topics/): they always ship. */
    private var oneBankKeys: [String] {
        return Catalog.all.filter { !$0.englishAsset.hasPrefix("question_banks/en/topics/") }.map { $0.key }
    }

    /** Topic banks finished when sub-topics were introduced; the others may still be being written. */
    private var finished: [String] { return programmingKeys + ["sci_physics", "sci_chemistry"] + oneBankKeys }

    func testKeysAreUniqueAndEveryTopicHasItsOwnSavedLevel() {
        XCTAssertEqual(Catalog.all.count, Catalog.allKeys.count)
        XCTAssertEqual(Catalog.all.count, Set(Catalog.all.map { $0.difficultyKey }).count)
        XCTAssertEqual(31, programmingKeys.count)
        XCTAssertEqual(
            ["sci_physics", "sci_chemistry", "sci_biology", "sci_astronomy", "sci_physics_paradoxes",
             "sci_math_paradoxes", "sci_thought_paradoxes"],
            scienceKeys
        )
        for key in programmingKeys + scienceKeys { XCTAssertEqual(key, Catalog.find(key)!.difficultyKey) }
    }

    func testSubjectsThatStayOneTopicKeepTheirBankAndTheirSavedLevelKey() {
        let expected: [(QuestionCategory, String, String)] = [
            (.GENERAL_KNOWLEDGE, "general_knowledge.xml", "GENERAL_KNOWLEDGE"),
            (.AI, "artificial_intelligence.xml", "ARTIFICIAL_INTELLIGENCE"),
            (.HISTORY, "history.xml", "HISTORY"),
            (.ENGLISH, "english.xml", "ENGLISH"),
            (.KIDS_ARITHMETIC, "arithmetic.xml", "ARITHMETIC"),
            (.MATH, "mathematics.xml", "MATHEMATICS")
        ]
        for (category, file, difficultyKey) in expected {
            let topics = Catalog.topicsOf(category)
            XCTAssertEqual(1, topics.count, category.name)   // Kotlin `single()`
            let only = topics[0]
            XCTAssertEqual(category.name.lowercased(), only.key)
            XCTAssertEqual("question_banks/en/\(file)", only.englishAsset)
            XCTAssertEqual(difficultyKey, only.difficultyKey)
            XCTAssertEqual(category.labelFor("en"), only.labelFor("en"))
            XCTAssertEqual(category.labelFor("he"), only.labelFor("he"))
        }
        XCTAssertEqual("question_banks/words.xml", Catalog.find("english")!.hebrewAsset)
        XCTAssertTrue(Catalog.find("english")!.hebrewAssetIsWordList)
    }

    func testEveryTopicBankExistsInBothLanguagesForTheFinishedTopics() throws {
        for topic in Catalog.all {
            let hebrew = AResources.assetExists(topic.hebrewAsset)
            let english = AResources.assetExists(topic.englishAsset)
            XCTAssertEqual(hebrew, english, "\(topic.key): both language banks or neither")
            if finished.contains(topic.key) {
                XCTAssertTrue(hebrew, "\(topic.key): \(topic.hebrewAsset)")
            }
        }
        let packaged = try XCTUnwrap(AResources.listAssets("question_banks/topics"))
            .filter { $0.hasSuffix(".xml") }
            .map { String($0.dropLast(4)) }
        let unknown = packaged.filter { !Catalog.allKeys.contains($0) }
        XCTAssertTrue(unknown.isEmpty, "Topic banks the catalog does not list: \(unknown)")
    }

    /**
     * A packaged bank is offered in the picker, and the owner wants 200 questions in every topic offered. Banks are
     * written while the app is being worked on, so one that lands short fails here. Learn English in Hebrew asks
     * from the word list, and kids arithmetic already has 439 questions, so they are left out.
     */
    func testEveryPackagedTopicBankHas200Questions() throws {
        var short: [String] = []
        for topic in Catalog.all where topic.category != .KIDS_ARITHMETIC {
            let banks = topic.hebrewAssetIsWordList ? [topic.englishAsset] : [topic.hebrewAsset, topic.englishAsset]
            for bank in banks where AResources.assetExists(bank) {
                // Kotlin `Regex("<question ").findAll(bank.readText()).count()`.
                let questions = String(decoding: try AResources.openAsset(bank), as: UTF8.self)
                    .components(separatedBy: "<question ").count - 1
                if questions < 200 { short.append("\(bank): \(questions)") }
            }
        }
        XCTAssertTrue(short.isEmpty, "Banks with fewer than 200 questions: \(short)")
    }

    func testPickerHidesTheOldAstronomyAndParadoxSubjects() {
        XCTAssertEqual(
            [QuestionCategory.GENERAL_KNOWLEDGE, .PROGRAMMING, .SCIENCE, .AI, .HISTORY, .ENGLISH, .KIDS_ARITHMETIC, .MATH,
             .MATRICULATION_MATH, .PSYCHOMETRIC, .SAT],
            Catalog.pickerSubjects
        )
        XCTAssertTrue(Catalog.all.allSatisfy { $0.category.inPicker })
        XCTAssertEqual(topics("sci_astronomy"), Catalog.topicsOf(QuestionCategory.ASTRONOMY))
        XCTAssertEqual(
            topics("sci_physics_paradoxes", "sci_math_paradoxes", "sci_thought_paradoxes"),
            Catalog.topicsOf(QuestionCategory.PARADOX)
        )
    }

    func testProgrammingGroupsListTheirTopicsInOrderAndShareJavaAndPython() {
        func group(_ g: ProgrammingGroup) -> [String] { return Catalog.topicsIn(g).map { $0.key } }
        XCTAssertEqual(
            ["prog_html", "prog_css", "prog_javascript", "prog_typescript", "prog_react", "prog_angular",
             "prog_vue", "prog_svelte"],
            group(.WEB)
        )
        XCTAssertEqual(["prog_kotlin", "prog_swift", "prog_java", "prog_flutter", "prog_react_native"], group(.MOBILE))
        XCTAssertEqual(["prog_java", "prog_csharp", "prog_cpp", "prog_nodejs", "prog_python", "prog_sql"], group(.SERVER))
        XCTAssertEqual(["prog_python", "prog_bash"], group(.SCRIPTS))
        XCTAssertEqual(["prog_unity", "prog_threejs", "prog_blender"], group(.GAMES))
        XCTAssertEqual(["prog_basics", "prog_ai_coding"], group(.GENERAL))
        XCTAssertEqual(aiJobKeys, group(.AI_JOBS))
        for topic in Catalog.all {
            XCTAssertEqual(topic.category == .PROGRAMMING, !topic.groups.isEmpty, topic.key)
        }
        // One topic each, even where it is listed twice.
        XCTAssertEqual(1, Catalog.all.filter { $0.key == "prog_java" }.count)
        XCTAssertEqual(Set(programmingKeys), Set(ProgrammingGroup.allCases.flatMap { Catalog.topicsIn($0) }.map { $0.key }))
    }

    func testLabelsInBothLanguages() {
        XCTAssertEqual("Web", ProgrammingGroup.WEB.labelFor("en"))
        XCTAssertEqual("פיתוח אתרים", ProgrammingGroup.WEB.labelFor("he"))
        XCTAssertEqual("כללי", ProgrammingGroup.GENERAL.labelFor("he"))
        XCTAssertEqual("Programming basics & interviews", Catalog.find("prog_basics")!.labelFor("en"))
        XCTAssertEqual("יסודות תכנות וראיונות", Catalog.find("prog_basics")!.labelFor("he"))
        XCTAssertEqual("C#", Catalog.find("prog_csharp")!.labelFor("he"))
        XCTAssertEqual("New AI fields", ProgrammingGroup.AI_JOBS.labelFor("en"))
        XCTAssertEqual("תחומי בינה מלאכותית חדשים", ProgrammingGroup.AI_JOBS.labelFor("he"))
        XCTAssertEqual(
            ["AI orchestration", "AI control and evals", "Token economics", "Physical AI", "Agent loops",
             "GTM engineering", "Forward deployed engineering"],
            aiJobKeys.map { Catalog.find($0)!.labelFor("en") }
        )
        XCTAssertEqual(
            ["תזמור סוכני AI", "בקרה והערכה של AI", "כלכלת טוקנים", "בינה מלאכותית פיזית",
             "לולאות סוכנים (Loop)", "הנדסת GTM", "הנדסת FDE"],
            aiJobKeys.map { Catalog.find($0)!.labelFor("he") }
        )
        XCTAssertEqual("פרדוקסים של מחשבה", Catalog.find("sci_thought_paradoxes")!.labelFor("he"))
        for topic in Catalog.all {
            // Kotlin `Regex("[֐-׿]").containsMatchIn(...)`.
            XCTAssertFalse(topic.labelFor("en").unicodeScalars.contains { (0x0590...0x05FF).contains($0.value) }, topic.key)
            XCTAssertFalse(topic.labelFor("he").kotlinIsBlank, topic.key)
        }
    }

    /**
     * Owner, 2026-12-05: the new AI fields, each a Programming topic of its own under its own heading, after
     * "AI coding tools".
     */
    func testEachNewAiJobIsItsOwnProgrammingTopicUnderItsOwnHeading() {
        let jobs = aiJobKeys.map { Catalog.find($0)! }   // Kotlin `topics(*aiJobKeys.toTypedArray())`
        let programming = QuestionCategory.PROGRAMMING
        XCTAssertEqual(ProgrammingGroup.AI_JOBS, ProgrammingGroup.allCases.last)
        XCTAssertEqual(
            Catalog.all.firstIndex(of: Catalog.find("prog_ai_coding")!)! + 1,
            Catalog.all.firstIndex(of: jobs.first!)!
        )
        for job in jobs {
            XCTAssertEqual(programming, job.category, job.key)
            XCTAssertEqual([ProgrammingGroup.AI_JOBS], job.groups, job.key)
            XCTAssertEqual("question_banks/topics/\(job.key).xml", job.hebrewAsset)
            XCTAssertEqual("question_banks/en/topics/\(job.key).xml", job.englishAsset)
            XCTAssertEqual(job.key, job.difficultyKey, job.key)
            // My progress finds each role from its question ids (no key is the start of another).
            XCTAssertEqual(job.key, ProgressTopics.topicOf("\(job.key)_007", programming)?.key, job.key)
        }
        XCTAssertEqual("prog_ai_coding", ProgressTopics.topicOf("prog_ai_coding_007", programming)?.key)
        // Players who chose every topic, or the whole of Programming, get them; a saved list of single topics does not.
        let everyOld = Catalog.savedSelection(keysBeforeAllSetting, nil, nil)
        XCTAssertTrue(aiJobKeys.allSatisfy { everyOld.contains($0) })
        let everyTopic = Catalog.savedSelection(["prog_java"], nil, true)
        XCTAssertTrue(aiJobKeys.allSatisfy { everyTopic.contains($0) })
        let wholeProgramming = Catalog.savedSelection(nil, ["PROGRAMMING"], nil)
        XCTAssertTrue(aiJobKeys.allSatisfy { wholeProgramming.contains($0) })
        let single = Catalog.savedSelection(["prog_ai_coding"], nil, false)
        XCTAssertTrue(single.elements.allSatisfy { !aiJobKeys.contains($0) })
        // Online rooms carry them as topic keys under the Programming subject.
        let room = Catalog.selectionOf(["prog_aijob_fde", "prog_aijob_guardian"], ["PROGRAMMING"])
        XCTAssertEqual(keys("prog_aijob_guardian", "prog_aijob_fde"), room.keys)
        XCTAssertEqual(Set([programming]), Set(room.categories.elements))
        // Chosen alone, the home button names the roles.
        let finishedKeys = finished
        let available = Catalog.all.filter { finishedKeys.contains($0.key) }
        XCTAssertEqual(
            ["Agent loops", "GTM engineering"],
            Catalog.summaryNames(keys("prog_aijob_gtm_engineer", "prog_aijob_loop_engineer"), available, "en")
        )
    }

    func testFirstRunAfterTheUpdateTurnsSavedSubjectsIntoTheirTopics() {
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection(nil, nil, nil))
        XCTAssertEqual(KLinkedSet(programmingKeys), Catalog.savedSelection(nil, ["PROGRAMMING"], nil))
        XCTAssertEqual(KLinkedSet(scienceKeys), Catalog.savedSelection(nil, ["SCIENCE"], nil))
        XCTAssertEqual(keys("sci_astronomy", "history"), Catalog.savedSelection(nil, ["ASTRONOMY", "HISTORY"], nil))
        XCTAssertEqual(
            keys("sci_physics_paradoxes", "sci_math_paradoxes", "sci_thought_paradoxes"),
            Catalog.savedSelection(nil, ["PARADOX"], nil)
        )
        XCTAssertEqual(keys("general_knowledge"), Catalog.savedSelection(nil, ["GENERAL_KNOWLEDGE", "NOT_A_SUBJECT"], nil))
        // Empty or unknown means every topic, as before.
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection(nil, [], nil))
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection(nil, ["NOT_A_SUBJECT"], nil))
    }

    func testSavedTopicsWinOverTheOldSubjectSetting() {
        XCTAssertEqual(keys("prog_java"), Catalog.savedSelection(["prog_java", "prog_gone"], ["HISTORY"], nil))
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection(["prog_gone"], ["HISTORY"], nil))
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection([], ["HISTORY"], nil))
    }

    /** The 38 topic keys of main e27a082, the last version without the "every topic" setting. */
    private let keysBeforeAllSetting = [
        "general_knowledge", "prog_html", "prog_css", "prog_javascript", "prog_typescript", "prog_react",
        "prog_angular", "prog_vue", "prog_svelte", "prog_kotlin", "prog_swift", "prog_java", "prog_flutter",
        "prog_react_native", "prog_csharp", "prog_cpp", "prog_nodejs", "prog_python", "prog_sql", "prog_bash",
        "prog_unity", "prog_threejs", "prog_blender", "prog_basics", "prog_ai_coding", "sci_physics", "sci_chemistry",
        "sci_biology", "sci_astronomy", "sci_physics_paradoxes", "sci_math_paradoxes", "sci_thought_paradoxes", "ai",
        "history", "english", "kids_arithmetic", "math", "matriculation_math"
    ]

    func testEveryTopicStaysEveryTopicWhenTopicsAreAdded() {
        XCTAssertEqual(38, Set(keysBeforeAllSetting).count)
        XCTAssertTrue(keysBeforeAllSetting.allSatisfy { Catalog.allKeys.contains($0) })
        // Saved as "every topic": every topic of this version, also ones a saved list does not name.
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection(keysBeforeAllSetting, nil, true))
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection(["prog_java"], nil, true))
        // Saved as a list by this version: exactly that list, even when it holds every older topic.
        XCTAssertEqual(KLinkedSet(keysBeforeAllSetting), Catalog.savedSelection(keysBeforeAllSetting, nil, false))
        XCTAssertEqual(keys("prog_java", "history"), Catalog.savedSelection(["prog_java", "history"], nil, false))
    }

    func testAChoiceOfEveryTopicSavedBeforeTheSettingMeansEveryTopic() {
        // Saved by an older version (no setting yet): all 38 topics of that time is every topic.
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection(keysBeforeAllSetting, nil, nil))
        XCTAssertEqual(Catalog.allKeys, Catalog.savedSelection(keysBeforeAllSetting + ["prog_gone"], nil, nil))
        // One topic unticked: the player's list stays.
        let allButOne = keysBeforeAllSetting.filter { $0 != "sci_biology" }
        XCTAssertEqual(KLinkedSet(allButOne), Catalog.savedSelection(allButOne, nil, nil))
        // The old subject setting is read as before.
        XCTAssertEqual(KLinkedSet(programmingKeys), Catalog.savedSelection(nil, ["PROGRAMMING"], nil))
    }

    func testEveryOfferedTopicChosenIsSavedAsEveryTopic() {
        let finishedKeys = finished
        let offered = Catalog.all.filter { finishedKeys.contains($0.key) }
        let offeredKeys = KLinkedSet(offered.map { $0.key })
        XCTAssertTrue(Catalog.choosesAll(offeredKeys, offered))
        XCTAssertTrue(Catalog.choosesAll(Catalog.allKeys, offered))
        // Topics whose banks are not written yet do not count.
        XCTAssertTrue(Catalog.choosesAll(KLinkedSet(offeredKeys.elements.filter { $0 != "bagrut_english" }), offered))
        XCTAssertFalse(Catalog.choosesAll(KLinkedSet(offeredKeys.elements.filter { $0 != "prog_java" }), offered))
        XCTAssertFalse(Catalog.choosesAll(keys("history"), offered))
        // The same choice is what the home button calls "Topics: all".
        XCTAssertNil(Catalog.summaryNames(offeredKeys, offered, "en"))
    }

    func testRoomsPreferTopicsAndOldRoomsStillWork() {
        let newRoom = Catalog.selectionOf(["prog_java", "sci_physics"], ["PROGRAMMING", "SCIENCE"])
        XCTAssertEqual(keys("prog_java", "sci_physics"), newRoom.keys)
        XCTAssertEqual(Set([QuestionCategory.PROGRAMMING, .SCIENCE]), Set(newRoom.categories.elements))
        let oldRoom = Catalog.selectionOf(nil, ["ASTRONOMY", "GENERAL_KNOWLEDGE"])
        XCTAssertEqual(keys("general_knowledge", "sci_astronomy"), oldRoom.keys)
        XCTAssertEqual(Set([QuestionCategory.GENERAL_KNOWLEDGE, .SCIENCE]), Set(oldRoom.categories.elements))
        // Topics from a newer app version: fall back to the subjects, then to everything.
        XCTAssertEqual(keys("history"), Catalog.selectionOf(["hist_future"], ["HISTORY"]).keys)
        XCTAssertEqual(Catalog.allKeys, Catalog.selectionOf([], []).keys)
        XCTAssertEqual(keys("prog_java"), Catalog.selectionOf(topicKeys: nil, categoryNames: nil, fallback: topics("prog_java")).keys)
    }

    func testMatchesWithoutSubjectsAskNoQuestions() {
        let league = TripleShotGameConfig(playerName: "p", selectedCategories: KLinkedSet<QuestionCategory>())
        XCTAssertTrue(league.selectedTopics.isEmpty)
        let java = TripleShotGameConfig(
            playerName: "p",
            selectedCategories: KLinkedSet([QuestionCategory.PROGRAMMING]),
            selectedTopicKeys: keys("prog_java")
        )
        XCTAssertEqual(topics("prog_java"), java.selectedTopics)
        let olderArguments = TripleShotGameConfig(playerName: "p", selectedCategories: KLinkedSet([QuestionCategory.PROGRAMMING]))
        XCTAssertEqual(programmingKeys, olderArguments.selectedTopics.map { $0.key })
        // A new config defends at the default level.
        XCTAssertEqual(DefenseLevel.NORMAL, olderArguments.defenseLevel)
    }

    func testPlayableSkipsTopicsWhoseBanksAreNotWrittenYet() {
        let shipped = Set(topics("sci_physics", "sci_chemistry", "prog_java", "history"))
        XCTAssertEqual(topics("prog_java"), Catalog.playable(topics("prog_java", "sci_biology")) { shipped.contains($0) })
        // Only unwritten Science topics: the written ones of the same subject play instead.
        XCTAssertEqual(topics("sci_physics", "sci_chemistry"), Catalog.playable(topics("sci_astronomy")) { shipped.contains($0) })
        XCTAssertEqual(
            topics("prog_java", "sci_physics", "sci_chemistry", "history"),
            Catalog.playable([QuestionTopic]()) { shipped.contains($0) }
        )
    }

    func testHomeButtonNamesSubjectsWhenWholeAndTopicsOtherwise() {
        let finishedKeys = finished
        let available = Catalog.all.filter { finishedKeys.contains($0.key) }
        let everyKey = KLinkedSet(available.map { $0.key })
        XCTAssertNil(Catalog.summaryNames(everyKey, available, "en"))
        XCTAssertNil(Catalog.summaryNames(Catalog.allKeys, available, "en"))
        XCTAssertEqual(["Java", "Python"], Catalog.summaryNames(keys("prog_python", "prog_java"), available, "en"))
        var programmingAndMore = KLinkedSet(programmingKeys)
        programmingAndMore.addAll(keys("sci_physics", "history"))
        XCTAssertEqual(["Programming", "Physics", "History"], Catalog.summaryNames(programmingAndMore, available, "en"))
        XCTAssertEqual(["מדע"], Catalog.summaryNames(keys("sci_physics", "sci_chemistry"), available, "he"))
    }

    func testBagrutListsItsTopicsInOrderAndItsMathsKeepsTheOldBankAndSavedLevel() {
        XCTAssertEqual(bagrutKeys, Catalog.topicsOf(QuestionCategory.MATRICULATION_MATH).map { $0.key })
        XCTAssertEqual(QuestionCategory.MATRICULATION_MATH, QuestionCategory(rawValue: "MATRICULATION_MATH"))
        XCTAssertEqual("בגרויות", QuestionCategory.MATRICULATION_MATH.labelFor("he"))
        XCTAssertEqual("Bagrut (Israeli matriculation)", QuestionCategory.MATRICULATION_MATH.labelFor("en"))
        let maths = Catalog.find("matriculation_math")!
        XCTAssertEqual("question_banks/bagrut_mathematics.xml", maths.hebrewAsset)
        XCTAssertEqual("question_banks/en/bagrut_mathematics.xml", maths.englishAsset)
        XCTAssertEqual("BAGRUT_MATHEMATICS", maths.difficultyKey)
        XCTAssertEqual("Math", maths.labelFor("en"))
        XCTAssertEqual("מתמטיקה", maths.labelFor("he"))
        XCTAssertFalse(maths.hebrewAssetIsWordList)
    }

    func testNewExamTopicsHaveTheirOwnBanksLevelsAndLabels() {
        XCTAssertEqual(psychometricKeys, Catalog.topicsOf(QuestionCategory.PSYCHOMETRIC).map { $0.key })
        XCTAssertEqual(satKeys, Catalog.topicsOf(QuestionCategory.SAT).map { $0.key })
        let labels: [(String, String, String)] = [
            ("bagrut_english", "English", "אנגלית"),
            ("bagrut_hebrew", "Hebrew language", "לשון"),
            ("bagrut_literature", "Literature", "ספרות"),
            ("bagrut_bible", "Bible", "תנ״ך"),
            ("bagrut_history", "History", "היסטוריה"),
            ("bagrut_civics", "Civics", "אזרחות"),
            ("bagrut_geography", "Geography", "גיאוגרפיה"),
            ("psy_verbal", "Verbal reasoning", "חשיבה מילולית"),
            ("psy_quantitative", "Quantitative reasoning", "חשיבה כמותית"),
            ("psy_english", "English", "אנגלית"),
            ("sat_math", "Math", "מתמטיקה"),
            ("sat_reading_writing", "Reading and writing", "קריאה וכתיבה")
        ]
        for (key, english, hebrew) in labels {
            let topic = Catalog.find(key)!
            XCTAssertEqual(english, topic.labelFor("en"), key)
            XCTAssertEqual(hebrew, topic.labelFor("he"), key)
            XCTAssertEqual("question_banks/topics/\(key).xml", topic.hebrewAsset)
            XCTAssertEqual("question_banks/en/topics/\(key).xml", topic.englishAsset)
            XCTAssertEqual(key, topic.difficultyKey)
            XCTAssertTrue(topic.groups.isEmpty, key)
        }
        XCTAssertEqual("פסיכומטרי", QuestionCategory.PSYCHOMETRIC.labelFor("he"))
        XCTAssertEqual("Psychometric exam", QuestionCategory.PSYCHOMETRIC.labelFor("en"))
        XCTAssertEqual("SAT", QuestionCategory.SAT.labelFor("he"))
        XCTAssertEqual("SAT", QuestionCategory.SAT.labelFor("en"))
    }

    /** tools/build_topic_bank.py picks a topic's question mode from the part of its key before the first "_". */
    func testNewTopicKeysStartWithTheirSubjectPrefix() {
        let prefixes: [(QuestionCategory, String)] = [(.MATRICULATION_MATH, "bagrut_"), (.PSYCHOMETRIC, "psy_"), (.SAT, "sat_")]
        for (subject, prefix) in prefixes {
            for topic in Catalog.topicsOf(subject) where topic.key != "matriculation_math" {
                XCTAssertTrue(topic.key.hasPrefix(prefix), topic.key)
            }
        }
    }

    /** The home button names chosen topics without their subject, so no two of those names may be the same. */
    func testHomeButtonNamesTellTheExamsApart() {
        for language in ["en", "he"] {
            let names = Catalog.all.map { $0.buttonLabelFor(language) }
            XCTAssertEqual(names.count, Set(names).count, language)
            for topic in Catalog.all {
                let otherSubjects = Catalog.pickerSubjects.filter { $0 != topic.category }.map { $0.labelFor(language) }
                XCTAssertFalse(otherSubjects.contains(topic.buttonLabelFor(language)), topic.key)
            }
        }
        let exams = Catalog.topicsOf([QuestionCategory.MATRICULATION_MATH, .PSYCHOMETRIC, .SAT])
        XCTAssertEqual(
            ["Bagrut English", "Psychometric English", "SAT math"],
            Catalog.summaryNames(keys("bagrut_english", "psy_english", "sat_math"), exams, "en")
        )
        XCTAssertEqual(
            ["מתמטיקה לבגרות", "היסטוריה לבגרות", "אנגלית לפסיכומטרי", "מתמטיקה ל-SAT"],
            Catalog.summaryNames(keys("matriculation_math", "bagrut_history", "psy_english", "sat_math"), exams, "he")
        )
        // Names no other topic uses stay as they are.
        XCTAssertEqual(["Bible", "Verbal reasoning"], Catalog.summaryNames(keys("bagrut_bible", "psy_verbal"), exams, "en"))
        XCTAssertEqual("English", Catalog.find("bagrut_english")!.labelFor("en"))
    }

    /** Ordinals seed HORSE questions and order subjects; the subjects that existed keep theirs. */
    func testNewSubjectsComeAfterBagrutAndTheOlderSubjectsKeepTheirPlaces() {
        XCTAssertEqual(
            ["GENERAL_KNOWLEDGE", "PROGRAMMING", "SCIENCE", "ASTRONOMY", "PARADOX", "AI", "HISTORY", "ENGLISH",
             "KIDS_ARITHMETIC", "MATH", "MATRICULATION_MATH", "PSYCHOMETRIC", "SAT"],
            QuestionCategory.allCases.map { $0.name }
        )
        XCTAssertEqual(
            bagrutKeys + psychometricKeys + satKeys,
            Catalog.all.suffix(bagrutKeys.count + psychometricKeys.count + satKeys.count).map { $0.key }
        )
    }

    func testSubjectsWithSeveralTopicsListThemEvenWhenOnlyOneShips() {
        let listed = Catalog.pickerSubjects.filter { Catalog.listsTopics($0) }
        XCTAssertEqual([QuestionCategory.PROGRAMMING, .SCIENCE, .MATRICULATION_MATH, .PSYCHOMETRIC, .SAT], listed)
    }

    func testExamTopicsWithoutBanksAreNotPlayedAndArriveWithTheirBanks() {
        let finishedKeys = finished
        let shippedList = Catalog.all.filter { finishedKeys.contains($0.key) }
        let shipped = Set(shippedList)
        // Only Bagrut's maths ships: a choice of Bagrut English plays Bagrut maths.
        XCTAssertEqual(topics("matriculation_math"), Catalog.playable(topics("bagrut_english")) { shipped.contains($0) })
        XCTAssertEqual(topics("prog_java"), Catalog.playable(topics("bagrut_english", "prog_java")) { shipped.contains($0) })
        // No Psychometric bank yet: every shipped topic plays.
        XCTAssertEqual(shippedList, Catalog.playable(topics("psy_verbal")) { shipped.contains($0) })
        XCTAssertFalse(Catalog.playable(Catalog.all) { shipped.contains($0) }.contains { $0.category == .SAT })
        // Once a bank ships, the topic plays.
        let withVerbal = shipped.union(topics("psy_verbal"))
        XCTAssertEqual(topics("psy_verbal"), Catalog.playable(topics("psy_verbal", "psy_english")) { withVerbal.contains($0) })
        // A new install selects every topic, so new banks are chosen as they ship.
        let fresh = Catalog.savedSelection(nil, nil, nil)
        XCTAssertTrue((bagrutKeys + psychometricKeys + satKeys).allSatisfy { fresh.contains($0) })
        XCTAssertEqual(
            ["History", "Bagrut (Israeli matriculation)"],
            Catalog.summaryNames(keys("history", "matriculation_math"), shippedList, "en")
        )
    }

    func testRoomsAndSavedChoicesCarryTheNewSubjects() {
        let room = Catalog.selectionOf(["psy_verbal", "sat_math", "bagrut_bible"], ["PSYCHOMETRIC", "SAT"])
        XCTAssertEqual(keys("bagrut_bible", "psy_verbal", "sat_math"), room.keys)
        XCTAssertEqual(Set([QuestionCategory.MATRICULATION_MATH, .PSYCHOMETRIC, .SAT]), Set(room.categories.elements))
        // An older room or setting names only the subject: every Bagrut topic (only the shipped ones play).
        XCTAssertEqual(KLinkedSet(bagrutKeys), Catalog.selectionOf(nil, ["MATRICULATION_MATH"]).keys)
        XCTAssertEqual(KLinkedSet(bagrutKeys), Catalog.savedSelection(nil, ["MATRICULATION_MATH"], nil))
        XCTAssertEqual(keys("matriculation_math"), Catalog.savedSelection(["matriculation_math"], nil, nil))
        XCTAssertEqual(KLinkedSet(satKeys), Catalog.savedSelection(nil, ["SAT"], nil))
    }

    func testSubjectsTakeTurnsAndTheirTopicsTakeTurns() {
        let chosen = topics("prog_java", "prog_python", "prog_kotlin", "history", "sci_physics")
        let rotation = QuestionTopicRotation(topics: chosen, seed: 42)
        let asked = (0..<300).map { rotation.topicAt($0) }
        // Three subjects: every run of three questions has one of each.
        for start in stride(from: 0, to: asked.count, by: 3) {
            XCTAssertEqual(3, Set(asked[start..<min(start + 3, asked.count)].map { $0.category }).count)
        }
        XCTAssertEqual(100, asked.filter { $0.key == "history" }.count)
        XCTAssertEqual(100, asked.filter { $0.key == "sci_physics" }.count)
        for key in ["prog_java", "prog_python", "prog_kotlin"] {
            let n = asked.filter { $0.key == key }.count
            XCTAssertTrue(n >= 33 && n <= 34, key)
        }
        XCTAssertEqual(Set(chosen), Set((0..<rotation.period).map { rotation.topicAt($0) }))
    }

    func testOnlyJavaAndPythonAlternate() {
        let rotation = QuestionTopicRotation(topics: topics("prog_java", "prog_python"), seed: 7)
        let asked = (0..<10).map { rotation.topicAt($0).key }
        for i in 0..<(asked.count - 1) { XCTAssertNotEqual(asked[i], asked[i + 1]) }
        XCTAssertEqual(5, asked.filter { $0 == "prog_java" }.count)
    }

    func testRotationDependsOnlyOnTheSeed() {
        let chosen = Catalog.all
        func order(_ seed: Int64) -> [String] {
            let r = QuestionTopicRotation(topics: chosen, seed: seed)
            return (0..<80).map { r.topicAt($0).key }
        }
        XCTAssertEqual(order(5), order(5))
        XCTAssertTrue(Set((Int64(1)...Int64(20)).map { order($0) }).count > 1)
        // Every subject still gets its turn when every topic is chosen.
        let firstRound = order(5).prefix(Catalog.pickerSubjects.count)
        XCTAssertEqual(Catalog.pickerSubjects.count, Set(firstRound.map { Catalog.find($0)!.category }).count)
    }
}
