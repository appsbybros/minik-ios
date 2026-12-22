import Foundation

// The English Magic Lab's tasks, units and saved progress. Android magiclab/english/EnTasks.kt and EnProgress.kt.

/// The kinds of tasks of the English lab.
enum EnKind: Hashable, Sendable {
    /// A letter; bottles with the other case (the right one makes "Bb").
    case caseMatch
    /// A sound (with a picture and its word at first); bottles with letters.
    case soundLetter
    /// A letter (and its sound, or only the sound); three pictures: the one that starts with it.
    case letterPicture
    /// A picture and its word, "ca_"; bottles with the last letter.
    case lastLetter
    /// A vowel and its sound; three pictures: the one with that vowel.
    case vowelPicture
    /// A picture and its word, "c_t"; bottles with vowels.
    case middleVowel
    /// A vowel's sound; bottles with the five vowels.
    case vowelSound
    /// "c  a  t": three pictures (blending).
    case blendPicture
    /// "_at" and a picture; bottles with first letters.
    case familyOnset
    /// A word; three pictures without names (never read aloud by itself unless the task is guided).
    case wordPicture
    /// A digraph and its sound; three pictures.
    case digraphPicture
    /// A picture and its word, "_ip"; bottles with digraphs.
    case digraphBottle
    /// A word said; three word cards.
    case hfwCard
    /// A sentence; three alike drawings.
    case sentencePicture

    var bottles: Bool {
        switch self {
        case .caseMatch, .soundLetter, .lastLetter, .middleVowel, .vowelSound, .familyOnset, .digraphBottle: return true
        default: return false
        }
    }

    /// The child reads the target: every word in it must be taught (EnPhonics).
    var reading: Bool { self == .blendPicture || self == .wordPicture || self == .sentencePicture }
}

/// Which instruction a task shows (each is a string in every language).
enum EnInstruction: Hashable, Sendable, CaseIterable {
    case caseLower, caseUpper, soundLetter, beginListen, beginAlone, beginSound, endLetter, vowelPicture
    case middleVowel, vowelSound, blend, family, wordPicture, wordListen, digraphPicture, digraphBottle, hfwListen
    case sentence
}

/// One task. `target` is the big text at the top (empty when there is none); `targetSay` its speech (EnSay).
/// `autoSay`: it is said when the task appears. `guided`: the voice helps with the answer (it counts as helped in
/// the learning record). `sayHelps`: the speaker gives what the child should work out alone (pressing it counts as
/// help). `key` is the item asked, for practising what is hard.
struct EnTask: Hashable, Sendable {
    var kind: EnKind
    var topic: EnTopic
    var stage: Int
    var guided: Bool
    var autoSay: Bool
    var sayHelps: Bool
    var instruction: EnInstruction
    var target: String
    var targetSay: String?
    var options: [LabOption]
    var correct: Set<Int>
    var key: String
    var picture: String?
    var pictureWord: String?
    /// The topic the task's content comes from (the challenge mixes them).
    var source: EnTopic

    var answer: Int { correct.min() ?? 0 }
    var bottles: Bool { kind.bottles }

    /// Picture options whose names may show (and be heard): not when the child reads.
    var namedPictures: Bool { kind == .letterPicture || kind == .vowelPicture || kind == .digraphPicture }

    /// What a bottle makes on the target: "Bb", "cat", or the letter itself where there is no target.
    func made(_ o: LabOption) -> String {
        switch kind {
        case .caseMatch:
            return target.first?.isUppercase == true ? target + o.text : o.text + target
        case .lastLetter, .middleVowel, .familyOnset, .digraphBottle:
            return target.replacingOccurrences(of: "_", with: o.text)
        default:
            return o.text
        }
    }

    /// What is said for a bottle's result: the word made (a real one), a letter's name or its sound.
    func madeSay(_ o: LabOption) -> String? {
        switch kind {
        case .caseMatch: return o.text.uppercased()
        case .soundLetter, .vowelSound: return EnSay.clip(EnContent.soundOf(o.text))
        case .lastLetter, .middleVowel, .familyOnset, .digraphBottle:
            let m = made(o)
            return EnTaskMaker.isWord(m) ? m : nil
        default: return nil
        }
    }
}

