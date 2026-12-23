import XCTest
@testable import MinikPlus

/// Android LearningRulesTest, LearningCodecTest, LearningScreenTest, LearningFocusTest and LearningDetailsTest
/// (856ec95, 1013d4b, a560ac0): the judgement, the saved text, the screen's choices, the focused rounds and an
/// area's details, with the same cases and numbers.
final class LearningProgressRulesTests: XCTestCase {
    private var clock: Int64 = 1_000_000
    private let bet = LearningItem(area: .letters, skill: LearningSkill.letterByEar, item: "ב")

    private func answer(
        _ item: String, _ right: Bool, firstTry: Bool = true, helped: Bool = false, chosen: String? = nil,
        area: LearningArea = .letters, skill: String = LearningSkill.letterByEar, game: LearningGame = .catchLetters,
        lang: String = "he", areas: [LearningArea]? = nil
    ) -> LearningAnswer {
        LearningAnswer(
            game: game, areas: areas ?? [area], skill: skill, item: item, right: right, firstTry: firstTry,
            helped: helped, lang: lang, chosen: chosen
        )
    }

    private func play(_ profile: inout LearningProfile, _ times: Int, _ make: () -> LearningAnswer) {
        for _ in 0 ..< times {
            clock += 1
            profile.add(make(), time: clock)
        }
    }

    func testANewChildHasNothingToJudge() {
        let profile = LearningProfile()
        let summary = LearningRules.summary(profile, .letters)
        XCTAssertFalse(summary.practised)
        XCTAssertEqual(summary.judgement.mastery, .notEnough)
        XCTAssertNil(summary.judgement.percent)
        XCTAssertTrue(LearningRules.recommendations(profile).isEmpty)
    }

    func testFewerThanFiveIndependentTriesIsNotEnough() {
        var profile = LearningProfile()
        play(&profile, 4) { answer("ב", false, chosen: "כ") }
        let judgement = LearningRules.judgeItem(profile, bet)
        XCTAssertEqual(judgement.mastery, .notEnough)
        XCTAssertEqual(judgement.tries, 4)
        XCTAssertTrue(LearningRules.recommendations(profile).isEmpty, "never a recommendation from too little")
    }

    func testOneMistakeIsNeverWorthStrengthening() {
        var profile = LearningProfile()
        play(&profile, 4) { answer("ב", true) }
        play(&profile, 1) { answer("ב", false, chosen: "כ") }
        let judgement = LearningRules.judgeItem(profile, bet)
        XCTAssertEqual(judgement.percent, 80)
        XCTAssertEqual(judgement.mastery, .learning)
    }

    func testThresholdsGiveTheFourStates() {
        func mastery(_ right: Int, _ wrong: Int) -> LearningMastery {
            var profile = LearningProfile()
            play(&profile, right) { answer("ב", true) }
            play(&profile, wrong) { answer("ב", false, chosen: "כ") }
            return LearningRules.judgeItem(profile, bet).mastery
        }
        XCTAssertEqual(mastery(9, 1), .good)
        XCTAssertEqual(mastery(17, 3), .learning)
        XCTAssertEqual(mastery(6, 4), .learning)
        XCTAssertEqual(mastery(5, 5), .strengthen)
    }

    func testOnlyTheLastTenIndependentTriesCount() {
        var profile = LearningProfile()
        play(&profile, 10) { answer("ב", false, chosen: "כ") }
        play(&profile, 10) { answer("ב", true) }
        let judgement = LearningRules.judgeItem(profile, bet)
        XCTAssertEqual(judgement.percent, 100)
        XCTAssertEqual(judgement.mastery, .good)
        XCTAssertTrue(LearningRules.recommendations(profile).isEmpty)
        XCTAssertTrue(LearningRules.patterns(profile, bet).isEmpty)
    }

    func testRetriesAndHelpAreKeptButNotJudged() {
        var profile = LearningProfile()
        play(&profile, 6) { answer("ב", true, firstTry: false) }
        play(&profile, 6) { answer("ב", true, helped: true) }
        XCTAssertEqual(profile.attempts(bet).count, 12)
        XCTAssertEqual(LearningRules.judgeItem(profile, bet).mastery, .notEnough)
        play(&profile, 5) { answer("ב", false, chosen: "כ") }
        XCTAssertEqual(LearningRules.judgeItem(profile, bet).mastery, .strengthen)
    }

