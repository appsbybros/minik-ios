import XCTest
@testable import MinikPlus

/// Android LabGeometryTest and PotionLabelTest, the iOS animation tracks, the English course's saved progress, and
/// how the lab plugs into the app (progress per child and per learning language, rewards, the QA screens, every
/// text in every language).
final class MagicLabScreenTests: XCTestCase {
    // MARK: Layout (LabGeometryTest)

    private let sizes: [(CGFloat, CGFloat)] = [
        (320, 520), (320, 568), (360, 640), (375, 667), (393, 720), (393, 851), (412, 915),
        (480, 800), (600, 960), (600, 1024), (768, 1024), (800, 1232),
    ]
    private let kinds: [TargetKind] = [.none, .syllable, .word, .sentence, .letterPicture, .picture]

    /// Text heights as Fredoka gives them (about half an em a letter), for long texts.
    private func fakeText(_ kind: TargetKind) -> (LabText, CGFloat, CGFloat) -> CGFloat {
        { text, width, scale in
            let sp: CGFloat
            let chars: CGFloat
            switch text {
            case .title: (sp, chars) = (23, 26)
            case .stage: (sp, chars) = (13, 22)
            case .instruction: (sp, chars) = (16, 72)
            case .target: (sp, chars) = (kind.size, kind == .sentence ? 30 : kind == .word ? 12 : 3)
            }
            let size = sp * scale
            let lines = max(1, ceil(chars * 0.52 * size / width))
            return lines * size * 1.3
        }
    }

    private func layouts() -> [(String, LabLayout)] {
        var out: [(String, LabLayout)] = []
        for (w, h) in sizes {
            for rtl in [false, true] {
                for kind in kinds {
                    for bottles in 3 ... 5 {
                        out.append(("\(w)x\(h) rtl=\(rtl) task \(kind) \(bottles)", LabGeometry.layout(
                            width: w, height: h, rtl: rtl, screen: .task, target: kind, bottles: bottles, stars: 6, cards: 3,
                            textHeight: fakeText(kind))))
                    }
                }
                out.append(("\(w)x\(h) rtl=\(rtl) shin", LabGeometry.layout(
                    width: w, height: h, rtl: rtl, screen: .task, target: .picture, bottles: 3, stars: 6, cards: 2,
                    textHeight: fakeText(.picture))))
                out.append(("\(w)x\(h) rtl=\(rtl) challenge", LabGeometry.layout(
                    width: w, height: h, rtl: rtl, screen: .task, target: .sentence, bottles: 5, stars: 8, cards: 3,
                    textHeight: fakeText(.sentence))))
                out.append(("\(w)x\(h) rtl=\(rtl) teach", LabGeometry.layout(
                    width: w, height: h, rtl: rtl, screen: .teach, target: .none, bottles: 3, stars: 6, cards: 3,
                    textHeight: fakeText(.none))))
                out.append(("\(w)x\(h) rtl=\(rtl) panel", LabGeometry.layout(
                    width: w, height: h, rtl: rtl, screen: .panel, target: .none, bottles: 3, stars: 6, cards: 3,
                    textHeight: fakeText(.none))))
            }
        }
        return out
    }

    private func onScreen(_ name: String, _ l: LabLayout, _ label: String, _ b: LabBox) {
        XCTAssertTrue(b.left >= -0.01 && b.top >= -0.01 && b.right <= l.width + 0.01 && b.bottom <= l.height + 0.01,
                      "\(name): \(label) \(b) is off the screen")
    }

