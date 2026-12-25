import SwiftUI
import SpriteKit

/// Multi Ping Pong entry point (Android MinikCrossPong 5c1aa4d PlayActivity home, forms and rooms; CrossActivity; the classic and
/// cross match screens; the journey and team screens in MPXJourney.swift / MPXTeams.swift). Ads and purchases are off in this app, so it shows no ad, purchase, restore or code UI. The Simple
/// experience (a host's embedded classic game) keeps its single-player screen. Hosts dismiss their presentation in onClose; a
/// completed Simple match calls it once.
@MainActor struct ModernPongView: View {
    @Environment(\.scenePhase) private var phase
    @StateObject var model: MPController
    /// The host's commerce controller is accepted for source compatibility; Multi Ping Pong sells nothing.
    private let commerce: MinikCommerceController?
    @State var expanded: Set<String> = []
    /// Android home: the profile, friendly and tournament forms open one at a time.
    @State var section: String?
    @State var joinCodes: [String: String] = [:]
    @State var nicknameIndex = 0
    @State var avatarIndex = 0
    /// Android cd336d3 ProfileAvatar.DEFAULT (owner's report 16.1): Flare until the player chooses.
    @State var avatarCharacter = MPProfileAvatar.defaultCharacter
    @State var profileSaved = false
    @State var friendlyTable = 4
    @State var tournamentTable = 4
    @State var friendlyMode = MPGameMode.winnerTakesAll
    /// Android 5c1aa4d: the friendly form's third game type, "Team play".
    @State var friendlyTeam = false
    /// Android PlayActivity.tournamentOptions: the separate "Create tournament" page.
    @State var creatingTournament = false
    /// Android 7254ab2 PlayActivity.friendlyOptions: "New friendly game" opens its own setup page too.
    @State var creatingFriendly = false
    var creatingSetup: Bool { creatingTournament || creatingFriendly }
    @State var tournamentMode = MPGameMode.winnerTakesAll
    @State var tournamentFormat = MPTournamentFormat.knockout
    @State var capacity = 4
    @State var legs = 1
    @State var winPoints = 3
    @State var knockoutCapacity = 8
    @State var advance = 2
    @State var formTarget = 7
    @State var formsLoaded = false
    @State var carouselDirection = 1
    @State var pickerIndex = 0
    @State var editingHouse = false
    @State var confirmLeave = false
    @State var showHelp = false
    @State var copied = false
    @State var showGameSettings = false
    @State var showCrossSettings = false
    @State var crossSettingsWasPaused = false
    @State var settingsPlayers = 4
    @State var settingsTarget = 5
    @State var settingsControl = MPLevel.beginner
    @State var settingsOpponents: [String] = []
    let gap: CGFloat = 12
    init(experience: ModernPongExperience = .full, commerce: MinikCommerceController? = nil, onClose: @escaping (ModernPongResult?) -> Void = { _ in }) {
        // Android LocalizedActivity: the primary device language, not the host's locale (the shared RootView offers this app only
        // English and Hebrew).
        MPText.configureFromDevice()
        _model = StateObject(wrappedValue: MPController(experience: experience, onClose: onClose))
        self.commerce = commerce
    }
    /// Android `hebrew` (`AppText.language == "he"`): Hebrew texts and names. Layout follows `MPText.rtl` (Hebrew and Arabic).
    var he: Bool { MPText.language == "he" }
    /// Android `tr(en, he)` = `AppText.t(en, he, hebrew)`: Hebrew, or the app language's catalog text, or English.
    func t(_ en: String, _ he: String) -> String { MPText.t(en, he, self.he) }
    func backButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: MPText.rtl ? "arrow.right" : "arrow.left")
                .font(.system(size: 27, weight: .heavy)).frame(width: 48, height: 48)
        }.foregroundStyle(MPStyle.pink).accessibilityLabel(t("Back", "חזרה"))
    }
    /// Android 5c1aa4d: the cross table's screens and the journey/team screens bring their own bars (MatchSceneLayout).
    private var ownBar: Bool {
        switch model.route {
        case .cross, .journey, .teams: return true
        // Android 1dbfe33: a room match's result shows over its own match screen.
        case .game, .result: return model.crossScene != nil
        default: return false
        }
    }
    var body: some View {
        ZStack {
            if model.experience == .simple { MPIllustratedBackground().ignoresSafeArea() }
            // Android SunsetTerrace: the integrated menu painting on the home, the evening terrace elsewhere.
            else { MPXSunsetBackground(menu: model.route == .menu && !creatingSetup && !model.loadingMatch).ignoresSafeArea() }
            // iOS: the status bar stays readable over the home painting (MPXStatusBand).
            if model.experience != .simple && model.route == .menu && !creatingSetup && !model.loadingMatch { MPXStatusBand() }
            VStack(spacing: 0) {
                if !ownBar { header }
                // Android 1dbfe33: a room match's result card shows over its court, which stays the same view.
                if model.route == .game || roomResult != nil { game }
                else {
                    switch model.route {
                    case .menu:
                        if model.loadingMatch { matchLoading }
                        else if creatingTournament { tournamentOptions } else if creatingFriendly { friendlyOptions } else { menu }
                    case .lobby: if model.loadingMatch { matchLoading } else { lobby }
                    case .guide: guide
                    case .game, .result: result
                    case .cross: crossGame
                    case .journey: if let journey = model.journey { MPXJourneyView(model: journey) }
                    case .teams: if let teams = model.teams { MPXTeamsView(model: teams) }
                    }
                }
            }
            if let room = roomResult { roomResultCard(room.0, room.1) }
            if let prompt = model.roomExitPrompt { roomExitCard(prompt) }
            if model.closeFriendlyPrompt != nil { closeFriendlyCard }
            if let toast = model.toast {
                VStack { Spacer(); Text(toast).font(.callout.bold()).foregroundStyle(.white).multilineTextAlignment(.center).padding(12)
                    .background(Color.black.opacity(0.75), in: Capsule()).padding(.bottom, 36) }
                    .allowsHitTesting(false)
                    .task(id: toast) { try? await Task.sleep(nanoseconds: 2_200_000_000); if model.toast == toast { model.toast = nil } }
            }
        }
        .overlay {
            // Android VictoryConfetti: brief and noninteractive; a new celebration restarts it.
            if let celebration = model.celebration { MPVictoryConfetti().id(celebration) }
        }
        .foregroundStyle(MPStyle.ink).preferredColorScheme(.light)
        .task {
            await model.start(hebrew: he, removeAds: false)
            if model.experience == .full {
                model.applyStoreScreenshotScene()
                // App Store captures only (multi.avatar): the home page's profile editor, open on the current avatar.
                if StoreScreenshotScene.name == "multi.avatar" {
                    avatarIndex = model.identity?.avatar ?? 0; avatarCharacter = model.identity?.characterId ?? MPProfileAvatar.defaultCharacter; profileSaved = false
                    section = "profile"
                }
            }
        }
        .onChange(of: phase) { _, value in model.lifecycle(active: value == .active) }
        .onDisappear { model.close() }
        .alert(model.errorTitle ?? t("Please try again", "נסו שוב"), isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil; model.errorTitle = nil } })) {
            Button(t("OK", "אישור")) { model.error = nil; model.errorTitle = nil }
        } message: { Text(model.error ?? "") }
        // Android 84008a8 `roomGone`: a guest whose friendly room its host closed is told so, in the reader's language.
        .alert(t("The host closed the game.", "המארח סגר את המשחק."), isPresented: $model.hostClosed) {
            Button(t("OK", "אישור")) { model.hostClosed = false }
        }
        .sheet(isPresented: $showHelp) { help }
        .sheet(isPresented: $showGameSettings, onDismiss: { if model.paused { model.togglePause() } }) { gameSettings }
        .sheet(isPresented: $showCrossSettings, onDismiss: { model.crossSettingsCancelled(wasPaused: crossSettingsWasPaused); crossSettingsWasPaused = true }) { crossSettings }
        // Last, so the alert and the sheets read right to left too (Android LocalizedActivity / GuideDialog: `AppText.rtl`).
        .environment(\.layoutDirection, MPText.rtl ? .rightToLeft : .leftToRight)
    }
    /// Android 5375378 PlayActivity.showMatchLoading: the page titled "Loading…" (3f13c40, six languages) with a 48 pt spinner.
    /// Android 0e834a7 `loadingArt` (owner's report Multiplayer_Ping_Pong_Feedback_EN.pdf, section 7, 13 December 2026): above
    /// the spinner, 24 pt apart, the loading picture (a smash at the cross table, made from the players' own art,
    /// mpx_loading_action), at most 52 % of the screen's height and never scrolled; both centred on the page (the page's 16 pt
    /// sides, 8 pt top and 28 pt bottom, as Android's content column). The spinner keeps the page's spoken label.
    private var matchLoading: some View {
        GeometryReader { geo in
            let room = max(0, geo.size.height - 8 - 28 - 48 - 24)
            VStack(spacing: 0) {
                Image("mpx_loading_action").resizable().scaledToFit()
                    .frame(maxWidth: min(648, max(0, geo.size.width - 32)), maxHeight: min(UIScreen.main.bounds.height * 0.52, room))
                    .accessibilityHidden(true)
                // Android's ProgressBar in Theme.Material.Light: the theme's accent, material deep teal 500 (#009688), so it
                // shows on the dark terrace floor (iOS's grey default hardly does).
                ProgressView().controlSize(.large).tint(Color(red: 0, green: 0x96 / 255, blue: 0x88 / 255))
                    .frame(width: 48, height: 48).padding(.top, 24)
                    .accessibilityLabel(t("Loading…", "טוענים…"))
            }
            .padding(EdgeInsets(top: 8, leading: 16, bottom: 28, trailing: 16))
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
    /// Android 83b050d / 9adf1f1 PlayActivity.confirmRoomExit: a light rounded card (246, 248, 255; corner 22) at most 460 pt wide
    /// on a dimmed screen, which an outside tap does not close: the bold centred question, the explanation chosen for this room,
    /// and three full-width actions, green Save and exit, pink Exit without saving, blue Stay. Only "Save and exit" has an Android
    /// catalog row (Android shows the rest in English in Spanish, Arabic, Hindi and Dutch); iOS translates the rest (MPTextIOS).
    private func roomExitCard(_ prompt: MPRoomExitPrompt) -> some View {
        let message: String
        switch prompt.message {
        case .keepsEarlierEntry:
            message = t("Your earlier saved entry will be kept. Shared online play continues; other players' progress is not rolled back.", "הרשומה השמורה הקודמת תישמר. המשחק המקוון המשותף ממשיך; ההתקדמות של שחקנים אחרים לא תבוטל.")
        case .discardsChanges:
            message = t("Exit without saving discards only your changes since the last save. Your earlier save will be kept.", "יציאה ללא שמירה תבטל רק את השינויים מאז השמירה האחרונה. השמירה הקודמת תישמר.")
        case .neverSaved:
            message = t("This has never been saved. Exit without saving removes it.", "המשחק או הטורניר הזה עדיין לא נשמר. יציאה ללא שמירה תסיר אותו.")
        }
        let panel = VStack(spacing: gap) {
            Text(t("Are you sure you want to delete?", "למחוק את השינויים שלא נשמרו?")).font(.system(size: 22, weight: .bold))
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
            Text(message).font(.system(size: 17)).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            // Android 63466d8: each action is 16 pt below the text or action above it (the actions keep 12 pt below). Android
            // 84008a8 (17.2): dialog actions are DIALOG_BUTTON_DP (56) high.
            action(t("Save and exit", "שמירה ויציאה"), color: FamilyKit.color(0xff83dfad), dialog: true) { model.roomExitSave() }.padding(.top, MPSpacing.actionTop - gap)
            action(t("Exit without saving", "יציאה ללא שמירה"), color: MPStyle.pink, dialog: true) { model.roomExitDiscard() }.foregroundStyle(.white).padding(.top, MPSpacing.actionTop)
            action(t("Stay", "להישאר"), color: MPStyle.blue, dialog: true) { model.roomExitStay() }.padding(.top, MPSpacing.actionTop)
        }
        .padding(.horizontal, 22).padding(.vertical, 18)
        .background(Color(red: 246 / 255, green: 248 / 255, blue: 1), in: RoundedRectangle(cornerRadius: 22))
        return dimmedCard(panel)
    }
    /// Android 84008a8 `confirmCloseFriendly` (lead QA 1206): the host's Cancel / Finish of a friendly room with other people in it
    /// asks first, on the same card as the Back question: the bold centred question (22), the explanation (17), a pink "Close the
    /// game" and a blue "Stay", 56 pt each. An outside tap does not close it.
    private var closeFriendlyCard: some View {
        let panel = VStack(spacing: gap) {
            Text(t("Close this game for everyone?", "לסגור את המשחק לכולם?")).font(.system(size: 22, weight: .bold))
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
            Text(t("The other players will see that you closed the game.", "שאר השחקנים יראו שסגרתם את המשחק.")).font(.system(size: 17))
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            action(t("Close the game", "סגירת המשחק"), color: MPStyle.pink, dialog: true) { model.closeFriendlyConfirmed() }
                .foregroundStyle(.white).padding(.top, MPSpacing.actionTop - gap)
            action(t("Stay", "להישאר"), color: MPStyle.blue, dialog: true) { model.closeFriendlyStay() }.padding(.top, MPSpacing.actionTop)
        }
        .padding(.horizontal, 22).padding(.vertical, 18)
        .background(Color(red: 246 / 255, green: 248 / 255, blue: 1), in: RoundedRectangle(cornerRadius: 22))
        return dimmedCard(panel)
    }
    /// A card at most 460 pt wide on a dimmed screen (Android `setLayout(min(460dp, width - 32dp))`), scrolling when it is taller
    /// than the screen.
    private func dimmedCard<Panel: View>(_ panel: Panel) -> some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.6).ignoresSafeArea()
                ViewThatFits(in: .vertical) {
                    panel
                    ScrollView { panel }
                }
                .frame(width: max(0, min(460, geo.size.width - 32)))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .accessibilityAddTraits(.isModal)
    }
    private var caption: String {
        // Android 5375378 page(tr("Loading…", "טוענים…")).
        if model.loadingMatch && (model.route == .menu || model.route == .lobby) { return t("Loading…", "טוענים…") }
        switch model.route {
        case .menu:
            if model.experience == .simple { return "MINIK Ping Pong" }
            // Android R.string.app_name (5c1aa4d: "Multiplayer Ping Pong").
            if creatingFriendly { return t("New friendly game", "משחק ידידות חדש") }
            return creatingTournament ? t("Create tournament", "יצירת טורניר") : t("Multiplayer Ping Pong", "פינג פונג מרובה משתתפים")
        case .lobby: return model.session?.kind == .tournament ? t("Tournament", "טורניר") : t("Friendly game", "משחק ידידות")
        case .game: return model.session?.kind == .tournament ? t("Tournament match", "משחק בטורניר") : t("Ping Pong", "פינג פונג")
        case .guide: return t("Learn with Minik", "לומדים עם מיניק")
        case .result:
            if model.session != nil { return model.session?.kind == .tournament ? t("Tournament match", "משחק בטורניר") : t("Ping Pong", "פינג פונג") }
            return t("Match result", "תוצאת המשחק")
        case .cross, .journey, .teams: return ""
        }
    }
    private var header: some View {
        // Android PlayActivity.page(mainMenu) (18cd99d, a247226): the home title sits on the painted sky, without a bar, on one
        // line above the illustrated players (24 pt, shrinking to 16 pt on narrow screens), with a navy edge so the sunrise
        // cannot wash it out.
        let home = model.route == .menu && model.experience != .simple && !creatingSetup && !model.loadingMatch
        return ZStack {
            Text(caption).font(.system(size: 24, weight: .bold, design: .rounded)).multilineTextAlignment(.center)
                .lineLimit(home ? 1 : nil).minimumScaleFactor(home ? 16 / 24 : 1)
                .shadow(color: home ? Color(red: 20 / 255, green: 45 / 255, blue: 92 / 255) : .clear, radius: 2)
                .padding(.horizontal, 58)
            HStack {
                if creatingSetup && model.route == .menu {
                    backButton { closeSetup() }
                } else if model.route != .menu || model.experience == .simple {
                    backButton { model.back() }
                }
                Spacer()
                if model.route == .menu && model.experience == .simple {
                    Button { showHelp = true } label: { Image(systemName: "questionmark.circle.fill").font(.title2).frame(width: 48, height: 48) }.accessibilityLabel(t("Help", "עזרה"))
                } else if model.route == .game && model.session == nil {
                    Button { model.togglePause() } label: { Image(systemName: model.paused ? "play.fill" : "pause.fill").font(.title2).frame(width: 48, height: 48) }
                        .accessibilityLabel(model.paused ? t("Resume", "המשך") : t("Pause", "השהיה"))
                }
            }
        }.frame(minHeight: 60).padding(.horizontal, 8)
        // Android ModernActivity's screen bar: white text on a dark rounded bar, readable over the artwork.
        .foregroundStyle(.white)
        .background(home ? Color.clear : MPStyle.bar, in: RoundedRectangle(cornerRadius: 15))
        .padding(.horizontal, 8).padding(.top, 4)
    }

    func toggle(_ key: String) { if expanded.contains(key) { expanded.remove(key) } else { expanded.insert(key) } }
    /// Android PlayActivity.button. Android 84008a8: `fitsOneLine` (one line, shrinking to 85 % before it wraps) and, for a dialog's
    /// actions, DIALOG_BUTTON_DP (56) instead of 64; cd336d3 / 84008a8 (17.3): the letters' ink on the face's middle (UI rule 1).
    /// `raised` (the home menu's rows, Android PlayActivity `mainMenuButton`): a raised face (`MPRaisedFace`) instead of a flat one,
    /// so a row in a panel of its own colour still reads as a button.
    func action(_ title: String, color: Color = MPStyle.blue, dialog: Bool = false, raised: Bool = false, _ perform: @escaping () -> Void) -> some View {
        // Android 47ad0c9 PongButton: a mint or light green action face becomes #58BD8C.
        let face = color == MPStyle.mint || color == MPXMenu.play ? MPStyle.green : color
        let label = MPButtonLabel(title, size: 17, weight: .bold, rounded: true)
            .frame(maxWidth: .infinity, minHeight: dialog ? MPSpacing.dialogButton : 64).padding(.horizontal, 8).contentShape(Rectangle())
        return Group {
            if raised, let argb = MPRaisedFace.argb(face) {
                Button(action: perform) { label }.buttonStyle(MPRaisedFace(color: argb))
            } else {
                Button(action: perform) { label }.buttonStyle(.plain).background(face, in: RoundedRectangle(cornerRadius: 18))
            }
        }.disabled(model.busy)
    }
    func card<Content: View>(_ color: Color = Color.white.opacity(0.82), @ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: gap, content: content).padding(16).frame(maxWidth: .infinity).background(color, in: RoundedRectangle(cornerRadius: 18))
    }

    // ---- home -------------------------------------------------------------------------------------------------------------
    private var menu: some View {
        ScrollViewReader { reader in
            // iOS (store screenshot review): the long home list fades out over 28 pt where it continues past the screen's edge,
            // instead of a section cut hard at the bottom (or under the title once scrolled).
            MPXFadingScroll {
                VStack(spacing: gap) {
                    if model.experience == .simple {
                        Image("mpx_app_icon").resizable().scaledToFit().frame(maxWidth: 220, maxHeight: 220).accessibilityHidden(true).padding(.bottom, 16)
                        action(t("Learn how to play with Minik", "למדו לשחק עם מיניק"), color: MPStyle.mint) { model.guide() }
                        controls
                        carousel
                        action(t("Start", "מתחילים"), color: MPStyle.blue) { model.startSingle() }
                    } else {
                        Color.clear.frame(height: heroSpace).padding(.bottom, 24).accessibilityHidden(true)
                        // Android 5c1aa4d PlayActivity.home: four FamilyMenu sections.
                        MPXSection(title: t("Start & learn", "מתחילים ולומדים"), color: MPXMenu.learn, preferences: model.preferences, defaultOpen: true) {
                            action(t("Learn how to play with Minik", "לומדים לשחק עם מיניק"), color: MPXMenu.learn, raised: true) { model.openCross(learn: true) }
                            action(t("Daily skill journey", "אתגר יומי"), color: MPXMenu.learn, raised: true) { model.openJourney(.brief) }
                            // Android 7254ab2: the profile editor's header shows + / − like the other expanders. Android 84008a8
                            // `MatchText.inText`: the nickname is isolated in the reader's direction inside the header.
                            action((section == "profile" ? "− " : "+ ") + t("Nickname & avatar", "כינוי ודמות") + " · " + MPMatchText.inText(MPNames.shown(profileName)), color: MPXMenu.learn, raised: true) {
                                if section != "profile" {
                                    avatarIndex = model.identity?.avatar ?? 0; avatarCharacter = model.identity?.characterId ?? MPProfileAvatar.defaultCharacter; profileSaved = false
                                }
                                section = section == "profile" ? nil : "profile"
                            }.accessibilityLabel(t("Choose your nickname and avatar", "בחירת כינוי ודמות"))
                            if section == "profile" { profileEditor.id(MPStoreScreenshot.avatarAnchor) }
                        }.id(MPStoreScreenshot.avatarSection)
                        MPXSection(title: t("Play", "משחקים"), color: MPXMenu.play, preferences: model.preferences, defaultOpen: true) {
                            // Android 7254ab2: each opens its own setup page (the open-game limit is checked first).
                            action(t("New friendly game", "משחק ידידות חדש"), color: MPXMenu.play, raised: true) { openSetup(.friendly) }
                            action(t("New tournament", "טורניר חדש"), color: MPXMenu.play, raised: true) { openSetup(.tournament) }
                        }
                        MPXSection(title: t("Saved games", "משחקים שמורים"), color: MPXMenu.saved, preferences: model.preferences, defaultOpen: false) {
                            roomSection(.friendly)
                            roomSection(.tournament)
                        }
                        MPXSection(title: t("Advanced", "מתקדם"), color: MPXMenu.advanced, preferences: model.preferences, defaultOpen: false) {
                            action(t("Settings · Feedback & sharing", "הגדרות · משוב ושיתוף"), color: MPXMenu.advanced, raised: true) { model.openJourney(.settings) }
                            // Android PlayActivity (Advanced): "More Minik apps & games" as a link, behind the family grown-up gate.
                            MPXLink(title: FamilyMessages.text("More Minik apps & games", "עוד אפליקציות ומשחקי מיניק")) { FamilyMessages.shared.showMoreApps(gate: nil) }
                        }
                        if model.online {
                            if model.connecting { ProgressView(t("Connecting…", "מתחברים…")) }
                            else if !model.connected { Button(t("Retry online connection", "נסו להתחבר שוב")) { Task { await model.retryOnline(removeAds: false) } }.font(.headline).padding(12) }
                        }
                    }
                    if model.busy { ProgressView().accessibilityLabel(t("Loading", "טוען")) }
                // iOS (store screenshot review): on an iPad the home column is as wide as Minik Ping Pong's (680), not a phone's
                // strip in the middle of the screen; a phone's column is its screen width either way.
                }.frame(maxWidth: 680).padding(.horizontal, 20).padding(.bottom, 28).frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear { loadForms() }
            // App Store captures only (multi.avatar): the opened profile editor whole in view, so neither of its edges sits in a
            // fading edge or under the title. A phone's editor fills the menu, so the card is centred. An iPad has room for the
            // whole open Start & learn section: it sits low (90 %), so the editor ends above the bottom fade and the next
            // section's buttons stay below the screen's edge (centred, "New friendly game" showed half in the fade, run
            // 51797223659). A task, not onChange: it also runs when the menu appears after the editor was opened (Run Check
            // 51778662676: the Hebrew capture on the smallest iPhone never scrolled).
            .task(id: section) {
                guard section == "profile", StoreScreenshotScene.name == "multi.avatar" else { return }
                let pad = UIDevice.current.userInterfaceIdiom == .pad
                let target = pad ? MPStoreScreenshot.avatarSection : MPStoreScreenshot.avatarAnchor
                // Again after the opened editor and a slow first launch have settled (one Hebrew capture stayed at the top).
                for delay in [400, 800, 1_300] as [UInt64] {
                    guard (try? await Task.sleep(nanoseconds: delay * 1_000_000)) != nil else { return }
                    reader.scrollTo(target, anchor: pad ? UnitPoint(x: 0.5, y: 0.9) : .center)
                }
            }
        }
    }
    private func loadForms() {
        guard !formsLoaded else { return }
        formsLoaded = true
        let prefs = model.preferences
        friendlyTable = prefs.tableSize(.friendly); tournamentTable = prefs.tableSize(.tournament)
        friendlyMode = prefs.gameMode(.friendly); tournamentMode = prefs.gameMode(.tournament)
        friendlyTeam = prefs.defaults.bool(forKey: "modern.pong.v2.friendlyTeamPlay")
        tournamentFormat = prefs.knockoutFormat ? .knockout : .roundRobin
        advance = prefs.advance; knockoutCapacity = prefs.knockoutPlayers
        // Android 7254ab2: "Points to win" opens at the value last chosen for the setup page's kind (7 at first).
        formTarget = 7
    }
    /// Android 7254ab2 friendlyOptions / tournamentOptions: the setup page of a new game, its "Points to win" remembered per kind.
    private func openSetup(_ kind: MPSessionKind) {
        if model.openLimitReached(kind) { return }
        section = nil
        formTarget = savedTarget(kind)
        if kind == .friendly { creatingFriendly = true; creatingTournament = false } else { creatingTournament = true; creatingFriendly = false }
    }
    private func closeSetup() { creatingFriendly = false; creatingTournament = false; section = nil }
    private func targetKey(_ kind: MPSessionKind) -> String { "modern.pong.v2.target_" + (kind == .tournament ? "TOURNAMENT" : "FRIENDLY") }
    private func savedTarget(_ kind: MPSessionKind) -> Int {
        let value = model.preferences.defaults.integer(forKey: targetKey(kind))
        return [3, 5, 7].contains(value) ? value : 7
    }
    private func targetBinding(_ kind: MPSessionKind) -> Binding<Int> {
        Binding(get: { formTarget }, set: { formTarget = $0; model.preferences.defaults.set($0, forKey: targetKey(kind)) })
    }
    /// Android 7254ab2 selector titles: bold, 18 pt, at the start edge (the Simple experience keeps its centred headings).
    func formTitle(_ value: String) -> some View {
        Text(value).font(.system(size: 18, weight: .bold)).multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: model.experience == .simple ? .center : .leading)
    }
    /// Android PlayActivity.home: the space the integrated menu painting keeps for its hero (27 % of the height, 168–216 pt).
    private var heroSpace: CGFloat { min(216, max(168, UIScreen.main.bounds.height * 0.27)) }
    private var profileName: String { model.identity?.name ?? MPNames.candidate(0, hebrew: he, character: model.identity?.characterId ?? MPProfileAvatar.defaultCharacter) }
    func expandHeader(_ title: String, open: Bool, blue: Bool = false, fill: Color? = nil, _ perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            HStack {
                // Android cd336d3 ExpandButton: the title's ink on the bar's middle (UI rule 1).
                MPInkText(title, size: 17, weight: .bold, rounded: true).multilineTextAlignment(.leading)
                Spacer()
                if !blue { Text(open ? "−" : "+").font(.system(size: 34, weight: .heavy)).frame(width: 44, height: 48) }
            }.padding(.horizontal, 18).frame(maxWidth: .infinity, minHeight: 64)
        }
        .buttonStyle(.plain).background(fill ?? (blue ? MPStyle.blue : MPStyle.lilac), in: RoundedRectangle(cornerRadius: 18))
        .accessibilityValue(open ? t("Expanded", "מורחב") : t("Collapsed", "מצומצם"))
    }
    var controls: some View {
        VStack(spacing: 14) {
            formTitle(t("Control difficulty", "רמת השליטה"))
            Picker(t("Control difficulty", "רמת השליטה"), selection: $model.level) {
                if model.experience == .simple {
                    Text(t("Beginner", "מתחילים")).tag(MPLevel.beginner)
                    Text(t("Standard", "רגילה")).tag(MPLevel.easy)
                    Text(t("Pro", "מקצועני")).tag(MPLevel.superHard)
                } else {
                    // Android b0cdeb3 PlayActivity `controlValues` 4, 1, 0, 3 with `ControlChoice.title`: Beginner, Starter, Standard, Pro.
                    ForEach(MPControlChoice.values, id: \.self) { value in
                        Text(MPControlChoice.title(value, hebrew: he)).tag(MPLevel.control(value))
                    }
                }
            }.pickerStyle(.segmented).onChange(of: model.level) { _, _ in model.saveControls() }
            Text(controlHint).font(.callout).multilineTextAlignment(model.experience == .simple ? .center : .leading)
                .frame(maxWidth: .infinity, alignment: model.experience == .simple ? .center : .leading)
            if model.experience == .simple {
                HStack { Text(t("Points to win", "נקודות לניצחון")).font(.headline); Spacer(); Picker(t("Points", "נקודות"), selection: $model.target) { ForEach(model.level.targets, id: \.self) { Text(String($0)).tag($0) } }.pickerStyle(.menu).font(.title3.bold()) }
            }
        }
    }
    private var controlHint: String {
        if model.experience == .simple {
            // Android PlayActivity control description (2026-10), one sentence per selected level.
            if model.level.automaticContact { return t("Beginner: move into place for an automatic hit; a small sideways swipe aims it. Opponent skill comes from your chosen house player.", "מתחילים: מזיזים את המחבט למקום לחבטה אוטומטית; החלקה קטנה הצידה מכוונת אותה. יכולת היריב נקבעת לפי שחקן הבית שתבחרו.") }
            return model.level.pro ? t("Pro: precise timing and power. Opponent skill comes from your chosen house player.", "מקצועני: תזמון ועוצמה מדויקים. יכולת היריב נקבעת לפי שחקן הבית שתבחרו.") : t("Standard: tap or swipe; faster swipes add power. Opponent skill comes from your chosen house player.", "רגילה: מקישים או מחליקים; החלקה מהירה מוסיפה עוצמה. יכולת היריב נקבעת לפי שחקן הבית שתבחרו.")
        }
        // Android 7254ab2 createForm: only the selected level is explained (R.string.control_*_only; b0cdeb3 control_starter_only).
        if model.level.automaticContact { return MPText.issue("Beginner: move your paddle to the ball for an automatic return. Swipe left or right to choose a target.") }
        if model.level == .medium { return MPText.issue("Starter: move into reach, then tap or swipe to aim. You have a longer window to return the ball.") }
        return model.level.pro ? MPText.issue("Pro: use a well-timed swipe to control direction and power.")
            : MPText.issue("Standard: move into position, then tap or swipe to return. Faster swipes add power.")
    }
    /// Classic Simple carousel over every house player.
    var carousel: some View {
        VStack(spacing: 16) {
            Text(t("Opponent", "יריב")).font(.headline)
            HStack {
                Button { cycle(-1) } label: { Image(systemName: "chevron.left.circle.fill").font(.system(size: 34)).frame(width: 48, height: 60) }.accessibilityLabel(t("Previous player", "השחקן הקודם"))
                VStack(spacing: 14) {
                    MPAvatar(character: model.selectedPlayer.id, icon: 0).frame(height: 150)
                    Text(model.selectedPlayer.name(hebrew: he)).font(.title2.bold()).padding(.vertical, 6)
                }.frame(maxWidth: .infinity).id(model.selectedPlayer.id)
                    .transition(.asymmetric(insertion: .move(edge: carouselDirection > 0 ? .trailing : .leading).combined(with: .opacity), removal: .move(edge: carouselDirection > 0 ? .leading : .trailing).combined(with: .opacity)))
                    .gesture(DragGesture(minimumDistance: 30).onEnded { if abs($0.translation.width) > abs($0.translation.height) { cycle($0.translation.width < 0 ? 1 : -1) } })
                Button { cycle(1) } label: { Image(systemName: "chevron.right.circle.fill").font(.system(size: 34)).frame(width: 48, height: 60) }.accessibilityLabel(t("Next player", "השחקן הבא"))
            }.clipped().environment(\.layoutDirection, .leftToRight)
            Text(statsLine(model.selectedPlayer.profile)).font(.caption).multilineTextAlignment(.center)
        }
    }
    /// Android HousePlayerPicker stats. The English text follows the catalog key ("Power {0}  ·  Forehand {1}…"), so the four
    /// other languages show Android's catalog translation.
    func statsLine(_ p: MPBot) -> String {
        t("Power \(p.power)  ·  Forehand \(p.forehandSkill)  ·  Backhand \(p.backhandSkill)  ·  Serve \(p.serveSkill)",
          "עוצמה \(p.power) · כף יד \(p.forehandSkill) · גב יד \(p.backhandSkill) · הגשה \(p.serveSkill)")
    }
    private func cycle(_ offset: Int) { carouselDirection = offset; withAnimation(.easeInOut(duration: 0.22)) { model.playerIndex = (model.playerIndex + offset + MPRoster.all.count) % MPRoster.all.count } }
    /// Android HousePlayerPicker: large arrows, swipes and the selected character, skipping `excluded` characters.
    func housePicker(excluded: Set<String>) -> some View {
        let choices = MPRoster.all.filter { !excluded.contains($0.id) }
        let list = choices.isEmpty ? MPRoster.all : choices
        let player = list[((pickerIndex % list.count) + list.count) % list.count]
        return VStack(spacing: 10) {
            HStack {
                // Android 47ad0c9 HousePlayerPicker: larger arrows, centred in their controls.
                Button { carouselDirection = -1; withAnimation(.easeInOut(duration: 0.22)) { pickerIndex -= 1 } } label: { Image(systemName: "chevron.left.circle.fill").font(.system(size: 42)).frame(width: 60, height: 64, alignment: .center) }
                    .foregroundStyle(MPStyle.pink).accessibilityLabel(t("Previous player", "השחקן הקודם"))
                MPAvatar(character: player.id, icon: 0).frame(height: 130).frame(maxWidth: .infinity).id(player.id)
                    .transition(.opacity)
                    .gesture(DragGesture(minimumDistance: 30).onEnded { value in
                        if abs(value.translation.width) > abs(value.translation.height) { withAnimation(.easeInOut(duration: 0.22)) { pickerIndex += value.translation.width < 0 ? 1 : -1 } }
                    })
                Button { carouselDirection = 1; withAnimation(.easeInOut(duration: 0.22)) { pickerIndex += 1 } } label: { Image(systemName: "chevron.right.circle.fill").font(.system(size: 42)).frame(width: 60, height: 64, alignment: .center) }
                    .foregroundStyle(MPStyle.pink).accessibilityLabel(t("Next player", "השחקן הבא"))
            }.environment(\.layoutDirection, .leftToRight)
            Text(player.name(hebrew: he)).font(.title2.bold())
            Text(statsLine(player.profile)).font(.caption).multilineTextAlignment(.center)
        }
    }
    func pickedPlayer(excluded: Set<String>) -> MPHousePlayer {
        let choices = MPRoster.all.filter { !excluded.contains($0.id) }
        let list = choices.isEmpty ? MPRoster.all : choices
        return list[((pickerIndex % list.count) + list.count) % list.count]
    }
    /// Android cd336d3 NicknameRow (owner's report 16.2): the ‹ › arrows (56 wide) sit on both sides of the nickname, 8 pt from it;
    /// only when the character's widest nickname does not fit between them do they move below it (76 wide, 32 pt apart, the
    /// earlier layout). The widest of all the character's nicknames decides, so browsing does not jump. The arrows keep their
    /// left / right order in both reading directions (they browse a list); the name's letters share the arrows' middle.
    private var nicknameRow: some View {
        let count = nicknameCount
        // Android 0e834a7: the nickname as it is shown ("ברק בכתר"; the stored one stays "Flare בכתר" for the online rules).
        let shown = MPNames.shown(MPNames.candidate(nicknameIndex, hebrew: he, character: avatarCharacter))
        let font = UIFont.systemFont(ofSize: UIFontMetrics.default.scaledValue(for: 21), weight: .bold)
        let names = (0..<count).map { MPNames.shown(MPNames.candidate($0, hebrew: he, character: avatarCharacter)) } + [shown]
        let widths = names.map { ($0 as NSString).size(withAttributes: [.font: font]).width }
        let widest = names[widths.indices.max { widths[$0] < widths[$1] } ?? names.count - 1]
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: MPNicknameLayout.gap) {
                nicknameArrow(-1, width: MPNicknameLayout.arrowBeside)
                ZStack {
                    // The widest nickname, invisible, gives the row its width (Android `widest + 4`).
                    Text(widest).font(.system(size: 21, weight: .bold)).lineLimit(1).fixedSize().padding(.horizontal, 2).hidden()
                    MPInkText(shown, size: 21, weight: .bold).lineLimit(1)
                        .environment(\.layoutDirection, MPText.rtl ? .rightToLeft : .leftToRight)
                }
                .frame(minHeight: 48).frame(maxWidth: .infinity)
                nicknameArrow(1, width: MPNicknameLayout.arrowBeside)
            }
            VStack(spacing: 6) {
                MPInkText(shown, size: 21, weight: .bold).multilineTextAlignment(.center).frame(minHeight: 48).frame(maxWidth: .infinity)
                    .environment(\.layoutDirection, MPText.rtl ? .rightToLeft : .leftToRight)
                HStack(spacing: 32) {
                    nicknameArrow(-1, width: MPNicknameLayout.arrowBelow)
                    nicknameArrow(1, width: MPNicknameLayout.arrowBelow)
                }
            }
        }
        .padding(.vertical, 6).environment(\.layoutDirection, .leftToRight)
    }
    private var nicknameCount: Int { MPRoster.find(avatarCharacter) == nil ? 100 : 10 }
    private func nicknameArrow(_ step: Int, width: CGFloat) -> some View {
        Button { nicknameIndex = (nicknameIndex + nicknameCount + step) % nicknameCount } label: {
            MPInkText(step < 0 ? "‹" : "›", size: 38, weight: .bold).frame(width: width).frame(minHeight: MPNicknameLayout.arrowHeight)
        }
        .foregroundStyle(MPStyle.pink).background(MPStyle.blue, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityLabel(step < 0 ? t("Previous nickname", "הכינוי הקודם") : t("Next nickname", "הכינוי הבא"))
    }
    private var profileEditor: some View {
        card {
            Text(t("Choose a nickname", "בחרו כינוי")).font(.title3.bold())
            nicknameRow
            Text(t("Choose a playful name. Character names match your avatar. A number is added only if the name is already taken.", "בחרו כינוי חמוד. שם הדמות הוא חלק מהכינוי. מספר יתווסף רק אם הכינוי כבר תפוס.")).font(.footnote)
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            Text(t("Choose your avatar", "בחרו את הדמות שלכם")).font(.title3.bold())
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                ForEach(MPRoster.all) { player in
                    Button { avatarCharacter = player.id; profileSaved = false } label: {
                        // iOS (Run Check 51778662676): "Bouncy Bob" ended in "…" on the smallest iPhone; the name shrinks a little instead.
                        VStack { MPAvatar(character: player.id, icon: 0).frame(height: 64); Text(player.name(hebrew: he)).font(.caption).lineLimit(1).minimumScaleFactor(0.75) }
                            .padding(4).background(avatarCharacter == player.id ? MPStyle.mint : .clear, in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain)
                }
            }
            Text(t("Or choose an icon", "או בחרו סמל")).font(.headline)
            // iOS (store screenshot review): where each icon keeps 48 pt (a 6.9" iPhone, an iPad) the six share one row, 56 pt
            // high, so the open editor fits whole on a large phone's home; narrower phones keep Android's two rows of three (64 pt).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    ForEach(0..<MPNames.icons.count, id: \.self) { index in iconChoice(index, height: 56).frame(minWidth: 48) }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                    ForEach(0..<MPNames.icons.count, id: \.self) { index in iconChoice(index, height: 64) }
                }
            }
            // Android 63466d8: the shared 16 pt above Save (was 24) and 16 pt below it.
            action(t("Save nickname & avatar", "שמירת הכינוי והדמות"), color: MPStyle.mint) {
                Task {
                    await model.profile(index: nicknameIndex, avatar: avatarIndex, character: avatarCharacter)
                    if model.error == nil { profileSaved = true }
                }
            }.disabled(!model.connected).padding(.top, MPSpacing.actionTop - gap).padding(.bottom, 16 - gap)
            if profileSaved { Text(t("Nickname and avatar saved", "הכינוי והדמות נשמרו")).font(.callout.bold()) }
        }
    }
    private func iconChoice(_ index: Int, height: CGFloat) -> some View {
        Button { avatarCharacter = ""; avatarIndex = index; profileSaved = false } label: {
            Text(MPNames.icons[index]).font(.system(size: 32)).frame(maxWidth: .infinity, minHeight: height)
                .background(avatarCharacter.isEmpty && avatarIndex == index ? MPStyle.mint : .white, in: RoundedRectangle(cornerRadius: 14))
        }.buttonStyle(.plain).accessibilityLabel(avatarName(index))
    }
    /// Android PlayActivity.avatarNames: the spoken names of the six icons (`MPNames.icons` order).
    func avatarName(_ index: Int) -> String {
        let englishNames = ["Cat", "Fox", "Panda", "Frog", "Tiger", "Penguin"]
        let hebrewNames = ["חתול", "שועל", "פנדה", "צפרדע", "טיגריס", "פינגווין"]
        let i = min(max(index, 0), englishNames.count - 1)
        return he ? hebrewNames[i] : MPText.t(englishNames[i])
    }
    /// Android 7254ab2 tournamentOptions: joining a tournament by code, below its settings on the setup page.
    private var tournamentJoin: some View {
        card {
            formTitle(t("Room code", "קוד חדר"))
            TextField(t("6-character code", "קוד בן 6 תווים"), text: joinBinding(.tournament)).textInputAutocapitalization(.characters).autocorrectionDisabled()
                .font(.title3.bold()).multilineTextAlignment(.center).textFieldStyle(.roundedBorder).environment(\.layoutDirection, .leftToRight)
            // Android 63466d8: no space below the code field, the shared 16 pt above Join room.
            action(t("Join room", "הצטרפות לחדר"), color: MPStyle.blue) { Task { await model.join(.tournament, joinCodes[MPSessionKind.tournament.rawValue] ?? "") } }
                .padding(.top, MPSpacing.actionTop - gap)
        }
    }
    /// Android 7254ab2 PlayActivity.tournamentOptions: the tournament settings with "Create room", then joining by code. The
    /// header arrow returns home; the redundant bottom Cancel is gone.
    private var tournamentOptions: some View {
        ScrollView {
            VStack(spacing: gap) {
                createForm(.tournament, settingsOnly: true)
                tournamentJoin
            }.frame(maxWidth: 560).padding(.horizontal, 20).padding(.bottom, 28).frame(maxWidth: .infinity)
        }.scrollDismissesKeyboard(.interactively)
    }
    /// Android 7254ab2 PlayActivity.friendlyOptions: the friendly game's form on its own page.
    private var friendlyOptions: some View {
        ScrollView {
            VStack(spacing: gap) {
                createForm(.friendly)
            }.frame(maxWidth: 560).padding(.horizontal, 20).padding(.bottom, 28).frame(maxWidth: .infinity)
        }.scrollDismissesKeyboard(.interactively)
    }
    /// Android PlayActivity.createForm (5c1aa4d).
    @ViewBuilder private func createForm(_ kind: MPSessionKind, settingsOnly: Bool = false) -> some View {
        let tournament = kind == .tournament
        let table = tournament ? tournamentTable : friendlyTable
        let team = !tournament && friendlyTeam && table > 2
        card {
            Text(tournament ? t("Invite friends with the code and add house players to the same tournament.", "הזמינו חברים באמצעות הקוד והוסיפו שחקני בית לאותו טורניר.")
                 : t("Create a game, then share its code with a friend or choose a house player.", "צרו משחק, ואז שתפו את הקוד עם חבר או בחרו שחקן בית."))
                .multilineTextAlignment(tournament ? .center : .leading).frame(maxWidth: .infinity, alignment: tournament ? .center : .leading)
            formTitle(tournament ? t("Players per table", "שחקנים בכל שולחן") : t("Players at the table", "שחקנים סביב השולחן"))
            Picker(tournament ? t("Players per table", "שחקנים בכל שולחן") : t("Players at the table", "שחקנים סביב השולחן"), selection: tableBinding(kind)) {
                if tournament {
                    Text(t("Pairs (classic table)", "זוגות (שולחן קלאסי)")).tag(2)
                    Text(t("Tables of 3 (Y table)", "שולחנות של 3 (Y)")).tag(3)
                    Text(t("Tables of 4 (cross table)", "שולחנות של 4")).tag(4)
                } else {
                    Text(t("2 players · classic table", "2 שחקנים · שולחן קלאסי")).tag(2)
                    Text(t("3 players · Y table", "3 שחקנים · שולחן Y")).tag(3)
                    Text(t("4 players · cross table", "4 שחקנים · שולחן משותף")).tag(4)
                }
            }.pickerStyle(.menu).font(.headline)
            // Android bb8acda: two tournament players use the classic table, which cannot be changed until there are more.
            .disabled(tournament && tournamentTwoPlayers)
            if table > 2 {
                // Game type: tables of 3 or 4 only (a pair always plays the classic game); a friendly game may also be team play.
                formTitle(t("Game type", "סוג המשחק"))
                if tournament {
                    Picker(t("Game type", "סוג המשחק"), selection: modeBinding(kind)) {
                        ForEach(MPGameMode.allCases, id: \.self) { Text($0.title(he)).tag($0) }
                    }.pickerStyle(.segmented)
                } else {
                    Picker(t("Game type", "סוג המשחק"), selection: friendlyTypeBinding) {
                        ForEach(Array(MPGameMode.allCases.enumerated()), id: \.offset) { Text($0.element.title(he)).tag($0.offset) }
                        Text(t("Team play", "משחק קבוצתי")).tag(MPGameMode.allCases.count)
                    }.pickerStyle(.segmented)
                }
                // Android 47ad0c9: explanations follow the reading direction.
                Text(team ? t("Teammates share a score. There is no individual elimination.", "לחברי הקבוצה יש ניקוד משותף. אין הדחה אישית.")
                     : (tournament ? tournamentMode : friendlyMode).explanation(he)).font(.footnote).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            if team {
                // Android 84008a8 (final QA, item 6): the same size as the game type's help line right above it (14).
                Text(t("Two against one or two against two. Choose the players and your teammate on the next screen.", "שניים מול אחד או שניים מול שניים. במסך הבא בוחרים שחקנים וחבר קבוצה."))
                    .font(.system(size: 14)).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                // Android 63466d8: 16 pt above each action.
                action(t("Play with house players", "משחק עם שחקני בית"), color: MPStyle.mint) { model.openJourney(.teams, players: table) }
                    .padding(.top, MPSpacing.actionTop - gap)
                action(t("Create or join an online team game", "יצירה או הצטרפות למשחק קבוצתי ברשת"), color: MPStyle.mint) { model.openTeams(players: table) }
                    .padding(.top, MPSpacing.actionTop)
            } else {
                ordinaryForm(kind, table: table, settingsOnly: settingsOnly)
            }
        }
        .onAppear { if tournament { keepTwoPlayersPaired() } }
        .onChange(of: tournamentTwoPlayers) { _, _ in if tournament { keepTwoPlayersPaired() } }
    }
    /// Android bb8acda showChoices: the tournament's chosen number of players (round robin, or a knockout within its limit).
    private var tournamentTotal: Int {
        tournamentFormat == .knockout ? min(knockoutCapacity, tournamentTable == 2 ? MPKnockout.maxPairPlayers : MPKnockout.maxPlayers) : capacity
    }
    private var tournamentTwoPlayers: Bool { tournamentTotal == 2 }
    /// Android bb8acda: choosing two players selects (and remembers) the classic table.
    private func keepTwoPlayersPaired() {
        guard tournamentTwoPlayers, tournamentTable != 2 else { return }
        tournamentTable = 2
        model.preferences.setTableSize(.tournament, 2)
    }
    /// The form below the game type: everything except team play's two entries.
    @ViewBuilder private func ordinaryForm(_ kind: MPSessionKind, table: Int, settingsOnly: Bool) -> some View {
        let tournament = kind == .tournament
        Group {
            if tournament { tournamentChoices(table) }
            controls
            formTitle(t("Points to win", "נקודות לניצחון"))
            Picker(t("Points to win", "נקודות לניצחון"), selection: targetBinding(kind)) { ForEach([3, 5, 7], id: \.self) { Text(String($0)).tag($0) } }.pickerStyle(.segmented)
            if tournament { Text(t("Choose your house players on the next screen.", "במסך הבא בחרו את שחקני הבית.")).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading) }
            if !model.online {
                Text(t("Online rooms are not set up in this version yet, so this game is created on this phone with house players.", "חדרים מקוונים עדיין לא זמינים בגרסה הזו, לכן המשחק נוצר בטלפון הזה עם שחקני בית."))
                    .font(.footnote).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            if !model.hasSpace(kind) {
                Text(tournament ? t("You have three open tournaments. Finish or leave one before creating another.", "יש לכם שלושה טורנירים פתוחים. סיימו או עזבו אחד מהם לפני יצירת טורניר נוסף.")
                     : t("You have three open games. Choose Finish in one of Your games to make room for a new one.", "יש לכם שלושה משחקים פתוחים. בחרו סיום באחד מהמשחקים שלכם כדי לפנות מקום למשחק חדש."))
                    .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            // Android 7254ab2: a green Create. Android 63466d8: 16 pt above it (after a text, or after the points selector's 8 pt).
            action(tournament ? t("Create room", "יצירת חדר") : t("Create game", "יצירת משחק"), color: MPStyle.mint) { createRoom(kind) }
                .disabled(!model.connected || model.busy)
                .padding(.top, MPSpacing.actionTop - gap + (tournament || !model.online || !model.hasSpace(kind) ? 0 : 8))
            if !settingsOnly && !tournament {
                MPXDivider()
                formTitle(t("Or join with a code", "או הצטרפו באמצעות קוד"))
                HStack {
                    TextField(t("6-character code", "קוד בן 6 תווים"), text: joinBinding(kind)).textInputAutocapitalization(.characters).autocorrectionDisabled()
                        .font(.title3.bold()).multilineTextAlignment(.center).textFieldStyle(.roundedBorder).environment(\.layoutDirection, .leftToRight)
                    Button(t("Join", "הצטרפות")) { Task { await model.join(kind, joinCodes[kind.rawValue] ?? "") } }
                        .font(.headline).padding(14).background(MPStyle.lilac, in: RoundedRectangle(cornerRadius: 14)).disabled(model.busy)
                }
            }
        }
    }
    /// The friendly game type as an index: the game modes, then team play.
    private var friendlyTypeBinding: Binding<Int> {
        Binding(get: { friendlyTeam ? MPGameMode.allCases.count : (MPGameMode.allCases.firstIndex(of: friendlyMode) ?? 0) }, set: { value in
            if value >= MPGameMode.allCases.count {
                friendlyTeam = true
            } else {
                friendlyTeam = false
                friendlyMode = MPGameMode.allCases[value]
                model.preferences.setGameMode(.friendly, friendlyMode)
            }
            model.preferences.defaults.set(friendlyTeam, forKey: "modern.pong.v2.friendlyTeamPlay")
        })
    }
    @ViewBuilder private func tournamentChoices(_ table: Int) -> some View {
        formTitle(t("Tournament format", "שיטת הטורניר"))
        Picker(t("Tournament format", "שיטת הטורניר"), selection: Binding(get: { tournamentFormat }, set: { tournamentFormat = $0; model.preferences.knockoutFormat = $0 == .knockout })) {
            ForEach(MPTournamentFormat.allCases, id: \.self) { Text($0.title(he)).tag($0) }
        }.pickerStyle(.segmented)
        if tournamentFormat == .knockout {
            let limit = table == 2 ? MPKnockout.maxPairPlayers : MPKnockout.maxPlayers
            // Android selector "Players" (catalog key) with its value.
            Stepper(t("Players", "שחקנים") + ": \(min(knockoutCapacity, limit))",
                    value: Binding(get: { min(knockoutCapacity, limit) }, set: { knockoutCapacity = $0; model.preferences.knockoutPlayers = $0 }), in: 2...limit).font(.headline)
            if tournamentTwoPlayers { pairHelp }
            Text(table == 2 ? t("Pairs are drawn each round (a random bye when the number is odd); winners go through.", "בכל סיבוב מוגרלים זוגות (כשהמספר אי־זוגי, מישהו עולה בהגרלה ללא משחק); המנצחים עולים.")
                 : t("Any number of players: every round is split into tables of 4 and 3 (a table of 2 only when there is no other way, like 5 = 3 + 2). The players going through play the next round, until one champion is left.", "כל מספר של שחקנים: כל סיבוב מתחלק לשולחנות של 4 ושל 3 (שולחן של 2 רק כשאין ברירה, כמו 5 = 3 + 2). מי שעולים משחקים בסיבוב הבא, עד שנשאר אלוף אחד."))
                .font(.footnote).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            if table > 2 {
                // Android 47ad0c9: "Players advancing from each table", Top one / Top two, without numbering.
                formTitle(t("Players advancing from each table", "שחקנים שעולים מכל שולחן"))
                Picker(t("Players advancing from each table", "שחקנים שעולים מכל שולחן"), selection: Binding(get: { advance }, set: { advance = $0; model.preferences.advance = $0 })) {
                    Text(t("Top one", "המקום הראשון")).tag(1)
                    Text(t("Top two", "שני הראשונים")).tag(2)
                }.pickerStyle(.segmented)
                Text(advanceHelp).font(.footnote).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            Stepper(t("Players", "שחקנים") + ": \(capacity)", value: $capacity, in: 2...8).font(.headline)
            if tournamentTwoPlayers { pairHelp }
            // Android bb8acda: the group-table explanation is hidden for pairs.
            if table != 2 {
                Text(t("Tables of 3 or 4: every two players share at least one table and everyone plays about the same number of tables. Places earn points: 1st 3, 2nd 2, 3rd 1, 4th 0.", "שולחנות של 3 או 4: כל שני שחקנים נפגשים לפחות בשולחן אחד וכולם משחקים כמעט אותו מספר שולחנות. נקודות לפי מקום: ראשון 3, שני 2, שלישי 1, רביעי 0."))
                    .font(.footnote).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            formTitle(t("Play the whole schedule", "משחקים את כל התוכנית"))
            Picker(t("Play the whole schedule", "משחקים את כל התוכנית"), selection: $legs) { Text(t("Once", "פעם אחת")).tag(1); Text(t("Twice", "פעמיים")).tag(2) }.pickerStyle(.segmented)
            Stepper(t("Standings points per win (pairs)", "נקודות בטבלה לכל ניצחון (זוגות)") + ": \(winPoints)", value: $winPoints, in: 1...5).font(.headline)
        }
    }
    /// Android bb8acda `tournament-pair-help` (no catalog row: English outside Hebrew on Android; iOS translates it, MPTextIOS).
    private var pairHelp: some View {
        Text(t("Two players use the classic table.", "שני שחקנים משחקים בשולחן הקלאסי.")).font(.footnote)
            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
    }
    private var advanceHelp: String {
        if advance != 2 { return t("Only the table's winner goes through.", "רק המקום הראשון בכל שולחן עולה.") }
        if tournamentMode == .elimination { return t("The table plays until two players are left; both go through.", "משחקים עד שנשארים שני שחקנים בשולחן, ושניהם עולים.") }
        return t("The winner and the runner-up go through. A tie for second place is settled by a one-point tie-break.", "המקום הראשון והמקום השני עולים. תיקו על המקום השני מוכרע בשובר שוויון של נקודה אחת.")
    }
    private func tableBinding(_ kind: MPSessionKind) -> Binding<Int> {
        Binding(get: { kind == .tournament ? tournamentTable : friendlyTable }, set: { value in
            if kind == .tournament { tournamentTable = value } else { friendlyTable = value }
            model.preferences.setTableSize(kind, value)
        })
    }
    private func modeBinding(_ kind: MPSessionKind) -> Binding<MPGameMode> {
        Binding(get: { kind == .tournament ? tournamentMode : friendlyMode }, set: { value in
            if kind == .tournament { tournamentMode = value } else { friendlyMode = value }
            model.preferences.setGameMode(kind, value)
        })
    }
    private func joinBinding(_ kind: MPSessionKind) -> Binding<String> {
        Binding(get: { joinCodes[kind.rawValue] ?? "" }, set: { joinCodes[kind.rawValue] = String($0.uppercased().prefix(6)) })
    }
    private func createRoom(_ kind: MPSessionKind) {
        let tournament = kind == .tournament
        let table = tournament ? tournamentTable : friendlyTable
        let mode = tournament ? tournamentMode : friendlyMode
        let format: MPTournamentFormat = tournament ? tournamentFormat : .roundRobin
        let limit = table == 2 ? MPKnockout.maxPairPlayers : MPKnockout.maxPlayers
        let players = format == .knockout ? min(knockoutCapacity, limit) : capacity
        let target = formTarget
        Task {
            // Android sends a friendly room legs 1 and win points 3 (its form has no such selectors).
            let roomLegs = kind == .friendly ? 1 : legs
            let roomWin = kind == .friendly ? 3 : winPoints
            await model.create(kind, capacity: players, legs: roomLegs, winPoints: roomWin, target: target, format: format,
                               tableSize: table, gameMode: mode, advance: advance)
            if model.error == nil { section = nil; creatingTournament = false; creatingFriendly = false }
        }
    }
    /// Android PlayActivity.history: "Saved games (n)" / "Saved tournaments (n)" (84008a8: no colon), newest first. 7254ab2: both open on the same
    /// purple, their entries are white, and an empty list cannot be opened (it shows no + / − either).
    private func roomSection(_ kind: MPSessionKind) -> some View {
        let key = kind.path
        let entries = model.rooms.filter { $0.kind == kind }.sorted { $0.createdAt > $1.createdAt }
        let open = expanded.contains(key) && !entries.isEmpty
        let title = (kind == .friendly ? t("Saved games", "משחקים שמורים") : t("Saved tournaments", "טורנירים שמורים")) + " (\(entries.count))"
        let fill: Color = open ? Color(red: 241 / 255, green: 224 / 255, blue: 251 / 255) : Color.clear
        return VStack(spacing: open ? gap : 0) {
            expandHeader(title, open: open, blue: entries.isEmpty, fill: MPXMenu.saved) { if !entries.isEmpty { toggle(key) } }
            if open {
                ForEach(entries) { s in
                    // Android 63466d8: every entry is a PlayActivity.button, 16 pt below the header or entry above it.
                    Button { section = nil; model.enter(s) } label: {
                        Text(roomTitle(s)).font(.headline).frame(maxWidth: .infinity, minHeight: 64)
                    }.buttonStyle(.plain).background(Color.white, in: RoundedRectangle(cornerRadius: 15)).padding(.top, MPSpacing.actionTop)
                }
            }
        }
        .padding(open ? 14 : 0)
        .background(fill, in: RoundedRectangle(cornerRadius: 18))
    }
    /// Android RoomBook.title.
    func roomTitle(_ s: MPSession) -> String { (s.kind == .tournament ? t("Tournament", "טורניר") : t("Friendly game", "משחק ידידות")) + " (\(s.code))" }

    // ---- classic match screen ---------------------------------------------------------------------------------------------
    private var game: some View {
        VStack(spacing: 0) {
            if model.crossScene != nil { crossMatchScreen } else { classicMatchScreen }
        }
    }
    /// Android e7fb968/0a88c47 PrivateMatchActivity classic screen: the rotate button (phones) beside the score, one in-game tip
    /// (never the camera tip: this screen has no camera button), the game notice, and a status whose wrapped lines never start
    /// with "·" (MPMatchText.separated). Android 5d4719b (v36 owner): in landscape the court takes the whole screen, centred with
    /// bigger players (MPScene's strip plan), and one strip at the top holds the tools, the status and the score line (MPXStrip).
    private var classicMatchScreen: some View {
        GeometryReader { geo in
            if geo.size.width > geo.size.height, let scene = model.scene {
                ZStack(alignment: .topLeading) {
                    classicCourt(scene).frame(width: geo.size.width, height: geo.size.height)
                    MPXStrip(size: geo.size, tools: classicTools, toolbar: { classicToolbar },
                             spec: MPXStripSpec(status: MPXStripStatus(text: gameStatus, size: 16, alignment: .center),
                                                score: MPXStripScore(text: MPMatchText.score(model.childScore, model.opponentScore)), court: scene),
                             notice: MPXGameNotice.shared)
                }
            } else {
                VStack(spacing: 0) {
                    HStack {
                        Text(model.identity.map { MPNames.shown($0.name) } ?? t("You", "אתם")).lineLimit(1); Spacer(); Text(MPMatchText.score(model.childScore, model.opponentScore)).font(.title.bold()).monospacedDigit(); Spacer(); Text(opponentName).lineLimit(1)
                        if MPOrientationChoice.honoured { MPXRotateTool(fill: Color(red: 29 / 255, green: 112 / 255, blue: 176 / 255)).frame(width: 48) }
                    }.font(.headline).padding(.horizontal, 18).padding(.vertical, 8)
                    if model.session == nil {
                        Button { openGameSettings() } label: { Label(t("Settings", "הגדרות"), systemImage: "gearshape.fill").font(.headline).padding(10) }
                    }
                    if let scene = model.scene {
                        classicCourt(scene)
                            .overlay(alignment: .bottom) { Text(MPMatchText.separated(gameStatus)).font(.callout.bold()).multilineTextAlignment(.center).padding(10).background(.ultraThinMaterial, in: Capsule()).padding(.bottom, 8).allowsHitTesting(false) }
                    }
                }
                // Portrait: nothing over the court (MPXStrip sets the landscape strip).
                .onAppear { model.scene?.strip(keepOut: [], scores: nil); MPXGameNotice.shared.slot = nil }
            }
        }
        .overlay { MPXGameNoticeView(notice: MPXGameNotice.shared) }
        .mpGameOrientation()
    }
    private func classicCourt(_ scene: MPScene) -> some View {
        SpriteView(scene: scene).id(ObjectIdentifier(scene))
            .accessibilityLabel(t("Table tennis court. Your side is at the bottom. Beginner automatically hits when your paddle is in place. Other levels use taps or swipes.", "מגרש פינג פונג. הצד שלכם בתחתית. במתחילים מציבים את המחבט והוא חובט אוטומטית. ברמות האחרות מקישים או מחליקים כדי לחבוט."))
            .background(MPXLandscapeTipProbe(id: ObjectIdentifier(scene), cameraButton: false, active: { !model.paused }))
    }
    private func openGameSettings() { if !model.paused { model.togglePause() }; showGameSettings = true }
    /// The classic landscape strip's tools (Android `viewTools`: the rotate button on a phone): rotate and, in a game outside a
    /// room, Settings (the portrait screen's Settings button).
    private var classicTools: Int { (MPOrientationChoice.honoured ? 1 : 0) + (model.session == nil ? 1 : 0) }
    @ViewBuilder private var classicToolbar: some View {
        if MPOrientationChoice.honoured { MPXRotateTool(fill: Color(red: 29 / 255, green: 112 / 255, blue: 176 / 255)) }
        if model.session == nil {
            MPXTool(symbol: "gearshape.fill", label: t("Settings", "הגדרות"), fill: Color(red: 48 / 255, green: 72 / 255, blue: 99 / 255)) { openGameSettings() }
        }
    }
    private var opponentName: String {
        if let s = model.session, let m = model.fixture { return s.participants[m.a == model.userID ? m.b : m.a]?.name(hebrew: he) ?? "" }; return model.selectedPlayer.name(hebrew: he)
    }
    /// Android PrivateMatchActivity status: a room match is prefixed with the knockout stage and its control level.
    private var gameStatus: String {
        guard let s = model.session, let m = model.fixture else { return gameStatusText }
        let prefix = (s.knockout ? model.matchStage(s, m) + " · " : "") + MPControlChoice.title(s.difficulty, hebrew: he) + " · "
        // Android 84008a8 PrivateMatchActivity: the opponent's name isolated in the reader's direction inside the status.
        return prefix + model.classicRoomStatus(MPMatchText.inText(opponentName))
    }
    private var gameStatusText: String {
        if model.paused { return t("Paused", "המשחק מושהה") }
        switch model.status {
        case "WAITING": return t("Waiting for the other player to return…", "ממתינים לחזרת השחקן השני…")
        case "TAP_SERVE": return t("Tap a point on the table to aim your serve", "געו בנקודה בשולחן כדי לכוון את ההגשה")
        case "SWIPE_SERVE": return t("Swipe forward through the ball to serve", "החליקו קדימה דרך הכדור כדי להגיש")
        case "RETURN_BALL": return t("Return the ball", "החזירו את הכדור")
        case "AUTO_HINT": return t("Move your paddle to the ball on your side. It hits automatically!", "הזיזו את המחבט אל הכדור בצד שלכם. החבטה אוטומטית!")
        case "NET_FAULT": return t("The ball hit the net", "הכדור פגע ברשת")
        case "OUT_FAULT": return t("The ball landed outside", "הכדור נחת בחוץ")
        case "SECOND_BOUNCE": return t("Two bounces — point", "שתי קפיצות — נקודה")
        case "INVALID_SERVE": return t("The serve must bounce on both sides", "ההגשה חייבת לקפוץ בשני הצדדים")
        default: return t("Tap to return · Swipe diagonally to aim", "נגיעה להחזרה · החלקה באלכסון לכיוון")
        }
    }
    private var gameSettings: some View {
        NavigationStack { ScrollView { VStack(spacing: 18) {
            if model.practice {
                Text(t("Minik level", "הרמה של מיניק")).font(.headline)
                Picker(t("Minik level", "הרמה של מיניק"), selection: $model.practiceLevel) {
                    Text(t("Beginner", "מתחילים")).tag(MPLevel.beginner)
                    Text(t("Easy", "קלה")).tag(MPLevel.easy); Text(t("Medium", "בינונית")).tag(MPLevel.medium)
                    Text(t("Hard", "קשה")).tag(MPLevel.hard); Text(t("Super hard", "סופר קשה")).tag(MPLevel.superHard)
                }.pickerStyle(.menu).font(.title3.bold())
                Text(t("Beginner hits automatically when your paddle is in place. Easy, Medium and Hard use forgiving taps and diagonal swipes. Super hard requires precise swipes.", "במתחילים המחבט חובט אוטומטית כשהוא במקום. קל, בינוני וקשה משתמשים בנגיעות ובהחלקות אלכסוניות סלחניות. סופר קשה דורש החלקות מדויקות.")).multilineTextAlignment(.center)
            } else { controls }
            action(t("Start a new game", "התחלת משחק חדש")) { model.startSingle(practice: model.practice); showGameSettings = false }
            action(t("Continue game", "המשך המשחק"), color: MPStyle.mint) { showGameSettings = false }
        }.padding(24) }.navigationTitle(t("Settings", "הגדרות")).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .topBarLeading) { backButton { showGameSettings = false } } } }
    }

    // ---- classic guide (Simple experience) ----------------------------------------------------------------------------------
    private var guide: some View {
        GeometryReader { geometry in
            let landscape = geometry.size.width > geometry.size.height
            Group {
                if landscape { HStack(spacing: 8) { guideCourt; ScrollView { guideControls }.frame(width: min(350, geometry.size.width * 0.46)) } }
                else { VStack(spacing: 8) { if model.scene != nil { guideCourt.frame(maxHeight: geometry.size.height * 0.48) }; ScrollView { guideControls } } }
            }.padding(.horizontal, 12).padding(.bottom, 12)
        }
    }
    @ViewBuilder private var guideCourt: some View {
        if let scene = model.scene { SpriteView(scene: scene).id(ObjectIdentifier(scene)).clipShape(RoundedRectangle(cornerRadius: 16)).allowsHitTesting(model.tutorialPhase == .attempt) }
        else { Image("mpx_minik_motion_ready").resizable().scaledToFit().frame(maxHeight: 220).accessibilityHidden(true) }
    }
    private var guideControls: some View {
        VStack(spacing: 12) {
            Text("\(model.tutorialStep.rawValue + 1) / \(MPTutorialStep.allCases.count)").font(.caption.bold())
            Text(model.tutorialStep.title(he)).font(.title3.bold()).multilineTextAlignment(.center)
            Text(model.tutorialStep.instruction(he)).font(.callout).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if model.tutorialPhase == .demonstration || model.tutorialPhase == .attempt {
                Text(model.tutorialPhase == .demonstration ? t("Watch how it’s done", "צפו איך עושים את זה") : t("Your turn!", "עכשיו תורכם!"))
                    .font(.headline).foregroundStyle(MPStyle.pink).multilineTextAlignment(.center)
            }
            if model.tutorialPhase == .feedback {
                Label(guideFeedback, systemImage: model.tutorialSuccess ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill").font(.headline).foregroundStyle(model.tutorialSuccess ? Color.green : MPStyle.pink)
            }
            action(t("Show me", "הראו לי"), color: MPStyle.lilac) { model.tutorialStart(demo: true) }
            action(model.tutorialPhase == .feedback ? t("Try again", "נסו שוב") : t("Try it yourself", "נסו בעצמכם"), color: MPStyle.mint) { model.tutorialStart(demo: false) }
            if model.tutorialPhase == .explanation || model.tutorialPhase == .feedback { action(t("Next", "הבא")) { model.tutorialNext() } }
            action(t("To the game", "למשחק")) { model.guideToGame() }
            Toggle(t("Don’t show the guide automatically", "לא להציג את ההדרכה באופן אוטומטי"), isOn: $model.skipGuide).font(.callout).padding(.vertical, 8)
        }.padding(.horizontal, 4).padding(.bottom, 12)
    }
    private var guideFeedback: String {
        if model.tutorialStep == .autoReturn {
            return model.tutorialSuccess ? t("Great positioning! Your paddle hit automatically and returned the ball to Minik.", "מיקום מצוין! המחבט חבט אוטומטית והחזיר את הכדור למיניק.") :
                t("Move your paddle into the incoming ball’s path on your side. You can get there early and lift your finger; no tap timing is needed.", "הזיזו את המחבט למסלול הכדור בצד שלכם. אפשר להגיע מוקדם ולהרים את האצבע — אין צורך לתזמן הקשה.")
        }
        return model.tutorialSuccess ? t("Well done! The ball landed in the right area.", "כל הכבוד! הכדור נחת באזור הנכון.") : t("Try again. Watch the timing and where the ball lands.", "נסו שוב. שימו לב לתזמון ולמקום שבו הכדור נוחת.")
    }
    private var help: some View {
        NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 22) {
            Text(t("Serve", "הגשה")).font(.title2.bold())
            Text(t("Tap any point on the table to aim your serve. The first bounce is on your side; the second is on the opponent’s side.", "געו בכל נקודה בשולחן כדי לכוון אליה את ההגשה. הקפיצה הראשונה בצד שלכם והשנייה בצד היריב."))
            Text(t("Return and aim", "החזרה וכיוון")).font(.title2.bold())
            Text(t("Tap when the ball reaches your paddle for a forgiving return that keeps its natural sideways direction. Swipe diagonally forward and left or right to choose the landing side, including a wide cross-table shot.", "געו כשהכדור מגיע למחבט כדי להחזיר בסלחנות ולשמור על כיוון התנועה לצדדים. החליקו באלכסון קדימה ושמאלה או ימינה כדי לבחור את צד הנחיתה, גם לקצה הנגדי של השולחן."))
            Text(t("Beginner, Standard and Pro", "מתחילים, שליטה רגילה ומקצוענים")).font(.title2.bold())
            Text(t("Beginner is the default: move the paddle into the ball’s path and it hits automatically. Standard allows taps and forgiving diagonal swipes. Pro requires precise swipe timing, direction and power. House players have their own power, forehand, backhand and serve skills.", "מתחילים היא ברירת המחדל: מזיזים את המחבט למסלול הכדור והוא חובט אוטומטית. שליטה רגילה מאפשרת נגיעות והחלקות אלכסוניות סלחניות. שליטת מקצוענים דורשת דיוק בתזמון, בכיוון ובעוצמה. לכל שחקן בית כישורים משלו בעוצמה, בכף יד, בגב יד ובהגשה."))
        }.padding(24) }.navigationTitle(t("How to play", "איך משחקים")).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .topBarLeading) { backButton { showHelp = false } } } }
    }

    // ---- results ----------------------------------------------------------------------------------------------------------
    private var result: some View {
        ScrollView { VStack(spacing: 24) {
            // A room match shows its result card over the court instead (roomResultCard).
            if let result = model.result {
                Image(systemName: result.won ? "trophy.fill" : "hand.thumbsup.fill").font(.system(size: 72)).foregroundStyle(result.won ? .orange : MPStyle.pink).padding(.top, 32)
                Text(result.won ? t("You won!", "ניצחתם!") : t("Good game!", "משחק טוב!")).font(.largeTitle.bold())
                Text("\(result.playerPoints) – \(result.opponentPoints)").font(.system(size: 46, weight: .bold, design: .rounded)).environment(\.layoutDirection, .leftToRight)
                action(t("Back", "חזרה"), color: MPStyle.mint) { model.back() }
            }
        }.frame(maxWidth: 540).padding(24).frame(maxWidth: .infinity) }
    }
    /// A finished room match: its room and fixture while the result shows.
    private var roomResult: (MPSession, MPFixture)? {
        guard model.route == .result, let s = model.session, let m = model.fixture else { return nil }
        return (s, m)
    }
    /// Android PrivateMatchActivity result (1dbfe33 MatchResultDialog, 47ad0c9) over the court: who won, every player in their
    /// seat colour with their score in finishing order, the table's final duel, and its actions (5375378): a completed friendly
    /// game whose other players are all house players offers a green "Play again" with a pink Menu beside it; otherwise one light
    /// blue action, "Back to tournament" for a tournament fixture, Menu for a friendly game.
    ///
    /// Android df0d02f (v36 round, online elimination): the rows, points and winner come from `MPResultCard`, the same on every
    /// phone. A player who went out of an elimination table while its final duel is still played sees "Final duel in progress"
    /// with the duel's two players (no winner yet); the card is drawn from the live room, so it becomes the same final card as the
    /// duel's players see when the duel ends. The card follows the screen's orientation (MPXResultCard lays out for its size).
    private func roomResultCard(_ s: MPSession, _ fixture: MPFixture) -> some View {
        let m = s.matches[fixture.id] ?? fixture
        func name(_ id: String) -> String { s.participants[id]?.name(hebrew: he) ?? "?" }
        let card = MPResultCard.of(s, m)
        var note = ""
        if let duel = card.duel {
            if duel.phase == .finished { note = t("Final duel: ", "קרב גמר: ") + MPMatchText.result(name(duel.a), duel.scoreA, duel.scoreB, name(duel.b)) }
            else if card.duelOpen {
                note = MPMatchText.pair(name(duel.a), name(duel.b)) + "\n" + t("The result appears here when the duel ends.", "התוצאה תופיע כאן בסיום הקרב.")
            } else { note = t("Final duel: ", "קרב גמר: ") + MPMatchText.pair(name(duel.a), name(duel.b)) }
        }
        let close = s.kind == .tournament ? t("Back to tournament", "חזרה לטורניר") : t("Menu", "תפריט")
        let title: String
        if card.duelOpen { title = t("Final duel in progress", "קרב הגמר מתקיים עכשיו") }
        else if let winner = card.winner, winner == model.userID { title = MPResultWords.youWon() }
        else if let winner = card.winner, let champion = s.participants[winner] { title = MPResultWords.winner(champion.name(hebrew: he), houseCharacter: champion.bot?.characterId) }
        else { title = t("Match finished", "המשחק הסתיים") }
        let again = MPFriendlyRematch.available(s, uid: model.userID)
        return MPXResultCard(title: title,
                             rows: card.lines.map { MPXResultRow(name: name($0.id), score: $0.score, winner: $0.id == card.winner,
                                                                 color: MPXSeatColor.argb(m.players.firstIndex(of: $0.id) ?? 0)) },
                             primary: again ? MPXResultCard.Action(title: t("Play again", "לשחק שוב"), color: 0xff83dfad, close: { model.closeResult(replay: true) })
                                 : MPXResultCard.Action(title: close, color: 0xffa6dcff, close: { model.closeResult() }),
                             secondary: again ? MPXResultCard.Action(title: close, close: { model.closeResult() }) : nil,
                             note: note)
    }
}

