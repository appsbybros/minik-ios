import SwiftUI
import UIKit
import StoreKit

/// One player line of the private-room lobby (Android `lobby()` since 2026-11: a portrait, the name, and either the
/// house player's quality stars or the human's shared points; no readiness since 5925fa6).
struct LobbyPlayer: Identifiable {
    let id: String
    let character: String
    let title: String
    let bot: Bool
    /// House players: accuracy, power, speed, catch and jump.
    let qualities: [Int]
    /// Humans: "Points: N · colour" or "Progress not shared".
    let progress: String
}

struct LobbyState {
    let code: String
    let players: [LobbyPlayer]
    let host: Bool
    /// Android `players.size >= 2`: the host's Start is enabled.
    let canStart: Bool
    /// Android "{0} players here · {1} free places. At least 2 players are required to start a game."
    let capacityNote: String
    /// Android `lobby(..., gameConfig)`: the room's rule set is shown under the code.
    let mode: String?
    let onStart: @MainActor () -> Void
}

struct ResultRow: Identifiable {
    let id: String
    let character: String
    let name: String
    let score: String
    let winner: Bool
}

struct HuddleProposal: Identifiable, Equatable {
    let id: String
    let name: String
    let votes: Int
    /// Android `votes[localId] == id`: the player's own vote is marked " ✓".
    let mine: Bool
}

/// Android `showHuddle()` (2026-11): who is being named, their current nickname, the countdown and the proposals.
struct HuddleState: Equatable {
    var serial: Int
    var naming: String
    var current: String?
    var suffixes: [String]
    var seconds: Int
    var proposals: [HuddleProposal]
}

/// Android `showScores()`: one row per player, fewest penalties first.
struct StatusRow: Identifiable, Equatable {
    let id: String
    let character: String
    let name: String
    let score: String
}

/// Android `showReturnVote()`.
struct ReturnVoteState: Equatable {
    let title: String
    var seconds: Int
    let canVote: Bool
    var voted: Bool
}

/// Android `journeyResult()`.
struct JourneyOutcome {
    let won: Bool
    let stage: SpudStage
    let successes: Int
    let goal: Int
    let gained: Int
    let next: Int
    /// Android `won && next == old`: a replay of a completed challenge ("Replay complete · your progress is unchanged.").
    let replay: Bool
}

/// Android `journeyResult()` of a settings lesson (`config.practiceLesson` set): no points, repeat or return.
struct LessonOutcome {
    let won: Bool
    let topic: String
    let step: Int
    let mode: ThrowMode
    let ball: BallKind
    let conditions: PracticeConditions
    let ground: Bool
}

/// The text handed to the system share sheet (Android `Intent.createChooser`).
struct ShareText: Identifiable {
    let id = UUID()
    let text: String
}

/// Android `AmuduActivity`: screens, saved settings, the local/online game lifecycle, the daily skill journey and the
/// settings lessons, colour ranks, private family leagues, dialogs, sounds and speech. Ads, purchases and code
/// redemption are not part of the iOS app; the family "More Minik apps & games" card is (the shared Family module),
/// without its ad-break promotion and reminder.
@MainActor final class AppModel: ObservableObject {
    enum Screen: Equatable {
        case home
        case setup
        case help
        case connecting
        case lobby
        case game
        case result
        case journey
        case journeyResult
        case lessonHub
        case lesson
        case lessonResult
        case support
        case rank
        case privacy
        case league
    }

    /// UserDefaults keys: the Android preference names with the `amudu.` prefix of this app.
    private enum Keys {
        static let avatar = "amudu.avatar"
        static let name = "amudu.name"
        static let scene = "amudu.scene"
        static let ball = "amudu.ball"
        static let freeze = "amudu.freeze"
        static let count = "amudu.count"
        static let turns = "amudu.turns"
        static let house = "amudu.house"
        static let daylight = "amudu.daylight"
        static let throwMode = "amudu.throwMode"
        static let allowGroundHit = "amudu.allowGroundHit"
        static let autoCatch = "amudu.autoCatch"
        static let wind = "amudu.wind"
        static let room = "amudu.room"
        static let saved = "amudu.saved"
        static let savedOwn = "amudu.savedOwn"
        static let savedLeague = "amudu.savedLeague"
        static let ruleSet = "amudu.ruleSet"
        static let colourPoints = "amudu.colourPoints"
        static let rankReceipts = "amudu.rankReceipts"
        static let skillJourney = "amudu.skillJourney"
        static let practiceSaved = "amudu.practiceSaved"
        static let journeyControl = "amudu.journeyControl"
        static let journeyBall = "amudu.journeyBall"
        static let receptionZoomOwn = "amudu.receptionZoomOwn"
        static let receptionZoomOthers = "amudu.receptionZoomOthers"
        static let gameSounds = "amudu.gameSounds"
        static let battleOrientation = "amudu.battleOrientation"
        /// Android `family_menu_sections` preferences: one open/closed flag per home section title.
        static let menuSection = "amudu.menuSection."

        static func ruleConfig(_ r: RuleSet) -> String { return "amudu.ruleConfig_" + r.rawValue }
        static func ruleHouse(_ r: RuleSet) -> String { return "amudu.ruleHouse_" + r.rawValue }
        /// Android `nicknameShown_<rules>` (3ef1ec6): the one-time move of saved settings to showing nicknames.
        static func nicknameShown(_ r: RuleSet) -> String { return "amudu.nicknameShown_" + r.rawValue }
        /// Android `setupHintGames` (3ef1ec6): games started from the setup page, for its pointers.
        static let setupHintGames = "amudu.setupHintGames"
    }

    static let turnChoices = [10, 20, 35, 50, 0]
    static let secondsChoices = [20, 30, 45, 60, 0]
    /// The public page of the game (Android shares its Play listing; the iOS listing has no link yet).
    static let storeLink = "https://miniklearn.com/apps/amodu/"

    @Published var screen: Screen = .home {
        didSet {
            // Android `page()` asks for portrait; the result page keeps the game's orientation.
            if screen != .game && screen != .result { ScreenOrientation.apply(ScreenOrientation.page) }
        }
    }
    @Published var toast: String?
    @Published private(set) var avatar: String
    @Published private(set) var playerName: String
    @Published var scene: ArenaScene
    @Published var ball: BallKind
    @Published var freeze: FreezeRule
    @Published var count: Int
    @Published var turns: Int
    @Published var daylight: Daylight
    @Published var throwMode: ThrowMode
    @Published var allowGroundHit: Bool
    /// Android `autoCatch`: this device's player has the ball thrown up at their name caught for them
    /// (Member.autoCatch); not a game rule.
    @Published var autoCatch: Bool
    @Published var nicknameAnswer: NicknameAnswer = .choices
    @Published var wind: Wind
    @Published var rules: RuleSet
    @Published var requireCall = false
    @Published var stepsAfterCall = 0
    @Published var actionSeconds = 30
    @Published private(set) var house: [String]
    /// Android `setupPurpose`: 0 a game, 1 creating a family league, 2 opening a league round.
    @Published private(set) var setupPurpose = 0
    @Published var environmentOpen = false
    @Published var advancedOpen = false
    @Published var connectingInfo = ""
    /// Where the connecting page's back arrow leads (Android: home, or the league for a league round).
    @Published private(set) var connectingLeague = false
    @Published private(set) var lobbyState: LobbyState?
    /// Android `button(Ready).setOnClickListener { isEnabled = false; onReady() }` until the lobby is rebuilt.
    @Published private(set) var results: [ResultRow] = []
    @Published private(set) var resultHeading = ""
    @Published private(set) var resultTitle = ""
    /// "What a game!" under "Game over!" after ten minutes or more (Android 0.37); empty otherwise.
    @Published private(set) var resultPraise = ""
    @Published private(set) var resultLeague = false
    @Published private(set) var pauseVisible = false
    @Published private(set) var huddle: HuddleState?
    @Published var huddleInput = ""
    @Published private(set) var statusRows: [StatusRow]?
    @Published private(set) var statusExplanation = ""
    @Published private(set) var returnVote: ReturnVoteState?
    @Published private(set) var savedRoom: String?
    @Published private(set) var hasSavedGame = false
    @Published private(set) var hasPracticeSaved = false
    @Published private(set) var gameView: ArenaView?
    @Published private(set) var sceneLoading = false
    /// Android `readyOverlay` (5925fa6): the Ready screen over a game that has just opened.
    @Published private(set) var readyOverlay: ReadyOverlay?
    @Published private(set) var rankPoints = 0
    @Published private(set) var journeyStep = 0
    @Published private(set) var journeyOutcome: JourneyOutcome?
    @Published private(set) var lessonTopic = ""
    @Published private(set) var lessonOutcome: LessonOutcome?
    @Published private(set) var sections: [String: Bool] = [:]
    /// The SPUD dialogs (Android `GameDialogBuilder`), the newest last.
    @Published private(set) var dialogs: [SpudDialogRequest] = []
    @Published private(set) var dialogInput = ""
    @Published private(set) var gateVisible = false
    @Published var gateInput = ""
    @Published private(set) var gateQuestion = ""
    @Published private(set) var gateError = false
    @Published var shareSheet: ShareText?
    /// Android `speechReady` (and `view.speechAvailable`): a voice exists for the app language.
    @Published private(set) var speechReady: Bool
    /// Changes when the lag diagnosis starts or stops, so Settings & feedback redraws its button.
    @Published private(set) var lagTick = 0
    @Published var receptionZoomOwn: Bool {
        didSet { defaults.set(receptionZoomOwn, forKey: Keys.receptionZoomOwn) }
    }
    @Published var receptionZoomOthers: Bool {
        didSet { defaults.set(receptionZoomOthers, forKey: Keys.receptionZoomOthers) }
    }
    @Published var gameSounds: Bool {
        didSet { defaults.set(gameSounds, forKey: Keys.gameSounds) }
    }

    let art: ArtStore
    let audio: GameAudio
    // iOS payment model (CLAUDE.md): the full-game purchase and its free tier (Amudu/Store/).
    let spud: SpudStore
    private let stopCalls: HebrewStopCalls
    private(set) var online: OnlineRoom?
    private(set) var league: FamilyLeague?
    private let defaults: UserDefaults
    private var localId = "p0"
    private var huddleTimer: Timer?
    private var dialogTimer: Timer?
    private var toastToken = 0
    private var isForeground = true
    private var gateAnswer = 0
    private var gatePrevious = -1
    private var gateAction: (@MainActor () -> Void)?
    /// Android `activeLeagueRound` / `localLeagueId`.
    private var activeLeagueRound = false
    private var localLeagueId = ""
    /// Android `dismissedHuddle`: the huddle the player closed is not reopened.
    private var dismissedHuddle = -1
    private var pauseDialogID: UUID?
    private var lobbyWaitDialogID: UUID?
    private var nicknameWordsID: UUID?

    var hebrew: Bool { return AppText.language == "he" }

