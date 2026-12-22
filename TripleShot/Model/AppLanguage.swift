import Foundation

// Port of model/AppLanguage.kt (Android 01d5c69; new in b472e60), statement by statement (Kotlin lines 1-32). Kotlin
// `object AppLanguage` -> an enum with static members. `tag.trim().substringBefore('-').substringBefore('_')
// .lowercase()` is `ktrim()` (Kotlin whitespace), QuestionsKotlin.substringBefore (the whole string when the Char is
// missing, UTF-16 based like Kotlin) and `lowercased()` (locale-independent, as Kotlin's lowercase()). Every function
// has the labelled form (the Kotlin parameter names) and the positional form the callers use.
//
// On iOS the texts' language is the string table AResources picked (values/ Hebrew, or values-en/ for an English
// device), read through the same marker string app_text_language; ui/AppLanguageContext gives the app's configuration
// and default locale that language (AppLanguageContext.swift).

/**
 * The language the app's texts are shown in decides every direction on the screen (owner 2026-12-10, "punctuation at
 * the wrong end"). Android picks the texts: English for an English device or app language, Hebrew (the app's default
 * texts) for Hebrew and for every other language. Views laid out "by the locale" take Android's default language
 * instead, so on a device in another language (French, Russian, Arabic...) Hebrew texts were laid out left to right
 * and their "\u{2026}" and "." went to the wrong end. The screen's language is therefore set to the texts' language.
 * Plain Kotlin, so the iOS port can copy it.
 */
enum AppLanguage {
    /** The language code of a language tag or code ("he-IL" -> "he"; Java's old "iw" is Hebrew too). */
    static func code(tag: String) -> String {
        let language = QuestionsKotlin.substringBefore(QuestionsKotlin.substringBefore(tag.ktrim(), "-"), "_").lowercased()
        return language == "iw" ? "he" : language
    }

    /** True when the texts' language reads right to left (Hebrew). */
    static func isRtl(textLanguage: String) -> Bool {
        return code(tag: textLanguage) == "he"
    }

    /**
     * The screen's language for texts in [textLanguage], given the screen's languages in order ([screenTags], language
     * tags such as "he-IL"): the first of them in the texts' language (it keeps its region), else the texts' language
     * itself.
     */
    static func screenTag(textLanguage: String, screenTags: [String]) -> String {
        return screenTags.first(where: { code(tag: $0) == code(tag: textLanguage) }) ?? code(tag: textLanguage)
    }

    /** True when the screen's first language is not the texts' language, so the screen must be given the texts' one. */
    static func needsChange(textLanguage: String, screenTags: [String]) -> Bool {
        return screenTags.isEmpty || code(tag: screenTags[0]) != code(tag: textLanguage)
    }

    // Kotlin positional call forms.
    static func code(_ tag: String) -> String { return code(tag: tag) }
    static func isRtl(_ textLanguage: String) -> Bool { return isRtl(textLanguage: textLanguage) }
    static func screenTag(_ textLanguage: String, _ screenTags: [String]) -> String {
        return screenTag(textLanguage: textLanguage, screenTags: screenTags)
    }
    static func needsChange(_ textLanguage: String, _ screenTags: [String]) -> Bool {
        return needsChange(textLanguage: textLanguage, screenTags: screenTags)
    }
}
