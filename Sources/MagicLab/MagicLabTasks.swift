import Foundation

// The Hebrew Magic Lab's tasks. Android magiclab/LabTasks.kt: the same kinds, choices and weighting.

/// The kinds of tasks (the plan's activities).
enum TaskKind: Hashable, Sendable {
    /// A pointed syllable; three pictures; the one whose word starts with that sound (activities 1 and 2).
    case soundPicture
    /// A pointed word; three pictures without names (activity 4, and the shva words).
    case wordPicture
    /// A pointed word in reading pieces (גְּ לִי דָה); three pictures (shva).
    case chunksPicture
    /// A pointed sentence; three alike drawings (activity 5).
    case sentencePicture
    /// A bare letter; potion bottles with marks: the one that makes the sound, or a picture's first sound.
    case potion
    /// As potion, with bottles of a mark with and without a dagesh (topic 8).
    case dageshPotion
    /// A sound; three pointed syllables of ב כ פ with and without a dagesh (topic 8).
    case soundSyllable
    /// A picture; three pointed syllables: the word's first sound (topic 8, alone).
    case pictureSyllable
    /// Three pointed letters: the one with a shva (topic 9).
    case findShva
}

/// Which instruction the task shows (each is a string in every language).
enum LabInstruction: Hashable, Sendable, CaseIterable {
    case findSound, findAlone, wordPicture, listenWord, chunks, sentence, potionSound, potionPicture
    case dageshSound, dageshPicture, findShva
    /// The shin and sin part: the word is said, its first letter chosen (שׁ or שׂ); alone, from the picture.
    case shinListen, shinPicture
}

/// A choice. A picture card has `picture` (an image) and `text`, its plain name; a syllable card has only `text`
/// (pointed); a bottle has `mark` (and `dagesh`). `say` is what the card's speaker badge says.
struct LabOption: Hashable, Sendable {
    var text: String
    var picture: String?
    var say: String?
    var mark: LabMark?
    var dagesh = false

    init(_ text: String, picture: String? = nil, say: String? = nil, mark: LabMark? = nil, dagesh: Bool = false) {
        self.text = text
        self.picture = picture
        self.say = say
        self.mark = mark
        self.dagesh = dagesh
    }
}

/// One task. `target` is the big text at the top (a syllable, a word, a sentence or a bare letter; empty for
/// findShva's mark); `targetSay` is its sound, said by itself only when `guided`, otherwise by the speaker as a
/// hint. `picture` is shown beside a bare letter (potions alone) or alone (pictureSyllable). Any option in
/// `correct` is right. Potions show `made` (the letter with the chosen mark) once it is right.
struct LabTask: Hashable, Sendable {
    let kind: TaskKind
    let topic: LabTopic
    let stage: Int
    let guided: Bool
    let instruction: LabInstruction
    let target: String
    let targetSay: String?
    let options: [LabOption]
    let correct: Set<Int>
    let key: String
    var picture: String?
    var pictureWord: String?
    /// Potions: the letter (with its vowel and dagesh as asked); the bottle's mark goes onto it.
    var base: LabSyllable?

    /// The letter with `o`'s mark (and dagesh, for the dagesh potions): what the bottle makes.
    func made(_ o: LabOption) -> LabSyllable? {
        guard var b = base else { return nil }
        b.mark = o.mark ?? b.mark
        if kind == .dageshPotion { b.dagesh = o.dagesh }
        return b
    }

    /// The first right option (the one the hint shows).
    var answer: Int { correct.min() ?? 0 }

    /// Options are pictures with names; the names show only with "names under pictures" (and not for reading).
    var namedPictures: Bool { kind == .soundPicture }

    var bottles: Bool { kind == .potion || kind == .dageshPotion }
    var syllables: Bool { kind == .soundSyllable || kind == .pictureSyllable || kind == .findShva }
}

