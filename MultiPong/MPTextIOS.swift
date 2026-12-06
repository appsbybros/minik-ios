/// iOS-only translations (owner decision, 2026-11-10): texts for which Android has no catalog row, so Android shows them in
/// English in Spanish, Arabic, Hindi and Dutch: the screen titles, the home's retry and busy spinner, the menu sections' state,
/// the nickname arrows, the cross toolbar's camera and the knockout bracket's state. iOS shows these translations instead.
/// English and Hebrew stay at the call sites (Android's texts, or the app's own Hebrew where Android has none); the columns follow
/// `MPText.columns` (es, ar, hi, nl) and reuse the catalog's terms. `MPText.t` reads them after the Android catalog's exact rows,
/// so an Android translation always wins; two keys also come before an Android `{0}` template that would fill them with English
/// words ("Fit all players", "Playing now"). Scripts/audit-multi-pong.py checks that no key is an Android catalog key, that every
/// text is translated (non-empty, not the English text) and that no MultiPong text falls back to English.
/// v36 (Android 4c4a339 and 84008a8, catalog at 0a88c47): Android's catalog now has the rows of the Back question, the online
/// team room and lobby, the knockout texts, the connection warnings, the team set help and the cross settings, so their iOS rows
/// are gone and Android's translations show (`LanguageCoverageTests`, `check_screens_v36`). The stage-5 rows went with the texts
/// they translated: Android 0b03418 reworded the Starter return hint (a catalog row now) and aefb7b4 replaced the team rally's
/// outcome line ("Ball hit the net", "Your team's point"…) with catalog phrases.
/// Never regenerated from Android.
enum MPTextIOS {
    static let rows: [(String, [String])] = [
        // ---- 2026-11-10 (owner decision): every other MultiPong text Android leaves in English outside English and Hebrew ----
        // ModernPongView: the error alert, the screen titles, the home's retry and busy spinner, the menu sections' state, the nickname arrows.
        ("OK", ["Aceptar", "حسنًا", "ठीक है", "Oké"]),
        ("Tournament match", ["Partido del torneo", "مباراة في البطولة", "टूर्नामेंट मैच", "Toernooiwedstrijd"]),
        ("Ping Pong", ["Ping pong", "تنس الطاولة", "पिंग पोंग", "Pingpong"]),
        ("Match result", ["Resultado del partido", "نتيجة المباراة", "मैच का नतीजा", "Wedstrijduitslag"]),
        ("Retry online connection",
         ["Reintentar la conexión en línea",
          "أعد محاولة الاتصال بالإنترنت",
          "ऑनलाइन कनेक्शन फिर से आज़माएँ",
          "Online verbinding opnieuw proberen"]),
        ("Loading", ["Cargando", "جارٍ التحميل", "लोड हो रहा है", "Laden"]),
        ("Expanded", ["Desplegado", "موسّع", "खुला हुआ", "Uitgevouwen"]),
        ("Collapsed", ["Contraído", "مطويّ", "बंद", "Ingevouwen"]),
        ("Previous nickname", ["Apodo anterior", "اللقب السابق", "पिछला उपनाम", "Vorige bijnaam"]),
        ("Next nickname", ["Apodo siguiente", "اللقب التالي", "अगला उपनाम", "Volgende bijnaam"]),
        // Texts an Android catalog template would fill with English words ("{0} players" for "Fit all players", "Playing {0}" for
        // "Playing now"): the cross toolbar's camera and the knockout bracket's state.
        ("Fit all players", ["Ver a todos los jugadores", "كل اللاعبين في الشاشة", "सभी खिलाड़ी स्क्रीन पर", "Alle spelers in beeld"]),
        ("Playing now", ["Jugando ahora", "تُلعب الآن", "अभी चल रहा है", "Nu bezig"]),
    ]
}
