# Magic Lab (מעבדת הקסמים): iOS port handoff

Ported from Android Minik `C:\projects\Minik` (Minik Plus 1.21 to 1.25): the Hebrew path through the nikud to
first reading, and the English Magic Lab phonics course. Branch `port/magic-lab`, made from ios-qa main
ae40239a. Compile-checked on GitHub (branch `check/magic-lab` of appsbybros/minik-ios, see "Checks" at the end).

| Android commit | What | iOS |
|---|---|---|
| ccb5b61 | The Hebrew lab: 13 topics, tasks, units and stages, lessons, the book, the lab art | ported |
| 3ad8caa | A dragged bottle pours from where the finger lets go | ported (`bottleDragEnded`) |
| c58ab25 | First device QA round fixes | ported |
| 8325275 | The voice waits; instructions in full once; no old picture in a lesson | ported (`WhenAllDone`, `LabInstructionMemory`, `LabLessonPicture`) |
| 8626fef | Potion bottles with a big, clear mark on the label | ported (`PotionLabel`) |
| 2fdeb2a | No "A new record was saved" toast on closing | ported (iOS never showed one; see wiring step 7) |
| 5adf7a6 | Room for the lowest dots of segol and kubutz under the big text | ported (`LabTextStyle.inkPadding`) |
| 787b256 | No שְׁזִיף, מְנוֹרָה or מְכוֹנִית | ported |
| 31bf244 | The shin and sin part after the shva (progress v2 migration) | ported |
| c53aaed | The English Magic Lab (phonics) | ported |
| 8cce0fc | Android device QA run | ported as QA scenes (`minikqa.magiclab.*`) and XCTests |
| 3e54107 | English targets read left to right | ported (`targetLTR`) |
| 7516a9a, 4a8eb9d, 4bddd67 | English lab's Hebrew lines and voice | ported (`EnHebrewVoice`, the catalog texts, Hila's records) |
| 15f6dfd | 13 held sounds cut from real words, a true oo | ported (the 37 `en_ph_*.mp3`, byte-identical) |
| 329d045 | Picture tasks have the screen's three cards | ported (test) |
| 4c7c1b2, b3349dc, d626b07, fc2ac27, 73c1a3a | The owner's Hebrew-voice rounds | the Magic Lab parts ported to `LabSpeech` (device voice) and to Hila's records (`tools/hebrew-speech/magic_lab.py`) |

## Files

| Android | iOS (`Sources/MagicLab/`) |
|---|---|
| `magiclab/Nikud.kt` | `MagicLabHebrew.swift` (LabNikud, LabMark, LabSyllable) |
| `magiclab/LabContent.kt` | `MagicLabContent.swift` |
| `magiclab/LabTasks.kt` | `MagicLabTasks.swift` |
| `magiclab/LabProgress.kt` | `MagicLabProgress.swift` |
| `magiclab/LabLesson.kt` | `MagicLabLesson.swift` |
| `magiclab/LabSpeech.kt`, `LabVoice.kt` | `MagicLabSpeech.swift` (spellings, instruction memory, WhenAllDone) and `MagicLabVoice.swift` (the player) |
| `magiclab/english/*` | `MagicLabEnglishContent.swift`, `MagicLabEnglishTasks.swift` |
| `magiclab/LabGeometry.kt` | `MagicLabGeometry.swift` |
| `magiclab/LabPainter.kt`, `PotionLabel.kt`, `OptionCardView`, `BottleView`, `MagicLabCardArt` | `MagicLabPainter.swift` |
| ValueAnimator, interpolators, ObjectAnimator keyframes | `MagicLabMotion.swift` (LabTrack, LabCurve, LabKeyframes) |
| `fragments/MagicLabFragment.kt`, `MagicLabEnglishFragment.kt` | `MagicLabCourse.swift` (one protocol, both courses), `MagicLabGame.swift` (the model), `MagicLabView.swift` (the screen) |
| `progress/LearningAnswers.labAnswer`, `EnglishLabAnswers`, scoring, PracticeAnalytics | `MagicLabHubSupport.swift` |
| (QA only) | `MagicLabQAScene.swift` |
| `res/raw/magic_lab_level_up.mp4`, `en_ph_*.mp3` | `Resources/LanguageMedia/` |
| the lab's drawables | `Resources/LanguageImages.xcassets/MagicLab/` (81 imagesets; the vocabulary pictures were already there) |
| tests | `Tests/ProductConfigurationTests/MagicLabRulesTests.swift`, `MagicLabSpeechTests.swift`, `MagicLabScreenTests.swift` |

### Shared files changed

- `Sources/RootView.swift`: a 6-line `.overlay` that shows `MagicLabQAScreen` only with
  `-MinikScreenshotScene minikqa.magiclab.<scene>`.
