# Big · Small · Equal (גדול • קטן • שווה): iOS port handoff

Ported from Android Minik `C:\projects\Minik` at **f322517** (Version 1.25.0 (107)): the game of **81a1d4d**,
its fix **60a0d89** (equal school things are at least one of each), the Hebrew voice rounds that touch its
texts (**d626b07** השוו, **4c7c1b2** לריבוע) and the in-game state at HEAD (Learning Progress **856ec95**).
Branch `port/plus-catch-bse`, made from `port/plus-catch`. Not compiled yet: there is no Swift compiler on
Windows. Minik Plus and Minik Plus English only (Android `GAME_BIG_SMALL_EQUAL` is true in all four Plus
flavours).

Commits: 9770ce46 (texts, video, picture), 1cbb3459 (rules, layout, their tests), 48e646e8 (drawing),
5232e119 (game, screen, video, speech, hub support, QA, hub tests), then this document.

The child drags (or taps) the right sign, `<`, `=` or `>`, into the small square between two big ones.
Level 1 compares school things (0 to 10, one thing in both squares, the amounts grow from 1-4 to 0-10),
level 2 numbers 0 to 10, level 3 numbers 10 to 20 (close or far apart, in turns). 8 right answers move the
child up on the same screen. After level 3 Minik's walk to school plays full screen, then the level-up window
("Amazing! You finished all the levels!"), and the game goes on with a mix of the three levels.

## Files

| Android | iOS |
|---|---|
| `bigsmallequal/BigSmallEqualRules.kt` (CompareSign, SchoolThing, ExerciseKind, Exercise, BseProgress, BseEvent, BigSmallEqualRules, ExerciseMaker, ObjectGrid), `letterbridge` Box | `Sources/BigSmallEqual/BigSmallEqualRules.swift` (BigSmallEqualSign, BigSmallEqualThing, BigSmallEqualKind, BigSmallEqualExercise, BigSmallEqualProgress, BigSmallEqualEvent, BigSmallEqualRules, BigSmallEqualExerciseMaker, BigSmallEqualGrid, BigSmallEqualBox, BigSmallEqualRandom) |
| `bigsmallequal/BseGeometry.kt` | `Sources/BigSmallEqual/BigSmallEqualGeometry.swift` |
| `bigsmallequal/BsePainter.kt` (room, squares, slot, numbers, sign buttons, the ten things, book stack, backpack, BigSmallEqualCardArt), `BseViews.kt` sparkles and BseStarPillView | `Sources/BigSmallEqual/BigSmallEqualPainter.swift` (BigSmallEqualPainter, BigSmallEqualCardArt) |
| Android's interpolators (Decelerate, AccelerateDecelerate, Overshoot) and the sign's translation/scale/rotation | `Sources/BigSmallEqual/BigSmallEqualMotion.swift` |
| `res/values*/big_small_equal_strings.xml`, `instructionText` | `Sources/BigSmallEqual/BigSmallEqualCopy.swift` (BigSmallEqualCopy, BigSmallEqualSpeech) |
| `fragments/BigSmallEqualFragment.kt` | `Sources/BigSmallEqual/BigSmallEqualGame.swift` (model), `BigSmallEqualView.swift` (screen, sign buttons, end video) |
| The `bigSmallEqual_<slot>` progress, scoreCorrect/scoreWrong, LearningAnswers.bseAnswer, PracticeAnalytics | `Sources/BigSmallEqual/BigSmallEqualHubSupport.swift` |
| (QA only) | `Sources/BigSmallEqual/BigSmallEqualQAScene.swift` |
| `test/.../BigSmallEqualRulesTest.kt`, `BseGeometryTest.kt` | `Tests/ProductConfigurationTests/BigSmallEqualRulesTests.swift`, `BigSmallEqualGeometryTests.swift` |
| (new) | `Tests/ProductConfigurationTests/BigSmallEqualHubTests.swift` (texts in 11 languages, spoken Hebrew, keys, rewards, Learning Progress fields, QA parse, interpolators) |
| `res/raw/big_small_equal_end.mp4` | `Resources/LanguageMedia/big_small_equal_end.mp4`, byte-identical, sha256 `01d9b2c1c389a07ff896359e84c078eb4b22e4e69cb603cd866a5e822392e5a0` |
| `res/drawable-nodpi/minik_school_boy.webp` (sha256 `7097745c…6d15`, 385 x 425) | `Resources/LanguageMedia/minik_school_boy.png`, the WebP decoded to RGBA PNG (sha256 `46718cd97be29ef31bce69f9955ddb5485013e92a0e5b5ab406f4d1b2751361d`); loaded with `UIImage(named: "minik_school_boy")` |

