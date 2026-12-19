import UIKit
import XCTest
@testable import MinikPlus

/// Android LabContentTest (syllables, speech), EnHebrewVoiceTest and the iOS clip keys: what the Magic Lab's
/// voices are given, and that every word, picture and English clip it needs is in the app.
final class MagicLabSpeechTests: XCTestCase {
    private func n(_ s: String) -> String { LabNikud.normalize(s) }

    // MARK: Syllables and chunks

    func testFirstSyllableAndChunks() {
        XCTAssertEqual(LabNikud.firstSyllableText("מִטָּה"), n("מִ"))
        XCTAssertEqual(LabNikud.firstSyllableText(n("דּוֹב")), n("דּוֹ"))
        XCTAssertEqual(LabNikud.firstSyllableText("סוּס"), n("סוּ"))
        XCTAssertEqual(LabNikud.firstSyllableText("אֹזֶן"), n("אֹ"))
        XCTAssertNil(LabNikud.firstSyllable("גְּלִידָה"))
        XCTAssertEqual(LabNikud.readingChunks(n("גְּלִידָה")), ["גְּ", "לִי", "דָה"].map(n))
        XCTAssertEqual(LabNikud.readingChunks("מְנוֹרָה"), ["מְ", "נוֹ", "רָה"].map(n))
        XCTAssertEqual(LabNikud.vowels("אוֹטוֹבּוּס"), [.o, .o, .u])
        XCTAssertTrue(LabContent.word("כּוֹכָב").needsDagesh)
        XCTAssertFalse(LabContent.word("דָּג").needsDagesh)
        XCTAssertTrue(LabContent.word("לֵב").needsDagesh)
    }

    func testSoundsAreSpelledAsTinyWords() {
        let pairs: [(String, String)] = [
            ("מִ", "מִי"), ("מָ", "מָה"), ("מַ", "מָה"), ("כַּ", "קָה"), ("כָ", "חָה"), ("בָ", "וָה"), ("שֻׁ", "שׁוּ"),
            ("תּוֹ", "טוֹ"), ("עִ", "אִי"), ("תַּ", "תָּא"), ("שֵׂ", "סֶה"), ("פַ", "פָא"), ("פָּ", "פָּא"),
        ]
        for (written, said) in pairs { XCTAssertEqual(LabSpeech.syllable(written), n(said), written) }
    }

    func testTheInstructionsGetTheOwnersWords() {
        func i(_ s: String) -> String { LabSpeech.hebrewInstruction(s) }
        XCTAssertEqual(i("בחרו את התמונה"), n("בִּחְרוּ") + " את התמונה")
        XCTAssertEqual(i("לחצו על הכפתור"), n("לִחְצוּ") + " על הכפתור")
        XCTAssertEqual(i("הקשיבו לצליל ובחרו"), n("הַקְשִׁיבוּ") + " לצליל " + n("וּבִחְרוּ"))
        XCTAssertEqual(i("קראו ומצאו"), n("קִרְאוּ וּמִצְאוּ"))
        XCTAssertEqual(i("מבחרו"), "מבחרו") // inside another word: left as it is
        XCTAssertEqual(i("ברוכים הבאים למעבדת הקסמים!"), "ברוכים הבאים למעבדאת הקסמים!")
        XCTAssertEqual(i("הצליל שלה משתנה."), "הצליל שלה " + n("מִשְׁתַּנֶּה") + ".")
        XCTAssertEqual(i("האותיות ב, כ ו־פ, הצליל"), "האותיות ב, כ " + n("וְ־פ") + ", הצליל")
        XCTAssertEqual(i("קסם השווא!"), "קסם השבא!")
        XCTAssertEqual(i("שמתחילה בצליל:"), "שמתחילה " + n("בַּצליל") + ":")
        XCTAssertEqual(i("שיקויי ניקוד"), "שיקויי ניקוד")
        XCTAssertEqual(i("בואו נתרגל!"), "בואו " + n("נְתַרְגֵּל") + "!")
        XCTAssertEqual(i("קסם חדש: חולם!"), "קסם חדש: " + n("חוֹלָם") + "!")
        XCTAssertEqual(i("קסם חדש: סגול וצירה!"), "קסם חדש: " + n("סֶגּוֹל וְצֵירֵה") + "!")
    }

    func testContentSpeech() {
        func c(_ s: String) -> String { LabSpeech.hebrewContent(s) }
        XCTAssertEqual(n(c("מִינִיק אוֹכֵל תַּפּוּחַ.")), n("מִינִק אוֹכֵאל תַּפּוּחַ."))
        XCTAssertEqual(n(c("מִינִיק בּוֹעֵט בַּכַּדּוּר.")), n("מִינִק בּוֹעֵט בַּקָּדוּר."))
        XCTAssertEqual(n(c("לְמִינִיק יֵשׁ כַּדּוּר אָדֹם.")), n("לְמִינִיק יֵשׁ כַּדּוּר אָדֹם."))
        XCTAssertEqual(c(LabContent.words.first { $0.picture == "kiwi" }!.pointed), "kiwi")
        XCTAssertEqual(n(c(LabContent.words.first { $0.picture == "castle" }!.pointed)), n("טִירָא"))
        XCTAssertEqual(c(n("מִי")), n("מִי"))
    }

