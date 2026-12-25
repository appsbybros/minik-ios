# Sales agents: who brought the install, and what the family bought

Owner's request, 24 December 2026: someone else (an agent) sells Minik Plus or Minik Plus English, and we see which
installs came through each agent and whether the family bought the app once, took the monthly plan, or used an access
code. This file is the same in the Android repo (`docs/agents-referrals.md`) and the iOS repo (`docs/agents-referrals.md`).

Both apps write the same records to the shared Firebase project (`easycallandanswer`, the one Easy Call & Answer uses),
in the same collections Easy Call uses. On iOS there are also Apple's own numbers per agent (App Store campaign links).

## What you create in Firebase (once)

In the Firebase console, Firestore, project `easycallandanswer`:

1. **`apps`**: check that these two documents exist (any document id; the field is what counts). Without them nothing
   is written, and each install logs `app_id_not_found` once in `invalid_referrals`.

   | field `app_id` | app |
   |---|---|
   | `"10"` | Minik Plus (Android `com.minik.minik.plus`, iOS `com.appsbybros.minik.plus`) |
   | `"11"` | Minik Plus English (Android `com.minik.minik.plus.english`, iOS `com.appsbybros.minik.plus.english`) |

   These are the apps' access-code ids (`ACCESS_CODE_APP_ID` on Android), as a string. Easy Call's documents stay as
   they are.

2. **`referrers`**: one document per agent, with one field `referrer_id` = the agent's id, for example `dana`.
   - Use only letters, digits, `.`, `-` and `_` (at most 64). Lower case is best: a parent who types `Dana` finds `dana`.
   - Make each id once only. Two documents with the same id refuse the code (`more_than_one_referrer_exists`).
   - Anyone can read this collection (Easy Call's rule), so put no phone numbers, emails or payments here. Keep
     the agent's private details somewhere else.

Nothing else is needed: the rules already allow these records (tested on the local emulator:
`firebase/tests/referrals.rules.test.mjs` in the Android repo).

## How an agent's install is recorded

**Android: the agent's Google Play link** (Easy Call's format). Make one link per agent and app:

    https://play.google.com/store/apps/details?id=com.minik.minik.plus&referrer=referrer_id%3Ddana%26app_id%3D10
    https://play.google.com/store/apps/details?id=com.minik.minik.plus.english&referrer=referrer_id%3Ddana%26app_id%3D11

