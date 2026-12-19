import Foundation

// When the bridges speak (Letter, Number and Shape Bridge). Android catchgame/GameSpeech.kt (4d0a9ca), which
// the Catch games, the bridges, the picture games and the Toy Store share; the bridges keep their own copy
// here under bridge names, so this folder does not depend on the Catch games' port.

/// Which instructions were already said in full (Android InstructionMemory). `sayFull` is true for the first
/// bridge after entering the game and whenever the task changes (another level; in the Number and Shape
/// Bridge also another number of missing bricks). The speaker button always says the instruction, without
/// asking this.
struct LetterBridgeInstructionMemory {
    private var last: [String: String] = [:]

    /// True when `task` (for example "level 2") is new on `channel`; it is then remembered.
    mutating func sayFull(_ task: String, channel: String = "") -> Bool {
        let previous = last.updateValue(task, forKey: channel)
        return previous != task
    }

    /// After a break, the next bridge says it all again.
    mutating func forget() {
        last.removeAll()
    }
}

/// Goes on (`then`) once (Android AfterSpeech): when `spoken()` reports that the words just queued were said,
/// but not before `minDelay` from the start (so a short word still leaves the usual pause), or after
/// `maxDelay` if the voice never reports it (no voice, a cut). `schedule` runs a block after a delay on the
/// main actor; `now` is the clock in seconds.
@MainActor
final class LetterBridgeAfterSpeech {
    private let schedule: @MainActor (TimeInterval, @escaping @MainActor () -> Void) -> Void
    private let now: () -> TimeInterval
    private let minDelay: TimeInterval
    private let gap: TimeInterval
    private let then: @MainActor () -> Void
    private let start: TimeInterval
    private var done = false

    init(
        minDelay: TimeInterval,
        maxDelay: TimeInterval,
        gap: TimeInterval = 0,
        now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
        schedule: @escaping @MainActor (TimeInterval, @escaping @MainActor () -> Void) -> Void,
        then: @escaping @MainActor () -> Void
    ) {
        self.schedule = schedule
        self.now = now
        self.minDelay = minDelay
        self.gap = gap
        self.then = then
        start = now()
        schedule(max(minDelay, maxDelay)) { [weak self] in self?.go() }
    }

    /// The words were said.
    func spoken() {
        let left = max(minDelay - (now() - start), gap)
        if left > 0 {
            schedule(left) { [weak self] in self?.go() }
        } else {
            go()
        }
    }

    /// Stops waiting: `then` will not run (the screen closed, or something else moved on).
    func cancel() {
        done = true
    }

    private func go() {
        guard !done else { return }
        done = true
        then()
    }
}
