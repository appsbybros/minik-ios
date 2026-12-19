# Minik's Cinema (הקולנוע של מיניק): iOS port handoff

Ported from Android Minik `C:\projects\Minik`, main **f322517** (Version 1.25.0 (107)). It includes every Cinema
change up to there:

- 0791f93: the game and The Birthday Gift;
- 93e089f: three new films, feeling questions one after the other, the films in the learning language;
- d0821e4: the right-answer and closing text grows to fill its card;
- 02e559c, ecea8bc, 73c1a3a, fc2ac27, d626b07, 4c7c1b2: the owner's Hebrew voice rounds (see "Spoken Hebrew");
- 8ada755: the SSML form is never given to a voice that would read the tags;
- a9a3f88: Hebrew and English progress apart per child.

Branch `port/cinema`, made from `port/plus-games` 80f573c9.

## Files

| Android | iOS |
|---|---|
| `cinema/CinemaFilm.kt` (Texts, Sentence, EmotionOption, EmotionQuestion, CinemaFilm, CinemaFilms), `CinemaJson.kt`, `CinemaLibrary.kt` | `Sources/Cinema/CinemaFilm.swift` (JSONSerialization instead of CinemaJson) |
| `cinema/CinemaRules.kt` (StoryOrder, CinemaRules, CinemaSession, NarrationTimeline) | `Sources/Cinema/CinemaRules.swift` |
| `cinema/CinemaGeometry.kt` | `Sources/Cinema/CinemaGeometry.swift` |
| `cinema/CinemaPainter.kt`, CinemaCardArt | `Sources/Cinema/CinemaPainter.swift` (also the text blocks, the image cache, `CinemaCardArt`) |
| `cinema/CinemaViews.kt` (PosterView, PlaceView, StoryCardView, EmotionCardView, CinemaButtonView, ScreenOverlayView, ScreenCaptionView, SuccessPanelView, CinemaSceneView) | `Sources/Cinema/CinemaView.swift` |
| `fragments/CinemaFragment.kt` | `Sources/Cinema/CinemaGame.swift` (the model, the film player), `Sources/Cinema/CinemaView.swift` (the screen) |
| `cinema/CinemaSpeech.kt`, TextToSpeechManager as the fragment uses it | `Sources/Cinema/CinemaVoice.swift` |
| `res/values*/cinema_strings.xml` | `Sources/Cinema/CinemaCopy.swift` + 12 `cinema.*` catalogue entries |
| scoring, `cinema_<slot>` / `cinemaEn_<slot>`, PracticeAnalytics, LearningAnswers | `Sources/Cinema/CinemaHubSupport.swift` |
| `assets/cinema/**` | `Resources/Cinema/**` (byte-identical, a folder reference) |
| (QA only) | `Sources/Cinema/CinemaQAScenes.swift` |
| `test/.../cinema/CinemaRulesTest.kt`, `CinemaFilmTest.kt`, `CinemaGeometryTest.kt` | `Tests/ProductConfigurationTests/CinemaRulesTests.swift`, `CinemaFilmTests.swift`, `CinemaGeometryTests.swift` |
| (new) | `Tests/ProductConfigurationTests/CinemaSpeechTests.swift` |

### What the assets cost

`Resources/Cinema` is 10.4 MB in both Plus apps:

| | bytes |
|---|---|
| first_day_of_school (video 2.48 MB) | 3,074,806 |
| new_friend_at_recess (video 2.34 MB) | 2,796,070 |
| birthday_gift (video 1.93 MB) | 2,253,392 |
| asking_for_help (video 1.35 MB) | 1,755,855 |
| emotions/ (the shared feelings of Minik) | 210,414 |
| minik_plus_success2.webp (the success screen) | 322,348 |

The videos are 8.1 MB of it (H.264, as Android ships them). The 31 Hila clips will add about 0.8 MB.

### Shared files changed

- `project.yml`: `Resources/Cinema` as a folder reference (`type: folder`) in MinikPlus and MinikPlusEnglish (two
  entries, nothing else).
- `Resources/Localization/All/Localizable.xcstrings` (11 languages) and `.../EnglishOnly/Localizable.xcstrings`
  (10, no he): 12 one-line `cinema.*` entries after the last `toyStore.*` entry; the translations are Android's
  values-* (`%1$d` became `%1$lld`). `Scripts/validate-localization-catalog.ps1` passes.
- `Sources/ChildProfileStore.swift`: `minik.cinema.completed.v1` and `minik.cinema.completed.v1.en` (`.string`) in
  `learnerKeys`, after the Letter Bridge keys.
- `Sources/RootView.swift`: a 6-line `.overlay` after the Toy Store's, shown only with
  `-MinikScreenshotScene minikqa.cinema.*`.
- `tools/hebrew-speech/hebrew_speech.py`: the Cinema section (see "Spoken Hebrew"). No clip is recorded yet.

The hub (`MinikActivityHubView.swift`, `ActivityCatalog.swift`) is not touched.

## The menu entry (for the categories menu, Android dfa827a)

- **Category:** Thinking (`PlusMenuSection.THINKING`), the **third** card after Odd One Out and Opposites. It is not
  in the Games category.
- **Products:** Android `GAME_CINEMA` is on in all four Plus flavours (plus, plus-english-only, first-grade-prep,
  first-grade-prep-english-only), and it is a switched practice (`PlusMenu.SWITCHED`). On iOS that is `.minikPlus`
  and `.minikPlusEnglish`.
- **Card:** the pink card (`bg_menu_card_pink`); picture `CinemaCardArt()` (aspect 640:560); label
  `CinemaCopy(locale:).menu`, two lines ("Minik's\nCinema", "הקולנוע\nשל מיניק"); VoiceOver
  `CinemaCopy(locale:).title`.