    func testTheSameLetterWrongAgainAndAgainMakesAPatternAndARecommendation() {
        var profile = LearningProfile()
        play(&profile, 3) { answer("ב", true) }
        play(&profile, 4) { answer("ב", false, chosen: "כ") }
        play(&profile, 1) { answer("ב", false, chosen: "ד") }
        let patterns = LearningRules.patterns(profile, bet)
        XCTAssertEqual(patterns.count, 1)
        XCTAssertEqual(patterns.first?.chosen, "כ")
        XCTAssertEqual(patterns.first?.times, 4)
        let recs = LearningRules.recommendations(profile)
        XCTAssertEqual(recs.count, 1)
        XCTAssertEqual(recs.first?.items, ["ב", "כ"])
        XCTAssertEqual(recs.first?.pattern?.chosen, "כ")
        XCTAssertEqual(recs.first?.game, .catchLetters)
        XCTAssertEqual(recs.first?.lang, "he")
    }

    func testTwoMistakesWithTheSameChoiceAreNotYetAPattern() {
        var profile = LearningProfile()
        play(&profile, 3) { answer("ב", true) }
        play(&profile, 2) { answer("ב", false, chosen: "כ") }
        play(&profile, 2) { answer("ב", false, chosen: "פ") }
        XCTAssertTrue(LearningRules.patterns(profile, bet).isEmpty)
    }

    func testAtMostThreeRecommendationsOnePerArea() {
        var profile = LearningProfile()
        for letter in ["ב", "ג", "ד"] { play(&profile, 5) { answer(letter, false, chosen: "ה") } }
        play(&profile, 5) {
            answer("7", false, chosen: "1", area: .math, skill: LearningSkill.numberByEar, game: .catchNumbers)
        }
        play(&profile, 5) { answer("i", false, chosen: "o", area: .reading, skill: LearningSkill.vowels, game: .magicLab) }
        play(&profile, 5) { answer("b", false, chosen: "d", area: .english, lang: "en") }
        let recs = LearningRules.recommendations(profile)
        XCTAssertEqual(recs.count, 3)
        XCTAssertEqual(Set(recs.map(\.area)).count, recs.count, "one per area")
        if let letters = recs.first(where: { $0.area == .letters }) {
            XCTAssertEqual(letters.items.count, 2, "two letters named together")
        }
    }

    func testASuggestionInTwoAreasIsShownOnce() {
        var profile = LearningProfile()
        play(&profile, 6) {
            answer("5", false, chosen: "7", area: .math, skill: LearningSkill.numberByEar, game: .catchNumbers,
                   lang: "en", areas: [.math, .english])
        }
        let recs = LearningRules.recommendations(profile)
        XCTAssertEqual(recs.count, 1)
        XCTAssertEqual(recs.first?.items, ["5", "7"])
    }

    func testOnlyTheAreasShownGetRecommendations() {
        var profile = LearningProfile()
        play(&profile, 5) { answer("b", false, chosen: "d", area: .english, lang: "en") }
        XCTAssertTrue(LearningRules.recommendations(profile, areas: [.letters]).isEmpty)
        XCTAssertEqual(LearningRules.recommendations(profile, areas: [.english]).count, 1)
    }

    func testAChildWhoPractisesOneAreaOnlyHasTheOthersNotPractised() {
        var profile = LearningProfile()
        play(&profile, 12) { answer("5", true, area: .math, skill: LearningSkill.numberByEar) }
        XCTAssertTrue(LearningRules.summary(profile, .math).practised)
        for area in LearningArea.allCases where area != .math {
            XCTAssertFalse(LearningRules.summary(profile, area).practised, area.key)
        }
    }

    func testAnAreaIsJudgedFromAllItsItemsTogether() {
        var profile = LearningProfile()
        for letter in "אבגדהוזחטיכל" {
            clock += 1
            profile.add(answer(String(letter), true), time: clock)
        }
        XCTAssertEqual(LearningRules.judgeItem(profile, bet).mastery, .notEnough)
        let area = LearningRules.summary(profile, .letters)
        XCTAssertEqual(area.judgement.percent, 100)
        XCTAssertEqual(area.judgement.mastery, .good)
    }

    func testANumberHeardInEnglishCountsForMathAndEnglish() {
        var profile = LearningProfile()
        play(&profile, 6) {
            answer("5", true, area: .math, skill: LearningSkill.numberByEar, game: .catchNumbers, lang: "en",
                   areas: [.math, .english])
        }
        XCTAssertEqual(LearningRules.summary(profile, .math).judgement.percent, 100)
        XCTAssertEqual(LearningRules.summary(profile, .english).judgement.percent, 100)
    }

