import Foundation

/// Port of `TripleShotDemoActivity.kt` (Android 01d5c69), statement by statement (spec 18 §3.1, §4.1, §4.12).
///
/// The only launcher activity. Its manifest entry (portrait, `configChanges="orientation|screenSize|
/// smallestScreenSize|screenLayout|keyboardHidden"`, so rotation never recreates it) is registered by
/// `App/TripleShotApp.swift`, which also creates this class as the MAIN/LAUNCHER activity.
/// `AppCompatActivity(R.layout.activity_triple_shot_demo)` is `AActivity(contentLayoutId:)`: the default `onCreate`
/// inflates the layout (one FrameLayout `tripleShotDemoContainer`, match_parent), built in code by
/// `TripleShotDemoLayout` and registered with ALayoutInflater. `onCreate` then installs the two window-wide restylers
/// (`FamilySkyUi.watch`, `TripleShotControls.watch`, family first, like the Android listener order) on the decor view,
/// so every screen hosted here is re-skinned like on Android, and adds the navigator `TripleShotHostFragment`.
///
/// Android 2ba5512: `onCreate` first starts Firebase on a background thread (TripleShotFirebaseRepository.warmUp), so
/// the first answer of a match no longer freezes the screen; DEBUG builds log every finger down and up on the window
/// (TRIPLE_TAP, `dispatchTouchEvent`, ALog), as QaTapLog logs what the answers receive.
///
/// Android b472e60 (owner 2026-12-10, punctuation at the wrong end): `attachBaseContext` gives the screen its texts'
/// language whatever the device's (AppLanguageContext.wrap; AActivity.performCreate calls it before onCreate), and
/// `onConfigurationChanged` keeps Java's default language the texts' (AppLanguageContext.keepDefault).
///
/// Not ported (DESIGN 3, spec 18 §8.11): the debug-only `qaCapture` / `language` locale override of L17-23
/// (`BuildConfig.DEBUG && intent.getBooleanExtra("qaCapture", false)`, with its keepDefault call) and the debug-only
/// "qaQuestionIds" extra of L24-28 (TripleShotQuestionRepository.qaQuestionIds): the iOS app has no debug launch extras.
/// `savedInstanceState` is always null on iOS (an activity is never recreated), so the host fragment is always added.
final class TripleShotDemoActivity: AActivity {

    /// Registers the Swift builder of `R.layout.activity_triple_shot_demo` once (ALayoutInflater).
    private static let layoutRegistration: Void = {
        ALayoutInflater.register(R.layout.activity_triple_shot_demo) { _ in
            TripleShotDemoLayout.build()
        }
    }()

    /// Kotlin `TripleShotDemoActivity : AppCompatActivity(R.layout.activity_triple_shot_demo)` (also what the launcher,
    /// `TripleShotApp.makeLauncherActivity`, and `startActivity` instantiate).
    required convenience init() {
        _ = TripleShotDemoActivity.layoutRegistration
        self.init(contentLayoutId: R.layout.activity_triple_shot_demo)
    }

    /** The screen in its texts' language, whatever the device's (AppLanguageContext). */
    override func attachBaseContext(_ newBase: AContext) {
        super.attachBaseContext(AppLanguageContext.wrap(newBase))
    }

    override func onCreate(_ savedInstanceState: ABundle?) {
        TripleShotFirebaseRepository.warmUp()
        // L17-23 (debug-only qaCapture locale override) and L24-28 (debug-only qaQuestionIds): not ported.
        super.onCreate(savedInstanceState)
        // App Store captures only (TripleShotScreenshot; inert for normal launches): stage the capture's settings.
        TripleShotScreenshot.prepare(activity: self)
        FamilySkyUi.watch(root: window.decorView)
        TripleShotControls.watch(root: window.decorView)
        if savedInstanceState == nil {
            supportFragmentManager.beginTransaction()
                .replace(R.id.tripleShotDemoContainer, TripleShotHostFragment())
                .commit()
        }
        // App Store captures only: open the requested scene once Home is showing.
        TripleShotScreenshot.start(activity: self)
    }

    override func onResume() {
        super.onResume()
        // A monthly plan that ended (cancelled, payment failed, refunded) brings the ads back without a new launch
        // (Android cc31da2).
        NoAdsAccess.recheckPlanIfDue()
    }

    /** Debug builds: every finger down and up on the window (TRIPLE_TAP), to compare with what the answers received. */
    override func dispatchTouchEvent(_ ev: AMotionEvent) -> Bool {
        #if DEBUG
        if ev.actionMasked == AMotionEvent.ACTION_DOWN || ev.actionMasked == AMotionEvent.ACTION_UP {
            ALog.i("TRIPLE_TAP", "window touch=\(ev.actionMasked) x=\(ev.rawX.toInt()) y=\(ev.rawY.toInt())")
        }
        #endif
        return super.dispatchTouchEvent(ev)
    }

    override func onConfigurationChanged(_ newConfig: AConfiguration) {
        super.onConfigurationChanged(newConfig)
        AppLanguageContext.keepDefault(self)
        (supportFragmentManager.findFragmentById(R.id.tripleShotDemoContainer) as? TripleShotHostFragment)?
            .onDeviceConfigurationChanged(newConfig: newConfig)
    }
}

/// `res/layout/activity_triple_shot_demo.xml` built in code (same id, attributes and params as the XML).
enum TripleShotDemoLayout {
    static func build() -> AView {
        // <FrameLayout @+id/tripleShotDemoContainer match_parent x match_parent />
        let container = AFrameLayout()
        container.viewId = R.id.tripleShotDemoContainer
        container.layoutParams = AViewGroup.LayoutParams(
            AViewGroup.LayoutParams.MATCH_PARENT,
            AViewGroup.LayoutParams.MATCH_PARENT
        )
        return container
    }
}
