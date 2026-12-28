# Letter Bridge iOS port — 2026-12-11

**Source only. Nothing here has been compiled, run in a Simulator or on a device: there is no Swift compiler on the Windows machine it was written on. The XCTests were written but not run (the geometry tests were checked against a Python copy of the layout: 0 failures).** The game is not on the menu yet: the hub wiring below is still to do.

Letter Bridge ("גשר האותיות של מיניק") is the Minik Plus game where the child drags each picture's last letter (Hebrew final forms included) onto the bridge under it. A full bridge plays Minik crossing it, then a new bridge comes. Levels 1 to 5; three good bridges move up, two hard ones in a row move down.

Android reference: Minik Plus `C:\projects\Minik` commit `6052005` (version 1.20.0). Branch `port/letter-bridge`, from ios-qa main `ae40239a`.

## File map

| Android (`app/src/main/...`) | iOS |
| --- | --- |
| `java/.../letterbridge/LetterBridgeRules.kt` (BridgeWords, BridgeRules, BridgeRound, BridgeProgress) | `Sources/LetterBridge/LetterBridgeRules.swift` |
| `java/.../letterbridge/BridgeGeometry.kt` | `Sources/LetterBridge/LetterBridgeGeometry.swift` |
| `java/.../letterbridge/BridgeScene.kt` (BridgePainter, the card drawable) and `res/drawable/ic_star_soft.xml` | `Sources/LetterBridge/LetterBridgePainter.swift`, `Sources/LetterBridge/LetterBridgeCardArt.swift` |
| `java/.../letterbridge/BridgeViews.kt` (BrickView, PictureCardView, StarPillView, TrayHolesView) | `Sources/LetterBridge/LetterBridgePieces.swift` |
| `java/.../fragments/LetterBridgeFragment.kt` | `LetterBridgeGame.swift` (the game), `LetterBridgeView.swift` (the screen), `LetterBridgeMotion.swift` (animators and interpolators), `LetterBridgeAudio.swift` (TextToSpeechManager and SoundPool), `LetterBridgeStorage.swift` (letterBridge_<slot> and letterBridgeRecent_<slot>), `LetterBridgeProgressReporting.swift` (scoreCorrect, scoreWrong, incDailyOutcome) |
| `LevelUpDialogFragment` with `plus_game_level_up` | `Sources/LetterBridge/LetterBridgeLevelUpView.swift` |
| `res/values*/letter_bridge_strings.xml`, `plus_games_strings.xml` | `Resources/Localization/All` and `EnglishOnly/Localizable.xcstrings` (8 new keys) |
| `res/raw/letter_bridge_success.mp4`, `minik_claps.mp3` | `Resources/LanguageMedia/` (byte for byte; sha256 `97e5738c…0a75` and `65351faa…7c889b`, both from Android commit `785eb70`). `success_sound.mp3` and `success_in_a_raw_sound.mp3` were already there. |
| Since 2026-12-28 (the owner: the video in English, Hebrew only for a Hebrew interface, never Hebrew in English Only): `src/hebrew-media/res/raw/letter_bridge_success_hebrew.mp4` (the Hebrew video above, renamed) and `src/main/res/raw/letter_bridge_success_english.mp4` (the owner's English video, sha256 `765c66ae…eb77b2`), chosen by `letterbridge/BridgeVideo.kt` | `Resources/LanguageMedia/letter_bridge_success_hebrew.mp4` (Minik Plus only) and `letter_bridge_success_english.mp4` (both apps), byte for byte; chosen by `Sources/LetterBridge/LetterBridgeVideo.swift`. The silent copy in `Resources/EnglishOnly` is gone. |
| `test/.../letterbridge/BridgeRulesTest.kt`, `BridgeGeometryTest.kt`, `BridgeWordsTest.kt` | `Tests/ProductConfigurationTests/LetterBridgeRulesTests.swift`, `LetterBridgeGeometryTests.swift`, `LetterBridgeWordsTests.swift` (plus `LetterBridgeHubTests` in the last file) |
| (none) | `Sources/LetterBridge/LetterBridgeQAScene.swift` (QA scenes) |

Shared files changed (all small):

- `Sources/RootView.swift` (+3 lines): it shows the QA scene in place of the hub.
- `Sources/ChildProfileStore.swift` (+3 lines, 1 changed): it adds the game's two keys to `learnerKeys(for:)`, so each child keeps its own level.
- `Resources/Localization/All/Localizable.xcstrings` and `EnglishOnly/Localizable.xcstrings` (+8 lines each): new entries only. Every other byte is unchanged. EnglishOnly has the same keys, without `he`.
- `tools/hebrew-speech/hebrew_speech.py` (+4 lines): the two spoken sentences are added to `PHRASE_KEYS`. Nothing was recorded.

`docs/language-feedback-audio-provenance.tsv` is not changed. Its audit requires exactly its four rows, so the provenance of `minik_claps.mp3` is recorded here.

## What the hub must do

1. **Activity kind.**
   - Add `LanguageActivityKind.letterBridge` with raw value `"letterBridge"`, so that `recordLanguageAttempt` builds the activity id `language.letterBridge`, the id `LetterBridgeProgressReporting.activityID` expects.
   - Its title key is `"Letter\nBridge"`, which is Android `letter_bridge_menu`. The key is in the catalogs and contains a real line break.
   - Add the kind to `productionKinds`, and to the `rewarded` set in `Tests/ProductConfigurationTests/RewardCoverageTests.swift` (`testProductionLanguageRewardCoverageMatchesAndroidObservedActivities`).
2. **Menu card.**
   - Shown in Minik Plus and Minik Plus English only. Android shows it when `DeviceStatusManager.isPlus` is set and behind its `GAME_LETTER_BRIDGE` flag.
   - Android 81f1b67 puts Letter Bridge and Toy Store together as the first row of games.
   - Use a pink card (`bg_menu_card_pink`) with art `LetterBridgeCardArt(learnedLanguage: selectedLanguage, englishOnly: configuration.variant == .minikPlusEnglish)`, aspect `LetterBridgeCardArt.aspectRatio` (640/560), and the label `"Letter\nBridge"` in navy.
   - The button's VoiceOver label is `"Minik's Letter Bridge"`, which is Android's contentDescription `letter_bridge_title`.
   - Put it behind the same access gate as the other Plus games. Android calls `PlusAccessGate.allowActivity` first, and does nothing once the free week is over without a purchase.
3. **Launch.**
   - Full screen: `LetterBridgeView(language: selectedLanguage, onAttempt: { attempt in ... }, onExit: returnToHub)`.
   - For English Only, pass `.english`.
   - The view saves the child's progress itself, in UserDefaults (`LetterBridgeUserDefaultsStore`).
4. **Attempts.**
   - In `onAttempt`, call `if let data = LetterBridgeProgressReporting.attemptData(for: attempt) { recordLanguageAttempt(data, activity: .letterBridge) }`.
   - Every brick dropped on a slot counts as an attempt: correct or wrong, family `.pairs`, skill `language.lastLetter`, item `letterBridge.<he|en>.<picture>`.
   - A brick let go anywhere else is not an attempt, as on Android.
5. **Rewards.**
   - In the `ActivityOutcomeDispatcher` `rewardHandler`, add: `if let rewardEvent = LetterBridgeRewardMapper.rewardEvent(for: event) { _ = try rewardService.process(rewardEvent, policy: .androidLetterBridgeReference) }`.
   - A correct drop gives +1 point and adds to the streak. A wrong drop gives 0 points and ends the streak (Android scoreCorrect and scoreWrong).
   - No other mapper and no auto level-up evidence takes these attempts: the choice mapper filters by route, the letter-pairs mapper by `language.letterPairs`, and `LanguageAutoEvidenceRouting` returns nil for `.pairs`.
6. **Records and practice time.** Do as for the other Plus games.
   - Android runs the records check when the game closes, with the toasts `records_saved_score`, `records_saved_generic`, `records_load_error` and `records_save_error`, and the name prompt.
   - Android adds the session's seconds to the daily practice time.
   - Android `incDailyOutcome` is what Progress & Statistics counts from the attempts above.
   - If Progress & Statistics lists activities by name, it needs a title for `language.letterBridge`.
7. **Analytics: not ported** (iOS has no analytics). Android sends `minik_practice_selected` when the card is tapped and `minik_practice_opened` when the game opens, both with `practice_mode = LETTER_BRIDGE` and `screen = LETTER_BRIDGE`, and neither in debug builds.

## Deliberate differences from Android

- **Words without pictures are left out.** The iOS catalogue has no pictures yet for:
  - Hebrew: מנעול (lock), בקבוק (bottle), שמש (sun), ירח (moon), מפתח (key) and עץ (tree).
  - English: Sun, Moon and Key.

  The game plays 72 Hebrew words and 46 English ones. Every level still works, and the Hebrew final ץ still comes up through מיץ and חץ. `LetterBridgeWords.picturesMissingOnIOS` lists them, and a test fails if the catalogue changes. Once the pictures are added to the catalogue, take them off that list.
- **Speaker button.** It uses the shared purple `LanguageSkySpeakerFace` (glyph 0.6 of the circle) instead of Android's `#3F4FAD` tint, as the other iOS Language games do.
- **Level-up confetti.** It uses the shared `LanguageTowerConfettiView`: 3 s of emitting, against Android's 2.5 s. The card is the iOS `LanguageLevelUpView` card (the same Android `dialog_level_up` design).
- **Text size.** The title and instruction follow Dynamic Type up to 1.3 times; the geometry tests check 1.0 and 1.3. Android's sp text has no cap.
- **Menu letters.** The card shows English letters for any learned language other than Hebrew, matching the words the game plays. Android shows Hebrew letters unless the learned language is English or the app is English Only. Minik Plus on iOS offers only English and Hebrew, so they look the same.
- **No playable bridge.** If no bridge can be made (it never happens with these lists; the tests build every level 300 times), iOS tries level 1, then shows only the sky. Android stops with an error.
- **QA scenes.** A `.he` or `.en` suffix also sets the interface language. This exists on iOS only.

## Android bugs fixed on iOS

1. **A brick caught on its way back** to the tray after a wrong drop: on Android its return and wobble animators kept running, so the brick jumped between the finger and the tray. On iOS, grabbing it stops them (`LetterBridgeGame.beginDrag`).
2. **Old timers on a new bridge.** The finished bridge's timers (the glow and claps, "Well done!", and the 4.5 s video fallback) are cancelled when a new bridge starts. On Android, a fallback left over from a skipped video could start the next bridge's video early (`cancelBridgeTasks`).
3. **No crash when no bridge can be made.** `pickRound` returns nil instead of throwing (see above).

## Speech, sounds and timing (as Android)

- **The instruction.** Spoken 0.45 s after the first bridge appears, and again from the speaker button.
- **Tapping a picture.** The card pulses (1.07 over 120 ms, back over 140 ms) and its word is said.
- **Correct drop.** The brick snaps in with OvershootInterpolator(1.3) over 230 ms and turns to stone at the end. `success_sound` plays and the slot sparkles for 650 ms.
- **Wrong drop.**
  - The brick goes back to the tray in 260 ms, then wobbles for 380 ms: 0, −7, 7, −4, 4, 0 degrees.
  - The picture pulses and its word is said again.
  - From the second wrong drop on the same picture, the word is said slowly (rate 0.55).
- **Last brick.**
  - At 290 ms, the bridge glows (0, 1, 0.6, 1, 0 over 1.4 s) and `minik_claps` plays.
  - At 500 ms, "Well done! You helped Minik finish the bridge!" is said. When it ends, the video plays.
  - At 4.5 s the video plays at the latest.
  - The stars pill pops in the new star.
- **The video.** It fades in over 280 ms and out over 220 ms, with Skip.
  - When it ends or is skipped, the next bridge comes.
  - After a level up, the level-up message ("Level up!" and "Awesome! You're moving up to level N!") opens with `success_in_a_raw_sound` and confetti.
  - The level-up message is not spoken, as on Android.
- **Voices.** Interface sentences are said in the interface language. When the device has no voice for it, the English sentence is said instead (Android `getLocalOrFallbackString`). Hebrew always uses Hebrew, from Hila's clips where they exist. Words are said in the learning language.

### Every Hebrew text that is spoken

Interface sentences (they pass `InterfaceLocaleID.hebrew.spokenText(for:)`, as all interface speech does):

1. `גררו את האות הסוגרת למקום הנכון בגשר` (the instruction)
2. `כל הכבוד! עזרתם למיניק להשלים את הגשר!` (the finished bridge)

**Both sentences are recorded** (2026-12-11), one clip each, which `LetterBridgeSpeechTests` checks. The owner has not listened yet: the check page is `C:\Users\User\Downloads\minik-hebrew-ios-new-games.html`.

- The instruction has an override in `tools/hebrew-speech/overrides.tsv`: `{gʁe.ˈʁu|גררו} את האות הסוגרת לַמָּקוֹם הנכון בַּגשר`. This is la-ma-KOM, as approved on the website. Only the ב of בגשר is pointed, so Hila keeps her own stress on GE-sher.
- The second sentence uses the approved `{le.ˈmi.nɪk|למיניק}`.

The picture words. Every word has its recorded clip, which `LetterBridgeWordsTests` checks:

כלב, דוב, לב, צב, כוכב, דג, יד, ילד, שוקולד, עט, רובוט, פיל, חתול, דגל, גלגל, סרגל, סוס, אננס, תירס, אוטובוס, אגס, תיק, מרק, תינוק, גזר, נמר, ספר, כתר, ציפור, חזיר, עכבר, כינור, רמזור, נחש, כריש, משולש, רכבת, צלחת, דלת, תות, בית, משאית, טבעת, דלעת, תפוז, ברווז, עז, תפוח, שום, ענבים, מספריים, אופניים, יהלום, בלון, לימון, שעון, חלון, שולחן, דולפין, עיפרון, טלפון, עין, אוזן, תנין, דרקון, מלפפון, תוף, קוף, מיץ, חץ, מלך, קיווי

Shown but not spoken:

- גשר האותיות של מיניק
- גשר / האותיות (the menu card)
- השמיעו את ההוראות
- תמונה N: הקישו כדי לשמוע את המילה
- N מתוך 3 כוכבים לרמה הבאה
- האות X
- דילוג
- סגירה
- עליתם רמה!
- מעולה! עליתם לרמה N!

All of these are gender-neutral plural forms, copied from Android.

## Strings

**New keys.** The values are Android's: `%1$d` becomes `%lld`, `\'` becomes `'`, and `\n` becomes a line break.

- `Minik's Letter Bridge`
- `Drag the last letter to the right place on the bridge`
- `Letter\nBridge`
- `Well done! You helped Minik finish the bridge!`
- `Hear the instructions`
- `Picture %lld: tap to hear the word`
- `%lld of 3 stars to the next level`
- `Awesome! You're moving up to level %lld!`

**The level-up key.** It is written with a normal space, but every value keeps Android's no-break space before the number. French also keeps one before "!".

**Reused keys.** These have the same values as Android `letter_bridge_brick`, `skip`, `close` and `you_went_to_the_next_level_title`:

- `Letter %@`
- `Skip`
- `Close`
- `Level up!`

**Toy Store** (branch `wt-toy-store`, not merged) maps the same Android `plus_game_level_up` to its own key, `toyStore.levelUp %lld`, with the same values. The keys do not clash. Their catalog insertions, RootView hooks (an `.overlay` there, an `else if` here) and ChildProfileStore lines sit in different places, so the branches merge without conflicts.

## QA scenes

Launch with `-MinikScreenshotScene minikqa.letterbridge.<state>[.he|.en][.l1 … .l5]`.

| State | Shows |
| --- | --- |
| `start` | A new bridge with nothing placed. |
| `hover` | The first picture's brick held over its slot, with the slot lit. |
| `placed` | One brick on the bridge. |
| `done` | Every brick placed, with the glow and the new star, before the video. |
| `video` | Minik crossing, the video stopped at 2 s, with Skip. |
| `levelup` | The level-up message over the next bridge. |

- **Suffixes.** `.he` or `.en` sets the words and the interface language. `.l1` to `.l5` sets the level. The default is 1, or 2 for `levelup`.
- **Fixed behaviour.** The bridges are fixed (seed 20261211). Nothing is saved or spoken.
- **Where it works.** The language apps only: Minik Plus and Minik Plus English. English Only always has English words.

Examples:

- `minikqa.letterbridge.start.he`
- `minikqa.letterbridge.start.en`
- `minikqa.letterbridge.hover.he.l2`
- `minikqa.letterbridge.placed.en.l5`
- `minikqa.letterbridge.done.he.l4`
- `minikqa.letterbridge.video.he@4`
- `minikqa.letterbridge.levelup.en`

Check them on real pixels with the app-qa and ui-rules skills. Rule 1 matters most here:

- the letters on the bricks, which are centred on their ink;
- the Skip pill, which uses `MinikInkCenteredText`;
- the star pill;
- the Hebrew and English title wrapping.

## Not done

- **Not compiled, not run, and no screenshots taken.** The places most likely to fail compilation are:
  - CoreText: the `kCTFontAttributeName` run font cast `as! CTFont`, `CTLineGetGlyphRuns as? [CTRun]` and `UIFont as CTFont` (`LetterBridgePainter.swift`, `LetterBridgeGlyphs.outlinePath`).
  - `Path.subtracting` / `.intersection` (iOS 17) in `drawBridge`.
  - `nonisolated override class var layerClass` on the `@MainActor` video view. This is copied from `LanguageOpeningView`.
  - `DragGesture(coordinateSpace: .named(...))` with `.coordinateSpace(.named(...))`.
  - The `@GestureState` / `onChange` / `DispatchQueue.main.async` cancel path in `LetterBridgeBrickView`.
  - `context.resolve(Image(name))` inside `Canvas`.
  - `StateObject(wrappedValue: LetterBridgeGame(...))` in nonisolated View inits.
  - `String.LocalizationValue` interpolation for the `%lld` and `%@` keys.
- **The hub wiring** (all of "What the hub must do" above).
- **The owner's listening check** of the two recorded Hebrew sentences.
- **The six missing pictures**, which the catalogue needs.
- **Analytics** (iOS has none).

## Hub wiring (done)

Done on branch `port/plus-games` on 2026-12-11, with the Toy Store (see its handoff).

- **Flag.** `ProductConfiguration.showsLetterBridge`, Android's `GAME_LETTER_BRIDGE`: on in Minik Plus and Minik Plus English, off in the other products. When it is off, `ActivityCatalog.isLanguageActivity` leaves the card out of the menu and the hub opens nothing.
- **Kind.** `LanguageActivityKind.letterBridge` (`"letterBridge"`), the first card of the games section.
  - Its title is `"Minik's Letter Bridge"`, not `"Letter
Bridge"` as suggested above. Every other kind's title is a one-line name (Progress & Statistics shows it), and the card's caption comes from `LanguageMenuAndroidText`, as for the other cards, in all 11 interface languages.
  - The card's VoiceOver label is the title, Android's contentDescription.
- **Card.** Pink, with `LetterBridgeCardArt(learnedLanguage:englishOnly:)` in the card's art box. Letter Bridge and the Toy Store have the first games row to themselves. A card alone in that row takes the row's first place, as on Android.
- **Launch.** The Plus access check runs first. Then `Route.letterBridge` opens `LetterBridgeView` with `fixedLearnedLanguage ?? selectedLanguage`. A second tap while it opens does nothing (Android `gameIsShown`).
- **Attempts and points.** `recordLetterBridgeAttempt` passes each attempt to `recordLanguageAttempt(_, activity: .letterBridge)`. `LetterBridgeRewardMapper` is in the dispatcher's `rewardHandler`.
- **Practice time and records.** Practice time runs while the game is open. Closing it runs the records check (`submitLanguageRewardRecordCandidate`).
- **Ads.** None. Android's fragment has no ad calls, and the Plus apps show no ads.
- **Pictures.** The pictures for lock, bottle, sun, moon, key and tree were added from Android's `res/drawable` (in `Resources/LanguageImages.xcassets`, with rows in the vocabulary manifest). The game now plays Android's whole list: 78 Hebrew words and 49 English ones.
  - `picturesMissingOnIOS` is gone.
  - The "Words without pictures are left out" difference above no longer applies.
- **QA.** `-MinikScreenshotScene minikqa.menu.games` opens the practice menu with the Games section at the top.
- **Tests.**
  - `ActivityCatalogTests.testTheNewPlusGamesLeadTheGamesInBothPlusProductsBehindTheirFlags`
  - `LanguageProductionParityTests` (15 activities)
  - `RewardCoverageTests`
  - `LetterBridgeWordsTests.testEveryWordHasItsIOSPictureAndIsPlayed`
  - The game's row in `docs/language-production-parity-lock.tsv`
- **Still open.** Analytics (iOS has none), and the two Hebrew sentences' recordings.

## 2026-12-19: Number and Shape Bridge changes, and Android 4b834e9

Branch `port/plus-catch-seq` (with the Number and Shape Bridge port, `docs/sequence-bridge-ios-handoff.md`). Source only, not compiled or run.

- **Shared pieces for the sequence bridges (Android `ff0c637`).**
  - `LetterBridgeGeometry.layout(..., showPictures: Bool = true, ...)`: without pictures the panel holds only the text, there are no arrows, and the scene gets the room (slots at least 33 points instead of 38). Every Letter Bridge call keeps the default.
  - `LetterBridgePainter.drawBrick` draws a shape for a label "#shape:colour" (circle, square, triangle, star, heart; red, blue, yellow, green, purple), and shrinks a long label ("100") to fit the brick.
  - `LetterBridgeProgress.afterBridge(..., maxLevel:, goodMaxWrong:)`: the Number Bridge has 8 levels and a stricter good bridge; the Letter Bridge keeps 5 and 1.
  - `LetterBridgeTextBlock` and `LetterBridgeVideoLayer` are the Letter Bridge screen's text and video, now shared views (same look).
  - `LetterBridgeSpeech.speakLearned` says text in the learned language (the numbers).
- **A finished bridge (Android `4b834e9`, now in the Letter Bridge too).**
  - Only the bridge that fills the star pill (the third star, or a full pill at the top level) says "Well done! You helped Minik finish the bridge!" and plays the video (`LetterBridgeCelebration.of`).
  - Any other bridge says a short praise, "Great job!", "Awesome!" or "Success!" (never the same twice in a row; Hebrew `כל הכבוד`, `מעולה`, `הצלחה!`, all already recorded), and the next bridge comes 1.7 s after the bridge was finished at the earliest, 4 s at the latest (`LetterBridgeAfterSpeech`).
  - With the parents' encouragement messages off (`\.languageEncouragementEnabled`, Android `selectedUserShouldPlayGesture`), nothing is said: the video plays after 0.9 s for a full pill, otherwise the next bridge comes after 1.7 s.
  - The instruction is said in full only on entering and on a new level (`LetterBridgeInstructionMemory`); the speaker button says it any time.
- **QA scenes.** `done` is now a finished bridge with the second star (a short praise comes next); the new `donefull` is the bridge that fills the pill, before the video (`video` also starts from two stars). Example: `minikqa.letterbridge.donefull.he`.
- **Still for the progress helper**: Android `a9a3f88` keeps the Letter Bridge's level per learned language (`letterBridgeEn_<slot>`); `LetterBridgeStoredKeys` is unchanged here. The Number and Shape Bridges are keyed per language from the start.
- **Tests.** `SequenceBridgeRulesTests.swift` covers the geometry without pictures and the rules' new parameters; `LetterBridgeCelebrationTests.swift` covers the celebration, the short praise, `LetterBridgeInstructionMemory` and `LetterBridgeAfterSpeech` (Android `BridgeRulesTest` and `GameSpeechTest`).
