import Foundation

// Port of model/OnlineProblem.kt (Android 8720cf8, new in f18906f, the offline check and timeout from 3c4608f),
// statement by statement. Kotlin `object OnlineProblem` -> an enum with static members (`const val` -> `static let`,
// Kotlin `Long` is Int64); `enum class Kind` -> a `String, KotlinEnum` enum. Kotlin's `List<Pair<String, String?>>`
// is an array of `(first: String, second: String?)` tuples. `trim()` is AndroidKit `ktrim()` (Kotlin's whitespace),
// `lowercase()` (Locale.ROOT) is `lowercased()`, `in` on a String is `contains`. Every function has the labelled form
// (the Kotlin parameter names) and the positional form.

/**
 * What players are told when an online action fails: joining or starting a room, the live setup, the leaderboard
 * (owner, 2026-12-02: players must never see Firebase's technical English message or the word "Firebase"). The
 * screen shows a short message for the [Kind]; the technical message goes to the log only.
 *
 * Plain Kotlin, so the iOS port can copy it.
 */
enum OnlineProblem {
    enum Kind: String, KotlinEnum {
        /** The phone has no internet connection. */
        case OFFLINE

        /** The room code is wrong, or the room is full or already playing. */
        case ROOM_UNAVAILABLE

        /** Online, but the server could not be reached or did not answer in time. */
        case SERVER_NOT_ANSWERING

        /** Anything else. */
        case SOMETHING_WENT_WRONG
    }

    /** The room checks of TripleShotFirebaseRepository.joinRoom fail with these messages. */
    static let ROOM_NOT_FOUND = "Room not found"
    static let ROOM_FULL = "Room is full"
    static let ROOM_STARTED = "Room already started"

    private static let ROOM_MESSAGES: Set<String> = [ROOM_NOT_FOUND, ROOM_FULL, ROOM_STARTED]

    /** How long an online action may wait for its answer before the player is told (Firebase itself keeps waiting). */
    static let ANSWER_TIMEOUT_MS: Int64 = 15_000

    /**
     * Before an online action: [Kind.OFFLINE] when the phone has no internet connection, else null. Firebase does not
     * fail offline; it waits for the connection, so without this check the player saw nothing at all.
     */
    static func beforeTrying(online: Bool) -> Kind? {
        return online ? nil : Kind.OFFLINE
    }

    static func beforeTrying(_ online: Bool) -> Kind? {
        return beforeTrying(online: online)
    }

    /** No answer within [ANSWER_TIMEOUT_MS]: the connection when offline, else the server. */
    static func noAnswer(online: Bool) -> Kind {
        return online ? Kind.SERVER_NOT_ANSWERING : Kind.OFFLINE
    }

    static func noAnswer(_ online: Bool) -> Kind {
        return noAnswer(online: online)
    }

    /** Signs, in an error's class name or message, that the server was not reached or did not answer in time. */
    private static let NOT_ANSWERING = [
        "timeout", "timed out", "network", "unavailable", "unreachable", "offline", "disconnected",
        "unable to resolve host", "failed to connect", "connection",
    ]

    /**
     * The kind of problem. [online]: the phone has a network that reaches the internet. [causes]: the error and its
     * causes, each as its class's simple name and its message.
     */
    static func kind(online: Bool, causes: [(first: String, second: String?)]) -> Kind {
        // A room check answered by the server: the code, not the connection, is the problem.
        if causes.contains(where: { cause in
            guard let message = cause.second else { return false }
            return ROOM_MESSAGES.contains(message.ktrim())
        }) {
            return Kind.ROOM_UNAVAILABLE
        }
        if !online { return Kind.OFFLINE }
        let notAnswering = causes.contains { cause in
            let text = "\(cause.first) \(cause.second ?? "")".lowercased()
            return NOT_ANSWERING.contains { text.contains($0) }
        }
        return notAnswering ? Kind.SERVER_NOT_ANSWERING : Kind.SOMETHING_WENT_WRONG
    }

    static func kind(_ online: Bool, _ causes: [(first: String, second: String?)]) -> Kind {
        return kind(online: online, causes: causes)
    }
}
