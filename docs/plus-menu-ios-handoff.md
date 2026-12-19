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
reminders. Off, code kept: Flash Cards, Mixed Practice (as Android).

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

- **Paywall (44d5719):** `Sources/MinikPlusPaywallView.swift` names the app with `minik.appTitle` (Android
  `app_name_in_app`, the longer name). "Try again" already grows (`minHeight: 44`, no line limit), so Arabic
  is not clipped.
- **Minik misses you (6095509):** `Sources/PlayReminders.swift` (`PlayReminderSchedule`,
  `PlayReminderController`), started from `RootView` when the free week starts. iOS has no repeating
  "every 3 days" trigger, so it keeps 20 one-shot notifications on the 3-day beat from the free week's
  start and schedules them again at every launch; one due within 20 hours of the last launch is skipped
  (Android skips a reminder when the app was opened in the last 20 hours). Texts: `playReminder.title`, `playReminder.text`.
  Device-wide (not per child), as Android. Only the system permission prompt, no screen of its own.
- **Toy Store (a4bbf98, f885564):** speaks the learned language; the whole instruction once per stage and
  level, then the short one; no praise with the encouragement messages off. `Sources/ToyStore/`.
- **Letters Tower (ea668a7):** no "tower completed" praise with the encouragement messages off.
- **30570a4 (no "A new record was saved"):** iOS never showed it; nothing to port.

## Learning Progress (Android 03112d5): what each game reports there

Not ported here (another port owns Learning Progress). On Android:

- Letter Bridge: per slot, the first try: the picture's last letter against the brick.
- Letter Pairs: the first card's letter against the other.
- Letters Tower and Letter Soccer: one answer per word (wrong at the first wrong letter).
- Toy Store: `storeCountAnswer` per Done; `storePayAnswer` per Pay (paying is adding, change is subtracting).
- Clap the Syllables: the word's syllable count against the chosen number (level 1 is guided).
- The WriteScreen games: First Letter pictures and choices, Picture to Word, Word to Picture, Build the
  Word; Rhymes (Reading); Opposites and Odd One Out (Words).
- Tic Tac Toe and Word Memory: nothing.

## Progress keys by learning language (a9a3f88)

PLACEHOLDER-PROGRESS-KEYS

## Deliberate differences

PLACEHOLDER-DIFFERENCES
