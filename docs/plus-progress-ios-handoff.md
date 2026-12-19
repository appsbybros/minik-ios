# Learning Progress, the Hebrew / English switch and the parent email sign-up: iOS port handoff

Android Minik Plus 1.21-1.25 (`C:\projects\Minik`), ported on branch `port/plus-progress` (based on
`port/plus-games`). Android commits: a9a3f88, 4854356 (as a unit test), 856ec95, ce1fbec, 0032166, 96e007d,
ce9314d, 4ba30c9, 60d138a, ff9b01b, 03112d5, 1013d4b, a560ac0, 1b37252, 766510e, 3d6ec73, 5700e01, 6b3abf6,
4b5d331 (2bc569f read only: the endpoint), 6562fb4, 0c470ce and e463e79 (both not needed on iOS, see below).

## Files

### Android to iOS

| Android | iOS |
|---|---|
| progress/LearningModel.kt (areas, skills, games, answers, profile) | Sources/LearningProgress/LearningModel.swift |
| progress/LearningRules.kt (thresholds in LearningConfig) | Sources/LearningProgress/LearningRules.swift |
| progress/LearningCodec.kt (the LP1 text) | Sources/LearningProgress/LearningCodec.swift |
| progress/LearningStore.kt (one file per child, days) | Sources/LearningProgress/LearningStore.swift |
| progress/LearningAnswers.kt, EnglishLabAnswers.kt | Sources/LearningProgress/LearningAnswers.swift |
| progress/LearningRecorder.kt | Sources/LearningProgress/LearningRecorder.swift (the reporting API) |
| the report calls in WriteScreen, LetterPairs, LettersTower, LettersSoccer, LetterBridge, ToyStore | Sources/LearningProgress/LearningGameReports.swift + one call in each game view |
| progress/LearningFocus.kt | Sources/LearningProgress/LearningFocus.swift |
| progress/LearningDetails.kt | Sources/LearningProgress/LearningDetails.swift |
| progress/LearningScreen.kt | Sources/LearningProgress/LearningScreen.swift |
| fragments/LearningTexts.kt | Sources/LearningProgress/LearningTexts.swift |
| LearningProgressDialog (+ layouts, drawables) | Sources/LearningProgress/LearningProgressView.swift, LearningProgressParts.swift, LearningProgressIcons.swift |
| LearningAreaDialog (ff9b01b, 766510e, 3d6ec73) | Sources/LearningProgress/LearningAreaView.swift |
| IntroScreen's learningLanguageRow and learningProgressButton | Sources/LearningProgress/LearningProgressHomeViews.swift |
| helpers/LearningLanguageProgress.kt (a9a3f88) | Sources/LearningProgress/LearningLanguageProgress.swift |
| ParentSignup* (5700e01) | Sources/ParentEmail/ (rules, store, client, offer, view, QA scenes) |
| LetterBody (6562fb4) | `MinikPretty.inkCenterOffset` in Sources/MinikPrettyDesign.swift |
| lp_* and parent email strings (11 languages) | `learningProgress.*` and `parentEmail.*` in both Localizable.xcstrings |
| learning_progress_icon_*.webp | Resources/MinikVisuals.xcassets/learning_progress_icon_*.imageset |
| unit tests LearningRulesTest, LearningCodecTest, LearningScreenTest, LearningFocusTest, LearningDetailsTest, LearningProgressTest; device test Round2QaTest (4854356) | Tests/ProductConfigurationTests/LearningProgressTests.swift, ParentEmailRulesTests.swift |

### Shared files changed

- `Sources/MinikActivityHubView.swift`: `Route.learningProgress(fromParentArea:)`; the split once at start;
  `syncLearningRecorder()` (on appear, a learner change, a language change, a word level change);
  `LearningRecorder.practiceVisible` with the game screens; the parents' Progress button and the intro button
  open the screen; `practiceFromLearningProgress(_:)`; the Letter Bridge report; `toyStoreChangeRounds`.
- `Sources/ChildProfileStore.swift`: the English twins are learner keys; the split once; a removed child's
  record is removed; `storedValue(_:of:)` reads another learner's saved value.
