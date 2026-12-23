import Foundation

// Android res/values*/toy_store_strings.xml and ToyStoreFragment's speech helpers (numberWord,
// orderPhrase, instructionText), ported from Android 6052005. The catalogue keys are
// identifiers ("toyStore.done") so they never clash with the app's other "Done" or with the
// Letter Bridge port; interpolation makes the specifiers ("toyStore.costs %@").

/// The Toy Store's texts in one interface language.
struct ToyStoreCopy {
    let locale: InterfaceLocaleID

    var title: String { locale.text("toyStore.title") }
    /// The menu card's label (two lines, as on Android: "Toy\nStore").
    var menu: String { locale.text("toyStore.menu") }
    var help: String { locale.text("toyStore.help") }
    var place: String { locale.text("toyStore.place") }
    var done: String { locale.text("toyStore.done") }
    var pay: String { locale.text("toyStore.pay") }
    var tapCoins: String { locale.text("toyStore.tapCoins") }
    var youSelected: String { locale.text("toyStore.youSelected") }
    var onlyOrder: String { locale.text("toyStore.onlyOrder") }
    var rightCount: String { locale.text("toyStore.rightCount") }
    var wellDone: String { locale.text("toyStore.wellDone") }
    var tapChange: String { locale.text("toyStore.tapChange") }
    var changeLabel: String { locale.text("toyStore.changeLabel") }
    var hearInstructions: String { locale.text("toyStore.hearInstructions") }
    var skip: String { locale.text("Skip") }
    var close: String { locale.text("Close") }
    var levelUpTitle: String { locale.text("Level up!") }

    func costs(_ price: String) -> String { locale.text("toyStore.costs \(price)") }
    func need(_ order: String) -> String { locale.text("toyStore.need \(order)") }
    func wrongPay(_ given: String, _ price: String) -> String { locale.text("toyStore.wrongPay \(given) \(price)") }
    func paidWith(_ paid: String, _ price: String) -> String { locale.text("toyStore.paidWith \(paid) \(price)") }
    func wrongChange(_ price: String, _ given: String, _ sum: String, _ paid: String) -> String {
        locale.text("toyStore.wrongChange \(price) \(given) \(sum) \(paid)")
    }
    func changeRight(_ paid: String, _ price: String, _ change: String) -> String {
        locale.text("toyStore.changeRight \(paid) \(price) \(change)")
    }
    /// toy_store_change_equation (Android a4bbf98): the subtraction without the praise, said when the
    /// parents turned the encouragement messages off ("20 minus 15 equals 5.").
    func changeEquation(_ paid: String, _ price: String, _ change: String) -> String {
        locale.text("toyStore.changeEquation \(paid) \(price) \(change)")
    }
    func listTwo(_ first: String, _ second: String) -> String { locale.text("toyStore.listTwo \(first) \(second)") }
    func listThree(_ first: String, _ second: String, _ third: String) -> String {
        locale.text("toyStore.listThree \(first) \(second) \(third)")
    }
    func coin(_ value: Int) -> String { locale.text("toyStore.coin \(value)") }
    func stars(_ count: Int) -> String { locale.text("toyStore.stars \(count)") }
    func inBasket(_ toy: String) -> String { locale.text("toyStore.inBasket \(toy)") }
    /// plus_game_level_up: "Awesome! You're moving up to level 2!" (a no-break space before the number).
    func levelUp(_ level: Int) -> String { locale.text("toyStore.levelUp \(level)") }

    /// The plurals toy_store_toy_<id>: "2 dolls". Hebrew is built in code (ToyStoreHebrewNumbers).
    func toy(_ id: String, count: Int) -> String {
        switch id {
        case "doll": return locale.text("toyStore.toy.doll \(count)")
        case "car": return locale.text("toyStore.toy.car \(count)")
        case "teddy": return locale.text("toyStore.toy.teddy \(count)")
        case "ball": return locale.text("toyStore.toy.ball \(count)")
        case "train": return locale.text("toyStore.toy.train \(count)")
        case "block": return locale.text("toyStore.toy.block \(count)")
        case "robot": return locale.text("toyStore.toy.robot \(count)")
        case "duck": return locale.text("toyStore.toy.duck \(count)")
        case "drum": return locale.text("toyStore.toy.drum \(count)")
        case "boat": return locale.text("toyStore.toy.boat \(count)")
        default: return String(count)
        }
    }
}