/// Makes the tasks: what to ask (what the child missed comes back more, nothing asked again too soon), the choices
/// (look-alikes where the stage asks for them, never two right ones), and the right one's place (never three times
/// running in the same place). Only what the topic and the topics before it taught is asked.
final class EnTaskMaker {
    private(set) var random: MagicLabRandom
    private var lastAnswers: [Int] = []

    init(random: MagicLabRandom = MagicLabRandom()) {
        self.random = random
    }

    func next(_ topic: EnTopic, stage: Int, _ p: EnProgress, index: Int = 0) -> EnTask {
        let guided = EnRules.guided(topic, stage)
        switch topic {
        case .letterCase: return letterCase(topic, stage, p)
        case .letterSounds: return soundLetter(topic, stage, guided, p)
        case .beginning: return beginning(topic, stage, guided, p)
        case .ending: return ending(topic, stage, guided, p)
        case .shortVowels:
            switch stage {
            case 0: return vowelPicture(topic, stage, p)
            case 1: return middleVowel(topic, stage, p)
            default: return index % 2 == 0 ? vowelSound(topic, stage, p) : middleVowel(topic, stage, p, all: true)
            }
        case .blending: return blend(topic, stage, guided, p)
        case .families: return family(topic, stage, guided, p)
        case .words: return readingWord(topic, stage, p)
        case .digraphs:
            switch stage {
            case 0: return digraphPicture(topic, stage, p)
            case 1: return digraphBottle(topic, stage, p)
            default: return wordGroup(topic, stage, EnContent.digraphReading, p, guided: false, prefix: "dig_word")
            }
        case .hfw: return hfw(topic, stage, p)
        case .magicE: return wordGroup(topic, stage, EnContent.magicEWords, p, guided: guided, prefix: "mage")
        case .vowelTeams: return wordGroup(topic, stage, EnContent.teamWords, p, guided: guided, prefix: "team")
        case .rVowels:
            return wordGroup(topic, stage, stage == 0 ? EnContent.rWords1 : EnContent.rWords1 + EnContent.rWords2, p,
                             guided: guided, prefix: "rv")
        case .sentences: return sentence(topic, stage, p)
        case .challenge: return challenge(index, p)
        }
    }

    /// Practising a topic: done, its last stage (alone), or for words and sentences any level; open but not done yet
    /// (practised from the book before the child got there on the path), its stages mixed.
    func practice(_ topic: EnTopic, _ p: EnProgress, index: Int) -> EnTask {
        let stage = topic.hasLevels || !p.done.contains(topic) ? random.int(topic.stages) : topic.stages - 1
        return next(topic, stage: stage, p, index: index)
    }

    /// The big challenge: each task from another topic, done alone (its last stage), in a mixed order.
    private func challenge(_ index: Int, _ p: EnProgress) -> EnTask {
        let topics: [EnTopic] = [
            .letterCase, .letterSounds, .beginning, .ending, .shortVowels, .families, .words, .digraphs, .hfw, .magicE,
            .vowelTeams, .rVowels, .sentences,
        ]
        let from = topics[(index + random.int(topics.count)) % topics.count]
        var t = next(from, stage: from.stages - 1, p, index: index)
        t.topic = .challenge
        t.stage = 0
        t.guided = false
        t.source = from
        return t
    }

    // MARK: Letters

    private static let alphabet = (UInt8(ascii: "a") ... UInt8(ascii: "z")).map { String(UnicodeScalar($0)) }

    private func letterCase(_ topic: EnTopic, _ stage: Int, _ p: EnProgress) -> EnTask {
        let letter = pick(Self.alphabet, p) { "case:\($0)" }
        let upperFirst: Bool
        switch stage {
        case 0: upperFirst = true
        case 1: upperFirst = false
        default: upperFirst = random.bool()
        }
        let target = upperFirst ? letter.uppercased() : letter
        let answer = upperFirst ? letter : letter.uppercased()
        let groups = upperFirst ? EnContent.lookalikeLower : EnContent.lookalikeUpper
        let mates = random.shuffled(groups.filter { $0.contains(answer) }.flatMap { $0 }.filter { $0 != answer })
        let size = stage == 2 ? 4 : 3
        // The look-alikes step by step: sometimes at first, always one next, all of them in the mixed stage.
        let alike: [String]
        switch stage {
        case 0: alike = random.bool() ? Array(mates.prefix(1)) : []
        case 1: alike = Array(mates.prefix(1))
        default: alike = Array(mates.prefix(size - 1))
        }
        let inCase = { (c: String) in upperFirst ? c : c.uppercased() }
        let others = random.shuffled(Self.alphabet.map(inCase).filter { $0 != answer && !alike.contains($0) && !mates.contains($0) })
        let wrong = Array((alike + others).prefix(size - 1))
        return build(
            .caseMatch, topic, stage, guided: false, autoSay: false, sayHelps: false,
            upperFirst ? .caseLower : .caseUpper, target, letter.uppercased(),
            [LabOption(answer)], wrong.map { LabOption($0) }, "case:\(letter)"
        )
    }

