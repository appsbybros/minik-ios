# Multi Ping Pong iOS v36: courts, camera and the in-game screen

## 2026-12-06 v36 court round (Android 91541e1: e7fb968, 2039041, 0a88c47, f1ec8ee/86b9e6b, 91541e1)

Branch `work/mp-court-1206` (from `port/multipong-v36`, d0fa3765). This round ports the courts of the v36 report
(MULTIPLE_PING_PONG_VERSION_36_-0.36.pdf): the natural 3-player table, real nets, the wider 2-player table, the follow camera that
never hides a player sending the ball toward the user, the visible ball assistance zoom, one drag that reaches the whole footwork
range, the rotate button and the game screens' orientation, the in-game tips, landscape tables that are bigger than portrait, the
far player standing behind the table, and the names drawn the same on tags, score cards and team names. The landscape HUD
placement (Android 0a88c47's thin top strip and corner boxes) is NOT part of it: iOS landscape keeps a simple top band, and the
places where that later step plugs in are listed below. Every number and rule was read from the Android source at `91541e1`
with `git show`; `Scripts/audit-multi-pong.py` compares them (`check_court_v36`, `COURT_V36_COMMIT`). Not built on a Mac yet,
and not type-checked on Windows (no Swift toolchain here).

| Behaviour | Android | iOS |
| --- | --- | --- |
| The camera is a reversible transform: a base view point p is painted at (p − focus) × zoom + the viewport's centre; the whole table is the identity | e7fb968 `CrossCamera`, `CrossFraming.Shot`, `Box` | new `MultiPong/CrossFraming.swift`: `CrossBox`, `CrossShot`, `CrossCamera` (`painted`, `base`, `window`); `CrossScene.render` moves the canvas (`setScale`, position from the shot and viewport) |
| The follow camera (camera button): who is framed (receiver, the young hitter, the user when the ball comes, they swing or touch; in landscape the user always), never cutting a player at the edge between two others, the ball and a player sending toward the user always in the picture; eased with a spring (zoom in about 2 s, out and pan about 1 s), a 1.2 s hold before zooming in again, an edge speed limit of 2.5 viewports/s | e7fb968, 2039041 (no jump when the message changes), 0a88c47 `CrossFraming.seats`, `framedWhole`, `contain`, `follow`, `hold`, `glide`, `limit` | `CrossFraming.seats`, `framedWhole`, `target`, `contain`, `follow`, `hold`, `glide`, `limit`, `CrossCamera.update`; `CrossScene.updateCamera`, `ballBox`, `seatBox`, `contentBox` |
| Ball assistance zoom (Settings): eases in over 0.4 s once the ball is on the receiver's side, at most 1.4x, out over 0.6 s after the user's hit; quick glide, no hysteresis | e7fb968, 2039041 `assistZoom`, `assistRamp`, `ASSIST_IN`, `ASSIST_OUT` | `CrossScene.updateCamera` (`assistZoom`, `assistRamp`, `assistSeat`), `CrossFramingPlan.quick` |
| A finger down holds the picture still; one gesture keeps the transform of its first touch | 2039041 `beginGesture`, `endGesture`, `touch` | `CrossCamera.beginGesture`, `endGesture`, `touch`; `CrossScene.viewPoint`, `touchesBegan`, `touchesEnded`, `cancelTouch` |
| A relayout of a scene already on screen (the status band changed the court's room) carries the picture and eases from there; a new orientation, player count or view starts afresh | 2039041 `Laid`, `SCENE_SETTLE_MS`, `CrossFraming.carry` | `CrossScene.layoutCourt` (`laid`, `sceneShownAt`, `CrossScene.sceneSettle`), `CrossFraming.carry`, `CrossCamera.carry` |
| Projections: portrait 4 players tall (tilt 1.72), the Y table natural (tilt 1.0), landscape a low camera (0.30), the follow view courts of equal size (depth 14, tilt 0.98 / 0.74, two players in landscape 0.52) | e7fb968, 0a88c47 `CrossProjection.of` | `CrossProjection.of`; `CrossScene.tilt`, `depth` (no longer a constant) |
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

### Landscape on iOS (this round)

- `MPXMatchLayout` (MPXUI.swift): portrait is the tool grid, the status and the court, as before. Landscape is one simple top band
  (`landscapeBand`): the tools in a row at the reading start (48 pt each) and the status beside them (at most 3 lines, a little
  smaller when needed), with the court below at full width. Android 0a88c47's side dock is gone on both platforms.
- The cross court lays out its own scores in landscape: a column on the far side from the reading start (`CrossScene.board`).
  It uses the low landscape projection, frames the others at home and keeps the user from the head to 60 % of the height.
- The classic court is up to 1.3x bigger in landscape (`MPScene.layoutCourt`).
- The game notice (tips, camera notices) shows in portrait only. Android shows a landscape notice only in its tip slot below the
  scores, and the iOS top band has no such slot yet, so `MPXGameNotice.show` returns false in landscape (as Android does without a
  slot); a tip that was not shown is not counted.

### Where the landscape strip step plugs in

- `MPXMatchLayout.landscapeBand` (MPXUI.swift): replace the band with Android's thin top strip and the corner boxes
  (`MatchSceneLayout.measureCorners`, `ReservedArea.keepOut`).
- `CrossScene.layoutCourt`: the stage and board are computed at its top (`stage`, `board`); Android's corner fit (`cornerFit`)
  goes there.
- `CrossScene.updateCamera`, last line: pass the corner boxes to `courtCamera.update(..., guarded:, keepOut:)`.
  `CrossCamera.update` already takes them and applies `CrossFraming.clearOf`, which is ported and tested.
- `MPXGameNotice.show` and `MPXGameNoticeView` (MPGameChoices.swift): the landscape tip slot (Android `GameNotice.dockSlot`,
  `slotHeight`, `SLOT_SP`).
- `MPScene.layoutCourt`, landscape branch: Android `ModernCourt.keepOut` / `cornerPlan` (`CORNER_MIN_DEPTH`, `FAR_HEAD`,
  `NEAR_SHOWN`).

### Known differences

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

### Android bugs fixed on iOS

- None found in this round's court code. The port follows Android 91541e1 rule by rule.

### Not ported, and why

- The landscape HUD placement (0a88c47 MatchSceneLayout strip and corners, ReservedArea, cornerFit, keepOut, GameNotice's dock
  slot): a later step (see above).
- 1b25d58 performance plumbing: RenderNode layers, the cached table/net/plant bitmaps, FrameQueueGuard, the ModernAudio thread,
  the read-ahead of walk poses. SpriteKit keeps its own node tree and textures.
- Debug only: QaPerf, QaScenes, QaAutoplay, `cameraQa`, `qaContinuity`, `qaContact`, `qaReach`, `qaHud`, the `CameraQA` and
  orientation logs, `perf` laps.
- `OrientationChoice.screenSmallestDp`: iOS uses the device idiom (above).

### Left for the lead

- `MPTextIOS` "Fit all players" is no longer shown (the camera buttons say Android's "Whole table" / "Follow camera"). The row
  stays because `LanguageCoverageTests` and `MultiPongIOSFixesTests` pin it. The audit lists it in `COURT_V36_UNUSED_IOS_ROWS`.
  Remove the row, those two test lines, `TEMPLATE_LEAKS`' entry and set `IOS_FIX_ROWS` to 11 when convenient.
- `MPTextCatalog.swift`'s gear row (`Settings\u{00A0}⚙`, all five columns) follows Android 91541e1 and is ahead of
  `CATALOG_COMMIT` (0a88c47). Only `--android` mode compares the catalog with Android, so it reports the row until the
  catalog is regenerated from 91541e1.
- The screens round's "Left for other owners" is done: `CrossTeams` uses `MPProfileAvatar.character` and `MPScene` pictures
  `MPProfileAvatar.defaultCharacter`.

### Tests and audit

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
    - 36 constants of CrossFraming, CrossCamera, FootworkDrag, CrossCourt, ModernCourt and GameView;
    - the rules above (drag, footwork, framing edge speed, score-card names, team names, separators, the start race, the
      rotate and tip rules, the classic court's growth, widening and hand);
    - every EN/HE text of GameView;
    - every test of the round's Android test files as an iOS test.
  - The stage 2 to 5 pins that v36 replaced (the a9140c3 camera and fit, the old drag mappings, the old status text) say so where
    they were. `ANDROID_COMMIT` and `STAGE1_COMMIT` stay at dd94c09.

### Least sure to compile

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