/// Android PlayActivity `button` / `mainMenuButton` (PongButton on `surface(colour, 15)`, a FamilySkyDrawable): a raised face
/// with a darker lower edge, sinking while pressed. The label's ink, centred in the label's own frame (MPButtonLabel), is moved
/// onto the middle of the raised face above that edge (Android PongFace.target, `copyFaceBounds`; UI rule 1), not the whole
/// button's middle.
struct MPRaisedFace: ButtonStyle {
    let color: UInt32
    var cornerRadius: CGFloat = 15
    /// The ARGB of the home rows' faces (the Start & learn blue, the Play green, the Advanced yellow); nil for any other colour.
    static func argb(_ face: Color) -> UInt32? {
        if face == MPXMenu.learn { return 0xffb8d9ff }
        if face == MPStyle.green { return 0xff58bd8c }
        if face == MPXMenu.advanced { return 0xffffe082 }
        return nil
    }
    /// How far the label moves (down positive) so the middle of its frame is the middle of the raised face.
    static func faceShift(_ size: CGSize, cornerRadius: CGFloat, pressed: Bool, pixel: CGFloat) -> CGFloat {
        let face = FamilyKit.SkyLook.faceRect(size: size, radius: cornerRadius, panel: false, pressed: pressed, pixel: pixel)
        return face.height > 0 ? face.midY - size.height / 2 : 0
    }
    func makeBody(configuration: Configuration) -> some View {
        MPRaisedFaceBody(label: configuration.label, pressed: configuration.isPressed, color: color, cornerRadius: cornerRadius)
    }
}
private struct MPRaisedFaceBody<Label: View>: View {
    let label: Label
    let pressed: Bool
    let color: UInt32
    let cornerRadius: CGFloat
    @Environment(\.displayScale) private var displayScale
    @State private var size = CGSize.zero
    var body: some View {
        label
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .offset(y: MPRaisedFace.faceShift(size, cornerRadius: cornerRadius, pressed: pressed, pixel: 1 / max(displayScale, 1)))
            .background(FamilyKit.SkySurface(color: color, cornerRadius: cornerRadius, pressed: pressed))
            .contentShape(Rectangle())
    }
}

