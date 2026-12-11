# Toy Store (חנות הצעצועים של מיניק): iOS port handoff

Ported from Android Minik `C:\projects\Minik` at commit **6052005** (Version 1.20.0 (102)). It
includes every Toy Store change in `e59c250~1..6052005`:

- bigger toys on full shelves;
- kinds share shelf rows in the order that needs the fewest rows;
- the level-up window names the new level;
- level 6 pays up to 20 with a coin of 10;
- level 7 is change (subtraction).

Branch `port/toy-store`, made from ios-qa main ae40239a. It has not been compiled yet: there is no
Swift compiler on Windows.

## Files

### Android to iOS

| Android | iOS |
|---|---|
| `toystore/ToyStoreRules.kt` (Toys, HebrewNumbers, StoreRound, OrderLine, CountCheck, ToyStoreRules), `letterbridge/LetterBridgeRules.kt` BridgeProgress | `Sources/ToyStore/ToyStoreRules.swift` (ToyStoreToys, ToyStoreHebrewNumbers, ToyStoreRound, ToyStoreProgress, ToyStoreRules, ToyStoreSeededRandom) |
| `toystore/StoreGeometry.kt`, `letterbridge` Box | `Sources/ToyStore/ToyStoreGeometry.swift` |
| `toystore/StorePainter.kt` (StorePainter, ToyArt), `toystore/StoreViews.kt` (OrderLineView, GreenButton, EquationView, StarPillView, CoinView) | `Sources/ToyStore/ToyStorePainter.swift` |
| `toystore/StorePainter.kt` ToyStoreCardArt | `Sources/ToyStore/ToyStoreCardArt.swift` |
| `StoreViews.kt` RegisterChime, `View.wobble`, the star pop, ConfettiRectView, DecelerateInterpolator, OvershootInterpolator | `Sources/ToyStore/ToyStoreEffects.swift` |
| The TextViews of `fragment_toy_store.xml` (sizes, balanced line breaks, price chips) | `Sources/ToyStore/ToyStoreTextViews.swift` |
| `res/values*/toy_store_strings.xml`, ToyStoreFragment's `numberWord`, `orderPhrase`, `instructionText` and the speech lines | `Sources/ToyStore/ToyStoreCopy.swift` |
| `fragments/ToyStoreFragment.kt` | `Sources/ToyStore/ToyStoreGame.swift` (the model), `Sources/ToyStore/ToyStoreView.swift` (the screen) |
| The intro (VideoPlayer and Skip), LevelUpDialogFragment | `Sources/ToyStore/ToyStoreOverlays.swift` |
| `res/raw/toy_store_intro.mp4` | `Resources/LanguageMedia/toy_store_intro.mp4` (byte-identical) |
| Scoring, the `toyStore_<slot>` progress, PracticeAnalytics | `Sources/ToyStore/ToyStoreHubSupport.swift` |
| (QA only) | `Sources/ToyStore/ToyStoreQAScenes.swift` |
| `test/.../toystore/ToyStoreRulesTest.kt`, `HebrewNumbersTest.kt`, `StoreGeometryTest.kt` | `Tests/ProductConfigurationTests/ToyStoreRulesTests.swift` (rules and Hebrew numbers), `ToyStoreGeometryTests.swift` |
| (new) | `Tests/ProductConfigurationTests/ToyStoreCopyTests.swift`, `ToyStoreEffectsTests.swift` |

### Shared files changed

The edits are kept minimal:

- **`Sources/RootView.swift`:** a 6-line `.overlay` that shows `ToyStoreQAScreen` only when
  `-MinikScreenshotScene minikqa.toystore.<scene>` is given. A normal launch never shows it.
- **`Sources/ChildProfileStore.swift`:** adds `"minik.toy-store.progress.v1"` (`.string`) to
  `ChildProfileStoredKey.learnerKeys`, after the language-auto-progress line. This gives each child
  their own level, as Android's `toyStore_<slot>` does.
- **Both catalogues:**
  - The files are `Resources/Localization/All/Localizable.xcstrings` (11 languages) and
    `Resources/Localization/EnglishOnly/Localizable.xcstrings` (10 languages, without he).
  - Each gets 36 new one-line entries after `"Incorrect, try again"`. No other line changed.
  - The entries are:
    - 26 texts: `toyStore.*`, plus `toyStore.levelUp %lld`, which is Android's
      `plus_game_level_up`;
    - 10 toy plurals: `toyStore.toy.<id> %lld`.
  - The translations come from Android's values-* files. Android's `\n` and its no-break spaces are
    kept, `%1$s` became `%1$@`, and `%d` became `%lld`.
  - es, fr, pt-BR and pt-PT get `many` = `other`, as in the existing entries.
  - `Scripts/validate-localization-catalog.ps1` passes.

