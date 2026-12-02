import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../model/OnlineProblemTest.kt (Android 8720cf8, new in f18906f, the
// offline cases from 3c4608f): the same cases and texts. Kotlin's `"Name" to "message"` pairs are
// `(first: String, second: String?)` tuples. The last tests are iOS-only: OnlineProblemText's cause chain on
// AndroidKit's Throwables (Kotlin reads `javaClass.simpleName` and `message` of each cause) and the repository's room
// checks, which fail with OnlineProblem's shared texts.

final class OnlineProblemTests: XCTestCase {
    private typealias Kind = OnlineProblem.Kind

    private func kind(_ online: Bool, _ causes: (first: String, second: String?)...) -> Kind {
        return OnlineProblem.kind(online: online, causes: causes)
    }

    func testWithoutInternetItIsTheConnectionWhateverFirebaseSays() {
        XCTAssertEqual(Kind.OFFLINE, kind(false, ("FirebaseNetworkException", "A network error (such as timeout, interrupted connection or unreachable host) has occurred.")))
        XCTAssertEqual(Kind.OFFLINE, kind(false, ("DatabaseException", "Client is offline")))
        XCTAssertEqual(Kind.OFFLINE, kind(false, ("IllegalStateException", nil)))
    }

    func testAWrongFullOrStartedRoomIsTheRoom() {
        for message in [OnlineProblem.ROOM_NOT_FOUND, OnlineProblem.ROOM_FULL, OnlineProblem.ROOM_STARTED] {
            XCTAssertEqual(Kind.ROOM_UNAVAILABLE, kind(true, ("IllegalStateException", message)), message)
            // The server answered the check, so even a flaky connection report does not hide it.
            XCTAssertEqual(Kind.ROOM_UNAVAILABLE, kind(false, ("IllegalArgumentException", message)), message)
        }
    }

    func testOnlineButNoAnswerIsTheServer() {
        XCTAssertEqual(Kind.SERVER_NOT_ANSWERING, kind(true, ("FirebaseNetworkException", "A network error has occurred.")))
        XCTAssertEqual(Kind.SERVER_NOT_ANSWERING, kind(true, ("DatabaseException", "Client is offline")))
        XCTAssertEqual(Kind.SERVER_NOT_ANSWERING, kind(true, ("DatabaseException", "Firebase Database error: The service is currently unavailable.")))
        XCTAssertEqual(Kind.SERVER_NOT_ANSWERING, kind(true, ("RuntimeException", "wrapper"), ("TimeoutException", nil)))
    }

    func testOfflineTheActionIsNotTriedAndNoAnswerMeansConnectionOrServer() {
        XCTAssertEqual(Kind.OFFLINE, OnlineProblem.beforeTrying(online: false))
        XCTAssertNil(OnlineProblem.beforeTrying(online: true))
        XCTAssertEqual(Kind.OFFLINE, OnlineProblem.noAnswer(online: false))
        XCTAssertEqual(Kind.SERVER_NOT_ANSWERING, OnlineProblem.noAnswer(online: true))
    }

    func testAnythingElseIsSomethingWentWrong() {
        XCTAssertEqual(Kind.SOMETHING_WENT_WRONG, kind(true, ("DatabaseException", "Firebase Database error: Permission denied")))
        XCTAssertEqual(Kind.SOMETHING_WENT_WRONG, kind(true, ("IllegalStateException", "Anonymous auth failed")))
        XCTAssertEqual(Kind.SOMETHING_WENT_WRONG, kind(true))
    }

    // MARK: - iOS: the cause chain OnlineProblemText reads, and the repository's room texts

    func testTheCauseChainIsEachThrowablesSimpleNameAndMessage() {
        let underlying = NSError(domain: "NSURLErrorDomain", code: -1001,
                                 userInfo: [NSLocalizedDescriptionKey: "The request timed out."])
        let wrapped = AFirebaseNetworkException("A network error has occurred.", cause: underlying)
        let chain = OnlineProblemText.causeChain(wrapped)
        XCTAssertEqual(chain.map { $0.first }, ["FirebaseNetworkException", "NSURLErrorDomain"])
        XCTAssertEqual(chain.map { $0.second }, ["A network error has occurred.", "The request timed out."])
        XCTAssertEqual(OnlineProblem.kind(online: true, causes: chain), Kind.SERVER_NOT_ANSWERING)

        let full = TripleShotFirebaseRepository.IllegalStateException(OnlineProblem.ROOM_FULL)
        let room = OnlineProblemText.causeChain(full)
        XCTAssertEqual(room.map { $0.first }, ["IllegalStateException"])
        XCTAssertEqual(room.map { $0.second }, ["Room is full"])
        XCTAssertEqual(OnlineProblem.kind(online: false, causes: room), Kind.ROOM_UNAVAILABLE)

        // AndroidKit's "not configured" failure has no message: online it is something that went wrong.
        let unconfigured = OnlineProblemText.causeChain(AFirebaseNotConfiguredException())
        XCTAssertEqual(unconfigured.map { $0.first }, ["FirebaseException"])
        XCTAssertEqual(OnlineProblem.kind(online: true, causes: unconfigured), Kind.SOMETHING_WENT_WRONG)
    }

    func testTheCauseChainStopsAfterEightThrowables() {
        var error: Error = TripleShotFirebaseRepository.IllegalStateException("0")
        for i in 1...12 {
            error = AFirebaseException("\(i)", cause: error)
        }
        XCTAssertEqual(OnlineProblemText.causeChain(error).count, 8)
    }

    func testTheRoomTextsAreAndroidsAndTheTimeoutIsFifteenSeconds() {
        XCTAssertEqual(OnlineProblem.ROOM_NOT_FOUND, "Room not found")
        XCTAssertEqual(OnlineProblem.ROOM_FULL, "Room is full")
        XCTAssertEqual(OnlineProblem.ROOM_STARTED, "Room already started")
        XCTAssertEqual(OnlineProblem.ANSWER_TIMEOUT_MS, 15_000)
        XCTAssertEqual(Kind.allCases.map { $0.rawValue },
                       ["OFFLINE", "ROOM_UNAVAILABLE", "SERVER_NOT_ANSWERING", "SOMETHING_WENT_WRONG"])
    }
}