## Wiring it into the hub (not done)

1. **Tap:** `PlusAccessGate.allowActivity` first, then `minik_practice_selected`, then open the game once.
2. **Route:** for example `case cinema(UUID)`, showing

   ```swift
   CinemaView(learnedLanguage: learnedLanguage, englishOnly: configuration.variant == .minikPlusEnglish,
              onAnswer: recordCinemaAnswer, onExit: returnToHub).id(launchID)
   ```

   It needs the full screen: it draws the cinema hall under the safe areas and has its own close button. The film
   is in `learnedLanguage` (Hebrew or English; the English-only app always English); everything else follows
   `\.interfaceLocaleID`.
3. **Points and streak** on every picture dropped (a full place is not an answer) and every feeling chosen:

   ```swift
   private func recordCinemaAnswer(_ answer: CinemaAnswer) {
       if let reward = CinemaRewardMapper.rewardEvent(
           sourceEventID: UUID(), product: configuration.variant, answer: answer, occurredAt: Date()
       ) {
           _ = try? rewardService.process(reward, policy: .androidCinemaReference)
       }
       refreshLanguageRewardsAfterPlay()
   }
   ```

   `.androidCinemaReference`: +1 point and +1 streak when right; no point and the streak reset when wrong. Android
   also counts each one in the day's outcomes (`incDailyOutcome`).
4. **Practice time:** add the route to `practiceIsOnScreen`. **Records on close:** treat it like `.language` in
   `returnToHub` (`submitLanguageRewardRecordCandidate()`). **App in the background:** the view pauses the film and
   the voice itself (`scenePhase`).
5. **Analytics:** `minik_practice_selected` and `minik_practice_opened`, with `practice_mode` and `screen` "CINEMA"
   (`CinemaAnalytics`).
6. **Stars:** done. `CinemaProgressRepository` keeps the finished films per child and per learning language.

### What the Cinema reports to Learning Progress (Android 03112d5)

Game `CINEMA` ("cinema"), area `FEELINGS`, `helped` false, `lang` the film's language ("he" or "en"):

- **A picture dropped on a place:** skill `STORY_ORDER`, item the film's id, right or wrong, `firstTry` when that
  picture was not dropped wrongly before in this game (`CinemaAnswer.kind == .order(film:)`).
- **A feeling chosen:** skill `FEELINGS`, item the right feeling, `chosen` the feeling chosen when it is wrong,
  `firstTry` for the question's first feeling. It is reported once per feeling per question
  (`countsInLearningProgress`); points and streak count every tap.

## Deliberate differences

- **The voice.** Hebrew is the recorded Hila clip of the whole text; English, and Hebrew without its clip, the
  device's voice. A part after a comma is always said in one breath with the part before; Android does it only on a
  voice that reports where it is. With a clip, where the next part starts is found from the comma's pause in the
  sound (`CinemaVoiceTiming`).
- **No SSML.** The SSML forms in film.json are for Google's voice. Hila gets the same decisions in her notation;
  the device voice gets the plain sentence, never tags.
- **Text.** Drawn as glyph outlines, centred on their ink (UI rule 1), with Android's sizes, line breaks and `fit`.
  Each text has an invisible VoiceOver element.
- **Screen.** Laid out in the safe area with Android's geometry. The wall, the valance's red and the seats go on
  under the status bar and the home indicator.
- **Film.** AVPlayer at 20% volume. The first picture shows under the film until its first frame.

## Android bugs fixed on iOS

1. **A drag that ends while the game is busy got stuck.** Android's card touch listener returns early on
   `ACTION_UP` while `busy`: for example, one finger holds a picture while a second finger taps a place for the
   chosen picture. The held picture stayed where the finger left it, and `dragging` was never cleared, so every
   later drag was refused until a new film started. On iOS the picture goes home (`CinemaGame.dragEnded`).
2. **A picture moved twice on its way to its place.** On iOS it was drawn from its place box while the snap
   animation moved it from its tray home. It is now drawn from its tray home until it stands in its place, as on
   Android. (This was a port bug, not an Android one.)

91d4fdd (the Android 12 crash in the off-screen TextView) does not apply: iOS measures text with CoreText.

## Spoken Hebrew

`tools/hebrew-speech/hebrew_speech.py` lists the 31 Hebrew texts the Cinema says:

- each narration group (a part after a comma joined to the one before: the comma keeps its own pause);
- each question, feedback and closing message;
- "בחרו סרט" and the ordering instruction.

The owner's Android decisions are written in Hila's notation in `CINEMA_SAID`. They are "trying": Hila has not said
them yet.

- הרגיש hir-GISH; מיניק רצה ra-TSA;
- ומיניק, כשמיניק;
- במתנה be-ma-ta-NA; בחדר ba-CHE-der (no comma added before עם); לתיק la-TIK;
- ובקבוק u-vak-BUK; בהפסקה ba-haf-sa-KA; בכדור ba-ka-DUR;
- שמח as the verb sa-MACH (the friend); שם לב sam-LEV;
- המחק / מחק MA-chak;
- המורה, שהמורה עזרה, מהמורה: ha-mo-RA, az-RA;
- הראשון שלו (שלו said lightly);
- סדרו sad-RU; בסיפור ba-si-PUR.

`record --dry-run` lists 31 new clips, none recorded again and none deleted. `CinemaSpeechTests` checks that every
text has its own clip once they are recorded (skipped until then).

## QA scenes

Launch with `-MinikScreenshotScene minikqa.cinema.<scene>[.<film id>][.en]`.

- The scenes are select, watch, order, choose, question, question2, feedback, closing, success and card.
- The default film is asking_for_help. `.en` tells the film in English.
- The scenes are seeded and quiet. A told text stays on the screen until it is captured.
