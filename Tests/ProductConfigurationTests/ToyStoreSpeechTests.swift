import Foundation
import XCTest
@testable import MinikPlus

/// Every Hebrew sentence the Toy Store says has its recording in Resources/HebrewSpeech
/// (tools/hebrew-speech/hebrew_speech.py, Toy Store section): a sentence with a recording of its own
/// plays exactly one clip, the order list and a wrong payment play their named parts. A missing clip
/// would be said by the device voice, a second voice in one game.
final class ToyStoreSpeechTests: XCTestCase {
    private let speech = ToyStoreSpeech(screen: .hebrew, learnsHebrew: true)

    private func toy(_ id: String) -> ToyStoreToy { ToyStoreToys.byID(id)! }

    private func makeRound(level: Int, order: [(ToyStoreToy, Int)] = [], price: Int = 5, paidWith: Int? = nil) -> ToyStoreRound {
        let spec = ToyStoreRules.level(level)
        return ToyStoreRound(
            level: level,
            order: order.map { ToyStoreOrderLine(toy: $0.0, count: $0.1, onShelf: $0.1 + 1) },
            extras: [], price: price, slots: spec.slots, coins: spec.coins, paidWith: paidWith
        )
    }

    /// The totals 1 to `slots` of `coins` can make (the same coin may repeat), as the child can pay.
    private func sums(slots: Int, coins: [Int]) -> Set<Int> {
        var sums: Set<Int> = [0]
        for _ in 0..<slots {
            sums.formUnion(sums.flatMap { sum in coins.map { sum + $0 } })
        }
        sums.remove(0)
        return sums
    }

    private func assertRecorded(_ sentence: InterfaceSpeechSentence, file: StaticString = #filePath, line: UInt = #line) {
        if let keys = sentence.clipKeys {
            let urls = HebrewRecordedSpeech.clipURLs(forKeys: keys, languageTag: "he-IL")
            XCTAssertEqual(urls?.count, keys.count, "no clip for a part of \(sentence.text): \(keys)", file: file, line: line)
        } else {
            // A clause is one recording, never put together from words that happen to have clips.
            XCTAssertEqual(HebrewRecordedSpeech.clipURLs(for: sentence.text, languageTag: "he-IL")?.count, 1,
                           "no recording of \(sentence.text)", file: file, line: line)
        }
    }

    func testEveryOrderInstructionIsRecorded() {
        let toys = ToyStoreToys.all
        for (index, t) in toys.enumerated() {
            let u = toys[(index + 1) % toys.count]
            let v = toys[(index + 2) % toys.count]
            for n in 1...5 {
                // Every phrase in every place of a list of one, two and three kinds.
                let orders: [[(ToyStoreToy, Int)]] = [
                    [(t, n)], [(t, n), (u, 1)], [(u, 1), (t, n)],
                    [(t, n), (u, 2), (v, 3)], [(u, 2), (t, n), (v, 3)], [(u, 2), (v, 3), (t, n)]
                ]
                for order in orders {
                    let r = makeRound(level: order.count == 1 ? 1 : 4, order: order)
                    let sentences = speech.spokenInstruction(for: r, stage: .count)
                    guard sentences.count == 3 else {
                        XCTFail("help, the list and place: \(sentences)")
                        continue
                    }
                    XCTAssertEqual(speech.instruction(for: r, stage: .count), sentences.map(\.text).joined(separator: " "))
                    sentences.forEach { assertRecorded($0) }
                    if let keys = sentences[1].clipKeys, let urls = HebrewRecordedSpeech.clipURLs(forKeys: keys, languageTag: "he-IL") {
                        // The parts are PCM, joined into one sound with no gap inside the sentence.
                        XCTAssertNotNil(HebrewRecordedSpeech.joinedWAV(urls), sentences[1].text)
                    }
                }
            }
        }
    }