    /// Letters that sound alike, for the second stage's harder choices.
    private static let soundAlike: [(String, String)] = [("b", "p"), ("d", "t"), ("f", "v"), ("s", "z"), ("g", "k"), ("m", "n")]

    private func soundLetter(_ topic: EnTopic, _ stage: Int, _ guided: Bool, _ p: EnProgress) -> EnTask {
        let pool = stage == 0 ? EnContent.firstWords.keyList : EnContent.consonants
        let letter = pick(pool, p) { "snd:\($0)" }
        let sound = EnSay.clip(EnContent.soundOf(letter))
        let example: EnWord? = stage == 0 ? EnContent.word(random.pick(EnContent.firstWords.value(letter) ?? [])) : nil
        let alike = Self.soundAlike.compactMap { pair -> String? in
            pair.0 == letter ? pair.1 : (pair.1 == letter ? pair.0 : nil)
        }.first
        let others = random.shuffled(EnContent.consonants.filter { !EnContent.sameSound($0, letter) && $0 != alike })
            .distinct { EnContent.soundOf($0) }
        var wrong: [String] = []
        if stage == 1, let alike, random.bool() { wrong.append(alike) }
        wrong += others
        return build(
            .soundLetter, topic, stage, guided: guided, autoSay: true, sayHelps: false, .soundLetter, "",
            EnSay.join(sound, example?.text), [LabOption(letter)], wrong.prefix(2).map { LabOption($0) }, "snd:\(letter)",
            picture: example?.picture, pictureWord: example?.text
        )
    }

    private func beginning(_ topic: EnTopic, _ stage: Int, _ guided: Bool, _ p: EnProgress) -> EnTask {
        let letter = pick(EnContent.firstWords.keyList, p) { "beg:\($0)" }
        let right = EnContent.word(random.pick(EnContent.firstWords.value(letter) ?? []))
        let pool = EnContent.firstWords.filter { !EnContent.sameSound($0.key, letter) }.flatMap { $0.value }
            .map { EnContent.word($0) }.filter { $0.text != right.text }.distinct { $0.picture }
        let wrong = Array(random.shuffled(pool).distinct { $0.text.first }.prefix(2))
        let shown: String
        switch stage {
        case 2: shown = ""
        case 3: shown = random.bool() ? letter.uppercased() : letter
        default: shown = letter
        }
        let instruction: EnInstruction = stage == 0 ? .beginListen : (stage == 2 ? .beginSound : .beginAlone)
        let auto = stage == 0 || stage == 2
        return build(
            .letterPicture, topic, stage, guided: guided, autoSay: auto, sayHelps: !auto, instruction, shown,
            EnSay.clip(EnContent.soundOf(letter)), [pictureOption(right)], wrong.map(pictureOption), "beg:\(letter)"
        )
    }

    private func ending(_ topic: EnTopic, _ stage: Int, _ guided: Bool, _ p: EnProgress) -> EnTask {
        let letter = pick(EnContent.last.map { String($0.suffix(1)) }.distinctInOrder(), p) { "end:\($0)" }
        let w = EnContent.word(random.pick(EnContent.last.filter { $0.hasSuffix(letter) }))
        let wrong = Array(random.shuffled(EnContent.lastLetters.filter { !EnContent.sameSound($0, letter) }).prefix(2))
        let say = guided ? EnSay.join(w.text, EnSay.clip(EnContent.soundOf(letter))) : w.text
        return build(
            .lastLetter, topic, stage, guided: guided, autoSay: true, sayHelps: false, .endLetter,
            String(w.text.dropLast()) + "_", say, [LabOption(letter)], wrong.map { LabOption($0) }, "end:\(letter)",
            picture: w.picture, pictureWord: w.text
        )
    }

