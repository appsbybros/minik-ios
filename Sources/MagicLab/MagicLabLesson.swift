import Foundation

// Minik's lessons in the Hebrew Magic Lab. Android magiclab/LabLesson.kt.

/// Minik's sentences in a lesson (each is a string in every language; MagicLabCopy gives their texts).
enum LessonLine: Hashable, Sendable, CaseIterable {
    case intro, same, vav, yourTurn, dagesh, withoutDot, withDot, shva, mixed, potions, words, sentences, challenge
    case shin, dotRight, dotLeft
}

/// One step of Minik's lesson.
enum LessonStep: Hashable, Sendable {
    /// Minik says a sentence (in the bubble and aloud, in the app's language).
    case say(LessonLine)
    /// The letter alone, then the wand drops the mark in, and the voice says the new sound (`sound` nil: none).
    case letter(bare: String, full: String, sound: String?)
    /// The letter as it is (no drop), with its sound (the dagesh lesson: "without the dot").
    case plain(text: String, sound: String?)
    /// A word's picture with the pointed word under it, said aloud.
    case picture(LabWord)
    /// A whole word or sentence in the letter card and its picture beside it, said aloud.
    case reading(text: String, picture: String)

    var isSay: Bool {
        if case .say = self { return true }
        return false
    }
}

/// Minik's lesson for each topic (one animated template: the letter, the wand, the mark dropping in, its sound and a
/// word with a picture), and what its two cards show at each step.
enum LabLesson {
    static func build(_ topic: LabTopic, random: inout MagicLabRandom) -> [LessonStep] {
        var steps: [LessonStep] = []
        func say(_ line: LessonLine) { steps.append(.say(line)) }
        func letter(_ syllable: String) {
            guard let syl = LabNikud.firstSyllable(syllable) else { return }
            steps.append(.letter(bare: syl.bare(keepDagesh: true), full: syl.text, sound: LabSpeech.syllable(syl)))
        }
        switch topic {
        case .vowelA, .vowelI, .vowelO, .vowelE, .vowelU:
            say(.intro)
            for e in LabContent.teach[topic] ?? [] {
                if e.sameSound { say(.same) }
                if e.onVav { say(.vav) }
                letter(e.syllable)
                steps.append(.picture(e.word))
            }
        case .mixed:
            say(.mixed)
            for s in ["לָ", "לִ", "לוֹ", "לֶ", "לוּ"] { letter(LabNikud.normalize(s)) }
        case .potions:
            say(.potions)
            letter("סָ")
            letter("סוּ")
        case .dagesh:
            say(.dagesh)
            for pair in LabContent.dageshTeach {
                guard let syl = LabNikud.firstSyllable(pair.syllable) else { continue }
                let soft = syl.with(dagesh: false)
                say(.withoutDot)
                steps.append(.plain(text: soft.text, sound: LabSpeech.syllable(soft)))
                say(.withDot)
                steps.append(.letter(bare: soft.text, full: syl.text, sound: LabSpeech.syllable(syl)))
                steps.append(.picture(pair.word))
            }
        case .shva:
            say(.shva)
            for word in LabContent.shvaTeach {
                guard let cluster = LabNikud.clusterScalars(word.pointed).first(where: { $0.contains(LabNikud.shva) }) else { continue }
                // The shva is never said alone: the letter gets it, then the whole word is said.
                steps.append(.letter(
                    bare: LabNikud.string(cluster.filter { $0 != LabNikud.shva }), full: LabNikud.string(cluster), sound: nil
                ))
                steps.append(.picture(word))
            }
        case .shin:
            say(.shin)
            for pair in LabContent.shinTeach {
                say(LabNikud.contains(pair.syllable, LabNikud.sinDot) ? .dotLeft : .dotRight)
                // The letter with its vowel, then the wand drops the dot onto it; its sound (none with a shva).
                let bare = LabNikud.string(pair.syllable.unicodeScalars.filter { $0 != LabNikud.sinDot && $0 != LabNikud.shinDot })
                steps.append(.letter(bare: bare, full: pair.syllable, sound: LabNikud.firstSyllable(pair.syllable).map { LabSpeech.syllable($0) }))
                steps.append(.picture(pair.word))
            }
        case .words:
            say(.words)
            for w in random.shuffled((LabContent.reading[1] ?? []).filter(\.simple)).prefix(2) {
                steps.append(.reading(text: w.pointed, picture: w.picture))
            }
        case .sentences:
            say(.sentences)
            if let s = LabContent.sentences.first(where: { $0.level == 1 }) {
                steps.append(.reading(text: s.pointed, picture: LabContent.scenePicture(s.scene)))
            }
        case .challenge:
            say(.challenge)
        }
        say(.yourTurn)
        return steps
    }

    /// The text on the letter card during step `i`: the last letter, sound or reading shown (nil before one).
    static func letterAt(_ steps: [LessonStep], _ i: Int) -> String? {
        var k = min(i, steps.count - 1)
        while k >= 0 {
            switch steps[k] {
            case .letter(_, let full, _): return full
            case .plain(let text, _): return text
            case .reading(let text, _): return text
            default: break
            }
            k -= 1
        }
        return nil
    }

    /// The picture beside the letter during step `i`: only a step's own example (a word's picture, a reading's
    /// drawing). A new letter or sound clears it at once, and so does Minik's sentence before a new sound; only the
    /// sentence that ends the lesson keeps the last picture (the owner, 2026-12-14).
    static func pictureAt(_ steps: [LessonStep], _ i: Int) -> String? {
        guard i >= 0, i < steps.count else { return nil }
        switch steps[i] {
        case .picture(let word): return word.picture
        case .reading(_, let picture): return picture
        case .say:
            let more = steps.dropFirst(i + 1).contains { !$0.isSay }
            return more || i == 0 ? nil : pictureAt(steps, i - 1)
        default:
            return nil
        }
    }

    /// The word said when the child taps the picture card during step `i` (the picture's own word).
    static func pictureWordAt(_ steps: [LessonStep], _ i: Int) -> String? {
        guard pictureAt(steps, i) != nil else { return nil }
        var k = i
        while k >= 0 {
            switch steps[k] {
            case .picture(let word): return word.pointed
            case .reading(let text, _): return text
            default: break
            }
            k -= 1
        }
        return nil
    }
}
