import Foundation

// Port of ui/OnlineProblemText.kt (Android 8720cf8, new in f18906f, `offline` / `noAnswer` from 3c4608f), statement by
// statement. Kotlin `internal object OnlineProblemText` -> an enum with static members; every function has the
// labelled form (the Kotlin parameter names) and the positional form the screens call. `Log.w(tag, msg, error)` is
// ALog.w (written in DEBUG builds only on iOS). `context.getString` is AContext's.
//
// The error and its causes (Kotlin `generateSequence(error) { it.cause }.take(8)`, each as
// `javaClass.simpleName to message`): AndroidKit's Throwables are AFirebaseException subclasses, which carry Android's
// Java class name (`javaClassName`; its simple name is the part after the last dot), Android's message (`message`) and
// the next link (`cause`). A foreign error in that chain is described the way a Throwable of its own would be: an
// NSError (the iOS Firebase SDK's own errors, kept as causes) by its domain and localizedDescription, with
// NSUnderlyingErrorKey as its cause; any other Swift error by its type name and its LocalizedError description.
//
// `isOnline` is the check of My progress (TripleShotProgressFragment.isOnline) on AndroidKit's AConnectivityManager
// (`getSystemService(ConnectivityManager::class.java)` always exists there, so Kotlin's `?: return true` never applies).

/**
 * The player's message for a failed online action ([OnlineProblem]): short, in the screen's language, never
 * Firebase's own text. The technical message is written to the log (tag TRIPLE_ONLINE) for the team.
 */
enum OnlineProblemText {
    static func message(context: AContext, error: Error, action: String) -> String {
        ALog.w("TRIPLE_ONLINE", "\(action) failed", error)
        let causes = causeChain(error)
        return text(context, OnlineProblem.kind(online: isOnline(context), causes: causes))
    }

    static func message(_ context: AContext, _ error: Error, _ action: String) -> String {
        return message(context: context, error: error, action: action)
    }

    /** The message when the phone is offline, before trying an online action; null when it is online. */
    static func offline(context: AContext) -> String? {
        return OnlineProblem.beforeTrying(online: isOnline(context)).map { text(context, $0) }
    }

    static func offline(_ context: AContext) -> String? {
        return offline(context: context)
    }

    /** The message when an online action got no answer within [OnlineProblem.ANSWER_TIMEOUT_MS]. */
    static func noAnswer(context: AContext, action: String) -> String {
        ALog.w("TRIPLE_ONLINE", "\(action) got no answer")
        return text(context, OnlineProblem.noAnswer(online: isOnline(context)))
    }

    static func noAnswer(_ context: AContext, _ action: String) -> String {
        return noAnswer(context: context, action: action)
    }

    private static func text(_ context: AContext, _ kind: OnlineProblem.Kind) -> String {
        let id: AStringRes
        switch kind {
        case OnlineProblem.Kind.OFFLINE: id = R.string.minik_swish_online_offline
        case OnlineProblem.Kind.ROOM_UNAVAILABLE: id = R.string.minik_swish_online_room_unavailable
        case OnlineProblem.Kind.SERVER_NOT_ANSWERING: id = R.string.minik_swish_online_server_not_answering
        case OnlineProblem.Kind.SOMETHING_WENT_WRONG: id = R.string.minik_swish_online_something_wrong
        }
        return context.getString(id)
    }

    /** True when the phone has a network that reaches the internet (as My progress checks it). */
    private static func isOnline(_ context: AContext) -> Bool {
        let connectivity = AConnectivityManager.shared
        guard let network = connectivity.activeNetwork else { return false }
        guard let capabilities = connectivity.getNetworkCapabilities(network) else { return false }
        return capabilities.hasCapability(ANetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    /**
     * Kotlin `generateSequence(error) { it.cause }.take(8).map { it.javaClass.simpleName to it.message }.toList()`
     * (see the file header for the iOS errors). Internal for the tests.
     */
    static func causeChain(_ error: Error) -> [(first: String, second: String?)] {
        var chain: [(first: String, second: String?)] = []
        var current: Error? = error
        while let link = current, chain.count < 8 {
            if let exception = link as? AFirebaseException {
                chain.append((first: javaSimpleName(exception.javaClassName), second: exception.message))
                current = exception.cause
            } else if type(of: link) is NSError.Type {
                let nsError = link as NSError
                chain.append((first: nsError.domain, second: nsError.localizedDescription))
                current = nsError.userInfo[NSUnderlyingErrorKey] as? Error
            } else {
                chain.append((first: String(describing: type(of: link)), second: (link as? LocalizedError)?.errorDescription))
                current = nil
            }
        }
        return chain
    }

    /// `Class.getSimpleName()` of a Java class name: the part after the last dot.
    private static func javaSimpleName(_ javaClassName: String) -> String {
        return javaClassName.components(separatedBy: ".").last ?? javaClassName
    }
}
