import Foundation

// Port of ui/CharacterHeightText.kt (Android 6b21d6b, new in d01feaf), statement by statement.
// Kotlin `object CharacterHeightText` -> an enum with a static member. `Build.VERSION.SDK_INT >= 24` always holds on
// iOS (AndroidKit is API 35), so the locale is `configuration.locales[0]`. Swift API: the Kotlin parameter names are
// the labels; the unlabelled form forwards to them.

/**
 * The line under a character's name (owner, 2026-12-03): "Height 5′10″" in English, "גובה 1.78 מ׳" in Hebrew,
 * in the units of the screen's language and country (model/HeightFormat).
 */
enum CharacterHeightText {
    static func label(context: AContext, heightM: Float) -> String {
        let configuration = context.resources.configuration
        let locale = configuration.locales[0]
        return context.getString(
            R.string.minik_swish_character_height_value,
            HeightFormat.format(heightM: heightM, language: locale.language, country: locale.country)
        )
    }

    static func label(_ context: AContext, _ heightM: Float) -> String {
        return label(context: context, heightM: heightM)
    }
}