/// The lab's random numbers: seeded in tests and the QA scenes, from the system otherwise (SplitMix64, as
/// LetterBridgeRandom; Kotlin's Random cannot be reproduced on iOS).
struct MagicLabRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    init() {
        var system = SystemRandomNumberGenerator()
        state = system.next()
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func int(_ n: Int) -> Int { n <= 1 ? 0 : Int.random(in: 0 ..< n, using: &self) }
    mutating func bool() -> Bool { Bool.random(using: &self) }
    mutating func float() -> Float { Float.random(in: 0 ..< 1, using: &self) }
    mutating func double() -> Double { Double.random(in: 0 ..< 1, using: &self) }

    mutating func pick<T>(_ list: [T]) -> T {
        precondition(!list.isEmpty)
        return list[int(list.count)]
    }

    mutating func shuffled<T>(_ list: [T]) -> [T] { list.shuffled(using: &self) }
}

extension Array {
    /// Kotlin distinctBy: the first element of each key, in order.
    func distinct<K: Hashable>(by key: (Element) -> K) -> [Element] {
        var seen = Set<K>()
        return filter { seen.insert(key($0)).inserted }
    }
}

extension Array where Element: Hashable {
    /// Kotlin distinct(): the first of each, in order.
    func distinctInOrder() -> [Element] { distinct { $0 } }
}

/// Makes the tasks. It prefers what the child missed before, does not repeat words asked lately, puts the right
/// answer in a different place each time (never three times running in the same one) and only asks about what the
/// topic (and the topics before it) taught.
final class LabTaskMaker {
    /// The space between reading pieces (wide enough to see the pieces, not a nikud dot).
    static let chunkGap = "  "

    private(set) var random: MagicLabRandom
    private var lastAnswers: [Int] = []

    init(random: MagicLabRandom = MagicLabRandom()) {
        self.random = random
    }

    /// The next task for `topic` at `stage`. `index` is the task's place in its unit (the challenge goes through
    /// its kinds in order).
    func next(_ topic: LabTopic, stage: Int, _ p: LabProgress, index: Int = 0) -> LabTask {
        let guided = LabRules.guided(topic, stage)
        switch topic {
        case .vowelA, .vowelI, .vowelO, .vowelE, .vowelU:
            return soundPicture(topic, stage, guided, [topic.vowel!], p)
        case .mixed:
            if !guided && index % 3 == 2 { return firstWords(topic, stage, p) }
            return soundPicture(topic, stage, guided, LabVowel.allCases, p)
        case .potions:
            return potion(topic, stage, guided, p, bottles: guided ? 3 : 4)
        case .dagesh:
            if guided && index % 2 == 0 { return soundSyllable(topic, stage, p) }
            if guided { return dageshPotion(topic, stage, guided: true, p) }
            if index % 2 == 0 { return pictureSyllable(topic, stage, p) }
            return dageshPotion(topic, stage, guided: false, p)
        case .shva:
            if guided && index % 2 == 0 { return findShva(topic, stage, p) }
            if guided { return wordPicture(topic, stage, shvaWords, p, kind: .wordPicture, listen: true) }
            if index % 2 == 0 { return wordPicture(topic, stage, shvaWords, p, kind: .chunksPicture) }
            return wordPicture(topic, stage, shvaWords, p, kind: .wordPicture)
        case .shin:
            // שׁ or שׂ: the first letter of a word (said, or alone from its picture), then reading a word.
            return index % 2 == 0 ? shinLetter(topic, stage, guided, p) : shinWord(topic, stage, guided, p)
        case .words:
            return readingWord(topic, stage, p)
        case .sentences:
            return sentence(topic, stage: stage, level: stage + 1, p)
        case .challenge:
            return challenge(index, p)
        }
    }

    /// Practising a topic: done, its last stage (done alone), or for words and sentences any level; open but not
    /// done yet (a topic added before the child's place on the path), its stages mixed (with the sound and alone).
    func practice(_ topic: LabTopic, _ p: LabProgress, index: Int) -> LabTask {
        let stage = topic.hasLevels || !p.done.contains(topic) ? random.int(topic.stages) : topic.stages - 1
        return next(topic, stage: stage, p, index: index)
    }

    // MARK: The vowels: which picture starts with the sound

