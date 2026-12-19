import Foundation

// Port of ui/AppLanguageContext.kt (Android 01d5c69; new in b472e60), statement by statement (Kotlin lines 1-52).
// Kotlin `internal object AppLanguageContext` -> an enum with static members; `private fun screenTags` stays private.
// The Kotlin parameter names are the labels; the positional forms forward to them.
//
// iOS: the activities call `wrap` from `attachBaseContext` (AActivity.performCreate calls it before onCreate, as
// Activity.attach does). Android gives the activity a new context whose configuration has the texts' language
// (`Configuration(base.resources.configuration).setLocale(...)`, `base.createConfigurationContext(config)`); iOS has one
// configuration for the whole app, so `AConfiguration.setContextLocale` gives it that language from then on (its
// layout direction included: AConfiguration.layoutDirection) and the base context itself is returned. Java's default
// language is ALocale's (`ALocale.setDefault`), which every view laid out "by the locale" reads: a window root and
// LAYOUT_DIRECTION_LOCALE (AView.localeLayoutDirection), TEXT_DIRECTION_LOCALE (ATextDirectionHeuristic.LOCALE), and
// String.format without a locale (AFormat, Context.getString(id, args)). `LocaleList.setDefault(LocaleList(locale))`
// (Android 7+, which AndroidKit models) sets Locale.getDefault() to `locale`, so it is `ALocale.setDefault(locale)`.
// The DEBUG-only TRIPLE_LANG logs are kept (ALog, DEBUG builds only); Kotlin prints a List as "[a, b]".
//
// The debug QA activity's forced language (`forced`, TripleShotQaActivity) has no iOS caller: the iOS app has no debug
// launch extras (TripleShotDemoActivity's header); the parameter is kept.

/**
 * Every screen in the language of its texts ([AppLanguage], owner 2026-12-10: punctuation at the wrong end). Each
 * activity's attachBaseContext goes through [wrap]: when Android showed texts in another language than the screen's
 * (the default Hebrew texts on a French or Russian device), the activity gets the texts' language, so the layout
 * direction, the app's own Hebrew/English choices and Java's default language (which views laid out "by the locale"
 * read: View.TEXT_DIRECTION_LOCALE, android:layoutDirection="locale") all follow the texts. A device or app language
 * of Hebrew or English changes nothing.
 */
enum AppLanguageContext {
    /** [base] in its texts' language; [forced] (debug QA only) is a language chosen by the test instead. */
    static func wrap(base: AContext, forced: String? = nil) -> AContext {
        let tags = screenTags(context: base)
        let text = forced ?? base.getString(R.string.app_text_language)
        let context: AContext
        if forced != nil || AppLanguage.needsChange(textLanguage: text, screenTags: tags) {
            // `Configuration(base.resources.configuration)`, `config.setLocale(Locale.forLanguageTag(...))` (also its
            // layout direction) and `base.createConfigurationContext(config)`: the app's one configuration.
            AConfiguration.setContextLocale(ALocale.forLanguageTag(AppLanguage.screenTag(textLanguage: text, screenTags: tags)))
            context = base
        } else {
            context = base
        }
        #if DEBUG
        ALog.i("TRIPLE_LANG", "texts \(text), screen \(listText(tags)) -> \(listText(screenTags(context: context)))")
        #endif
        keepDefault(context: context)
        return context
    }

    /**
     * Java's default language = the screen's language. Android puts the device's language back as the default after
     * a configuration change (a turn of the device), so the activities that handle those call this again then.
     */
    static func keepDefault(context: AContext) {
        guard let locale = AConfigurationCompat.getLocales(context.resources.configuration)[0] else { return }
        let before = ALocale.getDefault()
        if AppLanguage.code(tag: before.toLanguageTag()) == AppLanguage.code(tag: locale.toLanguageTag()) { return }
        // `LocaleList.setDefault(LocaleList(locale))` (Android 7+; `Locale.setDefault(locale)` before): both make
        // Locale.getDefault() `locale`.
        ALocale.setDefault(locale)
        #if DEBUG
        ALog.i("TRIPLE_LANG", "default language \(before.toLanguageTag()) -> \(locale.toLanguageTag())")
        #endif
    }

    private static func screenTags(context: AContext) -> [String] {
        let locales = AConfigurationCompat.getLocales(context.resources.configuration)
        return (0..<locales.size()).compactMap { locales[$0]?.toLanguageTag() }
    }

    /// Kotlin's List.toString ("[he-IL, en-US]"), for the DEBUG log.
    private static func listText(_ tags: [String]) -> String {
        return "[" + tags.joined(separator: ", ") + "]"
    }

    // Kotlin positional call forms.
    static func wrap(_ base: AContext, _ forced: String? = nil) -> AContext { return wrap(base: base, forced: forced) }
    static func keepDefault(_ context: AContext) { keepDefault(context: context) }
}
