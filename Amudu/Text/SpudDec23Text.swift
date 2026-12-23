import Foundation

/// Android `SpudDec23Text.kt`: texts for the owner's remarks of 2026-12-23 (joystick, camera, phrases, game over,
/// sharing the code, automatic catch), in en, he, es, ar, hi, nl. Button names in a sentence are the buttons' own
/// labels in that language.
enum SpudDec23Text {
    static let copy: [String: [String]] = [
        "{0} · {1}. At least 2 players are required to start a game.": ["{0} · {1}. At least 2 players are required to start a game.", "{0} · {1}. צריך לפחות 2 שחקנים כדי להתחיל משחק.", "{0} · {1}. Se necesitan al menos 2 jugadores para empezar.", "{0} · {1}. يلزم لاعبان على الأقل لبدء اللعبة.", "{0} · {1}। शुरू करने के लिए कम से कम 2 खिलाड़ी चाहिए।", "{0} · {1}. Er zijn minstens 2 spelers nodig om te beginnen."],
        "{0} players here": ["{0} players here", "{0} שחקנים כאן", "{0} jugadores", "{0} لاعبين هنا", "{0} खिलाड़ी यहाँ", "{0} spelers aanwezig"],
        "1 player here": ["1 player here", "שחקן אחד כאן", "1 jugador", "لاعب واحد هنا", "1 खिलाड़ी यहाँ", "1 speler aanwezig"],
        "{0} free places": ["{0} free places", "{0} מקומות פנויים", "{0} plazas libres", "{0} أماكن متاحة", "{0} खाली जगहें", "{0} vrije plaatsen"],
        "1 free place": ["1 free place", "מקום פנוי אחד", "1 plaza libre", "مكان واحد متاح", "1 खाली जगह", "1 vrije plaats"],
        "Game over!": ["Game over!", "המשחק נגמר!", "¡Fin del juego!", "انتهت اللعبة!", "खेल ख़त्म!", "Spel voorbij!"],
        "Share code": ["Share code", "שיתוף הקוד", "Compartir código", "مشاركة الرمز", "कोड साझा करें", "Code delen"],
        "Come play Spud with me! In Spud, tap \"Join by code\" and type this code: ": [
            "Come play Spud with me! In Spud, tap \"Join by code\" and type this code: ",
            "בואו לשחק איתי עמודו! בעמודו לחצו על ״הצטרפות עם קוד״ והקלידו את הקוד: ",
            "¡Juega conmigo a Pies Quietos! En Pies Quietos!, toca «Unirse con código» y escribe este código: ",
            "تعال العب «لعبة أسماء» معي! في «لعبة أسماء» المس «الانضمام برمز» واكتب هذا الرمز: ",
            "मेरे साथ Naam Aur Ball खेलो! Naam Aur Ball में \"कोड से जुड़ें\" पर टैप करो और यह कोड लिखो: ",
            "Speel Stand in de mand met me! Tik in Stand in de mand op \"Meedoen met code\" en typ deze code: "],
        "Catch when your name is called": ["Catch when your name is called", "תפיסה כשקוראים בשמכם", "Atrapar cuando dicen tu nombre",
                                           "الإمساك عندما يُنادى اسمك", "जब आपका नाम पुकारा जाए, तब कैच", "Vangen als je naam wordt geroepen"],
        "Tap Catch": ["Tap Catch", "לוחצים על תפיסה", "Tocar «Recepción»", "المس «الإمساك»", "«कैच» पर टैप करें", "Tik op Vangen"],
        "Automatic": ["Automatic", "אוטומטית", "Automático", "تلقائي", "अपने-आप", "Automatisch"],
        "Automatic: when your name is called, the ball is caught for you if you are under it. A ball thrown at you still needs a tap. Only for the player on this device.": [
            "Automatic: when your name is called, the ball is caught for you if you are under it. A ball thrown at you still needs a tap. Only for the player on this device.",
            "אוטומטית: כשקוראים בשמכם, הכדור נתפס בשבילכם אם אתם מתחתיו. כדור שזורקים עליכם עדיין צריך לחיצה. רק לשחקן במכשיר הזה.",
            "Automático: cuando dicen tu nombre, la pelota se atrapa sola si estás debajo de ella. Si te lanzan la pelota, todavía hay que tocar. Solo para el jugador de este dispositivo.",
            "تلقائي: عندما يُنادى اسمك، تُمسَك الكرة من أجلك إذا كنت تحتها. الكرة التي تُرمى عليك ما زالت تحتاج إلى لمسة. فقط للاعب على هذا الجهاز.",
            "अपने-आप: जब आपका नाम पुकारा जाए और आप गेंद के नीचे हों, तो गेंद आपके लिए पकड़ ली जाती है। आप पर फेंकी गई गेंद के लिए अब भी टैप करना होगा। सिर्फ़ इस डिवाइस के खिलाड़ी के लिए।",
            "Automatisch: als je naam wordt geroepen, wordt de bal voor je gevangen als je eronder staat. Voor een bal die naar je wordt gegooid, moet je nog steeds tikken. Alleen voor de speler op dit apparaat."],
        "Back to auto view": ["Back to auto view", "חזרה למבט האוטומטי", "Volver a la vista automática", "العودة إلى العرض التلقائي",
                              "अपने-आप वाले दृश्य पर लौटें", "Terug naar automatisch beeld"],
        "Phrases": ["Phrases", "משפטים", "Frases", "عبارات", "वाक्य", "Zinnen"],
        "Run": ["Run", "ריצה", "Correr", "اركض", "दौड़ें", "Rennen"],
        "Look around": ["Look around", "מבט מסביב", "Mirar alrededor", "انظر حولك", "चारों ओर देखें", "Rondkijken"],
        "Your ball! Run to the landing ring.\nIt is caught for you when you are under it.": [
            "Your ball! Run to the landing ring.\nIt is caught for you when you are under it.",
            "הכדור שלכם! רוצו לטבעת הנחיתה.\nהוא נתפס בשבילכם כשאתם מתחתיו.",
            "¡Es para ti! Corre al círculo de caída.\nSe atrapa sola cuando estés debajo.",
            "إنها لك! اركض إلى دائرة الهبوط.\nتُمسَك من أجلك عندما تكون تحتها.",
            "आपकी गेंद! उतरने वाले घेरे तक दौड़ें।\nउसके नीचे पहुँचते ही वह आपके लिए पकड़ ली जाएगी।",
            "Jouw bal! Ren naar de landingsring.\nHij wordt voor je gevangen als je eronder staat."],
        "Tap a player to throw at them.\nTap a name to see that player up close.": [
            "Tap a player to throw at them.\nTap a name to see that player up close.",
            "געו בשחקן כדי לזרוק עליו.\nגעו בשם כדי לראות את השחקן מקרוב.",
            "Toca a un jugador para lanzarle.\nToca un nombre para ver a ese jugador de cerca.",
            "المس لاعبًا لترمي عليه.\nالمس اسمًا لترى ذلك اللاعب عن قرب.",
            "किसी खिलाड़ी पर फेंकने के लिए उस पर टैप करें।\nउस खिलाड़ी को पास से देखने के लिए नाम पर टैप करें।",
            "Tik op een speler om naar die speler te gooien.\nTik op een naam om die speler van dichtbij te zien."],
    ]
}
