import AVFoundation
import UIKit

final class MinikAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        _ = FirebaseBootstrap.configureIfAvailable(for: .current)
        // Minik Plus: the sales agents' records still waiting from an earlier launch (Sources/Agents). Returns at once;
        // Firestore answers later or never, and nothing waits for it.
        MinikAgentReferrals.start()
        // Spoken words and game sounds are part of the lesson, so they play even
        // when the device is set to silent, as on Android, and mix with other audio.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        // Minik Plus and Minik Plus English: a tapped practice reminder opens the home screen, the weekly progress
        // message Learning Progress (the owner, 2026-12-23). Set here, before launching ends, so the tap that opens
        // the app is not lost. The other apps keep no delegate, as before.
        PracticeReminderNotificationDelegate.install(for: ProductConfiguration.configuration(for: .current))
        return true
    }

    #if MINIK_MATH_WEB
    /// Minik Math turns phones to landscape for Ping Pong, as Android does (MinikMathOrientation).
    @MainActor
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        MinikMathOrientation.supported
    }
    #elseif MINIK_MULTI_PING_PONG
    /// Multi Ping Pong (Android e7fb968 OrientationChoice): on iPhone the menus stay in portrait and a game screen follows the
    /// phone or the orientation chosen with its rotate button (MultiPong/MPGameChoices.swift); iPad allows every orientation.
    @MainActor
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        MPOrientationChoice.supported
    }
    #endif
}