/// What the store says and writes, in the screen's language and in the spoken one. The store says
/// its explanations (`spoken`) in the language the child learns (Android f885564, GameVoice.spoken:
/// "באנגלית כל משחק מדבר אנגלית"): a child who learns English hears English on any screen, a child who
/// learns Hebrew on a Hebrew screen hears Hebrew (the recorded Hila clips, then the system voice). But a
/// child who learns Hebrew on a screen in another language hears the explanations in the screen's
/// language and only what is taught (`taught`: the toys counted into the basket, a coin's value) in
/// Hebrew (the owner, 2026-12-22: "אם זה הסבר זה צריך להיות באנגלית"; Android 1.25.8).
struct ToyStoreSpeech {
    let screen: InterfaceLocaleID
    let spoken: InterfaceLocaleID
    /// The language of what is taught: the learned one (Hebrew or English).
    let taught: InterfaceLocaleID

    init(screen: InterfaceLocaleID, spoken: InterfaceLocaleID, taught: InterfaceLocaleID? = nil) {
        self.screen = screen
        self.spoken = spoken
        self.taught = taught ?? spoken
    }

    /// Android GameVoice.spoken with explainsInScreenLanguage: the explanations in Hebrew for a child who
    /// learns Hebrew on a Hebrew screen, in the screen's language (or English with no voice for it) on
    /// another screen, in English for every other child; what is taught in the learned language.
    init(screen: InterfaceLocaleID, learnsHebrew: Bool) {
        let learned: InterfaceLocaleID = learnsHebrew ? .hebrew : .english
        let explainsOnScreen = CatchGameVoice.explainsInScreenLanguage(learnsHebrew: learnsHebrew, screen: screen)
        self.init(screen: screen, spoken: explainsOnScreen ? Self.spokenLocale(for: screen) : learned, taught: learned)
    }

    /// A number the child is taught (a toy counted into the basket, a tapped coin), in `taught`.
    func taughtNumberWord(_ n: Int) -> String {
        taught == .hebrew ? ToyStoreHebrewNumbers.counting(n) : String(n)
    }

    /// The screen's language when a voice can say it, otherwise English (as on Android). The store speaks the
    /// learned language (f885564), except to a child who learns Hebrew on another screen (1.25.8); the catch
    /// games, Big · Small · Equal and the Cinema say their screen sentences in this language.
    static func spokenLocale(for screen: InterfaceLocaleID) -> InterfaceLocaleID {
        switch screen {
        case .english, .hebrew:
            return screen
        default:
            let tag = screen.rawValue
            let code = MinikSpeechVoice.languageCode(tag) ?? tag
            if MinikSpeechVoice.voice(for: tag) != nil || MinikSpeechVoice.voice(for: code) != nil {
                return screen
            }
            return .english
        }
    }

    var screenCopy: ToyStoreCopy { ToyStoreCopy(locale: screen) }
    var spokenCopy: ToyStoreCopy { ToyStoreCopy(locale: spoken) }

    /// A number as spoken: Hebrew number words (the feminine counting form), otherwise the digits.
    func numberWord(_ n: Int) -> String {
        spoken == .hebrew ? ToyStoreHebrewNumbers.counting(n) : String(n)
    }

    /// "שתי בובות", "3 cars": `count` of `toy` in the spoken language, or the screen's for `forSpeech` false.
    func orderPhrase(_ toy: ToyStoreToy, count: Int, forSpeech: Bool) -> String {
        let locale = forSpeech ? spoken : screen
        if locale == .hebrew { return ToyStoreHebrewNumbers.withNoun(count, toy: toy) }
        return ToyStoreCopy(locale: locale).toy(toy.id, count: count)
    }

    /// The instruction the speaker button and every new stage say. `full` false (a4bbf98: a stage
    /// already explained on this level) says only what changes from round to round: the order
    /// ("2 dolls and 3 cars."), or the price ("The package costs 7." / "Minik paid 20. The package costs 15.").
    func instruction(for round: ToyStoreRound, stage: ToyStoreStage, full: Bool = true) -> String {
        let copy = spokenCopy
        if stage == .count {
            let items = round.order.map { orderPhrase($0.toy, count: $0.count, forSpeech: true) }
            let list: String
            if spoken == .hebrew {
                list = ToyStoreHebrewNumbers.list(items)
            } else if items.count == 1 {
                list = items[0]
            } else if items.count == 2 {
                list = copy.listTwo(items[0], items[1])
            } else {
                list = copy.listThree(items[0], items[1], items[2])
            }
            return full ? copy.help + " " + list + ". " + copy.place : list + "."
        }
        if let paidWith = round.paidWith {
            return copy.paidWith(numberWord(paidWith), numberWord(round.price)) + (full ? " " + copy.tapChange : "")
        }
        return copy.costs(numberWord(round.price)) + (full ? " " + copy.tapCoins : "")
    }