    func testTheTrendShowsTheStartAndNow() {
        var profile = LearningProfile()
        for _ in 0 ..< 10 {
            play(&profile, 1) { answer("ב", true) }
            play(&profile, 1) { answer("ג", false, chosen: "ז") }
        }
        XCTAssertNil(LearningRules.trend(profile, .letters), "not before enough answers came after them")
        for _ in 0 ..< 10 {
            play(&profile, 1) { answer("ב", true) }
            play(&profile, 1) { answer("ג", true) }
        }
        let trend = LearningRules.trend(profile, .letters)
        XCTAssertEqual(trend?.firstPercent, 50)
        XCTAssertEqual(trend?.nowPercent, 100)
    }

    func testEachItemKeepsABoundedRecord() {
        var profile = LearningProfile()
        play(&profile, 50) { answer("ב", true) }
        XCTAssertEqual(profile.attempts(bet).count, LearningConfig.default.keepPerItem)
        XCTAssertEqual(profile.areas[.letters]?.independent, 50)
    }

    func testThresholdsLiveInTheConfig() {
        var strict = LearningConfig.default
        strict.good = 95
        var profile = LearningProfile()
        play(&profile, 9) { answer("ב", true) }
        play(&profile, 1) { answer("ב", false, chosen: "כ") }
        XCTAssertEqual(LearningRules.judgeItem(profile, bet).mastery, .good)
        XCTAssertEqual(LearningRules.judgeItem(profile, bet, config: strict).mastery, .learning)
    }

    // MARK: LearningCodecTest

    func testARecordSurvivesSaving() {
        var profile = LearningProfile()
        profile.add(LearningAnswer(
            game: .catchLetters, areas: [.letters], skill: LearningSkill.letterByEar, item: "ב", right: false,
            firstTry: true, helped: false, lang: "he", chosen: "כ", level: 3, responseMs: 1830
        ), time: 10)
        profile.add(LearningAnswer(
            game: .catchNumbers, areas: [.math, .english], skill: LearningSkill.numberByEar, item: "29", right: true,
            firstTry: false, helped: true, lang: "en"
        ), time: 20)
        profile.add(LearningAnswer(
            game: .magicLab, areas: [.reading], skill: LearningSkill.readWords, item: "a\tb%c\nd", right: false,
            firstTry: true, helped: false, lang: "he", chosen: "x\ty"
        ), time: 30)
        let back = LearningCodec.decode(LearningCodec.encode(profile))
        XCTAssertEqual(Set(profile.items.keys), Set(back.items.keys))
        for (key, attempts) in profile.items {
            XCTAssertEqual(back.attempts(key), attempts, key.item)
        }
        XCTAssertEqual(profile.areas, back.areas)
    }

    func testABrokenOrUnknownFileGivesAnEmptyOrPartialRecord() {
        XCTAssertTrue(LearningCodec.decode(nil).isEmpty)
        XCTAssertTrue(LearningCodec.decode("").isEmpty)
        XCTAssertTrue(LearningCodec.decode("not a record").isEmpty)
        let partial = LearningCodec.decode(
            "LP1\nI\tletters\tletter_by_ear\tב\n12\t3\tcatch_letters\the\t1\t-1\t\nZ\tsomething new\n"
                + "I\tplanets\tx\ty\n13\t1\tg\the\t0\t-1\t\nbroken line\n"
        )
        XCTAssertEqual(partial.items.count, 1)
        XCTAssertEqual(partial.attempts(bet).count, 1)
    }
}

final class LearningProgressScreenTests: XCTestCase {
    private var clock: Int64 = 1_000_000

    private func letter(_ item: String, _ right: Bool, chosen: String? = nil) -> LearningAnswer {
        LearningAnswer(
            game: .catchLetters, areas: [.letters], skill: LearningSkill.letterByEar, item: item, right: right,
            firstTry: true, helped: false, lang: "he", chosen: chosen
        )
    }

    private func profile(_ times: Int, _ make: () -> LearningAnswer) -> LearningProfile {
        var profile = LearningProfile()
        for _ in 0 ..< times {
            clock += 1
            profile.add(make(), time: clock)
        }
        return profile
    }

