import Foundation

/// Android `SpudPlaytestText.kt` (3ef1ec6): texts for the owner's playtest report of 2026-12-18 (Spud-bugs.pdf), in en,
/// he, es, ar, hi, nl. {0} is filled in by the caller. Button names in a sentence are the buttons' own labels in that
/// language ("Catch" and "Pick up" in `ArenaView`).
enum SpudPlaytestText {
    static let copy: [String: [String]] = [
        // 5: say how a player is chosen.
        "Tap a player to choose them.\nThen swipe your ball upward!": ["Tap a player to choose them.\nThen swipe your ball upward!", "בחרו שחקן על ידי לחיצה עליו.\nואז החליקו את הכדור שלכם כלפי מעלה!", "Toca a un jugador para elegirlo.\n¡Luego desliza tu pelota hacia arriba!", "المس لاعبًا لاختياره.\nثم اسحب كرتك إلى الأعلى!", "खिलाड़ी चुनने के लिए उस पर टैप करें।\nफिर गेंद को ऊपर स्वाइप करें!", "Tik op een speler om die te kiezen.\nVeeg daarna je bal omhoog!"],
        // 9.4: what to tap, and when.
        "Your ball! Run to the landing ring.\nTo catch it, tap your player or Catch just before it arrives.": ["Your ball! Run to the landing ring.\nTo catch it, tap your player or Catch just before it arrives.", "הכדור שלכם! רוצו לטבעת הנחיתה.\nלתפיסה, לחצו על השחקן שלכם או על \"תפיסה\" רגע לפני שהכדור מגיע.", "¡Es para ti! Corre al círculo de caída.\nPara atraparla, toca a tu jugador o «Atrapar» justo antes de que llegue.", "إنها لك! اركض إلى دائرة الهبوط.\nللإمساك بها، المس لاعبك أو «إمساك» قبل وصولها بلحظة.", "आपकी गेंद! लैंडिंग रिंग तक दौड़ें।\nपकड़ने के लिए, गेंद पहुँचने से ठीक पहले अपने खिलाड़ी या “कैच” पर टैप करें।", "Jouw bal! Ren naar de landingsring.\nTik vlak voordat hij aankomt op je speler of op Vangen."],
        // 7.1: name the button.
        "Pick up the ball: get close to it and tap Pick up.": ["Pick up the ball: get close to it and tap Pick up.", "אספו את הכדור: התקרבו אליו ולחצו על \"איסוף\".", "Recoge la pelota: acércate y toca «Recoger».", "التقط الكرة: اقترب منها والمس «التقاط».", "गेंद उठाएँ: उसके पास जाएँ और “उठाएँ” पर टैप करें।", "Pak de bal op: ga er dichtbij staan en tik op Oppakken."],
        // 6.2: the thrower has nothing to catch.
        "Watch your throw!": ["Watch your throw!", "עקבו אחרי הזריקה שלכם!", "¡Sigue tu lanzamiento!", "تابع رميتك!", "अपनी फेंकी हुई गेंद देखें!", "Kijk waar je bal heen gaat!"],
        // 9.3: steps left after a call.
        "You can take {0} more steps": ["You can take {0} more steps", "ניתן ללכת עוד {0} צעדים", "Puedes dar {0} pasos más", "الخطوات المتبقية لك: {0}", "आप {0} कदम और चल सकते हैं", "Je kunt nog {0} stappen zetten"],
        "You can take 1 more step": ["You can take 1 more step", "ניתן ללכת עוד צעד אחד", "Puedes dar 1 paso más", "يمكنك أن تخطو خطوة واحدة أخرى", "आप 1 कदम और चल सकते हैं", "Je kunt nog 1 stap zetten"],
        "You can't take any more steps": ["You can't take any more steps", "לא ניתן ללכת יותר", "Ya no puedes dar más pasos", "لا يمكنك أن تخطو أكثر", "अब आप और कदम नहीं चल सकते", "Je kunt geen stappen meer zetten"],
        // 9.1: why a name-call catch failed (the reason), and what helps (the tip).
        "Missed: you tapped too early.": ["Missed: you tapped too early.", "לא תפסתם: לחצתם מוקדם מדי.", "No la atrapaste: tocaste demasiado pronto.", "لم تمسكها: لمست مبكرًا جدًا.", "कैच छूट गया: आपने बहुत जल्दी टैप किया।", "Gemist: je tikte te vroeg."],
        "Missed: you tapped too late.": ["Missed: you tapped too late.", "לא תפסתם: לחצתם מאוחר מדי.", "No la atrapaste: tocaste demasiado tarde.", "لم تمسكها: لمست متأخرًا جدًا.", "कैच छूट गया: आपने बहुत देर से टैप किया।", "Gemist: je tikte te laat."],
        "Missed: the ball was too far from you.": ["Missed: the ball was too far from you.", "לא תפסתם: הכדור היה רחוק מדי מכם.", "No la atrapaste: la pelota estaba demasiado lejos.", "لم تمسكها: كانت الكرة بعيدة جدًا عنك.", "कैच छूट गया: गेंद आपसे बहुत दूर थी।", "Gemist: de bal was te ver van je af."],
        "Missed: the ball slipped out of your hands.": ["Missed: the ball slipped out of your hands.", "לא תפסתם: הכדור חמק לכם מהידיים.", "No la atrapaste: se te escapó de las manos.", "لم تمسكها: انزلقت الكرة من يديك.", "कैच छूट गया: गेंद हाथों से फिसल गई।", "Gemist: de bal glipte uit je handen."],
        "Next time, tap just before the ball reaches you.": ["Next time, tap just before the ball reaches you.", "בפעם הבאה לחצו רגע לפני שהכדור מגיע אליכם.", "La próxima vez, toca justo antes de que te llegue la pelota.", "في المرة القادمة، المس قبل وصول الكرة إليك بلحظة.", "अगली बार गेंद आप तक पहुँचने से ठीक पहले टैप करें।", "Tik de volgende keer vlak voordat de bal bij je is."],
        "Next time, stand inside the landing ring.": ["Next time, stand inside the landing ring.", "בפעם הבאה עמדו בתוך טבעת הנחיתה.", "La próxima vez, ponte dentro del círculo de caída.", "في المرة القادمة، قف داخل دائرة الهبوط.", "अगली बार लैंडिंग रिंग के अंदर खड़े हों।", "Ga de volgende keer in de landingsring staan."],
        "Standing still and facing the ball makes catching easier.": ["Standing still and facing the ball makes catching easier.", "קל יותר לתפוס כשעומדים במקום ומסתכלים אל הכדור.", "Es más fácil atraparla si te quedas quieto y miras hacia la pelota.", "يسهل الإمساك بالكرة عندما تقف ثابتًا وتنظر إليها.", "रुककर गेंद की ओर देखने से कैच करना आसान होता है।", "Vangen gaat makkelijker als je stilstaat en naar de bal kijkt."],
        // 3: the Start button starts a game with house players only.
        "Start with house players only": ["Start with house players only", "התחילו רק עם שחקני בית", "Empezar solo con jugadores de la casa", "ابدأ مع شخصيات اللعبة فقط", "सिर्फ़ गेम के खिलाड़ियों के साथ शुरू करें", "Alleen met huisgenoten beginnen"],
        // 2: pointers on the setup page in the first games.
        "Explore more interesting options!": ["Explore more interesting options!", "בדקו עוד אפשרויות מעניינות!", "¡Descubre más opciones interesantes!", "اكتشف المزيد من الخيارات الممتعة!", "और भी मज़ेदार विकल्प देखें!", "Ontdek nog meer leuke opties!"],
        "Day, night and wind": ["Day, night and wind", "יום, לילה ורוח", "Día, noche y viento", "النهار والليل والرياح", "दिन, रात और हवा", "Dag, nacht en wind"],
        "Nicknames: show them or guess them": ["Nicknames: show them or guess them", "כינויים: להציג או לנחש", "Apodos: mostrarlos o adivinarlos", "الألقاب: إظهارها أو تخمينها", "उपनाम: दिखाएँ या अंदाज़ा लगाएँ", "Bijnamen: tonen of raden"],
        "Timer, steps and more": ["Timer, steps and more", "זמן, צעדים ועוד", "Tiempo, pasos y más", "الوقت والخطوات والمزيد", "समय, कदम और बहुत कुछ", "Tijd, stappen en meer"],
        "Choose how you throw": ["Choose how you throw", "כאן בוחרים איך לזרוק", "Elige cómo lanzar", "اختر طريقة الرمي", "चुनें कि आप कैसे फेंकेंगे", "Kies hoe je gooit"],
        // 2: guessing a nickname.
        "Guess the nickname!": ["Guess the nickname!", "נחשו את הכינוי!", "¡Adivina el apodo!", "خمّن اللقب!", "उपनाम का अंदाज़ा लगाएँ!", "Raad de bijnaam!"],
    ]
}
