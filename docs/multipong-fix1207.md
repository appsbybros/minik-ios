### Fix 1207 (2026-12-08): Flare is ברק in Hebrew (Android 711a4c7)

Branch `port/pong-fix1207` (from `main` at f67be13c). The source is Android branch `work/fix1207` in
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
