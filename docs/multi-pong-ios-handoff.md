# Multi Ping Pong (iOS) — port handoff

This document covers the iOS app target `MinikMultiPingPong` (bundle `com.appsbybros.minik.crosspong`, display name
"Multi Ping Pong"). It is a port of the Android app **Multi Ping Pong** (`C:\Projects\MinikCrossPong`, commit
`828c6fc094f3afb05d86fea0616704a17976dfaf`, brought up to commit `190871983cb5b72715604d1e48b6dd6bb6c8a22f` by the updates at
the end of this document, to commit `5c1aa4dd4caea09de5e5a76f47199d21c4ba86eb` by the 2026-10-13 sync below, to commit `8fdf961` (version 8.0, the 22-issue report) by the 2026-11-03 update, to commit `dd94c09` by the 2026-11-09
stages, and to commit `1600b08` (version 36) by the v36 round at the end): table tennis for 3 or 4 players on a cross-shaped table. Android forked that app
from **Modern Ping Pong** (`C:\Projects\MinikPingPong`, commit `7f5dd0a844ef8986eacd662f4afbbc34c7e92f56`). The iOS starting
point was `MultiPong/`, a copy of `Sources/ModernPong` that is compiled only into this target. The port keeps the Modern Ping
Pong type names (`MPController`, `MPEngine`, `ModernPongView` and so on), so the shared `Sources/**` code still compiles
unchanged:

- `ModernPongView(experience: .full, commerce: commerce)` is used by `Sources/PingPongOnlyRootView.swift`.
- `ModernPongView(experience: .simple, commerce: commerce) { result in … }` is used by `Sources/RetroPong/MathPingPongChooser.swift`.
- `ModernPongExperience` (`.full` / `.simple`) and `ModernPongResult` have the same declarations as before.

The Android repositories were used read-only. Nothing in them was changed.

## 2026-10-13 sync: Android 5c1aa4d

