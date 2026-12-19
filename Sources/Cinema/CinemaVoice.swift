import AVFoundation
import Foundation

// The Cinema's voice (Android TextToSpeechManager as CinemaFragment uses it: addToQueueAndSpeak with its done
// callback, addToQueueAndSpeakWithWords with the words it reaches). Hebrew is said from the recorded Hila clip of the
// whole text (tools/hebrew-speech, its Cinema section) when the app has it, otherwise by the device's voice; every
// other language by the device's voice. The game needs to know when a text ends (the film waits for a long sentence)
// and, for a sentence that goes on after a comma, when the voice reaches the part after the comma (that part starts
// its own scene): the device's voice says which word it is at; in a recorded clip the pause the comma makes is found
// in the sound itself (CinemaVoiceTiming).

/// Where the parts of a text said in one breath start in its recording.
enum CinemaVoiceTiming {
    /// The loudness is measured in windows of 10 ms.
    static let windowSeconds = 0.01
    /// A window at or below this level (dB of full scale) is quiet.
    static let quietDb = -32.0
    /// A pause between two parts is at least this many quiet windows (80 ms).
    static let minPauseWindows = 8

    /// The times (seconds from the clip's start) at which parts 1, 2, ... of a text start, from the clip's loudness
    /// `levels` (dB per window) and each part's length in characters: the end of each of the longest pauses inside the
    /// speech (the comma's), in order; without enough pauses, a place proportional to the parts' lengths.
    static func partStarts(levels: [Double], partLengths: [Int]) -> [Double] {
        let need = partLengths.count - 1
        guard need > 0 else { return [] }
        let loud = levels.indices.filter { levels[$0] > quietDb }
        let first = loud.first ?? 0
        let last = loud.last ?? max(0, levels.count - 1)
        var runs: [(start: Int, end: Int)] = []
        var runStart: Int?
        if first < last {
            for i in first...last {
                if levels[i] <= quietDb {
                    if runStart == nil { runStart = i }
                } else if let start = runStart {
                    if i - start >= minPauseWindows { runs.append((start, i)) }
                    runStart = nil
                }
            }
        }
        if runs.count >= need {
            let longest = runs.enumerated()
                .sorted { ($0.element.end - $0.element.start, -$0.offset) > ($1.element.end - $1.element.start, -$1.offset) }
                .prefix(need)
                .map(\.element)
                .sorted { $0.start < $1.start }
            return longest.map { Double($0.end) * windowSeconds }
        }
        // Proportional to the characters before each part, over the time the voice speaks.
        let total = max(1, partLengths.reduce(0, +))
        let begin = Double(first) * windowSeconds
        let span = Double(max(last + 1 - first, 1)) * windowSeconds
        var before = 0
        return partLengths.dropLast().map { length in
            before += length
            return begin + span * Double(before) / Double(total)
        }
    }

    /// The loudness of `url`'s sound in 10 ms windows (dB of full scale), or nil when it cannot be read.
    static func levels(_ url: URL) -> [Double]? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let format = file.processingFormat
        let frames = AVAudioFrameCount(file.length)
        guard frames > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              (try? file.read(into: buffer)) != nil, let channels = buffer.floatChannelData else { return nil }
        let samples = channels[0]
        let count = Int(buffer.frameLength)
        let window = max(1, Int(format.sampleRate * windowSeconds))
        var out: [Double] = []
        out.reserveCapacity(count / window + 1)
        var start = 0
        while start < count {
            let end = min(count, start + window)
            var sum = 0.0
            for i in start..<end { sum += Double(samples[i]) * Double(samples[i]) }
            let rms = (sum / Double(end - start)).squareRoot()
            out.append(rms > 0 ? 20 * log10(rms) : -120)
            start = end
        }
        return out
    }
}

