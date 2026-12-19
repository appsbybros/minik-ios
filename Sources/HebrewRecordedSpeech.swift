import AVFoundation
import Foundation

/// Minik Plus ships recorded clips of the Hebrew it says (words, letter names, praise and
/// instructions), all read by one neural voice, so Hebrew sounds the same on every device.
/// A clip is found by its text (`key`); a sentence with no clip of its own is put together
/// from clips of its words when every word has one (Math's "3 ועוד 4 שווה כמה"). Other Hebrew,
/// and every other language, is still read by the device voice. Minik Plus and Minik Math Plus
/// bundle them (Resources/HebrewSpeech, recorded by tools/hebrew-speech); the other apps
/// find none.
enum HebrewRecordedSpeech {
    static let folder = "HebrewSpeech"

    struct Manifest: Decodable {
        /// The recording voice ("Hila"), never shown in the app.
        let voice: String
        /// Clip file by `key`.
        let clips: [String: String]
    }

    /// The recorded clips that say `text` in `languageTag`, if it has them.
    static func clipURLs(for text: String, languageTag: String) -> [URL]? {
        guard MinikSpeechVoice.languageCode(languageTag) == "he",
              let manifest = bundledManifest,
              let files = clipFiles(for: text, in: manifest.clips) else {
            return nil
        }
        return bundledURLs(files)
    }

    /// The clips filed under `keys`, one clip each, in order: a sentence said from parts cut out of
    /// whole recordings, which the game names itself (the Toy Store's order list, "toystore list end
    /// ושלוש מכוניות"; tools/hebrew-speech toy_store_part_keys). Nil unless every key has its clip.
    static func clipURLs(forKeys keys: [String], languageTag: String) -> [URL]? {
        guard MinikSpeechVoice.languageCode(languageTag) == "he",
              let manifest = bundledManifest,
              let files = clipFiles(forKeys: keys, in: manifest.clips) else {
            return nil
        }
        return bundledURLs(files)
    }

    /// The clip of each key (each goes through `key`), or nil when one is missing or there are none.
    static func clipFiles(forKeys keys: [String], in manifest: [String: String]) -> [String]? {
        guard !keys.isEmpty else { return nil }
        var files: [String] = []
        for name in keys {
            guard let file = manifest[key(name)] else { return nil }
            files.append(file)
        }
        return files
    }

    private static func bundledURLs(_ files: [String]) -> [URL]? {
        let urls = files.compactMap { Bundle.main.url(forResource: $0, withExtension: nil, subdirectory: folder) }
        return urls.count == files.count ? urls : nil
    }

    /// One WAV sound made of the WAV clips `urls` (16-bit PCM of one format), so parts of one sentence
    /// play with no gap between them: two players, one after the other, leave tens of milliseconds of
    /// quiet, and an MP3 adds its encoder's own quiet at both ends. Nil if a clip is not such a WAV.
    static func joinedWAV(_ urls: [URL]) -> Data? {
        var format: [UInt8]?
        var samples: [UInt8] = []
        for url in urls {
            guard url.pathExtension.lowercased() == "wav",
                  let data = try? Data(contentsOf: url),
                  let chunks = wavChunks([UInt8](data)),
                  format == nil || format == chunks.format else {
                return nil
            }
            format = chunks.format
            samples += chunks.samples
        }
        guard let format else { return nil }
        func littleEndian(_ value: Int) -> [UInt8] {
            (0..<4).map { UInt8(truncatingIfNeeded: value >> (8 * $0)) }
        }
        var wav: [UInt8] = Array("RIFF".utf8)
        wav += littleEndian(4 + 8 + format.count + 8 + samples.count)
        wav += Array("WAVEfmt ".utf8)
        wav += littleEndian(format.count)
        wav += format
        wav += Array("data".utf8)
        wav += littleEndian(samples.count)
        wav += samples
        return Data(wav)
    }

    /// A WAV file's "fmt " chunk and the samples of its "data" chunk.
    static func wavChunks(_ bytes: [UInt8]) -> (format: [UInt8], samples: [UInt8])? {
        func name(_ at: Int) -> String { String(decoding: bytes[at..<at + 4], as: UTF8.self) }
        func size(_ at: Int) -> Int { (0..<4).reduce(0) { $0 | Int(bytes[at + $1]) << (8 * $1) } }
        guard bytes.count >= 12, name(0) == "RIFF", name(8) == "WAVE" else { return nil }
        var format: [UInt8]?
        var at = 12
        while at + 8 <= bytes.count {
            let body = at + 8
            let length = size(at + 4)
            guard body + length <= bytes.count else { return nil }
            if name(at) == "fmt " {
                format = Array(bytes[body..<body + length])
            } else if name(at) == "data", let format {
                return (format, Array(bytes[body..<body + length]))
            }
            at = body + length + length % 2
        }
        return nil
    }