    init() {
        art = ArtStore()
        audio = GameAudio()
        stopCalls = HebrewStopCalls()
        // iOS payment model (CLAUDE.md): the full-game purchase.
        spud = SpudStore.make()
        let d = UserDefaults.standard
        defaults = d
        // Android `FamilyButtonAlignment.useFullRaisedFace(true)`: SPUD centres button lettering on the whole raised face.
        FamilyKit.Lettering.fullRaisedFace = true
        // Bug report 2026-11-22 (1.1, 2.1, 9.3, 10.1, 13): the letters sat low in every button. They are centred on
        // the bright face itself, without the extra 3-point drop.
        FamilyKit.Lettering.opticalOffset = 0
        // Android 3ef1ec6 (owner, 2026-12-18): labels centre on their letters' bodies; Latin labels between the capital
        // height and the baseline.
        FamilyKit.Lettering.latinLabels = { ["en", "es", "nl"].contains(AppText.language) }
        // Other scripts centre on the bodies of their own button words (2026-12-19: Hebrew and Arabic labels sat 2 to
        // 3 points low).
        FamilyKit.Lettering.bodySample = { AppModel.letteringSamples[AppText.language] }
        let storedAvatar = d.string(forKey: Keys.avatar) ?? "miniko"
        avatar = AmuduCharacters.exists(storedAvatar) ? storedAvatar : "miniko"
        playerName = d.string(forKey: Keys.name) ?? ""
        scene = ArenaScene(rawValue: d.string(forKey: Keys.scene) ?? "PARK") ?? .park
        ball = BallKind(rawValue: d.string(forKey: Keys.ball) ?? "FOAM") ?? .foam
        // Android (2026-11): the honor rule is no longer offered; every game freezes in place.
        freeze = .freeze
        let storedCount = (d.object(forKey: Keys.count) as? Int) ?? 6
        count = min(max(storedCount, 2), 10)
        let storedTurns = (d.object(forKey: Keys.turns) as? Int) ?? 0
        turns = [0, 10, 20, 35, 50].contains(storedTurns) ? storedTurns : 0
        daylight = Daylight(rawValue: d.string(forKey: Keys.daylight) ?? "NOON") ?? .noon
        throwMode = ThrowMode(rawValue: d.string(forKey: Keys.throwMode) ?? "EASY") ?? .easy
        wind = Wind(rawValue: d.string(forKey: Keys.wind) ?? "SLOW") ?? .slow
        allowGroundHit = (d.object(forKey: Keys.allowGroundHit) as? Bool) ?? false
        autoCatch = (d.object(forKey: Keys.autoCatch) as? Bool) ?? false
        // Android (2026-11): no house player is preselected.
        house = AppModel.validHouse(d.stringArray(forKey: Keys.house) ?? [])
        // Android: earlier players keep the nickname game; a first English launch starts with SPUD letters.
        let firstRules = d.object(forKey: Keys.scene) != nil ? "NICKNAMES" : (AppText.language == "en" ? "SPUD" : "NICKNAMES")
        rules = RuleSet(rawValue: d.string(forKey: Keys.ruleSet) ?? firstRules) ?? .nicknames
        savedRoom = d.string(forKey: Keys.room)
        hasSavedGame = d.string(forKey: Keys.saved) != nil
        hasPracticeSaved = d.string(forKey: Keys.practiceSaved) != nil
        rankPoints = d.integer(forKey: Keys.colourPoints)
        receptionZoomOwn = (d.object(forKey: Keys.receptionZoomOwn) as? Bool) ?? true
        receptionZoomOthers = (d.object(forKey: Keys.receptionZoomOthers) as? Bool) ?? true
        gameSounds = (d.object(forKey: Keys.gameSounds) as? Bool) ?? true
        // Android `onInit`: speech is ready once a voice for the app language is found, off the main thread. Looked up
        // here, on a freshly installed device the first frame waited minutes for the speech service (2026-12-19: a
        // white first launch; XCTest waited 270 s to attach on main, then "The test runner hung before establishing
        // connection" twice).
        speechReady = false
        loadRulePreferences(rules)
        // Android `FamilyMessages.get(this).setLanguage(AppText.language)`.
        FamilyMessages.shared.languageOverride = AppText.language
        // iOS payment model (CLAUDE.md): the pages follow the purchase; the App Store is asked at launch.
        spud.relayChanges(to: objectWillChange)
        // Not while the app only hosts the unit tests: on a simulator without an App Store account the launch-time
        // StoreKit calls keep XCTest from attaching ("The test runner hung before establishing connection").
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
            let store = spud
            Task { await store.start() }
        }
        let language = AppText.speechLanguage
        Task { [weak self] in
            let ready = await GameAudio.lookUpVoice(language)
            guard let self else { return }
            self.speechReady = ready
            // Android `onInit`: a game already on screen offers its phrases from now on.
            self.gameView?.speechAvailable = ready
        }
    }

    /// Button words in each language not written in Latin letters ("How to play", "Finish game", "Settings", and in
    /// Hebrew "Return to game"), whose letter bodies centre the labels (`FamilyKit.Lettering.bodySample`).
    static let letteringSamples: [String: String] = [
        "he": "איך משחקים סיום המשחק חזרה למשחק הגדרות",
        "ar": "طريقة اللعب إنهاء اللعبة الإعدادات",
        "hi": "कैसे खेलें खेल समाप्त करें सेटिंग्स",
    ]

    private static func validHouse(_ ids: [String]) -> [String] {
        var out: [String] = []
        for id in ids where AmuduCharacters.exists(id) && !out.contains(id) { out.append(id) }
        return out
    }

    func tr(_ en: String, _ he: String) -> String {
        return GameText.t(en, he, hebrew: hebrew)
    }

    /// Android `learn(key)`: the lesson copy, with the light lesson's own title and body from `EnvironmentCopy`.
    func learn(_ key: String) -> String {
        switch key {
        case "title_light": return EnvironmentCopy.get("light_title")
        case "body_light": return EnvironmentCopy.get("light_body")
        default: return LearningCopy.get(key)
        }
    }

    /// Android `Toast.LENGTH_LONG`.
    func status(_ s: String) {
        toastToken += 1
        let token = toastToken
        toast = s
        _ = afterDelay(3.5) { [weak self] in
            guard let self, self.toastToken == token else { return }
            self.toast = nil
        }
    }

    /// Android `sound(kind)`: effects follow the Game sounds switch.
    func sound(_ kind: String) {
        if gameSounds { audio.play(kind) }
    }

    /// Android `speak(s, english, queued)`: nothing is spoken without a voice for the app language.
    private func speak(_ s: String, english: Bool = false, queued: Bool = false) {
        guard speechReady else { return }
        // Android 3ef1ec6: a recorded name (Minik, Mia) is played, and a nickname after it is said right after the
        // recording.
        if !english && hebrew, let (name, rest) = SpokenNames.split(s) {
            audio.stopSpeech()
            stopCalls.playName(name)
            if !rest.isEmpty {
                _ = afterDelay(Double(SpokenNames.recorded[name] ?? 0) / 1000) { [weak self] in
                    guard let self, self.speechReady else { return }
                    self.audio.speak(rest, english: false, queued: false)
                }
            }
            return
        }
        audio.speak(s, english: english, queued: queued)
    }

    // MARK: Dialogs (Android `GameDialogBuilder` + `SpudDialogStyle`)

    @discardableResult
    func showDialog(_ request: SpudDialogRequest, input: String = "") -> UUID {
        if request.field != nil { dialogInput = input }
        dialogs.append(request)
        return request.id
    }

    func dismissDialog(_ id: UUID?) {
        guard let id else { return }
        dialogs.removeAll { $0.id == id }
    }

    /// The × or a tap outside: the dialog closes and its cancel path runs.
    func closeDialog(_ id: UUID, cancel: Bool) {
        guard let request = dialogs.first(where: { $0.id == id }) else { return }
        dialogs.removeAll { $0.id == id }
        if cancel { request.onClose?() }
    }

    func runDialogAction(_ id: UUID, _ action: SpudDialogAction) {
        guard dialogs.contains(where: { $0.id == id }) else { return }
        dialogs.removeAll { $0.id == id }
        action.run()
    }

    func chooseDialogItem(_ id: UUID, _ index: Int) {
        guard let request = dialogs.first(where: { $0.id == id }) else { return }
        dialogs.removeAll { $0.id == id }
        request.onItem?(index)
    }

    func setDialogInput(_ value: String, limit: Int?) {
        if let limit, value.utf16.count > limit {
            dialogInput = String(decoding: Array(value.utf16.prefix(limit)), as: UTF16.self)
        } else {
            dialogInput = value
        }
    }

    // MARK: Home

    func home() {
        league?.hide()
        setupPurpose = 0
        dismissDialog(lobbyWaitDialogID)
        lobbyWaitDialogID = nil
        saveLocal()
        gameView?.stop()
        stopCalls.stop()
        gameView = nil
        online?.close()
        online = nil
        pauseVisible = false
        pauseDialogID = nil
        sceneLoading = false
        readyOverlay = nil
        hideHuddle()
        dismissRulesDialog()
        dialogs.removeAll()
        savedRoom = defaults.string(forKey: Keys.room)
        hasSavedGame = defaults.string(forKey: Keys.saved) != nil
        hasPracticeSaved = defaults.string(forKey: Keys.practiceSaved) != nil
        rankPoints = defaults.integer(forKey: Keys.colourPoints)
        screen = .home
    }

    /// Android `FamilyMenu.section`: a home section remembers whether it is open (the first two start open).
    func sectionOpen(_ title: String, _ expanded: Bool) -> Bool {
        if let known = sections[title] { return known }
        return (defaults.object(forKey: Keys.menuSection + title) as? Bool) ?? expanded
    }

    func toggleSection(_ title: String, _ expanded: Bool) {
        let open = !sectionOpen(title, expanded)
        sections[title] = open
        defaults.set(open, forKey: Keys.menuSection + title)
    }

    /// Android: the EditText keeps at most 22 characters and every change is saved.
    func updateName(_ value: String) {
        var text = value
        if text.utf16.count > 22 { text = String(decoding: Array(text.utf16.prefix(22)), as: UTF16.self) }
        playerName = text
        defaults.set(text, forKey: Keys.name)
    }

    func shiftAvatar(_ d: Int) {
        let ids = AmuduCharacters.ids
        let index = ids.firstIndex(of: avatar) ?? -1
        avatar = ids[Kotlin.floorMod(index + d, ids.count)]
        defaults.set(avatar, forKey: Keys.avatar)
    }

    private func validName() -> Bool {
        if Words.validName(playerName) { return true }
        status(tr("Enter a name with letters, spaces or numbers (up to 22 characters).", "כתבו שם באותיות, רווחים או מספרים (עד 22 תווים)."))
        return false
    }

    /// Android `setup()`: the player's own avatar is never a house player, and the room keeps a place for each chosen
    /// house player and the player.
    func openSetup() {
        house.removeAll { $0 == playAvatar }
        count = max(count, min(house.count + 1, 10))
        league?.hide()
        environmentOpen = false
        advancedOpen = false
        screen = .setup
    }

    func openHelp() {
        screen = .help
    }

    func openRank() {
        rankPoints = defaults.integer(forKey: Keys.colourPoints)
        screen = .rank
    }

    /// Android `parentGate { supportPage() }`.
    func openSettings() {
        parentGate { [weak self] in self?.screen = .support }
    }

    func requestJoin() {
        if validName() { joinDialog() }
    }

    /// Android `joinDialog(initialCode, error)`: the room code dialog, reopened with the code and the reason when
    /// joining failed.
    func joinDialog(_ initialCode: String = "", _ error: String? = nil) {
        let field = SpudDialogField(placeholder: tr("Six-character code", "קוד בן שישה תווים"), keyboard: .asciiCapable,
                                    capitalization: .characters)
        let request = SpudDialogStyle.make(title: tr("Join a private room", "הצטרפות לחדר פרטי"), message: error, field: field,
                                           positive: (tr("Join", "הצטרפות"), { [weak self] in self?.join() }),
                                           negative: (tr("Cancel", "ביטול"), {}))
        showDialog(request, input: initialCode)
    }

    func returnToRoom(_ code: String) {
        if validName() { openRoom(code) }
    }

    private func join() {
        let code = Kotlin.trim(dialogInput).uppercased()
        let upper: ClosedRange<Unicode.Scalar> = "A"..."Z"
        let digits: ClosedRange<Unicode.Scalar> = "2"..."9"
        let valid = code.unicodeScalars.count == 6 && code.unicodeScalars.allSatisfy { upper.contains($0) || digits.contains($0) }
        if valid {
            openRoom(code)
        } else {
            status(tr("Enter the six-character room code.", "הזינו קוד חדר בן שישה תווים."))
        }
    }

    /// Android `resumeSavedMatch()`: the saved match continues as the same player, and a saved league round still
    /// records its result in that league.
    func continueSaved() {
        localLeagueId = defaults.string(forKey: Keys.savedLeague) ?? ""
        activeLeagueRound = !Kotlin.isBlank(localLeagueId)
        restore(Keys.saved, uid: defaults.string(forKey: Keys.savedOwn) ?? "p0")
    }

    func continuePractice() {
        activeLeagueRound = false
        localLeagueId = ""
        restore(Keys.practiceSaved, uid: "p0")
    }

    private func restore(_ key: String, uid: String) {
        guard let json = defaults.string(forKey: key),
              let data = json.data(using: .utf8),
              let wrapper = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let engine = try? AmuduCodec.create(AmuduCodec.node(wrapper["checkpoint"]), order: wrapper["order"] as? [String]) else {
            status(tr("Saved game could not be restored.", "לא ניתן לשחזר את המשחק."))
            return
        }
        present(engine, uid: uid, network: nil)
    }

    /// Android "More Minik apps & games": the family card, its links behind the grown-up gate.
    func moreApps() {
        FamilyMessages.shared.showMoreApps(gate: { [weak self] action in self?.parentGate(action) })
    }

    // MARK: Grown-up gate (Android `FamilyAdultGate.open` with `SpudDialogStyle.apply(adult = true)`)

    func parentGate(_ action: @escaping @MainActor () -> Void) {
        // Android `FamilyAdultGate.nextQuestion`: x in 4...9, y in 3...8, never the previous product twice in a row.
        var a = 0
        var b = 0
        repeat {
            a = 4 + Int.random(in: 0..<6)
            b = 3 + Int.random(in: 0..<6)
        } while a * b == gatePrevious
        gatePrevious = a * b
        gateAnswer = a * b
        gateQuestion = "\u{2066}\(a) × \(b) = ?\u{2069}"
        gateInput = ""
        gateError = false
        gateAction = action
        gateVisible = true
    }

    /// Android: a wrong answer keeps the gate open with "Try again." on the field.
    func confirmGate() {
        if FamilyMessages.answer(gateInput) == gateAnswer {
            let action = gateAction
            gateAction = nil
            gateVisible = false
            action?()
        } else {
            gateError = true
        }
    }

    func cancelGate() {
        gateAction = nil
        gateVisible = false
    }

    // MARK: Settings & feedback (Android `supportPage`)

    func rateApp() {
        // Android opens the store listing; iOS asks the App Store for its own rating prompt.
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) else { return }
        AppStore.requestReview(in: scene)
    }

    func openShare() {
        let field = SpudDialogField(placeholder: "", minLines: 3)
        let request = SpudDialogStyle.make(title: tr("Your message", "ההודעה שלכם"), field: field,
                                           positive: (tr("Choose an app", "בחירת אפליקציה"), { [weak self] in
                                               guard let self else { return }
                                               self.shareSheet = ShareText(text: self.dialogInput)
                                           }),
                                           negative: (tr("Cancel", "ביטול"), {}))
        showDialog(request, input: tr("Come play with me! ", "בואו לשחק איתי! ") + AppModel.storeLink)
    }

    func openFeedback() {
        let field = SpudDialogField(placeholder: tr("What should we improve?", "מה כדאי לשפר?"), minLines: 4)
        let request = SpudDialogStyle.make(title: tr("Your feedback", "המשוב שלכם"), field: field,
                                           positive: (tr("Choose an app", "בחירת אפליקציה"), { [weak self] in self?.sendFeedback() }),
                                           negative: (tr("Cancel", "ביטול"), {}))
        showDialog(request)
    }

    private func sendFeedback() {
        let text = dialogInput
        if Kotlin.isBlank(text) { return }
        var mail = URLComponents()
        mail.scheme = "mailto"
        mail.path = "appsbybros.dev@gmail.com"
        mail.queryItems = [URLQueryItem(name: "subject", value: "Game feedback"),
                           URLQueryItem(name: "body", value: text + "\n\n" + AppModel.storeLink)]
        guard let url = mail.url else { return }
        openExternal(url)
    }

    func openExternal(_ url: URL) {
        UIApplication.shared.open(url) { [weak self] opened in
            MainActor.assumeIsolated {
                guard let self, !opened else { return }
                self.status(self.tr("No app is available to open this link.", "אין אפליקציה זמינה לפתיחת הקישור."))
            }
        }
    }

    /// Android "Diagnose online lag" / "Stop lag diagnosis · id": a ten-minute opt-in, confirmed in a dialog.
    var lagButtonTitle: String {
        _ = lagTick
        return LagDiagnostics.active ? tr("Stop lag diagnosis", "עצירת בדיקת השהיות") + " · " + LagDiagnostics.id
            : tr("Diagnose online lag", "בדיקת השהיות ברשת")
    }

    func lagDiagnosis() {
        if LagDiagnostics.active {
            LagDiagnostics.stop()
            lagTick += 1
            return
        }
        let request = SpudDialogStyle.make(
            title: tr("Temporary lag diagnosis", "בדיקת השהיות זמנית"),
            message: tr("For 10 minutes, send aggregate frame and connection timings, app version, phone model and language to our Firebase support log. No names, camera images, audio or gameplay recordings are collected. Join an online game after starting. You can stop at any time. Reports are removed during support cleanup; stopping ends collection.",
                        "במשך 10 דקות נשלח ליומן התמיכה ב-Firebase נתוני תזמון מצטברים של התצוגה והחיבור, גרסת אפליקציה, דגם טלפון ושפה. לא נאספים שמות, תמונות מצלמה, קול או הקלטות משחק. אחרי ההפעלה הצטרפו למשחק מקוון. אפשר לעצור בכל עת. הדוחות מוסרים בניקוי התמיכה; עצירה מסיימת את האיסוף."),
            positive: (tr("Start 10-minute diagnosis", "התחלת בדיקה ל-10 דקות"), { [weak self] in
                LagDiagnostics.start()
                self?.lagTick += 1
            }),
            negative: (tr("Cancel", "ביטול"), {}))
        showDialog(request)
    }

    // MARK: Privacy policy (Android `privacyPage()`)

    /// Android `assets/privacy/<language>.html`. The iOS bundle carries the page as `privacy-<language>.html` only
    /// once the owner supplies the iOS wording (Android's describes Google Play, its ads and Android storage); until then
    /// the home menu offers no Privacy policy button.
    static func privacyPolicy() -> String? {
        let code = AppText.supported.contains(AppText.language) ? AppText.language : "en"
        guard let url = Bundle.main.url(forResource: "privacy-" + code, withExtension: "html"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        return text
    }

    var hasPrivacyPolicy: Bool { return AppModel.privacyPolicy() != nil }

    func openPrivacy() {
        screen = .privacy
    }

    /// Android: a link in the policy opens outside the app only after the grown-up gate.
    func openPolicyLink(_ url: URL) {
        parentGate { [weak self] in self?.openExternal(url) }
    }

    // MARK: Colour ranks

    /// Android `recordRank`: every match pays its rank points once (receipts per match and player), practice never.
    private func recordRank(_ e: AmuduEngine, _ uid: String) {
        if e.practice != nil { return }
        guard let a = e.actor(uid) else { return }
        var receipts = jsonObject(defaults.string(forKey: Keys.rankReceipts))
        let key = e.id + ":" + uid
        let won = e.result?.winners.contains(uid) == true && e.turn > 1
        let earned = a.rankEarned + (won ? 15 : 0)
        let old = AmuduCodec.number(receipts[key]).map { Kotlin.toInt($0) } ?? 0
        if earned > old {
            receipts[key] = earned
            let total = defaults.integer(forKey: Keys.colourPoints) + earned - old
            defaults.set(total, forKey: Keys.colourPoints)
            if let text = jsonText(receipts) { defaults.set(text, forKey: Keys.rankReceipts) }
            rankPoints = total
        }
    }

    private func jsonObject(_ text: String?) -> [String: Any] {
        guard let text, let data = text.data(using: .utf8) else { return [:] }
        return ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
    }

    private func jsonText(_ value: Any) -> String? {
        guard JSONSerialization.isValidJSONObject(value), let data = try? JSONSerialization.data(withJSONObject: value) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    // MARK: Daily skill journey and lessons

    /// Android `LocalDate.now().toString()`.
    static func today() -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    /// Android `journeyProgress()`: a progress saved before the 40-challenge catalogue (`catalogue` < 2) is migrated
    /// once — the original mastery and points are kept, new challenges are not given away — and saved again.
    func journeyProgress() -> SpudProgress {
        var j = jsonObject(defaults.string(forKey: Keys.skillJourney))
        let completed = max(AmuduCodec.number(j["completed"]).map { Kotlin.toInt($0) } ?? 0, 0)
        let points = AmuduCodec.number(j["points"]).map { Kotlin.toInt($0) } ?? 0
        let bonusDay = (j["bonusDay"] as? String) ?? ""
        let receipts = AmuduCodec.items(j["receipts"]).map { AmuduCodec.text($0) }
        let catalogue = AmuduCodec.number(j["catalogue"]).map { Kotlin.toInt($0) } ?? 1
        if catalogue < 2 {
            let migrated = SpudProgress.migrate(completed: completed, points: points, bonusDay: bonusDay, receipts: receipts)
            j["catalogue"] = 2
            j["completed"] = migrated.completed
            j["mastered"] = Array(migrated.mastered)
            if let text = jsonText(j) { defaults.set(text, forKey: Keys.skillJourney) }
            return migrated
        }
        let mastered = Set(AmuduCodec.items(j["mastered"]).map { AmuduCodec.text($0) })
        return SpudProgress(completed: completed, points: points, bonusDay: bonusDay, receipts: receipts, mastered: mastered)
    }

    /// Android `journeyPage(step = progress.completed)`: only the current challenge or a completed one can be opened.
    func openJourney(_ step: Int? = nil) {
        gameView?.stop()
        let p = journeyProgress()
        let wanted = step ?? p.completed
        journeyStep = (wanted >= 0 && (wanted == p.completed || p.done(wanted))) ? wanted : p.completed
        hasPracticeSaved = defaults.string(forKey: Keys.practiceSaved) != nil
        screen = .journey
    }

    /// Android `lessonHub()`.
    func openLessonHub() {
        screen = .lessonHub
    }

    /// Android `lessonPage(topic)`.
    func openLesson(_ topic: String) {
        lessonTopic = topic
        screen = .lesson
    }

    /// Android `conditionText(c)`: light (☀, ☀↓ or ☾), wind (≋ or ≋≋) and Andromeda, joined with " · ".
    func conditionText(_ c: PracticeConditions) -> String {
        let windText: String
        switch c.wind {
        case .none: windText = ""
        case .slow: windText = "≋ " + tr(c.wind.en, c.wind.he)
        case .fast: windText = "≋≋ " + tr(c.wind.en, c.wind.he)
        }
        let sign: String
        switch c.daylight {
        case .evening: sign = "☀↓ "
        case .night: sign = "☾ "
        default: sign = "☀ "
        }
        let light = sign + tr(c.daylight.en, c.daylight.he)
        // Bug report 2026-11-22 (11): Andromeda first, with what it changes ("Andromeda · low gravity · light wind").
        if c.scene == .andromeda { return LearningCopy.get("conditions_space") }
        return [light, windText].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    /// Android `getString("journeyControl", "EASY")`.
    var journeyControl: ThrowMode {
        return ThrowMode.allCases.first { $0.rawValue == (defaults.string(forKey: Keys.journeyControl) ?? "EASY") } ?? .easy
    }

    func setJourneyControl(_ mode: ThrowMode) {
        defaults.set(mode.rawValue, forKey: Keys.journeyControl)
    }

    /// Android `getString("journeyBall", "AUTO")`.
    var journeyBall: String {
        return defaults.string(forKey: Keys.journeyBall) ?? "AUTO"
    }

    func setJourneyBall(_ name: String) {
        defaults.set(name, forKey: Keys.journeyBall)
    }

    /// Android `startJourney(step)`: the saved control and ball, and the challenge's own conditions.
    func startJourney(_ step: Int) {
        launchPractice(step, journeyControl, PracticeCurriculum.ball(step, journeyBall), PracticeCurriculum.conditions(step), "", false)
    }

    /// Android `launchPractice(step, mode, ball, conditions, topic, ground)`: the player with the challenge's partners or
    /// throwers on a 16 m court (`PracticeCurriculum.config`).
    func launchPractice(_ step: Int, _ mode: ThrowMode, _ ball: BallKind, _ conditions: PracticeConditions, _ topic: String = "",
                        _ ground: Bool = false) {
        // iOS payment model (CLAUDE.md): challenges after the 7th, locked balls/arenas and used-up paint games.
        guard let allowed = spudPractice(step, ball, conditions, topic) else { return }
        activeLeagueRound = false
        localLeagueId = ""
        let d = SpudPractice(step, 1, topic)
        var used: Set<String> = [playAvatar]
        var members = [Member("p0", playAvatar, AmuduCharacters.get(playAvatar).name(hebrew: hebrew), bot: false, hebrew: hebrew)]
        for i in 0..<d.stage.bots {
            let bot = d.stage.bot(d.cycle, used)
            used.insert(bot.id)
            members.append(Member("p\(i + 1)", bot.id, bot.name(hebrew: hebrew), bot: true, hebrew: hebrew))
        }
        online?.close()
        online = nil
        let seed = Int64(Date().timeIntervalSince1970 * 1000)
        guard let cfg = try? PracticeCurriculum.config(step, mode, allowed.ball, allowed.conditions, members.count, topic, ground),
              let engine = try? AmuduEngine(members: members, config: cfg, seed: seed) else { return }
        present(engine, uid: "p0", network: nil)
    }

    private func journeyResult(_ e: AmuduEngine, _ r: Outcome) {
        guard let d = e.practice else { return }
        let won = r.winners.contains(localId)
        let topic = e.config.practiceLesson
        if !topic.isEmpty {
            let conditions = PracticeConditions.allCases.first {
                $0.scene == e.config.scene && $0.wind == e.config.wind && $0.daylight == e.config.daylight
            } ?? .calm
            lessonOutcome = LessonOutcome(won: won, topic: topic, step: d.step, mode: e.config.throwMode, ball: e.config.ball,
                                          conditions: conditions, ground: e.config.allowGroundHit)
            screen = .lessonResult
            return
        }
        let old = journeyProgress()
        let next = old.finish(r.id, d.step, won, AppModel.today())
        if next != old {
            let j: [String: Any] = ["catalogue": 2, "mastered": Array(next.mastered), "completed": next.completed, "points": next.points,
                                    "bonusDay": next.bonusDay, "receipts": next.receipts]
            if let text = jsonText(j) { defaults.set(text, forKey: Keys.skillJourney) }
            let total = defaults.integer(forKey: Keys.colourPoints) + next.points - old.points
            defaults.set(total, forKey: Keys.colourPoints)
            rankPoints = total
        }
        let following: Int
        if won && d.step == old.completed {
            following = next.completed
        } else if won {
            following = d.step + 1
        } else {
            following = d.step
        }
        journeyOutcome = JourneyOutcome(won: won, stage: d.stage, successes: d.successes, goal: d.goal, gained: next.points - old.points,
                                        next: following, replay: won && next == old)
        screen = .journeyResult
    }

    func repeatLesson() {
        guard let o = lessonOutcome else { return }
        launchPractice(o.step, o.mode, o.ball, o.conditions, o.topic, o.ground)
    }

    // MARK: Setup

    private func config(_ n: Int? = nil, limited: Bool = false) -> GameConfig? {
        // iOS payment model (CLAUDE.md): a game this player starts or hosts (`limited`) uses the free values without the
        // full game; the saved settings (`persist`) keep the chosen ones.
        let free = limited ? SpudAccess.clamp(SpudAccess.Choices(players: n ?? count, scene: scene, ball: ball), owner: fullGame) : nil
        return try? GameConfig(scene: free?.scene ?? scene, ball: free?.ball ?? ball, freezeRule: .freeze, participants: free?.players ?? n ?? count, turns: turns, width: 28.0,
                               depth: 18.0, daylight: daylight, throwMode: throwMode, wind: wind, rules: rules,
                               requireCall: requireCall, stepsAfterCall: stepsAfterCall, actionSeconds: actionSeconds,
                               stepLengthFraction: 0.5 / 18.0, nicknameAnswer: nicknameAnswer, allowGroundHit: allowGroundHit)
    }

    /// Android `persist()`: the shared settings plus this rule set's own configuration and house players.
    func persist() {
        defaults.set(rules.rawValue, forKey: Keys.ruleSet)
        if let cfg = config(), let text = jsonText(AmuduCodec.config(cfg)) { defaults.set(text, forKey: Keys.ruleConfig(rules)) }
        defaults.set(house, forKey: Keys.ruleHouse(rules))
        defaults.set(scene.rawValue, forKey: Keys.scene)
        defaults.set(ball.rawValue, forKey: Keys.ball)
        defaults.set(freeze.rawValue, forKey: Keys.freeze)
        defaults.set(count, forKey: Keys.count)
        defaults.set(turns, forKey: Keys.turns)
        defaults.set(house, forKey: Keys.house)
        defaults.set(daylight.rawValue, forKey: Keys.daylight)
        defaults.set(throwMode.rawValue, forKey: Keys.throwMode)
        defaults.set(allowGroundHit, forKey: Keys.allowGroundHit)
        defaults.set(autoCatch, forKey: Keys.autoCatch)
        defaults.set(wind.rawValue, forKey: Keys.wind)
    }

    /// Android `loadRulePreferences`: each rule set remembers its own rules (the call, the steps after it, how nicknames
    /// are answered); SPUD starts with a required call and four steps. `everything` (at start) also loads the rest it
    /// saved: arena, ball, players, time to act and so on. Switching the game type keeps those as they are (the owner,
    /// 2026-12-22, Android Spud 0.35).
    private func loadRulePreferences(_ value: RuleSet, everything: Bool = true) {
        let saved = jsonObject(defaults.string(forKey: Keys.ruleConfig(value)))
        var c: GameConfig?
        if !saved.isEmpty { c = try? AmuduCodec.readConfig(saved) }
        requireCall = c?.requireCall ?? (value == .spud)
        stepsAfterCall = c?.stepsAfterCall ?? (value == .spud ? 4 : 0)
        if everything { actionSeconds = c?.actionSeconds ?? 30 }
        // Nicknames are shown by default; guessing is a choice (owner, 2026-12-18, Android 3ef1ec6). Saved settings made
        // before then hold the old default, so they move to showing once; a later choice to guess is kept.
        let shownByDefault = Keys.nicknameShown(value)
        let answer = c?.nicknameAnswer ?? .automatic
        nicknameAnswer = answer == .choices && !defaults.bool(forKey: shownByDefault) ? .automatic : answer
        if !defaults.bool(forKey: shownByDefault) { defaults.set(true, forKey: shownByDefault) }
        guard everything else { return }
        if let c {
            scene = c.scene
            ball = c.ball
            freeze = c.freezeRule
            count = c.participants
            turns = c.turns
            daylight = c.daylight
            throwMode = c.throwMode
            allowGroundHit = c.allowGroundHit
            wind = c.wind
        }
        if let ids = defaults.stringArray(forKey: Keys.ruleHouse(value)) { house = AppModel.validHouse(ids) }
    }

    /// Android rule-mode choice: save the current rules, switch, load the other set's settings and rebuild the page
    /// (its groups start closed again).
    func selectRules(_ value: RuleSet) {
        persist()
        rules = value
        loadRulePreferences(value, everything: false)
        persist()
        house.removeAll { $0 == playAvatar }
        count = max(count, min(house.count + 1, 10))
        environmentOpen = false
        advancedOpen = false
    }

    /// Android "Room capacity": fewer places drop the last chosen house players.
    func setCapacity(_ n: Int) {
        count = n
        while house.count > count - 1, !house.isEmpty { house.removeLast() }
        persist()
    }

    /// Android `updateCapacity()`: "You + {0} house players · {1} places for friends".
    var capacityNote: String {
        // iOS payment model (CLAUDE.md): the places and house players a game can have (`spudPlayers`, `spudHouse`).
        let selected = spudHouse.filter { $0 != playAvatar }.count
        let free = spudPlayers - selected - 1
        return tr("You + {0} house players · {1} places for friends", "אתם + {0} שחקני בית · {1} מקומות לחברים")
            .replacingOccurrences(of: "{0}", with: String(selected)).replacingOccurrences(of: "{1}", with: String(free))
    }

    /// Android: a house player can be added only while the room has a free place; never while opening a league round.
    func houseEnabled(_ id: String) -> Bool {
        if id == playAvatar { return false }
        // iOS payment model (CLAUDE.md): without the full game, the places of a 3-player game.
        let free = spudPlayers - spudHouse.filter { $0 != playAvatar }.count - 1
        return setupPurpose != 2 && (spudHouse.contains(id) || free > 0)
    }

    func setHouse(_ id: String, _ selected: Bool) {
        // iOS payment model (CLAUDE.md): a change made without the full game starts from the house players it shows.
        if !fullGame { house = spudHouse }
        if selected {
            if house.contains(id) { return }
            if house.count >= spudPlayers - 1 { return }
            house.append(id)
        } else {
            house.removeAll { $0 == id }
        }
        persist()
    }

    /// Android "Start with house players only" (3ef1ec6; friends join through a private room): at least one house player
    /// is needed.
    func startFromSetup() {
        if house.isEmpty {
            status(tr("Choose at least one house player.", "בחרו לפחות שחקן בית אחד."))
        } else {
            countSetupGame()
            startLocal()
        }
    }

    /// Android `SetupHint` (3ef1ec6): the setup page's pointers show in a player's first `SetupHint.GAMES` games.
    var setupHintsShown: Bool {
        return defaults.integer(forKey: Keys.setupHintGames) < SetupHint.GAMES
    }

    /// Android `countSetupGame()`: one more game started from the setup page; the pointers stop after `SetupHint.GAMES`.
    private func countSetupGame() {
        defaults.set(defaults.integer(forKey: Keys.setupHintGames) + 1, forKey: Keys.setupHintGames)
    }

    /// Android `startLocal()`: the player and exactly the chosen house players.
    func startLocal() {
        persist()
        activeLeagueRound = false
        localLeagueId = ""
        var roster = [Member("p0", playAvatar, AmuduCharacters.get(playAvatar).name(hebrew: hebrew), bot: false, hebrew: hebrew,
                             autoCatch: autoCatch)]
        // iOS payment model (CLAUDE.md): without the full game, at most 3 players, the free arena and balls.
        let team = spudHouse
        let chosen = Array(AmuduCharacters.availableBots(humans: [roster[0]], requested: team, fillTo: 0).prefix(team.count))
        for (i, id) in chosen.enumerated() {
            roster.append(Member("house\(i)", id, AmuduCharacters.get(id).name(hebrew: hebrew), bot: true, hebrew: hebrew))
        }
        online?.close()
        online = nil
        let seed = Int64(Date().timeIntervalSince1970 * 1000)
        guard let cfg = config(roster.count, limited: true), let engine = try? AmuduEngine(members: roster, config: cfg, seed: seed) else { return }
        // iOS payment model (CLAUDE.md): a paint-balloon game uses a free one.
        guard spudMayStart(cfg.ball) else { return }
        present(engine, uid: "p0", network: nil)
    }

    func openPrivateRoom() {
        if !validName() { return }
        // iOS payment model (CLAUDE.md): a host without the full game has at most 3 places; a paint room uses a free game.
        if !fullGame {
            if spudHouse.count >= spudPlayers - 1 {
                status(StoreText.get(.roomFull))
            } else if spudMayStart(spudBall) {
                countSetupGame()
                openRoom(nil)
            }
            return
        }
        if house.count >= count - 1 {
            status(tr("Leave at least one place for a friend: remove a house player or increase room capacity (maximum 10).",
                      "השאירו לפחות מקום אחד לחבר: הסירו שחקן בית או הגדילו את מספר המקומות (עד 10)."))
        } else {
            countSetupGame()
            openRoom(nil)
        }
    }

    /// Android setup's league action: "Create a family league" (purpose 1) or "Open league round" (purpose 2).
    func setupLeagueAction() {
        if !validName() { return }
        persist()
        // iOS payment model (CLAUDE.md): a league host without the full game opens 3-player rounds with the free choices;
        // a round with the paint balloon uses a free paint game.
        guard let cfg = config(10, limited: true) else { return }
        if setupPurpose == 1 {
            league?.create(cfg, spudHouse, leagueIdentity())
        } else {
            guard spudMayStart(cfg.ball) else { return }
            league?.start(cfg)
        }
    }

    // MARK: Game

    func present(_ e: AmuduEngine, uid: String, network: OnlineRoom?) {
        dismissDialog(lobbyWaitDialogID)
        lobbyWaitDialogID = nil
        ScreenOrientation.apply(ScreenOrientation.battle(defaults.string(forKey: Keys.battleOrientation)))
        gameView?.stop()
        dismissedHuddle = -1
        localId = uid
        e.paused = false
        dismissDialog(pauseDialogID)
        pauseDialogID = nil
        pauseVisible = false
        hideHuddle()
        dismissRulesDialog()
        let view = ArenaView(engine: e, ownId: uid, art: art, hebrew: hebrew)
        view.rankPoints = defaults.integer(forKey: Keys.colourPoints)
        view.receptionZoomEnabled = receptionZoomOwn
        view.followHumanZoomEnabled = receptionZoomOthers
        view.onRotate = { [weak self, weak view] in
            guard let self, let view else { return }
            let next = view.bounds.width > view.bounds.height ? "portrait" : "landscape"
            self.defaults.set(next, forKey: Keys.battleOrientation)
            ScreenOrientation.apply(ScreenOrientation.battle(next))
        }
        view.onBack = { [weak self] in self?.back() }
        view.onResult = { [weak self] r in self?.result(r) }
        view.onHuddle = { [weak self] in self?.showHuddle() }
        view.onReturnVote = { [weak self] in self?.showReturnVote() }
        view.onStatus = { [weak self] in self?.showScores() }
        view.onEvent = { [weak self] ev in self?.event(ev) }
        view.onChoose = { [weak self, weak view] a in
            guard let self, let view else { return }
            self.choosePlayer(a, view, uid)
        }
        view.onRoster = { [weak self, weak view] in
            guard let self, let view else { return }
            let candidates = view.engine.activeActors.filter { $0.member.id != uid }
            let request = SpudDialogStyle.make(title: self.tr("Choose a player", "בחירת שחקן"),
                                               items: candidates.map { $0.fullName(hebrew: self.hebrew) },
                                               onItem: { [weak view] i in
                                                   guard let view, i < candidates.count else { return }
                                                   view.onChoose?(candidates[i])
                                               },
                                               negative: (self.tr("Back", "חזרה"), {}))
            self.showDialog(request)
        }
        view.speechAvailable = speechReady
        // Android 0.37: the phrases are always offered (the owner, 2026-12-23: "we didn't see the sentences"); they show
        // in a bubble over the player, and are also said when a voice is there.
        view.onSay = { [weak self, weak view] in
            guard let self else { return }
            let request = SpudDialogStyle.make(title: self.tr("Say something", "אומרים משהו"), items: self.sayPhrases,
                                               onItem: { [weak view] i in view?.command(.say(index: i)) })
            self.showDialog(request)
        }
        gameView = view
        network?.attach(view)
        screen = .game
        // Android `FamilyLandscapeHint.show` (matches only since 2026-11): a passing reminder when a game opens in
        // portrait; it never covers the HUD for long or moves it.
        if e.practice == nil {
            _ = afterDelay(0.9) { [weak self, weak view] in
                guard let self, let view, self.gameView === view, self.screen == .game, view.window != nil,
                      view.bounds.height > view.bounds.width else { return }
                self.status(FamilyMessages.text("For a wider view, play in landscape.", "לתצוגה רחבה יותר, שחקו במצב אופקי."))
            }
        }
        // Android (5925fa6) the Ready screen: the game may still be loading or turning, so nothing moves until the player
        // taps Ready (online: until every player has, see ReadyGate). Practice has its own loading; QA and App Store
        // pictures skip it unless the scene asks for it.
        readyOverlay = nil
        if e.practice == nil, let me = e.actor(uid)?.member, !me.bot, !SpudScreenshot.skipsReady,
           network?.readyGateOpen() ?? true {
            if network == nil { e.readyHold = true }
            let overlay = ReadyOverlay(online: network != nil, ownCharacter: me.character)
            readyOverlay = overlay
            view.readyWaiting = true
            view.onFirstFrame = { [weak self, weak view, weak overlay] in
                guard let self, let view, self.gameView === view else { return }
                overlay?.sceneLoaded()
            }
            if let network {
                network.attachReady(overlay)
            } else {
                overlay.onReady = { [weak self, weak e] in
                    e?.readyHold = false
                    self?.readyDone()
                }
            }
        }
        if e.practice != nil {
            // Android shows a spinner until the world's first frame, then starts the practice.
            sceneLoading = true
            view.onFirstFrame = { [weak self, weak view] in
                guard let self, let view, self.gameView === view else { return }
                self.sceneLoading = false
                view.sceneReady = true
                if self.isForeground && !self.pauseVisible { view.start() }
            }
        } else {
            sceneLoading = false
            view.start()
        }
    }

    /// Android `readyDone()` (5925fa6): everyone is ready (or the host started without the rest): the Ready screen fades
    /// and the game runs.
    func readyDone() {
        guard let overlay = readyOverlay else {
            gameView?.readyWaiting = false
            return
        }
        overlay.close()
        gameView?.readyWaiting = false
        _ = afterDelay(0.24) { [weak self, weak overlay] in
            guard let self, let overlay, self.readyOverlay === overlay else { return }
            self.readyOverlay = nil
        }
    }

    /// Android `leftOutOfGame(code)` (5925fa6): the host started the game without this player.
    func leftOutOfGame(_ code: String) {
        forgetRoom(code)
        online?.close()
        online = nil
        readyOverlay = nil
        gameView?.stop()
        gameView = nil
        home()
        status(tr("The host started without you. Join the next game when you are ready.", "המארח התחיל בלעדיכם. אפשר להצטרף למשחק הבא כשתהיו מוכנים."))
    }

    /// Android `view.onChoose`: SPUD and players without a nickname are called directly; otherwise the room's
    /// nickname answer applies — automatic (the right nickname, shown), a choice among the nicknames in play, or typed.
    private func choosePlayer(_ a: GameActor, _ view: ArenaView, _ uid: String) {
        let e = view.engine
        if e.config.rules == .spud || a.suffixes.isEmpty {
            view.command(.select(target: a.member.id))
            return
        }
        switch e.config.nicknameAnswer {
        case .automatic:
            let name = a.fullName(hebrew: hebrew)
            view.command(.select(target: a.member.id, typedName: name))
            status(name)
        case .choices:
            var names: [String] = []
            for other in e.activeActors where other.member.id != uid {
                let name = other.fullName(hebrew: hebrew)
                if !names.contains(name) { names.append(name) }
            }
            names = Kotlin.stableSorted(names) { Kotlin.less($0, $1) }
            let target = a.member.id
            // Android 3ef1ec6: "Guess the nickname!" with the time left above the list.
            let request = SpudDialogStyle.make(title: tr("Guess the nickname!", "נחשו את הכינוי!"), items: names,
                                               onItem: { [weak view] i in
                                                   guard let view, i < names.count else { return }
                                                   view.command(.select(target: target, typedName: names[i]))
                                               }, bodyFirst: true)
            guessCountdown(showDialog(request), e)
        case .typed:
            let target = a.member.id
            let field = SpudDialogField(placeholder: tr("Type the nickname", "כתבו את הכינוי"), capitalization: .never)
            let request = SpudDialogStyle.make(title: tr("Guess the nickname!", "נחשו את הכינוי!"),
                                               message: tr("An incorrect nickname adds one penalty.", "כינוי שגוי מוסיף נקודת חובה אחת."),
                                               field: field,
                                               positive: (tr("Call", "קריאה"), { [weak self, weak view] in
                                                   guard let self, let view else { return }
                                                   view.command(.select(target: target, typedName: self.dialogInput))
                                               }))
            guessCountdown(showDialog(request), e)
        }
    }

    /// Android `guessCountdown` (3ef1ec6): the time left to guess, while the thrower has a timer (owner, 2026-12-18); the
    /// dialog closes when the turn moves on.
    private func guessCountdown(_ id: UUID, _ e: AmuduEngine) {
        guessTick(id, e, thrower: e.thrower, turn: e.turn)
    }

    private func guessTick(_ id: UUID, _ e: AmuduEngine, thrower: String, turn: Int) {
        guard let index = dialogs.firstIndex(where: { $0.id == id }) else { return }
        if gameView?.engine !== e || e.phase != .circle || e.thrower != thrower || e.turn != turn {
            dismissDialog(id)
            return
        }
        let seconds = e.countdownSeconds()
        let text: String? = seconds < 0 ? nil : tr("\(seconds) seconds left", "נותרו \(seconds) שניות")
        if dialogs[index].countdown != text { dialogs[index].countdown = text }
        _ = afterDelay(0.2) { [weak self] in self?.guessTick(id, e, thrower: thrower, turn: turn) }
    }

    var sayPhrases: [String] {
        return hebrew ? Words.phrasesHe : Words.phrasesEn.map { AppText.t($0) }
    }

    private func event(_ e: GameEvent) {
        if let v = gameView {
            recordRank(v.engine, localId)
            v.rankPoints = rankPoints
        }
        var recorded: StopCallVoice?
        if e.kind == "freeze", gameView?.engine.config.rules != .spud {
            recorded = StopCallVoice.forCaller(AppText.language, gameView?.engine.actor(e.actor)?.member.character)
        }
        if recorded == nil && gameSounds { audio.play(e.kind) }
        switch e.kind {
        case "call":
            guard let engine = gameView?.engine, let a = engine.actor(engine.called) else { return }
            // Gaya's name is said in English; Mia's is a Hebrew recording (SpokenNames, owner 2026-12-18, Android 3ef1ec6).
            let english = hebrew && a.member.bot && a.suffixes.isEmpty && a.member.character == "gaya"
            speak(english ? AmuduCharacters.get(a.member.character).en : a.fullName(hebrew: hebrew), english: english)
        case "renamed":
            if e.actor != localId {
                let name = gameView?.engine.actor(e.actor)?.fullName(hebrew: hebrew) ?? e.text
                // Shown, not said: players sit next to each other and would hear the secret nickname (the owner,
                // 2026-12-23).
                status(tr("Remember: ", "זכרו: ") + name)
            }
        case "freeze":
            if let recorded {
                audio.stopSpeech()
                stopCalls.play(recorded)
            } else {
                speak(RuleText.call(gameView?.engine.config.rules ?? .nicknames), english: AppText.language == "hi")
            }
        case "say":
            let i = Int(e.text) ?? 0
            let list = hebrew ? Words.phrasesHe : Words.phrasesEn
            speak(AppText.t(i >= 0 && i < list.count ? list[i] : ""), queued: true)
        default:
            break
        }
    }

    private func result(_ r: Outcome) {
        online?.resultsVisible()
        dismissRulesDialog()
        guard let v = gameView else { return }
        let e = v.engine
        recordRank(e, localId)
        v.stop()
        gameView = nil
        sceneLoading = false
        if e.practice != nil {
            defaults.removeObject(forKey: Keys.practiceSaved)
            hasPracticeSaved = false
        } else {
            defaults.removeObject(forKey: Keys.saved)
            hasSavedGame = false
        }
        hideHuddle()
        dismissDialog(pauseDialogID)
        pauseDialogID = nil
        pauseVisible = false
        if e.practice == nil && online == nil && !Kotlin.isBlank(localLeagueId) {
            FamilyLeague.recordLocal(self, localLeagueId, e)
        }
        if e.practice != nil {
            journeyResult(e, r)
            return
        }
        // "Game over!" and then the scores (the owner, 2026-12-23); the field said so just before (ArenaView.gameOverAt).
        resultHeading = tr("Game over!", "המשחק נגמר!")
        resultPraise = r.elapsed >= 600 ? tr("What a game!", "איזה משחק!") : ""
        let winnerNames = r.winners.compactMap { id in e.actor(id).map { RuleText.name($0, localId) } }.joined(separator: ", ")
        // No winners line when nobody won: nobody scored (the game ended before it started, or everyone at 0: the owner,
        // 2026-12-29).
        resultTitle = r.winners.isEmpty ? "" : (r.winners.count == 1 ? tr("Winner: ", "המנצח/ת: ") : tr("Winners: ", "המנצחים: ")) + winnerNames
        resultLeague = activeLeagueRound
        let ordered = Kotlin.stableSorted(e.actors) { $0.penalties < $1.penalties }
        results = ordered.map { a in
            ResultRow(id: a.member.id, character: a.member.character, name: RuleText.name(a, localId), score: RuleText.score(a, e.config.rules),
                      winner: r.winners.contains(a.member.id))
        }
        screen = .result
    }

    /// Android result page: back to the league after a league round, otherwise to the main menu.
    func leaveResult() {
        if resultLeague { leaguePage() } else { home() }
    }

    /// Android `back()` in a game: the last active human of a room pauses it for everyone; a local game pauses and is
    /// saved. The break dialog offers to return, or to finish (or, for a guest who cannot finish the room, to exit).
    func back() {
        guard let v = gameView else {
            if screen != .home { home() }
            return
        }
        if let room = online, v.engine.activeHumans <= 1 { room.setPaused(true) }
        if online == nil {
            v.engine.paused = true
            v.stop()
            saveLocal()
        }
        let practice = v.engine.practice != nil
        let lesson = !v.engine.config.practiceLesson.isEmpty
        let message: String
        if lesson {
            message = learn("lesson_paused")
        } else if practice {
            message = tr("Your challenge is paused.", "האתגר מושהה.")
        } else if online == nil || v.engine.sharedPause {
            message = tr("Your game is paused.", "המשחק מושהה.")
        } else {
            message = tr("The game continues for the others.", "המשחק ממשיך אצל האחרים.")
        }
        let canFinish = online == nil || online?.canFinishGame() == true
        let positive: (String, @MainActor () -> Void)
        if canFinish {
            let title = lesson ? learn("finish_lesson") : (practice ? tr("Finish challenge", "סיום האתגר") : tr("Finish game", "סיום המשחק"))
            positive = (title, { [weak self] in self?.finishFromPause() })
        } else {
            positive = (tr("Exit", "יציאה"), { [weak self] in self?.home() })
        }
        let resume: @MainActor () -> Void = { [weak self] in self?.resumeFromPause() }
        let request = SpudDialogStyle.make(title: tr("Take a break", "זמן להפסקה"), message: message, positive: positive,
                                           negative: (practice ? tr("Return to practice", "חזרה לאימון") : tr("Return to game", "חזרה למשחק"), resume),
                                           keepBack: true, onCancel: resume, dangerPositive: true)
        dismissDialog(pauseDialogID)
        pauseDialogID = showDialog(request)
        pauseVisible = true
    }

    func resumeFromPause() {
        dismissDialog(pauseDialogID)
        pauseDialogID = nil
        pauseVisible = false
        guard let v = gameView else { return }
        online?.setPaused(false)
        v.engine.paused = false
        v.start()
    }

    func finishFromPause() {
        dismissDialog(pauseDialogID)
        pauseDialogID = nil
        pauseVisible = false
        guard let v = gameView else { return }
        if let practice = v.engine.practice, let me = v.engine.actor(localId) {
            _ = practice.command(v.engine, me, .end)
        } else if let room = online {
            room.endGame()
        } else {
            v.engine.finish()
        }
        v.engine.paused = false
        v.start()
    }

    /// Android `saveLocal()`: a local match also keeps who the player is and the league its result belongs to.
    private func saveLocal() {
        guard let v = gameView else { return }
        recordRank(v.engine, localId)
        guard online == nil, v.engine.result == nil else { return }
        let wrapper: [String: Any] = ["checkpoint": AmuduCodec.checkpoint(v.engine), "order": v.engine.actors.map { $0.member.id }]
        guard let json = jsonText(wrapper) else { return }
        if v.engine.practice != nil {
            defaults.set(json, forKey: Keys.practiceSaved)
            hasPracticeSaved = true
        } else {
            defaults.set(localId, forKey: Keys.savedOwn)
            defaults.set(localLeagueId, forKey: Keys.savedLeague)
            defaults.set(json, forKey: Keys.saved)
            hasSavedGame = true
        }
    }

    func scenePhaseChanged(_ phase: ScenePhase) {
        switch phase {
        case .active:
            if isForeground { return }
            isForeground = true
            online?.foreground()
            if !pauseVisible, let v = gameView {
                v.engine.paused = false
                v.start()
            }
        case .inactive, .background:
            if !isForeground { return }
            isForeground = false
            saveLocal()
            gameView?.stop()
            online?.background()
            audio.stopSpeech()
            stopCalls.stop()
        @unknown default:
            break
        }
    }

    // MARK: Status and return-vote dialogs (Android `rulesDialog`)

    /// Android `showScores()`: after a penalty, everyone sees what happened and the players and scores until the next
    /// turn starts.
    func showScores() {
        guard let v = gameView else { return }
        let e = v.engine
        if e.phase != .resolve || statusRows != nil || returnVote != nil || huddle != nil { return }
        let ordered = Kotlin.stableSorted(e.actors) { $0.penalties < $1.penalties }
        statusExplanation = v.outcomeExplanation()
        statusRows = ordered.map { a in
            StatusRow(id: a.member.id, character: a.member.character,
                      name: RuleText.name(a, localId) + (!a.active ? " · " + RuleText["watching"] : ""),
                      score: RuleText.score(a, e.config.rules))
        }
        // Android 3ef1ec6: it stays at least `scoresMinimum` once open, even when play moves on first (owner, 2026-12-18:
        // about one second in portrait); Continue still closes it at once.
        scoresUntil = uptimeSeconds() + AppModel.scoresMinimum
        startDialogTimer(0.15)
    }

    func closeScores() {
        statusRows = nil
    }

    /// Android `SCORES_MINIMUM_MS`: Players & Points stays open this long (a 0.3 s opening, then at least three seconds
    /// to read).
    static let scoresMinimum = 3.6
    private var scoresUntil = 0.0

    private func uptimeSeconds() -> Double {
        return ProcessInfo.processInfo.systemUptime
    }

    /// Android `scoresHeld()`.
    private func scoresHeld() -> Bool {
        return statusRows != nil && uptimeSeconds() < scoresUntil
    }

    /// Android `showReturnVote()`: a spectator asked to return; active humans vote while play is paused.
    func showReturnVote() {
        guard let v = gameView else { return }
        let e = v.engine
        if e.phase != .returnVote { return }
        statusRows = nil
        hideHuddle()
        guard let target = e.actor(e.returnTarget) else { return }
        let mine = e.actor(localId)
        returnVote = ReturnVoteState(title: RuleText.format(RuleText["returnVote"], RuleText.name(target, localId)),
                                     seconds: max(Kotlin.toInt(ceil(e.returnDeadline - e.time)), 0),
                                     canVote: mine?.active == true && mine?.member.bot == false, voted: e.returnVotes[localId] != nil)
        startDialogTimer(0.25)
    }

    func castReturnVote(_ yes: Bool) {
        guard let v = gameView else { return }
        v.command(.returnVote(serial: v.engine.returnSerial, yes: yes))
        refreshRulesDialog()
    }

    private func startDialogTimer(_ interval: Double) {
        dialogTimer?.invalidate()
        dialogTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshRulesDialog()
            }
        }
    }

    private func refreshRulesDialog() {
        guard let e = gameView?.engine else {
            dismissRulesDialog()
            return
        }
        if statusRows != nil && (e.phase == .finished || (e.phase != .resolve && !scoresHeld())) { statusRows = nil }
        if var vote = returnVote {
            if e.phase != .returnVote {
                returnVote = nil
            } else {
                vote.seconds = max(Kotlin.toInt(ceil(e.returnDeadline - e.time)), 0)
                vote.voted = e.returnVotes[localId] != nil
                if vote != returnVote { returnVote = vote }
            }
        }
        if statusRows == nil && returnVote == nil {
            dialogTimer?.invalidate()
            dialogTimer = nil
        }
    }

    private func dismissRulesDialog() {
        dialogTimer?.invalidate()
        dialogTimer = nil
        statusRows = nil
        returnVote = nil
    }

    // MARK: Nickname huddle

    /// Android `showHuddle()` (2026-11): the voters see who is being named, suggest new words and vote (and may change
    /// their vote). The dialog can be closed; that huddle then stays closed.
    func showHuddle() {
        guard let e = gameView?.engine, e.phase == .huddle, huddle == nil, dismissedHuddle != e.huddleSerial else { return }
        // Android 3ef1ec6: Players & Points is still being read; the nickname vote opens right after it.
        if scoresHeld() {
            _ = afterDelay(0.2) { [weak self] in self?.showHuddle() }
            return
        }
        dismissDialog(nicknameWordsID)
        nicknameWordsID = nil
        // The nickname target and anyone watching see only the neutral pause in the arena.
        if e.huddleTarget == localId || e.actor(localId)?.active != true { return }
        guard let target = e.actor(e.huddleTarget) else { return }
        huddleInput = ""
        huddle = HuddleState(serial: e.huddleSerial, naming: target.member.displayName(hebrew: hebrew),
                             current: target.suffixes.isEmpty ? nil : target.fullName(hebrew: hebrew), suffixes: target.suffixes,
                             seconds: 0, proposals: [])
        refreshHuddle()
        huddleTimer?.invalidate()
        huddleTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.refreshHuddle()
            }
        }
    }

    /// Android `refreshOnlineHuddle()`.
    func refreshOnlineHuddle() {
        if gameView?.engine.phase == .huddle { showHuddle() }
    }

    private func refreshHuddle() {
        guard let e = gameView?.engine, e.phase == .huddle, var next = huddle, e.huddleSerial == next.serial else {
            hideHuddle()
            return
        }
        let seconds: Int
        var proposals: [(String, String)] = []
        let votes: [String: String]
        if let room = online {
            seconds = room.huddleRemainingSeconds()
            let map = room.huddleSuggestions
            for key in map.keys.sorted(by: Kotlin.less) {
                if let value = map[key] { proposals.append((key, value)) }
            }
            votes = room.huddleVotes
        } else {
            seconds = max(Kotlin.toInt(ceil(e.huddleDeadline - e.time)), 0)
            for entry in e.suggestions.entries { proposals.append((entry.key, entry.value)) }
            votes = e.votes.dictionary
        }
        next.seconds = seconds
        next.proposals = proposals.map { p in
            HuddleProposal(id: p.0, name: p.1, votes: votes.values.filter { $0 == p.0 }.count, mine: votes[localId] == p.0)
        }
        if huddle != next { huddle = next }
    }

    private func hideHuddle() {
        huddleTimer?.invalidate()
        huddleTimer = nil
        if huddle != nil { huddle = nil }
        dismissDialog(nicknameWordsID)
        nicknameWordsID = nil
    }

    /// The huddle's × (Android `setOnDismissListener { dismissedHuddle = serial }`). The vote no longer waits for this
    /// player (the owner, 2026-12-29: after the × everyone waited the whole time for the house players): offline the
    /// engine counts them as gone, online they cast a vote that changes nothing (`OnlineRoom.leaveHuddle`).
    func closeHuddle() {
        if let serial = huddle?.serial {
            dismissedHuddle = serial
            if let e = gameView?.engine, e.phase == .huddle, e.huddleSerial == serial {
                if let online { online.leaveHuddle() } else { e.leaveHuddle(localId) }
            }
        }
        hideHuddle()
    }

    func limitHuddleInput(_ value: String) {
        if value.utf16.count > 24 { huddleInput = String(decoding: Array(value.utf16.prefix(24)), as: UTF16.self) }
    }

    /// Android: Suggest is enabled for one valid word that nobody has proposed yet and no player has in this match
    /// (3ef1ec6).
    var canSuggestNickname: Bool {
        let word = Kotlin.trim(huddleInput)
        guard Words.validSuggestion(word) else { return false }
        let key = Words.normalize(word)
        if (huddle?.proposals ?? []).contains(where: { Words.normalize($0.name) == key }) { return false }
        return !Words.taken(word, Words.assigned(gameView?.engine.actors ?? []))
    }

    /// Android "New nickname: " + (suffixes + word).
    var huddlePreview: String? {
        let word = Kotlin.trim(huddleInput)
        if Kotlin.isBlank(word) { return nil }
        return tr("New nickname: ", "הכינוי החדש: ") + ((huddle?.suffixes ?? []) + [word]).joined(separator: " ")
    }

    func suggestNickname() {
        guard let e = gameView?.engine, canSuggestNickname else { return }
        let word = huddleInput
        if let room = online {
            room.propose(word)
        } else {
            e.propose(localId, word)
        }
        huddleInput = ""
        refreshHuddle()
    }

    /// Android "Funny-word list": the words nobody has proposed yet.
    /// Android 3ef1ec6: only words nobody has in this match, in the named player's gender (owner, 2026-12-18).
    func showFunnyWords() {
        let e = gameView?.engine
        let used = (huddle?.proposals ?? []).map { $0.name } + Words.assigned(e?.actors ?? [])
        let female = e?.actor(e?.huddleTarget ?? "").map { AmuduCharacters.isFemale($0.member.character) } ?? false
        let words = Words.choicesFor(hebrew: hebrew, female: female, used: used)
        dismissDialog(nicknameWordsID)
        let request = SpudDialogStyle.make(title: tr("Funny-word list", "רשימת מילים מצחיקות"), items: words, onItem: { [weak self] i in
            guard let self, i < words.count else { return }
            self.huddleInput = words[i]
        })
        nicknameWordsID = showDialog(request)
    }

    func voteFor(_ id: String) {
        guard let e = gameView?.engine else { return }
        if let room = online {
            room.vote(id)
        } else {
            e.vote(localId, id)
        }
        refreshHuddle()
    }

    // MARK: Private rooms

    private func openRoom(_ code: String?) {
        activeLeagueRound = false
        localLeagueId = ""
        online?.close()
        connectingInfo = tr("Connecting to your private room.", "מתחברים לחדר הפרטי.")
        connectingLeague = false
        screen = .connecting
        let identity = Member("", playAvatar, Kotlin.trim(playerName), bot: false, hebrew: hebrew, points: rankPoints, autoCatch: autoCatch)
        // iOS payment model (CLAUDE.md): only the host's room is limited (`code == nil`); joiners never are.
        let hosting = SpudAccess.limitsRoom(owner: fullGame, hosting: code == nil)
        let net = OnlineRoom(model: self, identity: identity, config: config(nil, limited: hosting) ?? GameConfig.defaults,
                             house: hosting ? spudHouse : house)
        online = net
        net.onOpenFailed = { [weak self, weak net] text in
            guard let self, let net, self.online === net else { return }
            net.close(leave: false)
            self.online = nil
            if let code {
                self.home()
                self.joinDialog(code, text)
            } else {
                self.openSetup()
                self.status(text)
            }
        }
        net.open(join: code) { [weak self] text in
            guard let self else { return }
            self.connectingInfo = text
            self.status(text)
        }
    }

    /// Android `lobby()` (5925fa6): the private room before the game, one line per player with a portrait and the house
    /// players' quality stars or the humans' shared progress. The host's Start opens the game for everyone; each player
    /// then taps Ready in the game itself (`ReadyGate`), so there is no Ready here.
    func lobby(code: String, players: [Member], uid: String, host: Bool, onStart: @escaping @MainActor () -> Void,
               gameConfig: GameConfig? = nil) {
        dismissDialog(lobbyWaitDialogID)
        lobbyWaitDialogID = nil
        defaults.set(code, forKey: Keys.room)
        savedRoom = code
        var lines: [LobbyPlayer] = []
        for m in players {
            var title = m.displayName(hebrew: hebrew)
            if m.id == uid { title += tr(" · You", " · אתם") }
            var qualities: [Int] = []
            var progress = ""
            if m.bot {
                let q = AmuduCharacters.get(m.character).qualities
                qualities = [q.accuracy, q.power, q.speed, q.catching, q.jumping]
            } else {
                let points: Int? = m.id == uid ? rankPoints : m.points
                if let points {
                    let rank = ProgressRanks.at(points)
                    progress = tr("Points: ", "ניקוד: ") + String(points) + " · " + tr(rank.en, rank.he)
                } else {
                    progress = tr("Progress not shared", "ההתקדמות לא שותפה")
                }
            }
            lines.append(LobbyPlayer(id: m.id, character: m.character, title: title, bot: m.bot, qualities: qualities,
                                     progress: progress))
        }
        let capacity = gameConfig?.participants ?? count
        // One player, one free place: the singular (Android, the Pixels, 2026-12-23: "1 מקומות פנויים", "1 free places").
        let here = players.count
        let free = max(capacity - here, 0)
        let herePart = here == 1 ? tr("1 player here", "שחקן אחד כאן")
            : tr("{0} players here", "{0} שחקנים כאן").replacingOccurrences(of: "{0}", with: String(here))
        let freePart = free == 1 ? tr("1 free place", "מקום פנוי אחד")
            : tr("{0} free places", "{0} מקומות פנויים").replacingOccurrences(of: "{0}", with: String(free))
        let note = tr("{0} · {1}. At least 2 players are required to start a game.",
                      "{0} · {1}. צריך לפחות 2 שחקנים כדי להתחיל משחק.")
            .replacingOccurrences(of: "{0}", with: herePart)
            .replacingOccurrences(of: "{1}", with: freePart)
        lobbyState = LobbyState(code: code, players: lines, host: host, canStart: players.count >= 2, capacityNote: note,
                                mode: gameConfig.map { RuleText.mode($0.rules) }, onStart: onStart)
        if screen != .lobby { screen = .lobby }
    }

    /// Android host Start (5925fa6): opens the game for everyone; the Ready screen there waits for the others.
    func lobbyStart() {
        guard let state = lobbyState, state.canStart else { return }
        state.onStart()
    }

    /// Android lobby back: leave the lobby and return to the setup page.
    func leaveLobby() {
        if let room = online {
            room.leaveLobby { [weak self] in
                self?.online = nil
                self?.openSetup()
            }
        } else {
            openSetup()
        }
    }

    /// Android `removedFromLobby(code)`.
    func removedFromLobby(_ code: String) {
        forgetRoom(code)
        online?.close(leave: false)
        online = nil
        openSetup()
        status(tr("The host started without you. Join the next game when you are ready.", "המארח התחיל בלעדיכם. אפשר להצטרף למשחק הבא כשתהיו מוכנים."))
    }

    /// Android `rememberedRoom()`: the private room this device last opened or joined.
    func rememberedRoom() -> String? {
        return defaults.string(forKey: Keys.room)
    }

    /// Android `shareCode(code)`: the code with a line that says what to do with it; the room stays open meanwhile
    /// (OnlineRoom.background).
    func shareCode(_ code: String) {
        let text = tr("Come play Spud with me! In Spud, tap \"Join by code\" and type this code: ",
                      "בואו לשחק איתי עמודו! בעמודו לחצו על ״הצטרפות עם קוד״ והקלידו את הקוד: ") + code
        shareSheet = ShareText(text: text)
    }

    /// Android `forgetRoom(code)`: "Return to room" disappears once that room is gone.
    func forgetRoom(_ code: String) {
        if defaults.string(forKey: Keys.room) == code {
            defaults.removeObject(forKey: Keys.room)
            savedRoom = nil
        }
    }

    /// Android `expiredRoom(code)`: a room that ended returns home, unless its results are on screen.
    func expiredRoom(_ code: String) {
        let showingResults = online?.hasShownResult() == true
        forgetRoom(code)
        online?.close(leave: false)
        online = nil
        if !showingResults {
            gameView?.stop()
            gameView = nil
            home()
            status(tr("This room has ended. Create a new game.", "החדר הסתיים. אפשר ליצור משחק חדש."))
        }
    }

    /// Android `offlineRoom(e, uid, code, leagueId)`: the remaining players continue locally; a league round still records
    /// its result in the league.
    func offlineRoom(_ e: AmuduEngine, uid: String, code: String, leagueId: String) {
        forgetRoom(code)
        online = nil
        localLeagueId = leagueId
        if activeLeagueRound { league?.clearActive() }
        present(e, uid: uid, network: nil)
    }

    func copyCode(_ code: String) {
        UIPasteboard.general.string = code
        status(tr("Code copied.", "הקוד הועתק."))
    }

    // MARK: Family league (Android `leaguePage`, `leagueSetup`, `openLeagueRoom`)

    /// Android `leagueIdentity()`.
    func leagueIdentity() -> Member {
        return Member("", playAvatar, Kotlin.trim(playerName), bot: false, hebrew: hebrew, points: rankPoints, autoCatch: autoCatch)
    }

    /// Android home "Family league".
    func openLeagueFromHome() {
        if validName() { leaguePage() }
    }

    /// Android `leaguePage()`: the family-league page (`FamilyLeagueScreen`; loading until the league answers).
    func leaguePage() {
        gameView?.stop()
        gameView = nil
        online?.close()
        online = nil
        if league == nil {
            let created = FamilyLeague(model: self)
            created.onShow = { [weak self] in self?.screen = .league }
            league = created
        }
        screen = .league
        league?.open()
    }

    /// Android `leagueSetup(create)`: the setup page for a new league (its rules and house players) or for a round (the
    /// league's saved rules and house players).
    func leagueSetup(_ create: Bool) {
        setupPurpose = create ? 1 : 2
        count = 10
        if !create, let league, let c = league.config() {
            scene = c.scene
            ball = c.ball
            freeze = c.freezeRule
            daylight = c.daylight
            wind = c.wind
            throwMode = c.throwMode
            allowGroundHit = c.allowGroundHit
            rules = c.rules
            turns = c.turns
            requireCall = c.requireCall
            stepsAfterCall = c.stepsAfterCall
            actionSeconds = c.actionSeconds
            nicknameAnswer = c.nicknameAnswer
            count = 10
            house = league.botIds
        }
        openSetup()
    }

    /// Android `openLeagueRoom(code, id, create, roundConfig)`.
    func openLeagueRoom(_ code: String, _ id: String, _ create: Bool, _ roundConfig: GameConfig? = nil) {
        activeLeagueRound = true
        localLeagueId = ""
        online?.close()
        connectingInfo = tr("Connecting to your private room.", "מתחברים לחדר הפרטי.")
        connectingLeague = true
        screen = .connecting
        let cfg = roundConfig ?? league?.config() ?? config(10) ?? GameConfig.defaults
        let net = OnlineRoom(model: self, identity: leagueIdentity(), config: cfg, house: league?.botIds ?? [], leagueId: id, fixedCode: code)
        online = net
        net.onOpenFailed = { [weak self, weak net] text in
            guard let self, let net, self.online === net else { return }
            net.close(leave: false)
            self.online = nil
            self.leaguePage()
            self.status(text)
        }
        net.open(join: create ? nil : code) { [weak self] text in
            guard let self else { return }
            self.connectingInfo = text
            self.status(text)
        }
    }

    /// Android `leagueRoomCreated()`.
    func leagueRoomCreated() {
        league?.roomCreated()
    }

    func connectingBack() {
        if connectingLeague { leaguePage() } else { home() }
    }
}

