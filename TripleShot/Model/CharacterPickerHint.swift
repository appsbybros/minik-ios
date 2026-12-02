import Foundation

// Port of model/CharacterPickerHint.kt (Android 8720cf8, new in a037d16), statement by statement.
// Kotlin `object CharacterPickerHint` -> an enum with a static function; `Collection<Boolean>` is `[Bool]`. The function
// has the labelled form (the Kotlin parameter name) and the positional form.

/**
 * The character picker's hint (owner, 2026-12-02: players must not read about the team's work). It always says how
 * to choose; the sentence about characters still waiting for their animation pack is added only when the picker
 * really lists one that cannot be chosen yet, the same condition that labels that character "Coming soon".
 */
enum CharacterPickerHint {
    /** [selectable]: for each listed character, whether it can be chosen. */
    static func mentionsPendingCharacters(selectable: [Bool]) -> Bool {
        return selectable.contains { !$0 }
    }

    static func mentionsPendingCharacters(_ selectable: [Bool]) -> Bool {
        return mentionsPendingCharacters(selectable: selectable)
    }
}
