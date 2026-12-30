import Foundation

// The iOS words of the No ads texts (Hebrew and English, like every text of the app).
//
// The strings are synced from Android (Res/strings, res/values = Hebrew, res/values-en = English). Some of them name
// Google Play, a Google account or the Play Store; on iOS the same text names the App Store, the Apple Account and the
// device's Settings (App Review 2.3.10: no other platform's names), and the monthly plan's line carries what Apple 3.1.2
// asks for (the plan's name and length, automatic renewal, payment by the Apple Account, cancelling in Settings at least
// 24 hours before it renews), in Minik Plus's words. The texts without such a name come from the synced strings.
enum NoAdsText {
    struct Words {
        let en: String
        let he: String
    }

    /** Android string name -> its iOS words. */
    static let overrides: [AStringRes: Words] = [
        R.string.no_ads_cannot_open_link: Words(
            en: "The App Store's subscriptions page couldn't be opened. You can manage the plan in your device's Settings.",
            he: "לא הצלחנו לפתוח את דף המינויים של ה־App Store. אפשר לנהל את המנוי בהגדרות המכשיר."),
        R.string.no_ads_loading: Words(
            en: "Loading the prices from the App Store…",
            he: "טוענים את המחירים מה־App Store…"),
        R.string.no_ads_monthly_terms: Words(
            en: "Monthly plan: renews automatically every month until you cancel. Payment is charged to your Apple Account. Cancel any time in your device's Settings, at least 24 hours before it renews.",
            he: "מנוי חודשי: מתחדש אוטומטית בכל חודש עד שמבטלים אותו. התשלום נגבה מחשבון Apple שלכם. אפשר לבטל בכל עת בהגדרות המכשיר, לפחות 24 שעות לפני החידוש."),
        R.string.no_ads_pending: Words(
            en: "The purchase is waiting for approval. The ads will go away as soon as it's approved.",
            he: "הרכישה ממתינה לאישור. הפרסומות ייעלמו מיד אחרי האישור."),
        R.string.no_ads_purchase_not_started: Words(
            en: "The App Store's purchase screen didn't open. Please try again in a moment.",
            he: "מסך הרכישה של ה־App Store לא נפתח. נסו שוב בעוד רגע."),
        R.string.no_ads_restore_none: Words(
            en: "No purchase was found for this Apple Account.",
            he: "לא נמצאה רכישה בחשבון Apple הזה."),
        R.string.no_ads_status_owned_and_subscribed_detail: Words(
            en: "Your one-time purchase removed the ads from the whole game. You also have an active monthly plan; you no longer need it and can cancel it in your device's Settings.",
            he: "הרכישה החד־פעמית הסירה את הפרסומות מכל המשחק. יש לכם גם מנוי חודשי פעיל; אין בו עוד צורך, ואפשר לבטל אותו בהגדרות המכשיר."),
        R.string.no_ads_status_subscribed_detail: Words(
            en: "No ads while the plan is active. It renews every month until you cancel it in your device's Settings.",
            he: "אין פרסומות כל עוד המנוי פעיל. הוא מתחדש כל חודש עד שמבטלים אותו בהגדרות המכשיר."),
        R.string.no_ads_store_no_account: Words(
            en: "Purchases are turned off on this device. A parent can allow them in Settings > Screen Time.",
            he: "הרכישות כבויות במכשיר הזה. הורה יכול לאפשר אותן בהגדרות > זמן מסך."),
        R.string.no_ads_store_no_answer: Words(
            en: "The App Store didn't answer. Please try again in a moment.",
            he: "לא התקבלה תשובה מה־App Store. נסו שוב בעוד רגע."),
        R.string.no_ads_store_not_offered: Words(
            en: "This purchase isn't available from the App Store right now. Please try again later.",
            he: "הרכישה לא זמינה כרגע ב־App Store. נסו שוב מאוחר יותר."),
    ]

    /** iOS only (Apple 3.1.2): the links under the monthly plan. */
    static let termsOfUse = Words(en: "Terms of Use", he: "תנאי שימוש")
    static let privacyPolicy = Words(en: "Privacy Policy", he: "מדיניות פרטיות")

    /** The Information & privacy sentences about paying and the agents' sale record (Android 626c3de): Android names
     *  Google Play and its order number, iOS the App Store, Apple and Apple's original transaction id (AgentReferrals). */
    static let privacyPayment: [(android: String, ios: String)] = [
        ("A monthly plan or a one-time purchase in Google Play removes the ads, and Google Play handles the payment.",
         "A monthly plan or a one-time purchase in the App Store removes the ads, and Apple handles the payment."),
        ("מנוי חודשי או רכישה חד־פעמית ב־Google Play מסירים את הפרסומות, והתשלום מתבצע ב־Google Play.",
         "מנוי חודשי או רכישה חד־פעמית ב־App Store מסירים את הפרסומות, והתשלום מתבצע דרך Apple."),
        ("its type, time and Google Play order number,",
         "its type, time and Apple's original transaction id,"),
        ("סוג הרכישה, מועדה ומספר ההזמנה ב־Google Play,",
         "סוג הרכישה, מועדה ומזהה העסקה המקורי של Apple,"),
    ]

    /** The language of the texts on screen (the synced table's own marker: "he" or "en"). */
    static var english: Bool { return getString(R.string.app_text_language) == "en" }

    static func pick(_ words: Words) -> String { return english ? words.en : words.he }

    /** getString(id) with the iOS words where the Android text names Google. */
    static func get(_ id: AStringRes) -> String {
        if let words = overrides[id] { return pick(words) }
        return getString(id)
    }

    /** The Information & privacy text of the iOS app ([privacyPayment]). */
    static func privacyBody() -> String {
        return iosPrivacyBody(getString(R.string.minik_swish_info_privacy_body))
    }

    static func iosPrivacyBody(_ android: String) -> String {
        var text = android
        for sentence in privacyPayment { text = text.replacingOccurrences(of: sentence.android, with: sentence.ios) }
        return text
    }
}