    /// The English lab's Hebrew lines as the owner approved them on Android (rounds 5 and 6, 2026-12-16).
    func testTheEnglishLabsHebrewLines() {
        func check(_ screen: String, _ recorded: String) {
            XCTAssertEqual(EnHebrewVoice.say(screen), LabSpeech.hebrewInstruction(recorded), screen)
        }
        check("למדתם קסם חדש: משפחות מילים!", "למדתם קסם חדש: מִשְׁפָּחוֹת מילים!")
        check("למדתם קסם חדש: ar, or, er!", "למדתם קסם חדש: אַר, אוֹר, אֶר!")
        check("הקשיבו לצליל. איזו אות עושה אותו?", "הקשיבו לצליל. איזו אות עוֹשָׂה אותו?")
        check("הקשיבו לתנועה. באיזו תמונה יש את הצליל הזה?", "הקשיבו לַתְּנוּעָה. באיזו תמונה יש את הצליל הזה?")
        check("לכל אות יש שם ויש צליל. הקשיבו: קודם השם, ואחר כך הצליל.", "לכל אות יש שֵׁם ויש צליל. הקשיבו: קודם השם, ואחר כך הצליל.")
        check("כל מילה מתחילה בצליל. הקשיבו לצליל הראשון.", "כל מילה מתחילה בְּצליל. הקשיבו לצליל הראשון.")
        check("מילים ארוכות קוראים בחלקים: קוראים כל חלק, ואז מחברים.", "מילים ארוכות קוראים בְּחֲלָקִים: קוראים כל חלק, ואז מחברים.")
        check("כשהאות R מגיעה אחרי תנועה, הצליל של התנועה משתנה.", "כשהאות אַר מגיעה אחרי תנועה, הצליל של התנועה משתנה.")
        for line in [
            "איזו תמונה מתחילה בצליל של האות?", "הקשיבו לצליל. איזו תנועה עושה אותו?",
            "האות E הקסומה! כשהיא בסוף המילה, התנועה אומרת את השם שלה.", "עזרו למיניק למצוא את המילה שמתחילה בצליל:",
        ] {
            XCTAssertEqual(EnHebrewVoice.say(line), LabSpeech.hebrewInstruction(line), line)
        }
        XCTAssertEqual(EnHebrewVoice.say("מצאו את האות הקטנה שמתאימה לאות הגדולה:"),
                       LabSpeech.hebrewInstruction("מצאו את האות הקטנה שמתאימה לָאוֹת הגדולה:"))
    }

    // MARK: Hila's clips

    /// A sound has a clip of its own (tools/hebrew-speech/magic_lab.py names them the same way): מָה and מֶה would
    /// both lose their points in HebrewRecordedSpeech.key.
    func testSoundsHaveTheirOwnClipKeys() {
        XCTAssertEqual(LabSpeech.soundClipKey(n("מָה")), "magiclab sound מ kamatz ה")
        XCTAssertEqual(LabSpeech.soundClipKey(n("שׁוּ")), "magiclab sound ש shindot ו dagesh")
        XCTAssertNotEqual(HebrewRecordedSpeech.key(LabSpeech.soundClipKey(n("מָה"))),
                          HebrewRecordedSpeech.key(LabSpeech.soundClipKey(n("מֶה"))))
        XCTAssertTrue(LabSpeech.isSound(n("מִי")))
        XCTAssertFalse(LabSpeech.isSound(n("מִטָּה")))
        // The script's list: every letter of the lab with every vowel, dagesh and dot (99 spellings).
        XCTAssertEqual(LabSpeech.soundSpellings.count, 99)
    }

    /// Every sound a task or a lesson says is one of the recorded sounds, and never holds a shva.
    @MainActor
    func testEverySoundSaidIsRecorded() {
        for topic in LabTopic.allCases {
            let maker = LabTaskMaker(random: MagicLabRandom(seed: UInt64(10 + topic.ordinal)))
            for stage in 0 ..< topic.stages {
                for i in 0 ..< 60 {
                    let t = maker.next(topic, stage: stage, LabProgress(topic: topic.ordinal, stage: stage), index: i)
                    let screen = HebrewLabCourse.screenTask(t)
                    let said = [screen.autoContent, screen.buttonContent, screen.hint] + screen.answerSay + screen.wrongSay
                        + screen.bottleSay + screen.badgeSay
                    for case .hebrew(let text)? in said {
                        XCTAssertFalse(LabNikud.contains(text, LabNikud.shva) && LabSpeech.isSound(text), text)
                        let isContent = LabContent.words.contains { $0.pointed == n(text) }
                            || LabContent.sentences.contains { $0.pointed == n(text) }
                        XCTAssertTrue(isContent || LabSpeech.isSound(text), "\(topic) \(stage): \(text)")
                    }
                }
            }
        }
    }

    // MARK: Pictures and clips in the app

    func testEveryPictureAndClipIsInTheApp() {
        for word in LabContent.words { XCTAssertNotNil(UIImage(named: word.picture), word.picture) }
        for s in LabContent.sentences {
            for scene in [s.scene] + s.others { XCTAssertNotNil(UIImage(named: LabContent.scenePicture(scene)), scene) }
        }
        for sound in EnClips.sounds { XCTAssertNotNil(EnClips.url(sound), "en_ph_\(sound).mp3") }
        XCTAssertNotNil(Bundle.main.url(forResource: "magic_lab_level_up", withExtension: "mp4"))
        XCTAssertNotNil(UIImage(named: "magic_lab_minik"))
        for picture in Set(EnContent.pictures.values) { XCTAssertNotNil(UIImage(named: picture), picture) }
        for s in EnContent.sentences {
            for picture in [s.picture] + s.others { XCTAssertNotNil(UIImage(named: picture), picture) }
        }
    }
}