- `Sources/ChildProfileStore.swift`: `minik.magic-lab.progress.v1` and `minik.magic-lab-en.progress.v1` (`.string`)
  in `learnerKeys`, so each child has its own Hebrew lab and its own English lab (Android `magicLab_<slot>` and
  `magicLabEn_<slot>`, a9a3f88).
- Both catalogues: 118 `magicLab.*` and `magicLabEn.*` entries, from Android's values-* (11 languages in All,
  10 in EnglishOnly).
- `tools/hebrew-speech/hebrew_speech.py`: 7 lines in `collect()` that add `magic_lab.py`'s texts; `texts.tsv`
  regenerated.

## Wiring it into the hub (not done: the menu belongs to the categories port, dfa827a)

1. **Menu entry** (Android `PlusMenu`, `PlusMenuLook`, `app/build.gradle.kts`):
   - section `READING` ("Early reading", `plus_menu_reading_section`), the only card of the section: `MAGIC_LAB`;
   - section order: LETTERS, WORDS, READING, MATH, THINKING, GAMES (not in Games);
   - section look: pill `bg_section_pill_reading`, icon `menu_icon_magic` for a child who learns English and
     `menu_icon_magic_he` otherwise (both come with dfa827a), row `readingButtonsRow`;
   - card: `bg_menu_card_lavender`, title `magicLab.title` (Android `magic_lab_title`), art
     `MagicLabCardArt(made: learnsEnglish ? "Bb" : "מָ")`, button id `magicLabButton`;
   - switch `GAME_MAGIC_LAB` (a switched practice): plus = true, plus-english-only = true, first-grade-prep = true,
     first-grade-prep-english-only = false. On iOS: `.minikPlus` and `.minikPlusEnglish`.
2. **Tap** (Android `openMagicLab`): the Plus access check (`activitiesAreUnlocked()`), then
   `minik_practice_selected` (`MagicLabAnalytics`), then open once.
