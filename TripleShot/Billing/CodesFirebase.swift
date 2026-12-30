import Foundation
#if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
#endif

// Port of billing/CodesFirebase.kt (Android cc31da2).
//
// The options of the access-code server (Firestore of the Firebase project easycallandanswer, as Minik). On Android
// they are three build fields; here they are the GoogleService-Info.plist Firebase gives when the iOS app
// com.appsbybros.minik.swish is registered in easycallandanswer. Its one place is project.yml, target MinikTripleShot,
// setting TRIPLE_SHOT_CODES_FIREBASE_PLIST_PATH (empty until the owner adds the file): the build copies it into the
// app as CodesGoogleService-Info.plist (TripleShotStoreConfig.CODES_FIREBASE_PLIST_RESOURCE). While it is missing,
// "I have a code" says codes are not available yet.
//
// A second FirebaseApp, named [APP_NAME], for the access codes only. The game's own Firebase (the named app
// "tripleshot" of the project minikswish, AFirebaseApp: anonymous sign-in and the Realtime Database of online play,
// from Config/Firebase/MinikTripleShot/GoogleService-Info.plist) is never touched: the codes app has its own anonymous
// sign-in and its own Firestore.
//
// Not ported: Android's Play Integrity App Check on the codes app. If easycallandanswer enforces App Check, the game
// also needs App Attest (an entitlement, the App ID capability and a registration in easycallandanswer's App Check).

/** Every option is there: the code check can run. Otherwise "I have a code" says codes are not available yet. */
struct CodesFirebaseConfig: Equatable {
    let appId: String
    let apiKey: String
    let projectId: String

    var isComplete: Bool { return !appId.kotlinIsBlank && !apiKey.kotlinIsBlank && !projectId.kotlinIsBlank }

    static let empty = CodesFirebaseConfig(appId: "", apiKey: "", projectId: "")

    /**
     * The options of a GoogleService-Info.plist (its keys GOOGLE_APP_ID, API_KEY, PROJECT_ID, BUNDLE_ID). Only
     * easycallandanswer's registration of this very app counts: another project (the game's own minikswish) or another
     * app's registration (its API key is restricted to that app) is not the code server.
     */
    static func fromPlist(_ values: [String: Any]?, bundleId: String) -> CodesFirebaseConfig {
        guard let values = values else { return empty }
        func text(_ key: String) -> String { return ((values[key] as? String) ?? "").ktrim() }
        let project = text("PROJECT_ID")
        if project != TripleShotStoreConfig.CODES_FIREBASE_PROJECT_ID || text("BUNDLE_ID") != bundleId {
            return CodesFirebaseConfig(appId: "", apiKey: "", projectId: project)
        }
        return CodesFirebaseConfig(appId: text("GOOGLE_APP_ID"), apiKey: text("API_KEY"), projectId: project)
    }

    /** The plist the build copied into the app, if any. */
    static func fromBundle(_ bundle: Bundle = .main) -> CodesFirebaseConfig {
        guard let path = CodesFirebase.plistPath(bundle) else { return empty }
        return fromPlist(NSDictionary(contentsOfFile: path) as? [String: Any], bundleId: bundle.bundleIdentifier ?? "")
    }
}

enum CodesFirebase {
    static let APP_NAME = "codes"
    private static let TAG = "CodesFirebase"

    /** Tests may replace it; the app reads the bundle. */
    static var config: CodesFirebaseConfig = CodesFirebaseConfig.fromBundle()

    /** The code check can run: the options are there and the game offers codes (TripleShotStoreConfig). */
    static var isConfigured: Bool { return TripleShotStoreConfig.OFFERS_ACCESS_CODES && config.isComplete }

    /**
     * easycallandanswer's options are in the app, whether or not the game offers codes: on iOS (no codes of its own,
     * App Review 3.1.1) the server still keeps the sales agents' records (TripleShot/Agents/AgentReferrals.swift).
     */
    static var hasServerOptions: Bool { return config.isComplete }

    static func plistPath(_ bundle: Bundle = .main) -> String? {
        return bundle.path(forResource: TripleShotStoreConfig.CODES_FIREBASE_PLIST_RESOURCE, ofType: "plist")
    }

    #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
    /** The codes app, created on first use; nil while codes are off or its options are missing. */
    static func app() -> FirebaseApp? {
        guard isConfigured else { return nil }
        return serverApp()
    }

    /** The agents' Firestore (easycallandanswer): the same named app, also while the game offers no codes. */
    static func agentsFirestore() -> Firestore? { return serverApp().map { Firestore.firestore(app: $0) } }

    /** The named app "codes" of easycallandanswer; nil while its options are missing (or Firebase would refuse them). */
    private static func serverApp() -> FirebaseApp? {
        guard hasServerOptions else { return nil }
        if let existing = FirebaseApp.app(name: APP_NAME) { return existing }
        guard let path = plistPath(), let options = FirebaseOptions(contentsOfFile: path) else {
            ALog.w(TAG, "The codes Firebase options could not be read")
            return nil
        }
        // FirebaseApp.configure raises (an Objective-C exception) on a malformed GOOGLE_APP_ID or an empty API key.
        guard let apiKey = options.apiKey, !apiKey.isEmpty, AFirebaseApp.isValidGoogleAppID(options.googleAppID) else {
            ALog.w(TAG, "The codes Firebase options have no valid API_KEY / GOOGLE_APP_ID")
            return nil
        }
        FirebaseApp.configure(name: APP_NAME, options: options)
        return FirebaseApp.app(name: APP_NAME)
    }

    static func auth() -> Auth? { return app().map { Auth.auth(app: $0) } }

    static func firestore() -> Firestore? { return app().map { Firestore.firestore(app: $0) } }
    #endif
}
