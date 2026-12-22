import AVFoundation
import Foundation

// What the Magic Lab says and plays. Android: TextToSpeechManager as MagicLabFragment uses it, EnVoicePlayer and
// EnClips (the English lab's phonics clips), EnHebrewVoice, and the fragment's SoundPool.
//
// Hebrew is said by Hila's recordings (HebrewRecordedSpeech) where they exist, otherwise by the device's Hebrew voice
// with Android's spellings (LabSpeech). The host's lines (instructions, lessons, unit ends) are in the app's language,
// in English where the device has no voice for it (Android getLocalOrFallbackString).

/// Content the child reads or hears: a Hebrew word, sentence or sound, or English content (EnSay: phonics clips and
/// words said by the English voice).
enum LabSay: Hashable, Sendable {
    case hebrew(String)
    case english(String)

    /// The longest wait for it (the voice may be missing): LabVoice.maxSpeechMs, and the English lab's
    /// 2600 + 95 per spoken letter (a clip counts as a short word).
    var maxSeconds: TimeInterval {
        switch self {
        case .hebrew(let text): return LabVoice.maxSpeechSeconds(text)
        case .english(let say): return (2600 + 95 * Double(EnSay.spokenLength(say))) / 1000
        }
    }
}

/// A line of the host (Minik), in the interface language and in English for a device without that voice.
struct LabHostLine: Hashable, Sendable {
    let text: String
    let english: String
}

/// One part of what is said, in order.
enum LabVoicePart {
    case utterance(text: String, languageTag: String, clipKeys: [String]?)
    case clip(URL)
}

/// The English lab's phonics clips (LanguageMedia/en_ph_<sound>.mp3): Azure en-US Jenny with an IPA phoneme, a stop
/// cut right after its release and a long sound held, so no vowel is added to a consonant. Android EnClips (with the
/// thirteen held sounds cut from real words and the true oo of 15f6dfd).
enum EnClips {
    static let sounds: [String] = [
        "b", "d", "g", "p", "t", "k", "j", "ch", "h", "w", "y", "f", "v", "s", "z", "sh", "th", "dh", "m", "n", "l", "r",
        "ng", "ks", "a", "e", "i", "o", "u", "ee", "ay", "oh", "oo", "uu", "ar", "or", "er",
    ]

    static func url(_ sound: String) -> URL? {
        guard sounds.contains(sound) else { return nil }
        return Bundle.main.url(forResource: "en_ph_\(sound)", withExtension: "mp3")
    }
}

/// The English Magic Lab's Hebrew lines as the Hebrew voice is given them (the screen keeps the plain text): this
/// lab's own phrases, then the Magic Lab's pointed verbs and words (LabSpeech.hebrewInstruction). Android
/// EnHebrewVoice, each phrase as the owner approved it (rounds 5 and 6, 2026-12-16).
enum EnHebrewVoice {
    private static let phrases: [(String, String)] = [
        // "mish-pa-CHOT", not the textbook "mish-pe-chot" before another word (the owner's choice).
        ("משפחות מילים", "מִשְׁפָּחוֹת מילים"),
        // The R sounds in Hebrew letters (one voice, no switch).
        ("ar, or, er", "אַר, אוֹר, אֶר"),
        // The letter R by its name, "ar".
        ("האות R ", "האות אַר "),
        // אות is feminine: "o-SA", not "o-SE".
        ("אות עושה", "אות עוֹשָׂה"),
        // "la-tnu-A" (to the vowel), not "li-tnu-A".
        ("הקשיבו לתנועה", "הקשיבו לַתְּנוּעָה"),
        // "shem" (a name), not "sham" (there).
        ("יש שם ויש", "יש שֵׁם ויש"),
        // "be-tslil" (with a sound).
        ("מתחילה בצליל.", "מתחילה בְּצליל."),
        // "be-cha-la-KIM" (in parts), not "ba-".
        ("קוראים בחלקים", "קוראים בְּחֲלָקִים"),
    ]

    /// "לאות הגדולה" is "la-ot" (to the letter), not "le-ot".
    private static let toTheLetter = try? NSRegularExpression(pattern: "(?<![\\u05D0-\\u05EA])לאות (?=ה)")

    static func say(_ text: String) -> String {
        let phrased = phrases.reduce(text) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
        let pointed = LabSpeech.hebrewInstruction(phrased)
        guard let regex = toTheLetter else { return pointed }
        let range = NSRange(pointed.startIndex ..< pointed.endIndex, in: pointed)
        return regex.stringByReplacingMatches(in: pointed, options: [], range: range, withTemplate: "לָאוֹת ")
    }
}

/// Says parts one after another (Android EnVoicePlayer, and TextToSpeechManager's queue): a new `play` or `stop`
/// cancels what is still to come and its "when done".
@MainActor
final class MagicLabVoice: NSObject, AVAudioPlayerDelegate {
    private let speaker = MinikSpeaker()
    private var token = 0
    private var queue: [LabVoicePart] = []
    private var onDone: (() -> Void)?
    private var waitingUtterance: ObjectIdentifier?
    private var player: AVAudioPlayer?

