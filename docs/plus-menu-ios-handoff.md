# The Plus menu by categories and its new practices: iOS port handoff

Ported from Android Minik `C:\projects\Minik` (main f322517, Version 1.25.0 (107)), branch `port/plus-menu`
(made from `port/plus-games` 80f573c9). It covers Android 1.21 to 1.25 for the Plus menu and these
practices: Rhymes, Opposites, Odd One Out, Clap the Syllables, the Toy Store and Letters Tower changes, the
paywall's longer name and "Minik misses you".

## The menu (Android dfa827a)

| Android | iOS |
|---|---|
| `menu/PlusMenu.kt` (PlusMenuSection, PlusPractice, PlusMenu.groups) | `Sources/ActivityCatalog.swift`: `enum PlusMenu` (the categories and their practices) and `ActivityCatalog.languageSections(for:learnsEnglish:)` (switches, empty categories dropped) |
| `menu/PlusMenuSwitches.kt`, `PLUS_FEATURES` in `app/build.gradle.kts` | `Sources/ProductConfiguration.swift`: `PlusFeature`, `PlusFeature.onInPlusApps`, `ProductConfiguration.plusFeatures`, `isOn(_:)`, `setting(_:on:)` |
| `menu/PlusMenuLook.kt` (section pills and icons, card colours, captions) | `Sources/LanguageShellViews.swift` `LanguageMenuView` (`sectionLook`, `sectionIconName`, `cardTint(for:inGames:)`, `menuCaption`, `menuArtworkName`) and `Sources/MinikPrettyDesign.swift` (the three new pills and the art names) |
| `item_plus_menu_section.xml`, `item_plus_menu_card.xml`, `ButtonsMenuFragment.buildPlusMenu` | `LanguageMenuView`: two cards a row per category; a lone last card keeps the column width and takes the row's first place |
| `menu_icon_123`, `menu_icon_magic(_he)`, `menu_icon_thinking` | `Resources/MinikVisuals.xcassets/minik_pretty_menu_icon_{123,magic,magic_he,thinking}.imageset` (PNG from the webp; rows in `docs/minik-pretty-asset-provenance.tsv`) |

Switches on in both Plus apps: Letter Bridge, Toy Store, Rhymes, Opposites, Odd One Out, Syllables, play
reminders (now the practice reminders). Off, code kept: Flash Cards, Mixed Practice (as Android).

### Adding a game that another port brings (insertion points)

1. `PlusFeature`: a case, and add it to `onInPlusApps` when the game is ready.
2. `LanguageActivityKind`: a case with `titleKey`, `symbolName`, `theme`, and `plusFeature` returning the new case.
3. `PlusMenu` in `Sources/ActivityCatalog.swift`: replace its `// <- PlusPractice.X` marker with the case
   (CATCH_LETTERS, LETTER_FORMS twice, MAGIC_LAB, CATCH_NUMBERS, NUMBER_BRIDGE, SHAPE_BRIDGE, BIG_SMALL_EQUAL,
   CATCH_SHAPES, CINEMA). A category with nothing switched on (Learning to Read today) is not shown.
4. `LanguageMenuView`: `cardTint` (Android `PlusMenuLook.background`), the art (`tileArtwork` or
   `menuArtworkName`), the caption, `opensOverMenu` if it opens as a full screen.
5. `MinikActivityHubView.languageDestination`: the route to the game's view.
6. Tests: `ActivityCatalogTests.testThePlusMenuHasAndroidsCategoriesWithTheCopiedGames` and
   `LanguageProductionParityTests` list the menu card by card.

## Other parts

- **Paywall (dfa827a, 44d5719):** `Sources/MinikPlusPaywallView.swift` names the app with `minik.appTitle`
  (Android `minik_app_title`, the longer name). "Try again" already grows (`minHeight: 44`, no line limit), so Arabic
  is not clipped.
