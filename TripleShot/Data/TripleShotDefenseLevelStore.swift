import Foundation

// Port of data/TripleShotDefenseLevelStore.kt (Android f5bc7f9), statement by statement.
// Kotlin `object` -> an enum with static members. The preferences are app-wide on iOS (AndroidKit
// ASharedPreferences), so the context is accepted for call-site parity and not needed.

/**
 * The "Defender" choice from the Play-vs-Bot setup. It is remembered in the shared "triple_shot"
 * preferences so the league and the daily journey play against the same level.
 */
enum TripleShotDefenseLevelStore {
    private static let PREFS_NAME = "triple_shot"
    private static let KEY_DEFENSE_LEVEL = "defense_level"

    static func load(context: AContext?) -> DefenseLevel {
        return DefenseLevel.fromName(
            getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
                .getString(KEY_DEFENSE_LEVEL, nil)
        )
    }

    /// Kotlin positional call form `TripleShotDefenseLevelStore.load(context)`.
    static func load(_ context: AContext?) -> DefenseLevel {
        return load(context: context)
    }

    static func save(context: AContext?, level: DefenseLevel) {
        getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
            .edit()
            .putString(KEY_DEFENSE_LEVEL, level.name)
            .apply()
    }

    /// Kotlin positional call form `TripleShotDefenseLevelStore.save(context, level)`.
    static func save(_ context: AContext?, _ level: DefenseLevel) {
        save(context: context, level: level)
    }
}