    /// The instruction as it is said: in Hebrew one sentence at a time, each from its own recording
    /// (a clause is one recording), the order list from parts of recordings (`listClipKeys`);
    /// in other languages the whole instruction at once.
    func spokenInstruction(for round: ToyStoreRound, stage: ToyStoreStage, full: Bool = true) -> [InterfaceSpeechSentence] {
        guard spoken == .hebrew else {
            return [InterfaceSpeechSentence(text: instruction(for: round, stage: stage, full: full))]
        }
        let copy = spokenCopy
        let sentences: [InterfaceSpeechSentence]
        if stage == .count {
            let items = round.order.map { orderPhrase($0.toy, count: $0.count, forSpeech: true) }
            let list = InterfaceSpeechSentence(text: ToyStoreHebrewNumbers.list(items) + ".", clipKeys: Self.listClipKeys(items))
            sentences = full ? [InterfaceSpeechSentence(text: copy.help), list, InterfaceSpeechSentence(text: copy.place)] : [list]
        } else if let paidWith = round.paidWith {
            let paid = InterfaceSpeechSentence(text: copy.paidWith(numberWord(paidWith), numberWord(round.price)))
            sentences = full ? [paid, InterfaceSpeechSentence(text: copy.tapChange)] : [paid]
        } else {
            let costs = InterfaceSpeechSentence(text: copy.costs(numberWord(round.price)))
            sentences = full ? [costs, InterfaceSpeechSentence(text: copy.tapCoins)] : [costs]
        }
        return sentences
    }

    /// The recorded parts a Hebrew order list of two or three kinds is said from (tools/hebrew-speech,
    /// toy_store_part_keys): "A ו-B." is A cut before the ו of a sentence that goes on, then "וB."
    /// cut from inside a sentence; "A, B ו-C." is A up to the comma's pause, B from after it, then "וC.".
    /// Nil for one kind: "שתי בובות." has a recording of its own.
    static func listClipKeys(_ items: [String]) -> [String]? {
        switch items.count {
        case 2:
            return ["toystore list before and " + items[0], "toystore list end ו" + items[1]]
        case 3:
            return ["toystore list before comma " + items[0], "toystore list middle " + items[1], "toystore list end ו" + items[2]]
        default:
            return nil
        }
    }

    /// A wrong Pay as it is said: in Hebrew "בחרתם X, החבילה עולה Y." from its two halves, each cut out
    /// of a whole sentence at the comma's pause (all of them would be some 350 recordings).
    func spokenWrongPayment(_ round: ToyStoreRound, given: Int) -> InterfaceSpeechSentence {
        let text = wrongPayment(round, given: given)
        guard spoken == .hebrew, round.paidWith == nil else { return InterfaceSpeechSentence(text: text) }
        return InterfaceSpeechSentence(text: text, clipKeys: [
            "toystore wrong pay chose בחרתם " + numberWord(given),
            "toystore wrong pay costs החבילה עולה " + numberWord(round.price)
        ])
    }

    /// A wrong Done: the first order line that is off, or the toys that are not in the order.
    func wrongCount(_ round: ToyStoreRound, check: ToyStoreCountCheck) -> String {
        if let index = check.wrongLines.first {
            let line = round.order[index]
            return spokenCopy.need(orderPhrase(line.toy, count: line.count, forSpeech: true))
        }
        return spokenCopy.onlyOrder
    }

    /// A wrong Pay: change is counted up from the price, as a shopkeeper does ("15 and 3 make 18, not 20.").
    func wrongPayment(_ round: ToyStoreRound, given: Int) -> String {
        if let paidWith = round.paidWith {
            return spokenCopy.wrongChange(numberWord(round.price), numberWord(given), numberWord(round.price + given), numberWord(paidWith))
        }
        return spokenCopy.wrongPay(numberWord(given), numberWord(round.price))
    }

    /// The celebration: a change round says the subtraction it was ("20 minus 15 equals 5. Well done!").
    /// With the parents' encouragement messages off (a4bbf98) there is no praise: a change round says
    /// only the subtraction, any other round nothing.
    func celebration(_ round: ToyStoreRound, encouragement: Bool = true) -> String {
        if let paidWith = round.paidWith {
            let values = (numberWord(paidWith), numberWord(round.price), numberWord(paidWith - round.price))
            return encouragement
                ? spokenCopy.changeRight(values.0, values.1, values.2)
                : spokenCopy.changeEquation(values.0, values.1, values.2)
        }
        return encouragement ? spokenCopy.wellDone : ""
    }

    /// "You counted right!" after a right Done; nothing with the encouragement messages off (a4bbf98).
    func rightCount(encouragement: Bool) -> String {
        encouragement ? spokenCopy.rightCount : ""
    }
}