    // MARK: Short vowels

    private func vowelPicture(_ topic: EnTopic, _ stage: Int, _ p: EnProgress) -> EnTask {
        let vowels = ["a", "i", "o"]
        let v = pick(vowels, p) { "vow:\($0)" }
        let right = EnContent.word(random.pick(EnContent.short.value(v) ?? []))
        let wrong = vowels.filter { $0 != v }.map { EnContent.word(random.pick(EnContent.short.value($0) ?? [])) }
        return build(
            .vowelPicture, topic, stage, guided: true, autoSay: true, sayHelps: false, .vowelPicture,
            v, EnSay.clip(v), [pictureOption(right)], wrong.map(pictureOption), "vow:\(v)"
        )
    }

    private func middleVowel(_ topic: EnTopic, _ stage: Int, _ p: EnProgress, all: Bool = false) -> EnTask {
        let vowels = all ? EnContent.vowelLetters : ["a", "e", "i", "o"]
        let v = pick(vowels, p) { "vow:\($0)" }
        let w = EnContent.word(random.pick((EnContent.short.value(v) ?? []).filter { $0.count == 3 && EnContent.cvc.contains($0) }))
        let wrong = Array(random.shuffled(vowels.filter { $0 != v }).prefix(2))
        let chars = Array(w.text)
        let target = String(chars[0]) + "_" + String(chars[2...])
        return build(
            .middleVowel, topic, stage, guided: false, autoSay: true, sayHelps: false, .middleVowel,
            target, w.text, [LabOption(v)], wrong.map { LabOption($0) }, "vow:\(v)",
            picture: w.picture, pictureWord: w.text
        )
    }

    private func vowelSound(_ topic: EnTopic, _ stage: Int, _ p: EnProgress) -> EnTask {
        let v = pick(EnContent.vowelLetters, p) { "vow:\($0)" }
        return build(
            .vowelSound, topic, stage, guided: false, autoSay: true, sayHelps: false, .vowelSound,
            "", EnSay.clip(v), [LabOption(v)], EnContent.vowelLetters.filter { $0 != v }.map { LabOption($0) }, "vow:\(v)"
        )
    }

    // MARK: Blending and word families

    /// Other words that share letters in the same places with `w` first: the child must blend the whole word.
    private func alike(_ w: String, _ pool: [String], _ n: Int) -> [String] {
        let wc = Array(w)
        func same(_ o: String) -> Int {
            let oc = Array(o)
            return oc.indices.filter { $0 < wc.count && oc[$0] == wc[$0] }.count
        }
        // A stable sort by the shared letters, as Kotlin's sortedByDescending.
        let shuffled = random.shuffled(pool.filter { $0 != w })
        let sorted = shuffled.enumerated().sorted { l, r in
            let (a, b) = (same(l.element), same(r.element))
            return a != b ? a > b : l.offset < r.offset
        }.map(\.element)
        return Array(sorted.filter { same($0) < wc.count }.prefix(n))
    }

    private func blend(_ topic: EnTopic, _ stage: Int, _ guided: Bool, _ p: EnProgress) -> EnTask {
        let w = pick(EnContent.cvc, p) { "blend:\($0)" }
        let wrong = alike(w, EnContent.cvc, 2)
        let sounds = EnSay.join(w.map { EnSay.clip(EnContent.soundOf(String($0))) })
        return build(
            .blendPicture, topic, stage, guided: guided, autoSay: guided, sayHelps: !guided, .blend,
            EnLesson.spaced(w), sounds, [pictureOption(EnContent.word(w))],
            wrong.map { pictureOption(EnContent.word($0)) }, "blend:\(w)"
        )
    }