    /// Words whose first sound can be asked: two other words start with the same letter and another vowel.
    private func askable(_ vowels: [LabVowel]) -> [LabWord] {
        LabContent.syllableWords.filter { w in
            vowels.contains(w.first!.vowel)
                && LabContent.distractors(for: w).map { $0.first!.vowel }.distinctInOrder().count >= 2
        }
    }

    private func soundPicture(_ topic: LabTopic, _ stage: Int, _ guided: Bool, _ vowels: [LabVowel], _ p: LabProgress) -> LabTask {
        let pool = askable(vowels)
        // Each vowel, and each of its marks, gets its turn; then the word the child finds hardest.
        let vowel = random.pick(vowels.filter { v in pool.contains { $0.first!.vowel == v } })
        let marks = pool.filter { $0.first!.vowel == vowel }.map { $0.first!.mark }.distinctInOrder()
        let mark = random.pick(marks)
        let target = pick(pool.filter { $0.first!.mark == mark }, p) { "w:\($0.picture)" }
        // Two distractors with two different vowels (מִ: a word with מָ and one with מֶ, not two with מָ).
        let others = LabContent.distractors(for: target)
        let otherVowels = others.map { $0.first!.vowel }.distinctInOrder()
        let twoVowels = Array(random.shuffled(otherVowels).prefix(2))
        let distractors = twoVowels.map { v in pick(others.filter { $0.first!.vowel == v }, p) { "w:\($0.picture)" } }
        let syl = target.first!
        return build(
            kind: .soundPicture, topic: topic, stage: stage, guided: guided,
            instruction: guided ? .findSound : .findAlone,
            target: syl.text, targetSay: LabSpeech.syllable(syl),
            right: [pictureOption(target)], wrong: distractors.map(pictureOption), key: "w:\(target.picture)"
        )
    }

    /// Short words the child can read with the five vowels (no shva, no dagesh rule), in the mixed practice.
    private func firstWords(_ topic: LabTopic, _ stage: Int, _ p: LabProgress) -> LabTask {
        let pool = (LabContent.reading[1] ?? []).filter(\.simple)
        let target = pick(pool, p) { "r:\($0.picture)" }
        let wrong = Array(random.shuffled(pool.filter { $0.plain.first != target.plain.first })
            .distinct { $0.plain.first }.prefix(2))
        return readingTask(topic, stage, target, wrong, .wordPicture, listen: false)
    }

    // MARK: Potions

    private func potionSyl(_ letter: Unicode.Scalar, _ mark: LabMark, dagesh: Bool = false) -> LabSyllable {
        LabSyllable(letter: letter, mark: mark, dagesh: dagesh, dot: letter == "\u{05E9}" ? LabNikud.shinDot : nil)
    }

    /// Bottles: the right mark, maybe the other mark of the same vowel (both are right), the rest other vowels.
    private func bottlesFor(_ vowel: LabVowel, _ count: Int, dagesh: Bool? = nil) -> (right: [LabOption], wrong: [LabOption]) {
        let rightMarks = random.shuffled(LabMark.forVowel(vowel))
        var right = [bottle(rightMarks[0], dagesh == true)]
        if count >= 4 && rightMarks.count > 1 && random.float() < 0.4 { right.append(bottle(rightMarks[1], dagesh == true)) }
        let wrong = random.shuffled(LabVowel.allCases.filter { $0 != vowel })
            .map { v in bottle(random.pick(LabMark.forVowel(v)), dagesh == true) }
            .prefix(count - right.count)
        return (right, Array(wrong))
    }

    private func bottle(_ mark: LabMark, _ dagesh: Bool) -> LabOption { LabOption(mark.written, mark: mark, dagesh: dagesh) }