    override init() {
        super.init()
        speaker.onUtteranceEnd = { [weak self] id in self?.utteranceEnded(id) }
    }

    func stop() {
        token += 1
        queue.removeAll()
        onDone = nil
        waitingUtterance = nil
        player?.stop()
        player = nil
        speaker.stopSpeaking()
    }

    /// Plays `parts` in order; `onDone` once the last has ended (never after a stop).
    func play(_ parts: [LabVoicePart], onDone: (() -> Void)?) {
        stop()
        queue = parts
        self.onDone = onDone
        step(token)
    }

    private func step(_ mine: Int) {
        guard mine == token else { return }
        guard !queue.isEmpty else {
            let done = onDone
            onDone = nil
            done?()
            return
        }
        let part = queue.removeFirst()
        switch part {
        case let .utterance(text, languageTag, clipKeys):
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = MinikSpeechVoice.voice(for: languageTag)
                ?? MinikSpeechVoice.languageCode(languageTag).flatMap { MinikSpeechVoice.voice(for: $0) }
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate
            waitingUtterance = ObjectIdentifier(utterance)
            if let clipKeys {
                speaker.speak(utterance, languageTag: languageTag, clipKeys: clipKeys)
            } else {
                speaker.speak(utterance, languageTag: languageTag)
            }
        case let .clip(url):
            guard let clip = try? AVAudioPlayer(contentsOf: url) else {
                step(mine)
                return
            }
            clip.delegate = self
            player = clip
            if !clip.play() {
                player = nil
                step(mine)
            }
        }
    }

    private func utteranceEnded(_ id: ObjectIdentifier) {
        guard id == waitingUtterance else { return }
        waitingUtterance = nil
        step(token)
    }

    private func clipEnded(_ id: ObjectIdentifier) {
        guard let player, ObjectIdentifier(player) == id else { return }
        self.player = nil
        step(token)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let id = ObjectIdentifier(player)
        Task { @MainActor [weak self] in self?.clipEnded(id) }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        let id = ObjectIdentifier(player)
        Task { @MainActor [weak self] in self?.clipEnded(id) }
    }

    // MARK: What each kind of speech is made of

    /// Content as parts: Hebrew from its clip (a sound from its own key), English from the clips and the English voice.
    static func parts(_ say: LabSay) -> [LabVoicePart] {
        switch say {
        case .hebrew(let text):
            let clip = LabSpeech.isSound(text) ? LabSpeech.soundClipKey(text) : text
            return [.utterance(text: LabSpeech.hebrewContent(text), languageTag: "he-IL", clipKeys: [clip])]
        case .english(let say):
            return EnSay.parts(say).compactMap { part -> LabVoicePart? in
                if EnSay.isClip(part) {
                    return EnClips.url(String(part.dropFirst())).map { .clip($0) }
                }
                return .utterance(text: part, languageTag: "en-US", clipKeys: nil)
            }
        }
    }

    /// A host line in the interface language: Hebrew from Hila's clip of the plain text (the device's voice is given
    /// `hebrewSpeech(text)`), another language by the device's voice for it, or in English when it has none.
    static func hostParts(_ line: LabHostLine, locale: InterfaceLocaleID, hebrewSpeech: (String) -> String) -> [LabVoicePart] {
        guard !line.text.isEmpty else { return [] }
        if locale == .hebrew {
            return [.utterance(text: hebrewSpeech(line.text), languageTag: "he-IL", clipKeys: [line.text])]
        }
        if hasVoice(locale) {
            return [.utterance(text: line.text, languageTag: locale.rawValue, clipKeys: nil)]
        }
        return [.utterance(text: line.english, languageTag: "en-US", clipKeys: nil)]
    }

    /// Whether the device has a voice for the interface language, asked once per language: the look-up goes through
    /// every installed voice of the language (English has dozens), and each task's instruction needs the answer.
    private static var voiceFound: [InterfaceLocaleID: Bool] = [:]

    private static func hasVoice(_ locale: InterfaceLocaleID) -> Bool {
        if let known = voiceFound[locale] { return known }
        let found = LetterBridgeSpeech.voice(for: locale) != nil
        voiceFound[locale] = found
        return found
    }
}

/// The lab's sounds (Android SoundPool): success_sound for a right answer and the object rising in the video,
/// success_in_a_raw_sound for a unit's end and the video's end.
@MainActor
final class MagicLabSounds {
    enum Sound: String, CaseIterable {
        case success = "success_sound"
        case levelUp = "success_in_a_raw_sound"
    }

    private var players: [Sound: AVAudioPlayer] = [:]

    init() {
        for sound in Sound.allCases {
            guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "mp3"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { continue }
            player.prepareToPlay()
            players[sound] = player
        }
    }

    func play(_ sound: Sound) {
        guard let player = players[sound] else { return }
        player.currentTime = 0
        player.play()
    }

    func stop() {
        for player in players.values { player.stop() }
    }
}
