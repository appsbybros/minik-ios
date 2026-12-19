# Number Bridge and Shape Bridge iOS port — 2026-12-19

**Source only. Nothing here has been compiled, run in a Simulator or on a device: there is no Swift compiler on the Windows machine it was written on. The XCTests were written but not run.** The games are not on the menu yet: the hub wiring below is still to do.

Number Bridge ("גשר המספרים של מיניק") and Shape Bridge ("גשר הצורות של מיניק") are Minik Plus games built on the Letter Bridge: the same scenery, bricks, star pill, levels and video, without the pictures and arrows. The bridge shows a sequence of numbers or a pattern of shapes with bricks missing; the child drags the missing ones from the tray. Number Bridge has 8 levels (counting on, missing numbers at the start, middle and end, bigger numbers, counting by 2, 5 and 10, counting down, a mix); Shape Bridge has 5 (AB, longer AB, AAB/ABB, ABC, one colour so only the shape tells them apart).

Android reference: Minik Plus `C:\projects\Minik` at `f322517` (version 1.25.0). Commits ported: `ff0c637` (the games, with the Letter Bridge's geometry, painter and rules changes), `48c6891`, `4b834e9` (short praise, the video only for a full pill, numbers in the learned language; also applied to the Letter Bridge), the bridges' parts of the voice rounds (`fc2ac27`, `d626b07`), `a9a3f88` (progress per learned language, for these games) and `30570a4` (no "new record saved" message; a hub matter on iOS, see below). Branch `port/plus-catch-seq`, from `port/plus-catch`.

## File map

| Android (`app/src/main/...`) | iOS |
| --- | --- |
| `java/.../numberbridge/SequenceBridgeRules.kt` (SequenceKind, SequenceRound, the levels, distractors, gaps, hint) | `Sources/SequenceBridge/SequenceBridgeRules.swift` |
| `java/.../fragments/SequenceBridgeFragment.kt` | `Sources/SequenceBridge/SequenceBridgeGame.swift` (the game), `SequenceBridgeView.swift` (the screen), `SequenceBridgeStorage.swift` (progress and recent bridges), `SequenceBridgeProgressReporting.swift` (scoreCorrect, scoreWrong, incDailyOutcome, and Learning Progress's `bridgeAnswer`) |
| `java/.../menu/PlusMenuLook.kt` (the cards' art) | `Sources/SequenceBridge/SequenceBridgeCardArt.swift` (also `SequenceBridgeSpeechTexts`, every spoken text) |
| `java/.../letterbridge/BridgeGeometry.kt`, `BridgeScene.kt`, `LetterBridgeRules.kt` (ff0c637: `showPictures`, shape bricks, `maxLevel` and `goodMaxWrong`) | the same Letter Bridge files (see the Letter Bridge handoff's 2026-12-19 section) |
| `java/.../catchgame/GameSpeech.kt` (InstructionMemory, AfterSpeech), `BridgeCelebration` | `Sources/LetterBridge/LetterBridgeSpeechTiming.swift`, `LetterBridgeRules.swift` (`LetterBridgeCelebration`) |
| `res/values*/number_bridge_strings.xml` | `Resources/Localization/All` and `EnglishOnly/Localizable.xcstrings` (10 new keys, `sequenceBridge.*`) |
| `test/.../numberbridge/SequenceBridgeRulesTest.kt` | `Tests/ProductConfigurationTests/SequenceBridgeRulesTests.swift` (with `SequenceBridgeHubTests`) |
| (none) | `Sources/SequenceBridge/SequenceBridgeQAScene.swift` (QA scenes) |

Shared files changed: only the Letter Bridge's own files (`Sources/LetterBridge/*`) and the two catalogs (new one-line entries after "Tie game!"). Nothing in `RootView.swift`, `ChildProfileStore.swift`, `MinikActivityHubView.swift`, `ActivityCatalog.swift`, `ProductConfiguration.swift`, `LanguageShellViews.swift`, `project.yml` or `tools/hebrew-speech/`.

## What the hub must do

1. **Flags.** Android `GAME_NUMBER_BRIDGE` and `GAME_SHAPE_BRIDGE`: on in all four Plus flavours (Minik Plus, Minik Plus English, and the not-yet-released First Grade Prep pair). On iOS: on in Minik Plus and Minik Plus English, off elsewhere (like `showsLetterBridge`).
2. **Activity kinds.** `LanguageActivityKind.numberBridge` (`"numberBridge"`) and `.shapeBridge` (`"shapeBridge"`), so `recordLanguageAttempt` builds `language.numberBridge` / `language.shapeBridge`, the ids `SequenceBridgeProgressReporting.activityID(for:)` expects (`SequenceBridgeKind.activityName`). Add both to `productionKinds`, to the `rewarded` set in `RewardCoverageTests`, to `LanguageProductionParityTests` and `docs/language-production-parity-lock.tsv`. Titles (one line, as Progress & Statistics shows them): `sequenceBridge.numbers.title` and `sequenceBridge.shapes.title`.
3. **Menu cards.** Android puts them in the **Math** section, in this order: Catch the Numbers, **Number Bridge**, **Shape Bridge**, Big Small Equal, Toy Store, Catch the Shapes (`PlusMenu.MATH`; "the Shape Bridge right after the Number Bridge"). They are not in the Games section.
   - Number Bridge: blue card (`bg_menu_card_blue`), art `SequenceBridgeCardArt(kind: .numbers)` (bricks 1, 2, 3, left to right in both languages), label `sequenceBridge.numbers.menu` ("Number\nBridge" / "גשר\nהמספרים").
   - Shape Bridge: mint card (`bg_menu_card_mint`), art `SequenceBridgeCardArt(kind: .shapes)` (red triangle, blue circle, red triangle), label `sequenceBridge.shapes.menu`.
   - Same aspect as the Letter Bridge card (`LetterBridgeCardArt.aspectRatio`). VoiceOver label: the title.
4. **Launch.** Android: `PlusAccessGate.allowActivity` first (nothing once the free week is over without a purchase), then the `gameIsShown` guard (a second tap does nothing). Full screen: `SequenceBridgeView(kind: .numbers or .shapes, language: fixedLearnedLanguage ?? selectedLanguage, onAttempt: { ... }, onExit: returnToHub)`. The view saves the child's place itself (`SequenceBridgeUserDefaultsStore`, per learned language).
5. **Per-child keys.** Add `SequenceBridgeStoredKeys.learnerKeys` (8 string keys: `minik.number-bridge.progress.v1.<he|en>`, `minik.number-bridge.recent.v1.<he|en>`, `minik.shape-bridge.progress.v1.<he|en>`, `minik.shape-bridge.recent.v1.<he|en>`) to `ChildProfileStoredKey.learnerKeys(for:)` for Minik Plus and Minik Plus English. Then add to `SequenceBridgeHubTests` the superset check `LetterBridgeHubTests` has.
6. **Attempts.** In `onAttempt`: `if let data = SequenceBridgeProgressReporting.attemptData(for: attempt) { recordLanguageAttempt(data, activity: attempt.kind == .numbers ? .numberBridge : .shapeBridge) }`. Every brick dropped on an empty gap is an attempt (family `.pairs`, skills `language.numberSequence` / `language.shapePattern`, items `numberBridge.<he|en>.<missing number>` / `shapeBridge.<he|en>.<pattern>`). A brick let go elsewhere, or a tapped number brick, is not.
7. **Rewards.** In the dispatcher's `rewardHandler`: `if let rewardEvent = SequenceBridgeRewardMapper.rewardEvent(for: event) { _ = try rewardService.process(rewardEvent, policy: .androidSequenceBridgeReference) }` (+1 point and the streak for a right brick; 0 and the streak ends for a wrong one, as the Letter Bridge).
8. **Records and practice time.** As the Letter Bridge: practice time while open; the records check when it closes. Android `30570a4`: the general "Great job! A new record was saved." message is no longer shown or said by any of these games (the score and streak messages and the records table stay). If `submitLanguageRewardRecordCandidate` shows that generic message for the Letter Bridge, drop it for all three bridges.
9. **Learning Progress (Android `03112d5`, not wired on iOS).** `SequenceBridgeProgressReporting.learningAnswer(for:)` returns Android's `LearningAnswers.bridgeAnswer` triple for a drop: `NUMBER_BRIDGE` with `NUMBER_ORDER` (items `1-10`, `11-20`, `21+`, `down`) or `SKIP_COUNT` (items `2`, `5`, `10`), or `SHAPE_BRIDGE` with `PATTERNS` (items `AB`, `AAB`, `ABB`, `ABC`). Area Math (numbers also English for a child who learns English in a Hebrew app, `mathAreas`). Only `attempt.isFirstTry` is the independent answer (Android `firstTry = wrongOnSlot[slot] == 0`); `helped = false`; `level = attempt.level`.
10. **Encouragement.** The games read `\.languageEncouragementEnabled` (as the Letter Bridge); the hub must set it on the destination as it does for the other games.
11. **QA hook.** In `RootView`, next to the Letter Bridge's: `if let scene = SequenceBridgeQAScene.current { SequenceBridgeQAScreen(scene: scene, configuration: configuration) }`.
12. **Analytics: not ported** (iOS has none). Android sends `minik_practice_selected` / `minik_practice_opened` with `NUMBER_BRIDGE` / `SHAPE_BRIDGE`.

## Deliberate differences from Android

- **Speaker button, level-up confetti, text size cap 1.3, QA `.he`/`.en` setting the interface language**: as the Letter Bridge's iOS port.
- **The narrow-phone limit** is taken from the board's width in points (under 340: 5 bricks on the bridge at most), as Android's dp.

## Android bugs fixed on iOS

1. **A pulse during a pulse grew the brick.** Android's `pulse` scaled from the size the brick had at that moment, so tapping a brick (or the hint) while it pulsed left it bigger. On iOS a given brick always pulses around 1 and a placed brick around its size on the bridge (`pulseGiven`, `pulsePlaced`).
2. **A brick caught on its way back** and **old timers on a new bridge**: as the Letter Bridge's iOS port (`beginDrag`, `cancelBridgeTasks`).

## Speech, sounds and timing (as Android)

- **The instruction** (interface language), 0.45 s after a bridge appears, only at the start, on a new level and when the number of missing bricks changes (one/many); the speaker button says it any time.
- **Numbers** are said in the **learned** language (Android `4b834e9` GameVoice): tapping a number brick in the tray (it moved less than 8 points) or on the bridge, a right number brick placed (not the last one), and the hint. Shapes are never named.
- **Wrong brick**: back to the tray in 260 ms, the wobble, then the hint: the bricks leading to the gap pulse one by one (1.12 over 130 ms and back over 150 ms), every 520 ms (728 ms from the second wrong brick on that gap), and the numbers are said ("4, 5, 6", at rate 0.6 when slow); then the gap lights for 600 ms.
- **Finished bridge**: the glow and claps at 290 ms. The bridge that fills the pill (the third star, or a full pill at the top level): "Well done! You helped Minik finish the bridge!" at 0.5 s, then the video (4.5 s at the latest); without encouragement messages, the video after 0.9 s. Any other bridge: a short praise ("Great job!", "Awesome!", "Success!", never the same twice in a row) at 0.5 s, then the next bridge 1.7 s after the bridge was finished at the earliest and 4 s at the latest; without encouragement messages nothing is said.
- **Good bridge**: no wrong brick when one brick was missing, at most one otherwise. A hard bridge: as many wrong drops as tray bricks.

### Every Hebrew text that is spoken

`SequenceBridgeSpeechTexts.hebrewTexts()` lists them; the full table with Android's phone-voice spellings and the owner's decisions is `C:\Users\User\AppData\Local\Temp\claude\s\522490794709\scratchpad\ios-plus\plus-catch\bridges-hebrew-texts.tsv` (109 rows).

1. `איזה מספר חסר? גררו אותו למקום שלו בגשר` — **not recorded**
2. `אילו מספרים חסרים? גררו אותם למקום שלהם בגשר` — **not recorded**
3. `איזו צורה חסרה? גררו אותה כדי להשלים את הסדרה בגשר` — **not recorded**
4. `אילו צורות חסרות? גררו אותן כדי להשלים את הסדרה בגשר` — **not recorded** (חסרות = cha-se-ROT)
5. `כל הכבוד`, `מעולה`, `הצלחה!` (short praises) and `כל הכבוד! עזרתם למיניק להשלים את הגשר!` — recorded.
6. The numbers `0` … `100`, alone and in the hint ("4, 5, 6" finds each number's clip) — **not recorded in Minik Plus** (Math Plus has them: `texts-mathplus.tsv` "number" rows).

Until they are recorded the device's Hebrew voice says them. For the recordings: final בגשר is ba-GE-sher (Android's phone voice gets `בַּגֶּשֶׁר.`; the Letter Bridge override points only the ב, `בַּגשר`), and גררו is Hila's approved "gre-RU" with both R's, `{ɡʁʁe.ˈʁu|גררו}` as in the Letter Bridge override (the owner rejected Android's gir-RU on iOS, 2026-12-16). `למקום שלו` / `למקום שלהם` is la-ma-KOM (`לַמָּקוֹם`, as the Letter Bridge's): a noun with a possessive של is definite (המקום שלו).

## Strings

New keys (values from Android `number_bridge_strings.xml`, `%1$s` → `%@`, `\n` → a line break), in both catalogs (EnglishOnly without `he`): `sequenceBridge.numbers.title`, `.numbers.menu`, `.numbers.instructionOne`, `.numbers.instructionMany`, `sequenceBridge.numbers.brick %@`, `sequenceBridge.shapes.title`, `.shapes.menu`, `.shapes.instructionOne`, `.shapes.instructionMany`, `sequenceBridge.shapes.brick`. Reused: `Great job!`, `Awesome!`, `Success!`, `Well done! You helped Minik finish the bridge!`, `Hear the instructions`, `%lld of 3 stars to the next level`, `Skip`, `Close`, the level-up keys. `Scripts/validate-localization-catalog.ps1` passes.

## QA scenes

Launch with `-MinikScreenshotScene minikqa.numberbridge.<state>[.he|.en][.l1 … .l8]` or `minikqa.shapebridge.<state>[.he|.en][.l1 … .l5]`.

| State | Shows |
| --- | --- |
| `start` | A new bridge with nothing placed. |
| `hover` | The first gap's brick held over it, the gap lit. |
| `placed` | One brick in its gap. |
| `done` | The finished bridge with the glow and the second star (a short praise comes next). |
| `donefull` | The bridge that fills the pill (third star), before the video. |
| `video` | Minik crossing, stopped at 2 s, with Skip. |
| `levelup` | The level-up message over the next bridge. |

Fixed seed 20261212; nothing is saved or spoken. Examples: `minikqa.numberbridge.start.he`, `minikqa.numberbridge.hover.en.l4`, `minikqa.numberbridge.placed.he.l8`, `minikqa.shapebridge.start.he.l5`, `minikqa.shapebridge.done.en.l3`, `minikqa.shapebridge.donefull.he`, `minikqa.numberbridge.levelup.en.l2`. Check on real pixels with app-qa and ui-rules: numbers centred on their ink on the bricks ("100" shrinks to fit), the shapes centred, the title and instruction wrapping in Hebrew and English, a narrow phone (5 cells).

## Not done

- **Not compiled, not run, no screenshots.** Places most likely to fail: `LetterBridgeAfterSpeech`'s `@MainActor` closure types and the `schedule` closure in `celebrate`; `onChange(of: geometry.size.width)` inside `GeometryReader`; `String.LocalizationValue(game.titleKey)`; the `Character(UnicodeScalar(UInt8(...)))` in `pattern(of:)`; the shape `Path` curves in `LetterBridgePainter.shapePath`.
- **The hub wiring** above, and the **recordings** (4 instructions, numbers 0–100) with the owner's listening check.