Source: `C:\Projects\MinikCrossPong` at commit `5c1aa4dd4caea09de5e5a76f47199d21c4ba86eb` ("Refine multiplayer teams,
character animation, menus and current store assets"). Its working tree is clean apart from an untracked `play-store` backup
folder. `git diff 1908719..5c1aa4d` touches 775 files; most are store listings and screenshots, website pages, QA evidence,
delivery folders and device tests. Those are not ported. The app files are listed with their hashes in "SHA-256 of the
Android files used" below. Committed on branch `port/multipong-1013`.

### Ported

| Android | iOS |
| --- | --- |
| Team play, 2 v 2 on the cross table: `cross/CrossTeams.kt`; team scoring in `CrossReferee.kt`; raised pass (double tap), set and swipe smash, team lesson, tap targets, practice aim, `localTeam` and `raised` on the wire in `CrossEngine.kt` / `CrossState.kt`; the team lesson card in `CrossTutorial.kt`; `CrossText.kt` | `MultiPong/CrossTeams.swift` (`CrossTeams`, `CrossTeamFlight`), `CrossReferee.swift`, `CrossEngine.swift`, `CrossState.swift`, `CrossTutorial.swift`, `CrossText.swift` |
| Reception assistance: `ReceptionAssist.kt` (shared slow-motion clock near the receiver), `ReceptionCamera.kt` (zoom); its sync in `CrossLink.kt`, `MatchLink.kt`, `FirebasePongRepository.kt` (`minikCrossPong/receptionPreferences/<uid>`), `PongRepository.kt`; the 2-player game in `ModernGame.kt` / `ModernCourt.kt` | `CrossReception` (`CrossTeams.swift`), `CrossReceptionCamera` (`CrossScene.swift`), `CrossLink.swift`, `MPMatchLink.swift`, `MPRepository.swift`, `MPEngine.swift` (`MPReceptionState`), `MPScene.swift`; settings in `MPXUI.swift` (`MPXReceptionSettings`) |
| Online team rooms: `cross/CrossTeamRoom.kt`, `CrossOnlineTeamsActivity.kt`, `TeamLineup.kt`, `TeamLobbyCards.kt`, `TeamPlayerIdentity.kt`; `firebase/cross-team.rules.json` | `MultiPong/CrossTeamRoom.swift` (same root `minikCrossTeams`, protocols `cross-teams-v1` and `cross-teams-v1-lobby-v2`, same paths and JSON bodies, host-simulated), `CrossLineup` and `CrossTeamIdentity` in `CrossTeams.swift`, `MPXTeams.swift`; `Tests/MultiPongFirebase/rules/cross-team.json` and two rule tests |
| Daily skill journey (30 stages, painted territory, stars and receipts) and the team match against house players: `cross/CrossPractice.kt`, `CrossJourney.kt`, `CrossJourneyActivity.kt`, `TeamVictoryView.kt`, `res/values*/journey.xml` | `MultiPong/CrossPractice.swift`, `MPXJourney.swift`, `MPXTeamVictory` in `MPXUI.swift`, `MPText.journeyTexts` |
| Character animation: `PongPlayerAtlas.kt`, `assets/pong-poses/*` (12-frame front, side and rear sheets, walk sheets, `atlas.json`); whole-body players, the local player from behind, the upper body over the table | `MPXPoseAtlas` and the players in `CrossScene.swift`; assets `mpx_pose_<id>`, `mpx_pose_<id>_walk`, `mpx_pose_atlas` (PNG sheets copied as they are) |
| Court: `cross/CrossCourt.kt` (sunset table, team territories, mesh nets, action camera, practice overlay, team scoreboard, tags), `MatchSceneLayout.kt` | `CrossScene.swift` (rewritten), `MPXMatchLayout` in `MPXUI.swift` |
| Tuning: `CrossShots.kt` pace scale 2.2 → 2.45; `CrossHouse.kt` house players wait near the arm end | `CrossShots.swift`, `CrossHouse.swift` |
| Menus and flows: `PlayActivity.kt`, `PrivateMatchActivity.kt`, `ModernActivity.kt`, `RoomBook.kt`, `KnockoutBracketView.kt`, `SettingSelector.kt`, `BotPicker.kt`, `ReadingPanel.kt`, `PongMenuMusic.kt`, `LocalizedActivity.kt` (sunset backgrounds) | `ModernPongView.swift`, `ModernPongRooms.swift`, `MPController.swift`, `MPPreferences.swift`, `MPXUI.swift`: remembered collapsible menu sections, the settings page (sounds, menu music, ball assistance; rating, sharing and feedback behind the grown-up question), team play in friendly games, the tournament save prompt, the remove button of the tournament list, the camera toggle and landscape hint, pose portraits as avatars |
| Texts: `AppText.kt`, `values*/strings.xml` | `MPTextCatalog.swift` regenerated (912 rows), `MPText.swift` |
| Art and sound: `cross_sunset_*.jpg`, `multiplayer_menu_landscape/portrait.png`, `team-celebration/*.webp`, `tournament_remove.webp`, `raw/pong_menu_remix.ogg`, the sunset logo | `mpx_sunset_*`, `mpx_menu_*`, `mpx_team_<id>` and `mpx_tournament_remove` (webp → PNG), `mpx_menu_music` (OGG → MP3, for `AVAudioPlayer`), the app icon (1024 px from `play-store/current/source/sunset-logo/master.png`, the source of Android's launcher icons) |
| Unit tests: `CrossTeamTest`, `CrossNetworkTeamsTest`, `CrossSetGestureRegressionTest`, `CrossTeamPaceRegressionTest`, `ReceptionAssistTest`, `TeamLineupTest`, `CrossPracticeTest`, `CrossShotsTest` | `Tests/MultiPongTests/CrossTeamTests.swift` (25 tests in three classes), `CrossPracticeTests.swift` (9), `CrossShotsTests.swift` (base pace 0.98) |

### Not ported

- Store listings, screenshots, website pages, QA evidence, delivery folders, `androidTest` device tests, Gradle and manifest
  changes, `BUILD_STATUS.md`.
- `AdCoordinator.java` and `MonetizationActivity.java`: Android ads and the family reminders that replace them belong to the
  Android build and to the shared family code.
- Code and art that 5c1aa4d no longer uses: `CourtPlayerArt.kt`, `WholePlayerArt.kt`, `JourneyCelebration.kt`,
  `assets/cross-art/*_directions.webp`, `assets/pong-art/whole-players.png`, `multiplayer_menu_players.png`.
- `MenuMoreFrame.kt` (the "more below" cue of the menu): it is shared family UI on Android; it was not added to this app.
- `firebase/tests/lineup.rules.test.cjs`: it reads the rules through absolute Windows paths of the Android machine.

### Deliberate differences

- The home-screen name stays "Multi Ping Pong" (`CFBundleDisplayName`, `project.yml` untouched): "Multiplayer Ping Pong" would
  be cut off under the icon. Inside the app the title is Android's new "Multiplayer Ping Pong".
- Online rooms (classic and team) stay off until this app has its `GoogleService-Info.plist`, as before;
  `CrossTeamRoom.make` returns nil without Firebase.
- The SpriteKit court draws Android's gradients and shadows with small textures and fills, so colours can differ slightly.
- On the two-player link a failed read of the reception preferences is ignored, and the match goes on without slow motion.
- Android's merged rules candidate at 5c1aa4d (`firebase-setup/merged-database-rules.json`) is older than its generator: its
  `minikCrossPong` has no `receptionPreferences`, although the fragment has it and both apps write there, and its
  `minikCrossTeams` differs from `cross-team.rules.json` in `lineup/.validate` and `phase/.write`. `rules/merged.json` is
  still a byte copy of that candidate, and the audit checks `receptionPreferences` in the fragment. Android's README says not
  to deploy a stale merged file.
- `Tests/MultiPongFirebase/tests/crosspong.test.cjs`: its isolation test also allows the new `minikCrossTeams` root, as
  Android's generator does; Android's copy of this test was not updated. Because the candidate is stale, its two `deepEqual`
  checks fail, here and on Android, until Android regenerates the candidate. The two team-room rule tests load
  `rules/cross-team.json` itself.
- The old 828c6fc art (`mpx_bot_*`, `mpx_legs_*`, `mpx_app_icon`) was removed from `MultiPongAssets`: nothing uses it any more.
  The `project.yml` comment that describes it was left as it is.

### Audit

`ANDROID_COMMIT` is now `5c1aa4dd4caea09de5e5a76f47199d21c4ba86eb`. New checks: the catalog parser follows the Android groups
in order (912 rows); `values*/journey.xml` against `MPText.journeyTexts`; the `minikCrossTeams` root in the merged rules and
`receptionPreferences` in the fragment; the team protocol name and root in `CrossTeamRoom.swift`; the 5c1aa4d assets.
`python Scripts/audit-multi-pong.py` and `python Scripts/audit-multi-pong.py --android C:/Projects/MinikCrossPong` pass (230
committed hashes at 5c1aa4d, 12 working-tree hashes). Every changed Swift file parses with tree-sitter-swift, and a scan finds
no line break inside a one-line string literal (tree-sitter accepts those; swiftc does not). A line-by-line compile review of
the changed Swift against the declarations it uses found four errors (a `camera` property that clashed with `SKScene.camera`,
two `guard let` rebindings of a local in the same scope, line breaks in a string), all fixed. Nothing has been compiled or
run: this Windows machine has no Swift toolchain.

## What changed in this repository (all uncommitted)

| Area | Files |
| --- | --- |
| New game core | `MultiPong/CrossGeometry.swift`, `CrossBall.swift`, `CrossReferee.swift`, `CrossShots.swift`, `CrossHouse.swift`, `CrossEvents.swift`, `CrossState.swift`, `CrossEngine.swift`, `CrossMatch.swift`, `CrossLink.swift`, `CrossText.swift`, `CrossTutorial.swift` |
| New court renderer | `MultiPong/CrossScene.swift` (SpriteKit) |
| New tournament logic | `MultiPong/MPGroupMatch.swift` |
| New room UI | `MultiPong/ModernPongRooms.swift` |
| Rewritten | `MultiPong/MPMultiplayerModels.swift`, `MPKnockout.swift`, `MPController.swift`, `ModernPongView.swift` |
| Edited | `MultiPong/MPRepository.swift`, `MPMatchLink.swift`, `MPEngine.swift`, `MPPreferences.swift`, `MPAds.swift` |
| Resources (this app only) | `Resources/MultiPongAssets.xcassets`: `mpx_app_icon` plus the `mpx_legs_*` and `mpx_bot_*` sheets of amber, comet, flare, gaya, june, mia and moshiko, converted from the Android `webp` files to PNG (all removed by the 2026-10-13 sync: the court now draws the pose sheets) |
| Project | `project.yml`: one entry in the `MinikMultiPingPong` sources, `Resources/MultiPongAssets.xcassets` (resources build phase) |
| Unit tests | `Tests/MultiPongTests/*.swift` (`MultiPongAppTests.swift` kept as it was) |
| Firebase rules mirror | `Tests/MultiPongFirebase/**` |
| This document | `docs/multi-pong-ios-handoff.md` |
| Audit script | `Scripts/audit-multi-pong.py` |

`git status` also lists `MultiPong/MPTuning.swift` as modified, but `git diff` shows no content change. The file's line
endings differ from what `core.autocrlf` expects, and that is the only difference.

Nothing under `Sources/**`, `Sources/ModernPong/**`, other targets, other apps' resources, workflows or other scripts was
touched.

Regenerate the Xcode project with XcodeGen (`xcodegen generate`) before building, because `project.yml` gained the asset
catalog.

## Android → iOS mapping

| Android (828c6fc, `app/src/main/java/com/appsbybros/minik/pingpong/`) | iOS (`MultiPong/`) |
| --- | --- |
| `cross/CrossGeometry.kt` | `CrossGeometry.swift`. It also holds the rest of Kotlin `Random` on top of `MPKotlinRandom`, `crossMod` and `crossFold`. |
| `cross/CrossBall.kt` | `CrossBall.swift` |
| `cross/CrossReferee.kt` | `CrossReferee.swift` |
| `cross/CrossShots.kt` (shots, `AimMap`) | `CrossShots.swift` (`CrossShots`, `CrossAimMap`) |
| `cross/CrossHouse.kt`, `HouseStrategy.kt`, `RallyVariation.kt`, `ActorPresentation.kt` (timing) | `CrossHouse.swift` (`CrossHouse`, `CrossStrategy`, `CrossVariation`, `CrossMotion`, `CrossForecast`, `CrossActor`, `CrossHouseStrategy`, `CrossServeReliability`) |
| `cross/CrossEvents.kt` (`CrossEvent`, `Cue`, `CrossSoundPolicy`) | `CrossEvents.swift`. Cues map onto the existing `MPAudio` samples. |
| `cross/CrossState.kt` (wire format, protocol 2) | `CrossState.swift` |
| `cross/CrossEngine.kt` | `CrossEngine.swift` |
| `cross/CrossMatch.kt` (stages, elimination, goals) | `CrossMatch.swift` |
| `cross/CrossLink.kt` (checkpoints, actions, authority) | `CrossLink.swift` |
| `cross/CrossText.kt` | `CrossText.swift` (EN/HE verbatim) |
| `cross/CrossTutorial.kt` | `CrossTutorial.swift` |
| `cross/CrossCourt.kt`, `BotArt.kt`, `SpriteSampling.kt`, `MinikMotion.kt` (cross parts) | `CrossScene.swift` |
| `cross/CrossActivity.kt` | `MPController.swift`: local cross game, tour, settings, result, pause and restart. `ModernPongRooms.swift`: `crossGame`, `crossSettings`, tour cards and result view. |
| `multiplayer/PlayActivity.kt` | `ModernPongView.swift` (home, controls, house-player carousel, profile, create/join forms, room lists, help, result) and `ModernPongRooms.swift` (lobby, seat lobby, tournament roster, play list, bracket, group bracket, standings). Flow logic is in `MPController.swift`. |
| `multiplayer/PrivateMatchActivity.kt` | `MPController.launch` and `MPMatchLink.swift` (classic two-player fixtures), `ModernPongView.classicMatchScreen` |
| `multiplayer/PongModels.kt` (`Session`, `MatchRecord`, `PongRules`), `CrossFixture.kt`, `ControlChoice.kt` | `MPMultiplayerModels.swift` (`MPSession`, `MPFixture`, `MPRules`, `MPSequenceGate`, …), `MPGroupMatch.swift` (`MPCrossFixture`), `MPKnockout.swift` (`MPControlChoice`) |
| `multiplayer/GroupMatch.kt` | `MPGroupMatch.swift` (`MPGroupTournament`, `MPTableSimulation`) |
| `multiplayer/Knockout.kt`, `CompletionText.kt`, `MatchText.kt` | `MPKnockout.swift` (`MPKnockout`, `MPCompletionText`, `MPMatchText`, `MPKotlinRandom`) |
| `multiplayer/KnockoutBracketView.kt` | `MPKnockoutBracketView.swift` (classic bracket) and `ModernPongRooms.groupBracket` (group tables per round) |
| `multiplayer/PongCodec.kt`, `PongRepository.kt`, `FirebasePongRepository.kt` | `MPRepository.swift` (`MPCodec`, `MPRepository`, `MPLocalRepository`, `MPFirebaseRepository`, `MPRepositoryOrder`) |
| `multiplayer/MatchLink.kt` | `MPMatchLink.swift` |
| `multiplayer/BotRoster.kt` | `MPRoster.swift` (unchanged) and `MPRules.housePlayer` / `copyNumber` (house copies "Kyra 2", …) |
| `multiplayer/RoomBook.kt` | `MPPreferences.swift` (saved rooms, completion and celebration flags) |
| `multiplayer/LobbyAudio.kt`, `LobbyEvents.kt` | `MPController.lobbyCues` + `MPAudio` |
| `multiplayer/Nicknames.kt` | `MPNames` in `MPPreferences.swift` (existing) |
| `multiplayer/ExpandButton.kt`, `MenuExpansion.kt`, `MenuScrollView.kt`, `SettingSelector.kt`, `BotPicker.kt`, `HousePlayerPicker.kt`, `GuideDialog.kt` | SwiftUI equivalents in `ModernPongView.swift` (`expandHeader`, `controls`, `carousel`, `housePicker`, `help`) |
| `VictoryConfetti.kt` | `MPVictoryConfetti` (existing, `MPKnockoutBracketView.swift`) |
| `ModernEngine.kt`, `ModernGame.kt`, `ModernEvents.kt`, `Tuning.kt`, `ModernTutorial.kt`, `ModernCourt.kt`, `ModernAudio.kt` | Classic two-player game kept from Modern Ping Pong: `MPEngine.swift`, `MPPhysics.swift`, `MPTuning.swift`, `MPTutorial.swift`, `MPScene.swift`, `MPAudio.swift`. The fork's changes are ported: `suddenDeath` (1:0 tie-break), `alternateServe`, and the Beginner aim reset. |
| `LocalizedActivity.kt` | The `hebrew` flag from the app language, with RTL layout (since 2026-10-04: `MPText`, six languages; see the update at the end) |
| `NetworkState.kt` | The repository connection state (`connected` / `connecting`, offline note) |
| `monetization/*` | Not ported (see below). `MPAds` has no ad unit. |
| `LandscapeStrip.kt`, `MatchSceneLayout.kt` (the landscape strip, v36) | `LandscapeStrip.swift`; `MPXStrip.swift` (`MPXStrip`, `MPXStripText`, `MPXStripCourt`); `MPXMatchLayout` in `MPXUI.swift` |
| `RemoteHitEase.kt` (v36) | `RemoteHitEase.swift` (`RemoteHitEase`, `BallTrail`) |
| `cross/TableOcclusion.kt` (v36) | `TableOcclusion.swift` |
| `multiplayer/ResultCard.kt` (v36) | `MPResultCard.swift` |
| `GuideDialog.kt` (`GuideFit`, v36) | `GuideFit.swift`; the card is `MPXGuideCard` in `MPXUI.swift` |
| `cross/CrossFraming.kt`, `cross/CrossCamera.kt`, `FootworkDrag.kt`, `cross/ScoreCardNames.kt` (v36) | `CrossFraming.swift` (`CrossFraming`, `CrossCamera`, `CrossShot`, `CrossBox`, `MPFootworkDrag`, `CrossScoreCardNames`) |
| `cross/CrossStance.kt`, `cross/HouseTargets.kt`, `cross/TeamRoomEnd.kt` (v36) | `CrossStance.swift`, `HouseTargets.swift`, `TeamRoomEnd.swift` |
| `ProfileAvatar.kt` (v36) | `MPProfileAvatar.swift` |
| `GameView.kt` (`CameraChoice`, `OrientationChoice`, `GameTips`, `GameNotice`; v36) | `MPGameChoices.swift` (`MPCameraChoice`, `MPOrientationChoice`, `MPGameTips`, `MPXGameNotice`) |
| `PongTextInk.kt`, `PongButton.kt`, `PongHudLines.kt`, `NicknameRow.kt`, `PongAlignedBlock.kt`, `PortraitCleanup.kt`, `PongContrast.kt`, `PongCodeField.kt`, `multiplayer/EliminationStages.kt` (v36) | `MPScreensV36.swift` |
| `ControlSelectorUi.kt` (v36) | `MPXControlSelector.swift` |

## Feature inventory

**Ported**

- **The 3/4-player game:**
  - Geometry: arms, territories, radial nets, centre post, and the round hub for 3 players.
  - Ball physics in fixed 1/120 s substeps.
  - Referee: a miss gives the striker +1 and the responsible receiver −1; a fault costs only its owner 1; nobody drops below 0. The serve rotates every rally. Each rally resolves exactly once. Classic and elimination scoring.
  - Shots and aiming (Beginner, Standard, Pro), house players (strategy, variation, serve reliability, timing), the cross guide (tutorial drills and the guided tour), and the event and sound policy.
- **Court (SpriteKit):**
  - Per-seat rotation (your seat at the bottom), and an overview / full-screen camera toggle that is remembered (`MPPreferences.crossFullScreen`).
  - Scoreboard, name tags, +1/−1 notes, receiver highlight, an off-screen ball arrow, and upright characters with legs.
  - Pause, restart and settings: players, control, target, opponents.
- **Home and flows, as on Android:**
  - Friendly tables of 2, 3 or 4 seats, with a seat lobby (take or change your own seat; the host places house players).
  - Tournaments of classic pairs (round robin 2–8, knockout 2–9) or group tables of 3/4 (round robin 3–8, knockout 3–32), including the elimination game type.
  - Group round-robin points 3/2/1/0, group-knockout "top two" with tie-breaks, duels and walkovers, and knockouts of any size.
  - The classic bracket and the group bracket.
  - A court pauses while a human of the fixture is away, and resumes from the latest checkpoint after the app returns from the background.
  - Completed entries are not kept in the saved-room list.
  - Completion texts, headlines and confetti.
- **Online code:**
  - The Firebase root is `minikCrossPong`, under the Android app name `minik-cross-pong`.
  - The wire format and the CrossLink protocol (protocol-2 checkpoints, the actions ring with seat/stage/rallyId/hitIndex/strike, `MPSequenceGate`, authority = smallest human uid) are byte-compatible with Android records.
  - Firebase arrays and index maps are both accepted, and so are legacy `a`/`b` pair records.
- **Offline:**
  - Without a `GoogleService-Info.plist` for `com.appsbybros.minik.crosspong`, `MPFirebaseRepository.configured()` returns nil and the app uses `MPLocalRepository`.
  - Nothing crashes. Practice, local cross games, the guide, local friendly tables with house players and the house-only tournaments all work.
  - The forms show the Android offline note. Join says "Online rooms are not available in this version yet."
- **Ads and purchases off:** there is no ads or purchase UI and no ad request (`MPAds.interstitialUnit` is always nil, so the Google SDK is never started from `MultiPong/`).
- **Texts:** English and Hebrew are verbatim from Android, with RTL. Since the 2026-10-04 update (end of this document) also
  Spanish, Arabic, Hindi and Dutch from Android's catalog, with RTL for Arabic too.

**Partial**

- **Online play is ported but dormant.** No Firebase registration file for `com.appsbybros.minik.crosspong` exists in `Config/Firebase/`, and none was added: creating one would need the Firebase console or API, which this port was not allowed to use. Online rooms start working once a plist for that bundle id (project `minikswish`) is placed in the target's resources. `MPFirebaseRepository.configured()` checks the bundle id and the project. The database rules candidate (`Tests/MultiPongFirebase/rules/merged.json`) has not been deployed.
- **Art.**
  - The seven characters with Android legs sheets use the Android body and legs art (`mpx_*`).
  - Kyra, Coach67 and Miniko use the existing shared Modern Ping Pong atlases (`mp_bot_*`) without separate legs, as before.
  - Fonts, exact sizes and colours follow SwiftUI/SpriteKit defaults close to Android, not pixel-identical.
- **Commerce.** `Sources/RootView` (shared, not editable here) may still start the shared commerce controller for this product variant. Multi Ping Pong shows no purchase UI and makes no ad request, but a StoreKit product query by shared code is outside `MultiPong/`. Check this when App Store products exist.

**Not ported, and why**

- **Android monetization:** `monetization/*`, `AdCoordinator`, `RemoveAdsBilling`, `MonetizationActivity`, access codes and `monetization-backend/`. The task requires ads and purchases off.
- **Android device QA tooling** (`tools/*.cjs`, `firebase.device-qa.json`): this is Android/ADB-specific.
- **Rules generator and production reader** (`firebase/generate-rules.cjs`, `knockout-rules.cjs`, `read-production-rules.cjs`, `live.rules.template.json`): the iOS mirror stores their outputs (`rules/crosspong.fragment.json`, `rules/merged.json`, `rules/current.json`) and never reads or deploys production.
- **Android-only unit tests:** monetization, Firebase activation through Gradle properties, sprite sampling of Android bitmaps, and the Modern Ping Pong engine tests that are unchanged in the fork. See the test section.

## Decisions

- **Invalid input is clamped, not rejected.** Where Android `require`s valid input (geometry seat count, referee target, classic scoring with more than two players, start scores, match goal), the Swift port clamps or corrects the value instead of throwing. A corrupt online record can therefore never crash the court. Restores of checkpoints still throw (`CrossStateError`) and are rejected as a whole, as on Android.
- **CrossLink constructor.** The four Android `require`s in the `CrossLink` constructor (2–4 players matching the match, seat
  kinds in fixture order, the fixture's first server, a networked match when there are remote humans) are not repeated in
  Swift. `MPController` always builds the match from `CrossLink.seats` and `CrossLink.firstServer`, so they hold by
  construction.
- **CrossLink writes outlive the link.** The checkpoint, action and result writes run in `Task`s that hold the link
  strongly, as the Kotlin repository callbacks do. The last checkpoint written by `close()` therefore still reaches the
  database when the owner drops the link immediately (`crossLink?.close(); crossLink = nil`).
- **Tolerant records.** `MPBot` and `MPIdentity` decode like Android `PongCodec.bot` / `PongCodec.identity`:
  - A missing stat reads as 5 and a missing skill as the accuracy.
  - Every decoded value is `safe()`.
  - One older or partial house record can no longer fail the whole participants map of a room.
  - A new duel fixture stores its authority like every other fixture.
- **Android behaviour restored after review:**
  - **Local repository** (`MPLocalRepository`):
    - It reads its store on every call, so two instances agree.
    - It refuses a duplicate code.
    - It stamps creation and activity times, but `mutate` stamps activity only on a real change.
    - It keeps checkpoints only in UserDefaults, refuses to store a non-plist value, and removes them on leave.
  - **Room flows:**
    - `refreshRooms` skips failures instead of failing as a whole.
    - A failed room transition only affects the room still shown, and `maybeStart` is revisited only after a success.
    - Returning from the background reattaches the full room observer without stale cues.
    - A friendly house player's seat is chosen inside the transaction.
  - **Forms and results:**
    - Friendly rooms are created with legs 1 and win points 3.
    - "Points to win" opens at 7.
    - A finished local match does not show its result again after the guide.
- **Kotlin `Random` parity.** `MPKotlinRandom` replays `kotlin.random.Random(seed)` (XorWow) exactly: `nextInt`, `nextInt(until)`, `nextDouble`, `nextDouble(from, until)`, `nextBoolean`, `nextLong`, `shuffled`, `random`. Seeded house players, table simulations and knockout draws therefore choose as on Android. The values were checked against kotlin-stdlib 2.1.0 (see `KotlinRandomParityTests`).
- **Classic first server.** The first server of an online classic fixture is the authority, as in the Android rule. The old iOS copy used `match.a`.
- **Local strike identity.** Android publishes a local strike when it is a new object (`!==`). iOS numbers strikes (`CrossEngine.localStrikeID`) instead.
- **Live action order.** Buffered live actions are applied in (rallyId, hitIndex, sequence) order (`MPRepositoryOrder`), which also covers Firebase delivering children out of order.
- **Presence.** Lobby presence follows Android `syncLobbyPresence`. iOS uses one presence for lobby and court, so a court about to launch keeps it rather than dropping and reopening it.
- **Re-entrancy.** `MPLocalRepository` notifies synchronously, so presence acquisition and release, and `MPSubscription.close`, are re-entrancy safe.
- **Assets.** The Android `webp` files were converted to PNG, giving about 21.8 MB.

## iOS differences

- **Rendering.** SpriteKit replaces Android Canvas. The table outline is unioned with `CGPath` set operations (iOS 16+), the far end of the table is drawn with the same perspective factor, and the full-screen camera follows the local seat.
- **Navigation.** Navigation is SwiftUI routes (`MPRoute`) instead of Android activities. Back follows the Android order.
- **Language.** Hebrew comes from the app or system language rather than an in-app language activity. Since the 2026-10-04
  update the app follows the primary device language like Android `LocalizedActivity` (see that section).
- **Lifecycle.** The app returning to the foreground re-opens the room observer and, for a fixture court, returns to the lobby. The court then re-opens from the latest checkpoint, like Android `onResume`.

### Known smaller differences

These were found in review and left as they are. None affects scoring, the wire format or the rules.

- **Court:**
  - When the engine is swapped (an elimination stage change), `CrossScene` cancels the touch in progress and clears the floating +1/−1 notes. Android keeps both.
  - The ball shadow is a solid ellipse rather than Android's radial gradient.
  - A room's cross match screen also shows the overview / full-screen button.
- **Lists:**
  - The friendly participant row and the house-player and "mine" lists are ordered by id. Android uses map order.
  - The profile avatar is picked from a grid instead of Android's house-player picker with a "Use this character" button.
- **Records:**
  - `MPSession` decodes `participants`, `connections` and `seats` as whole maps: one malformed entry empties that map. Android decodes them entry by entry.
  - A house profile outside the roster (impossible in the new `minikCrossPong` namespace) uses the roster tuning formula, not Android's generic accuracy formula.
- **Local (offline) repository, inherited from Modern Ping Pong iOS:**
  - Presence is one slot per player, not one token per subscription.
  - `observe` sends nothing for a missing room.
  - `leave` drops a local tournament instead of applying the tournament leave rules.
  - A duplicate code reports the generic error text.
- **Controller messages and flows:**
  - A classic match-link error shows as an alert, not as the inline warning line.
  - Cross-link failures show "Connection interrupted…" rather than the raw message.
  - There is no dedicated "Another player connected" text when a delete is refused.
  - A new identity starts at nickname 0 instead of a random one.
  - A fixture that finishes while the app is in the background shows the room on return, not the result dialog.
- **Classic engine** (unchanged `Sources/ModernPong` behaviour):
  - House controls apply only when the engine has a bot.
  - The lowest level has no separate "move the paddle" status.
- **Pure-function differences** that tests document:
  - Invalid group-table shapes return an empty design or simulation instead of throwing.
  - `MPMatchText` has no `standing` builder and no three-argument `summary` builder. Neither is used by the Android UI.

## Tests

### Unit tests (`Tests/MultiPongTests`, target `MultiPongTests`, `@testable import MinikMultiPingPong`)

The suite has 291 ported XCTest methods plus the existing `MultiPongAppTests`. Every method names its Kotlin original in a
`// Kotlin: <name>` comment. Where Kotlin `require`s and Swift clamps, the test asserts the clamped value; each such
place is commented "Swift clamps instead of throwing". Kotlin assertions that cannot run on iOS are written as
`// Not ported: <name> — <reason>` comments. Shared helpers (Kotlin `CrossTestSupport.kt` and `CrossEngineSupport.kt`)
live in `CrossTestSupport.swift`.

| Kotlin test (828c6fc) | Swift file | Ported / Kotlin |
| --- | --- | --- |
| `cross/CrossGeometryTest` | `CrossGeometryTests` | 12/12 |
| `cross/CrossBallTest` | `CrossBallTests` | 13/13 |
| `cross/CrossRefereeTest` | `CrossRefereeTests` | 19/19 |
| `cross/CrossShotsTest` | `CrossShotsTests` | 15/15 |
| `cross/CrossBeginnerAimTest` | `CrossBeginnerAimTests` | 3/3 |
| `cross/CrossControlTest` | `CrossControlTests` | 12/12 |
| `cross/CrossHouseTest` | `CrossHouseTests` | 8/8 |
| `cross/CrossEventsTest` | `CrossEventsTests` | 3/3 |
| `cross/CrossRallyTest` | `CrossRallyTests` | 3/3 |
| `cross/CrossExerciseTest` | `CrossExerciseTests` | 3/3 |
| `cross/CrossMatchTest` | `CrossMatchTests` | 7/7 |
| `cross/CrossModesTest` | `CrossModesTests` | 10/10 |
| `cross/CrossNetworkTest` | `CrossNetworkTests` | 9/9 |
| `cross/CrossLinkTest` | `CrossLinkTests` (in-file fake repository) | 11/11 (two constructor `assertThrows` not ported) |
| `cross/CrossAdversarialTest` | `CrossAdversarialTests` | 24/24 |
| `multiplayer/GroupTournamentTest` | `GroupTournamentTests` | 12/12 |
| `multiplayer/GroupMatchModelTest` | `GroupMatchModelTests` | 16/17 (`lobbyReadyCueListensToEverySeat`: the cue logic is private in `MPController`) |
| `multiplayer/GroupMatchAdversarialTest` | `GroupMatchAdversarialTests` | 15/15 (two partial) |
| `multiplayer/MatchTextTest` | `MatchTextTests` | 4/4 (`standing` and the 3-argument `summary` builders do not exist on iOS) |
| `GameModeTournamentTest` | `GameModeTournamentTests` | 19/19 |
| `ClassicTiebreakTest` | `ClassicTiebreakTests` | 3/3 |
| `ClassicFixesTest` | `ClassicFixesTests` | 2/2 |
| `KnockoutTest` | `KnockoutTests` | 12/12 |
| `MultiplayerTest` | `MultiplayerTests` | 20/20 |
| `RoomPolicyTest` | `RoomPolicyTests` | 5/6 (`noticesUseStableMatchIds…`: iOS retired the notice book; nickname validator checks not ported) |
| `LobbyPauseTest` | `LobbyPauseTests` | 2/2 |
| `TournamentUpdateTest` | `TournamentUpdateTests` | 7/8 (LobbyEvents / RoomStartGate are private `MPController` state) |
| `FriendlyFlowTest` | `FriendlyFlowTests` | 3/3 |
| `UnifiedFriendlyTest` | `UnifiedFriendlyTests` | 3/3 |
| `BotRosterTest` | `BotRosterTests` | 8/9 (atlas cell mapping is private in `CrossScene`) |
| `PeerMatchTest` | `PeerMatchTests` (in-file fake repository) | 3/3 |
| — (iOS only) | `KotlinRandomParityTests` | 5 (reference values from kotlin-stdlib 2.1.0) |

**Not ported**

- **Monetization tests** (`monetization/*Test.java`, 59 tests): ads and purchases are off in this app.
- **`FirebaseActivationTest`** (Gradle properties) and **`SpriteSamplingTest`** (Android bitmaps): these are Android-only. The iOS equivalents are `Tests/MultiPongFirebase/tests/configuration.test.cjs` and the asset catalog.
- **The unchanged classic-engine tests:**
  - `ModernEngineTest`, `ModernDifficultyControlTest`, `ModernFollowupTest`, `ModernRefinementTest`, `ModernTutorialTest`, `SwipePhysicsTest`, `ServeFlightRegressionTest`, `PointPowerTest`, `PracticeRallyTest`, `BeginnerAndStrategyTest`, `MinikMotionTest`, `ControlAndCompletionRegressionTest` and `ProfileAvatarTest` (102 tests).
  - These files are byte-identical to Modern Ping Pong `7f5dd0a`. Their iOS counterpart is the classic engine `MPEngine`, which is unchanged from `Sources/ModernPong` apart from the fork's three changes (sudden-death tie-break, alternating network serve, Beginner aim reset). That engine has no XCTest suite in this repository either.
  - Its seeded RNG (`MPRandom`) is not Kotlin's `Random`, so most of these exact-rally tests would need redesign rather than a port.
  - The three fork changes are covered by `ClassicTiebreakTests`, `ClassicFixesTests`, `MultiplayerTests` and `PeerMatchTests`.
  - Porting them was started but stopped by the account usage limit. Suggested follow-up.

**Expected to differ at runtime** (faithful assertions kept):

- **The bidi tests** in `MatchTextTests`, `GroupTournamentTests` and `GroupMatchModelTests` lay out text with CoreText instead of `java.text.Bidi`. They need CoreText to treat Unicode isolates the way Java does.
- **Statistical tests seeded through `MPRandom`** (`BotRosterTests`, `ClassicFixesTests`) keep only Kotlin's bounds.
- **Long simulations** (`CrossAdversarialTests`, `CrossMatchTests`, `GameModeTournamentTests`, `GroupMatchAdversarialTests`, `CrossLinkTests`) take tens of seconds in a Debug simulator build.

Nothing here has been compiled or run. This Windows machine has no Swift toolchain. The checks that were run are listed below.

### Firebase rules (`Tests/MultiPongFirebase`)

The folder mirrors the Android `firebase/` verification:

- **`rules/`**
  - `merged.json`: byte-identical to `firebase-setup/merged-database-rules.json`.
  - `current.json`: the live-rules snapshot the merge was checked against.
  - `crosspong.fragment.json`
- **`tests/`**
  - `crosspong.test.cjs` and `pingpong-regression.test.cjs`: verbatim except for the three rule-file paths.
  - `configuration.test.cjs`: rewritten for iOS. It checks the `minikCrossPong` root, the `minik-cross-pong` app name and the bundle id in `MPRepository.swift`, the closed root, and this folder's emulator configuration.
- **`firebase.json`** (database emulator on 127.0.0.1:9000) and **`package.json`** (`npm run test:emulator` with `--project demo-minik-crosspong`).

Result on 2026-10-03, local Firebase RTDB emulator only: **64 tests, 64 passed, 0 failed**.

- The run used the Android `firebase/node_modules` (firebase-tools 15.31.0, cached database emulator v4.11.2) through `NODE_PATH` and JetBrains Runtime 21.
- Isolation:
  - It ran from a scratch copy of the folder, with an empty firebase-tools configstore (no login token, MOTD marked fresh).
  - A preloaded Node guard refused every non-loopback DNS lookup or socket in every Node process. Its log stayed empty.
  - Nothing was deployed, and no Firebase or Google service was contacted.

To rerun on a Mac, from the folder:

```sh
npm ci
npm run test:emulator
```

## Checks run

- **Syntax:** every `MultiPong/*.swift` and `Tests/MultiPongTests/*.swift` file parses without errors with tree-sitter-swift. Bracket balance was checked as well (`Scripts/audit-multi-pong.py`).
- **Compile review:** line-by-line, against the real declarations, for all new and changed production files and all test files. Definite compile risks were fixed (expression splits for the type checker). Doubts are listed in the final report.
- **Static audit:** `python3 Scripts/audit-multi-pong.py [--android <MinikCrossPong checkout>]` checks:
  - the shared entry points;
  - the Firebase root and registration;
  - that no ad unit is configured;
  - the rules-mirror hash;
  - `@testable` imports;
  - bracket balance;
  - optionally, every Android SHA-256 below (all 138 matched).
- **Kotlin `Random` parity:** the Swift algorithm was replayed in Python and compared with values printed by kotlin-stdlib 2.1.0 on the JBR, for int seeds, negative seeds and long seeds. They are identical.
- **Firebase rules:** passed in the local emulator, as above.


## SHA-256 of the Android files used

Hashes are of the committed blobs at `5c1aa4d` (`git show 5c1aa4d:<path> | sha256sum`), the Android commit this port matches
since the 2026-10-13 sync; `python3 Scripts/audit-multi-pong.py --android <MinikCrossPong>` re-hashes them at its
`ANDROID_COMMIT`. The original port read these files at `828c6fc`, and the 2026-10-07 update at `1908719`. 38 of the files
below changed between `1908719` and `5c1aa4d`; the 2026-10-13 sync at the top of this document says what was ported from
them. The files added since `828c6fc` are listed at the end, those added since `1908719` last. The working copies on the
Android machine have CRLF line endings, so their working-file hashes differ. `MinikPingPong@7f5dd0a` was used only as the diff
base, to find what the fork changed, and is not listed.

Kotlin sources (all of app/src/main/java/com/appsbybros/minik/pingpong) (57 files):

```text
97e6c175c9bcfde4eb07e42150a9b5306e889cca8ed46df5c74446a49947a197  app/src/main/java/com/appsbybros/minik/pingpong/ActorPresentation.kt
53411f3236c67bf7edfa5ff798e653332114c480b33d2dd4598cbbe14dfa3ca4  app/src/main/java/com/appsbybros/minik/pingpong/BotArt.kt
6316c60e10bdc428d1c08a1898abf466a61fdee18d4652b1fa91a499742074dc  app/src/main/java/com/appsbybros/minik/pingpong/BotPicker.kt
fdfebcabec8852c833c5532d0d0aab05b6603f42ddd20eca724d8482ce036238  app/src/main/java/com/appsbybros/minik/pingpong/GuideDialog.kt
a237466a01c684e2af095fbba55c7e29d950eed58640485f6f56236e26de586a  app/src/main/java/com/appsbybros/minik/pingpong/HousePlayerPicker.kt
b490e3c79d8b28314c6f1c966ea350a744e9bbcfdc92f3d5bae242bac9766989  app/src/main/java/com/appsbybros/minik/pingpong/HouseStrategy.kt
da4ab8e6825bb4b62a3336d4911f8484e914db0fb65050e93285739e37629f78  app/src/main/java/com/appsbybros/minik/pingpong/LocalizedActivity.kt
f152395827b3e876c91159278332b85023acb71a3a6633cfd2f183af1ee02bec  app/src/main/java/com/appsbybros/minik/pingpong/MinikMotion.kt
3363065ffdd13048f5c6ceda8555cdb011ba09c8aa503868c2153cc58b504d7e  app/src/main/java/com/appsbybros/minik/pingpong/ModernActivity.kt
8c3d6bc0c7891ab7143223269b28057106d142cf7c26ceea7bfe4e4d5086ca25  app/src/main/java/com/appsbybros/minik/pingpong/ModernAudio.kt
c1634ba1dfac0b271e9be1a7ae1ed5f2d154b81610aea605593094ac23d9e6f1  app/src/main/java/com/appsbybros/minik/pingpong/ModernCourt.kt
1dbfeb8393f3eaebc673d566819a1446742302633e85c387491b892a13460e48  app/src/main/java/com/appsbybros/minik/pingpong/ModernEngine.kt
ba7e218ec5a9bb30448306d90d44ac14808d4648cd02c6f57f5c43962950ab45  app/src/main/java/com/appsbybros/minik/pingpong/ModernEvents.kt
fd3d0001f76bd05107e332d75ec448704fdbddce900959742f099995954c4fa4  app/src/main/java/com/appsbybros/minik/pingpong/ModernGame.kt
2dc6e620d4fffe644beff37ec3efc4cc7255b3036db01abd34c4a6c5407cb3e7  app/src/main/java/com/appsbybros/minik/pingpong/ModernTutorial.kt
226aa095b7d6b860125859a70e25125b1203789058659d870a58ca1daaf7ac44  app/src/main/java/com/appsbybros/minik/pingpong/NetworkState.kt
948f4ce9e37c370e52ddfa428ee195aabbf0067aa169a2d0509554cda0370dc0  app/src/main/java/com/appsbybros/minik/pingpong/RallyVariation.kt
ce317e516ea428a3c681a41f0653ffe6a58fd6d84450adf8cdad8469740f179a  app/src/main/java/com/appsbybros/minik/pingpong/SettingSelector.kt
d657d63391fbd3002c38933b847fabb89a1bf0291c3a439a7a7402806782e5ed  app/src/main/java/com/appsbybros/minik/pingpong/SpriteSampling.kt
d8791489501a20a8f3694bdd901c36b49915e6ac5e233cd767f088d15acb16cb  app/src/main/java/com/appsbybros/minik/pingpong/Tuning.kt
37be9d496034a3b9aaaac518077d62146996270c88a50fc828d9972547a55d4a  app/src/main/java/com/appsbybros/minik/pingpong/VictoryConfetti.kt
9e688d9ce87d723772f6a3bffb5b66b3e23c64477643752476e8643dee95c30d  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossActivity.kt
ba5bfe0e3638e7b18e753139197b573ed3f495ffa21c2c83bceff0df01acb0b5  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossBall.kt
cf0b61f8125aab1c225154c05980f1a66dbac2c156d8ded13bf59712f49f13ec  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossCourt.kt
78aafceec5f9563151bc47ba750c9a49be0f1fa45465520f8ad70a1714a8f10c  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossEngine.kt
ecd8868d326a0d57dc672db01b04d5dc54ec86c62c6e8035a658d09ae8f03dcc  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossEvents.kt
191f173cbbcb4c5ccb668dfec2dd9e47dd6ee073c233911496fc8ff584d77fa8  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossGeometry.kt
fdbb018a560d4ff0f9ea4bf0e05610cc28eb693270d973871092dfa8a37703a0  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossHouse.kt
e5047b87a691b317f54b625f98e2835371806c8482776d084308d6a42fe3e633  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossLink.kt
a12f2a0ace4d02acc6fe8d12e8a3f73e7d9e9236db36f00070c66c274347cafd  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossMatch.kt
13287205caac3dc878c6f6100ff153e61bd6ee874fdc93cc3b8f981d5956255b  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossReferee.kt
7e79424fbee5ad294e5d05e6d5149b88082634817233ac9007b30c507ec1ed04  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossShots.kt
5bfb7533c6d8948f0dd6cda0179270da7bf770f1e3a902787adf4b66095541a2  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossState.kt
7ab7eabcd361731124d839d9d299d47eaa3c7abe4ed803b7d9dd89cdde5cd5aa  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossText.kt
d6e14e8d5f475287a1de9401385b752ed6bf26711b12ff87ad1794b1309171d8  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossTutorial.kt
8e1908d4c70eef01554e4f791a682e5a348a3995a4585abbbb89af3fbd51a6cf  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/BotRoster.kt
d1dee0c8e77dec54ba07f6974fc273b91a68b5e8e5ad3aeef7105614c908030d  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/CompletionText.kt
4bb38dab3c7ec0ec8c6925a4fbaca0058d75d70cda96af09c707c878a433ae19  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ControlChoice.kt
02675891e0d31c9999770178c72b6d41a5271672c11737e73b3d91448ab3289a  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/CrossFixture.kt
24f8cab6dd3db9d999b810ca7a9cb3537ca794dd164f940eee14e034583facc5  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ExpandButton.kt
c74bce80caad5be0042566cb90be695c4f9aee4d992ab966344b585f0e5f3fd6  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/FirebasePongRepository.kt
7cf29d21153a42435b17a5009a1f9c1823be812639d0fe1999e5970f89a631c9  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/GroupMatch.kt
5d413f5e06594dccdf35f52c2e7e8a1ef0025adc0fb1dd9f2b37aa7e23b57215  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/Knockout.kt
20faff32b86da634af584ec81d134187d3cb9379d171a679ea086bce6c8d250b  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/KnockoutBracketView.kt
a06c683dc320e2dc049ffef10cb2c0fcf5b48d1277d8e97c950183958aa4afd2  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/LobbyAudio.kt
9305c1faca41d216793755116ecd230971e23cf4caa5bc6fe478488120ac60e3  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/LobbyEvents.kt
fbbc314fc4097160a361da29d84180b75f3c379ccf74833b78db471c0b318d70  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/MatchLink.kt
0bc051ebbbde053c2420ad3170ff5a5faddc4f1ed3e60486c3c5cd60b02a5f6a  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/MatchText.kt
1558269ac8f2769cbc6cc9710912362a5395b87d39bd20218385700f50e258b3  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/MenuExpansion.kt
5ba15a361ad0228240d11ccb6a8455ea11c0b18e9a61714b48aa513aa5451320  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/MenuScrollView.kt
fb11e7c8107f69796da0c88582ff5c33156577596dc5bb3476f11a9cc45c823f  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/Nicknames.kt
4e3a90aa9347a2099d409d13a2508f05612682254fa691524a07914ff0077519  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PlayActivity.kt
9729c963acd3e00b624e340d25904eac4a34c4f5ef9bc79f54661a92241e4ed8  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PongCodec.kt
2035b4a3793920d8e6ee09b3e98cca3eb22367cf236ec4f780c79564d69dd416  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PongModels.kt
f5f9c92512b0e55d4eca15fc85d15e684d834853120855619b7e65b89041a944  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PongRepository.kt
4d80ab957732610014301e744c93b7bb00c1e55cfe8498db851677b6305dbe6d  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PrivateMatchActivity.kt
1124fda7d746f636813f3ed6de8d73fbb1b0589551b98c94954b01ba5803d776  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/RoomBook.kt
```

Resources (texts and converted art) (17 files):

```text
23bd961ecd0545937beacf91435cea97969289da90cf35fdf6bd5555ef8d2680  app/src/main/res/values/strings.xml
2f85b71485c1c53743ba49f7a1d30827c6637a9618980c7bba276fe4f8104bde  app/src/main/res/values-iw/strings.xml
bb61cf126def0c0b2f1af4f34c3171b93770723f694dd42949e25229a97f5085  app/src/main/res/drawable-nodpi/app_icon_cross.webp
9b18d3c8b42cd646453882eea3204b10c42c82bff4fdf308fc202d48530db90e  app/src/main/res/drawable-nodpi/bot_amber.webp
e1d069ebd454d1eeb05263f29660b5d5ab22389291e07635e290718acf6b691a  app/src/main/res/drawable-nodpi/legs_amber.webp
3cb9a966ac623eb356f931b8e94e3e21cb748fcebafd7455f702902f406234f8  app/src/main/res/drawable-nodpi/bot_comet.webp
f8644286e5bb1008ba56904ae800be3e047e8bc41bc8e1978506794febddc644  app/src/main/res/drawable-nodpi/legs_comet.webp
565696812d7edb0cf800bb1a21de35e2ff91841dff37174e6ae69f2753ad55d1  app/src/main/res/drawable-nodpi/bot_flare.webp
bbb9f43e786c1eb0e6a7537467a17eb6e16dde2b4c498f26855567f3a3f57341  app/src/main/res/drawable-nodpi/legs_flare.webp
4f463df6fd2004d56ad60bfe8dfafbddf39854a0ed13dddf9ab4078c3a900d4a  app/src/main/res/drawable-nodpi/bot_gaya.webp
a728d62881fd123254b2eba3a49cd1624347955db8227e19ae69e5820591fcc3  app/src/main/res/drawable-nodpi/legs_gaya.webp
3144cabf603f9b99591cd189bf6f0d0d771feb6bc9cb50de97491dfcb623192a  app/src/main/res/drawable-nodpi/bot_june.webp
0399abc1a296958ad0ad90f4dbe61b79206c72d3e2e1e8dec0565631ef11422b  app/src/main/res/drawable-nodpi/legs_june.webp
ddc80c99c253a16325083883bfd9432dea5f20f2e7c2330ccf2db6242ecae032  app/src/main/res/drawable-nodpi/bot_mia.webp
c51d3848ece1b05fdc14400a85740cf5c6055f943245fe3b40f1a16cd17cd7e9  app/src/main/res/drawable-nodpi/legs_mia.webp
4487ad66fbae95be4469ce91e4c0ac1c2e6b130227667d8416ad2c58cb1ed628  app/src/main/res/drawable-nodpi/bot_moshiko.webp
5b04765ecaadca0d24706096bea9a01ec9ca114e7b0722ee4b4e6c8d48549e50  app/src/main/res/drawable-nodpi/legs_moshiko.webp
```

Unit tests (app/src/test, ported or reviewed) (54 files):

```text
3357b9d3135a69226aa108f0472c1597680a66ac7264d5c8bf4e2a15ee9dcdd5  app/src/test/java/com/appsbybros/minik/monetization/AccessCodesContractTest.java
0a2c7a7df3b90cec6ef6c8dbfea5130d9b702bcfbf227d41b5abf14f6d6fb6f9  app/src/test/java/com/appsbybros/minik/monetization/AccessTokenRulesTest.java
818e643f0fe9d3f12ee385015063a61aec1d9ddba1eedc7c8cbbe8077695f730  app/src/test/java/com/appsbybros/minik/monetization/AdPolicyTest.java
959f8ef51b2622ca38903468a490d59f1ab1c7a5cdb2f36ec1f13646ca7d6f32  app/src/test/java/com/appsbybros/minik/monetization/EntitlementStoreTest.java
45f938e0850f7f8c6a96b81f86d786dca8dcbbf22d69be18e64212518f0580ac  app/src/test/java/com/appsbybros/minik/monetization/LicenseReceiptTest.java
dfbdb53b01e219f5952c01e107f503f389e1e5f0d1a93ebd5effd483bdbef50d  app/src/test/java/com/appsbybros/minik/pingpong/BeginnerAndStrategyTest.kt
bfac0b3965ed78593556448775f4a34b703fbf21a8d0038d2184efec28624c78  app/src/test/java/com/appsbybros/minik/pingpong/BotRosterTest.kt
7ea3267a1db951d2709f99fe8d1b968a7821b66b31d2422c098ffeeef015c215  app/src/test/java/com/appsbybros/minik/pingpong/ClassicFixesTest.kt
350be385df7ff2a1324932eb5bbb879f224e7c7dfb02f5953025865c18332e7e  app/src/test/java/com/appsbybros/minik/pingpong/ClassicTiebreakTest.kt
70e7d70943027ebb2f02908d81362519d9a2fbf2b25d83376fbc598ddda767c5  app/src/test/java/com/appsbybros/minik/pingpong/ControlAndCompletionRegressionTest.kt
283f75e8bbdc0b296bcc710aff9c709cfc9b034243c034d576a4bee59b1628cc  app/src/test/java/com/appsbybros/minik/pingpong/FirebaseActivationTest.kt
a26d4f90ceeb60c2b0dfeb03f0321f91cefc86438e7a022e3f9370a61dee51d1  app/src/test/java/com/appsbybros/minik/pingpong/FriendlyFlowTest.kt
aa9024e861dea092c401bb128edda5eb2ab88a55c7ecb1727536f577955eeadc  app/src/test/java/com/appsbybros/minik/pingpong/GameModeTournamentTest.kt
1b6fa92e5b406e7e03f8711f4ee01e28bfea71856ac31c46429b06163da1abf2  app/src/test/java/com/appsbybros/minik/pingpong/KnockoutTest.kt
bd927c709c9ab96aa453601beef875f57077300311a81988e2826c7b78307cb0  app/src/test/java/com/appsbybros/minik/pingpong/LobbyPauseTest.kt
40bd0310d709dc66fa78156b7cc019e7b1b178d1943aecc058f1dd2302d2dd6a  app/src/test/java/com/appsbybros/minik/pingpong/MinikMotionTest.kt
f151396b23f93535b13e453462bcdc6859e83840d7dc3fd18ae1c1a30daf936a  app/src/test/java/com/appsbybros/minik/pingpong/ModernDifficultyControlTest.kt
f889c4b088a44cf19e8f0e0c4d548ea55a9df0b9837f70ce6c5019e06e913bbb  app/src/test/java/com/appsbybros/minik/pingpong/ModernEngineTest.kt
199506c5ce09639a04708eb58ec095e523bfa76fdbf2024a916eef0725bc76be  app/src/test/java/com/appsbybros/minik/pingpong/ModernFollowupTest.kt
896e7619b83df04278dda1a95656ec57b944b5624a407c3f1f19ad555b0ea202  app/src/test/java/com/appsbybros/minik/pingpong/ModernRefinementTest.kt
d3eb80365ebe7fcbef01ab24dada8e41c88e84a6eae8740b5257712fc1b338cb  app/src/test/java/com/appsbybros/minik/pingpong/ModernTutorialTest.kt
37e47c55c4806df3c691baaff128b5283da8acc6b3c55166dc08230b328c6846  app/src/test/java/com/appsbybros/minik/pingpong/MultiplayerTest.kt
b326eb2c4ac91b49262d7d426f6796cc57870e45d59bee0f013fef2b8cb9f4a5  app/src/test/java/com/appsbybros/minik/pingpong/PeerMatchTest.kt
18072c570aa208dc54e393c283f0e06348929e914c85284165a600b5482d11b6  app/src/test/java/com/appsbybros/minik/pingpong/PointPowerTest.kt
eef15534c5c9a9d05d5edb000c48c6b3cbab8c71f2fd8f18e32588e10c8d5603  app/src/test/java/com/appsbybros/minik/pingpong/PracticeRallyTest.kt
b953ea9a6d1ab27271efd903b4766601eeb933a1289344d2f8e7ea15332e85f0  app/src/test/java/com/appsbybros/minik/pingpong/ProfileAvatarTest.kt
8f0707218249891ea3e8d781d3bb79881aba27be9bf2054ad890782289a80d5a  app/src/test/java/com/appsbybros/minik/pingpong/RoomPolicyTest.kt
de7c430f2701c74c8d6c09ceaa3f3634139943b2d56f52ee742c9ccc43f4d3b2  app/src/test/java/com/appsbybros/minik/pingpong/ServeFlightRegressionTest.kt
0cf449d4c37adf327135f198cfef9cbb31aab047e50c81f03f0c69a5b4ab3892  app/src/test/java/com/appsbybros/minik/pingpong/SpriteSamplingTest.kt
51bcf40f69bec38c50ba3e60b3d8d9e4968c6de88602ba0684b03fa43a91f98c  app/src/test/java/com/appsbybros/minik/pingpong/SwipePhysicsTest.kt
34994da24a112664ab03b4ab435780c28e808e722d8b563ff3c08ac4899d01f2  app/src/test/java/com/appsbybros/minik/pingpong/TournamentUpdateTest.kt
6bfe1129902dc28e6b06e23015bad6d56164d927f74823d01b571634a66155d0  app/src/test/java/com/appsbybros/minik/pingpong/UnifiedFriendlyTest.kt
942abb567bea0108290878b4dbf0a29ee34f1fe219dd3241302e8f6b234130f9  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossAdversarialTest.kt
ba595d6a2f5b6872e643879ffed659a5b2ae1bb6d1383f84779099c1a1f56680  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossBallTest.kt
42062fbf25c34f5c7c5e320988b90f26d92ffe585598f0244fdc44dd7c00ab68  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossBeginnerAimTest.kt
d44429f3e8f70e9f85a3e8296119b332dd01b499127b20265dbdcf1af18343b9  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossControlTest.kt
53d0e46da002a2897dfffc380db7c0a9c0c25c1c42d9f3d347cd992556abab40  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossEngineSupport.kt
c550ee08e122a7df11e23f81b4281f5dc141e532839bd87a3f1841047869033c  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossEventsTest.kt
2722d47e42ddf86171e02200db9301cd9b606c14cf4335462a8326161b382c76  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossExerciseTest.kt
098e28eb89b6eb31a94f4eb65595bd03401fbebd48a755902fc87bbf16e308e4  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossGeometryTest.kt
8272e2fac76efd58df71850aed6563d06b2e4e2d18c304faffe88929c1578fd8  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossHouseTest.kt
95aaa23ba1181b22aa7e74f105849fe801339d2c28da6e3f8ea7147d58c8ff7d  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossLinkTest.kt
c021b9838c671a06f2936fbda3785e968d86b7e362c465a1d895087a115d7484  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossMatchTest.kt
3b995f5267f8a2b1813718ddea2132b239a2b3a901adfb6c986c8222a639a353  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossModesTest.kt
e7efabf7323de7155f923df0eb7fac64941eb7f52ee2c289ecd339cdbc76e992  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossNetworkTest.kt
76865cedc6b81b0a4888ab3ca7a7b83be30d28bff86eaf0f62fbf7075b02ec4c  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossRallyTest.kt
06e2012004d02e00bd6fc660d162e6834061ff414a81b055cbe357e73a014944  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossRefereeTest.kt
378d638be22a47dd0d37b789215cac2005b83b3c65e43839c8285592ffc605c4  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossShotsTest.kt
bdbd279ef7eaf6ba02f8ebaa62e669d7a059000caa0db61fde9203b0f55713e9  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossTestSupport.kt
279934726be9876962d37b6a8ef63c2ab56a8461b4e8cf7e9cb054fe4b5b8949  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/GroupMatchAdversarialTest.kt
0c91635db7026b8429c0a3aa7d18409d212ad4452780ae98028c37b43258d265  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/GroupMatchModelTest.kt
2e0c7e39588e6e98a100a71d1f7d08f126d68112fc3b141a1557282d9ceffe2d  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/GroupTournamentTest.kt
8ede08976a4cf47d96209ca5ea89bef51f72c834eadd9598c01e26eef8ffd6e6  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/MatchTextTest.kt
0304ce7735d4f4f4ee4723126eb245ccd12e26a6f6e22dc8534ff3db93164156  app/src/test/java/org/json/AndroidJsonForTests.kt
```

Firebase rules, tests and configuration (9 files):

```text
6020a7fc40899509f4709d531f5b298d8cd1a63157705a133440d0270facda97  firebase/README.md
fd4865faf4b97c2be6ca062ff9901fab59609579a2cbf473a9cd973b3bc8e9f8  firebase/crosspong.rules.fragment.json
3d44d94a6cad6b9364fd76f6e1b21016e857dd96b54f9be303a0279041d4798f  firebase/package.json
c62426d2d972d7988d9383b0b63ae9506d45acef8733859daf528ca8a54b2199  firebase/tests/configuration.test.cjs
e0fcfd485ad48079b395d62f6bed296535e4a60a864a28e540b3209d734ef8df  firebase/tests/crosspong.test.cjs
911482b5e9da99ce3aa4a21a37b50a45f506a31bfc2785ee605c97a936ea9732  firebase/tests/pingpong-regression.test.cjs
eb60d8c525bf443018dff3c1a420b3646dc323f06cd4240aea6d8c70fa48750b  firebase-setup/current-database-rules.json
4fa06ac66c97ed98a97d949213c19b241f7bc5d366a401fbeec0fc42078cb3f3  firebase-setup/merged-database-rules.json
67ee6a435147a9802fce092951a1a5a60934c1ea77536fd34f6d833009371131  firebase.emulator.json
```

Design reference (1 files):

```text
89d04d8c3d903b37a964bd00ef26a515c9250b8695053006f6762ea09a2f9c7c  docs/CROSS_DESIGN.md
```

Added since `828c6fc`: the six languages and their tests (used by the 2026-10-04 and 2026-10-07 updates) (7 files):

```text
78fce8bd16b0b9f1c2faeffff647ef9007cc2eee37044d13595ce12f7031b79e  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
4bb329f4df53ed0283dffb53d3b2f645990b6f3a27ddfa7716b7afce1bcd9030  app/src/main/res/values-ar/strings.xml
18383d07348fa27fc1a4eb5ed53cd67a480ce1cbf80ae24b6096b663df513662  app/src/main/res/values-es/strings.xml
62bb4dff10e41742ce4e35d889d633bc08b8dc52f40cdcd80356c8edd621ff2c  app/src/main/res/values-hi/strings.xml
dcbbc1c3d0c3b7f20a224f7157ac29d2f71d0fbb514d18319161e5bea8fb7d43  app/src/main/res/values-nl/strings.xml
c0ecbdbe6f8fe561f99475d8e1b5f704cbfeaa0aaa9abac562a5e41afb07e816  app/src/test/java/com/appsbybros/minik/localization/LanguageTest.kt
1eb8a56ec0b81aebe996dc239fb4ea20f1a74c0fa71bc78ebc33e13556ab3f30  app/src/androidTest/java/com/appsbybros/minik/pingpong/LanguageDeviceTest.kt
```

Reviewed and not ported (Android purchases and build, and the QA notes that describe the 2026-10-06 changes) (3 files):

```text
2c163794345244e6bcc34677d0bf8c148da219c0cd9b31c99639e7125b7d984c  app/src/main/java/com/appsbybros/minik/monetization/MonetizationActivity.java
354d30f1df807d6e72ceb32cf724642ee4c228b22a68708b587ae8c8c10eb2a9  app/build.gradle.kts
9c48a800a781bb966749a054481e6560552d20294d41f0f94f345d273f16df97  docs/qa-2026-10-06.md
```

Added since `1908719`: Kotlin sources of team play, reception assistance, the journey, online team rooms, the pose atlas and the menus (2026-10-13 sync) (17 files):

```text
c61f588ff5321b3f2de7168cb51e16a8716b8f0ec186811b5a60bbe0ba2b6f9b  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossTeams.kt
859906d9130809ab5ef698b8ee4a75335164f69b79fd8b4cef2d3ae125276113  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossTeamRoom.kt
4c871645dc170426d707032bd92187f3cf65841ea657ebca5ff5dab938e1cf8c  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossOnlineTeamsActivity.kt
afb9bd8c2ad1e4c8729c6bac38aa02eda710dbc66446232fbfc025fba94e38c1  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossPractice.kt
bcddf7fd0bdc9eaa06d28d08c864316f0ae810f596c4b93f415035294271354c  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossJourney.kt
47ba5530da3a4bab7727b6278ea79fc6a42408029c5bc48f42268eeb18c45d77  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossJourneyActivity.kt
9ba2733cabd83de432c4a82be580a49fe4a7837256c85f08bfb4a9f049704abe  app/src/main/java/com/appsbybros/minik/pingpong/ReceptionAssist.kt
4ec3a3d4efae8e6c4ef49b13464a9e8874673351bf55ee56eefc210675e9e00c  app/src/main/java/com/appsbybros/minik/pingpong/ReceptionCamera.kt
7bbb147f2e0b0efd423184587b8921e8c9bb8c879d2f7036ecd55b22ba771da4  app/src/main/java/com/appsbybros/minik/pingpong/TeamLineup.kt
530efdf254dd46f0d1ba28c312580a3d8c4c81eddf8bd743e606fc2dc4b2eead  app/src/main/java/com/appsbybros/minik/pingpong/TeamLobbyCards.kt
1e310e753da895eb76bd2bd32c5ec8067185c91849ae9963148e607a4ff7be38  app/src/main/java/com/appsbybros/minik/pingpong/TeamPlayerIdentity.kt
7888cf435f57e8f3d5135a1dc4f0025fc4061e203da6d5e7662e024020dc4944  app/src/main/java/com/appsbybros/minik/pingpong/TeamVictoryView.kt
c7cb5c5d7b9e746ba089b46cfcd60938084db28ae22812cece850a64430c4d96  app/src/main/java/com/appsbybros/minik/pingpong/PongPlayerAtlas.kt
67684b07b830d98fdd4f2806de0c4bfea5210e320e0ace6b66c35a95d0c320d9  app/src/main/java/com/appsbybros/minik/pingpong/MatchSceneLayout.kt
7134b64f53f6583b4e635e6641f4ab243bc38b6c110c9f3b902b0f18234e00e5  app/src/main/java/com/appsbybros/minik/pingpong/PongMenuMusic.kt
1f18b6e83c7151ba07eab66b4d9990482fb71fbeaa25c5423bcc869d089f7354  app/src/main/java/com/appsbybros/minik/pingpong/ReadingPanel.kt
a612381b5fc6d679f03b87773a70e1b471f4e4b4604f5edcb94aaa6392edc149  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/MenuMoreFrame.kt
```

Added since `1908719`: texts, art and sound (2026-10-13 sync; the PNG sheets are copied as they are, the webp and OGG files converted) (47 files):

```text
58a9ff2ecf8e42f76c784aba5fba7bfa1db58883afcf63a9958c578f507bce83  app/src/main/res/values/journey.xml
6f01d1cbeea8f2ab24bdce84e7116a882244df24e7d1a11a022f785c488895f1  app/src/main/res/values-iw/journey.xml
af0bd24eed1b55296e27b86b4995ff0ab7ace178ef469fca9f43fffb420112a6  app/src/main/res/values-ar/journey.xml
9c2df7652815e63e930900712eb34802c10d53500c9d978cd4d077537bf2f783  app/src/main/res/values-es/journey.xml
527eebe33f86df6d043ed61bc62e4fea929d5d1d12f9cebd26f267a00bc4d469  app/src/main/res/values-hi/journey.xml
65f206fb094df4a5aad1eb363f0bf69c22008beb9eb629c18395f1bd389ca0fa  app/src/main/res/values-nl/journey.xml
8dbc200a989971afd225b170dbaec79bf2ca6519de654253282d97f3bb7aef8f  app/src/main/assets/pong-poses/atlas.json
3c1f5ecad2c94d9f3d64f95b1f4bdb3d79480f64745f6c15e537ff2a82f47713  app/src/main/assets/pong-poses/amber.png
cc8472c12ab4041e455a14395b5ba1f58211f63be05daea53d640dcc43153409  app/src/main/assets/pong-poses/amber-walk.png
664985915ce4f036fcac233db6a08c2a7643e16cd6e14ed2726038804041d3ef  app/src/main/assets/pong-poses/coach67.png
bd71241194b35eb3531175d3f8fe2a65bc93a27760d54b0a750c7490a9dc0195  app/src/main/assets/pong-poses/coach67-walk.png
479cd285a1cb3fb5274a92e2ed2e746af43033ca413cb5247ca11e8591e1def2  app/src/main/assets/pong-poses/comet.png
8fd338c73bedf2870514f627fbbae6a7712f1c70273a807a61bc4d8930cabaae  app/src/main/assets/pong-poses/comet-walk.png
1ecf9039af7f5e1fe8c3c8b030d83d4122b46c54be50e4fa673cd41268672f9c  app/src/main/assets/pong-poses/flare.png
2da698edc69452f216faa687f960111100bf8833f8def5e9f160bc06b3d580df  app/src/main/assets/pong-poses/flare-walk.png
d3cf14ffd50a682a4d7fa4a6f1757974ac91d979d0bd3fd147afe9cd2c057acb  app/src/main/assets/pong-poses/gaya.png
3fa96c08832691db7ca28976b06c54c6d78c13e83efec4f96f03cd72755e25dd  app/src/main/assets/pong-poses/gaya-walk.png
e5612bd220dec893be1d8968f860cc6232233166e9fcdc0db225c5a867fe8b9c  app/src/main/assets/pong-poses/june.png
f9d1888c987afce996a2e7ba96f574ffddf5a8b0f3bea9f4d3d98409d209091a  app/src/main/assets/pong-poses/june-walk.png
eb4b263f6c965055d6e23c9b4c0236dc756610624a2a2fd4d2aaa51293996027  app/src/main/assets/pong-poses/kyra.png
8f43bf98faa519a9c27bc04af584ae63da2f09d313e377c6caf2cb3dcb0f7dc1  app/src/main/assets/pong-poses/kyra-walk.png
892d56c0e544cef40919683038386485977f7f1b85e98d3922a30827be80f4be  app/src/main/assets/pong-poses/mia.png
5b5d1d6af97a454d188f23906ae38fbff5bbe3e2a694050beabdd1b4997eabc5  app/src/main/assets/pong-poses/mia-walk.png
4a1f00c99ef332ea160d7edba7cfda133d8711b4f3d174f554e181fc3d508e9f  app/src/main/assets/pong-poses/minik.png
ac4a2fbff3723b32dd5dd0c956859319c6335802dcd3d831ec0d30f87d6ed0be  app/src/main/assets/pong-poses/minik-walk.png
7948a2f53a70c8b73d94f28a21173ff403ea55586cc73c8b56b8f897aedd3636  app/src/main/assets/pong-poses/miniko.png
f69ae0daaa57eb3a91c82961017d327987879227525a9a623842f479af83bd65  app/src/main/assets/pong-poses/miniko-walk.png
0420f1eda907bfd73fd9f03c055c0201feca4f52ca6f052ffd23279d16b85bc7  app/src/main/assets/pong-poses/moshiko.png
724ea3960799cd506775e84e905c6d2fe12e51159dbc597854ac8d2e8a3a41f2  app/src/main/assets/pong-poses/moshiko-walk.png
61491ac078dc9cec53fff05302a57a56ba9aba23a53fc6384af5a14a4f722daf  app/src/main/assets/team-celebration/amber.webp
14de8efc2a86d0ebed5d089dad7b0822efc4789b7210470ff6fbb8471e762cd7  app/src/main/assets/team-celebration/coach67.webp
cdff140135fcd524b7d6bc839df9e2cbe076468ed1e6517ee55f7cb7c59bd3a5  app/src/main/assets/team-celebration/comet.webp
4fca70b0916e0bddd3caee74ee5f34810e52ce91422806d9699b9eff24d2fd7c  app/src/main/assets/team-celebration/flare.webp
11807974e2e073833ccf67ad77a8ff4eb00b5176f0d1a2ab9e1694c4c3fa6dbd  app/src/main/assets/team-celebration/gaya.webp
23fbe421ea99f8b577fe7b5cfede2d5875b98bcace6259de7d2f041ee9b317c0  app/src/main/assets/team-celebration/june.webp
2c0619fc335a03a1143e4baec109ea3da1f273784fcf24602b68bd2096e0b262  app/src/main/assets/team-celebration/kyra.webp
cd44de786acae57914bb68b10c64fe1d15086c138d3dcba8d4332abb2424b043  app/src/main/assets/team-celebration/mia.webp
ab316eabae11ed208d69a86e8a3f40f76b96026871d40822b8fcd2d0098ae811  app/src/main/assets/team-celebration/minik.webp
9ddb214fc04ceba95926ef5a583682ab8dc6a13171d4c5b68c57ec45f97857d9  app/src/main/assets/team-celebration/miniko.webp
10e800ea877fcf85e9b70acb16a72d021ad0c00565943c1cd941cadf76f0cfc6  app/src/main/assets/team-celebration/moshiko.webp
1ec45c8455648af3e065a04f3d07433a307cf15a7112795e9e4be5c29241d12a  app/src/main/res/drawable-nodpi/cross_sunset_landscape.jpg
ff9fd477a8ea1244275f5b7944df3597a8abc50dbb38b347fd50f6737c77e750  app/src/main/res/drawable-nodpi/cross_sunset_portrait.jpg
2c61cde99ba7c12113f7cf5c6ade02aac9de8e9ecd3ac10e8fd889a9cac57f63  app/src/main/res/drawable-nodpi/multiplayer_menu_landscape.png
6ed964a08e423029fec6bdb00fbb2c549cd3eea558e5cf5b5627b18898be5338  app/src/main/res/drawable-nodpi/multiplayer_menu_portrait.png
b5c1826926860dd2398f4884fad3b1732473e1c800dcf9aa2257ab4d212888ed  app/src/main/res/drawable-nodpi/tournament_remove.webp
96b0411395bdde1414b17996319f2eb603c4f7b34dd57cd23ff488636e5b4495  app/src/main/res/raw/pong_menu_remix.ogg
92b58e57217b3a793d21805e51adad4d8dbada6ab7530c85494c2d502a9ca420  play-store/current/source/sunset-logo/master.png
```

Added since `1908719`: unit tests (2026-10-13 sync, ported) (7 files):

```text
bb32734e95113b97f18b556b377571b12c87aab1cee228d76c87898c211c41fa  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossTeamTest.kt
4f95f2197e90b98a02f6ab271b9044db7425b2e5d853f8ecbe001e50426e3edc  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossNetworkTeamsTest.kt
91ecd036302f753bf74abf63869e864e7616965d64decbfb4b237da78723b63a  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossPracticeTest.kt
b5587170669d187637b2022754943a5236473aa51fd162226adb8d77b80387f1  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossSetGestureRegressionTest.kt
659c5256f76761753ce254be236a7580dc71404ac0ac9bcc9ac9b7ea5fcee6a1  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossTeamPaceRegressionTest.kt
2d348a61ecd97d3a376155938ddf512b6a48026ca3f61b1e3c00bc76aeb855a2  app/src/test/java/com/appsbybros/minik/pingpong/ReceptionAssistTest.kt
52e606253fe53848c44c2646190d3345115889dacecbafbda8e2d23b3a5bdac7  app/src/test/java/com/appsbybros/minik/pingpong/TeamLineupTest.kt
```

Added since `1908719`: Firebase team-room rules and tests (2026-10-13 sync; `lineup.rules.test.cjs` reviewed, not mirrored) (4 files):

```text
deebc153200097b2dda4145019c3d44269318495d1c836924d706e0716229535  firebase/cross-team.rules.json
a25de0a2742c3aa820a28e3cd5e64de00cae80c0118f62b5a4b77647feb43204  firebase/tests/cross-teams.test.cjs
1926e12b0287d7ac2c7e5f1ee801bb385a27deec6ed1fd2972a1b673ddbdc4b9  firebase/tests/room-identities.test.cjs
1cc2f5642212e4d43478504694184a004918b48e5512c7cef66050490560b263  firebase/tests/lineup.rules.test.cjs
```

Added or changed since `1908719`, reviewed and not ported (unused art code, Android ads and family messages, Android build) (2026-10-13 sync) (7 files):

```text
7cb19b114fcd93a8964db88630c5b8797ba245090281573ff2211728d57870ce  app/src/main/java/com/appsbybros/minik/pingpong/CourtPlayerArt.kt
1b17652f5dac7d4d72e08aa3ffbeefdc40ad7728ababbc3cddcadc860e2e451f  app/src/main/java/com/appsbybros/minik/pingpong/WholePlayerArt.kt
41aa34cfbbbef03fee9a4a61b273a4e69df6f4a9175016e05668dfa97df62f2b  app/src/main/java/com/appsbybros/minik/pingpong/JourneyCelebration.kt
dc7d18cefe6bde7f0752eefc0ceb8d5ca341093c151fd2304804b63562a4715b  app/src/main/java/com/appsbybros/minik/monetization/AdCoordinator.java
dcda02812781b23fa8f4c7be866432194826e2b2d766bfbe6ab19bd676408e4a  app/src/main/AndroidManifest.xml
d550e6adda3d28d21c5844cfe9781a01b0f29dbadf30ecf6cc6c95cd8ff4391d  firebase/generate-rules.cjs
7ae4c84dd32031070ff5e81a373f376b07fea23723c472159be2335537413796  BUILD_STATUS.md
```

## Update 2026-10-04: six languages (Android working tree on 828c6fc)

Source: the uncommitted working tree of `C:\Projects\MinikCrossPong` on top of `828c6fc` (the delivered revision in its
`delivery/revision-2026-10-04/`). It adds Spanish, Arabic, Hindi and Dutch to English and Hebrew with one catalog,
`localization/AppText.kt`, and passes the game's English/Hebrew text pairs through it. Android's `firebase/` did not change, so
`Tests/MultiPongFirebase/` did not change either. The Android repository was only read.

### What changed in this repository (uncommitted)

| Area | Files |
| --- | --- |
| New | `MultiPong/MPText.swift` (Android `AppText`: language rules and lookup), `MultiPong/MPTextCatalog.swift` (its 820 rows, generated from `AppText.kt`), `Tests/MultiPongTests/LanguageTests.swift` |
| Edited | `MultiPong/CrossText.swift`, `CrossTutorial.swift`, `MPKnockout.swift`, `MPKnockoutBracketView.swift`, `MPGroupMatch.swift`, `MPMultiplayerModels.swift`, `MPController.swift`, `ModernPongView.swift`, `MPTutorial.swift` |
| Project | `project.yml`: only the `CFBundleLocalizations` of `MinikMultiPingPong`, now `[en, he, ar, es, hi, nl]` |
| Audit | `Scripts/audit-multi-pong.py` (see "Checks run" below) |
| This document | this section and three pointers above |

The edited and new files have LF line endings. Git's index already stores LF for them, so the line endings add no diff.
`Sources/**`, other targets and the Firebase mirror were not touched. No `xcodegen` change is needed beyond the one plist value.

### Language rules (Android `LocalizedActivity` and `AppText`)

- **Device language.** The app language is the primary device language (`Locale.preferredLanguages.first`), read again whenever
  `ModernPongView` is created, as Android reads it in every activity. Only the language part counts ("es-MX" is Spanish; iOS
  "_" separators are accepted too), "iw" is Hebrew, and any language other than the six is English.
- **No in-app choice**, as on Android. Android's only override is a debug-build extra for its screenshot test, which is not
  ported. On iOS a language can be tried with the Xcode scheme's App Language or with the app's own Language row in the
  Settings app, which iOS reports as the first preferred language.
- **Right to left.** Hebrew and Arabic lay out right to left: the whole screen, its sheets and its alert (the layout
  environment is now the last modifier of `ModernPongView.body`), the back arrow, and the knockout bracket's cards, titles and
  player rows. As on Android, the bracket's column order (and its scroll anchor) stays mirrored for Hebrew only.
- **Host locale.** The shared `Sources/RootView` gives this app only an English or Hebrew `\.locale` and layout direction.
  `ModernPongView` no longer reads `\.locale`; it sets its own direction.
- **Names never translate.** House-player names, nicknames, stored names and network values never pass through the catalog:
  Hebrew names in Hebrew, English names in every other language, as on Android.

### How a text is looked up (`MPText.t(en, he, hebrew)`, Android `AppText.t`)

1. `hebrew` true: the Hebrew text.
2. English (or Hebrew with `hebrew` false): the English text.
3. Spanish, Arabic, Hindi, Dutch: the catalog row with exactly this English text.
4. Else the first `{0}` key that matches the whole text (longest key first, catalog order between equal lengths, each `{n}`
   as short as possible); its `{n}` are filled with the matched names and numbers.
5. Else the row of the text without its leading and trailing spaces, keeping those spaces.
6. Else a " · " prefix is kept and the rest looked up.
7. Else the English text.

`MPText.t(en)` (Android `AppText.t(en)`) uses the English text as the Hebrew one. The Swift ports call it exactly where the
Android working tree does, including the two double lookups: the whole rally outcome in `CrossText.outcome`, and the guide's
control line in `CrossTutorial.card` (its control name is translated before the line is looked up).

### Android → iOS mapping (working tree)

| Android (working tree on 828c6fc) | iOS |
| --- | --- |
| `localization/AppText.kt` | `MPText.swift` (`normalize`, `configure`, `configureFromDevice`, `language`, `rtl`, `t`, `translated`, `keys`; `MPTextTemplate` for the `{n}` keys) and `MPTextCatalog.swift` (the rows in Android order; regenerate with `python3 Scripts/audit-multi-pong.py --android <MinikCrossPong> --write-catalog`) |
| `res/values-ar`, `values-es`, `values-hi`, `values-nl` `strings.xml` | Not copied. Each of their 103 strings except four (the app name "Multi Ping Pong", "Minik" and two format-only strings, identical in every language) is a catalog row with the same translation in all four languages, so iOS shows them through `MPText`. This was checked string by string. Since `1908719` one Dutch string differs from its catalog row; the 2026-10-07 update ports it and makes this check part of the audit. |
| `LocalizedActivity.kt` (language, RTL, Back) | `ModernPongView.init` (`MPText.configureFromDevice()`), `he`, `t`, `backButton` and the layout direction; `MPController.hebrew` and `MPController.text` |
| `GuideDialog.kt` (RTL) | The guide card and the sheets read in the screen's direction |
| `BotPicker.kt`, `HousePlayerPicker.kt` | `ModernPongView.housePicker`, `carousel` and `statsLine` |
| `ModernActivity.kt` | Not applicable. Its three changed texts ("Match finished", "Opponent: ", "Select") belong to Android's local classic screen, which this port does not have. The Simple experience's own texts go through the same `t`. |
| `cross/CrossActivity.kt`, `multiplayer/PlayActivity.kt`, `PrivateMatchActivity.kt` (`tr`) | `ModernPongView.t` (also used by `ModernPongRooms.swift`) and `MPController.text` |
| `PlayActivity.avatarNames` | `ModernPongView.avatarName`: the six profile icons get these spoken names (they had no accessibility name on iOS) |
| `PlayActivity` share text (`AppText.rtl` gravity) | `ModernPongRooms.friendlyRoom`: leading alignment, which is right in Hebrew and Arabic |
| `cross/CrossText.kt` | `CrossText.swift` |
| `cross/CrossTutorial.kt` | `CrossTutorial.swift` (`controlName`, `side`, the control line, "Return the ball to …") |
| `multiplayer/Knockout.kt`, `CompletionText.kt`, `ControlChoice.kt`, `MatchText.kt` | `MPKnockout.swift` (`MPKnockout`, `MPCompletionText`, `MPControlChoice`, `MPMatchText.duelTitle`); `TournamentFormat.title` is `MPTournamentFormat.title` in `MPMultiplayerModels.swift`. `advanceText` stays English/Hebrew, as on Android. |
| `multiplayer/GroupMatch.kt` | `MPGroupMatch.swift` (`MPGroupTournament.stage`) |
| `multiplayer/PongModels.kt` | `MPMultiplayerModels.swift` (`MPGameMode.title`, `explanation`) |
| `multiplayer/KnockoutBracketView.kt` | `MPKnockoutBracketView.swift` |
| `test/.../localization/LanguageTest.kt` | `LanguageTests.swift` |
| `androidTest/.../LanguageDeviceTest.kt` | `LanguageTests.testSixDeviceLanguagesResolveTextsAndDirection` (in part) |
| `LocalizedActivity.visualQA`, the QA guards in `PlayActivity` | Not ported: Android device-QA tooling |
| `monetization/MonetizationActivity.java`, `app/build.gradle.kts` | Not ported: Android purchases and build (version code, test runner, a Fragment constraint). This app has no ads or purchases. |

### Decisions and remaining differences

- **House-player stats line.** Android's picker writes "Power 9  •  Forehand …" with "•", which never matches the catalog key
  "Power {0}  ·  Forehand {1}  ·  Backhand {2}  ·  Serve {3}", so Android shows it in English in the four new languages. iOS writes
  the English line in the key's form, so Android's catalog translation shows. The Hebrew line is unchanged.
- **Players steppers.** "Players: n" and "Standings points per win (pairs): n" are now `t("Players") + ": n"` and
  `t("Standings points per win (pairs)") + ": n"`, the labels of Android's selectors, which are catalog keys. The English and
  Hebrew output is unchanged.
- **Texts without a catalog row stay English** in the four new languages, exactly as on Android. Among the ported texts these
  are: "Elimination", "Winner takes all" and their explanations, "Bye · advances", "Playing now", "🏆 Winner!", "Who will win?",
  the bracket's spoken description, "Previous nickname", "Next nickname", the advance messages ("You reached the final!", …,
  which Android does not pass through `AppText`), and the two connection messages of a cross match.
- **iOS-only texts** have no Android counterpart and therefore no translation; none was invented: the header captions
  "Tournament match", "Ping Pong" and "Match result", "OK" (Android uses the system's OK), "Retry online connection", "Loading",
  "Expanded", "Collapsed", and the classic screens of the Simple experience (not reachable in this app). "Multi Ping Pong" (the
  app name) stays English, as in Android's four new `strings.xml`.
- **Digits** stay Western, as Android's catalog inserts them; `\.locale` is not changed.
- **Unit tests and the simulator language.** `LanguageTests` resets the language to English after each test, like Kotlin's
  `@After`. The other suites expect English for `hebrew: false`, as before, so they need a simulator whose first language is
  English (or Hebrew, or another language outside the six), which is the default.

### Tests

`Tests/MultiPongTests/LanguageTests.swift`, 9 methods; each names its Kotlin original:

| Kotlin | Swift |
| --- | --- |
| `LanguageTest.deviceTagsMapToSupportedLanguages`, `allFourLanguagesHaveCompleteCatalogColumns`, `rtlAndExistingHebrewArePreserved`, `placeholdersPreservePrivateNamesAndNumbers` | the same names, 4/4 |
| `LanguageDeviceTest.sixDeviceLanguagesResolveResourcesAndRenderCrossCourt` (instrumentation) | `testSixDeviceLanguagesResolveTextsAndDirection`: language, direction and a translated resource text for all six; the activity launches and screenshots are not ported |
| — (iOS) | `testLanguagesFollowAndroid`, `testPaddingAndSuffixKeepTheirSpacing`, `testGameTextsUseTheCatalog`, `testCrossTourTextsUseTheCatalog` |

Their expected texts were computed by replaying the `MPText` lookup in Python over the generated catalog and compared with the
Swift sources. Nothing has been compiled or run: this Windows machine has no Swift toolchain.

### Checks run

- `python3 Scripts/audit-multi-pong.py --android C:/Projects/MinikCrossPong`: OK. Besides the earlier checks it now
  - re-hashes the working-tree files of this update (the 138 committed blobs at `828c6fc` still matched; since the 2026-10-07
    update the audit checks these files as committed blobs of `1908719`);
  - compares `MPTextCatalog.swift` with Android's `AppText.kt` row by row (820 rows) and checks the hash it names;
  - checks every catalog row (four non-blank columns, no duplicate key, no placeholder missing from its key);
  - checks that `MPText.languages`, `MPText.columns` and the target's `CFBundleLocalizations` agree.
- Every `MultiPong/*.swift` and `Tests/MultiPongTests/*.swift` file parses without errors with tree-sitter-swift 0.7.4.
- A scan of every `t(…)`, `tr(…)`, `text(…)` and `MPText.t(…)` English literal against the catalog gave the lists in "Decisions"
  above; all the other ported texts have a row.
- Line-by-line compile review of every changed Swift file against the declarations it uses.

### Android files used (2026-10-04)

This update read 26 files of the Android working tree on `828c6fc`. It ported or used 24 of them, and reviewed
`MonetizationActivity.java` and `app/build.gradle.kts` without porting them (Android-only). Android committed all 26 in
`1908719`. 24 of them are byte for byte the files ported here: this was checked against the on-disk hashes that this section
listed, and against the copies that Android's QA pass of 2026-10-06 kept of its files before its changes. The other two,
`LanguageDeviceTest.kt` and `values-nl/strings.xml`, changed after this update; the 2026-10-07 update below ports them. The
blob hashes of all 26 at `1908719` are in "SHA-256 of the Android files used" above. The on-disk hashes of the files that the
audit reads from the working tree are at the end of the 2026-10-07 update.

## Update 2026-10-07: Android 1908719

Source: `C:\Projects\MinikCrossPong` at commit `190871983cb5b72715604d1e48b6dd6bb6c8a22f` ("Polish multilingual dialogs and
player tags; refresh store assets", 2026-10-06). Its working tree is clean apart from untracked delivery and store folders.

`git diff 828c6fc..1908719` touches 138 files:

- the six languages of the 2026-10-04 update, now committed;
- the device, language and large-window QA pass of 2026-10-06 (`docs/qa-2026-10-06.md`);
- store assets, privacy pages, QA evidence and build files.

Compared with the working tree that the 2026-10-04 update ported, only three app files differ: `cross/CrossCourt.kt`,
`res/values-nl/strings.xml` and the instrumentation test `LanguageDeviceTest.kt`. Two sources confirm this: the hashes
recorded on 2026-10-04, and the QA pass's backup of its files before its changes
(`C:\Projects\MinikProWorkspace\store-work\expanded-qa\before-changes\MinikCrossPong`). `AppText.kt` and Android's
`firebase/` did not change, so the catalog rows and `Tests/MultiPongFirebase/` did not change either. The Android repositories
were only read.

### Android → iOS mapping (1908719)

| Android | iOS |
| --- | --- |
| `cross/CrossCourt.kt` `drawTags` (player tags): the badge of every other player is anchored on that player's sprite: its stand line beyond the arm end, at the racket's sideways position, raised by 0.84 of the character's height plus 8 dp. It now sits above the head. Before, a separate world-height projection could put it over the face on tall screens. | `CrossScene.renderTags`, statement by statement (Android dp are iOS points). The viewer's own badge is unchanged. |
| `res/values-nl/strings.xml` `new_match` (dialogs): "Toepassen en nieuw spel starten" was shortened to "Nieuw spel starten", so that Cancel stays visible in the cross settings dialog. `AppText.kt` keeps the longer text, but Android shows this button through `getString(R.string.new_match)`. | `MPText.resourceTexts` lists the Android `strings.xml` texts that differ from the catalog row of their English text; this is the only one. `MPText.resource` (Android `getString`) shows it, in the apply action of the settings sheet (`ModernPongRooms.crossSettings`). `MPText.t` keeps the catalog text, as `AppText.t` does. |
| `androidTest/.../LanguageDeviceTest.kt`: in each of the six languages, both actions of the cross settings dialog must be fully visible | `LanguageTests.testSixLanguagesSettingsActionsUseAndroidResources`: in all six languages, the two action texts are Android's resource texts. The iOS sheet stacks its actions at full width, so there is no layout assertion to port. |
| `localization/AppText.kt` (unchanged) | `MPTextCatalog.swift`, regenerated with `--write-catalog`: the same 820 rows. Only its header changed; it now names `1908719`. |
| The other 23 files of the 2026-10-04 update (unchanged since then) | No change; `MonetizationActivity.java` and `app/build.gradle.kts` stay unported |
| `.gitignore`, `play-store/**`, `website/**`, `docs/qa-2026-10-06-results.json` | Not ported: repository settings, store assets, privacy pages and QA evidence |

### What changed in this repository (uncommitted)

| Area | Files |
| --- | --- |
| Court | `MultiPong/CrossScene.swift` (`renderTags`; the header comment now names `1908719`) |
| Texts | `MultiPong/MPText.swift` (`resourceTexts`, `resource`; header comment), `MultiPong/ModernPongRooms.swift` (the apply action of the settings sheet), `MultiPong/MPTextCatalog.swift` (regenerated, header only) |
| Tests | `Tests/MultiPongTests/LanguageTests.swift`: one new method (10 methods now) and the header comment |
| Audit | `Scripts/audit-multi-pong.py` (see below) |
| This document | this section, the hash lists of "SHA-256 of the Android files used", the 2026-10-04 file list and the pointers above |

`Sources/**`, other targets, `project.yml` and the Firebase mirror were not touched. Every edited file keeps its line endings.

### Audit

- `ANDROID_COMMIT` is now `190871983cb5b72715604d1e48b6dd6bb6c8a22f`, so `--android` checks the committed hashes above at
  `1908719`.
- New: `MPText.resourceTexts` must name catalog keys and catalog languages, and must really differ from the catalog. Its texts
  must be shown through `MPText.resource`, never through `t()`.
- New, with `--android`: every string of the working tree's `values-es`, `-ar`, `-hi` and `-nl` `strings.xml` is compared with
  the text that `MPText` shows for its English text in that language: the catalog row, or `MPText.resourceTexts`. That is 396
  strings. The four strings that are not catalog rows (`app_name`, `minik`, `guide_progress`, `guide_live`) must equal their
  English text. This automates the 2026-10-04 "string by string" check, and it is how the Dutch change was found.

### Checks run

- `python Scripts/audit-multi-pong.py`: OK.
- `python Scripts/audit-multi-pong.py --android C:/Projects/MinikCrossPong`: OK. All 148 committed hashes at `1908719` and
  the 6 working-tree hashes match. The 820 catalog rows and the 396 `strings.xml` texts agree.
- Every `MultiPong/*.swift` and `Tests/MultiPongTests/*.swift` file (68) parses without errors with tree-sitter-swift 0.7.3.
  The audit's bracket balance check passes for all of them.
- Line-by-line compile review of the changed Swift against the declarations it uses (`CrossGeometry.toLocal`, `fromLocal`,
  `home`, `CrossEngine.racket`, `CrossScene.screen`, `sizeAt`, `stand`, `character`, `Double.mpClamp`, `ModernPongView.he`,
  `action(_:color:_:)`).
- The new test's expected texts were taken from Android's `strings.xml` files, and the `MPText` lookup was replayed in Python
  over the catalog.

Nothing has been compiled or run: this Windows machine has no Swift toolchain.

### Android working-tree files used (2026-10-07)

The on-disk hashes that this update recorded were replaced by the 2026-10-13 sync: they are at the end of this document.

## SHA-256 of the Android working-tree files used (2026-10-13)

The files that the audit reads from the Android working tree on `5c1aa4d` (the catalog source, the `strings.xml` files and the
`journey.xml` files it compares), as they are on disk, `sha256sum <path>`. All have CRLF line endings.

```text
b29f4ad75c40dfdc0a68f46cba4e49e36e8c25b873f4d242b9f5a98cd2ae27de  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
645a460fc1dcd1887382e1008e27c0ca52ca0a08bf02d8ad3014abcfbf42c499  app/src/main/res/values/strings.xml
bc4081936b6ffab846eb9f97fe34e770a76939ead1694f001972aebdaf2300c0  app/src/main/res/values-ar/strings.xml
f05df446c7442e08358a943618438dbd6ecd26ad0645402a401bada51a64f553  app/src/main/res/values-es/strings.xml
fa85d402a42b1d09e7cb0bfe6c6097438be919561ecbaadd1457c772a458f533  app/src/main/res/values-hi/strings.xml
bf69da158d624f8900fcb9897b131d24b8391856a461f55d01e87acb69ab21c1  app/src/main/res/values-nl/strings.xml
1d697c98905cef94d93a6abf968aa0f7e6cd4a92dbde946c6879f57dbf791186  app/src/main/res/values/journey.xml
b566fe5cbeb7be75037ac0f763085cee750e4193d9c081e98d4eb58b88d1abb8  app/src/main/res/values-iw/journey.xml
b87334923e2cfe44492ac5b829cff165157ea9dfff859fcb9b1c8ce282d3c807  app/src/main/res/values-ar/journey.xml
74b3b3d17ec1fa5667a122612ab18e9c40f95cf8b113eb8c86b13f8bfd5a20ce  app/src/main/res/values-es/journey.xml
30d0d353e7ba817ea40bfa8abbb1763c948d6e4008459f5371a5804b83a788a3  app/src/main/res/values-hi/journey.xml
be595abdc338a2f48b75760ed718a42dcbb8843d68e4ee15a8842a932bbcf10e  app/src/main/res/values-nl/journey.xml
```

## Update 2026-10-14: Android 1dbfe33, 18cd99d, a247226

Source: `C:\Projects\MinikCrossPong` after `5c1aa4d`: `6d529a1` (version and store files), `cae4ee6` (rules and rules tests),
`1dbfe33` (results over the court), `18cd99d` and `a247226` (the home title). Only the last three change the app.

| Android | iOS |
| --- | --- |
| `MatchResultWords.kt`: the winner sentence in the six languages. In Hebrew and Arabic, a house character's sentence agrees with the character; a person's is neutral. Names are isolated (U+2068/U+2069). | `MPResultWords` in `MultiPong/MPXResult.swift`, with the same texts |
| `MatchResultDialog.kt`: a translucent card over the court ("★ Match results", the title, rank/name/score columns, the winner's row highlighted, a note, sky buttons), on a dimmed and (Android 12+) blurred window | `MPXResultCard` in `MultiPong/MPXResult.swift`. The court is dimmed but not blurred, so the live SpriteKit view never renders through a filter. |
| `CrossActivity.showResult`: the card replaces the dialog | `MPController.showLocalCrossResult` (rows instead of text lines) and `ModernPongRooms.crossResultView`, now over the whole match screen |
| `PrivateMatchActivity`: the room result card over the court, rows in placement order (or by score), the final duel as the note | `ModernPongView.roomResultCard`. The `.result` route of a room match keeps its court on screen, as the same view, under the card. |
| `CompletionText`: a friendly room's winner through `MatchResultWords.winner` | `MPCompletionText.headline` |
| `LocalizedActivity.screenBar`: the caption sets the bar's height | Already so on iOS (the header grows with its text) |
| `PlayActivity.page(mainMenu)`: the home title on one line, 24 to 16 sp, with a navy edge (rgb 20, 45, 92) over the sunrise | `ModernPongView.header`: on the home, no dark bar, one line, 24 pt shrinking to 16 pt, navy shadow |
| Unit tests: `MatchResultWordsTest`, and "won this match!" / "כל הכבוד ל־" in three test files | `Tests/MultiPongTests/MatchResultWordsTests.swift` and the same three assertions in `GameModeTournamentTests`, `GroupMatchAdversarialTests` and `GroupMatchModelTests` |
| `ResultPopupDeviceTest.kt` (device screenshots) | Not ported: an instrumentation test |

`AppText.kt` did not change, so the catalog is unchanged. The rules commit (`cae4ee6`) regenerated the merged candidate from
the live rules: `Tests/MultiPongFirebase/rules/current.json` and `merged.json` are its copies, its two tests are mirrored
(`reception-preferences.test.cjs`, one test in `configuration.test.cjs`), and the two `crosspong.test.cjs` checks that
failed on the old candidate hold again. iOS already writes `receptionPreferences` as `{version: 1, slow}`.

### SHA-256 of the Android files used at 1dbfe33

The audit now checks the committed files at `1dbfe33`. These are the files that changed since `5c1aa4d`, or were added;
every other committed hash above is unchanged at `1dbfe33`. Tests/MultiPongFirebase/rules/current.json and merged.json
are copies of the two rules files below.

```
b5d0d1fff5e13f18de8279331d25bf1f278e5ede1266b89d16cc387166e7ed93  BUILD_STATUS.md
17e53b3730ec26bac4f7c42ea74078c1d0073c3c0db6240a22accc2fff54101c  app/build.gradle.kts
d68e3d490000331e814d34f417438067f4c080ae7db10525689a43b6f29a09f0  app/src/main/java/com/appsbybros/minik/pingpong/MatchResultDialog.kt
b720186c451db52bd4d202e2a65bb8ac490618a1df99b9b2f50ceb0cc251064f  app/src/main/java/com/appsbybros/minik/pingpong/MatchResultWords.kt
eb9f9bae29ee826e5b34c6251dbadeffb835048453c4cd402228c637abbfb6f5  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossActivity.kt
ed36ca7110d2001942ef11ddd250d19d3959f49089cecc3994e53aaae5e8c67d  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/CompletionText.kt
70e6213db3633fb49c130d20282dfba9bd8a1140850df0e62496fa4c299ca95c  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PrivateMatchActivity.kt
d10a48598614a574a3f28de8a7268bd33c7d86358f61c27da2cf063f2a7e3fbe  app/src/test/java/com/appsbybros/minik/pingpong/GameModeTournamentTest.kt
7b5aaa9b80ed5fb7dbb7006f888e84dc26f84df709aaf6c89d017f3818ada33f  app/src/test/java/com/appsbybros/minik/pingpong/MatchResultWordsTest.kt
a6b3f5e85b4f708e16206ceed4eac994e3b0b2583f066b4222f417620f709ff6  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/GroupMatchAdversarialTest.kt
7f89b6a806aca0806604dd710e541fe4dbbde5b02bc4492550a14091c512cf0e  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/GroupMatchModelTest.kt
3e886fa49520eb6aadfe7ad8edc423309ceb89bc04264d122fa2e1eec01f4b35  firebase-setup/current-database-rules.json
0e5870834036b86ad5cce5482f1b87d6c0e9543039d3d5adb9e48750e19df460  firebase-setup/merged-database-rules.json
785cf61bb55eb5552fc8195dfc469d5471a9f1c44cdfe269976dd02b45381a7a  firebase/tests/configuration.test.cjs
5c4a348cbcdaff548222a868910cb270c54fc1d0c154d3c57a3507bc6e28d0e2  firebase/tests/reception-preferences.test.cjs
```

## Update 2026-10-23: Android 59e364d, 7e30425, 0e65d75, 613e95d, e93f86a

Source: `C:\Projects\MinikCrossPong` after `a247226`: `59e364d`, `7e30425` and `613e95d` (version only), `0e65d75`
(result-dialog buttons) and `e93f86a` (selectors and expandable labels). The store captures, QA files and `BUILD_STATUS.md`
are not part of the app; `AppText.kt`, the string resources, the tests and the rules did not change.

| Android | iOS |
| --- | --- |
| `MatchResultDialog.kt` (`0e65d75`): each sky button calls `FamilyButtonAlignment.bind`, so its lettering is centred on the raised face below the gloss and lowered 3 dp (MinikFamilyServices `31e380d`) | `MPXResultCard.button` already draws on `FamilyKit.SkyButtonStyle`. The lettering alignment is a family service: the iOS Family update gives `SkyButtonStyle` the same alignment for every button that uses it, so Multi Ping Pong needs no change of its own (adding one here would move the letters twice). |
| `SettingSelector.kt` (`e93f86a`): the selected text has a transparent background over the white sky gradient, a 20 dp chevron (2.25 dp stroke, points .29/.42, .5/.62, .71/.42 of a 48 dp box), and the text is aligned with the sky surface | No counterpart: the iOS forms use native pickers (segmented, or the menu style), not a white sky selector with a drawn chevron, as since `5c1aa4d`. |
| `multiplayer/ExpandButton.kt` (`e93f86a`): the caption and the +/− sign take the raised-face alignment of the button's sky surface | No counterpart yet: `ModernPongView.expandHeader` and `MPXSection` draw flat rounded fills, not sky surfaces, and Android's alignment does nothing without a sky surface. They take it once they move to sky surfaces. |
| `app/build.gradle.kts`: versionCode 7, versionName 7.0 | Not applicable (iOS versions are set at release) |

### SHA-256 of the Android files used at e93f86a

The audit now checks the committed files at `e93f86a`. These are the files that changed since `1dbfe33`
(`LocalizedActivity.kt` and `PlayActivity.kt` in `18cd99d`/`a247226`, already ported in iOS `5a4a2c5`); every other
committed hash above is unchanged at `e93f86a`.

```
29f36e060573430895922f6bf6d47cd614bb1b225fd56426b7c42758c0e81a56  BUILD_STATUS.md
19a77c01193103a6584e096931dcac52595b827f87dbc7ad06309cf77ac3bf21  app/build.gradle.kts
2c7e54f9fa2c051c4424e9301392e65aab4580cacf57e1f860f0026529c056aa  app/src/main/java/com/appsbybros/minik/pingpong/LocalizedActivity.kt
74c112915ed142bfb2c04927e4e8b64c4099013bc7d207ad903f90edc6e263f6  app/src/main/java/com/appsbybros/minik/pingpong/MatchResultDialog.kt
43f05a3faeb25c11d7d4821eea8464c7eaa527603f468b80fb8012302686eed5  app/src/main/java/com/appsbybros/minik/pingpong/SettingSelector.kt
df1f8690e1253bd6846f8c76b32e5e82e7501c370b8395f4c6c8c2861f1b9d40  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ExpandButton.kt
ce2064514165207079bfe849053e6dd8d5339c4de2441520027c2170824ef916  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PlayActivity.kt
```

## Update 2026-11-03: Android 86e5532, 7254ab2, 8da5c90, d1bf493, 6dc75e4, b244f25, 8fdf961 (version 8.0, the 22-issue report)

Source: `C:\Projects\MinikCrossPong` at `8fdf961` ("Document all 22 Multiplayer Pong fixes…"). The app sources are those of
`d1bf493`; `6dc75e4`, `b244f25` and `8fdf961` change only device tests, QA evidence, store media and documents. The fixes are
listed in Android's `docs/qa/issues-20261102/REPORT.md`. `ANDROID_COMMIT` is now `8fdf961`, the catalog was regenerated (it gains
Android's `issueReview2026` rows) and the audit also compares the new `values*/issue_review.xml` with `MPText.issueTexts`.
Not built on a Mac yet; the Windows type check passes for `MinikMultiPingPong` and `MultiPongTests` (0 errors, the same 2
warnings as before).

| Issue | Android | iOS |
| --- | --- | --- |
| 1. Hebrew "your ball" | `CrossText.kt`: the local player's out / own-side fault reads "הכדור שלכם…" | `CrossText.swift` |
| 3. Paddle through the table | `CrossCourt.kt`: the paddle head and handle stay in front of the tabletop | `CrossScene.renderPlayer`: the upper-body clip also holds an ellipse around the racket (1.5 r wide, 2.1 r below) |
| 4. Point feedback | `CrossScoreFeedback.kt`: pink loss / green gain outline for 1.8 s (220 ms on/off), also at zero, not restarted by a repeated snapshot | `CrossScoreFeedback.swift`; `CrossScene` boards (individual and team) |
| 5. One-on-one avatar | `ModernCourt.kt`, `NearPlayerProjection.kt`, `PongGait.kt`: the classic table shows the player's full avatar from behind, with the near-side perspective, the table legs and the walking gait; touches use the same projection | `MPScene.swift` (`showsLocalAvatar`, `layoutCourt`, `renderCompactFrame`, `updateLocalPlayer`, `renderLocalPlayer`), `MPFullPlayer.swift` (`MPNearPlayerProjection`, `MPGait`); `MPController.install(_:tutorial:character:)`. The guide keeps the paddle-only court. |
| 6. Transient start screen | `PlayActivity.kt`: a PLAYING snapshot launches the match before the room is painted | No change: `MPController.receive` sets the session and `maybeStart` switches to the match in the same main-actor turn, so SwiftUI never draws that lobby state |
| 9, 10, 16, 17 Daily brief | `CrossJourneyActivity.kt`: no "Resume team match" (moved to the team page); Start green, Your journey blue, one yellow endless playground for the current stage ("Practice without a limit" outside serving and paint); a 56 dp stars row | `MPXJourney.swift` |
| 11, 12, 14 Serving practice | "Serve to the marked court"; "Tap the highlighted court to serve" / "Watch where your serve lands"; no scoreboard or name scores | `MPXJourney.stageTitle`, `refresh`; `CrossScene.showsScores` |
| 13. Name tags | Light seat colours darkened to 60 % | `CrossScene.tagColor` |
| 15. Challenge result | "Challenge completed!", pink Back to menu, a bounded scrolling card | `MPXJourney.showResult`, `resultCard` |
| 16. Endless paint | `CrossPractice.kt`: the open paint playground has no 90-second limit | `CrossPractice.advance`; the HUD drops the clock |
| 18. Paragraph direction | Daily, help and settings paragraphs start at the reading edge | `MPXJourneyView.text(center:)`, `MPXReceptionSettings.note`, the menu forms |
| Journey map | No bottom Back; the header arrow returns to the Daily brief | `CrossJourneyModel.back`, `MPXJourneyView.list` |
| Help card | The stage name as title, only its explanation, "Next" | `CrossJourneyModel.showHelp`, the alert |
| Settings | Rate pink, Share yellow, Feedback orange; "+ / − Ball assistance" | `MPXJourneyView.settings`, `MPXReceptionSettings` |
| Orientation tip | `PongOrientationHint.kt`: "You can also play in landscape." at most three times per install, once a run, never after landscape play or while paused | `MPXLandscapeTip`, `MPXLandscapeTipProbe` (`MPXUI.swift`) on the journey, team, room and local cross courts; replaces the old "For a wider view…" toast |
| Home | Profile header "+ / −"; "New friendly game" and "New tournament" open setup pages (open-game limit first); tournament page has join-by-code and no Cancel; Saved games and tournaments both purple, white entries, an empty list cannot open | `ModernPongView` (`openSetup`, `friendlyOptions`, `tournamentOptions`, `tournamentJoin`, `roomSection`), `MPController.openLimitReached` |
| 20, 22. Nickname editor | 76 × 56 blue arrow buttons with 16 dp margins, start-aligned explanation, 24 dp above Save and 16 dp below | `ModernPongView.profileEditor` |
| Forms | Selector titles bold 18 at the start edge; only the selected control level is explained; "Points to win" remembered per kind; green Create | `ModernPongView.formTitle`, `controlHint`, `targetBinding` |
| Tournament Back | Ordinary Back keeps an unfinished tournament without a question | `MPController.back` (`.lobby`) calls `saveForLater()`; the old Save / Don't save dialog is no longer raised |

### Not ported, and why

- **2, 7, 21. Dropdown selection rows and raised-button lettering** (`SettingSelector.kt`, `PongButton.kt`, `PongTextInk.kt`,
  `PongRaisedLabel.kt`, `FamilyButtonAlignment.useFullRaisedFace`): Android text-measurement fixes for its own views. iOS uses
  native pickers and SwiftUI buttons, which centre their text already.
- **8. Parents / Remove ads link**: Multi Ping Pong on iOS sells nothing and has no such link.
- **19. Back arrow and title contrast** (`ic_back_bold.xml`, `PongHudText.kt`): the iOS headers draw on a dark bar (or, on the
  home, a navy shadow), not over the bright scene.
- **BotPicker, GuideDialog, MonetizationActivity, MatchResultDialog, HousePlayerPicker** restyling: Android dialogs with no iOS
  counterpart (iOS uses sheets and alerts).
- **Classic match screen layout** (`MatchSceneLayout` with the outlined score in the landscape dock): the iOS classic screen keeps
  its score row above the court.
- `faceOffset` of Minik's body in landscape (`ModernCourt.drawMinik`): iOS never applied this registration offset; with the wider
  landscape table it is a few points. Not added.
- Device-test and QA harness changes (`IssueReportDeviceTest.kt`, `qaFont`, `qaCapture`), the version bump (8.0, code 8), store
  media and documents.

### Tests

`Tests/MultiPongTests/IssueReportTests.swift`: Android `IssueReportTest` (zero-score flash, no restart on a repeated outcome,
gain/loss outlines, the Hebrew possessive, the endless paint playground past 90 s and its save/restore), plus the competitive
paint limit, the orientation tip budget (three shows; skipped or landscape runs do not use it), the near-player projection's
inverse, the gait cadence and the new texts' languages.

### SHA-256 of the Android files used at 8fdf961

`git show 8fdf961:<path> | sha256sum`. Every other committed hash above is unchanged at `8fdf961`.

```text
ce7257bfe5abd1683b4d2d37a97763dcb15c635281cf235140d587f5fd1dccd2  BUILD_STATUS.md
32bf927967ce31ca1bb01b39688ff0f0c446a4bb6491eb608d33d5a0c28bddaa  app/build.gradle.kts
2987d96115761bbe02b04e5934f9d9befe2b601cdc37cafba46c0e0d42d09828  app/src/main/AndroidManifest.xml
840c7815f08e44ebe918580627ade53357f5a1c6480e0db66d94943ab8820d19  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
2bb1c139efc414807decf1c5ae385a2a64401dd4cf1468b691e4b055ce7faced  app/src/main/java/com/appsbybros/minik/monetization/MonetizationActivity.java
fe46717c5d22a88c82edeeed5d28d4c0e1d91aafed1401248b2917e4c39d3ec1  app/src/main/java/com/appsbybros/minik/pingpong/BotPicker.kt
22556e581bcdca91a3644193ea89aa96299ef0e1d951342e8732b599c60b1a40  app/src/main/java/com/appsbybros/minik/pingpong/GuideDialog.kt
b196fdc7db06e4fb85f2b9ad85e9b26eb85adce416c1b5e8a176a55d8ece9046  app/src/main/java/com/appsbybros/minik/pingpong/HousePlayerPicker.kt
89d3871cdbfb0afd9fe92465320bdf2ebf11da954401962f675e103ba1d7ea3b  app/src/main/java/com/appsbybros/minik/pingpong/LocalizedActivity.kt
14c4c832e6edafabb710316c791fc63445c33b8cc5dcd1aa7353acbb3b15036e  app/src/main/java/com/appsbybros/minik/pingpong/MatchResultDialog.kt
150f3d11d8122612efca1561dda43f01ba6d1c7c3f967673c4b249a8e74ab4c2  app/src/main/java/com/appsbybros/minik/pingpong/MatchSceneLayout.kt
1a1e97f706882490934002da08d36da9efb659a5b61dde765754837963919db1  app/src/main/java/com/appsbybros/minik/pingpong/ModernActivity.kt
96ab08aa49719e332088a5ec5ef2aedfe95756b185bc211641c3b80d879e6069  app/src/main/java/com/appsbybros/minik/pingpong/ModernCourt.kt
5f51c2e307c9bce4c57faadad6eb0fafb1be00b5e0e69c5e680be67cf6f3846b  app/src/main/java/com/appsbybros/minik/pingpong/ReceptionCamera.kt
9f0549fe0854bff0297663015321ceb5672ecc2b64e26a0919be62dfd39d9e90  app/src/main/java/com/appsbybros/minik/pingpong/SettingSelector.kt
12c102cc6ec8abd29a5a687c81b0faf0a94eb22c19976c53f228277430b8b358  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossActivity.kt
753c10b18e2fb7876e696d80221e1142ddfc66c4de1fceff9d36ea502ea6b6b1  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossCourt.kt
f31e413883783e3fff78012dfbab3475e131e8177aa8ecf7324f08d1d7390c84  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossJourneyActivity.kt
727129e16fab12f086afc7472aafbe4e713aea7137afe52ed2700cce46cd704c  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossOnlineTeamsActivity.kt
284192c75b57eb83608acbd916a101773b08641e9b9f4eed8d5043f11d035f2e  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossPractice.kt
2787738150b396d2ce008d3dfa0e66e4afbf0d8b7f5069c5dc6ce17b4e43a346  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossText.kt
10eec2827a840362c77616236242950d231ddd1085fab42b61dd72d50af75956  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ExpandButton.kt
dfa7057662cb7fb50306ae191ac04117aabb0ac445570cdb34acd779caaef24d  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PlayActivity.kt
3b10b283020a182364111a0e0ae77db7f4a4c4080905a425c08b288a7a4dfcbc  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PrivateMatchActivity.kt
2a165debca01275772eddcad18929c74eb8b8bc9374095c35cc70768299673c7  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossScoreFeedback.kt
9273a4f4bf4458fa34253b6105bb4d0c9b3302cfdc0631d391e76831fba10850  app/src/main/java/com/appsbybros/minik/pingpong/NearPlayerProjection.kt
e4e2f067fc3f585d1240093340762fd92c96ead362bb5b6038a41560d96f6ae7  app/src/main/java/com/appsbybros/minik/pingpong/PongGait.kt
19dd1dd259ec3b1a1f6e00341fc39ab72ddc1e6abe7a4055c0d560944c102671  app/src/main/java/com/appsbybros/minik/pingpong/PongOrientationHint.kt
9b1520e2c7abf2c69c45e9cbb6b08e70959b16c8bd5c7916dfa5617eff9e7ebf  app/src/test/java/com/appsbybros/minik/pingpong/cross/IssueReportTest.kt
```

### SHA-256 of the Android working-tree files used (2026-11-03)

The catalog source and the new `issue_review.xml` files, as they are on disk (`sha256sum <path>`). The `strings.xml` and
`journey.xml` hashes of 2026-10-13 are unchanged.

```text
d38018381ffeec76e06c16b5c3a9e4a59bfa386924b9b6366433e14a55721d51  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
4a638118261bdfd5d8297062aac916125730612a144293f6cc7db99e7ae392e4  app/src/main/res/values/issue_review.xml
59fa03cf76911ae2a5a5a2cf3136c512e6adbe2c85e7b6acf7034cdaf285b3b6  app/src/main/res/values-iw/issue_review.xml
30d9ca81ad72caf3cd983cb652f324ea4ed3322d1e30b02d2b2430d49e4809b1  app/src/main/res/values-ar/issue_review.xml
e3dae11fcba9c940fdf243cd4f00a95b8f8aa70d23a1c8ee9839aa1c088eab44  app/src/main/res/values-es/issue_review.xml
45dbf4aab25f386a90461000d98b1449b6dde29eb8067bcaedebd9ef688cd760  app/src/main/res/values-hi/issue_review.xml
79a7d51910a2ab0574291d3515d1b52060ba2c5505832372e4db9503c58d38f0  app/src/main/res/values-nl/issue_review.xml
```

## Update 2026-11-04: Android f620ed8, 5185120, 0aa7014, 3e3664e, 47ad0c9 (version 10.0, the v8 issue report)

Source: `C:\Projects\MinikCrossPong` at `47ad0c9` ("Show occasional ad reminder with one grown-up gate"). The gameplay and screen
fixes are in `f620ed8` and `5185120`; `0aa7014`, `3e3664e` and `47ad0c9` change only Android monetization (and the ad reminder's
menu timer in `PlayActivity`); the other commits of the range (`8837740`, `4035011`, `a2c672e`, `020f7a1`, `d89f8f3`, `9630dfe`,
`e8c3f15`) are device tests, QA evidence, store media and documents. The fixes are listed in Android's
`docs/qa/issues-20261103-v8/REPORT.md` (issues 1–17). `ANDROID_COMMIT` is now `47ad0c9`, and the catalog was regenerated: it gains
Android's `issueV8Review2026` rows (the retry explanations, Help, the tournament wording, and Android's code-redemption messages,
which iOS does not show). Two of its keys already existed ("Let's try again" and the serve card's "Tap your side of the
table, …" template); as in Kotlin's `Map + Map`, the generator now keeps such a key at its first place with the newer texts, so
the catalog still has every key once (965 rows). Not built on a Mac yet, and not type-checked on Windows (the Swift front end is blocked there).

| Issue | Android | iOS |
| --- | --- | --- |
| 1, 2. Button lettering and colours | `PongButton.kt`: every green action face becomes #58BD8C; text 1.5 dp lower; tutorial Back #E91E63 with white text, Next blue | `ModernPongView.action` and `MPXJourneyView.button` give mint and green actions the #58BD8C face (`MPStyle.green`); `MPXGuideCard` Back #E91E63 / white, Next (133, 215, 255) |
| 3. Serve-first guide, retry, close | `CrossTutorial.kt`: Serve first, then the table, no introduction; no "Practice never costs points"; "Let's try again"; a failed serve says why (`ServeFault` from `CrossEngine.kt`); gentler Pro demonstration swipe (0.4, −0.8). `GuideDialog.kt`: title with the Minik close (X) at the top end, start-aligned text, Back / Next in one bottom row (mirrored for RTL), Try it yourself / Try again yellow and Show me pink above it, no "To the game"; X leaves the learning screen | `CrossTutorial` (lesson order, `phase`, `canGoBack`, `back`, `card`, `drive`); `CrossEngine` (`CrossServeFault`, `CrossTrainingResult.serveFault`, `judge`, `finish`, `commitSwipe`); `MPXGuideCard` (`MPXUI.swift`, art `minik_close`); `ModernPongRooms.tourCardView`; `MPController.tourBack`, `exitLearning` |
| 4. Camera control | `CrossCourt.kt`: the action camera works in portrait too; the fit holds the authored bodies of every pose; no toast; the icon shows the next camera (`ic_camera` / `ic_view_mode`) | `CrossScene.actionView`, `layoutCourt` (body bounds of poses 0–3 at u = −0.48, 0, 0.48; margins 14, board + 16; fit × 0.95 action / × 0.85 overview); `crossToolbar` (`camera.fill` "Action camera" / `camera.viewfinder` "Fit all players"); the toasts of `MPController.toggleActionCamera`, `CrossJourneyModel.toggleCamera` and `CrossTeamsModel.toggleCamera` are gone |
| 5. Contextual Help, learning Back | `CrossActivity.showHelp`: the current lesson's card or how to play at the control level, only an X, resuming the match; Back from a practice returns to its card; Back from a match opened by "Learn how to play" restarts the guide. Journey help has only the X | `MPController.showCrossHelp`, `closeCrossHelp`, `crossHelp`, `back()` (`.cross`), `crossLearn`; `crossGame` overlay; `CrossJourneyModel.showHelp` shown in `MPXGuideCard` instead of an alert |
| 6. Feet outside the tabletop | `CrossCourt.drawPlayer`: side players stand on the floor at reach + 0.34 (+ 0.32 of the seat size); no clamping of the sprite onto the table | `CrossScene.renderPlayer` (the old fitted-view clamp is removed); the existing upper-body/paddle depth clip stays |
| 7. Result colours | `MatchResultDialog.kt`: pink headline, names in seat colours, pink #E91E63 Menu first; no "Completed games are not saved."; a room fixture shows who won and "Back to tournament" (tournament) or Menu (friendly) | `MPXResultCard` (`Action.color`, `MPXResultRow.color`, pink title, button order, white text on pink); `crossResultView`; `ModernPongView.roomResultCard`; `MPXSeatColor` |
| 8. Sound lifecycle | `PongMenuMusic.kt`: one shared player for the menu pages, the journey pages included; turning it off pauses at once. `ModernAudio.kt` / `LobbyAudio.kt`: "Game sounds" off stops the playing cue and blocks every later swing, contact, net, lobby and celebration cue | `MPController.syncMusic` (journey pages, `musicChanged`), `CrossJourneyModel.setMenuMusic`; `MPAudio.soundsEnabled`, `stopEffects`, `CrossJourneyModel.setGameSounds` |
| 8. Grown-up question | `CrossJourneyActivity.adult`: the shared `FamilyAdultGate` instead of the fixed "8 × 7" | `MPXJourneyView` presents the shared `ParentalGateView` (unchanged; the randomized question of the other Minik apps); `CrossJourneyModel.gateUnlocked`, `gateCancelled` |
| 10. Tournament creation | "Players advancing from each table", "Top one" / "Top two"; explanations from the reading edge | `ModernPongView.tournamentChoices`, `createForm`, `ordinaryForm`; `ModernPongRooms.roomIntro` game-type line |
| 11. Roster | Larger centred character arrows; blue Add player; green Start with a 16 dp gap, dimmed (0.48) until full; "Cancel tournament" | `ModernPongView.housePicker`; `ModernPongRooms.waitingTools`, `tournamentExitButton`, `leaveTitle` |
| 12. Grouped tournament tables | `PlayActivity.groupBracket` + new `TournamentTableCard.kt`: a pink section per round (stage, who goes through, matches left, "(✓ – through)"), each table a white card with avatars, names and scores around the table and its state, this player's Start below it; no join code once closed; no duplicate round heading or current-table block; Cancel after the bracket or match list (`5185120`) | `ModernPongRooms.tournamentRoom`, `groupBracket`, `groupRound`, `tableCard`, `tableState`, `tournamentSummary`, `tournamentPlay`, `roomIntro`; new `MPXTournamentTable`, `MPXTableShape` |
| 13. Contact timing, header | `ModernEvents.kt` `Stroke.impactAt`; `CrossCourt.kt` poses, contact arc and paddle around it; `PrivateMatchActivity` outlined score header | `MPStroke.impact` / `impactAt`; `CrossScene.renderPlayer`, `ballOffset`, `renderPaddle`; `crossMatchScreen` header shadow (`MPStyle.outline`) |
| 13. Tournament finished | `PlayActivity.tournament`: "Tournament finished", a pink winner panel with the champion's avatar, the tables, a final Done; confetti and applause once; the last fixture's result no longer celebrates | `ModernPongRooms.tournamentFinished`; `MPController.closeResult` (a finished tournament goes back to its screen), `celebrateCompletion`, `finish` |

### Not ported, and why

- **Monetization** (`AdCoordinator`, `RemoveAdsBilling`, `PlayPurchaseProcessor`, `PurchaseOptionSelector`, `Entitlements`,
  `EntitlementStore`, `MonetizationConfig`, `AccessCodes`, `AccessTokenRules`, `MonetizationActivity`, the manifest's AdMob and
  purchase-option metadata, the ad reminder's menu timer in `PlayActivity`): Google Play billing, AdMob, Firebase access codes
  (app_id 7) and Play Integrity. Multi Ping Pong on iOS shows no ads (`MPAds.interstitialUnit` is nil) and sells nothing.
- **14, 15. Remove Ads actions and code validation**: the same Android purchase and code screens; iOS has none.
- **16, 17. Advanced section order**: iOS Multi has no "Parents / adults · Remove ads" link at all; its Advanced section already
  holds only Settings and "More Minik apps & games". 17 is regular Minik Ping Pong.
- **9. Family card actions**: the shared family card and grown-up dialog of the Android family library; on iOS they are shared
  `Family/` and `Sources/` files, not part of this port.
- **Lettering offsets** (`PongButton.onDraw` +1.5 dp, `ExpandButton`, `PongRaisedLabel`): Android text measurement of its raised
  faces. SwiftUI centres the text already.
- **`LocalizedActivity.surface`** turning light-green panels and toolbar controls into 0xff8bd4ae, and the Play section's menu
  colour: the iOS menu sections, cards and toolbars keep their colours; only actions get the #58BD8C face.
- **`HousePlayerPicker`'s text arrows** (38 sp): iOS uses chevron symbols, now larger (42 pt) and centred.
- **Configuration changes** (`screenLayout`, the guide card redrawn after a rotation): SwiftUI keeps its views across rotations.
- Device-test and QA harness, store screenshots, documents and the version bumps (9.0, 10.0).

### Tests

`Tests/MultiPongTests/IssueReportV8Tests.swift`: Android `ServeTutorialRegressionTest` (every control's serve demonstration lands
legally on both tables; a practice's Back keeps the serve lesson), the lesson order and first-card Back, the backward-serve retry
text (EN/HE), `impactAt`, the game-sounds gate, the tournament wording in the catalog (HE, ES), the tournament table's seat
places and colours, and the learning screen's Back / close / Help flow. `CrossExerciseTests` follows Android `CrossExerciseTest`
(the backward serve fault).

### SHA-256 of the Android files used at 47ad0c9

`git show 47ad0c9:<path> | sha256sum`. Every other committed hash above is unchanged at `47ad0c9`; the monetization, build and
status files are listed because they changed, not because they were ported.

```text
5e0fba3c967163457c60a4cf3cf2da316e5e53edbec009801ac230e456206907  BUILD_STATUS.md
eb78946af3a8476c698b467bf467c2057cc537d005a4fc33df1cc5647dbc3845  app/build.gradle.kts
a9ce9cfd7176233fa12a3f1fb2acc309e1d9305f0216c06922b7110b156b356d  app/src/main/AndroidManifest.xml
c5021724cd052f931ad66db73a6936f1d4403852413ead95d6aaca3217f4621f  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
e5d8655f507b0eb7697881781a8b712faebce2e6d12402c53fb42ee014476f47  app/src/main/java/com/appsbybros/minik/monetization/AdCoordinator.java
29944f49b0aff463d5a5d9e71ae3ca38bfaf4c26bdfeb702f829ccf569fa2f60  app/src/main/java/com/appsbybros/minik/monetization/MonetizationActivity.java
6dd3d2943cfbcc227a45b3109c48157c9c14ca2c83bf6248fe8dc2a2ec99a01e  app/src/main/java/com/appsbybros/minik/pingpong/GuideDialog.kt
2529947249af3ec1d5ffbcabf54d1d221d68f2f09d8dbea6588875afdc47715b  app/src/main/java/com/appsbybros/minik/pingpong/HousePlayerPicker.kt
0994d2ef39e882c249312ef68ff20da5c7a69f78e0790a0526263045f711361c  app/src/main/java/com/appsbybros/minik/pingpong/LocalizedActivity.kt
8bba704a2a666b03d7f43814e46b36b92a4c254fe75a6d675a52553e8a26b5f7  app/src/main/java/com/appsbybros/minik/pingpong/MatchResultDialog.kt
6e3f6dee739158554b3cad4aa08dd9e1f6a9a15a5d0f5edd5b4987a338dff6e7  app/src/main/java/com/appsbybros/minik/pingpong/ModernAudio.kt
24113c276ba7db1351457d9e84b7c017a170e3a7142d6a0aea6dc238c0cc15e1  app/src/main/java/com/appsbybros/minik/pingpong/ModernEvents.kt
5d7dcbd63316f200542cde5063036a2d7d86755f19d08d498a0819855d4e5e06  app/src/main/java/com/appsbybros/minik/pingpong/PongMenuMusic.kt
f4901e8c662aa27ec8b392802f70390216fdf1f8fa3a10167bc2d33c003be784  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossActivity.kt
f070be9c29027025c5fa253aef937c39fffa9efb0667d09202aaa1bfc9dfda99  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossCourt.kt
1cd86853be8b8c5fb1c004d65e1309f5bc7ccbbbfae7adad80538bea4f7de8ee  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossEngine.kt
b68c4ee2811c8b61f5460f99489ab01d89f342abe28cf719360514fa4988219c  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossJourneyActivity.kt
856878819b65f60afbffb2bea5d8ee28937735997c031619c80786f19ea719c4  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossTutorial.kt
ea457e6137aac1dd99f178b03ab25d32d35c36c482134eaeac46cf0a754ca46c  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ExpandButton.kt
bada72dd33b22d51ace9ffd6919edc9f9ee49b14560cce0e5377a63907c35d57  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/LobbyAudio.kt
660a4d4c5a14726548f8ded07199292bb42c8c36669c9f1fe8548d89624cedb1  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PlayActivity.kt
9fcb311fc38c5f71cca3b1542ac2afd2eacf53d2798b410536b4c47f1a99bc4e  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PrivateMatchActivity.kt
718ae27dd5f4ebb80782e2aa81aac9d3edfb8df17de9b299fe5bc5c596f0f975  app/src/test/java/com/appsbybros/minik/monetization/AccessCodesContractTest.java
1860bec58df5498f893c120764193529bbb7b7cbf4c6904ae6e41b4bfd1d5385  app/src/test/java/com/appsbybros/minik/monetization/AccessTokenRulesTest.java
95b05ad6ac67fe8548ecb7b0c5b377f32299bcd667681bc17a692220538652cd  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossExerciseTest.kt
2e6f183ba5774dcc8467068466ba59c2952d7512beeec48f185f7ccc5d314543  app/src/main/java/com/appsbybros/minik/pingpong/PongButton.kt
88b19c17e5c38c4c9a3163a6d7ec702ad107e449d66945fe1df7500a47effe69  app/src/main/java/com/appsbybros/minik/pingpong/TournamentTableCard.kt
91f3479f24a75a1c511a203bfd3bcd8ccd335174054bf7ca2928ca77defaf4ed  app/src/main/res/drawable/ic_camera.xml
691f942c105fda1705c34de6071224df29c1ba366c40d21d67a1f924bfd0a84b  app/src/test/java/com/appsbybros/minik/pingpong/cross/ServeTutorialRegressionTest.kt
```

### SHA-256 of the Android working-tree files used (2026-11-04)

The catalog source as it is on disk (`sha256sum <path>`). The `strings.xml`, `journey.xml` and `issue_review.xml` hashes above are
unchanged.

```text
c5021724cd052f931ad66db73a6936f1d4403852413ead95d6aaca3217f4621f  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
```

## 2026-11-09 stage 1: Starter and the elimination final on the cross table (Android b0cdeb3, 1fc4bc2, 452d82c)

Android `main` is at `dd94c09` (versions 11.0 → 35.0, 35 commits after `47ad0c9`). The port is done in five stages; this first
stage covers what a mixed iOS/Android room depends on: the fourth control level and the elimination final. `ANDROID_COMMIT` in
`Scripts/audit-multi-pong.py` stays at `47ad0c9` until the last stage; the new stage-1 checks read the Android sources at
`dd94c09` (`STAGE1_COMMIT`) with `git show`. Not built on a Mac yet, and not type-checked on Windows.

| Behaviour | Android | iOS |
| --- | --- | --- |
| Starter, the fourth control level: wire value 1, Kotlin `entries` order Beginner, Standard, Pro, Starter; `Difficulty.EASY` (iOS `.medium`) | b0cdeb3 `CrossControl.STARTER(1, Difficulty.EASY)` | `CrossEngine.swift` `CrossControl` (`.starter`, `choice`, `level`, `fromChoice`) |
| Starter's input: `tapSpatialTolerance` 0.28, `tapTimingWindow` 0.80 on top of EASY; stroke 0.10 / 0.85 / 1.10 / 1.50 (Beginner and Standard now end at 0.65); a travelling ball arms a tap from depth 0.25 (Standard 0.55); house players use EASY's input values | b0cdeb3 `CrossEngine.tuning`, `localStroke`, `tap` | `CrossEngine.init`, `localStroke`, `tap` |
| Starter and Standard share one return path: an early swipe arms when it reaches the receiving window (speed above 0.08 toward the predicted receiver), a pending tap lasts the whole stroke (contact from 0.04 s to the stroke's end), only the sideways distance counts, an early tap no longer animates a swing | b0cdeb3 (with the 5375378 timing and the fcfd6b2 swing gate it builds on) | `CrossEngine.touch`, `tap`, `localContact` |
| `ControlChoice.normalize`: 0 and 2 Standard, 1 Starter, 3 Pro, else Beginner; `difficulty` the same (a classic pair with value 1 plays EASY); titles "Starter" / "נינוחה" | b0cdeb3 `ControlChoice.kt` | `MPPhysics.swift` `MPLevel.control`; `MPKnockout.swift` `MPControlChoice.title`, `values` |
| Saved control: `controlDifficulty` read through `normalize`, so a saved 1 is Starter and a saved 2 Standard | b0cdeb3 `PlayActivity.savedControlDifficulty`, `CrossActivity.control` | `MPPreferences.control` (unchanged code; the meaning follows `MPLevel.control`) |
| Pickers 4, 1, 0, 3 with `ControlChoice.title`; Starter's help `R.string.control_starter_only` in six languages; the cross settings' one-line comparison; the in-game help, status and guide texts for Starter (EN/HE; Android has no catalog rows for them) | b0cdeb3 `PlayActivity`, `CrossActivity`, `CrossText`, `CrossTutorial`, `issue_review.xml` | `ModernPongView.controls`, `controlHint`; `ModernPongRooms.crossSettings`; `MPController.showCrossHelp`; `CrossText.status`; `CrossTutorial.controlName`, `card`; `MPText.issueTexts` |
| The elimination final duel is played on the cross table (goal WIN, classic scoring) | b0cdeb3 `CrossFixture.usesCross`; 1fc4bc2 `CrossFixture.goal` | `MPGroupMatch.swift` `MPCrossFixture.usesCross`, `goal`; `MPController.launch` |
| The final keeps the classic two-point lead of its control level (Pro), never in a tie-break; such a checkpoint may hold scores above the target | 1fc4bc2 `CrossMatch.build`, `CrossEngine(classicWinByTwo)`, `CrossReferee(winByTwo)` | `CrossMatch.makeEngine`; `CrossEngine.init`, `restart`; `CrossReferee.init`, `restore`, `resolve` |
| Elimination checkpoints taken during the announcement (the player who went out is still at the table) and of a finished top-two table reopen | 1fc4bc2 `CrossMatch.restoreState` | `CrossMatch.restoreState` |
| An older classic (protocol 1) checkpoint of a human final is upgraded by the authority: same points, server and rally count | b0cdeb3 `CrossLink` listener, `legacyDuel`; `ScoreState.read` | `CrossLink.received`, `legacyScore`, `legacyDuel` |
| A friendly room's house-only final is no longer simulated: the host watches it live ("Watch final duel", "Watching the final duel. "); tournament house finals stay simulated | 1fc4bc2 `PongRules.withDuel`, `spectatedDuel`, `startSpectatedDuel`; `PlayActivity.maybeStart`, `matchControls`; `PrivateMatchActivity` | `MPRules.withDuel`, `spectatedDuel`, `startSpectatedDuel`; `MPController.maybeStart`, `watchDuel`, `crossFrame`; `ModernPongRooms.matchControls` |
| The nearest seat's player is drawn for a spectator too | 1fc4bc2 `CrossCourt.drawLocalAvatar(viewSeat)` | `CrossScene` player order |
| A finished table opens its final for its finalists (Ready, then Start, in two transactions) or for the watching host, instead of the table's result | 1fc4bc2, b0cdeb3 `PrivateMatchActivity.updateSession` | `MPController.receive`, `openDuel` |
| The final's result lists the whole table ranked by the duel, with table scores for the players who were out | 1fc4bc2 `PrivateMatchActivity` result rows | `ModernPongView.roomResultCard` |
| A finished table whose final is open says "Finalists: "; otherwise the winner the table finally produces (the duel's winner) | b0cdeb3 `PlayActivity.matchRow` | `ModernPongRooms.finishedLine` |
| The first Back from a final does not open it again; re-entering a saved room does not open a watched final automatically | 452d82c `PrivateMatchActivity.finish` (`returnedMatch`), `PlayActivity` first snapshot | `MPController.openDuel` (the final's ID counts as opened), `receive` |
| Catalog rows "Watching the final duel." and "Watch final duel" (the group `novemberSix2026`, appended whole) | 1fc4bc2 `AppText.kt` | `MPTextCatalog.swift` `novemberSix2026` |

### Entangled, ported only as far as stage 1 needs

- Starter has no input path of its own on Android: it shares Standard's. Its longer window only works with the 5375378 timing
  (a pending tap lasts the stroke; contact 0.04 s … stroke end; the 0.55 depth gate) and the fcfd6b2 rule that a tap without a
  pending contact does not swing, so those lines are ported with b0cdeb3's own changes, and they change Standard as on Android.
  The rest of 5375378 / fcfd6b2 / d0bed3b (the loose ball after a point, `moveOnly` / `canAimReturn` / `aimReturn` and the
  court's separate aiming gesture, `tappedAim` court taps, footwork zone, Standard's new help texts) is not ported: on iOS
  Starter and Standard returns still come through `touch` / `endTouch`, so their aiming differs from Android until the
  single-tap/aiming stage.
- 1fc4bc2 `opened.clear()` on a room change: iOS fixture IDs carry the room code, so nothing is needed.

### Left for later stages (not ported now)

Court size and camera, character art and occlusion (b0cdeb3 Flare hands, 1fc4bc2 contact-racket filter), single tap / drag /
aiming (above), the loose ball after a point, rematches and the Loading screen (1fc4bc2 `FriendlyRematch`, host-only create),
saved lineups and clockwise seats (1fc4bc2 `rememberFriendlyRoster`, the seat lobby's order and text), Back save / discard /
stay and the Firebase rollback (452d82c friendly exit dialog and its four catalog rows, 83b050d, 9adf1f1, ce48214), tournament
table colours, Daily / Learn guidance texts, tutorial navigation, the result card, spacing and button lettering, status-line
alignment, and the version bumps. The Firebase rules mirror (`Tests/MultiPongFirebase/rules`) still matches `47ad0c9`: the
1fc4bc2 rule that lets the friendly host create and start a house-only final (`allBots && _D && host`) is deployed from the
Android repository and is mirrored when `ANDROID_COMMIT` moves.

### Tests and audit

- New `Tests/MultiPongTests/MultiStageOneTests.swift`: `ControlChoice.normalize`, the Starter room's wire round trip (value 1
  from either platform), the saved control's meaning, Starter titles and help in six languages, the final on the cross table,
  the watched house final, the two-point lead by control level, Kotlin `EliminationResumeTest` (both tests) and
  `ScoreState.read`.
- `CrossControlTests`: four levels, `fromChoice(1)` is Starter, Starter's values, Kotlin
  `savedClassicFinalKeepsScoresAndCorrectPlayerSeats`, `starterAndStandardOneGestureAtPlayerDepthReturnTheLiveBall`,
  `starterHasLongerPreparationButStillNeedsAPlayerGesture`, and fcfd6b2's early tap without a swing.
  `CrossAdversarialTests`: Starter takes Standard's gestures (Kotlin b0cdeb3). `GameModeTournamentTests`: the friendly house
  final is watched live (Kotlin 1fc4bc2 `GameModeTournamentTest`).
- `Scripts/audit-multi-pong.py` compares, at `dd94c09`: the control levels, their order, wire values and difficulties;
  Starter's tolerances, strokes and tap depth; the shared Starter/Standard return rules; `ControlChoice`; both pickers' order;
  every Starter and final-duel text (EN/HE) and `control_starter_only` in six languages; the `novemberSix2026` catalog rows; and
  the final-duel rules (fixture, duel creation, spectating, two-point lead, resumable checkpoints, legacy upgrade, Ready then
  Start, opened finals, spectator avatar). `python -I Scripts/audit-multi-pong.py`: OK.

## 2026-11-09 stage 2: the court, camera and characters (Android 257e058, 9862dc6, 0285385, a9140c3, 3b52d51, 4969038, d376d64, 80fc74e, b0cdeb3, fcfd6b2)

Stage 2 of the `dd94c09` port covers what the player sees on the court. Every number below was read from the Android source at
`dd94c09`; `Scripts/audit-multi-pong.py` compares them with `git show` (`check_stage2`, same `STAGE1_COMMIT`). Not built on a
Mac yet, and not type-checked on Windows.

| Behaviour | Android | iOS |
| --- | --- | --- |
| One large fixed court for both camera views: tilt 0.52 (landscape) / 1.72 (portrait), fit of the table arms and every player's rest and contact pose at the middle of the reach (u = 0, poses 0 and 2), margin 8 pt, 99 % of the fit, no pan; the close camera never resizes the table | 257e058, 0285385, a9140c3 `layoutFor` | `CrossScene.layoutCourt` |
| The close camera ("Action camera"): a reversible zoom about the fixed centre of the court area (8 pt inside, below the scoreboard), at most 1.48, eased with 0.65 s (in) / 0.20 s (out), no tracking pan; it keeps the ball (±16 pt) and, while a point starts, a hitter prepares or for 0.42 s after a strike, every player, then the predicted receiver and the hitter until 0.70 s (bodies to 79 % of their height, contact rackets ±16 pt) in view; frozen while a finger is down; reset by a new layout. The old follow pan and the reception-assistance zoom are gone from the cross court | a9140c3, 5375378 `CrossCamera`, `updateCamera` | `CrossCamera`; `CrossScene.updateCamera`, `render`, `viewPoint`, `painted` |
| The camera preference `cross/close_camera`, default off (the whole court), shared by the local, room, journey and team courts; `action_camera` (default on) and `cross_local/full_screen` are no longer read; switching only eases the zoom | a9140c3 `CrossCourt.fullScreen`, `toggleCamera`, `PrivateMatchActivity` | `MPPreferences.crossCloseCamera`; `MPController.actionCamera`, `launchCross`; `CrossJourneyModel` / `CrossTeamsModel.actionCamera`; `CrossScene.fullScreen` |
| Grounded players: contact pose 2 for every character; a side player stands at reach + 0.05 with both shoes outside the arm (the innermost floor support of every standing and walking pose); every atlas frame is registered at its pelvis (median alpha-weighted centre, alpha ≥ 128, of the rows 60–68 % down the body); floor supports are the lowest pixel with alpha ≥ 160 of the first and last column in the bottom 16 % | a9140c3 `playerFoot`, `PongPlayerAtlas.hipX`, `floorSupports` | `CrossScene.playerFoot`, `renderPlayer`; `MPXPoseAtlas.character`, `hipX`, `soles`, `floorSupports` |
| The non-winking Minik art (`minik.png`, `minik-walk.png`, `atlas.json`) | 257e058 | `Resources/MultiPongAssets.xcassets` (see below) |
| Far players behind the table rim: the body mask of a far (FRONT) player is the table plus its 5 pt round-joined rim; Minik, Mia, Flare and Kyra show only their traced hands, forearms and paddle over it (not while walking) | 4969038, d376d64, 80fc74e, b0cdeb3, fcfd6b2 `drawPlayer`, `draw…FrontHands` | `CrossScene.buildPaths`, `renderPlayer`; `MPXPoseAtlas.frontHands`; `CrossActorNodes.setMasks` |
| Side players: one connected upper body over the table down to the waist, max(foot − 0.48 h, racket + 1.45 r), inside the table (no round paddle patch) | 0285385, 3b52d51 | `CrossScene.renderPlayer` |
| The far name badge beside the head: right of it for the central far seat, left of it for a seat left of −0.05 | 9862dc6 `drawTags` | `CrossScene.renderTags` |
| The ball's contact flight: a committed strike's first flight starts at the drawn contact paddle and joins the simulated path linearly by the first bounce; the incoming anticipation only for the responsible receiver, within 0.20 of the ball; an empty camera rectangle adds nothing (RectF.union) | 3b52d51, 1fc4bc2 `ballPresentationOffset` | `CrossScene.ballOffset`, `renderedBallPoint`; the edge arrow now follows the drawn ball inside the camera |
| The terrace's foreground foliage over the court (after the camera, before the tags), with the painting's own transform; portrait polygons when the terrace is not wider than tall | 3b52d51 `SunsetTerrace.foreground` | `MPXTerraceFoliage`; `CrossScene.renderForeground` (the window-filling `MPXSunsetBackground`); `MPScene.layoutCourt` (its own backdrop) |
| Classic court: the arena painting clipped to its authored tabletop (outline, net posts, net band) instead of the faded floor | 3b52d51 `tabletop` | `MPScene.layoutCourt` (`floorCrop`) |
| Classic court: the far Minik is the atlas FRONT pose standing at table top + 190 × scale, height min(520 × scale, (table top − 8) / 0.82), its contact racket over the engine's racket centre, phases 0/1/2 (< 0.36 s)/3 (< 0.52 s); shadow and body outside the tabletop, only the traced hands and paddle over it | a9140c3, 3b52d51, 4969038 `drawMinik` | `MPScene.renderOpponent` (`farCrop`, `farHandsCrop`) |
| Classic court: the slim rounded table rim (gradient #d7f4ed → #6ba9af over 8 × scale, light line #f4fff9) | d376d64 `drawCompactFrame` | `MPScene.renderCompactFrame` |
| Classic court in landscape: the local player's shoes anchored near the bottom, max(254 s, h − 10 − max(1627 s, imageY(0.87) s − racket)) | 3b52d51 `onSizeChanged` | `MPScene.layoutCourt` |
| Classic court: the reception zoom pivots at (50 %, 62 %) and never pans; the far player is drawn over the ball's shadow and bounce, a ball short of y 1.12 over the far player but under the local player and paddle | 5375378 `ReceptionCamera`, `onDraw` | `CrossReceptionCamera`; `MPScene.update`, `placeCamera`, `render`; the terrace backdrop and foliage are children of the camera (Android draws them outside the zoom) |

Art copied from Android `dd94c09` (byte for byte, checked by the audit):

| Android | iOS | SHA-256 |
| --- | --- | --- |
| `app/src/main/assets/pong-poses/minik.png` | `mpx_pose_minik.imageset/mpx_pose_minik.png` | `daa97c34451bb590a378088c69af34c374ba79d76b2eee5f69d342bed870f2cb` |
| `app/src/main/assets/pong-poses/minik-walk.png` | `mpx_pose_minik_walk.imageset/mpx_pose_minik_walk.png` | `3985983f50cd95820f01ee9e4678a9549110e7312e672bc7f546aaff3f2a0acc` |
| `app/src/main/assets/pong-poses/atlas.json` (only the two Minik `sha256` fields changed) | `mpx_pose_atlas.dataset/atlas.json` | `279566b09283af06247c6516fc9c6e9b30baec3060cba9b5782f5ab76d06966a` |

No other Android art changed between `47ad0c9` and `dd94c09`. The hash list of `ANDROID_COMMIT` above still describes `47ad0c9`.
The new `atlas.json` ends with a newline, so `.gitattributes` marks it `-text` (no CRLF conversion on a Windows checkout).

### Entangled, ported only as far as stage 2 needs

- 5375378's loose ball after a point (`postPointBall`, `ballVisible`, `renderHeight`) is not on iOS: the cross court keeps its
  normal draw order (players, nets, ball), `ballOffset` has no post-point case, and the classic court has no "behind the far
  player" ball case. The negative-height branch of `lift` is ported (unused until then).
- 5375378's classic draw order and fixed reception pivot are ported because the far Minik and the camera are drawn here.

### Left for later stages (not ported now)

`CrossPaddlePose` (the paddle's eased return after contact, stage 3); the Daily footwork clamp of the learner's own player
(`tapTargets` / `localFootworkRight`, c93e760); single tap, drag, court-tap aiming and the Standard gesture (`standardTouch`,
`practiceDrag`); the team scoreboard's 4 dp bottom padding (dd94c09) and `MatchSceneLayout.fixedPortraitStatusLines`
(d376d64, spacing, stage 5); point-highlight timing (`CrossScoreFeedback`, d376d64/80fc74e) and the result card (stage 5).

### Known differences

- The arena painting is the existing `mp_ping_pong_arena.png`; Android ships a lossy `ping_pong_arena.webp` (unchanged since
  `47ad0c9`), so the pixels are not byte-comparable.
- The foliage pass follows where iOS draws the terrace: `MPXSunsetBackground` fills the window behind every cross court
  (Android's journey and team screens put their terrace inside the safe area), and the classic court draws its own terrace
  inside its scene.
- The classic court still draws no net flash (as before this stage).

### Tests and audit

- New `Tests/MultiPongTests/MultiStageTwoTests.swift`: the stationary whole-court view, the close camera's 1.48 limit, fixed
  pivot, exact inverse, ease and held-finger freeze, the classic reception pivot, `crossCloseCamera` (default off, remembered),
  the foliage polygons, and (when the pose art is bundled) the front hands of the four characters and both shoes' floor supports.
- `Scripts/audit-multi-pong.py` `check_stage2`, at `dd94c09`: the three art files byte for byte; the four characters' hand
  polygons and both foliage sets number by number; the classic tabletop path; tilt, margin, fit, the reach + 0.05 stance, pelvis
  and sole thresholds, the camera's limit, easing, pivot and visible-seat timing, the preference, the rim mask, the hands list,
  the waist, the anticipation filter, the contact flight, the far badge, the foliage order, and the classic court's landscape
  anchor, far Minik, slim rim, ball order, clipped arena and reception pivot; and that the old values (0.72/1.28, reach + 0.34,
  margin 14, `crossActionCamera`, `crossFullScreen`, the faded arena) are gone. `python -I Scripts/audit-multi-pong.py`: OK.

## 2026-11-09 stage 3: playing (Android 5375378, fcfd6b2, d0bed3b, 971e958, af84f72, ab089c5, 6fcb446, c93e760)

Stage 3 of the `dd94c09` port covers playing: the single tap, aiming, footwork and the loose ball after a point. Every number
was read from the Android source at `dd94c09`; `Scripts/audit-multi-pong.py` compares them with `git show` (`check_stage3`,
124 rules, same `STAGE1_COMMIT`). Not built on a Mac yet, and not type-checked on Windows.

| Behaviour | Android | iOS |
| --- | --- | --- |
| The loose ball after a point (`LooseBall`), with the far-end stop: once past `farEnd` it coasts for 0.4 s, speed capped at 0.9, never past farEnd − 0.20 | 5375378, ab089c5 `LooseBall.kt` | new `MultiPong/MPLooseBall.swift` |
| Cross table loose ball: floor −0.38, net rebound at −0.2 × speed; drawn height, visibility and post-point position | 5375378 `CrossEngine` | `CrossEngine.looseBall`, `beforeBallStep`, `coastBall`, `coast`, `stepBall`, `resolved`, `startRally`, `renderHeight`, `postPointBall`, `ballVisible`, `renderBallPosition` |
| Classic court loose ball: floor −2.03, farEnd 0, net 0.7 / −0.2 | 5375378 `ModernGame` | `MPEngine.lastResolution`, `coastBall`, `advance`, `resolve`, `startRally`, `renderedBall`, `remoteStrike` |
| The loose ball between phones: no new wire field. The simulated ball stays frozen where the point was decided, every checkpoint carries that state and each phone rebuilds the same loose ball; a repeated checkpoint of the same rally keeps it, a new rally drops it; corrections are measured from the loose ball | 5375378, af84f72 | `CrossEngine.restoreState`; `MPEngine.restore` (`sameFinishedPoint`) |
| Drawing after a point: the ball depth-sorted between the players, nets first; no ball before the server's swing or under the tabletop; shadow, net flash, ball, arrow; the negative-height `lift` rule (stage 2) is now used; `ballOffset` adds nothing to the loose ball | 5375378 | `CrossScene.render`, `renderBall`, `ballOffset`, `renderedBallPoint` |
| Classic court: the ball behind the far player (z 3.1), its visibility and shadow; `screen` no longer clamps negative heights | 5375378 | `MPScene.render`, `screen` |
| Single tap, Standard and Starter: one tap holds through the whole stroke (Standard 0.65 s on the cross court, Starter 0.62 s on the classic court; cross Starter stroke 0.10 / 0.85 / 1.10 / 1.50); contact 0.04 s to the stroke's end; the tap expires at the stroke's end; a cancel drops it; the new-rally tap gate (child half) and early-tap target depth 0.78–0.96 | 5375378, fcfd6b2, d0bed3b | `MPEngine` (`tapPrepared`, `moveOnly`, `canAimReturn`, `aimReturn`); `CrossEngine.localStroke`, `moveOnly`, `canAimReturn`, `aimReturn(drag:speed:start:target:)`, `otherCourt`, `tappedAim` in `touch`, `endTouch`, `tapServe`, `localContact`, `strike`, `assisted`, `aimTarget` |
| Aimed returns no longer alternate their side; only the automatic Beginner return does | fcfd6b2 | `CrossEngine` |
| The separate aiming gesture: a finger that moves 12 pt or less is one tap; on a cross court it aims at the court it lifts on; ball-touch projection uses the ground point | fcfd6b2, d0bed3b, 5375378 | `CrossScene.standardTouch`, `send`; `MPScene.standardTouch` |
| Paddle recovery: the paddle eases back after contact; `begin` and `contact` no longer move the player's stance | d0bed3b `CrossPaddlePose` | new `MultiPong/CrossPaddlePose.swift`; `CrossScene.renderPaddle`; `CrossEngine.begin`, `contact` |
| Footwork reach strikeHalf + 0.50 on a learning court whose local player has a character | 6fcb446, 971e958 | `CrossEngine.localFootworkRight`, `inFootworkZone`, `rest`, `touch`; `CrossPractice.makeEngine`; `CrossScene.renderPlayer`; the learners' `practiceDrag` |
| Double tap and the raised pass: tap pending for 40 substeps (was 34), renewed at finger-up; a second tap within 0.300 s and 56 pt lifts to the teammate, the rest of that touch is not sent, and it counts as the paddle being placed; `raisedPass` time = flight time + 0.55 within 1.65–3.0 s; `SET_DEPTH` 0.88 | 971e958 | `CrossEngine.setTapPending`, `liftToTeammate`; `CrossScene.doubleTapTimeout`; `CrossShots.raisedPass`, `SET_DEPTH` |
| Aiming lessons wait for a chosen target; `aimTarget` names the chosen court's owner | c93e760 | `CrossPractice.advance` |

### Known differences

- Android reads the system double-tap timeout (`ViewConfiguration`); iOS has none, so it is fixed at Android's default, 300 ms.
- Finger speed comes from the last 80 ms of touch samples, not Android's `VelocityTracker` (as `CrossScene` already did).
- The classic court's ball styling and its missing net flash are unchanged.
- Stage 1 and 2 audit rules that read lines changed by this stage now read the new lines.

### Left for later stages (not ported now)

- Stage 4: 1fc4bc2 `restoreTeamRoster` (saved team lineups); the rematch and Loading parts of 5375378.
- Stage 5 texts: d0bed3b's Beginner/Standard help in `CrossActivity` (court-tap wording), the tutorial's `canGoBack` /
  `canGoNext` and GuideDialog `navigationCount`; 971e958's `CrossText.receivingSetTip` and its two AppText rows; c93e760's
  `CrossPracticeGuide` instructions and tips and the Daily `controls()` line (iOS has no tip yet telling learners to tap the
  target while a lesson waits).

### Tests and audit

- New `Tests/MultiPongTests/MultiStageThreeTests.swift` ports the Kotlin tests SingleTapAndLooseBall (5), FarEndCoast (3),
  ClassicAimingRegression (2), CrossSingleTap (4), CrossAimingRegression (3), TutorialTapAndRest (4; its navigation test is
  stage 5), TeamLearningRegression (4) and CrossPractice's aiming-wait test; plus a checkpoint rebuilding the same loose ball
  (cross wire and classic JSON), no ball before the serve swing, and the footwork-reach defaults. Classic games use `MPRandom`
  seeds, so they are different games checked by the same rules.
- `CrossPracticeTests.drive` handles the aiming wait, as Android's does.
- `python -I Scripts/audit-multi-pong.py`: OK (stage 1: 22, stage 2: 56, stage 3: 124).

## 2026-11-09 stage 4: rooms (Android 5375378, 3f13c40, 1fc4bc2, 452d82c, 83b050d, 9adf1f1, ce48214, bb8acda)

Stage 4 of the `dd94c09` port covers rooms and room state: Play again and the Loading page, saved lineups and seats, Back's
Save and exit / Exit without saving / Stay with the Firebase rollback, two-player tournaments and the Firebase rules. Every rule
and text was read from the Android source at `dd94c09`; `Scripts/audit-multi-pong.py` compares them with `git show`
(`check_stage4`, 73 values, same `STAGE1_COMMIT`). Not built on a Mac yet, and not type-checked on Windows.

| Behaviour | Android | iOS |
| --- | --- | --- |
| Play again: the result of a completed friendly game whose other players are all house players offers a green (#83DFAD) "Play again" with the pink Menu beside it; otherwise one light blue (#A6DCFF) Menu / "Back to tournament" (was pink) | 5375378 `PrivateMatchActivity` result dialog, `FriendlyRematch.available` | `ModernPongView.roomResultCard`; `MPFriendlyRematch.available` (`MPMultiplayerModels.swift`) |
| The rematch room: the same settings, roster and seats under a new code, hosted by the player, without matches, presence, departures or rounds; created with the host alone, then the house players and seats restored in a second write (the rules accept a new room only with its host); "Loading…" until it opens | 5375378, 1fc4bc2 `FriendlyRematch.create`, `PlayActivity.startReplay` | `MPFriendlyRematch.create`; `MPController.closeResult(replay:)`, `startReplay` |
| The Loading page: "Loading…" (six languages, 3f13c40) with a 48 pt spinner replaces the room while a friendly table with house players starts (any start/Ready transition), after the classic table's Start with an opponent, and during a rematch; it ends when the match opens, the room detaches or the action fails | 5375378 `showMatchLoading`, `transition`, `detach`, `roomActionFailed` | `MPController.loadingMatch` (`transition`, `change(loading:)`, `addFriendlyHouse`, `launch`, `leaveCourt`, `closeObservers`); `ModernPongView.matchLoading`, `caption` |
| Saved friendly lineups: starting a friendly table as its only human saves its house characters clockwise from the host (`friendlyRoster<n>`); a new friendly table of that size is filled from it (known characters, each once, at most n − 1, seat n − 1 − i) and waits for the host's Start | 1fc4bc2 `rememberFriendlyRoster`, `restoreFriendlyRoster`, `reviewRestoredRoster` | `MPController.rememberFriendlyRoster`, `restoreFriendlyRoster`, `startRestoredRoster`, `reviewRestoredRoster`; `MPPreferences.friendlyRoster` |
| Clockwise seats: the seat lobby lists the host's seat first, then seats n − 1, n − 2 …, numbered 1…n, with "You sit nearest the camera. The other seats go clockwise."; the host cannot move ("Sit here" is for guests); "Add house player" takes the highest free seat | 1fc4bc2 `seatLobby` | `ModernPongRooms.seatLobby`, `seatRow`; `MPLobbyAnchor.seat`; `MPController.addFriendlyHouse` |
| The full-roster pause: when the host's 3/4-seat lobby shows every seat taken it scrolls to the top and starts 700 ms after first drawing it (fenced by the room epoch); a seat freed meanwhile resets it | 1fc4bc2 `renderRoom`, `maybeStart`, `fullRosterSeenAt`, `rosterStartPosted` | `MPController.roomShown`, `maybeStart`, `roomEpoch`; `ModernPongRooms.lobby` (`lobbyScrollTop`) |
| Saved team lineups: the local team game remembers the teammate and opponents per size (`teamRoster4` / `teamRoster3`), restored on opening and when "Two opponents" switches (the old size is remembered first); never the player's own character | 1fc4bc2 `CrossJourneyActivity.restoreTeamRoster`, `rememberTeamRoster` | `CrossJourneyModel.restoreTeamRoster`, `rememberTeamRoster`, `twoOpponents`, `choose`, `startTeamMatch` (`MPXJourney.swift`); `MPPreferences.teamRoster` |
| Back from any room (friendly or tournament, open or completed): an explicitly saved room unchanged since its save leaves at once; otherwise "Are you sure you want to delete?" with Save and exit (green #83DFAD), Exit without saving (pink), Stay (blue); its message: never saved / discards only the changes since the last save / (online, no lobby rollback possible) the earlier saved entry is kept. Nothing starts while it is open | 83b050d, 9adf1f1 `navigateBack`, `confirmRoomExit`, `maybeStart` (452d82c's dialog and ce48214's silent discard are superseded) | `MPController.back`, `roomBack`, `confirmRoomExit`, `roomExitSave` / `roomExitDiscard` / `roomExitStay`, `maybeStart`; `MPRoomExitPrompt`; `ModernPongView.roomExitCard` |
| "Changed": a local room compares its stored room and live checkpoints with its save (`SaveComparison.meaningful`: presence, activity, revision and server/client times ignored, numbers as doubles); an online room compares the room with its save and whether one of its matches was opened and left since the room was opened | 83b050d `LocalPongRepository.hasUnsavedChanges`, `SaveComparison`, `playedSinceRoomOpen` | `MPLocalRepository.hasUnsavedChanges`; `MPSaveComparison`; `MPController.playedSinceRoomOpen` (`enter`, `leaveCourt`, `closeResult`) |
| Save and exit / Save for later: a local room keeps a separate checkpoint (the room without presence and its matches' live checkpoints); the room is saved explicitly (completion mark cleared) and listed, a completed one too | 83b050d `saveRoomAndExit`, `leaveFriendly(false)`, `saveCheckpoint`, `RoomBook.saveExplicitly`, `remember` | `MPController.saveRoomAndExit`, `saveForLater`, `leaveRoomScreen`; `MPLocalRepository.saveCheckpoint`; `MPPreferences.saveExplicitly`, `explicitSave`, `hasExplicitSave`, `remember`, `removed` |
| Exit without saving: never saved → Finish (friendly) or leave / delete (tournament); local → the saved checkpoint replaces the room and live state; online lobby before the start with the same host → one transaction restores the saved house players and their seats, keeping peers who joined (refused if another device changed the house players, the room is full or a saved seat is taken); started online play is never rewound and the earlier save is kept. A failure reopens the room with the error | 83b050d, 9adf1f1 `discardRoomChanges`, `restoreSavedCheckpoint`, `SavedLobbyRollback` | `MPController.discardRoomChanges`; `MPLocalRepository.restoreSavedCheckpoint`; `MPSavedLobbyRollback` |
| Rooms saved before explicit saves become explicit saves once; a completed local room with an explicit save is not cleaned up; Done / Finish / leaving removes the save | 83b050d `migrateExplicitSaves`, `refreshRooms`, `forget`, `LocalPongRepository.remove` | `MPPreferences.migrateExplicitSaves` (from `MPController.init`); `MPLocalRepository.keepCompleted`, `cleanup`, `drop` |
| Two-player tournaments stay pairs: `create` uses the classic table for two players whatever table was remembered; choosing two players selects (and remembers) the classic table, locks the table picker and shows "Two players use the classic table."; the group-table explanation is hidden for pairs | bb8acda `PongRules.create`, `createForm.showChoices` | `MPSession.init`; `ModernPongView.createForm`, `tournamentChoices`, `keepTwoPlayersPaired`, `pairHelp` |
| Catalog rows "Loading…" (after "Opening…") and the `novemberSeven2026` group (452d82c; only "Save and exit" is still used) | 3f13c40, 452d82c `AppText.kt` | `MPTextCatalog.swift` |

Texts: the Back question's title, three messages, "Exit without saving", "Stay" and "Two players use the classic table." have no
Android catalog rows, so Android (and iOS, through the same `MPText.t`) shows them in English in Spanish, Arabic, Hindi and
Dutch; Hebrew has its own text. "Save and exit", "Play again", "Loading…" and the seat line have rows in all six languages.

### Firebase rules

Only 1fc4bc2 changed the rules in `47ad0c9..dd94c09`: a friendly room's host may create a house-only final duel (`_D`) in
WAITING (the watched final of stage 1). `Tests/MultiPongFirebase/rules/merged.json` and `crosspong.fragment.json` are now Android's
`firebase-setup/merged-database-rules.json` and `firebase/crosspong.rules.fragment.json` at `dd94c09` byte for byte (SHA-256
`017b5b693f09741140394e73e47a8cccd4c188110c6763c2b415a9f39b121a1f` and
`eccff32a8e0e5636ed0ded761a62c4fc934673814db592a92bf216dbc7aca33d`, LF), and `tests/crosspong.test.cjs` gained Android's two
`multi21` tests (the rematch room created with its host first; the spectated house final). iOS and Android share one database
(`minikCrossPong`), so iOS adds no rules of its own; the deployed rules must contain that merged candidate (Android's BUILD_STATUS
records no deployment of it). Nothing was deployed, and the emulator tests were not run in this stage. The audit now compares
the mirror with `dd94c09` instead of the `ANDROID_COMMIT` hash recorded above.

Resolved (2026-11-10): the owner confirmed that Android's `dd94c09` rules (`firebase-setup/merged-database-rules.json`, including
1fc4bc2's house-only final duel rule) are already live on the shared database, so no deployment is needed.

### Known differences

- iOS has no separate match screen to load: the court replaces the room at once, so `launch` ends the Loading page instead of
  showing it, and Android PrivateMatchActivity's own "Loading…" page (formerly "Connecting to match…") has no iOS counterpart.
- The full-roster pause counts from the next main-loop turn after the room update (SwiftUI has no pre-draw listener).
- Android's Back-question dialog dims with the system default; iOS uses 60 % black.
- `leaveRoomScreen` and the discard do not start a room refresh (`refreshRooms(false)` on Android); the list shows the saved copy.

### Android behaviour ported as it is (reported to the owner)

Both are fixed on iOS since 2026-11-10 (owner decision; see "2026-11-10 iOS-only fixes" at the end of this document).

- A 2-seat friendly game also saves its lineup (`friendlyRoster2`). The next 2-seat friendly game is created with that house
  player and waits for Start (`reviewRestoredRoster`), but only the 3/4-seat lobby has that Start button: the game cannot be
  started (Back offers only saving or leaving it), and the wait lasts until a room is created without a saved lineup or a rematch.
- A friendly table with house players and a second human shows "Loading…" to the host from the start transition until its
  match opens, but the match needs the host's own Ready, which the Loading page hides; the host must save, leave and reopen it.

### Left for stage 5 (not ported now)

Tournament table colours and "You" on the tournament table card (a6c0b9a), the room's spacing changes (63466d8, a7b47a4,
d376d64 `match_progress`), the status-line alignment (1fc4bc2 PrivateMatchActivity / CrossOnlineTeamsActivity / CrossJourneyActivity
hud), the result card's look (d376d64, 5375378 outlines), and the Daily/Learn texts, tutorial navigation, point-highlight timing and
team score padding listed under stage 3.

### Tests and audit

- New `Tests/MultiPongTests/MultiStageFourTests.swift` ports the Kotlin tests FriendlyRematchTest (2), SavedLobbyRollbackTest (3)
  and TwoPlayerTournamentTest (2), and checks Play again's conditions, `SaveComparison`, RoomBook's explicit saves and their
  one-time migration, the local checkpoint (unsaved changes, presence ignored, restore, removal), Back's question through the
  controller (never saved → Stay → Save and exit → unchanged exit → change → Exit without saving restores the save), the saved
  friendly lineup's clockwise seats and Start wait, the team lineups per size (NovemberSixRosterDeviceTest's team part) and the
  texts in every language.
- `python -I Scripts/audit-multi-pong.py`: OK (stage 1: 22, stage 2: 56, stage 3: 124, stage 4: 73).

## 2026-11-09 stage 5: guidance and polish (Android c93e760, 971e958, d0bed3b, a6c0b9a, d376d64, 80fc74e, 5375378, 63466d8, a7b47a4, e7f3f27, b58f0d5, 651245f, 6fcb446, 1fc4bc2, dd94c09)

Stage 5, the last stage of the `dd94c09` port (done 2026-11-10), covers the guidance texts, tutorial navigation, tournament tables,
the result card, the point highlight, spacing, status lines and button lettering. Every value and text was read from the Android
source at `dd94c09`; `Scripts/audit-multi-pong.py` compares them with `git show` (`check_stage5`, 142 values). `ANDROID_COMMIT` is
now `dd94c09` and the catalog was regenerated from Android's `AppText.kt` at that commit. Not built on a Mac yet, and not
type-checked on Windows.

| Behaviour | Android | iOS |
| --- | --- | --- |
| The catalog groups dailyGuide2026 (17 rows) and courtTap2026 (4), the changed serve-instruction key ("…then on the highlighted side.") and the two receiving-set rows after "Paused"; the stage-1/4 groups are unchanged | c93e760, d0bed3b, d376d64, 971e958 `AppText.kt` | `MPTextCatalog.swift` (regenerated, 996 rows) |
| `R.string.tap_marked_court` now "Tap the highlighted side to serve" (other languages unchanged); new `tap_opponent_side_to_serve` in six languages | d376d64 `issue_review.xml` | `MPText.issueTexts` |
| Daily / Learn instructions and the live practice tip describe the assisted gestures (drag the player, tap a court to aim; an aiming lesson asks for the gold target first, then "Target chosen…"; the set practice keeps the double-tap hint) | c93e760 `CrossPracticeGuide` | new `MultiPong/CrossPracticeGuide.swift` (`instruction`, `tip`); `CrossJourneyModel.instruction` |
| The Daily brief shows "Controls: Beginner" (16 pt bold, centred) instead of the partner/opponent line; Help starts with it; a practice HUD's second line is "Controls: Beginner · score" | c93e760 `controls()`, `brief`, Help, `refresh` | `CrossJourneyModel.controls`, `showHelp`, `refresh`; `MPXJourneyView.brief` |
| The journey HUD's tip order: team outcome, Paused, serving stage (`tap_marked_court` / `watch_serve_land`), receiving a set (`receivingSetTip`), serving (`tap_opponent_side_to_serve`), the practice's own tip, the set tip; the fraction isolated with no-break spaces in the HUD and the result | c93e760, 971e958, d376d64, 651245f | `CrossJourneyModel.refresh`, `showResult` |
| HUD layout: title (and the controls/score line) centred, the tip from the reading edge; in portrait exactly 3 lines (team match) or 4 (practice), at most 12 in landscape; a team match draws its title 4 pt higher without moving anything else | 1fc4bc2, d376d64 `MatchSceneLayout.fixedPortraitStatusLines`, dd94c09 baselineShift | `CrossJourneyModel.hudTitle` / `hudScore` / `hudTip` / `hudLines`; `MPXJourneyView.hudView` |
| `receivingSetTip`: "Your teammate is setting for you. Wait for the bounce." until the high pass bounces, then "Swipe up through the bounced ball to smash" (journey and online team courts) | 971e958 `CrossText`, `CrossOnlineTeamsActivity` | `CrossText.receivingSetTip`; `CrossJourneyModel.refresh`; `CrossTeamsModel.render` |
| Court-tap wording: the Beginner and Standard help, Standard's return hint and the serve card ("Tap X's side of the table … to serve there. You can also tap your side and drag toward them.") | d0bed3b `CrossActivity.showHelp`, `CrossTutorial.card` | `MPController.showCrossHelp`; `CrossTutorial.card` |
| Tutorial navigation: `canGoNext`; Back only when there is a card before, Next (green #58BD8C) only when there is a card after, the bottom row only for those (GuideDialog `navigationCount`); Next never ends the guide; the last card marks `guide_seen`; system Back leaves when there is nothing before; Show me and Learn team play light blue #B8D9FF | d0bed3b `CrossTutorial`, `CrossActivity.showGuideCard`, `navigateBack`, `GuideDialog` | `CrossTutorial.canGoNext`; `CrossTourCard.canGoNext`; `MPController.showTourCard`, `tourNext`, `back`; `ModernPongRooms.tourCardView`; `MPXGuideStyle` |
| GuideDialog: 16 pt (PongSpacing) above the bottom row, no row without navigation; labels 17 pt | b58f0d5, d0bed3b, 6fcb446 | `MPXGuideCard` |
| Local cross match result: Play again green #83DFAD | 5375378 `CrossActivity.showResult` | `ModernPongRooms.crossResultView` |
| Result card readability: a 50 % white backing (stroke unchanged), dark lettering #142C42 without shadow, dark gold heading and rank colours (#5B450D, #183E62, #104C3B, #632D50), the headline and names darkened 15 % at a time (Float blend, truncated, at most 12 times) until their contrast with #808080 is 4.5; 5375378's white outlines are gone again; actions 16 pt below, labels 19 pt | d376d64, 5375378, b58f0d5, 6fcb446 `MatchResultDialog` | `MPXResultCard` (`readable`, `contrast`, `luminance`, `blendBlack`) |
| Point highlight: a steady outline, opaque for 2.15 s, then fading until 2.75 s (no 220 ms blinking) | d376d64, 80fc74e `CrossScoreFeedback` | `CrossScoreFeedback` (`change`, `alpha`, `color`) |
| Team scoreboard boxes (and their highlight) 4 pt taller at the bottom | dd94c09 `drawTeamScoreboard` | `CrossScene.renderTeamScoreboard` |
| Tournament tables: light blue (#B8D9FF) round sections; "You" (13 pt, 3 pt below the name) under this player's seat; this player's controls inside their own table card, 8 pt above and below each action | a6c0b9a `groupBracket`, `TournamentTableCard` | `ModernPongRooms.groupRound`, `tableCard`, `matchControls(inTable:)`; `MPXTournamentTable.localId` |
| Spacing: PongSpacing.ACTION_TOP_DP = 16 pt above every form action (the room exit question's actions, saved games, profile Save (was 24), Join room, team actions, Create, Copy code, Done, Start, Save for later / Finish, Add house player / Add player / Fill, Start tournament, the restored lineup's Start, fixture actions); "In progress" 16 pt above and 18 pt below; journey actions 16 (was 9); team-room actions 16 (was 20), no space below the code field; Ball assistance 16 pt above | 63466d8, a7b47a4, d376d64 `match_progress`, e7f3f27, b58f0d5 | `MPSpacing.actionTop`; `ModernPongView`, `ModernPongRooms`, `MPXJourneyView.button`, `MPXTeamsView`, `MPXReceptionSettings` |
| Status lines from the reading edge: CrossActivity and the room's cross court (`courtStatus`), the online team hint; the classic court's status stays centred (b0cdeb3) | 1fc4bc2, b0cdeb3 | `ModernPongRooms.courtStatus`; `MPXTeamsView.game` |
| Button labels one size larger (PongButton +1 sp from 10 to 24 sp): journey 18, team rooms 18, guide 17, result 19, Ball assistance 19 | 6fcb446 `PongButton`, `ExpandButton` | as listed |

### iOS-only translations (owner decision, 2026-11-10)

The owner decided that no stage-5 text may stay in English on iOS where Android falls back to English. Android's translations are
used wherever Android has them (the catalog, `issue_review.xml`). For the texts below Android has only English and Hebrew (or
shows them without `AppText`), so iOS has its own Spanish, Arabic, Hindi and Dutch in `MultiPong/MPTextIOS.swift`, written with the
catalog's existing terms; Hebrew stays Android's. `MPText.t` reads them after Android's exact rows; the audit checks that none is an
Android key, that none matches an Android template (except "Ball hit the net", see below) and that every language differs from
English.

- The Learn guide and help: Starter's return hint ("Move into reach, then tap or swipe early to aim. Starter gives you a longer
  return window.", also the Starter status and help), the team card's title "Team play: set up a smash" and text (`setHelp`, also
  the team screens' help).
- The Daily and team-match tips: "Set ready! Meet the ball to lift it to your teammate", "Double-tap near the ball to set up your
  teammate's smash", and `CrossText.teamOutcome` ("Ball hit the net", "Ball went out", "Serve fault", "Ball returned to the
  striker's side", "Ball was not returned", "Your team's point", "Other team's point"). Android's `teamOutcome` never passes
  through `AppText` (EN/HE only), so iOS's "Ball hit the net" deliberately does not take the catalog's "{0} hit the net" template.
- The tournament tables: "Table {0}", "Tie-break for 2nd place", "(✓ – through)", "Cancelled", "Finish your current match before
  starting another."

English fallbacks outside the stage-5 screens remain as on Android (for example the online team room's EN/HE-only texts, the cross
settings' Starter comparison line and the journey's "Choose a player" sheet title); they are left to the separate text fix.
(Done 2026-11-10: see "2026-11-10 iOS-only fixes".)

### Not ported, and why

- PongButton's lettering offsets (`latinOffsetDp`, `hebrewMenuOffsetDp`, the 1.5 dp shift, `FamilyButtonAlignment`) of b0cdeb3,
  1fc4bc2, a6c0b9a, a7b47a4 and 6fcb446: Android text measurement of raised faces; SwiftUI centres the labels.
- The +1 sp of the room screens' `button()` (16 → 17 sp): iOS's `action` already uses the 17 pt headline; ExpandButton's 16 → 17
  likewise. Remove / Sit here (default 14 → 15 sp) keep iOS's callout.
- MonetizationActivity's margin (iOS sells nothing), BotPicker's action margin (the iOS character sheet has no Select / Cancel
  actions), ModernActivity's opponent button margin (the iOS Simple experience has a carousel, no such button), CrossActivity's
  house-player buttons (the iOS settings stack already has 16 pt between them), ReadingPanel's removed `roomyButtons` (iOS never
  had them), PongHudText `outlineColor` (only used by 5375378's outlines, removed again by d376d64).
- AndroidManifest `fullUser` (a9140c3): the iOS screens already follow the device.
- Store media, QA reports, BUILD_STATUS and version bumps; device and visual-review tests.

### Commit sweep (47ad0c9..dd94c09)

Every app-side change of the 35 commits is now on iOS or listed above as not portable: 257e058, 9862dc6, 0285385, a9140c3,
3b52d51, 4969038, d376d64 (court parts), 80fc74e (rim) — stage 2; 5375378, fcfd6b2, d0bed3b (input), 971e958 (input), af84f72,
ab089c5, 6fcb446 (footwork), c93e760 (footwork, aiming wait) — stage 3; 1fc4bc2, 452d82c, 83b050d, 9adf1f1, ce48214, bb8acda,
3f13c40 and 5375378's rematch — stage 4; b0cdeb3 and 1fc4bc2's finals — stage 1; this stage the rest. 0f8df4e, 8d5a2d0, 81697ab
and fd19d85 change only tests, BUILD_STATUS and store media.

### Known differences (all five stages)

- The arena painting is the existing PNG (Android ships a lossy WebP); the terrace foliage follows where iOS draws the terrace;
  the classic court has no net flash and keeps its ball styling (stage 2, 3).
- The double-tap timeout is fixed at Android's default 300 ms; finger speed comes from the last 80 ms of samples (stage 3).
- No separate match screen to load (the court replaces the room at once); the full-roster pause counts from the next main-loop
  turn; the Back question dims with 60 % black; leaving or discarding does not start a room refresh (stage 4).
- iOS deliberately differs from Android (owner decision, 2026-11-10; see "2026-11-10 iOS-only fixes"): a 2-seat friendly game
  never saves or restores a lineup (Android's restored 2-seat lineup has no Start button), the restored-lineup wait belongs to its
  own room, and the host of a friendly table with house players and a second human is not kept on "Loading…" while the match
  waits for the host's Ready (Android keeps it there).
- Spacing follows Android's margins on top of iOS's stack spacing (which stands for Android's 12 dp bottom margins); a few screens
  keep their iOS structure (Save for later / Finish below the friendly card instead of inside it, the friendly join row); the HUD
  line height is the iOS system font's (stage 5).
- iOS-only translations wherever Android falls back to English (above, and every other MultiPong text since 2026-11-10), the team
  room's texts through `MPText`, and the tournament place as a plain number in translations (2026-11-10).

### Tests and audit

- New `Tests/MultiPongTests/MultiStageFiveTests.swift`: Kotlin TutorialTapAndRestTest.navigationHasNoPhantomEndpoints; the guide's
  cards through the controller (no phantom Back / Next, `guide_seen` on the last card); the court-tap texts in six languages; the
  Beginner help; every CrossPracticeGuide instruction and tip; the journey's controls line, HUD lines and Help; receivingSetTip
  before and after the bounce; the serve tips in six languages; the result card's readable colours; the iOS-only translations.
- `IssueReportTests` follows Kotlin IssueReportTest at dd94c09 (the steady, fading highlight).
- `Scripts/audit-multi-pong.py`: `check_stage5` (142 values); `ANDROID_COMMIT` = `dd94c09`; with `--android` every Android file is
  read as committed at `ANDROID_COMMIT` (`git show`), so a working tree that is ahead of it, or checked out with CRLF line endings,
  changes nothing. `python -I Scripts/audit-multi-pong.py`: OK (stage 1: 22, stage 2: 56, stage 3: 124, stage 4: 73, stage 5:
  142); with `--android C:\Projects\MinikCrossPong`: OK (996 catalog rows, 396 strings.xml, 5 journey.xml and 55 issue_review.xml
  texts, 252 committed and 18 compared files at dd94c09).

### Summary

iOS now matches Android `dd94c09` in full, apart from the known differences listed above (platform limits, the two Android bugs
fixed on iOS only, and the owner's iOS-only translations).

### SHA-256 of the Android files used at dd94c09

`git show dd94c09:<path> | sha256sum`: the listed files that changed since `47ad0c9` (every other committed hash above is unchanged
at `dd94c09`), then the app files added or first used since then.

```text
b537c79f18b5a072585506e0dce5c7b4440e093ec6f0e26d4837693a50c17d58  BUILD_STATUS.md
5db78de8582444461e860cee749be9efbdb17c89d7585153eff1ae09313ec732  app/build.gradle.kts
2d202ee993e60dc5a0b86bd38cc4bc40f341baf3c3bde951a23bfe46ed1a5142  app/src/main/AndroidManifest.xml
279566b09283af06247c6516fc9c6e9b30baec3060cba9b5782f5ab76d06966a  app/src/main/assets/pong-poses/atlas.json
3985983f50cd95820f01ee9e4678a9549110e7312e672bc7f546aaff3f2a0acc  app/src/main/assets/pong-poses/minik-walk.png
daa97c34451bb590a378088c69af34c374ba79d76b2eee5f69d342bed870f2cb  app/src/main/assets/pong-poses/minik.png
03b302fd2f4f296c25bee19d85094467181491fb2553c52d7a8a1e45686fcb11  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
3948b356b2008f8762ccc9bb4e3162f4a3dc62a011001e2003f4e6b3863148ff  app/src/main/java/com/appsbybros/minik/monetization/MonetizationActivity.java
c3e6e77069a77f3250538e034bbe254ddfbf8d2bd4e7b87d526e4731766806ae  app/src/main/java/com/appsbybros/minik/pingpong/BotPicker.kt
01c9e60e906af79fb5522d0b2c52555005ebea8c77dc86305fed16a2c62d08a1  app/src/main/java/com/appsbybros/minik/pingpong/GuideDialog.kt
c9b7810aa4bfd5862b16c987448eeb342185999d2115e82acb9de50c6151fc74  app/src/main/java/com/appsbybros/minik/pingpong/MatchResultDialog.kt
1254ef041aca2c4365e7d51c6fad80a97223f966e90f343c7e2a5c06ef73cc61  app/src/main/java/com/appsbybros/minik/pingpong/MatchSceneLayout.kt
0ad2e5a300cc1b4a846424470985764dbdefd97d949ebfb1b2c4fd0c600a7664  app/src/main/java/com/appsbybros/minik/pingpong/ModernActivity.kt
f1caaf478e9559ed6c2ba6e758978752ffa438dd35b1d9697b6131b615dee9c8  app/src/main/java/com/appsbybros/minik/pingpong/ModernCourt.kt
04adba627fcdc22cbd47f42b8f0e9c0c0891910c692389f4c5244d83b343fe4e  app/src/main/java/com/appsbybros/minik/pingpong/ModernGame.kt
475aa00f8941e60317b9199c307b5280f9e5983720550529f4cf13b00b36b1be  app/src/main/java/com/appsbybros/minik/pingpong/PongButton.kt
1336913dc830fe356180681233b8e7395ad46355825ab9fa4c77535cb559d495  app/src/main/java/com/appsbybros/minik/pingpong/PongPlayerAtlas.kt
f4b3700a9682a8ff766633890e7e098028627c1ffbbe0a543d02e8f7d035d0bc  app/src/main/java/com/appsbybros/minik/pingpong/ReadingPanel.kt
0203928b60f287759e0932b351e5b404db50d2660dd6d22c806753982c8395c6  app/src/main/java/com/appsbybros/minik/pingpong/ReceptionCamera.kt
85ea9fee5bc29991437818207e9f51665ee0dc658df83705f76ccfb5e3edfd10  app/src/main/java/com/appsbybros/minik/pingpong/TournamentTableCard.kt
ee8c72da08d3c45d79d55f10d6403285decadbc8b241124d63d75cf64500a291  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossActivity.kt
06d10123bf588e06f51a935f64803b37e52ed016b50bbd1cf731471276fbce2b  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossCourt.kt
c149001d11718edeafb6edcc0f5a12b73945362c418ba5662888cdcf41936738  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossEngine.kt
a0ed1c46c843eeb368e9733895d74829bfa066ce3c94e72bb5a5f26c933e0130  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossJourneyActivity.kt
51247384e539acebbbd01c44120c49bfdfd38229ae133c608ff1978187e3f0a3  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossLink.kt
b02108a23ccbe19280f4df966336a5a72ddd600673d137741c51ded424260f74  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossMatch.kt
b362831deb9dfbd6126a95f4bbb0077a6ea03d89a5d439206e865272ecc51b57  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossOnlineTeamsActivity.kt
ce084517494377db6643d5c357e9e98877df80648122dac4eb072b3fffdbd28b  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossPractice.kt
c9279b1dea70fba4a586762121eaa3ccbc5b525533307e7f7f453709f90144ba  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossReferee.kt
23b6e990b3eadcedb92391b1a04435464dd84a8bf4b0af142d95f9ac3a8cd65a  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossScoreFeedback.kt
052350615e7c7b2d64382a0f0282a85524097e23a0a459eb4525b9cb3a4c4646  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossShots.kt
a34ab7d49ed2b9a3fbd4145310ec4235b392a94b47226e0b7a2ca0ee699ab2f2  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossText.kt
ffeeef7190e62fc9e15f1eed28ed5a901c02ec36048a67ba291e86dccc8bca8b  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossTutorial.kt
732b97e2046de5da3edd38a109ea23ffcb9f62deeb96ea35496156c040694ad7  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ControlChoice.kt
3c6da9c3a1cf6027cddf3daaf1a31f96c37e860257b59423f5fa19f8306cf3b7  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/CrossFixture.kt
ffe49a26931df88711deae401300f757a0da01dc6c9cb0e91d09ac2bf97537fb  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ExpandButton.kt
6f90edc84eb389865e3ba28b85b7b9ab5ca10031d75202d5a1c79e085df2d39f  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PlayActivity.kt
6b7cef657187ef2d1ec7c461797689f40296d70050f8fe3147ff9580fb09de56  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PongModels.kt
42e8eb60f33256a64f2b209d5f55c55cab6a6cd125fbdf3fb1a40f499a8f3042  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PongRepository.kt
1e470641b6f50755060c8a8b6ce02dbc20d131a7af62c4ff9f3690acdc6f3c25  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PrivateMatchActivity.kt
14d116f912eb7ab2b9150cf8b49dd6b145adcff557f8c6a08f73c889eab27d14  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/RoomBook.kt
1e3daf70684d10957ffeb778a3535cd183904a052eac25ea29d351c281a479e5  app/src/test/java/com/appsbybros/minik/pingpong/GameModeTournamentTest.kt
15fe7212b506f02b9724889f4c0d49a90cf7b503e1d604310a931605d19a04ac  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossAdversarialTest.kt
951e52add73296313280f47fd8cc2c85bc6f713e742e05297bcd2c738ec7cd7c  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossControlTest.kt
6d8966b956f2a0685337e6b08f2fdb4bcf0b1ced02291b864c56789773b27b46  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossPracticeTest.kt
39dcafe18b78d8aaba5dfff722761208123d0d586f36917fd1c8b261edf8b54e  app/src/test/java/com/appsbybros/minik/pingpong/cross/IssueReportTest.kt
017b5b693f09741140394e73e47a8cccd4c188110c6763c2b415a9f39b121a1f  firebase-setup/merged-database-rules.json
eccff32a8e0e5636ed0ded761a62c4fc934673814db592a92bf216dbc7aca33d  firebase/crosspong.rules.fragment.json
2a5b508a32c51837ebcbb4677fbf8489b22deb547065c81978c35226957d8fdf  firebase/generate-rules.cjs
c43872e1630059bb40a4291958801a483e576552254123f24615ae501b0133bf  firebase/tests/crosspong.test.cjs
0ed4bc775c4ed5c72a50c1e1f736ebf78485ef0cff6e62af897683e92454efc2  app/src/main/java/com/appsbybros/minik/pingpong/LooseBall.kt
88ff1d47d0c1990f783838571a9602bf3fd995fe5747acf69a108592bc6ec9d5  app/src/main/java/com/appsbybros/minik/pingpong/PongHudText.kt
27d19e7d2f83d716c7403fd211f64cdd47175049353e7227fea7ee460ef6fae7  app/src/main/java/com/appsbybros/minik/pingpong/PongSpacing.kt
353dd4f9a74382dd8890c83150174949cc481f86ece93df8c5316199307e7046  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossCamera.kt
a8e753bc6c187b141b5dc7b0473f08d9e8bd49a76adafc66483b015b5185e3e9  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossPaddlePose.kt
4f1a6d320ba58353cdc6e160db47e32f2ad8c403c4495560c3d905aa621edabc  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossPracticeGuide.kt
b6cac20ac04a755d390f935597dbc98ca29f229ecec19662a23f90b9c9eaf247  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/FriendlyRematch.kt
8f000aea2761760a454446da802f9f1fb4b44427d23b2ba78ac551a9fce73f69  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/SaveComparison.kt
6a3d335f9c7dd0c8f3c3678d1720c1165f68cb0550ccc003c2d16c696e13d7ca  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/SavedLobbyRollback.kt
```

### SHA-256 of the Android working-tree files used (2026-11-10, read as committed at dd94c09)

The files the audit compares (the catalog source, `strings.xml`, `journey.xml`, `issue_review.xml`). From this stage the audit reads
them with `git show dd94c09:<path>`, so these are the committed blobs (LF), not the CRLF files of a Windows checkout.

```text
03b302fd2f4f296c25bee19d85094467181491fb2553c52d7a8a1e45686fcb11  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
92bfe96bd805c44cf7c1a15f698e35ef0525568d8fc667dced7f9acbb955fe4e  app/src/main/res/values-ar/issue_review.xml
af0bd24eed1b55296e27b86b4995ff0ab7ace178ef469fca9f43fffb420112a6  app/src/main/res/values-ar/journey.xml
4bb329f4df53ed0283dffb53d3b2f645990b6f3a27ddfa7716b7afce1bcd9030  app/src/main/res/values-ar/strings.xml
17dcc34de5c5296c1ab094c8dbf16c70e7519ea3c80695286e5e6b1b421faae8  app/src/main/res/values-es/issue_review.xml
9c2df7652815e63e930900712eb34802c10d53500c9d978cd4d077537bf2f783  app/src/main/res/values-es/journey.xml
18383d07348fa27fc1a4eb5ed53cd67a480ce1cbf80ae24b6096b663df513662  app/src/main/res/values-es/strings.xml
6ce0eb06ed4c3ebeb4daa7a3e8c1a4723cbf69fa34c0af0f265e5a0657f0127d  app/src/main/res/values-hi/issue_review.xml
527eebe33f86df6d043ed61bc62e4fea929d5d1d12f9cebd26f267a00bc4d469  app/src/main/res/values-hi/journey.xml
62bb4dff10e41742ce4e35d889d633bc08b8dc52f40cdcd80356c8edd621ff2c  app/src/main/res/values-hi/strings.xml
58822b184e19a84d937f035726a6a7e32891d106b14036f42c1cfe110cdd093a  app/src/main/res/values-iw/issue_review.xml
6f01d1cbeea8f2ab24bdce84e7116a882244df24e7d1a11a022f785c488895f1  app/src/main/res/values-iw/journey.xml
bc0d4f0ccb023461e9c5d1c63c5f266496b705bbfbf949f5b14731beb3acb351  app/src/main/res/values-nl/issue_review.xml
65f206fb094df4a5aad1eb363f0bf69c22008beb9eb629c18395f1bd389ca0fa  app/src/main/res/values-nl/journey.xml
dcbbc1c3d0c3b7f20a224f7157ac29d2f71d0fbb514d18319161e5bea8fb7d43  app/src/main/res/values-nl/strings.xml
3bd1fa1f7379a7b94973c9f74367baca5a383d122de99dcc29ee4d4dbb9e82de  app/src/main/res/values/issue_review.xml
58a9ff2ecf8e42f76c784aba5fba7bfa1db58883afcf63a9958c578f507bce83  app/src/main/res/values/journey.xml
23bd961ecd0545937beacf91435cea97969289da90cf35fdf6bd5555ef8d2680  app/src/main/res/values/strings.xml
```

## 2026-11-10 iOS-only fixes (owner decision)

The owner decided that the two Android bugs reported in stage 4 "must be fixed in iOS" (Android is fixed separately) and that no
text may stay in English: "Translate for IOS (only) of course." iOS therefore now deliberately differs from Android `dd94c09` in the
places below. The Firebase wire format, paths and rules are unchanged, so iOS and Android phones still share rooms. Not built on a
Mac yet, and not type-checked on Windows.

### Fix 1: a 2-seat friendly game could never start

- Android (`PlayActivity` 1fc4bc2): `rememberFriendlyRoster` saves `friendlyRoster<n>` for every table size, 2 included. The next
  friendly game of that size is created with the saved house player and `reviewRestoredRoster`, so `maybeStart` waits for the seat
  lobby's Start, but the seat lobby (and its Start) exists only for 3/4 seats. A 2-seat game with a restored house player never
  starts. The flag is also one per screen, so a room opened afterwards (a saved game) inherits the wait.
- iOS: `MPController.rememberFriendlyRoster` saves only 3/4-seat tables; `restoreFriendlyRoster` never fills a 2-seat table and
  clears a stale `friendlyRoster2` (saved by the old rule); the wait is stored as the room it belongs to (`reviewRestoredRoom`,
  `reviewRestoredRoster` is true only while that room is shown), so no other room waits for a Start it cannot show.
- Why: the 2-seat table already has its own opponent picker and Start (the house player is chosen there), so a restored lineup has
  nothing to add; keeping the review only where its Start exists leaves 3/4-seat behaviour exactly as on Android.

### Fix 2: the host stayed on "Loading…" while the match needed the host's Ready

- Confirmed on iOS by tracing the code: in a friendly table with house players and a second human, the host's `maybeStart` runs
  `transition(start)`, which set `loadingMatch` (Android 5375378 `showMatchLoading`); `ModernPongView` then shows `matchLoading`
  instead of the room. After the start, `MPRules.friendlyHouseReady` does nothing because another human sits at the table, and
  `startReady` needs every human's Ready, so nothing opens the match; `loadingMatch` ended only in `launch`, on a failure or when
  the room closed. The host's Ready button is in the hidden room: the host could only save, leave and reopen.
- iOS: `MPController.awaitsOwnReady` (a started friendly room where this player's fixture is neither playing nor over, lacks their
  Ready, and Start's house-player Ready does not apply). `transition` does not show the Loading page when the change it makes leaves
  the player's own Ready to choose, and after the transaction it ends a Loading page if the room as it now stands still needs that
  Ready. The room is shown with its Ready button; the Loading page still covers a start that opens the match by itself (the host's
  house-player Start, the last Ready, a rematch, the classic table's Start).
- Why: the intended flow (`friendlyHouseReady`) is that every human chooses Ready when another human sits at the table. Marking the
  host Ready inside the start transaction would change what a start writes to the room (Android phones never write that),
  so iOS keeps the room data identical and only stops hiding the button.

### Fix 3: every text in every language

`MultiPong/MPTextIOS.swift` gained 85 rows after the 17 stage-5 rows (Spanish, Arabic, Hindi, Dutch; Hebrew stays at the call site,
Android's where Android has it). `MPText.t` reads them after Android's exact rows; three keys come before an Android `{0}` template
that would fill them with English words ("Fit all players" took "{0} players" → "Fit all jugadores", "Playing now" took
"Playing {0}" → "Jugando contra now", and stage 5's "Ball hit the net"). Call sites changed:

- `CrossTeamsModel.tr` (the online team room) now goes through `MPText.t` (Android `tr` is English/Hebrew only), so its texts also
  take the Android catalog rows that exist ("Team match", "Copy code", "Help", …); its player sheet follows `MPText.rtl` (Arabic).
- `MPKnockout.advanceText` ("You reached the final!" …) through `MPText.t`; the tournament place is a plain number in a catalog
  language ("Quedaste en el puesto 2", not "2nd"; `MPCompletionText` placed).
- The reception warning (`MPController.crossIssue(.reception)`, Android passes CrossLink's English) with new Hebrew; the team
  celebration's accessibility label (`MPXUI`); the team scoreboard's joining word (`CrossScene`, " and " / " ו־").

The translated texts (85), by screen:

- The Back question and the pair help (ModernPongView) (7): "Are you sure you want to delete?", "Your earlier saved entry will be kept. Shared online play continues; other players' progress is not rolled back.", "Exit without saving discards only your changes since the last save. Your earlier save will be kept.", "This has never been saved. Exit without saving removes it.", "Exit without saving", "Stay", "Two players use the classic table.".
- ModernPongView: alert, titles, retry, busy spinner, menu state, nickname arrows (10): "OK", "Tournament match", "Ping Pong", "Match result", "Retry online connection", "Loading", "Expanded", "Collapsed", "Previous nickname", "Next nickname".
- ModernPongRooms: leaving a tournament, players card, finalists, camera, Starter comparison line (5): "Your completed results stay. Your unfinished matches are cancelled.", "{0} players · Skills out of 10", "Finalists: ", "Action camera", "Starter gives you more time to tap or swipe than Standard. Beginner hits automatically when in reach. Pro uses a directed swipe.".
- Template leaks (cross toolbar, knockout bracket) (2): "Fit all players", "Playing now". ("Fit all players" was removed in the v36
  strip step, 2026-12-07.)
- The cross court's connection warnings (MPController) (3): "This match needs the same app version on every phone.", "Connection interrupted. Reopen this match to resume.", "Ball assistance could not be shared. The match uses normal speed until it connects.".
- Knockout advance texts and bracket (9): "You reached the final!", "You reached the semifinal tables!", "You advanced to the next round!", "You reached the semifinals!", "You reached the quarterfinals!", "Knockout bracket. Swipe sideways to see every round.", "Bye · advances", "🏆 Winner!", "Who will win?".
- The character sheet title (journey and team room) (1): "Choose a player".
- The online team room (MPXTeams) (44): "Connection interrupted. The table waits while you reconnect.", "Enter the six characters your friend shared.", "We couldn’t find that room. Check the code with your friend.", "This match has already started. Ask your friend to create a new table for you.", "All friend places are occupied. Ask someone to leave the room before joining.", "Update the app to join this table.", "Check your connection and try again. Your existing room can be reopened using its code.", "This room was cancelled", "Match complete", "Waiting for every player to return", "Tap another court to serve", "Tap to choose", "Waiting for the host", "Room code copied", "Join my Multiplayer Ping Pong team table! Open the app, choose Online team game, then enter room code: {0}", "Could not cancel. Check your connection and try again.", "Leave the table?", "Keep playing", "The match waits for you. Use the room code to return; a bot will not replace you.", "Let’s find your table", "Choose your teams", "Finding your table…", "Back to team rooms", "This match has started with the selected players.", "Team size", "Two against two", "Two against one", "Create team room", "Join team room", "Room code: ", "Invite a friend", "This older room keeps its original places. Create a new room to arrange the teams.", "Choose yourself for a place before starting.", "Start match", "Choose every player and wait for selected friends to connect", "Reconnecting…", ". Tap to change player", "Your team", "Other team", "Tap a player to change", "The host arranges the teams", "Connected friends", "Leave this place empty", "Pause / Continue".
- Team celebration label, reception switch, scoreboard joining word, set-up button (4): "Your teammates celebrate together", "Zoom in for another player's return (not bots)", " and ", "Set up teammate".

Kept in English on purpose (listed in the audit): the app name "Multiplayer Ping Pong" (Android keeps it in every catalog
translation, e.g. "¡Juguemos a Multiplayer Ping Pong!") and the feedback e-mail subject "Multiplayer Ping Pong feedback" (sent to the
developers). The Simple experience's texts (ModernPongView's classic single-player menu, guide, help, game settings and status;
`MPTutorial`) stay as on Android: the Multi Ping Pong app opens only the full experience (`PingPongOnlyRootView`) and Minik Math Plus
uses `Sources/ModernPong`, so they never show. Internal error strings (`CrossStateError`, `MPError` raw values, CrossTeamRoom's
failure keys) are never shown: the screens show their own translated explanations. Names (house players, nickname words) are not
translated, as on Android.

Translation notes: Android's catalog names both Beginner and Starter "مبتدئ" in Arabic and "शुरुआती" in Hindi, so the cross settings'
level line names the levels there by position ("the second level", "the first level") rather than by those identical names; the
Android rows themselves are unchanged (they win), which the owner may want fixed on Android.

### Tests and audit

- New `Tests/MultiPongTests/MultiPongIOSFixesTests.swift`: a 2-seat friendly game with a stale `friendlyRoster2` holds only its
  host, clears the lineup and starts as soon as its house player is chosen (and saves no lineup); a 4-seat lineup still fills the
  table and waits for Start, and the next room does not inherit the wait; `awaitsOwnReady` for mixed, house-only, readied and
  waiting tables; the full flow (a 3-seat table with a guest and a house player starts after its pause, the host sees the room with
  no Loading page and its Ready reaches the room); every MPTextIOS row in every language; the named screens (Back question, team
  room, knockout, template leaks, the joining word).
- Updated: `MultiStageFourTests.testLoadingAndExitTextsInEveryLanguage` (the Back question is now translated),
  `MultiStageOneTests` ("Finalists: " → "Finalistas: "), `GroupTournamentTests` (the Spanish place number).
- `Scripts/audit-multi-pong.py`: `check_ios_fixes` checks the 85 new rows (not Android keys, not taken by an Android template unless
  it would leak English, translated in every language, Arabic in Arabic letters, Hindi in Devanagari, no bidi controls, placeholders
  kept, used); that no MultiPong interface literal falls back to English (every English literal a person can read, found
  statically in `MultiPong/*.swift`, resolves to an Android row, an MPTextIOS row or an issue/journey resource text, with
  `MPText.t`'s lookup order and no template filled with the literal's own English words), apart from the listed Simple-only and
  kept-English texts; that no call site chooses between English and Hebrew alone (an EN/HE-only `tr`, a Hebrew/English literal
  ternary, an `if he { return "…" }` branch not followed by `MPText.t`); and the fixes' code. A text built at run time from a
  variable (not a literal) cannot be checked statically; the sweep of every literal covers the texts in the sources. `check_stage5`
  keeps checking the first 17 rows and stage 4's Loading rule now reads the changed condition.
- `python -I Scripts/audit-multi-pong.py`: OK (stage 1: 22, stage 2: 56, stage 3: 124, stage 4: 73, stage 5: 142, iOS-only fixes:
  767); with `--android C:\Projects\MinikCrossPong`: OK (996 catalog rows, 396 strings.xml, 5 journey.xml and 55
  issue_review.xml texts, 252 committed and 18 compared files at dd94c09).

## v36 round (2026-12-06/07): Android 1600b08, the version 36 report

Source: `C:\Projects\MinikCrossPong` at `1600b087eed420b2f78f88e4a48a5ca23a3ba6a5` ("Multi Ping Pong v36 round done"). The
round ports the owner's report MULTIPLE_PING_PONG_VERSION_36_-0.36.pdf and its final QA. It was done in four steps, each on
its own branch from `port/multipong-v36` and merged there in this order:

| Step | Branch | Android | What |
| --- | --- | --- | --- |
| Game | `work/mp-game-1206` | 0a88c47 (aefb7b4, 0b03418, 21237ac, ef36941, …) | Scoring, house targets and serves, the stance and swing, the app-wide control level, practice texts, the team room's end, team names, the friendly exit rules |
| Screens | `work/mp-screens-1206` | 0a88c47 (cd336d3, 0b03418, 95fd3e6, 4c4a339, 84008a8, …) | Centred letters, the level selector, the HUD, the friendly room and elimination stages, the result and guide cards, the nickname row, every text in six languages |
| Courts | `work/mp-court-1206` | 91541e1 (e7fb968, 2039041, 0a88c47, f1ec8ee/86b9e6b, 91541e1) | The tables, the follow camera, the footwork drag, the rotate choice, the in-game tips, names on tags and score cards |
| Strip | `work/mp-strip-1206` | 1600b08 (5d4719b, df0d02f, 7a00c49) | The thin landscape strip, online drawing and result cards, camera smoothness, table occlusion, the landscape guide |

The steps' separate notes (`docs/multipong-v36-game.md`, `multipong-v36-screens.md`, `multipong-v36-court.md`) are joined here,
and those files are gone. Not built on a Mac yet, and not type-checked on Windows (no Swift toolchain here).

The audit after the round:
- `ANDROID_COMMIT` (the hash lists), `CATALOG_COMMIT` (the catalog) and `COURT_V36_COMMIT` (= `STRIP_COMMIT`, the court and strip
  checks) are 1600b08.
- `V36_GAME_COMMIT` stays 0a88c47: the game and screens rules were read there.
- `STAGE1_COMMIT` stays dd94c09: the stage 1 to 5 checks.

### Texts after the round

- `MPTextCatalog.swift` follows Android's six AppText files at 1600b08 (`AppText.kt`, `AppTextLanguages1206`, `AppTextRulesV36`,
  `AppTextCameraV36`, `AppTextFriendlyExit1206`, `AppTextOnline1206`): 1139 rows, every one in all six languages.
- `MPTextIOS.swift` (owner decision 2026-11-10) keeps 11 texts that Android still shows in English in Spanish, Arabic, Hindi and
  Dutch: OK, Tournament match, Ping Pong, Match result, Retry online connection, Loading, Expanded, Collapsed, Previous nickname,
  Next nickname, Playing now.

### Game step (2026-12-06): Android 0a88c47 (aefb7b4, 0b03418, 21237ac, ef36941, with e7fb968, 8e3778b, 920d2a7, ad0b67b, 2039041)

Branch `work/mp-game-1206` (from `port/multipong-v36`, 024a2e34). This round ports the logic of the v36 report
(MULTIPLE_PING_PONG_VERSION_36_-0.36.pdf): scoring, the house players' targets and serves, the local swing and tap window,
the classic tap, the app-wide control level, the practice and tutorial texts per level, the online team room's end, team
names and the friendly-room exit rules. Screens, the courts (CrossScene, MPScene), the camera and the text catalog belong to
the v36 screens round (`work/mp-screens-1206`). Every number was read from the Android source at `0a88c47` with `git show`;
`Scripts/audit-multi-pong.py` compares them (`check_v36_game`, `V36_GAME_COMMIT`). Not built on a Mac yet, and not
type-checked on Windows (no Swift toolchain here).

| Behaviour | Android | iOS |
| --- | --- | --- |
| Sender scoring: a bad return (net, out, own side) gives +1 to the player who sent that ball and costs the faulting player 1 (floored at 0); a bad serve only costs the server; an error at 0 in elimination puts that player out; the 2-player game and the final duel give every error's point to the opponent; team tables give it to the other team. Older checkpoints without `sender` score like before | aefb7b4 `CrossReferee`, `CrossState`, `GroupMatch` | `CrossReferee.sender`, `fault`, `resolve(_:_:gainer:)`, `restore`; `CrossRefereeState.sender` (wire key `sender`); `MPTableSimulation.play` / `elimination` (`Rally.sender`, `Step.scorer`) |
| The rally messages: "You missed Minik's shot · Minik +1", "Kyra's shot landed out", "You stay at 0", "You dropped below zero and are out! (error at 0)", team lines "Flare hit the net · the other team +1", signed numbers with U+2212 and an LRM in Hebrew/Arabic, no "Rally" fallback ("Your shot is on its way"), the final-duel opening line, "{0} is out!" / "Final duel next: first to {0} wins." after a fixture | aefb7b4, ad0b67b `CrossText` | `CrossText.outcome(_:names:local:hebrew:classic:)`, `reason`, `signed(_:hebrew:)`, `inFlight`, `teamOutcome(_:local:names:_:)`, `matchStatus(_:names:last:hebrew:finalDuel:)`, `finishedStatus(_:names:last:hebrew:duelNext:)` |
| Final duel and tie-break hints for two players: aim instead of choosing a player | ad0b67b | `CrossText.serveHint(_:players:hebrew:)`, `returnHint(_:players:hebrew:)`, used by `status` |
| Score notes on the court: "+1", "−1", "0" (a charged player who stays at 0) and the team change on every member | aefb7b4 `CrossScoreFeedback` | `CrossScoreFeedback.changes(_:teams:)`, `notes(_:classic:)`, `record(_:now:teams:)` |
| House targets: no human waits more than 5 hits for a ball (counts carried in the checkpoint); team tables choose the opponent freely and set about one time in three (house-to-house sets fly 1.25–1.55 s); lessons and practice stages keep their scripted rotation | aefb7b4 `HouseTargets`, `CrossEngine` | new `MultiPong/HouseTargets.swift` (`CrossHouseTargets`); `CrossEngine.targets`, `freeTargets`, `variedTargets`, `setShare`, `houseServe`, `houseStrike`; `CrossState.houseTargets` (wire key `houseTargets`) |
| Serves: the own-side bounce of a house serve, a feed serve and a tap serve on another court turns the ball at most 20° (spin up to 15°) instead of a fixed central point; no 3-second sets (1.65–2.2 s) | aefb7b4 `CrossShots` | `CrossShots.serveBounce`, `turn`, `serveSpin`, `maxServeTurn`, `setTime(_:quick:)`, `raisedPass(..., quick:)` |
| House players choose forehand or backhand by the stance, and can aim a fault toward the chosen target | aefb7b4, 0b03418 `CrossHouse`, `CrossStance` | `CrossHouse.shot(..., chosen:, aimFault:)`, `fault`, `CrossStance.houseBackhand`, `CrossForecast.local` |
| The local stance and swing (Beginner, Starter, Standard): the body sits 0.27 left of the racket, a ball on the left is a backhand; the stroke is 0.16 / 0.23 / 0.44 / 0.68 s and starts 0.16 s before the planned contact; contact at the planned point while the ball is within reach of the body, until the level's late limit; only Beginner returns by itself; Starter and Standard arm a tap only inside the timing window around the planned contact; the default footwork reach is `CrossStance.anchorRight` on every court | 0b03418 `CrossStance`, `CrossTiming`, `CrossEngine` | new `MultiPong/CrossStance.swift`; `CrossEngine.localStroke`, `localWindup`, `localWindupTicks`, `planLocal`, `localContactPoint`, `localWait`, `localBody()`, `canAimReturn`, `tap`, `localContact`, `windUp`, `aimOver` |
| Team games at Starter/Standard: the double-tap wait never delays the return past the planned contact | 0b03418 | `CrossEngine.localContact` |
| Classic 2-player table: a tap or aiming drag starts a return only when the ball is close for the level (no y ≥ 0.60 shortcut); `aimOver` frees the drag after the ball has gone | 0b03418, 2039041 `ModernGame` | `MPEngine.tapClose`, `canAimReturn`, `aimOver` |
| One app-wide control level, Starter by default, picker order Beginner, Starter, Standard, Pro, and its one-paragraph explanation | 0b03418 `ControlChoice` | `MPControlChoice.normalize`, `order`, `defaultValue`, `stored`, `position`, `at`, `explanation` |
| Practice, daily challenge and tutorial at the app-wide level: the lesson texts and tips per level, the learner is the player's character, the default character is Flare | 0b03418, 920d2a7 `CrossPractice`, `CrossPracticeGuide`, `CrossTutorial`, `ProfileAvatar` | `CrossPractice(step:avatar:open:control:)`, `restore(_:control:)`; `CrossPracticeGuide.instruction(_:_:_:)`, `serveTip`, `tip`; `CrossTutorial(players:control:names:hebrew:character:)`; new `MultiPong/MPProfileAvatar.swift` |
| No house lookalikes: a local game never pits the player against their own character; friendly tables swap a saved lookalike in place | 0b03418, 920d2a7 `CrossActivity.opponents`, `PongRules` | `CrossHouse.opponents(saved:me:count:)`; `MPRules.pictured`, `picturedCharacters`, `friendlyHouseRoster` |
| The online team room ends on every phone: the last ball finishes its flight, a result card after 1.65 s, Back leaves at once, Play again opens a new room (host) | 21237ac `TeamRoomEnd`, `CrossTeamRoom` | new `MultiPong/TeamRoomEnd.swift` (`CrossTeamRoomEnd`); `CrossTeamRoom.result`, `leaveFinished()`, the finished tick; the room's engine uses the app-wide level |
| Team names joined in the player's language ("Mia y Kyra", "Mia e Isa", Hebrew ו without maqaf before a Hebrew name, Arabic و joined) and isolated | ef36941, 7f47679 `CrossText.teamName`, 8e3778b `MatchText.inText` | `CrossText.teamName(_:hebrew:)`, `MPMatchText.inText(_:rtl:)` |
| Friendly rooms: only the host closes the room for everybody (and is asked first when others are in it); a guest's Cancel only leaves; a guest whose room vanished is told the host closed it | 8e3778b `PongRules` | `MPRules.canFinishFriendly` (host only), `friendlyExit`, `confirmsFriendlyClose`, `closedByHost`, `MPFriendlyExit` |
| Reception assistance is complete 0.40 s before the ball arrives (starts 1.25 s before) | e7fb968 `ReceptionAssist.strengthFor` | `CrossReception.strengthFor`, `start`, `full` |

#### What the screens and courts must call (v36 screens round)

- Court (`CrossScene`): `scoreFeedback.record(outcome, now:, teams: engine.teams != nil)` and the notes from
  `CrossScoreFeedback.notes(outcome, classic: engine.scoring == .classic)`; team titles and scores with `CrossText.teamName`;
  the swing/drawing state from `engine.localContactPoint`, `engine.localWait`, `engine.localBody()`; a drag moves the player
  again when `engine.aimOver` (classic court: `MPEngine.aimOver`).
- `MPController`: `CrossTutorial(..., character: MPProfileAvatar.character(identity?.characterId))`; local opponents with
  `CrossHouse.opponents(saved: preferences.crossOpponents, me: MPProfileAvatar.character(...), count: players - 1)`; the
  finished fixture line `CrossText.finishedStatus(match, names:, last:, hebrew:, duelNext: goal == .win && players > 2 &&
  elimination) ?? "Saving result…"`; `CrossText.matchStatus(..., finalDuel: isDuel && !spectatedDuel)`; Android
  `PrivateMatchActivity` pauses 2.5 s before a final duel.
- `MPPreferences.control`: `MPControlChoice.stored(saved)` (Starter when nothing is stored); every level picker uses
  `MPControlChoice.order`, `position`, `at` and `explanation`.
- Journey and team screens: `CrossPractice(step:avatar:open:control:)` / `CrossPractice.restore(w, control:)` with the
  app-wide level, `CrossPracticeGuide.instruction(stage, he, control)` and `serveTip`, `CrossText.teamPlayTip`,
  `teamServeTip`, `CrossText.teamOutcome(e, local:, names:, he)` with the court's names.
- Friendly rooms: `MPRules.friendlyExit`, `confirmsFriendlyClose` ("Close this game for everyone?"), `closedByHost`
  ("The host closed the game."), `picturedCharacters` for the house pickers, `friendlyHouseRoster` for restored rosters.
  Needed before release: `canFinishFriendly` is host-only now, so `repo.leave` refuses a friendly guest
  (`MPRepository.swift` local and Firebase `leave`, as Android's `closeFriendly` does). Android `PlayActivity.leaveFriendly`
  handles `.leave` without the repository: stop observing, forget the room (`book.closed`), home, refresh the rooms.
  `MPController.leave(delete:)` (called by `ModernPongRooms` Cancel/Finish) must do the same for a guest, or a guest's Cancel
  shows a permission error and stays in the room. (Done in the screens step: `MPController.leaveFriendly`, `leaveAsGuest`.)
- Online team room: `CrossTeamRoom.result` with `CrossTeamRoomEnd.resultDue`, `rows`, `leavesAtOnce` → `leaveFinished()`,
  `rematchOpensRoom(host:)`.

#### Known differences

- `CrossText.teamOutcome` takes `names: [String]? = nil` and falls back to the engine's seat names, so the screens' current
  calls keep compiling until they pass the court's names (Android always passes them).
- Android `houseServe` / `houseStrike` index an empty candidate list (a crash that cannot happen with 3 or 4 seats); iOS
  guards it.
- `CrossTeamRoomEnd.read` treats a JSON true/false as no number (Android `Boolean as? Number` is null) and saturates huge
  values; the database rules only allow 0 to 7.

#### Not ported, and why

- Screens, courts, camera and texts catalog (`FootworkDrag`, `EliminationStages`, `ScoreCardNames`, `CrossFraming`,
  `CrossCamera`, the landscape corners, the activities): v36 screens round.
- Android-only plumbing: `QaScenes`, `QaAutoplay`, `QaPerf`, `FrameQueueGuard`, the debug size log, ads.

#### Tests and audit

- New test files, one per Android test (same names, cases and numbers): `ControlsV36Tests` (13), `TeamControlsV36Tests` (4),
  `HouseTargetsTests` (5), `ServeTurnAndSetPaceTests` (5), `HouseLookalikeTests` (2), `TeamRoomEndTests` (6),
  `FriendlyExitV36Tests` (4 of 5: `aScoreCardNameShrinksBeforeItIsCut` tests the court's `ScoreCardNames`, a screens item),
  `RallyMessagesTests` (10), `DuelHintsTests` (3), `TeamNameTests` (6), `TeamScoringAttributionTests` (1). Android
  `ModernEngine(..., Random(21))` games run as `MPEngine(level:target:seed:)` games (MPRandom), checked by the same rules.
- The Android diffs of CrossRefereeTest, CrossMatchTest, GroupMatchModelTest, GroupMatchAdversarialTest, CrossShotsTest,
  CrossAdversarialTest, FriendlyFlowTest, CrossControlTest, CrossSetGestureRegressionTest and CrossNetworkTeamsTest (in
  `CrossTeamTests`), CrossSingleTapTest and TeamLearningRegressionTest (in `MultiStageThreeTests`) and CrossPracticeTest are
  applied to their iOS files; ReceptionAssistTest's new case is `CrossTeamTests.testAssistanceIsCompleteBeforeTheBallArrives`.
  iOS-only checks pinned to the old behaviour now expect v36 (the strokes in `CrossControlTests`, the footwork defaults in
  `MultiStageThreeTests`, the Spanish Starter card in `MultiStageFiveTests`).
- Until the v36 catalog of the screens round is merged, five tests expect Android 0a88c47 translations this branch's catalog
  does not have yet: `RallyMessagesTests.testEliminationMessagesSpeakToTheLocalPlayerAndNameThePointWon` (Dutch),
  `testTeamMessagesNameWhoMissedOrErredAndWhichTeamScored` (Spanish), `testEveryNewRallyTextIsTranslatedForEachLanguage`,
  `DuelHintsTests.testOnlyTheTwoPlayerTableChangesAndEveryNewHintIsTranslated` and
  `MultiStageFiveTests.testStageFiveTextsAreTranslatedWhereAndroidFallsBackToEnglish`. (Resolved: the screens step's catalog
  was merged, and the catalog now follows 1600b08.)
- `MultiStageOneTests` still expects `.beginner` as the stored level's default: it becomes `.medium` (Starter) when
  `MPPreferences` reads `MPControlChoice.stored` (screens round). (Resolved in the screens step.)

- `python -I Scripts/audit-multi-pong.py`: OK. The stage-1, 3 and 5 rules that v36 replaced (the local strokes, the
  travelling-ball tap depth, the tap-begins-the-swing rules, the 0.50 learning footwork, the 3-second set, the classic y 0.60
  tap, the practice instruction lines) are gone from those lists with a note; `check_v36_game` compares the new rules, numbers
  and every English/Hebrew pair of CrossText, CrossPracticeGuide, CrossTutorial and ControlChoice with Android 0a88c47. Until
  the screens round's catalog is merged, the language check accepts a text that Android 0a88c47's catalog translates
  (`v36_catalog_text`), and the seven team-outcome rows of MPTextIOS that no screen shows any more are listed in
  `V36_GAME_UNUSED_IOS_ROWS` (MPTextIOS should drop them; the screens step removed them, and the set is empty). A trial merge with `work/mp-screens-1206` (git merge-file of the
  audit, plus its catalog and MPTextIOS) merges cleanly and prints OK.

### Screens step (2026-12-06): Android 0a88c47 (cd336d3, 0b03418, 95fd3e6, 4c4a339, 84008a8, 21237ac, 57c52af, ef36941)

Branch `work/mp-screens-1206` (from `port/multipong-v36`, 024a2e34; the game round `work/mp-game-1206` at a4644ada is merged
in, so the screens call its real symbols). This round ports the screens of the v36 report (MULTIPLE_PING_PONG_VERSION_36_-0.36.pdf):
centred letters in every control, the one app-wide control difficulty and its selector, the practice HUD, the friendly room's
exit rules and elimination stages, the result and guide cards, the nickname row, the team page and online team room, the
room-code field, names inside sentences, and every new text in all six languages. The camera and landscape merges (e7fb968's
camera part, abd3421, 2039041, 1b25d58, 0a88c47's landscape redesign) belong to the courts and are not part of it. Every number
and text was read from the Android source at `0a88c47` with `git show`; `Scripts/audit-multi-pong.py` compares them
(`check_screens_v36`, same `V36_GAME_COMMIT`). Not built on a Mac yet, and not type-checked on Windows (no Swift toolchain here).

| Behaviour | Android | iOS |
| --- | --- | --- |
| A control's letters sit on its middle, measured on the glyphs: the letters' body for Latin, Cyrillic, Greek and digits (a g or y tail never lifts the word), the Hebrew letters' body (a lone lamed or final letter does not count fully), the full ink for Arabic, Devanagari and symbols (+ − ‹ ›) | cd336d3, 95fd3e6 `PongTextInk` (`mode`, `middle`, `bodyMiddle`), `PongButton`, `ExpandButton`, `SettingSelector` | `MPTextInk`, `MPInkText`, `MPButtonLabel` (new `MultiPong/MPScreensV36.swift`); the menu, dialog and room buttons, the expanders, the selector box and the nickname arrows |
| A one-line button label shrinks to 85 % (20 pt from each side) before it wraps; every raised dialog button is 56 pt high; word labels one size larger | 84008a8 `PongButton.fitsOneLine`, `PongSpacing.DIALOG_BUTTON_DP`, 6fcb446 | `MPButtonFit`, `MPButtonLabel`; `MPSpacing.dialogButton` (`ModernPongView.swift`) |
| One app-wide control difficulty, Starter when nothing is stored: a titled selector (white box, lilac edge, chevron) with the chosen level's explanation, or all four with the chosen one bold (tutorial, daily challenge); Settings, the Minik tutorial's first card, the daily challenge brief and the team page show and write the same value | 0b03418 `ControlSelector`, `ControlSetting`, `ControlChoice.stored`; cd336d3 `SettingSelector` | new `MultiPong/MPXControlSelector.swift` (`MPXControlSelector`, `MPXDropdown`, `MPXChevron`); `MPPreferences.control` (`MPControlChoice.stored`); `ModernPongView` settings; `MPController` tutorial (`GuideDialog.extra`); `MPXJourney` brief; `MPXTeams` team page |
| The practice HUD: the title 1.15× larger, the explanation below it, then "Controls: Starter · 0 / 6 · ♥ 3" (broken before the progress when it does not fit, never a line starting with "·"), every line centred, a 5 pt gap above the last line; a team match keeps three lines | cd336d3 `PongHudLines`, final QA item 3 `progressLine` | `MPHudLines` (`titleScale`, `practiceGap`, `progressLine`); `CrossJourneyModel.hudTitle`, `hudTip`, `hudControls`, `hudScore` |
| Help, the brief and the HUD name the level being played; a saved practice resumes at the level chosen now; team matches and the team serve hint use the app-wide level (Pro swipes) | 0b03418 `controlsLine`, `playing`, `instruction`; 57c52af | `CrossJourneyModel.level`, `playing`, `controls`, `instruction`, `resumePractice`; `CrossText.teamServeTip` in `MPXJourney` and `MPXTeams` |
| Flare is the default character (profile, pictures, the classic court, the tournament table card); a local game and a friendly table never show a house lookalike of someone already there | cd336d3 `ProfileAvatar`, 0b03418 `CrossActivity.opponents`, `friendlyHouseRoster`, `picturedCharacters`, `BotPicker.excluded` | `MPController.myCharacter`, `newCrossEngine` (`CrossHouse.opponents`), `restoreFriendlyRoster`, `install`; `ModernPongRooms` settings, seat view, house picker |
| Friendly rooms: the host's Cancel / Finish closes the room for everybody, asked first ("Close this game for everyone?", Close the game / Stay) when another person is in it; a guest's only leaves, without a repository write; the others are told "The host closed the game." (not when the room expired) | 84008a8 (8e3778b) `PlayActivity.leaveFriendly`, `confirmCloseFriendly`, `roomGone` | `MPController.leaveFriendly(confirmed:)`, `leaveAsGuest`, `leave(delete:)`, `hostClosed`; `ModernPongView` close card and alert |
| Elimination stages in the friendly room: below the first row (pictures and names), the three who went on, then the finalists, each with scores, live from the table's and the duel's checkpoints | cd336d3 `EliminationStages`, `paintStages`, `watchStages` | `MPEliminationStages`, `MPStageRow`; `MPController.stageLive`, `stageWatch`; `ModernPongRooms` stage rows |
| The final duel opens 2.5 s after the table's last message; a finished fixture says who went out and that the final duel is next, never "Saving result…" over it; "Watching the final duel." for a spectator | aefb7b4 (5685cc7, eb55866) `PrivateMatchActivity.DUEL_PAUSE_MS`, `finishedStatus`, `matchStatus(finalDuel)` (wired here for the game round) | `MPController.duelPause`, `tableFinishedAt`, `receive`, `crossFrame` |
| The result card's heading: blue gradient letters over a white outline, 22 / 26 pt | cd336d3 `MatchResultDialog` | `MPXResultCard` heading (`headingBase`, `headingTop`, `headingBottom`) |
| The guide card: two columns in landscape, the tutorial's level chooser as its extra control | cd336d3, 0b03418, 84008a8 `GuideDialog` | `MPXGuideCard`, the tutorial's `extra` |
| The nickname arrows (56 wide) beside the name, 8 pt from it; below it (76 wide, 32 apart) only when the widest nickname of the character does not fit | cd336d3 `NicknameRow`, `NicknameLayout.beside` | `MPNicknameLayout`; `ModernPongView.nicknameRow` |
| Room information lines share the heading's start edge; Mia's portrait loses the stray patch of the atlas figure below her | cd336d3 `PongAlignedBlock`, `PortraitCleanup` | `MPAlignedBlock`, `MPPortraitCleanup`; `MPXPortrait` |
| The team page's links: blue and underlined on a pale chip, readable over any part of the photo (at least 5.8:1) | 95fd3e6 `TEAM_LINK`, `TEAM_LINK_CHIP`, `PongContrast` | `MPContrast`; `MPXJourney.teamLinks` |
| The room-code field: left to right in any language; the empty field's hint starts on the right in Hebrew and Arabic; the code's letters on the field's middle | 95fd3e6 `PongCodeField` | `MPCodeField`; `MPXTeams` code field |
| The online team room ends on every phone: after the deciding point, the result card (title, both teams' scores, confetti for a win); Back leaves at once; Play again opens a new room | 21237ac `CrossOnlineTeamsActivity.showEnd`, `leaveFinished`, `playAgain` | `MPXTeams` (`CrossTeamRoomEnd.resultDue`, `leavesAtOnce`, `CrossTeamRoom.result`), `CrossTeamsEnd` |
| Names inside sentences ("Bye: ", "Winner: ", "Ready: ", the status line) are isolated in the reader's direction; team names joined in the player's language | 84008a8 `MatchText.inText`, ef36941 `CrossText.teamName` | `MPMatchText.inText` and `CrossText.teamName` at every room, lobby, bracket and team call site |
| The classic link's version mismatch: "This match needs the same app version on both phones." in the player's language | 4c4a339 (4792d6a) `PrivateMatchActivity.linkWarning` | `MPController.classicLinkIssue` (iOS `MPMatchLink` sends the mismatch as `MPError.configuration`) |
| Every new text in all six languages; Android's catalog rows replace the iOS-only rows they superseded | 4c4a339 (4792d6a) `AppText` | `MPTextCatalog.swift` regenerated from 0a88c47; `MPTextIOS.swift` keeps 12 rows; `MPText.covers` |

#### Texts and languages

- `MPTextCatalog.swift` follows Android's five AppText files at 0a88c47 (commit 9eba62e8). Since the strip step it follows the
  six AppText files at 1600b08.
- `MPTextIOS.swift` (owner decision 2026-11-10) keeps only the 12 texts Android still shows in English in Spanish, Arabic, Hindi
  and Dutch (OK, Tournament match, Ping Pong, Match result, Retry online connection, Loading, Expanded, Collapsed, Previous and
  Next nickname, Fit all players, Playing now). The strip step removed "Fit all players" (11 rows). The Back question, the online team room and lobby, the knockout texts, the
  connection warnings, the team set help and the cross settings now have Android rows. The stage-5 rows went with the texts
  they translated: the old Starter return hint (Android 0b03418 reworded it) and the team rally lines (aefb7b4 replaced them).
- `MPText.covers` is Android `AppText.covers` plus the iOS-only rows.

#### Known differences

- iOS shows the classic link's version mismatch in the error alert; Android shows its link warnings in the match status line.
  Other classic-link errors keep the usual alert, as before this round.
- SwiftUI measures the letters with CoreText glyph bounds (`MPTextInk.offset`), and the one-line button fit with
  `ViewThatFits` / a scale factor; Android measures rendered pixels. The rules and their numbers are the same.
- The 2.5 s duel pause and the team room's 1.65 s tail are counted with `MPController.uptime` and `Task.sleep`, fenced by the
  room epoch; Android posts them on the window.

#### Not ported, and why

- The camera and landscape merges (e7fb968's camera, abd3421, 2039041, 1b25d58, 0a88c47's landscape redesign) and the court's
  score-card names (`ScoreCardNames`, the fifth FriendlyExitV36Test case): the courts and camera are not part of this round.
  The court and strip steps port them.
- `PongOrientationHint`'s text: iOS already shows it through `MPText.issue` (six languages since 7254ab2).
- The For grown-ups gate's centred Cancel / Continue (`PongAdultGate`): iOS uses the shared `Sources/ParentalGateView`, which
  other apps share.
- `MenuMoreFrame`'s "More below" arrow (the shared FamilyMoreFrame): the iOS menu is a SwiftUI scroll view.
- `ModernAudio` sounds off the game thread and `LocalizedActivity`'s debug language: Android plumbing.
- The QA hooks (QaPerf, QaScenes, QaAutoplay, QaTeamPlayer, qaClassic, qaDrive), ads and monetization, as in every round.
- The four LanguageCoverageTest cases that read the sources: a simulator test cannot read the MultiPong sources, so they are
  static checks in the audit (below).

#### Left for other owners (done in the court step)

- `CrossTeams.swift` (the online team player's identity) still falls back to Miniko where Android `TeamPlayerIdentity` uses
  `ProfileAvatar.character`; `MPScene.swift` still pictures Miniko where Android `ModernCourt` uses `ProfileAvatar.DEFAULT`.

#### Tests and audit

- New `Tests/MultiPongTests/ScreensV36Tests.swift` ports ScreensV36Test (9 cases: text ink, Flare, nickname arrows, the aligned
  block, Mia's portrait on the bundled art, the stray-patch rule, the elimination stages, stage scores from real checkpoints,
  current checkpoints only). `FollowUpV36Tests.swift` ports FollowUpV36Test (5) and HebrewLetterBodyTest (1).
  `LanguageCoverageTests.swift` ports `theCoverageCheckFollowsTheLookup` and `controlLevelNamesDifferInEveryLanguage`, and
  checks the round's new screen texts in every language.
- Updated for the round: MultiStageOneTests (Starter by default), MultiStageFourTests (Flare first in the team lineup; the Back
  question's texts are Android rows), MultiStageFiveTests (the HUD order and Starter; the removed iOS-only rows; Android's Hindi
  for "(✓ – through)") and MultiPongIOSFixesTests (Android's translations of "Stay", the Dutch invitation and the Arabic " و ").
  FriendlyExitV36Tests, FriendlyFlowTests and GroupMatchAdversarialTests came with the game round.
- `python -I Scripts/audit-multi-pong.py`: OK. `check_screens_v36` compares the round's numbers (PongHudLines, PongButton,
  PongSpacing, NicknameRow, PortraitCleanup, PongTextInk, the team-link colours, the result heading's colours, the duel pause),
  the iOS side of its flows, every new EN/HE text of its screens, and runs Android's LanguageCoverageTest on the Swift sources:
  every English text paired with Hebrew has a translation, no `-> String { hebrew ? he : en }` helper, no Hebrew/English
  literal choice, no NSLocalizedString or String(localized:), four different level names in every language.

### Court step (2026-12-06): Android 91541e1 (e7fb968, 2039041, 0a88c47, f1ec8ee/86b9e6b, 91541e1)

Branch `work/mp-court-1206` (from `port/multipong-v36`, d0fa3765). This round ports the courts of the v36 report
(MULTIPLE_PING_PONG_VERSION_36_-0.36.pdf): the natural 3-player table, real nets, the wider 2-player table, the follow camera that
never hides a player sending the ball toward the user, the visible ball assistance zoom, one drag that reaches the whole footwork
range, the rotate button and the game screens' orientation, the in-game tips, landscape tables that are bigger than portrait, the
far player standing behind the table, and the names drawn the same on tags, score cards and team names. The landscape HUD
placement (Android 0a88c47's thin top strip and corner boxes) is NOT part of it: iOS landscape keeps a simple top band, and the
places where that later step plugs in are listed below. The strip step (below) ports it. Every number and rule was read from the Android source at `91541e1`
with `git show`; `Scripts/audit-multi-pong.py` compares them (`check_court_v36`, `COURT_V36_COMMIT`). Not built on a Mac yet,
and not type-checked on Windows (no Swift toolchain here).

| Behaviour | Android | iOS |
| --- | --- | --- |
| The camera is a reversible transform: a base view point p is painted at (p − focus) × zoom + the viewport's centre; the whole table is the identity | e7fb968 `CrossCamera`, `CrossFraming.Shot`, `Box` | new `MultiPong/CrossFraming.swift`: `CrossBox`, `CrossShot`, `CrossCamera` (`painted`, `base`, `window`); `CrossScene.render` moves the canvas (`setScale`, position from the shot and viewport) |
| The follow camera (camera button): who is framed (receiver, the young hitter, the user when the ball comes, they swing or touch; in landscape the user always), never cutting a player at the edge between two others, the ball and a player sending toward the user always in the picture; eased with a spring (zoom in about 2 s, out and pan about 1 s), a 1.2 s hold before zooming in again, an edge speed limit of 2.5 viewports/s | e7fb968, 2039041 (no jump when the message changes), 0a88c47 `CrossFraming.seats`, `framedWhole`, `contain`, `follow`, `hold`, `glide`, `limit` | `CrossFraming.seats`, `framedWhole`, `target`, `contain`, `follow`, `hold`, `glide`, `limit`, `CrossCamera.update`; `CrossScene.updateCamera`, `ballBox`, `seatBox`, `contentBox` |
| Ball assistance zoom (Settings): eases in over 0.4 s once the ball is on the receiver's side, at most 1.4x, out over 0.6 s after the user's hit; quick glide, no hysteresis | e7fb968, 2039041 `assistZoom`, `assistRamp`, `ASSIST_IN`, `ASSIST_OUT` | `CrossScene.updateCamera` (`assistZoom`, `assistRamp`, `assistSeat`), `CrossFramingPlan.quick` |
| A finger down holds the picture still; one gesture keeps the transform of its first touch | 2039041 `beginGesture`, `endGesture`, `touch` | `CrossCamera.beginGesture`, `endGesture`, `touch`; `CrossScene.viewPoint`, `touchesBegan`, `touchesEnded`, `cancelTouch` |
| A relayout of a scene already on screen (the status band changed the court's room) carries the picture and eases from there; a new orientation, player count or view starts afresh | 2039041 `Laid`, `SCENE_SETTLE_MS`, `CrossFraming.carry` | `CrossScene.layoutCourt` (`laid`, `sceneShownAt`, `CrossScene.sceneSettle`), `CrossFraming.carry`, `CrossCamera.carry` |
| Projections: portrait 4 players tall (tilt 1.72), the Y table natural (tilt 1.0), landscape a low camera (0.30), the follow view courts of equal size (depth 14, tilt 0.98 / 0.74, two players in landscape 0.52; since 7a00c49, follow in landscape uses the landscape projection) | e7fb968, 0a88c47 `CrossProjection.of` | `CrossProjection.of`; `CrossScene.tilt`, `depth` (no longer a constant) |
| The fit: the table arms and every player over their whole sideways range, every swing and walking pose, both hands; landscape frames the others at home (only their paddle at contact over the range) and the user from the head to 60 % of the height; two players: the table up to 1.3x (portrait) / 1.85x (landscape) wider as far as nothing gets smaller | e7fb968, 2039041, 0a88c47, 91541e1 `extent`, `HOME_FRAMING`, `NEAR_BODY_SHOWN`, `TWO_WIDENING_*` | `CrossScene.extent`, `layoutCourt`, `horizontalFov` (in `unpanned` and `world`) |
| Scores: a row above the table in portrait; a column on the far side from the reading start in landscape (at most 124 pt or a fifth of the width), cards at most 66 pt (teams 78 pt) high, the score 21 pt | e7fb968, 0a88c47 `stage`, `board`, `drawScoreboard` | `CrossScene.layoutCourt` (`stage`, `board`), `renderScoreboard`, `renderTeamScoreboard` |
| Real nets: see-through fabric with a knotted mesh at a fixed table spacing, a white tape, a cord, a shadow line and a post; at least 11 pt thick on screen | e7fb968 `drawNets`, `NET_CELL`, `NET_MIN_DP` | `CrossScene.buildNets` (`netCell`, `netMin`) |
| The foreground plants cover the table's corners and legs but never a player or the ball | 2039041 (draw order) | `CrossScene.foliageCrop.zPosition = 1.8` (between the table and the bodies); `MPScene` foliage at 3.05 |
| The edge arrow toward a ball outside the stage is drawn in screen coordinates, before the tags | e7fb968 `drawBallArrow` | `CrossScene.renderBallArrow` (a root node) |
| The far player stands back so the table's far edge cuts the legs (36 %, Minik 20 %), not the waist, with the paddle at contact above the edge; the ball eases onto the drawn paddle | 0a88c47, 91541e1 `playerFoot`, `FAR_LEGS`, `FAR_CLEAR` | `CrossScene.playerFoot` |
| Backhand: the same art mirrored; the others walk across over 0.22 s, the user's body stays | 0b03418, e7fb968 `backhandBlend`, `HAND_SWITCH` | `CrossScene.backhandBlend`, `renderPlayer` |
| The returned ball leaves from the racket only when it was drawn there (within 8 pt), else from where it was last drawn: it never vanishes and reappears | 91541e1 `ballPresentationOffset`, `incomingOffset`, `CONTINUITY_DP` | `CrossScene.ballOffset`, `incomingOffset`, `lastIncoming` |
| Name tags: the name a first-strong isolate inside a tag laid out in the reader's direction; a tag fades while the ball passes behind it; the follow camera hides the user's tag while their character is mostly out of the picture; the aim marker beside a tag above its player | e7fb968, 84008a8, f1ec8ee `drawTags` | `CrossScene.renderTags`, `withoutIsolates`, `textWidth`, `CrossTagNodes.setHidden` |
| Score-card names: whole at 13 pt, smaller down to 10 pt, only then "…"; isolated like the tags | 91541e1 `ScoreCardNames`, `cardName` | `CrossScoreCardNames.size`, `CrossScene.cardName` |
| Team names: each name a first-strong isolate, spaces inside a name do not break, the joining word stays with the next name | f1ec8ee, 86b9e6b `CrossText.teamName`, `keepWithNext` | `CrossText.teamName`, `keepWithNext`; the team scoreboard uses it |
| One drag reaches the whole footwork range: 1:1 with the drawn player while the screen has room, at most 3x the finger near an edge (24 pt inset); a drag that aimed walks the player again once the ball has gone | 0a88c47 `FootworkDrag`, 2039041 `aimOver` | `MPFootworkDrag` (in `CrossFraming.swift`); `CrossScene.startDrag`, `standardTouch`; `MPScene.startDrag`, `moveOnly` |
| The learners' drag: Beginner in every game from the drawn player; Starter and Standard on a learning court from anywhere on their own side; never Pro; the user's drawn racket follows the whole footwork range on every court | 0b03418, 2039041 `practiceDrag`, `ownSide` | `CrossScene.touchesBegan`, `renderPlayer` |
| The classic court: landscape up to 1.3x bigger (far head and near shoes on screen), portrait 1.3x wider; the user's body stays on screen over the whole footwork range with the hand really used there (the table slides, then narrows); sizes follow the table's length; the assistance zoom pivots on the table's centre | e7fb968, 0a88c47 `ModernCourt.onSizeChanged`, `handAt`, `unit`, `PORTRAIT_WIDENING`, `LANDSCAPE_GROWTH`, `HAND_SIDE`, `HAND_BAND` | `MPScene.layoutCourt`, `handAt`, `bodyAround`, `unit`; `CrossReceptionCamera.update(pivotX:)` |
| The camera button on every cross screen (local match, room table, daily challenge, online teams): "Follow camera" / "Whole table", remembered, with a 3.5 s notice of what it does | e7fb968 `CameraChoice` | `MPCameraChoice` (new `MultiPong/MPGameChoices.swift`); `ModernPongRooms`, `MPXJourney`, `MPXTeams`, `MPController.toggleActionCamera` |
| The rotate button (phones): game screens follow the phone until it is tapped, then keep that orientation for every game (also with the rotation lock on); menus stay portrait; iPad follows the real window with no rotate button | e7fb968, 0a88c47 `OrientationChoice` | `MPOrientationChoice`, `MPXRotateTool`, `.mpGameOrientation()`; `MinikAppDelegate` (`#elseif MINIK_MULTI_PING_PONG`); `MPPreferences.gameOrientation` |
| One in-game tip per app run (landscape, camera, ball assistance, sound), each at most twice, 1.2 s after the game runs, 7 s; never the camera tip on the classic screen; the landscape tip goes once the game turns | e7fb968, 0a88c47 `GameTips`, `PongOrientationHint.show` | `MPGameTips`, `MPXLandscapeTipProbe`, `MPXLandscapeTip.claimTip`, `tipIsLandscape`; `MPPreferences.gameTipShows`, `lastGameTip` |
| The game notice: wraps to as many lines as needed, never takes touches | e7fb968 `GameNotice` | `MPXGameNotice`, `MPXGameNoticeView` |
| Portrait status bands keep a fixed number of lines, so a changing message never moves the table | 2039041 `fixedPortraitStatusLines` | `ModernPongRooms.courtStatus` (`reservesSpace`), `MPXJourney` HUD, `MPXTeams` hint |
| Status lines never start with "·" | 0a88c47 `MatchText.separated` | `MPMatchText.separated` (classic status) |
| Both phones start a match together: no false error, "Loading…" stays | f1ec8ee (86b9e6b) `PongRules.startSuperseded` | `MPRules.startSuperseded`; `MPController.transition` |
| A guest's Play again opens an empty code field | f1ec8ee (86b9e6b) | `MPXTeams.playAgain` |
| The tutorial's gear stays on the line of its word | 91541e1 | `CrossTutorial` and the catalog row (`Settings\u{00A0}⚙`) |

#### Landscape on iOS after the court step (replaced by the strip step)

- `MPXMatchLayout` (MPXUI.swift): portrait is the tool grid, the status and the court, as before. Landscape is one simple top band
  (`landscapeBand`): the tools in a row at the reading start (48 pt each) and the status beside them (at most 3 lines, a little
  smaller when needed), with the court below at full width. Android 0a88c47's side dock is gone on both platforms.
- The cross court lays out its own scores in landscape: a column on the far side from the reading start (`CrossScene.board`).
  It uses the low landscape projection, frames the others at home and keeps the user from the head to 60 % of the height.
- The classic court is up to 1.3x bigger in landscape (`MPScene.layoutCourt`).
- The game notice (tips, camera notices) shows in portrait only. Android shows a landscape notice only in its tip slot below the
  scores, and the iOS top band has no such slot yet, so `MPXGameNotice.show` returns false in landscape (as Android does without a
  slot); a tip that was not shown is not counted.

#### Where the landscape strip step plugged in (done)

The strip step replaced `MPXMatchLayout.landscapeBand` with `MPXStrip`. It gives the strip's box to `CrossScene` and `MPScene`
(`strip(keepOut:scores:)`), so `cornerFit`, the follow camera's `guarded` / `keepOut` and `MPScene.stripPlan` keep clear of it.
It also gives the game notice its slot in the strip (`MPXGameNotice.slot`).

#### Known differences

- The rotate choice is honoured on iPhone (`userInterfaceIdiom == .phone`). Android honours it below a smallest width of 600 dp.
  On iPad every screen follows the real window, with no rotate button and no landscape tip (Android's tablet rule).
- iOS applies the orientation with `setNeedsUpdateOfSupportedInterfaceOrientations` and `requestGeometryUpdate`. Android uses
  `requestedOrientation`. Menus are portrait on iPhone because no game screen is counted in (`.mpGameOrientation()`).
- The daily challenge's tip probe runs only while the challenge is not paused. Android checks that the court is shown.
- `MPController` reads the remembered camera choice again when it creates a court, because the journey and team pages keep their
  own copy of it. Android reads the preference when each screen is created.
- The superseded-start check reads a fresh copy of the session with `repo.get`, as Android does. It skips that read for
  `MPError.missing`.
- Text widths come from `NSString.size(withAttributes:)` in the court's font. Android uses `Paint.measureText`. The rules and the
  sizes are the same.

#### Android bugs fixed on iOS

- None found in this round's court code. The port follows Android 91541e1 rule by rule.

#### Not ported, and why

- The landscape HUD placement (0a88c47 MatchSceneLayout strip and corners, ReservedArea, cornerFit, keepOut, GameNotice's dock
  slot): a later step (see above).
- 1b25d58 performance plumbing: RenderNode layers, the cached table/net/plant bitmaps, FrameQueueGuard, the ModernAudio thread,
  the read-ahead of walk poses. SpriteKit keeps its own node tree and textures.
- Debug only: QaPerf, QaScenes, QaAutoplay, `cameraQa`, `qaContinuity`, `qaContact`, `qaReach`, `qaHud`, the `CameraQA` and
  orientation logs, `perf` laps.
- `OrientationChoice.screenSmallestDp`: iOS uses the device idiom (above).

#### Left for the lead (all done in the strip step)

- `MPTextIOS` "Fit all players" is no longer shown (the camera buttons say Android's "Whole table" / "Follow camera"). The row
  stays because `LanguageCoverageTests` and `MultiPongIOSFixesTests` pin it. The audit lists it in `COURT_V36_UNUSED_IOS_ROWS`.
  Remove the row, those two test lines, `TEMPLATE_LEAKS`' entry and set `IOS_FIX_ROWS` to 11 when convenient. (Done.)
- `MPTextCatalog.swift`'s gear row (`Settings\u{00A0}⚙`, all five columns) follows Android 91541e1 and is ahead of
  `CATALOG_COMMIT` (0a88c47). Only `--android` mode compares the catalog with Android, so it reports the row until the
  catalog is regenerated from 91541e1. (Done: the catalog follows 1600b08, and the generator keeps the `\u{00A0}` escape.)
- The screens round's "Left for other owners" is done: `CrossTeams` uses `MPProfileAvatar.character` and `MPScene` pictures
  `MPProfileAvatar.defaultCharacter`.

#### Tests and audit

- New tests:
  - `Tests/MultiPongTests/CrossFramingTests.swift`: CrossFramingTest, 20 cases.
  - `FootworkDragTests.swift`: FootworkDragTest, 5 cases.
  - `GameTipsTests.swift`: GameTipsTest, 5 cases.
  - `LobbyStartRaceTests.swift`: LobbyStartRaceTest, 1 case.
- Updated tests:
  - `TeamNameTests` (TeamNameTest's new isolate, mixed-nickname and line-break cases).
  - `MatchTextTests` (separators at line ends).
  - `FriendlyExitV36Tests` (a score-card name shrinks before it is cut).
  - `LanguageTests` (the gear's no-break space).
  - `MultiStageTwoTests`: the three a9140c3 close-camera cases now test the v36 camera (the whole table is stationary, the
    follow camera eases and a gesture keeps its transform, the camera holds under a finger and resets).
- ReceptionAssistTest was already ported (`ModernPongTeamsTests`).
- `python -I -B Scripts/audit-multi-pong.py`: OK.
  - `check_court_v36` compares with Android 91541e1:
    - 36 constants of CrossFraming, CrossCamera, FootworkDrag, CrossCourt, ModernCourt and GameView (35 since the strip step:
      7a00c49 removed `TWO_LANDSCAPE_FOLLOW_TILT`);
    - the rules above (drag, footwork, framing edge speed, score-card names, team names, separators, the start race, the
      rotate and tip rules, the classic court's growth, widening and hand);
    - every EN/HE text of GameView;
    - every test of the round's Android test files as an iOS test.
  - The stage 2 to 5 pins that v36 replaced (the a9140c3 camera and fit, the old drag mappings, the old status text) say so where
    they were. `ANDROID_COMMIT` and `STAGE1_COMMIT` stay at dd94c09. (The strip step moved `ANDROID_COMMIT` and
    `COURT_V36_COMMIT` to 1600b08. `STAGE1_COMMIT` stays.)

#### Least sure to compile

- `CrossScene.extent`: the labelled tuple arrays `poses` and `hands`, filled from unlabelled tuples.
- `CrossScene.buildNets`: `CGPath.copy(strokingWithWidth:lineCap:lineJoin:miterLimit:)` followed by `.intersection(_:)`
  (iOS 16+).
- `MPOrientationChoice.apply`: `UIWindowScene.requestGeometryUpdate(.iOS(interfaceOrientations:))` with an error handler, and
  `effectiveGeometry.interfaceOrientation`.
- `MinikAppDelegate`: the `@MainActor` `application(_:supportedInterfaceOrientationsFor:)` in the `#elseif MINIK_MULTI_PING_PONG`
  branch.
- `ModernPongRooms.courtStatus`: `.lineLimit(_:reservesSpace:)` (iOS 16+).
- `MPXUI`, `ModernPongRooms`, `ModernPongView` and `MPXJourney` read `@MainActor` statics (`MPOrientationChoice.honoured`) from
  `View` members other than `body`. That needs the Xcode 16 SDK or newer, where every `View` member is on the main actor. HEAD
  already depends on this (`MPXLandscapeTipProbe.observe`), and Codemagic builds with `xcode: latest`.
- `MultiStageTwoTests`: an independent reviewer ran the two camera tests in Python. Without `quick:`, the zoom-in hold stops
  them about 8 % short of their targets, so they now pass `quick: true`.

### Strip step (2026-12-07): Android 5d4719b, df0d02f and 7a00c49 (final commit 1600b08)

Branch `work/mp-strip-1206` (from `port/multipong-v36` at 3072e7c5, which already holds the game, screens and court steps). The
last step of the round ports Android's last three merges: the thin landscape strip (5d4719b); online drawing and the result
cards (df0d02f); and camera smoothness, table occlusion and the landscape guide (7a00c49). Android 1600b08 adds only
`BUILD_STATUS.md` and `IMPLEMENTATION_HANDOFF.md`, so its code is the same as 7a00c49's. Every number and rule was read with
`git show 1600b08:<path>`. `Scripts/audit-multi-pong.py` compares them in `check_strip_v36` (`STRIP_COMMIT`). Not built on a Mac
yet, and not type-checked on Windows (no Swift toolchain here).

| Behaviour | Android | iOS |
| --- | --- | --- |
| Landscape: one thin strip across the top, as tall as one tool (46 pt cells, 6 pt from the edges), over a court that fills the screen. From the reading side: the tools in one row, the status, the scores at the far end. Nothing else covers the court. Portrait is unchanged | 5d4719b `MatchSceneLayout.measureStrip`, `layoutStrip`, `STRIP_GAP`, `ReservedArea`; `LandscapeStrip.arrange` | `LandscapeStrip.arrange` (new `MultiPong/LandscapeStrip.swift`); `MPXStrip`, `MPXStripSpec`, `MPXStripStatus`, `MPXStripScore`, `MPXStripCourt` (new `MultiPong/MPXStrip.swift`); `MPXMatchLayout` (landscape); `MPXTool` is 46 pt in the strip (`mpxToolHeight`); `ModernPongView.classicMatchScreen` |
| The status in the strip: one paragraph (its lines joined with " · "). It takes the largest size, from the screen's own size down to 8 pt, at which it fits whole, with its ink centred up and down. A hint (how to serve, return or set; the practice tips) shows only when it fits at 11 pt. Otherwise the strip shows its short form ("Your serve", "The ball is coming to you!") or leaves it out | 5d4719b `LandscapeStrip.oneParagraph`, `stripStatus`, `hint`, `STATUS_MIN_SP`; `MatchSceneLayout.fitsAt`, `fitInBox`, `STATUS_FLOOR_SP`; `CrossText`, `CrossPracticeGuide` | `LandscapeStrip.oneParagraph`, `stripStatus`, `hint`, `hints`, `statusMinimum`; `MPXStripText.fitsAt`, `fitInBox` (CoreText); `CrossText.serveHint`, `returnHint`, `teamPlayTip`, `teamServeTip`, `receivingSetTip`; `CrossPracticeGuide.serveTip`, `tip` |
| Each game screen's status in the strip: the local match and room table (the header's stage and level · the status), the online room's table, the daily challenge HUD (16 pt, centred), the team match ("Team match" · the hint, 15 pt, centred) and the classic match (16 pt, centred) | 5d4719b `CrossActivity`, `PrivateMatchActivity`, `CrossJourneyActivity`; `CrossOnlineTeamsActivity` (its board) | `ModernPongRooms.crossMatchScreen`, `crossGame`; `MPXJourney` game; `MPXTeams` match; `ModernPongView.classicMatchScreen` |
| A game notice in landscape takes the status's box for its few seconds: leading-aligned, 15 pt down to 11 pt, ink centred. A notice that does not fit whole is not shown, and its tip is not counted as seen | 5d4719b `GameView` `GameNotice` (`dockSlot`, `MIN_DOCK_SP`) | `MPXGameNotice.slot`, `inStrip`, `show` (returns false then); `MPXStrip` notice; `MPXStripText.noticeSize`, `noticeFloor`; `MPXGameNoticeView` shows portrait notices only, and hides a notice when the screen turns |
| The cross court's scores in the strip: one row of cells at the far end, the first at the reading start. Each cell has the name (11 pt, down to 9 pt, then "…") above the score (19 pt), with 4 pt between them, the serve mark 🏓 beside the server's score, and the flash outline | 5d4719b `CrossCourt.stripScores`, `drawDockScores`, `STRIP_NAME_SP`, `STRIP_SCORE_SP`, `STRIP_CELL_GAP`; `LandscapeStrip.cellWidth` | `CrossScene.stripScores`, `renderStripScores`, `stripNameSize`, `stripName`, `inkHeight`; `CrossBoardNodes.serve` |
| The cross court under the strip: the court is the whole screen, and the table and players are fitted below the strip (`cornerFit`, with the strip as the box to keep clear). With two players the user is shown from the head to 53 %. The follow camera's viewport is the part below the strip. No name tag goes under the strip: the far tag sits beside the head, and a side player's tag hides while that body reaches up into the strip. A score note that would rise into the strip floats beside its tag. A backhand is drawn only where it can meet a ball | 5d4719b, 7a00c49 `CrossCourt.keepOuts`, `cornerFit`, `extent(parts)`, `viewport`, `drawTags`, `NEAR_BODY_SHOWN_TWO`; `CrossStance.BACKHAND_LEFT` | `CrossScene.strip(keepOut:scores:)`, `layoutCourt`, `cornerFit`, `extentParts`, `viewport`, `renderTags`, `nearBodyShownTwo`; `CrossStance.backhandLeft`, `backhandMeetsBall` |
| Serve: the waiting ball eases onto the server's drawn racket over the last moments of the swing, so the serve leaves from the racket. This is drawing only; the serve itself is unchanged | 5d4719b `incomingOffset` | `CrossScene.incomingOffset` |
| A side player sending the ball at full reach stays on screen (the 7" tablet) | 7a00c49 `extent` (`reachTop`) | `CrossScene.extentParts` (`reachTop`) |
| The classic court under the strip: centred and as big as the strip allows, with the far player's head and the user's body clear of the strip. The table's depth may shrink, with its own vertical scale, down to 0.25 before the players get smaller. The user is shown to 55 % | 5d4719b `ModernCourt.keepOut`, `cornerPlan`, `stripPlan`, `CORNER_MIN_DEPTH`, `FAR_HEAD`, `NEAR_SHOWN`, `STRIP_MIN_DEPTH`, `STRIP_NEAR_SHOWN`; `place(x, y, vertical, horizontalScale)` | `MPScene.strip(keepOut:scores:)`, `cornerPlan`, `stripPlan`, `bodyAround`, `verticalScale`, `keepOuts` |
| The classic score line in the strip: "a : b", 24 pt bold, outlined, left to right | 5d4719b `PrivateMatchActivity` `matchScore` | `MPXStripScore`; `MPMatchText.score` |
| Arabic and Hebrew: in a rally line, each "name ±1" is its own right-to-left isolate. The practice progress is one left-to-right isolate, never nested in another, so "0 / 6 · ♥ 2" reads in order | 5d4719b `CrossText.outcome`; `PongHudLines` | `CrossText.outcome` (`part`); `MPHudLines.together`, `broken`, `flat`; the `MPXJourney` HUD |
| Another phone's hit, online. This is drawing only: no engine, wire or Firebase change, so old and new builds still play together. The ball is drawn leaving the hitter's drawn racket and eases into its true path by the first bounce. A network receiver is drawn swinging back and holding its contact pose while its hit is on the way. The ball comes to rest on that racket with a soft stop, for at most 0.45 s | df0d02f `RemoteHitEase`, `BallTrail`; `CrossCourt` (`CONTACT_LINE`, `MIN_EASE`, `CONTINUITY_DP`, `waitingPose`); `ModernCourt` (`FAR_LINE`, `MIN_EASE`, `RECON_BLEND`) | `RemoteHitEase`, `BallTrail` (new `MultiPong/RemoteHitEase.swift`); `CrossScene.updateNetworkBall`, `networkBallOffset`, `holdOffset`, `departureOffset`, `releaseHold`, `waitingPose`; `MPScene.updateNetworkBall`, `meet`, `holdOffset`, `departureOffset`, `networkBallOffset`, `waitingPhase` |
| A network player's drawn walk is smoothed (0.08 s, at most 2.5 per second) | df0d02f `shownLateral`, `LATERAL_EASE`, `LATERAL_SPEED` | `CrossScene.shownLateral`, `lateralEase`, `lateralSpeed` |
| Online elimination: a player who was knocked out sees "Final duel in progress" (Hebrew "קרב הגמר מתקיים עכשיו"), the two finalists' names, and "The result appears here when the duel ends.". When the duel ends, that player sees the same final card as every other phone: the duel's points for its two players and the duel's winner | df0d02f `ResultCard`, `PrivateMatchActivity` result; `AppTextOnline1206` | `MPResultCard` (new `MultiPong/MPResultCard.swift`); `ModernPongView.roomResultCard`; catalog rows `online1206` |
| The result card is laid out again when the screen turns (after an ad) | df0d02f `MatchResultDialog` | Already so: `MPXResultCard` lays out from its `GeometryReader` |
| Follow camera smoothness: a long frame moves the picture by at most one usual frame's worth. Every move starts and ends gently: at most one viewport side per second, from rest to full speed in 0.25 s, and slowing in time to stop where it will rest. The camera moves only on drawn frames. In landscape, follow at rest is the whole-table picture (the low landscape projection) | 7a00c49 `CrossFraming.cameraStep`, `typicalStep`, `smooth`, `shift`, `MAX_STEP`, `STEP_SLACK`, `MIN_TYPICAL`, `TYPICAL_RATE`, `MAX_SPEED`, `MAX_ACCEL`; `CrossProjection.of`; `CrossCamera.update`; `lastCameraFrame` | `CrossFraming.cameraStep`, `typicalStep`, `smooth`, `shift`; `CrossCamera.update` (`previous`, `lastStep`, `typical`, `settle`); `CrossProjection.of` (`twoLandscapeFollowTilt` is gone); SpriteKit calls `update` once per drawn frame |
| Players behind the table are cut by the table's simple convex pieces (the arms and the rim), each piece only below the waist where it reaches the body | 7a00c49 `TableOcclusion` (`outset`, `below`, `above`, `bounds`, `reaches`), `armPieces`, `rimPieces` | `TableOcclusion` (new `MultiPong/TableOcclusion.swift`); `CrossScene` table pieces; `CrossActorNodes.innerCrop`, `innerMask`, `showUpper(_:_:)` |
| The landscape guide card: the buttons are always whole, in their own column. The text gets the largest size from 18 down to 14 pt that fits its column, then scrolls, with a fade at the edge it continues past | 7a00c49 `GuideDialog`, `GuideFit` | `GuideFit` (new `MultiPong/GuideFit.swift`); `MPXGuideCard` (landscape), `MPXFadingScroll` (`MPXUI.swift`) |
| "name +1" never breaks across lines, in any language | 7a00c49 `CrossText.points`, `glued` | `CrossText.points`, `glued` |
| New texts in all six languages: "Your serve", "Final duel in progress", "The result appears here when the duel ends." | 5d4719b `AppText`; df0d02f `AppTextOnline1206` | `MPTextCatalog.swift` regenerated from 1600b08 (six AppText files, 1139 rows) |

#### How the iOS landscape strip matches Android

- **Same boxes, from sizes only.** `MPXStrip.plan` measures the strip from the screen size alone, as `measureStrip` does. The
  texts shown never change the boxes.
  - The strip is 6 pt from the edges and one tool tall (46 pt).
  - The tools box holds the screen's tools in one row.
  - The scores box comes from the court: `stripScores(height:maxWidth:)` on the cross court, which uses `LandscapeStrip.cellWidth`
    per player or team. The classic score line is as wide as "88 : 88" plus 10 pt at each side.
  - The status gets the rest.
  - `LandscapeStrip.arrange` (Android's code, statement by statement) turns these widths into the strip, tools, status and
    scores boxes, mirrored for right-to-left.
  - The strip is laid out left to right in absolute points. Each box's content then gets the real reading direction.
- **The court keeps clear of the strip.** `MPXStrip` gives the court its strip box and its scores box through
  `MPXStripCourt.strip(keepOut:scores:)`.
  - This happens when the strip appears and on every change of its plan: rotation, a tool shown or hidden, a player or team
    added.
  - In portrait the screens call `strip(keepOut: [], scores: nil)`, and the notice slot is cleared.
  - This is Android's `ReservedArea`. `CrossScene` then fits below the strip (`cornerFit`) and frames the follow camera there.
    `MPScene` uses `stripPlan`.
- **The status fits by Android's rule, measured on the glyphs.**
  - `MPXStripText.fitInBox` and `fitsAt` lay the text out with CoreText (`CTFramesetter`) at the box's width less 8 pt at each
    side. A size fits when its lines times the font's line height are no taller than the box less 4 pt.
  - The size goes down in 0.5 pt steps from the screen's own size to the floor (8 pt for the status, 11 pt for a notice).
  - The ink of the lines shown (`CTLineGetBoundsWithOptions(.useGlyphPathBounds)`) is centred up and down with
    `LandscapeStrip.inkPaddingTop`, the function Android uses too (UI rule 1).
  - `LandscapeStrip.stripStatus` swaps a hint for its short form only when the whole status does not fit at 11 pt.
- **The notice.** In landscape `MPXGameNotice.slot` is the status box. `show` measures the notice there (15 pt down to 11 pt) and
  refuses one that does not fit whole, as `GameNotice` does without a slot. The strip then shows the notice in the status's place
  and hides the status.
- **The scores.** The cross court draws its own cells in the scores box (SpriteKit, the box flipped to scene coordinates), as
  Android's court draws them on its canvas. The classic score line is a SwiftUI text, as Android's `matchScore` is a view.

#### Known differences

- The strip's texts are measured with CoreText and drawn by SwiftUI `Text`, with the same font and width. Android measures and
  draws with one `StaticLayout` (`BREAK_STRATEGY_BALANCED` for the notice). In rare cases a line may break at another word. The
  fit rule and its sizes are the same.
- Table occlusion: Android leaves the table's pieces out of the canvas clip (`clipOutPath`). iOS draws the part of a body that
  crosses the table through two nested `SKCropNode`s: the table piece, then the part below the waist.
- The remote-hit ease runs on SpriteKit's frame clock (`CACurrentMediaTime` in `update`). Android runs it on the drawn frame's
  time. Both step once per drawn frame.
- When the final duel ends, the knocked-out player's card changes on the live session update. Android shows the card again on
  its session listener. The texts and rows are the same.

#### Android bugs fixed on iOS

- Classic court, the remote player's racket after its hit. Android blends the drawn racket from where the ball left back to rest
  with `ActorPresentation.recoveryBlend`. That function is 1 until the follow-through ends (0.44 s), so the racket stood at rest
  during the hit and then jumped to where the ball left. iOS keeps the racket there until 0.44 s and blends from then:
  `stroke.age >= 0.44 ? stroke.recoveryBlend : 0` in `MPScene.renderOpponent`.
- Online team match in landscape. Android passes its board, a column with the "Team match" heading over the hint, to the strip.
  `MatchSceneLayout` fits only a `TextView`, so the column is squeezed into the 46 pt strip and its hint can be cut. iOS gives the
  strip one paragraph ("Team match · …", 15 pt down to what fits, centred), as the other screens do.

#### Not ported, and why

- `QaRemoteHit` and the `AdCoordinator` QA hook (df0d02f), the CameraQA, CameraQATap, CrossPerfSlow and strip debug logs, the
  `qa_reach` file switch, and the debug status list (7a00c49): Android debug only.
- Ads (`AdCoordinator`, `MonetizationActivity`), as in every round.
- `PongPlayerAtlas`'s second try of a failed read (7a00c49): `MPXPoseAtlas` reads the bundled sheets once at load.
- Android's performance plumbing around the occlusion (GPU-drawn clip paths): SpriteKit keeps its own node tree.

#### Tests and audit

- New tests, one file per Android test, with the same cases and numbers:
  - `LandscapeStripTests` (9)
  - `StripHintsTests` (1)
  - `CrossStanceFramingTests` (2)
  - `RemoteHitEaseTests` (9)
  - `ResultCardTests` (5)
  - `GuideFitTests` (1)
  - `CameraSmoothTests` (7)
  - `PointLineTests` (2)
  - `TableOcclusionTests` (5)
- Updated tests:
  - `CrossFramingTests` (21: landscape follow at rest is the whole table).
  - `RallyMessagesTests` (the isolated point parts and the unbroken "name +1").
  - `TeamScoringAttributionTests`.
  - `LanguageCoverageTests` and `MultiPongIOSFixesTests`: the "Fit all players" row is gone; "Playing now" is the template leak
    they check.
- `MPTextIOS.swift` keeps 11 rows: "Fit all players" is removed, since the camera buttons say Android's "Whole table" and
  "Follow camera".
- `python -I -B Scripts/audit-multi-pong.py`: OK.
  - `ANDROID_COMMIT`, `CATALOG_COMMIT` and `COURT_V36_COMMIT` are 1600b08. `CATALOG_FILES` has the six AppText files
    (`AppTextOnline1206` added).
  - The catalog generator writes a no-break space as `\u{00A0}`, so the gear row keeps its escape.
  - `check_strip_v36` compares 30 constants, 30 rules and the step's three EN/HE texts (on iOS and in the catalog) with
    1600b08. It also checks every test of the step's Android test files as an iOS test, and that "Fit all players" is gone.
  - `check_court_v36` reads 1600b08: `TWO_LANDSCAPE_FOLLOW_TILT` is gone, and the walk rule reads `shownLateral`.
  - The stage pins that the strip step changed say so where they are: the table mask's `front`, the waiting pose of the classic
    phase, the classic table height's `verticalScale`, and the journey line's `MPHudLines.together`.
  - `IOS_FIX_ROWS` is 11. `TEMPLATE_LEAKS` is {"Playing now"}. `COURT_V36_UNUSED_IOS_ROWS` is empty.
- With `--android C:\Projects\MinikCrossPong`: OK. See "SHA-256 of the Android files used at 1600b08" below.

#### Least sure to compile

An independent read-only review found one compile error, which is fixed: `renderPlayer` declared `rendered` twice in one scope.
The first is now `placed`. The places still least sure:

- `MPXStrip`:
  - a generic view with computed statics only;
  - the `@MainActor` protocol `MPXStripCourt`, adopted by the SpriteKit scenes `CrossScene` and `MPScene`;
  - `(any MPXStripCourt)?` stored in `MPXStripSpec`.
- `MPXStripText`'s CoreText calls (`CTFrameGetLines(_:) as? [CTLine]`, `CTLineGetBoundsWithOptions(_:.useGlyphPathBounds)`) and
  its caches behind an `NSLock`.
- `MPXFadingScroll`: `.onPreferenceChange` writes `@State` from a closure that the iOS 18 SDK marks `@Sendable`. In Swift 5 mode
  this is a warning.
- `CrossScene`'s network-ball block (`updateNetworkBall`, `approach`, `releaseHold`) and the `MPScene` remote-hit block (the
  `holdMeet` tuple, `engine.flight.map`).
- `ModernPongView.classicMatchScreen`: a `GeometryReader` with `if let` inside a `@ViewBuilder`.

### SHA-256 of the Android files used at 1600b08

`git show 1600b08:<path> | sha256sum`. First the listed files that changed since `dd94c09` (every other committed hash above
is unchanged at `1600b08`), then the app and test files that the v36 round added. The QA hooks, device tests and
`FrameQueueGuard` are not included.

```text
3709668ddf915192bb85fc458d83d8868605f5a208e48efd78c0df992dfff44d  BUILD_STATUS.md
44eb9a1bac868166e29f41fe6c8145ed1e63fc24cf9f499fdb0b3d29d2b6642e  app/build.gradle.kts
55f81366085be29a0b9758369b226f113b24608b05382cdf015b734dea7bca7a  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
ee90bfa1fc58bc9e61a40153e063d6f70c1dd36f74aaefb7b28324ea272eed2f  app/src/main/java/com/appsbybros/minik/localization/AppTextCameraV36.kt
f30aaa39fabaa57d762d1ee9481a2c2f7283a0edd7ac6f0d5cdf9f43613705b6  app/src/main/java/com/appsbybros/minik/localization/AppTextFriendlyExit1206.kt
bf4141dbe503475658313ed510a819d2b1295b21927b7bdbad2c4ee4df655c43  app/src/main/java/com/appsbybros/minik/localization/AppTextLanguages1206.kt
ed7561eb7e6189ba50699385222708827ea7c96d0648f2e96ab630e440e554d2  app/src/main/java/com/appsbybros/minik/localization/AppTextOnline1206.kt
32e498df270adf3d3d116f338884e0075400dce7ccfd13743e505eb0b6181fd2  app/src/main/java/com/appsbybros/minik/localization/AppTextRulesV36.kt
514baf6e5118a768a25458ec8998426e66aca86c49ee0694a3fcd34c6ef0c6f0  app/src/main/java/com/appsbybros/minik/monetization/AdCoordinator.java
d103688d03587cdc7a5a58aba0ac0541a64599255c98d9f2166522d9339a7420  app/src/main/java/com/appsbybros/minik/monetization/MonetizationActivity.java
b455b87284583402ccce3d28f1f635ac7a6ff1658baaa72a64a61c853a23a00e  app/src/main/java/com/appsbybros/minik/pingpong/BotPicker.kt
4b67b8c6c9b0c67bf578442cfb2b5dfc97985b766d499ccade00d4abc4cc287c  app/src/main/java/com/appsbybros/minik/pingpong/ControlSelectorUi.kt
f7d83b894c67ebf2edcdeeab5767c232a950135e259b9bb2623ad6ba626ca8f5  app/src/main/java/com/appsbybros/minik/pingpong/FootworkDrag.kt
7898bd45422aef6ea6c15777d7b444c8aa53ad7422cce2f83f35cee7f3760fe4  app/src/main/java/com/appsbybros/minik/pingpong/GameView.kt
0e61e57eba0f216986aeda6a23dfdde6eab1d77e151839034a912d0dbad88d38  app/src/main/java/com/appsbybros/minik/pingpong/GuideDialog.kt
8fccc1cf78dc6df5724593db066a1e3621bf8173f06291b6e8bac68dd18c82a7  app/src/main/java/com/appsbybros/minik/pingpong/LandscapeStrip.kt
1cb6265a05f0bbdf1366d77387c371617bdcac6455fc5c1a5b9ee0d547618eeb  app/src/main/java/com/appsbybros/minik/pingpong/LocalizedActivity.kt
de84f29ee814cb5feb3061361b65b8fdcfd6432250d9eb4b7bd457bb2206b2fd  app/src/main/java/com/appsbybros/minik/pingpong/MatchResultDialog.kt
1fb0db17baa5334863e008dd759f4d9716b94acfd3a42282c3bd5b0e61c30df5  app/src/main/java/com/appsbybros/minik/pingpong/MatchSceneLayout.kt
6c7f8e6a588a941999e8ef92832f622537a226d8ec1833db8d4d98a9e6ec49ca  app/src/main/java/com/appsbybros/minik/pingpong/ModernAudio.kt
845615ecc2df9cbb449df9d42702dfdcc527d769992cf2ed8298662af38f4830  app/src/main/java/com/appsbybros/minik/pingpong/ModernCourt.kt
00c7fcfc0a435c19e791e96d55e04607aedc6ffb36611b77acbe781916dfaddc  app/src/main/java/com/appsbybros/minik/pingpong/ModernGame.kt
235796b1cac630781c3f9d11b4bcc8377637899b97e373130fad75ec629e5a65  app/src/main/java/com/appsbybros/minik/pingpong/PongAdultGate.kt
dbd72a3422ce5c6497ac9d4f49629bd0d090501c17331b9165ab6e1c37c3f6f2  app/src/main/java/com/appsbybros/minik/pingpong/PongAlignedBlock.kt
c4cf1c54fa254b39877f849b8a85bcd63fc5f09e4fa3aa37bece6c9bb424d69d  app/src/main/java/com/appsbybros/minik/pingpong/PongButton.kt
8eaef00712ffa0d0471393d4dc8c24cdac223cbd3eb20ce932740288071aba89  app/src/main/java/com/appsbybros/minik/pingpong/PongCodeField.kt
44e3eee9958c3549be998494646620cebe6c07b6a70a782f431a5b9bc4ea6da0  app/src/main/java/com/appsbybros/minik/pingpong/PongContrast.kt
000b4b2dc1fb7b7bd1be60c43f6ca51abbce9ab1f7361022dd59ce30ce360e27  app/src/main/java/com/appsbybros/minik/pingpong/PongFace.kt
ea81fd9d2d313f4c52441c4ec7949cdd072edac391a4c1803f0c3f5fc32ce618  app/src/main/java/com/appsbybros/minik/pingpong/PongHudLines.kt
be2c95c7da0e53cae40fc2e4d29d09ed091e888a421257e749cf53c9d0df5d16  app/src/main/java/com/appsbybros/minik/pingpong/PongInkRow.kt
b20f86cde84ed5a6ad94b38420611a8e96636a12438c072712bed0e82ec5dbdc  app/src/main/java/com/appsbybros/minik/pingpong/PongOrientationHint.kt
418093260d33ca4be3cf3e090918b340edbdfd1eff0a9fd30ab534cffb24e286  app/src/main/java/com/appsbybros/minik/pingpong/PongPlayerAtlas.kt
94b1ef33225febe1673d8c32315d6fba5c8a62d1ec7e09af4634736e7e0fd309  app/src/main/java/com/appsbybros/minik/pingpong/PongSpacing.kt
62ec9dda57c8a4c9d3787e2285a5f4030bb7c2e52d87117e8b338d76da6e242e  app/src/main/java/com/appsbybros/minik/pingpong/PortraitCleanup.kt
d6e967fb3e8dc2f76ee31b10ccd7426d0fd95f2a21e5aeada55d97a70074fdeb  app/src/main/java/com/appsbybros/minik/pingpong/ProfileAvatar.kt
838d74d0c2e74ec7dbf82d7c275c13e5cf64d1843f503a99b2bf130c94e000b2  app/src/main/java/com/appsbybros/minik/pingpong/ReceptionAssist.kt
b8ae30aa0d3921c622c2fac9947d0e9ccb4bab1410ca5c48f9736e182c681928  app/src/main/java/com/appsbybros/minik/pingpong/ReceptionCamera.kt
27701a35bd6f02310586bca2e01e27953b4e84a64111e72d4327e0edd3811193  app/src/main/java/com/appsbybros/minik/pingpong/RemoteHitEase.kt
e951bc872ca16ee8684b9684b68a48e664fa5a0b057dea85bfce9154249a3652  app/src/main/java/com/appsbybros/minik/pingpong/SettingSelector.kt
f33e4ddcbfa43cbc51106701f16c313b4022e9f17d322d31a997950507cdf439  app/src/main/java/com/appsbybros/minik/pingpong/TeamLobbyCards.kt
c5ff63513cdf665d23bdb448bea0844ddcfd8a1806168e9b201ebbe4d0bf6765  app/src/main/java/com/appsbybros/minik/pingpong/TeamPlayerIdentity.kt
7eb519f60df8519fb1dbccf39e071f1395c87d2b7c51f94cd721f20017f2fe14  app/src/main/java/com/appsbybros/minik/pingpong/TeamVictoryView.kt
21218166ac47853f37a341284762be942bc13c6bee01553fcbef832d54298b79  app/src/main/java/com/appsbybros/minik/pingpong/TournamentTableCard.kt
978327729b30b75ef5b355486972e536b62abee55508f6e78b8cade354557183  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossActivity.kt
7950a2ecc764e4064f52076c4feb06f5b0721ed0d1ffb0616e1c7990d7d54c2c  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossCamera.kt
1f303cc0d55f0a3cb3c79dd422fd555d2ecc0046251200db75e9ab976492674b  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossCourt.kt
aba3597d582256270986e5db61c20a269ce4d83f6e5d8b6d3a786a438abce816  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossEngine.kt
469b61153c3d1ba5789a49f200c9e673fdba71ecef72f57247b86013dd2abe93  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossFraming.kt
5d41fdde8a61f266ecb6ef314343d8dc5261da239a2579419023458988a1d4f3  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossHouse.kt
394b36fd048d0fe7e358d184059b2f64a042e248eb94bfdee4fa371b21c3fe5f  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossJourneyActivity.kt
3f1f8808cdab55367e1f1973d455fdc41432d9bafce04d2bde83c92b60566ee9  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossOnlineTeamsActivity.kt
f575ae5eaf976a1731bc7fe45d9afa9ee201fc4fef1983b8f6b8d99f8580d7a6  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossPractice.kt
8226660c85ca29d9e869f0dacd392e611db3c6c98de3b17a8dba07f2ff99cd1f  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossPracticeGuide.kt
851a72d7483dc2728e6332c72bdf51f8276bbec9d5e46c7e274940764d202d5d  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossReferee.kt
f6b15e066a13397410f0578580db380b7a817469dd46ed5605a6b17842880b99  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossScoreFeedback.kt
dd0e405b63be9ee3dfd0e666cc579f7294bbbc21d4cfd6a0a25cffc2f42139f9  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossShots.kt
e3c06bb02cbd067a53672a8df0e834aa23d75f0511ac628e86353c416db4f800  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossStance.kt
fbef7204a4b7d9b91739792bebf4e76a02e827dcfcf6728078f32910d7131821  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossState.kt
61b88f75cc0757f399c60b666c7958d315a15c5f6f889a43e286a42920b33790  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossTeamRoom.kt
265f9fa0496e5ebbf7362f2943b81270a657f109e139dcc4e05000100dd80b25  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossText.kt
6f269c62fa5c27c0db0976ffba79a4d54aa14eb3f05cdc03b57f3912431d58e3  app/src/main/java/com/appsbybros/minik/pingpong/cross/CrossTutorial.kt
4645eca771b457b4cdf214217a459fb35609a70d2986c74e3dc0d8398508a603  app/src/main/java/com/appsbybros/minik/pingpong/cross/HouseTargets.kt
d669027412625fd76f081f837feae0db550b22fdedd2597ea958e365b3a593dd  app/src/main/java/com/appsbybros/minik/pingpong/cross/ScoreCardNames.kt
88a68e1fc1f6bc1c5f804d29dbb299ca81d6795cb70ac07ddf08fa3692d9e480  app/src/main/java/com/appsbybros/minik/pingpong/cross/TableOcclusion.kt
20cdcfad1760b78dd4d9575620e546066e8bea3f8d5583088b1066e7f40258f0  app/src/main/java/com/appsbybros/minik/pingpong/cross/TeamRoomEnd.kt
5f29d03787e1e43e39be5f1a0c5936ad52938bc844e215cd381b4ec214548faf  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ControlChoice.kt
9f8288c9385f9a20e4a57c2877fce81fd05188d178960102476a4f9e016bffae  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/EliminationStages.kt
b7c6122fa7623facc49715f109a0775161ed9a8d0cd0b1f905557a0bf26aa714  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ExpandButton.kt
05999d26e1ba036d1edb04debf6a2d25c0d754dd58fcf78bb60742c0f45edf06  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/GroupMatch.kt
52e0bc53c4a0f3f6e42a763d3f9cc25e5be8254e8407497a39d8e84937c7f90b  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/Knockout.kt
52608420ab7cef13dda8a19d3b2a0c7ddecc4cfe3837e634ebcdc6dc22e625af  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/MatchText.kt
2bb5e31a9ca132603deed01fca00af23cde14cd505b38bdf2a8c3a6e476e80e6  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/MenuMoreFrame.kt
8482d0aaca4a741f177c67677df45e857c715c5771dcac5d76a0240191ec4102  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/NicknameRow.kt
a18b2a16a99c8564f3d70419f061667333c139c4da615b82ef7ecccc53b5f5e0  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PlayActivity.kt
3c4dbe77e8791d3d0bcc1eeb006d023e0c394b888fd32fd3e00b02a5efc36d80  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PongModels.kt
cd06ebc80d1bd5d5f59d121f6cb395102cfce7e5058474668d5dc79f1161e447  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/PrivateMatchActivity.kt
161f7405f767a4941604330422aeec968f950b007b8103b328446f2814b9188b  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/ResultCard.kt
ca2af1625cf481c7fa42c59b87c9daccb2150f6ee7866b6ee5357807dff62f64  app/src/main/java/com/appsbybros/minik/pingpong/multiplayer/RoomBook.kt
3f0de2373f15e98b1cb47822e8b6393bb750484b82d7594cf625d5a347e39f67  app/src/test/java/com/appsbybros/minik/localization/LanguageCoverageTest.kt
5b047a585529d13d07b5e65d40d5106c709f62fca2a1f2e458296a68bcbb7b34  app/src/test/java/com/appsbybros/minik/pingpong/FollowUpV36Test.kt
021d36dd7f37aa8b3b948c8b0803554802b6d9cb8ebd36ddffdfb210280355d0  app/src/test/java/com/appsbybros/minik/pingpong/FootworkDragTest.kt
abd20d1716db03703404dd10a07c24b358ba4b67cab214919b1e11bbbbd0100c  app/src/test/java/com/appsbybros/minik/pingpong/FriendlyFlowTest.kt
54b962452eb43e3ed26cb610a10f02490e7b4879eb05fdf626dae20328d201fb  app/src/test/java/com/appsbybros/minik/pingpong/GameTipsTest.kt
99e9c2031a75187ad934d7c7c77ec991eb7b9d499b5861a3c6e5771c9c85df2c  app/src/test/java/com/appsbybros/minik/pingpong/GuideFitTest.kt
f82109a040a986ebf42597bcec640ec55c5c3c2406d73a2e0a30b84fd19bf822  app/src/test/java/com/appsbybros/minik/pingpong/LandscapeStripTest.kt
228c795a9520865b36edd0d5d39339c4b6ef1c25077e4056087e5cbc0e34aabb  app/src/test/java/com/appsbybros/minik/pingpong/ReceptionAssistTest.kt
3e9a8c2a0600c68cbf98927ddaf988e7cd3344906b7a1a6a1d12f74689036b54  app/src/test/java/com/appsbybros/minik/pingpong/RemoteHitEaseTest.kt
ecca02b6c35622185947d6ced6e2f14650fdba3d38423b87feda164415a2f7b7  app/src/test/java/com/appsbybros/minik/pingpong/ScreensV36Test.kt
b3359fd13cbe9194175c250da3efdae21db9410cc0c4017a2737ecff0864c06e  app/src/test/java/com/appsbybros/minik/pingpong/cross/CameraSmoothTest.kt
7626f5514502559fe678d6ed815dc64cda493a1b3086ffcc0a18986a01fab7bf  app/src/test/java/com/appsbybros/minik/pingpong/cross/ControlsV36Test.kt
60952991f3e6ce2b6f63036a3bbdcd4e6e0e8985ad78f8a1709b53d12f372661  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossAdversarialTest.kt
58a1578282e684608d78e57a6369ac45a31ef4dfe4f5ed51788011a5132e4ada  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossControlTest.kt
7d5da0bae2883368e2b9dbdfcf565b19576e6f692f50e6b08b2a637fff6ebea3  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossFramingTest.kt
cd1e8f6e95b6934e0d7ac77ce82e6a900a85e8ce77badcb8cd3994c023a0dc78  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossMatchTest.kt
ad1f432db0404c38ae24b0961aad3a88b7b2c5784c9c07c4249f3109e4d84598  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossNetworkTeamsTest.kt
1abcb0c395ce7d6206bd6144009546d043496c956111c8d0f6aa832000c01d5a  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossPracticeTest.kt
dc64814da5e10741ee89dac505f0a545cd22d0e44d1fd7c01fc0f63071fd6538  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossRefereeTest.kt
6ffa9874fb0804d2f527db47af682e26eb9bd89d21c165a74c36e460d3d360e8  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossSetGestureRegressionTest.kt
58a54628ba83e786b672e9ae7404cfacc7a806ba542f6d31db83d6436a80e9dc  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossShotsTest.kt
134b14f3400a404fd260118a485227c6f6ed3d7c39dfae5d717243cb030d9d1f  app/src/test/java/com/appsbybros/minik/pingpong/cross/CrossStanceFramingTest.kt
85f0608d238eb8628bb7f77f9336431263a550192cc3e3324861f313186c70a2  app/src/test/java/com/appsbybros/minik/pingpong/cross/DuelHintsTest.kt
f01be49340dd1237fff43f1d7759540f36938eaefccc1039109fbe9c68020833  app/src/test/java/com/appsbybros/minik/pingpong/cross/HouseTargetsTest.kt
bc9782dfeb72a57ae4b5292839aa763827f787ba6ec8628b8661843a2ed4eb35  app/src/test/java/com/appsbybros/minik/pingpong/cross/PointLineTest.kt
f1312e7c695273ddc9b3bd07cdf605e09bd300de66950533a679b97cb3c8222c  app/src/test/java/com/appsbybros/minik/pingpong/cross/RallyMessagesTest.kt
932769690ad5349d6b8483fba19e36128d2014a9b9168fe0fbb3d760003a50b2  app/src/test/java/com/appsbybros/minik/pingpong/cross/ServeTurnAndSetPaceTest.kt
b2ee8fe2607e223477179e1ae9c215a03609635034f48f645867abb740a37cee  app/src/test/java/com/appsbybros/minik/pingpong/cross/StripHintsTest.kt
c474ac6f78b014379762c8a35deaf70c735e221ee396a99093febe2643411492  app/src/test/java/com/appsbybros/minik/pingpong/cross/TableOcclusionTest.kt
f6b890c396cd58c0f5955ae9751967c390a4581067daa78da44e092a437c37d2  app/src/test/java/com/appsbybros/minik/pingpong/cross/TeamControlsV36Test.kt
8688292d18b0b4d6a64374428369b14e4f671cda1c9a67aafa8231b46fdbbe91  app/src/test/java/com/appsbybros/minik/pingpong/cross/TeamNameTest.kt
78f86c6870de3666d8d0689c0d010de38df171a11a76ead8a9925abfc29c0dea  app/src/test/java/com/appsbybros/minik/pingpong/cross/TeamRoomEndTest.kt
2624f75e74606afa73ec36aaa989554c414f7f1b232c0b3be72b7bdc5fa76866  app/src/test/java/com/appsbybros/minik/pingpong/cross/TeamScoringAttributionTest.kt
97c3761e500c795957ff546119382eb7e4de711391e93b577ecf563c4e74221a  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/FriendlyExitV36Test.kt
5221e6fddb9f8965aaa8235824c5391a73ab4df6b90575a3d4d4078da6852c65  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/GroupMatchAdversarialTest.kt
380c511998869416324b4a66aa1629e8f08900b49490f67ccb17d3dd52e75175  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/GroupMatchModelTest.kt
99c4ae3739beb2223e867ff29976e7feeeb07e88a0904225f107c843aa394756  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/HouseLookalikeTest.kt
2370d0f3e76808fc95542dac8cef923ce0c644f77dc6cca05cacf34b19204c1d  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/LobbyStartRaceTest.kt
ad4114f7bdc140a0a66401aba21e200a4b3876e2f84920156803b2f6b586beea  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/MatchTextTest.kt
83eeda1b10414d484a2f8399caf93b7584bd304b5dfec08c46e0174f0fb7ae1d  app/src/test/java/com/appsbybros/minik/pingpong/multiplayer/ResultCardTest.kt
7d5265560d30d66d99718be0e9b478d2741f36cdd3b1d6a068aa3828e660b641  docs/CROSS_DESIGN.md
```

### SHA-256 of the Android working-tree files used (2026-12-07, read as committed at 1600b08)

The files the audit compares, read with `git show 1600b08:<path>`. Only `AppText.kt` changed since `dd94c09`. The
`strings.xml`, `journey.xml` and `issue_review.xml` hashes above are unchanged at `1600b08`. The catalog's other five AppText
files are in the list above.

```text
55f81366085be29a0b9758369b226f113b24608b05382cdf015b734dea7bca7a  app/src/main/java/com/appsbybros/minik/localization/AppText.kt
```

### Fix 1207 (2026-12-08): Flare is ברק in Hebrew (Android 711a4c7)

Branch `port/pong-fix1207` (from `main` at f67be13c). Compile Check run 47933177890: 607 MultiPongTests, 0 failures. The source is Android branch `work/fix1207` in
`C:\Projects\MinikCrossPong`, commit 711a4c7, read with `git show` only. The owner renamed Flare in Hebrew to ברק on 2026-12-07.
The other languages keep "Flare". The production Firebase rules accept only a fixed list of nicknames (`nicknames`,
`$name.matches(...)`), and that list has "Flare בכתר" and the other "Flare <word>" names but no "ברק <word>". The rules may not be
changed or deployed for this. So a Hebrew nickname keeps "Flare" as its character name. Without that, every Hebrew player with the
Flare avatar, the default one, would be refused online. House players stay stored by their English name. Only what is shown
changes. Not built on a Mac yet, and not type-checked on Windows (no Swift toolchain here).

| Behaviour | Android | iOS |
| --- | --- | --- |
| Flare's Hebrew name is ברק wherever a house player's name is shown: pickers, seats, name tags, score cards, the team board, results, "ברק 2" for a second copy in a tournament. English and the other languages keep "Flare" | 711a4c7 `BotRoster` (`character("flare","Flare","ברק",…)`), `BotCharacter.name`, `Participant.displayName` | `MPRoster` (`hebrew: "ברק"`); every screen reads it through `MPHousePlayer.name(hebrew:)` and `MPParticipant.name(hebrew:)` |
| A nickname's character name has its own Hebrew stem, the shown name unless given: "Flare" for Flare, so Hebrew nicknames stay "Flare בכתר" … "Flare בנצנוץ" | 711a4c7 `BotCharacter.hebrewNickname`, `nicknameName` | `MPHousePlayer.hebrewNickname` (an `init` with `hebrewNickname: String? = nil`, which means the Hebrew name), `nicknameName(hebrew:)`; `MPRoster` gives Flare `hebrewNickname: "Flare"` |
| Hebrew nicknames are made from the stem, never from the shown name | 711a4c7 `Nicknames.base` | `MPNames.candidate`. Every place that makes a nickname goes through it: the nickname row, `MPFirebaseRepository.profile` and `MPLocalRepository.profile` (the claim under `nicknames`), `MPController.myName`, `ModernPongView.profileName`, `CrossTeamIdentity.own` |

Nothing else needed a change. The `flare` id, the art, the default avatar (`MPProfileAvatar.defaultCharacter`) and the Hebrew
result sentence are unchanged. `MPResultWords` already treats Flare as male ("ברק ניצח במשחק הזה!"). The Hebrew team name joins
ו to ברק without a maqaf ("אתם וברק"), as for any Hebrew name. No Swift text, catalog row or iOS-only row says "Flare" in Hebrew.

#### When the owner changes the rules (later, optional)

1. Android `firebase/generate-rules.cjs`, `characterNames`: add the Hebrew names "ברק <word>" (for example a row `['Flare','ברק']`
   next to the old `['Flare','Flare']`). Keep the "Flare <word>" names, so the nicknames players already hold stay valid.
2. Regenerate and deploy the rules. Then copy `firebase/crosspong.rules.fragment.json` and the merged rules into
   `Tests/MultiPongFirebase/rules/` (`crosspong.fragment.json`, `merged.json`). Stage 4 of the audit compares that mirror with
   Android at `STAGE1_COMMIT`, so that check needs the new commit too.
3. Then drop the stem: Android `heNickname="Flare"` in `BotRoster`, iOS `hebrewNickname: "Flare"` in `MPRoster`. New Hebrew
   nicknames become "ברק בכתר" and so on. `NicknameRulesTests.testFlareShowsBarakButItsHebrewNicknamesKeepFlare` fails at
   `accepted("ברק בכתר")` as soon as the rules accept it. That is its signal, and its Flare stem asserts change with the stem.

#### Known differences

- iOS has no nickname validator (as before this fix; see `RoomPolicyTests`). Android's `PlayActivity.currentName` checks a saved
  nickname with `Nicknames.matches` and falls back to the first one for the avatar. iOS keeps the saved name. Nothing changes for
  Flare: its saved "Flare …" nicknames are still the ones the app makes.
- The tests' Kotlin `Nicknames.count`, `choices`, `matches` and `allowed` run on `NicknameMirror`, a test-only mirror over
  `MPNames.candidate` (in `NicknameRulesTests.swift`).

#### Android bugs fixed on iOS

- None. The port follows 711a4c7.

#### Not ported, and why

- 9efcaf2 and deb2f6f (fixes 1 and 2 of `work/fix1207`): already on iOS (strip step, "Android bugs fixed on iOS").
- d43aa21, 289b916 (`QaFarRacket`), `QaFarRacketTrace`, `TeamStripQA`: Android debug only.
- The later padding of Android's portrait team board: iOS already pads it (`MPXTeams.swift`).

#### Tests and audit

- New tests:
  - `NicknameRulesTests` (4), from `NicknameRulesTest.kt`, with the same cases. It reads the `nicknames` pattern from
    `Tests/MultiPongFirebase/rules/crosspong.fragment.json` through `#filePath`, as `SpudAccessTests` reads `project.yml`. The
    simulator reads the Mac's file system, so this works on CI. That mirror is byte for byte Android's
    `firebase/crosspong.rules.fragment.json`, `nicknames` list included (checked on 2026-12-08 against `work/fix1207`).
  - `ProfileAvatarTests` (1): `everyCharacterHasCuratedLocalizedNamesAndCollisionSuffixes`, the case 711a4c7 changed. The other
    cases of `ProfileAvatarTest.kt` (the codec and the classic engine) stay not ported. They are listed under "The unchanged
    classic-engine tests" earlier in this document.
- Updated tests:
  - `BotRosterTests`: Flare is "ברק" in Hebrew and "Flare" in English.
  - `RoomPolicyTests`: the second Flare in a tournament shows "ברק 2" in Hebrew (stored "Flare 2").
  - `MatchResultWordsTests`: "ברק ניצח במשחק הזה!".
  - `TeamNameTests`: "אתם וברק".
- MultiPongTests: 602 tests before, 607 expected after.
- `python -I -B Scripts/audit-multi-pong.py`: OK. With `--android C:/Projects/MinikCrossPong`: OK.
  - `ANDROID_COMMIT` stays 1600b08. The audit does not read 711a4c7: its hash lists and stage checks are of 1600b08 and earlier.
    `MPRoster.swift` and `MPPreferences.swift` are outside its text scans.
  - `nicknameName` reads `self.hebrewNickname`, as `name(hebrew:)` reads `self.hebrew`. A bare `hebrewNickname` matches the
    audit's `V36_BYPASS_HELPER` pattern for translation helpers.