    func testEverythingIsOnTheScreen() {
        for (name, l) in layouts() {
            let boxes: [(String, LabBox)] = [
                ("logo", l.logo), ("speaker", l.speaker), ("close", l.close), ("sign", l.sign), ("title", l.title),
                ("stage", l.stagePill), ("bubble", l.bubble), ("instruction", l.instruction), ("frame", l.targetFrame),
                ("minik", l.minik), ("cauldron", l.cauldron), ("pill", l.pill), ("panel", l.panel), ("book", l.book),
                ("teach letter", l.teachLetter), ("teach picture", l.teachPicture), ("teach buttons", l.teachButtons),
            ]
            for (label, b) in boxes { onScreen(name, l, label, b) }
            for c in l.cards { onScreen(name, l, "card", c) }
            for b in l.bottles { onScreen(name, l, "bottle", b) }
        }
    }

    func testTheTopBarAndTheSignDoNotTouch() {
        for (name, l) in layouts() {
            XCTAssertFalse(l.logo.overlaps(l.speaker), "\(name): logo and speaker")
            XCTAssertFalse(l.speaker.overlaps(l.close), "\(name): speaker and close")
            XCTAssertTrue(l.sign.top >= max(l.logo.bottom, l.speaker.bottom, l.close.bottom) - 0.01, "\(name): sign under the bar")
            XCTAssertTrue(l.stagePill.top >= l.sign.bottom, "\(name): stage pill under the sign")
            XCTAssertTrue(l.sign.contains(l.title), "\(name): the title is on the sign")
            XCTAssertTrue(l.rtl ? l.logo.centerX > l.close.centerX : l.logo.centerX < l.close.centerX, name)
        }
    }

    func testTheTaskFitsBetweenTheBubbleAndMinik() {
        for (name, l) in layouts() where name.contains("task") || name.contains("shin") || name.contains("challenge") {
            XCTAssertTrue(l.bubble.top >= l.stagePill.bottom, "\(name): bubble under the stage pill")
            XCTAssertTrue(l.bubble.contains(l.instruction), "\(name): the instruction in the bubble")
            XCTAssertTrue(l.bubble.contains(l.targetFrame), "\(name): the target in the bubble")
            for (i, c) in l.cards.enumerated() {
                XCTAssertTrue(c.top >= l.bubble.bottom, "\(name): card \(i) under the bubble")
                XCTAssertTrue(c.bottom <= l.minik.top + 0.01, "\(name): card \(i) above Minik")
                XCTAssertTrue(c.width >= 72, "\(name): card \(i) big enough to tap (\(c.width))")
                for other in l.cards.dropFirst(i + 1) { XCTAssertFalse(c.overlaps(other), "\(name): cards overlap") }
            }
            for (i, b) in l.bottles.enumerated() {
                XCTAssertTrue(b.top >= l.bubble.bottom, "\(name): bottle \(i) under the bubble")
                XCTAssertTrue(b.bottom <= l.minik.top + 0.01, "\(name): bottle \(i) above Minik")
                XCTAssertTrue(b.width >= 40, "\(name): bottle \(i) big enough to tap (\(b.width))")
                for other in l.bottles.dropFirst(i + 1) { XCTAssertFalse(b.overlaps(other), "\(name): bottles overlap") }
            }
            XCTAssertTrue(l.minik.height >= 90, "\(name): Minik big enough to see (\(l.minik.height))")
            XCTAssertTrue(l.pill.top >= l.minik.bottom, "\(name): the pill under Minik")
        }
    }

    func testTheLessonAndThePanelsFit() {
        for (name, l) in layouts() where name.hasSuffix("teach") {
            XCTAssertTrue(l.teachLetter.top >= l.bubble.bottom, "\(name): the letter under the bubble")
            XCTAssertFalse(l.teachLetter.overlaps(l.teachPicture), "\(name): the letter and the picture")
            XCTAssertTrue(l.teachButtons.top >= l.teachLetter.bottom, "\(name): the buttons under the cards")
            XCTAssertTrue(l.teachButtons.bottom <= l.minik.top + 0.01, "\(name): the buttons above Minik")
            XCTAssertTrue(l.rtl ? l.teachLetter.centerX > l.teachPicture.centerX : l.teachLetter.centerX < l.teachPicture.centerX, name)
        }
        for (name, l) in layouts() where name.hasSuffix("panel") {
            XCTAssertTrue(l.panel.bottom <= l.minik.top + 0.01, "\(name): the panel above Minik")
            XCTAssertTrue(l.panel.height >= 200, "\(name): the panel has room (\(l.panel.height))")
            XCTAssertTrue(l.book.top >= l.sign.bottom, "\(name): the book under the sign")
            XCTAssertTrue(l.book.bottom <= l.pill.top, "\(name): the book above the pill")
        }
    }

