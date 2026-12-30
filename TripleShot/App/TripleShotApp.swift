import UIKit

// The Triple Shot app process (DESIGN 1 "App/", 4.5): Android's process start, AndroidManifest.xml and launcher.
//
// Android starts the process, then the MAIN/LAUNCHER activity TripleShotDemoActivity (portrait; configChanges
// orientation|screenSize|smallestScreenSize|screenLayout|keyboardHidden, so rotation never recreates it). Here the
// UIKit app delegate registers the manifest, and the window scene's delegate creates the window whose root view
// controller is the AActivityHost (the Android task), which creates and starts the launcher activity; the scene's
// foreground / active / inactive / background transitions drive the activity lifecycle (onRestart/onStart,
// onResume, onPause, onStop). The supported interface orientations are the top activity's requestedOrientation
// (AActivityHost.orientationMask, portrait at launch like the manifest).
//
// Android b0a04a9 (2951792) gives TripleShotDemoActivity `android:windowSoftInputMode="adjustResize"`. Under Android's
// edge-to-edge (targetSdk 36) that does not shrink the window: the keyboard arrives as the ime window inset, and the
// screens keep their own content above it (Home's menu: SafeBottom.menu; the league page: SafeBottom.keyboardBeyond),
// so a tapped field scrolls into sight (ScrollView.onSizeChanged / requestChildFocus). AndroidKit's activity window
// already works that way on iOS: AViewRoot neither pans nor resizes it and reports the keyboard's overlap of the
// window as the ime inset (AInsets.swift), so the entry needs no extra attribute here.
//
// Info.plist: the app runs with scenes when the target declares UIApplicationSceneManifest (the scene delegate class
// comes from application(_:configurationForConnecting:options:), so the manifest needs no UISceneConfigurations);
// without the key it falls back to an app-delegate window with the same lifecycle. Firebase (AFirebaseApp) and the
// audio session (AAudio) set themselves up on first use.

/// The application's AndroidManifest.xml: label, activities and their attributes.
enum TripleShotApp {
    /// android:label of the application: "@string/app_name" since Android 69f01a4 (a4b022c), "קולעים ולומדים" /
    /// "Shoot & Learn" by language. The home-screen name is the Info.plist's (the default resources, Hebrew) and
    /// TripleShot/he.lproj and TripleShot/en.lproj InfoPlist.strings.
    static var label: String { return getString(R.string.app_name) }

    /// android:configChanges of TripleShotDemoActivity and BasketballJourneyActivity.
    static let handledConfigChanges = AActivityInfo.CONFIG_ORIENTATION | AActivityInfo.CONFIG_SCREEN_SIZE
        | AActivityInfo.CONFIG_SMALLEST_SCREEN_SIZE | AActivityInfo.CONFIG_SCREEN_LAYOUT | AActivityInfo.CONFIG_KEYBOARD_HIDDEN

    /// Registers the manifest entries of the app's activities (by class name).
    static func registerManifest() {
        // <activity android:name=".TripleShotDemoActivity" android:screenOrientation="portrait"
        //  android:windowSoftInputMode="adjustResize" android:configChanges=...> (adjustResize: see the file comment)
        AActivity.manifest["TripleShotDemoActivity"] = AActivityManifestEntry(
            screenOrientation: AActivityInfo.SCREEN_ORIENTATION_PORTRAIT, configChanges: handledConfigChanges,
            label: nil)
        // <activity android:name=".ui.BasketballJourneyActivity" android:configChanges=...> (no screenOrientation)
        AActivity.manifest["BasketballJourneyActivity"] = AActivityManifestEntry(
            screenOrientation: AActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED, configChanges: handledConfigChanges,
            label: nil)
        // <activity android:name=".ui.CloudPracticeActivity" android:screenOrientation="portrait"> (unreachable in
        // release builds; listed for completeness)
        AActivity.manifest["CloudPracticeActivity"] = AActivityManifestEntry(
            screenOrientation: AActivityInfo.SCREEN_ORIENTATION_PORTRAIT, configChanges: 0, label: nil)
        // <activity android:name=".ui.NoAdsActivity" android:screenOrientation="portrait"
        //  android:windowSoftInputMode="adjustResize"> (Android cc31da2; adjustResize: see the file comment)
        AActivity.manifest["NoAdsActivity"] = AActivityManifestEntry(
            screenOrientation: AActivityInfo.SCREEN_ORIENTATION_PORTRAIT, configChanges: 0, label: nil)
    }

