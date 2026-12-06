import Foundation

/// Android cross/CrossTutorial.kt (MinikCrossPong 5c1aa4d): the interactive guide for the 3/4-player
/// table. Real input, contact and landing rules decide success; nothing scores. Show me / Try it yourself / Try again, like the
/// classic guide. EN/HE texts verbatim; the other languages through `MPText`, call by call as on Android. Android 47ad0c9: the
/// guide starts with the serve (no introduction card), then the table; a failed serve explains what went wrong.
final class CrossTutorial {
    enum Phase { case intro, info, explain, demo, attempt, result }
    enum Kind { case table, serve, returning, team, scoring }
    struct Lesson {
        var kind: Kind
        var expected: Int? = nil
        var server: Int? = nil
    }
    /// Android 0b03418: the house players are the first three of these that do not look like the learner.
    private static let pool = ["minik", "kyra", "mia", "flare"]
    let players: Int
    let control: CrossControl
    /// Android 0b03418 `character`: the player's own character (v36 report item 14.2): the learner is drawn as it, not as a lone
    /// paddle. "" draws the paddle only.
    let character: String
    private let characters: [String]
    private let hebrew: Bool
    private let geometry: CrossGeometry
    /// Left → right as seen from the learner.
    private let left: Int
    private let right: Int
    private let ahead: Int?
    let lessons: [Lesson]
    private(set) var index = 0
    var lesson: Lesson { lessons[index] }
    private(set) var phase = Phase.explain
    var changed = false
    let names: [String]
    private(set) var engine: CrossEngine
    private var demonstrated = false
    var highlight: Int? {
        switch phase {
        case .explain, .demo, .attempt, .result: return lesson.expected
        case .intro, .info: return nil
        }
    }
    var acceptsInput: Bool { phase == .attempt }

