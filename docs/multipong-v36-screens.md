# Multi Ping Pong iOS v36: menus, dialogs, flows and texts

## 2026-12-06 v36 screens round (Android 0a88c47: cd336d3, 0b03418, 95fd3e6, 4c4a339, 84008a8, 21237ac, 57c52af, ef36941)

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

### Texts and languages

- `MPTextCatalog.swift` follows Android's five AppText files at 0a88c47 (commit 9eba62e8).
- `MPTextIOS.swift` (owner decision 2026-11-10) keeps only the 12 texts Android still shows in English in Spanish, Arabic, Hindi
  and Dutch (OK, Tournament match, Ping Pong, Match result, Retry online connection, Loading, Expanded, Collapsed, Previous and
  Next nickname, Fit all players, Playing now). The Back question, the online team room and lobby, the knockout texts, the
  connection warnings, the team set help and the cross settings now have Android rows. The stage-5 rows went with the texts
  they translated: the old Starter return hint (Android 0b03418 reworded it) and the team rally lines (aefb7b4 replaced them).
- `MPText.covers` is Android `AppText.covers` plus the iOS-only rows.

### Known differences

- iOS shows the classic link's version mismatch in the error alert; Android shows its link warnings in the match status line.
  Other classic-link errors keep the usual alert, as before this round.
- SwiftUI measures the letters with CoreText glyph bounds (`MPTextInk.offset`), and the one-line button fit with
  `ViewThatFits` / a scale factor; Android measures rendered pixels. The rules and their numbers are the same.
- The 2.5 s duel pause and the team room's 1.65 s tail are counted with `MPController.uptime` and `Task.sleep`, fenced by the
  room epoch; Android posts them on the window.

### Not ported, and why

- The camera and landscape merges (e7fb968's camera, abd3421, 2039041, 1b25d58, 0a88c47's landscape redesign) and the court's
  score-card names (`ScoreCardNames`, the fifth FriendlyExitV36Test case): the courts and camera are not part of this round.
- `PongOrientationHint`'s text: iOS already shows it through `MPText.issue` (six languages since 7254ab2).
- The For grown-ups gate's centred Cancel / Continue (`PongAdultGate`): iOS uses the shared `Sources/ParentalGateView`, which
  other apps share.
- `MenuMoreFrame`'s "More below" arrow (the shared FamilyMoreFrame): the iOS menu is a SwiftUI scroll view.
- `ModernAudio` sounds off the game thread and `LocalizedActivity`'s debug language: Android plumbing.
- The QA hooks (QaPerf, QaScenes, QaAutoplay, QaTeamPlayer, qaClassic, qaDrive), ads and monetization, as in every round.
- The four LanguageCoverageTest cases that read the sources: a simulator test cannot read the MultiPong sources, so they are
  static checks in the audit (below).

### Left for other owners

- `CrossTeams.swift` (the online team player's identity) still falls back to Miniko where Android `TeamPlayerIdentity` uses
  `ProfileAvatar.character`; `MPScene.swift` still pictures Miniko where Android `ModernCourt` uses `ProfileAvatar.DEFAULT`.

### Tests and audit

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
