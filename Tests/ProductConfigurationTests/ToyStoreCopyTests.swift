import XCTest
@testable import MinikPlus

/// The Toy Store's catalogue entries and the sentences ToyStoreFragment builds (instructionText,
/// orderPhrase, the wrong-answer and celebration lines), as the Hebrew and English voices say them.
final class ToyStoreCopyTests: XCTestCase {
    private func toy(_ id: String) -> ToyStoreToy { ToyStoreToys.byID(id)! }

    /// In a right-to-left language String(localized:) wraps each word it fills in (here the Hebrew
    /// number words) in the invisible isolates U+2068 and U+2069. They are never said, and the clip
    /// lookup (HebrewRecordedSpeech.key) drops them, so these tests compare the words alone.
    private func said(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) }))
    }

    private var countRound: ToyStoreRound {
        ToyStoreRound(
            level: 2,
            order: [ToyStoreOrderLine(toy: toy("doll"), count: 2, onShelf: 4), ToyStoreOrderLine(toy: toy("car"), count: 3, onShelf: 5)],
            extras: [], price: 7, slots: 2
        )
    }

    private var changeRound: ToyStoreRound {
        ToyStoreRound(level: 7, order: [], extras: [], price: 15, slots: 1, coins: ToyStoreRules.withTen, paidWith: 20)
    }

    func testEveryLanguageHasEveryText() {
        for locale in InterfaceLocaleID.allCases {
            let copy = ToyStoreCopy(locale: locale)
            let texts = [copy.title, copy.menu, copy.help, copy.place, copy.done, copy.pay, copy.tapCoins,
                         copy.youSelected, copy.onlyOrder, copy.rightCount, copy.wellDone, copy.tapChange,
                         copy.changeLabel, copy.hearInstructions, copy.costs("7"), copy.need("x"),
                         copy.wrongPay("1", "2"), copy.paidWith("1", "2"), copy.wrongChange("1", "2", "3", "4"),
                         copy.changeRight("1", "2", "3"), copy.changeEquation("1", "2", "3"), copy.listTwo("a", "b"), copy.listThree("a", "b", "c"),
                         copy.coin(5), copy.stars(2), copy.inBasket("x"), copy.levelUp(2)]
            for text in texts {
                XCTAssertFalse(text.hasPrefix("toyStore."), "\(locale.rawValue): \(text)")
                XCTAssertFalse(text.contains("%"), "\(locale.rawValue): \(text)")
            }
            for t in ToyStoreToys.all {
                for n in [1, 2, 3, 5, 6] {
                    let phrase = copy.toy(t.id, count: n)
                    XCTAssertFalse(phrase.hasPrefix("toyStore.") || phrase.contains("%"), "\(locale.rawValue) \(t.id) \(n): \(phrase)")
                }
            }
        }
    }

    func testHebrewTexts() {
        let copy = ToyStoreCopy(locale: .hebrew)
        XCTAssertEqual("חנות הצעצועים של מיניק", copy.title)
        XCTAssertEqual("חנות\nהצעצועים", copy.menu)
        XCTAssertEqual("סיימתי", copy.done)
        XCTAssertEqual("תשלום", copy.pay)
        XCTAssertEqual("עודף:", copy.changeLabel)
        XCTAssertEqual("מטבע של 10", copy.coin(10))
        XCTAssertEqual("2 מתוך 3 כוכבים לרמה הבאה", copy.stars(2))
        // plus_game_level_up keeps a no-break space before the number.
        XCTAssertEqual("מעולה! עליתם לרמה\u{00A0}6!", copy.levelUp(6))
        XCTAssertEqual("שתי בובות", copy.toy("doll", count: 2))
    }

    func testEnglishTexts() {
        let copy = ToyStoreCopy(locale: .english)
        XCTAssertEqual("Minik's Toy Store", copy.title)
        XCTAssertEqual("Toy\nStore", copy.menu)
        XCTAssertEqual("Coin 5", copy.coin(5))
        XCTAssertEqual("1 doll", copy.toy("doll", count: 1))
        XCTAssertEqual("3 teddy bears", copy.toy("teddy", count: 3))
    }

    func testHebrewSentences() {
        let speech = ToyStoreSpeech(screen: .hebrew, learnsHebrew: true)
        XCTAssertEqual(.hebrew, speech.spoken)
        XCTAssertEqual("עזרו למיניק להכין הזמנה! שתי בובות ושלוש מכוניות. הכניסו לסל את הכמות המתאימה.",
                       said(speech.instruction(for: countRound, stage: .count)))
        XCTAssertEqual("החבילה עולה שבע. לחצו על המטבעות המתאימים כדי לשלם.",
                       said(speech.instruction(for: countRound, stage: .pay)))
        XCTAssertEqual("מיניק שילם עשרים. החבילה עולה חמש עשרה. כמה עודף מיניק צריך לקבל? לחצו על המטבע המתאים.",
                       said(speech.instruction(for: changeRound, stage: .change)))
        XCTAssertEqual("צריך שלוש מכוניות.",
                       said(speech.wrongCount(countRound, check: ToyStoreCountCheck(wrongLines: [1], strangers: []))))
        XCTAssertEqual("רק הצעצועים שבהזמנה נכנסים לסל.",
                       said(speech.wrongCount(countRound, check: ToyStoreCountCheck(wrongLines: [], strangers: ["ball"]))))
        XCTAssertEqual("בחרתם שש, החבילה עולה שבע.", said(speech.wrongPayment(countRound, given: 6)))
        XCTAssertEqual("חמש עשרה ועוד שלוש זה שמונה עשרה, לא עשרים.", said(speech.wrongPayment(changeRound, given: 3)))
        XCTAssertEqual("כל הכבוד! עזרתם למיניק לשלם על החבילה!", said(speech.celebration(countRound)))
        XCTAssertEqual("עשרים פחות חמש עשרה שווה חמש. כל הכבוד!", said(speech.celebration(changeRound)))
        XCTAssertEqual("שתיים", speech.numberWord(2))
    }

    func testEnglishSentences() {
        let speech = ToyStoreSpeech(screen: .english, learnsHebrew: false)
        XCTAssertEqual("Help Minik prepare the order! 2 dolls and 3 cars. Place the correct quantities in the basket.",
                       speech.instruction(for: countRound, stage: .count))
        XCTAssertEqual("The package costs 7. Tap the right coins to pay.", speech.instruction(for: countRound, stage: .pay))
        XCTAssertEqual("Minik paid 20. The package costs 15. How much change does Minik get back? Tap the right coin.",
                       speech.instruction(for: changeRound, stage: .change))
        XCTAssertEqual("15 and 3 make 18, not 20.", speech.wrongPayment(changeRound, given: 3))
        XCTAssertEqual("20 minus 15 equals 5. Well done!", speech.celebration(changeRound))
    }

    /// Android f885564: the store speaks the learned language, whatever the screen's language; but (1.25.8, the
    /// owner 2026-12-22) a child who learns Hebrew on another screen hears the explanations in the screen's
    /// language, and only what is taught (the toys counted, a coin's value) in Hebrew.
    func testTheStoreSpeaksTheLearnedLanguageOnAnyScreen() {
        for screen in InterfaceLocaleID.allCases {
            let hebrewLearner = ToyStoreSpeech(screen: screen, learnsHebrew: true)
            let explained: InterfaceLocaleID = screen == .hebrew ? .hebrew : ToyStoreSpeech.spokenLocale(for: screen)
            XCTAssertEqual(explained, hebrewLearner.spoken)
            XCTAssertEqual(.hebrew, hebrewLearner.taught)
            XCTAssertEqual(.english, ToyStoreSpeech(screen: screen, learnsHebrew: false).spoken)
            XCTAssertEqual(.english, ToyStoreSpeech(screen: screen, learnsHebrew: false).taught)
        }
        let hebrewOnEnglishScreen = ToyStoreSpeech(screen: .english, learnsHebrew: true)
        XCTAssertEqual("The package costs 7. Tap the right coins to pay.",
                       hebrewOnEnglishScreen.instruction(for: countRound, stage: .pay))
        XCTAssertEqual("2 dolls", hebrewOnEnglishScreen.orderPhrase(countRound.order[0].toy, count: 2, forSpeech: true))
        XCTAssertEqual("שלוש", hebrewOnEnglishScreen.taughtNumberWord(3))
        XCTAssertEqual("3", ToyStoreSpeech(screen: .hebrew, learnsHebrew: false).taughtNumberWord(3))
        let englishOnHebrewScreen = ToyStoreSpeech(screen: .hebrew, learnsHebrew: false)
        XCTAssertEqual("The package costs 7. Tap the right coins to pay.",
                       englishOnHebrewScreen.instruction(for: countRound, stage: .pay))
        // The screen keeps its own language.
        XCTAssertEqual("שתי בובות", englishOnHebrewScreen.orderPhrase(countRound.order[0].toy, count: 2, forSpeech: false))
        XCTAssertEqual("2 dolls", englishOnHebrewScreen.orderPhrase(countRound.order[0].toy, count: 2, forSpeech: true))
    }

    /// Android a4bbf98: after its first round on a level a stage says only the order or the price.
    func testTheShortInstructionSaysOnlyTheOrderOrThePrice() {
        let english = ToyStoreSpeech(screen: .english, learnsHebrew: false)
        XCTAssertEqual("2 dolls and 3 cars.", english.instruction(for: countRound, stage: .count, full: false))
        XCTAssertEqual("The package costs 7.", english.instruction(for: countRound, stage: .pay, full: false))
        XCTAssertEqual("Minik paid 20. The package costs 15.", english.instruction(for: changeRound, stage: .change, full: false))
        let hebrew = ToyStoreSpeech(screen: .hebrew, learnsHebrew: true)
        XCTAssertEqual(["שתי בובות ושלוש מכוניות."],
                       hebrew.spokenInstruction(for: countRound, stage: .count, full: false).map { said($0.text) })
        XCTAssertEqual(["החבילה עולה שבע."],
                       hebrew.spokenInstruction(for: countRound, stage: .pay, full: false).map { said($0.text) })
        XCTAssertEqual(1, hebrew.spokenInstruction(for: changeRound, stage: .change, full: false).count)
    }

    /// Android a4bbf98: with the encouragement messages off there is no praise; a change round says
    /// only its subtraction.
    func testNoPraiseWithTheEncouragementMessagesOff() {
        let english = ToyStoreSpeech(screen: .english, learnsHebrew: false)
        XCTAssertEqual("20 minus 15 equals 5.", english.celebration(changeRound, encouragement: false))
        XCTAssertEqual("", english.celebration(countRound, encouragement: false))
        XCTAssertEqual("", english.rightCount(encouragement: false))
        XCTAssertEqual("Great counting!", english.rightCount(encouragement: true))
        let hebrew = ToyStoreSpeech(screen: .hebrew, learnsHebrew: true)
        XCTAssertEqual("עשרים פחות חמש עשרה שווה חמש.", said(hebrew.celebration(changeRound, encouragement: false)))
    }
}
