import Foundation

// Android cinema/CinemaRules.kt (0791f93, 93e089f; Android main f322517): the stages, putting the story in order,
// the mixes, the gold stars and the narration's timing. Plain Swift, unit tested (CinemaRulesTests.swift).

/// The screens of one visit to the cinema, in the order a child meets them.
enum CinemaStage: Hashable, Sendable {
    /// The posters: "Choose a film".
    case select
    /// The first viewing: the film and its narration, nothing else to do.
    case watch
    /// "Put the story in order": numbered places and the story pictures, the screen above with "Watch again".
    case order
    /// The feeling questions, one after the other (their feedback and the closing message on the screen too).
    case emotion
    /// Well done: Play again or Choose another film.
    case success
}

/// What happened to a story picture dropped on a place.
enum CinemaDropResult: Hashable, Sendable {
    /// Its own place: it stays there.
    case right
    /// Another picture's place: it goes back.
    case wrong
    /// The place already holds its right picture (or the picture is already placed): it goes back.
    case taken
}

/// The ordering activity: `count` numbered places, place i (0-based) for picture i (the film data lists the
/// pictures in the order of the events). A right picture stays; nothing else changes the places, so watching
/// again keeps them.
struct CinemaStoryOrder: Hashable, Sendable {
    let count: Int
    private var placed: [Bool]

    /// Nil for a count outside 3...5 (Android's require).
    init?(count: Int) {
        guard (CinemaFilms.minPictures...CinemaFilms.maxPictures).contains(count) else { return nil }
        self.count = count
        placed = Array(repeating: false, count: count)
    }

    mutating func drop(picture: Int, place: Int) -> CinemaDropResult {
        precondition((0..<count).contains(picture) && (0..<count).contains(place))
        if placed[place] || placed[picture] { return .taken }
        if picture != place { return .wrong }
        placed[place] = true
        return .right
    }

    func isPlaced(_ picture: Int) -> Bool { placed.indices.contains(picture) && placed[picture] }

    var placedCount: Int { placed.filter { $0 }.count }

    var isComplete: Bool { placed.allSatisfy { $0 } }

    /// The places still empty, in order (each waits for the picture with the same index).
    var emptyPlaces: [Int] { (0..<count).filter { !placed[$0] } }
}

enum CinemaRules {
    /// The story pictures' order on the tray (in reading order): a mix that never shows the story in order, with at
    /// most one picture right under (or above) its own place.
    static func trayOrder<R: RandomNumberGenerator>(_ count: Int, using random: inout R) -> [Int] {
        precondition((CinemaFilms.minPictures...CinemaFilms.maxPictures).contains(count))
        while true {
            let order = Array(0..<count).shuffled(using: &random)
            if isMixed(order) { return order }
        }
    }

    /// True when `order` (tray position -> picture) is not the story's order and keeps at most one picture in its own spot.
    static func isMixed(_ order: [Int]) -> Bool {
        order.enumerated().filter { $0.offset == $0.element }.count <= 1
    }

    /// A feeling question's answers in a new order: never one of the orders in `avoid` (the question before, when it
    /// has the same answers, and this question's order in the last game), as long as another order is left. The
    /// first of `avoid` counts most: two answers have only two orders.
    static func shuffledOptions<R: RandomNumberGenerator>(
        _ options: [CinemaEmotionOption],
        using random: inout R,
        avoid: [[String]] = []
    ) -> [CinemaEmotionOption] {
        if options.count < 2 { return options }
        let ids = options.map(\.emotion)
        let orders = (1...options.count).reduce(1, *)
        var avoided: [[String]] = []
        for order in avoid where order.count == ids.count && Set(order) == Set(ids) && !avoided.contains(order) {
            avoided.append(order)
        }
        avoided = Array(avoided.prefix(orders - 1))
        while true {
            let mixed = options.shuffled(using: &random)
            if !avoided.contains(mixed.map(\.emotion)) { return mixed }
        }
    }

    // MARK: Completed films, per child

    /// Saved as "birthday_gift,another_film": the films this child finished (ordered the story and answered every question).
    static func parseCompleted(_ saved: String?) -> Set<String> {
        Set((saved ?? "").split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty })
    }

    static func serializeCompleted(_ ids: Set<String>) -> String { ids.sorted().joined(separator: ",") }

    static func withCompleted(_ saved: String?, _ filmID: String) -> String {
        serializeCompleted(parseCompleted(saved).union([filmID]))
    }
}

