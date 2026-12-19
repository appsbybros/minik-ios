import Foundation
import XCTest
@testable import MinikTripleShot

// Parity tests for area s-one1 (spec 15-one1): TripleShotOneOnOneFragment.kt lines 1-1627 (Android f5bc7f9) and both
// layouts.
//
// Golden vectors come from the snapshot's own Kotlin (dd722e5): the model files compiled unchanged plus verbatim
// copies of the fragment's formula members, run on the JVM with kotlin-stdlib 2.3.21
// (work/s-one1/harness/src/OneOnOneHarness.kt, output golden.txt). They reproduce every table of spec 15 section 7.4.
// Covered here: chanceDrivenSkill (seeded make/miss -> release errors, exact Float bits, every zone and finish,
// clamped chances, wrapping seed products), shouldBotBiteOnCurrentGather (5 character pairs, 3 seeds, 5 shot
// sequences, every fake history up to 3 entries), recordHumanShotDecision (3-entry window, Java List hashCode),
// baseShotChance (every roster profile, zone and finish), currentRecentMovementIntensity (300 ms hold, 620 ms decay,
// fake clock) and the view trees of res/layout and res/layout-land (ids, classes, visibility, px sizes, margins,
// text sizes, constraints) plus the iOS-only exit control.
// Not covered (they read the live court: shot contest, zone, defender geometry): humanBaseChance,
// calculateBotShotChance, shouldBotJumpOnRealShot and the release-meter pose pull.
// Android 6b21d6b (d01feaf) changed the roster's ratings (the owner's values of 2026-12-03): the BASE rows of the
// characters whose inside, mid-range or three-point changed and the one BITE row whose result follows Flare's new Ball
// handling (82) were recomputed with the same Float formulas and Kotlin's XorWow random; every other row is unchanged
// (the same computation reproduces each of them bit for bit).
// Android f5bc7f9 lowered MIN_SHOT_CHANCE_PERCENT from 8 to 5 (the shown % is the rolled %, like ShotRelease.chance):
// the dd722e5 golden rows with a chance below the minimum (3) were generated with the old clamp, so the sweep checks
// them as "exactly the minimum chance" instead.
// Android 6b21d6b (d01feaf) changed the roster's ratings (the owner's new values, Kyra and Gaya apart). The
// rating-dependent rows (BASE: 20 rows of Maya, Mia, Comet, Gaya, Kyra and Ace 23; BITE: FLARE vs Coach 67, seed
// 31337, sequence 2, history t,t,t now false) were recomputed in Float32 from the 6b21d6b Kotlin formulas and ratings,
// with Kotlin's XorWow Random and Java's List.hashCode, by a script that reproduces every previous BASE and BITE row
// exactly from the fea74ed Kotlin.

final class OneOnOnePart1Tests: XCTestCase {

    private static let HUMAN_SHOT_ROLL_SALT: Int64 = 0x53484F5448554D41
    private static let BOT_SHOT_ROLL_SALT: Int64 = 0x53484F54424F5453

    override func tearDown() {
        AFakeClock.uninstall()
        super.tearDown()
    }

    /// The JVM goldens come from the fragment before defender levels (dd722e5), whose defender is today's TOUGH:
    /// TOUGH's `fakeBiteChance` returns the chance unchanged (fakeDisciplineScale 1) and its realShotJumpScale and
    /// shotContestPenaltyScale are 1. A fragment's own default is DefenseLevel.DEFAULT (NORMAL, Android f5bc7f9), so
    /// the tests set the level exactly as onCreate does from ARG_DEFENSE_LEVEL (`defenseLevel = fromName(arg)`,
    /// `botDefense = DefenseTuning.oneOnOne(defenseLevel)`).
    private func makeFragment(seed: Int64 = 31337,
                              human: String = TripleShotCharacterRoster.ID_WOMAN_DARK,
                              bot: String = "nova",
                              defense: DefenseLevel = .TOUGH) -> TripleShotOneOnOneFragment {
        let fragment = TripleShotOneOnOneFragment()
        fragment.seed = seed
        fragment.humanProfile = TripleShotCharacterRoster.find(id: human)!
        fragment.botProfile = TripleShotCharacterRoster.find(id: bot)!
        fragment.defenseLevel = defense
        fragment.botDefense = DefenseTuning.oneOnOne(level: defense)
        return fragment
    }

    private func bits(_ hex: String) -> UInt32 {
        return UInt32(hex.dropFirst(2), radix: 16)!
    }

    private func lines(_ data: String) -> [[String]] {
        return data.split(separator: "\n").map { $0.split(separator: " ").map(String.init) }
    }

    private func zone(_ s: String) -> ShotZone { return ShotZone.named(s)! }

    private func finish(_ s: String) -> TripleShotCourtView.OneOnOneDriveFinish {
        return TripleShotCourtView.OneOnOneDriveFinish.named(s)!
    }

    private func history(_ s: String) -> [Bool] {
        if s == "-" { return [] }
        return s.split(separator: ",").map { $0 == "t" }
    }

    // MARK: chanceDrivenSkill

    /// Spec 15 section 7.4, `chanceDrivenSkill` table (seed 31337).
    func testChanceDrivenSkillSpecTable() {
        let fragment = makeFragment()
        let base = ShotSkill(aimError: 0.5, powerError: -0.25, arcError: 0.125, rawPeakGyro: 3, rawReleasePitchDeg: 4)
        let human = OneOnOnePart1Tests.HUMAN_SHOT_ROLL_SALT
        let bot = OneOnOnePart1Tests.BOT_SHOT_ROLL_SALT
        typealias Row = (Int64, Int64, Int, ShotZone, TripleShotCourtView.OneOnOneDriveFinish, String?, String?)
        let rows: [Row] = [
            (1, human, 70, .THREE_POINT, .JUMPER, "0.76668835", "0.010534501"),
            (1, human, 70, .MID_RANGE, .JUMPER, "0.7363096", "0.01520575"),
            (1, human, 82, .INSIDE, .JUMPER, nil, nil),
            (1, human, 40, .THREE_POINT, .JUMPER, "-0.34", "-0.06636059"),
            (1, human, 8, .THREE_POINT, .JUMPER, "-0.7563252", "0.008017942"),
            (2, human, 70, .THREE_POINT, .JUMPER, "0.34", "-0.06719914"),
            (4, human, 90, .INSIDE, .DUNK, "-0.7372532", "0.017974868"),
            (1, bot, 70, .THREE_POINT, .JUMPER, nil, nil),
            (1, bot, 40, .THREE_POINT, .JUMPER, "-0.8958305", "0.013113344"),
            (3, bot, 40, .THREE_POINT, .JUMPER, "-0.34", "0.07754272"),
        ]
        for (sequence, salt, chance, zone, finish, aim, power) in rows {
            let skill = fragment.chanceDrivenSkill(baseSkill: base, chancePercent: chance, sequence: sequence,
                                                   salt: salt, zone: zone, finish: finish)
            let label = "seq \(sequence) chance \(chance) \(zone) \(finish)"
            XCTAssertEqual(skill.aimError.bitPattern, (aim.map { Float($0)! } ?? 0).bitPattern, label)
            XCTAssertEqual(skill.powerError.bitPattern, (power.map { Float($0)! } ?? 0).bitPattern, label)
            XCTAssertEqual(skill.arcError.bitPattern, Float(0).bitPattern, label)
            XCTAssertEqual(skill.rawPeakGyro.bitPattern, Float(0).bitPattern, label)
            XCTAssertEqual(skill.rawReleasePitchDeg.bitPattern, Float(0).bitPattern, label)
        }
    }

    /// JVM sweep: 6 seeds (incl. 0, negative, Long.MAX_VALUE), both salts, sequences up to Long.MAX_VALUE (wrapping
    /// products), chances 8..120 (clamped to ..95), every zone and finish. The chance-3 rows (dd722e5 clamped them
    /// to 8) are checked against the new minimum: a chance below 5 rolls exactly like 5.
    func testChanceDrivenSkillJvmSweep() {
        let base = ShotSkill(aimError: 0.5, powerError: -0.25, arcError: 0.125, rawPeakGyro: 3, rawReleasePitchDeg: 4)
        var fragments: [Int64: TripleShotOneOnOneFragment] = [:]
        var checked = 0
        var clamped = 0
        XCTAssertEqual(TripleShotOneOnOneFragment.MIN_SHOT_CHANCE_PERCENT, 5)
        for f in lines(OneOnOnePart1Tests.chanceDrivenSkillData) {
            // CDS seed salt sequence chance zone finish aimBits powerBits arcBits gyroBits pitchBits
            let seed = Int64(f[1])!
            let fragment = fragments[seed] ?? makeFragment(seed: seed)
            fragments[seed] = fragment
            let salt = f[2] == "HUMAN" ? OneOnOnePart1Tests.HUMAN_SHOT_ROLL_SALT : OneOnOnePart1Tests.BOT_SHOT_ROLL_SALT
            let chance = Int(f[4])!
            let skill = fragment.chanceDrivenSkill(baseSkill: base, chancePercent: chance, sequence: Int64(f[3])!,
                                                   salt: salt, zone: zone(f[5]), finish: finish(f[6]))
            let label = f.joined(separator: " ")
            if chance < TripleShotOneOnOneFragment.MIN_SHOT_CHANCE_PERCENT {
                let atMinimum = fragment.chanceDrivenSkill(
                    baseSkill: base, chancePercent: TripleShotOneOnOneFragment.MIN_SHOT_CHANCE_PERCENT,
                    sequence: Int64(f[3])!, salt: salt, zone: zone(f[5]), finish: finish(f[6]))
                XCTAssertEqual(skill.aimError.bitPattern, atMinimum.aimError.bitPattern, label)
                XCTAssertEqual(skill.powerError.bitPattern, atMinimum.powerError.bitPattern, label)
                XCTAssertEqual(skill.arcError.bitPattern, atMinimum.arcError.bitPattern, label)
                clamped += 1
                continue
            }
            XCTAssertEqual(skill.aimError.bitPattern, bits(f[7]), label)
            XCTAssertEqual(skill.powerError.bitPattern, bits(f[8]), label)
            XCTAssertEqual(skill.arcError.bitPattern, bits(f[9]), label)
            XCTAssertEqual(skill.rawPeakGyro.bitPattern, bits(f[10]), label)
            XCTAssertEqual(skill.rawReleasePitchDeg.bitPattern, bits(f[11]), label)
            checked += 1
        }
        XCTAssertEqual(checked, 2400)
        XCTAssertEqual(clamped, 300)
    }

    // MARK: Bot pump-fake read

    /// Spec 15 section 7.4 bite table: Maya vs Mia (id "nova"), seed 31337.
    func testBotBiteSpecTable() {
        let rows: [(Int64, [Bool], Bool)] = [
            (0, [], true), (0, [true], true), (0, [false], true), (0, [true, true], false),
            (0, [true, false, true], false), (0, [true, true, true], false), (1, [], false),
            (1, [true, true, true], true), (2, [], true),
        ]
        for (sequence, fakes, expected) in rows {
            let fragment = makeFragment()
            fragment.shotSequence = sequence
            fragment.recentHumanShotFakes = fakes
            XCTAssertEqual(fragment.shouldBotBiteOnCurrentGather(), expected, "seq \(sequence) \(fakes)")
            // The read neither records nor advances anything.
            XCTAssertEqual(fragment.recentHumanShotFakes, fakes)
            XCTAssertEqual(fragment.shotSequence, sequence)
        }
    }

    func testBotBiteJvmSweep() {
        var checked = 0
        for f in lines(OneOnOnePart1Tests.biteData) {
            // BITE human bot seed shotSequence history expected
            let fragment = makeFragment(seed: Int64(f[3])!, human: f[1], bot: f[2])
            fragment.shotSequence = Int64(f[4])!
            fragment.recentHumanShotFakes = history(f[5])
            XCTAssertEqual(fragment.shouldBotBiteOnCurrentGather(), f[6] == "true", f.joined(separator: " "))
            checked += 1
        }
        XCTAssertEqual(checked, 1125)
    }

    /// A new fragment (no ARG_DEFENSE_LEVEL read yet) has the NORMAL defender, as Kotlin's field initialiser.
    func testFragmentDefaultDefenderIsNormal() {
        let fragment = TripleShotOneOnOneFragment()
        XCTAssertEqual(fragment.defenseLevel, DefenseLevel.NORMAL)
        XCTAssertEqual(fragment.botDefense, DefenseTuning.oneOnOne(level: .NORMAL))
    }

    /// Easier defenders bite at least as often (Android 151bb6a): the same seeded draw is compared with a chance that
    /// is never lower than TOUGH's (`1 - (1 - c) * scale`, scale 0.75 on NORMAL and 0.5 on EASY; TOUGH keeps c). So
    /// on the JVM sweep every TOUGH bite is a NORMAL bite and every NORMAL bite an EASY bite. No new goldens: only
    /// this ordering, which follows from the formula, is checked.
    func testEasierDefendersBiteAtLeastAsOftenAsTough() {
        XCTAssertEqual(DefenseTuning.oneOnOne(level: .TOUGH).fakeBiteChance(baseChance: 0.37), 0.37)
        var tough = 0
        var normal = 0
        var easy = 0
        for f in lines(OneOnOnePart1Tests.biteData) {
            var bites: [Bool] = []
            for level in [DefenseLevel.TOUGH, DefenseLevel.NORMAL, DefenseLevel.EASY] {
                let fragment = makeFragment(seed: Int64(f[3])!, human: f[1], bot: f[2], defense: level)
                fragment.shotSequence = Int64(f[4])!
                fragment.recentHumanShotFakes = history(f[5])
                bites.append(fragment.shouldBotBiteOnCurrentGather())
            }
            let label = f.joined(separator: " ")
            XCTAssertEqual(bites[0], f[6] == "true", label)
            if bites[0] { XCTAssertTrue(bites[1], "NORMAL must bite where TOUGH bites: \(label)") }
            if bites[1] { XCTAssertTrue(bites[2], "EASY must bite where NORMAL bites: \(label)") }
            if bites[0] { tough += 1 }
            if bites[1] { normal += 1 }
            if bites[2] { easy += 1 }
        }
        XCTAssertLessThanOrEqual(tough, normal)
        XCTAssertLessThanOrEqual(normal, easy)
    }

    // MARK: Fake history

    func testRecordHumanShotDecisionKeepsTheLastThree() {
        let fragment = makeFragment()
        let decisions = [true, false, true, true, false, false, true]
        let expected = lines(OneOnOnePart1Tests.historyData)
        XCTAssertEqual(expected.count, decisions.count)
        for (i, fake) in decisions.enumerated() {
            fragment.recordHumanShotDecision(fake: fake)
            XCTAssertEqual(fragment.recentHumanShotFakes, history(expected[i][1]), "after \(i + 1)")
            XCTAssertEqual(Int(fragment.recentHumanShotFakes.javaHashCode), Int(expected[i][2])!, "after \(i + 1)")
        }
    }

    // MARK: Base chance

    func testBaseShotChanceForEveryProfile() {
        let fragment = makeFragment()
        var checked = 0
        for f in lines(OneOnOnePart1Tests.baseData) {
            // BASE profileId zone finish bits
            let profile = TripleShotCharacterRoster.find(id: f[1])!
            let value = fragment.baseShotChance(profile: profile, zone: zone(f[2]), finish: finish(f[3]))
            XCTAssertEqual(value.bitPattern, bits(f[4]), f.joined(separator: " "))
            checked += 1
        }
        XCTAssertEqual(checked, 108)
        XCTAssertEqual(checked, TripleShotCharacterRoster.all.count * 9)
    }

    /// Spec 15 section 7.4 roster table: settled open base % (Float32 truncation). Android 6b21d6b (d01feaf): Maya's
    /// mid-range is 85 (was 83), so her mid-range base is 77 (was 76).
    func testSettledOpenBasePercentMaya() {
        let fragment = makeFragment()
        let maya = TripleShotCharacterRoster.womanDark
        XCTAssertEqual(fragment.baseShotChance(profile: maya, zone: .INSIDE, finish: .JUMPER).toInt(), 82)
        // Android 6b21d6b: Maya's Mid-range 85 (was 83): 38 + 85 * 0.46 = 77.1.
        XCTAssertEqual(fragment.baseShotChance(profile: maya, zone: .MID_RANGE, finish: .JUMPER).toInt(), 77)
        XCTAssertEqual(fragment.baseShotChance(profile: maya, zone: .THREE_POINT, finish: .JUMPER).toInt(), 70)
        XCTAssertEqual(fragment.baseShotChance(profile: maya, zone: .THREE_POINT, finish: .LAYUP).toInt(), 86)
        XCTAssertEqual(fragment.baseShotChance(profile: maya, zone: .INSIDE, finish: .DUNK).toInt(), 90)
    }

    // MARK: Momentum

    func testRecentMovementIntensityHoldsThenDecays() {
        let now: Int64 = 5_000_000_000_000
        AFakeClock.install(nanos: now)
        let fragment = makeFragment()
        fragment.recentMoveIntensity01 = 0.83
        for f in lines(OneOnOnePart1Tests.momentumData) {
            // MOM ageMs bits | MOM unset bits
            if f[1] == "unset" {
                fragment.recentMoveAtNanos = 0
            } else {
                fragment.recentMoveAtNanos = now - Int64(f[1])! * 1_000_000 - 123_456
            }
            XCTAssertEqual(fragment.currentRecentMovementIntensity().bitPattern, bits(f[2]), f.joined(separator: " "))
        }
    }

    // MARK: Layouts

    private func assertView<T: AView>(_ root: AView, _ id: String, _ expected: T.Type,
                                      file: StaticString = #filePath, line: UInt = #line) -> T {
        let found: AView? = root.findViewById(id)
        XCTAssertNotNil(found, "missing \(id)", file: file, line: line)
        let typed = found as? T
        XCTAssertNotNil(typed, "\(id) is \(String(describing: found.map { type(of: $0) })), expected \(T.self)",
                        file: file, line: line)
        return typed!
    }