    private func family(_ topic: EnTopic, _ stage: Int, _ guided: Bool, _ p: EnProgress) -> EnTask {
        let rimes = EnContent.families.keyList.filter { !EnContent.familyPictures($0).isEmpty }
        let rime = pick(rimes, p) { "fam:\($0)" }
        let w = EnContent.word(random.pick(EnContent.familyPictures(rime)))
        let onset = w.text.hasSuffix(rime) ? String(w.text.dropLast(rime.count)) : w.text
        let members = random.shuffled((EnContent.families.value(rime) ?? [])
            .map { $0.hasSuffix(rime) ? String($0.dropLast(rime.count)) : $0 }.filter { $0 != onset })
        let fill = random.shuffled(["b", "c", "d", "f", "h", "l", "m", "n", "p", "r", "s", "t"]
            .filter { $0 != onset && !members.contains($0) })
        let wrong = Array((Array(members.prefix(2)) + fill).prefix(3))
        return build(
            .familyOnset, topic, stage, guided: guided, autoSay: guided, sayHelps: !guided, .family,
            "_\(rime)", w.text, [LabOption(onset)], wrong.map { LabOption($0) }, "fam:\(rime)",
            picture: w.picture, pictureWord: w.text
        )
    }

    // MARK: Reading words

    private func readingWord(_ topic: EnTopic, _ stage: Int, _ p: EnProgress) -> EnTask {
        switch stage {
        case 0:
            let w = pick(EnContent.words1, p) { "word:\($0)" }
            let wrong = Array(random.shuffled(EnContent.words1.filter {
                $0 != w && $0.suffix(2) != w.suffix(2) && $0.first != w.first
            }).prefix(2))
            return wordTask(topic, stage, w, wrong, guided: false, key: "word:\(w)")
        case 1:
            return wordGroup(topic, stage, EnContent.words2, p, guided: false, prefix: "word", anyMember: true)
        default:
            return wordGroup(topic, stage, EnContent.words3, p, guided: false, prefix: "word")
        }
    }

    /// A group's first word (or any of them, `anyMember`) with the others as the choices.
    private func wordGroup(
        _ topic: EnTopic, _ stage: Int, _ groups: [[String]], _ p: EnProgress, guided: Bool, prefix: String, anyMember: Bool = false
    ) -> EnTask {
        let group = pick(groups, p) { "\(prefix):\($0[0])" }
        let w = anyMember ? random.pick(group) : group[0]
        return wordTask(topic, stage, w, group.filter { $0 != w }, guided: guided, key: "\(prefix):\(group[0])")
    }

    private func wordTask(_ topic: EnTopic, _ stage: Int, _ w: String, _ wrong: [String], guided: Bool, key: String) -> EnTask {
        let word = EnContent.word(w)
        return build(
            .wordPicture, topic, stage, guided: guided, autoSay: guided, sayHelps: !guided,
            guided ? .wordListen : .wordPicture, word.text, word.text,
            [pictureOption(word)], wrong.map { pictureOption(EnContent.word($0)) }, key
        )
    }

    // MARK: Digraphs

    private func digraphPicture(_ topic: EnTopic, _ stage: Int, _ p: EnProgress) -> EnTask {
        let d = pick(EnContent.digraphWords.keyList, p) { "dig:\($0)" }
        let right = EnContent.word(random.pick(EnContent.digraphWords.value(d) ?? []))
        // Never a second picture with the sound: no "cat" when ck (/k/) is asked.
        let others = random.shuffled((EnContent.digraphWords.flatMap { $0.value } + EnContent.cvc)
            .filter { w in !w.contains(d) && !w.contains { EnContent.sameSound(String($0), d) } }.distinctInOrder())
        return build(
            .digraphPicture, topic, stage, guided: true, autoSay: true, sayHelps: false, .digraphPicture,
            d, EnSay.clip(EnContent.soundOf(d)), [pictureOption(right)],
            others.prefix(2).map { pictureOption(EnContent.word($0)) }, "dig:\(d)"
        )
    }

    private func digraphBottle(_ topic: EnTopic, _ stage: Int, _ p: EnProgress) -> EnTask {
        let d = pick(EnContent.digraphWords.keyList, p) { "dig:\($0)" }
        let w = EnContent.word(random.pick(EnContent.digraphWords.value(d) ?? []))
        let wrong = Array(random.shuffled(EnContent.digraphWords.keyList.filter { $0 != d }).prefix(2))
        let target: String
        if let range = w.text.range(of: d) {
            target = w.text.replacingCharacters(in: range, with: "_")
        } else {
            target = w.text
        }
        return build(
            .digraphBottle, topic, stage, guided: false, autoSay: true, sayHelps: false, .digraphBottle,
            target, w.text, [LabOption(d)], wrong.map { LabOption($0) }, "dig:\(d)",
            picture: w.picture, pictureWord: w.text
        )
    }