// MARK: App Store screenshots

extension AppModel {
    /// App Store captures only (SpudScreenshot): opens one screen at launch. Matches are local, seeded and offline
    /// (house players only), and nothing is saved: rank points shown on a page are staged in memory.
    func applyStoreScreenshotScene() {
        guard screen == .home, gameView == nil else { return }
        if let qa = SpudScreenshot.value(after: "spudqa") {
            applyQAScene(qa.replacingOccurrences(of: "+owner", with: ""))
            return
        }
        guard let scene = SpudScreenshot.value(after: "spud") else { return }
        switch scene {
        case "home": rankPoints = 260
        case "park": playStoreMatch(.park, .foam, .noon)
        case "beach": playStoreMatch(.beach, .beach, .evening)
        case "andromeda": playStoreMatch(.andromeda, .neon, .noon)
        case "night": playStoreMatch(.park, .neon, .night)
        case "setup": openSetup()
        case "journey": openJourney(0)
        case "colors":
            rankPoints = 340
            screen = .rank
        default: break
        }
    }

    /// QA captures only (`spudqa.<scene>`): the screens of the bug report of 22 November 2026. "game.*" matches stay in
    /// their first moment (the player holds the ball: instruction, labels, bottom buttons); "play.*" matches go on as
    /// the App Store's do (the player runs).
    private func applyQAScene(_ scene: String) {
        switch scene {
        case "home": break
        case "home.locked": avatar = "kyra"
        case "settings": screen = .support
        case "gate": openSettings()
        case "join": joinDialog()
        case "unlock": openUnlock()
        case "unlock.price":
            spud.showPreviewPrice("$3.99")
            openUnlock()
        case "setup": openSetup()
        case "help": openHelp()
        case "lessons": openLessonHub()
        case "lesson.wind": openLesson("wind")
        case "lesson.light": openLesson("light")
        case "lesson.gravity": openLesson("gravity")
        case "journey": openJourney(0)
        case "game.park": playStoreMatch(.park, .beach, .noon, mode: .easy, toss: false)
        case "game.paint": playStoreMatch(.park, .paint, .noon, mode: .easy, toss: false)
        case "play.park": playStoreMatch(.park, .beach, .noon)
        case "play.paint": playStoreMatch(.park, .paint, .noon)
        // The screens of Android 5925fa6 and 3ef1ec6 (the Ready screen and the playtest report of 2026-12-18).
        case "game.ready": playStoreMatch(.park, .beach, .noon, mode: .easy, toss: false)
        case "game.readyhost": qaReadyHost()
        case "game.pause": qaMatch { [weak self] _, _ in self?.back() }
        case "game.scores": qaMatch { [weak self] e, _ in self?.qaScores(e) }
        case "game.guess": qaGuess()
        case "game.steps": qaMatch { e, _ in
            e.phase = .aim
            e.thrower = "p0"
            e.ball = Ball(e.actor("p0")!.position, 1.1, V.zero, 0, "p0")
            e.stepRemaining = 1.5 * min(e.config.width, e.config.depth) * e.config.stepLengthFraction
        }
        case "game.pickup": qaMatch { [weak self] e, _ in self?.qaPickup(e, reason: "") }
        case "game.miss": qaMatch { [weak self] e, _ in self?.qaPickup(e, reason: "pickup_early") }
        case "game.thrower": qaMatch { e, _ in
            guard let target = e.actor("house0") else { return }
            e.phase = .flight
            e.thrower = "p0"
            e.called = ""
            e.frozen = true
            let from = e.actor("p0")!.position
            e.ball = Ball(from + (target.position - from) * 0.45, 1.6, (target.position - from) * 0.6, 0.5, nil, flightId: "qa")
        }
        case "lobby.guest": qaLobbyGuest()
        // The screens of Android Spud 0.37 (the owner's notes of 2026-12-23): the player's own throw with everyone in
        // view and rings, standing still with the joystick looking around, a phrase's bubble, and "Game over!" on the
        // field (game.over@6 or later: the scores that open after it).
        case "game.choose": qaMatch { e, _ in e.circle("p0", regroup: false) }
        case "game.look": qaMatch { e, _ in e.circle("house0", regroup: false) }
        case "game.bubble": qaMatch { e, view in
            view.qaHoldBubbles = true
            e.readyHold = false
            _ = e.command("p0", "qa-say", .say(index: 0))
            e.readyHold = true
        }
        case "game.over": qaMatch { e, _ in
            e.readyHold = false
            e.finish()
        }
        // Spud 0.38 (Android GameOverDeviceTest): everyone in the box with their score, held until the picture. SPUD
        // with 6, two players out with all four letters; nicknames with 10, numbers up to 7 and the nicknames that
        // come with them. "game.scores.ten" is the same match without the hold: its scores page (@10 or later).
        case "game.over.letters": qaMatch { e, view in
            view.qaHoldGameOver = true
            let letters = [1, 0, 2, 4, 3, 4]
            for (i, a) in e.actors.enumerated() where i < letters.count {
                a.penalties = letters[i]
                if letters[i] >= 4 { a.spectator = .letters }
            }
            e.readyHold = false
            e.finish()
        }
        case "game.over.ten", "game.scores.ten": qaMatch(rules: .nicknames, players: 10) { [weak self] e, view in
            view.qaHoldGameOver = scene == "game.over.ten"
            let penalties = [0, 3, 7, 1, 0, 2, 5, 1, 4, 2]
            let words = (self?.hebrew ?? false) ? ["המצחיק", "בננה", "ישנוני", "טיל", "חמוץ", "ערמומי", "אטריה"]
                : ["Funny", "Banana", "Sleepy", "Rocket", "Pickle", "Sneaky", "Noodle"]
            for (i, a) in e.actors.enumerated() where i < penalties.count {
                a.penalties = penalties[i]
                a.suffixes.append(contentsOf: words.prefix(penalties[i]))
            }
            e.readyHold = false
            e.finish()
        }
        // Spud 0.40 (Android OwnerDec29DeviceTest, the owner's remarks of 2026-12-29): the player's own throw up with the
        // rings (Kyra just behind another player: her ring is hidden by him) and the dim ↑ pad; after SPUD! the light on
        // the nearest player with Aim and Throw, in Easy, Standard (the moving dot round the light) and Pro (Throw's arrow).
        case "aim.choose": qaMatch(players: 5) { [weak self] e, _ in
            self?.qaAimField(e)
            e.phase = .circle
            e.phaseAt = e.time
            e.thrower = "p0"
            e.called = ""
            e.selected = ""
            e.frozen = false
        }
        case "aim.light", "aim.target", "aim.pro":
            qaMatch(players: 5, mode: scene == "aim.pro" ? .standard : scene == "aim.target" ? .target : .easy) { [weak self] e, _ in
                self?.qaAimField(e)
                e.phase = .aim
                e.phaseAt = e.time
                e.thrower = "p0"
                e.called = "p0"
                e.selected = ""
                e.frozen = true
                e.stepRemaining = 0
            }
        default:
            if scene.hasPrefix("setup.scroll"), let percent = Int(scene.dropFirst("setup.scroll".count)) {
                openSetup()
                _ = afterDelay(1.5) { [weak self] in self?.qaScroll(CGFloat(percent) / 100) }
            }
        }
    }