3. **Route**:

   ```swift
   MagicLabView(
       course: MagicLabCourseKind.forLearner(englishOnly: configuration.variant == .minikPlusEnglish,
                                             learned: selectedLanguage),
       englishOnly: configuration.variant == .minikPlusEnglish,
       focusTopic: nil,                  // Learning Progress's focused round (Hebrew lab), wired later
       onAnswer: recordMagicLabAnswer,
       onLearning: { _ in },             // Learning Progress (03112d5), wired later
       onExit: returnToHub
   ).id(launchID)
   ```

   The screen follows `\.interfaceLocaleID` (the host's language) and draws its own sky, close button and speaker.
   Minik Plus with the Hebrew menu and a child who learns English gets the English course with Hebrew host lines
   (Hila); Minik Plus English gets the English course with English host lines.
4. **Points and streak** (every answer, as Android `scoreCorrect` / `scoreWrong`):
   `MagicLabRewardMapper.rewardEvent(...)` with `RewardPolicy.androidMagicLabReference` (+1 point and +1 streak
   for a right answer; a wrong one resets the streak).
5. **Practice time**: add the route to `practiceIsOnScreen`.
6. **Analytics**: `minik_practice_opened` when the lab opens (`practice_mode` and `screen` = `MAGIC_LAB`).
7. **Records on close**: `submitLanguageRewardRecordCandidate()` as for `.language`. No toast (2fdeb2a); the
   records table still opens when a record earns a place.
8. **Progress**: done. `MagicLabProgressRepository(course:)` saves each course under its own key.

### Learning Progress answers (03112d5; `onLearning`, wired later)

Each choice (right or wrong, with `firstTry` and `helped`; a guided task counts as helped) reports a
`MagicLabLearningAnswer` with game `magic_lab`:

- Hebrew lab, area `reading`, lang `he`: skill `vowels` (item: the vowel by its sound, for sound-picture and potion
  tasks; `chosen` is the vowel picked), `dagesh`, `shva`, `shin_sin`, `read_words`, `read_sentences`; level = the
  stage.
- English lab, lang `en`: letter case → `upper_lower` (area `letters`), letter sounds, first and last sounds, short
  vowels and digraph sounds → `letter_by_ear` (`letters`), words → `read_words`, sentences → `read_sentences`
  (`reading`). In Minik Plus (Hebrew apps) every English answer goes to the `english` area; in Minik Plus English the
  letters' answers go to `letters` and the rest to `reading` (Android `LearningAnswers.languageArea`).
- `MagicLabLearning.focusTopic(skill:item:)` turns a weak skill into the Hebrew lab's topic for a focused round.

## Deliberate differences

- **One screen for both courses.** Android has two fragments; iOS has one `MagicLabGame` over a `MagicLabCourse`.
- **Random numbers.** SplitMix64 (`MagicLabRandom`) instead of Kotlin's Random; the rules and weights are the same.
- **Animations.** Time-based tracks (`LabTrack` in `TimelineView`) with Android's interpolators and durations; the
  cauldron's endless bubbles are worked out from their start, so the drawing keeps no state.
- **The risen word's pill.** A long text shrinks to one line inside 90% of the width (Android would wrap it).
- **Hebrew voice.** Hila's recordings (one clip per sound, word, sentence and host line); the device's Hebrew voice
  with Android's respellings only where a clip is missing. Another interface language uses the device's voice for
  it, or English when there is none.
- **Analytics.** Not sent (iOS has no analytics SDK); the names are in `MagicLabAnalytics`.

## Android bugs fixed on iOS

None found. Checked while porting: a system-cancelled bottle drag (Android puts the bottle back), Continue while the
level-up video is about to start (Android waits, `videoPending`), and a locked book row tapped again mid-shake
(Android's keyframes end at 0). iOS keeps the same behaviour.

## QA scenes

`-MinikScreenshotScene minikqa.magiclab.<scene>`, quiet, seeded, with memory progress (no child's progress is read
or changed): `entry`, `start`, `book`, `teach`, `teachShin`, `sound`, `alone`, `potion`, `dagesh`, `shva`, `shin`,
`word`, `sentence`, `challenge`, `hint`, `hintBottle`, `unit`, `risen`, `card`, and the English lab's `en-entry`,
`en-book`, `en-teach`, `en-case`, `en-sounds`, `en-begin`, `en-vowels`, `en-blend`, `en-families`, `en-digraphs`,
`en-hfw`, `en-sentence`, `en-hint`, `en-unit`, `en-card`.

A scene is set in the lab's first layout (`MagicLabGame.startForQA`, QA only; nil in the app), not after it: a scene
that set its state after a wait was caught on the entry by the 8-second captures (runs 50444390717, 50455047682).
Those English captures were late because each task looked up the device's voices before it knew it had nothing to
say (seconds per task on the CI simulators, English having dozens of voices); a quiet screen now builds no speech,
and the lab asks once per language whether the device has a voice for it (`MagicLabVoice.hasVoice`). Every spoken
line still picks its voice through the shared `MinikSpeechVoice.voice(for:)`, which scans the installed voices
each time.

## Recorded Hebrew (Hila)

`tools/hebrew-speech/magic_lab.py` lists every Hebrew text the lab says: 99 sounds (keys `magiclab sound …`),
the words and sentences (pointed), the host lines of both courses and every unit-end line. A text whose clip
already exists keeps it (120 vocabulary words); the 300 new ones are recorded as the lab says them, with the
owner's Android decisions (קראו kir-U, עזרו iz-RU, השיקוי ha-shi-KUY, בכדור ba-ka-DUR, מיניק MI-nik, לָאוֹת,
עוֹשָׂה, מִשְׁפָּחוֹת, R as אַר, …). Only the dry run was made; `record` was not run. Until the clips are recorded the
device's Hebrew voice says them with Android's spellings.

## Checks

- Compile Check run 50440318880 (`check/magic-lab` = this branch with da1db85a's workflow): MinikPlus and
  MinikPlusEnglish build; the 51 Magic Lab tests pass (MagicLabRulesTests 29, MagicLabScreenTests 14,
  MagicLabSpeechTests 8). The 18 failing ProductConfigurationTests also fail on main or on the other ports' check
  branches (LanguageFirstLetter*, LanguageLetterPairs, LanguageTower, LanguageWordCatalog 1270 vs 1269,
  LanguageWordContentProvider, ModernPongParity); none is new.
- Compile Check run 50453769609 (299a6f92): both apps build, the 51 Magic Lab tests pass. The same failures, plus
  LanguageFirstLetterChoice testPromptUsesExactlyOneImageAssetForEnglishAndHebrew (passed in 50440318880; a
  Language test on the word catalog, untouched here).
- Compile Check run 50471080149 (63a5a1d1): both apps build; the 53 Magic Lab tests pass (MagicLabScreenTests 16,
  with testTheQAScreensStartInTheirScene and testTwoLineTextsAreBalancedAsOnAndroid); the same 17 failures as
  50453769609.
- Screenshot runs 50469507906 (Minik Plus, en and ar: the seven Hebrew tasks, hint, lesson, unit end, book) and
  50471152556 (Minik Plus English, en and de: entry, the six English tasks, unit end), iPhone and iPad: every scene
  in its state, RTL mirrored, nothing clipped, German fits, balanced lines. The Arabic stage pill sits 2-2.7 pt low
  here; the shared ToyStoreTextMeasure.bodyOffset change (trial/text-fixes) is meant to fix it.