    // MARK: Words to know by sight

    private func hfw(_ topic: EnTopic, _ stage: Int, _ p: EnProgress) -> EnTask {
        let w: String
        let wrong: [String]
        if stage == 0 {
            w = pick(EnContent.hfw1, p) { "hfw:\($0)" }
            wrong = Array(random.shuffled(EnContent.hfw1.filter { $0 != w }).prefix(2))
        } else {
            let group = pick(EnContent.hfwAlike, p) { "hfw:\($0[0])" }
            w = random.pick(group)
            wrong = group.filter { $0 != w }
        }
        return build(
            .hfwCard, topic, stage, guided: false, autoSay: true, sayHelps: false, .hfwListen, "",
            w, [LabOption(w)], wrong.map { LabOption($0) }, "hfw:\(w)"
        )
    }

    // MARK: Sentences

    private func sentence(_ topic: EnTopic, _ stage: Int, _ p: EnProgress) -> EnTask {
        let s = pick(EnContent.sentences.filter { $0.level == stage + 1 }, p) { "sent:\($0.text)" }
        return build(
            .sentencePicture, topic, stage, guided: false, autoSay: false, sayHelps: true, .sentence,
            s.text, s.text, [LabOption("", picture: s.picture)], s.others.map { LabOption("", picture: $0) }, "sent:\(s.text)"
        )
    }

    // MARK: Helpers

    private func pictureOption(_ w: EnWord) -> LabOption { LabOption(w.text, picture: w.picture, say: w.text) }

    /// Picks from `pool`, weighting what the child missed and leaving out what was asked lately.
    private func pick<T>(_ pool: [T], _ p: EnProgress, key: (T) -> String) -> T {
        LabPick.pick(pool, recent: p.recent, items: p.items, random: &random, key: key)
    }

    private func build(
        _ kind: EnKind, _ topic: EnTopic, _ stage: Int, guided: Bool, autoSay: Bool, sayHelps: Bool,
        _ instruction: EnInstruction, _ target: String, _ targetSay: String?, _ right: [LabOption], _ wrong: [LabOption],
        _ key: String, picture: String? = nil, pictureWord: String? = nil
    ) -> EnTask {
        let all = right + wrong
        let order = LabPick.order(count: all.count, lastAnswers: &lastAnswers, random: &random)
        return EnTask(
            kind: kind, topic: topic, stage: stage, guided: guided, autoSay: autoSay, sayHelps: sayHelps,
            instruction: instruction, target: target, targetSay: targetSay, options: order.map { all[$0] },
            correct: Set(order.enumerated().filter { $0.element < right.count }.map(\.offset)), key: key,
            picture: picture, pictureWord: pictureWord, source: topic
        )
    }

    private static let knownWords: Set<String> = {
        Set(EnContent.pictures.keys.map { EnContent.wordText($0) } + EnContent.families.flatMap { $0.value } + EnContent.cvc)
    }()

    /// A word the lab knows (a made word is said only when it is a real one).
    static func isWord(_ text: String) -> Bool { knownWords.contains(text) }
}

// MARK: Units and progress

/// The English lab's numbers, as the Hebrew lab's (LabConfig).
struct EnConfig: Hashable, Sendable {
    var unitSize = 6
    var passAlone = 4
    var challengeSize = 8
    var hintAfter = 2
    var recentSize = 10

    func unitSize(_ topic: EnTopic) -> Int { topic == .challenge ? challengeSize : unitSize }

    func passFor(_ topic: EnTopic) -> Int {
        topic == .challenge ? 0 : Int((Double(passAlone * unitSize(topic)) / Double(unitSize)).rounded(.up))
    }
}

