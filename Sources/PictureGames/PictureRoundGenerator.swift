import Foundation

/// Makes the rounds of one picture game in one language, Android PictureRoundGenerator: four cards,
/// exactly one right. The child's tier comes from the right answers so far (PictureGameProgress): tier 0
/// asks only about the easiest content, each tier unlocks harder content (and, in Rhymes, wrong cards
/// that sound closer). A round never asks about the same thing as one of the last few rounds
/// (`memory(unlocked:)`: in Opposites half of the unlocked pairs, since 2026-12-30).
struct PictureRoundGenerator {
    static let options = 4
    static let maxTier = 2
    /// How many recent rounds' subjects are not asked about again (Opposites: `memory(unlocked:)`).
    static let memory = 3
    /// The most recent rounds' subjects kept for `memory(unlocked:)`.
    static let keptKeys = 24
    /// The share of rounds whose wrong cards are as hard as the child's tier allows (the rest are easier).
    static let ownTierShare = 0.7
    /// The share of rounds about the child's newest tier (the rest about anything unlocked).
    static let newestShare = 0.5

    let game: PictureGame
    let language: PictureGameLanguage
    private var random: PictureGameRandom
    private var recentKeys: [String] = []
    private var lastPrompt: String?

    init(game: PictureGame, language: PictureGameLanguage, random: PictureGameRandom = PictureGameRandom()) {
        self.game = game
        self.language = language
        self.random = random
    }

    mutating func next(tier: Int) -> PictureRound {
        let t = min(max(tier, 0), Self.maxTier)
        let round: PictureRound
        switch game {
        case .rhymes: round = rhymeRound(tier: t)
        case .opposites: round = oppositeRound(tier: t)
        case .oddOneOut: round = oddRound(tier: t)
        }
        recentKeys.append(round.key)
        while recentKeys.count > Self.keptKeys {
            recentKeys.removeFirst()
        }
        lastPrompt = round.prompt?.picture ?? round.answerWord.picture
        return round
    }

    // MARK: Random draws (Kotlin's nextFloat, nextInt, nextBoolean, random() and shuffled()).