    // MARK: The potions' labels (PotionLabelTest)

    private let allMarks: [(LabMark, Bool)] = LabMark.allCases.flatMap { [($0, false), ($0, true)] }

    private func reach(_ a: LabelArt) -> CGFloat {
        let dots = (a.dots + [a.dagesh].compactMap { $0 } + [a.letter]).map { hypot($0.x, $0.y) + $0.r }
        let bars = a.bars.flatMap { [hypot($0.x0, $0.y0) + $0.width / 2, hypot($0.x1, $0.y1) + $0.width / 2] }
        let vav = a.vav.map { v in [hypot(v.left, v.top), hypot(v.right, v.top), hypot(v.left, v.bottom), hypot(v.right, v.bottom)] } ?? []
        return (dots + bars + vav).max() ?? 0
    }

    func testEveryMarkFitsInTheLabelAndIsCentred() {
        for (mark, dagesh) in allMarks {
            let a = PotionLabel.art(mark, dagesh: dagesh)
            XCTAssertLessThanOrEqual(reach(a), 0.44, "\(mark)")
            let b = a.bounds()
            XCTAssertEqual((b.left + b.right) / 2, 0, accuracy: 0.001, "\(mark) across")
            XCTAssertEqual((b.top + b.bottom) / 2, 0, accuracy: 0.001, "\(mark) up and down")
        }
    }

    func testTheMarksAreBigAndTheirDotsApart() {
        XCTAssertGreaterThanOrEqual(2 * PotionLabel.dotR, 0.15)
        XCTAssertGreaterThanOrEqual(PotionLabel.bar, 0.1)
        XCTAssertLessThanOrEqual(PotionLabel.letterR, 0.16)
        for (mark, dagesh) in allMarks {
            let a = PotionLabel.art(mark, dagesh: dagesh)
            let b = a.bounds()
            XCTAssertTrue(b.bottom - b.top >= 0.4 || b.right - b.left >= 0.4, "\(mark)")
            for i in a.dots.indices {
                for j in a.dots.indices where j > i {
                    let gap = hypot(a.dots[i].x - a.dots[j].x, a.dots[i].y - a.dots[j].y) - a.dots[i].r - a.dots[j].r
                    XCTAssertGreaterThanOrEqual(gap, 0.03, "\(mark): dots \(i) and \(j)")
                }
                let gap = hypot(a.dots[i].x - a.letter.x, a.dots[i].y - a.letter.y) - a.dots[i].r - a.letter.r
                XCTAssertGreaterThanOrEqual(gap, 0.03, "\(mark): a dot on the letter")
            }
            if dagesh {
                XCTAssertEqual(a.dagesh?.x ?? 99, a.letter.x, accuracy: 0.001)
                XCTAssertEqual(a.dagesh?.y ?? 99, a.letter.y, accuracy: 0.001)
            } else {
                XCTAssertNil(a.dagesh)
            }
            switch mark {
            case .holamMale, .shuruk: XCTAssertNotNil(a.vav, "\(mark)")
            case .holam: XCTAssertLessThan(a.dots.first?.y ?? 0, a.letter.y - a.letter.r)
            default:
                XCTAssertNil(a.vav, "\(mark)")
                let inks = a.dots.map(\.y) + a.bars.flatMap { [$0.y0, $0.y1] }
                XCTAssertTrue(inks.allSatisfy { $0 > a.letter.y + a.letter.r }, "\(mark) under the letter")
            }
        }
        XCTAssertEqual(PotionLabel.art(.patach, dagesh: false).bars.count, 1)
        XCTAssertEqual(PotionLabel.art(.kamatz, dagesh: false).bars.count, 2)
        XCTAssertEqual(PotionLabel.art(.hirik, dagesh: false).dots.count, 1)
        XCTAssertEqual(PotionLabel.art(.kubutz, dagesh: false).dots.count, 3)
    }