`MinikActivityHubView.swift`, `ActivityCatalog.swift` and `project.yml` were not touched.
`Sources/ToyStore` is picked up by the existing `Sources` path. The mp4 is picked up by the existing
`Resources/LanguageMedia` path (Plus targets).

## Wiring it into the hub (not done: the files were off-limits)

Android `ButtonsMenuFragment.setupNewGames` puts the game on the Plus menu. Its card shares the
first games row with Letter Bridge (commit 81f1b67, "Letter Bridge and Toy Store are the first
games row"). It is shown in every Plus flavour: plus, plus-english-only and first-grade-prep (with
its English version), behind `BuildConfig.GAME_TOY_STORE`, which is on in every Plus flavour.

1. **Card.**
   - Picture: `ToyStoreCardArt()`, whose aspect ratio is 640:560.
   - Label: `ToyStoreCopy(locale: interfaceLocaleID).menu`. It has two lines, "Toy\nStore" /
     "חנות\nהצעצועים".
   - Products: `.minikPlus` and `.minikPlusEnglish` only. It is the second card of the first games
     row, after Letter Bridge.
2. **Tap.** This follows Android:
   - Run the Plus access check first (`PlusAccessGate.allowActivity`, which is
     `activitiesAreUnlocked()` on iOS).
   - Then send `minik_practice_selected` (analytics).
   - Then open the game once. Android's `gameIsShown` guard stops a double tap opening two copies.
3. **Route.**
   - Add a hub route, for example `case toyStore(UUID)`, that shows:

     ```swift
     ToyStoreView(onAnswer: recordToyStoreAnswer, onExit: returnToHub).id(launchID)
     ```

   - The view reads `\.interfaceLocaleID`; Android's game follows the app language, not the learned
     language.
   - It needs the full screen. It draws its own sky, which runs under the safe areas, and its own
     close button.
4. **Points and streak.** These happen on every Done and every Pay: Android `scoreCorrect` and
   `scoreWrong`.

   ```swift
   private func recordToyStoreAnswer(_ answer: ToyStoreAnswer) {
       if let reward = ToyStoreRewardMapper.rewardEvent(
           sourceEventID: UUID(), product: configuration.variant, answer: answer, occurredAt: Date()
       ) {
           _ = try? rewardService.process(reward, policy: .androidToyStoreReference)
       }
       refreshLanguageRewardsAfterPlay()
   }
   ```

   `.androidToyStoreReference` gives +1 point and +1 streak for a right answer, and 0 points with the
   streak reset for a wrong one.
5. **Day's outcomes.** Android also calls `incDailyOutcome(correct)` on each Done and Pay. iOS has no
   such counter. If the hub's daily or parent statistics should count the store, feed the same
   `onAnswer` into them.
6. **Practice time.** Android adds the seconds on screen in `onPause`. On iOS, add the new route to
   `practiceIsOnScreen` so that `PracticeTimeClock` runs while the store is open.
7. **Records on close.** Android runs `checkRecordsBeforeClosing` on Close. It checks the score and
   streak records, may ask for a public name, and shows the leaderboard dialog. On iOS, treat the new
   route like `.language` and `.ticTacToe` in `returnToHub` by calling
   `submitLanguageRewardRecordCandidate()`.
8. **Analytics.** Android's PracticeAnalytics sends two events with
   `practice_mode = "TOY_STORE"` and `screen = "TOY_STORE"`:
   - `minik_practice_selected` when the card is tapped;
   - `minik_practice_opened` when the game opens.

   iOS has no analytics SDK; the names are in `ToyStoreAnalytics`.
9. **Progress.** This is already done: `ToyStoreProgressRepository` saves "level,stars,hard" under
   `minik.toy-store.progress.v1`, and ChildProfileStore swaps the value per child.

## Deliberate differences

- **Language.** The screen follows `\.interfaceLocaleID` instead of taking a language parameter, as
  Android follows the app's language.
- **Layout.** It is laid out inside the safe area, at the same proportions (StoreGeometry). The wall,
  floor and sky extend under the notch and the home indicator.
- **Text size.** The texts follow the device's text size up to 2×, like Android's sp. Line breaks
  are balanced as on Android.