    /// QA only: a SPUD match held still (`readyHold`) in the state `configure` sets up 1.2 s after it opens.
    private func qaMatch(rules: RuleSet = .spud, players: Int = 6, mode: ThrowMode = .easy,
                         _ configure: @escaping @MainActor (AmuduEngine, ArenaView) -> Void) {
        playStoreMatch(.park, .beach, .noon, mode: mode, toss: false, rules: rules, players: players)
        _ = afterDelay(1.2) { [weak self] in
            guard let self, let view = self.gameView else { return }
            view.engine.readyHold = true
            configure(view.engine, view)
        }
    }

    /// QA only (Spud 0.40): where everyone stands in Android's OwnerDec29DeviceTest: this player at (14, 11.5), Kyra just
    /// behind another player, as in the owner's picture of 2026-12-29 (her ring at his hand and hair); the ball in hand.
    private func qaAimField(_ e: AmuduEngine) {
        e.circleFormation = false
        let spots = [V(12.0, 7.4), V(12.25, 8.3), V(18.5, 6.5), V(8.5, 10.5)]
        let others = Kotlin.stableSorted(e.actors.filter { $0.member.id != "p0" }) { l, r in
            l.member.character == "kyra" && r.member.character != "kyra"
        }
        e.actor("p0")?.position = V(14.0, 11.5)
        for (i, a) in others.enumerated() where i < spots.count { a.position = spots[i] }
        for a in e.actors {
            a.move = V.zero
            a.nextThink = 1e9
        }
        e.ball = Ball(V(14.0, 11.5), 1.2, V.zero, 0, "p0")
    }

