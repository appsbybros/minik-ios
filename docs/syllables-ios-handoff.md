# Clap the Syllables iOS port — 2026-12-19

**Source only. Nothing here has been compiled, run in a Simulator or on a device: there is no Swift compiler on the
Windows machine it was written on. The XCTests were written but not run (the geometry tests were checked against a
Python copy of the layout: 0 failures on every screen and text size they test; the word lists were compared with
Android's by script: identical).** The hub wiring, the catalog strings, the child keys and the Hebrew recordings are
done by the plus-menu branch (see "What the hub must do").

Clap the Syllables ("חלוקה להברות", "מחלקים מילים להברות") is the Minik Plus game in Letters where the child sees a
picture, hears its word and answers how many claps (syllables) it has. Level 1: Minik claps each part with the child
first (the part lights up, a clap sounds, the part is said). Level 2: only the word is said; the parts are clapped
after the answer. Level 3: words of up to 4 parts. Six right answers at the first try fill the star pill and move up;
after level 3 comes the mix (1 to 4 parts), where a full pill gives confetti.

Android reference: Minik Plus `C:\projects\Minik` main `f322517` (2f22350, 90e94c1, the German wording of 9d5a280,
the Syllables part of 30570a4, the owner's word decisions of 4c7c1b2 and b3349dc, the progress key of a9a3f88).
Branch `port/plus-menu` (worktree `C:\Projects\Minik-to-IOS\wt-plus-menu`).

## File map

| Android (`app/src/main/...`) | iOS |
| --- | --- |
| `java/.../syllables/SyllableRules.kt` (SyllableWord, SyllableWords, SyllableProgress, SyllableRules) | `Sources/Syllables/SyllablesRules.swift` (+ `SyllablesWords.hebrewSpeech`: how iOS says each Hebrew word) |
| `java/.../syllables/SpeechChain.kt` | `SyllablesSpeechChain` in `SyllablesRules.swift` |
| `java/.../syllables/SyllableGeometry.kt` | `Sources/Syllables/SyllablesGeometry.swift` |
| `java/.../syllables/SyllableViews.kt` (SyllableWordView, ClapAnswerView, ClapBurstView) and `bigsmallequal/BseViews.kt` BseStarPillView(6) | `Sources/Syllables/SyllablesPieces.swift` (+ `SyllablesGlyphs`, CoreText outlines for ink-centred text) |
| `java/.../syllables/SyllablesCardArt.kt` | `Sources/Syllables/SyllablesCardArt.swift` (`SyllablesCardArt(hebrew:)`) |
| `java/.../fragments/SyllablesFragment.kt` | `SyllablesGame.swift` (the game), `SyllablesView.swift` (the screen), `SyllablesAudio.swift` (TextToSpeechManager and SoundPool), `SyllablesStorage.swift` (per child and learning language), `SyllablesProgressReporting.swift` (scoreCorrect, scoreWrong, incDailyOutcome) |
| `LevelUpDialogFragment` with `plus_game_level_up` / `syllables_finished`, `ConfettiRectView` | the Toy Store's `ToyStoreLevelUpView(message:onClose:)` and `ToyStoreConfettiView` (reused, unchanged) |
| `res/values*/syllables_strings.xml` | `strings.json` of the deliverables (5 keys; the menu's two are the plus-menu branch's) |
| `res/raw/syllables_clap.mp3` | `Resources/LanguageMedia/syllables_clap.mp3`, byte for byte (2865 bytes, git blob `12a52c42…8f1f58`, sha256 `1734b5ba…7df567`) |
| `test/.../syllables/SyllableRulesTest.kt`, `SyllableGeometryTest.kt`, `SpeechChainTest.kt` | `Tests/ProductConfigurationTests/SyllablesRulesTests.swift`, `SyllablesGeometryTests.swift`, `SyllablesSpeechChainTests.swift`, plus `SyllablesHubTests.swift` |
| `androidTest/.../SyllablesQaTest.kt` | `Sources/Syllables/SyllablesQAScene.swift` (QA scenes) |

No shared file was changed by this port.

## What the hub must do

The details, with code, are in the deliverable `hub-wiring.md`. In short:

1. `languageDestination(for: .syllables, language:)` shows
   `SyllablesView(language: configuration.fixedLearnedLanguage ?? language, onAttempt: recordSyllablesAttempt, onExit: returnToHub)`.
2. `recordSyllablesAttempt` sends `SyllablesProgressReporting.attemptData(for:)` to `recordLanguageAttempt(_, activity: .syllables)`;
   the reward handler adds `SyllablesRewardMapper.rewardEvent(for:)` with `RewardPolicy.androidSyllablesReference`
   (+1 point and the streak for a right answer; 0 and the streak ended for a wrong one).
3. `ChildProfileStoredKey.learnerKeys(for:)` adds `SyllablesStoredKeys.learnerKeys` (progress and recent words, `.he` and `.en`).
4. RootView shows `SyllablesQAScreen(scene:configuration:)` when `SyllablesQAScene.current` is set (Language apps).
5. The catalogs get `strings.json`'s keys; tools/hebrew-speech gets the additions of `hebrew-speech.md`, then
   `record --dry-run` (93 new clips expected) and `record`.

## How it plays (Android's flow, timings in seconds)

- A new word: the counts 1...max come in shuffled rounds (never three in a row), a word not among the last 10; the card
  grows in (0.26, overshoot 1.4). 0.45 later the word is said (the first word of a visit after the instruction; at
  level 1 then its parts are clapped: split 0.26, 0.28 wait, each part lit + clap + 0.11 + said, 0.22 between).
- A right answer: green and a pop, success_sound, the point, the star (first try only), the parts clapped once more
  (unless they are already apart), then 1.1 later the next word. A full pill: confetti 2 s + success_in_a_raw_sound
  (mix), or the level-up message with confetti 2.5 s + the same sound (level 2, 3, and "finished" after level 3);
  closing the message says the instruction and the word 0.3 later.
- A wrong answer: red and a shake (0.38), faded after 0.7, the streak ends; 0.45 later the hint: the word and its parts
  slowly (rate 0.8, 0.42 between parts).
- Every speech-and-claps run is a chain (`SyllablesSpeechChain`); a newer run cancels the older one's steps, and every
  wait has a longest time (part 2.4, word 3.5, instruction 8), so a voice that never reports its end cannot stop the game.

## Decisions (iOS differs from Android on purpose)

- **Hebrew speech by Hila.** The whole word is the vocabulary's word (its approved clip, as every other game says it:
  כלב, טירה `{ti.ˈʁa}`, קיווי), not Android's pointed spelling for Google's voice (many of those, e.g. דּוֹב, שֻׁלְחָן,
  טִירָא, have no clip). Each part is its own recorded sound (`syllables part <sound>`, 91 sounds, IPA one syllable
  each), because the plain clip key drops the vowel marks (כה = ke and ka). Android's `say` spellings stay as the
  device voice's fallback. Kiwi's second part is "vi" (Hila's קיווי is "kivi"; Android's Latin "wi" matched Google's
  English "kiwi"). English is said by the device's voice with Android's respelled parts, as on Android.
- **Progress keys** `minik.syllables.progress.v1.he/.en` and `minik.syllables.recent.v1.he/.en` (Android keeps both per
  child and per learning language).
- **The title** in the game's panel is `plusMenu.title.syllables` (the menu's one-line name, Android syllables_title).
- **The level-up message** reuses the Toy Store's card (a message parameter, no sound of its own); the game plays the
  sound and the confetti, as SyllablesFragment does.