- **Confetti.** It is seeded and sized to the screen height. It uses the same colours, rate (120 a
  second, at most 240 at once) and times. Android's random sideways sway is a fixed per-piece sway.
- **Speaker.** The speaker button's glyph is SF Symbols `speaker.wave.2.fill` on the same blue disc.
- **Level-up window.** It follows the existing iOS `LanguageLevelUpView`: Minik's success picture
  instead of Android's "friends" picture, with the same text, sound (`success_in_a_raw_sound`) and
  confetti.
- **Voice.** Speech goes through the app's `InterfaceSpeechPlayer` and
  `InterfaceLocaleID.spokenText(for:)`, so Hebrew uses the recorded Hila clips where they exist and
  the system voice otherwise. As on Android, a language with no installed voice speaks English.
- **Analytics.** Not sent: iOS has no analytics SDK. See the wiring section.

## Android bugs fixed on iOS

1. **A wobble during a wobble left the item tilted.** Android's `View.wobble()` restarts from the
   current rotation, so tapping Done or Pay again mid-wobble left an order line or the equation
   crooked. On iOS each wobble always ends straight.
2. **Done during a drag left the toy floating.** If Done was tapped with a second finger while a toy
   was being dragged, Android left the toy floating and the drag stuck. On iOS, Done cancels the
   drag first, and a drag that ends while the game is busy only puts the toy back.

## What is said, and when (Hebrew)

All spoken text goes through `ToyStoreGame.speak` and then
`InterfaceSpeechPlayer.speak(spoken.spokenText(for:), …)`. Each new line stops the one before, as
Android's `stopSpeaking` does. The instruction and a wrong Pay go through
`InterfaceSpeechPlayer.speak(sentences:…)` instead (see "Recorded Hebrew" below).

### Recorded Hebrew (Hila)

Every Hebrew sentence the store says has a recorded clip in `Resources/HebrewSpeech`
(`tools/hebrew-speech/hebrew_speech.py`, its Toy Store section). `ToyStoreSpeechTests` fails when
one is missing. The owner has not listened to them yet: the check page is
`C:\Users\User\Downloads\minik-hebrew-ios-new-games.html`.

- **A clause is one recording.** Each sentence with a small set of values is recorded whole:
  the 7 fixed sentences, "החבילה עולה X." (2 to 20), "מיניק שילם P. החבילה עולה X." (11), every
  "צריך …" (50), every order phrase alone (50), every wrong change sentence (55) and every
  "P פחות X שווה C. כל הכבוד!" (11).
- **One utterance per sentence.** `ToyStoreSpeech.spokenInstruction` returns the Hebrew instruction
  as sentences: help, list, place; or costs, tap the coins; or paid with, tap the change coin.
  `InterfaceSpeechPlayer.speak(sentences:interfaceLocale:)` queues one utterance per sentence on
  the same `MinikSpeaker`, with `InterfaceSpeechPlayer.sentencePause` before each later sentence
  (`preUtteranceDelay`, which `MinikSpeaker` now keeps for clips too). Other languages still get
  the whole instruction as one utterance.
- **The order list is said from parts** cut out of whole sentences, as on the website bus
  (the minik-hebrew-speech skill, rules.md section 8). The parts are filed under keys of their own,
  so a part is never used for the same words said alone, and the game names them
  (`ToyStoreSpeech.listClipKeys`):

  | key | cut out of | where |
  |---|---|---|
  | `toystore list before and <A>` | `<A> ושלושה כדורים.` | from the start to just before the ו |
  | `toystore list before comma <A>` | `<A>, <B> ושלושה כדורים.` | from the start to 10 ms before B, in the comma's pause |
  | `toystore list middle <B>` | the same sentence | from 10 ms before B to just before the ו |
  | `toystore list end ו<C>` | `שתי סירות ו<C>.` (u-: ושתי, ושני, ושלושה, ובובה, ומכונית, וברווז) or `קובייה גדולה ו<C>.` (ve-/va-) | from where ו<C> starts to the end |

  (`דובים` or `רובוטים` replaces `כדורים` when the list already has balls, and `שתי בובות` /
  `בובה גדולה` replace the lead for boats and blocks.) The cut points come from Azure's word
  timings, refined on the sound by the website's rules. They are kept in
  `tools/hebrew-speech/toy-store-parts.tsv`, made by
  `C:\Projects\Minik-to-IOS\_work\ios-speech-20261211\toy_store_parts.py` (outside the repo).
  The tool records each sentence again and keeps only the part. The parts are 16-bit PCM `.wav`
  files. `MinikSpeaker.speak(_:languageTag:clipKeys:)` joins them into one sound
  (`HebrewRecordedSpeech.joinedWAV`), so nothing opens between two parts of the sentence: two
  players one after the other would leave tens of milliseconds, and an MP3 adds its encoder's
  quiet at both ends. The 200 parts take 10.7 MB (16-bit PCM, 24 kHz); the store's 250 MP3 clips
  take 3.2 MB more. Encoding the parts as ALAC (.caf, on a Mac) and joining them with AVAudioFile
  would about halve the 10.7 MB.