    private func px(_ dp: Float) -> Int { return ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_DIP, dp) }

    private func checkCommonTree(_ root: AView) {
        XCTAssertTrue(root is AConstraintLayout)
        XCTAssertTrue(root is TripleShotOneOnOneRootLayout)
        XCTAssertEqual(root.rawLayoutDirection, AView.LAYOUT_DIRECTION_LOCALE)
        XCTAssertEqual((root.background as? AColorDrawable)?.color, argbInt(0xFF101820))
        XCTAssertEqual(root.layoutParams?.width, AViewGroup.LayoutParams.MATCH_PARENT)
        XCTAssertEqual(root.layoutParams?.height, AViewGroup.LayoutParams.MATCH_PARENT)
        let group = root as! AViewGroup
        // Child order of the XML root, plus the iOS-only exit control before the result overlay.
        let order = group.children.map { $0.viewId ?? "" }
        XCTAssertEqual(order, [R.id.oneOnOneBackground, R.id.oneOnOneCourtView, R.id.oneOnOneHudCard,
                               R.id.oneOnOneShotMeterCard, R.id.oneOnOneShotResultCard, R.id.oneOnOneQuestionCard,
                               R.id.oneOnOneControls, TripleShotOneOnOneLayouts.IOS_EXIT_CONTROL_ID,
                               R.id.oneOnOneResultOverlay])
        let background = assertView(root, R.id.oneOnOneBackground, AImageView.self)
        XCTAssertEqual(background.scaleType, AImageView.ScaleType.MATRIX)
        _ = assertView(root, R.id.oneOnOneCourtView, TripleShotCourtView.self)
        for id in [R.id.oneOnOneHumanScore, R.id.oneOnOneBotScore, R.id.oneOnOnePossession, R.id.oneOnOneStatus,
                   R.id.oneOnOneReleaseHint, R.id.oneOnOneShotResultPercent, R.id.oneOnOneShotResultWord,
                   R.id.oneOnOneResultTitle, R.id.oneOnOneResultScore,
                   R.id.oneOnOneQuestionTitle, R.id.oneOnOneQuestionPrompt, R.id.oneOnOneQuestionFeedback] {
            _ = assertView(root, id, ATextView.self)
        }
        for id in [R.id.oneOnOneShootButton, R.id.oneOnOneFakeButton, R.id.oneOnOneBlockButton,
                   R.id.oneOnOneJumpButton] {
            XCTAssertEqual(assertView(root, id, AButton.self).visibility, AView.GONE, id)
        }
        // android:textAllCaps="false" on every visible button of both layouts.
        for id in [R.id.oneOnOneQuestionContinue, R.id.oneOnOneQuestionExit,
                   R.id.oneOnOneQuestionAnswer1, R.id.oneOnOneQuestionAnswer2, R.id.oneOnOneQuestionAnswer3,
                   R.id.oneOnOneQuestionAnswer4, R.id.oneOnOneHomeButton, R.id.oneOnOneAgainButton] {
            XCTAssertFalse(assertView(root, id, AButton.self).isAllCaps, id)
        }
        // The release meter replaced the ProgressBar and its chance text (Android aa30d9b).
        let meter = assertView(root, R.id.oneOnOneReleaseMeter, OneOnOneReleaseMeterView.self)
        XCTAssertEqual(meter.layoutParams?.width, AViewGroup.LayoutParams.MATCH_PARENT)
        XCTAssertEqual(meter.progress01, 0)
        let meterCard = assertView(root, R.id.oneOnOneShotMeterCard, ACardView.self)
        XCTAssertEqual(meterCard.visibility, AView.GONE)
        XCTAssertTrue(meter.parentGroup?.parentGroup === meterCard)
        let hint = assertView(root, R.id.oneOnOneReleaseHint, ATextView.self)
        XCTAssertEqual(hint.text, AResources.getString(R.string.minik_swish_release_hint))
        XCTAssertFalse(hint.includeFontPadding)
        XCTAssertEqual(hint.currentTextColor, argbInt(0xFF142129))
        XCTAssertEqual((hint.layoutParams as? ALinearLayout.LayoutParams)?.width, AViewGroup.LayoutParams.MATCH_PARENT)
        // The big % card: hidden until the ball leaves the hand; the word's colour is set by the game.
        let resultChance = assertView(root, R.id.oneOnOneShotResultCard, ACardView.self)
        XCTAssertEqual(resultChance.visibility, AView.GONE)
        XCTAssertEqual(resultChance.cardBackgroundColor.defaultColor, argbInt(0xF5FFFDF8))
        XCTAssertEqual(resultChance.strokeColor, argbInt(0xB0087E70))
        XCTAssertEqual(resultChance.strokeWidth, px(2))
        XCTAssertEqual(resultChance.layoutParams?.width, AViewGroup.LayoutParams.WRAP_CONTENT)
        XCTAssertEqual((resultChance.layoutParams as? AConstraintLayout.LayoutParams)?.topToBottom, R.id.oneOnOneHudCard)
        let percent = assertView(root, R.id.oneOnOneShotResultPercent, ATextView.self)
        XCTAssertFalse(percent.includeFontPadding)
        XCTAssertEqual(percent.currentTextColor, argbInt(0xFF142129))
        XCTAssertEqual(percent.layoutParams?.width, AViewGroup.LayoutParams.WRAP_CONTENT)
        let word = assertView(root, R.id.oneOnOneShotResultWord, ATextView.self)
        XCTAssertFalse(word.includeFontPadding)
        let resultContent = percent.parentGroup as! ALinearLayout
        XCTAssertTrue(word.parentGroup === resultContent)
        XCTAssertTrue(resultContent.parentGroup === resultChance)
        XCTAssertEqual(resultContent.orientation, ALinearLayout.VERTICAL)
        XCTAssertEqual((resultContent.layoutParams as? AFrameLayout.LayoutParams)?.gravity, AGravity.CENTER)
        XCTAssertEqual(resultContent.layoutParams?.width, AViewGroup.LayoutParams.WRAP_CONTENT)
        let question = assertView(root, R.id.oneOnOneQuestionCard, ACardView.self)
        XCTAssertEqual(question.visibility, AView.GONE)
        XCTAssertTrue(question.isClickable)
        XCTAssertTrue(question.isFocusable)
        XCTAssertEqual(question.cardElevation, Float(10) * AResources.displayMetrics.density)
        XCTAssertEqual(assertView(root, R.id.oneOnOneControls, ACardView.self).visibility, AView.INVISIBLE)
        XCTAssertEqual(assertView(root, R.id.oneOnOneQuestionContinue, AButton.self).visibility, AView.GONE)
        let overlay = assertView(root, R.id.oneOnOneResultOverlay, AFrameLayout.self)
        XCTAssertEqual(overlay.visibility, AView.GONE)
        XCTAssertTrue(overlay.isClickable)
        XCTAssertEqual((overlay.background as? AColorDrawable)?.color, argbInt(0xB8000000))
        XCTAssertEqual(overlay.elevation, 0)
        let status = assertView(root, R.id.oneOnOneStatus, ATextView.self)
        // Android 2ba5512: no maxLines (and no ellipsize) on the status line in either layout.
        XCTAssertEqual(status.maxLines, Int(Int32.max))
        XCTAssertNil(status.ellipsize)
        XCTAssertEqual(status.text, AResources.getString(R.string.minik_swish_one_on_one_start_hint))
        // Android 6b21d6b (832ae1e): the question card's only child is a vertical LinearLayout (match x wrap) holding
        // oneOnOneQuestionScroll (match x 0dp, weight 1, no fillViewport, overScrollMode never: as tall as the question
        // and answers, scrolling only when the card has no more room) and, below it, the row of Continue and Exit
        // game, never cut off. The prompt has no maxLines.
        let questionScroll = assertView(root, R.id.oneOnOneQuestionScroll, AScrollView.self)
        XCTAssertEqual(question.children.count, 1)
        let cardColumn = question.children.first as! ALinearLayout
        XCTAssertEqual(cardColumn.orientation, ALinearLayout.VERTICAL)
        XCTAssertEqual(cardColumn.layoutParams?.width, AViewGroup.LayoutParams.MATCH_PARENT)
        XCTAssertEqual(cardColumn.layoutParams?.height, AViewGroup.LayoutParams.WRAP_CONTENT)
        XCTAssertEqual(cardColumn.children.count, 2)
        XCTAssertTrue(cardColumn.children.first === questionScroll)
        XCTAssertFalse(questionScroll.isFillViewport)
        XCTAssertEqual(questionScroll.overScrollMode, AView.OVER_SCROLL_NEVER)
        let scrollParams = questionScroll.layoutParams as! ALinearLayout.LayoutParams
        XCTAssertEqual(scrollParams.width, AViewGroup.LayoutParams.MATCH_PARENT)
        XCTAssertEqual(scrollParams.height, 0)
        XCTAssertEqual(scrollParams.weight, 1)
        let questionColumn = assertView(root, R.id.oneOnOneQuestionTitle, ATextView.self).parentGroup!
        XCTAssertTrue(questionColumn.parentGroup === questionScroll)
        XCTAssertEqual(questionScroll.children.count, 1)
        XCTAssertEqual(questionColumn.paddingBottom, 0)
        XCTAssertTrue(assertView(root, R.id.oneOnOneQuestionFeedback, ATextView.self).parentGroup === questionColumn)
        // Continue and Exit game are outside the scroll, in the card's second row.
        let actions = cardColumn.children[1] as! ALinearLayout
        XCTAssertTrue(assertView(root, R.id.oneOnOneQuestionContinue, AButton.self).parentGroup === actions)
        XCTAssertTrue(assertView(root, R.id.oneOnOneQuestionExit, AButton.self).parentGroup === actions)
        XCTAssertEqual(actions.layoutParams?.width, AViewGroup.LayoutParams.MATCH_PARENT)
        XCTAssertEqual(actions.layoutParams?.height, AViewGroup.LayoutParams.WRAP_CONTENT)
        XCTAssertEqual(actions.paddingTop, 0)
        XCTAssertEqual(assertView(root, R.id.oneOnOneQuestionPrompt, ATextView.self).maxLines, Int(Int32.max))
        let questionCardParams = question.layoutParams as! AConstraintLayout.LayoutParams
        XCTAssertTrue(questionCardParams.constrainedHeight)
        XCTAssertEqual(questionCardParams.bottomToBottom, AConstraintLayout.LayoutParams.PARENT_ID)
        XCTAssertEqual(assertView(root, R.id.oneOnOneQuestionPrompt, ATextView.self).rawTextDirection,
                       AView.TEXT_DIRECTION_LOCALE)
        let exit = assertView(root, TripleShotOneOnOneLayouts.IOS_EXIT_CONTROL_ID, AImageView.self)
        XCTAssertTrue(exit.isClickable)
        XCTAssertEqual(exit.contentDescription, AResources.getString(R.string.minik_swish_one_on_one_question_exit))
        XCTAssertEqual(exit.layoutParams?.width, px(44))
        XCTAssertEqual(exit.elevation, 0)
    }

    func testPortraitLayoutMatchesXml() {
        let root = TripleShotOneOnOneLayouts.buildPortrait()
        checkCommonTree(root)
        let hud = assertView(root, R.id.oneOnOneHudCard, ACardView.self)
        let hudParams = hud.layoutParams as! AConstraintLayout.LayoutParams
        XCTAssertEqual(hudParams.width, 0)
        XCTAssertEqual(hudParams.marginStart, px(8))
        XCTAssertEqual(hudParams.marginEnd, px(8))
        XCTAssertEqual(hudParams.topMargin, px(6))
        XCTAssertEqual(hudParams.topToTop, AConstraintLayout.LayoutParams.PARENT_ID)
        XCTAssertEqual(hud.radius, Float(18) * AResources.displayMetrics.density)
        XCTAssertEqual(hud.cardElevation, Float(5) * AResources.displayMetrics.density)
        XCTAssertEqual(hud.strokeWidth, px(1))
        XCTAssertEqual(hud.strokeColor, argbInt(0xD9FFFFFF))
        XCTAssertEqual(hud.cardBackgroundColor.defaultColor, argbInt(0xEFFFFDF7))
        XCTAssertEqual(assertView(root, R.id.oneOnOneHumanScore, ATextView.self).textSize,
                       Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 15)))
        XCTAssertNil(assertView(root, R.id.oneOnOneStatus, ATextView.self).ellipsize)
        let meterCard = assertView(root, R.id.oneOnOneShotMeterCard, ACardView.self)
        let meterParams = meterCard.layoutParams as! AConstraintLayout.LayoutParams
        XCTAssertEqual(meterParams.width, px(250))
        XCTAssertEqual(meterParams.topToBottom, R.id.oneOnOneHudCard)
        let meterContent = assertView(root, R.id.oneOnOneReleaseMeter, OneOnOneReleaseMeterView.self).parentGroup!
        XCTAssertEqual(meterContent.paddingLeft, px(14))
        XCTAssertEqual(meterContent.paddingTop, px(8))
        XCTAssertEqual(meterContent.paddingBottom, px(8))
        XCTAssertEqual(assertView(root, R.id.oneOnOneReleaseMeter, OneOnOneReleaseMeterView.self).layoutParams?.height, px(24))
        let hint = assertView(root, R.id.oneOnOneReleaseHint, ATextView.self)
        XCTAssertEqual((hint.layoutParams as? ALinearLayout.LayoutParams)?.topMargin, px(4))
        XCTAssertEqual(hint.textSize, Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 14)))
        let resultChance = assertView(root, R.id.oneOnOneShotResultCard, ACardView.self)
        let resultChanceParams = resultChance.layoutParams as! AConstraintLayout.LayoutParams
        XCTAssertEqual(resultChanceParams.topMargin, px(8))
        XCTAssertEqual(resultChanceParams.startToStart, AConstraintLayout.LayoutParams.PARENT_ID)
        XCTAssertEqual(resultChanceParams.endToEnd, AConstraintLayout.LayoutParams.PARENT_ID)
        XCTAssertEqual(resultChance.minimumWidth, px(170))
        XCTAssertEqual(resultChance.radius, Float(20) * AResources.displayMetrics.density)
        XCTAssertEqual(resultChance.cardElevation, Float(6) * AResources.displayMetrics.density)
        let percent = assertView(root, R.id.oneOnOneShotResultPercent, ATextView.self)
        XCTAssertEqual(percent.textSize, Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 38)))
        let resultContent = percent.parentGroup!
        XCTAssertEqual(resultContent.paddingLeft, px(22))
        XCTAssertEqual(resultContent.paddingTop, px(4))
        XCTAssertEqual(resultContent.paddingBottom, px(11))
        let word = assertView(root, R.id.oneOnOneShotResultWord, ATextView.self)
        XCTAssertEqual(word.textSize, Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 16)))
        XCTAssertEqual((word.layoutParams as? ALinearLayout.LayoutParams)?.topMargin, px(2))
        // The portrait legacy round controls set textAllCaps false; the 1dp fake button keeps the Material default.
        for id in [R.id.oneOnOneShootButton, R.id.oneOnOneBlockButton, R.id.oneOnOneJumpButton] {
            let control = assertView(root, id, TripleShotButton.self)
            XCTAssertFalse(control.isAllCaps, id)
            XCTAssertEqual(control.insetTop, 0, id)
            XCTAssertEqual(control.paddingTop, px(4), id)
        }
        XCTAssertTrue(assertView(root, R.id.oneOnOneFakeButton, TripleShotButton.self).isAllCaps)
        XCTAssertEqual(assertView(root, R.id.oneOnOneJumpButton, AButton.self).buttonStyle, AButton.Style.OUTLINED)
        // Portrait answers are a vertical list of TripleShotButtons.
        for id in [R.id.oneOnOneQuestionAnswer1, R.id.oneOnOneQuestionAnswer2, R.id.oneOnOneQuestionAnswer3,
                   R.id.oneOnOneQuestionAnswer4, R.id.oneOnOneQuestionContinue, R.id.oneOnOneQuestionExit,
                   R.id.oneOnOneHomeButton, R.id.oneOnOneAgainButton] {
            _ = assertView(root, id, TripleShotButton.self)
        }
        let answer1 = assertView(root, R.id.oneOnOneQuestionAnswer1, AButton.self)
        XCTAssertEqual(answer1.buttonStyle, AButton.Style.OUTLINED)
        XCTAssertEqual(answer1.minimumHeight, px(42))
        XCTAssertEqual(answer1.cornerRadius, px(14))
        XCTAssertEqual((answer1.layoutParams as? ALinearLayout.LayoutParams)?.topMargin, px(8))
        XCTAssertEqual((assertView(root, R.id.oneOnOneQuestionAnswer2, AButton.self).layoutParams
                            as? ALinearLayout.LayoutParams)?.topMargin, px(5))
        let exitButton = assertView(root, R.id.oneOnOneQuestionExit, AButton.self)
        XCTAssertEqual(exitButton.buttonStyle, AButton.Style.TEXT)
        XCTAssertEqual(exitButton.insetTop, 0)
        XCTAssertEqual(exitButton.insetBottom, 0)
        XCTAssertEqual(exitButton.paddingLeft, px(10))
        XCTAssertEqual(exitButton.layoutParams?.height, px(48))
        // Android 6b21d6b (832ae1e): far enough below the answers not to be tapped by mistake; the card is match_parent
        // wide (not 0dp); the question column pads 12dp at the start, top and end, Continue and Exit game's column at
        // the start, end and bottom.
        XCTAssertEqual((exitButton.layoutParams as? ALinearLayout.LayoutParams)?.topMargin, px(26))
        XCTAssertEqual((exitButton.layoutParams as? ALinearLayout.LayoutParams)?.gravity, AGravity.CENTER_HORIZONTAL)
        let questionCard = assertView(root, R.id.oneOnOneQuestionCard, ACardView.self)
        let questionCardParams = questionCard.layoutParams as! AConstraintLayout.LayoutParams
        XCTAssertEqual(questionCardParams.width, AViewGroup.LayoutParams.MATCH_PARENT)
        XCTAssertEqual(questionCardParams.marginStart, px(14))
        XCTAssertEqual(questionCardParams.marginEnd, px(14))
        XCTAssertEqual(questionCardParams.topToBottom, R.id.oneOnOneHudCard)
        XCTAssertEqual(questionCardParams.verticalBias, 0)
        let questionColumn = assertView(root, R.id.oneOnOneQuestionTitle, ATextView.self).parentGroup!
        XCTAssertEqual(questionColumn.paddingLeft, px(12))
        XCTAssertEqual(questionColumn.paddingTop, px(12))
        XCTAssertEqual(questionColumn.paddingRight, px(12))
        // Android aada212 (review 2026-12-09, item 1.1): the question title is @color/triple_shot_blue (was #7042B8).
        XCTAssertEqual(assertView(root, R.id.oneOnOneQuestionTitle, ATextView.self).currentTextColor,
                       R.color.triple_shot_blue)
        let actions = exitButton.parentGroup as! ALinearLayout
        XCTAssertEqual(actions.orientation, ALinearLayout.VERTICAL)
        XCTAssertEqual(actions.paddingLeft, px(12))
        XCTAssertEqual(actions.paddingRight, px(12))
        XCTAssertEqual(actions.paddingBottom, px(12))
        XCTAssertEqual((assertView(root, R.id.oneOnOneQuestionContinue, AButton.self).layoutParams
                            as? ALinearLayout.LayoutParams)?.topMargin, px(9))
        let resultCard = assertView(root, R.id.oneOnOneResultTitle, ATextView.self).parentGroup!.parentGroup as! ACardView
        XCTAssertEqual((resultCard.layoutParams as? AFrameLayout.LayoutParams)?.leftMargin, px(26))
        XCTAssertEqual(resultCard.layoutParams?.width, AViewGroup.LayoutParams.MATCH_PARENT)
        XCTAssertEqual(resultCard.cardElevation, Float(12) * AResources.displayMetrics.density)
        let exitParams = assertView(root, TripleShotOneOnOneLayouts.IOS_EXIT_CONTROL_ID, AImageView.self).layoutParams
            as! AConstraintLayout.LayoutParams
        XCTAssertEqual(exitParams.topToBottom, R.id.oneOnOneHudCard)
        XCTAssertEqual(exitParams.endToEnd, AConstraintLayout.LayoutParams.PARENT_ID)
    }

    func testLandscapeLayoutMatchesXml() {
        let root = TripleShotOneOnOneLayouts.buildLandscape()
        checkCommonTree(root)
        let hud = assertView(root, R.id.oneOnOneHudCard, ACardView.self)
        XCTAssertEqual(hud.layoutParams?.width, px(440))
        XCTAssertEqual((hud.layoutParams as? AConstraintLayout.LayoutParams)?.topMargin, px(5))
        XCTAssertEqual(hud.radius, Float(16) * AResources.displayMetrics.density)
        XCTAssertEqual(hud.cardElevation, Float(4) * AResources.displayMetrics.density)
        let status = assertView(root, R.id.oneOnOneStatus, ATextView.self)
        XCTAssertEqual(status.textSize, Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 9.5)))
        let meterCard = assertView(root, R.id.oneOnOneShotMeterCard, ACardView.self)
        let meterParams = meterCard.layoutParams as! AConstraintLayout.LayoutParams
        XCTAssertEqual(meterParams.width, px(230))
        XCTAssertEqual(meterParams.marginStart, px(8))
        XCTAssertEqual(meterParams.endToEnd, AConstraintLayout.LayoutParams.UNSET)
        let meterContent = assertView(root, R.id.oneOnOneReleaseMeter, OneOnOneReleaseMeterView.self).parentGroup!
        XCTAssertEqual(meterContent.paddingLeft, px(12))
        XCTAssertEqual(meterContent.paddingTop, px(6))
        XCTAssertEqual(assertView(root, R.id.oneOnOneReleaseMeter, OneOnOneReleaseMeterView.self).layoutParams?.height, px(20))
        let hint = assertView(root, R.id.oneOnOneReleaseHint, ATextView.self)
        XCTAssertEqual((hint.layoutParams as? ALinearLayout.LayoutParams)?.topMargin, px(3))
        XCTAssertEqual(hint.textSize, Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 12.5)))
        let resultChance = assertView(root, R.id.oneOnOneShotResultCard, ACardView.self)
        let resultChanceParams = resultChance.layoutParams as! AConstraintLayout.LayoutParams
        XCTAssertEqual(resultChanceParams.marginStart, px(8))
        XCTAssertEqual(resultChanceParams.topMargin, px(6))
        XCTAssertEqual(resultChanceParams.endToEnd, AConstraintLayout.LayoutParams.UNSET)
        XCTAssertEqual(resultChance.minimumWidth, px(160))
        XCTAssertEqual(resultChance.radius, Float(18) * AResources.displayMetrics.density)
        XCTAssertEqual(resultChance.cardElevation, Float(5) * AResources.displayMetrics.density)
        let percent = assertView(root, R.id.oneOnOneShotResultPercent, ATextView.self)
        XCTAssertEqual(percent.textSize, Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 34)))
        let resultContent = percent.parentGroup!
        XCTAssertEqual(resultContent.paddingLeft, px(18))
        XCTAssertEqual(resultContent.paddingTop, px(2))
        XCTAssertEqual(resultContent.paddingBottom, px(9))
        let word = assertView(root, R.id.oneOnOneShotResultWord, ATextView.self)
        XCTAssertEqual(word.textSize, Float(ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_SP, 14)))
        XCTAssertEqual((word.layoutParams as? ALinearLayout.LayoutParams)?.topMargin, px(1))
        let question = assertView(root, R.id.oneOnOneQuestionCard, ACardView.self)
        let questionParams = question.layoutParams as! AConstraintLayout.LayoutParams
        XCTAssertEqual(questionParams.width, px(560))
        XCTAssertEqual(questionParams.topToTop, AConstraintLayout.LayoutParams.PARENT_ID)
        XCTAssertEqual(questionParams.bottomToBottom, AConstraintLayout.LayoutParams.PARENT_ID)
        // Android 2ba5512: 6dp above and below the card, which never grows past the screen (then it scrolls).
        XCTAssertEqual(questionParams.topMargin, px(6))
        XCTAssertEqual(questionParams.bottomMargin, px(6))
        XCTAssertEqual(questionParams.verticalBias, 0.5)
        // Landscape uses plain MaterialButtons in a 2x2 grid.
        let answer1 = assertView(root, R.id.oneOnOneQuestionAnswer1, AButton.self)
        let answer2 = assertView(root, R.id.oneOnOneQuestionAnswer2, AButton.self)
        XCTAssertFalse(answer1 is TripleShotButton)
        XCTAssertTrue(answer1.parentGroup === answer2.parentGroup)
        XCTAssertEqual((answer1.layoutParams as? ALinearLayout.LayoutParams)?.weight, 1)
        XCTAssertEqual((answer1.layoutParams as? ALinearLayout.LayoutParams)?.marginEnd, px(3))
        XCTAssertEqual((answer2.layoutParams as? ALinearLayout.LayoutParams)?.marginStart, px(3))
        XCTAssertEqual(answer1.minimumHeight, px(38))
        let continueButton = assertView(root, R.id.oneOnOneQuestionContinue, AButton.self)
        let exitButton = assertView(root, R.id.oneOnOneQuestionExit, AButton.self)
        XCTAssertTrue(continueButton.parentGroup === exitButton.parentGroup)
        XCTAssertEqual(continueButton.layoutParams?.width, px(210))
        XCTAssertEqual(continueButton.layoutParams?.height, px(38))
        // 48dp in the XML (layout-land fragment_triple_shot_one_on_one.xml, unchanged since 6c38131).
        XCTAssertEqual(exitButton.layoutParams?.height, px(48))
        // Android 6b21d6b (832ae1e): Exit game 16dp below the row's top (was 10dp); the question column pads 10dp at the
        // start, top and end, the button row (horizontal) at the start, end and bottom.
        XCTAssertEqual((exitButton.layoutParams as? ALinearLayout.LayoutParams)?.topMargin, px(16))
        XCTAssertEqual((exitButton.layoutParams as? ALinearLayout.LayoutParams)?.marginStart, px(5))
        XCTAssertEqual((continueButton.layoutParams as? ALinearLayout.LayoutParams)?.topMargin, px(4))
        let questionColumn = assertView(root, R.id.oneOnOneQuestionTitle, ATextView.self).parentGroup!
        XCTAssertEqual(questionColumn.paddingLeft, px(10))
        XCTAssertEqual(questionColumn.paddingTop, px(10))
        XCTAssertEqual(questionColumn.paddingRight, px(10))
        // Android aada212 (review 2026-12-09, item 1.1): the question title is @color/triple_shot_blue (was #7042B8).
        XCTAssertEqual(assertView(root, R.id.oneOnOneQuestionTitle, ATextView.self).currentTextColor,
                       R.color.triple_shot_blue)
        let actions = exitButton.parentGroup as! ALinearLayout
        XCTAssertEqual(actions.orientation, ALinearLayout.HORIZONTAL)
        XCTAssertEqual(actions.paddingLeft, px(10))
        XCTAssertEqual(actions.paddingRight, px(10))
        XCTAssertEqual(actions.paddingBottom, px(10))
        let controls = assertView(root, R.id.oneOnOneControls, ACardView.self)
        XCTAssertEqual(controls.layoutParams?.width, px(1))
        // Landscape legacy controls: plain 1dp MaterialButtons with the Material defaults (all caps).
        for id in [R.id.oneOnOneShootButton, R.id.oneOnOneFakeButton, R.id.oneOnOneBlockButton,
                   R.id.oneOnOneJumpButton] {
            let control = assertView(root, id, AButton.self)
            XCTAssertFalse(control is TripleShotButton, id)
            XCTAssertTrue(control.isAllCaps, id)
            XCTAssertEqual(control.layoutParams?.width, px(1), id)
        }
        // Landscape Home is a filled pink MaterialButton with white text (Android 2150c8c), not a TripleShotButton:
        // the game-over code must not need a TripleShotButton there (Android's cast crashed every landscape game end).
        let home = assertView(root, R.id.oneOnOneHomeButton, AButton.self)
        XCTAssertFalse(home is TripleShotButton)
        XCTAssertEqual(home.buttonStyle, AButton.Style.FILLED)
        XCTAssertEqual(home.currentTextColor, argbInt(0xFFFFFFFF))
        XCTAssertEqual(home.backgroundTintList?.defaultColor, argbInt(0xFFE91E63))
        XCTAssertEqual(home.cornerRadius, px(14))
        let resultCard = assertView(root, R.id.oneOnOneResultTitle, ATextView.self).parentGroup!.parentGroup as! ACardView
        XCTAssertEqual(resultCard.layoutParams?.width, px(520))
        XCTAssertEqual((resultCard.layoutParams as? AFrameLayout.LayoutParams)?.gravity, AGravity.CENTER)
        let exitParams = assertView(root, TripleShotOneOnOneLayouts.IOS_EXIT_CONTROL_ID, AImageView.self).layoutParams
            as! AConstraintLayout.LayoutParams
        XCTAssertEqual(exitParams.topToTop, AConstraintLayout.LayoutParams.PARENT_ID)
        XCTAssertEqual(exitParams.topMargin, px(5))
    }

    /// iOS-only rule: the exit control yields to the question card and the result overlay (each has its own exit).
    func testIosExitControlYieldsToQuestionCardAndResultOverlay() {
        for root in [TripleShotOneOnOneLayouts.buildPortrait(), TripleShotOneOnOneLayouts.buildLandscape()] {
            let layout = root as! TripleShotOneOnOneRootLayout
            let exit: AView = root.findViewById(TripleShotOneOnOneLayouts.IOS_EXIT_CONTROL_ID)!
            let question: AView = root.findViewById(R.id.oneOnOneQuestionCard)!
            let overlay: AView = root.findViewById(R.id.oneOnOneResultOverlay)!
            layout.syncIosExitControl()
            XCTAssertEqual(exit.visibility, AView.VISIBLE)
            question.visibility = AView.VISIBLE
            layout.syncIosExitControl()
            XCTAssertEqual(exit.visibility, AView.INVISIBLE)
            question.visibility = AView.GONE
            layout.syncIosExitControl()
            XCTAssertEqual(exit.visibility, AView.VISIBLE)
            // Driven by real layout passes, as at run time.
            let width = AMeasureSpec.makeMeasureSpec(1170, AMeasureSpec.EXACTLY)
            let height = AMeasureSpec.makeMeasureSpec(2532, AMeasureSpec.EXACTLY)
            overlay.visibility = AView.VISIBLE
            root.measure(width, height)
            root.layout(0, 0, 1170, 2532)
            XCTAssertEqual(exit.visibility, AView.INVISIBLE)
            overlay.visibility = AView.GONE
            root.measure(width, height)
            root.layout(0, 0, 1170, 2532)
            XCTAssertEqual(exit.visibility, AView.VISIBLE)
        }
    }

    // MARK: Golden data (golden.txt of work/s-one1/harness)

    static let chanceDrivenSkillData = """
CDS 31337 HUMAN 1 3 INSIDE JUMPER 0xbf350eb4 0x3c66e3ac 0x0 0x0 0x0
CDS 31337 HUMAN 1 3 INSIDE LAYUP 0xbf3243e8 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 3 INSIDE DUNK 0xbf345c64 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 3 MID_RANGE JUMPER 0xbf3adfbe 0x3c66e3ac 0x0 0x0 0x0
CDS 31337 HUMAN 1 3 MID_RANGE LAYUP 0xbf3243e8 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 3 MID_RANGE DUNK 0xbf345c64 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 3 THREE_POINT JUMPER 0xbf419e87 0x3c035db0 0x0 0x0 0x0
CDS 31337 HUMAN 1 3 THREE_POINT LAYUP 0xbf3243e8 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 3 THREE_POINT DUNK 0xbf345c64 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 INSIDE JUMPER 0xbf350eb4 0x3c66e3ac 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 INSIDE LAYUP 0xbf3243e8 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 INSIDE DUNK 0xbf345c64 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 MID_RANGE JUMPER 0xbf3adfbe 0x3c66e3ac 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 MID_RANGE LAYUP 0xbf3243e8 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 MID_RANGE DUNK 0xbf345c64 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 THREE_POINT JUMPER 0xbf419e87 0x3c035db0 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 THREE_POINT LAYUP 0xbf3243e8 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 8 THREE_POINT DUNK 0xbf345c64 0x3cc06864 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 20 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 INSIDE JUMPER 0xbf4308cf 0xbc3db63a 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 INSIDE LAYUP 0xbf3e7ebf 0xbc9e17da 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 INSIDE DUNK 0xbf3d18b4 0xbc9e17da 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 MID_RANGE JUMPER 0xbf4e17a2 0xbc3db63a 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 MID_RANGE LAYUP 0xbf3e7ebf 0xbc9e17da 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 MID_RANGE DUNK 0xbf3d18b4 0xbc9e17da 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 THREE_POINT JUMPER 0xbeae147b 0xbd87e810 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 THREE_POINT LAYUP 0xbf3e7ebf 0xbc9e17da 0x0 0x0 0x0
CDS 31337 HUMAN 1 40 THREE_POINT DUNK 0xbf3d18b4 0xbc9e17da 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 INSIDE JUMPER 0xbf47234b 0x3c5c8268 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 INSIDE LAYUP 0xbf4215ec 0x3cb7c200 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 INSIDE DUNK 0xbf3fa942 0x3cb7c200 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 MID_RANGE JUMPER 0xbf53bc0d 0x3c5c8268 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 MID_RANGE LAYUP 0xbf4215ec 0x3cb7c200 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 MID_RANGE DUNK 0xbf3fa942 0x3cb7c200 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 THREE_POINT JUMPER 0xbf6a4cda 0x3c33cc82 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 THREE_POINT LAYUP 0xbf4215ec 0x3cb7c200 0x0 0x0 0x0
CDS 31337 HUMAN 1 57 THREE_POINT DUNK 0xbf3fa942 0x3cb7c200 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 INSIDE JUMPER 0x3f363c8e 0x3c79218a 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 INSIDE LAYUP 0x3f334c07 0x3ccf9bf2 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 INSIDE DUNK 0x3f35190c 0x3ccf9bf2 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 MID_RANGE JUMPER 0x3f3c7ec9 0x3c79218a 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 MID_RANGE LAYUP 0x3f334c07 0x3ccf9bf2 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 MID_RANGE DUNK 0x3f35190c 0x3ccf9bf2 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 THREE_POINT JUMPER 0x3f4445b0 0x3c2c98e6 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 THREE_POINT LAYUP 0x3f334c07 0x3ccf9bf2 0x0 0x0 0x0
CDS 31337 HUMAN 1 70 THREE_POINT DUNK 0x3f35190c 0x3ccf9bf2 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 82 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 95 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1 120 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 INSIDE JUMPER 0xbf3e44bb 0x3c2ad564 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 INSIDE LAYUP 0xbf3a532e 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 INSIDE DUNK 0xbf3a1e28 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 MID_RANGE JUMPER 0xbf478a07 0x3c2ad564 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 MID_RANGE LAYUP 0xbf3a532e 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 MID_RANGE DUNK 0xbf3a1e28 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 THREE_POINT JUMPER 0xbf565816 0xbc88bf23 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 THREE_POINT LAYUP 0xbf3a532e 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 3 THREE_POINT DUNK 0xbf3a1e28 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 INSIDE JUMPER 0xbf3e44bb 0x3c2ad564 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 INSIDE LAYUP 0xbf3a532e 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 INSIDE DUNK 0xbf3a1e28 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 MID_RANGE JUMPER 0xbf478a07 0x3c2ad564 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 MID_RANGE LAYUP 0xbf3a532e 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 MID_RANGE DUNK 0xbf3a1e28 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 THREE_POINT JUMPER 0xbf565816 0xbc88bf23 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 THREE_POINT LAYUP 0xbf3a532e 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 8 THREE_POINT DUNK 0xbf3a1e28 0x3c8e5c7d 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 INSIDE JUMPER 0x3f4695ec 0x3c6f4ee0 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 INSIDE LAYUP 0x3f419a39 0x3cc76c65 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 INSIDE DUNK 0x3f3f50e7 0x3cc76c65 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 MID_RANGE JUMPER 0x3f52f9ab 0x3c6f4ee0 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 MID_RANGE LAYUP 0x3f419a39 0x3cc76c65 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 MID_RANGE DUNK 0x3f3f50e7 0x3cc76c65 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 THREE_POINT JUMPER 0x3f690ec5 0x3c4fbbf2 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 THREE_POINT LAYUP 0x3f419a39 0x3cc76c65 0x0 0x0 0x0
CDS 31337 HUMAN 2 20 THREE_POINT DUNK 0x3f3f50e7 0x3cc76c65 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 INSIDE JUMPER 0xbf474908 0x3c2fedc4 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 INSIDE LAYUP 0xbf4236f2 0x3c929b78 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 INSIDE DUNK 0xbf3fc0d8 0x3c929b78 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 MID_RANGE JUMPER 0xbf53eff1 0x3c2fedc4 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 MID_RANGE LAYUP 0xbf4236f2 0x3c929b78 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 MID_RANGE DUNK 0xbf3fc0d8 0x3c929b78 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 THREE_POINT JUMPER 0xbf6aa1c4 0xbc24d40a 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 THREE_POINT LAYUP 0xbf4236f2 0x3c929b78 0x0 0x0 0x0
CDS 31337 HUMAN 2 40 THREE_POINT DUNK 0xbf3fc0d8 0x3c929b78 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 57 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 INSIDE JUMPER 0x3f474994 0xbbe6b1b3 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 INSIDE LAYUP 0x3f42376c 0xbc403ec0 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 INSIDE DUNK 0x3f3fc130 0xbc403ec0 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 MID_RANGE JUMPER 0x3f53f0b2 0xbbe6b1b3 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 MID_RANGE LAYUP 0x3f42376c 0xbc403ec0 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 MID_RANGE DUNK 0x3f3fc130 0xbc403ec0 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 THREE_POINT JUMPER 0x3eae147b 0xbd899fb4 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 THREE_POINT LAYUP 0x3f42376c 0xbc403ec0 0x0 0x0 0x0
CDS 31337 HUMAN 2 70 THREE_POINT DUNK 0x3f3fc130 0xbc403ec0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 82 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 95 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 2 120 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 INSIDE JUMPER 0x3f3b94c4 0x3c3cc3e6 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 INSIDE LAYUP 0x3f37f936 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 INSIDE DUNK 0x3f38702d 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 MID_RANGE JUMPER 0x3f43d813 0x3c3cc3e6 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 MID_RANGE LAYUP 0x3f37f936 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 MID_RANGE DUNK 0x3f38702d 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 THREE_POINT JUMPER 0x3f504c2a 0xbc4252c7 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 THREE_POINT LAYUP 0x3f37f936 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 3 THREE_POINT DUNK 0x3f38702d 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 INSIDE JUMPER 0x3f3b94c4 0x3c3cc3e6 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 INSIDE LAYUP 0x3f37f936 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 INSIDE DUNK 0x3f38702d 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 MID_RANGE JUMPER 0x3f43d813 0x3c3cc3e6 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 MID_RANGE LAYUP 0x3f37f936 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 MID_RANGE DUNK 0x3f38702d 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 THREE_POINT JUMPER 0x3f504c2a 0xbc4252c7 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 THREE_POINT LAYUP 0x3f37f936 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 8 THREE_POINT DUNK 0x3f38702d 0x3c9d4dea 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 INSIDE JUMPER 0x3f39a9cc 0xbc2c9d73 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 INSIDE LAYUP 0x3f364b9d 0xbc8fd88a 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 INSIDE DUNK 0x3f373d53 0xbc8fd88a 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 MID_RANGE JUMPER 0x3f4134ff 0xbc2c9d73 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 MID_RANGE LAYUP 0x3f364b9d 0xbc8fd88a 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 MID_RANGE DUNK 0x3f373d53 0xbc8fd88a 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 THREE_POINT JUMPER 0x3f4bfb7d 0xbc553c7c 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 THREE_POINT LAYUP 0x3f364b9d 0xbc8fd88a 0x0 0x0 0x0
CDS 31337 HUMAN 3 20 THREE_POINT DUNK 0x3f373d53 0xbc8fd88a 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 INSIDE JUMPER 0x3f41e207 0x3c8bd71a 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 INSIDE LAYUP 0x3f3d7cd1 0x3ce9112c 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 INSIDE DUNK 0x3f3c6078 0x3ce9112c 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 MID_RANGE JUMPER 0x3f4c8250 0x3c8bd71a 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 MID_RANGE LAYUP 0x3f3d7cd1 0x3ce9112c 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 MID_RANGE DUNK 0x3f3c6078 0x3ce9112c 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 THREE_POINT JUMPER 0x3f5e7a02 0x3c365dc0 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 THREE_POINT LAYUP 0x3f3d7cd1 0x3ce9112c 0x0 0x0 0x0
CDS 31337 HUMAN 3 40 THREE_POINT DUNK 0x3f3c6078 0x3ce9112c 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 57 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 70 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 82 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 95 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 3 120 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 INSIDE JUMPER 0x3f42ff37 0x3c8a29a0 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 INSIDE LAYUP 0x3f3e765b 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 INSIDE DUNK 0x3f3d12b6 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 MID_RANGE JUMPER 0x3f4e0a72 0x3c8a29a0 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 MID_RANGE LAYUP 0x3f3e765b 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 MID_RANGE DUNK 0x3f3d12b6 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 THREE_POINT JUMPER 0x3f60fbae 0x3bd0ebaf 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 THREE_POINT LAYUP 0x3f3e765b 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 3 THREE_POINT DUNK 0x3f3d12b6 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 INSIDE JUMPER 0x3f42ff37 0x3c8a29a0 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 INSIDE LAYUP 0x3f3e765b 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 INSIDE DUNK 0x3f3d12b6 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 MID_RANGE JUMPER 0x3f4e0a72 0x3c8a29a0 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 MID_RANGE LAYUP 0x3f3e765b 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 MID_RANGE DUNK 0x3f3d12b6 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 THREE_POINT JUMPER 0x3f60fbae 0x3bd0ebaf 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 THREE_POINT LAYUP 0x3f3e765b 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 8 THREE_POINT DUNK 0x3f3d12b6 0x3ce6455f 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 INSIDE JUMPER 0x3f463326 0xbbdb618e 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 INSIDE LAYUP 0x3f4143cc 0xbc36d14b 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 INSIDE DUNK 0x3f3f132b 0xbc36d14b 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 MID_RANGE JUMPER 0x3f5271da 0xbbdb618e 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 MID_RANGE LAYUP 0x3f4143cc 0xbc36d14b 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 MID_RANGE DUNK 0x3f3f132b 0xbc36d14b 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 THREE_POINT JUMPER 0x3eae147b 0xbd867fc8 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 THREE_POINT LAYUP 0x3f4143cc 0xbc36d14b 0x0 0x0 0x0
CDS 31337 HUMAN 4 20 THREE_POINT DUNK 0x3f3f132b 0xbc36d14b 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 INSIDE JUMPER 0x3f3504d6 0xbc15502a 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 INSIDE LAYUP 0x3f323b46 0xbc78daf0 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 INSIDE DUNK 0x3f345639 0xbc78daf0 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 MID_RANGE JUMPER 0x3f3ad22d 0xbc15502a 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 MID_RANGE LAYUP 0x3f323b46 0xbc78daf0 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 MID_RANGE DUNK 0x3f345639 0xbc78daf0 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 THREE_POINT JUMPER 0x3eae147b 0xbd91a979 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 THREE_POINT LAYUP 0x3f323b46 0xbc78daf0 0x0 0x0 0x0
CDS 31337 HUMAN 4 40 THREE_POINT DUNK 0x3f345639 0xbc78daf0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 57 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 70 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 82 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 95 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 4 120 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 3 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 3 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 3 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 8 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 8 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 8 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 20 INSIDE JUMPER 0xbf457c2f 0xbc6e57c7 0x0 0x0 0x0
CDS 31337 HUMAN 9 20 MID_RANGE JUMPER 0xbf517646 0xbc6e57c7 0x0 0x0 0x0
CDS 31337 HUMAN 9 20 THREE_POINT JUMPER 0xbf6694db 0x3c8d1e94 0x0 0x0 0x0
CDS 31337 HUMAN 9 40 INSIDE JUMPER 0xbf356d41 0x3bd55006 0x0 0x0 0x0
CDS 31337 HUMAN 9 40 MID_RANGE JUMPER 0xbf3b61bf 0x3bd55006 0x0 0x0 0x0
CDS 31337 HUMAN 9 40 THREE_POINT JUMPER 0xbf427344 0xbbe8e1c5 0x0 0x0 0x0
CDS 31337 HUMAN 9 57 INSIDE JUMPER 0xbf42c49f 0xbc3a6a5d 0x0 0x0 0x0
CDS 31337 HUMAN 9 57 MID_RANGE JUMPER 0xbf4db9e1 0xbc3a6a5d 0x0 0x0 0x0
CDS 31337 HUMAN 9 57 THREE_POINT JUMPER 0xbeae147b 0xbd526f6b 0x0 0x0 0x0
CDS 31337 HUMAN 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9 95 INSIDE JUMPER 0x3f4337fa 0x3be4af2c 0x0 0x0 0x0
CDS 31337 HUMAN 9 95 MID_RANGE JUMPER 0x3f4e587e 0x3be4af2c 0x0 0x0 0x0
CDS 31337 HUMAN 9 95 THREE_POINT JUMPER 0x3f617b65 0xbc442980 0x0 0x0 0x0
CDS 31337 HUMAN 9 120 INSIDE JUMPER 0x3f4337fa 0x3be4af2c 0x0 0x0 0x0
CDS 31337 HUMAN 9 120 MID_RANGE JUMPER 0x3f4e587e 0x3be4af2c 0x0 0x0 0x0
CDS 31337 HUMAN 9 120 THREE_POINT JUMPER 0x3f617b65 0xbc442980 0x0 0x0 0x0
CDS 31337 HUMAN 1000 3 INSIDE JUMPER 0xbf38bceb 0xbc7450d9 0x0 0x0 0x0
CDS 31337 HUMAN 1000 3 MID_RANGE JUMPER 0xbf3fef49 0xbc7450d9 0x0 0x0 0x0
CDS 31337 HUMAN 1000 3 THREE_POINT JUMPER 0xbeae147b 0x3d9e553a 0x0 0x0 0x0
CDS 31337 HUMAN 1000 8 INSIDE JUMPER 0xbf38bceb 0xbc7450d9 0x0 0x0 0x0
CDS 31337 HUMAN 1000 8 MID_RANGE JUMPER 0xbf3fef49 0xbc7450d9 0x0 0x0 0x0
CDS 31337 HUMAN 1000 8 THREE_POINT JUMPER 0xbeae147b 0x3d9e553a 0x0 0x0 0x0
CDS 31337 HUMAN 1000 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 57 INSIDE JUMPER 0xbf346b0d 0x3c80df37 0x0 0x0 0x0
CDS 31337 HUMAN 1000 57 MID_RANGE JUMPER 0xbf39feb7 0x3c80df37 0x0 0x0 0x0
CDS 31337 HUMAN 1000 57 THREE_POINT JUMPER 0xbf402e4e 0x3bd22a30 0x0 0x0 0x0
CDS 31337 HUMAN 1000 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 1000 95 INSIDE JUMPER 0x3f46fc7b 0x3c70f780 0x0 0x0 0x0
CDS 31337 HUMAN 1000 95 MID_RANGE JUMPER 0x3f5386af 0x3c70f780 0x0 0x0 0x0
CDS 31337 HUMAN 1000 95 THREE_POINT JUMPER 0x3f69f586 0x3c4750da 0x0 0x0 0x0
CDS 31337 HUMAN 1000 120 INSIDE JUMPER 0x3f46fc7b 0x3c70f780 0x0 0x0 0x0
CDS 31337 HUMAN 1000 120 MID_RANGE JUMPER 0x3f5386af 0x3c70f780 0x0 0x0 0x0
CDS 31337 HUMAN 1000 120 THREE_POINT JUMPER 0x3f69f586 0x3c4750da 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 3 INSIDE JUMPER 0x3f39b3d0 0xbc78c1b2 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 3 MID_RANGE JUMPER 0x3f4142c4 0xbc78c1b2 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 3 THREE_POINT JUMPER 0x3eae147b 0x3dadd24e 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 8 INSIDE JUMPER 0x3f39b3d0 0xbc78c1b2 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 8 MID_RANGE JUMPER 0x3f4142c4 0xbc78c1b2 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 8 THREE_POINT JUMPER 0x3eae147b 0x3dadd24e 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 20 INSIDE JUMPER 0xbf37c7b8 0x3bfa8c47 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 20 MID_RANGE JUMPER 0xbf3e9e23 0x3bfa8c47 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 20 THREE_POINT JUMPER 0xbf47becf 0xbc5fd59c 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 40 INSIDE JUMPER 0x3f428f26 0x3bd966b3 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 40 MID_RANGE JUMPER 0x3f4d705a 0x3bd966b3 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 40 THREE_POINT JUMPER 0x3f5fff87 0xbc1c6373 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 HUMAN 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 3 INSIDE JUMPER 0xbf3983b7 0x3c38fe4a 0x0 0x0 0x0
CDS 31337 BOT 1 3 INSIDE LAYUP 0xbf362a4a 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 3 INSIDE DUNK 0xbf372585 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 3 MID_RANGE JUMPER 0xbf4100a1 0x3c38fe4a 0x0 0x0 0x0
CDS 31337 BOT 1 3 MID_RANGE LAYUP 0xbf362a4a 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 3 MID_RANGE DUNK 0xbf372585 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 3 THREE_POINT JUMPER 0xbf4ba5cd 0xbc8b19e8 0x0 0x0 0x0
CDS 31337 BOT 1 3 THREE_POINT LAYUP 0xbf362a4a 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 3 THREE_POINT DUNK 0xbf372585 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 8 INSIDE JUMPER 0xbf3983b7 0x3c38fe4a 0x0 0x0 0x0
CDS 31337 BOT 1 8 INSIDE LAYUP 0xbf362a4a 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 8 INSIDE DUNK 0xbf372585 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 8 MID_RANGE JUMPER 0xbf4100a1 0x3c38fe4a 0x0 0x0 0x0
CDS 31337 BOT 1 8 MID_RANGE LAYUP 0xbf362a4a 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 8 MID_RANGE DUNK 0xbf372585 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 8 THREE_POINT JUMPER 0xbf4ba5cd 0xbc8b19e8 0x0 0x0 0x0
CDS 31337 BOT 1 8 THREE_POINT LAYUP 0xbf362a4a 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 8 THREE_POINT DUNK 0xbf372585 0x3c9a293d 0x0 0x0 0x0
CDS 31337 BOT 1 20 INSIDE JUMPER 0x3f379776 0x3c83514e 0x0 0x0 0x0
CDS 31337 BOT 1 20 INSIDE LAYUP 0x3f347b92 0x3cdadcd8 0x0 0x0 0x0
CDS 31337 BOT 1 20 INSIDE DUNK 0x3f35f1dd 0x3cdadcd8 0x0 0x0 0x0
CDS 31337 BOT 1 20 MID_RANGE JUMPER 0x3f3e5bc9 0x3c83514e 0x0 0x0 0x0
CDS 31337 BOT 1 20 MID_RANGE LAYUP 0x3f347b92 0x3cdadcd8 0x0 0x0 0x0
CDS 31337 BOT 1 20 MID_RANGE DUNK 0x3f35f1dd 0x3cdadcd8 0x0 0x0 0x0
CDS 31337 BOT 1 20 THREE_POINT JUMPER 0x3f47523c 0x3c4450a0 0x0 0x0 0x0
CDS 31337 BOT 1 20 THREE_POINT LAYUP 0x3f347b92 0x3cdadcd8 0x0 0x0 0x0
CDS 31337 BOT 1 20 THREE_POINT DUNK 0x3f35f1dd 0x3cdadcd8 0x0 0x0 0x0
CDS 31337 BOT 1 40 INSIDE JUMPER 0xbf44ee18 0xbc4caae7 0x0 0x0 0x0
CDS 31337 BOT 1 40 INSIDE LAYUP 0xbf40275f 0xbcaa8e6a 0x0 0x0 0x0
CDS 31337 BOT 1 40 INSIDE DUNK 0xbf3e4802 0xbcaa8e6a 0x0 0x0 0x0
CDS 31337 BOT 1 40 MID_RANGE JUMPER 0xbf50b2e6 0xbc4caae7 0x0 0x0 0x0
CDS 31337 BOT 1 40 MID_RANGE LAYUP 0xbf40275f 0xbcaa8e6a 0x0 0x0 0x0
CDS 31337 BOT 1 40 MID_RANGE DUNK 0xbf3e4802 0xbcaa8e6a 0x0 0x0 0x0
CDS 31337 BOT 1 40 THREE_POINT JUMPER 0xbf655526 0x3c56d95a 0x0 0x0 0x0
CDS 31337 BOT 1 40 THREE_POINT LAYUP 0xbf40275f 0xbcaa8e6a 0x0 0x0 0x0
CDS 31337 BOT 1 40 THREE_POINT DUNK 0xbf3e4802 0xbcaa8e6a 0x0 0x0 0x0
CDS 31337 BOT 1 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 57 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 57 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 57 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 57 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 57 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 57 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 70 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 82 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 95 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1 120 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 3 INSIDE JUMPER 0xbf3fd72c 0x3c1a22fe 0x0 0x0 0x0
CDS 31337 BOT 2 3 INSIDE LAYUP 0xbf3bb351 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 3 INSIDE DUNK 0xbf3b19af 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 3 MID_RANGE JUMPER 0xbf49b362 0x3c1a22fe 0x0 0x0 0x0
CDS 31337 BOT 2 3 MID_RANGE LAYUP 0xbf3bb351 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 3 MID_RANGE DUNK 0xbf3b19af 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 3 THREE_POINT JUMPER 0xbf59e195 0xbc76a784 0x0 0x0 0x0
CDS 31337 BOT 2 3 THREE_POINT LAYUP 0xbf3bb351 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 3 THREE_POINT DUNK 0xbf3b19af 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 8 INSIDE JUMPER 0xbf3fd72c 0x3c1a22fe 0x0 0x0 0x0
CDS 31337 BOT 2 8 INSIDE LAYUP 0xbf3bb351 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 8 INSIDE DUNK 0xbf3b19af 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 8 MID_RANGE JUMPER 0xbf49b362 0x3c1a22fe 0x0 0x0 0x0
CDS 31337 BOT 2 8 MID_RANGE LAYUP 0xbf3bb351 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 8 MID_RANGE DUNK 0xbf3b19af 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 8 THREE_POINT JUMPER 0xbf59e195 0xbc76a784 0x0 0x0 0x0
CDS 31337 BOT 2 8 THREE_POINT LAYUP 0xbf3bb351 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 8 THREE_POINT DUNK 0xbf3b19af 0x3c80727e 0x0 0x0 0x0
CDS 31337 BOT 2 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 20 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 20 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 20 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 20 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 20 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 20 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 40 INSIDE JUMPER 0xbf3437a1 0x3bf4b6fc 0x0 0x0 0x0
CDS 31337 BOT 2 40 INSIDE LAYUP 0xbf3187b7 0x3c4bedd2 0x0 0x0 0x0
CDS 31337 BOT 2 40 INSIDE DUNK 0xbf33d5f8 0x3c4bedd2 0x0 0x0 0x0
CDS 31337 BOT 2 40 MID_RANGE JUMPER 0xbf39b804 0x3bf4b6fc 0x0 0x0 0x0
CDS 31337 BOT 2 40 MID_RANGE LAYUP 0xbf3187b7 0x3c4bedd2 0x0 0x0 0x0
CDS 31337 BOT 2 40 MID_RANGE DUNK 0xbf33d5f8 0x3c4bedd2 0x0 0x0 0x0
CDS 31337 BOT 2 40 THREE_POINT JUMPER 0xbf3fba9c 0xbc06f9c8 0x0 0x0 0x0
CDS 31337 BOT 2 40 THREE_POINT LAYUP 0xbf3187b7 0x3c4bedd2 0x0 0x0 0x0
CDS 31337 BOT 2 40 THREE_POINT DUNK 0xbf33d5f8 0x3c4bedd2 0x0 0x0 0x0
CDS 31337 BOT 2 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 57 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 57 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 57 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 57 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 57 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 57 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 70 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 82 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 95 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 2 120 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 3 INSIDE JUMPER 0xbf343d44 0x3c90c801 0x0 0x0 0x0
CDS 31337 BOT 3 3 INSIDE LAYUP 0xbf318ca6 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 3 INSIDE DUNK 0xbf33d97e 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 3 MID_RANGE JUMPER 0xbf39bfc4 0x3c90c801 0x0 0x0 0x0
CDS 31337 BOT 3 3 MID_RANGE LAYUP 0xbf318ca6 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 3 MID_RANGE DUNK 0xbf33d97e 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 3 THREE_POINT JUMPER 0xbf3fc74b 0x3c70648b 0x0 0x0 0x0
CDS 31337 BOT 3 3 THREE_POINT LAYUP 0xbf318ca6 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 3 THREE_POINT DUNK 0xbf33d97e 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 8 INSIDE JUMPER 0xbf343d44 0x3c90c801 0x0 0x0 0x0
CDS 31337 BOT 3 8 INSIDE LAYUP 0xbf318ca6 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 8 INSIDE DUNK 0xbf33d97e 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 8 MID_RANGE JUMPER 0xbf39bfc4 0x3c90c801 0x0 0x0 0x0
CDS 31337 BOT 3 8 MID_RANGE LAYUP 0xbf318ca6 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 8 MID_RANGE DUNK 0xbf33d97e 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 8 THREE_POINT JUMPER 0xbf3fc74b 0x3c70648b 0x0 0x0 0x0
CDS 31337 BOT 3 8 THREE_POINT LAYUP 0xbf318ca6 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 8 THREE_POINT DUNK 0xbf33d97e 0x3cf14d57 0x0 0x0 0x0
CDS 31337 BOT 3 20 INSIDE JUMPER 0x3f3c8fbb 0xbc1cdccb 0x0 0x0 0x0
CDS 31337 BOT 3 20 INSIDE LAYUP 0x3f38d4ce 0xbc82b7fe 0x0 0x0 0x0
CDS 31337 BOT 3 20 INSIDE DUNK 0x3f390d08 0xbc82b7fe 0x0 0x0 0x0
CDS 31337 BOT 3 20 MID_RANGE JUMPER 0x3f453127 0xbc1cdccb 0x0 0x0 0x0
CDS 31337 BOT 3 20 MID_RANGE LAYUP 0x3f38d4ce 0xbc82b7fe 0x0 0x0 0x0
CDS 31337 BOT 3 20 MID_RANGE DUNK 0x3f390d08 0xbc82b7fe 0x0 0x0 0x0
CDS 31337 BOT 3 20 THREE_POINT JUMPER 0x3f5280d7 0xbc20cecd 0x0 0x0 0x0
CDS 31337 BOT 3 20 THREE_POINT LAYUP 0x3f38d4ce 0xbc82b7fe 0x0 0x0 0x0
CDS 31337 BOT 3 20 THREE_POINT DUNK 0x3f390d08 0xbc82b7fe 0x0 0x0 0x0
CDS 31337 BOT 3 40 INSIDE JUMPER 0xbf3fdcc3 0xbc93528f 0x0 0x0 0x0
CDS 31337 BOT 3 40 INSIDE LAYUP 0xbf3bb835 0xbcf58999 0x0 0x0 0x0
CDS 31337 BOT 3 40 INSIDE DUNK 0xbf3b1d2d 0xbcf58999 0x0 0x0 0x0
CDS 31337 BOT 3 40 MID_RANGE JUMPER 0xbf49bb12 0xbc93528f 0x0 0x0 0x0
CDS 31337 BOT 3 40 MID_RANGE LAYUP 0xbf3bb835 0xbcf58999 0x0 0x0 0x0
CDS 31337 BOT 3 40 MID_RANGE DUNK 0xbf3b1d2d 0xbcf58999 0x0 0x0 0x0
CDS 31337 BOT 3 40 THREE_POINT JUMPER 0xbeae147b 0x3d9eceb8 0x0 0x0 0x0
CDS 31337 BOT 3 40 THREE_POINT LAYUP 0xbf3bb835 0xbcf58999 0x0 0x0 0x0
CDS 31337 BOT 3 40 THREE_POINT DUNK 0xbf3b1d2d 0xbcf58999 0x0 0x0 0x0
CDS 31337 BOT 3 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 57 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 57 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 57 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 57 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 57 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 57 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 70 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 82 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 95 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 3 120 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 3 INSIDE JUMPER 0x3f44925e 0x3c68740f 0x0 0x0 0x0
CDS 31337 BOT 4 3 INSIDE LAYUP 0x3f3fd71d 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 3 INSIDE DUNK 0x3f3e0eae 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 3 MID_RANGE JUMPER 0x3f5034c8 0x3c68740f 0x0 0x0 0x0
CDS 31337 BOT 4 3 MID_RANGE LAYUP 0x3f3fd71d 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 3 MID_RANGE DUNK 0x3f3e0eae 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 3 THREE_POINT JUMPER 0x3f6486c6 0x3c891cf6 0x0 0x0 0x0
CDS 31337 BOT 4 3 THREE_POINT LAYUP 0x3f3fd71d 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 3 THREE_POINT DUNK 0x3f3e0eae 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 8 INSIDE JUMPER 0x3f44925e 0x3c68740f 0x0 0x0 0x0
CDS 31337 BOT 4 8 INSIDE LAYUP 0x3f3fd71d 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 8 INSIDE DUNK 0x3f3e0eae 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 8 MID_RANGE JUMPER 0x3f5034c8 0x3c68740f 0x0 0x0 0x0
CDS 31337 BOT 4 8 MID_RANGE LAYUP 0x3f3fd71d 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 8 MID_RANGE DUNK 0x3f3e0eae 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 8 THREE_POINT JUMPER 0x3f6486c6 0x3c891cf6 0x0 0x0 0x0
CDS 31337 BOT 4 8 THREE_POINT LAYUP 0x3f3fd71d 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 8 THREE_POINT DUNK 0x3f3e0eae 0x3cc1b60c 0x0 0x0 0x0
CDS 31337 BOT 4 20 INSIDE JUMPER 0x3f42a795 0xbc48d916 0x0 0x0 0x0
CDS 31337 BOT 4 20 INSIDE LAYUP 0x3f3e29ad 0xbca75f92 0x0 0x0 0x0
CDS 31337 BOT 4 20 INSIDE DUNK 0x3f3cdbf1 0xbca75f92 0x0 0x0 0x0
CDS 31337 BOT 4 20 MID_RANGE JUMPER 0x3f4d91f3 0xbc48d916 0x0 0x0 0x0
CDS 31337 BOT 4 20 MID_RANGE LAYUP 0x3f3e29ad 0xbca75f92 0x0 0x0 0x0
CDS 31337 BOT 4 20 MID_RANGE DUNK 0x3f3cdbf1 0xbca75f92 0x0 0x0 0x0
CDS 31337 BOT 4 20 THREE_POINT JUMPER 0x3f603682 0x3bd5079c 0x0 0x0 0x0
CDS 31337 BOT 4 20 THREE_POINT LAYUP 0x3f3e29ad 0xbca75f92 0x0 0x0 0x0
CDS 31337 BOT 4 20 THREE_POINT DUNK 0x3f3cdbf1 0xbca75f92 0x0 0x0 0x0
CDS 31337 BOT 4 40 INSIDE JUMPER 0xbf38fe65 0x3c6fa91a 0x0 0x0 0x0
CDS 31337 BOT 4 40 INSIDE LAYUP 0xbf35b5a3 0x3cc7b796 0x0 0x0 0x0
CDS 31337 BOT 4 40 INSIDE DUNK 0xbf36d232 0x3cc7b796 0x0 0x0 0x0
CDS 31337 BOT 4 40 MID_RANGE JUMPER 0xbf404951 0x3c6fa91a 0x0 0x0 0x0
CDS 31337 BOT 4 40 MID_RANGE LAYUP 0xbf35b5a3 0x3cc7b796 0x0 0x0 0x0
CDS 31337 BOT 4 40 MID_RANGE DUNK 0xbf36d232 0x3cc7b796 0x0 0x0 0x0
CDS 31337 BOT 4 40 THREE_POINT JUMPER 0xbf4a79d4 0x3c8e4ce5 0x0 0x0 0x0
CDS 31337 BOT 4 40 THREE_POINT LAYUP 0xbf35b5a3 0x3cc7b796 0x0 0x0 0x0
CDS 31337 BOT 4 40 THREE_POINT DUNK 0xbf36d232 0x3cc7b796 0x0 0x0 0x0
CDS 31337 BOT 4 57 INSIDE JUMPER 0x3f418857 0xbc5d5454 0x0 0x0 0x0
CDS 31337 BOT 4 57 INSIDE LAYUP 0x3f3d2e57 0xbcb870f0 0x0 0x0 0x0
CDS 31337 BOT 4 57 INSIDE DUNK 0x3f3c286a 0xbcb870f0 0x0 0x0 0x0
CDS 31337 BOT 4 57 MID_RANGE JUMPER 0x3f4c06fe 0xbc5d5454 0x0 0x0 0x0
CDS 31337 BOT 4 57 MID_RANGE LAYUP 0x3f3d2e57 0xbcb870f0 0x0 0x0 0x0
CDS 31337 BOT 4 57 MID_RANGE DUNK 0x3f3c286a 0xbcb870f0 0x0 0x0 0x0
CDS 31337 BOT 4 57 THREE_POINT JUMPER 0x3eae147b 0x3d610885 0x0 0x0 0x0
CDS 31337 BOT 4 57 THREE_POINT LAYUP 0x3f3d2e57 0xbcb870f0 0x0 0x0 0x0
CDS 31337 BOT 4 57 THREE_POINT DUNK 0x3f3c286a 0xbcb870f0 0x0 0x0 0x0
CDS 31337 BOT 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 70 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 70 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 70 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 70 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 70 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 70 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 82 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 95 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 INSIDE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 INSIDE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 MID_RANGE LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 MID_RANGE DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 THREE_POINT LAYUP 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 4 120 THREE_POINT DUNK 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 3 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 3 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 3 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 8 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 8 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 8 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9 95 INSIDE JUMPER 0x3f359cbf 0x3c0c3f26 0x0 0x0 0x0
CDS 31337 BOT 9 95 MID_RANGE JUMPER 0x3f3ba30c 0x3c0c3f26 0x0 0x0 0x0
CDS 31337 BOT 9 95 THREE_POINT JUMPER 0x3f42de1e 0xbc6c3419 0x0 0x0 0x0
CDS 31337 BOT 9 120 INSIDE JUMPER 0x3f359cbf 0x3c0c3f26 0x0 0x0 0x0
CDS 31337 BOT 9 120 MID_RANGE JUMPER 0x3f3ba30c 0x3c0c3f26 0x0 0x0 0x0
CDS 31337 BOT 9 120 THREE_POINT JUMPER 0x3f42de1e 0xbc6c3419 0x0 0x0 0x0
CDS 31337 BOT 1000 3 INSIDE JUMPER 0x3f383d7c 0xbc458679 0x0 0x0 0x0
CDS 31337 BOT 1000 3 MID_RANGE JUMPER 0x3f3f4011 0xbc458679 0x0 0x0 0x0
CDS 31337 BOT 1000 3 THREE_POINT JUMPER 0x3eae147b 0x3d84164b 0x0 0x0 0x0
CDS 31337 BOT 1000 8 INSIDE JUMPER 0x3f383d7c 0xbc458679 0x0 0x0 0x0
CDS 31337 BOT 1000 8 MID_RANGE JUMPER 0x3f3f4011 0xbc458679 0x0 0x0 0x0
CDS 31337 BOT 1000 8 THREE_POINT JUMPER 0x3eae147b 0x3d84164b 0x0 0x0 0x0
CDS 31337 BOT 1000 20 INSIDE JUMPER 0x3f3a2848 0x3c543188 0x0 0x0 0x0
CDS 31337 BOT 1000 20 MID_RANGE JUMPER 0x3f41e2e8 0x3c543188 0x0 0x0 0x0
CDS 31337 BOT 1000 20 THREE_POINT JUMPER 0x3f4d1812 0x3c1f48ae 0x0 0x0 0x0
CDS 31337 BOT 1000 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 70 INSIDE JUMPER 0x3f3c2d89 0x3c9152cf 0x0 0x0 0x0
CDS 31337 BOT 1000 70 MID_RANGE JUMPER 0x3f44aa22 0x3c9152cf 0x0 0x0 0x0
CDS 31337 BOT 1000 70 THREE_POINT JUMPER 0x3f51a3e5 0x3bc5b449 0x0 0x0 0x0
CDS 31337 BOT 1000 82 INSIDE JUMPER 0xbf43f322 0xbc7c7bb4 0x0 0x0 0x0
CDS 31337 BOT 1000 82 MID_RANGE JUMPER 0xbf4f59d5 0xbc7c7bb4 0x0 0x0 0x0
CDS 31337 BOT 1000 82 THREE_POINT JUMPER 0xbf63207f 0x3c8f4b32 0x0 0x0 0x0
CDS 31337 BOT 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 3 INSIDE JUMPER 0x3f37bfcf 0xbc0ce480 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 3 MID_RANGE JUMPER 0x3f3e9342 0xbc0ce480 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 3 THREE_POINT JUMPER 0x3f47ad02 0xbc8ca06e 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 8 INSIDE JUMPER 0x3f37bfcf 0xbc0ce480 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 8 MID_RANGE JUMPER 0x3f3e9342 0xbc0ce480 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 8 THREE_POINT JUMPER 0x3f47ad02 0xbc8ca06e 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 20 INSIDE JUMPER 0xbf3af270 0x3c868a3a 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 20 MID_RANGE JUMPER 0xbf42f8e0 0x3c868a3a 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 20 THREE_POINT JUMPER 0xbf4edeee 0x3c1636c5 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 40 INSIDE JUMPER 0x3f3e0b82 0x3c81b964 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 40 MID_RANGE JUMPER 0x3f473b59 0x3c81b964 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 40 THREE_POINT JUMPER 0x3f55d756 0x3c59f2b1 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 31337 BOT 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 3 INSIDE JUMPER 0x3f46afd4 0xbc8ea62a 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 3 MID_RANGE JUMPER 0x3f531d49 0xbc8ea62a 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 3 THREE_POINT JUMPER 0x3f69490d 0x3c65ece3 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 8 INSIDE JUMPER 0x3f46afd4 0xbc8ea62a 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 8 MID_RANGE JUMPER 0x3f531d49 0xbc8ea62a 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 8 THREE_POINT JUMPER 0x3f69490d 0x3c65ece3 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 20 INSIDE JUMPER 0x3f393fe6 0x3c7a9115 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 20 MID_RANGE JUMPER 0x3f40a363 0x3c7a9115 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 20 THREE_POINT JUMPER 0x3f4b0d38 0x3c81cb83 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 40 INSIDE JUMPER 0x3f403ada 0x3c268d9e 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 40 MID_RANGE JUMPER 0x3f4a3c71 0x3c268d9e 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 40 THREE_POINT JUMPER 0x3f5ac1db 0xbbec2f02 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 82 INSIDE JUMPER 0xbf335b68 0x3c70ff22 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 82 MID_RANGE JUMPER 0xbf388935 0x3c70ff22 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 82 THREE_POINT JUMPER 0xbf3dcb1b 0x3c6fcf34 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 3 INSIDE JUMPER 0x3f383288 0x3bc694fd 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 3 MID_RANGE JUMPER 0x3f3f3101 0x3bc694fd 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 3 THREE_POINT JUMPER 0x3f48af24 0xbc30e775 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 8 INSIDE JUMPER 0x3f383288 0x3bc694fd 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 8 MID_RANGE JUMPER 0x3f3f3101 0x3bc694fd 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 8 THREE_POINT JUMPER 0x3f48af24 0xbc30e775 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 20 INSIDE JUMPER 0x3f3a1ec4 0xbbea2764 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 20 MID_RANGE JUMPER 0x3f41d5d3 0xbbea2764 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 20 THREE_POINT JUMPER 0x3f4d02aa 0xbc1ef380 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 40 INSIDE JUMPER 0x3f4142b7 0xbc6591bb 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 40 MID_RANGE JUMPER 0x3f4ba742 0xbc6591bb 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 40 THREE_POINT JUMPER 0x3eae147b 0x3d9997ff 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 3 INSIDE JUMPER 0x3f478668 0x3becbf24 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 3 MID_RANGE JUMPER 0x3f544455 0x3becbf24 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 3 THREE_POINT JUMPER 0x3f6b2bdc 0xbc862e58 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 8 INSIDE JUMPER 0x3f478668 0x3becbf24 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 8 MID_RANGE JUMPER 0x3f544455 0x3becbf24 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 8 THREE_POINT JUMPER 0x3f6b2bdc 0xbc862e58 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 40 INSIDE JUMPER 0x3f39621c 0xbc8ea928 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 40 MID_RANGE JUMPER 0x3f40d26d 0xbc8ea928 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 40 THREE_POINT JUMPER 0x3f4b5a31 0x3c6978a1 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 57 INSIDE JUMPER 0xbf375d66 0xbbef1322 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 57 MID_RANGE JUMPER 0xbf3e0bf2 0xbbef1322 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 57 THREE_POINT JUMPER 0xbeae147b 0xbd8e4c52 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 3 INSIDE JUMPER 0x3f40459e 0xbc637019 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 3 MID_RANGE JUMPER 0x3f4a4b40 0xbc637019 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 3 THREE_POINT JUMPER 0x3f5ada16 0x3c4ca6be 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 8 INSIDE JUMPER 0x3f40459e 0xbc637019 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 8 MID_RANGE JUMPER 0x3f4a4b40 0xbc637019 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 8 THREE_POINT JUMPER 0x3f5ada16 0x3c4ca6be 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 20 INSIDE JUMPER 0xbf474f26 0x3bdefbee 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 20 MID_RANGE JUMPER 0xbf53f85b 0x3bdefbee 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 20 THREE_POINT JUMPER 0xbf6aaf88 0xbc6ba906 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 40 INSIDE JUMPER 0x3f46bae1 0x3c5b7768 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 40 MID_RANGE JUMPER 0x3f532c7c 0x3c5b7768 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 40 THREE_POINT JUMPER 0x3f6961ec 0x3c0f9a28 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 57 INSIDE JUMPER 0xbf43a182 0x3c7a14fa 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 57 MID_RANGE JUMPER 0xbf4ee999 0x3c7a14fa 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 57 THREE_POINT JUMPER 0xbf6268d6 0x3c335b82 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 3 INSIDE JUMPER 0xbf3f8a1c 0x3c438604 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 3 MID_RANGE JUMPER 0xbf49496d 0x3c438604 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 3 THREE_POINT JUMPER 0xbf593431 0xbbd60675 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 8 INSIDE JUMPER 0xbf3f8a1c 0x3c438604 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 8 MID_RANGE JUMPER 0xbf49496d 0x3c438604 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 8 THREE_POINT JUMPER 0xbf593431 0xbbd60675 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 20 INSIDE JUMPER 0x3f42bddc 0xbc5855ec 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 20 MID_RANGE JUMPER 0x3f4db095 0xbc5855ec 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 20 THREE_POINT JUMPER 0x3f6068a1 0x3c39d3e5 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 3 INSIDE JUMPER 0x3f33a828 0x3bf863b6 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 3 MID_RANGE JUMPER 0x3f38f2bd 0x3bf863b6 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 3 THREE_POINT JUMPER 0x3f3e77cb 0xbc17e9ae 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 8 INSIDE JUMPER 0x3f33a828 0x3bf863b6 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 8 MID_RANGE JUMPER 0x3f38f2bd 0x3bf863b6 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 8 THREE_POINT JUMPER 0x3f3e77cb 0xbc17e9ae 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 20 INSIDE JUMPER 0x3f3bface 0x3c8e6fb8 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 20 MID_RANGE JUMPER 0x3f446460 0x3c8e6fb8 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 20 THREE_POINT JUMPER 0x3f5131c0 0x3c34ceee 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 40 INSIDE JUMPER 0x3f3c8f55 0xbc0146c8 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 40 MID_RANGE JUMPER 0x3f45309b 0xbc0146c8 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 40 THREE_POINT JUMPER 0x3f527ff1 0xbc3acd5a 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 57 INSIDE JUMPER 0x3f3b7f2b 0xbbdd7c44 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 57 MID_RANGE JUMPER 0x3f43ba61 0xbbdd7c44 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 57 THREE_POINT JUMPER 0x3f501b92 0xbc60d356 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 3 INSIDE JUMPER 0xbf3de1c6 0x3c350da8 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 3 MID_RANGE JUMPER 0xbf4701f6 0x3c350da8 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 3 THREE_POINT JUMPER 0xbf55796f 0xbc2b894c 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 8 INSIDE JUMPER 0xbf3de1c6 0x3c350da8 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 8 MID_RANGE JUMPER 0xbf4701f6 0x3c350da8 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 8 THREE_POINT JUMPER 0xbf55796f 0xbc2b894c 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 20 INSIDE JUMPER 0xbf359067 0xbc424686 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 20 MID_RANGE JUMPER 0xbf3b9213 0xbc424686 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 20 THREE_POINT JUMPER 0xbf42c258 0xbc180c85 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 HUMAN 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 3 INSIDE JUMPER 0xbf3bd512 0xbc8cea86 0x0 0x0 0x0
CDS 1760000000123 BOT 1 3 MID_RANGE JUMPER 0xbf44307f 0xbc8cea86 0x0 0x0 0x0
CDS 1760000000123 BOT 1 3 THREE_POINT JUMPER 0xbeae147b 0x3d76ecc2 0x0 0x0 0x0
CDS 1760000000123 BOT 1 8 INSIDE JUMPER 0xbf3bd512 0xbc8cea86 0x0 0x0 0x0
CDS 1760000000123 BOT 1 8 MID_RANGE JUMPER 0xbf44307f 0xbc8cea86 0x0 0x0 0x0
CDS 1760000000123 BOT 1 8 THREE_POINT JUMPER 0xbeae147b 0x3d76ecc2 0x0 0x0 0x0
CDS 1760000000123 BOT 1 20 INSIDE JUMPER 0xbf3383dc 0x3beca546 0x0 0x0 0x0
CDS 1760000000123 BOT 1 20 MID_RANGE JUMPER 0xbf38c0d4 0x3beca546 0x0 0x0 0x0
CDS 1760000000123 BOT 1 20 THREE_POINT JUMPER 0xbf3e2620 0xbbfa2220 0x0 0x0 0x0
CDS 1760000000123 BOT 1 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 57 INSIDE JUMPER 0xbf33ac4d 0x3c927a64 0x0 0x0 0x0
CDS 1760000000123 BOT 1 57 MID_RANGE JUMPER 0xbf38f870 0x3c927a64 0x0 0x0 0x0
CDS 1760000000123 BOT 1 57 THREE_POINT JUMPER 0xbf3e811f 0x3c8bd621 0x0 0x0 0x0
CDS 1760000000123 BOT 1 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 3 INSIDE JUMPER 0x3f41066a 0xbc18e9ea 0x0 0x0 0x0
CDS 1760000000123 BOT 2 3 MID_RANGE JUMPER 0x3f4b5458 0xbc18e9ea 0x0 0x0 0x0
CDS 1760000000123 BOT 2 3 THREE_POINT JUMPER 0x3eae147b 0xbd61ae1a 0x0 0x0 0x0
CDS 1760000000123 BOT 2 8 INSIDE JUMPER 0x3f41066a 0xbc18e9ea 0x0 0x0 0x0
CDS 1760000000123 BOT 2 8 MID_RANGE JUMPER 0x3f4b5458 0xbc18e9ea 0x0 0x0 0x0
CDS 1760000000123 BOT 2 8 THREE_POINT JUMPER 0x3eae147b 0xbd61ae1a 0x0 0x0 0x0
CDS 1760000000123 BOT 2 20 INSIDE JUMPER 0xbf443a2a 0x3c3b8b0e 0x0 0x0 0x0
CDS 1760000000123 BOT 2 20 MID_RANGE JUMPER 0xbf4fbb7f 0x3c3b8b0e 0x0 0x0 0x0
CDS 1760000000123 BOT 2 20 THREE_POINT JUMPER 0xbf63c04f 0xbc3fbd7d 0x0 0x0 0x0
CDS 1760000000123 BOT 2 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 3 INSIDE JUMPER 0x3f40f31a 0x3c3d7510 0x0 0x0 0x0
CDS 1760000000123 BOT 3 3 MID_RANGE JUMPER 0x3f4b39ca 0x3c3d7510 0x0 0x0 0x0
CDS 1760000000123 BOT 3 3 THREE_POINT JUMPER 0x3f5c606d 0xbc90f3f4 0x0 0x0 0x0
CDS 1760000000123 BOT 3 8 INSIDE JUMPER 0x3f40f31a 0x3c3d7510 0x0 0x0 0x0
CDS 1760000000123 BOT 3 8 MID_RANGE JUMPER 0x3f4b39ca 0x3c3d7510 0x0 0x0 0x0
CDS 1760000000123 BOT 3 8 THREE_POINT JUMPER 0x3f5c606d 0xbc90f3f4 0x0 0x0 0x0
CDS 1760000000123 BOT 3 20 INSIDE JUMPER 0x3f42de0d 0xbc53e4d2 0x0 0x0 0x0
CDS 1760000000123 BOT 3 20 MID_RANGE JUMPER 0x3f4ddcd7 0xbc53e4d2 0x0 0x0 0x0
CDS 1760000000123 BOT 3 20 THREE_POINT JUMPER 0x3eae147b 0x3da1ca4a 0x0 0x0 0x0
CDS 1760000000123 BOT 3 40 INSIDE JUMPER 0x3f380beb 0x3bf63b8e 0x0 0x0 0x0
CDS 1760000000123 BOT 3 40 MID_RANGE JUMPER 0x3f3efbea 0x3bf63b8e 0x0 0x0 0x0
CDS 1760000000123 BOT 3 40 THREE_POINT JUMPER 0x3f485843 0xbc041ffa 0x0 0x0 0x0
CDS 1760000000123 BOT 3 57 INSIDE JUMPER 0x3f4307c6 0xbc3e9f09 0x0 0x0 0x0
CDS 1760000000123 BOT 3 57 MID_RANGE JUMPER 0x3f4e1636 0xbc3e9f09 0x0 0x0 0x0
CDS 1760000000123 BOT 3 57 THREE_POINT JUMPER 0x3eae147b 0xbd6d9591 0x0 0x0 0x0
CDS 1760000000123 BOT 3 70 INSIDE JUMPER 0x3f44d96f 0xbbd87c38 0x0 0x0 0x0
CDS 1760000000123 BOT 3 70 MID_RANGE JUMPER 0x3f50967e 0xbbd87c38 0x0 0x0 0x0
CDS 1760000000123 BOT 3 70 THREE_POINT JUMPER 0x3eae147b 0xbd8b3298 0x0 0x0 0x0
CDS 1760000000123 BOT 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 3 INSIDE JUMPER 0x3f3c257e 0x3c06cc6a 0x0 0x0 0x0
CDS 1760000000123 BOT 4 3 MID_RANGE JUMPER 0x3f449f13 0x3c06cc6a 0x0 0x0 0x0
CDS 1760000000123 BOT 4 3 THREE_POINT JUMPER 0x3f5191cd 0xbbffce1e 0x0 0x0 0x0
CDS 1760000000123 BOT 4 8 INSIDE JUMPER 0x3f3c257e 0x3c06cc6a 0x0 0x0 0x0
CDS 1760000000123 BOT 4 8 MID_RANGE JUMPER 0x3f449f13 0x3c06cc6a 0x0 0x0 0x0
CDS 1760000000123 BOT 4 8 THREE_POINT JUMPER 0x3f5191cd 0xbbffce1e 0x0 0x0 0x0
CDS 1760000000123 BOT 4 20 INSIDE JUMPER 0xbf33d2de 0xbc7c2f31 0x0 0x0 0x0
CDS 1760000000123 BOT 4 20 MID_RANGE JUMPER 0xbf392d77 0xbc7c2f31 0x0 0x0 0x0
CDS 1760000000123 BOT 4 20 THREE_POINT JUMPER 0xbeae147b 0x3d8e22ce 0x0 0x0 0x0
CDS 1760000000123 BOT 4 40 INSIDE JUMPER 0x3f450128 0xbc834a57 0x0 0x0 0x0
CDS 1760000000123 BOT 4 40 MID_RANGE JUMPER 0x3f50cd1d 0xbc834a57 0x0 0x0 0x0
CDS 1760000000123 BOT 4 40 THREE_POINT JUMPER 0x3f65800b 0x3c246048 0x0 0x0 0x0
CDS 1760000000123 BOT 4 57 INSIDE JUMPER 0x3f42b4aa 0xbc11f24a 0x0 0x0 0x0
CDS 1760000000123 BOT 4 57 MID_RANGE JUMPER 0x3f4da3ef 0xbc11f24a 0x0 0x0 0x0
CDS 1760000000123 BOT 4 57 THREE_POINT JUMPER 0x3eae147b 0xbd8c5580 0x0 0x0 0x0
CDS 1760000000123 BOT 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 3 INSIDE JUMPER 0x3f382e8b 0x3c8e67c9 0x0 0x0 0x0
CDS 1760000000123 BOT 9 3 MID_RANGE JUMPER 0x3f3f2b85 0x3c8e67c9 0x0 0x0 0x0
CDS 1760000000123 BOT 9 3 THREE_POINT JUMPER 0x3f48a62b 0x3c380394 0x0 0x0 0x0
CDS 1760000000123 BOT 9 8 INSIDE JUMPER 0x3f382e8b 0x3c8e67c9 0x0 0x0 0x0
CDS 1760000000123 BOT 9 8 MID_RANGE JUMPER 0x3f3f2b85 0x3c8e67c9 0x0 0x0 0x0
CDS 1760000000123 BOT 9 8 THREE_POINT JUMPER 0x3f48a62b 0x3c380394 0x0 0x0 0x0
CDS 1760000000123 BOT 9 20 INSIDE JUMPER 0x3f3b6279 0xbbe32536 0x0 0x0 0x0
CDS 1760000000123 BOT 9 20 MID_RANGE JUMPER 0x3f4392ec 0xbbe32536 0x0 0x0 0x0
CDS 1760000000123 BOT 9 20 THREE_POINT JUMPER 0x3f4fdb01 0xbc285d75 0x0 0x0 0x0
CDS 1760000000123 BOT 9 40 INSIDE JUMPER 0x3f4134c3 0xbc7d0a87 0x0 0x0 0x0
CDS 1760000000123 BOT 9 40 MID_RANGE JUMPER 0x3f4b9412 0xbc7d0a87 0x0 0x0 0x0
CDS 1760000000123 BOT 9 40 THREE_POINT JUMPER 0x3eae147b 0x3d9d0585 0x0 0x0 0x0
CDS 1760000000123 BOT 9 57 INSIDE JUMPER 0x3f3ebe32 0xbc87b0ff 0x0 0x0 0x0
CDS 1760000000123 BOT 9 57 MID_RANGE JUMPER 0x3f48310a 0xbc87b0ff 0x0 0x0 0x0
CDS 1760000000123 BOT 9 57 THREE_POINT JUMPER 0x3eae147b 0x3d9359a4 0x0 0x0 0x0
CDS 1760000000123 BOT 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 3 INSIDE JUMPER 0xbf407a53 0x3c86b402 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 3 MID_RANGE JUMPER 0xbf4a93b8 0x3c86b402 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 3 THREE_POINT JUMPER 0xbf5b50ab 0x3c03c584 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 8 INSIDE JUMPER 0xbf407a53 0x3c86b402 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 8 MID_RANGE JUMPER 0xbf4a93b8 0x3c86b402 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 8 THREE_POINT JUMPER 0xbf5b50ab 0x3c03c584 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 20 INSIDE JUMPER 0x3f345214 0xbc104c30 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 20 MID_RANGE JUMPER 0x3f39dc61 0xbc104c30 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 20 THREE_POINT JUMPER 0x3f3ff61d 0xbc8240e2 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 3 INSIDE JUMPER 0x3f36e0a5 0x3c57759a 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 3 MID_RANGE JUMPER 0x3f3d6069 0x3c57759a 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 3 THREE_POINT JUMPER 0x3f45b6e4 0x3c68e56b 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 8 INSIDE JUMPER 0x3f36e0a5 0x3c57759a 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 8 MID_RANGE JUMPER 0x3f3d6069 0x3c57759a 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 8 THREE_POINT JUMPER 0x3f45b6e4 0x3c68e56b 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 20 INSIDE JUMPER 0x3f3deb70 0xbc45ba43 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 20 MID_RANGE JUMPER 0x3f470f3f 0xbc45ba43 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 20 THREE_POINT JUMPER 0x3eae147b 0x3d9e15ba 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 1760000000123 BOT 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 3 INSIDE JUMPER 0xbf44973d 0xbc8ffebc 0x0 0x0 0x0
CDS -5 HUMAN 1 3 MID_RANGE JUMPER 0xbf503b7a 0xbc8ffebc 0x0 0x0 0x0
CDS -5 HUMAN 1 3 THREE_POINT JUMPER 0xbf6491ba 0x3c72e262 0x0 0x0 0x0
CDS -5 HUMAN 1 8 INSIDE JUMPER 0xbf44973d 0xbc8ffebc 0x0 0x0 0x0
CDS -5 HUMAN 1 8 MID_RANGE JUMPER 0xbf503b7a 0xbc8ffebc 0x0 0x0 0x0
CDS -5 HUMAN 1 8 THREE_POINT JUMPER 0xbf6491ba 0x3c72e262 0x0 0x0 0x0
CDS -5 HUMAN 1 20 INSIDE JUMPER 0x3f42ab27 0xbc858aca 0x0 0x0 0x0
CDS -5 HUMAN 1 20 MID_RANGE JUMPER 0x3f4d96db 0xbc858aca 0x0 0x0 0x0
CDS -5 HUMAN 1 20 THREE_POINT JUMPER 0x3f603e89 0x3c21c3cd 0x0 0x0 0x0
CDS -5 HUMAN 1 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 82 INSIDE JUMPER 0x3f3b6bc7 0x3c1ffa7b 0x0 0x0 0x0
CDS -5 HUMAN 1 82 MID_RANGE JUMPER 0x3f439fb8 0x3c1ffa7b 0x0 0x0 0x0
CDS -5 HUMAN 1 82 THREE_POINT JUMPER 0x3f4feff1 0xbc818e84 0x0 0x0 0x0
CDS -5 HUMAN 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 3 INSIDE JUMPER 0xbf3b38aa 0x3bd21aa1 0x0 0x0 0x0
CDS -5 HUMAN 2 3 MID_RANGE JUMPER 0xbf43596f 0x3bd21aa1 0x0 0x0 0x0
CDS -5 HUMAN 2 3 THREE_POINT JUMPER 0xbf4f7cef 0xbc86deda 0x0 0x0 0x0
CDS -5 HUMAN 2 8 INSIDE JUMPER 0xbf3b38aa 0x3bd21aa1 0x0 0x0 0x0
CDS -5 HUMAN 2 8 MID_RANGE JUMPER 0xbf43596f 0x3bd21aa1 0x0 0x0 0x0
CDS -5 HUMAN 2 8 THREE_POINT JUMPER 0xbf4f7cef 0xbc86deda 0x0 0x0 0x0
CDS -5 HUMAN 2 20 INSIDE JUMPER 0x3f342ddb 0x3c0284f5 0x0 0x0 0x0
CDS -5 HUMAN 2 20 MID_RANGE JUMPER 0x3f39aa93 0x3c0284f5 0x0 0x0 0x0
CDS -5 HUMAN 2 20 THREE_POINT JUMPER 0x3f3fa49e 0xbc0d010d 0x0 0x0 0x0
CDS -5 HUMAN 2 40 INSIDE JUMPER 0xbf46cc0c 0x3bf4dd98 0x0 0x0 0x0
CDS -5 HUMAN 2 40 MID_RANGE JUMPER 0xbf534416 0x3bf4dd98 0x0 0x0 0x0
CDS -5 HUMAN 2 40 THREE_POINT JUMPER 0xbf69888c 0xbc80e8b4 0x0 0x0 0x0
CDS -5 HUMAN 2 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 3 INSIDE JUMPER 0x3f3da9e6 0x3c509bd6 0x0 0x0 0x0
CDS -5 HUMAN 3 3 MID_RANGE JUMPER 0x3f46b522 0x3c509bd6 0x0 0x0 0x0
CDS -5 HUMAN 3 3 THREE_POINT JUMPER 0x3f54fbb6 0x3c181952 0x0 0x0 0x0
CDS -5 HUMAN 3 8 INSIDE JUMPER 0x3f3da9e6 0x3c509bd6 0x0 0x0 0x0
CDS -5 HUMAN 3 8 MID_RANGE JUMPER 0x3f46b522 0x3c509bd6 0x0 0x0 0x0
CDS -5 HUMAN 3 8 THREE_POINT JUMPER 0x3f54fbb6 0x3c181952 0x0 0x0 0x0
CDS -5 HUMAN 3 20 INSIDE JUMPER 0x3f40ddd0 0xbbf9c0f1 0x0 0x0 0x0
CDS -5 HUMAN 3 20 MID_RANGE JUMPER 0x3f4b1c84 0xbbf9c0f1 0x0 0x0 0x0
CDS -5 HUMAN 3 20 THREE_POINT JUMPER 0x3eae147b 0xbd680e07 0x0 0x0 0x0
CDS -5 HUMAN 3 40 INSIDE JUMPER 0x3f372a15 0x3c8f9ee8 0x0 0x0 0x0
CDS -5 HUMAN 3 40 MID_RANGE JUMPER 0x3f3dc563 0x3c8f9ee8 0x0 0x0 0x0
CDS -5 HUMAN 3 40 THREE_POINT JUMPER 0x3f465c20 0x3c70199e 0x0 0x0 0x0
CDS -5 HUMAN 3 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 70 INSIDE JUMPER 0x3f4166f2 0xbc8ac4e7 0x0 0x0 0x0
CDS -5 HUMAN 3 70 MID_RANGE JUMPER 0x3f4bd913 0xbc8ac4e7 0x0 0x0 0x0
CDS -5 HUMAN 3 70 THREE_POINT JUMPER 0x3eae147b 0x3d5eb5bf 0x0 0x0 0x0
CDS -5 HUMAN 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 3 INSIDE JUMPER 0xbf365eb5 0xbc0e9206 0x0 0x0 0x0
CDS -5 HUMAN 4 3 MID_RANGE JUMPER 0xbf3cadbf 0xbc0e9206 0x0 0x0 0x0
CDS -5 HUMAN 4 3 THREE_POINT JUMPER 0xbf449289 0xbbee35dc 0x0 0x0 0x0
CDS -5 HUMAN 4 8 INSIDE JUMPER 0xbf365eb5 0xbc0e9206 0x0 0x0 0x0
CDS -5 HUMAN 4 8 MID_RANGE JUMPER 0xbf3cadbf 0xbc0e9206 0x0 0x0 0x0
CDS -5 HUMAN 4 8 THREE_POINT JUMPER 0xbf449289 0xbbee35dc 0x0 0x0 0x0
CDS -5 HUMAN 4 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 57 INSIDE JUMPER 0xbf3d91b8 0x3c0430bb 0x0 0x0 0x0
CDS -5 HUMAN 4 57 MID_RANGE JUMPER 0xbf4693e3 0x3c0430bb 0x0 0x0 0x0
CDS -5 HUMAN 4 57 THREE_POINT JUMPER 0xbf54c54f 0xbc1b3f96 0x0 0x0 0x0
CDS -5 HUMAN 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 3 INSIDE JUMPER 0xbf3c0a91 0x3c2e6819 0x0 0x0 0x0
CDS -5 HUMAN 9 3 MID_RANGE JUMPER 0xbf447a0e 0x3c2e6819 0x0 0x0 0x0
CDS -5 HUMAN 9 3 THREE_POINT JUMPER 0xbf515538 0xbbeff18e 0x0 0x0 0x0
CDS -5 HUMAN 9 8 INSIDE JUMPER 0xbf3c0a91 0x3c2e6819 0x0 0x0 0x0
CDS -5 HUMAN 9 8 MID_RANGE JUMPER 0xbf447a0e 0x3c2e6819 0x0 0x0 0x0
CDS -5 HUMAN 9 8 THREE_POINT JUMPER 0xbf515538 0xbbeff18e 0x0 0x0 0x0
CDS -5 HUMAN 9 20 INSIDE JUMPER 0xbf33b7eb 0x3c510a8a 0x0 0x0 0x0
CDS -5 HUMAN 9 20 MID_RANGE JUMPER 0xbf390869 0x3c510a8a 0x0 0x0 0x0
CDS -5 HUMAN 9 20 THREE_POINT JUMPER 0xbf3e9b42 0x3c8e4e2f 0x0 0x0 0x0
CDS -5 HUMAN 9 40 INSIDE JUMPER 0xbf44f078 0x3bf0bb4f 0x0 0x0 0x0
CDS -5 HUMAN 9 40 MID_RANGE JUMPER 0xbf50b62b 0x3bf0bb4f 0x0 0x0 0x0
CDS -5 HUMAN 9 40 THREE_POINT JUMPER 0xbf655a7f 0xbc8b4a56 0x0 0x0 0x0
CDS -5 HUMAN 9 57 INSIDE JUMPER 0x3f380a47 0xbc481f62 0x0 0x0 0x0
CDS -5 HUMAN 9 57 MID_RANGE JUMPER 0x3f3ef9a7 0xbc481f62 0x0 0x0 0x0
CDS -5 HUMAN 9 57 THREE_POINT JUMPER 0x3f485491 0x3c7ff412 0x0 0x0 0x0
CDS -5 HUMAN 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 82 INSIDE JUMPER 0xbf3d87e5 0xbc726e5b 0x0 0x0 0x0
CDS -5 HUMAN 9 82 MID_RANGE JUMPER 0xbf468660 0xbc726e5b 0x0 0x0 0x0
CDS -5 HUMAN 9 82 THREE_POINT JUMPER 0xbeae147b 0x3d686e9a 0x0 0x0 0x0
CDS -5 HUMAN 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 3 INSIDE JUMPER 0xbf42854e 0xbbd137fe 0x0 0x0 0x0
CDS -5 HUMAN 1000 3 MID_RANGE JUMPER 0xbf4d62d1 0xbbd137fe 0x0 0x0 0x0
CDS -5 HUMAN 1000 3 THREE_POINT JUMPER 0xbf5fe961 0xbc2e7ade 0x0 0x0 0x0
CDS -5 HUMAN 1000 8 INSIDE JUMPER 0xbf42854e 0xbbd137fe 0x0 0x0 0x0
CDS -5 HUMAN 1000 8 MID_RANGE JUMPER 0xbf4d62d1 0xbbd137fe 0x0 0x0 0x0
CDS -5 HUMAN 1000 8 THREE_POINT JUMPER 0xbf5fe961 0xbc2e7ade 0x0 0x0 0x0
CDS -5 HUMAN 1000 20 INSIDE JUMPER 0x3f3f518d 0x3c8d174c 0x0 0x0 0x0
CDS -5 HUMAN 1000 20 MID_RANGE JUMPER 0x3f48fba8 0x3c8d174c 0x0 0x0 0x0
CDS -5 HUMAN 1000 20 THREE_POINT JUMPER 0x3f58b4ef 0x3c909984 0x0 0x0 0x0
CDS -5 HUMAN 1000 40 INSIDE JUMPER 0xbf3974cd 0xbc772a21 0x0 0x0 0x0
CDS -5 HUMAN 1000 40 MID_RANGE JUMPER 0xbf40ec20 0xbc772a21 0x0 0x0 0x0
CDS -5 HUMAN 1000 40 THREE_POINT JUMPER 0xbf4b843f 0x3c8d8aec 0x0 0x0 0x0
CDS -5 HUMAN 1000 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 70 INSIDE JUMPER 0x3f41239e 0x3c390f19 0x0 0x0 0x0
CDS -5 HUMAN 1000 70 MID_RANGE JUMPER 0x3f4b7c7e 0x3c390f19 0x0 0x0 0x0
CDS -5 HUMAN 1000 70 THREE_POINT JUMPER 0x3f5ccd94 0xbc01fbb1 0x0 0x0 0x0
CDS -5 HUMAN 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 3 INSIDE JUMPER 0x3f40e7fd 0xbc36fa9d 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 3 MID_RANGE JUMPER 0x3f4b2a81 0xbc36fa9d 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 3 THREE_POINT JUMPER 0x3f5c476a 0xbc9078be 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 8 INSIDE JUMPER 0x3f40e7fd 0xbc36fa9d 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 8 MID_RANGE JUMPER 0x3f4b2a81 0xbc36fa9d 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 8 THREE_POINT JUMPER 0x3f5c476a 0xbc9078be 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 20 INSIDE JUMPER 0xbf441a74 0x3c551874 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 20 MID_RANGE JUMPER 0xbf4f8fe6 0x3c551874 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 20 THREE_POINT JUMPER 0xbf6378f7 0x3c1eabff 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 40 INSIDE JUMPER 0x3f37d786 0x3c7bd0a2 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 40 MID_RANGE JUMPER 0x3f3eb3de 0x3c7bd0a2 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 40 THREE_POINT JUMPER 0x3f47e25f 0x3c7ae5d6 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 HUMAN 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1 3 INSIDE JUMPER 0xbf416a9c 0xbbc9f29e 0x0 0x0 0x0
CDS -5 BOT 1 3 MID_RANGE JUMPER 0xbf4bde1c 0xbbc9f29e 0x0 0x0 0x0
CDS -5 BOT 1 3 THREE_POINT JUMPER 0xbeae147b 0xbd65807a 0x0 0x0 0x0
CDS -5 BOT 1 8 INSIDE JUMPER 0xbf416a9c 0xbbc9f29e 0x0 0x0 0x0
CDS -5 BOT 1 8 MID_RANGE JUMPER 0xbf4bde1c 0xbbc9f29e 0x0 0x0 0x0
CDS -5 BOT 1 8 THREE_POINT JUMPER 0xbeae147b 0xbd65807a 0x0 0x0 0x0
CDS -5 BOT 1 20 INSIDE JUMPER 0x3f449d3c 0x3bf6a4e4 0x0 0x0 0x0
CDS -5 BOT 1 20 MID_RANGE JUMPER 0x3f5043b9 0x3bf6a4e4 0x0 0x0 0x0
CDS -5 BOT 1 20 THREE_POINT JUMPER 0x3f649f3a 0xbc53927f 0x0 0x0 0x0
CDS -5 BOT 1 40 INSIDE JUMPER 0xbf35cb1b 0xbbd8b819 0x0 0x0 0x0
CDS -5 BOT 1 40 MID_RANGE JUMPER 0xbf3be2cb 0xbbd8b819 0x0 0x0 0x0
CDS -5 BOT 1 40 THREE_POINT JUMPER 0xbeae147b 0xbd800b4c 0x0 0x0 0x0
CDS -5 BOT 1 57 INSIDE JUMPER 0xbf3d18f5 0xbc8912ad 0x0 0x0 0x0
CDS -5 BOT 1 57 MID_RANGE JUMPER 0xbf45edd7 0xbc8912ad 0x0 0x0 0x0
CDS -5 BOT 1 57 THREE_POINT JUMPER 0xbf53b599 0x3c42576a 0x0 0x0 0x0
CDS -5 BOT 1 70 INSIDE JUMPER 0x3f4527fb 0xbc402c2c 0x0 0x0 0x0
CDS -5 BOT 1 70 MID_RANGE JUMPER 0x3f51027e 0xbc402c2c 0x0 0x0 0x0
CDS -5 BOT 1 70 THREE_POINT JUMPER 0x3eae147b 0xbd7222e3 0x0 0x0 0x0
CDS -5 BOT 1 82 INSIDE JUMPER 0xbf38444b 0x3c7f0112 0x0 0x0 0x0
CDS -5 BOT 1 82 MID_RANGE JUMPER 0xbf3f496d 0x3c7f0112 0x0 0x0 0x0
CDS -5 BOT 1 82 THREE_POINT JUMPER 0xbf48d71a 0x3c146659 0x0 0x0 0x0
CDS -5 BOT 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 3 INSIDE JUMPER 0xbf3b0260 0x3c296e68 0x0 0x0 0x0
CDS -5 BOT 2 3 MID_RANGE JUMPER 0xbf430eca 0x3c296e68 0x0 0x0 0x0
CDS -5 BOT 2 3 THREE_POINT JUMPER 0xbf4f02ca 0xbbcdada6 0x0 0x0 0x0
CDS -5 BOT 2 8 INSIDE JUMPER 0xbf3b0260 0x3c296e68 0x0 0x0 0x0
CDS -5 BOT 2 8 MID_RANGE JUMPER 0xbf430eca 0x3c296e68 0x0 0x0 0x0
CDS -5 BOT 2 8 THREE_POINT JUMPER 0xbf4f02ca 0xbbcdada6 0x0 0x0 0x0
CDS -5 BOT 2 20 INSIDE JUMPER 0x3f472a9b 0xbc3e3c31 0x0 0x0 0x0
CDS -5 BOT 2 20 MID_RANGE JUMPER 0x3f53c61a 0xbc3e3c31 0x0 0x0 0x0
CDS -5 BOT 2 20 THREE_POINT JUMPER 0x3eae147b 0xbda81192 0x0 0x0 0x0
CDS -5 BOT 2 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 57 INSIDE JUMPER 0xbf3420ce 0xbc1c00d3 0x0 0x0 0x0
CDS -5 BOT 2 57 MID_RANGE JUMPER 0xbf3998a1 0xbc1c00d3 0x0 0x0 0x0
CDS -5 BOT 2 57 THREE_POINT JUMPER 0xbeae147b 0xbda67a0e 0x0 0x0 0x0
CDS -5 BOT 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 3 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 3 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 3 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 8 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 8 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 8 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 20 INSIDE JUMPER 0x3f3f5e3f 0xbc62de82 0x0 0x0 0x0
CDS -5 BOT 3 20 MID_RANGE JUMPER 0x3f490d1c 0xbc62de82 0x0 0x0 0x0
CDS -5 BOT 3 20 THREE_POINT JUMPER 0x3eae147b 0x3da695ee 0x0 0x0 0x0
CDS -5 BOT 3 40 INSIDE JUMPER 0xbf3afd65 0xbc530c6d 0x0 0x0 0x0
CDS -5 BOT 3 40 MID_RANGE JUMPER 0xbf4307f1 0xbc530c6d 0x0 0x0 0x0
CDS -5 BOT 3 40 THREE_POINT JUMPER 0xbf4ef795 0x3bd93041 0x0 0x0 0x0
CDS -5 BOT 3 57 INSIDE JUMPER 0xbf37d8b0 0xbc344046 0x0 0x0 0x0
CDS -5 BOT 3 57 MID_RANGE JUMPER 0xbf3eb578 0xbc344046 0x0 0x0 0x0
CDS -5 BOT 3 57 THREE_POINT JUMPER 0xbeae147b 0xbd6565ba 0x0 0x0 0x0
CDS -5 BOT 3 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 3 INSIDE JUMPER 0x3f34f72a 0x3c6c8f7e 0x0 0x0 0x0
CDS -5 BOT 4 3 MID_RANGE JUMPER 0x3f3abf5f 0x3c6c8f7e 0x0 0x0 0x0
CDS -5 BOT 4 3 THREE_POINT JUMPER 0x3f41698f 0x3c145bf8 0x0 0x0 0x0
CDS -5 BOT 4 8 INSIDE JUMPER 0x3f34f72a 0x3c6c8f7e 0x0 0x0 0x0
CDS -5 BOT 4 8 MID_RANGE JUMPER 0x3f3abf5f 0x3c6c8f7e 0x0 0x0 0x0
CDS -5 BOT 4 8 THREE_POINT JUMPER 0x3f41698f 0x3c145bf8 0x0 0x0 0x0
CDS -5 BOT 4 20 INSIDE JUMPER 0x3f382af0 0xbc2e3c68 0x0 0x0 0x0
CDS -5 BOT 4 20 MID_RANGE JUMPER 0x3f3f2690 0xbc2e3c68 0x0 0x0 0x0
CDS -5 BOT 4 20 THREE_POINT JUMPER 0x3eae147b 0xbd5ab02d 0x0 0x0 0x0
CDS -5 BOT 4 40 INSIDE JUMPER 0x3f406d11 0x3c8006d2 0x0 0x0 0x0
CDS -5 BOT 4 40 MID_RANGE JUMPER 0x3f4a817d 0x3c8006d2 0x0 0x0 0x0
CDS -5 BOT 4 40 THREE_POINT JUMPER 0x3f5b32d7 0x3c81463e 0x0 0x0 0x0
CDS -5 BOT 4 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 82 INSIDE JUMPER 0x3f406008 0xbbdaa4b6 0x0 0x0 0x0
CDS -5 BOT 4 82 MID_RANGE JUMPER 0x3f4a6f91 0xbbdaa4b6 0x0 0x0 0x0
CDS -5 BOT 4 82 THREE_POINT JUMPER 0x3eae147b 0xbd78c863 0x0 0x0 0x0
CDS -5 BOT 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 3 INSIDE JUMPER 0xbf3c8699 0xbc89fd76 0x0 0x0 0x0
CDS -5 BOT 9 3 MID_RANGE JUMPER 0xbf452498 0xbc89fd76 0x0 0x0 0x0
CDS -5 BOT 9 3 THREE_POINT JUMPER 0xbeae147b 0x3da5f36c 0x0 0x0 0x0
CDS -5 BOT 9 8 INSIDE JUMPER 0xbf3c8699 0xbc89fd76 0x0 0x0 0x0
CDS -5 BOT 9 8 MID_RANGE JUMPER 0xbf452498 0xbc89fd76 0x0 0x0 0x0
CDS -5 BOT 9 8 THREE_POINT JUMPER 0xbeae147b 0x3da5f36c 0x0 0x0 0x0
CDS -5 BOT 9 20 INSIDE JUMPER 0x3f343420 0x3c92d5f8 0x0 0x0 0x0
CDS -5 BOT 9 20 MID_RANGE JUMPER 0x3f39b332 0x3c92d5f8 0x0 0x0 0x0
CDS -5 BOT 9 20 THREE_POINT JUMPER 0x3f3fb2b9 0x3c122e98 0x0 0x0 0x0
CDS -5 BOT 9 40 INSIDE JUMPER 0xbf33a99d 0xbc207f38 0x0 0x0 0x0
CDS -5 BOT 9 40 MID_RANGE JUMPER 0xbf38f4be 0xbc207f38 0x0 0x0 0x0
CDS -5 BOT 9 40 THREE_POINT JUMPER 0xbeae147b 0xbda272c9 0x0 0x0 0x0
CDS -5 BOT 9 57 INSIDE JUMPER 0xbf3f3f20 0x3c8a9276 0x0 0x0 0x0
CDS -5 BOT 9 57 MID_RANGE JUMPER 0xbf48e252 0x3c8a9276 0x0 0x0 0x0
CDS -5 BOT 9 57 THREE_POINT JUMPER 0xbf588b7a 0x3c602f0a 0x0 0x0 0x0
CDS -5 BOT 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 82 INSIDE JUMPER 0x3f3b22d2 0x3c525f94 0x0 0x0 0x0
CDS -5 BOT 9 82 MID_RANGE JUMPER 0x3f433b66 0x3c525f94 0x0 0x0 0x0
CDS -5 BOT 9 82 THREE_POINT JUMPER 0x3f4f4bca 0x3c2594e1 0x0 0x0 0x0
CDS -5 BOT 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 3 INSIDE JUMPER 0x3f421a27 0xbc2f552f 0x0 0x0 0x0
CDS -5 BOT 1000 3 MID_RANGE JUMPER 0x3f4ccf7b 0xbc2f552f 0x0 0x0 0x0
CDS -5 BOT 1000 3 THREE_POINT JUMPER 0x3eae147b 0xbd9234df 0x0 0x0 0x0
CDS -5 BOT 1000 8 INSIDE JUMPER 0x3f421a27 0xbc2f552f 0x0 0x0 0x0
CDS -5 BOT 1000 8 MID_RANGE JUMPER 0x3f4ccf7b 0xbc2f552f 0x0 0x0 0x0
CDS -5 BOT 1000 8 THREE_POINT JUMPER 0x3eae147b 0xbd9234df 0x0 0x0 0x0
CDS -5 BOT 1000 20 INSIDE JUMPER 0xbf3ee663 0x3c80ca94 0x0 0x0 0x0
CDS -5 BOT 1000 20 MID_RANGE JUMPER 0xbf48684e 0x3c80ca94 0x0 0x0 0x0
CDS -5 BOT 1000 20 THREE_POINT JUMPER 0xbf57c3cf 0x3c6c691a 0x0 0x0 0x0
CDS -5 BOT 1000 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 70 INSIDE JUMPER 0x3f3e5ca4 0x3bda2eaf 0x0 0x0 0x0
CDS -5 BOT 1000 70 MID_RANGE JUMPER 0x3f47aae8 0x3bda2eaf 0x0 0x0 0x0
CDS -5 BOT 1000 70 THREE_POINT JUMPER 0x3f568de3 0xbc781308 0x0 0x0 0x0
CDS -5 BOT 1000 82 INSIDE JUMPER 0xbf36cae1 0xbbef6494 0x0 0x0 0x0
CDS -5 BOT 1000 82 MID_RANGE JUMPER 0xbf3d427c 0xbbef6494 0x0 0x0 0x0
CDS -5 BOT 1000 82 THREE_POINT JUMPER 0xbeae147b 0xbd56a55c 0x0 0x0 0x0
CDS -5 BOT 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 3 INSIDE JUMPER 0x3f4194fb 0xbc64e81c 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 3 MID_RANGE JUMPER 0x3f4c1860 0xbc64e81c 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 3 THREE_POINT JUMPER 0x3eae147b 0x3d5a5133 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 8 INSIDE JUMPER 0x3f4194fb 0xbc64e81c 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 8 MID_RANGE JUMPER 0x3f4c1860 0xbc64e81c 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 8 THREE_POINT JUMPER 0x3eae147b 0x3d5a5133 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 40 INSIDE JUMPER 0xbf3b142a 0x3c0a901a 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 40 MID_RANGE JUMPER 0xbf432740 0x3c0a901a 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 40 THREE_POINT JUMPER 0xbf4f2ad0 0xbc194154 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS -5 BOT 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 3 INSIDE JUMPER 0x3f45b4c8 0x3bdd1317 0x0 0x0 0x0
CDS 0 HUMAN 1 3 MID_RANGE JUMPER 0x3f51c418 0x3bdd1317 0x0 0x0 0x0
CDS 0 HUMAN 1 3 THREE_POINT JUMPER 0x3f671432 0xbc866138 0x0 0x0 0x0
CDS 0 HUMAN 1 8 INSIDE JUMPER 0x3f45b4c8 0x3bdd1317 0x0 0x0 0x0
CDS 0 HUMAN 1 8 MID_RANGE JUMPER 0x3f51c418 0x3bdd1317 0x0 0x0 0x0
CDS 0 HUMAN 1 8 THREE_POINT JUMPER 0x3f671432 0xbc866138 0x0 0x0 0x0
CDS 0 HUMAN 1 20 INSIDE JUMPER 0x3f3ea9cf 0xbbfa1f12 0x0 0x0 0x0
CDS 0 HUMAN 1 20 MID_RANGE JUMPER 0x3f481503 0xbbfa1f12 0x0 0x0 0x0
CDS 0 HUMAN 1 20 THREE_POINT JUMPER 0x3eae147b 0xbd6ce66e 0x0 0x0 0x0
CDS 0 HUMAN 1 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 70 INSIDE JUMPER 0xbf3ca4de 0xbc331468 0x0 0x0 0x0
CDS 0 HUMAN 1 70 MID_RANGE JUMPER 0xbf454e38 0xbc331468 0x0 0x0 0x0
CDS 0 HUMAN 1 70 THREE_POINT JUMPER 0xbeae147b 0xbd8c847a 0x0 0x0 0x0
CDS 0 HUMAN 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 3 INSIDE JUMPER 0x3f39cbea 0xbc92a25c 0x0 0x0 0x0
CDS 0 HUMAN 2 3 MID_RANGE JUMPER 0x3f4163e8 0xbc92a25c 0x0 0x0 0x0
CDS 0 HUMAN 2 3 THREE_POINT JUMPER 0x3eae147b 0x3d9b4b47 0x0 0x0 0x0
CDS 0 HUMAN 2 8 INSIDE JUMPER 0x3f39cbea 0xbc92a25c 0x0 0x0 0x0
CDS 0 HUMAN 2 8 MID_RANGE JUMPER 0x3f4163e8 0xbc92a25c 0x0 0x0 0x0
CDS 0 HUMAN 2 8 THREE_POINT JUMPER 0x3eae147b 0x3d9b4b47 0x0 0x0 0x0
CDS 0 HUMAN 2 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 40 INSIDE JUMPER 0x3f404089 0x3c7c451e 0x0 0x0 0x0
CDS 0 HUMAN 2 40 MID_RANGE JUMPER 0x3f4a4442 0x3c7c451e 0x0 0x0 0x0
CDS 0 HUMAN 2 40 THREE_POINT JUMPER 0x3f5acea6 0x3c4cae0c 0x0 0x0 0x0
CDS 0 HUMAN 2 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 3 INSIDE JUMPER 0xbf34de71 0xbc24e3d3 0x0 0x0 0x0
CDS 0 HUMAN 3 3 MID_RANGE JUMPER 0xbf3a9d61 0xbc24e3d3 0x0 0x0 0x0
CDS 0 HUMAN 3 3 THREE_POINT JUMPER 0xbf4131ee 0xbc78b80d 0x0 0x0 0x0
CDS 0 HUMAN 3 8 INSIDE JUMPER 0xbf34de71 0xbc24e3d3 0x0 0x0 0x0
CDS 0 HUMAN 3 8 MID_RANGE JUMPER 0xbf3a9d61 0xbc24e3d3 0x0 0x0 0x0
CDS 0 HUMAN 3 8 THREE_POINT JUMPER 0xbf4131ee 0xbc78b80d 0x0 0x0 0x0
CDS 0 HUMAN 3 20 INSIDE JUMPER 0xbf3d30e9 0x3c7255d6 0x0 0x0 0x0
CDS 0 HUMAN 3 20 MID_RANGE JUMPER 0xbf460ec7 0x3c7255d6 0x0 0x0 0x0
CDS 0 HUMAN 3 20 THREE_POINT JUMPER 0xbf53eb7e 0x3c8b936f 0x0 0x0 0x0
CDS 0 HUMAN 3 40 INSIDE JUMPER 0xbf3dbabe 0x3bded3ea 0x0 0x0 0x0
CDS 0 HUMAN 3 40 MID_RANGE JUMPER 0xbf46cc4b 0x3bded3ea 0x0 0x0 0x0
CDS 0 HUMAN 3 40 THREE_POINT JUMPER 0xbf55219c 0xbbe2468d 0x0 0x0 0x0
CDS 0 HUMAN 3 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 82 INSIDE JUMPER 0xbf33755e 0xbbdd2fae 0x0 0x0 0x0
CDS 0 HUMAN 3 82 MID_RANGE JUMPER 0xbf38ace7 0xbbdd2fae 0x0 0x0 0x0
CDS 0 HUMAN 3 82 THREE_POINT JUMPER 0xbeae147b 0xbd9a2032 0x0 0x0 0x0
CDS 0 HUMAN 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 4 3 INSIDE JUMPER 0xbf3c9acf 0x3c794400 0x0 0x0 0x0
CDS 0 HUMAN 4 3 MID_RANGE JUMPER 0xbf454062 0x3c794400 0x0 0x0 0x0
CDS 0 HUMAN 4 3 THREE_POINT JUMPER 0xbf5299c3 0x3c142621 0x0 0x0 0x0
CDS 0 HUMAN 4 8 INSIDE JUMPER 0xbf3c9acf 0x3c794400 0x0 0x0 0x0
CDS 0 HUMAN 4 8 MID_RANGE JUMPER 0xbf454062 0x3c794400 0x0 0x0 0x0
CDS 0 HUMAN 4 8 THREE_POINT JUMPER 0xbf5299c3 0x3c142621 0x0 0x0 0x0
CDS 0 HUMAN 4 20 INSIDE JUMPER 0xbf35914e 0xbc369249 0x0 0x0 0x0
CDS 0 HUMAN 4 20 MID_RANGE JUMPER 0xbf3b9351 0xbc369249 0x0 0x0 0x0
CDS 0 HUMAN 4 20 THREE_POINT JUMPER 0xbeae147b 0xbd908c1a 0x0 0x0 0x0
CDS 0 HUMAN 4 40 INSIDE JUMPER 0x3f45aa5a 0xbc285745 0x0 0x0 0x0
CDS 0 HUMAN 4 40 MID_RANGE JUMPER 0x3f51b5c2 0xbc285745 0x0 0x0 0x0
CDS 0 HUMAN 4 40 THREE_POINT JUMPER 0x3eae147b 0xbd8548ad 0x0 0x0 0x0
CDS 0 HUMAN 4 57 INSIDE JUMPER 0x3f441fd2 0xbc781a01 0x0 0x0 0x0
CDS 0 HUMAN 4 57 MID_RANGE JUMPER 0x3f4f9746 0xbc781a01 0x0 0x0 0x0
CDS 0 HUMAN 4 57 THREE_POINT JUMPER 0x3f638509 0x3c50c54e 0x0 0x0 0x0
CDS 0 HUMAN 4 70 INSIDE JUMPER 0xbf33be47 0xbc66a3d5 0x0 0x0 0x0
CDS 0 HUMAN 4 70 MID_RANGE JUMPER 0xbf391128 0xbc66a3d5 0x0 0x0 0x0
CDS 0 HUMAN 4 70 THREE_POINT JUMPER 0xbeae147b 0x3d62c27b 0x0 0x0 0x0
CDS 0 HUMAN 4 82 INSIDE JUMPER 0x3f3b88ff 0x3c4033a2 0x0 0x0 0x0
CDS 0 HUMAN 4 82 MID_RANGE JUMPER 0x3f43c7e5 0x3c4033a2 0x0 0x0 0x0
CDS 0 HUMAN 4 82 THREE_POINT JUMPER 0x3f5031b0 0xbc03edb1 0x0 0x0 0x0
CDS 0 HUMAN 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 3 INSIDE JUMPER 0x3f429d9d 0x3c41915a 0x0 0x0 0x0
CDS 0 HUMAN 9 3 MID_RANGE JUMPER 0x3f4d843e 0x3c41915a 0x0 0x0 0x0
CDS 0 HUMAN 9 3 THREE_POINT JUMPER 0x3f602014 0xbc431665 0x0 0x0 0x0
CDS 0 HUMAN 9 8 INSIDE JUMPER 0x3f429d9d 0x3c41915a 0x0 0x0 0x0
CDS 0 HUMAN 9 8 MID_RANGE JUMPER 0x3f4d843e 0x3c41915a 0x0 0x0 0x0
CDS 0 HUMAN 9 8 THREE_POINT JUMPER 0x3f602014 0xbc431665 0x0 0x0 0x0
CDS 0 HUMAN 9 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 40 INSIDE JUMPER 0xbf3c2766 0x3c87ce1c 0x0 0x0 0x0
CDS 0 HUMAN 9 40 MID_RANGE JUMPER 0xbf44a1b2 0x3c87ce1c 0x0 0x0 0x0
CDS 0 HUMAN 9 40 THREE_POINT JUMPER 0xbf519617 0x3c396918 0x0 0x0 0x0
CDS 0 HUMAN 9 57 INSIDE JUMPER 0x3f3e4ba5 0xbc4bec7a 0x0 0x0 0x0
CDS 0 HUMAN 9 57 MID_RANGE JUMPER 0x3f479389 0xbc4bec7a 0x0 0x0 0x0
CDS 0 HUMAN 9 57 THREE_POINT JUMPER 0x3eae147b 0x3d79040f 0x0 0x0 0x0
CDS 0 HUMAN 9 70 INSIDE JUMPER 0x3f3eb777 0xbc8f2714 0x0 0x0 0x0
CDS 0 HUMAN 9 70 MID_RANGE JUMPER 0x3f4827ca 0xbc8f2714 0x0 0x0 0x0
CDS 0 HUMAN 9 70 THREE_POINT JUMPER 0x3f575a3d 0x3c8a45aa 0x0 0x0 0x0
CDS 0 HUMAN 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 3 INSIDE JUMPER 0x3f34492a 0xbc886ba4 0x0 0x0 0x0
CDS 0 HUMAN 1000 3 MID_RANGE JUMPER 0x3f39d020 0xbc886ba4 0x0 0x0 0x0
CDS 0 HUMAN 1000 3 THREE_POINT JUMPER 0x3eae147b 0x3d8980f3 0x0 0x0 0x0
CDS 0 HUMAN 1000 8 INSIDE JUMPER 0x3f34492a 0xbc886ba4 0x0 0x0 0x0
CDS 0 HUMAN 1000 8 MID_RANGE JUMPER 0x3f39d020 0xbc886ba4 0x0 0x0 0x0
CDS 0 HUMAN 1000 8 THREE_POINT JUMPER 0x3eae147b 0x3d8980f3 0x0 0x0 0x0
CDS 0 HUMAN 1000 20 INSIDE JUMPER 0xbf40716a 0x3c8efc44 0x0 0x0 0x0
CDS 0 HUMAN 1000 20 MID_RANGE JUMPER 0xbf4a8778 0x3c8efc44 0x0 0x0 0x0
CDS 0 HUMAN 1000 20 THREE_POINT JUMPER 0xbf5b3ca0 0x3c833b04 0x0 0x0 0x0
CDS 0 HUMAN 1000 40 INSIDE JUMPER 0x3f3a94dd 0x3c1a4992 0x0 0x0 0x0
CDS 0 HUMAN 1000 40 MID_RANGE JUMPER 0x3f427836 0x3c1a4992 0x0 0x0 0x0
CDS 0 HUMAN 1000 40 THREE_POINT JUMPER 0x3f4e0c62 0xbc059028 0x0 0x0 0x0
CDS 0 HUMAN 1000 57 INSIDE JUMPER 0x3f389ae5 0x3c8d9936 0x0 0x0 0x0
CDS 0 HUMAN 1000 57 MID_RANGE JUMPER 0x3f3fc081 0x3c8d9936 0x0 0x0 0x0
CDS 0 HUMAN 1000 57 THREE_POINT JUMPER 0x3f4999f5 0x3c1d00fa 0x0 0x0 0x0
CDS 0 HUMAN 1000 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 3 INSIDE JUMPER 0xbf3fca70 0x3c645798 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 3 MID_RANGE JUMPER 0xbf49a1e0 0x3c645798 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 3 THREE_POINT JUMPER 0xbf59c4ed 0x3c6af0c9 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 8 INSIDE JUMPER 0xbf3fca70 0x3c645798 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 8 MID_RANGE JUMPER 0xbf49a1e0 0x3c645798 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 8 THREE_POINT JUMPER 0xbf59c4ed 0x3c6af0c9 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 HUMAN 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 3 INSIDE JUMPER 0xbf3d6c05 0x3bd7ab88 0x0 0x0 0x0
CDS 0 BOT 1 3 MID_RANGE JUMPER 0xbf46600d 0x3bd7ab88 0x0 0x0 0x0
CDS 0 BOT 1 3 THREE_POINT JUMPER 0xbf54707c 0xbc063dad 0x0 0x0 0x0
CDS 0 BOT 1 8 INSIDE JUMPER 0xbf3d6c05 0x3bd7ab88 0x0 0x0 0x0
CDS 0 BOT 1 8 MID_RANGE JUMPER 0xbf46600d 0x3bd7ab88 0x0 0x0 0x0
CDS 0 BOT 1 8 THREE_POINT JUMPER 0xbf54707c 0xbc063dad 0x0 0x0 0x0
CDS 0 BOT 1 20 INSIDE JUMPER 0xbf45bd34 0xbc903d80 0x0 0x0 0x0
CDS 0 BOT 1 20 MID_RANGE JUMPER 0xbf51cfae 0xbc903d80 0x0 0x0 0x0
CDS 0 BOT 1 20 THREE_POINT JUMPER 0xbf672728 0x3c848b76 0x0 0x0 0x0
CDS 0 BOT 1 40 INSIDE JUMPER 0x3f36eb32 0xbc87f3b6 0x0 0x0 0x0
CDS 0 BOT 1 40 MID_RANGE JUMPER 0x3f3d6eea 0xbc87f3b6 0x0 0x0 0x0
CDS 0 BOT 1 40 THREE_POINT JUMPER 0x3eae147b 0x3d716bde 0x0 0x0 0x0
CDS 0 BOT 1 57 INSIDE JUMPER 0x3f396c0c 0xbc911c8e 0x0 0x0 0x0
CDS 0 BOT 1 57 MID_RANGE JUMPER 0x3f40e017 0xbc911c8e 0x0 0x0 0x0
CDS 0 BOT 1 57 THREE_POINT JUMPER 0x3eae147b 0x3d813d8a 0x0 0x0 0x0
CDS 0 BOT 1 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 3 INSIDE JUMPER 0x3f465fba 0x3c5fe6ef 0x0 0x0 0x0
CDS 0 BOT 2 3 MID_RANGE JUMPER 0x3f52af26 0x3c5fe6ef 0x0 0x0 0x0
CDS 0 BOT 2 3 THREE_POINT JUMPER 0x3f6894d4 0x3c4a6fdc 0x0 0x0 0x0
CDS 0 BOT 2 8 INSIDE JUMPER 0x3f465fba 0x3c5fe6ef 0x0 0x0 0x0
CDS 0 BOT 2 8 MID_RANGE JUMPER 0x3f52af26 0x3c5fe6ef 0x0 0x0 0x0
CDS 0 BOT 2 8 THREE_POINT JUMPER 0x3f6894d4 0x3c4a6fdc 0x0 0x0 0x0
CDS 0 BOT 2 20 INSIDE JUMPER 0x3f432bf4 0xbc517b0e 0x0 0x0 0x0
CDS 0 BOT 2 20 MID_RANGE JUMPER 0x3f4e47f5 0xbc517b0e 0x0 0x0 0x0
CDS 0 BOT 2 20 THREE_POINT JUMPER 0x3eae147b 0x3d98051b 0x0 0x0 0x0
CDS 0 BOT 2 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 57 INSIDE JUMPER 0x3f3fd051 0xbc61d584 0x0 0x0 0x0
CDS 0 BOT 2 57 MID_RANGE JUMPER 0x3f49a9f5 0xbc61d584 0x0 0x0 0x0
CDS 0 BOT 2 57 THREE_POINT JUMPER 0x3f59d227 0x3c1890d0 0x0 0x0 0x0
CDS 0 BOT 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 3 INSIDE JUMPER 0x3f426412 0x3c5361da 0x0 0x0 0x0
CDS 0 BOT 3 3 MID_RANGE JUMPER 0x3f4d351e 0x3c5361da 0x0 0x0 0x0
CDS 0 BOT 3 3 THREE_POINT JUMPER 0x3f5f9e99 0x3c2c2ac3 0x0 0x0 0x0
CDS 0 BOT 3 8 INSIDE JUMPER 0x3f426412 0x3c5361da 0x0 0x0 0x0
CDS 0 BOT 3 8 MID_RANGE JUMPER 0x3f4d351e 0x3c5361da 0x0 0x0 0x0
CDS 0 BOT 3 8 THREE_POINT JUMPER 0x3f5f9e99 0x3c2c2ac3 0x0 0x0 0x0
CDS 0 BOT 3 20 INSIDE JUMPER 0x3f407919 0xbc3893e0 0x0 0x0 0x0
CDS 0 BOT 3 20 MID_RANGE JUMPER 0x3f4a9208 0xbc3893e0 0x0 0x0 0x0
CDS 0 BOT 3 20 THREE_POINT JUMPER 0x3eae147b 0xbd510720 0x0 0x0 0x0
CDS 0 BOT 3 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 3 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 3 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 3 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 8 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 8 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 8 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 20 INSIDE JUMPER 0xbf342ec9 0x3c634779 0x0 0x0 0x0
CDS 0 BOT 4 20 MID_RANGE JUMPER 0xbf39abdb 0x3c634779 0x0 0x0 0x0
CDS 0 BOT 4 20 THREE_POINT JUMPER 0xbf3fa6b6 0x3c6e754e 0x0 0x0 0x0
CDS 0 BOT 4 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 57 INSIDE JUMPER 0xbf45f096 0xbc10c1ce 0x0 0x0 0x0
CDS 0 BOT 4 57 MID_RANGE JUMPER 0xbf521654 0xbc10c1ce 0x0 0x0 0x0
CDS 0 BOT 4 57 THREE_POINT JUMPER 0xbeae147b 0xbd84e65e 0x0 0x0 0x0
CDS 0 BOT 4 70 INSIDE JUMPER 0xbf46adaf 0x3bfdc663 0x0 0x0 0x0
CDS 0 BOT 4 70 MID_RANGE JUMPER 0xbf531a57 0x3bfdc663 0x0 0x0 0x0
CDS 0 BOT 4 70 THREE_POINT JUMPER 0xbf69443c 0xbc79d59b 0x0 0x0 0x0
CDS 0 BOT 4 82 INSIDE JUMPER 0x3f3f4017 0xbc8e9dd1 0x0 0x0 0x0
CDS 0 BOT 4 82 MID_RANGE JUMPER 0x3f48e3a6 0xbc8e9dd1 0x0 0x0 0x0
CDS 0 BOT 4 82 THREE_POINT JUMPER 0x3f588da6 0x3bde4f30 0x0 0x0 0x0
CDS 0 BOT 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 3 INSIDE JUMPER 0x3f3b173f 0xbbe0b692 0x0 0x0 0x0
CDS 0 BOT 9 3 MID_RANGE JUMPER 0x3f432b7d 0xbbe0b692 0x0 0x0 0x0
CDS 0 BOT 9 3 THREE_POINT JUMPER 0x3eae147b 0xbd9eb8cd 0x0 0x0 0x0
CDS 0 BOT 9 8 INSIDE JUMPER 0x3f3b173f 0xbbe0b692 0x0 0x0 0x0
CDS 0 BOT 9 8 MID_RANGE JUMPER 0x3f432b7d 0xbbe0b692 0x0 0x0 0x0
CDS 0 BOT 9 8 THREE_POINT JUMPER 0x3eae147b 0xbd9eb8cd 0x0 0x0 0x0
CDS 0 BOT 9 20 INSIDE JUMPER 0xbf37e355 0x3c8ea32c 0x0 0x0 0x0
CDS 0 BOT 9 20 MID_RANGE JUMPER 0xbf3ec41b 0x3c8ea32c 0x0 0x0 0x0
CDS 0 BOT 9 20 THREE_POINT JUMPER 0xbf47fcf1 0x3c2baaf9 0x0 0x0 0x0
CDS 0 BOT 9 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 57 INSIDE JUMPER 0x3f3e219e 0x3bf57928 0x0 0x0 0x0
CDS 0 BOT 9 57 MID_RANGE JUMPER 0x3f4759bf 0x3bf57928 0x0 0x0 0x0
CDS 0 BOT 9 57 THREE_POINT JUMPER 0x3f560914 0xbc33e086 0x0 0x0 0x0
CDS 0 BOT 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9 95 INSIDE JUMPER 0x3f3c2df0 0x3c834abe 0x0 0x0 0x0
CDS 0 BOT 9 95 MID_RANGE JUMPER 0x3f44aab0 0x3c834abe 0x0 0x0 0x0
CDS 0 BOT 9 95 THREE_POINT JUMPER 0x3f51a4cd 0x3bd94317 0x0 0x0 0x0
CDS 0 BOT 9 120 INSIDE JUMPER 0x3f3c2df0 0x3c834abe 0x0 0x0 0x0
CDS 0 BOT 9 120 MID_RANGE JUMPER 0x3f44aab0 0x3c834abe 0x0 0x0 0x0
CDS 0 BOT 9 120 THREE_POINT JUMPER 0x3f51a4cd 0x3bd94317 0x0 0x0 0x0
CDS 0 BOT 1000 3 INSIDE JUMPER 0xbf3bde0d 0xbc598586 0x0 0x0 0x0
CDS 0 BOT 1000 3 MID_RANGE JUMPER 0xbf443cd8 0xbc598586 0x0 0x0 0x0
CDS 0 BOT 1000 3 THREE_POINT JUMPER 0xbeae147b 0x3d7028fa 0x0 0x0 0x0
CDS 0 BOT 1000 8 INSIDE JUMPER 0xbf3bde0d 0xbc598586 0x0 0x0 0x0
CDS 0 BOT 1000 8 MID_RANGE JUMPER 0xbf443cd8 0xbc598586 0x0 0x0 0x0
CDS 0 BOT 1000 8 THREE_POINT JUMPER 0xbeae147b 0x3d7028fa 0x0 0x0 0x0
CDS 0 BOT 1000 20 INSIDE JUMPER 0xbf338b68 0x3c0da77a 0x0 0x0 0x0
CDS 0 BOT 1000 20 MID_RANGE JUMPER 0xbf38cb34 0x3c0da77a 0x0 0x0 0x0
CDS 0 BOT 1000 20 THREE_POINT JUMPER 0xbf3e371a 0xbbebce00 0x0 0x0 0x0
CDS 0 BOT 1000 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 70 INSIDE JUMPER 0x3f3590fc 0x3c822b02 0x0 0x0 0x0
CDS 0 BOT 1000 70 MID_RANGE JUMPER 0x3f3b92e0 0x3c822b02 0x0 0x0 0x0
CDS 0 BOT 1000 70 THREE_POINT JUMPER 0x3f42c3a7 0x3c19dac1 0x0 0x0 0x0
CDS 0 BOT 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 3 INSIDE JUMPER 0xbf459390 0xbc23ac00 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 3 MID_RANGE JUMPER 0xbf51966c 0xbc23ac00 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 3 THREE_POINT JUMPER 0xbf66c975 0xbc09570a 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 8 INSIDE JUMPER 0xbf459390 0xbc23ac00 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 8 MID_RANGE JUMPER 0xbf51966c 0xbc23ac00 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 8 THREE_POINT JUMPER 0xbf66c975 0xbc09570a 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 20 INSIDE JUMPER 0x3f3e88c2 0xbc42fcdc 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 20 MID_RANGE JUMPER 0x3f47e790 0xbc42fcdc 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 20 THREE_POINT JUMPER 0x3f56f125 0xbc5b0960 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 40 INSIDE JUMPER 0xbf39f411 0x3c6602e9 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 40 MID_RANGE JUMPER 0xbf419b1d 0x3c6602e9 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 40 THREE_POINT JUMPER 0xbf4ca297 0x3c179421 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 70 INSIDE JUMPER 0x3f3f137e 0xbbf0f0e0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 70 MID_RANGE JUMPER 0x3f48a653 0xbbf0f0e0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 70 THREE_POINT JUMPER 0x3f58294c 0xbc1caf4e 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 0 BOT 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 3 INSIDE JUMPER 0xbf405cb6 0xbc69b7fc 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 3 MID_RANGE JUMPER 0xbf4a6b00 0xbc69b7fc 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 3 THREE_POINT JUMPER 0xbeae147b 0x3d8e2b96 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 8 INSIDE JUMPER 0xbf405cb6 0xbc69b7fc 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 8 MID_RANGE JUMPER 0xbf4a6b00 0xbc69b7fc 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 8 THREE_POINT JUMPER 0xbeae147b 0x3d8e2b96 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 20 INSIDE JUMPER 0xbf4767ae 0x3be26c9d 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 20 MID_RANGE JUMPER 0xbf541a15 0x3be26c9d 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 20 THREE_POINT JUMPER 0xbf6ae6b8 0xbc0dd216 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 40 INSIDE JUMPER 0xbf46b487 0x3bfee2a6 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 40 MID_RANGE JUMPER 0xbf5323c0 0x3bfee2a6 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 40 THREE_POINT JUMPER 0xbf6953a2 0xbc763d14 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 70 INSIDE JUMPER 0xbf34c876 0x3c8450f1 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 70 MID_RANGE JUMPER 0xbf3a7f28 0x3c8450f1 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 70 THREE_POINT JUMPER 0xbf41007b 0x3c8a3afc 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 3 INSIDE JUMPER 0x3f37a702 0x3c123a56 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 3 MID_RANGE JUMPER 0x3f3e7128 0x3c123a56 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 3 THREE_POINT JUMPER 0x3f477535 0xbc7fcbfc 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 8 INSIDE JUMPER 0x3f37a702 0x3c123a56 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 8 MID_RANGE JUMPER 0x3f3e7128 0x3c123a56 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 8 THREE_POINT JUMPER 0x3f477535 0xbc7fcbfc 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 20 INSIDE JUMPER 0xbf399341 0xbc893b62 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 20 MID_RANGE JUMPER 0xbf4115ff 0xbc893b62 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 20 THREE_POINT JUMPER 0xbeae147b 0x3d68a0bb 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 40 INSIDE JUMPER 0xbf43468b 0xbc904bda 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 40 MID_RANGE JUMPER 0xbf4e6c85 0xbc904bda 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 40 THREE_POINT JUMPER 0xbeae147b 0x3da3546f 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 57 INSIDE JUMPER 0x3f43f8e6 0xbc1fa7e4 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 57 MID_RANGE JUMPER 0x3f4f61c2 0xbc1fa7e4 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 57 THREE_POINT JUMPER 0x3f632d76 0xbc91f884 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 82 INSIDE JUMPER 0x3f407b99 0x3c90b481 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 82 MID_RANGE JUMPER 0x3f4a9578 0x3c90b481 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 82 THREE_POINT JUMPER 0x3f5b538a 0x3c76186a 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 3 INSIDE JUMPER 0x3f3a2b74 0x3c89e0d6 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 3 MID_RANGE JUMPER 0x3f41e745 0x3c89e0d6 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 3 THREE_POINT JUMPER 0x3f4d1f36 0x3c7908e4 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 8 INSIDE JUMPER 0x3f3a2b74 0x3c89e0d6 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 8 MID_RANGE JUMPER 0x3f41e745 0x3c89e0d6 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 8 THREE_POINT JUMPER 0x3f4d1f36 0x3c7908e4 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 20 INSIDE JUMPER 0x3f4653dc 0xbc920101 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 20 MID_RANGE JUMPER 0x3f529ed4 0xbc920101 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 20 THREE_POINT JUMPER 0x3f687a1f 0x3c5910d9 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 40 INSIDE JUMPER 0x3f33b53a 0xbc69fd43 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 40 MID_RANGE JUMPER 0x3f3904b6 0xbc69fd43 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 40 THREE_POINT JUMPER 0x3eae147b 0x3d7b1720 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 3 INSIDE JUMPER 0x3f46bf15 0xbc3c51a8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 3 MID_RANGE JUMPER 0x3f533242 0xbc3c51a8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 3 THREE_POINT JUMPER 0x3eae147b 0xbd685ffa 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 8 INSIDE JUMPER 0x3f46bf15 0xbc3c51a8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 8 MID_RANGE JUMPER 0x3f533242 0xbc3c51a8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 8 THREE_POINT JUMPER 0x3eae147b 0xbd685ffa 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 57 INSIDE JUMPER 0x3f41c908 0x3c3a6932 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 57 MID_RANGE JUMPER 0x3f4c5ff0 0x3c3a6932 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 57 THREE_POINT JUMPER 0x3f5e41c2 0xbbc4e161 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 82 INSIDE JUMPER 0xbf335b20 0xbc70c8f8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 82 MID_RANGE JUMPER 0xbf3888d2 0xbc70c8f8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 82 THREE_POINT JUMPER 0xbf3dca79 0x3c10aba0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 3 INSIDE JUMPER 0xbf40ea30 0xbc102fb7 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 3 MID_RANGE JUMPER 0xbf4b2d88 0xbc102fb7 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 3 THREE_POINT JUMPER 0xbf5c4c5e 0xbc8c96fd 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 8 INSIDE JUMPER 0xbf40ea30 0xbc102fb7 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 8 MID_RANGE JUMPER 0xbf4b2d88 0xbc102fb7 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 8 THREE_POINT JUMPER 0xbf5c4c5e 0xbc8c96fd 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 20 INSIDE JUMPER 0x3f441df5 0x3c89ac93 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 20 MID_RANGE JUMPER 0x3f4f94b7 0x3c89ac93 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 20 THREE_POINT JUMPER 0x3f6380d9 0x3c84619e 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 40 INSIDE JUMPER 0xbf354b9c 0xbc215c96 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 40 MID_RANGE JUMPER 0xbf3b337c 0xbc215c96 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 40 THREE_POINT JUMPER 0xbeae147b 0xbd5f0b4e 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 70 INSIDE JUMPER 0xbf44a70f 0x3c17ac3b 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 70 MID_RANGE JUMPER 0xbf50513a 0x3c17ac3b 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 70 THREE_POINT JUMPER 0xbf64b553 0xbc4ab2e4 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 3 INSIDE JUMPER 0xbf3da96f 0x3c8842c0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 3 MID_RANGE JUMPER 0xbf46b47e 0x3c8842c0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 3 THREE_POINT JUMPER 0xbf54faaa 0x3c8c25e8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 8 INSIDE JUMPER 0xbf3da96f 0x3c8842c0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 8 MID_RANGE JUMPER 0xbf46b47e 0x3c8842c0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 8 THREE_POINT JUMPER 0xbf54faaa 0x3c8c25e8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 40 INSIDE JUMPER 0x3f34a518 0xbc90dab8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 40 MID_RANGE JUMPER 0x3f3a4e87 0xbc90dab8 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 40 THREE_POINT JUMPER 0x3eae147b 0x3d80e127 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 57 INSIDE JUMPER 0x3f36c81a 0xbc818bf9 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 57 MID_RANGE JUMPER 0x3f3d3eaa 0xbc818bf9 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 57 THREE_POINT JUMPER 0x3eae147b 0x3d6e6a76 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 3 INSIDE JUMPER 0xbf464986 0xbc57c16a 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 3 MID_RANGE JUMPER 0xbf52909e 0xbc57c16a 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 3 THREE_POINT JUMPER 0xbeae147b 0x3d984296 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 8 INSIDE JUMPER 0xbf464986 0xbc57c16a 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 8 MID_RANGE JUMPER 0xbf52909e 0xbc57c16a 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 8 THREE_POINT JUMPER 0xbeae147b 0x3d984296 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 20 INSIDE JUMPER 0x3f3df82d 0x3c0eb829 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 20 MID_RANGE JUMPER 0x3f4720c4 0x3c0eb829 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 20 THREE_POINT JUMPER 0x3f55abd8 0xbbf0aff6 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 57 INSIDE JUMPER 0x3f357c89 0x3c6f2ae0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 57 MID_RANGE JUMPER 0x3f3b76c2 0x3c6f2ae0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 57 THREE_POINT JUMPER 0x3f4295a5 0x3be1ff1a 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 95 INSIDE JUMPER 0xbf3b0ef1 0xbc7ff1b7 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 95 MID_RANGE JUMPER 0xbf432012 0xbc7ff1b7 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 95 THREE_POINT JUMPER 0xbf4f1f10 0x3c36feb5 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 120 INSIDE JUMPER 0xbf3b0ef1 0xbc7ff1b7 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 120 MID_RANGE JUMPER 0xbf432012 0xbc7ff1b7 0x0 0x0 0x0
CDS 9223372036854775807 HUMAN 9223372036854775807 120 THREE_POINT JUMPER 0xbf4f1f10 0x3c36feb5 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 3 INSIDE JUMPER 0x3f462863 0xbc042dbd 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 3 MID_RANGE JUMPER 0x3f52630e 0xbc042dbd 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 3 THREE_POINT JUMPER 0x3f681850 0xbc2a75ed 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 8 INSIDE JUMPER 0x3f462863 0xbc042dbd 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 8 MID_RANGE JUMPER 0x3f52630e 0xbc042dbd 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 8 THREE_POINT JUMPER 0x3f681850 0xbc2a75ed 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 20 INSIDE JUMPER 0x3f3dd733 0x3c7b0dd7 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 20 MID_RANGE JUMPER 0x3f46f36c 0x3c7b0dd7 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 20 THREE_POINT JUMPER 0x3f5561a4 0x3c70d3fc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 3 INSIDE JUMPER 0xbf3fd493 0xbbe3c043 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 3 MID_RANGE JUMPER 0xbf49afd0 0xbbe3c043 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 3 THREE_POINT JUMPER 0xbeae147b 0xbd513e99 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 8 INSIDE JUMPER 0xbf3fd493 0xbbe3c043 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 8 MID_RANGE JUMPER 0xbf49afd0 0xbbe3c043 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 8 THREE_POINT JUMPER 0xbeae147b 0xbd513e99 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 20 INSIDE JUMPER 0xbf430858 0x3c6a47b3 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 20 MID_RANGE JUMPER 0xbf4e1700 0x3c6a47b3 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 20 THREE_POINT JUMPER 0xbf611038 0x3c8749b5 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 40 INSIDE JUMPER 0xbf36d047 0xbc42cf8c 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 40 MID_RANGE JUMPER 0xbf3d49e7 0xbc42cf8c 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 40 THREE_POINT JUMPER 0xbf459210 0xbbea52f2 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 82 INSIDE JUMPER 0xbf36a900 0x3c2969f8 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 82 MID_RANGE JUMPER 0xbf3d13e6 0x3c2969f8 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 82 THREE_POINT JUMPER 0xbf4539b1 0xbc534161 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 3 INSIDE JUMPER 0x3f4103a3 0xbc6023bc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 3 MID_RANGE JUMPER 0x3f4b5086 0xbc6023bc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 3 THREE_POINT JUMPER 0x3eae147b 0x3d563024 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 8 INSIDE JUMPER 0x3f4103a3 0xbc6023bc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 8 MID_RANGE JUMPER 0x3f4b5086 0xbc6023bc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 8 THREE_POINT JUMPER 0x3eae147b 0x3d563024 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 20 INSIDE JUMPER 0xbf42ee9c 0x3c205230 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 20 MID_RANGE JUMPER 0xbf4df39c 0x3c205230 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 20 THREE_POINT JUMPER 0xbf60d650 0xbc31b53c 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 40 INSIDE JUMPER 0x3f358d19 0x3c29e855 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 40 MID_RANGE JUMPER 0x3f3b8d89 0x3c29e855 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 40 THREE_POINT JUMPER 0x3f42baea 0xbc4406ac 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 57 INSIDE JUMPER 0x3f3d55c4 0x3c79db0b 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 57 MID_RANGE JUMPER 0x3f464173 0x3c79db0b 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 57 THREE_POINT JUMPER 0x3f543e6a 0x3c2d5762 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 3 INSIDE JUMPER 0x3f460068 0xbc8cb758 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 3 MID_RANGE JUMPER 0x3f522c15 0xbc8cb758 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 3 THREE_POINT JUMPER 0x3f67be5b 0x3c7e6a41 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 8 INSIDE JUMPER 0x3f460068 0xbc8cb758 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 8 MID_RANGE JUMPER 0x3f522c15 0xbc8cb758 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 8 THREE_POINT JUMPER 0x3f67be5b 0x3c7e6a41 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 20 INSIDE JUMPER 0xbf3dadc0 0xbbe8ae5b 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 20 MID_RANGE JUMPER 0xbf46ba6f 0xbbe8ae5b 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 20 THREE_POINT JUMPER 0xbf550462 0xbc6e9311 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 40 INSIDE JUMPER 0x3f3cf08b 0xbc6113bc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 40 MID_RANGE JUMPER 0x3f45b645 0xbc6113bc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 40 THREE_POINT JUMPER 0x3eae147b 0x3d6ff8f7 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 3 INSIDE JUMPER 0x3f3681c1 0x3c08ad11 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 3 MID_RANGE JUMPER 0x3f3cddef 0x3c08ad11 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 3 THREE_POINT JUMPER 0x3f44e164 0xbc7c86db 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 8 INSIDE JUMPER 0x3f3681c1 0x3c08ad11 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 8 MID_RANGE JUMPER 0x3f3cddef 0x3c08ad11 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 8 THREE_POINT JUMPER 0x3f44e164 0xbc7c86db 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 20 INSIDE JUMPER 0xbf39b5ab 0xbc77eb92 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 20 MID_RANGE JUMPER 0xbf414550 0xbc77eb92 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 20 THREE_POINT JUMPER 0xbeae147b 0x3d67ec65 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 57 INSIDE JUMPER 0xbf45634e 0xbbf672bc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 57 MID_RANGE JUMPER 0xbf515411 0xbbf672bc 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 57 THREE_POINT JUMPER 0xbeae147b 0xbd525466 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 3 INSIDE JUMPER 0x3f479a6d 0x3bef8182 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 3 MID_RANGE JUMPER 0x3f545fdc 0x3bef8182 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 3 THREE_POINT JUMPER 0x3f6b58e6 0xbc1e6321 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 8 INSIDE JUMPER 0x3f479a6d 0x3bef8182 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 8 MID_RANGE JUMPER 0x3f545fdc 0x3bef8182 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 8 THREE_POINT JUMPER 0x3f6b58e6 0xbc1e6321 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 3 INSIDE JUMPER 0xbf3dfe37 0x3c302ef8 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 3 MID_RANGE JUMPER 0xbf472911 0x3c302ef8 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 3 THREE_POINT JUMPER 0xbf55b96d 0xbc2137b9 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 8 INSIDE JUMPER 0xbf3dfe37 0x3c302ef8 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 8 MID_RANGE JUMPER 0xbf472911 0x3c302ef8 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 8 THREE_POINT JUMPER 0xbf55b96d 0xbc2137b9 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 20 INSIDE JUMPER 0x3f450906 0xbc74b48d 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 20 MID_RANGE JUMPER 0x3f50d7ee 0xbc74b48d 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 20 THREE_POINT JUMPER 0x3f6591be 0x3c8c5e58 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 9223372036854775807 BOT 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 3 INSIDE JUMPER 0x3f355c65 0x3c66ed79 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 3 MID_RANGE JUMPER 0x3f3b4a91 0x3c66ed79 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 3 THREE_POINT JUMPER 0x3f424d55 0x3c5f5b0a 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 8 INSIDE JUMPER 0x3f355c65 0x3c66ed79 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 8 MID_RANGE JUMPER 0x3f3b4a91 0x3c66ed79 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 8 THREE_POINT JUMPER 0x3f424d55 0x3c5f5b0a 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 20 INSIDE JUMPER 0xbf3c672e 0xbc48da2e 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 20 MID_RANGE JUMPER 0xbf44f966 0xbc48da2e 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 20 THREE_POINT JUMPER 0xbeae147b 0x3d779cf2 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 40 INSIDE JUMPER 0x3f3e43e4 0xbc0982fb 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 40 MID_RANGE JUMPER 0x3f4788e0 0xbc0982fb 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 40 THREE_POINT JUMPER 0x3eae147b 0xbd98e28f 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 70 INSIDE JUMPER 0xbf3e432a 0xbc88defc 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 70 MID_RANGE JUMPER 0xbf4787e0 0xbc88defc 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 70 THREE_POINT JUMPER 0xbeae147b 0x3dad476b 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 3 INSIDE JUMPER 0x3f412157 0xbc406377 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 3 MID_RANGE JUMPER 0x3f4b795e 0xbc406377 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 3 THREE_POINT JUMPER 0x3f5cc875 0xbc7bcd08 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 8 INSIDE JUMPER 0x3f412157 0xbc406377 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 8 MID_RANGE JUMPER 0x3f4b795e 0xbc406377 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 8 THREE_POINT JUMPER 0x3f5cc875 0xbc7bcd08 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 20 INSIDE JUMPER 0xbf430d68 0x3c56d494 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 20 MID_RANGE JUMPER 0xbf4e1df5 0x3c56d494 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 20 THREE_POINT JUMPER 0xbf611b9c 0x3c06c71f 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 40 INSIDE JUMPER 0x3f3ad5ad 0x3c79b11a 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 40 MID_RANGE JUMPER 0x3f42d154 0x3c79b11a 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 40 THREE_POINT JUMPER 0x3f4e9e38 0x3c901a1a 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 57 INSIDE JUMPER 0xbf3bd9c5 0x3c29b872 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 57 MID_RANGE JUMPER 0xbf4436f5 0x3c29b872 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 57 THREE_POINT JUMPER 0xbf50e76e 0xbbeab454 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 3 INSIDE JUMPER 0x3f4672a8 0xbc08a2e2 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 3 MID_RANGE JUMPER 0x3f52c92d 0xbc08a2e2 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 3 THREE_POINT JUMPER 0x3eae147b 0xbd9c6af2 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 8 INSIDE JUMPER 0x3f4672a8 0xbc08a2e2 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 8 MID_RANGE JUMPER 0x3f52c92d 0xbc08a2e2 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 8 THREE_POINT JUMPER 0x3eae147b 0xbd9c6af2 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 40 INSIDE JUMPER 0x3f3d6d64 0xbc3576a7 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 40 MID_RANGE JUMPER 0x3f4661f0 0xbc3576a7 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 40 THREE_POINT JUMPER 0x3f547393 0xbc37234a 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 57 INSIDE JUMPER 0x3f3e49ce 0x3c16d50c 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 57 MID_RANGE JUMPER 0x3f479101 0x3c16d50c 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 57 THREE_POINT JUMPER 0x3f566381 0xbc4498de 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 70 INSIDE JUMPER 0x3f3ffd4e 0x3c28515d 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 70 MID_RANGE JUMPER 0x3f49e7d2 0x3c28515d 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 70 THREE_POINT JUMPER 0x3f5a3762 0xbc7b383f 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 82 INSIDE JUMPER 0xbf4798fd 0x3c4edb50 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 82 MID_RANGE JUMPER 0xbf545de1 0x3c4edb50 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 82 THREE_POINT JUMPER 0xbf6b55aa 0x3c7e9f9c 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 3 INSIDE JUMPER 0x3f3e38bf 0x3c8a2860 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 3 MID_RANGE JUMPER 0x3f47798c 0x3c8a2860 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 3 THREE_POINT JUMPER 0x3f563d1e 0x3c166e46 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 8 INSIDE JUMPER 0x3f3e38bf 0x3c8a2860 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 8 MID_RANGE JUMPER 0x3f47798c 0x3c8a2860 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 8 THREE_POINT JUMPER 0x3f563d1e 0x3c166e46 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 20 INSIDE JUMPER 0xbf45426f 0xbc1bcf3b 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 20 MID_RANGE JUMPER 0xbf5126de 0xbc1bcf3b 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 20 THREE_POINT JUMPER 0xbf6612eb 0xbc8b7ca4 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 57 INSIDE JUMPER 0x3f3705c1 0xbc837196 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 57 MID_RANGE JUMPER 0x3f3d9370 0xbc837196 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 57 THREE_POINT JUMPER 0x3eae147b 0x3daafb7a 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 82 INSIDE JUMPER 0xbf3fb642 0xbc12f5b3 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 82 MID_RANGE JUMPER 0xbf498621 0xbc12f5b3 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 82 THREE_POINT JUMPER 0xbeae147b 0xbd7e5aea 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 3 INSIDE JUMPER 0xbf38b5e0 0xbc87acda 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 3 MID_RANGE JUMPER 0xbf3fe59a 0xbc87acda 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 3 THREE_POINT JUMPER 0xbf49d6aa 0x3bc8d616 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 8 INSIDE JUMPER 0xbf38b5e0 0xbc87acda 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 8 MID_RANGE JUMPER 0xbf3fe59a 0xbc87acda 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 8 THREE_POINT JUMPER 0xbf49d6aa 0x3bc8d616 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 20 INSIDE JUMPER 0xbf3be9c9 0x3c8e379c 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 20 MID_RANGE JUMPER 0xbf444cfa 0x3c8e379c 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 20 THREE_POINT JUMPER 0xbf510b76 0x3c8bebea 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 57 INSIDE JUMPER 0xbf3cb625 0x3c86b8a0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 57 MID_RANGE JUMPER 0xbf4565f9 0x3c86b8a0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 57 THREE_POINT JUMPER 0xbf52d746 0x3c089086 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 70 INSIDE JUMPER 0xbf3c7335 0x3c6f49b5 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 70 MID_RANGE JUMPER 0xbf4509ee 0x3c6f49b5 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 70 THREE_POINT JUMPER 0xbf5240a8 0x3c5b06e6 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 3 INSIDE JUMPER 0x3f46ca78 0xbc401098 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 3 MID_RANGE JUMPER 0x3f5341eb 0xbc401098 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 3 THREE_POINT JUMPER 0x3eae147b 0xbd4efc5a 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 8 INSIDE JUMPER 0x3f46ca78 0xbc401098 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 8 MID_RANGE JUMPER 0x3f5341eb 0xbc401098 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 8 THREE_POINT JUMPER 0x3eae147b 0xbd4efc5a 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 20 INSIDE JUMPER 0xbf3aa215 0x3c23c458 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 20 MID_RANGE JUMPER 0xbf428a62 0x3c23c458 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 20 THREE_POINT JUMPER 0xbf4e2a20 0xbc68579d 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 82 INSIDE JUMPER 0x3f33b356 0xbc765b6e 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 82 MID_RANGE JUMPER 0x3f39021d 0xbc765b6e 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 82 THREE_POINT JUMPER 0x3f3e90f3 0x3c51e2bc 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 3 INSIDE JUMPER 0x3f3b9afa 0xbbe365d5 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 3 MID_RANGE JUMPER 0x3f43e09d 0xbbe365d5 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 3 THREE_POINT JUMPER 0x3eae147b 0xbda05252 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 8 INSIDE JUMPER 0x3f3b9afa 0xbbe365d5 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 8 MID_RANGE JUMPER 0x3f43e09d 0xbbe365d5 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 8 THREE_POINT JUMPER 0x3eae147b 0xbda05252 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 20 INSIDE JUMPER 0x3f3349c5 0x3c068d8e 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 20 MID_RANGE JUMPER 0x3f3870f5 0x3c068d8e 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 20 THREE_POINT JUMPER 0x3f3da36c 0xbc0dafa1 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 40 INSIDE JUMPER 0xbf35265c 0xbbec065d 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 40 MID_RANGE JUMPER 0xbf3b0044 0xbbec065d 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 40 THREE_POINT JUMPER 0xbeae147b 0xbda53285 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 HUMAN 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 3 INSIDE JUMPER 0x3f3da7b7 0x3c2cc0f0 0x0 0x0 0x0
CDS 2147483647 BOT 1 3 MID_RANGE JUMPER 0x3f46b221 0x3c2cc0f0 0x0 0x0 0x0
CDS 2147483647 BOT 1 3 THREE_POINT JUMPER 0x3f54f6cd 0xbc220878 0x0 0x0 0x0
CDS 2147483647 BOT 1 8 INSIDE JUMPER 0x3f3da7b7 0x3c2cc0f0 0x0 0x0 0x0
CDS 2147483647 BOT 1 8 MID_RANGE JUMPER 0x3f46b221 0x3c2cc0f0 0x0 0x0 0x0
CDS 2147483647 BOT 1 8 THREE_POINT JUMPER 0x3f54f6cd 0xbc220878 0x0 0x0 0x0
CDS 2147483647 BOT 1 20 INSIDE JUMPER 0xbf355659 0xbc461fd6 0x0 0x0 0x0
CDS 2147483647 BOT 1 20 MID_RANGE JUMPER 0xbf3b4240 0xbc461fd6 0x0 0x0 0x0
CDS 2147483647 BOT 1 20 THREE_POINT JUMPER 0xbeae147b 0x3d967324 0x0 0x0 0x0
CDS 2147483647 BOT 1 40 INSIDE JUMPER 0x3f43ff94 0xbc6e8494 0x0 0x0 0x0
CDS 2147483647 BOT 1 40 MID_RANGE JUMPER 0x3f4f6af1 0xbc6e8494 0x0 0x0 0x0
CDS 2147483647 BOT 1 40 THREE_POINT JUMPER 0x3f633c7e 0x3c160d3f 0x0 0x0 0x0
CDS 2147483647 BOT 1 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 3 INSIDE JUMPER 0xbf349f4a 0xbbcbffa1 0x0 0x0 0x0
CDS 2147483647 BOT 2 3 MID_RANGE JUMPER 0xbf3a468b 0xbbcbffa1 0x0 0x0 0x0
CDS 2147483647 BOT 2 3 THREE_POINT JUMPER 0xbf40a3d7 0xbc90d6d6 0x0 0x0 0x0
CDS 2147483647 BOT 2 8 INSIDE JUMPER 0xbf349f4a 0xbbcbffa1 0x0 0x0 0x0
CDS 2147483647 BOT 2 8 MID_RANGE JUMPER 0xbf3a468b 0xbbcbffa1 0x0 0x0 0x0
CDS 2147483647 BOT 2 8 THREE_POINT JUMPER 0xbf40a3d7 0xbc90d6d6 0x0 0x0 0x0
CDS 2147483647 BOT 2 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 2 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 3 INSIDE JUMPER 0x3f386d1b 0x3c8921ae 0x0 0x0 0x0
CDS 2147483647 BOT 3 3 MID_RANGE JUMPER 0x3f3f818a 0x3c8921ae 0x0 0x0 0x0
CDS 2147483647 BOT 3 3 THREE_POINT JUMPER 0x3f4932ed 0x3bfc0eb0 0x0 0x0 0x0
CDS 2147483647 BOT 3 8 INSIDE JUMPER 0x3f386d1b 0x3c8921ae 0x0 0x0 0x0
CDS 2147483647 BOT 3 8 MID_RANGE JUMPER 0x3f3f818a 0x3c8921ae 0x0 0x0 0x0
CDS 2147483647 BOT 3 8 THREE_POINT JUMPER 0x3f4932ed 0x3bfc0eb0 0x0 0x0 0x0
CDS 2147483647 BOT 3 20 INSIDE JUMPER 0xbf3a57e6 0xbc92059a 0x0 0x0 0x0
CDS 2147483647 BOT 3 20 MID_RANGE JUMPER 0xbf422462 0xbc92059a 0x0 0x0 0x0
CDS 2147483647 BOT 3 20 THREE_POINT JUMPER 0xbeae147b 0x3d887b8e 0x0 0x0 0x0
CDS 2147483647 BOT 3 40 INSIDE JUMPER 0x3f3ee1c5 0xbc06f89d 0x0 0x0 0x0
CDS 2147483647 BOT 3 40 MID_RANGE JUMPER 0x3f4861f4 0xbc06f89d 0x0 0x0 0x0
CDS 2147483647 BOT 3 40 THREE_POINT JUMPER 0x3eae147b 0xbd863b4e 0x0 0x0 0x0
CDS 2147483647 BOT 3 57 INSIDE JUMPER 0xbf46fc2d 0xbc83f10b 0x0 0x0 0x0
CDS 2147483647 BOT 3 57 MID_RANGE JUMPER 0xbf538643 0xbc83f10b 0x0 0x0 0x0
CDS 2147483647 BOT 3 57 THREE_POINT JUMPER 0xbf69f4d6 0x3c222ba0 0x0 0x0 0x0
CDS 2147483647 BOT 3 70 INSIDE JUMPER 0xbf3c52f4 0xbc5c4f3e 0x0 0x0 0x0
CDS 2147483647 BOT 3 70 MID_RANGE JUMPER 0xbf44dd96 0xbc5c4f3e 0x0 0x0 0x0
CDS 2147483647 BOT 3 70 THREE_POINT JUMPER 0xbeae147b 0x3d845ec6 0x0 0x0 0x0
CDS 2147483647 BOT 3 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 3 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 3 INSIDE JUMPER 0x3f3aaa8b 0xbc0620d9 0x0 0x0 0x0
CDS 2147483647 BOT 4 3 MID_RANGE JUMPER 0x3f429604 0xbc0620d9 0x0 0x0 0x0
CDS 2147483647 BOT 4 3 THREE_POINT JUMPER 0x3eae147b 0xbda6c625 0x0 0x0 0x0
CDS 2147483647 BOT 4 8 INSIDE JUMPER 0x3f3aaa8b 0xbc0620d9 0x0 0x0 0x0
CDS 2147483647 BOT 4 8 MID_RANGE JUMPER 0x3f429604 0xbc0620d9 0x0 0x0 0x0
CDS 2147483647 BOT 4 8 THREE_POINT JUMPER 0x3eae147b 0xbda6c625 0x0 0x0 0x0
CDS 2147483647 BOT 4 20 INSIDE JUMPER 0x3f46d2f2 0x3c76dbb7 0x0 0x0 0x0
CDS 2147483647 BOT 4 20 MID_RANGE JUMPER 0x3f534d93 0x3c76dbb7 0x0 0x0 0x0
CDS 2147483647 BOT 4 20 THREE_POINT JUMPER 0x3f699813 0x3c805d59 0x0 0x0 0x0
CDS 2147483647 BOT 4 40 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 40 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 40 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 57 INSIDE JUMPER 0x3f356327 0x3bd73da0 0x0 0x0 0x0
CDS 2147483647 BOT 4 57 MID_RANGE JUMPER 0x3f3b53db 0x3bd73da0 0x0 0x0 0x0
CDS 2147483647 BOT 4 57 THREE_POINT JUMPER 0x3f425c88 0xbbe4a138 0x0 0x0 0x0
CDS 2147483647 BOT 4 70 INSIDE JUMPER 0x3f342b17 0x3c31b5f6 0x0 0x0 0x0
CDS 2147483647 BOT 4 70 MID_RANGE JUMPER 0x3f39a6c6 0x3c31b5f6 0x0 0x0 0x0
CDS 2147483647 BOT 4 70 THREE_POINT JUMPER 0x3f3f9e66 0xbc74f831 0x0 0x0 0x0
CDS 2147483647 BOT 4 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 4 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 3 INSIDE JUMPER 0xbf3fbef2 0xbc40d216 0x0 0x0 0x0
CDS 2147483647 BOT 9 3 MID_RANGE JUMPER 0xbf499213 0xbc40d216 0x0 0x0 0x0
CDS 2147483647 BOT 9 3 THREE_POINT JUMPER 0xbf59ab13 0xbc72c871 0x0 0x0 0x0
CDS 2147483647 BOT 9 8 INSIDE JUMPER 0xbf3fbef2 0xbc40d216 0x0 0x0 0x0
CDS 2147483647 BOT 9 8 MID_RANGE JUMPER 0xbf499213 0xbc40d216 0x0 0x0 0x0
CDS 2147483647 BOT 9 8 THREE_POINT JUMPER 0xbf59ab13 0xbc72c871 0x0 0x0 0x0
CDS 2147483647 BOT 9 20 INSIDE JUMPER 0xbf42f2b8 0x3c61eb2a 0x0 0x0 0x0
CDS 2147483647 BOT 9 20 MID_RANGE JUMPER 0xbf4df943 0x3c61eb2a 0x0 0x0 0x0
CDS 2147483647 BOT 9 20 THREE_POINT JUMPER 0xbf60df90 0x3bf6e970 0x0 0x0 0x0
CDS 2147483647 BOT 9 40 INSIDE JUMPER 0x3f3968b0 0x3c69fef6 0x0 0x0 0x0
CDS 2147483647 BOT 9 40 MID_RANGE JUMPER 0x3f40db78 0x3c69fef6 0x0 0x0 0x0
CDS 2147483647 BOT 9 40 THREE_POINT JUMPER 0x3f4b68fe 0x3c8a6f56 0x0 0x0 0x0
CDS 2147483647 BOT 9 57 INSIDE JUMPER 0x3f3d0670 0x3c5776f6 0x0 0x0 0x0
CDS 2147483647 BOT 9 57 MID_RANGE JUMPER 0x3f45d460 0x3c5776f6 0x0 0x0 0x0
CDS 2147483647 BOT 9 57 THREE_POINT JUMPER 0x3f538bee 0x3bee2c1d 0x0 0x0 0x0
CDS 2147483647 BOT 9 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 3 INSIDE JUMPER 0x3f3f4a15 0x3c860fd8 0x0 0x0 0x0
CDS 2147483647 BOT 1000 3 MID_RANGE JUMPER 0x3f48f163 0x3c860fd8 0x0 0x0 0x0
CDS 2147483647 BOT 1000 3 THREE_POINT JUMPER 0x3f58a421 0x3c1579fc 0x0 0x0 0x0
CDS 2147483647 BOT 1000 8 INSIDE JUMPER 0x3f3f4a15 0x3c860fd8 0x0 0x0 0x0
CDS 2147483647 BOT 1000 8 MID_RANGE JUMPER 0x3f48f163 0x3c860fd8 0x0 0x0 0x0
CDS 2147483647 BOT 1000 8 THREE_POINT JUMPER 0x3f58a421 0x3c1579fc 0x0 0x0 0x0
CDS 2147483647 BOT 1000 20 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 20 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 20 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 40 INSIDE JUMPER 0x3f36647f 0x3c6322f4 0x0 0x0 0x0
CDS 2147483647 BOT 1000 40 MID_RANGE JUMPER 0x3f3cb5b5 0x3c6322f4 0x0 0x0 0x0
CDS 2147483647 BOT 1000 40 THREE_POINT JUMPER 0x3f449f90 0x3c6bd5c1 0x0 0x0 0x0
CDS 2147483647 BOT 1000 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 70 INSIDE JUMPER 0x3f45bfef 0x3c6e5cb8 0x0 0x0 0x0
CDS 2147483647 BOT 1000 70 MID_RANGE JUMPER 0x3f51d36e 0x3c6e5cb8 0x0 0x0 0x0
CDS 2147483647 BOT 1000 70 THREE_POINT JUMPER 0x3f672d4a 0x3c105759 0x0 0x0 0x0
CDS 2147483647 BOT 1000 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 1000 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 3 INSIDE JUMPER 0xbf35cf4b 0xbbe8ae90 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 3 MID_RANGE JUMPER 0xbf3be88c 0xbbe8ae90 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 3 THREE_POINT JUMPER 0xbf434fd9 0xbc1eef1e 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 8 INSIDE JUMPER 0xbf35cf4b 0xbbe8ae90 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 8 MID_RANGE JUMPER 0xbf3be88c 0xbbe8ae90 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 8 THREE_POINT JUMPER 0xbf434fd9 0xbc1eef1e 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 20 INSIDE JUMPER 0xbf3cda3d 0x3c91541a 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 20 MID_RANGE JUMPER 0xbf45979a 0x3c91541a 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 20 THREE_POINT JUMPER 0xbf53287b 0x3c8a1348 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 40 INSIDE JUMPER 0xbf4145d4 0x3c8c7e4a 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 40 MID_RANGE JUMPER 0xbf4bab8a 0x3c8c7e4a 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 40 THREE_POINT JUMPER 0xbf5d1a8f 0x3c13002f 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 57 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 57 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 57 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 70 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 70 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 70 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 82 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 82 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 82 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 95 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 95 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 95 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 120 INSIDE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 120 MID_RANGE JUMPER 0x0 0x0 0x0 0x0 0x0
CDS 2147483647 BOT 9223372036854775807 120 THREE_POINT JUMPER 0x0 0x0 0x0 0x0 0x0
"""

    static let biteData = """
BITE woman_dark nova 31337 0 - true
BITE woman_dark nova 31337 0 f true
BITE woman_dark nova 31337 0 t true
BITE woman_dark nova 31337 0 f,f true
BITE woman_dark nova 31337 0 t,f true
BITE woman_dark nova 31337 0 f,t true
BITE woman_dark nova 31337 0 t,t false
BITE woman_dark nova 31337 0 f,f,f false
BITE woman_dark nova 31337 0 t,f,f true
BITE woman_dark nova 31337 0 f,t,f true
BITE woman_dark nova 31337 0 t,t,f false
BITE woman_dark nova 31337 0 f,f,t false
BITE woman_dark nova 31337 0 t,f,t false
BITE woman_dark nova 31337 0 f,t,t false
BITE woman_dark nova 31337 0 t,t,t false
BITE woman_dark nova 31337 1 - false
BITE woman_dark nova 31337 1 f true
BITE woman_dark nova 31337 1 t false
BITE woman_dark nova 31337 1 f,f true
BITE woman_dark nova 31337 1 t,f false
BITE woman_dark nova 31337 1 f,t true
BITE woman_dark nova 31337 1 t,t true
BITE woman_dark nova 31337 1 f,f,f true
BITE woman_dark nova 31337 1 t,f,f true
BITE woman_dark nova 31337 1 f,t,f true
BITE woman_dark nova 31337 1 t,t,f false
BITE woman_dark nova 31337 1 f,f,t true
BITE woman_dark nova 31337 1 t,f,t false
BITE woman_dark nova 31337 1 f,t,t false
BITE woman_dark nova 31337 1 t,t,t true
BITE woman_dark nova 31337 2 - true
BITE woman_dark nova 31337 2 f true
BITE woman_dark nova 31337 2 t false
BITE woman_dark nova 31337 2 f,f true
BITE woman_dark nova 31337 2 t,f false
BITE woman_dark nova 31337 2 f,t false
BITE woman_dark nova 31337 2 t,t false
BITE woman_dark nova 31337 2 f,f,f true
BITE woman_dark nova 31337 2 t,f,f true
BITE woman_dark nova 31337 2 f,t,f true
BITE woman_dark nova 31337 2 t,t,f false
BITE woman_dark nova 31337 2 f,f,t false
BITE woman_dark nova 31337 2 t,f,t false
BITE woman_dark nova 31337 2 f,t,t false
BITE woman_dark nova 31337 2 t,t,t false
BITE woman_dark nova 31337 3 - false
BITE woman_dark nova 31337 3 f true
BITE woman_dark nova 31337 3 t false
BITE woman_dark nova 31337 3 f,f true
BITE woman_dark nova 31337 3 t,f true
BITE woman_dark nova 31337 3 f,t true
BITE woman_dark nova 31337 3 t,t false
BITE woman_dark nova 31337 3 f,f,f true
BITE woman_dark nova 31337 3 t,f,f true
BITE woman_dark nova 31337 3 f,t,f true
BITE woman_dark nova 31337 3 t,t,f false
BITE woman_dark nova 31337 3 f,f,t true
BITE woman_dark nova 31337 3 t,f,t true
BITE woman_dark nova 31337 3 f,t,t false
BITE woman_dark nova 31337 3 t,t,t false
BITE woman_dark nova 31337 4 - true
BITE woman_dark nova 31337 4 f true
BITE woman_dark nova 31337 4 t false
BITE woman_dark nova 31337 4 f,f true
BITE woman_dark nova 31337 4 t,f true
BITE woman_dark nova 31337 4 f,t false
BITE woman_dark nova 31337 4 t,t false
BITE woman_dark nova 31337 4 f,f,f true
BITE woman_dark nova 31337 4 t,f,f false
BITE woman_dark nova 31337 4 f,t,f false
BITE woman_dark nova 31337 4 t,t,f true
BITE woman_dark nova 31337 4 f,f,t true
BITE woman_dark nova 31337 4 t,f,t true
BITE woman_dark nova 31337 4 f,t,t false
BITE woman_dark nova 31337 4 t,t,t false
BITE woman_dark nova 42 0 - false
BITE woman_dark nova 42 0 f true
BITE woman_dark nova 42 0 t false
BITE woman_dark nova 42 0 f,f true
BITE woman_dark nova 42 0 t,f false
BITE woman_dark nova 42 0 f,t true
BITE woman_dark nova 42 0 t,t false
BITE woman_dark nova 42 0 f,f,f true
BITE woman_dark nova 42 0 t,f,f false
BITE woman_dark nova 42 0 f,t,f true
BITE woman_dark nova 42 0 t,t,f true
BITE woman_dark nova 42 0 f,f,t false
BITE woman_dark nova 42 0 t,f,t false
BITE woman_dark nova 42 0 f,t,t false
BITE woman_dark nova 42 0 t,t,t true
BITE woman_dark nova 42 1 - true
BITE woman_dark nova 42 1 f true
BITE woman_dark nova 42 1 t false
BITE woman_dark nova 42 1 f,f true
BITE woman_dark nova 42 1 t,f true
BITE woman_dark nova 42 1 f,t true
BITE woman_dark nova 42 1 t,t false
BITE woman_dark nova 42 1 f,f,f true
BITE woman_dark nova 42 1 t,f,f true
BITE woman_dark nova 42 1 f,t,f true
BITE woman_dark nova 42 1 t,t,f false
BITE woman_dark nova 42 1 f,f,t true
BITE woman_dark nova 42 1 t,f,t true
BITE woman_dark nova 42 1 f,t,t false
BITE woman_dark nova 42 1 t,t,t true
BITE woman_dark nova 42 2 - true
BITE woman_dark nova 42 2 f true
BITE woman_dark nova 42 2 t false
BITE woman_dark nova 42 2 f,f true
BITE woman_dark nova 42 2 t,f false
BITE woman_dark nova 42 2 f,t true
BITE woman_dark nova 42 2 t,t false
BITE woman_dark nova 42 2 f,f,f true
BITE woman_dark nova 42 2 t,f,f true
BITE woman_dark nova 42 2 f,t,f true
BITE woman_dark nova 42 2 t,t,f false
BITE woman_dark nova 42 2 f,f,t false
BITE woman_dark nova 42 2 t,f,t false
BITE woman_dark nova 42 2 f,t,t false
BITE woman_dark nova 42 2 t,t,t false
BITE woman_dark nova 42 3 - false
BITE woman_dark nova 42 3 f false
BITE woman_dark nova 42 3 t false
BITE woman_dark nova 42 3 f,f true
BITE woman_dark nova 42 3 t,f true
BITE woman_dark nova 42 3 f,t true
BITE woman_dark nova 42 3 t,t false
BITE woman_dark nova 42 3 f,f,f false
BITE woman_dark nova 42 3 t,f,f false
BITE woman_dark nova 42 3 f,t,f false
BITE woman_dark nova 42 3 t,t,f true
BITE woman_dark nova 42 3 f,f,t true
BITE woman_dark nova 42 3 t,f,t true
BITE woman_dark nova 42 3 f,t,t true
BITE woman_dark nova 42 3 t,t,t false
BITE woman_dark nova 42 4 - true
BITE woman_dark nova 42 4 f true
BITE woman_dark nova 42 4 t false
BITE woman_dark nova 42 4 f,f true
BITE woman_dark nova 42 4 t,f true
BITE woman_dark nova 42 4 f,t true
BITE woman_dark nova 42 4 t,t false
BITE woman_dark nova 42 4 f,f,f false
BITE woman_dark nova 42 4 t,f,f true
BITE woman_dark nova 42 4 f,t,f true
BITE woman_dark nova 42 4 t,t,f false
BITE woman_dark nova 42 4 f,f,t true
BITE woman_dark nova 42 4 t,f,t true
BITE woman_dark nova 42 4 f,t,t false
BITE woman_dark nova 42 4 t,t,t false
BITE woman_dark nova 1760000000123 0 - false
BITE woman_dark nova 1760000000123 0 f true
BITE woman_dark nova 1760000000123 0 t false
BITE woman_dark nova 1760000000123 0 f,f true
BITE woman_dark nova 1760000000123 0 t,f false
BITE woman_dark nova 1760000000123 0 f,t true
BITE woman_dark nova 1760000000123 0 t,t false
BITE woman_dark nova 1760000000123 0 f,f,f true
BITE woman_dark nova 1760000000123 0 t,f,f true
BITE woman_dark nova 1760000000123 0 f,t,f true
BITE woman_dark nova 1760000000123 0 t,t,f false
BITE woman_dark nova 1760000000123 0 f,f,t false
BITE woman_dark nova 1760000000123 0 t,f,t false
BITE woman_dark nova 1760000000123 0 f,t,t true
BITE woman_dark nova 1760000000123 0 t,t,t false
BITE woman_dark nova 1760000000123 1 - true
BITE woman_dark nova 1760000000123 1 f true
BITE woman_dark nova 1760000000123 1 t false
BITE woman_dark nova 1760000000123 1 f,f true
BITE woman_dark nova 1760000000123 1 t,f false
BITE woman_dark nova 1760000000123 1 f,t true
BITE woman_dark nova 1760000000123 1 t,t false
BITE woman_dark nova 1760000000123 1 f,f,f true
BITE woman_dark nova 1760000000123 1 t,f,f true
BITE woman_dark nova 1760000000123 1 f,t,f true
BITE woman_dark nova 1760000000123 1 t,t,f false
BITE woman_dark nova 1760000000123 1 f,f,t true
BITE woman_dark nova 1760000000123 1 t,f,t true
BITE woman_dark nova 1760000000123 1 f,t,t false
BITE woman_dark nova 1760000000123 1 t,t,t false
BITE woman_dark nova 1760000000123 2 - false
BITE woman_dark nova 1760000000123 2 f true
BITE woman_dark nova 1760000000123 2 t true
BITE woman_dark nova 1760000000123 2 f,f true
BITE woman_dark nova 1760000000123 2 t,f true
BITE woman_dark nova 1760000000123 2 f,t true
BITE woman_dark nova 1760000000123 2 t,t false
BITE woman_dark nova 1760000000123 2 f,f,f true
BITE woman_dark nova 1760000000123 2 t,f,f true
BITE woman_dark nova 1760000000123 2 f,t,f true
BITE woman_dark nova 1760000000123 2 t,t,f false
BITE woman_dark nova 1760000000123 2 f,f,t true
BITE woman_dark nova 1760000000123 2 t,f,t false
BITE woman_dark nova 1760000000123 2 f,t,t true
BITE woman_dark nova 1760000000123 2 t,t,t false
BITE woman_dark nova 1760000000123 3 - true
BITE woman_dark nova 1760000000123 3 f true
BITE woman_dark nova 1760000000123 3 t false
BITE woman_dark nova 1760000000123 3 f,f true
BITE woman_dark nova 1760000000123 3 t,f true
BITE woman_dark nova 1760000000123 3 f,t false
BITE woman_dark nova 1760000000123 3 t,t false
BITE woman_dark nova 1760000000123 3 f,f,f true
BITE woman_dark nova 1760000000123 3 t,f,f false
BITE woman_dark nova 1760000000123 3 f,t,f false
BITE woman_dark nova 1760000000123 3 t,t,f true
BITE woman_dark nova 1760000000123 3 f,f,t true
BITE woman_dark nova 1760000000123 3 t,f,t true
BITE woman_dark nova 1760000000123 3 f,t,t false
BITE woman_dark nova 1760000000123 3 t,t,t false
BITE woman_dark nova 1760000000123 4 - true
BITE woman_dark nova 1760000000123 4 f false
BITE woman_dark nova 1760000000123 4 t false
BITE woman_dark nova 1760000000123 4 f,f true
BITE woman_dark nova 1760000000123 4 t,f true
BITE woman_dark nova 1760000000123 4 f,t true
BITE woman_dark nova 1760000000123 4 t,t false
BITE woman_dark nova 1760000000123 4 f,f,f true
BITE woman_dark nova 1760000000123 4 t,f,f true
BITE woman_dark nova 1760000000123 4 f,t,f true
BITE woman_dark nova 1760000000123 4 t,t,f false
BITE woman_dark nova 1760000000123 4 f,f,t true
BITE woman_dark nova 1760000000123 4 t,f,t true
BITE woman_dark nova 1760000000123 4 f,t,t true
BITE woman_dark nova 1760000000123 4 t,t,t false
BITE bob zephyr 31337 0 - true
BITE bob zephyr 31337 0 f false
BITE bob zephyr 31337 0 t false
BITE bob zephyr 31337 0 f,f true
BITE bob zephyr 31337 0 t,f false
BITE bob zephyr 31337 0 f,t true
BITE bob zephyr 31337 0 t,t false
BITE bob zephyr 31337 0 f,f,f false
BITE bob zephyr 31337 0 t,f,f true
BITE bob zephyr 31337 0 f,t,f true
BITE bob zephyr 31337 0 t,t,f false
BITE bob zephyr 31337 0 f,f,t false
BITE bob zephyr 31337 0 t,f,t false
BITE bob zephyr 31337 0 f,t,t false
BITE bob zephyr 31337 0 t,t,t false
BITE bob zephyr 31337 1 - false
BITE bob zephyr 31337 1 f true
BITE bob zephyr 31337 1 t false
BITE bob zephyr 31337 1 f,f true
BITE bob zephyr 31337 1 t,f false
BITE bob zephyr 31337 1 f,t true
BITE bob zephyr 31337 1 t,t true
BITE bob zephyr 31337 1 f,f,f true
BITE bob zephyr 31337 1 t,f,f true
BITE bob zephyr 31337 1 f,t,f true
BITE bob zephyr 31337 1 t,t,f false
BITE bob zephyr 31337 1 f,f,t true
BITE bob zephyr 31337 1 t,f,t false
BITE bob zephyr 31337 1 f,t,t false
BITE bob zephyr 31337 1 t,t,t true
BITE bob zephyr 31337 2 - true
BITE bob zephyr 31337 2 f true
BITE bob zephyr 31337 2 t false
BITE bob zephyr 31337 2 f,f true
BITE bob zephyr 31337 2 t,f false
BITE bob zephyr 31337 2 f,t false
BITE bob zephyr 31337 2 t,t false
BITE bob zephyr 31337 2 f,f,f true
BITE bob zephyr 31337 2 t,f,f true
BITE bob zephyr 31337 2 f,t,f true
BITE bob zephyr 31337 2 t,t,f false
BITE bob zephyr 31337 2 f,f,t false
BITE bob zephyr 31337 2 t,f,t false
BITE bob zephyr 31337 2 f,t,t false
BITE bob zephyr 31337 2 t,t,t false
BITE bob zephyr 31337 3 - false
BITE bob zephyr 31337 3 f true
BITE bob zephyr 31337 3 t false
BITE bob zephyr 31337 3 f,f true
BITE bob zephyr 31337 3 t,f true
BITE bob zephyr 31337 3 f,t true
BITE bob zephyr 31337 3 t,t false
BITE bob zephyr 31337 3 f,f,f false
BITE bob zephyr 31337 3 t,f,f true
BITE bob zephyr 31337 3 f,t,f false
BITE bob zephyr 31337 3 t,t,f false
BITE bob zephyr 31337 3 f,f,t true
BITE bob zephyr 31337 3 t,f,t true
BITE bob zephyr 31337 3 f,t,t false
BITE bob zephyr 31337 3 t,t,t false
BITE bob zephyr 31337 4 - true
BITE bob zephyr 31337 4 f true
BITE bob zephyr 31337 4 t false
BITE bob zephyr 31337 4 f,f true
BITE bob zephyr 31337 4 t,f true
BITE bob zephyr 31337 4 f,t false
BITE bob zephyr 31337 4 t,t false
BITE bob zephyr 31337 4 f,f,f true
BITE bob zephyr 31337 4 t,f,f false
BITE bob zephyr 31337 4 f,t,f false
BITE bob zephyr 31337 4 t,t,f false
BITE bob zephyr 31337 4 f,f,t true
BITE bob zephyr 31337 4 t,f,t true
BITE bob zephyr 31337 4 f,t,t false
BITE bob zephyr 31337 4 t,t,t false
BITE bob zephyr 42 0 - false
BITE bob zephyr 42 0 f true
BITE bob zephyr 42 0 t false
BITE bob zephyr 42 0 f,f true
BITE bob zephyr 42 0 t,f false
BITE bob zephyr 42 0 f,t false
BITE bob zephyr 42 0 t,t false
BITE bob zephyr 42 0 f,f,f true
BITE bob zephyr 42 0 t,f,f false
BITE bob zephyr 42 0 f,t,f true
BITE bob zephyr 42 0 t,t,f true
BITE bob zephyr 42 0 f,f,t false
BITE bob zephyr 42 0 t,f,t false
BITE bob zephyr 42 0 f,t,t false
BITE bob zephyr 42 0 t,t,t true
BITE bob zephyr 42 1 - false
BITE bob zephyr 42 1 f true
BITE bob zephyr 42 1 t false
BITE bob zephyr 42 1 f,f true
BITE bob zephyr 42 1 t,f true
BITE bob zephyr 42 1 f,t true
BITE bob zephyr 42 1 t,t false
BITE bob zephyr 42 1 f,f,f true
BITE bob zephyr 42 1 t,f,f true
BITE bob zephyr 42 1 f,t,f true
BITE bob zephyr 42 1 t,t,f false
BITE bob zephyr 42 1 f,f,t true
BITE bob zephyr 42 1 t,f,t false
BITE bob zephyr 42 1 f,t,t false
BITE bob zephyr 42 1 t,t,t true
BITE bob zephyr 42 2 - true
BITE bob zephyr 42 2 f true
BITE bob zephyr 42 2 t false
BITE bob zephyr 42 2 f,f true
BITE bob zephyr 42 2 t,f false
BITE bob zephyr 42 2 f,t true
BITE bob zephyr 42 2 t,t false
BITE bob zephyr 42 2 f,f,f true
BITE bob zephyr 42 2 t,f,f true
BITE bob zephyr 42 2 f,t,f true
BITE bob zephyr 42 2 t,t,f false
BITE bob zephyr 42 2 f,f,t false
BITE bob zephyr 42 2 t,f,t false
BITE bob zephyr 42 2 f,t,t false
BITE bob zephyr 42 2 t,t,t false
BITE bob zephyr 42 3 - false
BITE bob zephyr 42 3 f false
BITE bob zephyr 42 3 t false
BITE bob zephyr 42 3 f,f true
BITE bob zephyr 42 3 t,f true
BITE bob zephyr 42 3 f,t true
BITE bob zephyr 42 3 t,t false
BITE bob zephyr 42 3 f,f,f false
BITE bob zephyr 42 3 t,f,f false
BITE bob zephyr 42 3 f,t,f false
BITE bob zephyr 42 3 t,t,f false
BITE bob zephyr 42 3 f,f,t true
BITE bob zephyr 42 3 t,f,t true
BITE bob zephyr 42 3 f,t,t true
BITE bob zephyr 42 3 t,t,t false
BITE bob zephyr 42 4 - true
BITE bob zephyr 42 4 f true
BITE bob zephyr 42 4 t false
BITE bob zephyr 42 4 f,f true
BITE bob zephyr 42 4 t,f true
BITE bob zephyr 42 4 f,t true
BITE bob zephyr 42 4 t,t false
BITE bob zephyr 42 4 f,f,f false
BITE bob zephyr 42 4 t,f,f true
BITE bob zephyr 42 4 f,t,f true
BITE bob zephyr 42 4 t,t,f false
BITE bob zephyr 42 4 f,f,t true
BITE bob zephyr 42 4 t,f,t true
BITE bob zephyr 42 4 f,t,t false
BITE bob zephyr 42 4 t,t,t false
BITE bob zephyr 1760000000123 0 - false
BITE bob zephyr 1760000000123 0 f true
BITE bob zephyr 1760000000123 0 t false
BITE bob zephyr 1760000000123 0 f,f true
BITE bob zephyr 1760000000123 0 t,f false
BITE bob zephyr 1760000000123 0 f,t false
BITE bob zephyr 1760000000123 0 t,t false
BITE bob zephyr 1760000000123 0 f,f,f true
BITE bob zephyr 1760000000123 0 t,f,f true
BITE bob zephyr 1760000000123 0 f,t,f true
BITE bob zephyr 1760000000123 0 t,t,f false
BITE bob zephyr 1760000000123 0 f,f,t false
BITE bob zephyr 1760000000123 0 t,f,t false
BITE bob zephyr 1760000000123 0 f,t,t false
BITE bob zephyr 1760000000123 0 t,t,t false
BITE bob zephyr 1760000000123 1 - false
BITE bob zephyr 1760000000123 1 f true
BITE bob zephyr 1760000000123 1 t false
BITE bob zephyr 1760000000123 1 f,f true
BITE bob zephyr 1760000000123 1 t,f false
BITE bob zephyr 1760000000123 1 f,t true
BITE bob zephyr 1760000000123 1 t,t false
BITE bob zephyr 1760000000123 1 f,f,f true
BITE bob zephyr 1760000000123 1 t,f,f true
BITE bob zephyr 1760000000123 1 f,t,f true
BITE bob zephyr 1760000000123 1 t,t,f false
BITE bob zephyr 1760000000123 1 f,f,t true
BITE bob zephyr 1760000000123 1 t,f,t false
BITE bob zephyr 1760000000123 1 f,t,t false
BITE bob zephyr 1760000000123 1 t,t,t false
BITE bob zephyr 1760000000123 2 - false
BITE bob zephyr 1760000000123 2 f true
BITE bob zephyr 1760000000123 2 t true
BITE bob zephyr 1760000000123 2 f,f true
BITE bob zephyr 1760000000123 2 t,f false
BITE bob zephyr 1760000000123 2 f,t true
BITE bob zephyr 1760000000123 2 t,t false
BITE bob zephyr 1760000000123 2 f,f,f true
BITE bob zephyr 1760000000123 2 t,f,f true
BITE bob zephyr 1760000000123 2 f,t,f true
BITE bob zephyr 1760000000123 2 t,t,f false
BITE bob zephyr 1760000000123 2 f,f,t true
BITE bob zephyr 1760000000123 2 t,f,t false
BITE bob zephyr 1760000000123 2 f,t,t false
BITE bob zephyr 1760000000123 2 t,t,t false
BITE bob zephyr 1760000000123 3 - true
BITE bob zephyr 1760000000123 3 f true
BITE bob zephyr 1760000000123 3 t false
BITE bob zephyr 1760000000123 3 f,f true
BITE bob zephyr 1760000000123 3 t,f true
BITE bob zephyr 1760000000123 3 f,t false
BITE bob zephyr 1760000000123 3 t,t false
BITE bob zephyr 1760000000123 3 f,f,f true
BITE bob zephyr 1760000000123 3 t,f,f false
BITE bob zephyr 1760000000123 3 f,t,f false
BITE bob zephyr 1760000000123 3 t,t,f false
BITE bob zephyr 1760000000123 3 f,f,t true
BITE bob zephyr 1760000000123 3 t,f,t true
BITE bob zephyr 1760000000123 3 f,t,t false
BITE bob zephyr 1760000000123 3 t,t,t false
BITE bob zephyr 1760000000123 4 - true
BITE bob zephyr 1760000000123 4 f false
BITE bob zephyr 1760000000123 4 t false
BITE bob zephyr 1760000000123 4 f,f true
BITE bob zephyr 1760000000123 4 t,f true
BITE bob zephyr 1760000000123 4 f,t true
BITE bob zephyr 1760000000123 4 t,t false
BITE bob zephyr 1760000000123 4 f,f,f true
BITE bob zephyr 1760000000123 4 t,f,f true
BITE bob zephyr 1760000000123 4 f,t,f false
BITE bob zephyr 1760000000123 4 t,t,f false
BITE bob zephyr 1760000000123 4 f,f,t true
BITE bob zephyr 1760000000123 4 t,f,t true
BITE bob zephyr 1760000000123 4 f,t,t false
BITE bob zephyr 1760000000123 4 t,t,t false
BITE flare coach_67 31337 0 - true
BITE flare coach_67 31337 0 f true
BITE flare coach_67 31337 0 t true
BITE flare coach_67 31337 0 f,f true
BITE flare coach_67 31337 0 t,f true
BITE flare coach_67 31337 0 f,t true
BITE flare coach_67 31337 0 t,t false
BITE flare coach_67 31337 0 f,f,f false
BITE flare coach_67 31337 0 t,f,f true
BITE flare coach_67 31337 0 f,t,f true
BITE flare coach_67 31337 0 t,t,f true
BITE flare coach_67 31337 0 f,f,t true
BITE flare coach_67 31337 0 t,f,t false
BITE flare coach_67 31337 0 f,t,t false
BITE flare coach_67 31337 0 t,t,t true
BITE flare coach_67 31337 1 - true
BITE flare coach_67 31337 1 f true
BITE flare coach_67 31337 1 t false
BITE flare coach_67 31337 1 f,f true
BITE flare coach_67 31337 1 t,f false
BITE flare coach_67 31337 1 f,t true
BITE flare coach_67 31337 1 t,t true
BITE flare coach_67 31337 1 f,f,f true
BITE flare coach_67 31337 1 t,f,f true
BITE flare coach_67 31337 1 f,t,f true
BITE flare coach_67 31337 1 t,t,f false
BITE flare coach_67 31337 1 f,f,t true
BITE flare coach_67 31337 1 t,f,t false
BITE flare coach_67 31337 1 f,t,t false
BITE flare coach_67 31337 1 t,t,t true
BITE flare coach_67 31337 2 - true
BITE flare coach_67 31337 2 f true
BITE flare coach_67 31337 2 t false
BITE flare coach_67 31337 2 f,f true
BITE flare coach_67 31337 2 t,f false
BITE flare coach_67 31337 2 f,t false
BITE flare coach_67 31337 2 t,t false
BITE flare coach_67 31337 2 f,f,f true
BITE flare coach_67 31337 2 t,f,f true
BITE flare coach_67 31337 2 f,t,f true
BITE flare coach_67 31337 2 t,t,f false
BITE flare coach_67 31337 2 f,f,t false
BITE flare coach_67 31337 2 t,f,t false
BITE flare coach_67 31337 2 f,t,t false
BITE flare coach_67 31337 2 t,t,t false
BITE flare coach_67 31337 3 - false
BITE flare coach_67 31337 3 f true
BITE flare coach_67 31337 3 t false
BITE flare coach_67 31337 3 f,f true
BITE flare coach_67 31337 3 t,f true
BITE flare coach_67 31337 3 f,t true
BITE flare coach_67 31337 3 t,t false
BITE flare coach_67 31337 3 f,f,f true
BITE flare coach_67 31337 3 t,f,f true
BITE flare coach_67 31337 3 f,t,f true
BITE flare coach_67 31337 3 t,t,f false
BITE flare coach_67 31337 3 f,f,t true
BITE flare coach_67 31337 3 t,f,t true
BITE flare coach_67 31337 3 f,t,t true
BITE flare coach_67 31337 3 t,t,t false
BITE flare coach_67 31337 4 - true
BITE flare coach_67 31337 4 f true
BITE flare coach_67 31337 4 t false
BITE flare coach_67 31337 4 f,f true
BITE flare coach_67 31337 4 t,f true
BITE flare coach_67 31337 4 f,t false
BITE flare coach_67 31337 4 t,t false
BITE flare coach_67 31337 4 f,f,f true
BITE flare coach_67 31337 4 t,f,f false
BITE flare coach_67 31337 4 f,t,f false
BITE flare coach_67 31337 4 t,t,f true
BITE flare coach_67 31337 4 f,f,t true
BITE flare coach_67 31337 4 t,f,t true
BITE flare coach_67 31337 4 f,t,t true
BITE flare coach_67 31337 4 t,t,t false
BITE flare coach_67 42 0 - false
BITE flare coach_67 42 0 f true
BITE flare coach_67 42 0 t true
BITE flare coach_67 42 0 f,f true
BITE flare coach_67 42 0 t,f false
BITE flare coach_67 42 0 f,t true
BITE flare coach_67 42 0 t,t false
BITE flare coach_67 42 0 f,f,f true
BITE flare coach_67 42 0 t,f,f false
BITE flare coach_67 42 0 f,t,f true
BITE flare coach_67 42 0 t,t,f true
BITE flare coach_67 42 0 f,f,t false
BITE flare coach_67 42 0 t,f,t false
BITE flare coach_67 42 0 f,t,t true
BITE flare coach_67 42 0 t,t,t true
BITE flare coach_67 42 1 - true
BITE flare coach_67 42 1 f true
BITE flare coach_67 42 1 t false
BITE flare coach_67 42 1 f,f true
BITE flare coach_67 42 1 t,f true
BITE flare coach_67 42 1 f,t true
BITE flare coach_67 42 1 t,t false
BITE flare coach_67 42 1 f,f,f true
BITE flare coach_67 42 1 t,f,f true
BITE flare coach_67 42 1 f,t,f true
BITE flare coach_67 42 1 t,t,f false
BITE flare coach_67 42 1 f,f,t true
BITE flare coach_67 42 1 t,f,t true
BITE flare coach_67 42 1 f,t,t false
BITE flare coach_67 42 1 t,t,t true
BITE flare coach_67 42 2 - true
BITE flare coach_67 42 2 f true
BITE flare coach_67 42 2 t false
BITE flare coach_67 42 2 f,f true
BITE flare coach_67 42 2 t,f false
BITE flare coach_67 42 2 f,t true
BITE flare coach_67 42 2 t,t false
BITE flare coach_67 42 2 f,f,f true
BITE flare coach_67 42 2 t,f,f true
BITE flare coach_67 42 2 f,t,f true
BITE flare coach_67 42 2 t,t,f false
BITE flare coach_67 42 2 f,f,t false
BITE flare coach_67 42 2 t,f,t false
BITE flare coach_67 42 2 f,t,t false
BITE flare coach_67 42 2 t,t,t false
BITE flare coach_67 42 3 - false
BITE flare coach_67 42 3 f false
BITE flare coach_67 42 3 t false
BITE flare coach_67 42 3 f,f true
BITE flare coach_67 42 3 t,f true
BITE flare coach_67 42 3 f,t true
BITE flare coach_67 42 3 t,t false
BITE flare coach_67 42 3 f,f,f false
BITE flare coach_67 42 3 t,f,f false
BITE flare coach_67 42 3 f,t,f false
BITE flare coach_67 42 3 t,t,f true
BITE flare coach_67 42 3 f,f,t true
BITE flare coach_67 42 3 t,f,t true
BITE flare coach_67 42 3 f,t,t true
BITE flare coach_67 42 3 t,t,t false
BITE flare coach_67 42 4 - true
BITE flare coach_67 42 4 f true
BITE flare coach_67 42 4 t false
BITE flare coach_67 42 4 f,f true
BITE flare coach_67 42 4 t,f true
BITE flare coach_67 42 4 f,t true
BITE flare coach_67 42 4 t,t false
BITE flare coach_67 42 4 f,f,f false
BITE flare coach_67 42 4 t,f,f true
BITE flare coach_67 42 4 f,t,f true
BITE flare coach_67 42 4 t,t,f true
BITE flare coach_67 42 4 f,f,t true
BITE flare coach_67 42 4 t,f,t true
BITE flare coach_67 42 4 f,t,t false
BITE flare coach_67 42 4 t,t,t false
BITE flare coach_67 1760000000123 0 - false
BITE flare coach_67 1760000000123 0 f true
BITE flare coach_67 1760000000123 0 t true
BITE flare coach_67 1760000000123 0 f,f true
BITE flare coach_67 1760000000123 0 t,f false
BITE flare coach_67 1760000000123 0 f,t true
BITE flare coach_67 1760000000123 0 t,t false
BITE flare coach_67 1760000000123 0 f,f,f true
BITE flare coach_67 1760000000123 0 t,f,f true
BITE flare coach_67 1760000000123 0 f,t,f true
BITE flare coach_67 1760000000123 0 t,t,f true
BITE flare coach_67 1760000000123 0 f,f,t false
BITE flare coach_67 1760000000123 0 t,f,t false
BITE flare coach_67 1760000000123 0 f,t,t true
BITE flare coach_67 1760000000123 0 t,t,t false
BITE flare coach_67 1760000000123 1 - true
BITE flare coach_67 1760000000123 1 f true
BITE flare coach_67 1760000000123 1 t false
BITE flare coach_67 1760000000123 1 f,f true
BITE flare coach_67 1760000000123 1 t,f false
BITE flare coach_67 1760000000123 1 f,t true
BITE flare coach_67 1760000000123 1 t,t false
BITE flare coach_67 1760000000123 1 f,f,f true
BITE flare coach_67 1760000000123 1 t,f,f true
BITE flare coach_67 1760000000123 1 f,t,f true
BITE flare coach_67 1760000000123 1 t,t,f false
BITE flare coach_67 1760000000123 1 f,f,t true
BITE flare coach_67 1760000000123 1 t,f,t true
BITE flare coach_67 1760000000123 1 f,t,t false
BITE flare coach_67 1760000000123 1 t,t,t false
BITE flare coach_67 1760000000123 2 - false
BITE flare coach_67 1760000000123 2 f true
BITE flare coach_67 1760000000123 2 t true
BITE flare coach_67 1760000000123 2 f,f true
BITE flare coach_67 1760000000123 2 t,f true
BITE flare coach_67 1760000000123 2 f,t true
BITE flare coach_67 1760000000123 2 t,t true
BITE flare coach_67 1760000000123 2 f,f,f true
BITE flare coach_67 1760000000123 2 t,f,f true
BITE flare coach_67 1760000000123 2 f,t,f true
BITE flare coach_67 1760000000123 2 t,t,f true
BITE flare coach_67 1760000000123 2 f,f,t true
BITE flare coach_67 1760000000123 2 t,f,t false
BITE flare coach_67 1760000000123 2 f,t,t true
BITE flare coach_67 1760000000123 2 t,t,t true
BITE flare coach_67 1760000000123 3 - true
BITE flare coach_67 1760000000123 3 f true
BITE flare coach_67 1760000000123 3 t false
BITE flare coach_67 1760000000123 3 f,f true
BITE flare coach_67 1760000000123 3 t,f true
BITE flare coach_67 1760000000123 3 f,t true
BITE flare coach_67 1760000000123 3 t,t false
BITE flare coach_67 1760000000123 3 f,f,f true
BITE flare coach_67 1760000000123 3 t,f,f false
BITE flare coach_67 1760000000123 3 f,t,f false
BITE flare coach_67 1760000000123 3 t,t,f true
BITE flare coach_67 1760000000123 3 f,f,t true
BITE flare coach_67 1760000000123 3 t,f,t true
BITE flare coach_67 1760000000123 3 f,t,t true
BITE flare coach_67 1760000000123 3 t,t,t false
BITE flare coach_67 1760000000123 4 - true
BITE flare coach_67 1760000000123 4 f false
BITE flare coach_67 1760000000123 4 t false
BITE flare coach_67 1760000000123 4 f,f true
BITE flare coach_67 1760000000123 4 t,f true
BITE flare coach_67 1760000000123 4 f,t true
BITE flare coach_67 1760000000123 4 t,t false
BITE flare coach_67 1760000000123 4 f,f,f true
BITE flare coach_67 1760000000123 4 t,f,f true
BITE flare coach_67 1760000000123 4 f,t,f true
BITE flare coach_67 1760000000123 4 t,t,f false
BITE flare coach_67 1760000000123 4 f,f,t true
BITE flare coach_67 1760000000123 4 t,f,t true
BITE flare coach_67 1760000000123 4 f,t,t true
BITE flare coach_67 1760000000123 4 t,t,t false
BITE rooza buddy_23 31337 0 - true
BITE rooza buddy_23 31337 0 f false
BITE rooza buddy_23 31337 0 t false
BITE rooza buddy_23 31337 0 f,f true
BITE rooza buddy_23 31337 0 t,f false
BITE rooza buddy_23 31337 0 f,t true
BITE rooza buddy_23 31337 0 t,t false
BITE rooza buddy_23 31337 0 f,f,f false
BITE rooza buddy_23 31337 0 t,f,f true
BITE rooza buddy_23 31337 0 f,t,f true
BITE rooza buddy_23 31337 0 t,t,f false
BITE rooza buddy_23 31337 0 f,f,t false
BITE rooza buddy_23 31337 0 t,f,t false
BITE rooza buddy_23 31337 0 f,t,t false
BITE rooza buddy_23 31337 0 t,t,t false
BITE rooza buddy_23 31337 1 - false
BITE rooza buddy_23 31337 1 f true
BITE rooza buddy_23 31337 1 t false
BITE rooza buddy_23 31337 1 f,f true
BITE rooza buddy_23 31337 1 t,f false
BITE rooza buddy_23 31337 1 f,t true
BITE rooza buddy_23 31337 1 t,t true
BITE rooza buddy_23 31337 1 f,f,f true
BITE rooza buddy_23 31337 1 t,f,f true
BITE rooza buddy_23 31337 1 f,t,f true
BITE rooza buddy_23 31337 1 t,t,f false
BITE rooza buddy_23 31337 1 f,f,t true
BITE rooza buddy_23 31337 1 t,f,t false
BITE rooza buddy_23 31337 1 f,t,t false
BITE rooza buddy_23 31337 1 t,t,t true
BITE rooza buddy_23 31337 2 - true
BITE rooza buddy_23 31337 2 f true
BITE rooza buddy_23 31337 2 t false
BITE rooza buddy_23 31337 2 f,f true
BITE rooza buddy_23 31337 2 t,f false
BITE rooza buddy_23 31337 2 f,t false
BITE rooza buddy_23 31337 2 t,t false
BITE rooza buddy_23 31337 2 f,f,f true
BITE rooza buddy_23 31337 2 t,f,f true
BITE rooza buddy_23 31337 2 f,t,f true
BITE rooza buddy_23 31337 2 t,t,f false
BITE rooza buddy_23 31337 2 f,f,t false
BITE rooza buddy_23 31337 2 t,f,t false
BITE rooza buddy_23 31337 2 f,t,t false
BITE rooza buddy_23 31337 2 t,t,t false
BITE rooza buddy_23 31337 3 - false
BITE rooza buddy_23 31337 3 f true
BITE rooza buddy_23 31337 3 t false
BITE rooza buddy_23 31337 3 f,f true
BITE rooza buddy_23 31337 3 t,f true
BITE rooza buddy_23 31337 3 f,t true
BITE rooza buddy_23 31337 3 t,t false
BITE rooza buddy_23 31337 3 f,f,f false
BITE rooza buddy_23 31337 3 t,f,f true
BITE rooza buddy_23 31337 3 f,t,f false
BITE rooza buddy_23 31337 3 t,t,f false
BITE rooza buddy_23 31337 3 f,f,t true
BITE rooza buddy_23 31337 3 t,f,t true
BITE rooza buddy_23 31337 3 f,t,t false
BITE rooza buddy_23 31337 3 t,t,t false
BITE rooza buddy_23 31337 4 - true
BITE rooza buddy_23 31337 4 f true
BITE rooza buddy_23 31337 4 t false
BITE rooza buddy_23 31337 4 f,f true
BITE rooza buddy_23 31337 4 t,f true
BITE rooza buddy_23 31337 4 f,t false
BITE rooza buddy_23 31337 4 t,t false
BITE rooza buddy_23 31337 4 f,f,f true
BITE rooza buddy_23 31337 4 t,f,f false
BITE rooza buddy_23 31337 4 f,t,f false
BITE rooza buddy_23 31337 4 t,t,f false
BITE rooza buddy_23 31337 4 f,f,t true
BITE rooza buddy_23 31337 4 t,f,t true
BITE rooza buddy_23 31337 4 f,t,t false
BITE rooza buddy_23 31337 4 t,t,t false
BITE rooza buddy_23 42 0 - false
BITE rooza buddy_23 42 0 f true
BITE rooza buddy_23 42 0 t false
BITE rooza buddy_23 42 0 f,f true
BITE rooza buddy_23 42 0 t,f false
BITE rooza buddy_23 42 0 f,t false
BITE rooza buddy_23 42 0 t,t false
BITE rooza buddy_23 42 0 f,f,f true
BITE rooza buddy_23 42 0 t,f,f false
BITE rooza buddy_23 42 0 f,t,f true
BITE rooza buddy_23 42 0 t,t,f true
BITE rooza buddy_23 42 0 f,f,t false
BITE rooza buddy_23 42 0 t,f,t false
BITE rooza buddy_23 42 0 f,t,t false
BITE rooza buddy_23 42 0 t,t,t true
BITE rooza buddy_23 42 1 - false
BITE rooza buddy_23 42 1 f true
BITE rooza buddy_23 42 1 t false
BITE rooza buddy_23 42 1 f,f true
BITE rooza buddy_23 42 1 t,f true
BITE rooza buddy_23 42 1 f,t true
BITE rooza buddy_23 42 1 t,t false
BITE rooza buddy_23 42 1 f,f,f true
BITE rooza buddy_23 42 1 t,f,f true
BITE rooza buddy_23 42 1 f,t,f true
BITE rooza buddy_23 42 1 t,t,f false
BITE rooza buddy_23 42 1 f,f,t true
BITE rooza buddy_23 42 1 t,f,t false
BITE rooza buddy_23 42 1 f,t,t false
BITE rooza buddy_23 42 1 t,t,t true
BITE rooza buddy_23 42 2 - true
BITE rooza buddy_23 42 2 f true
BITE rooza buddy_23 42 2 t false
BITE rooza buddy_23 42 2 f,f true
BITE rooza buddy_23 42 2 t,f false
BITE rooza buddy_23 42 2 f,t true
BITE rooza buddy_23 42 2 t,t false
BITE rooza buddy_23 42 2 f,f,f true
BITE rooza buddy_23 42 2 t,f,f true
BITE rooza buddy_23 42 2 f,t,f true
BITE rooza buddy_23 42 2 t,t,f false
BITE rooza buddy_23 42 2 f,f,t false
BITE rooza buddy_23 42 2 t,f,t false
BITE rooza buddy_23 42 2 f,t,t false
BITE rooza buddy_23 42 2 t,t,t false
BITE rooza buddy_23 42 3 - false
BITE rooza buddy_23 42 3 f false
BITE rooza buddy_23 42 3 t false
BITE rooza buddy_23 42 3 f,f true
BITE rooza buddy_23 42 3 t,f true
BITE rooza buddy_23 42 3 f,t true
BITE rooza buddy_23 42 3 t,t false
BITE rooza buddy_23 42 3 f,f,f false
BITE rooza buddy_23 42 3 t,f,f false
BITE rooza buddy_23 42 3 f,t,f false
BITE rooza buddy_23 42 3 t,t,f false
BITE rooza buddy_23 42 3 f,f,t true
BITE rooza buddy_23 42 3 t,f,t true
BITE rooza buddy_23 42 3 f,t,t true
BITE rooza buddy_23 42 3 t,t,t false
BITE rooza buddy_23 42 4 - true
BITE rooza buddy_23 42 4 f true
BITE rooza buddy_23 42 4 t false
BITE rooza buddy_23 42 4 f,f true
BITE rooza buddy_23 42 4 t,f true
BITE rooza buddy_23 42 4 f,t true
BITE rooza buddy_23 42 4 t,t false
BITE rooza buddy_23 42 4 f,f,f false
BITE rooza buddy_23 42 4 t,f,f true
BITE rooza buddy_23 42 4 f,t,f true
BITE rooza buddy_23 42 4 t,t,f false
BITE rooza buddy_23 42 4 f,f,t true
BITE rooza buddy_23 42 4 t,f,t true
BITE rooza buddy_23 42 4 f,t,t false
BITE rooza buddy_23 42 4 t,t,t false
BITE rooza buddy_23 1760000000123 0 - false
BITE rooza buddy_23 1760000000123 0 f true
BITE rooza buddy_23 1760000000123 0 t false
BITE rooza buddy_23 1760000000123 0 f,f true
BITE rooza buddy_23 1760000000123 0 t,f false
BITE rooza buddy_23 1760000000123 0 f,t false
BITE rooza buddy_23 1760000000123 0 t,t false
BITE rooza buddy_23 1760000000123 0 f,f,f true
BITE rooza buddy_23 1760000000123 0 t,f,f true
BITE rooza buddy_23 1760000000123 0 f,t,f true
BITE rooza buddy_23 1760000000123 0 t,t,f false
BITE rooza buddy_23 1760000000123 0 f,f,t false
BITE rooza buddy_23 1760000000123 0 t,f,t false
BITE rooza buddy_23 1760000000123 0 f,t,t false
BITE rooza buddy_23 1760000000123 0 t,t,t false
BITE rooza buddy_23 1760000000123 1 - false
BITE rooza buddy_23 1760000000123 1 f true
BITE rooza buddy_23 1760000000123 1 t false
BITE rooza buddy_23 1760000000123 1 f,f true
BITE rooza buddy_23 1760000000123 1 t,f false
BITE rooza buddy_23 1760000000123 1 f,t true
BITE rooza buddy_23 1760000000123 1 t,t false
BITE rooza buddy_23 1760000000123 1 f,f,f true
BITE rooza buddy_23 1760000000123 1 t,f,f true
BITE rooza buddy_23 1760000000123 1 f,t,f true
BITE rooza buddy_23 1760000000123 1 t,t,f false
BITE rooza buddy_23 1760000000123 1 f,f,t true
BITE rooza buddy_23 1760000000123 1 t,f,t false
BITE rooza buddy_23 1760000000123 1 f,t,t false
BITE rooza buddy_23 1760000000123 1 t,t,t false
BITE rooza buddy_23 1760000000123 2 - false
BITE rooza buddy_23 1760000000123 2 f true
BITE rooza buddy_23 1760000000123 2 t true
BITE rooza buddy_23 1760000000123 2 f,f true
BITE rooza buddy_23 1760000000123 2 t,f false
BITE rooza buddy_23 1760000000123 2 f,t true
BITE rooza buddy_23 1760000000123 2 t,t false
BITE rooza buddy_23 1760000000123 2 f,f,f true
BITE rooza buddy_23 1760000000123 2 t,f,f true
BITE rooza buddy_23 1760000000123 2 f,t,f true
BITE rooza buddy_23 1760000000123 2 t,t,f false
BITE rooza buddy_23 1760000000123 2 f,f,t true
BITE rooza buddy_23 1760000000123 2 t,f,t false
BITE rooza buddy_23 1760000000123 2 f,t,t false
BITE rooza buddy_23 1760000000123 2 t,t,t false
BITE rooza buddy_23 1760000000123 3 - true
BITE rooza buddy_23 1760000000123 3 f true
BITE rooza buddy_23 1760000000123 3 t false
BITE rooza buddy_23 1760000000123 3 f,f true
BITE rooza buddy_23 1760000000123 3 t,f true
BITE rooza buddy_23 1760000000123 3 f,t false
BITE rooza buddy_23 1760000000123 3 t,t false
BITE rooza buddy_23 1760000000123 3 f,f,f true
BITE rooza buddy_23 1760000000123 3 t,f,f false
BITE rooza buddy_23 1760000000123 3 f,t,f false
BITE rooza buddy_23 1760000000123 3 t,t,f false
BITE rooza buddy_23 1760000000123 3 f,f,t true
BITE rooza buddy_23 1760000000123 3 t,f,t true
BITE rooza buddy_23 1760000000123 3 f,t,t false
BITE rooza buddy_23 1760000000123 3 t,t,t false
BITE rooza buddy_23 1760000000123 4 - true
BITE rooza buddy_23 1760000000123 4 f false
BITE rooza buddy_23 1760000000123 4 t false
BITE rooza buddy_23 1760000000123 4 f,f true
BITE rooza buddy_23 1760000000123 4 t,f true
BITE rooza buddy_23 1760000000123 4 f,t true
BITE rooza buddy_23 1760000000123 4 t,t false
BITE rooza buddy_23 1760000000123 4 f,f,f true
BITE rooza buddy_23 1760000000123 4 t,f,f true
BITE rooza buddy_23 1760000000123 4 f,t,f false
BITE rooza buddy_23 1760000000123 4 t,t,f false
BITE rooza buddy_23 1760000000123 4 f,f,t true
BITE rooza buddy_23 1760000000123 4 t,f,t true
BITE rooza buddy_23 1760000000123 4 f,t,t false
BITE rooza buddy_23 1760000000123 4 t,t,t false
BITE unicorn_32 ace_23 31337 0 - true
BITE unicorn_32 ace_23 31337 0 f false
BITE unicorn_32 ace_23 31337 0 t false
BITE unicorn_32 ace_23 31337 0 f,f true
BITE unicorn_32 ace_23 31337 0 t,f false
BITE unicorn_32 ace_23 31337 0 f,t true
BITE unicorn_32 ace_23 31337 0 t,t false
BITE unicorn_32 ace_23 31337 0 f,f,f false
BITE unicorn_32 ace_23 31337 0 t,f,f true
BITE unicorn_32 ace_23 31337 0 f,t,f true
BITE unicorn_32 ace_23 31337 0 t,t,f false
BITE unicorn_32 ace_23 31337 0 f,f,t false
BITE unicorn_32 ace_23 31337 0 t,f,t false
BITE unicorn_32 ace_23 31337 0 f,t,t false
BITE unicorn_32 ace_23 31337 0 t,t,t false
BITE unicorn_32 ace_23 31337 1 - false
BITE unicorn_32 ace_23 31337 1 f true
BITE unicorn_32 ace_23 31337 1 t false
BITE unicorn_32 ace_23 31337 1 f,f true
BITE unicorn_32 ace_23 31337 1 t,f false
BITE unicorn_32 ace_23 31337 1 f,t true
BITE unicorn_32 ace_23 31337 1 t,t true
BITE unicorn_32 ace_23 31337 1 f,f,f true
BITE unicorn_32 ace_23 31337 1 t,f,f true
BITE unicorn_32 ace_23 31337 1 f,t,f true
BITE unicorn_32 ace_23 31337 1 t,t,f false
BITE unicorn_32 ace_23 31337 1 f,f,t true
BITE unicorn_32 ace_23 31337 1 t,f,t false
BITE unicorn_32 ace_23 31337 1 f,t,t false
BITE unicorn_32 ace_23 31337 1 t,t,t true
BITE unicorn_32 ace_23 31337 2 - true
BITE unicorn_32 ace_23 31337 2 f true
BITE unicorn_32 ace_23 31337 2 t false
BITE unicorn_32 ace_23 31337 2 f,f true
BITE unicorn_32 ace_23 31337 2 t,f false
BITE unicorn_32 ace_23 31337 2 f,t false
BITE unicorn_32 ace_23 31337 2 t,t false
BITE unicorn_32 ace_23 31337 2 f,f,f true
BITE unicorn_32 ace_23 31337 2 t,f,f true
BITE unicorn_32 ace_23 31337 2 f,t,f true
BITE unicorn_32 ace_23 31337 2 t,t,f false
BITE unicorn_32 ace_23 31337 2 f,f,t false
BITE unicorn_32 ace_23 31337 2 t,f,t false
BITE unicorn_32 ace_23 31337 2 f,t,t false
BITE unicorn_32 ace_23 31337 2 t,t,t false
BITE unicorn_32 ace_23 31337 3 - false
BITE unicorn_32 ace_23 31337 3 f false
BITE unicorn_32 ace_23 31337 3 t false
BITE unicorn_32 ace_23 31337 3 f,f true
BITE unicorn_32 ace_23 31337 3 t,f true
BITE unicorn_32 ace_23 31337 3 f,t true
BITE unicorn_32 ace_23 31337 3 t,t false
BITE unicorn_32 ace_23 31337 3 f,f,f false
BITE unicorn_32 ace_23 31337 3 t,f,f true
BITE unicorn_32 ace_23 31337 3 f,t,f false
BITE unicorn_32 ace_23 31337 3 t,t,f false
BITE unicorn_32 ace_23 31337 3 f,f,t true
BITE unicorn_32 ace_23 31337 3 t,f,t true
BITE unicorn_32 ace_23 31337 3 f,t,t false
BITE unicorn_32 ace_23 31337 3 t,t,t false
BITE unicorn_32 ace_23 31337 4 - true
BITE unicorn_32 ace_23 31337 4 f true
BITE unicorn_32 ace_23 31337 4 t false
BITE unicorn_32 ace_23 31337 4 f,f true
BITE unicorn_32 ace_23 31337 4 t,f true
BITE unicorn_32 ace_23 31337 4 f,t false
BITE unicorn_32 ace_23 31337 4 t,t false
BITE unicorn_32 ace_23 31337 4 f,f,f true
BITE unicorn_32 ace_23 31337 4 t,f,f false
BITE unicorn_32 ace_23 31337 4 f,t,f false
BITE unicorn_32 ace_23 31337 4 t,t,f false
BITE unicorn_32 ace_23 31337 4 f,f,t true
BITE unicorn_32 ace_23 31337 4 t,f,t true
BITE unicorn_32 ace_23 31337 4 f,t,t false
BITE unicorn_32 ace_23 31337 4 t,t,t false
BITE unicorn_32 ace_23 42 0 - false
BITE unicorn_32 ace_23 42 0 f true
BITE unicorn_32 ace_23 42 0 t false
BITE unicorn_32 ace_23 42 0 f,f true
BITE unicorn_32 ace_23 42 0 t,f false
BITE unicorn_32 ace_23 42 0 f,t false
BITE unicorn_32 ace_23 42 0 t,t false
BITE unicorn_32 ace_23 42 0 f,f,f true
BITE unicorn_32 ace_23 42 0 t,f,f false
BITE unicorn_32 ace_23 42 0 f,t,f true
BITE unicorn_32 ace_23 42 0 t,t,f false
BITE unicorn_32 ace_23 42 0 f,f,t false
BITE unicorn_32 ace_23 42 0 t,f,t false
BITE unicorn_32 ace_23 42 0 f,t,t false
BITE unicorn_32 ace_23 42 0 t,t,t true
BITE unicorn_32 ace_23 42 1 - false
BITE unicorn_32 ace_23 42 1 f true
BITE unicorn_32 ace_23 42 1 t false
BITE unicorn_32 ace_23 42 1 f,f true
BITE unicorn_32 ace_23 42 1 t,f true
BITE unicorn_32 ace_23 42 1 f,t true
BITE unicorn_32 ace_23 42 1 t,t false
BITE unicorn_32 ace_23 42 1 f,f,f true
BITE unicorn_32 ace_23 42 1 t,f,f true
BITE unicorn_32 ace_23 42 1 f,t,f true
BITE unicorn_32 ace_23 42 1 t,t,f false
BITE unicorn_32 ace_23 42 1 f,f,t true
BITE unicorn_32 ace_23 42 1 t,f,t false
BITE unicorn_32 ace_23 42 1 f,t,t false
BITE unicorn_32 ace_23 42 1 t,t,t true
BITE unicorn_32 ace_23 42 2 - true
BITE unicorn_32 ace_23 42 2 f true
BITE unicorn_32 ace_23 42 2 t false
BITE unicorn_32 ace_23 42 2 f,f true
BITE unicorn_32 ace_23 42 2 t,f false
BITE unicorn_32 ace_23 42 2 f,t true
BITE unicorn_32 ace_23 42 2 t,t false
BITE unicorn_32 ace_23 42 2 f,f,f true
BITE unicorn_32 ace_23 42 2 t,f,f true
BITE unicorn_32 ace_23 42 2 f,t,f true
BITE unicorn_32 ace_23 42 2 t,t,f false
BITE unicorn_32 ace_23 42 2 f,f,t false
BITE unicorn_32 ace_23 42 2 t,f,t false
BITE unicorn_32 ace_23 42 2 f,t,t false
BITE unicorn_32 ace_23 42 2 t,t,t false
BITE unicorn_32 ace_23 42 3 - false
BITE unicorn_32 ace_23 42 3 f false
BITE unicorn_32 ace_23 42 3 t false
BITE unicorn_32 ace_23 42 3 f,f true
BITE unicorn_32 ace_23 42 3 t,f true
BITE unicorn_32 ace_23 42 3 f,t true
BITE unicorn_32 ace_23 42 3 t,t false
BITE unicorn_32 ace_23 42 3 f,f,f false
BITE unicorn_32 ace_23 42 3 t,f,f false
BITE unicorn_32 ace_23 42 3 f,t,f false
BITE unicorn_32 ace_23 42 3 t,t,f false
BITE unicorn_32 ace_23 42 3 f,f,t true
BITE unicorn_32 ace_23 42 3 t,f,t true
BITE unicorn_32 ace_23 42 3 f,t,t true
BITE unicorn_32 ace_23 42 3 t,t,t false
BITE unicorn_32 ace_23 42 4 - true
BITE unicorn_32 ace_23 42 4 f true
BITE unicorn_32 ace_23 42 4 t false
BITE unicorn_32 ace_23 42 4 f,f true
BITE unicorn_32 ace_23 42 4 t,f true
BITE unicorn_32 ace_23 42 4 f,t true
BITE unicorn_32 ace_23 42 4 t,t false
BITE unicorn_32 ace_23 42 4 f,f,f false
BITE unicorn_32 ace_23 42 4 t,f,f true
BITE unicorn_32 ace_23 42 4 f,t,f false
BITE unicorn_32 ace_23 42 4 t,t,f false
BITE unicorn_32 ace_23 42 4 f,f,t true
BITE unicorn_32 ace_23 42 4 t,f,t true
BITE unicorn_32 ace_23 42 4 f,t,t false
BITE unicorn_32 ace_23 42 4 t,t,t false
BITE unicorn_32 ace_23 1760000000123 0 - false
BITE unicorn_32 ace_23 1760000000123 0 f true
BITE unicorn_32 ace_23 1760000000123 0 t false
BITE unicorn_32 ace_23 1760000000123 0 f,f true
BITE unicorn_32 ace_23 1760000000123 0 t,f false
BITE unicorn_32 ace_23 1760000000123 0 f,t false
BITE unicorn_32 ace_23 1760000000123 0 t,t false
BITE unicorn_32 ace_23 1760000000123 0 f,f,f true
BITE unicorn_32 ace_23 1760000000123 0 t,f,f true
BITE unicorn_32 ace_23 1760000000123 0 f,t,f true
BITE unicorn_32 ace_23 1760000000123 0 t,t,f false
BITE unicorn_32 ace_23 1760000000123 0 f,f,t false
BITE unicorn_32 ace_23 1760000000123 0 t,f,t false
BITE unicorn_32 ace_23 1760000000123 0 f,t,t false
BITE unicorn_32 ace_23 1760000000123 0 t,t,t false
BITE unicorn_32 ace_23 1760000000123 1 - false
BITE unicorn_32 ace_23 1760000000123 1 f true
BITE unicorn_32 ace_23 1760000000123 1 t false
BITE unicorn_32 ace_23 1760000000123 1 f,f true
BITE unicorn_32 ace_23 1760000000123 1 t,f false
BITE unicorn_32 ace_23 1760000000123 1 f,t true
BITE unicorn_32 ace_23 1760000000123 1 t,t false
BITE unicorn_32 ace_23 1760000000123 1 f,f,f true
BITE unicorn_32 ace_23 1760000000123 1 t,f,f true
BITE unicorn_32 ace_23 1760000000123 1 f,t,f true
BITE unicorn_32 ace_23 1760000000123 1 t,t,f false
BITE unicorn_32 ace_23 1760000000123 1 f,f,t true
BITE unicorn_32 ace_23 1760000000123 1 t,f,t false
BITE unicorn_32 ace_23 1760000000123 1 f,t,t false
BITE unicorn_32 ace_23 1760000000123 1 t,t,t false
BITE unicorn_32 ace_23 1760000000123 2 - false
BITE unicorn_32 ace_23 1760000000123 2 f true
BITE unicorn_32 ace_23 1760000000123 2 t true
BITE unicorn_32 ace_23 1760000000123 2 f,f true
BITE unicorn_32 ace_23 1760000000123 2 t,f false
BITE unicorn_32 ace_23 1760000000123 2 f,t true
BITE unicorn_32 ace_23 1760000000123 2 t,t false
BITE unicorn_32 ace_23 1760000000123 2 f,f,f true
BITE unicorn_32 ace_23 1760000000123 2 t,f,f true
BITE unicorn_32 ace_23 1760000000123 2 f,t,f true
BITE unicorn_32 ace_23 1760000000123 2 t,t,f false
BITE unicorn_32 ace_23 1760000000123 2 f,f,t true
BITE unicorn_32 ace_23 1760000000123 2 t,f,t false
BITE unicorn_32 ace_23 1760000000123 2 f,t,t false
BITE unicorn_32 ace_23 1760000000123 2 t,t,t false
BITE unicorn_32 ace_23 1760000000123 3 - true
BITE unicorn_32 ace_23 1760000000123 3 f true
BITE unicorn_32 ace_23 1760000000123 3 t false
BITE unicorn_32 ace_23 1760000000123 3 f,f true
BITE unicorn_32 ace_23 1760000000123 3 t,f true
BITE unicorn_32 ace_23 1760000000123 3 f,t false
BITE unicorn_32 ace_23 1760000000123 3 t,t false
BITE unicorn_32 ace_23 1760000000123 3 f,f,f true
BITE unicorn_32 ace_23 1760000000123 3 t,f,f false
BITE unicorn_32 ace_23 1760000000123 3 f,t,f false
BITE unicorn_32 ace_23 1760000000123 3 t,t,f false
BITE unicorn_32 ace_23 1760000000123 3 f,f,t true
BITE unicorn_32 ace_23 1760000000123 3 t,f,t true
BITE unicorn_32 ace_23 1760000000123 3 f,t,t false
BITE unicorn_32 ace_23 1760000000123 3 t,t,t false
BITE unicorn_32 ace_23 1760000000123 4 - true
BITE unicorn_32 ace_23 1760000000123 4 f false
BITE unicorn_32 ace_23 1760000000123 4 t false
BITE unicorn_32 ace_23 1760000000123 4 f,f true
BITE unicorn_32 ace_23 1760000000123 4 t,f true
BITE unicorn_32 ace_23 1760000000123 4 f,t true
BITE unicorn_32 ace_23 1760000000123 4 t,t false
BITE unicorn_32 ace_23 1760000000123 4 f,f,f false
BITE unicorn_32 ace_23 1760000000123 4 t,f,f true
BITE unicorn_32 ace_23 1760000000123 4 f,t,f false
BITE unicorn_32 ace_23 1760000000123 4 t,t,f false
BITE unicorn_32 ace_23 1760000000123 4 f,f,t true
BITE unicorn_32 ace_23 1760000000123 4 t,f,t true
BITE unicorn_32 ace_23 1760000000123 4 f,t,t false
BITE unicorn_32 ace_23 1760000000123 4 t,t,t false
"""

    static let historyData = """
HIST t 1262
HIST t,f 40359
HIST t,f,t 1252360
HIST f,t,t 1257940
HIST t,t,f 1252180
HIST t,f,f 1252366
HIST f,f,t 1258126
"""

    static let baseData = """
BASE bob INSIDE JUMPER 0x4294cccd
BASE bob MID_RANGE JUMPER 0x42833333
BASE bob THREE_POINT JUMPER 0x4265999a
BASE bob INSIDE LAYUP 0x42a0cccd
BASE bob MID_RANGE LAYUP 0x42a0cccd
BASE bob THREE_POINT LAYUP 0x42a0cccd
BASE bob INSIDE DUNK 0x42a53333
BASE bob MID_RANGE DUNK 0x42a53333
BASE bob THREE_POINT DUNK 0x42a53333
BASE woman_dark INSIDE JUMPER 0x42a4a3d7
BASE woman_dark MID_RANGE JUMPER 0x429a3334
BASE woman_dark THREE_POINT JUMPER 0x428c47ae
BASE woman_dark INSIDE LAYUP 0x42ad0a3e
BASE woman_dark MID_RANGE LAYUP 0x42ad0a3e
BASE woman_dark THREE_POINT LAYUP 0x42ad0a3e
BASE woman_dark INSIDE DUNK 0x42b451ec
BASE woman_dark MID_RANGE DUNK 0x42b451ec
BASE woman_dark THREE_POINT DUNK 0x42b451ec
BASE rooza INSIDE JUMPER 0x42a2e148
BASE rooza MID_RANGE JUMPER 0x429770a4
BASE rooza THREE_POINT JUMPER 0x42856b85
BASE rooza INSIDE LAYUP 0x42abae14
BASE rooza MID_RANGE LAYUP 0x42abae14
BASE rooza THREE_POINT LAYUP 0x42abae14
BASE rooza INSIDE DUNK 0x42b7ae14
BASE rooza MID_RANGE DUNK 0x42b7ae14
BASE rooza THREE_POINT DUNK 0x42b7ae14
BASE nova INSIDE JUMPER 0x42abae14
BASE nova MID_RANGE JUMPER 0x42a18f5c
BASE nova THREE_POINT JUMPER 0x428e3d71
BASE nova INSIDE LAYUP 0x42b27ae1
BASE nova MID_RANGE LAYUP 0x42b27ae1
BASE nova THREE_POINT LAYUP 0x42b27ae1
BASE nova INSIDE DUNK 0x42bd47ae
BASE nova MID_RANGE DUNK 0x42bd47ae
BASE nova THREE_POINT DUNK 0x42bd47ae
BASE unicorn_32 INSIDE JUMPER 0x42b0f5c2
BASE unicorn_32 MID_RANGE JUMPER 0x428e3d70
BASE unicorn_32 THREE_POINT JUMPER 0x4261ae14
BASE unicorn_32 INSIDE LAYUP 0x42b68f5c
BASE unicorn_32 MID_RANGE LAYUP 0x42b68f5c
BASE unicorn_32 THREE_POINT LAYUP 0x42b68f5c
BASE unicorn_32 INSIDE DUNK 0x42bc28f6
BASE unicorn_32 MID_RANGE DUNK 0x42bc28f6
BASE unicorn_32 THREE_POINT DUNK 0x42bc28f6
BASE coach_67 INSIDE JUMPER 0x42af3333
BASE coach_67 MID_RANGE JUMPER 0x42910000
BASE coach_67 THREE_POINT JUMPER 0x426d70a4
BASE coach_67 INSIDE LAYUP 0x42b53333
BASE coach_67 MID_RANGE LAYUP 0x42b53333
BASE coach_67 THREE_POINT LAYUP 0x42b53333
BASE coach_67 INSIDE DUNK 0x42b8cccd
BASE coach_67 MID_RANGE DUNK 0x42b8cccd
BASE coach_67 THREE_POINT DUNK 0x42b8cccd
BASE zephyr INSIDE JUMPER 0x42a9eb85
BASE zephyr MID_RANGE JUMPER 0x429b1eb8
BASE zephyr THREE_POINT JUMPER 0x428b4ccd
BASE zephyr INSIDE LAYUP 0x42b11eb8
BASE zephyr MID_RANGE LAYUP 0x42b11eb8
BASE zephyr THREE_POINT LAYUP 0x42b11eb8
BASE zephyr INSIDE DUNK 0x42bef5c2
BASE zephyr MID_RANGE DUNK 0x42bef5c2
BASE zephyr THREE_POINT DUNK 0x42bef5c2
BASE kyra INSIDE JUMPER 0x42abae14
BASE kyra MID_RANGE JUMPER 0x429b1eb8
BASE kyra THREE_POINT JUMPER 0x428470a4
BASE kyra INSIDE LAYUP 0x42b27ae1
BASE kyra MID_RANGE LAYUP 0x42b27ae1
BASE kyra THREE_POINT LAYUP 0x42b27ae1
BASE kyra INSIDE DUNK 0x42bef5c2
BASE kyra MID_RANGE DUNK 0x42bef5c2
BASE kyra THREE_POINT DUNK 0x42bef5c2
BASE kyra_original INSIDE JUMPER 0x42a828f6
BASE kyra_original MID_RANGE JUMPER 0x429a3334
BASE kyra_original THREE_POINT JUMPER 0x4289570a
BASE kyra_original INSIDE LAYUP 0x42afc290
BASE kyra_original MID_RANGE LAYUP 0x42afc290
BASE kyra_original THREE_POINT LAYUP 0x42afc290
BASE kyra_original INSIDE DUNK 0x42bef5c2
BASE kyra_original MID_RANGE DUNK 0x42bef5c2
BASE kyra_original THREE_POINT DUNK 0x42bef5c2
BASE flare INSIDE JUMPER 0x42ad70a4
BASE flare MID_RANGE JUMPER 0x429770a4
BASE flare THREE_POINT JUMPER 0x42866666
BASE flare INSIDE LAYUP 0x42b3d70a
BASE flare MID_RANGE LAYUP 0x42b3d70a
BASE flare THREE_POINT LAYUP 0x42b3d70a
BASE flare INSIDE DUNK 0x42c0a3d7
BASE flare MID_RANGE DUNK 0x42c0a3d7
BASE flare THREE_POINT DUNK 0x42c0a3d7
BASE ace_23 INSIDE JUMPER 0x42aacccd
BASE ace_23 MID_RANGE JUMPER 0x429b1eb8
BASE ace_23 THREE_POINT JUMPER 0x428e3d71
BASE ace_23 INSIDE LAYUP 0x42b1cccd
BASE ace_23 MID_RANGE LAYUP 0x42b1cccd
BASE ace_23 THREE_POINT LAYUP 0x42b1cccd
BASE ace_23 INSIDE DUNK 0x42b9eb85
BASE ace_23 MID_RANGE DUNK 0x42b9eb85
BASE ace_23 THREE_POINT DUNK 0x42b9eb85
BASE buddy_23 INSIDE JUMPER 0x42a2e148
BASE buddy_23 MID_RANGE JUMPER 0x4294ae14
BASE buddy_23 THREE_POINT JUMPER 0x4280851f
BASE buddy_23 INSIDE LAYUP 0x42abae14
BASE buddy_23 MID_RANGE LAYUP 0x42abae14
BASE buddy_23 THREE_POINT LAYUP 0x42abae14
BASE buddy_23 INSIDE DUNK 0x42ad999a
BASE buddy_23 MID_RANGE DUNK 0x42ad999a
BASE buddy_23 THREE_POINT DUNK 0x42ad999a
"""

    static let momentumData = """
MOM 0 0x3f547ae1
MOM 1 0x3f547ae1
MOM 299 0x3f547ae1
MOM 300 0x3f547ae1
MOM 301 0x3f53d0e5
MOM 460 0x3ed47ae1
MOM 619 0x3b29fc12
MOM 620 0x0
MOM 621 0x0
MOM 5000 0x0
MOM unset 0x0
"""
}