/// One child's English Magic Lab progress (saved after every task, apart from the Hebrew lab's): the place on the
/// path, the lessons seen, the topics done, each topic's and each item's record, the last items asked and the
/// "names under pictures" choice. Practising again never moves the path.
struct EnProgress: Hashable, Sendable {
    var topic = 0
    var stage = 0
    var unitTasks = 0
    var unitAlone = 0
    var taught: Set<EnTopic> = []
    var done: Set<EnTopic> = []
    var topics: [EnTopic: TopicStats] = [:]
    var items: [String: ItemStats] = [:]
    var recent: [String] = []
    var namesUnderPictures = true
    var stars = 0
    var alone = 0
    var helped = 0
    var tries = 0
    var tasks = 0

    static let version = 1

    var current: EnTopic? { EnTopic(rawValue: topic) }
    var started: Bool { tasks > 0 || !taught.isEmpty }
    var finished: Bool { current == nil }

    func reached(_ t: EnTopic) -> Bool { done.contains(t) || t.ordinal <= topic }

    func stats(_ t: EnTopic) -> TopicStats { topics[t] ?? TopicStats() }

    static func safeKey(_ key: String) -> String { LabSafeKey.of(key) }

    private static func keys(_ set: Set<EnTopic>) -> String {
        set.sorted { $0.ordinal < $1.ordinal }.map(\.key).joined(separator: ",")
    }

    func serialize() -> String {
        var out = "v=\(Self.version);lang=en"
        out += ";t=\(topic);s=\(stage)"
        out += ";ut=\(unitTasks);ua=\(unitAlone)"
        out += ";taught=" + Self.keys(taught)
        out += ";done=" + Self.keys(done)
        out += ";st=" + topics.sorted { $0.key.ordinal < $1.key.ordinal }
            .map { "\($0.key.key):\($0.value.tasks)/\($0.value.alone)/\($0.value.helped)/\($0.value.tries)" }
            .joined(separator: ",")
        out += ";it=" + items.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value.seen)/\($0.value.missed)" }.joined(separator: ",")
        out += ";rc=" + recent.joined(separator: ",")
        out += ";names=\(namesUnderPictures ? 1 : 0)"
        out += ";stars=\(stars);alone=\(alone);helped=\(helped)"
        out += ";tries=\(tries);tasks=\(tasks)"
        return out
    }

    /// Anything saved for another language (lang=he: the Hebrew lab's) is not read: a fresh start.
    static func parse(_ text: String?) -> EnProgress {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return EnProgress() }
        let m = LabSerial.fields(text)
        if let lang = m["lang"], lang != "en" { return EnProgress() }
        func int(_ k: String) -> Int { m[k].flatMap { Int($0) } ?? 0 }
        func topicSet(_ k: String) -> Set<EnTopic> {
            Set((m[k] ?? "").split(separator: ",", omittingEmptySubsequences: false).compactMap { EnTopic.byKey(String($0)) })
        }
        var stats: [EnTopic: TopicStats] = [:]
        for entry in LabSerial.list(m["st"]) {
            let parts = entry.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 2, let t = EnTopic.byKey(parts[0]) else { continue }
            let n = LabSerial.numbers(parts[1])
            stats[t] = TopicStats(tasks: n[0], alone: n[1], helped: n[2], tries: n[3])
        }
        var items: [String: ItemStats] = [:]
        for entry in LabSerial.list(m["it"]) {
            guard let i = entry.lastIndex(of: ":"), i != entry.startIndex else { continue }
            let n = LabSerial.numbers(String(entry[entry.index(after: i)...]))
            items[String(entry[..<i])] = ItemStats(seen: n[0], missed: n[1])
        }
        let count = EnTopic.allCases.count
        let topic = min(max(int("t"), 0), count)
        let stage = topic < count ? min(max(int("s"), 0), EnTopic.allCases[topic].stages - 1) : 0
        return EnProgress(
            topic: topic, stage: stage,
            unitTasks: max(int("ut"), 0), unitAlone: max(int("ua"), 0),
            taught: topicSet("taught"), done: topicSet("done"), topics: stats, items: items,
            recent: LabSerial.list(m["rc"]),
            namesUnderPictures: m["names"] != "0",
            stars: int("stars"), alone: int("alone"), helped: int("helped"), tries: int("tries"), tasks: int("tasks")
        )
    }
}