    private func potion(_ topic: LabTopic, _ stage: Int, _ guided: Bool, _ p: LabProgress, bottles: Int) -> LabTask {
        if !guided {
            // Alone: a picture; the potion that makes the first sound of its word.
            // Not a שׂ word: the potions are about the vowels, and the sin dot comes later.
            let pool = LabContent.syllableWords.filter {
                LabContent.potionLetters.unicodeScalars.contains($0.first!.letter) && $0.firstDot != LabNikud.sinDot
            }
            let word = pick(pool, p) { "pw:\($0.picture)" }
            let syl = word.first!
            let (right, wrong) = bottlesFor(syl.vowel, bottles)
            return build(
                kind: .potion, topic: topic, stage: stage, guided: false, instruction: .potionPicture,
                target: syl.bare(), targetSay: word.pointed, right: right, wrong: wrong, key: "pw:\(word.picture)",
                picture: word.picture, pictureWord: word.pointed, base: syl
            )
        }
        let letter = pick(Array(LabContent.potionLetters.unicodeScalars), p) { "pl:\(Character($0))" }
        let vowel = random.pick(LabVowel.allCases)
        let syl = potionSyl(letter, LabMark.forVowel(vowel)[0])
        let (right, wrong) = bottlesFor(vowel, bottles)
        return build(
            kind: .potion, topic: topic, stage: stage, guided: true, instruction: .potionSound,
            target: syl.bare(), targetSay: LabSpeech.syllable(syl), right: right, wrong: wrong,
            key: "pl:\(Character(letter))", base: syl
        )
    }

    // MARK: The dagesh

    private var dageshWords: [LabWord] {
        LabContent.syllableWords.filter { LabContent.dageshLetters.unicodeScalars.contains($0.first!.letter) && $0.first!.dagesh }
    }

    private func soundSyllable(_ topic: LabTopic, _ stage: Int, _ p: LabProgress) -> LabTask {
        let letter = pick(Array(LabContent.dageshLetters.unicodeScalars), p) { "dl:\(Character($0))" }
        let vowel = random.pick(LabVowel.allCases)
        let dagesh = random.bool()
        let target = LabSyllable(letter: letter, mark: random.pick(LabMark.forVowel(vowel)), dagesh: dagesh)
        let otherVowel = random.pick(LabVowel.allCases.filter { $0 != vowel })
        let other = LabSyllable(letter: letter, mark: random.pick(LabMark.forVowel(otherVowel)), dagesh: dagesh)
        return build(
            kind: .soundSyllable, topic: topic, stage: stage, guided: true, instruction: .dageshSound,
            target: "", targetSay: LabSpeech.syllable(target),
            right: [LabOption(target.text)],
            // The same vowel without (or with) the dot, and the same dot with another vowel.
            wrong: [LabOption(target.with(dagesh: !dagesh).text), LabOption(other.text)],
            key: "dl:\(Character(letter))"
        )
    }

    private func pictureSyllable(_ topic: LabTopic, _ stage: Int, _ p: LabProgress) -> LabTask {
        let word = pick(dageshWords, p) { "dw:\($0.picture)" }
        let syl = word.first!
        let other = syl.with(mark: LabMark.forVowel(random.pick(LabVowel.allCases.filter { $0 != syl.vowel }))[0])
        return build(
            kind: .pictureSyllable, topic: topic, stage: stage, guided: false, instruction: .dageshPicture,
            target: "", targetSay: word.pointed,
            right: [LabOption(syl.text)], wrong: [LabOption(syl.with(dagesh: false).text), LabOption(other.text)],
            key: "dw:\(word.picture)", picture: word.picture, pictureWord: word.pointed
        )
    }

    private func dageshPotion(_ topic: LabTopic, _ stage: Int, guided: Bool, _ p: LabProgress) -> LabTask {
        let word: LabWord? = guided ? nil : pick(dageshWords, p) { "dp:\($0.picture)" }
        let letter = word?.first?.letter ?? pick(Array(LabContent.dageshLetters.unicodeScalars), p) { "dp:\(Character($0))" }
        let vowel = word?.first?.vowel ?? random.pick(LabVowel.allCases)
        let dagesh = word != nil || random.bool()
        let syl = word?.first ?? LabSyllable(letter: letter, mark: random.pick(LabMark.forVowel(vowel)), dagesh: dagesh)
        let other = random.pick(LabVowel.allCases.filter { $0 != vowel })
        // Four bottles: the vowel with and without the dot, another vowel with and without it.
        let rightMark = syl.mark
        let otherMark = random.pick(LabMark.forVowel(other))
        let right = [bottle(rightMark, dagesh)]
        let wrong = [bottle(rightMark, !dagesh), bottle(otherMark, dagesh), bottle(otherMark, !dagesh)]
        return build(
            kind: .dageshPotion, topic: topic, stage: stage, guided: guided,
            instruction: guided ? .potionSound : .potionPicture,
            target: syl.bare(), targetSay: word?.pointed ?? LabSpeech.syllable(syl),
            right: right, wrong: wrong, key: word.map { "dp:\($0.picture)" } ?? "dp:\(Character(letter))",
            picture: word?.picture, pictureWord: word?.pointed, base: syl
        )
    }