    // MARK: Animation

    func testTracksAndKeyframes() {
        let start = Date(timeIntervalSinceReferenceDate: 1000)
        var track = LabTrack(at: LabPose(dx: 10), from: start)
        track.then(seconds: 1, curve: .linear) { $0.dx = 30 }
        XCTAssertEqual(track.pose(at: start).dx, 10, accuracy: 0.001)
        XCTAssertEqual(track.pose(at: start.addingTimeInterval(0.5)).dx, 20, accuracy: 0.001)
        XCTAssertEqual(track.pose(at: start.addingTimeInterval(5)).dx, 30, accuracy: 0.001)
        XCTAssertEqual(track.last.dx, 30, accuracy: 0.001)
        XCTAssertTrue(LabTrack().isRest)
        XCTAssertEqual(LabCurve.overshoot(2).value(1), 1, accuracy: 0.0001)
        XCTAssertGreaterThan(LabCurve.overshoot(2).value(0.8), 1)
        XCTAssertEqual(LabCurve.accelerateDecelerate.value(0.5), 0.5, accuracy: 0.0001)
        XCTAssertEqual(LabKeyframes.cardShake(0), 0, accuracy: 0.001)
        XCTAssertEqual(LabKeyframes.cardShake(1), 0, accuracy: 0.001)
        XCTAssertEqual(LabKeyframes.pulse(0.7), 1, accuracy: 0.001)
        XCTAssertEqual(LabKeyframes.pulse(10), 0, accuracy: 0.001)
    }

    // MARK: The English course

    func testEnglishProgressSurvivesSavingAndStaysApart() {
        var p = EnProgress(topic: 2, stage: 1, taught: [.letterCase, .letterSounds], done: [.letterCase])
        p = EnRules.afterTask(p, TaskOutcome(key: "lp:b;x", tries: 2, helped: false)).0
        XCTAssertEqual(EnProgress.parse(p.serialize()), p)
        XCTAssertEqual(EnProgress.parse(nil), EnProgress())
        XCTAssertTrue(p.serialize().contains("lang=en"))
        // The Hebrew lab's saved progress is not the English lab's.
        XCTAssertEqual(EnProgress.parse(LabProgress(topic: 5).serialize()).topic, 0)
    }

    func testThePatternsAreWhereTheLessonsTeachThem() {
        XCTAssertEqual(EnPhonics.readableAt("cat"), EnPlace(topic: .blending, stage: 0))
        XCTAssertEqual(EnPhonics.readableAt("frog"), EnPlace(topic: .words, stage: 2))
        XCTAssertEqual(EnPhonics.readableAt("ship"), EnPlace(topic: .digraphs, stage: 0))
        XCTAssertEqual(EnPhonics.readableAt("cake"), EnPlace(topic: .magicE, stage: 0))
        XCTAssertEqual(EnPhonics.readableAt("boat"), EnPlace(topic: .vowelTeams, stage: 0))
        XCTAssertEqual(EnPhonics.readableAt("car"), EnPlace(topic: .rVowels, stage: 0))
        XCTAssertEqual(EnPhonics.readableAt("farmer"), EnPlace(topic: .rVowels, stage: 1))
        XCTAssertEqual(EnPhonics.readableAt("the"), EnPlace(topic: .hfw, stage: 0))
        XCTAssertEqual(EnPhonics.readableAt("yellow"), EnPlace(topic: .hfw, stage: 1))
        for word in ["cow", "phone", "night", "toy", "city", "go", "happy", "knee", "queen"] {
            XCTAssertNil(EnPhonics.readableAt(word), word)
        }
        for s in EnContent.sentences {
            XCTAssertTrue(EnPhonics.readable(s.text, at: EnPlace(topic: .sentences, stage: s.level - 1)), s.text)
            XCTAssertEqual(s.others.count, 2, s.text)
            XCTAssertFalse(s.others.contains(s.picture), s.text)
        }
    }

