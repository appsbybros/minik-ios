import SwiftUI
import SpriteKit
import UIKit
import CoreText

/// Room, tournament and cross-table screens of Multi Ping Pong (Android MinikCrossPong 5c1aa4d PlayActivity.renderRoom, friendly,
/// seatLobby, tournament, waitingRoster, matchRow, groupBracket, standings; PrivateMatchActivity cross screen; CrossActivity).
extension ModernPongView {
    // ---- room screen ------------------------------------------------------------------------------------------------------
    var lobby: some View {
        ScrollViewReader { reader in
            ScrollView {
                if let s = model.session {
                    VStack(spacing: gap) {
                        roomIntro(s).id(MPLobbyAnchor.top)
                        if s.kind == .friendly { friendlyRoom(s) } else { tournamentRoom(s) }
                    }.frame(maxWidth: 720).padding(20).frame(maxWidth: .infinity)
                }
            }
            // Android 1fc4bc2 renderRoom: a seat lobby whose last seat was just taken scrolls to its top.
            .onChange(of: model.lobbyScrollTop) { _, _ in reader.scrollTo(MPLobbyAnchor.top, anchor: .top) }
            // Run Check captures only (multi.tournament): the first table of the round in view.
            .task(id: model.session?.code) {
                guard StoreScreenshotScene.name == "multi.tournament", model.session != nil else { return }
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                reader.scrollTo(MPStoreScreenshot.tableAnchor, anchor: .top)
            }
        }
        .confirmationDialog(leaveTitle, isPresented: $confirmLeave, titleVisibility: .visible) {
            if let s = model.session {
                let delete = MPRules.canDelete(s, actor: model.userID)
                Button(delete ? t("Delete", "מחיקה") : t("Leave", "עזיבה"), role: .destructive) { Task { await model.leave(delete: delete) } }
                Button(t("Cancel", "ביטול"), role: .cancel) {}
            }
        } message: { Text(leaveMessage) }
    }
    private var leaveTitle: String {
        guard let s = model.session else { return "" }
        // Android 47ad0c9: "Cancel tournament" replaces "Delete tournament".
        return MPRules.canDelete(s, actor: model.userID) ? t("Cancel tournament?", "לבטל את הטורניר?") : t("Leave tournament?", "לעזוב את הטורניר?")
    }
    private var leaveMessage: String {
        guard let s = model.session else { return "" }
        if MPRules.canDelete(s, actor: model.userID) { return t("The tournament and its matches will be deleted for everyone.", "הטורניר והמשחקים שלו יימחקו עבור כולם.") }
        return t("Your completed results stay. Your unfinished matches are cancelled.", "התוצאות שהושלמו נשמרות. המשחקים שלכם שטרם הסתיימו מבוטלים.")
    }
    /// Android renderRoom intro card: the room's title, the code to copy, its control level and game type. Android cd336d3
    /// PongAlignedBlock (owner's report 8.4): the heading (19, bold) and the "Controls" (15) / "Game type" (16) lines are one block
    /// that shares one start edge (the left edge in LTR, the right edge in RTL), as wide as its widest line and centred in the
    /// card; the Copy code button keeps the full width.
    private func roomIntro(_ s: MPSession) -> some View {
        // Android 47ad0c9: a tournament that no longer takes players does not show its join code.
        let title = s.kind == .tournament && !MPRules.acceptsNewPlayer(s) ? t("Tournament", "טורניר") : roomTitle(s)
        let controls = t("Controls: ", "רמת השליטה: ") + MPControlChoice.title(s.difficulty, hebrew: he)
        let type: String? = s.tableSize > 2 ? gameTypeLine(s) : nil
        let lines: [(String, CGFloat, Bool)] = [(title, 19, true), (controls, 15, false)] + (type.map { [($0, 16, false)] } ?? [])
        let widest = lines.map { line -> CGFloat in
            let font = UIFont.systemFont(ofSize: UIFontMetrics.default.scaledValue(for: line.1), weight: line.2 ? .bold : .regular)
            return ceil((line.0 as NSString).size(withAttributes: [.font: font]).width) + 2
        }.max() ?? 0
        return card(MPStyle.mint) {
            blockLine(title, size: 19, bold: true, widest: widest)
            if model.online && MPRules.acceptsNewPlayer(s) {
                Button { UIPasteboard.general.string = s.code; copied = true } label: {
                    Label(t("Copy code", "העתקת הקוד") + " · " + s.code, systemImage: "doc.on.doc").font(.headline).frame(maxWidth: .infinity, minHeight: 56)
                }.buttonStyle(.plain).background(MPStyle.lilac, in: RoundedRectangle(cornerRadius: 15)).environment(\.layoutDirection, .leftToRight)
                    .padding(.top, MPSpacing.actionTop - gap) // Android 63466d8
                if copied { Text(t("Code copied", "הקוד הועתק")).font(.callout) }
            }
            blockLine(controls, size: 15, widest: widest)
            if let type { blockLine(type, size: 16, widest: widest) }
        }
    }
    /// One line of Android PongAlignedBlock: as wide as the block's widest line (or the card, when narrower), its text at the
    /// block's start edge, the block centred.
    private func blockLine(_ value: String, size: CGFloat, bold: Bool = false, widest: CGFloat) -> some View {
        Text(value).font(.system(size: UIFontMetrics.default.scaledValue(for: size), weight: bold ? .bold : .regular))
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: widest, alignment: .leading).frame(maxWidth: .infinity)
    }
    private func gameTypeLine(_ s: MPSession) -> String {
        var line = t("Game type: ", "סוג המשחק: ") + s.gameMode.title(he)
        if s.kind == .tournament && s.format == .knockout {
            line += " · " + (s.advance == 1 ? t("the winner of each table goes through", "המקום הראשון בכל שולחן עולה") : t("the top two of each table go through", "שני הראשונים בכל שולחן עולים"))
        }
        return line
    }
    /// Android PlayActivity.completed: the result headline and Done; a completed room is not kept in history.
    private func completedCard(_ s: MPSession) -> some View {
        card(MPStyle.mint) {
            Text(MPCompletionText.headline(s, model.userID, hebrew: he)).font(.title2.bold()).multilineTextAlignment(.center)
            action(t("Done", "סיום"), color: MPStyle.lilac) { model.dismissCompleted() }.padding(.top, MPSpacing.actionTop - gap) // Android 63466d8
        }
    }
    func playerPicture(_ p: MPParticipant) -> some View {
        let character = p.bot?.characterId ?? p.identity.characterId
        return MPAvatar(character: character, icon: p.identity.avatar)
    }
    // ---- friendly -----------------------------------------------------------------------------------------------------------
    @ViewBuilder private func friendlyRoom(_ s: MPSession) -> some View {
        let fixtures = s.matches.values.sorted { $0.id < $1.id }
        if s.complete {
            completedCard(s)
            ForEach(fixtures) { matchRow(s, $0, controls: false, showPair: true) }
        } else if s.tableSize >= 3 && s.matches.isEmpty {
            seatLobby(s)
            friendlyExit(s)
        } else {
            card {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(s.roster, id: \.self) { id in
                        if let p = s.participants[id] {
                            VStack(spacing: 6) {
                                playerPicture(p).frame(width: 74, height: 80)
                                Text(p.name(hebrew: he)).font(.headline).lineLimit(1).minimumScaleFactor(0.55).multilineTextAlignment(.center)
                                    .padding(.horizontal, 4) // Android 84008a8
                                if id == model.userID { Text(t("You", "אתם")).font(.caption) }
                                else if p.bot == nil && !s.connected(id) { Text(t("Offline", "לא מחובר")).font(.caption) }
                            }.frame(maxWidth: .infinity)
                        }
                    }
                }
                let current = fixtures.first(where: { !$0.terminal }) ?? fixtures.last
                let table = s.gameMode == .elimination ? fixtures.first(where: { !MPRules.isDuel($0) && MPRules.eliminates(s, $0) }) : nil
                if let current, let table {
                    // Android cd336d3 (owner's report 19): below the first row, each stage reached so far as pictures with scores
                    // (no names repeated): the three who went on, then the two finalists. They replace the finished table's name
                    // lines.
                    ForEach(Array(model.stageRows(s).enumerated()), id: \.offset) { item in stageRow(s, item.element) }
                    ForEach(fixtures.filter { $0.terminal && $0.id != current.id && $0.id != table.id && !MPRules.isDuel($0) }) { matchRow(s, $0, controls: false, showPair: true) }
                    matchRow(s, current, controls: true, showPair: false)
                } else if let current {
                    // The finished table stays visible above its final duel.
                    ForEach(fixtures.filter { $0.terminal && $0.id != current.id }) { matchRow(s, $0, controls: false, showPair: true) }
                    matchRow(s, current, controls: true, showPair: current.players.count < s.participants.count)
                } else {
                    Text(t("Share the code with a friend and wait for them to join, or choose a house player below. Once your friend has joined or you have chosen a house player, tap Start.",
                           "שתפו את הקוד עם חבר או חברה והמתינו להצטרפותם, או בחרו שחקן בית למטה. לאחר שהחבר או החברה הצטרפו, או שבחרתם שחקן בית, לחצו על התחלה."))
                        .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                    if s.host == model.userID && s.participants.count < s.capacity {
                        // Android 0b03418 `picturedCharacters`: no house player who looks like someone already at the table.
                        let pictured = MPRules.picturedCharacters(s)
                        Text(t("Opponent", "היריב שלכם")).font(.title3.bold())
                        housePicker(excluded: pictured)
                        action(t("Start", "התחלה"), color: MPStyle.mint) {
                            let chosen = pickedPlayer(excluded: pictured)
                            Task { await model.addFriendlyHouse(chosen) }
                        }.padding(.top, MPSpacing.actionTop - gap) // Android 63466d8
                    }
                }
            }
            friendlyExit(s)
        }
    }
    /// Android 5c1aa4d: "Save for later" once a match has started; Finish (or Cancel, for a game that never started) removes it.
    /// Android 84008a8 `leaveFriendly` (lead QA 1206): the host closes the room for everybody (asked first when other people are in
    /// it); a guest only leaves.
    @ViewBuilder private func friendlyExit(_ s: MPSession) -> some View {
        let started = s.matches.values.contains { $0.phase == .playing || $0.phase == .finished }
        // Android 63466d8: 16 pt above each (after a fixture card or an action).
        if started { action(t("Save for later", "שמירה להמשך"), color: MPStyle.mint) { model.saveForLater() }.padding(.top, MPSpacing.actionTop) }
        action(started ? t("Finish", "סיום") : t("Cancel", "ביטול"), color: MPStyle.pink) { Task { await model.leaveFriendly() } }
            .foregroundStyle(.white).padding(.top, MPSpacing.actionTop)
    }
    /// Android cd336d3 `paintStages`: one stage of a friendly elimination table: its players' pictures (64 × 70) with their scores
    /// (21, bold) under them, on a light lilac row (241, 236, 255; corner 14) 8 pt below the row above. The cells are as wide as
    /// the first row's, centred, so the rows narrow from four to three to two.
    private func stageRow(_ s: MPSession, _ row: MPStageRow) -> some View {
        GeometryReader { geo in
            let cell = geo.size.width / CGFloat(max(1, s.tableSize))
            HStack(spacing: 0) {
                ForEach(Array(row.players.enumerated()), id: \.offset) { item in
                    if let p = s.participants[item.element] {
                        let score = item.offset < row.scores.count ? row.scores[item.offset] : 0
                        VStack(spacing: 0) {
                            playerPicture(p).frame(width: 64, height: 70).accessibilityHidden(true)
                            Text(String(score)).font(.system(size: 21, weight: .bold)).foregroundStyle(MPStyle.ink).accessibilityHidden(true)
                        }
                        .frame(width: cell)
                        .accessibilityElement(children: .ignore).accessibilityLabel(p.name(hebrew: he) + ": " + String(score))
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 70 + 28)
        .padding(.top, 6).padding(.bottom, 4)
        .background(Color(red: 241 / 255, green: 236 / 255, blue: 1), in: RoundedRectangle(cornerRadius: 14))
        .padding(.top, 8 - gap)
    }
    /// Android seatLobby (1fc4bc2): the seats clockwise from the host's (shown as 1), free seats, house players and seat changes
    /// before the start; a lineup restored from the last table of this size waits for Start.
    private func seatLobby(_ s: MPSession) -> some View {
        let seating = s.seating()
        // Android 0b03418 `picturedCharacters`: every character already pictured at the table (house players and people).
        let used = MPRules.picturedCharacters(s)
        return card {
            Text(s.tableSize == 4 ? t("Cross table · 4 seats", "שולחן לארבעה · 4 מקומות") : t("Y table · 3 seats", "שולחן Y · 3 מקומות")).font(.title3.bold())
            Text(t("You sit nearest the camera. The other seats go clockwise.", "אתם יושבים קרוב למצלמה. שאר המקומות מסודרים עם כיוון השעון."))
                .font(.system(size: 14)).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(0..<s.tableSize, id: \.self) { shown in
                let seat = MPLobbyAnchor.seat(shown, tableSize: s.tableSize)
                seatRow(s, seat: seat, label: shown + 1, uid: seating.first(where: { $0.value == seat })?.key)
            }
            if s.host == model.userID && s.freeSeats().isEmpty && model.reviewRestoredRoster {
                // Android a7b47a4 / 63466d8: 16 pt above the restored lineup's Start.
                action(t("Start", "התחלה"), color: MPStyle.mint) { model.startRestoredRoster() }.padding(.top, MPSpacing.actionTop - gap)
            }
            if s.host == model.userID && !s.freeSeats().isEmpty {
                Text(t("Fill a free seat with a house player", "מלאו מקום פנוי בשחקן בית")).font(.headline)
                housePicker(excluded: used)
                action(t("Add house player", "הוספת שחקן בית"), color: MPStyle.mint) {
                    let chosen = pickedPlayer(excluded: used)
                    // The free seat (the highest, 1fc4bc2) is picked inside the transaction (Android), never from this snapshot.
                    Task { await model.addFriendlyHouse(chosen) }
                }.padding(.top, MPSpacing.actionTop - gap) // Android 63466d8
            }
            Text(model.online ? t("Share the code so friends can take free seats, or fill them with house players. The game starts as soon as every seat is taken.", "שתפו את הקוד כדי שחברים יתפסו מקומות פנויים, או מלאו אותם בשחקני בית. המשחק מתחיל כשכל המקומות תפוסים.")
                 : t("Fill the free seats with house players. The game starts as soon as every seat is taken.", "מלאו את המקומות הפנויים בשחקני בית. המשחק מתחיל כשכל המקומות תפוסים."))
                .font(.footnote).multilineTextAlignment(.center)
        }
    }
    private func seatRow(_ s: MPSession, seat: Int, label: Int, uid: String?) -> some View {
        let fill: Color = uid == nil ? Color(red: 1, green: 250 / 255, blue: 235 / 255) : Color(red: 236 / 255, green: 248 / 255, blue: 1)
        return HStack(spacing: 8) {
            Text("\(label)").font(.title3.bold()).frame(width: 32)
            if let uid, let p = s.participants[uid] {
                playerPicture(p).frame(width: 56, height: 64)
                // Android 84008a8: the name is isolated in the reader's direction before its note.
                Text(MPMatchText.inText(p.name(hebrew: he)) + seatNote(s, uid, p)).font(.headline).multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if p.bot != nil && s.host == model.userID {
                    Button(t("Remove", "הסרה")) { Task { await model.removeHouse(uid) } }.font(.callout.bold()).padding(10)
                        .background(MPStyle.lilac, in: RoundedRectangle(cornerRadius: 12))
                }
            } else {
                Text(t("Free seat", "מקום פנוי")).foregroundStyle(Color(red: 120 / 255, green: 110 / 255, blue: 90 / 255)).frame(maxWidth: .infinity, alignment: .leading)
                // Android 1fc4bc2: the host keeps the seat nearest the camera.
                if s.participants[model.userID] != nil && model.userID != s.host {
                    Button(t("Sit here", "לשבת כאן")) { Task { await model.chooseSeat(seat) } }.font(.callout.bold()).padding(10)
                        .background(MPStyle.mint, in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(.horizontal, 8).frame(minHeight: 76)
        .background(fill, in: RoundedRectangle(cornerRadius: 12))
    }
    private func seatNote(_ s: MPSession, _ uid: String, _ p: MPParticipant) -> String {
        if uid == model.userID { return t(" · you", " · אתם") }
        if p.bot != nil { return t(" · house player", " · שחקן בית") }
        if !s.connected(uid) { return t(" · offline", " · לא מחובר") }
        return ""
    }
    // ---- tournament ---------------------------------------------------------------------------------------------------------
    /// Android PlayActivity.tournament (47ad0c9): the roster before the start; a grouped knockout as its round sections; the
    /// other formats with their summary, playable games and bracket or all matches; Cancel / Leave always last.
    @ViewBuilder private func tournamentRoom(_ s: MPSession) -> some View {
        if s.complete {
            tournamentFinished(s)
        } else if s.state == "WAITING" {
            waitingRoster(s)
            waitingTools(s)
            tournamentExitButton(s)
        } else if s.grouped && s.knockout {
            groupBracket(s)
            tournamentExitButton(s)
        } else {
            tournamentSummary(s)
            tournamentPlay(s)
        }
    }
    /// Android 47ad0c9: "Tournament finished", a pink winner panel with the champion's picture, the tables or standings, and a
    /// final Done. The confetti and applause play once (MPController.celebrateCompletion).
    @ViewBuilder private func tournamentFinished(_ s: MPSession) -> some View {
        card(FamilyKit.color(0xffffe59d)) {
            Text(t("Tournament finished", "הטורניר הסתיים")).font(.system(size: 24, weight: .bold)).multilineTextAlignment(.center)
        }
        let winner = s.knockout ? MPKnockout.winner(s) : MPRules.standings(s).first?.id
        if let id = winner, let champion = s.participants[id] {
            card(MPStyle.rose) {
                Text(MPResultWords.winnerLabel(champion.bot?.characterId, hebrew: he) + MPMatchText.inText(champion.name(hebrew: he))).font(.system(size: 24, weight: .bold)).multilineTextAlignment(.center)
                playerPicture(champion).frame(width: 130, height: 140)
            }
        }
        if s.knockout { bracket(s) } else { standings(s) }
        action(t("Done", "סיום"), color: MPStyle.green) { model.dismissCompleted() }.padding(.top, MPSpacing.actionTop) // Android 63466d8
    }
    /// Android tournamentExitButton: Delete (nobody else connected) or Leave, after a confirmation.
    private func tournamentExitButton(_ s: MPSession) -> some View {
        action(MPRules.canDelete(s, actor: model.userID) ? t("Cancel tournament", "ביטול הטורניר") : t("Leave tournament", "עזיבת הטורניר"), color: MPStyle.pink) { confirmLeave = true }
            .foregroundStyle(.white).padding(.top, 24)
    }
    /// Android waitingRoster (5c1aa4d): the players with their skills out of 10 (people have no invented skills) and, for the
    /// host, a remove control for each house player.
    private func waitingRoster(_ s: MPSession) -> some View {
        let host = s.host == model.userID
        let skills = [t("Speed", "מהירות"), t("Reaction", "תגובה"), t("Accuracy", "דיוק"), t("Power", "עוצמה"), t("Agility", "זריזות"),
                      t("Forehand", "כף יד"), t("Backhand", "גב יד"), t("Serve", "הגשה")]
        let count = MPMatchText.ordered("\(s.participants.count) / \(s.capacity)")
        return card {
            Text(t("Players", "שחקנים")).font(.title3.bold())
            Text(t("\(count) players · Skills out of 10", "\(count) שחקנים · יכולות מתוך 10")).font(.system(size: 15)).multilineTextAlignment(.center)
            Text(t("Swipe sideways to see every skill.", "החליקו לצדדים כדי לראות את כל היכולות.")).font(.system(size: 13)).multilineTextAlignment(.center)
            ScrollView(.horizontal) {
                VStack(spacing: 5) {
                    HStack(spacing: 0) {
                        Text(t("Player", "שחקן")).frame(width: 140)
                        if host { Text(t("Remove", "הסרה")).frame(width: 64) }
                        ForEach(skills, id: \.self) { Text($0).frame(width: 72) }
                    }.font(.system(size: 14, weight: .bold)).frame(height: 56).background(MPStyle.lilac, in: RoundedRectangle(cornerRadius: 9))
                    ForEach(Array(s.roster.enumerated()), id: \.offset) { item in
                        if let p = s.participants[item.element] { rosterRow(s, p, index: item.offset, host: host) }
                    }
                }
            }
            .defaultScrollAnchor(he ? UnitPoint.trailing : UnitPoint.leading)
        }
    }
    private func rosterRow(_ s: MPSession, _ p: MPParticipant, index: Int, host: Bool) -> some View {
        let values: [Int]? = p.bot.map { [$0.speed, $0.reaction, $0.accuracy, $0.power, $0.agility, $0.forehandSkill, $0.backhandSkill, $0.serveSkill] }
        let fill: Color = index % 2 == 0 ? Color(red: 231 / 255, green: 251 / 255, blue: 244 / 255) : Color(red: 241 / 255, green: 237 / 255, blue: 1)
        return HStack(spacing: 0) {
            HStack(spacing: 4) {
                playerPicture(p).frame(width: 48, height: 70)
                Text(p.name(hebrew: he)).font(.system(size: 15, weight: .bold)).lineLimit(3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            }.frame(width: 140)
            if host {
                Group {
                    if p.bot != nil {
                        Button { Task { await model.removeHouse(p.id) } } label: {
                            Image("mpx_tournament_remove").resizable().scaledToFit().padding(12).frame(width: 48, height: 48)
                        }.buttonStyle(.plain).accessibilityLabel(t("Remove ", "הסרת ") + p.name(hebrew: he))
                    } else { Text("—").font(.system(size: 16)) }
                }.frame(width: 64)
            }
            ForEach(0..<8, id: \.self) { i in Text(values.map { String($0[i]) } ?? "—").font(.system(size: 14)).frame(width: 72) }
        }
        .frame(height: 78)
        .background(fill, in: RoundedRectangle(cornerRadius: 9))
    }
    private func tournamentSummary(_ s: MPSession) -> some View {
        let finished = s.matches.values.filter { $0.phase == .finished }.count
        let remaining = s.matches.values.filter { !$0.terminal }.count
        let roundLeft = MPKnockout.fixtures(s, MPKnockout.current(s)).filter { !$0.terminal }.count
        return VStack(spacing: gap) {
            // Android 47ad0c9: the summary reads from the start edge; the bracket below names the round (no duplicate heading).
            card(Color(red: 218 / 255, green: 239 / 255, blue: 1)) {
                Text(s.knockout ? t("Matches remaining this round: \(roundLeft)", "משחקים שנותרו בסיבוב הזה: \(roundLeft)")
                     : t("Finished: \(finished)  •  Remaining: \(remaining)", "הסתיימו: \(finished)  •  נותרו: \(remaining)"))
                    .font(.headline).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            if !s.knockout { standings(s) }
        }
    }
    @ViewBuilder private func waitingTools(_ s: MPSession) -> some View {
        if s.host == model.userID {
            let used = Set(s.participants.values.compactMap { $0.bot?.characterId })
            if s.participants.count < s.capacity {
                // Every character may play more than once in a tournament ("Kyra 2"); unused ones come first in the picker.
                let excluded: Set<String> = used.count < MPRoster.all.count ? used : []
                card {
                    housePicker(excluded: excluded)
                    // Android 47ad0c9: a blue Add player.
                    action(t("Add player", "הוספת שחקן"), color: MPStyle.blue) {
                        let chosen = pickedPlayer(excluded: excluded)
                        Task { await model.addHouse(chosen) }
                    }.padding(.top, MPSpacing.actionTop - gap) // Android 63466d8
                    // Bulk filling stays for the larger tournament formats.
                    if s.capacity > 8 {
                        action(t("Fill the empty places with house players", "מילוי המקומות הפנויים בשחקני בית"), color: MPStyle.lilac) { Task { await model.fillWithHouse() } }
                            .padding(.top, MPSpacing.actionTop)
                    }
                }
            }
            // Android 47ad0c9: green, visibly dimmed until every place is taken. Android 63466d8: the shared 16 pt above it, below
            // the roster card's 12 pt.
            action(t("Start tournament", "התחלת הטורניר"), color: MPStyle.green) { Task { await model.startTournament() } }
                .disabled(s.participants.count != s.capacity || model.busy)
                .opacity(s.participants.count == s.capacity ? 1 : 0.48)
                .padding(.top, MPSpacing.actionTop)
        } else {
            card { Text(t("The host will start when everyone has joined.", "המארח יתחיל לאחר שכולם יצטרפו.")).multilineTextAlignment(.center) }
        }
    }
    @ViewBuilder private func tournamentPlay(_ s: MPSession) -> some View {
        let mine = s.matches.values.filter { $0.contains(model.userID) && !$0.terminal }.sorted { $0.id < $1.id }
        card(MPStyle.mint) {
            if s.knockout { Text(MPKnockout.playerStatus(s, model.userID, hebrew: he)).font(.title3.bold()).multilineTextAlignment(.center) }
            else if mine.isEmpty { Text(t("Your matches are complete. Waiting for the other players to finish the tournament.", "המשחקים שלכם הסתיימו. ממתינים לשאר השחקנים לסיום הטורניר.")).multilineTextAlignment(.center) }
            else { Text(t("Next / playable games", "המשחקים הבאים שאפשר לשחק")).font(.title3.bold()).frame(minHeight: 64) }
            ForEach(mine) { matchRow(s, $0, controls: true, showPair: true) }
        }
        // Android 47ad0c9: Cancel / Leave follows the bracket or the match list.
        if s.knockout { bracket(s) }
        else {
            expandHeader(t("All matches", "כל המשחקים") + " (\(s.matches.count))", open: expanded.contains("allMatches")) { toggle("allMatches") }
            if expanded.contains("allMatches") {
                card { ForEach(s.matches.values.sorted { $0.id < $1.id }) { matchRow(s, $0, controls: false, showPair: true) } }
            }
        }
        tournamentExitButton(s)
    }
    // ---- fixtures -----------------------------------------------------------------------------------------------------------
    /// Android PlayActivity.matchRow: players, what kind of fixture it is, its state, its result or the Ready controls.
    func matchRow(_ s: MPSession, _ m: MPFixture, controls: Bool, showPair: Bool) -> some View {
        let names = m.players.map { s.participants[$0]?.name(hebrew: he) ?? "?" }
        let pair = names.count == 2
        return VStack(spacing: 8) {
            if showPair { Text(pair ? MPMatchText.pair(names[0], names[1]) : MPMatchText.group(names)).font(.headline).multilineTextAlignment(.center) }
            if m.goal == .tiebreak { Text(t("Tie-break · the first point decides", "שובר שוויון · הנקודה הראשונה מכריעה")).font(.callout).multilineTextAlignment(.center) }
            if MPRules.isDuel(m) { Text(t("Final duel · the last two", "קרב גמר · שני האחרונים")).font(.callout).multilineTextAlignment(.center) }
            Text(matchState(m, names: names, houseOnly: houseOnly(s, m))).font(m.phase == .finished ? .title3.bold() : .headline).multilineTextAlignment(.center)
                // Android d376d64 / 63466d8 `match_progress`: "In progress" 16 pt below the line above and 18 pt above its action.
                .padding(.top, m.phase == .playing ? MPSpacing.actionTop - 8 : 0).padding(.bottom, m.phase == .playing ? 18 : 0)
            if m.phase == .finished {
                Text(finishedLine(s, m)).font(.headline).multilineTextAlignment(.center)
            } else if controls && !m.terminal {
                matchControls(s, m, pair: pair)
            }
        }
        .padding(14).frame(maxWidth: .infinity)
        .background(Color(red: 252 / 255, green: 249 / 255, blue: 1), in: RoundedRectangle(cornerRadius: 18))
    }
    /// Android 5c1aa4d: a fixture whose only human is this player (the others are house players).
    private func houseOnly(_ s: MPSession, _ m: MPFixture) -> Bool { m.players.filter { s.human($0) } == [model.userID] }
    private func matchState(_ m: MPFixture, names: [String], houseOnly: Bool) -> String {
        switch m.phase {
        case .cancelled: return t("Cancelled — player left", "בוטל — שחקן עזב")
        case .waiting: return t("Not started", "טרם התחיל")
        case .ready: return houseOnly ? t("Not started", "טרם התחיל") : t("Ready", "מוכן")
        case .playing: return t("In progress", "בתהליך")
        case .finished: return names.count == 2 ? MPMatchText.result(names[0], m.scoreA, m.scoreB, names[1]) : MPMatchText.table(names, m.scores)
        }
    }
    /// Android b0cdeb3 PlayActivity.matchRow: a table whose final duel is still open names its finalists; otherwise the winner the
    /// fixture finally produces (the duel's winner for such a table).
    private func finishedLine(_ s: MPSession, _ m: MPFixture) -> String {
        // Android 84008a8: each name is isolated in the reader's direction (`MatchText.inText`).
        if m.goal == .topTwo { return t("Going through: ", "עולים: ") + m.placement.prefix(2).map { name(s, $0) }.joined(separator: ", ") }
        let winner = MPRules.finalWinner(s, m)
        if MPRules.needsDuel(s, m) && winner == nil {
            return t("Finalists: ", "העולים לגמר: ") + m.placement.prefix(2).map { name(s, $0) }.joined(separator: ", ")
        }
        let champion = winner.flatMap { s.participants[$0] }
        return MPResultWords.winnerLabel(champion?.bot?.characterId, hebrew: he) + MPMatchText.inText(champion?.name(hebrew: he) ?? "?")
    }
    /// `inTable`: the controls sit in a tournament table card (Android a6c0b9a), 8 pt above and below each action; in a fixture
    /// row (8 pt spacing) an action is 16 pt below the text above it (Android 63466d8).
    @ViewBuilder private func matchControls(_ s: MPSession, _ m: MPFixture, pair: Bool, inTable: Bool = false) -> some View {
        let watching = MPRules.spectatedDuel(s, m, uid: model.userID)
        let above: CGFloat = inTable ? 8 - gap : MPSpacing.actionTop - 8
        let below: CGFloat = inTable ? 8 : 0
        if !m.contains(model.userID) && !watching {
            // Players who are not in this fixture (an eliminated player before the final duel) only watch its result.
            Text(t("You are not playing in this one. The result appears here.", "אתם לא משחקים במשחק הזה. התוצאה תופיע כאן.")).font(.footnote).multilineTextAlignment(.center)
        } else if watching && m.phase != .playing {
            // Android 1fc4bc2: the friendly host watches the house players' final duel live.
            action(t("Watch final duel", "צפייה בקרב הגמר"), color: MPStyle.mint) { Task { await model.watchDuel(m) } }.padding(.top, above).padding(.bottom, below)
        } else if m.phase == .playing {
            action(t("Resume game", "המשך המשחק"), color: MPStyle.mint) { Task { await model.ready(m) } }.padding(.top, above).padding(.bottom, below)
        } else if houseOnly(s, m) {
            let busy = s.matches.values.contains { $0.id != m.id && $0.phase == .playing && $0.contains(model.userID) }
            if busy { Text(t("Finish your current match before starting another.", "סיימו את המשחק הנוכחי לפני התחלת משחק נוסף.")).multilineTextAlignment(.center) }
            action(t("Start", "התחלה"), color: MPStyle.mint) { Task { await model.startHouseMatch(m) } }.disabled(busy).opacity(busy ? 0.55 : 1)
                .padding(.top, above).padding(.bottom, below)
        } else {
            let humans = m.players.filter { s.human($0) }
            if !humans.isEmpty && humans.allSatisfy({ m.ready[$0] == true }) { Text(readyLine(s, m, humans: humans, pair: pair)).multilineTextAlignment(.center) }
            let readyNames = m.players.filter { m.ready[$0] == true }.compactMap { s.participants[$0]?.name(hebrew: he) }.map { MPMatchText.inText($0) }.joined(separator: ", ")
            Text(t("Ready: ", "מוכנים: ") + (readyNames.isEmpty ? t("Not yet", "עדיין לא") : readyNames)).multilineTextAlignment(.center)
            let mineReady = m.ready[model.userID] == true
            action(mineReady ? t("Cancel Ready", "ביטול מוכנות") : (s.kind == .friendly ? t("Start", "התחלה") : t("I'm Ready", "אני מוכן")),
                   color: mineReady ? MPStyle.lilac : MPStyle.mint) { Task { await model.ready(m) } }
                .padding(.top, above).padding(.bottom, below)
        }
    }
    private func readyLine(_ s: MPSession, _ m: MPFixture, humans: [String], pair: Bool) -> String {
        let away = humans.filter { !s.connected($0) }
        if !away.isEmpty {
            let names = away.map { name(s, $0) }.joined(separator: ", ")
            return (pair ? t("Both are Ready. Waiting for ", "שניכם מוכנים. ממתינים לחיבור של ") : t("Everyone is Ready. Waiting for ", "כולם מוכנים. ממתינים לחיבור של ")) + names
        }
        if s.matches.values.contains(where: { other in other.id != m.id && other.phase == .playing && humans.contains(where: other.contains) }) {
            return t("A player has another unfinished match. Resume and finish it first.", "לאחד השחקנים יש משחק אחר שטרם הסתיים. יש לחזור אליו ולסיים אותו קודם.")
        }
        return pair ? t("Both are Ready. Starting…", "שניכם מוכנים. מתחילים…") : t("Everyone is Ready. Starting…", "כולם מוכנים. מתחילים…")
    }
    // ---- brackets and standings -----------------------------------------------------------------------------------------
    @ViewBuilder func bracket(_ s: MPSession) -> some View {
        if s.grouped { groupBracket(s) }
        else {
            card {
                Text(s.complete ? t("Tournament bracket", "עץ הטורניר") : MPKnockout.stage(s, hebrew: he)).font(.title2.bold())
                Text(t("Swipe sideways to follow the bracket. Pairs are drawn again each round.", "החליקו לצדדים לצפייה בעץ. הזוגות מוגרלים מחדש בכל סיבוב.")).font(.caption).multilineTextAlignment(.center)
                ScrollView(.horizontal) { MPKnockoutBracketView(session: s, hebrew: he) }
                    .defaultScrollAnchor(he ? UnitPoint.trailing : UnitPoint.leading)
                    .environment(\.layoutDirection, .leftToRight)
            }
        }
    }
    /// Android groupBracket (47ad0c9): one pink section per round with its stage, who goes through, the matches left in the
    /// current round and the (✓ – through) legend; each table a white card with the players' avatars, names and scores around
    /// the table and its state; this player's Start below their table; walkovers and byes.
    private func groupBracket(_ s: MPSession) -> some View {
        VStack(spacing: gap) {
            ForEach(s.rounds.keys.sorted(), id: \.self) { round in groupRound(s, round) }
        }
    }
    private func groupRound(_ s: MPSession, _ round: Int) -> some View {
        let drawn = s.rounds[round] ?? MPKnockoutRound(players: [])
        // Marked as soon as their table is decided, before the next round is drawn.
        let through = Set(MPKnockout.advancing(s, round))
        let tables = MPKnockout.matches(s, round)
        let left = MPKnockout.fixtures(s, round).filter { !$0.terminal }.count
        // Android a6c0b9a: each round's section is light blue (was pink).
        return card(MPStyle.blue) {
            Text(MPGroupTournament.stage(drawn.players.count, s.tableSize, hebrew: he, advance: MPKnockout.perTable(s)))
                .font(.system(size: 21, weight: .bold)).multilineTextAlignment(.center)
            if !drawn.isFinal {
                paragraph(MPKnockout.perTable(s) == 1 ? t("The winner of every table goes through.", "המקום הראשון בכל שולחן עולה.") : t("The top two of every table go through.", "שני הראשונים בכל שולחן עולים."), size: 15)
            }
            if round == MPKnockout.current(s) && !s.complete {
                paragraph(t("Matches remaining this round: \(left)", "משחקים שנותרו בסיבוב הזה: \(left)"), size: 15)
            }
            paragraph(t("(✓ – through)", "(✓ – עלו)"), size: 14)
            ForEach(Array(tables.enumerated()), id: \.offset) { item in
                tableCard(s, item.element, title: t("Table \(item.offset + 1)", "שולחן \(item.offset + 1)"), through: through)
                    .id("store-table-\(round)-\(item.offset)")
                if let tie = s.matches[MPKnockout.tiebreakId(s.code, round, item.offset)] {
                    tableCard(s, tie, title: t("Tie-break for 2nd place", "שובר שוויון על המקום השני"), through: through)
                }
                if let duel = s.matches[MPRules.duelId(item.element.id)] {
                    tableCard(s, duel, title: t("Final duel", "קרב גמר"), through: through)
                }
            }
            ForEach(Array(drawn.walkovers.enumerated()), id: \.offset) { item in
                paragraph(MPKnockout.walkoverTitle(hebrew: he) + ": " + item.element.map { name(s, $0) }.joined(separator: ", "), size: 15)
            }
            if !drawn.byes.isEmpty {
                paragraph(t("Bye: ", "עולים ללא משחק: ") + drawn.byes.map { name(s, $0) }.joined(separator: ", "), size: 15)
            }
        }
    }
    /// A paragraph of a tournament section, from the reading edge.
    private func paragraph(_ value: String, size: CGFloat) -> some View {
        Text(value).font(.system(size: size)).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
    }
    /// Android 47ad0c9 TournamentTableCard in a white card: the title, the players around their table ("You" under this player,
    /// a6c0b9a), the state. Android a6c0b9a: this player's controls stay inside their own table's card, 8 pt above and below each
    /// action. Android 0e834a7 (`frame(heading, status)`): the title and the state are spaced with the table, on their lettering.
    private func tableCard(_ s: MPSession, _ m: MPFixture, title: String, through: Set<String>) -> some View {
        card(Color.white) {
            MPXTournamentTable(session: s, match: m, through: through, hebrew: he, localId: model.userID)
                .framed(title: title, status: tableState(m))
            if !s.complete && m.contains(model.userID) && !m.terminal { matchControls(s, m, pair: m.players.count == 2, inTable: true) }
        }
    }
    private func tableState(_ m: MPFixture) -> String {
        switch m.phase {
        case .playing: return t("In progress", "בתהליך")
        case .finished: return t("Finished", "הסתיים")
        case .cancelled: return t("Cancelled", "בוטל")
        case .waiting, .ready: return t("Not started", "טרם התחיל")
        }
    }
    /// Android 84008a8: a player's name inside a sentence ("Bye: ", "Winner: ", "Ready: "), isolated in the reader's direction.
    private func name(_ s: MPSession, _ id: String) -> String { MPMatchText.inText(s.participants[id]?.name(hebrew: he) ?? "?") }
    /// Android PlayActivity.standings: placement points (or win points for pairs), wins, losses, started, finished, remaining.
    func standings(_ s: MPSession) -> some View {
        card {
            Text(t("Tournament table", "טבלת הטורניר")).font(.title3.bold())
            Text(t("Swipe sideways to see every column.", "החליקו לצדדים כדי לראות את כל העמודות.")).font(.caption)
            ScrollView(.horizontal) {
                VStack(spacing: 4) {
                    HStack(spacing: 0) {
                        Text(t("Player", "שחקן")).frame(width: 156)
                        ForEach([t("Points", "נקודות"), t("Wins", "ניצחונות"), t("Losses", "הפסדים"), t("Started", "התחילו"), t("Finished", "הסתיימו"), t("Remaining", "נותרו")], id: \.self) { Text($0).frame(width: 76) }
                    }.font(.caption.bold()).frame(height: 52).background(MPStyle.lilac, in: RoundedRectangle(cornerRadius: 9))
                    ForEach(Array(MPRules.standings(s).enumerated()), id: \.offset) { item in standingRow(s, item.element, index: item.offset) }
                }
            }
        }
    }
    private func standingRow(_ s: MPSession, _ row: MPStanding, index: Int) -> some View {
        let games = s.matches.values.filter { $0.contains(row.id) }
        let values = [row.points, row.wins, row.losses, games.filter { $0.phase == .playing }.count, row.played, games.filter { !$0.terminal }.count]
        let p = s.participants[row.id]
        let fill: Color = index % 2 == 0 ? Color(red: 231 / 255, green: 251 / 255, blue: 244 / 255) : Color(red: 241 / 255, green: 237 / 255, blue: 1)
        return HStack(spacing: 0) {
            HStack(spacing: 4) {
                if let p { playerPicture(p).frame(width: 44, height: 52) }
                Text(MPMatchText.inText(p?.name(hebrew: he) ?? "?") + (s.departed[row.id] == true ? t(" · Left", " · עזב/ה") : "")).font(.callout.bold()).lineLimit(2)
            }.frame(width: 156)
            ForEach(values.indices, id: \.self) { i in Text(String(values[i])).frame(width: 76) }
        }
        .frame(height: 68)
        .background(fill, in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(row.id == model.userID ? MPStyle.pink : Color.clear, lineWidth: 2))
    }

    // ---- cross table screens --------------------------------------------------------------------------------------------
    private var courtLabel: String {
        t("Three or four player table tennis court. Your arm of the table is at the bottom. Send the ball to any other player.", "מגרש טניס שולחן לשלושה או ארבעה שחקנים. הזרוע שלכם בשולחן נמצאת למטה. שלחו את הכדור לכל שחקן אחר.")
    }
    /// The status of a court screen: white bold text on a dark rounded panel. Android 1fc4bc2 (CrossActivity, PrivateMatchActivity's
    /// cross screen): it follows the reading direction's start edge, vertically centred. Android 2039041 (MatchSceneLayout): in
    /// portrait the panel always has room for its longest message (4 lines), so a changing message never resizes the court. In
    /// landscape the strip (MPXStrip) shows the same text, 14 pt down to what fits.
    private func courtStatus(_ text: String, wide: Bool) -> some View {
        // iPad: the status grows with the match screen's tablet scale (MPXTablet).
        MPXScaled { s in
            Text(text).font(.system(size: 14 * s, weight: .bold)).foregroundStyle(.white).multilineTextAlignment(.leading)
                .lineLimit(wide ? 3 : 4, reservesSpace: !wide).minimumScaleFactor(wide ? 0.85 : 1)
                .frame(maxWidth: .infinity, minHeight: 44 * s, alignment: .leading).padding(.horizontal, 10 * s).padding(.vertical, 4 * s)
                .background(MPXMenu.status, in: RoundedRectangle(cornerRadius: 16 * s)).padding(.horizontal, 4)
                .accessibilityAddTraits(.updatesFrequently)
        }
    }
    /// Android PrivateMatchActivity cross screen (5c1aa4d MatchSceneLayout): Back, the stage and control level, the status line
    /// and the court, in portrait or landscape over the evening terrace.
    /// Android e7fb968 `viewTools`: the camera and (on a phone) the rotate button after Back.
    var crossMatchScreen: some View {
        // Android 5d4719b PrivateMatchActivity: in landscape the header keeps only its tools row in the strip; its label (the stage
        // and control level) leads the status.
        MPXMatchLayout(tools: MPOrientationChoice.honoured ? 3 : 2,
                       strip: MPXStripSpec(status: MPXStripStatus(text: (model.crossHeader.isEmpty ? "" : model.crossHeader + " · ") + model.crossStatus),
                                           court: model.crossScene)) {
            MPXTool(symbol: MPText.rtl ? "arrow.right" : "arrow.left", label: t("Back", "חזרה"), fill: MPStyle.bar) { model.back() }
            MPXTool(symbol: MPCameraChoice.symbol(model.actionCamera), label: MPCameraChoice.action(model.actionCamera),
                    fill: Color(red: 29 / 255, green: 112 / 255, blue: 176 / 255)) { model.toggleActionCamera() }
            if MPOrientationChoice.honoured { MPXRotateTool(fill: Color(red: 29 / 255, green: 112 / 255, blue: 176 / 255)) }
        } status: { wide in
            VStack(spacing: 4) {
                // Android 47ad0c9: a dark outline keeps the header readable over the bright sunset.
                MPXScaled { s in
                    Text(model.crossHeader).font(.system(size: 18 * s, weight: .bold)).foregroundStyle(.white).multilineTextAlignment(.center)
                        .shadow(color: MPStyle.outline, radius: 1).shadow(color: MPStyle.outline, radius: 1)
                }
                courtStatus(model.crossStatus, wide: wide)
            }
        } court: {
            if let court = model.crossScene {
                MPXCourt(scene: court, label: courtLabel)
                    // Android PongOrientationHint (e7fb968): one in-game tip, only while the match runs.
                    .background(MPXLandscapeTipProbe(id: ObjectIdentifier(court), active: { !model.crossPaused }))
            }
        }
        .mpGameOrientation()
    }
    /// Android CrossActivity toolbar (5c1aa4d MatchToolbar): Back, pause, the action camera, the guide, a new match, settings.
    private var crossToolbar: some View {
        Group {
            MPXTool(symbol: MPText.rtl ? "arrow.right" : "arrow.left", label: t("Back", "חזרה"), fill: MPStyle.bar) { model.back() }
            MPXTool(symbol: model.crossPaused ? "play.fill" : "pause.fill", label: model.crossPaused ? t("Resume", "המשך") : t("Pause", "השהיה"),
                    fill: model.crossPaused ? Color(red: 22 / 255, green: 163 / 255, blue: 94 / 255) : MPStyle.pink) { model.toggleCrossPause() }
            // Android e7fb968 CameraChoice: the camera button shows the next camera and a short notice says what it does; the rotate
            // button (phones) turns the game to the other orientation and keeps it. Help explains the current lesson or level.
            MPXTool(symbol: MPCameraChoice.symbol(model.actionCamera), label: MPCameraChoice.action(model.actionCamera),
                    fill: Color(red: 29 / 255, green: 112 / 255, blue: 176 / 255)) { model.toggleActionCamera() }
            if MPOrientationChoice.honoured { MPXRotateTool(fill: Color(red: 29 / 255, green: 112 / 255, blue: 176 / 255)) }
            MPXTool(symbol: "questionmark", label: t("How to play", "איך משחקים"), fill: Color(red: 247 / 255, green: 204 / 255, blue: 79 / 255)) { model.showCrossHelp() }
            MPXTool(symbol: "arrow.counterclockwise", label: t("New match", "משחק חדש"), fill: Color(red: 48 / 255, green: 72 / 255, blue: 99 / 255)) { model.restartCross() }
            MPXTool(symbol: "gearshape.fill", label: t("Settings", "הגדרות"), fill: Color(red: 48 / 255, green: 72 / 255, blue: 99 / 255)) { openCrossSettings() }
        }
    }
    private func openCrossSettings() {
        crossSettingsWasPaused = model.crossSettingsOpened()
        settingsPlayers = model.preferences.crossPlayers
        settingsTarget = model.preferences.crossTarget
        settingsControl = model.preferences.control
        // Android 0b03418 `opponents(3)`: never the player's own character.
        settingsOpponents = CrossHouse.opponents(saved: model.preferences.crossOpponentsSaved, me: model.myCharacter, count: 3)
        showCrossSettings = true
    }
    /// Android CrossActivity: the local match, its status line, the guide's cards and the result, in the match layout.
    var crossGame: some View {
        MPXMatchLayout(tools: MPOrientationChoice.honoured ? 7 : 6, strip: MPXStripSpec(status: MPXStripStatus(text: model.crossStatus), court: model.crossScene)) {
            crossToolbar
        } status: { wide in
            courtStatus(model.crossStatus, wide: wide)
        } court: {
            ZStack {
                if let court = model.crossScene {
                    MPXCourt(scene: court, label: courtLabel)
                        // Android PongOrientationHint (e7fb968, CrossActivity): only while the match runs and is not won.
                        .background(MPXLandscapeTipProbe(id: ObjectIdentifier(court), active: { !model.crossPaused && model.crossResult == nil }))
                }
                if let tourCard = model.tourCard { tourCardView(tourCard) }
                if let help = model.crossHelp { MPXGuideCard(title: help.title, message: help.message, overCourt: true) { model.closeCrossHelp() } }
            }
        }
        // Android 1dbfe33 MatchResultDialog: the result card over the whole match screen.
        .overlay { if let outcome = model.crossResult { crossResultView(outcome) } }
        .mpGameOrientation()
    }
    /// Android CrossActivity.showGuideCard (47ad0c9, d0bed3b): Back (pink) only when there is a card before, Next (green #58BD8C)
    /// only when there is a card after; the bottom row holds just those (GuideDialog `navigationCount`). An explanation or a retry
    /// adds Try it yourself / Try again (yellow) and Show me (light blue #B8D9FF); the team and scoring cards add Learn team play
    /// (light blue). The X closes the learning screen.
    private func tourCardView(_ tourCard: CrossTourCard) -> some View {
        let yellow = Color(red: 1, green: 211 / 255, blue: 90 / 255)
        var actions: [MPXGuideAction] = []
        if tourCard.phase == .explain || tourCard.phase == .result {
            actions.append(MPXGuideAction(title: tourCard.phase == .result ? t("Try again", "ננסה שוב") : t("Try it yourself", "עכשיו תורכם"), fill: yellow) { model.tourTry() })
            actions.append(MPXGuideAction(title: t("Show me", "הראו לי"), fill: MPXGuideStyle.blueFill) { model.tourShow() })
        }
        if tourCard.phase == .info && tourCard.teamPractice {
            actions.append(MPXGuideAction(title: MPText.journey("Learn team play"), fill: MPXGuideStyle.blueFill) { model.tourTeamPractice() })
        }
        // Android 0b03418: the first card chooses the control difficulty (v36 report items 5 and 10), the one app-wide value, with
        // every level explained; a change rebuilds the tour for the new level.
        let chooser: AnyView? = tourCard.chooser
            ? AnyView(MPXControlSelector(preferences: model.preferences, hebrew: he, ink: Color(red: 35 / 255, green: 57 / 255, blue: 76 / 255),
                                         titleSize: 17, explainAll: true) { _ in model.tourControlChanged() })
            : nil
        return MPXGuideCard(title: tourCard.title, message: tourCard.message, actions: actions,
                            back: tourCard.canGoBack ? MPXGuideAction(title: t("Back", "חזרה"), fill: MPXGuideStyle.backFill, ink: .white) { model.tourBack() } : nil,
                            next: tourCard.canGoNext ? MPXGuideAction(title: t("Next", "הבא"), fill: MPXGuideStyle.nextFill) { model.tourNext() } : nil,
                            extra: chooser, overCourt: true) { model.exitLearning() }
    }
    /// Android 47ad0c9 CrossActivity.showResult: names in seat colours, a pink Menu first and Play again (green #83DFAD, 5375378);
    /// no "not saved" note.
    private func crossResultView(_ outcome: CrossLocalResult) -> some View {
        MPXResultCard(title: outcome.title, rows: outcome.rows,
                      primary: .init(title: t("Play again", "לשחק שוב"), color: 0xff83dfad) { model.closeCrossResult(playAgain: true) },
                      secondary: .init(title: t("Menu", "תפריט"), color: MPXResultCard.pink) { model.closeCrossResult(playAgain: false) })
    }
    /// Android CrossActivity.showSettings: players, control level, points to win and the three house players.
    var crossSettings: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Android 5c1aa4d: the reception assistance comes first in the settings.
                    MPXReceptionSettings(preferences: model.preferences, hebrew: he)
                    Text(t("Players at the table", "שחקנים סביב השולחן")).font(.headline)
                    Picker(t("Players at the table", "שחקנים סביב השולחן"), selection: $settingsPlayers) {
                        Text(t("3 players (Y table)", "3 שחקנים (שולחן Y)")).tag(3)
                        Text(t("4 players (cross table)", "4 שחקנים")).tag(4)
                    }.pickerStyle(.segmented)
                    Text(t("Control level", "רמת השליטה")).font(.headline)
                    // Android b0cdeb3 CrossActivity `controlValues` 4, 1, 0, 3: Beginner, Starter, Standard, Pro.
                    Picker(t("Control level", "רמת השליטה"), selection: $settingsControl) {
                        ForEach(MPControlChoice.values, id: \.self) { value in
                            Text(MPControlChoice.title(value, hebrew: he)).tag(MPLevel.control(value))
                        }
                    }.pickerStyle(.segmented)
                    Text(t("Points to win", "נקודות לניצחון")).font(.headline)
                    Picker(t("Points to win", "נקודות לניצחון"), selection: $settingsTarget) { ForEach([3, 5, 7], id: \.self) { Text(String($0)).tag($0) } }.pickerStyle(.segmented)
                    Text(t("House players", "שחקני הבית")).font(.headline)
                    ForEach(0..<min(3, settingsOpponents.count), id: \.self) { slot in opponentMenu(slot) }
                    // Android b0cdeb3: the four levels compared in one line.
                    Text(t("Starter gives you more time to tap or swipe than Standard. Beginner hits automatically when in reach. Pro uses a directed swipe.",
                           "בשליטה נינוחה יש יותר זמן להקיש או להחליק לעומת רגילה. במתחילים החבטה אוטומטית בטווח המחבט. במקצועני חובטים בהחלקה מכוונת."))
                        .font(.footnote).multilineTextAlignment(.center)
                    // Android setPositiveButton(R.string.new_match): a resource string, shorter in Dutch than its catalog row.
                    action(MPText.resource("Apply & start new match", "החלת ההגדרות ומשחק חדש", he), color: MPStyle.mint) {
                        crossSettingsWasPaused = true
                        model.applyCrossSettings(players: settingsPlayers, control: settingsControl, target: settingsTarget, opponents: settingsOpponents)
                        showCrossSettings = false
                    }
                    action(t("Cancel", "ביטול"), color: MPStyle.lilac) { showCrossSettings = false }
                }.padding(24)
            }
            .navigationTitle(t("Settings", "הגדרות")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { backButton { showCrossSettings = false } } }
        }
    }
    /// One house-player slot; choosing a character used by another slot swaps the two. Android 0b03418 BotPicker `excluded`: the
    /// player's own character is not offered (no "Kyra vs Kyra").
    private func opponentMenu(_ slot: Int) -> some View {
        Menu {
            ForEach(MPRoster.all.filter { $0.id != model.myCharacter }) { player in
                Button(player.name(hebrew: he)) {
                    var chosen = settingsOpponents
                    if let other = chosen.firstIndex(of: player.id), other != slot { chosen[other] = chosen[slot] }
                    chosen[slot] = player.id
                    settingsOpponents = chosen
                }
            }
        } label: {
            let id = settingsOpponents[slot]
            HStack(spacing: 10) {
                MPAvatar(character: id, icon: 0).frame(width: 44, height: 44)
                Text("\(slot + 1). " + (MPRoster.find(id)?.name(hebrew: he) ?? id)).font(.headline)
                Spacer()
                Image(systemName: "chevron.down")
            }.padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(.plain).background(MPStyle.lilac, in: RoundedRectangle(cornerRadius: 15))
    }
}

/// Android TournamentTableCard (MinikCrossPong 47ad0c9, 0e834a7): a fixture's actual seats around their shared table, this
/// fixture's first seat at the bottom. Each seat shows the player's avatar, a ✓ when they go through, the name and, once
/// finished, the score in the seat colour. The drawing itself is always left to right.
/// Android 0e834a7 (owner's report Multiplayer_Ping_Pong_Feedback_EN.pdf, section 8, 13 December 2026): every player stands
/// `MPXTableCard.gap` from the table, measured on what is drawn (the figure, the name, "You" and score lettering, the table's
/// edge), not on the views' boxes; the card's title above and its status below (`framed`, Android `frame`) stand
/// `MPXTableCard.textGap` from the nearest player, measured on their lettering, so Hebrew (a hanging ן, no tall letters) and
/// English look alike.
struct MPXTournamentTable: View {
    let session: MPSession
    let match: MPFixture
    let through: Set<String>
    let hebrew: Bool
    /// Android a6c0b9a `localId`: this player's seat says "You" under the name.
    var localId: String? = nil
    /// Android 0e834a7 `frame(title, status)`: the card's title and status, laid out with the table.
    private(set) var title: String? = nil
    private(set) var status: String? = nil
    private static let ink = Color(red: 0x17 / 255, green: 0x36 / 255, blue: 0x4a / 255)
    func framed(title: String, status: String) -> MPXTournamentTable {
        var copy = self
        copy.title = title; copy.status = status
        return copy
    }
    var body: some View {
        let count = match.players.count
        let direction: LayoutDirection = MPText.rtl ? .rightToLeft : .leftToRight
        MPXTableCardLayout(geometry: CrossGeometry(min(4, max(2, count))), seats: (0..<count).map(seatInk), title: title, status: status) {
            if let title {
                Text(title).font(.system(size: 18, weight: .bold)).multilineTextAlignment(.center)
                    .environment(\.layoutDirection, direction).layoutValue(key: MPXTablePartKey.self, value: .title)
            }
            MPXTableShape(players: count).layoutValue(key: MPXTablePartKey.self, value: .table)
            ForEach(0..<count, id: \.self) { seat in seatParts(seat, direction) }
            if let status {
                Text(status).font(.system(size: 16, weight: .bold)).multilineTextAlignment(.center)
                    .environment(\.layoutDirection, direction).layoutValue(key: MPXTablePartKey.self, value: .status)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
    private func character(_ seat: Int) -> String {
        let p = session.participants[match.players[seat]]
        let bot = p?.bot?.characterId ?? "", own = p?.identity.characterId ?? ""
        // Android cd336d3 TournamentTableCard: a player without a character is pictured as Flare (ProfileAvatar.DEFAULT).
        return !bot.isEmpty ? bot : (!own.isEmpty ? own : MPProfileAvatar.defaultCharacter)
    }
    private func name(_ seat: Int) -> String {
        let id = match.players[seat]
        return (through.contains(id) ? "✓ " : "") + (session.participants[id]?.name(hebrew: hebrew) ?? "?")
    }
    private func you(_ seat: Int) -> String? { match.players[seat] == localId ? MPText.t("You", "אתם", hebrew) : nil }
    private func score(_ seat: Int) -> String? { match.phase == .finished ? String(match.scoreOf(match.players[seat])) : nil }
    private func seatInk(_ seat: Int) -> MPXTableSeatInk {
        MPXTableSeatInk(figure: MPXPortrait.image(character(seat))?.size, name: name(seat), you: you(seat), score: score(seat))
    }
    @ViewBuilder private func seatParts(_ seat: Int, _ direction: LayoutDirection) -> some View {
        MPXPortrait(character: character(seat)).layoutValue(key: MPXTablePartKey.self, value: .figure(seat))
        Text(name(seat)).font(.system(size: 15, weight: .bold))
            .foregroundStyle(MPXTournamentTable.ink).multilineTextAlignment(.center).lineLimit(3)
            .environment(\.layoutDirection, direction)
            .accessibilityLabel([name(seat), you(seat), score(seat)].compactMap { $0 }.joined(separator: ", "))
            .layoutValue(key: MPXTablePartKey.self, value: .name(seat))
        if you(seat) != nil {
            // Android: 3 pt above.
            Text(MPText.t("You", "אתם", hebrew)).font(.system(size: 13)).foregroundStyle(MPXTournamentTable.ink)
                .multilineTextAlignment(.center).environment(\.layoutDirection, direction).accessibilityHidden(true)
                .layoutValue(key: MPXTablePartKey.self, value: .you(seat))
        }
        if let score = score(seat) {
            Text(score).font(.system(size: 21, weight: .bold)).foregroundStyle(FamilyKit.color(MPXSeatColor.argb(seat))).accessibilityHidden(true)
                .layoutValue(key: MPXTablePartKey.self, value: .score(seat))
        }
    }
}

/// The parts of `MPXTournamentTable`'s drawing, for `MPXTableCardLayout`.
enum MPXTablePart: Equatable { case title, status, table, figure(Int), name(Int), you(Int), score(Int) }
struct MPXTablePartKey: LayoutValueKey { static let defaultValue = MPXTablePart.table }
/// What a seat draws, for its measurement: its figure image's size (nil: none) and its texts.
struct MPXTableSeatInk {
    var figure: CGSize?
    var name: String
    var you: String?
    var score: String?
}

/// Android 0e834a7 TournamentTableCard's spacing: the numbers and the placement, as pure rules (IssueReportV8Tests checks
/// them).
enum MPXTableCard {
    /// The distance from the table to every player's drawing.
    static let gap: CGFloat = 22
    /// From the title's lettering to the top player's drawing, and from the bottom player's to the status's lettering.
    static let textGap: CGFloat = 34
    /// Room above the top player and below the bottom one when the card has no title or status.
    static let padTop: CGFloat = 26
    static let padBottom: CGFloat = 26
    /// The table's drawn edge around its centre (0, 0), y down: its arms' corners and the outline's stroke (1 pt).
    static func tableInk(_ g: CrossGeometry, scale: CGFloat) -> CGRect {
        let corners = g.seats.flatMap { g.armCorners($0) }
        let xs = corners.map { CGFloat($0.x) * scale }, ys = corners.map { CGFloat($0.y) * scale }
        guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { return .zero }
        return CGRect(x: minX - 1, y: minY - 1, width: maxX - minX + 2, height: maxY - minY + 2)
    }
    /// Android `onMeasure` `place` and `crowded`: each seat's drawing (`inks`, its size) around the table's centre: the bottom
    /// player under the table, the side players beside it, the others above it, each `gap` from the table's drawn edge and at
    /// its arm's reach sideways, inside the card's `width`. When two drawings would come closer than 6 pt the gap grows 4 pt at
    /// a time (at most 12 times).
    static func place(_ inks: [CGSize], geometry g: CrossGeometry, scale: CGFloat, width: CGFloat) -> (boxes: [CGRect], gap: CGFloat) {
        let table = tableInk(g, scale: scale)
        func at(_ gap: CGFloat) -> [CGRect] {
            inks.indices.map { i in
                let d = g.dir(i), size = inks[i]
                let reachX = CGFloat(d.x * CrossGeometry.reach) * scale
                var r: CGRect
                if d.y > 0.5 { r = CGRect(origin: CGPoint(x: reachX - size.width / 2, y: table.maxY + gap), size: size) }        // bottom
                else if d.x > 0.99 { r = CGRect(origin: CGPoint(x: table.maxX + gap, y: -size.height / 2), size: size) }       // right
                else if d.x < -0.99 { r = CGRect(origin: CGPoint(x: table.minX - gap - size.width, y: -size.height / 2), size: size) } // left
                else { r = CGRect(origin: CGPoint(x: reachX - size.width / 2, y: table.minY - gap - size.height), size: size) } // top
                // A long name stays inside the card.
                let half = width / 2
                if r.minX < -half { r.origin.x += -half - r.minX }
                if r.maxX > half { r.origin.x -= r.maxX - half }
                return r
            }
        }
        func crowded(_ list: [CGRect]) -> Bool {
            for a in list.indices {
                let grown = list[a].insetBy(dx: -6, dy: -6)
                for b in list.indices where b > a {
                    let o = list[b]
                    if grown.minX < o.maxX && o.minX < grown.maxX && grown.minY < o.maxY && o.minY < grown.maxY { return true }
                }
            }
            return false
        }
        var gap = self.gap, boxes = at(gap), tries = 0
        while crowded(boxes) && tries < 12 { tries += 1; gap += 4; boxes = at(gap) }
        return (boxes, gap)
    }
    /// Android `BotPortrait.inkRect`, for `MPXPortrait`: the figure image fitted inside 2 pt of a `width` × 64 pt strip (an
    /// unknown picture counts as a 60 pt square).
    static func figureInk(_ image: CGSize?, width: CGFloat) -> CGRect {
        let room = CGSize(width: max(0, width - 4), height: 60)
        guard let image, image.width > 0, image.height > 0 else {
            let side = min(room.width, room.height)
            return CGRect(x: (width - side) / 2, y: 2 + (room.height - side) / 2, width: side, height: side)
        }
        let k = min(room.width / image.width, room.height / image.height)
        let w = image.width * k, h = image.height * k
        return CGRect(x: (width - w) / 2, y: 2 + (room.height - h) / 2, width: w, height: h)
    }
    /// Android `textInk`, vertically: the ink of `text`'s first line above its baseline and of its last line below it, broken
    /// at `width` as the label breaks it (Core Text glyph path bounds).
    static func lettering(_ text: String, font: UIFont, width: CGFloat) -> (above: CGFloat, below: CGFloat) {
        guard !text.isEmpty else { return (0, 0) }
        let setter = CTFramesetterCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]) as CFAttributedString)
        let path = CGPath(rect: CGRect(x: 0, y: 0, width: max(1, width), height: 100_000), transform: nil)
        let frame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), path, nil)
        guard let lines = CTFrameGetLines(frame) as? [CTLine], let first = lines.first, let last = lines.last else { return (0, 0) }
        let a = CTLineGetBoundsWithOptions(first, .useGlyphPathBounds), b = CTLineGetBoundsWithOptions(last, .useGlyphPathBounds)
        return (a.isNull ? 0 : a.maxY, b.isNull ? 0 : -b.minY)
    }
}

/// Android 0e834a7 TournamentTableCard `onMeasure` / `onLayout`: the seats' parts stacked (the figure 64 pt high, the name 2 pt
/// below it, "You" 3 pt below the name, the score 2 pt below), each seat's drawing placed by `MPXTableCard.place`, the table at
/// the centre (its old size: a third of the width, or the 116 pt row on a wide card), the title over the drawing and the status
/// under it, `MPXTableCard.textGap` from it on their lettering.
struct MPXTableCardLayout: Layout {
    let geometry: CrossGeometry
    let seats: [MPXTableSeatInk]
    let title: String?
    let status: String?
    static let titleFont = UIFont.systemFont(ofSize: 18, weight: .bold), statusFont = UIFont.systemFont(ofSize: 16, weight: .bold)
    static let nameFont = UIFont.systemFont(ofSize: 15, weight: .bold), youFont = UIFont.systemFont(ofSize: 13)
    static let scoreFont = UIFont.systemFont(ofSize: 21, weight: .bold)

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 340
        return CGSize(width: width, height: arrange(width, subviews).height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = arrange(bounds.width, subviews).frames
        for (index, subview) in subviews.enumerated() {
            // Centred in its frame: a figure (scaled to fit) is narrower than its seat's column and would otherwise sit at
            // the column's left edge, away from its name and inside the table on the right-hand seat.
            let f = frames[index]
            subview.place(at: CGPoint(x: bounds.minX + f.midX, y: bounds.minY + f.midY), anchor: .center, proposal: ProposedViewSize(f.size))
        }
    }
    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (frames: [CGRect], height: CGFloat) {
        var frames = [CGRect](repeating: .zero, count: subviews.count)
        let parts = subviews.map { $0[MPXTablePartKey.self] }
        func index(_ part: MPXTablePart) -> Int? { parts.firstIndex(of: part) }
        let seatWidth = width / 3
        // Each seat on its own (x from its box's left edge, y down from its top): its parts and its drawing.
        var placed: [[(Int, CGRect)]] = [], inks: [CGRect] = [], heights: [CGFloat] = []
        for seat in seats.indices {
            var y: CGFloat = 0, own: [(Int, CGRect)] = [], ink = CGRect.null
            if let i = index(.figure(seat)) {
                own.append((i, CGRect(x: 0, y: 0, width: seatWidth, height: 64)))
                ink = MPXTableCard.figureInk(seats[seat].figure, width: seatWidth)
                y = 64
            }
            var bottom: CGFloat?
            let texts: [(MPXTablePart, String?, UIFont, CGFloat)] = [(.name(seat), seats[seat].name, Self.nameFont, 2),
                                                                    (.you(seat), seats[seat].you, Self.youFont, 3),
                                                                    (.score(seat), seats[seat].score, Self.scoreFont, 2)]
            for (part, text, font, space) in texts {
                guard let text, let i = index(part) else { continue }
                let proposal = ProposedViewSize(width: seatWidth, height: nil)
                let size = subviews[i].sizeThatFits(proposal)
                y += space
                let frame = CGRect(x: (seatWidth - size.width) / 2, y: y, width: size.width, height: size.height)
                own.append((i, frame))
                y += size.height
                let lettering = MPXTableCard.lettering(text, font: font, width: seatWidth)
                let first = frame.minY + subviews[i].dimensions(in: proposal)[.firstTextBaseline] - lettering.above
                let last = frame.minY + subviews[i].dimensions(in: proposal)[.lastTextBaseline] + lettering.below
                ink = ink.union(CGRect(x: frame.minX, y: first, width: frame.width, height: max(0, last - first)))
                bottom = last
            }
            if let bottom, !ink.isNull { ink.size.height = max(0, bottom - ink.minY) }
            placed.append(own)
            inks.append(ink.isNull ? CGRect(x: 0, y: 0, width: seatWidth, height: y) : ink)
            heights.append(y)
        }
        // The table keeps its earlier size: a third of the card's width, or the old row's height on a wide card.
        let row = max(116, (heights.max() ?? 0) + 6)
        let scale = min(seatWidth, row) / 2.4
        let table = MPXTableCard.tableInk(geometry, scale: scale)
        let boxes = MPXTableCard.place(inks.map(\.size), geometry: geometry, scale: scale, width: width).boxes
        let top = min(boxes.map(\.minY).min() ?? table.minY, table.minY)
        let bottom = max(boxes.map(\.maxY).max() ?? table.maxY, table.maxY)
        // The title's lettering `textGap` above the highest drawing (Android padTop).
        var drawingTop = MPXTableCard.padTop
        if let title, let i = index(.title) {
            let proposal = ProposedViewSize(width: width, height: nil)
            let size = subviews[i].sizeThatFits(proposal)
            frames[i] = CGRect(x: (width - size.width) / 2, y: 0, width: size.width, height: size.height)
            let inkBottom = subviews[i].dimensions(in: proposal)[.lastTextBaseline] + MPXTableCard.lettering(title, font: Self.titleFont, width: width).below
            drawingTop = max(size.height, inkBottom + MPXTableCard.textGap)
        }
        let centre = CGPoint(x: width / 2, y: drawingTop - top)
        for seat in seats.indices where seat < boxes.count {
            let dx = centre.x + boxes[seat].minX - inks[seat].minX, dy = centre.y + boxes[seat].minY - inks[seat].minY
            for (i, f) in placed[seat] { frames[i] = f.offsetBy(dx: dx, dy: dy) }
        }
        if let i = index(.table) {
            let side = 2.4 * scale
            frames[i] = CGRect(x: centre.x - side / 2, y: centre.y - side / 2, width: side, height: side)
        }
        // The status's lettering `textGap` below the lowest drawing (Android padBottom).
        let drawingBottom = centre.y + bottom
        var height = drawingBottom + MPXTableCard.padBottom
        if let status, let i = index(.status) {
            let proposal = ProposedViewSize(width: width, height: nil)
            let size = subviews[i].sizeThatFits(proposal)
            let inkTop = subviews[i].dimensions(in: proposal)[.firstTextBaseline] - MPXTableCard.lettering(status, font: Self.statusFont, width: width).above
            let y = drawingBottom + max(0, MPXTableCard.textGap - inkTop)
            frames[i] = CGRect(x: (width - size.width) / 2, y: y, width: size.width, height: size.height)
            height = y + size.height
        }
        return (frames, height)
    }
}

/// The small table drawing of `MPXTournamentTable`: the union of the arms in teal with a light edge, and the nets.
struct MPXTableShape: View {
    let players: Int
    var body: some View {
        Canvas { context, size in
            let g = CrossGeometry(min(4, max(2, players)))
            let scale = Double(min(size.width, size.height)) / 2.4
            let cx = Double(size.width) / 2, cy = Double(size.height) / 2
            var table: CGPath?
            for seat in g.seats {
                let corners = g.armCorners(seat).map { CGPoint(x: cx + $0.x * scale, y: cy + $0.y * scale) }
                let arm = CGMutablePath()
                arm.addLines(between: corners); arm.closeSubpath()
                table = table.map { $0.union(arm) } ?? arm
            }
            if let table {
                let shape = Path(table)
                context.fill(shape, with: .color(FamilyKit.color(0xff268f9c)))
                context.stroke(shape, with: .color(FamilyKit.color(0xffc7f6ed)), lineWidth: 2)
            }
            var nets = Path()
            for net in g.nets {
                nets.move(to: CGPoint(x: cx, y: cy))
                nets.addLine(to: CGPoint(x: cx + net.end.x * scale, y: cy + net.end.y * scale))
            }
            context.stroke(nets, with: .color(FamilyKit.color(0xff17364a)), lineWidth: 2)
        }
        .accessibilityHidden(true)
    }
}
/// Android 1fc4bc2 seat lobby: its scroll anchor, and the seat shown in row `shown` (0-based): the host's seat 0 first, then the
/// others clockwise, (tableSize − shown) mod tableSize.
enum MPLobbyAnchor {
    static let top = "lobby.top"
    static func seat(_ shown: Int, tableSize: Int) -> Int { tableSize > 0 ? (tableSize - shown) % tableSize : 0 }
}
