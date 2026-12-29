# Minik Plus and Minik Plus English: no ads, a free week, then the monthly plan or a one-time purchase

Since iOS 1.8.0 (12 November 2026) the two apps have no ads, a free week, then a wall. Since 24 December 2026 the
parent chooses at the wall between **the monthly plan** (an auto-renewable subscription) and **the one-time
purchase**; see "The monthly plan" right below. The rest of this page describes 1.8.0 and later fixes; where it says
"Unlock everything", the window now shows the two choices.

## The monthly plan (24 December 2026)

Owner decision, the same on Android: monthly only (no yearly). Israel price ₪29.90 a month (the Apple price point
closest to ₪30), the one-time purchase ₪199. Whoever already owns full access or the earlier Remove Ads keeps
everything, as before. The free week stays: a grown-up starts it, and after it the app is locked until the parent
pays monthly or once.

| Target | `MinikMonthlyProductIdentifier` | Subscription group | Terms of Use (`MinikTermsOfUseURL`) |
|---|---|---|---|
| MinikPlus | `minik_plus_monthly` | "Minik Plus" | Apple's standard EULA |
| MinikPlusEnglish | `minik_english_monthly` | "Minik Plus English" | Apple's standard EULA |

- **Entitlement.** `minik_plus_monthly` maps to its own entitlement, `EntitlementID.minikPlusMonthly`, so the app can
  tell subscribed from owned. The StoreKit catalog accepts `.autoRenewableSubscription` only where a monthly product is
  configured (`MinikCommerceConfiguration.supportedProductKinds`); the other apps still accept only non-consumables.
- **Access = owns full access OR the monthly plan is active** (`MinikPlusAccessPolicy.access(ownsFullAccess:isSubscribed:…)`).
  The plan comes from `Transaction.currentEntitlements`: StoreKit leaves an expired plan out and keeps one in its
  billing grace period. `AppStoreCommerceKit` now also leaves out a refunded or revoked transaction and one replaced by
  an upgrade (`CommerceEntitlementRule.grantsEntitlement`); it never checks the expiration date itself, so the grace
  period keeps access.
- **Offline.** The device keeps the App Store's last answer in `MinikPlusAccessRecord.isSubscribed` (records from
  earlier builds load it as false). Only a successful answer changes it. While the device is known to be offline, an
  answer without the plan does not remove it either: StoreKit then answers from the device's copy, which has not seen
  a renewal made since (`MinikCommerceController.isSubscribed(answer:remembered:isOffline:)`). Back online, the answer
  decides.