- **A wrong Pay** ("בחרתם X, החבילה עולה Y.") is said from two MP3 halves cut at the comma's pause
  (`toystore wrong pay chose בחרתם X`, `toystore wrong pay costs החבילה עולה Y`; 26 + 19 parts):
  all the pairs would be some 350 recordings, and the join falls in Hila's own pause.
- **How Hila is told to say the store's words** (`TOY_STORE_SAID` in the tool; trying, not yet in
  `respellings.tsv`): עזרו `{ʔiz.ˈʁu}`, הַכְנִיסוּ and לַסַּל with vowel marks, ספרתם `{sfaʁ.ˈtem}`,
  עולה `{ʔo.ˈla}`, מיניק צריך in one tag, דובי `{ˈdu.bi}`, וכדור `{ve.ka.ˈduʁ}`, תופים `{tu.ˈpim}`,
  feminine 10 `{ˈʔe.seʁ}`, 8 `{ʃmo.ˈne}`, and the feminine teens as one word each, X-es-RE.
- Counting into the basket and the coins ("אחת" … "שש", "עשר") use the app's existing clips.

### Number words

`ToyStoreHebrewNumbers.counting(n)` gives the feminine counting form. It is used for prices, coins,
counts and sums:

| n | word | n | word | n | word |
|---|---|---|---|---|---|
| 1 | אחת | 11 | אחת עשרה | 21 | עשרים ואחת |
| 2 | שתיים | 12 | שתים עשרה | 22 | עשרים ושתיים |
| 3 | שלוש | 13 | שלוש עשרה | 23 | עשרים ושלוש |
| 4 | ארבע | 14 | ארבע עשרה | 24 | עשרים וארבע |
| 5 | חמש | 15 | חמש עשרה | 25 | עשרים וחמש |
| 6 | שש | 16 | שש עשרה | 26 | עשרים ושש |
| 7 | שבע | 17 | שבע עשרה | 27 | עשרים ושבע |
| 8 | שמונה | 18 | שמונה עשרה | 28 | עשרים ושמונה |
| 9 | תשע | 19 | תשע עשרה | 29 | עשרים ותשע |
| 10 | עשר | 20 | עשרים | 30 | שלושים |

### Order phrases

`ToyStoreHebrewNumbers.withNoun(n, toy)` builds the order phrases. The number agrees with the noun.
"One" comes after the noun, and 2 is שתי / שני. An order line asks for 1 to 3 of a toy at levels
1-2 and 1 to 5 from level 3.

| toy | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| doll | בובה אחת | שתי בובות | שלוש בובות | ארבע בובות | חמש בובות |
| car | מכונית אחת | שתי מכוניות | שלוש מכוניות | ארבע מכוניות | חמש מכוניות |
| teddy | דובי אחד | שני דובים | שלושה דובים | ארבעה דובים | חמישה דובים |
| ball | כדור אחד | שני כדורים | שלושה כדורים | ארבעה כדורים | חמישה כדורים |
| train | רכבת אחת | שתי רכבות | שלוש רכבות | ארבע רכבות | חמש רכבות |
| block | קובייה אחת | שתי קוביות | שלוש קוביות | ארבע קוביות | חמש קוביות |
| robot | רובוט אחד | שני רובוטים | שלושה רובוטים | ארבעה רובוטים | חמישה רובוטים |
| duck | ברווז אחד | שני ברווזים | שלושה ברווזים | ארבעה ברווזים | חמישה ברווזים |
| drum | תוף אחד | שני תופים | שלושה תופים | ארבעה תופים | חמישה תופים |
| boat | סירה אחת | שתי סירות | שלוש סירות | ארבע סירות | חמש סירות |

**Order lists.** `ToyStoreHebrewNumbers.list` joins the phrases. The last phrase takes the prefix ו
with no space, and the earlier ones are separated by ", ".

| kinds | levels | form |
|---|---|---|
| 1 | 1 | `A` |
| 2 | 2-3 | `A וB` |
| 3 | 4-7 | `A, B וC` |

