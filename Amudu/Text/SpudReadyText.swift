import Foundation

/// Android `SpudReadyText.kt` (5925fa6): the Ready screen's texts (`ReadyScreen`), in en, he, es, ar, hi, nl. {0} is a
/// list of names made by `ReadyNames`. "Ready button" is a key, not the text: "Ready!" already means "get ready" in the
/// practice cues.
enum SpudReadyText {
    static let copy: [String: [String]] = [
        "Ready to play?": ["Ready to play?", "מוכנים לשחק?", "¿Todo listo para jugar?", "جاهز للعب؟", "खेलने के लिए तैयार?", "Klaar om te spelen?"],
        "Ready button": ["Ready!", "מוכנים!", "¡Listo!", "جاهز!", "तैयार!", "Klaar!"],
        "The game starts when everyone taps Ready.": ["The game starts when everyone taps Ready.", "המשחק יתחיל כשכולם ילחצו על מוכנים.", "La partida empezará cuando todos toquen «¡Listo!».", "تبدأ اللعبة عندما يلمس الجميع «جاهز!».", "सबके “तैयार!” दबाने पर खेल शुरू होगा।", "Het spel begint als iedereen op Klaar! tikt."],
        "The game starts when you tap Ready.": ["The game starts when you tap Ready.", "המשחק יתחיל כשתלחצו על מוכנים.", "La partida empezará cuando toques «¡Listo!».", "تبدأ اللعبة عندما تلمس «جاهز!».", "“तैयार!” दबाने पर खेल शुरू होगा।", "Het spel begint als je op Klaar! tikt."],
        "Getting the field ready…": ["Getting the field ready…", "מכינים את המגרש…", "Preparando el campo…", "نجهّز الملعب…", "मैदान तैयार हो रहा है…", "Het veld wordt klaargezet…"],
        "Waiting for {0}": ["Waiting for {0}", "מחכים {0}", "Esperando a {0}", "بانتظار {0}", "{0} का इंतज़ार है", "Wachten op {0}"],
        "Still waiting for {0}": ["Still waiting for {0}", "עדיין מחכים {0}", "Seguimos esperando a {0}", "ما زلنا بانتظار {0}", "अभी भी {0} का इंतज़ार है", "We wachten nog op {0}"],
        "Start without {0}?": ["Start without {0}?", "להתחיל בלי {0}?", "¿Empezar sin {0}?", "هل تبدأ بدون {0}؟", "{0} के बिना शुरू करें?", "Beginnen zonder {0}?"],
        "Keep waiting": ["Keep waiting", "ממשיכים לחכות", "Seguir esperando", "متابعة الانتظار", "इंतज़ार करते रहें", "Blijven wachten"],
        "Start now": ["Start now", "מתחילים עכשיו", "Empezar ya", "ابدأ الآن", "अभी शुरू करें", "Nu beginnen"],
        "You are the host now.": ["You are the host now.", "עכשיו אתם המארחים.", "Ahora tú diriges la partida.", "أنت المضيف الآن.", "अब आप मेज़बान हैं।", "Jij bent nu de host."],
        "Not ready yet": ["Not ready yet", "עוד לא מוכנים", "Aún no ha tocado «¡Listo!»", "ليس جاهزًا بعد", "अभी तैयार नहीं", "Nog niet klaar"],
    ]
}
