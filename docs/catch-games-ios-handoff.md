# Flying-Minik games iOS port — 2026-12-19

Catch the Letters, Letter Forms (print and cursive for a child who learns Hebrew, UPPER and lower case for one who
learns English), Catch the Numbers and Catch the Shapes: one engine, four games, as Android Minik Plus 1.21–1.25.
Ported from Android `f322517`: `catchgame/*`, `CatchGameFragment.kt` and `fragment_catch_game.xml`. The Android commits
behind them are b2cfe35, 8f73d09, 2f90e15, 4d0a9ca, the Catch parts of 60be866, fc2ac27, d626b07, 4c7c1b2, b3349dc,
cfdbf2f, c7c35fc and 73c1a3a, plus 5dd4fbc (AfterSpeech's gap), 30570a4 and 1b37252. The device QA test 8417d31
became QA scenes and XCTests.

Branch `port/plus-catch-flying`. Nothing has been compiled here: there is no Xcode on this machine (see "Risky Swift
spots").

## File map

All files are in `Sources/CatchGame/`:

| File | What it holds | Android source |
|---|---|---|
| `CatchGameRules.swift` | Game kinds and modes, items and tasks, every level's task picking, look-alikes, `CatchProgress` (saved text, misses, recent targets), `CatchInstruction`, the focused round's rules (not wired), `CatchRandom` (SplitMix64) | CatchRules.kt |
| `CatchGeometry.swift` | The screen's places, the flyers' cells and their float (`CatchFlyerPath`) | CatchGeometry.kt |
| `CatchGameSpeechRules.swift` | `CatchInstructionMemory`, `CatchAfterSpeech`, `CatchGameVoice` | GameSpeech.kt |
| `CatchGameCopy.swift` | `CatchGameCopy` (every screen text) and `CatchGameSpeech` (what is said, in which voice), with `allHebrewSpokenTexts()` | CatchGameFragment's speech |
| `CatchPainter.swift` | Everything drawn: sky, rainbow, hills, sign, progress, bubble, cards (print, cursive, UPPER, lower, numbers, shapes), objects to count, the six flying things, pills, level bubbles. Also `CatchFonts` (registers Playpen Sans Hebrew at run time) | CatchPainter.kt, CatchViews.kt |
| `CatchGameModel.swift` | `CatchGame` (the fragment's flow) and the text styles | CatchGameFragment.kt |
| `CatchGameView.swift` | `CatchGameView`, `CatchGameScreen` and the drawing views | fragment_catch_game.xml, CatchViews.kt |
| `CatchGameAudio.swift` | `CatchGameVoiceOutput` (MinikSpeaker, rate 0.9 for the device voice) and `CatchGameSounds` | speakParts, SoundPool |
| `CatchGameProgressReporting.swift` | `CatchGameStoredKeys` and the progress stores, `CatchGameAnswer`, `CatchGameProgressReporting`, `CatchGameRewardMapper`, `RewardPolicy.androidCatchGamesReference`, `CatchGameAnalytics`, `CatchLearningAnswers` | ButtonsMenuFragment, LearningAnswers.catchAnswer |
| `CatchCardArt.swift` | The menu card's picture | CatchCardArt in CatchViews.kt, PlusMenuLook.art |
| `CatchGameQAScene.swift` | `CatchGameQAScene` and `CatchGameQAScreen` | CatchGameDeviceTest (8417d31) |

Other files:

- **Resources:** `Resources/LanguageMedia/playpen_sans_hebrew_semibold.ttf`, byte-identical to Android's (OFL 1.1, © 2023 The Playpen Sans Project Authors). Its licence is `Resources/LanguageMedia/PlaypenSansHebrew-OFL.txt`. Only the Plus apps bundle LanguageMedia; elsewhere the cursive falls back to Fredoka.
- **Strings:** 63 `catchGame.*` keys in both catalogs, after "First Letter Pictures %@". `Scripts/validate-localization-catalog.ps1` passes.
- **Tests:** `Tests/ProductConfigurationTests/CatchRulesTests.swift` (CatchRulesTest and the Catch part of LearningFocusTest), `CatchGeometryTests.swift` (CatchGeometryTest, with three iOS screens added) and `CatchGameSpeechTests.swift` (GameSpeechTest, plus the iOS speech and the list of Hebrew texts).

Shared files touched: only the two string catalogs. RootView, ChildProfileStore, the hub, ActivityCatalog,
ProductConfiguration, LanguageShellViews, project.yml and tools/hebrew-speech were not edited.

## What the hub must do

1. **Activity kinds.**
   - Add the `LanguageActivityKind` cases `catchLetters`, `letterForms`, `catchNumbers` and `catchShapes`. `recordLanguageAttempt` then builds `language.<raw>`, the ids `CatchGameProgressReporting.activityID(_:)` expects.
   - Add them to `productionKinds` and to the `rewarded` set in `RewardCoverageTests`.
2. **Flags.** Add per-product flags, as for Toy Store (`showsToyStore`), for example `showsCatchLetters`, `showsLetterForms`, `showsCatchNumbers` and `showsCatchShapes`.
   - Turn them on in Minik Plus and Minik Plus English. Android `GAME_CATCH_LETTERS`, `GAME_LETTER_FORMS`, `GAME_CATCH_NUMBERS` and `GAME_CATCH_SHAPES` are true in plus, plus-english-only and both first-grade-prep flavours.
   - Put the games behind the same access gate as the other Plus games (Android `PlusAccessGate.allowActivity`).
3. **Menu entries.** These follow Android's categories (dfa827a, `PlusMenu.groups`); none of the four is in Games.

| Game | Category and place | Card colour | Label key | VoiceOver / title key |
|---|---|---|---|---|
| Catch the Letters | Letters, 2nd (after Getting to know the letters) | lavender `bg_menu_card_lavender` (#DCCDFA→#F1EBFF) | `catchGame.lettersMenu` | `catchGame.lettersTitle` |
| Letter Forms, English learner | Letters, 3rd (right after Catch the Letters) | peach `bg_menu_card_peach` (#FFD5BE→#FFEFE5) | `catchGame.formsEnMenu` | `catchGame.formsEnTitle` |
| Letter Forms, Hebrew learner | Letters, last (after Syllables) | peach | `catchGame.formsHeMenu` | `catchGame.formsHeTitle` |
| Catch the Numbers | Math, 1st | pink `bg_menu_card_pink` (#F9CDE4→#FDE8F2) | `catchGame.numbersMenu` | `catchGame.numbersTitle` |
| Catch the Shapes | Math, last (after Toy Store) | peach | `catchGame.shapesMenu` | `catchGame.shapesTitle` |

   - **Art:** `CatchCardArt(game: kind, learnsEnglish: learned != .hebrew)`, with aspect `CatchCardArt.aspectRatio` (640/560).
   - **Labels:** `CatchGameCopy(locale:).menuLabel(mode)` and `.title(mode)` give the label and VoiceOver texts, with `mode = CatchMode.of(kind, learnsHebrew:)`. The label keys hold a real line break.
4. **Launch.**
   - Full screen: `CatchGameView(game: kind, language: configuration.fixedLearnedLanguage ?? selectedLanguage, onAnswer: { ... }, onExit: returnToHub)`.
   - The view saves the progress itself, in UserDefaults (`CatchUserDefaultsProgressStore`).
5. **Per-child keys.** Add `CatchGameStoredKeys.learnerKeys` to `ChildProfileStoredKey.learnerKeys`.
   - That is 8 string keys: `minik.catch-<letters|forms|numbers|shapes>.progress.v1.<he|en>`.
   - Android keeps each letters mode apart, but numbers and shapes once per child. iOS keys all four per learned language, as the brief asks.
6. **Answers.** In `onAnswer`, call `if let data = CatchGameProgressReporting.attemptData(for: answer) { recordLanguageAttempt(data, activity: <kind>) }`.
   - Every tap is an attempt (Android scores every tap): family `.pairs`, item `catch.<androidKey>.<target>`, and a response time.
   - The skill is `language.<letter_by_ear|print_cursive|upper_lower|number_by_ear|count|shapes>`.
7. **Rewards.** In the dispatcher's `rewardHandler`, add `if let r = CatchGameRewardMapper.rewardEvent(for: event) { _ = try rewardService.process(r, policy: .androidCatchGamesReference) }`.
   - The right Minik gives +1 point and adds to the streak. A wrong one gives 0 points and ends the streak (Android scoreCorrect and scoreWrong).
   - The mapper takes only the four activity ids, the Plus products and family `.pairs`.
8. **Records and practice time.** Do as for Toy Store and Letter Bridge: the records check when the game closes (Android `checkRecordsBeforeClosing`, with its toasts and the name prompt) and the daily practice seconds.
9. **QA scenes.** In RootView, next to the Letter Bridge scene: `if let scene = CatchGameQAScene.current { CatchGameQAScreen(scene: scene, configuration: configuration) }`. The coordinator's `PlusCatchHub.swift` already calls these names.
10. **Analytics: not ported.** iOS has no analytics. `CatchGameAnalytics` has the names: `minik_practice_selected` and `minik_practice_opened`, with `practice_mode` CATCH_LETTERS, LETTER_FORMS, CATCH_NUMBERS or CATCH_SHAPES.

## Learning Progress (Android 856ec95, 03112d5, a560ac0): ported as pure rules, not wired

Android records one answer for every tap. The rule is `LearningAnswers.catchAnswer`; on iOS it is
`CatchLearningAnswers.answer(task, chosenIndex:, firstTry:, spokenHebrew:, englishOnly:, responseMs:)`.

| Game | `game` | areas | skill |
|---|---|---|---|
| Catch the Letters | catch_letters | letters (english for an English learner in the Hebrew apps) | letter_by_ear |
| Letter Forms | letter_forms | letters (english, as above) | print_cursive (Hebrew) / upper_lower (English) |
| Catch the Numbers | catch_numbers | math; plus english when heard in English in the Hebrew apps (not for counting) | number_by_ear / count |
| Catch the Shapes | catch_shapes | math; plus english when heard in English in the Hebrew apps | shapes |

Every answer also carries:

- `item`: the target;
- `right`;
- `firstTry`;
- `helped`: true for the forms' introduction, which shows the answer;
- `lang`: he or en;
- `chosen`: the wrong id, if the tap was wrong;
- `level`;
- `responseMs`: on the first try only.

The **focused round** (a560ac0, "Practice" from Learning Progress) works like this on Android:

- `CatchGameFragment.newInstance(LETTERS, focus)` asks the focus pair in turn, 6 tasks (`CatchRules.focusedTask`, ported and tested).
- The child's level and progress don't move.
- A FOCUS_END panel ("practise again" or "continue level N", string `lp_focus_done`) follows.

The panel and its string are **not** ported. When Learning Progress comes, add a focus parameter to `CatchGame` and
use `CatchRules.focusedTask` in `startTask`.

## Deliberate differences from Android

- **Progress per learned language** for all four games (see hub step 5).
  - The saved text is Android's format. The misses are written in key order, so the text is stable; Android's own order still parses.
- **Hebrew speech.**
  - Hebrew is said from Hila's recordings where they exist, otherwise by the device voice. The catalog keeps plain Hebrew: Android's phone-voice respellings (`CatchSpeech.hebrewVoice`) are not used, and the TSV lists them for the recordings.
  - The device voice runs at 0.9, as on Android. The recordings keep their own pace.
- **The Hebrew letter in its sentence** is one utterance ("מצאו את האות" + letter), as Android c7c35fc. On an English screen the sentence and the Hebrew letter are two utterances, as on Android.
  - English letters go to the voice in lower case, because Apple voices say a lone capital as "Capital M".
- **Text size** follows Dynamic Type from 0.85 to 1.3 times (as Letter Bridge). Android sp has no cap; the geometry shrinks everything together.
- **Records on close** stay with the hub's `onExit`, as for Toy Store and Letter Bridge.
- **The focused round** and its panel are not wired (see above).
- **QA scenes.** A `.he` or `.en` suffix also sets the interface language, as for the Letter Bridge scenes.
- **`CatchInstructionMemory` and `CatchAfterSpeech`** port Android GameSpeech for these games.
  - `port/plus-catch` also has `LetterBridgeInstructionMemory` and `LetterBridgeAfterSpeech` (`Sources/LetterBridge/LetterBridgeSpeechTiming.swift`) from the same Android file.
  - The names don't clash. They could be unified later.
  - The Catch screen itself uses fixed delays (2.6 s, 1.7 s, 0.45 s), as Android CatchGameFragment does.

## Android bugs fixed on iOS

1. **A Minik tapped right while it was still popping in.** Android's frame loop and the 1.22 grow animator both set its scale, so it flickered. On iOS the grow wins.
2. **A focused round with no letter of the game.** `focusedTask` returns nil instead of throwing.
3. **VoiceOver progress.** The progress description is read live. Android updated the scene's contentDescription only when a task or panel started, so after a right answer it was one task behind.

## Speech, sounds and timing (as Android)

**Timing:** the first words 0.45 s after a task starts; the next task 2.6 s after the right Minik; the level's end 1.7 s after it; a panel's words 0.25 s after it opens.

**Pop-in:** 0.65 s, with a 0.11 s stagger.

**Taps:**
- The right Minik grows to 1.22 over 0.22 s and back over 0.26 s, and the others fade to 0.45 over 0.3 s.
- A wrong one wobbles for 0.48 s.
- The right answer also gives 12 sparkles (0.9 s) and `success_sound`.

**A level's end:** `success_in_a_raw_sound`, 2.5 s of confetti, 16 sparkles in the middle, then the panel.

**What is said:**
- A new task says its instruction in full the first time, and again when the level or kind changes. Otherwise it says only the letter, number or shape.
- The speaker button says it all again, or the panel's words.
- **Praise:** with the parents' encouragement messages on, one of Excellent!, Fantastic!, Awesome! or Correct, then what was found. With them off, only what was found.
- **A wrong tap:** "Try again!" and "Almost! Try once more." take turns. When the task was only said (or it is a shape), the item is said again after them.

**Languages:**
- Sentences use the screen's language, or English when no voice can say it.
- Letters use their own language.
- Numbers and shapes use the learned language.

## QA scenes

Launch with `-MinikScreenshotScene minikqa.catch.<letters|forms|numbers|shapes>.<state>[.he|.en][.l1…l5]`. The
states are:

- `task`
- `wrong` (the head held mid-shake)
- `right` (no next task)
- `resume`
- `levelend` (`.l5`: all levels done)
- `count` (numbers; default level 2)
- `card` (menu card and label)

Every scene is seeded (20261219), quiet and saved nowhere. These scenes show the distinct screens:

| Screen | Scene |
|---|---|
| The forms' introduction, both forms with "=" | `forms.task.l1` |
| A shown card | `forms.task.l2` and `.l3` |
| Final letters | `letters.task.he.l4` |
| bdpq | `letters.task.en.l4` |
| Mixed case | `letters.task.en.l3` |
| Counting objects (20 objects at level 5) | `numbers.count.l5` |
| Turned shapes | `shapes.task.l4` |

The app-qa and ui-rules checks are still to do on real screens:

- text centred on its ink: title, instruction, panel heading and label, which use `bodyOffset`; the pills are centred by the painter;
- nothing clipped at 1.3 text size on an iPhone SE;
- RTL mirrored: logo and badge at the reading start, PAIR print card at the right in Hebrew, level bubbles 1→5 in reading order.

## Spoken Hebrew

`CatchGameSpeech.allHebrewSpokenTexts()` lists every Hebrew text the games can say. That is 322 texts:

- each of the 27 letters in its two sentences and alone;
- the 7 instructions that are spoken;
- the numbers 1–99 in their sentence and alone;
- the 11 shapes in their sentence and alone;
- the kind words, the four praise words, and the panels.

A test checks that every text a Hebrew task says is in the list.

The TSV for the recordings is
`C:\Users\User\AppData\Local\Temp\claude\s\522490794709\scratchpad\ios-plus\plus-catch\catch-hebrew-texts.tsv`. Its
columns are:

- the iOS text;
- the English meaning;
- Android's phone-voice spelling at f322517;
- the owner's word decision recorded on Android.

The recorder was not run. **טרפז ("tra-PEZ") has not yet been heard by the owner.** Until the clips exist, Hebrew is
said by the device voice.

## Risky Swift spots (no compiler here)

- **`CatchFonts.cursive`:** `CTFontDescriptorCreateCopyWithFeature` with `kContextualAlternatesType` and `kContextualAlternatesOffSelector` as `CFNumber`.
- **`CatchGame.applyLayout`:** the geometry's `textHeight` closure calls the main-actor `ToyStoreTextMeasure`, as ToyStoreGame does.
- **`@Published` tuple** `rightTap: (index: Int, start: Date)?`.
- **`CatchFlyersView`:** `onTapGesture` and the accessibility action sit before `scaleEffect`/`rotationEffect`/`position`, inside a `TimelineView` that redraws every frame. Check that taps land on the moving Minik.
- **`CatchGameQAScreen`:** it builds its game in a `@MainActor` static factory inside `StateObject(wrappedValue:)`.
- **`String(localized:)` direction marks:** `CatchGameSpeech.plain` strips isolates around values before the clip lookup.