    func testTheEnglishOnlyAppHasFiveAreas() {
        XCTAssertEqual(LearningScreen.areas(englishOnly: false).count, 6)
        let english = LearningScreen.areas(englishOnly: true)
        XCTAssertEqual(english.count, 5)
        XCTAssertFalse(english.contains(.english))
        XCTAssertFalse(LearningScreen.judgedAreas(englishOnly: false).contains(.feelings))
        XCTAssertEqual(LearningScreen.areas(englishOnly: false).first, .letters, "the cards keep Android's order")
    }

    func testTheSmallCardsCountOnlyTheLastDays() {
        let daily: [String: (right: Int, wrong: Int)] = [
            "20261101": (100, 0), "20261210": (8, 2), "20261215": (9, 1)
        ]
        let seconds: [String: Int64] = ["20261101": 6000, "20261210": 600, "20261215": 1200]
        let summary = LearningScreen.practiceSummary(daily: daily, seconds: seconds, since: "20261117")
        XCTAssertEqual(summary.accuracy, 85)
        XCTAssertEqual(summary.answers, 20)
        XCTAssertEqual(summary.minutesPerDay, 15)
        XCTAssertEqual(summary.daysPlayed, 2)
    }

    func testNoAnswersNoNumbers() {
        let none = LearningScreen.practiceSummary(daily: [:], seconds: ["20261215": 10], since: "20261117")
        XCTAssertNil(none.accuracy)
        XCTAssertNil(none.minutesPerDay, "10 seconds are not a practice time")
        let short = LearningScreen.practiceSummary(daily: [:], seconds: ["20261215": 40], since: "20261117")
        XCTAssertEqual(short.minutesPerDay, 1, "under a minute shows 1, not 0")
    }

    func testTheMessageFollowsWhatIsKnown() {
        let areas = LearningScreen.judgedAreas(englishOnly: false)
        func state(_ profile: LearningProfile) -> LearningAdviceState {
            LearningScreen.adviceState(
                profile, areas: areas, recommendations: LearningRules.recommendations(profile, areas: areas)
            )
        }
        XCTAssertEqual(state(LearningProfile()), .learningTheChild)
        XCTAssertEqual(state(profile(4) { letter("ב", true) }), .learningTheChild, "4 answers are not enough")
        XCTAssertEqual(state(profile(10) { letter("ב", true) }), .allGood)
        XCTAssertEqual(state(profile(6) { letter("ב", false, chosen: "כ") }), .recommendations)
    }

    func testFilmsAreCountedOnceInEitherLanguage() {
        let films = ["birthday_gift", "first_day_of_school", "new_friend_at_recess", "asking_for_help"]
        XCTAssertEqual(LearningScreen.filmsDone(films, hebrewDone: nil, englishDone: ""), 0)
        XCTAssertEqual(LearningScreen.filmsDone(
            films, hebrewDone: "birthday_gift, asking_for_help", englishDone: "birthday_gift,first_day_of_school,old_film"
        ), 3)
    }