Reused, unchanged: the Toy Store's text style and measuring (`ToyStoreTextStyle`, `ToyStoreTextMeasure`,
`ToyStoreTextLabel`: the same fonts, sizes and colours as Android's BSE), `ToyStorePainter.drawSign`,
`drawStar`, `softStar`, `roundRect`, `drawImageFit`, `ToyStoreGlyphs`, `ToyStoreConfettiView`,
`ToyStoreLevelUpView`, `ToyStoreSpeakerFace`, `ToyStoreSpeech.spokenLocale`, `ToyStoreView.fontScale`
(Android's BSE reuses StorePainter the same way). Shared: `InterfaceSpeechPlayer`,
`LanguageFeedbackSoundPlayer` (`success_sound`, `success_in_a_raw_sound`), `MinikSkyBackground`.

### Shared files changed

Only the two catalogues (commit 9770ce46): 14 one-line entries after `"Math Cards / Facts Table"` in
`Resources/Localization/All/Localizable.xcstrings` (11 languages) and `Resources/Localization/EnglishOnly/
Localizable.xcstrings` (10, no he): `bigSmallEqual.title`, `.menu`, `.drag`, `.level1`, `.level2`, `.level3`,
`.mixed`, `.finished`, `.hear`, `.less`, `.equal`, `.greater`, `bigSmallEqual.progress %lld %lld`,
`bigSmallEqual.squares %lld %lld`. `Scripts/validate-localization-catalog.ps1` passes. `Skip`, `Close` and
`Level up!` are the existing keys. Nothing else outside `Sources/BigSmallEqual`, the tests, the two media files
and this document.

## What the coordinator adds (not done here)

1. **`ProductConfiguration.swift`**: `showsBigSmallEqual`, true for `.minikPlus` and `.minikPlusEnglish`
   (as `showsToyStore`).
2. **`ActivityCatalog.swift`**: `LanguageActivityKind.bigSmallEqual` (raw value `"bigSmallEqual"`, so the
   progress id is `language.bigSmallEqual` and `EducationalProgressActivityNames` finds its title); title key
   `"bigSmallEqual.title"`, help `"bigSmallEqual.drag"`, an SF symbol such as `"lessthan.square"`, grouped
   with `.letterBridge` where the catalogue sorts by family (`.pairs`); available when
   `configuration.showsBigSmallEqual`.
3. **`MinikActivityHubView.swift`** (as Letter Bridge):
   - `Route.bigSmallEqual(LanguageIdentifier, UUID)`; launch with
     `route = .bigSmallEqual(configuration.fixedLearnedLanguage ?? selectedLanguage, UUID())`, behind the hub's
     existing Plus access gate (Android `PlusAccessGate.allowActivity` first, then the `gameIsShown` guard,
     then `PracticeAnalytics.selected(BIG_SMALL_EQUAL)`).
   - Destination: `BigSmallEqualView(language: language, onAttempt: recordBigSmallEqualAttempt, onExit: returnToHub).id(launchID)`.
   - `private func recordBigSmallEqualAttempt(_ attempt: BigSmallEqualAttempt) { if let data = BigSmallEqualProgressReporting.attemptData(for: attempt) { recordLanguageAttempt(data, activity: .bigSmallEqual) } }`
   - In the dispatcher's `rewardHandler`, next to Letter Bridge:
     `if let rewardEvent = BigSmallEqualRewardMapper.rewardEvent(for: event) { _ = try rewardService.process(rewardEvent, policy: .androidBigSmallEqualReference) }`
     (+1 point and +1 streak for a right sign, 0 points and the streak reset for a wrong one; `.pairs` with
     skill `math.compare` is taken by no other mapper and feeds no language auto-evidence).
   - The menu card (Android PlusMenu / PlusMenuLook): category **Math**, order `CATCH_NUMBERS`,
     `NUMBER_BRIDGE`, `SHAPE_BRIDGE`, **`BIG_SMALL_EQUAL`**, `TOY_STORE`, `CATCH_SHAPES` (Catch Numbers and Catch
     Shapes are switched off on Android); background `bg_menu_card_lavender`; picture `BigSmallEqualCardArt()`
     (640 x 560, `BigSmallEqualCardArt.aspectRatio`); label `BigSmallEqualCopy(locale:).menu` (two lines),
     title `bigSmallEqual.title`. Not in the Games category. No ads (Android has none).
4. **`ChildProfileStore.swift`**: add `BigSmallEqualStoredKeys.learnerKeys` (two `.string` keys,
   `minik.big-small-equal.progress.v1.he` and `.en`) to `ChildProfileStoredKey.learnerKeys`; then add the
   superset assertion to `BigSmallEqualHubTests` as `LetterBridgeHubTests` has it.
5. **`RootView.swift`**: the QA overlay, as the Toy Store's:
   `.overlay { if let scene = BigSmallEqualQAScene.current { BigSmallEqualQAScreen(scene: scene, configuration: configuration) } }`.
6. **Hebrew recordings** (`tools/hebrew-speech`): the four texts of
   `C:\Users\User\AppData\Local\Temp\claude\s\522490794709\scratchpad\ios-plus\plus-catch\bse-hebrew-texts.tsv`,
   with the owner's words (גררו gre-RU on iOS, השוו hash-VU, לריבוע la-ri-BU-a). Until then the system voice
   says them.
7. **Analytics** (when iOS has them): `BigSmallEqualAnalytics` (`minik_practice_selected` on the card,
   `minik_practice_opened` when the game opens, `practice_mode`/`screen` `BIG_SMALL_EQUAL`).

## Learning Progress (856ec95)

Android records every sign put in the middle square: `LearningAnswers.bseAnswer` = game `big_small_equal`,
areas `[MATH]`, skill `COMPARE`, item = the kind (`objects`, `numbers`, `big_numbers`), right, first try
(no wrong sign before on this exercise), helped false, lang `he` when the interface is Hebrew else `en`,
level = the stage (1-3, 4 the mix), chosen = `"<answer>_<chosen>"` for a wrong sign (`less_greater`), nil
for a right one. Learning Progress does not split this game by language (`needsLanguage` is false for it).
`BigSmallEqualAttempt` carries all of it: `learningItem`, `isCorrect`, `isFirstTry`, `spokenHebrew`,
`stage`, `learningChosen`. iOS has no Learning Progress yet; map it from `onAttempt` when it comes.

## Behaviour (Android at f322517)

- Start: the first exercise without the pop; the instruction is said after 0.45 s.
- Drag: 8-point slop (a smaller move is a tap), the sign lifts to 1.08 in 90 ms and is drawn over the others;
  its middle stays on the screen; the middle square lights (hover) when the sign's middle is within
  max(1.1 x slot, 0.75 x button). A tap, or a drop near the middle square, places it; a drop elsewhere goes
  back (260 ms, decelerate).
- Placing: the sign flies into the middle square (220 ms, overshoot 1.2, at 92% of the square).
  Right: it stays, the square glows green (0, 1, 0.7, 1 over 700 ms), 8 sparkles, `success_sound`, the new
  star pops (8 when the level is done), the next exercise after 1.3 s (the things pop in, 0.3 to 1,
  overshoot 1.6). A new level: after 1.3 s `success_in_a_raw_sound`, confetti 2.5 s, the next exercise and its
  instruction 0.5 s later. A full set of the mix: the same without the instruction. Level 3 done: confetti 2 s,
  the video 0.7 s later. Wrong: back home (260 ms) then a wobble (0, -8, 8, -4, 4, 0 degrees, 360 ms); the
  child tries again (no limit, no point lost).
- Video: 20% volume, fitted on the video's own edge colours, fades in on its first frame (1.5 s at the latest),
  Skip 28 points above the bottom, pauses in the background. Its end or Skip: the next exercise, the
  level-up sound, confetti and the level-up window; closing the window says the mix's instruction.
- Speech: only the stage's instruction ("Compare the amounts." + " " + "Drag the right sign into the middle
  square."), on start, on the speaker button, on a new level and after the window. No praise, no numbers:
  Android says nothing else, with or without encouragement. The screen's language when a voice can say it,
  otherwise English (as the Toy Store).
- The squares and the signs are never mirrored (maths reads left to right; the signs are drawn as strokes, not
  text). The top bar is mirrored in Hebrew and Arabic. Texts follow the device's text size (up to 2x, as the
  Toy Store), and one-line title/instruction are centred on their ink (UI rule 1).
