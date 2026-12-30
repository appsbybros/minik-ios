import CryptoKit
import Foundation
import Network
import Security

// The device parts of the stored entitlements (Android billing/PlayEntitlements.kt: KeystoreSigner and prefs()).
//
// - KeychainEntitlementSigner: Android signs with an HMAC key kept in the Android Keystore; here an HMAC-SHA256 key of
//   32 random bytes kept in the Keychain (this device only, readable after the first unlock). Editing the preferences
//   alone grants nothing; without the key nothing is granted.
// - PrefsEntitlementPrefs: the SharedPreferences file of each store (AndroidKit: UserDefaults "<file>.<key>").
// - NoAdsNetwork: whether the device is offline (NWPathMonitor), for StoreQueryPolicy.

final class KeychainEntitlementSigner: EntitlementSigner {
    static let shared = KeychainEntitlementSigner()

    private let service = "com.appsbybros.minik.swish.no-ads"
    private let account = "entitlement-hmac-v1"
    private var cached: SymmetricKey?

    func sign(_ data: String) -> String? {
        guard let key = key() else { return nil }
        let code = HMAC<SHA256>.authenticationCode(for: Data(data.utf8), using: key)
        return Data(code).base64EncodedString()
    }

    private func key() -> SymmetricKey? {
        if let cached = cached { return cached }
        if let stored = read() {
            let key = SymmetricKey(data: stored)
            cached = key
            return key
        }
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { return nil }
        let data = Data(bytes)
        let attributes: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        let status = SecItemAdd(attributes as CFDictionary, nil)
        if status == errSecDuplicateItem, let stored = read() {
            let key = SymmetricKey(data: stored)
            cached = key
            return key
        }
        guard status == errSecSuccess else { return nil }
        let key = SymmetricKey(data: data)
        cached = key
        return key
    }

    private func read() -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data, data.count == 32 else {
            return nil
        }
        return data
    }
}

/** One entitlement preferences file (Android `PlayEntitlements.prefs(context, name)`, commit() writes at once). */
final class PrefsEntitlementPrefs: EntitlementPrefs {
    private let prefs: ASharedPreferences

    init(_ name: String) {
        prefs = getSharedPreferences(name, MODE_PRIVATE)
    }

    func get(_ key: String) -> String? {
        return prefs.getString(key, nil)
    }

    @discardableResult
    func commit(_ values: [String: String?]) -> Bool {
        let editor = prefs.edit()
        for (key, value) in values { editor.putString(key, value) }
        return editor.commit()
    }
}

/** Whether the device has a network path (NWPathMonitor); online until the first answer. */
enum NoAdsNetwork {
    private static let monitor = NWPathMonitor()
    private static var started = false
    private static var online = true

    static func start() {
        if started { return }
        started = true
        monitor.pathUpdateHandler = { path in
            let reachable = path.status == .satisfied
            DispatchQueue.main.async { online = reachable }
        }
        monitor.start(queue: DispatchQueue(label: "com.appsbybros.minik.swish.network"))
    }

    static var isOffline: Bool { return !online }
}