Replace `dana` with the agent's id. When the family installs from this link, Google Play keeps the `referrer` text, and
the app reads it once at its first launch (Google's Install Referrer, nothing for the parent to do).

**Both apps: the agent's code in the Parent Area.** The parent opens the Parent Area (behind the grown-up check):
- Android: the "For Parents" window (behind the grown-up check), the line "Have a referral code?" under the
  settings, just above Levels and Learning Progress.
- iOS: Parent Area > Purchases, the small "Have a referral code?" link at the end of the page.

The parent types the agent's id (for example `dana`). The app checks it against `referrers` and saves it only when the
agent exists. It cannot be changed after that. This is the only way on iOS (Apple gives the app nothing like Play's
install referrer), and on Android it helps when the family did not install from the link.

Why there: it is behind the grown-up check, so a child never sees it, and it is where a parent looks for the app's
settings (on iOS next to "Redeem code"). It is a small line, so it does not bother everyone else.

## What is written

`install_referrals`, one document per install that has an agent (document id = a random install id, not a person):

| field | meaning |
|---|---|
| `referrer_id` | the agent's id, as spelled in `referrers` |
| `app_id` | `"10"` Minik Plus, `"11"` Minik Plus English |
| `referred_user_id` | the random install id (the same as the document id) |
| `install_date` | server time when the record was written |
| `install_source` | `deep_link` (Android Play link) or `agent_code` (typed in the Parent Area) |
| `status` | `pending` (installed), `paid` (one-time purchase or monthly plan), `coupon` (access code) |
| `platform` | `android` or `ios` |
| `app_version` | the app's version when the record was written |
| `purchase_type` | after a sale: `one_time`, `monthly` or `code` |
| `payment_timestamp` | server time when the sale was written |
| `purchase_time` | when the store says it was bought (for the monthly plan: when it started) |
| `order_id` | Android: Google Play order id (`GPA.…`). iOS: Apple's original transaction id |
| `offer_id`, `offer_type` | iOS only, when the purchase used an offer: the offer code's reference name and `code` (or `introductory`, ...) |

The rules never let the app change `referrer_id`, `app_id`, `referred_user_id` or `install_source` after the first write,
and nobody can delete a record from the app.

Rules of the sale:
- A purchase never creates a record. Only an install with an agent has one.
- One sale per install, and only a better one replaces it: code < monthly < one_time. A family that takes the plan and
  later buys once shows `one_time`. Monthly renewals, a cancelled plan and restores write nothing.
- It counts only when it was bought in the app after the agent was recorded, or at most a day before (a parent who
  bought first and typed the code a little later). An old purchase restored on a new phone is not the agent's sale.

`invalid_referrals` logs at most one problem per install, with `reason`: `referrer_not_found`,
`more_than_one_referrer_exists`, `app_id_not_found`, `more_than_one_app_id_exists`, `save_failed` or
`purchase_update_failed` (and `app_id_different_than_original_app_id (appId: X)` when a Play link names the other app;
the record then uses the installed app's own id). A typing mistake in the Parent Area is not logged: the parent sees
"We couldn't find this code".

Nothing waits for Firebase. If the phone is offline or Firebase refuses, the app works and sells as always; the record
is written later (at most 20 refusals per install, offline does not count), and never twice.

## Reading the numbers

In the Firebase console, Firestore, `install_referrals`, filter:
- `referrer_id == dana` for one agent, plus `app_id == 10` or `11` for one app, plus `platform == ios` or `android`;
- installs: all of them; sales: `status == paid` (then `purchase_type` says which) or `status == coupon` (access code).

Check a sale before paying an agent: `order_id` is in Google Play Console (Order management) or App Store Connect.

## iOS: Apple's own numbers (one campaign link per agent)

These count installs from the App Store page even when the parent never types the code.

1. App Store Connect > Apps > Minik Plus > Analytics > Acquisition > Campaigns > Generate Campaign Link
   (the generator fills in your provider token). Campaign = the agent's id, the same as in `referrers`, e.g. `dana`.
2. The link looks like `https://apps.apple.com/app/apple-store/id<APP ID>?pt=<PROVIDER TOKEN>&ct=dana&mt=8`. Give it to
   the agent with their code. Do the same for Minik Plus English (its own app id).
3. Numbers: App Store Connect > Analytics > Acquisition > Campaigns (downloads, proceeds, sessions per campaign).
   A campaign shows only 24 hours later and only from 5 first-time downloads; smaller numbers are hidden by Apple.
4. The same per day from a script (iOS repo):

       python3 Scripts/appstore-campaign-downloads.py --app MinikPlus --request-reports   (once, with an Admin key)
       python3 Scripts/appstore-campaign-downloads.py --app MinikPlus --from 2027-01-01 --to 2027-01-31

   It reads Apple's "App Downloads Detailed" report (its Campaign column) and prints first-time downloads and
   redownloads per campaign. Apple starts making the reports a day or two after the first request. It only reads,
   and prints no keys or links. Offline check: `python3 Scripts/test_appstore_campaign_downloads.py`.

**Offer codes (later).** Once Apple approves the monthly plan, you can make one custom offer code per agent in App
Store Connect (the plan's Offer Codes, e.g. reference name `DANA2027`, code `DANA`). When a family redeems it (Parent
Area > Purchases > Redeem code), the iOS record gets `offer_id` = that reference name and `offer_type` = `code`, and
App Store Connect's Subscription Offer Code Redemption report counts it per code. Codes cannot be made before approval.

## Downsides, in short

- **Play link (Android):** only installs straight from the link count. If the parent searches the store instead, or
  installs on another phone, nothing is recorded unless they type the code.
- **Typed code (both):** depends on the parent typing it. Anyone can type an agent's code, and anyone who knows the
  collection could write a fake record (Easy Call's rules allow creating records without signing in), so check sales
  against `order_id` before paying.
- **App Store campaign (iOS):** counts only downloads, per day, with a 24-hour delay and nothing below 5 first-time
  downloads; it cannot tell which family paid. Proceeds per campaign appear in App Store Connect, not per family.
- **Offer codes (iOS):** only for the monthly plan, only after Apple approves it, and only families who redeem one.
- The two iOS methods do not match one to one: Apple counts downloads from the link, Firebase counts parents who typed
  the code. Use Apple's numbers for reach and Firebase for sales.

## For the owner, still open

- Privacy: the apps now send a random install id, the app version, the purchase type and time and the store's order
  or transaction id to Firebase when a family has an agent. The App Store privacy label (Purchases > Purchase History,
  not linked to the user, Analytics) and the privacy policy may need a line about it. The website pages were not
  changed (they are yours to update).
- The `referrers` rule lets any signed-in app user (also anonymous) write to `referrers` (Easy Call's rule, unchanged).
  Consider `allow write: if false` there and adding agents only in the console. It was not changed here (no deploys).

## Where the code is

- Android: `app/src/main/java/com/nirotem/minik/agents/` (rules, engine, Firestore, Parent Area line and dialog),
  hooks in `MyApp.kt`, `billing/PlayEntitlement.kt` (verified purchases), `fragments/InsertCodeDialog.kt` (access codes);
  tests in `app/src/test/java/com/nirotem/minik/agents/` and `firebase/tests/referrals.rules.test.mjs`.
- iOS: `Sources/Agents/` (rules, engine, StoreKit reader, Firestore, the Purchases page model), the page in
  `Sources/ParentAreaView.swift`, hooks in `Sources/MinikCommerce.swift` and `Sources/MinikAppDelegate.swift`; tests in
  `Tests/ProductConfigurationTests/AgentReferralTests.swift`; QA scenes `minikqa.plus.parent.agent*`.