    /// The text's own clip, or else clips for runs of its words, the longest run first
    /// ("3 ועוד 4 שווה כמה" from 3, ועוד, 4, שווה, כמה). Nil when a word has no clip, so a
    /// sentence is never said in two voices.
    static func clipFiles(for text: String, in manifest: [String: String]) -> [String]? {
        let whole = key(text)
        if let file = manifest[whole] { return [file] }
        let words = whole.split(separator: " ").map(String.init)
        guard words.count > 1 else { return nil }
        var files: [String] = []
        var start = 0
        while start < words.count {
            var end = words.count
            var found: String?
            while end > start, found == nil {
                found = manifest[words[start..<end].joined(separator: " ")]
                if found == nil { end -= 1 }
            }
            guard let file = found else { return nil }
            files.append(file)
            start = end
        }
        return files
    }

    /// The text a clip is filed under. Points (niqqud), punctuation, direction marks and letter
    /// case are dropped and spaces collapsed, so the pronunciation fix "בְּרֶצֶף" and "ברצף!" both
    /// find the clip recorded for "ברצף". A geresh stays: it changes the letter (ג'ירפה), and
    /// so does a point or comma inside a number ("2.5", "1,000").
    /// tools/hebrew-speech/hebrew_speech.py files the clips by the same rule.
    static func key(_ text: String) -> String {
        let input = Array(text.lowercased().precomposedStringWithCanonicalMapping.unicodeScalars)
        var scalars = String.UnicodeScalarView()
        var pendingSpace = false
        for (index, scalar) in input.enumerated() {
            if (0x0591...0x05C7).contains(scalar.value),
               scalar.properties.generalCategory == .nonspacingMark {
                continue
            }
            // String(localized:) wraps every value it fills in (a number, a toy) in the invisible
            // isolates U+2068 and U+2069, so "צריך \(count)" arrives with them around "שלוש מכוניות".
            // Direction marks are never said, so they are dropped and the sentence finds its clip.
            if bidiControls.contains(scalar) {
                continue
            }
            let insideNumber = (scalar == "." || scalar == ",") && !pendingSpace
                && scalars.last.map(isDigit) == true
                && index + 1 < input.count && isDigit(input[index + 1])
            if !insideNumber, scalar.properties.isWhitespace || separators.contains(scalar) {
                pendingSpace = !scalars.isEmpty
                continue
            }
            if pendingSpace {
                scalars.append(" ")
                pendingSpace = false
            }
            scalars.append(apostrophes.contains(scalar) ? "'" : scalar)
        }
        return String(scalars)
    }

    private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        (0x30...0x39).contains(scalar.value)
    }

    private static let separators = Set(".,!?…:;\"״“”„()[]-–—־/".unicodeScalars)
    private static let apostrophes = Set("׳‘’`´".unicodeScalars)
    /// LRM, RLM, ALM, the embeddings and overrides (U+202A to U+202E) and the isolates (U+2066 to U+2069).
    private static let bidiControls = Set("\u{200E}\u{200F}\u{061C}\u{202A}\u{202B}\u{202C}\u{202D}\u{202E}\u{2066}\u{2067}\u{2068}\u{2069}".unicodeScalars)

    private static let bundledManifest: Manifest? = {
        guard let url = Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: folder),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(Manifest.self, from: data)
    }()
}