    private func qaScores(_ e: AmuduEngine) {
        for (i, a) in e.actors.enumerated() { a.penalties = i % 3 }
        e.phase = .resolve
        e.phaseAt = e.time
        e.statusSerial += 1
        e.infoActor = "house0"
        e.infoCode = "tagged"
        e.infoUntil = e.time + 60
        showScores()
    }

    private func qaPickup(_ e: AmuduEngine, reason: String) {
        guard let me = e.actor("p0") else { return }
        e.phase = .retrieve
        e.called = "p0"
        e.thrower = "house0"
        e.ball = Ball(me.position + V(1.6, 0.8), 0.23, V.zero, 0, nil, bounces: 2, flightId: "qa")
        if !reason.isEmpty {
            e.infoActor = "p0"
            e.infoCode = reason
            e.infoUntil = e.time + 60
        }
    }

    /// QA only: "Guess the nickname!" with its countdown (nicknames, guessing from a list).
    private func qaGuess() {
        nicknameAnswer = .choices
        actionSeconds = 30
        qaMatch(rules: .nicknames) { [weak self] e, view in
            guard let self else { return }
            let words = self.hebrew ? Words.he : Words.en
            for (i, a) in e.actors.enumerated() where a.member.id != "p0" { a.suffixes = [words[(i * 7) % words.count]] }
            e.phase = .circle
            e.thrower = "p0"
            e.phaseAt = e.time
            // The thrower's timer runs only with two people in the game; this match has one, so it is set here.
            e.actionStage = "toss"
            e.actionActor = "p0"
            e.actionDeadline = e.time + 23
            if let target = e.actor("house1") { view.onChoose?(target) }
        }
    }