- **Practice reminders (1d6f312, the owner's spec of 2026-12-23):** they replaced "Minik misses you" (6095509) and,
  in the two Plus apps, the weekly learning reminder. The rules are `Sources/PracticeReminderRules.swift` (a port of
  Android `ReminderRules.kt`, with `plan`); `Sources/PracticeReminders.swift` has `PracticeReminderController`,
  the store, the notification service and delegate; `Sources/PracticeRemindersEntry.swift` is the Parent Area's switch
  and time. iOS cannot run code at the chosen time, so at every app open, background, game screen closed, time-zone or
  clock change, and switch or time change, the pending ones are removed and the coming days (at most 30) scheduled
  again as one-shot calendar notifications with floating date components, decided with the same rules as if the
  child practised no more, and none while the app is locked (Android e0ed9ec: before the free week, or after it with
  nothing bought; during it, only the days up to its end, `MinikCommerceController.playableUntil`; a purchase or the
  week's start plans again). The first-launch prompt and a tapped progress message wait for the home screen
  (`MinikActivityHubView.waitForHomeForPracticeReminders`). Device-wide (not per child), as Android. Texts:
  `practiceReminders.*`; the Hebrew sentences are in the All catalog only. The free week no longer asks.
  `playReminder.title` and `playReminder.text` stay in the catalogs, unused.
- **Toy Store (a4bbf98, f885564):** speaks the learned language; the whole instruction once per stage and
  level, then the short one; no praise with the encouragement messages off. `Sources/ToyStore/`.
- **Letters Tower (ea668a7):** no "tower completed" praise with the encouragement messages off.
- **30570a4 (no "A new record was saved"):** iOS never showed it; nothing to port.

- **The games:** `docs/syllables-ios-handoff.md` (Clap the Syllables) and `docs/picture-games-ios-handoff.md`
  (Rhymes, Opposites, Odd One Out).
- **QA scenes:** `minikqa.menu` and `minikqa.menu.<letters|words|math|thinking|games>` (the menu scrolled to
  that category), `minikqa.syllables.*`, `minikqa.picturegames.*`.

## The other ports' games on the menu (trial/merge-all, 2026-12-19)

Catch the Letters, Letter Forms, the Magic Lab, Catch the Numbers, the Number Bridge, the Shape Bridge,
Big · Small · Equal, Catch the Shapes and Minik's Cinema are `LanguageActivityKind` cases with their `PlusFeature`
switches (on in both Plus apps), in Android's places in `PlusMenu` (Letter Forms after Catch the Letters for a child
who learns English, last in Letters for one who learns Hebrew), with Android's card colours, captions, VoiceOver
names and code-drawn art in `LanguageMenuView`. Each opens full screen on the `.language` route
(`MinikActivityHubView.languageDestination`): points and streak through its reward mapper, Progress & Statistics
through `recordLanguageAttempt` (the Magic Lab and the Cinema: points and streak only, as their ports left them),
the records check on close, and Learning Progress through `LearningGameReports`. A Learning Progress suggestion's
Practice opens every game; Catch the Letters and the Hebrew Magic Lab play their focused rounds
(`CatchGame.focus`, QA `minikqa.catch.letters.focus` / `.focusend`; `MagicLabView(focusTopic:)`).

## Learning Progress (Android 03112d5): what each game reports there

Wired on trial/merge-all (`LearningGameReports`: the picture games through `choiceAnswer`, Clap the Syllables in
`recordSyllablesAttempt`). On Android:

- Letter Bridge: per slot, the first try: the picture's last letter against the brick.
- Letter Pairs: the first card's letter against the other.
- Letters Tower and Letter Soccer: one answer per word (wrong at the first wrong letter).
- Toy Store: `storeCountAnswer` per Done; `storePayAnswer` per Pay (paying is adding, change is subtracting).
- Clap the Syllables: per answer button, game SYLLABLES, area reading, skill SYLLABLES, item = the number of
  parts, right or wrong, first try, helped = guided (level 1), language, the chosen number when wrong, level.
  `SyllablesAttempt` already carries every field.
- The WriteScreen games: First Letter pictures and choices, Picture to Word, Word to Picture, Build the
  Word. Rhymes reports READING/RHYMES, Opposites WORDS/OPPOSITES, Odd One Out WORDS/ODD_ONE_OUT: item = the
  right picture's word, chosen = the tapped word when wrong, first try, language, level = tier + 1.
- Tic Tac Toe and Word Memory: nothing.

## Progress keys by learning language (a9a3f88)

New progress is kept per child (ChildProfileStoredKey.learnerKeys) and per learning language:

- Clap the Syllables: `minik.syllables.progress.v1.he` / `.en` and `minik.syllables.recent.v1.he` / `.en`.
- Picture games: `minik.picture-games.progress.v1.he` / `.en`.

Not split yet (whoever ports a9a3f88 with its one-time copy of a child's progress): the Toy Store
(`minik.toy-store.progress.v1`) and Letter Bridge (`LetterBridgeStoredKeys`) keep one key for both learning
languages; Android keeps `toyStoreEn_<slot>` and `letterBridgeEn_<slot>` apart. The practice reminders are
device-wide on both platforms.

## Deliberate differences

- Practice reminders: up to 30 one-shot notifications planned ahead and planned again at every launch (and the
  other moments above) instead of a WorkManager run at the chosen time. The sentence is the notification's body,
  with no title (iOS cuts a title to one line). A reminder that comes while the app is in front is not shown and does
  not count as sent (Android posts none then).
- The new category pills are darker than Android's (white title at 3:1 or more), as the older iOS pills are.
- Mixed Practice and Flash Cards are no longer production activities on iOS (they are not in the menu);
  their code and tests stay.
- Clap the Syllables: every part is its own Hila clip (Android's part spellings are only the device-voice
  fallback); kiwi's second part is "vi" (Hila says קיווי "kivi"; Android had "wi").
- Picture games: the iOS speech rate stays standard (Android 0.85, Hebrew 1.0).
- No PracticeAnalytics for the new games (iOS has no analytics for them).

## Android bugs fixed on iOS

- Clap the Syllables: a right answer within 0.45 s of a new word cancelled the claps and the next word never
  came; the step after the instruction was not tied to its chain; a second tap on a still-red wrong answer
  counted again; the star pill's VoiceOver said "of 3 stars" with 6 stars.
- Picture games: a wrong tap said the Hebrew word without `hebrewWordAlone` (לול as "lol").

## Hebrew to record (Hila)

133 clips: 11 Toy Store change equations, Clap the Syllables (91 parts, 2 instructions) and the picture
games (3 instructions, 26 words). `ToyStoreSpeechTests.testEveryAnswerIsRecorded`,
`PictureGamesTests.testEveryHebrewWordAndInstructionIsRecorded` and the Syllables part test wait for them.
