import Foundation

/// Android cross/CrossText.kt (MinikCrossPong 5c1aa4d; working tree on 828c6fc, 2026-10-04; v36 round aefb7b4, 0b03418, 21237ac,
/// ef36941, the landscape strip's hints 5d4719b and the unbroken point line 7a00c49): status and rally explanations from the local seat's point of view (EN/HE verbatim, gender-neutral Hebrew plural;
/// Spanish, Arabic, Hindi and Dutch through `MPText`).
enum CrossText {
    /// Android ef36941 `teamName`: one team's players as a single name, in every interface language: "Flare and Mia", "Flare y Mia",
    /// "Flare و Mia", Hebrew "you and Mia". The joining word is the catalog's " and ". Hebrew writes its ו on the next name, with a
    /// maqaf only before a name that does not start with a Hebrew letter (like "ב־DNA" in the Academy's punctuation rules); Arabic
    /// writes و on a name in Arabic letters; Spanish says "e" before an i sound ("Mia e Isabel").
    ///
    /// Android f1ec8ee/86b9e6b (v36 QA re-check): each name is a first-strong isolate (FSI…PDI), so a name in the other writing
    /// direction never moves the joining word or the order, and a mixed nickname keeps the order it has on its own (name tags,
    /// result rows): "Flare בקיץ" stays "Flare בקיץ" inside "SuperFlare ו־Flare בקיץ" instead of turning into "בקיץ Flare". Names
    /// may arrive already isolated (online play); their own isolates are replaced. A team name wraps only between names: spaces
    /// inside a name do not break (no-break spaces), and the joining word stays with the name after it (`keepWithNext`).
    static func teamName(_ names: [String], hebrew he: Bool = MPText.language == "he") -> String {
        let and = MPText.t(" and ", " ו־", he)
        let language = he ? "he" : MPText.language
        var text = ""
        for (i, raw) in names.enumerated() {
            // Android `ISOLATES`: the left-to-right, right-to-left and first-strong isolates and their end (U+2066 to U+2069).
            var kept = String.UnicodeScalarView()
            kept.append(contentsOf: raw.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) })
            let name = String(kept)
            if i > 0 {
                // Android `filterNot { Character.getType(it) == Character.FORMAT }`: marks do not count as letters.
                var plain = String.UnicodeScalarView()
                plain.append(contentsOf: name.unicodeScalars.filter { $0.properties.generalCategory != .format })
                text += keepWithNext(join(and, String(plain), language))
            }
            text += "\u{2068}" + name.replacingOccurrences(of: " ", with: "\u{00A0}") + "\u{2069}"
        }
        return text
    }
    /// Android `keepWithNext`: the joining word never ends a line: its last space does not break, and a word joiner holds a ו, ו־
    /// or و that is written on the next name. The space before the joining word is the only break between two names.
    private static func keepWithNext(_ and: String) -> String { and.hasSuffix(" ") ? String(and.dropLast()) + "\u{00A0}" : and + "\u{2060}" }
    private static func join(_ and: String, _ next: String, _ language: String) -> String {
        guard let first = next.unicodeScalars.first else { return and }
        switch language {
        case "he":
            // Hebrew letters alef to tav (U+05D0 to U+05EA): the ו joins without the maqaf.
            guard (0x05D0...0x05EA).contains(first.value) else { return and }
            var scalars = and.unicodeScalars
            if scalars.last == "\u{05BE}" { scalars.removeLast() }
            return String(scalars)
        case "ar":
            // Android Character.UnicodeBlock.ARABIC (U+0600 to U+06FF): و joins the next word (trimEnd).
            guard (0x0600...0x06FF).contains(first.value) else { return and }
            var scalars = and.unicodeScalars
            while let last = scalars.last, last.properties.isWhitespace { scalars.removeLast() }
            return String(scalars)
        case "es":
            let w = Array(next.lowercased().unicodeScalars)
            let at = w.count >= 2 && w[0] == "h" && (w[1] == "i" || w[1] == "\u{ED}") ? 1 : 0
            let i: Unicode.Scalar? = at < w.count ? w[at] : nil
            let after: Unicode.Scalar? = at + 1 < w.count ? w[at + 1] : nil
            let vowels = Set("aeiou\u{E1}\u{E9}\u{F3}\u{FA}".unicodeScalars)
            var isSound = i == "\u{ED}"
            if i == "i" {
                if let after { isSound = !vowels.contains(after) } else { isSound = true }
            }
            return isSound ? and.replacingOccurrences(of: " y ", with: " e ") : and
        default:
            return and
        }
    }
    // ---- team play (Android CrossText, 5c1aa4d) ----
    static func setTitle(_ he: Bool) -> String { MPText.t("Team play: set up a smash", "משחק קבוצתי: מכינים הנחתה", he) }
    static func setButton(_ he: Bool) -> String { MPText.t("Set up teammate", "הרמה לחבר", he) }
    static func setHelp(_ he: Bool) -> String {
        MPText.t("In team play, tap twice quickly near the approaching ball to send a high pass to your teammate. Keep your paddle in the ball's path: you still need to make contact.\n\nYour teammate waits for the bounce, then swipes through the ball toward an opponent to smash.\n\nThis double-tap works in every control mode and applies to this return only. Only one teammate pass is allowed before sending the ball to the other team. This is a return move, not a serve. In landscape, the camera icon switches between a larger action view and fitting all players.",
                 "במשחק קבוצתי, הקישו פעמיים במהירות ליד הכדור המתקרב כדי למסור כדור גבוה לחבר הקבוצה. השאירו את המחבט במסלול הכדור: עדיין צריך לפגוע בו.\n\nחבר הקבוצה מחכה לקפיצה, ואז מחליק דרך הכדור לכיוון יריב כדי להנחית.\n\nהקשה כפולה פועלת בכל סוגי השליטה ורק להחזרה הזאת. מותרת רק מסירה אחת לחבר לפני שמחזירים לקבוצה היריבה. זו פעולת החזרה, לא הגשה. במצב אופקי, סמל המצלמה מחליף בין תצוגת פעולה גדולה לתצוגה של כל השחקנים.", he)
    }
    /// The double-tap hint while the ball comes to the local player and the one friendly pass is still free.
    static func setTip(_ e: CrossEngine, _ he: Bool) -> String? {
        guard let local = e.localSeat else { return nil }
        if e.paused || e.teammate(local) == nil || e.receivingSet || e.teamFlight?.friendlyHits != 0 ||
            e.predictedReceiver != local || e.referee.phase == .resolved || e.referee.mayServe(local) { return nil }
        // Android 5d4719b: hints (LandscapeStrip): in the landscape strip only when they fit at the minimum size.
        let coming = MPText.t("The ball is coming to you!", "הכדור בדרך אליכם!", he)
        if e.setArmed { return LandscapeStrip.hint(MPText.t("Set ready! Meet the ball to lift it to your teammate.", "ההרמה מוכנה! פגשו את הכדור כדי להרים לחבר.", he), coming) }
        return LandscapeStrip.hint(MPText.t("Double-tap near the ball to set up your teammate's smash.", "הקישו פעמיים ליד הכדור להרמה לחבר שינחית.", he), coming)
    }
    /// Android 0b03418 `teamPlayTip`: team games at the app-wide level: what to do while the ball is in play. `beginner` is the
    /// screen's own Beginner text.
    static func teamPlayTip(_ e: CrossEngine, _ he: Bool, beginner: String) -> String {
        LandscapeStrip.hint(teamPlayTipText(e, he, beginner: beginner), "")
    }
    private static func teamPlayTipText(_ e: CrossEngine, _ he: Bool, beginner: String) -> String {
        switch e.control {
        case .beginner: return beginner
        case .pro: return MPText.t("Swipe through the ball toward a player.", "החליקו דרך הכדור לעבר שחקן.", he)
        case .starter, .standard:
            return MPText.t("Choose your target. Move to the ball and tap when it comes close.", "בחרו יעד. זוזו אל הכדור והקישו כשהוא מתקרב.", he)
        }
    }
    /// Android 0b03418 `teamServeTip`: the team serve hint: `tap` for the tapping levels, a swipe through the ball at Pro.
    static func teamServeTip(_ e: CrossEngine, _ he: Bool, tap: String) -> String {
        LandscapeStrip.hint(teamServeTipText(e, he, tap: tap), MPText.t("Your serve", "ההגשה שלכם", he))
    }
    private static func teamServeTipText(_ e: CrossEngine, _ he: Bool, tap: String) -> String {
        if e.control == .pro { return MPText.t("Your serve: Swipe up through the ball toward a player.", "ההגשה שלכם: החליקו למעלה דרך הכדור לעבר שחקן.", he) }
        return tap
    }
    /// Android 971e958 `receivingSetTip`: while the teammate's high pass comes to the local player, wait for its bounce; once it
    /// has bounced (receivable), swipe up through it to smash. Replaces "Swipe now to smash!" on the journey and team courts.
    static func receivingSetTip(_ e: CrossEngine, _ he: Bool) -> String {
        LandscapeStrip.hint(receivingSetTipText(e, he), MPText.t("The ball is coming to you!", "הכדור בדרך אליכם!", he))
    }
    private static func receivingSetTipText(_ e: CrossEngine, _ he: Bool) -> String {
        if e.referee.phase == .receivable {
            return MPText.t("Swipe up through the bounced ball to smash.", "החליקו למעלה דרך הכדור אחרי הקפיצה כדי להנחית.", he)
        }
        return MPText.t("Your teammate is setting for you. Wait for the bounce.", "חבר הקבוצה מרים לכם. חכו לקפיצה בצד שלכם.", he)
    }
    /// Android aefb7b4 `teamOutcome`: team games: who missed or erred, then which team scored (owner report v36 item 21.3: a house
    /// player's miss must never look like a point handed to the wrong team). `names` are by seat; nil (a screen that does not pass
    /// them yet) uses the engine's seat names.
    static func teamOutcome(_ e: CrossEngine, local: Int, names: [String]? = nil, _ he: Bool) -> String? {
        if e.referee.phase != .resolved { return nil }
        guard let o = e.referee.lastOutcome else { return nil }
        let why = reason(o, names: names ?? e.seats.map { $0.name }, local: local, hebrew: he)
        guard let scored = e.geometry.seats.first(where: { $0 < o.deltas.count && o.deltas[$0] > 0 }) else { return why }
        let point = e.teams?.same(scored, local) == true ? phrase("your team {0}", "הקבוצה שלכם {0}", he, signed(1, hebrew: he))
            : phrase("the other team {0}", "הקבוצה היריבה {0}", he, signed(1, hebrew: he))
        return why + ": " + glued(point, signed(1, hebrew: he))
    }
    /// Android aefb7b4 `finishedStatus`: a finished fixture (owner report v36, lead follow-up): never "Saving result…" over the
    /// deciding rally. An elimination table that ends with two left says who went out (and, with `duelNext`, that the final duel
    /// follows); any other finished fixture keeps the deciding point's message. nil when there is nothing to say.
    static func finishedStatus(_ m: CrossMatch, names: [String], last: CrossRallyOutcome?, hebrew he: Bool, duelNext: Bool) -> String? {
        if !m.finished { return nil }
        if m.goal == .topTwo {
            guard let gone = m.eliminated.last else { return nil }
            let head = gone == m.localSeat ? phrase("You are out!", "יצאתם מהמשחק!", he)
                : phrase("{0} is out!", "{0} מחוץ למשחק!", he, name(names, gone))
            if duelNext { return head + " " + phrase("Final duel next: first to {0} wins.", "עכשיו קרב גמר: הראשון ל־{0} מנצח.", he, "\(m.target)") }
            return head
        }
        guard let o = last else { return nil }
        return outcome(o, names: m.active.map { name(names, $0) }, local: m.engine.localSeat, hebrew: he, classic: m.engine.scoring == .classic)
    }

    private static func name(_ names: [String], _ seat: Int?) -> String {
        guard let seat, seat >= 0, seat < names.count else { return "?" }
        return names[seat]
    }
    /// Android aefb7b4 `phrase`: a catalog phrase with {0}, {1} filled in: Hebrew from `he`, other languages from the catalog's own
    /// column for this exact key (never a fuzzy template match, so "You missed {0}'s shot" cannot be read as "{0} missed {1}'s shot").
    private static func phrase(_ key: String, _ he: String, _ hebrew: Bool, _ args: String...) -> String {
        var text = hebrew ? he : (MPText.translated(key, MPText.language) ?? key)
        for (i, value) in args.enumerated() { text = text.replacingOccurrences(of: "{\(i)}", with: value) }
        return text
    }
    private static func delta(_ o: CrossRallyOutcome, _ seat: Int) -> Int { seat >= 0 && seat < o.deltas.count ? o.deltas[seat] : 0 }
    /// Android aefb7b4 `outcome`: the rally explanation shown in the status line. `classic`: the two-player game (the elimination
    /// final duel), where every error gives the opponent the point and nobody loses one; otherwise the 3/4-player rules (owner
    /// report v36 item 1): a missed ball or a bad return gives the sender +1 and costs the player who failed -1 (not below 0); a
    /// bad serve only costs the server.
    static func outcome(_ o: CrossRallyOutcome, names: [String], local: Int?, hebrew he: Bool, classic: Bool = false) -> String {
        func n(_ seat: Int?) -> String { name(names, seat) }
        // Elimination: who is out (or who reached the target), then the point won on that rally, if any.
        let firstGain = o.deltas.indices.first { o.deltas[$0] > 0 }
        let won = firstGain.map { " · " + points(n($0), 1, hebrew: he) } ?? ""
        if let out = o.eliminated {
            let why = o.kind == .missed ? MPText.t("missed at 0", "החמצה ב־0", he) : MPText.t("error at 0", "טעות ב־0", he)
            let head = out == local ? phrase("You dropped below zero and are out! ({0})", "ירדתם מתחת לאפס ויצאתם מהמשחק! ({0})", he, why)
                : MPText.t("\(n(out)) dropped below zero and is out! (\(why))", "\(n(out)) מתחת לאפס ומחוץ למשחק! (\(why))", he)
            return head + won
        }
        if let t = o.targetReached {
            let reached = t >= 0 && t < o.scoresAfter.count ? o.scoresAfter[t] : 0
            if t == local {
                return phrase("You reached {0}! The player with the fewest points is out", "הגעתם ל־{0}! מי שיש לו/ה הכי מעט נקודות יוצא/ת", he, "\(reached)")
            }
            return MPText.t("\(n(t)) reached \(reached)! The player with the fewest points is out.", "\(n(t)) הגיע/ה ל־\(reached)! מי שיש לו/ה הכי מעט נקודות יוצא/ת.", he)
        }
        let loser = o.loser ?? o.striker
        let why = reason(o, names: names, local: local, hebrew: he)
        // Android: ", ", or the Arabic comma in Arabic.
        let comma = !he && MPText.language == "ar" ? "\u{060C} " : ", "
        guard let gainer = firstGain else {
            // A bad serve (3/4 players) or a forgiven error at 0: nobody gains.
            return why + (o.floored ? MPText.t(" (already at 0 — no change)", " (כבר ב־0, ללא שינוי)", he) : ": " + signed(-1, hebrew: he))
        }
        let gain = points(n(gainer), 1, hebrew: he)
        if classic { return why + ": " + gain }
        let lost: String
        if delta(o, loser) < 0 { lost = points(n(loser), -1, hebrew: he) }
        else if loser == local { lost = phrase("You stay at 0", "אתם נשארים ב־0", he) }
        else { lost = phrase("{0} stays at 0", "{0} נשאר/ת ב־0", he, n(loser)) }
        // Android 5d4719b: right-to-left, each "name ±1" is isolated (RLI…PDI), so two parts never merge into one left-to-right run
        // with the comma inside ("Minik +1، Mia −1" read in the wrong order in Arabic and Hebrew with Latin names; v36 QA).
        func part(_ text: String) -> String { he || MPText.rtl ? "\u{2067}" + text + "\u{2069}" : text }
        return why + ": " + part(gain) + comma + part(lost)
    }
    /// Android 7a00c49 `points`: "name +1" that never breaks across lines (v36 final QA: in Arabic the "+1" wrapped to the next
    /// line, away from the name): no-break spaces inside the name and before the sign, in every language.
    static func points(_ name: String, _ delta: Int, hebrew he: Bool) -> String {
        name.replacingOccurrences(of: " ", with: "\u{00A0}") + "\u{00A0}" + signed(delta, hebrew: he)
    }
    /// Android 7a00c49 `glued`: `text` with the space before `sign` made a no-break space ("your team +1" stays on one line, as
    /// `points`).
    static func glued(_ text: String, _ sign: String) -> String { text.replacingOccurrences(of: " " + sign, with: "\u{00A0}" + sign) }
    /// Android aefb7b4 `signed`: "+1" / "−1". In Hebrew and Arabic text a left-to-right mark keeps the sign on the left of the
    /// digit; without it the bidi algorithm draws "1+" and "1−" (seen on the Pixel 3 in the v36 round).
    static func signed(_ delta: Int, hebrew he: Bool) -> String {
        (he || MPText.rtl ? "\u{200E}" : "") + (delta < 0 ? "\u{2212}" : "+") + String(abs(delta))
    }
    /// Android aefb7b4 `reason`: what happened, without the points: who missed whose ball, or whose shot or serve was the error.
    private static func reason(_ o: CrossRallyOutcome, names: [String], local: Int?, hebrew he: Bool) -> String {
        func n(_ seat: Int?) -> String { name(names, seat) }
        let owner = o.faultOwner ?? o.striker
        let mine = owner == local
        switch o.kind {
        case .missed:
            let r = o.receiver, s = o.striker
            if r == local { return phrase("You missed {0}'s shot", "החמצתם את החבטה של {0}", he, n(s)) }
            if s == local { return phrase("{0} missed your shot", "החמצה של {0} מול החבטה שלכם", he, n(r)) }
            return phrase("{0} missed {1}'s shot", "החמצה של {0} מול {1}", he, n(r), n(s))
        case .net: return mine ? phrase("You hit the net", "פגעתם ברשת", he) : phrase("{0} hit the net", "פגיעה ברשת של {0}", he, n(owner))
        case .out:
            return mine ? phrase("Your shot landed out", "הכדור שלכם יצא מהשולחן", he) : phrase("{0}'s shot landed out", "הכדור של {0} יצא מהשולחן", he, n(owner))
        case .ownSide:
            return mine ? phrase("Your shot landed on your own side", "הכדור שלכם נחת בצד שלכם", he)
                : phrase("{0}'s shot landed on their own side", "הכדור של {0} נחת בצד של {0}", he, n(owner))
        case .badServe:
            return mine ? phrase("Your serve was not legal", "ההגשה שלכם לא חוקית", he) : phrase("{0}'s serve was not legal", "הגשה לא חוקית של {0}", he, n(owner))
        }
    }
    /// Android aefb7b4 `inFlight`: while a ball flies toward no legal receiver yet known (a forecast fault, a peer before its first
    /// forecast), the status names the shot in the air instead of the old generic "Rally" (owner report v36 item 18.2).
    static func inFlight(_ e: CrossEngine, names: [String], hebrew he: Bool) -> String {
        inFlight(striker: e.referee.striker, local: e.localSeat, serve: e.referee.hits == 0, names: names, hebrew: he)
    }
    static func inFlight(striker: Int, local: Int?, serve: Bool, names: [String], hebrew he: Bool) -> String {
        if striker == local {
            return serve ? phrase("Your serve is on its way", "ההגשה שלכם בדרך", he) : phrase("Your shot is on its way", "החבטה שלכם בדרך", he)
        }
        let who = name(names, striker)
        return serve ? phrase("{0}'s serve is on its way", "ההגשה של {0} בדרך", he, who) : phrase("{0}'s shot is on its way", "החבטה של {0} בדרך", he, who)
    }
    /// Whole-fixture status: eliminations, the table change, spectating and the final duel; else the rally status. `names` are in
    /// fixture (roster) order. Android aefb7b4 `finalDuel`: this match is a final duel fixture of its own (a friendly elimination
    /// table's last two, opened right after the table): it says so until its first point (owner report v36 item 18.2).
    static func matchStatus(_ m: CrossMatch, names: [String], last: CrossRallyOutcome?, hebrew he: Bool, finalDuel: Bool = false) -> String {
        func tr(_ en: String, _ hebrew: String) -> String { MPText.t(en, hebrew, he) }
        let left = m.active.count
        if m.transition != nil {
            let gone = m.eliminated.last
            let who = gone.map { name(names, $0) } ?? ""
            let head = gone != nil && gone == m.localSeat ? tr("You are out!", "יצאתם מהמשחק!") : tr("\(who) is out!", "\(who) מחוץ למשחק!")
            let nextPlayers = m.players - m.eliminated.count
            let reset = m.next?.scores.allSatisfy { $0 == 0 } == true
            let tail: String
            if nextPlayers == 2 { tail = tr("Final duel next: first to \(m.target) wins.", "עכשיו קרב גמר: הראשון ל־\(m.target) מנצח.") }
            else if reset { tail = tr("Next: a table of \(nextPlayers), everyone from 0.", "ממשיכים בשולחן של \(nextPlayers), כולם מ־0.") }
            else { tail = tr("Next: a table of \(nextPlayers), scores stay.", "ממשיכים בשולחן של \(nextPlayers), הניקוד נשמר.") }
            return head + " " + tail
        }
        if m.localOut && !m.finished { return tr("You are out. Watching the rest of the match.", "יצאתם מהמשחק. צופים בהמשך.") }
        let stageNames = m.active.map { name(names, $0) }
        let base = status(m.engine, names: stageNames, last: last, hebrew: he)
        if m.engine.referee.ralliesPlayed == 0 && (m.duel && m.engine.referee.phase == .awaitingServe || finalDuel && m.active.count == 2) {
            return tr("Final duel: \(stageNames.joined(separator: " vs ")). First to \(m.target)!", "קרב גמר: \(stageNames.joined(separator: " מול ")). הראשון ל־\(m.target)!") + "\n" + base
        }
        if m.pending { return base + " \u{00b7} " + tr("Tie for the fewest points: play on!", "תיקו בתחתית: ממשיכים לשחק!") }
        if m.mode == .elimination && left > 2 && m.engine.referee.ralliesPlayed == 0 && m.stage > 0 {
            return tr("Now \(left) players.", "עכשיו \(left) שחקנים.") + " " + base
        }
        return base
    }
    /// Android 21237ac `serveHint`: with two players (final duel, tie-break) there is one opponent and the drag places the ball
    /// across that player's half (CrossAimMap), so the hint never offers a choice of player (final QA of the v36 round). Since
    /// Android 0e834a7 the owner's serve text names no player, so only Pro's swipe differs between two and three or four players.
    static func serveHint(_ control: CrossControl, players: Int, hebrew he: Bool) -> String {
        // Android 5d4719b: a hint: in the landscape strip only when it fits at the minimum size, else "Your serve" (LandscapeStrip).
        LandscapeStrip.hint(serveHintText(control, duel: players == 2, hebrew: he), MPText.t("Your serve", "ההגשה שלכם", he))
    }
    private static func serveHintText(_ control: CrossControl, duel: Bool, hebrew he: Bool) -> String {
        func tr(_ en: String, _ hebrew: String) -> String { MPText.t(en, hebrew, he) }
        if control == .pro && duel { return tr("Your serve: Swipe up through the ball toward your opponent.", "ההגשה שלכם: החליקו למעלה דרך הכדור לעבר היריב.") }
        if control == .pro { return tr("Your serve: Swipe up through the ball toward a player.", "ההגשה שלכם: החליקו למעלה דרך הכדור לעבר שחקן.") }
        // Android 0e834a7: the owner's wording (Multiplayer_Ping_Pong_Feedback_EN.pdf, section 5, 13 December 2026), at any
        // table. It replaces "Drag sideways to choose who gets it", whose Hebrew stopped at "…כדי לבחור למי".
        return tr("Your serve: Tap on your side. Swipe in the direction you want to aim your serve.", "ההגשה שלכם: הקישו בצד שלכם. החליקו לכיוון שאליו תרצו לכוון את ההגשה.")
    }
    /// Android 21237ac `returnHint`: with two players nothing chooses a player (the 🎯 always marks the one opponent).
    static func returnHint(_ control: CrossControl, players: Int, hebrew he: Bool) -> String {
        // Android 5d4719b: a hint: in the landscape strip only when it fits at the minimum size, else the moment's plain status.
        LandscapeStrip.hint(returnHintText(control, duel: players == 2, hebrew: he), MPText.t("The ball is coming to you!", "הכדור בדרך אליכם!", he))
    }
    private static func returnHintText(_ control: CrossControl, duel: Bool, hebrew he: Bool) -> String {
        func tr(_ en: String, _ hebrew: String) -> String { MPText.t(en, hebrew, he) }
        switch control {
        case .beginner:
            if duel { return tr("Move your paddle to the ball — it hits by itself. Swipe a little left or right to aim.", "הזיזו את המחבט לכדור — החבטה אוטומטית. החליקו מעט שמאלה או ימינה כדי לכוון.") }
            // Android 0e834a7 (CrossText.kt:238): the Hebrew no longer stops at "…כדי לבחור למי".
            return tr("Move your paddle to the ball — it hits by itself. Swipe a little left or right to choose who gets it (🎯).", "הזיזו את המחבט לכדור — החבטה אוטומטית. החליקו מעט שמאלה או ימינה כדי לבחור למי לשלוח את הכדור (🎯).")
        // Android b0cdeb3 / 0b03418.
        case .starter:
            return tr("Move into reach, then tap or swipe when the ball comes close to aim. Starter gives you a longer return window.", "זזים אל הכדור, וכשהכדור מתקרב מקישים או מחליקים כדי לכוון. בשליטה נינוחה יש יותר זמן להחזרה.")
        case .standard: return tr("Tap as the ball reaches your paddle; drag sideways to aim.", "הקישו כשהכדור מגיע למחבט; גררו הצידה לכיוון.")
        case .pro:
            if duel { return tr("Swipe through the ball toward your opponent.", "החליקו דרך הכדור לעבר היריב.") }
            return tr("Swipe through the ball toward a player.", "החליקו דרך הכדור לעבר שחקן.")
        }
    }
    static func status(_ e: CrossEngine, names: [String], last: CrossRallyOutcome?, hebrew he: Bool) -> String {
        func tr(_ en: String, _ hebrew: String) -> String { MPText.t(en, hebrew, he) }
        if e.paused { return tr("Paused — tap ▶ to continue.", "מושהה — הקישו ▶ כדי להמשיך.") }
        let ref = e.referee
        switch e.status {
        case .yourServe: return serveHint(e.control, players: e.players, hebrew: he)
        case .otherServe: return tr("\(name(names, ref.server)) is serving", "הגשה: \(name(names, ref.server))")
        case .incoming: return tr("The ball is coming to you!", "הכדור בדרך אליכם!")
        case .yourReturn: return returnHint(e.control, players: e.players, hebrew: he)
        case .inPlay:
            if let receiver = e.predictedReceiver { return tr("Ball to \(name(names, receiver))", "הכדור אצל \(name(names, receiver))") }
            return inFlight(e, names: names, hebrew: he)
        case .point: return last.map { outcome($0, names: names, local: e.localSeat, hebrew: he, classic: e.scoring == .classic) } ?? ""
        case .youWon: return tr("You win! 🎉", "ניצחתם! 🎉")
        case .matchOver: return tr("\(name(names, ref.winner ?? 0)) wins the match.", "ניצחון ל־\(name(names, ref.winner ?? 0)).")
        case .practiceDone: return ""
        }
    }
}