/// The end of a unit (and maybe a new stage or topic), as the Hebrew lab's UnitEnd.
struct EnUnitEnd: Hashable, Sendable {
    let passed: Bool
    let topic: EnTopic
    let stageUp: Bool
    let topicDone: Bool
    let challengeWon: Bool
    let stars: Int
    let size: Int
}

/// The path's rules, the Hebrew lab's (LabRules) for the English topics.
enum EnRules {
    /// Stages where the voice helps with the answer (the sound said with the letter, the word said with the picture),
    /// so the child practises with support first; the rest are done alone.
    static func guided(_ topic: EnTopic, _ stage: Int) -> Bool {
        switch topic {
        case .letterSounds, .beginning, .ending, .shortVowels, .blending, .families, .digraphs, .magicE, .vowelTeams, .rVowels:
            return stage == 0
        default:
            return false
        }
    }

    static func record(_ p: EnProgress, topic: EnTopic, _ o: TaskOutcome, config: EnConfig, onPath: Bool) -> EnProgress {
        let key = EnProgress.safeKey(o.key)
        let item = p.items[key] ?? ItemStats()
        var next = p
        next.items[key] = ItemStats(seen: item.seen + 1, missed: item.missed + (o.alone ? 0 : 1))
        next.recent = Array((p.recent.filter { $0 != key } + [key]).suffix(config.recentSize))
        if onPath { next.topics[topic] = p.stats(topic).plus(o) }
        next.stars = p.stars + (o.alone ? 1 : 0)
        next.alone = p.alone + (o.alone ? 1 : 0)
        next.helped = p.helped + (o.helped ? 1 : 0)
        next.tries = p.tries + o.tries
        next.tasks = p.tasks + 1
        return next
    }

    static func afterTask(_ p: EnProgress, _ o: TaskOutcome, config: EnConfig = EnConfig()) -> (EnProgress, EnUnitEnd?) {
        guard let topic = p.current else { return (record(p, topic: .challenge, o, config: config, onPath: false), nil) }
        var next = record(p, topic: topic, o, config: config, onPath: true)
        let tasks = p.unitTasks + 1
        let alone = p.unitAlone + (o.alone ? 1 : 0)
        let size = config.unitSize(topic)
        if tasks < size {
            next.unitTasks = tasks
            next.unitAlone = alone
            return (next, nil)
        }
        let passed = alone >= config.passFor(topic)
        var topicDone = false
        next.unitTasks = 0
        next.unitAlone = 0
        if passed {
            if p.stage + 1 >= topic.stages {
                topicDone = true
                next.topic = p.topic + 1
                next.stage = 0
                next.done.insert(topic)
            } else {
                next.stage = p.stage + 1
            }
        }
        return (next, EnUnitEnd(
            passed: passed, topic: topic, stageUp: passed, topicDone: topicDone,
            challengeWon: topicDone && topic == .challenge, stars: alone, size: size
        ))
    }

    static func practiceEnd(
        _ p: EnProgress, topic: EnTopic, alone: Int, size: Int, config: EnConfig = EnConfig(), catchUp: Bool = false
    ) -> (EnProgress, EnUnitEnd) {
        let learned = catchUp && !p.done.contains(topic) && topic != .challenge && alone >= config.passFor(topic)
        var next = p
        if learned {
            next.done.insert(topic)
            next.taught.insert(topic)
        }
        return (next, EnUnitEnd(
            passed: true, topic: topic, stageUp: learned, topicDone: learned, challengeWon: false, stars: alone, size: size
        ))
    }
}

typealias EnInstructionMemory = LabInstructionMemory<EnTopic, EnInstruction>

extension LabInstructionMemory where Topic == EnTopic, Instruction == EnInstruction {
    func sayFull(_ t: EnTask, mixed: Bool) -> Bool {
        sayFull(topic: t.topic, instruction: t.instruction, mixed: mixed || t.topic == .challenge)
    }
}

/// What the voice says when a task appears or the speaker is pressed.
struct EnTaskSpeech: Hashable, Sendable {
    let instruction: Bool
    let target: String?

    static func of(_ t: EnTask, full: Bool, byButton: Bool) -> EnTaskSpeech {
        if byButton { return EnTaskSpeech(instruction: true, target: t.targetSay) }
        return EnTaskSpeech(instruction: full, target: t.autoSay ? t.targetSay : nil)
    }
}