enum MPStyle {
    static let mint = Color(red: 185 / 255, green: 244 / 255, blue: 220 / 255)
    static let blue = Color(red: 184 / 255, green: 217 / 255, blue: 1)
    static let lilac = Color(red: 232 / 255, green: 220 / 255, blue: 1)
    static let ink = Color(red: 40 / 255, green: 45 / 255, blue: 78 / 255)
    static let pink = Color(red: 233 / 255, green: 30 / 255, blue: 99 / 255)
    static let bar = Color(red: 48 / 255, green: 72 / 255, blue: 99 / 255)
    /// Android "Learn how to play" button (255, 224, 130).
    static let yellow = Color(red: 1, green: 224 / 255, blue: 130 / 255)
    /// Android 47ad0c9 PongButton: every green action has the more saturated #58BD8C face.
    static let green = Color(red: 0x58 / 255, green: 0xbd / 255, blue: 0x8c / 255)
    /// Android `0xffff5ba6`: tournament round sections and the winner panel.
    static let rose = Color(red: 1, green: 0x5b / 255, blue: 0xa6 / 255)
    /// Android PongHudText outline (47ad0c9): a navy edge for white text over the bright sunset.
    static let outline = Color(red: 20 / 255, green: 45 / 255, blue: 92 / 255)
}
/// Android PongSpacing (63466d8): the fixed gap above a form action on every screen size. Android's room and form buttons keep a
/// 12 pt bottom margin; with the 12 pt stack spacing standing for it, an action after another action or a card is
/// `actionTop` below the spacing, and one after a text `actionTop - gap`.
enum MPSpacing {
    static let actionTop: CGFloat = 16
    /// Android PongSpacing.DIALOG_BUTTON_DP (84008a8, final QA of the v36 round, item 17.2): one height for every raised button
    /// in a dialog or card over the screen (result cards, guide cards, pickers, confirmations): the grown-ups check's 56.
    static let dialogButton: CGFloat = 56
}
struct MPAvatar: View {
    let character: String; let icon: Int
    var body: some View {
        Group {
            // Android BotPortrait (5c1aa4d): the character's first standing pose.
            if let pose = MPXPortrait.image(character) { Image(uiImage: pose).resizable().scaledToFit() }
            else if character == "minik" { Image("mpx_minik_motion_ready").resizable().scaledToFit() }
            else if let image = Self.image(character) { Image(uiImage: image).resizable().scaledToFit() }
            else { Text(MPNames.icons[max(0, icon) % MPNames.icons.count]).font(.system(size: 48)) }
        }.accessibilityHidden(true)
    }
    private static var cache: [String: UIImage] = [:]
    private static func image(_ id: String) -> UIImage? {
        if let value = cache[id] { return value }
        guard !id.isEmpty, MPRoster.find(id) != nil, let cg = UIImage(named: "mp_bot_" + id)?.cgImage,
            let cropped = cg.cropping(to: CGRect(x: 0, y: 0, width: CGFloat(cg.width / 4), height: CGFloat(cg.height / 2))) else { return nil }
        let value = UIImage(cgImage: cropped); cache[id] = value; return value
    }
}

/// Android LocalizedActivity.safeContent(illustrated = true): a night-to-sand gradient under modern_surround,
/// filling the whole screen (aspect fill instead of Android's stretch, so the art keeps its proportions).
struct MPIllustratedBackground: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(colors: [Color(red: 17 / 255, green: 29 / 255, blue: 57 / 255),
                                        Color(red: 29 / 255, green: 71 / 255, blue: 86 / 255),
                                        Color(red: 218 / 255, green: 182 / 255, blue: 119 / 255)],
                               startPoint: .top, endPoint: .bottom)
                Image("mp_modern_surround").resizable().scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height).clipped()
            }
        }
        .accessibilityHidden(true)
    }
}