Example: "שתי בובות ושלוש מכוניות".

### Sentences, in the order a round meets them

1. **The instruction.**
   - When it is said:
     - 0.4 s after each new round;
     - 0.3 s after the intro ends;
     - when the paying stage starts;
     - on the speaker button;
     - on Pay with no coin.
   - The sentences:
     - Counting:
       `עזרו למיניק להכין הזמנה! {list}. הכניסו לסל את הכמות המתאימה.`
     - Paying (levels 1-6):
       `החבילה עולה {price}. לחצו על המטבעות המתאימים כדי לשלם.`
     - Change (level 7):
       `מיניק שילם {paid}. החבילה עולה {price}. כמה עודף מיניק צריך לקבל? לחצו על המטבע המתאים.`
   - Prices by level:

     | level | prices |
     |---|---|
     | 1 | 2-5 |
     | 2 | 2-10 |
     | 3 | 3-10 |
     | 4-5 | 5-15 |
     | 6 | 11-20 |
     | 7 | 5-9 when `{paid}` is עשר; 10 or 15-19 when `{paid}` is עשרים |

2. **Tapping an order line** says its phrase from the order-phrase table, e.g. "שלושה דובים".
3. **Putting a toy in the basket** (tap or drop) says how many of that kind are in the basket now:
   `{n}`, with n = 1 to 6 (at most 6 of a kind stand on the shelf), so אחת … שש. Taking a toy out
   says nothing.
4. **Done.**
   - When the basket is right: `ספרתם נכון!`, then the success sound and a sparkle. The paying stage
     follows 1.3 s later.
   - When the basket is wrong, the gentle answer is the first of these that applies:
     - the first order line that is off: `צריך {withNoun(count, toy)}.` For example, "צריך שלוש
       מכוניות.". The count is 1-5.
     - when only toys that were not ordered are wrong: `רק הצעצועים שבהזמנה נכנסים לסל.`
5. **Tapping a coin** says its value: `{coin}`, so אחת, שתיים, שלוש, ארבע, חמש, and עשר from level
   6. Tapping a coin in a slot takes it out silently.
6. **Pay, when it is wrong.**
   - Paying (levels 1-6): `בחרתם {sum}, החבילה עולה {price}.`
     - `{sum}` is the total of the coins in the slots.
     - It ranges from 1 to 10 at levels 1-2 (2 slots), 1 to 15 at levels 3-5 (3 slots), and 1 to 30
       at level 6 (3 slots with the coin of 10).
   - Change (level 7): `{price} ועוד {given} זה {price+given}, לא {paid}.`
     - It counts up from the price, as a shopkeeper does.
     - `{given}` is the one coin in the slot: 1-5 or 10.
     - `{price+given}` is 6-29, and is never `{paid}`.
     - Example: "חמש עשרה ועוד שלוש זה שמונה עשרה, לא עשרים."
7. **Pay, when it is right.** The register chime plays, the success sound follows 0.35 s later, and
   then come confetti, Minik's jump and the new star. What is said:
   - Paying: `כל הכבוד! עזרתם למיניק לשלם על החבילה!`
   - Change: `{paid} פחות {price} שווה {change}. כל הכבוד!`. The 11 possible sentences are:
     - עשר פחות חמש שווה חמש
     - עשר פחות שש שווה ארבע
     - עשר פחות שבע שווה שלוש
     - עשר פחות שמונה שווה שתיים
     - עשר פחות תשע שווה אחת
     - עשרים פחות עשר שווה עשר
     - עשרים פחות חמש עשרה שווה חמש
     - עשרים פחות שש עשרה שווה ארבע
     - עשרים פחות שבע עשרה שווה שלוש
     - עשרים פחות שמונה עשרה שווה שתיים
     - עשרים פחות תשע עשרה שווה אחת
8. **Level up.** 3.2 s later the next round starts. On a level up the level-up sound and confetti
   play and the window shows `מעולה! עליתם לרמה {n}!`, with a no-break space before n = 2…7. The
   window is not spoken on Android either. The new round's instruction is spoken under it.

The screen texts that are not spoken:

| text | where |
|---|---|
| חנות הצעצועים של מיניק | title |
| סיימתי | Done button |
| תשלום | Pay button |
| בחרתם: | label |
| עודף: | change label |
| השמיעו את ההוראות | speaker, VoiceOver |
| מטבע של {n} | coins, VoiceOver |
| {n} מתוך 3 כוכבים לרמה הבאה | star pill, VoiceOver |
| {toy} בסל | a toy in the basket, VoiceOver |

