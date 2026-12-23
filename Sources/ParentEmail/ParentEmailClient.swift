import Foundation

#if (MINIK_PLUS || MINIK_PLUS_ENGLISH) && canImport(FirebaseAppCheck) && canImport(FirebaseAuth) && canImport(FirebaseCore) && canImport(FirebaseFirestore)
import FirebaseAppCheck
import FirebaseCore
#endif

/// Android ParentEmailClient: sends the parent's sign-up (and the "seen" / "skipped" daily counts) to
/// the function minikParentSignup, with the app's Firebase App Check token (App Attest on iOS,
/// FirebaseRecordsIntegration.swift). Never blocks the screen: the request runs off the main actor
/// and only the sign-up's answer is awaited; a count that fails is simply dropped.
struct ParentEmailClient: Sendable {
    /// Tests and QA scenes only: answers in place of the network (the request body in, the outcome out).
    typealias FakeServer = @Sendable (String) async -> ParentEmailRules.Outcome

    private let fakeServer: FakeServer?

    init(fakeServer: FakeServer? = nil) {
        self.fakeServer = fakeServer
    }

    /// A client that never reaches the network: QA scenes and App Store screenshot captures.
    static let offline = ParentEmailClient(fakeServer: { _ in .sent })

    func send(_ json: String) async -> ParentEmailRules.Outcome {
        if let fakeServer {
            try? await Task.sleep(nanoseconds: 400_000_000)
            return await fakeServer(json)
        }
        if MinikNetworkStatus.shared.isOffline { return .offline }
        // Without a token the server answers "refused", which says to update the app.
        let token = await ParentEmailAppCheck.token()
        return await post(json, appCheckToken: token)
    }

    private func post(_ json: String, appCheckToken: String?) async -> ParentEmailRules.Outcome {
        guard let url = URL(string: ParentEmailRules.endpoint) else { return .server }
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalAndRemoteCacheData,
            timeoutInterval: ParentEmailRules.timeout
        )
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        if let appCheckToken {
            request.setValue(appCheckToken, forHTTPHeaderField: "X-Firebase-AppCheck")
        }
        request.httpBody = Data(json.utf8)
        do {
            let (data, response) = try await Self.session.data(for: request)
            guard let http = response as? HTTPURLResponse else { return .server }
            let text = String(decoding: data.prefix(4096), as: UTF8.self)
            return ParentEmailRules.outcomeFor(status: http.statusCode, body: String(text.prefix(500)))
        } catch let error as URLError {
            return ParentEmailRules.outcomeFor(urlErrorCode: error.code)
        } catch {
            return .server
        }
    }

    /// No cookies, no cache; 15 seconds without an answer is a server failure.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = ParentEmailRules.timeout
        configuration.timeoutIntervalForResource = ParentEmailRules.timeout * 2
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }()
}

/// The app's Firebase App Check token, or nil when Firebase is not set up in this build.
enum ParentEmailAppCheck {
    static func token() async -> String? {
        #if (MINIK_PLUS || MINIK_PLUS_ENGLISH) && canImport(FirebaseAppCheck) && canImport(FirebaseAuth) && canImport(FirebaseCore) && canImport(FirebaseFirestore)
        guard FirebaseApp.app() != nil else { return nil }
        return await withCheckedContinuation { (continuation: CheckedContinuation<String?, Never>) in
            AppCheck.appCheck().token(forcingRefresh: false) { token, _ in
                continuation.resume(returning: token?.token)
            }
        }
        #else
        return nil
        #endif
    }
}