    // MARK: The shva

    /// The shva part's words: no שׂ (taught in the next part, the shin and sin).
    private var shvaWords: [LabWord] { LabContent.shvaWords.filter { !$0.hasSin } }

    private func findShva(_ topic: LabTopic, _ stage: Int, _ p: LabProgress) -> LabTask {
        // A letter that has a shva in one of the words; the others are the same letter with a tsere (two dots side
        // by side, the look-alike), a segol or another vowel.
        let letters = shvaWords.flatMap { w in
            LabNikud.clusterScalars(w.pointed).filter { $0.contains(LabNikud.shva) }.map { $0[0] }
        }.filter { $0 != "\u{05DA}" }.distinctInOrder()
        let letter = pick(letters, p) { "fs:\(Character($0))" }
        let dagesh = "בגדכפת".unicodeScalars.contains(letter) && random.bool() && letter != "\u{05E8}"
        let dot: Unicode.Scalar? = letter == "\u{05E9}" ? LabNikud.shinDot : nil
        func s(_ mark: Unicode.Scalar) -> String {
            var out: [Unicode.Scalar] = [letter]
            if let dot { out.append(dot) }
            if dagesh { out.append(LabNikud.dagesh) }
            out.append(mark)
            return LabNikud.string(out)
        }
        let wrongMarks = [LabNikud.tsere, random.pick([LabNikud.segol, LabNikud.hirik, LabNikud.kamatz, LabNikud.patach])]
        return build(
            kind: .findShva, topic: topic, stage: stage, guided: true, instruction: .findShva,
            target: "", targetSay: nil,
            right: [LabOption(s(LabNikud.shva))], wrong: wrongMarks.map { LabOption(s($0)) }, key: "fs:\(Character(letter))"
        )
    }

    // MARK: The shin and sin

    /// A picture (its word said with the sound); two cards, שׁ and שׂ: the word's first letter. Each dot half the time.
    private func shinLetter(_ topic: LabTopic, _ stage: Int, _ guided: Bool, _ p: LabProgress) -> LabTask {
        let sin = random.bool()
        let dot = sin ? LabNikud.sinDot : LabNikud.shinDot
        let word = pick(LabContent.shinWords.filter { $0.firstDot == dot }, p) { "sh:\($0.picture)" }
        let other = sin ? LabNikud.shinDot : LabNikud.sinDot
        return build(
            kind: .pictureSyllable, topic: topic, stage: stage, guided: guided,
            instruction: guided ? .shinListen : .shinPicture,
            target: "", targetSay: word.pointed,
            right: [LabOption(LabNikud.string(["\u{05E9}", dot]))], wrong: [LabOption(LabNikud.string(["\u{05E9}", other]))],
            key: "sh:\(word.picture)", picture: word.picture, pictureWord: word.pointed
        )
    }

    /// A שׁ or שׂ word to read (said with the sound); three pictures, one of them a word with the other dot.
    private func shinWord(_ topic: LabTopic, _ stage: Int, _ guided: Bool, _ p: LabProgress) -> LabTask {
        let sin = random.bool()
        let words = LabContent.shinWords
        let target = pick(words.filter { ($0.firstDot == LabNikud.sinDot) == sin }, p) { "r:\($0.picture)" }
        let otherDot = random.shuffled(words.filter { $0.firstDot != target.firstDot })[0]
        let third = random.shuffled(words.filter { $0 != target && $0 != otherDot })[0]
        return readingTask(topic, stage, target, [otherDot, third], .wordPicture, listen: guided)
    }

    // MARK: Reading words and sentences