/// The rules broken by a call made at the wrong moment (Android's check(): IllegalStateException).
struct CinemaStateError: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

/// One game with one film, from its first viewing to the success screen (the screen shows it; the rules are here):
/// the first viewing (`.watch`) ends in the ordering activity; Watch again never changes the places; the story in
/// order brings the first feeling question; each right answer the next question (after its feedback, when the
/// screen calls `nextQuestion`); the last one's right answer finishes the film (`.success`: saved as completed). A
/// wrong answer lets the child try again. Play again is a new session.
final class CinemaSession {
    let film: CinemaFilm
    private(set) var stage: CinemaStage = .watch
    private(set) var order: CinemaStoryOrder
    /// The pictures on the tray, by tray position (reading order).
    let tray: [Int]
    /// Each question's answers in this game's order: mixed for each question on its own, never as the question before
    /// (when it has the same answers) nor as the same question in the last game (`previousOrders`).
    let optionOrders: [[CinemaEmotionOption]]
    /// The question now asked (0-based).
    private(set) var questionIndex = 0
    /// The question now asked was answered right; its feedback is being told before the next one.
    private(set) var questionAnswered = false
    private(set) var viewings = 0
    private(set) var wrongDrops = 0
    private(set) var wrongAnswers = 0

    /// Nil when the film has not 3 to 5 pictures (a film with problems never reaches a session).
    init?<R: RandomNumberGenerator>(film: CinemaFilm, random: inout R, previousOrders: [[String]]? = nil) {
        guard let order = CinemaStoryOrder(count: film.pictureCount), !film.questions.isEmpty else { return nil }
        self.film = film
        self.order = order
        tray = CinemaRules.trayOrder(film.pictureCount, using: &random)
        var orders: [[CinemaEmotionOption]] = []
        for (i, question) in film.questions.enumerated() {
            var avoid: [[String]] = []
            if let last = orders.last { avoid.append(last.map(\.emotion)) }
            if let previous = previousOrders, previous.indices.contains(i) { avoid.append(previous[i]) }
            orders.append(CinemaRules.shuffledOptions(question.options, using: &random, avoid: avoid))
        }
        optionOrders = orders
    }

    var question: CinemaEmotionQuestion { film.questions[questionIndex] }
    /// The question's answers in this game's order.
    var options: [CinemaEmotionOption] { optionOrders[questionIndex] }
    var isLastQuestion: Bool { questionIndex == film.questions.count - 1 }

    /// Watch again is offered once the activity is there (never during the first viewing).
    var canWatchAgain: Bool { stage == .order || stage == .emotion }

    /// The film starts (the first time, or Watch again): nothing the child placed changes.
    func startViewing() {
        viewings += 1
    }

    /// The film and its narration are over: the first time, the ordering activity comes.
    func viewingFinished() {
        if stage == .watch { stage = .order }
    }

    func drop(picture: Int, place: Int) throws -> CinemaDropResult {
        guard stage == .order else { throw CinemaStateError(message: "pictures are placed in the ordering activity only") }
        let result = order.drop(picture: picture, place: place)
        if result == .wrong { wrongDrops += 1 }
        return result
    }

    /// After the last picture: the first question (the screen first lets the child see the finished story).
    func toQuestion() throws {
        guard stage == .order, order.isComplete else { throw CinemaStateError(message: "the question waits for the whole story") }
        stage = .emotion
    }

    /// True when `emotion` is the question's answer: then the next question waits for `nextQuestion`, and after the
    /// last question the film is finished (`.success`). A wrong answer lets the child try again.
    func answer(_ emotion: String) throws -> Bool {
        guard stage == .emotion, !questionAnswered else { throw CinemaStateError(message: "no question is waiting for an answer") }
        if emotion != question.answer {
            wrongAnswers += 1
            return false
        }
        if isLastQuestion { stage = .success } else { questionAnswered = true }
        return true
    }

