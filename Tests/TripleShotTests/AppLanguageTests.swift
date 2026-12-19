import XCTest
import UIKit
@testable import MinikTripleShot

// Port of the Android unit test model/AppLanguageTest.kt (Android 01d5c69, new in b472e60): the same cases and tags.
// `eachTextFolderNamesItsLanguage` reads the marker app_text_language from the synced string tables (values/ ->
// strings/he.json, values-en/ -> strings/en.json) instead of the XML files.
//
// AppLanguageContextTests (iOS): ui/AppLanguageContext on AndroidKit. The device's languages are the configuration's
// locales (AConfiguration.current, as the other screen tests set them); every test puts back the configuration, the
// context locale, the default locale and AResources.localeOverride.

/** Owner, 2026-12-10: the texts' language, not the device's, decides the screen's direction. */
final class AppLanguageTests: XCTestCase {
    func testHebrewByEitherCodeAndWithARegion() {
        XCTAssertEqual("he", AppLanguage.code("he"))
        XCTAssertEqual("he", AppLanguage.code("iw"))
        XCTAssertEqual("he", AppLanguage.code("he-IL"))
        XCTAssertEqual("he", AppLanguage.code("iw_IL"))
        XCTAssertEqual("en", AppLanguage.code("en-US"))
        XCTAssertTrue(AppLanguage.isRtl("he"))
        XCTAssertTrue(AppLanguage.isRtl("iw"))
        XCTAssertFalse(AppLanguage.isRtl("en"))
    }

    func testSameLanguageKeepsTheScreenAsItIs() {
        // Hebrew device, or Hebrew chosen for the app: Hebrew texts.
        XCTAssertFalse(AppLanguage.needsChange("he", ["he-IL"]))
        XCTAssertFalse(AppLanguage.needsChange("he", ["iw-IL", "en-US"]))
        // English device, or English chosen for the app while the device is in Hebrew: English texts.
        XCTAssertFalse(AppLanguage.needsChange("en", ["en-US"]))
        XCTAssertFalse(AppLanguage.needsChange("en", ["en-GB", "he-IL"]))
    }

    func testAnotherDeviceLanguageTakesTheTexts() {
        // A French or Russian device shows the default (Hebrew) texts: the screen becomes Hebrew, right to left.
        XCTAssertTrue(AppLanguage.needsChange("he", ["fr-FR"]))
        XCTAssertTrue(AppLanguage.needsChange("he", ["ru-RU", "en-US"]))
        XCTAssertEqual("he", AppLanguage.screenTag("he", ["ru-RU"]))
        XCTAssertTrue(AppLanguage.needsChange("he", []))
        // The debug QA language: English texts on a Hebrew device become an English screen.
        XCTAssertTrue(AppLanguage.needsChange("en", ["he-IL"]))
        XCTAssertEqual("en", AppLanguage.screenTag("en", ["he-IL"]))
    }

    func testTheTextsRegionIsKeptWhenTheScreenHasIt() {
        XCTAssertEqual("he-IL", AppLanguage.screenTag("he", ["ru-RU", "he-IL"]))
        XCTAssertEqual("en-GB", AppLanguage.screenTag("en", ["fr-FR", "en-GB"]))
        XCTAssertEqual("iw-IL", AppLanguage.screenTag("he", ["iw-IL"]))
    }

    /** The marker that tells the code which texts Android picked: Hebrew in the default texts, English in values-en. */
    func testEachTextFolderNamesItsLanguage() {
        XCTAssertEqual("he", AResources.hebrew.strings["app_text_language"])
        XCTAssertEqual("en", AResources.english.strings["app_text_language"])
        XCTAssertEqual("he", AResources.text(R.string.app_text_language, language: "he"))
        XCTAssertEqual("en", AResources.text(R.string.app_text_language, language: "en"))
    }

    func testTheLabelledFormsAreTheSameRule() {
        XCTAssertEqual(AppLanguage.code(tag: " iw_IL "), "he")
        XCTAssertTrue(AppLanguage.isRtl(textLanguage: "he-IL"))
        XCTAssertEqual(AppLanguage.screenTag(textLanguage: "he", screenTags: ["fr-FR", "he-IL"]), "he-IL")
        XCTAssertTrue(AppLanguage.needsChange(textLanguage: "he", screenTags: ["fr-FR"]))
    }
}