    private func wordPicture(
        _ topic: LabTopic, _ stage: Int, _ pool: [LabWord], _ p: LabProgress, kind: TaskKind, listen: Bool = false
    ) -> LabTask {
        let target = pick(pool, p) { "r:\($0.picture)" }
        let wrong = similarWords(target, pool, sameFirst: 2)
        return readingTask(topic, stage, target, wrong, kind, listen: listen)
    }

    private func readingWord(_ topic: LabTopic, _ stage: Int, _ p: LabProgress) -> LabTask {
        let level = stage + 1
        if level == 4 {
            let group = random.pick(LabContent.similar)
            let target = pick(group, p) { "r:\($0.picture)" }
            return readingTask(topic, stage, target, Array(random.shuffled(group.filter { $0 != target }).prefix(2)), .wordPicture, listen: false)
        }
        let pool = LabContent.reading[level] ?? []
        let target = pick(pool, p) { "r:\($0.picture)" }
        // Harder levels: choices that start with the same letter, so the first letter alone is not enough.
        let wrong: [LabWord]
        switch level {
        case 1:
            wrong = Array(random.shuffled(pool.filter { $0.plain.first != target.plain.first }).distinct { $0.plain.first }.prefix(2))
        case 2:
            wrong = similarWords(target, pool, sameFirst: 1)
        default:
            wrong = similarWords(target, pool, sameFirst: 2)
        }
        return readingTask(topic, stage, target, wrong, .wordPicture, listen: false)
    }

    /// Two other words: `sameFirst` of them with the target's first letter when there are such words.
    private func similarWords(_ target: LabWord, _ pool: [LabWord], sameFirst: Int) -> [LabWord] {
        let first = target.plain.first
        let same = random.shuffled((pool + LabContent.words).distinctInOrder()
            .filter { $0 != target && $0.plain.first == first && $0.picture != target.picture })
        var chosen = Array(same.prefix(sameFirst))
        let rest = random.shuffled(pool.filter { $0 != target && !chosen.contains($0) && $0.plain.first != first })
        chosen += rest.prefix(max(0, 2 - chosen.count))
        if chosen.count < 2 {
            chosen += random.shuffled(LabContent.words.filter { $0 != target && !chosen.contains($0) }).prefix(2 - chosen.count)
        }
        return chosen
    }

    private func readingTask(_ topic: LabTopic, _ stage: Int, _ target: LabWord, _ wrong: [LabWord], _ kind: TaskKind, listen: Bool) -> LabTask {
        let instruction: LabInstruction = listen ? .listenWord : (kind == .chunksPicture ? .chunks : .wordPicture)
        return build(
            kind: kind, topic: topic, stage: stage, guided: listen, instruction: instruction,
            target: kind == .chunksPicture ? LabNikud.readingChunks(target.pointed).joined(separator: Self.chunkGap) : target.pointed,
            targetSay: target.pointed,
            right: [pictureOption(target)], wrong: wrong.map(pictureOption), key: "r:\(target.picture)"
        )
    }

    /// Android "s:${pointed.hashCode()}": the sentence's item key, the same number on both platforms.
    static func sentenceKey(_ s: LabSentence) -> String { "s:\(LabJavaHash.of(s.pointed))" }

    private func sentence(_ topic: LabTopic, stage: Int, level: Int, _ p: LabProgress) -> LabTask {
        let pool = LabContent.sentences.filter { $0.level == level }
        let s = pick(pool, p) { Self.sentenceKey($0) }
        return build(
            kind: .sentencePicture, topic: topic, stage: stage, guided: false, instruction: .sentence,
            target: s.pointed, targetSay: s.pointed,
            right: [LabOption("", picture: LabContent.scenePicture(s.scene))],
            wrong: s.others.map { LabOption("", picture: LabContent.scenePicture($0)) },
            key: Self.sentenceKey(s)
        )
    }

    // MARK: The big challenge: a bit of everything, all alone

