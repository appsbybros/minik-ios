# Public leaderboard privacy model

Status: source-implemented; owner/legal policy approval and deployed-backend validation remain required.

## Identity boundary

The local child/profile name is local-only. It is not an input to the records repository, Firebase authentication, the public participant identifier, or a Firestore payload.

Public identity is the public name the child types in the "New record!" dialog, as on Android (the owner, 2026-12-24; Android `LeaderboardPrivacyUi.choosePublicName`, `PublicAliases`): required, trimmed, at most five characters (UTF-16 units, as Android counts them), with control characters and direction overrides refused (`PublicLeaderboardName`). It is never taken from the local child/profile name. Until 2026-12-24 iOS offered generated "Adjective Noun Number" aliases with an optional avatar instead; a generated alias saved by an earlier version is not read, so that child types a public name with the next record that reaches the Top 20 (the parent's opt-out and the pending best are kept). The public name, participation preference, and best pending candidate are stored locally per product and local profile scope. Android has no profanity filter and no report/block for names; iOS has none either.

## Participation lifecycle

1. A qualifying local score is retained locally. If no public name exists and the best would enter the Top 20, the "New record!" dialog asks for one ("Save record" / "Not now"; "Not now" waits for a better best).
2. Before a name is saved, only the public Top 20 is read and nothing is written; the best candidate remains pending locally. There is no name request during onboarding.
3. Saving a name immediately attempts to publish the pending candidate when Firebase is configured. Later qualifying candidates reuse the same name and publish automatically. Parent Area shows "Public name: …" (or "No public name yet") and, as on Android, does not change it.
4. Parent Area provides a persistent **Online leaderboard** On/Off control. A Parent opt-out remains authoritative: disabling participation persists immediately, blocks later uploads, and cannot be overridden by child alias selection. It does not remove local progress, local rewards, the chosen alias, or the pending best candidate.
5. While participation is disabled, Parent Area offers deletion of both public score and streak documents belonging to the existing opaque participant ID. This action does not require an additional approval challenge, never creates a new participant identity, and never changes local progress.

Reading the public leaderboard may establish Firebase anonymous authentication for transport. The anonymous Firebase user is not named from the local child/profile and the local name is never passed to Firebase.

Each updated-client profile has its own persisted opaque `v2_<UUID>` public participant ID. Firebase privately binds it to the current anonymous Auth UID in `leaderboard_owners/{player_id}`. That private document contains only `owner_uid`, cannot be read/listed by clients, is never displayed, and allows one authenticated installation to own multiple local profile IDs. The Auth UID never replaces `player_id` in a public record.

## Remote allowlist

The Android-compatible collections and field names remain in use. The only app-owned values written are:

| Firestore field | Meaning |
| --- | --- |
| `player_id` | Opaque, product/profile-scoped participant identifier |
| `user_name` | The public name the child typed (at most five characters); never the local child name |
| `score` | Qualifying score, on score records |
| `correct_answers_in_row` | Best streak/correct-answer value required by the existing schema |
| `app_id` | Existing Android-compatible product/app identifier (`3`) |
| `date_achived` | Existing legacy field spelling, populated with a Firebase server timestamp |

The score collections remain `score_records` and `score_records_english_only`; the shared streak collection remains `correct_answers_in_row`. No local child name or other profile content is copied into legacy `user_name`. Records are written whole (Firestore `setData` without merge, as Android's `transaction.set`), so the `avatar_id` an earlier iOS version wrote with a generated alias does not survive the next record. Incoming names are shown as published by either platform (1...32 characters); a name with control characters or direction overrides shows as "Player".

## Release approvals still required

Before enabling the production leaderboard, the owner/legal reviewer must approve the final child-directed privacy notice and store disclosures, including Firebase as the service provider, purposes, retention, deletion handling, and applicable territorial/age obligations. This source model does not itself establish that curated-alias participation satisfies every jurisdiction or storefront rule. Production deletion behavior, offline/retry behavior, App Check, and archive privacy reporting require macOS/device/backend validation.

The exact repository-prepared website replacement wording is in `docs/privacy-policy-website-replacement.md`, and App Store disclosure facts are in `docs/app-store-privacy-data-inventory.md`. Neither is legal approval or evidence that the live website/App Store listing has been updated.

Strict repository-owned Rules and indexes now exist, but they must not be deployed until the administrator archive/clear cutover and updated Android rollout in `docs/firebase-leaderboard-migration.md` are ready. Updated iOS never claims a legacy UUID; it uses a new versioned profile ID while retaining local progress, rewards, bests, alias, and pending publication state.