On the register, a Hebrew screen shows the price as "{price} ₪", as on Android.

## QA scenes

Launch with `-MinikScreenshotScene minikqa.toystore.<scene>`, plus `-AppleLanguages "(he)"` or
`"(en)"`. In the Run Check you can add a wait, for example `minikqa.toystore.done@2`. The rounds are
seeded (seed 7), the game is silent, and progress lives in memory only, so a child's saved level
never changes.

| scene | shows |
|---|---|
| `intro` | the intro video with Skip |
| `order` | level 4 counting: three kinds, empty basket |
| `basket` | level 4: the full order in the basket, before Done |
| `wrong` | level 5 (a kind that is not ordered): one toy short, Done tapped, the line wobbling |
| `pay` | level 3 paying: one coin in the first slot |
| `level6` | level 6: coin row with 10, 10 + 5 in the slots |
| `change` | level 7: "paid − price = ?" with the right change coin in the slot |
| `levelup` | the level-up window ("level 2") over the next round, with confetti |
| `done` | the celebration of a right payment (confetti, Minik's jump, the third star) |
| `card` | the menu card art with its label |

## Not done / to check on a Mac

- **Hub wiring.** All of the wiring section is left undone.
- **Not compiled or run.** Nothing has been compiled or run yet. The first Compile Check and Run
  Check are the real tests.
- **Hebrew fallback font.** Fredoka has no Hebrew letters, so Hebrew falls back to the system's
  Hebrew font, as elsewhere in the app. Check on a screenshot that it comes out bold like Android's.
  If it is regular weight, give `ToyStoreFonts.bold` a cascade list with a bold Hebrew font such as
  `ArialHebrew-Bold`.
- **Hebrew recordings not yet heard.** Hila's clips are recorded (see "Recorded Hebrew"), but the
  owner has not listened yet. On an iPhone, also check that the pause between two sentences
  (`InterfaceSpeechPlayer.sentencePause`) sounds like Hila's own, and that the joined list has no click.
- **Geometry tests.** `ToyStoreGeometryTests` lays out 7,056 screens: 18 screens × 49 rounds × 2
  directions × 2 font sizes × 2 stages. If it is slow in a Debug test run, cut the rounds per level.

## Hub wiring (done)

Done on branch `port/plus-games` on 2026-12-11, with Letter Bridge (see its handoff).

- **Flag.** `ProductConfiguration.showsToyStore`, Android's `GAME_TOY_STORE`: on in Minik Plus and Minik Plus English, off in the other products. When it is off, `ActivityCatalog.isLanguageActivity` leaves the card out of the menu and the hub opens nothing.
- **Kind.** `LanguageActivityKind.toyStore` (`"toyStore"`), the second card of the games section.
  - Its title is the catalog's `toyStore.title`, "Minik's Toy Store".
  - Its subtitle is `toyStore.help`.
  - The card's caption comes from `LanguageMenuAndroidText`, as for the other cards, in all 11 interface languages. It is the same text as `toyStore.menu`.
  - The card's VoiceOver label is the title, Android's contentDescription.
- **Card.** Yellow, with `ToyStoreCardArt()` in the card's art box, in the first games row after Letter Bridge. A card alone in that row takes the row's first place, as on Android.
- **Launch.** The Plus access check runs first. Then `Route.toyStore` opens `ToyStoreView(onAnswer: recordToyStoreAnswer, onExit: returnToHub)`. A second tap while it opens does nothing (Android `gameIsShown`).
- **Points.** `recordToyStoreAnswer` gives the points on every Done and Pay with `.androidToyStoreReference`, as in step 4 above.
- **Practice time and records.** Practice time runs while the store is open. Closing it runs the records check (`submitLanguageRewardRecordCandidate`).
- **Ads.** None. Android's fragment has no ad calls, and the Plus apps show no ads.
- **Day's outcomes.** Not counted. iOS has no `incDailyOutcome`, and the store sends no progress events, so Progress & Statistics does not list it.
- **QA.** `-MinikScreenshotScene minikqa.menu.games` opens the practice menu with the Games section at the top.
- **Tests.**
  - `ActivityCatalogTests.testTheNewPlusGamesLeadTheGamesInBothPlusProductsBehindTheirFlags`
  - `LanguageProductionParityTests` (15 activities)
  - `RewardCoverageTests`
  - The game's row in `docs/language-production-parity-lock.tsv`
- **Still open.** Analytics (iOS has none).