    /// QA only: the online Ready screen as the host sees it when asked (the room is not real).
    private func qaReadyHost() {
        playStoreMatch(.park, .beach, .noon, mode: .easy, toss: false)
        guard let view = gameView, let me = view.engine.actor("p0") else { return }
        let overlay = ReadyOverlay(online: true, ownCharacter: me.member.character)
        readyOverlay = overlay
        view.engine.readyHold = true
        let names = ["Noa", "Dan"].map { hebrew ? ($0 == "Noa" ? "נועה" : "דן") : $0 }
        var players = [ReadyOverlay.Player(id: "p0", name: me.member.name, character: me.member.character, ready: true, you: true)]
        players.append(ReadyOverlay.Player(id: "f1", name: names[0], character: "kyra", ready: false, you: false))
        players.append(ReadyOverlay.Player(id: "f2", name: names[1], character: "flare", ready: false, you: false))
        players.append(ReadyOverlay.Player(id: "f3", name: "Mia", character: "mia", ready: true, you: false))
        overlay.show(ReadyOverlay.State(meReady: true, players: players, waiting: names, asking: true, canStart: true, hostNow: false))
        overlay.sceneLoaded()
    }

    /// QA only: the private-room lobby as a guest sees it (no Ready there since 5925fa6).
    private func qaLobbyGuest() {
        let me = Member("p1", playAvatar, AmuduCharacters.get(playAvatar).name(hebrew: hebrew), hebrew: hebrew, points: 120)
        let host = Member("p0", "kyra", hebrew ? "נועה" : "Noa", hebrew: hebrew, points: 340)
        let bot = Member("house0", "minik", AmuduCharacters.get("minik").name(hebrew: hebrew), bot: true, hebrew: hebrew)
        lobby(code: "QA4SPD", players: [host, me, bot], uid: "p1", host: false, onStart: {}, gameConfig: config(6))
    }

