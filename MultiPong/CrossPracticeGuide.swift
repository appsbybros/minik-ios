import Foundation

/// Android cross/CrossPracticeGuide.kt (MinikCrossPong c93e760, dd94c09; strip hints 5d4719b): the Daily Challenge and Learn instructions and the live
/// tip describe the assisted practice gestures (drag the player to meet the ball, tap a court to aim; the paddle hits
/// automatically). Competitive controls are unchanged. English and Hebrew verbatim; the other languages through `MPText` (the
/// catalog group dailyGuide2026).
enum CrossPracticeGuide {
    private static func t0(_ he: Bool) -> String { MPText.t("Drag your player left or right to meet the ball. The paddle hits automatically.", "גררו את הדמות ימינה או שמאלה כדי לפגוש את הכדור. המחבט חובט אוטומטית.", he) }
    private static func t1(_ he: Bool) -> String { MPText.t("To aim, tap a spot on another court before contact. Each safe return counts.", "כדי לכוון, הקישו על נקודה בצד אחר לפני החבטה. כל החזרה שנוחתת על השולחן נחשבת.", he) }
    private static func t2(_ he: Bool) -> String { MPText.t("Tap the gold target first, then drag your player left or right to meet the ball.", "קודם הקישו על המטרה הזהובה, ואז גררו את הדמות ימינה או שמאלה כדי לפגוש את הכדור.", he) }
    private static func t3(_ he: Bool) -> String { MPText.t("The paddle returns toward your selected spot automatically. A hit on the target counts.", "המחבט מחזיר אוטומטית לכיוון הנקודה שבחרתם. פגיעה במטרה נחשבת.", he) }
    private static func t4(_ he: Bool) -> String { MPText.t("Follow the numbered gold targets in order.", "עברו לפי הסדר בין המטרות הזהובות הממוספרות.", he) }
    private static func t5(_ he: Bool) -> String { MPText.t("Meet the ball on your left for a backhand.", "פגשו את הכדור בצד שמאל שלכם לחבטת גב כף היד.", he) }
    private static func t6(_ he: Bool) -> String { MPText.t("Meet the ball on your right for a forehand.", "פגשו את הכדור בצד ימין שלכם לחבטת כף היד.", he) }
    private static func t7(_ he: Bool) -> String { MPText.t("Tap the highlighted court to serve. The ball must bounce on your side, then on the highlighted court.", "הקישו על הצד המודגש כדי להגיש. הכדור צריך לקפוץ בצד שלכם ואז בצד המודגש.", he) }
    private static func t8(_ he: Bool) -> String { MPText.t("Tap your teammate's court, then drag left or right to meet the ball. The paddle passes automatically. One teammate pass is allowed before returning to an opponent.", "הקישו על הצד של חבר הקבוצה ואז גררו ימינה או שמאלה כדי לפגוש את הכדור. המחבט מוסר אוטומטית. מותרת מסירה אחת לחבר לפני שמחזירים ליריב.", he) }
    private static func t9(_ he: Bool) -> String { MPText.t("Drag your player into the ball's path. Tap twice quickly near the approaching ball to send a high pass to your teammate.", "גררו את הדמות למסלול הכדור. הקישו פעמיים במהירות ליד הכדור המתקרב כדי למסור כדור גבוה לחבר הקבוצה.", he) }
    private static func t10(_ he: Bool) -> String { MPText.t("Your teammate sends a high pass. Wait for it to bounce on your court, then swipe up through the ball toward an opponent. This smash needs a swipe, not an automatic hit.", "חבר הקבוצה מוסר כדור גבוה. חכו לקפיצה בצד שלכם ואז החליקו למעלה דרך הכדור לכיוון יריב. ההנחתה הזאת דורשת החלקה, ולא חבטה אוטומטית.", he) }
    private static func t11(_ he: Bool) -> String { MPText.t("Tap opponents' courts to aim and drag left or right to meet the ball. Returns paint; serves do not. Cover more territory in 90 seconds and make at least three returns yourself.", "הקישו על צדדי היריבים כדי לכוון וגררו ימינה או שמאלה כדי לפגוש את הכדור. החזרות צובעות; הגשות לא. כסו יותר שטח בתוך 90 שניות והחזירו לפחות שלושה כדורים בעצמכם.", he) }
    private static func t12(_ he: Bool) -> String { MPText.t("Tap the gold target to start the next ball.", "הקישו על המטרה הזהובה כדי להתחיל את הכדור הבא.", he) }
    private static func t13(_ he: Bool) -> String { MPText.t("Target chosen. Drag left or right to meet the ball.", "המטרה נבחרה. גררו ימינה או שמאלה כדי לפגוש את הכדור.", he) }
    private static func t14(_ he: Bool) -> String { MPText.t("Drag left or right. The paddle hits automatically.", "גררו ימינה או שמאלה. המחבט חובט אוטומטית.", he) }
    private static func t15(_ he: Bool) -> String { MPText.t("Wait for your teammate's high pass.", "חכו למסירה הגבוהה של חבר הקבוצה.", he) }
    private static func t16(_ he: Bool) -> String { MPText.t("Tap your teammate's court, then meet the ball.", "הקישו על הצד של חבר הקבוצה ואז פגשו את הכדור.", he) }
    /// Android `instruction`: the stage brief, the Help card (after the controls line) and the Learn lessons.
    // Android 0b03418: the same lessons at the other control levels (v36 report item 10: the daily challenge uses the app-wide
    // level).
    private static func meet(_ he: Bool, _ c: CrossControl) -> String {
        switch c {
        case .beginner: return t0(he)
        case .pro: return MPText.t("Move your paddle into the ball's path, then swipe up through the ball to return it.", "הזיזו את המחבט למסלול הכדור, ואז החליקו למעלה דרך הכדור כדי להחזיר אותו.", he)
        case .starter, .standard: return MPText.t("Drag your player left or right to meet the ball, then tap when it comes close to return it.", "גררו את הדמות ימינה או שמאלה כדי לפגוש את הכדור, ואז הקישו כשהוא מתקרב כדי להחזיר אותו.", he)
        }
    }
    private static func toSpot(_ he: Bool, _ c: CrossControl) -> String {
        if c == .beginner { return t3(he) }
        return MPText.t("Your return goes toward your selected spot. A hit on the target counts.", "ההחזרה שלכם הולכת לכיוון הנקודה שבחרתם. פגיעה במטרה נחשבת.", he)
    }
    private static func hitTip(_ he: Bool, _ c: CrossControl) -> String {
        switch c {
        case .beginner: return t14(he)
        case .pro: return MPText.t("Swipe up through the ball when it reaches you.", "החליקו למעלה דרך הכדור כשהוא מגיע אליכם.", he)
        case .starter, .standard: return MPText.t("Drag left or right, then tap when the ball is close.", "גררו ימינה או שמאלה, ואז הקישו כשהכדור קרוב.", he)
        }
    }
    // Team stages at the app-wide level too (v36 follow-up): Starter and Standard tap to return, Pro swipes through the ball.
    private static func pass(_ he: Bool, _ c: CrossControl) -> String {
        switch c {
        case .beginner: return t8(he)
        case .pro: return MPText.t("Swipe up through the ball toward your teammate's court to pass it. One teammate pass is allowed before returning to an opponent.", "החליקו למעלה דרך הכדור לעבר הצד של חבר הקבוצה כדי למסור. מותרת מסירה אחת לחבר לפני שמחזירים ליריב.", he)
        case .starter, .standard: return MPText.t("Tap your teammate's court, then drag left or right to meet the ball and tap when it comes close to pass it. One teammate pass is allowed before returning to an opponent.", "הקישו על הצד של חבר הקבוצה, ואז גררו ימינה או שמאלה כדי לפגוש את הכדור והקישו כשהוא מתקרב כדי למסור. מותרת מסירה אחת לחבר לפני שמחזירים ליריב.", he)
        }
    }
    private static func paint(_ he: Bool, _ c: CrossControl) -> String {
        switch c {
        case .beginner: return t11(he)
        case .pro: return MPText.t("Swipe up through the ball toward an opponent's court. Returns paint; serves do not. Cover more territory in 90 seconds and make at least three returns yourself.", "החליקו למעלה דרך הכדור לעבר הצד של יריב. החזרות צובעות; הגשות לא. כסו יותר שטח בתוך 90 שניות והחזירו לפחות שלושה כדורים בעצמכם.", he)
        case .starter, .standard: return MPText.t("Tap opponents' courts to aim, drag left or right to meet the ball, then tap when it comes close. Returns paint; serves do not. Cover more territory in 90 seconds and make at least three returns yourself.", "הקישו על צדדי היריבים כדי לכוון, גררו ימינה או שמאלה כדי לפגוש את הכדור, ואז הקישו כשהוא מתקרב. החזרות צובעות; הגשות לא. כסו יותר שטח בתוך 90 שניות והחזירו לפחות שלושה כדורים בעצמכם.", he)
        }
    }
    private static func serve(_ he: Bool, _ c: CrossControl) -> String {
        if c == .pro { return MPText.t("Swipe up through the ball toward the highlighted court to serve. The ball must bounce on your side, then on the highlighted court.", "החליקו למעלה דרך הכדור לעבר הצד המודגש כדי להגיש. הכדור צריך לקפוץ בצד שלכם ואז בצד המודגש.", he) }
        return t7(he)
    }
    /// Android 0b03418 `serveTip`: the serving stage's short tip: `tap` (the tapping levels' text) or Pro's swipe.
    /// Android 5d4719b: a hint (LandscapeStrip), so the landscape strip keeps the title and the progress alone when the three do
    /// not fit at the minimum size.
    static func serveTip(_ he: Bool, _ c: CrossControl, tap: String) -> String { LandscapeStrip.hint(serveTipText(he, c, tap: tap), "") }
    private static func serveTipText(_ he: Bool, _ c: CrossControl, tap: String) -> String {
        if c == .pro { return MPText.t("Swipe up through the ball toward the highlighted court.", "החליקו למעלה דרך הכדור לעבר הצד המודגש.", he) }
        return tap
    }
    static func instruction(_ s: CrossStage, _ he: Bool, _ c: CrossControl = .beginner) -> String {
        switch s.skill {
        case .serve: return serve(he, c)
        case .returning, .defend: return meet(he, c) + "\n\n" + t1(he)
        case .aim: return t2(he) + "\n\n" + toSpot(he, c)
        case .backhand: return t2(he) + "\n\n" + t5(he) + " " + toSpot(he, c)
        case .forehand: return t2(he) + "\n\n" + t6(he) + " " + toSpot(he, c)
        case .shape: return t4(he) + "\n\n" + t2(he) + " " + toSpot(he, c)
        case .pass: return pass(he, c)
        case .set: return t9(he)
        case .smash: return t10(he)
        case .paint: return paint(he, c)
        }
    }
    /// Android `tip`: the live tip of a practice. An aiming lesson asks for the gold target until one is chosen (the feeder waits,
    /// CrossPractice.advance); the set practice shows the double-tap hint while it applies. Android 5d4719b: a hint
    /// (LandscapeStrip), so the landscape strip keeps the title and the progress alone when the three do not fit at the minimum
    /// size (portrait and the lesson's own page always show it).
    static func tip(_ p: CrossPractice, _ he: Bool) -> String { LandscapeStrip.hint(tipText(p, he), "") }
    private static func tipText(_ p: CrossPractice, _ he: Bool) -> String {
        if p.stage.aimed { return p.engine.selectedAim == nil ? t12(he) : t13(he) }
        switch p.stage.skill {
        case .pass: return t16(he)
        case .set:
            if let tip = CrossText.setTip(p.engine, he) { return tip }
            return p.control == .beginner ? t14(he) : MPText.t("Drag your player into the ball's path.", "גררו את הדמות למסלול הכדור.", he)
        case .smash: return t15(he)
        default: return hitTip(he, p.control)
        }
    }
}