    func testEveryPaymentInstructionIsRecorded() {
        for level in 1...6 {
            let spec = ToyStoreRules.level(level)
            for price in spec.minPrice...spec.maxPrice where ToyStoreRules.isReachable(price, slots: spec.slots, coins: spec.coins) {
                let r = makeRound(level: level, price: price)
                let sentences = speech.spokenInstruction(for: r, stage: .pay)
                XCTAssertEqual(speech.instruction(for: r, stage: .pay), sentences.map(\.text).joined(separator: " "))
                sentences.forEach { assertRecorded($0) }
            }
        }
        for option in ToyStoreRules.changeOptions(ToyStoreRules.level(7)) {
            let r = makeRound(level: 7, price: option.price, paidWith: option.paidWith)
            let sentences = speech.spokenInstruction(for: r, stage: .change)
            XCTAssertEqual(speech.instruction(for: r, stage: .change), sentences.map(\.text).joined(separator: " "))
            sentences.forEach { assertRecorded($0) }
        }
    }

    func testEveryAnswerIsRecorded() {
        let copy = speech.spokenCopy
        for text in [copy.rightCount, copy.onlyOrder, copy.wellDone] {
            assertRecorded(InterfaceSpeechSentence(text: text))
        }
        // Counting into the basket, and the coins.
        for n in Set(Array(1...ToyStoreRules.maxOnShelf) + ToyStoreRules.allCoins) {
            assertRecorded(InterfaceSpeechSentence(text: speech.numberWord(n)))
        }
        // An order line tapped, and a wrong Done.
        for t in ToyStoreToys.all {
            for n in 1...5 {
                assertRecorded(InterfaceSpeechSentence(text: speech.orderPhrase(t, count: n, forSpeech: true)))
                let r = makeRound(level: 1, order: [(t, n)])
                assertRecorded(InterfaceSpeechSentence(text: speech.wrongCount(r, check: ToyStoreRules.checkBasket(r, basket: []))))
            }
        }
        // A wrong Pay, with every total the coins can make.
        for level in 1...6 {
            let spec = ToyStoreRules.level(level)
            let totals = sums(slots: spec.slots, coins: spec.coins)
            for price in spec.minPrice...spec.maxPrice where ToyStoreRules.isReachable(price, slots: spec.slots, coins: spec.coins) {
                for given in totals where given != price {
                    let sentence = speech.spokenWrongPayment(makeRound(level: level, price: price), given: given)
                    XCTAssertEqual(speech.wrongPayment(makeRound(level: level, price: price), given: given), sentence.text)
                    XCTAssertEqual(2, sentence.clipKeys?.count)
                    assertRecorded(sentence)
                }
            }
        }
        // Change: a wrong coin, and the celebration.
        let change = ToyStoreRules.level(7)
        for option in ToyStoreRules.changeOptions(change) {
            let r = makeRound(level: 7, price: option.price, paidWith: option.paidWith)
            for coin in change.coins where coin != option.paidWith - option.price {
                let sentence = speech.spokenWrongPayment(r, given: coin)
                XCTAssertNil(sentence.clipKeys)
                assertRecorded(sentence)
            }
            assertRecorded(InterfaceSpeechSentence(text: speech.celebration(r)))
            // Without the praise, with the encouragement messages off (Android a4bbf98; recorded by
            // tools/hebrew-speech, toyStore.changeEquation).
            assertRecorded(InterfaceSpeechSentence(text: speech.celebration(r, encouragement: false)))
        }
    }

    func testTheOrderListNamesItsParts() {
        XCTAssertNil(ToyStoreSpeech.listClipKeys(["שתי בובות"]))
        XCTAssertEqual(
            ["toystore list before and שתי בובות", "toystore list end ושלוש מכוניות"],
            ToyStoreSpeech.listClipKeys(["שתי בובות", "שלוש מכוניות"])
        )
        XCTAssertEqual(
            ["toystore list before comma שתי בובות", "toystore list middle דובי אחד", "toystore list end ושלוש מכוניות"],
            ToyStoreSpeech.listClipKeys(["שתי בובות", "דובי אחד", "שלוש מכוניות"])
        )
        let english = ToyStoreSpeech(screen: .english, learnsHebrew: false)
        let r = makeRound(level: 2, order: [(toy("doll"), 2), (toy("car"), 3)])
        XCTAssertEqual([InterfaceSpeechSentence(text: english.instruction(for: r, stage: .count))],
                       english.spokenInstruction(for: r, stage: .count))
        XCTAssertNil(english.spokenWrongPayment(makeRound(level: 2, price: 7), given: 5).clipKeys)
    }