    /// QA only: scrolls the page to `fraction` of its height (the setup page's pointers sit below the pictures).
    private func qaScroll(_ fraction: CGFloat) {
        let windows = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }
        func find(_ v: UIView) -> UIScrollView? {
            if let s = v as? UIScrollView, s.contentSize.height > s.bounds.height + 1 { return s }
            for child in v.subviews { if let s = find(child) { return s } }
            return nil
        }
        guard let window = windows.first, let s = find(window) else { return }
        let maxY = max(0, s.contentSize.height + s.adjustedContentInset.bottom - s.bounds.height)
        s.setContentOffset(CGPoint(x: 0, y: min(maxY, s.contentSize.height * fraction)), animated: false)
    }

    /// A six-player SPUD match against the house players. The player throws the ball up and calls Minik's name, so
    /// the capture shows the others running while Minik goes for the catch.
    private func playStoreMatch(_ arena: ArenaScene, _ kind: BallKind, _ light: Daylight, mode: ThrowMode = .standard,
                                toss: Bool = true, rules qaRules: RuleSet = .spud, players: Int = 6) {
        scene = arena
        ball = kind
        daylight = light
        rules = qaRules
        requireCall = true
        stepsAfterCall = 4
        freeze = .freeze
        throwMode = mode
        wind = Wind.none
        turns = 20
        count = players
        var roster = [Member("p0", avatar, AmuduCharacters.get(avatar).name(hebrew: hebrew), bot: false, hebrew: hebrew)]
        let picks = AmuduCharacters.availableBots(humans: [roster[0]], requested: ["minik", "mia", "kyra", "gaya", "flare"], fillTo: count - 1)
        for (i, id) in picks.prefix(count - 1).enumerated() {
            roster.append(Member("house\(i)", id, AmuduCharacters.get(id).name(hebrew: hebrew), bot: true, hebrew: hebrew))
        }
        guard roster.count == count, let cfg = config(roster.count),
              let engine = try? AmuduEngine(members: roster, config: cfg, seed: SpudScreenshot.seed) else { return }
        present(engine, uid: "p0", network: nil)
        if SpudScreenshot.wantsLandscape { ScreenOrientation.apply(.landscapeRight) }
        guard toss else { return }
        _ = afterDelay(1.5) { [weak self] in
            guard let view = self?.gameView, view.engine.phase == .circle else { return }
            view.command(.select(target: "house0"))
            view.command(.toss(power: 0.72, drift: 0.35))
        }
    }
}