    func testEverySuggestionOpensItsGameOnTheMenu() {
        XCTAssertEqual(LearningScreen.activity(of: .firstLetterChoices), .firstLetterChoices)
        XCTAssertEqual(LearningScreen.activity(of: .buildWord), .wordBuild)
        XCTAssertEqual(LearningScreen.activity(of: .toyStore), .toyStore)
        XCTAssertEqual(LearningScreen.activity(of: .catchLetters), .catchLetters)
        XCTAssertEqual(LearningScreen.activity(of: .letterForms), .letterForms)
        XCTAssertEqual(LearningScreen.activity(of: .catchNumbers), .catchNumbers)
        XCTAssertEqual(LearningScreen.activity(of: .catchShapes), .catchShapes)
        XCTAssertEqual(LearningScreen.activity(of: .magicLab), .magicLab)
        XCTAssertEqual(LearningScreen.activity(of: .bigSmallEqual), .bigSmallEqual)
        XCTAssertEqual(LearningScreen.activity(of: .numberBridge), .numberBridge)
        XCTAssertEqual(LearningScreen.activity(of: .shapeBridge), .shapeBridge)
        XCTAssertEqual(LearningScreen.activity(of: .syllables), .syllables)
        XCTAssertEqual(LearningScreen.activity(of: .rhymes), .rhymes)
        XCTAssertEqual(LearningScreen.activity(of: .opposites), .opposites)
        XCTAssertEqual(LearningScreen.activity(of: .oddOneOut), .oddOneOut)
        XCTAssertEqual(LearningScreen.activity(of: .cinema), .cinema)
        // Every game Learning Progress can suggest is on both Plus apps' menus (Android practiceOf).
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let configuration = ProductConfiguration.configuration(for: product)
            for game in LearningGame.allCases {
                XCTAssertTrue(
                    ActivityCatalog.isLanguageActivity(LearningScreen.activity(of: game), availableIn: configuration),
                    "\(product) \(game)"
                )
            }
        }
        XCTAssertFalse(LearningScreen.needsLanguage(.bigSmallEqual), "Big · Small · Equal is the same in both languages")
        XCTAssertTrue(LearningScreen.needsLanguage(.catchNumbers))
    }

    /// The Cinema and the Magic Lab report as Android (CinemaFragment, MagicLabFragment): a feeling tried again on the
    /// same question is not counted; the lab's own keys come through as they are.
    func testTheCinemaAndTheMagicLabReportAsAndroid() {
        let order = LearningGameReports.cinemaAnswer(CinemaAnswer(
            kind: .order(film: "birthday_gift"), correct: false, firstTry: true, countsInLearningProgress: true,
            language: "he"
        ))
        XCTAssertEqual(order?.game, .cinema)
        XCTAssertEqual(order?.skill, LearningSkill.storyOrder)
        XCTAssertEqual(order?.item, "birthday_gift")
        XCTAssertEqual(order?.right, false)
        let feeling = LearningGameReports.cinemaAnswer(CinemaAnswer(
            kind: .feeling(answer: "happy", chosen: "sad"), correct: false, firstTry: true,
            countsInLearningProgress: true, language: "en"
        ))
        XCTAssertEqual(feeling?.item, "happy")
        XCTAssertEqual(feeling?.chosen, "sad")
        XCTAssertEqual(feeling?.lang, "en")
        XCTAssertNil(LearningGameReports.cinemaAnswer(CinemaAnswer(
            kind: .feeling(answer: "happy", chosen: "sad"), correct: false, firstTry: false,
            countsInLearningProgress: false, language: "en"
        )))
        let lab = LearningGameReports.magicLabAnswer(MagicLabLearningAnswer(
            game: MagicLabLearning.game, areas: [MagicLabLearning.Area.reading], skill: MagicLabLearning.Skill.vowels,
            item: "a", right: false, firstTry: true, helped: false, lang: "he", chosen: "i", level: 2
        ))
        XCTAssertEqual(lab?.game, .magicLab)
        XCTAssertEqual(lab?.areas, [.reading])
        XCTAssertEqual(lab?.chosen, "i")
        XCTAssertEqual(lab?.level, 2)
    }

    // MARK: LearningFocusTest

    private func rec(
        _ game: LearningGame, _ skill: String, _ items: [String], area: LearningArea = .letters, lang: String = "he"
    ) -> LearningRecommendation {
        LearningRecommendation(area: area, skill: skill, items: items, pattern: nil, game: game, lang: lang, score: 3)
    }

    func testOnlyCatchTheLettersTheMagicLabAndTheToyStoresChangeHaveAFocusedRound() {
        let p = LearningProfile()
        XCTAssertEqual(LearningFocus.of(rec(.catchLetters, LearningSkill.letterByEar, ["ב", "כ"]), profile: p)?.items, ["ב", "כ"])
        XCTAssertEqual(LearningFocus.of(rec(.magicLab, LearningSkill.vowels, ["i", "o"], area: .reading), profile: p)?.items, ["i"])
        XCTAssertEqual(
            LearningFocus.of(rec(.toyStore, LearningSkill.subtraction, ["change"], area: .math), profile: p)?.skill,
            LearningSkill.subtraction
        )
        XCTAssertNil(LearningFocus.of(rec(.toyStore, LearningSkill.coins, ["pay"], area: .math), profile: p))
        XCTAssertNil(LearningFocus.of(rec(.catchNumbers, LearningSkill.numberByEar, ["7"], area: .math), profile: p))
        XCTAssertNil(LearningFocus.of(rec(.letterForms, LearningSkill.printCursive, ["ב"]), profile: p))
        XCTAssertNil(LearningFocus.of(rec(.firstLetterChoices, LearningSkill.firstLetter, ["ב"]), profile: p))
    }

    func testAFocusSurvivesBeingPassedAsText() {
        let focus = LearningFocus(game: .catchLetters, skill: LearningSkill.letterByEar, items: ["ב", "כ"], known: ["א", "ש"])
        XCTAssertEqual(LearningFocus.decode(focus.encode()), focus)
        var plain = focus
        plain.known = []
        XCTAssertEqual(LearningFocus.decode(plain.encode()), plain)
        XCTAssertNil(LearningFocus.decode(nil))
        XCTAssertNil(LearningFocus.decode("nonsense"))
    }

    func testTheKnownLettersAreThoseKnownWellInTheSameLanguage() {
        var p = LearningProfile()
        var time: Int64 = 0
        func say(_ item: String, _ right: Bool) {
            p.add(letter(item, right), time: time)
            time += 1
        }
        for index in 0 ..< 6 {
            say("א", true)
            say("ש", true)
            say("ב", true)
            say("ג", index % 2 == 0)
        }
        let known = LearningFocus.knownLetters(p, rec(.catchLetters, LearningSkill.letterByEar, ["ב", "כ"]))
        XCTAssertEqual(Set(known), ["א", "ש"])
    }

    // MARK: LearningDetailsTest

    private func add(
        _ p: inout LearningProfile, _ game: LearningGame, _ area: LearningArea, _ skill: String, _ item: String,
        _ right: Bool, chosen: String? = nil, helped: Bool = false
    ) {
        clock += 1
        p.add(LearningAnswer(
            game: game, areas: [area], skill: skill, item: item, right: right, firstTry: true, helped: helped,
            lang: "he", chosen: chosen
        ), time: clock)
    }

    func testTheBoardHasEveryLetterAndOnlyLettersWithEnoughAnswersHaveAColour() {
        var p = LearningProfile()
        for _ in 0 ..< 5 { add(&p, .catchLetters, .letters, LearningSkill.letterByEar, "ב", true) }
        for _ in 0 ..< 2 { add(&p, .catchLetters, .letters, LearningSkill.letterByEar, "ג", true) }
        let details = LearningDetails.details(p, area: .letters, englishOnly: false)
        XCTAssertEqual(details.board.count, 27)
        let kaf = details.board.firstIndex { $0.item == "כ" } ?? 0
        XCTAssertEqual(details.board[kaf + 1].item, "ך")
        XCTAssertEqual(details.board.first { $0.item == "ב" }?.judgement.mastery, .good)
        XCTAssertEqual(details.board.first { $0.item == "ג" }?.judgement.mastery, .notEnough)
        XCTAssertEqual(details.board.first { $0.item == "ת" }?.judgement.mastery, .notEnough)
        XCTAssertTrue(LearningDetails.details(p, area: .math, englishOnly: false).board.isEmpty)
        XCTAssertEqual(LearningDetails.details(p, area: .letters, englishOnly: true).board.count, 26)
    }

    func testALetterIsJudgedOverAllItsActivitiesAndShowsEachOne() {
        var p = LearningProfile()
        for _ in 0 ..< 3 { add(&p, .catchLetters, .letters, LearningSkill.letterByEar, "ב", true) }
        for _ in 0 ..< 3 { add(&p, .firstLetterChoices, .letters, LearningSkill.firstLetter, "ב", false, chosen: "כ") }
        let board = LearningDetails.details(p, area: .letters, englishOnly: false).board.first { $0.item == "ב" }
        XCTAssertEqual(board?.judgement.tries, 6)
        XCTAssertEqual(board?.judgement.percent, 50)
        let item = LearningDetails.item(p, area: .letters, item: "ב", skill: nil)
        XCTAssertEqual(item.tries, 6)
        XCTAssertEqual(item.bySkill.map { $0.skill }, [LearningSkill.letterByEar, LearningSkill.firstLetter])
        XCTAssertTrue(item.bySkill.allSatisfy { $0.judgement.mastery == .notEnough })
        XCTAssertEqual(item.patterns.map(\.chosen), ["כ"])
        XCTAssertEqual(item.practice?.game, .firstLetterChoices)
        XCTAssertEqual(item.practice?.items, ["ב", "כ"])
    }

    func testAnItemNeverAnsweredHasNoTriesAndNoPracticeButton() {
        let item = LearningDetails.item(LearningProfile(), area: .letters, item: "ת", skill: nil)
        XCTAssertEqual(item.tries, 0)
        XCTAssertNil(item.practice)
        XCTAssertNil(item.judgement.percent)
    }

    func testMathActivitiesListTheirItemsInOrderAndSingleActivitiesDoNot() {
        var p = LearningProfile()
        for number in ["12", "3", "7"] { add(&p, .catchNumbers, .math, LearningSkill.numberByEar, number, true) }
        for range in ["down", "11-20", "1-10"] { add(&p, .numberBridge, .math, LearningSkill.numberOrder, range, true) }
        add(&p, .toyStore, .math, LearningSkill.subtraction, "change", false)
        let skills = LearningDetails.details(p, area: .math, englishOnly: false).skills
        XCTAssertEqual(skills.map(\.skill), [LearningSkill.numberByEar, LearningSkill.numberOrder, LearningSkill.subtraction])
        XCTAssertEqual(skills[0].items.map(\.item), ["3", "7", "12"])
        XCTAssertEqual(skills[1].items.map(\.item), ["1-10", "11-20", "down"])
        XCTAssertTrue(skills[2].items.isEmpty)
        XCTAssertEqual(skills[2].answers, 1)
    }

    func testWordsWithRepeatedMistakesAreListedOnTheWordsDetailsOnly() {
        var p = LearningProfile()
        for _ in 0 ..< 2 { add(&p, .pictureToWord, .words, LearningSkill.readWord, "בננה", false, chosen: "בית") }
        add(&p, .pictureToWord, .words, LearningSkill.readWord, "כלב", false)
        add(&p, .buildWord, .words, LearningSkill.buildWord, "בננה", false)
        let words = LearningDetails.details(p, area: .words, englishOnly: false).repeatedWords
        XCTAssertEqual(words.map { $0.word }, ["בננה"])
        XCTAssertEqual(words.map { $0.mistakes }, [3])
    }

    func testReadingCountsTheVoicesHelpAndFeelingsAreCountedWithoutAScore() {
        var p = LearningProfile()
        add(&p, .magicLab, .reading, LearningSkill.vowels, "a", true, helped: true)
        add(&p, .magicLab, .reading, LearningSkill.vowels, "a", true)
        let reading = LearningDetails.details(p, area: .reading, englishOnly: false)
        XCTAssertEqual(reading.voiceHelped, 1)
        XCTAssertEqual(reading.voiceAll, 2)
        var f = LearningProfile()
        f.add(LearningAnswers.cinemaFeelingAnswer(feeling: "sad", chosen: "happy", firstTry: true, lang: "he"), time: 1)
        f.add(LearningAnswers.cinemaFeelingAnswer(feeling: "sad", chosen: "sad", firstTry: false, lang: "he"), time: 2)
        f.add(LearningAnswers.cinemaOrderAnswer(film: "gift", right: true, firstTry: true, lang: "he"), time: 3)
        f.add(LearningAnswers.cinemaOrderAnswer(film: "rain", right: false, firstTry: true, lang: "he"), time: 4)
        let feelings = LearningDetails.details(f, area: .feelings, englishOnly: false)
        XCTAssertEqual(feelings.feelingAnswers, 1)
        XCTAssertEqual(feelings.stories, 1)
    }

    // MARK: The words of the screen (LearningTexts)

    func testItemsAreWrittenForTheParents() {
        let hebrew = LearningTexts(locale: .hebrew, englishOnly: false)
        let english = LearningTexts(locale: .english, englishOnly: false)
        XCTAssertEqual(hebrew.letter("ב"), "ב׳")
        XCTAssertEqual(english.letter("ב"), "ב")
        XCTAssertEqual(english.letter("b"), "B")
        XCTAssertEqual(english.boardLetter("b"), "B")
        XCTAssertEqual(english.label(skill: LearningSkill.upperLower, item: "b"), "Bb")
        XCTAssertEqual(english.label(skill: LearningSkill.patterns, item: "AAB"), "●●■")
        XCTAssertEqual(english.percent(90), "90%")
        XCTAssertNotEqual(english.label(skill: LearningSkill.compare, item: "numbers"), "numbers",
                          "Big · Small · Equal's items are named, not shown as their keys")
        XCTAssertEqual(LearningTexts(locale: .arabic, englishOnly: false).number(30), "٣٠", "Arabic shows its own digits")
    }
}