## Android bugs not carried over

1. The first speech of a word (0.45 s after it appears) was not tied to its chain: a right answer within 0.45 s had its
   claps cancelled by it, `answered` stayed true and the next word never came. Now guarded
   (`SyllablesSpeechChainTests.testARightAnswerBeforeTheWordIsSaidStillClapsAndGoesOn`).
2. The 0.25 s step between the instruction and the word was not tied to its chain either (a tap in it could have the
   word and its claps said over the new run). Now guarded.
3. A second tap on an answer still red from a wrong tap counted another wrong answer (streak, daily count, the hint
   again). It is ignored, as a faded (tried) answer is.
4. The star pill's VoiceOver label said "of 3 stars" (letter_bridge_stars) though the pill has 6: new key
   `syllables.stars %lld`.

## QA scenes

`-MinikScreenshotScene minikqa.syllables.<state>[.he|.en][.l1|.l2|.l3|.mix]`, states `start`, `clap`, `wrong`, `right`,
`full`, `levelup`, `finished`, `card`. Fixed seed 20261219, memory store (nothing saved), nothing said, no timers.

## Learning Progress (Android 03112d5, not ported)

Android records one answer per button (not again while it is red): game SYLLABLES, area reading, skill SYLLABLES,
item = the word's number of parts, right = the chosen number is the word's, first try, helped = guided (level 1),
language he/en, chosen = the wrong number (none when right), level. `SyllablesAttempt` carries all of it
(word, chosen, isCorrect, attemptIndex, level, guided) for when iOS has Learning Progress.

## Risky Swift spots (to look at first when it compiles)

- Closures of plain `() -> Void` type that call `@MainActor` methods (`SyllablesSpeechChain.guarded { self?.… }`), as
  Letter Bridge's `speakInterface { self?.playVideo() }`; Swift 6 mode would reject them (the project is Swift 5).
- `SyllablesGlyphs`: Hebrew with vowel marks outlined from CoreText runs in the system font's Hebrew fallback; check
  that the marks are placed (QA `start.he`, `clap.he`).
- `ToyStoreLevelUpView(message:) { … }` uses its memberwise initializer from another file, as ToyStoreView does.
- `SyllablesScreen` reads `game` properties in helper functions (as LetterBridgeScreen).