/// An activity that records whether its base context is attached before onCreate (Activity.attach's order).
private final class AttachOrderActivity: AActivity {
    var log: [String] = []

    override func attachBaseContext(_ newBase: AContext) {
        log.append(newBase === self ? "attachBaseContext(self)" : "attachBaseContext(other)")
        super.attachBaseContext(newBase)
    }

    override func onCreate(_ savedInstanceState: ABundle?) {
        log.append("onCreate")
        super.onCreate(savedInstanceState)
    }
}

final class AppLanguageContextTests: XCTestCase {
    private var savedConfiguration: AConfiguration!
    private var savedLocaleOverride: ALocale?
    private var savedDefault: ALocale?

    override func setUp() {
        super.setUp()
        savedConfiguration = AConfiguration.current
        savedLocaleOverride = AResources.localeOverride
        savedDefault = ALocale.defaultLocale
        AResources.localeOverride = nil
    }

    override func tearDown() {
        AConfiguration.setContextLocale(nil)
        AConfiguration.current = savedConfiguration
        AResources.localeOverride = savedLocaleOverride
        ALocale.defaultLocale = savedDefault
        super.tearDown()
    }

    /// The device's languages, in order: the configuration's locales, and the first of them as the default locale (as
    /// ALocale.getDefault() and the configuration both read Locale.preferredLanguages on a device).
    private func setDeviceLanguages(_ tags: [String]) {
        let base = AConfiguration.current
        AConfiguration.current = AConfiguration(
            orientation: base.orientation, screenWidthDp: base.screenWidthDp, screenHeightDp: base.screenHeightDp,
            smallestScreenWidthDp: base.smallestScreenWidthDp, densityDpi: base.densityDpi, fontScale: base.fontScale,
            uiMode: base.uiMode, locales: ALocaleList(tags.map { ALocale.forLanguageTag($0) }))
        ALocale.defaultLocale = ALocale.forLanguageTag(tags[0])
    }

    /// Android b472e60's bug, on iOS before the port: a French device got the default Hebrew texts laid out and formatted
    /// in French (left to right, "1,5"). After `wrap` the screen is Hebrew: right to left, Hebrew formats and default.
    func testAFrenchDeviceShowsTheHebrewTextsRightToLeft() {
        setDeviceLanguages(["fr-FR", "en-US"])
        XCTAssertEqual(AResources.getString(R.string.app_text_language), "he")
        XCTAssertEqual(AConfiguration.current.layoutDirection, AView.LAYOUT_DIRECTION_LTR)
        XCTAssertEqual(AResources.format("%.1f", [1.5]), "1,5")
        XCTAssertEqual(AFormat.format("%.1f", args: [1.5]), "1,5")

        let context = AppLanguageContext.wrap(base: AApplication.shared)
        XCTAssertTrue(context === AApplication.shared)
        XCTAssertEqual(AConfiguration.contextLocale?.toLanguageTag(), "he")
        XCTAssertEqual(AConfiguration.current.locales.toLanguageTags(), "he")
        XCTAssertEqual(AConfiguration.current.layoutDirection, AView.LAYOUT_DIRECTION_RTL)
        XCTAssertEqual(AConfiguration.current.screenLayout & AConfiguration.SCREENLAYOUT_LAYOUTDIR_MASK,
                       AConfiguration.SCREENLAYOUT_LAYOUTDIR_RTL)
        XCTAssertEqual(ALocale.getDefault().toLanguageTag(), "he")
        XCTAssertEqual(AResources.getString(R.string.app_text_language), "he")
        XCTAssertEqual(AResources.format("%.1f", [1.5]), "1.5")
        XCTAssertEqual(AFormat.format("%.1f", args: [1.5]), "1.5")

        // A rotation or a trait change builds a new configuration: it keeps the texts' language.
        let turned = AConfiguration.make(windowSize: CGSize(width: 852, height: 393), screenSize: CGSize(width: 393, height: 852),
                                         scale: 3, dark: false)
        XCTAssertEqual(turned.locales.toLanguageTags(), "he")
        XCTAssertEqual(turned.layoutDirection, AView.LAYOUT_DIRECTION_RTL)
    }