    /// Android `BasketballApp.onCreate` (cc31da2): the App Store and the access-code server are asked again at every
    /// launch (a purchase made on another device, a refund, a plan that ended, a code that was turned off), and the
    /// free game's ads (GameEndAds) start only for a player without no-ads access. iOS also listens to StoreKit's
    /// transaction updates from launch (Apple asks every app that sells to).
    static func onCreate() {
        NoAdsNetwork.start()
        NoAdsBilling.listenForTransactions()
        // The sales agent's records (docs/agents-referrals.md in the Android repo): what an earlier launch left waiting.
        AgentReferrals.start()
        GameEndAds.onColdStart()
        NoAdsAccess.addListener { hasNoAds in GameEndAds.onNoAdsAccessChanged(hasNoAds) }
        NoAdsAccess.refresh()
    }

    /// The MAIN / LAUNCHER activity.
    static func makeLauncherActivity() -> AActivity {
        TripleShotDemoActivity()
    }

    /// The target declares UIApplicationSceneManifest (scene-based lifecycle).
    static var usesScenes: Bool {
        Bundle.main.object(forInfoDictionaryKey: "UIApplicationSceneManifest") != nil
    }

    /// Creates the activity host in a window and shows it.
    static func start(in window: UIWindow) {
        AActivityHost.install(in: window, launcher: TripleShotApp.makeLauncherActivity)
        window.makeKeyAndVisible()
    }
}

/// The application delegate (Android's process): manifest, scene configuration and supported orientations.
@main
final class TripleShotAppDelegate: UIResponder, UIApplicationDelegate {
    /// The window when the target has no scene manifest.
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        TripleShotApp.registerManifest()
        TripleShotApp.onCreate()
        if !TripleShotApp.usesScenes {
            let window = UIWindow(frame: UIScreen.main.bounds)
            self.window = window
            TripleShotApp.start(in: window)
        }
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        configuration.delegateClass = TripleShotSceneDelegate.self
        return configuration
    }

    /// Activity.setRequestedOrientation: the top activity's mask.
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        AActivityHost.orientationMask
    }

    // Lifecycle without scenes (the scene delegate handles it otherwise).

    func applicationWillEnterForeground(_ application: UIApplication) {
        if !TripleShotApp.usesScenes {
            AActivityHost.shared?.sceneWillEnterForeground()
        }
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        if !TripleShotApp.usesScenes {
            AActivityHost.shared?.sceneDidBecomeActive()
        }
    }

    func applicationWillResignActive(_ application: UIApplication) {
        if !TripleShotApp.usesScenes {
            AActivityHost.shared?.sceneWillResignActive()
        }
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        if !TripleShotApp.usesScenes {
            AActivityHost.shared?.sceneDidEnterBackground()
        }
    }
}

/// The window scene delegate: the app window (the Android task) and the activity lifecycle of the scene.
final class TripleShotSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        self.window = window
        TripleShotApp.start(in: window)
    }

    /// The task goes to the foreground: onRestart + onStart of the top activity.
    func sceneWillEnterForeground(_ scene: UIScene) {
        AActivityHost.shared?.sceneWillEnterForeground()
    }

    /// onResume of the top activity.
    func sceneDidBecomeActive(_ scene: UIScene) {
        AActivityHost.shared?.sceneDidBecomeActive()
    }

    /// onPause of the top activity (also for the app switcher, notification centre or a system alert).
    func sceneWillResignActive(_ scene: UIScene) {
        AActivityHost.shared?.sceneWillResignActive()
    }

    /// onStop of the top activity.
    func sceneDidEnterBackground(_ scene: UIScene) {
        AActivityHost.shared?.sceneDidEnterBackground()
    }
}
