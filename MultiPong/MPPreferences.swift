import Foundation

/// Android `Nicknames`: curated names only. A character avatar uses its localized name as one word
/// (`MPHousePlayer.nicknameName`, Android 711a4c7). Every name here must be in the online rules' fixed list
/// (Tests/MultiPongFirebase/rules/crosspong.fragment.json `nicknames`; NicknameRulesTests).
enum MPNames {
    static let icons = ["🐱", "🦊", "🐼", "🐸", "🐯", "🐧"]
    /// Android `Nicknames.characterWordsHe`: the second word of a character avatar's Hebrew nickname ("<name> בכתר").
    static let characterWordsHe = ["בכתר", "בכיף", "בקצב", "בקיץ", "בחורף", "בירוק", "בכחול", "בשמש", "בזהב", "בנצנוץ"]
    static func candidate(_ index: Int, hebrew: Bool, suffix: Int = 0, character: String = "") -> String {
        let i = abs(index % 100), extra = suffix > 0 ? String(suffix) : ""
        if let player = MPRoster.find(character) {
            let en = ["Best", "Happy", "Human", "Summer", "Winter", "Green", "Blue", "Sunny", "Super", "Brave"]
            let he = characterWordsHe
            let word = character == "moshiko" && i % 10 == 3 ? "Beach" : character == "moshiko" && i % 10 == 4 ? "Snowy" : en[i % 10]
            // The nickname's own character name ("Flare בכתר"), which the online rules accept; not always the shown name.
            return (hebrew ? player.nicknameName(hebrew: true) + " " + he[i % 10] : word + player.english.replacingOccurrences(of: " ", with: "")) + extra
        }
        let adjectives = ["Green", "Blue", "Pink", "Sunny", "Happy", "Brave", "Sweet", "Lucky", "Playful", "Gentle"]
        let animals = ["Frog", "Panda", "Bunny", "Fox", "Koala", "Otter", "Tiger", "Bear", "Duck", "Owl"]
        let nouns = ["צפרדע", "פנדה", "ארנב", "שועל", "קואלה", "לוטרה", "נמר", "דובון", "ברווז", "ינשוף"]
        let masculine = ["ירוק", "כחול", "ורוד", "זוהר", "שמח", "אמיץ", "מתוק", "זריז", "חייכן", "חמוד"]
        let feminine = ["ירוקה", "כחולה", "ורודה", "זוהרת", "שמחה", "אמיצה", "מתוקה", "זריזה", "חייכנית", "חמודה"]
        return (hebrew ? nouns[i % 10] + " " + ([0, 1, 4, 5].contains(i % 10) ? feminine : masculine)[i / 10] : adjectives[i / 10] + animals[i % 10]) + extra
    }
    /// Android 0e834a7 `Nicknames.shown` (owner's report Multiplayer_Ping_Pong_Feedback_EN.pdf, section 1, 13 December 2026): a
    /// nickname as it is shown. Flare is ברק and Coach67 is המאמן in Hebrew, so a Hebrew nickname never shows "Flare" or
    /// "Coach67". The stored and sent nickname keeps the name the online rules accept ("Flare בכתר"); only the screen shows
    /// "ברק בכתר", old saved nicknames included. Any other name, English nicknames included, is returned as it is.
    static func shown(_ name: String) -> String {
        for c in MPRoster.all where c.hebrewNickname != c.hebrew {
            let prefix = c.hebrewNickname + " "
            guard name.hasPrefix(prefix) else { continue }
            let rest = String(name.dropFirst(prefix.count))
            let known = characterWordsHe.contains { word in
                guard rest.hasPrefix(word) else { return false }
                let number = rest.dropFirst(word.count)
                return number.isEmpty || number.range(of: "^[1-9][0-9]{0,3}$", options: .regularExpression) != nil
            }
            if known { return c.hebrew + " " + rest }
        }
        return name
    }
}
final class MPPreferences {
    let defaults: UserDefaults
    private let prefix = "modern.pong.v2."
    init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }
    func load<T: Decodable>(_ key: String, _ type: T.Type) -> T? { defaults.data(forKey: prefix + key).flatMap { try? JSONDecoder().decode(type, from: $0) } }
    func save<T: Encodable>(_ key: String, _ value: T) { defaults.set(try? JSONEncoder().encode(value), forKey: prefix + key) }
    var identity: MPIdentity? { get { load("identity", MPIdentity.self) } set { save("identity", newValue) } }
    /// Beginner / Starter / Standard / Pro (Android `controlDifficulty` 4 / 1 / 0 / 3, read through `ControlChoice.normalize` as
    /// Android b0cdeb3 does: a saved 1 is Starter, a saved 2 Standard). Android 0b03418 (`ControlSetting`): one app-wide level
    /// that every selector (Settings, the Minik tutorial, the daily challenge, the team page, new game and new tournament) shows
    /// and changes; Starter without a saved choice (`ControlChoice.DEFAULT`, owner's v36 report items 5 and 10). An earlier saved
    /// choice keeps its meaning. Rooms keep the level they were created with.
    var control: MPLevel {
        get {
            let saved = defaults.object(forKey: prefix + "control") as? Int
            if saved == nil && defaults.object(forKey: prefix + "pro") != nil { return defaults.bool(forKey: prefix + "pro") ? .superHard : .easy }
            // Android `ControlChoice.stored(saved)`: Starter (`MPControlChoice.defaultValue`) when nothing is stored.
            return MPLevel.control(MPControlChoice.stored(saved))
        }
        set { defaults.set(MPLevel.control(newValue.rawValue).rawValue, forKey: prefix + "control") }
    }
    var target: Int { get { let value = defaults.integer(forKey: prefix + "target"); return value == 0 ? 7 : value } set { defaults.set(newValue, forKey: prefix + "target") } }
    var skipGuide: Bool { get { defaults.bool(forKey: prefix + "skipGuide") } set { defaults.set(newValue, forKey: prefix + "skipGuide") } }
    var rooms: [MPSession] { get { load("rooms", [MPSession].self) ?? [] } set { save("rooms", newValue) } }
    /// Android PlayActivity `knockoutFormat`: the last chosen tournament format (Multi Ping Pong defaults to a knockout).
    var knockoutFormat: Bool {
        get { defaults.object(forKey: prefix + "knockoutFormat") == nil ? true : defaults.bool(forKey: prefix + "knockoutFormat") }
        set { defaults.set(newValue, forKey: prefix + "knockoutFormat") }
    }
    // Android PlayActivity (828c6fc) form choices: players per table per room kind (2, 3 or 4; default 4), the game type per
    // room kind, players going through from each knockout table (1 or 2; default 2) and the knockout size (default 8).
    func tableSize(_ kind: MPSessionKind) -> Int {
        let value = defaults.integer(forKey: prefix + "tableSize." + kind.rawValue)
        return (MPGroupTournament.minTable...MPGroupTournament.maxTable).contains(value) ? value : MPGroupTournament.maxTable
    }
    func setTableSize(_ kind: MPSessionKind, _ value: Int) {
        defaults.set(MPGroupTournament.tableSize(value), forKey: prefix + "tableSize." + kind.rawValue)
    }
    func gameMode(_ kind: MPSessionKind) -> MPGameMode {
        MPGameMode(rawValue: defaults.string(forKey: prefix + "gameMode." + kind.rawValue) ?? "") ?? .winnerTakesAll
    }
    func setGameMode(_ kind: MPSessionKind, _ value: MPGameMode) { defaults.set(value.rawValue, forKey: prefix + "gameMode." + kind.rawValue) }
    var advance: Int {
        get { let value = defaults.integer(forKey: prefix + "advance"); return value == 1 ? 1 : 2 }
        set { defaults.set(min(2, max(1, newValue)), forKey: prefix + "advance") }
    }
    var knockoutPlayers: Int {
        get { let value = defaults.integer(forKey: prefix + "knockoutPlayers"); return (2...MPKnockout.maxPlayers).contains(value) ? value : 8 }
        set { defaults.set(min(MPKnockout.maxPlayers, max(2, newValue)), forKey: prefix + "knockoutPlayers") }
    }
    // Android CrossActivity `cross_local`: players at the local table (3/4, default 4), points to win (3/5/7, default 5), the
    // three house players, full screen (default on) and whether the cross guide was seen.
    var crossPlayers: Int {
        get { let value = defaults.integer(forKey: prefix + "cross.players"); return value == 3 ? 3 : 4 }
        set { defaults.set(newValue == 3 ? 3 : 4, forKey: prefix + "cross.players") }
    }
    var crossTarget: Int {
        get { let value = defaults.integer(forKey: prefix + "cross.target"); return [3, 5, 7].contains(value) ? value : 5 }
        set { defaults.set([3, 5, 7].contains(newValue) ? newValue : 5, forKey: prefix + "cross.target") }
    }
    /// Android CrossActivity `prefs.getString("opponents", "kyra,mia,minik")`: the saved house players as stored (unknown or
    /// repeated ids included), for `CrossHouse.opponents(saved:me:count:)`, which swaps out the player's own character (0b03418).
    var crossOpponentsSaved: [String] {
        (defaults.string(forKey: prefix + "cross.opponents") ?? "kyra,mia,minik").split(separator: ",").map(String.init)
    }
    var crossOpponents: [String] {
        get {
            let saved = (defaults.string(forKey: prefix + "cross.opponents") ?? "kyra,mia,minik").split(separator: ",").map(String.init)
            var result: [String] = []
            for id in saved where MPRoster.find(id) != nil && !result.contains(id) { result.append(id) }
            for player in MPRoster.all where !result.contains(player.id) { result.append(player.id) }
            return result
        }
        set { defaults.set(newValue.joined(separator: ","), forKey: prefix + "cross.opponents") }
    }
    /// Android `cross/close_camera` (a9140c3): the close camera of every cross court (local, room, journey and team), default off:
    /// the stable large whole-court view. It replaces Android's `cross/action_camera` (default on) and `cross_local/full_screen`,
    /// which are no longer read.
    var crossCloseCamera: Bool {
        get { defaults.object(forKey: prefix + "cross.closeCamera") == nil ? false : defaults.bool(forKey: prefix + "cross.closeCamera") }
        set { defaults.set(newValue, forKey: prefix + "cross.closeCamera") }
    }
    // Android ReceptionSettings (`reception_assistance`, 5c1aa4d): zoom for my return, gentle slow motion for my return, zoom for
    // another human's return. All off by default.
    var receptionZoom: Bool { get { defaults.bool(forKey: prefix + "reception.zoom") } set { defaults.set(newValue, forKey: prefix + "reception.zoom") } }
    var receptionSlow: Bool { get { defaults.bool(forKey: prefix + "reception.slow") } set { defaults.set(newValue, forKey: prefix + "reception.slow") } }
    var receptionFollow: Bool { get { defaults.bool(forKey: prefix + "reception.follow") } set { defaults.set(newValue, forKey: prefix + "reception.follow") } }
    /// Android e7fb968 `pong_orientation/game` (OrientationChoice): 0 = the game screens follow the phone, 1 = landscape, 2 =
    /// portrait, chosen with the rotate button and kept for every game.
    var gameOrientation: Int {
        get { let value = defaults.integer(forKey: prefix + "orientation.game"); return (0...2).contains(value) ? value : 0 }
        set { defaults.set(newValue, forKey: prefix + "orientation.game") }
    }
    /// Android e7fb968 `pong_game_tips` (GameTips): how often each in-game tip was shown (by Android's `Tip.name`) and the last
    /// one's ordinal (-1 = none yet).
    func gameTipShows(_ name: String) -> Int { max(0, defaults.integer(forKey: prefix + "gameTips." + name)) }
    func setGameTipShows(_ name: String, _ value: Int) { defaults.set(value, forKey: prefix + "gameTips." + name) }
    var lastGameTip: Int {
        get { defaults.object(forKey: prefix + "gameTips.last") == nil ? -1 : defaults.integer(forKey: prefix + "gameTips.last") }
        set { defaults.set(newValue, forKey: prefix + "gameTips.last") }
    }
    /// Android `pong_music/enabled`: the quiet menu music, default on.
    var menuMusic: Bool {
        get { defaults.object(forKey: prefix + "menuMusic") == nil ? true : defaults.bool(forKey: prefix + "menuMusic") }
        set { defaults.set(newValue, forKey: prefix + "menuMusic") }
    }
    /// Android `cross_skill_journey/sound`: game sounds of team games and daily practice, default on.
    var journeySound: Bool {
        get { defaults.object(forKey: prefix + "journey.sound") == nil ? true : defaults.bool(forKey: prefix + "journey.sound") }
        set { defaults.set(newValue, forKey: prefix + "journey.sound") }
    }
    // Android `cross_skill_journey`: the next stage (0-based, cycles of 30), practice stars, the day of the last daily bonus, the
    // completed stage receipts ("cycle/stage") and a saved unfinished practice or team match.
    var journeyStep: Int { get { max(0, defaults.integer(forKey: prefix + "journey.step")) } set { defaults.set(max(0, newValue), forKey: prefix + "journey.step") } }
    var journeyStars: Int { get { defaults.integer(forKey: prefix + "journey.stars") } set { defaults.set(newValue, forKey: prefix + "journey.stars") } }
    var journeyDay: String { get { defaults.string(forKey: prefix + "journey.day") ?? "" } set { defaults.set(newValue, forKey: prefix + "journey.day") } }
    var journeyReceipts: [String] { get { defaults.stringArray(forKey: prefix + "journey.receipts") ?? [] } set { defaults.set(newValue, forKey: prefix + "journey.receipts") } }
    var savedPractice: String? { get { defaults.string(forKey: prefix + "journey.savedPractice") } set { defaults.set(newValue, forKey: prefix + "journey.savedPractice") } }
    var savedTeamMatch: String? { get { defaults.string(forKey: prefix + "journey.savedMatch") } set { defaults.set(newValue, forKey: prefix + "journey.savedMatch") } }
    /// Android FamilyMenu (`family_menu_sections`): a home section's remembered open state, by its title.
    func menuSection(_ title: String, default open: Bool) -> Bool {
        defaults.object(forKey: prefix + "menuSection." + title) == nil ? open : defaults.bool(forKey: prefix + "menuSection." + title)
    }
    func setMenuSection(_ title: String, _ open: Bool) { defaults.set(open, forKey: prefix + "menuSection." + title) }
    /// Android `cross_team_rooms`: the online team room to reopen, and the strictly increasing input sequence.
    var teamRoom: String? { get { defaults.string(forKey: prefix + "teamRoom") } set { defaults.set(newValue, forKey: prefix + "teamRoom") } }
    var teamSequence: Int64 {
        get { (defaults.object(forKey: prefix + "teamSequence") as? NSNumber)?.int64Value ?? 0 }
        set { defaults.set(NSNumber(value: newValue), forKey: prefix + "teamSequence") }
    }
    var crossGuideSeen: Bool { get { defaults.bool(forKey: prefix + "cross.guideSeen") } set { defaults.set(newValue, forKey: prefix + "cross.guideSeen") } }
    func sequence(_ id: String) -> Int64 {
        let key = prefix + "sequence." + id, next = Int64(defaults.integer(forKey: key)) + 1
        defaults.set(next, forKey: key); return next
    }
    // Android RoomBook (2026-10): routine "news" notices (inactivity warnings, other players' results,
    // deletions) are retired and not resurfaced; failures use the screen's own error handling.
    // A completed room is never kept in "Your games / tournaments" history.
    private func flags(_ name: String) -> [String] { load(name, [String].self) ?? [] }
    private func flag(_ name: String, _ id: String) {
        var all = flags(name); guard !all.contains(id) else { return }
        all.append(id); save(name, Array(all.suffix(512)))
    }
    private func unflag(_ name: String, _ id: String) {
        let all = flags(name); guard all.contains(id) else { return }
        save(name, all.filter { $0 != id })
    }
    /// Android `RoomBook.completionKnown`.
    func completionKnown(_ s: MPSession) -> Bool { flags("completed").contains(s.id) }
    /// Android `RoomBook.remember` (83b050d): a late refresh after cancellation or dismissal is ignored; an open room is listed;
    /// a completed one is marked and removed from the list unless it was explicitly saved.
    func remember(_ s: MPSession) {
        guard !completionKnown(s) else { return }
        if s.complete && !hasExplicitSave(s) { flag("completed", s.id); removed(s); return }
        rooms = rooms.filter { $0.id != s.id } + [s]
    }
    // Android 83b050d RoomBook `saved/<key>`: the room as the player last saved it with "Save and exit" (or "Save for later"),
    // separate from the listed copy that every snapshot refreshes. iOS keys it by the room's id (kind path + code).
    private func explicitKey(_ id: String) -> String { prefix + "saved." + id }
    /// Android `RoomBook.explicitSave`.
    func explicitSave(_ s: MPSession) -> MPSession? {
        defaults.data(forKey: explicitKey(s.id)).flatMap { try? JSONDecoder().decode(MPSession.self, from: $0) }
    }
    /// Android `RoomBook.hasExplicitSave`.
    func hasExplicitSave(_ s: MPSession) -> Bool { defaults.object(forKey: explicitKey(s.id)) != nil }
    /// Android `RoomBook.saveExplicitly`: stores the save, clears a completion mark and lists the room.
    func saveExplicitly(_ s: MPSession) throws {
        guard let data = try? JSONEncoder().encode(s) else { throw MPError.saveFailed }
        defaults.set(data, forKey: explicitKey(s.id))
        unflag("completed", s.id)
        remember(s)
    }
    /// Android `RoomBook.migrateExplicitSaves`: once, every room already listed (saved automatically before 83b050d) becomes an
    /// explicit save; a local room also gets its local checkpoint.
    @MainActor func migrateExplicitSaves(_ local: MPLocalRepository?) {
        guard !defaults.bool(forKey: prefix + "explicitSavesMigrated") else { return }
        for listed in rooms {
            let room: MPSession? = local == nil ? listed : local?.storedSession(listed)
            guard let room else { continue }
            if let local { try? local.saveCheckpoint(room) }
            try? saveExplicitly(room)
        }
        defaults.set(true, forKey: prefix + "explicitSavesMigrated")
    }
    /// Android 1fc4bc2 `friendlyRoster<n>`: the house characters of the last started friendly table of `n` seats, clockwise from
    /// the host; `teamRoster<n>` the local team game's teammate and opponents (CrossJourneyActivity).
    func friendlyRoster(_ tableSize: Int) -> String { defaults.string(forKey: prefix + "friendlyRoster" + String(tableSize)) ?? "" }
    func setFriendlyRoster(_ tableSize: Int, _ value: String) { defaults.set(value, forKey: prefix + "friendlyRoster" + String(tableSize)) }
    func teamRoster(_ players: Int) -> String { defaults.string(forKey: prefix + "teamRoster" + String(players)) ?? "" }
    func setTeamRoster(_ players: Int, _ value: String) { defaults.set(value, forKey: prefix + "teamRoster" + String(players)) }
    /// Android `RoomBook.dismissResult`: "Done" (or Back) on a completed room.
    func dismissResult(_ s: MPSession) { flag("completed", s.id); removed(s) }
    /// Android `RoomBook.firstCelebration`: a completed room celebrates a win once.
    func firstCelebration(_ s: MPSession) -> Bool {
        if flags("celebrated").contains(s.id) { return false }
        flag("celebrated", s.id); return true
    }
    /// Android `RoomBook.forget` / `deleted`: no notice is queued; the explicit save goes too (83b050d).
    func removed(_ s: MPSession) { rooms = rooms.filter { $0.id != s.id }; defaults.removeObject(forKey: explicitKey(s.id)) }
    /// Android `RoomBook.closed` (5c1aa4d): a cancelled, finished or left room is also marked complete, so a late refresh of it
    /// is ignored instead of listing it again.
    func closed(_ s: MPSession) { flag("completed", s.id); removed(s) }
}