    func testEnglishTasksHaveOneRightAnswerAndDistinctChoices() {
        for topic in EnTopic.allCases {
            for stage in 0 ..< topic.stages {
                let maker = EnTaskMaker(random: MagicLabRandom(seed: UInt64(topic.ordinal * 31 + stage)))
                var p = EnProgress(topic: topic.ordinal, stage: stage)
                for i in 0 ..< 120 {
                    let t = maker.next(topic, stage: stage, p, index: i)
                    XCTAssertEqual(t.correct.count, 1, t.key)
                    let labels = t.options.map { $0.picture ?? $0.text }
                    XCTAssertEqual(Set(labels).count, labels.count, "\(t.key): \(labels)")
                    XCTAssertTrue(t.bottles ? (3 ... 5).contains(t.options.count) : t.options.count == 3, t.key)
                    p = EnRules.record(p, topic: topic, TaskOutcome(key: t.key, tries: 1 + i % 2, helped: false), config: EnConfig(), onPath: true)
                }
            }
        }
    }

    // MARK: In the app

    @MainActor
    func testEachLearningLanguageHasItsOwnCourseAndProgress() {
        XCTAssertEqual(MagicLabCourseKind.forLearner(englishOnly: true, learned: .hebrew), .english)
        XCTAssertEqual(MagicLabCourseKind.forLearner(englishOnly: false, learned: .english), .english)
        XCTAssertEqual(MagicLabCourseKind.forLearner(englishOnly: false, learned: .hebrew), .hebrew)
        XCTAssertNotEqual(MagicLabProgressRepository.key(for: .hebrew), MagicLabProgressRepository.key(for: .english))
        // Each child has its own lab: ChildProfileStore swaps both keys with the learner.
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let names = Set(ChildProfileStoredKey.learnerKeys(for: product).map(\.name))
            XCTAssertTrue(names.contains(MagicLabProgressRepository.key(for: .hebrew)), "\(product)")
            XCTAssertTrue(names.contains(MagicLabProgressRepository.key(for: .english)), "\(product)")
        }
        let suite = "MagicLabScreenTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let hebrew = HebrewLabCourse(store: MagicLabProgressRepository(course: .hebrew, userDefaults: defaults))
        hebrew.jump(to: 3, stage: 1, taught: true)
        hebrew.save()
        let english = EnglishLabCourse(store: MagicLabProgressRepository(course: .english, userDefaults: defaults), englishOnly: false)
        XCTAssertFalse(english.started)
        XCTAssertEqual(HebrewLabCourse(store: MagicLabProgressRepository(course: .hebrew, userDefaults: defaults)).current, 3)
    }

    func testRightAndWrongAnswersArePointsAndStreaks() {
        let id = UUID()
        let event = MagicLabRewardMapper.rewardEvent(sourceEventID: id, product: .minikPlus, answer: .correct, occurredAt: Date())
        XCTAssertEqual(event?.reason, .correctAnswer)
        XCTAssertEqual(MagicLabRewardMapper.rewardEvent(sourceEventID: id, product: .minikPlusEnglish, answer: .incorrect,
                                                        occurredAt: Date())?.reason, .incorrectAnswer)
        XCTAssertNil(MagicLabRewardMapper.rewardEvent(sourceEventID: id, product: .minikMath, answer: .correct, occurredAt: Date()))
    }

    func testEveryTextIsInEveryLanguage() {
        let keys = [
            "magicLab.title", "magicLab.welcome", "magicLab.start", "magicLab.continue", "magicLab.practiceAgain",
            "magicLab.book", "magicLab.names", "magicLab.bookHint", "magicLab.locked", "magicLab.now", "magicLab.replay",
            "magicLab.letsPractice", "magicLab.continueUnit", "magicLab.finishToday", "magicLab.unitDone",
            "magicLab.unitMore", "magicLab.nextAlone", "magicLab.challengeWon", "magicLab.hear", "magicLab.hearName",
            "magicLab.practicePill", "magicLab.stageListen", "magicLab.stageAlone", "magicLabEn.welcome",
            "magicLabEn.stageAlone", "magicLabEn.nextAlone", "magicLabEn.teachLonger", "magicLabEn.topicR",
        ]
        for locale in InterfaceLocaleID.allCases {
            let copy = LabCopy(locale: locale)
            for key in keys {
                let text = copy.text(key)
                XCTAssertFalse(text.isEmpty || text == key, "\(locale.rawValue): \(key)")
            }
            for text in [copy.levelOf(2, 5), copy.stageLevel(3), copy.nextLevel(2), copy.levelUp("x"), copy.progress(1, 6)] {
                XCTAssertFalse(text.hasPrefix("magicLab") || text.contains("%"), "\(locale.rawValue): \(text)")
            }
        }
    }

    /// Every QA screen starts from a place the course has.
    func testTheQAScreensArePlacesOfTheCourse() {
        for scene in MagicLabQAScene.allCases {
            let place = scene.place
            switch scene.course {
            case .hebrew:
                let topic = LabTopic(rawValue: place.topic)
                XCTAssertNotNil(topic, scene.rawValue)
                XCTAssertLessThan(place.stage, topic?.stages ?? 0, scene.rawValue)
            case .english:
                let topic = EnTopic(rawValue: place.topic)
                XCTAssertNotNil(topic, scene.rawValue)
                XCTAssertLessThan(place.stage, topic?.stages ?? 0, scene.rawValue)
            }
        }
    }

    /// A QA screen's first layout already shows its scene: a scene that set its state after the layout was caught on
    /// the entry by 8-second captures (runs 50444390717 and 50455047682).
    @MainActor
    func testTheQAScreensStartInTheirScene() {
        let size = CGSize(width: 393, height: 760)
        for scene in [MagicLabQAScene.sound, .potion, .word, .enCase, .enSentence] {
            let game = MagicLabQAScreen.makeGame(scene, englishOnly: scene.course == .english)
            game.update(size: size, fontScale: 1, locale: .english)
            XCTAssertEqual(game.mode, .task, scene.rawValue)
            XCTAssertNotNil(game.task, scene.rawValue)
        }
        let entry = MagicLabQAScreen.makeGame(.entry, englishOnly: false)
        entry.update(size: size, fontScale: 1, locale: .english)
        XCTAssertEqual(entry.mode, .entry)
    }

    /// Android breakStrategy="balanced": two lines about as long as each other, not one word alone on the second
    /// (iPhone, English: "Find the big letter that matches the small / letter:").
    @MainActor
    func testTwoLineTextsAreBalancedAsOnAndroid() {
        let text = LabTextStyle.styled("Find the big letter that matches the small letter:", size: 16, bold: false,
                                       color: LabTextStyle.instruction, rtl: false)
        let box = LabBox.of(10, 0, 300, 60)
        let balanced = LabTextStyle.balanced(text, box)
        XCTAssertLessThan(balanced.width, box.width)
        XCTAssertEqual(ToyStoreTextMeasure.height(text, width: balanced.width), ToyStoreTextMeasure.height(text, width: box.width))
        XCTAssertEqual(balanced.centerX, box.centerX, accuracy: 0.01)
        let short = LabTextStyle.styled("Listen and choose", size: 16, bold: false, color: LabTextStyle.instruction, rtl: false)
        XCTAssertEqual(LabTextStyle.balanced(short, box), box)
    }
}
