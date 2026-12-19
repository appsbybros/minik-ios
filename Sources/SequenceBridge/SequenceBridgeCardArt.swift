import SwiftUI

/// The menu cards' pictures: the Letter Bridge's card (Minik next to a small bridge of three bricks) with
/// 1, 2, 3 for the Number Bridge (numbers go left to right in both languages, like the number line and
/// Minik's walk over the bridge) and a red triangle, a blue circle and a red triangle for the Shape Bridge.
/// Android PlusMenuLook.art (ff0c637): LetterBridgeCardArt(context, listOf("1", "2", "3")) and the shape tokens.
struct SequenceBridgeCardArt: View {
    let kind: SequenceBridgeKind

    static func cardBricks(for kind: SequenceBridgeKind) -> [String] {
        switch kind {
        case .numbers:
            return ["1", "2", "3"]
        case .shapes:
            return [
                SequenceBridgeRules.shapeToken("triangle", "red"),
                SequenceBridgeRules.shapeToken("circle", "blue"),
                SequenceBridgeRules.shapeToken("triangle", "red")
            ]
        }
    }

    var body: some View {
        LetterBridgeCardArt(letters: Self.cardBricks(for: kind))
    }
}

/// Every Hebrew text the sequence bridges can say, for the recordings (tools/hebrew-speech) and the tests:
/// the instructions (the interface language, Hebrew screen), the short praises and "Well done!" (shared with
/// the Letter Bridge, already recorded), and the numbers a Number Bridge can show or offer (0 to 100, said
/// alone or in the hint's counting "4, 5, 6", which finds the clip of each number). The Shape Bridge says
/// no shape names.
enum SequenceBridgeSpeechTexts {
    static let instructionKeys = [
        "sequenceBridge.numbers.instructionOne",
        "sequenceBridge.numbers.instructionMany",
        "sequenceBridge.shapes.instructionOne",
        "sequenceBridge.shapes.instructionMany"
    ]

    /// The interface sentences, by catalog key.
    static var interfaceKeys: [String] {
        instructionKeys + LetterBridgeCelebration.shortPraiseKeys + ["Well done! You helped Minik finish the bridge!"]
    }

    /// The numbers said in the learned language.
    static let numbers: [String] = (0 ... 100).map { String($0) }

    static func hebrewTexts() -> [String] {
        interfaceKeys.map { InterfaceLocaleID.hebrew.text(String.LocalizationValue($0)) } + numbers
    }
}