/// What the speech players used AVSpeechSynthesizer for, with recorded Hebrew: utterances
/// are said one after another, each from its recorded clips when it has them (one after
/// another), otherwise by the device voice.
@MainActor
final class MinikSpeaker: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    /// Called once for each utterance that finishes or is cut off, as the synthesizer's
    /// didFinish and didCancel were.
    var onUtteranceEnd: (@MainActor (ObjectIdentifier) -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    /// `joined`: the clips as one sound (`HebrewRecordedSpeech.joinedWAV`), played instead of them.
    private var waiting: [(utterance: AVSpeechUtterance, clips: [URL], joined: Data?)] = []
    private var current: AVSpeechUtterance?
    private var clipPlayer: AVAudioPlayer?
    /// The current utterance's clips still to play after `clipPlayer`'s.
    private var nextClips: [URL] = []
    /// Stopped synthesizer utterances, kept until their didCancel arrives so a new
    /// utterance can never reuse their identity.
    private var stopping: [AVSpeechUtterance] = []

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ utterance: AVSpeechUtterance, languageTag: String) {
        let clips = HebrewRecordedSpeech.clipURLs(for: utterance.speechString, languageTag: languageTag) ?? []
        enqueue(utterance, clips: clips, joined: nil)
    }

    /// Says `utterance` from the clips filed under `clipKeys` (parts cut out of whole recordings,
    /// `HebrewRecordedSpeech.clipURLs(forKeys:languageTag:)`), or with the device voice when one is
    /// missing. WAV parts are joined into one sound first, so no gap opens inside the sentence.
    func speak(_ utterance: AVSpeechUtterance, languageTag: String, clipKeys: [String]) {
        let clips = HebrewRecordedSpeech.clipURLs(forKeys: clipKeys, languageTag: languageTag) ?? []
        enqueue(utterance, clips: clips, joined: clips.count > 1 ? HebrewRecordedSpeech.joinedWAV(clips) : nil)
    }

    private func enqueue(_ utterance: AVSpeechUtterance, clips: [URL], joined: Data?) {
        waiting.append((utterance, clips, joined))
        playNext()
    }

    func stopSpeaking() {
        waiting.removeAll()
        nextClips.removeAll()
        guard let utterance = current else { return }
        current = nil
        if let player = clipPlayer {
            player.stop()
            clipPlayer = nil
            onUtteranceEnd?(ObjectIdentifier(utterance))
        } else {
            // The synthesizer's didCancel reports it.
            stopping.append(utterance)
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    private func playNext() {
        guard current == nil, !waiting.isEmpty else { return }
        let next = waiting.removeFirst()
        current = next.utterance
        // A recorded utterance keeps its preUtteranceDelay, as the synthesizer does.
        let delay = next.utterance.preUtteranceDelay
        if let joined = next.joined,
           start(try? AVAudioPlayer(data: joined, fileTypeHint: AVFileType.wav.rawValue), rate: next.utterance.rate, after: delay) {
            nextClips = []
            return
        }
        if let first = next.clips.first, start(try? AVAudioPlayer(contentsOf: first), rate: next.utterance.rate, after: delay) {
            nextClips = Array(next.clips.dropFirst())
            return
        }
        synthesizer.speak(next.utterance)
    }

    private func play(_ clip: URL, rate: Float) -> Bool {
        start(try? AVAudioPlayer(contentsOf: clip), rate: rate, after: 0)
    }

    /// Starts `player` now, or `delay` seconds from now.
    private func start(_ player: AVAudioPlayer?, rate: Float, after delay: TimeInterval) -> Bool {
        guard let player else { return false }
        player.delegate = self
        player.enableRate = true
        player.rate = rate / AVSpeechUtteranceDefaultSpeechRate
        clipPlayer = player
        let started = delay > 0 ? player.play(atTime: player.deviceCurrentTime + delay) : player.play()
        if started { return true }
        clipPlayer = nil
        return false
    }

    private func ended(_ id: ObjectIdentifier) {
        if let current, ObjectIdentifier(current) == id {
            self.current = nil
            clipPlayer = nil
            nextClips.removeAll()
            onUtteranceEnd?(id)
            playNext()
        } else if let index = stopping.firstIndex(where: { ObjectIdentifier($0) == id }) {
            stopping.remove(at: index)
            onUtteranceEnd?(id)
        }
    }

    private func clipEnded(_ id: ObjectIdentifier) {
        guard let clipPlayer, ObjectIdentifier(clipPlayer) == id, let current else { return }
        // A clip that fails to play mid-sentence ends the sentence there.
        while !nextClips.isEmpty {
            if play(nextClips.removeFirst(), rate: current.rate) { return }
        }
        ended(ObjectIdentifier(current))
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.ended(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.ended(id) }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let id = ObjectIdentifier(player)
        Task { @MainActor [weak self] in self?.clipEnded(id) }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        let id = ObjectIdentifier(player)
        Task { @MainActor [weak self] in self?.clipEnded(id) }
    }
}
