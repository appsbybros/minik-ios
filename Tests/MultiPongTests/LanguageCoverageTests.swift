import XCTest
@testable import MinikMultiPingPong

// Android localization/LanguageCoverageTest.kt (MinikCrossPong 0a88c47, the v36 language round 4792d6a).
// Name map: Kotlin `AppText` -> `MPText`, `ControlChoice.ORDER` -> `MPControlChoice.order`.
// The four tests that read the app's sources (everyEnglishAndHebrewTextAlsoHasSpanishArabicHindiAndDutch,
// noTranslationHelperBypassesTheCatalog, noHebrewEnglishChoiceBypassesTheCatalog, noTextIsReadThroughAContextWithoutTheAppLanguage,
// with theScannerReadsKotlinStrings) run as static checks of the Swift sources in Scripts/audit-multi-pong.py
// (`check_screens_v36`): a unit test on the simulator cannot read the MultiPong sources. The audit's scan pairs Swift literals
// the same way (`"en", "he"` and `he ? "…" : "…"`), skips `FamilyMessages.text` (the shared family catalog) and checks each
// English text with the same lookup as `MPText.covers`; the iOS bypass patterns are a `-> String { hebrew ? he : en }` helper
// and NSLocalizedString / String(localized:) (texts that follow the device's languages, not the app language).

/// Every player-visible text the app writes in English and Hebrew also exists in Spanish, Arabic, Hindi and Dutch.
final class LanguageCoverageTests: XCTestCase {
    override func tearDown() {
        MPText.configure("en")
        super.tearDown()
    }

    // Kotlin: theCoverageCheckFollowsTheLookup
    func testTheCoverageCheckFollowsTheLookup() {
        for lang in ["es", "ar", "hi", "nl"] {
            MPText.configure(lang)
            for english in ["Tap another court to serve", "Room code: ", "Table 3", "4 players · Skills out of 10", " and "] {
                XCTAssertTrue(MPText.covers(english), english)
                XCTAssertNotEqual(english, MPText.t(english, "-", false), "\(lang) \(english)")
            }
        }
        XCTAssertFalse(MPText.covers("A text that is in no catalog"))
        // iOS: the iOS-only rows (owner decision 2026-11-10) count too, before an Android template that would fill English words.
        MPText.configure("es")
        XCTAssertTrue(MPText.covers("Fit all players"))
        XCTAssertEqual("Ver a todos los jugadores", MPText.t("Fit all players", "כל השחקנים במסך", false))
    }

    // Kotlin: controlLevelNamesDifferInEveryLanguage
    /// The four level names are different words in every language (Arabic and Hindi used one word for Beginner and Starter).
    func testControlLevelNamesDifferInEveryLanguage() {
        for lang in ["en", "he", "es", "ar", "hi", "nl"] {
            MPText.configure(lang)
            let names = MPControlChoice.order.map { MPControlChoice.title($0, hebrew: lang == "he") }
            XCTAssertEqual(4, Set(names).count, "\(lang) \(names)")
        }
    }

    /// iOS: the texts the v36 screens round added to the menus, dialogs and the match screen (Android 4c4a339, 84008a8, 0b03418,
    /// 21237ac, 4792d6a) show in every language. "Menu" is also "Menu" in Dutch.
    func testTheRoundsNewScreenTextsAreTranslated() {
        let texts = ["Close the game", "Close this game for everyone?", "Stay", "The host closed the game.",
                     "The other players will see that you closed the game.", "Change", "Opponents", "Tap an opponent’s side to serve", "Menu",
                     "Play again", "Ball assistance could not be shared. The match uses normal speed until it connects.",
                     "Connection interrupted. Reopen this match to resume.", "This match needs the same app version on both phones.",
                     "This match needs the same app version on every phone.",
                     "Move into reach, then tap or swipe when the ball comes close to aim. Starter gives you a longer return window.",
                     "You", "Control difficulty", "Your teammates celebrate together"]
        for lang in ["es", "ar", "hi", "nl"] {
            MPText.configure(lang)
            for english in texts {
                XCTAssertTrue(MPText.covers(english), "\(lang) \(english)")
                if !(lang == "nl" && english == "Menu") {
                    XCTAssertNotEqual(english, MPText.t(english, "-", false), "\(lang) \(english)")
                }
            }
            // PongOrientationHint: a six-language issue row (Hebrew included).
            XCTAssertNotEqual("You can also play in landscape.", MPText.issue("You can also play in landscape."), lang)
        }
    }
}