- VoiceOver: the squares read "Left: 3. Right: 5.", each button its sign's name, the pill "3 of 8 right
  answers to the next level".

## Differences from Android

- The progress is kept per learned language in the key (`.he` / `.en`); ChildProfileStore swaps it per child
  (Android: `bigSmallEqual_` + LearningProgress's language part + the child slot).
- Hebrew is said by Hila's recordings once recorded, the system voice until then; Android gives the Google
  voice CatchSpeech's pointed spellings. The iOS words follow the owner's iOS decisions (גררו "gre-RU").
- Records on close (RecordsDetails, leaderboard), daily practice seconds and `gameIsShown` are the hub's, as for
  the Toy Store.
- The end video is a local AVPlayer (Android's shared VideoPlayer).

## Android bugs fixed on iOS

- French: Android has plain spaces before `!` and `:`; the iOS catalogue has the no-break spaces.
- TalkBack could not place a sign (the buttons only had a touch listener); VoiceOver's activate puts the sign
  in the middle square (`choose`).

## QA scenes

`-MinikScreenshotScene minikqa.bse.<state>[.<language>][.s1 ... .s4]`, seed 20261219, nothing saved or spoken:
`start` (any stage), `objects`, `numbers`, `bignumbers`, `mixed`, `drag` (half way, lifted), `hover` (over the
square, lit), `right` (placed, glowing, sparkles stopped at 0.3 s, new star), `laststar` (the 8th star),
`wrong` (a wrong sign as it lands), `wobble` (back home, turned -8 degrees), `stageup` (next level with
confetti), `video` (stopped at 2 s, with Skip), `finished` (the level-up window over the mix), `card` (the menu
card and label). The language is any interface language the app has (`he`, `en`, `ar`, `de`, ...).

## Spoken Hebrew

`BigSmallEqualSpeech.allHebrewSpokenTexts()` (checked by `BigSmallEqualHubTests`):

1. השוו בין הכמויות. גררו את הסימן המתאים לריבוע האמצעי.
2. עכשיו השוו בין המספרים. גררו את הסימן המתאים לריבוע האמצעי.
3. עכשיו מספרים גדולים יותר. גררו את הסימן המתאים לריבוע האמצעי.
4. עכשיו הכול ביחד! גררו את הסימן המתאים לריבוע האמצעי.

The TSV has each with its English meaning, Android's phone-voice spelling at HEAD and the owner's decisions.

## Swift to check on the first build

- `BigSmallEqualPlayArea` draws everything from one `TimelineView` that pauses at rest and then reads
  `Date.distantFuture` (every animation over); the sign buttons' `DragGesture` with `@GestureState` cancel
  detection lives inside it (the Toy Store's pattern).
- `BigSmallEqualVideoView`: `await AVPlayer.seek(to:)` (QA still) and polling `currentTime()` for the first
  frame.
- `BigSmallEqualPainter`: glyph paths for the numbers (`ToyStoreGlyphs`), the window's arcs
  (`addArc(tangent1End:tangent2End:radius:)`), nested `GraphicsContext` copies for clips and rotations.
- `UIImage(named: "minik_school_boy")` from the loose `Resources/LanguageMedia` PNG (Plus targets only; the
  other apps compile the code but never open the game).
