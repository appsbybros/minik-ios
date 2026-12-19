# Picture games (Rhymes, Opposites, Odd One Out): iOS handoff

Android Minik Plus (C:\projects\Minik, main f322517) commits 4241394 (the games), 9d5a280 (tablet prompt),
bfeebf8 (speaker), 00bbc0a and 5dd4fbc (speech and the encouragement-off timing), a9a3f88 (progress per learned
language), 60be866 / 4c7c1b2 / b3349dc / cfdbf2f / c7c35fc (Hebrew voice). Ported 2026-12-19.

## What the games are

The First Letter Pictures page (Android WriteScreen, Screen.SELECT_FROM_PICTURES) with other questions, no
written word:
- **Rhymes**: a picture at the top is said; the child finds the one of four pictures that rhymes with it.
- **Opposites**: a picture at the top (big, hot, day...); the child finds its opposite.
- **Odd One Out**: no top picture; three of four pictures belong together, the child finds the fourth.

Same board, feedback, sounds, points, streak, Next after a wrong tap and endless rounds as the word pages. The
child's right answers per game set the difficulty (tier 0 below 8, tier 1 from 8, tier 2 from 20), kept per
child and per learned language.

## File map

| File | What |
|---|---|
| Sources/PictureGames/PictureGames.swift | PictureGame (raw values = LanguageActivityKind), PictureGameLanguage, PictureWord, PictureRound (wordsAfterRightAnswer), PictureGameProgress ("r=12;o=3;x=0") |
| Sources/PictureGames/PictureGameBanks.swift | RhymeBank (22 English, 22 Hebrew families), OppositeBank (12 pairs), OddOneOutBank (18 sets, names), PictureGameAssets (Android drawable -> iOS image set) |
| Sources/PictureGames/PictureRoundGenerator.swift | Android PictureRoundGenerator (pick, tiers, distractors, memory of 3 rounds) and PictureGameRandom (SplitMix64, seeded for tests and QA) |
| Sources/PictureGames/PictureGameStorage.swift | PictureGameStoredKeys (`minik.picture-games.progress.v1.he` / `.en`), UserDefaults and memory stores |
| Sources/PictureGames/PictureGameSession.swift | One visit: rounds, progress, the challenge for MultipleChoiceView, what is said |
| Sources/PictureGames/PictureGameProgressReporting.swift | Activity ids, skills, item ids for attempts and rewards |
| Sources/PictureGames/PictureGameView.swift | PictureGameView (the hub's view) and PictureGameCardArt (menu picture) |
| Sources/PictureGames/PictureGameQAScene.swift | QA scenes and PictureGameQAScreen |
| Tests/ProductConfigurationTests/PictureGamesTests.swift | Android PictureGamesTest ported, plus page, speech, storage, reward, pause and recording checks |
| Resources/LanguageActivityArt.xcassets/picture_game_*.imageset | 35 pictures (Android pic_*, broccoli, up, down) |
| Resources/MinikVisuals.xcassets/minik_pretty_menu_{rhymes_en,rhymes_he,opposites,odd_one_out}.imageset | menu card pictures |

Shared files changed (allowed for this port):
- **MultipleChoiceView.swift**: `MultipleChoicePresentation.pictureGame(PictureGame)` (picture answers and prompt,
  `showsPrompt` false for Odd One Out); `MultipleChoiceSpeechScript` / `MultipleChoiceSpokenLine` and the init
  parameter `speechScript` (a game says its own lines instead of the card words); with encouragement off a
  right answer waits for its words (LanguageRightAnswerPause) on every Language choice page.
- **LanguageChoicePage.swift**: no prompt row when `showsPrompt` is false; on iPad a picture game's top picture
  is as big as an answer card (9d5a280), phones keep the 132-point picture slot.
- **LearningSpeech.swift**: `LanguageRightAnswerPause` (0.8 s shortest, 6 s longest, 0.7 s breath),
  `LearningSpeechPlayer.enqueue(_:)`, `isSpeaking`, `waitAfterRightAnswer(answeredAt:saidWords:)`.
- **BuildView.swift**: the same encouragement-off wait after a finished word (Write a Word).

## Hub wiring

See the deliverable `hub-wiring.md` (scratchpad, plus-menu/picture-games). In short:
- `languageDestination`: `case .rhymes, .opposites, .oddOneOut:` ->
  `PictureGameView(game: PictureGame(rawValue: activity.rawValue)!, language: language, onAttempt: { recordLanguageAttempt($0, activity: activity) }, onExit: returnToHub)`.
- LanguageChoiceRewardMapper: add `PictureGameProgressReporting.activityIDs` to `routes` and
  `PictureGameProgressReporting.skills` to `skills` (scored as WriteScreen: clean-run points, -1 for a wrong tap).
- ChildProfileStoredKey.learnerKeys: `PictureGameStoredKeys.hebrewProgress` and `.englishProgress` (strings).
- RootView: `PictureGameQAScene.current` -> `PictureGameQAScreen(scene:configuration:)`.
- Menu: `PictureGameCardArt(game:learnsEnglish:)`; labels `plusMenu.card.*` (the menu's own keys).
- Strings: `pictureGames.rhymes.instruction`, `pictureGames.opposites.instruction`, `pictureGames.oddOneOut.instruction`.

## Speech

- The instruction (interface language, Hila in Hebrew) the first time a game opens; the speaker button says the
  instruction and the top word again (bfeebf8).
- The top word when a round starts (learned language: Hila for Hebrew learners, the English voice for English
  learners).
- A right answer says the tapped picture's word; in Rhymes with encouragement on, the top word and then the
  tapped word (the rhyme), then the encouragement. A wrong tap says the tapped card's word.
- Encouragement off (all Language choice pages and Write a Word): the next word waits until the right answer's
  words were said plus 0.7 s, at least 0.8 s and at most 6 s after the answer (00bbc0a, 5dd4fbc).
- Hebrew recordings: 26 new words and the 3 instructions (deliverable `hebrew-speech.md`): לול `{lul}` and
  ברוקולי `{ˈbʁo.ko.li}` per the owner's Android decisions; homographs of Opposites in IPA; Odd One Out's
  מצאו without the glottal stop (short phrase). טירה keeps its approved `{ti.ˈʁa}`.

## QA scenes

`-MinikScreenshotScene minikqa.picturegames.<rhymes|opposites|oddoneout>.<start|right|wrong>[.he|.en]`:
`start` = the real game, quiet, first round of a new child (seed 20261219); `right` = that round with the right
card green and Minik's jump held at its top; `wrong` = a wrong card red, the try-again Minik and Next. Memory
store, nothing saved, nothing said.

Screens to check: iPhone SE and an iPad, Hebrew and English interface, Hebrew and English words, German or
Portuguese for the longest instruction; Odd One Out (no top picture) and Rhymes on iPad (top picture as big
as a card).

## Deliberate differences

- iOS keeps its standard learned-word voice rate (Android says the game words at 0.85, Hebrew at 1.0).
- The tablet prompt matches the answer card at every iPad size (Android: the sw600dp layouts).
- QA `right` / `wrong` draw the page directly (LanguageChoicePage) in the post-tap state.

## Android bugs not carried over

- Android's wrong tap said the card's word without CatchSpeech.hebrewWordAlone (לול read "lol", ברוקולי with
  the wrong stress on a wrong tap only); iOS has one recording per word, the same for every tap.

## Not done here

- Android's Learning Progress answers (03112d5) are not wired: Rhymes -> READING / RHYMES, Opposites -> WORDS /
  OPPOSITES, Odd One Out -> WORDS / ODD_ONE_OUT; item = the right picture's word, chosen = the tapped card's word
  when wrong, first try or not, language he/en, level = tier + 1.
- The menu (dfa827a) and analytics are the plus-menu port's.
- The Hebrew clips must be recorded (the tool's `record`) and reviewed by the owner.
- Android's generic "Great job! A new record was saved." toast (removed from WriteScreen in 30570a4) never
  existed on iOS: nothing to remove.