- **The window** (`MinikPlusPaywallView`), as Android's `activity_paywall`:
  - "Unlock all of {app} with a monthly plan, or with a one-time purchase that unlocks everything forever. No ads."
  - Before the free week: Start free week (blue), then "{price} / month" (warm) and "{price} once, yours forever"
    (purple), and "After the free week, the whole app is locked until you choose the monthly plan or the one-time
    purchase."
  - During and after the week: "{price} / month" (warm) and "{price} once, yours forever" (purple); Continue (blue)
    during the week. The same colours in every state and in the Parent Area, as on Android (`MinikPlusButtonLooks`).
  - Under the monthly button, App Review 3.1.2's terms: "Monthly plan: renews automatically every month until you
    cancel. Payment is charged to your Apple Account. Cancel any time in Settings, at least 24 hours before it renews."
  - Restore Purchases, **Redeem code** (Apple's offer code sheet, `offerCodeRedemption`), and small Privacy Policy,
    **Terms of Use** (Apple's standard EULA) and Support links. Every one of them waits for the grown-up check.
    Redeem code shows only where a code can help (`MinikPlusChoices.showsRedeemCode`): the App Store sells the monthly
    plan, and nothing is owned or subscribed.
  - Without a price a button reads "Monthly plan" or "Pay once, yours forever". A choice the App Store answered without
    is hidden while the other one can be bought (`MinikPlusChoices`); with neither, both stay without a price,
    unavailable, with "Purchases aren't available in the App Store right now. Please try again later." and Try again.
- **The Parent Area's Purchases page** (`ParentAreaView.plusAccessContent`), as Android's `PlusPlan`:

  | Plan | Text | Buttons |
  |---|---|---|
  | Monthly plan active | "Your monthly plan is active." | Manage subscription (Apple's sheet, `manageSubscriptionsSheet`) |
  | Bought once (or the earlier Remove Ads) | "All of {app} is yours forever." | — |
  | Both | "All of {app} is yours forever. You can cancel the monthly plan in Settings." | Manage subscription |
  | Free week, or after it | the days left / "Your free week is over" | the two choices with the terms line, Privacy Policy and Terms of Use |

  Restore Purchases is on the page in every state, as wide as the buttons around it; Redeem code only while a code
  can help (not when owned forever or already on the plan). The Parent Area's own grown-up check covers them. A
  failed request names its real cause there too, as in the window.
- **Free codes (7 or 30 days).** App Review 3.1.1 does not allow codes of the app's own for a purchase, so iOS uses
  App Store **offer codes** of the monthly plan: a free week and a free month (`Scripts/appstore-subscription.py`,
  `appstore/subscriptions/`). A parent redeems one with Redeem code (or in the App Store). After the free period the
  plan renews at the monthly price unless it is cancelled; the window's terms line says so. Apple makes the codes
  themselves (custom codes like MINIK7 / MINIK30, one-time codes in batches of 500 to 25,000) only once it has approved
  the subscription with an app version: until then the script creates the two offers and skips their codes; run it
  again with codes on after the approval. The script never reads one-time code values (public logs): download them
  in App Store Connect.
- **Texts.** Every new text is in both String Catalogs, in every language of the two apps (Minik Plus English without
  Hebrew), with the same meaning as Android's, and App Store / Settings instead of Google Play. No text promises "no
  subscription" any more where the monthly plan is sold. The privacy pages (`appstore/privacy/Minik*/`) and the store
  descriptions say it too.
- **QA captures.** `-MinikScreenshotScene minikqa.plus.<scene>` (`Sources/MinikPlusQAScene.swift`) shows the window or
  the Purchases page with a store in memory and sample prices (₪29.90, ₪199.00), never the App Store:
  `paywall.start`, `paywall.prices`, `paywall.loading`, `paywall.unavailable`, `paywall.pending`, `parent.trial`,
  `parent.subscribed`, `parent.owned`, `parent.both`.
- **Tests.** `Tests/ProductConfigurationTests/MinikPlusSubscriptionTests.swift` and the commerce package's
  `CommerceTypesTests`.

Owner decision of 12 November 2026, shared with Android. Only the `MinikPlus` (com.appsbybros.minik.plus) and
`MinikPlusEnglish` (com.appsbybros.minik.plus.english) targets change. Every other app (Math, Math Plus, the Ping
Pong apps, Amudu, Splash, Sports, Triple Shot) keeps its ads, its Remove Ads purchase and its version.

Nothing here has been compiled yet: the first compile is the CI Compile Check.

## What changed

**No ads, and no ad SDK in the two binaries.**

- `project.yml`: the two targets no longer depend on the GoogleMobileAds package and carry no AdMob IDs.
  `GADApplicationIdentifier`, the Remove Ads product and the other ad Info.plist keys moved from the shared
  `MinikApplication` template into a new `MinikAdSupportedApplication` template. The five apps with ads list it
  (`templates: [MinikApplication, MinikAdSupportedApplication]`), so their Info.plists are unchanged. The two Plus
  targets do not.
- Both targets compile with `MINIK_NO_ADS`. Every `#if canImport(GoogleMobileAds)` in the shared code
  (`Sources/GoogleMobileAdsInterstitialService.swift`, `Sources/ModernPong/MPAds.swift`) also needs
  `!MINIK_NO_ADS`. Without it, a GoogleMobileAds module that another app left in a shared DerivedData (the CI
  Compile Check shares one) could be compiled and auto-linked into Minik Plus.
- The ad coordinator never starts and the Remove Ads reminder is never evaluated when the paywall is configured.
  The Remove Ads button on the intro and in the Parent Area is gone.
- There was never an ATT prompt, `NSUserTrackingUsageDescription`, `SKAdNetworkItems` or UMP consent code in the
  repository, so nothing needed removing there. The privacy manifest (`Resources/Privacy/Language`) declares no ad
  data.
- `appstore/privacy/Minik*/…/privacy.html`: the "Ads and children" section became "No ads", and "Purchases"
  became "Free week and purchase". AdMob left the providers paragraph and the links. The store descriptions never
  mentioned ads.

**Free week and buy wall.**

- Products come from Info.plist keys set per target in `project.yml`:

  | Target | `MinikFullAccessProductIdentifier` | `MinikFreeWeekProductIdentifier` | `MinikLegacyRemoveAdsProductIdentifier` |
  |---|---|---|---|
  | MinikPlus | `minik_plus_full_acces` | `minik_plus_free_week` | `remove_ads_minik` |
  | MinikPlusEnglish | `minik_english_full_acces` | `minik_english_free_week` | `remove_ads_minik_english` |

  The other apps have none of these keys (`MinikCommerceConfiguration.paywall == nil`), so they keep their exact
  one-product catalog.
- `Sources/MinikPlusAccess.swift` holds the decision as a small pure type, `MinikPlusAccessPolicy.access(…)`:
  - **Owned full access, or the earlier Remove Ads product, gives `.fullAccess` forever.** The legacy product is
    mapped to the same entitlement in the StoreKit catalog. The Remove Ads flag an earlier version cached on the
    device also counts at once, even offline.
  - **The free week started → `.trial(daysLeft:)`.** It ends at start + 7 × 24 h. Days left = ceil(remaining / 24 h),
    shown as 1 to 7.
  - **Nothing started → `.trialNotStarted`** (the welcome screen).
  - **The week is over → `.trialEnded`** (the wall).
  - **The clock going backwards never adds time.** The week counts from the later of now and the latest time this
    device has seen. A clock set before the start leaves the week whole, never longer.
- The week's start is the App Store's own date: `StoreKitFreeWeekStartReader` reads the earliest verified
  `Transaction.all` entry for the free-week product, using the earlier of `purchaseDate` and
  `originalPurchaseDate`. So it survives reinstalls and is the same on every device of the Apple Account. The
  device keeps it (and full access) in `MinikPlusAccessRepository` for offline launches. The start only ever moves
  earlier. If the date cannot be read right after the free product is taken, the week counts from that moment.
- **When the App Store cannot give the free product, Start free week still lets the child in** (16 November 2026,
  see "When the App Store does not answer" below): the week then starts on the device from now.
- Access codes of the app's own ("I have a code") are not offered on iOS (App Review 3.1.1). Since 24 December 2026
  the free 7- and 30-day codes are App Store offer codes of the monthly plan (Redeem code, see above).
- **Screens** (`Sources/MinikPlusPaywallView.swift`):
  - **The welcome and the wall are one view.** RootView shows it full-screen over everything; an opaque layer takes
    every touch and the hub is hidden from VoiceOver.
    - Before the free week: "Try Minik Plus free for 7 days". It says the week lasts 7 days, that after it the whole
      app is locked, and the one-time price. Buttons: Start free week, Unlock everything – {price}, Restore Purchases.
    - After the week: "Your free week is over". Buttons: Unlock everything – {price}, Restore Purchases.
    - Both have small Privacy Policy and Support links.
  - **The grown-up check (the existing `ParentalGateView`) comes before every one of these buttons and links.**
  - **Without a price,** the button reads "Unlock everything". The spinner shows only while the App Store is being
    asked (at most about 12 s). When it did not answer, or answered without the product, the button stays without a
    price, dimmed and disabled, with "Can't reach the store right now…" and Try again. The window also asks again
    every 15 s, and a later answer fills in the price.
  - **After a purchase or restore,** a "Thank you! Everything is unlocked." note shows and the wall closes; the app
    stays where it was.
  - **During the week:**
    - The first time the app becomes active each calendar day, the same window opens by itself (see "The window once
      a day" below). It shows "N days left in your free week", Unlock everything, Continue and the close button.
    - The intro shows a small "N days left in your free week" chip where Remove Ads was. A tap opens the grown-up
      check, then the same screen with Continue and a close button.
    - The Parent Area's Purchases page shows the same line, a gated Unlock everything button and Restore Purchases.
- **The lock is checked:**
  - at launch
  - when the app becomes active again
  - before Practice opens the menu
  - before any activity starts
  - on the way back to the menu. An activity already running is allowed to finish.
- App Store screenshot and parity captures (`-MinikScreenshotScene`) never show the wall.
- Every new text is translated into the languages the two targets ship. Minik Plus has 11: en, am, ar, de, es, fr,
  he, nl, pt-BR, pt-PT, ru. Minik Plus English has the same without he. The day count uses plural variations in
  both String Catalogs.
- Version: `MINIK_MARKETING_VERSION` is "1.8.0" for these two targets only. The shared value stays 1.7.9, and build
  numbers are unchanged.

## When the App Store does not answer (16 November 2026)

On a real iPhone, TestFlight 1.8.0 (2021) showed two problems:

- the spinner in "Unlock everything" never stopped;
- Start free week showed "Can't reach the store right now…" and the child could not get into the app.

The four In-App Purchases were not yet complete in App Store Connect, so StoreKit returned no products although the
internet worked. The button's spinner depended only on "no price yet", so it never ended. The free-week purchase then
failed with "product not found", and the welcome stayed up. The products are being completed on the store side, and
the app no longer depends on them to let the child in:

- **Waiting has an end.** `MinikCommerceController` gives the product request and the purchase check 12 s each
  (`MinikStoreDeadline`; StoreKit's own request can wait much longer). After that, or after an empty answer, the
  status is `.failed`. The window then shows the button without a price, dimmed and disabled, with the retry
  message. Try again and the 15 s retry fill in the price once the App Store answers. The Parent Area's Unlock
  everything button is disabled the same way while there is no product.
- **Start free week always lets the child in.** After the grown-up check:
  - If the products did not load, the app asks once more (12 s at most).
  - If the App Store has the free product, the app takes it as before, and the week starts at the App Store's date.
  - If the App Store does not have it, is unreachable, the purchase fails, or it waits for approval (Ask to Buy),
    the week starts on the device from now.
  - Only the grown-up cancelling the App Store sheet keeps the welcome up.
  - A later App Store date can only move the start earlier, so this never gives a second week.
- **Buying full access still needs the App Store.** Restore stays available.

## 29 November 2026: the full-access product ID, and the App Store's own answer on screen

**The real reason Unlock everything never loaded.** App Store Connect has the full-access purchases as
`minik_plus_full_acces` and `minik_english_full_acces` (no final "s"); the apps asked for `..._full_access`, so the
App Store answered without them in every TestFlight build. A product ID can never be changed, so `project.yml` now
uses the App Store Connect spelling. (Android's Play product keeps `minik_plus_full_access`; it is another store.)

**The App Store's own answer goes to the log, not the screen.** What the App Store itself said
(`MinikCommerceController.storeProblemDetail`: its error with domain and code, a timeout, or "no product "<id>"
(received: ...)") is written to the device log (Console, subsystem com.appsbybros.minik, category "store"). Since
25 December 2026 it is no longer shown under the message: no product IDs or error codes in the player's UI (app-qa
21); the message itself names the cause in words (offline, the App Store not answering, nothing to sell yet,
purchases turned off; app-qa 18).

## Bug report of 22 November 2026: button text and the store message

**Button text sat low (iPhone and iPad).** Fredoka's line box has more room above the letters than below
(ascender 974, descender 236 per 1000), and Hebrew letters and words without capitals have no ink near the top. So
SwiftUI centred the line box, not the letters, and labels like "המשך" sat about 3 pt low. The window's buttons now
use `MinikInkCenteredText` (`Sources/MinikPrettyDesign.swift`): it measures the label's glyph bounds with Core
Text and moves the label so the letters are in the middle. This is how Android's `PrettyButton` already does it.

**"Can't reach the store" on an iPad that was online.** The window showed that text for every store failure. On
TestFlight the App Store answers without products that are not yet ready in App Store Connect, so an online iPad
was told to check its internet. `MinikCommerceController.storeProblem` now keeps the reason of the latest failure,
and the window says:

| Reason | Message |
|---|---|
| `.offline` (no network path, `NWPathMonitor`) | Can't reach the store right now. Check the internet and try again. |
| `.notAnswering` (online; timeout or an App Store error) | The App Store isn't answering right now. Please try again in a little while. |
| `.productUnavailable` (the App Store answered without Unlock everything) | Unlock everything isn't available in the App Store right now. Please try again later. |
| `.purchasesNotAllowed` (a purchase failed and `AppStore.canMakePayments` is false) | Purchases are turned off on this device. A parent can allow them in Settings > Screen Time. |

All four are in both String Catalogs, in every language of the two apps. If TestFlight shows "isn't available in
the App Store", complete `minik_plus_full_acces` in App Store Connect (texts, price, review screenshot), so that
it is at least "Ready to Submit".

`ios-run-check.yml` installs a fresh app on an iPhone and an iPad Simulator, launches it in the chosen languages
(default `en he`), checks that it is still running after the wait, and keeps screenshots. A fresh Minik Plus shows
the welcome window.

## The window once a day during the free week (16 November 2026)

Owner's rule, the same on Android:

| State | The window |
|---|---|
| Full access owned (also the earlier Remove Ads, or its flag cached on the device) | Never |
| Free week not started | Always up at launch; it cannot be closed. Start free week, Unlock everything, Restore Purchases (each after the grown-up check). |
| Free week running | Opens by itself the first time the app becomes active on each calendar day of the device: "N days left in your free week", Unlock everything (after the grown-up check), Continue and the close button. Opening the app again that day shows nothing. The "N days left" chip opens it any time, after the grown-up check. |
| Free week over, nothing bought | The wall, always up |

- **The decision is pure** (`MinikPlusDailyWindowPolicy` in `Sources/MinikPlusAccess.swift`). The day is the device's
  local date, from the device calendar and time zone (`Calendar.autoupdatingCurrent`). The record keeps the day
  the window was last up (`MinikPlusAccessRecord.windowShownDay`; records from earlier builds load with none).
- **"Becomes active"** means launch (RootView's `.task`) and every return to the foreground (`scenePhase == .active`).
  Both call `evaluateAccessOnBecomingActive()`. The checks before an activity opens never open the daily window.
- **Any day the window was up counts as that day's window**: the welcome before the week, or the window itself. So
  on the day the week starts there is no second window.
- **A clock set to another day counts as another day.** The window opens once more, but the week never gets longer.

## Parent Area: one grown-up check per visit (15 November 2026)

As promised in the App Review reply for Minik Plus, the grown-up check (`ParentalGateView`) comes before the Parent
Area opens. This applies in every app that shows `ParentAreaView`: Minik Plus, Minik Plus English and Minik Math Plus,
all through `MinikActivityHubView`.

- One passed check covers the whole visit. Purchases, Restore, the outside links, the leaderboard switches, and
  rate/share/feedback inside the Parent Area no longer ask again.
- Its own pages (Progress, Records, Learning progress) return into the same visit (`ParentAreaVisit`). Leaving the
  Parent Area ends the visit, and the next visit asks again.
- Purchases reachable from outside the Parent Area keep their own check:
  - the welcome screen, the wall and the free-week chip;
  - the Remove Ads reminder;
  - Minik Math's parents page, Minik Bounce's parents sheet, and Minik Ping Pong's purchase sheet.
- `Scripts/audit-parent-release-source.ps1` checks all of this.

## App Store Connect setup (owner)

For each app, create two In-App Purchases (Monetization > In-App Purchases):

| App | Product ID | Type | Price | Display name |
|---|---|---|---|---|
| Minik Plus | `minik_plus_full_acces` | Non-Consumable | the chosen one-time price | e.g. "Full access" / "גישה מלאה" |
| Minik Plus | `minik_plus_free_week` | Non-Consumable | **Free** (price tier 0) | **"7-day Trial"** (Guideline 3.1.1) |
| Minik Plus English | `minik_english_full_acces` | Non-Consumable | the chosen one-time price | e.g. "Full access" |
| Minik Plus English | `minik_english_free_week` | Non-Consumable | **Free** (price tier 0) | **"7-day Trial"** |

1. Give each product a localized display name and description. In the description of the free one, say that the
   app is locked after the 7 days until full access is bought. Each product also needs a review screenshot (the
   welcome screen).
2. Leave Family Sharing off on the two free-week products.
3. Attach all four products to version **1.8.0** of their app ("In-App Purchases and Subscriptions" on the version
   page). First-time IAPs can only be reviewed together with an app version.
4. **Remove the old Remove Ads IAP (`remove_ads_minik`, `remove_ads_minik_english`) from the pending submission.**
   Do not delete it: owners keep full access through it, and Restore still finds it if you later take it off sale.
5. App Privacy: remove the data types declared for Google AdMob (third-party advertising, device and usage data
   collected by the ad SDK). The leaderboard's User ID and Gameplay Content for App Functionality stay.
6. Review notes: "No ads. A grown-up check (an addition problem) protects every purchase. On first launch, Start free
   week takes the free '7-day Trial' product; after 7 days the app is locked until 'Unlock everything' is bought.
   Restore Purchases recovers both."
7. The AdMob apps for Minik Plus and Minik Plus English are no longer used by iOS 1.8.0.

The repository has no app-level StoreKit configuration file (only the commerce package's test fixture), so Xcode
runs use the sandbox. A local `.storekit` file with the four products above can be added to the MinikPlus scheme if
wanted.

## What to test in TestFlight (sandbox)

Use a sandbox Apple Account. To start again, delete the app and clear the account's purchase history (Settings >
App Store > Sandbox Account > Manage).

1. **Fresh install:** the welcome screen covers the app; nothing behind it can be tapped.
   - It shows the price in "Unlock everything – {price}" and the terms text with the price.
   - Each button and each link asks the grown-up question first; Cancel returns to the welcome screen.
2. **Start free week:** the App Store sheet shows the free "7-day Trial".
   - Afterwards the welcome screen closes, the intro shows "7 days left in your free week", and the Parent Area >
     Menu > Purchases page shows the same line with Unlock everything.
3. **Chip:** tap it, pass the grown-up check, and the buy screen opens with Continue and a close button; close it.
   - **Once a day:** leave the app and come back the same day: no window. The next day (or set the device date one
     day ahead), the first return to the app opens the window with the days left; Continue closes it.
4. **End of the week:** set the device date 8 days ahead (Settings > General > Date & Time).
   - Return to the app: the wall "Your free week is over" appears, and no activity opens.
   - Setting the date back does not reopen the app (by design).
5. **Buy:** Unlock everything → purchase → "Thank you! Everything is unlocked." The wall closes and stays closed after
   relaunch, offline too (airplane mode).
6. **Reinstall / second device, same sandbox account:**
   - The free week keeps its first date (no new week).
   - A bought full access returns at launch or with Restore Purchases.
7. **Grandfathering:** a sandbox account that bought `remove_ads_minik` (or `remove_ads_minik_english`) with the
   earlier version never sees the welcome or the wall after updating.
8. **Offline at first launch:** the welcome shows "Unlock everything" without a price, dimmed, and "Can't reach the
   store right now…" with Try again. The spinner stops within about 12 s. Back online, the price appears by itself
   within about 15 s.
   - Start free week while offline (or before the products are ready in App Store Connect) still lets the child in,
     and the intro shows "7 days left in your free week".
9. **No ads anywhere:** no interstitial after activities, no Remove Ads button or reminder, no tracking prompt.
10. **Languages:** switch the interface language in the Parent Area (Hebrew, Arabic, Russian…). The welcome, the
    wall, the chip and the Parent Area texts follow it, and Hebrew and Arabic are right-to-left.
11. **Parent Area:** the grown-up question comes before it opens. Inside, Restore, Unlock, the links and the
    leaderboard switch work without a second question. Closing the Parent Area and opening it again asks again.
12. **The other apps are unchanged:** Minik Math Plus, Minik Math and Minik Ping Pong still show their ads and Remove
    Ads, and keep version 1.7.9.