    private mutating func nextUnit() -> Double {
        Double(random.next() >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }

    private mutating func nextInt(_ bound: Int) -> Int {
        precondition(bound > 0, "An empty range")
        return Int(random.next() % UInt64(bound))
    }

    private mutating func nextBool() -> Bool {
        random.next() & 1 == 1
    }

    private mutating func element<T>(_ list: [T]) -> T {
        list[nextInt(list.count)]
    }

    private mutating func shuffled<T>(_ list: [T]) -> [T] {
        var items = list
        var index = items.count - 1
        while index > 0 {
            let other = nextInt(index + 1)
            if other != index {
                items.swapAt(index, other)
            }
            index -= 1
        }
        return items
    }

    /// The difficulty of this round's wrong cards: the child's tier most of the time, sometimes an easier one.
    private mutating func roundTier(_ tier: Int) -> Int {
        if tier == 0 {
            return tier
        }
        if nextUnit() < Self.ownTierShare {
            return tier
        }
        return nextInt(tier)
    }

    /// How many of the last rounds' subjects a round does not ask about again, when `unlocked` subjects can
    /// be asked. Opposites: half of them (37 pairs since 2026-12-30; with only the last 3 remembered, a
    /// tier-0 child met the same pair again after four rounds). Rhymes and Odd One Out keep `memory`.
    func memory(unlocked: Int) -> Int {
        game == .opposites ? min(max(unlocked / 2, Self.memory), Self.keptKeys) : Self.memory
    }

    /// What the round asks about: anything unlocked at the child's `tier` (its own tier and the easier
    /// ones), the newest tier half of the time, and never what one of the last `memory(unlocked:)`
    /// rounds asked about.
    private mutating func pick<T>(_ all: [T], tier: Int, tierOf: (T) -> Int, keyOf: (T) -> String) -> T {
        let unlocked = all.filter { tierOf($0) <= tier }
        let newest = unlocked.filter { tierOf($0) == tier }
        var pool = unlocked
        if !newest.isEmpty {
            if nextUnit() < Self.newestShare {
                pool = newest
            }
        }
        let recent = Array(recentKeys.suffix(memory(unlocked: unlocked.count)))
        let lastKey = recentKeys.last
        var candidates = pool.filter { !recent.contains(keyOf($0)) }
        if candidates.isEmpty {
            candidates = unlocked.filter { !recent.contains(keyOf($0)) }
        }
        if candidates.isEmpty {
            candidates = unlocked.filter { keyOf($0) != lastKey }
        }
        if candidates.isEmpty {
            candidates = unlocked
        }
        return element(candidates)
    }

    private mutating func place(right: PictureWord, wrong: [PictureWord]) -> (options: [PictureWord], answer: Int) {
        let answer = nextInt(Self.options)
        var options = shuffled(wrong)
        options.insert(right, at: min(answer, options.count))
        return (options, answer)
    }

    // MARK: Rhymes.

    static func rhymeKey(_ family: RhymeFamily) -> String { "rhyme:\(family.sound)" }

    private mutating func rhymeRound(tier: Int) -> PictureRound {
        let families = RhymeBank.families(language)
        let playable = families.filter { family in
            family.words.contains(where: { $0.answer }) && family.words.count >= 2
        }
        let family = pick(playable, tier: tier, tierOf: { $0.tier }, keyOf: { Self.rhymeKey($0) })
        let t = roundTier(tier)
        // The word at the top, then a different word of the family that the child can recognise.
        let words = family.words
        let prompts = words.indices.filter { p in
            words.indices.contains(where: { q in q != p && words[q].answer })
        }
        let previous = lastPrompt
        let fresh = prompts.filter { words[$0].picture != previous }
        let promptIndex = element(fresh.isEmpty ? prompts : fresh)
        let rightIndex = element(words.indices.filter { words[$0].answer && $0 != promptIndex })
        let wrong = rhymeDistractors(family: family, tier: t, families: families)
        let placed = place(right: words[rightIndex].pictureWord, wrong: wrong)
        return PictureRound(game: game, prompt: words[promptIndex].pictureWord, options: placed.options,
                            answer: placed.answer, key: Self.rhymeKey(family), tier: family.tier)
    }

    private struct RhymeOption {
        let family: RhymeFamily
        let words: [RhymeWord]
    }

    /// Three wrong cards from three other families (so no two cards rhyme with each other either), never a
    /// picture that could also be heard as a rhyme of the family. Tier 0: none has the same stressed vowel;
    /// tier 1: at most one does; tier 2: at least one does when there is one ("dog" against "fox" and "clock").
    private mutating func rhymeDistractors(family: RhymeFamily, tier: Int, families: [RhymeFamily]) -> [PictureWord] {
        // Pictures of the easier families, so a young child knows every card.
        let known = families.filter { $0.tier <= max(tier, 1) }
        let others: [RhymeOption] = known.filter { $0.sound != family.sound }
            .map { other in
                RhymeOption(family: other, words: other.words.filter { $0.answer && !$0.alsoHeardAs.contains(family.sound) })
            }
            .filter { !$0.words.isEmpty }
        let sameVowel = shuffled(others.filter { $0.family.vowel == family.vowel })
        let otherVowel = shuffled(others.filter { $0.family.vowel != family.vowel })
        var picked: [RhymeOption]
        switch tier {
        case 0:
            picked = Array(otherVowel.prefix(3))
        case 1:
            let close = nextBool() ? 1 : 0
            picked = Array((Array(sameVowel.prefix(close)) + otherVowel).prefix(3))
        default:
            let rest = shuffled(Array(sameVowel.dropFirst()) + otherVowel)
            picked = Array((Array(sameVowel.prefix(1)) + rest).prefix(3))
        }
        let pickedSounds = Set(picked.map { $0.family.sound })
        let filler = shuffled(others.filter { !pickedSounds.contains($0.family.sound) })
        picked = Array((picked + filler).prefix(3))
        var cards: [PictureWord] = []
        for option in picked {
            cards.append(element(option.words).pictureWord)
        }
        return cards
    }

    // MARK: Opposites.

    private mutating func oppositeRound(tier: Int) -> PictureRound {
        let pair = pick(OppositeBank.pairs, tier: tier, tierOf: { $0.tier }, keyOf: { "opposite:\($0.id)" })
        let previous = lastPrompt
        let fresh = pair.pictures.filter { $0 != previous }
        let promptPicture = element(fresh.isEmpty ? pair.pictures : fresh)
        let rightPicture = pair.other(promptPicture)
        // Three wrong cards from three other pairs of other groups: none is an opposite of the top picture,
        // and no two of the cards are opposites of each other.
        let wrongPairs = Array(shuffled(OppositeBank.pairs.filter { $0.group != pair.group }).prefix(3))
        var wrong: [PictureWord] = []
        for other in wrongPairs {
            let picture = element(other.pictures)
            wrong.append(PictureWord(picture: picture, word: other.word(for: picture, language: language)))
        }
        let placed = place(right: PictureWord(picture: rightPicture, word: pair.word(for: rightPicture, language: language)),
                           wrong: wrong)
        return PictureRound(
            game: game,
            prompt: PictureWord(picture: promptPicture, word: pair.word(for: promptPicture, language: language)),
            options: placed.options, answer: placed.answer, key: "opposite:\(pair.id)", tier: pair.tier
        )
    }

    // MARK: Odd One Out.

    private mutating func oddRound(tier: Int) -> PictureRound {
        let set = pick(OddOneOutBank.sets, tier: tier, tierOf: { $0.tier }, keyOf: { "odd:\($0.id)" })
        let members = Array(shuffled(set.members).prefix(3))
        let previous = lastPrompt
        let fresh = set.intruders.filter { $0 != previous }
        let intruder = element(fresh.isEmpty ? set.intruders : fresh)
        let language = self.language
        let placed = place(
            right: PictureWord(picture: intruder, word: OddOneOutBank.word(for: intruder, language: language)),
            wrong: members.map { PictureWord(picture: $0, word: OddOneOutBank.word(for: $0, language: language)) }
        )
        return PictureRound(game: game, prompt: nil, options: placed.options, answer: placed.answer,
                            key: "odd:\(set.id)", tier: set.tier)
    }
}

/// SplitMix64: the games' own random numbers, so a seed (the tests, the QA scenes) gives the same rounds.
struct PictureGameRandom: RandomNumberGenerator {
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
}
