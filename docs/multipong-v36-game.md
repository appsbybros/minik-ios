# Multi Ping Pong iOS v36: game rules, engine and controls

## 2026-12-06 v36 game round (Android 0a88c47: aefb7b4, 0b03418, 21237ac, ef36941, with e7fb968, 8e3778b, 920d2a7, ad0b67b, 2039041)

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

### What the screens and courts must call (v36 screens round)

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
  shows a permission error and stays in the room.
- Online team room: `CrossTeamRoom.result` with `CrossTeamRoomEnd.resultDue`, `rows`, `leavesAtOnce` → `leaveFinished()`,
  `rematchOpensRoom(host:)`.

### Known differences

- `CrossText.teamOutcome` takes `names: [String]? = nil` and falls back to the engine's seat names, so the screens' current
  calls keep compiling until they pass the court's names (Android always passes them).
- Android `houseServe` / `houseStrike` index an empty candidate list (a crash that cannot happen with 3 or 4 seats); iOS
  guards it.
- `CrossTeamRoomEnd.read` treats a JSON true/false as no number (Android `Boolean as? Number` is null) and saturates huge
  values; the database rules only allow 0 to 7.

### Not ported, and why

- Screens, courts, camera and texts catalog (`FootworkDrag`, `EliminationStages`, `ScoreCardNames`, `CrossFraming`,
  `CrossCamera`, the landscape corners, the activities): v36 screens round.
- Android-only plumbing: `QaScenes`, `QaAutoplay`, `QaPerf`, `FrameQueueGuard`, the debug size log, ads.

### Tests and audit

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
  `MultiStageFiveTests.testStageFiveTextsAreTranslatedWhereAndroidFallsBackToEnglish`.
- `MultiStageOneTests` still expects `.beginner` as the stored level's default: it becomes `.medium` (Starter) when
  `MPPreferences` reads `MPControlChoice.stored` (screens round).

- `python -I Scripts/audit-multi-pong.py`: OK. The stage-1, 3 and 5 rules that v36 replaced (the local strokes, the
  travelling-ball tap depth, the tap-begins-the-swing rules, the 0.50 learning footwork, the 3-second set, the classic y 0.60
  tap, the practice instruction lines) are gone from those lists with a note; `check_v36_game` compares the new rules, numbers
  and every English/Hebrew pair of CrossText, CrossPracticeGuide, CrossTutorial and ControlChoice with Android 0a88c47. Until
  the screens round's catalog is merged, the language check accepts a text that Android 0a88c47's catalog translates
  (`v36_catalog_text`), and the seven team-outcome rows of MPTextIOS that no screen shows any more are listed in
  `V36_GAME_UNUSED_IOS_ROWS` (MPTextIOS should drop them). A trial merge with `work/mp-screens-1206` (git merge-file of the
  audit, plus its catalog and MPTextIOS) merges cleanly and prints OK.