- `Sources/ChildProfileViews.swift`: `belowSelector` (the switch, 8 pt under the child's name).
- `Sources/LanguageShellViews.swift`: the intro takes `learnedLanguage`, `onSelectLearnedLanguage` and
  `onLearningProgress` (all optional), and shows the switch and the button under Practice.
- `Sources/RootView.swift`: two QA overlays (Learning Progress, parent email) and the parent email offer.
- `Sources/ParentAreaView.swift`: `ParentEmailEntry`. `Sources/MinikPlusPaywallView.swift`: the offer once the
  free week has started.
- `Sources/ActivityProgress.swift`: `LocalProgressRepository.snapshot(from:)` (another child's charts).
- `Sources/EducationalParentSettings.swift`, `Sources/LanguageAutoLevelProgression.swift`,
  `Sources/ToyStore/ToyStoreHubSupport.swift`, `Sources/LetterBridge/LetterBridgeStorage.swift`: keys through
  `LearningLanguageProgress.key(_:in:)`.
- Game views: `MultipleChoiceView`, `BuildView`, `PairsView`, `TowerView`, `LanguageSoccerView`,
  `ToyStore/ToyStoreGame.swift`, `ToyStore/ToyStoreView.swift` (one report each; the Toy Store's change rounds).
- `Sources/MinikPrettyDesign.swift` (6562fb4), `tools/hebrew-speech/hebrew_speech.py` (one phrase key).
- Both `Localizable.xcstrings` (171 keys each).

## The reporting API (for the new games)

One call per answer, right or wrong, from the game's own code:

```swift
LearningRecorder.record(LearningAnswers.syllablesAnswer(
    count: word.count, chosen: tapped, firstTry: wrongTries == 0, guided: progress.guided,
    hebrew: LearningRecorder.learnsHebrew, englishOnly: LearningRecorder.englishOnly, level: progress.level))
```

- `LearningRecorder.record(_:)` takes a `LearningAnswer?` (nil: nothing to report), files it under the playing
  child in the background and counts it for the day's accuracy card. It does nothing outside Minik Plus and
  Minik Plus English. It never throws and never blocks.
- `LearningRecorder.learnsHebrew`, `.englishOnly`, `.wordLevel`: the context the hub keeps up to date.
- `firstTry`: true only for the child's first answer to this question (each game's rule below). `helped`: a hint,
  the answer shown, or a guided task. Repeating the question is not help.
- `LearningRecorder.practiceVisible(_:)` is already called by the hub for every route; a new game needs nothing
  for the time card.
- A Practice button gives the game a `LearningPracticeRequest` (`learner`, `language`, `game`, `focus`). Add the
  game's `LanguageActivityKind` to `LearningScreen.activity(of:)` and its focus handling to
  `MinikActivityHubView.practiceFromLearningProgress(_:)` (as the Toy Store does). Until then the suggestion opens
  the practice menu.
- A game whose progress should be apart per learning language adds its keys to
  `LearningLanguageProgress.twinnedBaseKeys` and reads them through `LearningLanguageProgress.key(_:in:)`.

## What each new game reports (Android 03112d5 and part 1)

| Game | When Android reports | iOS call | Area / skill / item; `chosen` | firstTry / helped |
|---|---|---|---|---|
| Catch the Letters | every tap on a flying Minik, before it is judged (CatchGameFragment.onFlyerTap) | `catchAnswer(game: .letters, target:, chosenID:, right:, modeHebrew:, isCount: false, isMeet: false, level:, firstTry:, spokenHebrew:, englishOnly:, responseMs:)` | Letters (English card when the game is in English in Minik Plus) / letter_by_ear / the target letter; the letter tapped | `wrongTaps == 0`; responseMs since the task began; the speaker is not help |
| Letter Forms | the same | `catchAnswer(game: .forms, ..., isMeet:)` | Letters / print_cursive (Hebrew) or upper_lower (English) / the letter | `wrongTaps == 0`; helped = the forms' introduction ("meet") task |
| Catch the Numbers | the same | `catchAnswer(game: .numbers, ..., isCount:)` | Math, plus English when heard in English in Minik Plus (not for counting) / number_by_ear or count / the number | `wrongTaps == 0` |
| Catch the Shapes | the same | `catchAnswer(game: .shapes, ...)` | Math (+ English when in English) / shapes / the shape key | `wrongTaps == 0` |
| Big · Small · Equal | a sign dropped in the middle, before it snaps (BigSmallEqualFragment) | `bseAnswer(kind:, answer:, chosen:, firstTry:, level: progress.stage, spokenHebrew:)` | Math / compare / "objects", "numbers" or "big"; wrong: "<right sign>_<sign put>" | `wrongTries == 0`; spokenHebrew = the interface is Hebrew |
| Number Bridge | a brick dropped on a gap (SequenceBridgeFragment.drop) | `bridgeAnswer(cells:, isShapes: false, level:, slot:, chosen:, firstTry:, hebrew:, englishOnly:)` | Math (+ English in English) / number_order ("1-10", "11-20", "21+", "down") or skip_count ("2", "5", "10") | `wrongOnSlot[slot] == 0` (a wrong brick is followed by a hint on that gap) |
| Shape Bridge | the same | `bridgeAnswer(..., isShapes: true, ...)` | Math / patterns / "AB", "AAB", "ABB", "ABC" | the same |
| Clap the Syllables | once per answer button (a wrong one stays tappable a moment: not twice) | `syllablesAnswer(count:, chosen:, firstTry:, guided:, hebrew:, englishOnly:, level:)` | Reading (English card in English) / syllables / the word's count; the count chosen | `wrongTries == 0`; helped = level 1, where Minik claps first |
| Rhymes, Opposites, Odd One Out | every option tapped (WriteScreen.learningChoice with a picture game) | `wordGameAnswer(game: .rhymes / .opposites / .oddOneOut, item: round.answerWord.word, chosen: the option's word, right:, firstTry:, hebrew:, englishOnly:, level: round.tier + 1)` | Rhymes: Reading / rhymes; Opposites, Odd One Out: Words / opposites, odd_one_out (English card in English) | first tap on the question (`learningTries == 0`) |
| Magic Lab (Hebrew) | every option chosen (MagicLabFragment.choose) | `labAnswer(skill:, item:, right:, chosen:, firstTry:, helped:, guided:, level: t.stage)` | Reading / vowels (item a, i, o, e, u) or dagesh, shva, shin_sin, read_words, read_sentences (item = the skill); wrong: the vowel heard, else the option | `wrongTries == 0`; helped = the hint glowed or the speaker read it; guided tasks count as helped |
| English Magic Lab | the same (MagicLabEnglishFragment.choose) | `englishLabSkill(topic:, taskKey:, isWordPicture:)` then `englishLabAnswer(...)` | Minik Plus: English card; Minik Plus English: letters' tasks to Letters, the rest to Reading | the same |
| Minik's Cinema, feelings | the first tap on each feeling for a question (a feeling tried again is not reported) | `cinemaFeelingAnswer(feeling: asked.answer, chosen: view.emotion, firstTry: triedFeelings.count == 1, lang:)` | Feelings / feelings / the feeling; no percent on the screen | first feeling tried |
| Minik's Cinema, story order | each picture dropped on a place (not a place already taken) | `cinemaOrderAnswer(film:, right: result != .wrong, firstTry: picture not tried wrong before, lang:)` | Feelings / story_order / the film id | |

Focused rounds (a560ac0), from a suggestion's Practice, given as `LearningPracticeRequest.focus`:

- Catch the Letters: `focus.items` (one letter, or the two mixed up) and `focus.known` (up to 6 known letters).
  `CatchRules.focusedTask` asks the items in turn for `FOCUS_TASKS = 6` tasks, the pair always flying together
  beside known letters (4 Miniks or more); the child's level only sets the flock's size and is not changed.
  Then the round's own panel says `learningProgress.focus_done` ("כל הכבוד! סיימתם את התרגול!", in the Hebrew
  voice list). Only for letters by ear in the language the child learns now.
- Magic Lab: straight into the topic's tasks (no entry screen, no lesson) when the child reached the topic
  (`focusTopic`: the vowel by its key, or dagesh, shva, shin/sin, words, sentences).
- Toy Store: done (change rounds only, at level 7, nothing saved).

The films card: the hub sets `LearningProgressFilms.progress = { learner in (done, total) }` (films finished in
either language, counted once: `LearningScreen.filmsDone`; `MinikActivityHubView.installLearningProgressFilms`).

English twins the new games add to `twinnedBaseKeys` (Android): catchNumbers, catchShapes, pictureGames,
bigSmallEqual, numberBridge(+Recent), shapeBridge(+Recent), syllables(+Recent), cinema. Catch the Letters and
Letter Forms keep "He" and "En" keys of their own.

## Deliberate differences

- iOS has no old daily statistics: the accuracy and time cards count from this version on.
- Learning Progress is a full-screen route over the sky (Android: a dialog); the panel is at most 95% of the
  screen, so e463e79 (charts window taller than the screen) does not arise. The charts tab shows the chosen
  child's charts (read with `storedValue`).
- Every game Learning Progress can suggest is on the iOS menu since the ports were merged (2026-12-19,
  `LearningScreen.activity(of:)`), so a suggestion's Practice always opens its game.
- A child added while another learns English takes the language in use (the add dialog is modal on iOS).
- 0c470ce: the iOS intro has no trial / code / privacy pills, so nothing to fit.
- 6b3abf6: the iOS Parent Area already scrolls when the screen is short.
- 4854356 and 4b5d331 (device tests) are a unit test and QA scenes on iOS.
- Parent email: App Store wording, the privacy link miniklearn.com/privacy, Escape = skip, the send button keeps
  its colour while sending. The owner needs to register iOS App Check (App Attest) for the endpoint.

## Android bugs fixed on iOS

- Parent email: a skip while a sign-up is still sending no longer shows its answer later in another card.
- An area's details: Big · Small · Equal's items showed their keys ("objects", "numbers", "big") in every
  language (Android LearningTexts.label has no COMPARE case); iOS names them as the suggestion does.

## Hebrew voice

One new spoken text, `learningProgress.focus_done` (Catch's focused round end), added to `PHRASE_KEYS`. Nothing
recorded: `record --dry-run` lists 1 new clip, `he-bd577c358a79.mp3` for "כל הכבוד! סיימתם את התרגול!" (plain:
no imperative, no homograph).

## QA scenes

- `minikqa.learningprogress[.empty|.allgood|.area.<letters|words|reading|math|english|feelings>[.patterns]|.switch|.charts][.en]`
  (`.patterns`: the details scrolled to "Areas to practice"):
  made-up children Noa (Hebrew) and Adam (English) and a made-up record in a temporary folder; nothing real is
  read or changed. `.en` starts on Adam.
- `minikqa.home`: the intro with the switch and the Learning Progress button.
- `minikqa.parentemail.<state>[.parents]`: every state of the dialog, nothing sent.