    init(players requested: Int, control: CrossControl, names baseNames: [String], hebrew: Bool = false, character: String = "") {
        let n = min(4, max(3, requested))
        players = n; self.control = control; self.hebrew = hebrew; self.character = character
        let cast = Array(CrossTutorial.pool.filter { $0 != character }.prefix(3))
        characters = cast
        let g = CrossGeometry(n)
        geometry = g
        let order = CrossAimMap(g).opponents(0)
        let leftSeat = order[0], rightSeat = order[order.count - 1]
        let aheadSeat: Int? = n == 4 ? order[1] : nil
        left = leftSeat; right = rightSeat; ahead = aheadSeat
        var built: [Lesson] = [Lesson(kind: .serve, expected: rightSeat), Lesson(kind: .table),
                               Lesson(kind: .returning, expected: leftSeat, server: rightSeat), Lesson(kind: .returning, expected: rightSeat, server: leftSeat)]
        if let aheadSeat { built.append(Lesson(kind: .returning, expected: aheadSeat, server: leftSeat)) }
        built.append(Lesson(kind: .team))
        built.append(Lesson(kind: .scoring))
        lessons = built
        let allNames = [baseNames.first ?? "You"] + cast.prefix(n - 1).map { CrossTutorial.house($0).name(hebrew: hebrew) }
        names = allNames
        engine = CrossTutorial.make(players: n, control: control, names: allNames, hebrew: hebrew, lesson: built[0], character: character, characters: cast)
    }
    private static func house(_ id: String) -> MPHousePlayer { MPRoster.find(id) ?? MPRoster.all[0] }
    private static func make(players: Int, control: CrossControl, names: [String], hebrew: Bool, lesson: Lesson, character: String,
                             characters: [String]) -> CrossEngine {
        var seats = [CrossSeat(index: 0, kind: .local, id: "learner", name: names.first ?? "You", characterId: character)]
        for (i, id) in characters.prefix(players - 1).enumerated() {
            let c = house(id)
            seats.append(CrossSeat(index: i + 1, kind: .house, id: "bot_" + id, name: c.name(hebrew: hebrew), bot: c.profile, characterId: id))
        }
        let exercise: CrossExercise
        switch lesson.kind {
        case .serve: exercise = CrossExercise(drill: .serve, expected: lesson.expected)
        case .returning: exercise = CrossExercise(drill: .returning, expected: lesson.expected, server: lesson.server)
        case .table, .team, .scoring: exercise = CrossExercise(drill: .serve)
        }
        let engine = CrossEngine(seats: seats, control: control, target: 5, seed: 42, exercise: exercise)
        engine.paused = true
        return engine
    }
    private func make() -> CrossEngine {
        CrossTutorial.make(players: players, control: control, names: names, hebrew: hebrew, lesson: lesson, character: character, characters: characters)
    }
    private var firstPhase: Phase { [Kind.table, .team, .scoring].contains(lesson.kind) ? .info : .explain }
    /// Android d0bed3b: the last lesson (scoring) has no Next; its card offers Back and closes with its X.
    var canGoNext: Bool { index < lessons.count - 1 }
    @discardableResult func next() -> Bool {
        if phase != .intro {
            if index == lessons.count - 1 { return false }
            index += 1
        }
        phase = firstPhase
        engine = make()
        return true
    }
    /// The card before this one: a lesson's result or practice goes back to its explanation, an explanation to the previous
    /// lesson. Android 47ad0c9: the first lesson's explanation has nothing before it (its Back leaves the guide).
    var canGoBack: Bool { index > 0 || phase == .result || phase == .attempt || phase == .demo }
    func back() {
        switch phase {
        case .result, .demo, .attempt: phase = firstPhase
        default:
            if index == 0 { phase = firstPhase }
            else { index -= 1; phase = firstPhase }
        }
        engine = make()
    }
    /// The control level this tour teaches (the one chosen in Settings).
    func controlName(_ he: Bool) -> String {
        switch control {
        case .beginner: return MPText.t("Beginner", "מתחילים", he)
        case .starter: return MPText.t("Starter", "נינוחה", he) // Android b0cdeb3
        case .standard: return MPText.t("Standard", "רגילה", he)
        case .pro: return MPText.t("Pro", "מקצועני", he)
        }
    }
    func demo() { engine = make(); phase = .demo; demonstrated = false }
    func practice() { engine = make(); phase = .attempt }
    private func drag(_ target: Int?) -> Double {
        if target == left { return players == 4 ? -80 : -55 }
        if target == right { return players == 4 ? 80 : 55 }
        return 0
    }
    func update() {
        if phase == .demo && !demonstrated { drive() }
        if engine.trainingResult != nil && (phase == .demo || phase == .attempt) {
            phase = phase == .demo ? .explain : .result
            engine.paused = true; changed = true
        }
    }
    private func ballAfter(_ ticks: Int) -> MPPoint {
        let probe = CrossBall(geometry, tuning: engine.physics, initial: engine.ballState)
        for _ in 0..<ticks { probe.step(CrossBall.substep) }
        return probe.position
    }
    /// Scripted input through the same touch API the finger uses.
    private func drive() {
        let e = engine
        switch lesson.kind {
        case .serve:
            guard e.status == .yourServe && e.trainingTime >= 0.8 else { return }
            demonstrated = true
            if control == .pro {
                let spot = geometry.toView(0, e.serveSpot(0))
                e.touch(geometry.fromView(0, spot + MPPoint(0, 0.10)))
                // Android 47ad0c9: a gentler swipe whose demonstration lands legally on both tables.
                e.touch(geometry.fromView(0, spot - MPPoint(0, 0.04)), velocity: MPPoint(0.4, -0.8), down: false)
                e.endTouch()
            } else {
                let at = geometry.fromLocal(0, 0.15, 0.8)
                e.touch(at)
                e.touch(at, drag: MPPoint(drag(lesson.expected), 0), down: false)
                e.endTouch()
            }
        case .returning:
            guard e.referee.phase == .receivable && e.referee.receiver == 0 else { return }
            if control == .pro {
                let soon = ballAfter(8)
                if !geometry.inStrikeZone(0, soon) || geometry.toLocal(0, soon).v < CrossGeometry.reach - 0.25 { return }
                demonstrated = true
                let p = geometry.toView(0, soon)
                let lateral: Double
                if lesson.expected == left { lateral = players == 4 ? -0.44 : -0.33 }
                else if lesson.expected == right { lateral = players == 4 ? 0.44 : 0.33 }
                else { lateral = 0 }
                let forward = lesson.expected == ahead ? 0.9 : 0.72
                e.touch(geometry.fromView(0, p + MPPoint(0, 0.07)))
                e.touch(geometry.fromView(0, p - MPPoint(0, 0.05)), velocity: MPPoint(lateral, -forward), down: false)
                e.endTouch()
            } else {
                demonstrated = true
                let path = ballAfter(25)
                e.touch(path)
                e.touch(path, drag: MPPoint(drag(lesson.expected), 0), down: false)
                e.endTouch()
            }
        case .table, .team, .scoring: break
        }
    }
    private func who(_ seat: Int?) -> String {
        guard let seat, seat >= 0, seat < names.count else { return "" }
        return names[seat]
    }
    private func side(_ seat: Int?, _ he: Bool) -> String {
        if seat == left { return MPText.t("on your left", "משמאל", he) }
        if seat == right { return MPText.t("on your right", "מימין", he) }
        return MPText.t("straight ahead", "מולכם", he)
    }
    func card(_ he: Bool) -> (title: String, message: String) {
        func tr(_ en: String, _ hebrewText: String) -> String { MPText.t(en, hebrewText, he) }
        let dragHint: String
        switch control {
        case .beginner:
            dragHint = tr("Keep your paddle in the ball's path: it hits by itself. To choose the player, swipe a little LEFT or RIGHT any time before the ball reaches you; the 🎯 shows who will get it. No swipe sends it straight ahead.",
                          "השאירו את המחבט במסלול הכדור: החבטה אוטומטית. כדי לבחור שחקן, החליקו מעט שמאלה או ימינה בכל רגע לפני שהכדור מגיע אליכם; ה־🎯 מראה מי יקבל אותו. בלי החלקה הכדור הולך ישר.")
        case .starter: // Android b0cdeb3
            // Android 0b03418.
            dragHint = tr("Move into reach, then tap or swipe when the ball comes close to aim. Starter gives you a longer return window.", "זזים אל הכדור, וכשהכדור מתקרב מקישים או מחליקים כדי לכוון. בשליטה נינוחה יש יותר זמן להחזרה.")
        case .standard: // Android d0bed3b: a tap on the other player's court aims there.
            dragHint = tr("When the ball reaches your paddle, tap the other player’s court to aim there, or swipe sideways. A faster swipe hits harder.", "כשהכדור מגיע למחבט, הקישו על הצד של השחקן שאליו תרצו לכוון, או החליקו הצידה. החלקה מהירה חזקה יותר.")
        case .pro:
            dragHint = tr("Swipe through the ball. The swipe's angle picks the player, its speed sets the power — too wide or too hard goes out.", "החליקו דרך הכדור. זווית ההחלקה בוחרת את השחקן ומהירותה את העוצמה — רחב או חזק מדי יוצא החוצה.")
        }
        var title = ""
        var message = ""
        switch phase {
        case .intro:
            title = tr("Let's play Multiplayer Ping Pong!", "בואו נשחק פינג פונג מרובה משתתפים!")
            message = tr("\(players) players share one table and one ball. You are always at the bottom. Send the ball to ANY other player — everybody plays until someone reaches the target score.",
                         "\(players) שחקנים חולקים שולחן אחד וכדור אחד. אתם תמיד למטה. שלחו את הכדור לכל שחקן אחר — כולם משחקים עד שמישהו מגיע לניקוד היעד.")
        case .info:
            if lesson.kind == .team {
                title = CrossText.setTitle(he)
                message = CrossText.setHelp(he)
            } else if lesson.kind == .table {
                title = tr("Your table", "השולחן שלכם")
                message = tr("Each player owns one colored arm of the \(players == 4 ? "cross" : "Y") table. The nets run between the arms. A shot must clear the net and land on ANOTHER player's color. The yellow outline shows who the ball is going to.",
                             "לכל שחקן זרוע צבעונית משלו בשולחן המשותף. הרשתות עוברות בין הזרועות. החבטה צריכה לעבור מעל הרשת ולנחות בצבע של שחקן אחר. המסגרת הצהובה מראה אל מי הכדור בדרך.")
            } else {
                title = tr("How points work", "איך סופרים נקודות")
                // Android aefb7b4: the v36 scoring rules (owner report item 1).
                message = tr("If someone misses your good shot, or returns it into the net, out or onto their own side: you +1, they −1.\nIf your serve is not legal: you −1, nobody else changes.\nScores never go below 0: a player at 0 loses nothing.\nThe serve moves to the next player after every rally. First to the target wins!",
                             "אם מישהו מחמיץ חבטה טובה שלכם, או שההחזרה שלהם פוגעת ברשת, יוצאת מהשולחן או נוחתת בצד שלהם: אתם +1, הם −1.\nאם ההגשה שלכם לא חוקית: אתם −1, לאף אחד אחר אין שינוי.\nהניקוד לא יורד מתחת ל־0: שחקנים ב־0 לא מפסידים נקודות.\nההגשה עוברת לשחקן הבא אחרי כל ראלי. הראשון שמגיע ליעד מנצח!")
            }
        case .explain:
            if lesson.kind == .serve {
                title = tr("Serve", "הגשה")
                if control == .pro {
                    message = tr("Swipe up through the ball. Serve to \(who(lesson.expected)) \(side(lesson.expected, false)): the ball bounces once on your side, then on theirs.",
                                 "החליקו למעלה דרך הכדור. הגישו אל \(who(lesson.expected)) \(side(lesson.expected, true)): הכדור קופץ פעם אחת בצד שלכם ואז אצלם.")
                } else {
                    // Android d0bed3b: tap the receiver's side to serve there, or tap your side and drag toward them.
                    message = tr("Tap \(who(lesson.expected))'s side of the table \(side(lesson.expected, false)) to serve there. You can also tap your side and drag toward them. The ball bounces once on your side, then on theirs.",
                                 "הקישו בצד של \(who(lesson.expected)) \(side(lesson.expected, true)) כדי להגיש לשם. אפשר גם להקיש בצד שלכם ולגרור לכיוונם. הכדור קופץ פעם אחת בצד שלכם ואז אצלם.")
                }
            } else {
                title = tr("Return the ball to \(who(lesson.expected))", "החזרה אל \(who(lesson.expected))")
                message = tr("\(who(lesson.server)) sends you the ball. Return it to \(who(lesson.expected)) \(side(lesson.expected, false)). \(dragHint)",
                             "\(who(lesson.server)) שולח/ת לכם את הכדור. החזירו אותו אל \(who(lesson.expected)) \(side(lesson.expected, true)). \(dragHint)")
            }
        case .result:
            let r = engine.trainingResult
            if r?.success == true {
                title = tr("Well done!", "כל הכבוד!")
                message = tr("The ball reached \(who(lesson.expected)).", "הכדור הגיע אל \(who(lesson.expected)).")
            } else {
                title = tr("Let's try again", "בואו ננסה שוב")
                if r?.kind == .net { message = tr("That hit the net. Hit a little later or gentler.", "הכדור פגע ברשת. נסו קצת מאוחר יותר או בעדינות.") }
                else if r?.kind == .out || r?.kind == .ownSide { message = tr("That landed out. Use a smaller sideways drag.", "הכדור יצא. נסו גרירה קטנה יותר הצידה.") }
                else if r?.kind == .badServe {
                    // Android 47ad0c9: the retry names what went wrong with the serve.
                    switch r?.serveFault {
                    case .backward?: message = tr("Your swipe went sideways or down. Start below the ball and swipe up through it toward the other player.", "ההחלקה הייתה לצד או למטה. התחילו מתחת לכדור והחליקו דרכו למעלה לכיוון השחקן השני.")
                    case .weak?: message = tr("The swipe was too short or slow. Start below the ball and make a longer upward swipe through it.", "ההחלקה הייתה קצרה או איטית מדי. התחילו מתחת לכדור והחליקו דרכו למעלה בתנועה ארוכה יותר.")
                    case .ownBounce?: message = tr("The first bounce missed your serving area. Tap near the middle of your own colored arm before dragging sideways to aim.", "הקפיצה הראשונה החמיצה את אזור ההגשה שלכם. הקישו ליד מרכז הזרוע הצבעונית שלכם, ואז גררו לצד כדי לכוון.")
                    default: message = tr("The ball bounced on your side again instead of reaching the other player. Start nearer the middle of your arm and use a smaller sideways drag.", "הכדור קפץ שוב בצד שלכם במקום להגיע ליריב. התחילו קרוב יותר למרכז הזרוע שלכם וגררו מעט פחות לצד.")
                    }
                }
                else if r?.kind == .missed { message = tr("The ball got past you. \(dragHint)", "הכדור עבר אתכם. \(dragHint)") }
                else if let receiver = r?.receiver {
                    message = tr("It went to \(who(receiver)). Aim \(side(lesson.expected, false)) for \(who(lesson.expected)).",
                                 "הכדור הגיע אל \(who(receiver)). כוונו \(side(lesson.expected, true)) אל \(who(lesson.expected)).")
                } else { message = dragHint }
            }
        case .demo, .attempt: break
        }
        // Android: the English line is looked up first (its control name is already translated), then chosen against Hebrew.
        // Android 91541e1: a no-break space keeps the gear on the line of the word before it, so "(⚙)" never wraps alone.
        let prefix = MPText.t(MPText.t("Controls: \(controlName(false)) (change it in Settings\u{00A0}⚙)\n\n"), "רמת שליטה: \(controlName(true)) (אפשר לשנות בהגדרות\u{00A0}⚙)\n\n", he)
        return (title, prefix + message)
    }
    func statusText(_ he: Bool) -> String {
        func tr(_ en: String, _ hebrewText: String) -> String { MPText.t(en, hebrewText, he) }
        let step = "\(index + 1)/\(lessons.count) · \(controlName(he)) · "
        switch phase {
        case .demo: return step + tr("Watch how it's done", "צפו איך עושים את זה")
        case .attempt: return step + tr("Your turn! Send it to \(who(lesson.expected))", "תורכם! שלחו אל \(who(lesson.expected))")
        default: return step + tr("How to play", "איך משחקים")
        }
    }
}