/// Android LearningProgressTest (a9a3f88): Hebrew and English progress apart per child.
final class LearningLanguageProgressTests: XCTestCase {
    func testTheWordsLevelHasAnEnglishTwinInMinikPlusOnly() {
        let base = "minik.language-levels.v1.minikPlus.words"
        XCTAssertEqual(LearningLanguageProgress.key(base, learnsHebrew: true, product: .minikPlus), base)
        XCTAssertEqual(
            LearningLanguageProgress.key(base, learnsHebrew: false, product: .minikPlus),
            base + LearningLanguageProgress.englishSuffix
        )
        XCTAssertEqual(LearningLanguageProgress.key("minik.toy-store.progress.v1", learnsHebrew: false, product: .minikPlusEnglish),
                       "minik.toy-store.progress.v1", "English Only has one language")
        let twins = Set(LearningLanguageProgress.learnerKeys(for: .minikPlus).map(\.name))
        XCTAssertTrue(twins.contains(base + LearningLanguageProgress.englishSuffix))
        XCTAssertTrue(LearningLanguageProgress.learnerKeys(for: .minikPlusEnglish).isEmpty)
    }

    func testTheChildsLevelIsKeptPerLearningLanguage() {
        let suite = "LearningLanguageProgressTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let plus = ProductConfiguration.configuration(for: .minikPlus)
        let languages = LearnedLanguageRepository(userDefaults: defaults)
        let levels = LanguageParentLevelSettingsRepository(userDefaults: defaults)
        languages.save(.hebrew, for: plus)
        var hebrew = LanguageParentLevelSettings.androidDefault
        hebrew.wordLevel = .d
        levels.save(hebrew, for: .minikPlus)
        languages.save(.english, for: plus)
        XCTAssertEqual(levels.load(for: .minikPlus).wordLevel, LanguageParentLevelSettings.androidDefault.wordLevel,
                       "English starts from its own level")
        var english = LanguageParentLevelSettings.androidDefault
        english.wordLevel = .b
        levels.save(english, for: .minikPlus)
        languages.save(.hebrew, for: plus)
        XCTAssertEqual(levels.load(for: .minikPlus).wordLevel, .d)
        languages.save(.english, for: plus)
        XCTAssertEqual(levels.load(for: .minikPlus).wordLevel, .b)
    }