    func testPartsAreFoundByTheirOwnKeys() {
        let manifest = ["toystore list before and שתי בובות": "he-1.wav", "toystore list end ושלוש מכוניות": "he-2.wav",
                        "שתי בובות": "he-3.mp3"]
        XCTAssertEqual(["he-1.wav", "he-2.wav"],
                       HebrewRecordedSpeech.clipFiles(forKeys: ["toystore list before and שתי בובות", "toystore list end ושלוש מכוניות."], in: manifest))
        XCTAssertNil(HebrewRecordedSpeech.clipFiles(forKeys: ["toystore list before and שתי בובות", "toystore list end ושתי בובות"], in: manifest))
        XCTAssertNil(HebrewRecordedSpeech.clipFiles(forKeys: [], in: manifest))
        // A part is never found by the words it says, nor the words by a part.
        XCTAssertNil(HebrewRecordedSpeech.clipFiles(forKeys: ["ושלוש מכוניות"], in: manifest))
        XCTAssertNil(HebrewRecordedSpeech.clipFiles(for: "ושלוש מכוניות", in: manifest))
    }

    func testWAVPartsJoinWithNothingBetweenThem() throws {
        func wav(_ samples: [UInt8]) -> [UInt8] {
            func le(_ value: Int, _ bytes: Int) -> [UInt8] { (0..<bytes).map { UInt8(truncatingIfNeeded: value >> (8 * $0)) } }
            let format = le(1, 2) + le(1, 2) + le(24000, 4) + le(48000, 4) + le(2, 2) + le(16, 2)
            var out: [UInt8] = Array("RIFF".utf8) + le(4 + 8 + format.count + 8 + samples.count, 4)
            out += Array("WAVEfmt ".utf8) + le(format.count, 4) + format
            out += Array("LIST".utf8) + le(3, 4) + [7, 7, 7, 0]
            out += Array("data".utf8) + le(samples.count, 4) + samples
            return out
        }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = folder.appendingPathComponent("a.wav")
        let second = folder.appendingPathComponent("b.wav")
        try Data(wav([1, 2, 3, 4])).write(to: first)
        try Data(wav([5, 6])).write(to: second)

        let joined = try XCTUnwrap(HebrewRecordedSpeech.joinedWAV([first, second]))
        let chunks = try XCTUnwrap(HebrewRecordedSpeech.wavChunks([UInt8](joined)))
        XCTAssertEqual([1, 2, 3, 4, 5, 6], chunks.samples)
        XCTAssertEqual(16, chunks.format.count)
        XCTAssertEqual(joined.count, 44 + 6)

        let mp3 = folder.appendingPathComponent("c.mp3")
        try Data(wav([5, 6])).write(to: mp3)
        XCTAssertNil(HebrewRecordedSpeech.joinedWAV([first, mp3]))
    }
}

/// Letter Bridge's two sentences have their recordings, one clip each.
final class LetterBridgeSpeechTests: XCTestCase {
    func testTheSentencesAreRecorded() {
        let texts = [
            InterfaceLocaleID.hebrew.text("Drag the last letter to the right place on the bridge"),
            InterfaceLocaleID.hebrew.text("Well done! You helped Minik finish the bridge!")
        ]
        XCTAssertEqual(["גררו את האות הסוגרת למקום הנכון בגשר", "כל הכבוד! עזרתם למיניק להשלים את הגשר!"], texts)
        for text in texts {
            XCTAssertEqual(1, HebrewRecordedSpeech.clipURLs(for: text, languageTag: "he-IL")?.count, text)
        }
    }
}
