# Plus catch area: iOS port handoff (2026-12-19)

Android Minik Plus 1.21 to 1.25 (`C:\projects\Minik`, main `f322517`, Version 1.25.0) on iOS Minik Plus and Minik
Plus English. Branch `port/plus-catch` (from `port/plus-games` 80f573c9). Each game has its own handoff with the
file map, the hub wiring in detail, the deliberate differences, the Android bugs fixed and the QA scenes:

| Games | Android commits | Folder | Handoff |
|---|---|---|---|
| Catch the Letters, Letter Forms (print/cursive or LOWER-UPPER), Catch the Numbers, Catch the Shapes | b2cfe35, 8f73d09, 2f90e15, 4d0a9ca, 8417d31 | `Sources/CatchGame` | `docs/catch-games-ios-handoff.md` |
| Big · Small · Equal | 81a1d4d, 60a0d89 | `Sources/BigSmallEqual` | `docs/big-small-equal-ios-handoff.md` |
| Number Bridge, Shape Bridge (and Letter Bridge's short praise) | ff0c637, 48c6891, 4b834e9 | `Sources/SequenceBridge`, `Sources/LetterBridge` | `docs/sequence-bridge-ios-handoff.md`, `docs/letter-bridge-ios-handoff.md` (2026-12-19 section) |
| Their Hebrew voice | 60be866, fc2ac27, d626b07, 4c7c1b2, b3349dc, cfdbf2f, c7c35fc, 73c1a3a | `tools/hebrew-speech/hebrew_speech.py` (plus-catch block) | below |

Every game keeps each child's place apart per learned language (Android a9a3f88): `minik.<game>.progress.v1.<he|en>`.

## Shared files touched

- `Sources/RootView.swift` (+2 lines): one overlay, `PlusCatchQAOverlay`, shows the QA scenes `minikqa.catch.*`,
  `minikqa.bse.*`, `minikqa.numberbridge.*`, `minikqa.shapebridge.*` over everything (as the Toy Store's QA overlay).
- `Sources/ChildProfileStore.swift` (1 line): `+ PlusCatchGames.learnerKeys` (18 keys) at the end of `learnerKeys(for:)`.
- `Resources/Localization/All` and `EnglishOnly/Localizable.xcstrings`: new one-line entries only, in three blocks:
  `catchGame.*` after "First Letter Pictures %@", `bigSmallEqual.*` after "Math Cards / Facts Table",
  `sequenceBridge.*` after "Tie game!". `Scripts/validate-localization-catalog.ps1` passes (982 keys).
- `tools/hebrew-speech/hebrew_speech.py`: one block (`PLUS_CATCH_*`, `plus_catch_texts`, `catch_game_texts`) and two
  lines in `collect()`. Nothing recorded; `recorded.json`, `texts.tsv`, `overrides.tsv`, `respellings.tsv` unchanged.
- Letter Bridge's own files (`Sources/LetterBridge`): the short praise and the shared bridge pieces (4b834e9, ff0c637).

## What the hub must still do (the menu helper's part)

The games open only from their QA scenes today. Android's menu (`PlusMenu.kt`, `PlusMenuLook.kt` at f322517), with
every flag on in Minik Plus and Minik Plus English (`PLUS_FEATURES`: GAME_CATCH_LETTERS, GAME_LETTER_FORMS,
GAME_CATCH_NUMBERS, GAME_CATCH_SHAPES, GAME_BIG_SMALL_EQUAL, GAME_NUMBER_BRIDGE, GAME_SHAPE_BRIDGE):

| Category | Order (Android) | Card | Art | Label / VoiceOver (catalog keys) | Opens |
|---|---|---|---|---|---|
| Letters | LETTERS_INTRO, **CATCH_LETTERS**, [**LETTER_FORMS** here for an English learner], FIRST_LETTER_PICTURES, FIRST_LETTER_CHOICES, LETTER_PAIRS, LETTER_BRIDGE, RHYMES, SYLLABLES, [**LETTER_FORMS** here for a Hebrew learner] | Catch the Letters lavender; Letter Forms peach | `CatchCardArt(game:learnsEnglish:)` | `CatchGameCopy(locale:).menuLabel(mode)` / `.title(mode)` | `CatchGameView(game: .letters / .forms, ...)` |
| Math | **CATCH_NUMBERS**, **NUMBER_BRIDGE**, **SHAPE_BRIDGE**, **BIG_SMALL_EQUAL**, TOY_STORE, **CATCH_SHAPES** | pink, blue, mint, lavender, (Toy Store), peach | `CatchCardArt`, `SequenceBridgeCardArt(kind:)`, `BigSmallEqualCardArt` | `catchGame.*Menu`, `sequenceBridge.numbers.menu` / `.shapes.menu`, `bigSmallEqual.menu`; titles `.title` | `CatchGameView`, `SequenceBridgeView(kind:)`, `BigSmallEqualView` |

None of these games is in the Games section on Android. Each launch: the Plus access gate first, then the second-tap
guard (Android `gameIsShown`), then the view full screen with `fixedLearnedLanguage ?? selectedLanguage`; attempts go
to `recordLanguageAttempt` through each game's `*ProgressReporting.attemptData`, rewards through its `*RewardMapper`
(+1 point and the streak when right, 0 and the streak ends when wrong); practice time while open; the records check
on close, without the general "new record saved" message (Android 30570a4). Each game's handoff has the exact code.

## Learning Progress (wired on trial/merge-all, 2026-12-19)

The hub records every answer through `LearningGameReports` (`catchAnswer`, `bigSmallEqualAnswer`,
`sequenceBridgeAnswer`), and Catch the Letters plays Learning Progress's focused round with its end panel
(`CatchGame.focus`, `CatchPanelKind.focusEnd`: "again" or "continue level N"; QA `minikqa.catch.letters.focus` and
`.focusend`). What Android reports for each answer, and the iOS value that carries it:

- Catch games (856ec95, a560ac0): every tap; `CatchLearningAnswers.answer(...)`: games catch_letters, letter_forms,
  catch_numbers, catch_shapes; skills letter_by_ear, print_cursive / upper_lower, number_by_ear / count, shapes.
  The focused round (rules and end panel) is ported.
- Big · Small · Equal (856ec95): every sign put in the middle square; `BigSmallEqualAttempt` (big_small_equal,
  MATH, COMPARE, item objects / numbers / big_numbers, chosen "<answer>_<chosen>").
- Number and Shape Bridge (03112d5): every brick dropped on a gap; `SequenceBridgeProgressReporting.learningAnswer`
  (NUMBER_BRIDGE: NUMBER_ORDER 1-10 / 11-20 / 21+ / down, SKIP_COUNT 2 / 5 / 10; SHAPE_BRIDGE: PATTERNS AB / AAB /
  ABB / ABC).

## Hebrew voice

`hebrew_speech.py record --dry-run` lists 371 new clips, none recorded again, none deleted: every sentence of the
four catch games (each letter, number 1-99 and shape inside its sentence, Android c7c35fc), the bridges' four
instructions, Big · Small · Equal's four, and the numbers 0-100 the Number Bridge says (the same texts as Math Plus's
number clips, which could be copied instead of recorded). The owner's word decisions from Android's voice rounds and
rules.md are in `PLUS_CATCH_SAID` (trying: not on a check page yet). Until the clips exist, the device voice says
these texts. The owner has not heard טרפז (tra-PEZ) on either platform.