@MainActor
final class CinemaVoice: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?
    private var utterance: AVSpeechUtterance?
    /// The text being said: its parts' start offsets (UTF-16, in the spoken text), what to call.
    private var partOffsets: [Int] = []
    private var reachedParts = 0
    private var onReach: ((Int) -> Void)?
    private var onDone: (() -> Void)?
    private var reachTasks: [Task<Void, Never>] = []
    private var partTimes: [URL: [Double]] = [:]

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// The language tag the film's texts are said in: "he-IL" or "en-US".
    static func contentTag(_ language: String) -> String { language == "he" ? "he-IL" : "en-US" }

    /// True when the device can say `languageTag` (Android TextToSpeechManager.isTtsReady with that language): a
    /// voice of the language, or for Hebrew the recorded clips.
    static func canSay(_ languageTag: String) -> Bool {
        let code = MinikSpeechVoice.languageCode(languageTag) ?? languageTag
        if code == "he", Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: HebrewRecordedSpeech.folder) != nil {
            return true
        }
        return MinikSpeechVoice.voice(for: languageTag) != nil || MinikSpeechVoice.voice(for: code) != nil
    }

    /// The recorded clip of the whole of `text` (Hebrew only), never one put together from words.
    static func wholeClip(_ text: String, languageTag: String) -> URL? {
        // clipURLs tries the whole text first; one clip is the whole text's (or a one-word text's word).
        guard let urls = HebrewRecordedSpeech.clipURLs(for: text, languageTag: languageTag), urls.count == 1 else { return nil }
        return urls[0]
    }

    /// Says `parts` as one text (joined with a space, Android's `spoken`), in `languageTag`. `reached(k)` is called
    /// when the voice reaches part k (k >= 1); `done` when it has said everything (not when it is stopped).
    func say(_ parts: [String], languageTag: String, reached: @escaping (Int) -> Void = { _ in }, done: @escaping () -> Void = {}) {
        stop()
        let parts = parts.filter { !$0.isEmpty }
        guard !parts.isEmpty else { return }
        onReach = reached
        onDone = done
        reachedParts = 0
        let text = parts.joined(separator: " ")
        let code = MinikSpeechVoice.languageCode(languageTag) ?? languageTag
        if code == "he", let clip = Self.wholeClip(text, languageTag: languageTag), let player = try? AVAudioPlayer(contentsOf: clip) {
            player.delegate = self
            self.player = player
            if player.play() {
                if parts.count > 1 { scheduleParts(clip, parts: parts) }
                return
            }
            self.player = nil
        }
        // The device's voice: Hebrew with the app's spoken spellings, each part on its own (so where each starts in the
        // spoken text is known).
        let spokenParts = code == "he" ? parts.map(HebrewSpeechPronunciation.spokenText) : parts
        var offsets: [Int] = []
        var at = 0
        for part in spokenParts {
            offsets.append(at)
            at += part.utf16.count + 1
        }
        partOffsets = offsets
        let utterance = AVSpeechUtterance(string: spokenParts.joined(separator: " "))
        utterance.voice = MinikSpeechVoice.voice(for: languageTag) ?? MinikSpeechVoice.voice(for: code)
        self.utterance = utterance
        synthesizer.speak(utterance)
    }

    func stop() {
        reachTasks.forEach { $0.cancel() }
        reachTasks.removeAll()
        onReach = nil
        onDone = nil
        partOffsets = []
        if let player {
            player.delegate = nil
            player.stop()
            self.player = nil
        }
        if utterance != nil {
            utterance = nil
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    private func scheduleParts(_ clip: URL, parts: [String]) {
        let times: [Double]
        if let known = partTimes[clip] {
            times = known
        } else {
            let levels = CinemaVoiceTiming.levels(clip) ?? []
            times = CinemaVoiceTiming.partStarts(levels: levels, partLengths: parts.map(\.count))
            partTimes[clip] = times
        }
        for (i, time) in times.enumerated() {
            let part = i + 1
            let task = Task { [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(max(0, time) * 1_000_000_000))
                guard !Task.isCancelled, let self else { return }
                self.reach(upTo: part)
            }
            reachTasks.append(task)
        }
    }

    private func reach(upTo part: Int) {
        while reachedParts < part {
            reachedParts += 1
            onReach?(reachedParts)
        }
    }

    private func finished() {
        let done = onDone
        reachTasks.forEach { $0.cancel() }
        reachTasks.removeAll()
        onReach = nil
        onDone = nil
        player = nil
        utterance = nil
        done?()
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        let at = characterRange.location
        Task { @MainActor [weak self] in
            guard let self, let current = self.utterance, ObjectIdentifier(current) == id else { return }
            var part = self.reachedParts
            while part + 1 < self.partOffsets.count, at >= self.partOffsets[part + 1] { part += 1 }
            self.reach(upTo: part)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard let self, let current = self.utterance, ObjectIdentifier(current) == id else { return }
            self.finished()
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let id = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let current = self.player, ObjectIdentifier(current) == id else { return }
            self.finished()
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        let id = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let current = self.player, ObjectIdentifier(current) == id else { return }
            self.finished()
        }
    }
}