    /// The next question, after the right answer to this one (and its feedback).
    func nextQuestion() throws {
        guard stage == .emotion, questionAnswered else { throw CinemaStateError(message: "the question was not answered yet") }
        questionIndex += 1
        questionAnswered = false
    }

    /// Ordered and every question answered: the film counts as completed.
    var isComplete: Bool { stage == .success }
}

/// When each narration sentence is said: sentence i starts at its moment of the film (`CinemaSentence.atMs`), but
/// never before the sentence before it has ended (plus `gapMs`), so two sentences never overlap and none is skipped.
/// The screen calls `due` as the film plays, `started` when it says a sentence and `finished` when the voice is done.
/// Times are milliseconds from the film's first frame.
///
/// A sentence that goes on after a comma (`joined`, "הוא הגיע לבית הספר עם אמא ואבא," + "נפרד מהם...") is said in
/// one breath with the part before it: said apart, the voice's own ending and starting left almost a second between
/// them (the owner: "the pause after the comma is too long"), and in one sentence the voice pauses at the comma as a
/// reader does. The screen says the whole `group` when it calls `started` for its first sentence, and calls
/// `reached` when the voice says a joined part's first word; the film waits for that at the part's moment, so the
/// part still starts its own scene.
final class CinemaNarrationTimeline {
    private let startsMs: [Int]
    private let joined: [Bool]
    private let gapMs: Int

    /// The next sentence not started yet (a joined part starts when the voice reaches it).
    private(set) var next = 0
    /// The first sentence of the group being said, or -1.
    private(set) var speaking = -1
    private var groupEnd = -1
    private var lastEndMs = Int.min / 2

    init(startsMs: [Int], joined: [Bool]? = nil, gapMs: Int = 250) {
        let joined = joined ?? startsMs.map { _ in false }
        precondition(joined.count == startsMs.count && joined.first != true)
        self.startsMs = startsMs
        self.joined = joined
        self.gapMs = gapMs
    }

    /// The sentences said in one breath with sentence `first`: it and every joined part after it.
    func group(_ first: Int) -> ClosedRange<Int> {
        var last = first
        while last + 1 < startsMs.count && joined[last + 1] { last += 1 }
        return first...last
    }

    /// The sentence to say now, or nil (one is being said, the next one's moment has not come, or all were said).
    func due(_ nowMs: Int) -> Int? {
        if speaking >= 0 || next >= startsMs.count { return nil }
        return nowMs >= startsMs[next] && nowMs >= lastEndMs + gapMs ? next : nil
    }

    func started(_ index: Int) {
        precondition(index == next && speaking < 0)
        speaking = index
        groupEnd = group(index).upperBound
        next += 1
    }

    /// The voice has reached joined part `index` of the group being said.
    func reached(_ index: Int) {
        precondition(speaking >= 0 && index == next && index <= groupEnd)
        next += 1
    }

    func finished(_ index: Int, nowMs: Int) {
        guard index == speaking else { return }
        speaking = -1
        // A part the voice never said it reached was still said, in the same breath.
        next = groupEnd + 1
        lastEndMs = nowMs
    }

    /// The child paused the film while a sentence was being said: the voice stopped, so that sentence (with the parts
    /// joined to it) is said again from its start when the film goes on (`due` gives it at once). Returns its index,
    /// or -1 when nothing was being said (Android NarrationTimeline.interrupt).
    @discardableResult
    func interrupt() -> Int {
        guard speaking >= 0 else { return -1 }
        let first = speaking
        speaking = -1
        groupEnd = -1
        next = first
        return first
    }

    /// Every sentence was said to its end.
    var isDone: Bool { next >= startsMs.count && speaking < 0 }

    /// The next sentence's moment has come while the one before is still being said: the film waits (paused on that
    /// picture) until the voice is free, or for a joined part until the voice reaches it, so every sentence starts at
    /// its own moment and none is said over another.
    func filmMustWait(_ nowMs: Int) -> Bool {
        speaking >= 0 && next < startsMs.count && nowMs >= startsMs[next]
    }

    /// The time the voice is given to say `text` before the narration goes on without it (no voice, or it failed).
    static func patienceMs(_ text: String) -> Int { min(2500 + 110 * text.utf16.count, 15000) }

    /// With no voice on the device, a sentence holds the story only this long (the film keeps its own pace).
    static let silentMs = 300
}