    /// Android Round2QaTest (4854356): Letter Bridge at level 3 in Hebrew starts at level 1 in English, and is at
    /// level 3 again after switching back.
    func testTheSwitchKeepsHebrewAndEnglishLetterBridgeProgressApart() {
        let suite = "LearningLanguageProgressTests.bridge.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let plus = ProductConfiguration.configuration(for: .minikPlus)
        let languages = LearnedLanguageRepository(userDefaults: defaults)
        let bridge = LetterBridgeUserDefaultsStore(defaults: defaults)
        languages.save(.hebrew, for: plus)
        defaults.set("3,0,0", forKey: LetterBridgeStoredKeys.progress)
        XCTAssertEqual(bridge.loadProgress().level, 3)

        languages.save(.english, for: plus)
        XCTAssertEqual(LearningLanguageProgress.key(LetterBridgeStoredKeys.progress, in: defaults, product: .minikPlus),
                       LetterBridgeStoredKeys.progress + LearningLanguageProgress.englishSuffix, "English keys")
        XCTAssertEqual(bridge.loadProgress().level, LetterBridgeRules.minLevel, "English starts at level 1")
        var english = bridge.loadProgress()
        english.level = 2
        bridge.saveProgress(english)

        languages.save(.hebrew, for: plus)
        XCTAssertEqual(bridge.loadProgress().level, 3, "Hebrew is still at level 3")
        languages.save(.english, for: plus)
        XCTAssertEqual(bridge.loadProgress().level, 2)
    }

    @MainActor
    func testTheSplitOnceGivesEnglishTheProgressThatWasSharedWhenTheChildLearnsEnglish() {
        let suite = "LearningLanguageProgressTests.split.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let plus = ProductConfiguration.configuration(for: .minikPlus)
        LearnedLanguageRepository(userDefaults: defaults).save(.english, for: plus)
        defaults.set("3,1,0", forKey: "minik.toy-store.progress.v1")
        ChildProfileStore.splitLearningLanguageProgressOnce(for: .minikPlus, userDefaults: defaults)
        XCTAssertEqual(defaults.string(forKey: "minik.toy-store.progress.v1" + LearningLanguageProgress.englishSuffix), "3,1,0")
        XCTAssertTrue(defaults.bool(forKey: LearningLanguageProgress.splitDoneKey))
        defaults.set("1,0,0", forKey: "minik.toy-store.progress.v1" + LearningLanguageProgress.englishSuffix)
        ChildProfileStore.splitLearningLanguageProgressOnce(for: .minikPlus, userDefaults: defaults)
        XCTAssertEqual(defaults.string(forKey: "minik.toy-store.progress.v1" + LearningLanguageProgress.englishSuffix), "1,0,0",
                       "only once")
    }
}