    /// A Hebrew device keeps its configuration and its default language.
    func testAHebrewDeviceKeepsItsScreen() {
        setDeviceLanguages(["he-IL", "en-US"])
        _ = AppLanguageContext.wrap(base: AApplication.shared)
        XCTAssertNil(AConfiguration.contextLocale)
        XCTAssertEqual(AConfiguration.current.locales.toLanguageTags(), "he-IL,en-US")
        XCTAssertEqual(AConfiguration.current.layoutDirection, AView.LAYOUT_DIRECTION_RTL)
        XCTAssertEqual(ALocale.getDefault().toLanguageTag(), "he-IL")
    }

    /// An English device (English texts) keeps its configuration, Hebrew as its second language included.
    func testAnEnglishDeviceKeepsItsScreen() {
        setDeviceLanguages(["en-GB", "he-IL"])
        XCTAssertEqual(AResources.getString(R.string.app_text_language), "en")
        _ = AppLanguageContext.wrap(base: AApplication.shared)
        XCTAssertNil(AConfiguration.contextLocale)
        XCTAssertEqual(AConfiguration.current.locales.toLanguageTags(), "en-GB,he-IL")
        XCTAssertEqual(AConfiguration.current.layoutDirection, AView.LAYOUT_DIRECTION_LTR)
        XCTAssertEqual(ALocale.getDefault().toLanguageTag(), "en-GB")
    }

    /// The texts' region is kept when the device lists that language after another one.
    func testARussianDeviceWithHebrewSecondKeepsTheHebrewRegion() {
        setDeviceLanguages(["ru-RU", "he-IL"])
        _ = AppLanguageContext.wrap(AApplication.shared)
        XCTAssertEqual(AConfiguration.current.locales.toLanguageTags(), "he-IL")
        XCTAssertEqual(ALocale.getDefault().toLanguageTag(), "he-IL")
    }

    /// Android puts the device's language back as the default after a turn; keepDefault gives it the screen's again.
    func testKeepDefaultPutsTheScreensLanguageBack() {
        setDeviceLanguages(["fr-FR"])
        _ = AppLanguageContext.wrap(base: AApplication.shared)
        ALocale.setDefault(ALocale("fr", "FR"))
        XCTAssertEqual(ALocale.getDefault().language, "fr")
        AppLanguageContext.keepDefault(context: AApplication.shared)
        XCTAssertEqual(ALocale.getDefault().toLanguageTag(), "he")
        // Same language: nothing changes (the region stays).
        ALocale.setDefault(ALocale("he", "IL"))
        AppLanguageContext.keepDefault(AApplication.shared)
        XCTAssertEqual(ALocale.getDefault().toLanguageTag(), "he-IL")
    }

    /// Both activities attach their base context through AppLanguageContext.wrap.
    func testTheActivitiesWrapTheirBaseContext() {
        setDeviceLanguages(["ru-RU"])
        let demo = TripleShotDemoActivity()
        demo.attachBaseContext(demo)
        XCTAssertEqual(AConfiguration.current.locales.toLanguageTags(), "he")
        XCTAssertEqual(ALocale.getDefault().language, "he")

        AConfiguration.setContextLocale(nil)
        setDeviceLanguages(["ru-RU"])
        XCTAssertEqual(ALocale.getDefault().language, "ru")
        let journey = BasketballJourneyActivity()
        journey.attachBaseContext(journey)
        XCTAssertEqual(AConfiguration.current.locales.toLanguageTags(), "he")
        XCTAssertEqual(ALocale.getDefault().language, "he")
    }

    /// Activity.attach: performCreate gives the activity its base context (itself on iOS) before onCreate, once.
    func testPerformCreateAttachesTheBaseContextBeforeOnCreate() {
        AndroidKitTestLoop.install(startNanos: 1_000_000_000_000)
        defer { AndroidKitTestLoop.uninstall() }
        let activity = AttachOrderActivity()
        activity.performCreate()
        activity.performCreate()
        defer { activity.performDestroy() }
        XCTAssertEqual(activity.log, ["attachBaseContext(self)", "onCreate"])
    }
}