    private func challenge(_ index: Int, _ p: LabProgress) -> LabTask {
        let t = LabTopic.challenge
        switch index % 8 {
        case 0:
            return soundPicture(t, 0, false, LabVowel.allCases, p)
        case 7:
            // The shin and sin (for a child who had passed the shva before that part was added: once it is done).
            return p.done.contains(.shin) ? shinLetter(t, 0, false, p) : soundPicture(t, 0, false, LabVowel.allCases, p)
        case 1:
            return potion(t, 0, false, p, bottles: 5)
        case 2:
            return pictureSyllable(t, 0, p)
        case 3:
            return wordPicture(t, 0, p.done.contains(.shin) ? LabContent.shvaWords : shvaWords, p, kind: .wordPicture)
        case 4:
            return readingWord(t, 1, p)
        case 5:
            return readingWord(t, 3, p)
        default:
            return sentence(t, stage: 0, level: 3 + random.int(3), p)
        }
    }

    // MARK: Helpers

    private func pictureOption(_ w: LabWord) -> LabOption { LabOption(w.plain, picture: w.picture, say: w.pointed) }

    /// Picks from `pool`, weighting what the child missed and leaving out what was asked lately.
    private func pick<T>(_ pool: [T], _ p: LabProgress, key: (T) -> String) -> T {
        LabPick.pick(pool, recent: p.recent, items: p.items, random: &random, key: key)
    }

    /// Puts the right options and the wrong ones in a random order, with the (first) right one never in the same
    /// place three times running.
    private func build(
        kind: TaskKind, topic: LabTopic, stage: Int, guided: Bool, instruction: LabInstruction,
        target: String, targetSay: String?, right: [LabOption], wrong: [LabOption], key: String,
        picture: String? = nil, pictureWord: String? = nil, base: LabSyllable? = nil
    ) -> LabTask {
        let all = right + wrong
        let order = LabPick.order(count: all.count, lastAnswers: &lastAnswers, random: &random)
        let options = order.map { all[$0] }
        let correct = Set(order.enumerated().filter { $0.element < right.count }.map(\.offset))
        return LabTask(
            kind: kind, topic: topic, stage: stage, guided: guided, instruction: instruction, target: target,
            targetSay: targetSay, options: options, correct: correct, key: key,
            picture: picture, pictureWord: pictureWord, base: base
        )
    }
}

/// The weighted pick and the answer's place, shared by both courses (Android LabTaskMaker.pick/build and
/// EnTaskMaker's copies of them).
enum LabPick {
    static func pick<T>(
        _ pool: [T], recent: [String], items: [String: ItemStats], random: inout MagicLabRandom, key: (T) -> String
    ) -> T {
        precondition(!pool.isEmpty)
        var fresh = pool.filter { !recent.contains(LabSafeKey.of(key($0))) }
        if fresh.isEmpty { fresh = pool }
        let weights = fresh.map { item -> Double in
            let s = items[LabSafeKey.of(key(item))] ?? ItemStats()
            return (1.0 + 2.0 * Double(s.missed)) / (1.0 + 0.25 * Double(s.seen))
        }
        var r = random.double() * weights.reduce(0, +)
        for (i, w) in weights.enumerated() {
            r -= w
            if r <= 0 { return fresh[i] }
        }
        return fresh[fresh.count - 1]
    }

    /// A random order of `count` options where option 0 (the first right one) is never in the same place three
    /// times running. `lastAnswers` keeps the last two places.
    static func order(count: Int, lastAnswers: inout [Int], random: inout MagicLabRandom) -> [Int] {
        let indices = Array(0 ..< count)
        var order = random.shuffled(indices)
        func stuck(_ pos: Int) -> Bool { lastAnswers.count >= 2 && lastAnswers.allSatisfy { $0 == pos } }
        for _ in 0 ..< 6 {
            if stuck(order.firstIndex(of: 0) ?? 0) { order = random.shuffled(indices) }
        }
        let pos = order.firstIndex(of: 0) ?? 0
        if stuck(pos) && count > 1 {
            // Still in the same place (likely with two cards): swap it with another place.
            let other = random.pick(indices.filter { $0 != pos })
            order[pos] = order[other]
            order[other] = 0
        }
        lastAnswers.append(order.firstIndex(of: 0) ?? 0)
        while lastAnswers.count > 2 { lastAnswers.removeFirst() }
        return order
    }
}
