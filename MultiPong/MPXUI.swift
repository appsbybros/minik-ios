import SwiftUI
import SpriteKit
import AVFoundation

// Shared presentation of Multi Ping Pong 5c1aa4d: the menu sections and links (Android FamilyMenu), the sunset scenery
// (SunsetTerrace), the match layout and toolbar (MatchSceneLayout / MatchToolbar), whole-body portraits (BotPortrait), the team
// celebration (TeamVictoryView), the reception assistance switches (ReceptionSettings) and the quiet menu music (PongMenuMusic).

/// Android FamilyMenu colours.
enum MPXMenu {
    static let learn = Color(red: 0xb8 / 255, green: 0xd9 / 255, blue: 1)
    static let play = Color(red: 0xb9 / 255, green: 0xf4 / 255, blue: 0xdc / 255)
    static let saved = Color(red: 0xe8 / 255, green: 0xdc / 255, blue: 1)
    static let advanced = Color(red: 1, green: 0xe0 / 255, blue: 0x82 / 255)
    static let link = Color(red: 0x28 / 255, green: 0x69 / 255, blue: 0xbd / 255)
    static let ink = Color(red: 0x28 / 255, green: 0x2d / 255, blue: 0x4e / 255)
    /// Team and journey pages (Android `0xff173e56`).
    static let deepInk = Color(red: 0x17 / 255, green: 0x3e / 255, blue: 0x56 / 255)
    static let cyan = Color(red: 0xb8 / 255, green: 0xee / 255, blue: 0xe4 / 255)
    static let gold = Color(red: 0xb8 / 255, green: 0xd9 / 255, blue: 1)
    static let mint = Color(red: 189 / 255, green: 244 / 255, blue: 231 / 255)
    static let pink = Color(red: 233 / 255, green: 30 / 255, blue: 99 / 255)
    static let panel = Color(red: 0xf4 / 255, green: 0xf8 / 255, blue: 0xfc / 255)
    static let status = Color(red: 14 / 255, green: 31 / 255, blue: 57 / 255).opacity(195 / 255)
    static let hud = Color(red: 0x19 / 255, green: 0x30 / 255, blue: 0x4a / 255).opacity(0xd0 / 255)
}

/// Android `CrossCourt.SEAT_COLORS[seat % 4]` (the same values as `CrossScene.seatColors`) as opaque ARGB: result names and
/// tournament table scores (Android 47ad0c9).
enum MPXSeatColor {
    static let values: [UInt32] = [0xffb73578, 0xff2570cd, 0xff22c55e, 0xfffacc15]
    static func argb(_ seat: Int) -> UInt32 { values[((seat % values.count) + values.count) % values.count] }
}

/// Android PongOrientationHint / LandscapeTipSession (MinikCrossPong 7254ab2): "You can also play in landscape." at most once a
/// run and three times in the app's lifetime, shared by every match screen. It is never shown once a match was played in landscape
/// this run, nor while the match is not running (paused or finished). Replaces the old wider-view promise.
@MainActor final class MPXLandscapeTip {
    static let shared = MPXLandscapeTip()
    static let lifetimeLimit = 3
    static let key = "pong_orientation_tip.shows"
    private(set) var playedLandscape = false
    private(set) var shown = false
    func observe(landscape: Bool) { if landscape { playedLandscape = true } }
    func claim(active: Bool, totalShows: Int = 0) -> Bool {
        if !active || playedLandscape || shown || totalShows >= MPXLandscapeTip.lifetimeLimit { return false }
        shown = true
        return true
    }
    /// The lifetime count is kept in `defaults`; a skipped notice does not use up the budget.
    func claimCounted(active: Bool, defaults: UserDefaults = .standard) -> Bool {
        let count = max(0, defaults.integer(forKey: MPXLandscapeTip.key))
        guard claim(active: active, totalShows: count) else { return false }
        defaults.set(count + 1, forKey: MPXLandscapeTip.key)
        return true
    }
    static var message: String { MPText.issue("You can also play in landscape.") }
    /// Android e7fb968 `LandscapeTipSession.claimTip`: one in-game tip (MPGameTips) per app run.
    func claimTip() -> Bool {
        if shown { return false }
        shown = true
        return true
    }
    /// Android `PongOrientationHint.tipIsLandscape`: the notice on screen is the landscape tip (it goes once the game turns).
    var tipIsLandscape = false
}

/// Android PongOrientationHint.show (e7fb968, 0a88c47): one in-game tip per app run (landscape play, the camera button, ball
/// assistance, sound settings: MPGameTips), each at most twice, 1.2 s after the game is on screen and running (checked every 0.5 s,
/// at most 30 times), shown for 7 s by MPXGameNotice. `cameraButton` = false on a screen without the camera button (the classic
/// game). It also records a match played in landscape this run, and a landscape tip goes once the game turns.
struct MPXLandscapeTipProbe: View {
    let id: ObjectIdentifier
    var cameraButton = true
    let active: () -> Bool
    var body: some View {
        GeometryReader { geo in
            Color.clear
                .onAppear { observe(geo.size) }
                .onChange(of: geo.size) { _, size in observe(size) }
                .task(id: id) {
                    // App Store captures (StoreScreenshotScene) show the game itself: no tip covers the players.
                    if StoreScreenshotScene.name != nil { return }
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    var tries = 0
                    while !Task.isCancelled {
                        observe(geo.size)
                        if MPXLandscapeTip.shared.shown { return }
                        if UIApplication.shared.applicationState == .active && active() { break }
                        tries += 1
                        if tries >= 30 { return }
                        try? await Task.sleep(nanoseconds: 500_000_000)
                    }
                    try? await Task.sleep(nanoseconds: 1_200_000_000)
                    if Task.isCancelled || UIApplication.shared.applicationState != .active || !active() { return }
                    guard MPXLandscapeTip.shared.claimTip() else { return }
                    let preferences = MPPreferences()
                    let landscape = MPXLandscapeTip.shared.playedLandscape || MPOrientationChoice.isLandscape
                    if let tip = MPGameTips.peek(preferences, landscape: landscape, cameraButton: cameraButton),
                       MPXGameNotice.shared.show(tip.text, seconds: 7) {
                        MPGameTips.record(preferences, tip)
                        MPXLandscapeTip.shared.tipIsLandscape = tip == .landscape
                    }
                }
        }
    }
    private func observe(_ size: CGSize) {
        guard active() else { return }
        let wide = size.width > size.height
        MPXLandscapeTip.shared.observe(landscape: wide)
        if wide && MPXLandscapeTip.shared.tipIsLandscape { MPXLandscapeTip.shared.tipIsLandscape = false; MPXGameNotice.shared.hide() }
    }
}

/// Android FamilyMenu.section: a coloured, collapsible menu group whose open state is remembered by its title.
struct MPXSection<Content: View>: View {
    let title: String
    let color: Color
    let preferences: MPPreferences
    let defaultOpen: Bool
    @ViewBuilder let content: () -> Content
    @State private var open: Bool?
    var body: some View {
        let shown = open ?? preferences.menuSection(title, default: defaultOpen)
        VStack(spacing: 8) {
            Button {
                let next = !shown
                open = next
                preferences.setMenuSection(title, next)
            } label: {
                HStack {
                    Text(title).font(.system(size: 21, weight: .bold)).foregroundStyle(MPXMenu.ink)
                    Spacer()
                    Text(shown ? "−" : "+").font(.system(size: 26, weight: .bold)).foregroundStyle(MPXMenu.ink).frame(width: 42, height: 48)
                }.frame(minHeight: 54).padding(.horizontal, 6).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel(title + (shown ? ", −" : ", +"))
            if shown { VStack(spacing: 12) { content() }.padding(.bottom, 8) }
        }
        .padding(.horizontal, 10).padding(.vertical, 4)
        .background(color, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(color, lineWidth: 2))
    }
}

/// Android FamilyMenu.link: a quiet underlined link on a light backing.
struct MPXLink: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 17, weight: .bold)).underline().foregroundStyle(MPXMenu.link)
                .multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 48).padding(.horizontal, 12).padding(.vertical, 8)
                .background(Color(red: 0xf7 / 255, green: 0xfb / 255, blue: 1).opacity(0xee / 255), in: RoundedRectangle(cornerRadius: 8))
        }.buttonStyle(.plain)
    }
}

/// Android FamilyTournamentUi.divider: a dashed line between creating and joining.
struct MPXDivider: View {
    var body: some View {
        GeometryReader { geo in
            Path { p in p.move(to: CGPoint(x: 0, y: 1)); p.addLine(to: CGPoint(x: geo.size.width, y: 1)) }
                .stroke(Color(red: 0x78 / 255, green: 0x92 / 255, blue: 0xad / 255), style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
        }.frame(height: 2).padding(.horizontal, 8).padding(.vertical, 24).accessibilityHidden(true)
    }
}

/// Android SunsetTerrace: the evening terrace behind matches and room screens, or (menu) the integrated menu painting. Aspect
/// fill, top aligned, over the night-to-sand gradient of LocalizedActivity.
struct MPXSunsetBackground: View {
    var menu = false
    var body: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height
            let name = menu ? (landscape ? "mpx_menu_landscape" : "mpx_menu_portrait") : (landscape ? "mpx_sunset_landscape" : "mpx_sunset_portrait")
            ZStack(alignment: .top) {
                LinearGradient(colors: [Color(red: 17 / 255, green: 29 / 255, blue: 57 / 255), Color(red: 29 / 255, green: 71 / 255, blue: 86 / 255),
                                        Color(red: 218 / 255, green: 182 / 255, blue: 119 / 255)], startPoint: .top, endPoint: .bottom)
                if let image = UIImage(named: name) {
                    let scale = max(proxy.size.width / max(1, image.size.width), proxy.size.height / max(1, image.size.height))
                    Image(uiImage: image).resizable().frame(width: image.size.width * scale, height: image.size.height * scale)
                        .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top).clipped()
                }
            }
        }.accessibilityHidden(true)
    }
}

/// iOS (store screenshot review, 2026-12-25): a soft light band behind the status bar over the home painting, so the dark clock,
/// date and battery stay readable over its palms and bright sky (the iPad's status bar is thin and sits right on the fronds). It
/// covers the status bar and fades out just below it; it never takes a touch.
struct MPXStatusBand: View {
    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                LinearGradient(stops: [.init(color: .white.opacity(0.62), location: 0), .init(color: .white.opacity(0.42), location: 0.55),
                                       .init(color: .white.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
                    // The status bar's own height (at most 34: a phone's taller safe area also holds the camera, not text), and a
                    // 16 pt fade under it that stays above the home title.
                    .frame(height: min(geo.safeAreaInsets.top, 34) + 16)
                Spacer(minLength: 0)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Android MatchSceneLayout + MatchToolbar (5c1aa4d, 2039041, 5d4719b). Portrait: the toolbar row (up to 8 tools in one row), the
/// status and the court; each screen's status keeps a fixed number of lines (Android `fixedPortraitStatusLines`, 4 by default), so
/// a changing message never resizes the court and never moves the table (2039041). Landscape (5d4719b, v36 owner): the court takes
/// the whole screen and one thin strip at the top holds everything else (MPXStrip: the tools, the status as one paragraph from
/// `strip`, the scores); the court keeps its table and players clear of the strip (`MPXStripCourt.strip`: CrossScene's corner fit
/// and camera keep-out, MPScene's strip plan). The same court keeps its engine and input across a rotation.
struct MPXMatchLayout<Tools: View, Status: View, Court: View>: View {
    let tools: Int
    /// The landscape strip's status, score line and court (Android: the status view, `matchScore` and ReservedArea).
    let strip: MPXStripSpec
    @ViewBuilder let toolbar: () -> Tools
    @ViewBuilder let status: (_ wide: Bool) -> Status
    @ViewBuilder let court: () -> Court
    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            Group {
                if wide {
                    ZStack(alignment: .topLeading) {
                        court().frame(width: geo.size.width, height: geo.size.height)
                        MPXStrip(size: geo.size, tools: tools, toolbar: toolbar, spec: strip, notice: MPXGameNotice.shared)
                    }
                } else {
                    let columns = max(1, min(tools, geo.size.width < 300 ? 2 : 8))
                    // iPad (MPXTablet): taller tools at most 2.5 times as wide as tall, in a centred row (not flat strips across
                    // the whole width), and a larger status.
                    let s = MPXTablet.scale(geo.size)
                    let tool = GridItem(s > 1 ? .flexible(maximum: 48 * s * 2.5) : .flexible(), spacing: 4 * s)
                    let grid = LazyVGrid(columns: Array(repeating: tool, count: columns), spacing: 6) { toolbar() }
                        .environment(\.mpxToolHeight, 48 * s)
                        .padding(.horizontal, 2).padding(.vertical, 3)
                    VStack(spacing: 0) { grid; status(false).environment(\.mpxScale, s); court().frame(maxWidth: .infinity, maxHeight: .infinity) }
                        // Portrait: nothing over the court (MPXStrip sets the landscape strip).
                        .onAppear { strip.court?.strip(keepOut: [], scores: nil); MPXGameNotice.shared.slot = nil }
                }
            }
            .overlay { MPXGameNoticeView(notice: MPXGameNotice.shared) }
        }
    }
}

/// A 48 pt toolbar control: an SF Symbol on a coloured, rounded surface; 46 pt in the landscape strip (`mpxToolHeight`).
struct MPXTool: View {
    let symbol: String
    let label: String
    let fill: Color
    var tint: Color = .white
    let action: () -> Void
    @Environment(\.mpxToolHeight) private var toolHeight
    var body: some View {
        Button(action: action) {
            // A taller iPad tool (MPXTablet) gets a symbol as much larger.
            Image(systemName: symbol).font(toolHeight > 48 ? .system(size: 20 * toolHeight / 48, weight: .bold) : .title3.bold())
                .foregroundStyle(tint).frame(maxWidth: .infinity, minHeight: toolHeight, maxHeight: toolHeight)
                .background(fill, in: RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(.plain).accessibilityLabel(label)
    }
}

/// The court with a transparent background over the sunset terrace.
struct MPXCourt: View {
    let scene: CrossScene
    let label: String
    var body: some View {
        SpriteView(scene: scene, options: [.allowsTransparency]).id(ObjectIdentifier(scene))
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel(label)
    }
}

/// Android BotPortrait (5c1aa4d): the character's first standing pose.
struct MPXPortrait: View {
    let character: String
    var body: some View {
        Group {
            if let image = MPXPortrait.image(character) { Image(uiImage: image).resizable().scaledToFit().padding(2) }
            else { MPAvatar(character: character, icon: 0) }
        }.accessibilityHidden(true)
    }
    private static var cache: [String: UIImage] = [:]
    static func image(_ id: String) -> UIImage? {
        if let known = cache[id] { return known }
        guard !id.isEmpty, let raw = MPXPoseAtlas.shared.portrait(id) else { return nil }
        // Android cd336d3 BotPortrait (owner's report 8.1): a neighbouring atlas figure that reaches into this cell's lower edge
        // (Mia: the top of a head between her feet) is cleared; only this character stays.
        let value = MPPortraitCleanup.cleaned(raw)
        cache[id] = value
        return value
    }
}

/// Android TeamVictoryView: the two teammates jump together, then settle into a lasting team portrait among confetti.
struct MPXTeamVictory: View {
    let characters: [String]
    @State private var born = Date()
    var body: some View {
        let art = Array(characters.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }.prefix(2))
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: false)) { timeline in
            let seconds = timeline.date.timeIntervalSince(born)
            Canvas { context, size in
                let motion = !UIAccessibility.isReduceMotionEnabled && seconds < 2.4
                let jump: CGFloat = motion ? CGFloat(max(0, sin(seconds * Double.pi / 0.8))) * size.height * 0.12 : 0
                let colors: [Color] = [Color(red: 1, green: 0xd7 / 255, blue: 0x6a / 255), Color(red: 0xb7 / 255, green: 0x35 / 255, blue: 0x78 / 255),
                              Color(red: 0x36 / 255, green: 0x8d / 255, blue: 0xec / 255), Color(red: 0x4f / 255, green: 0xca / 255, blue: 0xa3 / 255)]
                for i in 0..<36 {
                    let x: CGFloat = size.width * CGFloat(i * 37 % 101) / 101, y: CGFloat = size.height * CGFloat(i * 23 % 103) / 103
                    var piece = context
                    piece.translateBy(x: x, y: y); piece.rotate(by: .degrees(Double(i) * 31))
                    piece.fill(Path(roundedRect: CGRect(x: 0, y: 0, width: 5, height: 10), cornerRadius: 2), with: .color(colors[i % 4].opacity(190 / 255)))
                }
                for (i, id) in art.enumerated() {
                    guard let image = UIImage(named: "mpx_team_" + id) else { continue }
                    let maxH: CGFloat = size.height * 0.79, maxW: CGFloat = size.width / (CGFloat(art.count) + 0.35)
                    let s: CGFloat = min(maxH / image.size.height, maxW / image.size.width)
                    let w = image.size.width * s, h = image.size.height * s
                    let place: CGFloat = art.count == 1 ? 0.5 : (i == 0 ? 0.32 : 0.68)
                    let cx: CGFloat = size.width * place, bottom: CGFloat = size.height * 0.96 - jump
                    context.fill(Path(ellipseIn: CGRect(x: cx - w * 0.27, y: size.height * 0.94, width: w * 0.54, height: size.height * 0.04)),
                                 with: .color(Color(red: 0x13 / 255, green: 0x29 / 255, blue: 0x26 / 255).opacity(0x28 / 255)))
                    context.draw(Image(uiImage: image), in: CGRect(x: cx - w / 2, y: bottom - h, width: w, height: h))
                }
            }
        }
        // iOS (2026-11-10, owner decision): in every app language (MPTextIOS; Android: English or Hebrew).
        .accessibilityLabel(MPText.t("Your teammates celebrate together", "חברי הקבוצה חוגגים יחד", MPText.language == "he"))
    }
}

/// Android ReceptionSettings.add: "Ball assistance ▾" opens three switches and their explanations.
struct MPXReceptionSettings: View {
    let preferences: MPPreferences
    let hebrew: Bool
    @State private var open = false
    @State private var zoom = false
    @State private var slow = false
    @State private var follow = false
    private func tr(_ en: String, _ he: String) -> String { MPText.t(en, he, hebrew) }
    var body: some View {
        VStack(spacing: 8) {
            // Android 7254ab2: a rounded light-blue +/− expander. Android b58f0d5: 16 pt above it; 6fcb446: its label 18 → 19.
            Button { open.toggle() } label: {
                Text((open ? "−  " : "+  ") + tr("Ball assistance", "עזרה בקבלת הכדור")).font(.system(size: 19, weight: .semibold)).foregroundStyle(MPXMenu.deepInk)
                    .multilineTextAlignment(.center).padding(.horizontal, 12).padding(.vertical, 10).frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color(red: 0xc4 / 255, green: 0xe5 / 255, blue: 1), in: RoundedRectangle(cornerRadius: 10))
            }.buttonStyle(.plain).padding(.top, MPSpacing.actionTop)
            if open {
                VStack(alignment: .leading, spacing: 10) {
                    toggle(tr("Zoom in for my return", "מיקוד המצלמה לקראת החבטה שלי"), $zoom) { preferences.receptionZoom = $0 }
                    note(tr("Bring the camera closer as the ball approaches you, then return to the full table.", "המצלמה מתקרבת כשהכדור מגיע אליכם, ואז חוזרת למבט על השולחן."))
                    toggle(tr("Gentle slow motion for my return", "האטה הדרגתית לקראת החבטה שלי"), $slow) { preferences.receptionSlow = $0 }
                    note(tr("Slow the whole game briefly for your return. Online, everyone shares the same pace.", "מאטים לזמן קצר את המשחק לקראת החבטה שלכם. ברשת, כולם משחקים באותה מהירות."))
                    toggle(tr("Zoom in for another player's return (not bots)", "מיקוד המצלמה כששחקן אחר מקבל את הכדור"), $follow) { preferences.receptionFollow = $0 }
                    note(tr("During online play, zoom in when another player receives the ball. Bot turns keep the normal view.", "במשחק מקוון, מתקרבים כששחקן אחר מקבל את הכדור. בתור של שחקן בית המבט נשאר רגיל."))
                    Text(tr("Online players share the same game speed. Each player chooses slow motion for their own return. Camera choices affect only your screen; bots do not trigger zoom.",
                            "במשחק ברשת כולם משחקים באותה מהירות. כל שחקן בוחר אם להאט לקראת החבטה שלו. אפשרויות המצלמה משפיעות רק על המסך שלכם; אין התקרבות לקראת חבטות של בוטים."))
                        .font(.system(size: 15)).foregroundStyle(MPXMenu.deepInk)
                }.padding(.horizontal, 12).padding(.bottom, 12)
            }
        }
        .onAppear { zoom = preferences.receptionZoom; slow = preferences.receptionSlow; follow = preferences.receptionFollow }
    }
    private func toggle(_ title: String, _ value: Binding<Bool>, _ save: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { value.wrappedValue }, set: { value.wrappedValue = $0; save($0) })) {
            Text(title).font(.system(size: 17)).foregroundStyle(MPXMenu.deepInk)
        }.frame(minHeight: 56)
    }
    private func note(_ text: String) -> some View {
        Text(text).font(.system(size: 14)).foregroundStyle(MPXMenu.deepInk).multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 12)
    }
}

/// Android PongMenuMusic: a quiet looping menu remix, only while the menu is shown, the app is active and music is on.
@MainActor final class MPXMenuMusic {
    private var player: AVAudioPlayer?
    func set(_ playing: Bool) {
        guard playing else { player?.pause(); return }
        if player == nil, let data = NSDataAsset(name: "mpx_menu_music")?.data, let made = try? AVAudioPlayer(data: data) {
            made.numberOfLoops = -1; made.volume = 0.22; made.prepareToPlay(); player = made
        }
        if player?.isPlaying == false { player?.play() }
    }
    func stop() { player?.stop(); player = nil }
}

/// Colours of `MPXGuideCard` (Android GuideDialog 47ad0c9, CrossActivity d0bed3b): ink, the blue title, Back #E91E63, the green
/// (#58BD8C) Next, and the light blue (#B8D9FF) of Show me and Learn team play.
enum MPXGuideStyle {
    static let ink = Color(red: 35 / 255, green: 57 / 255, blue: 76 / 255)
    static let heading = Color(red: 29 / 255, green: 112 / 255, blue: 176 / 255)
    static let backFill = Color(red: 233 / 255, green: 30 / 255, blue: 99 / 255)
    static let nextFill = Color(red: 0x58 / 255, green: 0xbd / 255, blue: 0x8c / 255)
    static let blueFill = Color(red: 0xb8 / 255, green: 0xd9 / 255, blue: 1)
}

/// One button of `MPXGuideCard`.
struct MPXGuideAction {
    let title: String
    let fill: Color
    var ink: Color = MPXGuideStyle.ink
    let action: () -> Void
}

/// Android GuideDialog (MinikCrossPong 47ad0c9): a light card with its title, the Minik close (X) artwork at the top end, a
/// paragraph from the reading edge, full-width secondary actions, and Back / Next in one row at the bottom (mirrored for right
/// to left). The X closes at once. Help cards have only the X. Android d0bed3b `navigationCount`: the bottom row holds only the
/// navigation that exists (one action fills it) and is left out without any; b58f0d5: 16 pt above it.
///
/// Android 7a00c49 (v36 final QA: on the "Learn how to play" cards "Try it yourself" and "Show me" sat below the fold): a landscape
/// card is short and wide (at most 760 wide and 620 tall, as Android's window), its title has 6 pt above and below (portrait 10),
/// and the text is whole in its own column where it can be: from 18 pt down to 14 pt (`GuideFit`), and only a text still taller
/// scrolls, fading out over 28 pt at the edge it continues past. The control selector (`extra`) or, without it, the secondary
/// actions take a column beside the text (in the reader's direction; widths 1:1 with the selector, 3:2 for the text without it);
/// with the selector the actions join the bottom row, so the selector has the whole column. Portrait keeps one column.
struct MPXGuideCard: View {
    let title: String
    let message: String
    var actions: [MPXGuideAction] = []
    var back: MPXGuideAction? = nil
    var next: MPXGuideAction? = nil
    /// Android 0b03418 / 84008a8 GuideDialog `extra`: an optional control under the text (the tutorial's control difficulty
    /// selector); on a landscape screen it gets its own column beside the text.
    var extra: AnyView? = nil
    /// A card shown over a court (the guided tour, the match help): in portrait it sits at the bottom of the court.
    var overCourt = false
    let close: () -> Void
    var body: some View {
        // Android `landscape`: the screen wider than tall; here the room the card is shown in.
        // iOS (store screenshot review, as Minik Ping Pong's lesson): what is behind the card is dimmed, as Android's dialog dims
        // it, so no name tag seems to peek out of the card; over a portrait court the card sits at the bottom, with the far player
        // and the table whole above it, instead of cutting through the middle of the court.
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            ZStack {
                Color.black.opacity(0.32).accessibilityHidden(true)
                card(landscape: landscape, room: geo.size)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: overCourt && !landscape ? .bottom : .center)
            }
        }
    }
    private func card(landscape: Bool, room: CGSize) -> some View {
        let side = landscape && (extra != nil || !actions.isEmpty)
        let bottom: [MPXGuideAction] = (side && extra != nil ? actions : []) + [back, next].compactMap { $0 }
        return VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Text(title).font(.system(size: 24, weight: .bold)).foregroundStyle(MPXGuideStyle.heading).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding(.horizontal, 46).padding(.vertical, landscape ? 6 : 10)
                Button(action: close) {
                    Image("minik_close").resizable().scaledToFit().padding(10).frame(width: 48, height: 48)
                }.buttonStyle(.plain).accessibilityLabel(MPText.t("Close", "סגירה", MPText.language == "he"))
            }
            if landscape {
                landscapeBody(side: side).frame(maxHeight: .infinity)
            } else {
                // iOS (as Minik Ping Pong's lesson, store screenshot review): when the card does not fit, only the text and the
                // selector scroll (fading at the edge they continue past); the actions stay whole under them, above Back / Next.
                ViewThatFits(in: .vertical) {
                    content
                    VStack(spacing: 0) {
                        MPXFadingScroll { scrolled.padding(.horizontal, 2).padding(.vertical, 12) }
                        ForEach(actions.indices, id: \.self) { i in button(actions[i]).padding(.top, i == 0 ? 4 : 16) }
                    }
                }
            }
            if !bottom.isEmpty {
                HStack(spacing: 12) {
                    ForEach(bottom.indices, id: \.self) { button(bottom[$0]) }
                }.padding(.top, MPSpacing.actionTop)
            }
        }
        .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 16)
        .frame(maxWidth: landscape ? 760 : 430)
        .frame(height: landscape ? max(0, min(room.height - 24, 620)) : nil)
        .background(Color(red: 1, green: 250 / 255, blue: 242 / 255), in: RoundedRectangle(cornerRadius: 24))
        .shadow(radius: 10).padding(12)
    }
    private var content: some View {
        VStack(spacing: 16) {
            scrolled
            ForEach(actions.indices, id: \.self) { button(actions[$0]) }
        }
        .padding(.horizontal, 2).padding(.vertical, 12)
    }
    /// The text and the selector: what scrolls in a portrait card that does not fit.
    private var scrolled: some View {
        VStack(spacing: 16) {
            messageText(GuideFit.from)
            if let extra { extra }
        }
    }
    private func messageText(_ size: Double) -> some View {
        Text(message).font(.system(size: CGFloat(size))).foregroundStyle(MPXGuideStyle.ink).lineSpacing(3).multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
    }
    /// Landscape: the text column, and beside it (when there is one) the selector or the actions.
    @ViewBuilder private func landscapeBody(side: Bool) -> some View {
        if side {
            GeometryReader { columns in
                let spacing: CGFloat = 16
                let textWidth = max(0, (columns.size.width - spacing) * (extra != nil ? 0.5 : 0.6))
                HStack(alignment: .top, spacing: spacing) {
                    fittedText.frame(width: textWidth)
                    VStack(spacing: 0) {
                        if let extra {
                            MPXFadingScroll { extra.padding(.vertical, 12).padding(.trailing, 8).padding(.leading, 2) }
                        } else {
                            // The actions keep their whole height: only the text scrolls.
                            ForEach(actions.indices, id: \.self) { i in button(actions[i]).padding(.top, i == 0 ? 12 : MPSpacing.actionTop) }
                            Spacer(minLength: 0)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
        } else {
            fittedText
        }
    }
    /// The text whole in its column where it can be (`GuideFit`, 18 pt down to 14 pt); still taller, it scrolls.
    private var fittedText: some View {
        GeometryReader { box in
            let width = max(1, Double(box.size.width) - 4), room = Double(box.size.height) - 24
            let size = GuideFit.size(GuideFit.from, GuideFit.least, GuideFit.step, room) { MPXGuideCard.textHeight(message, $0, width) }
            MPXFadingScroll { messageText(size).padding(.horizontal, 2).padding(.vertical, 12) }
        }
    }
    /// The message's height at `size` points in `width` (the card's 18 pt text with 3 pt between lines).
    static func textHeight(_ text: String, _ size: Double, _ width: Double) -> Double {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 3
        let rect = (text as NSString).boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude),
                                                   options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                   attributes: [.font: UIFont.systemFont(ofSize: CGFloat(size)), .paragraphStyle: style], context: nil)
        return Double(ceil(rect.height))
    }
    private func button(_ item: MPXGuideAction) -> some View {
        Button(action: item.action) {
            // Android 6fcb446 PongButton: word labels one size larger (16 → 17). Android 84008a8: DIALOG_BUTTON_DP 56; cd336d3: the
            // letters' ink on the face's middle.
            MPButtonLabel(item.title, size: 17, weight: .bold).foregroundStyle(item.ink)
                .padding(.vertical, 12).frame(maxWidth: .infinity, minHeight: MPSpacing.dialogButton)
                .background(item.fill, in: RoundedRectangle(cornerRadius: 14))
        }.buttonStyle(.plain)
    }
}

/// Android `setVerticalFadingEdgeEnabled` / `setFadingEdgeLength(28dp)` (GuideDialog 7a00c49): a vertical scroll whose content fades
/// out over 28 pt at an edge it continues past.
struct MPXFadingScroll<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var frame = CGRect.zero
    /// iOS 18+: how far the content continues above and below the visible part, and the visible height (the scroll view's own
    /// geometry). Run Check 51739928082: the content frame read through a preference never arrived, so no edge faded.
    @State private var geometry: [Double] = [0, 0, 0]
    private static var space: String { "mpxFadingScroll" }
    var body: some View {
        GeometryReader { box in
            let height = box.size.height
            let modern = geometry[2] > 0
            let aboveRoom = modern ? geometry[0] : -frame.minY, belowRoom = modern ? geometry[1] : frame.maxY - height
            let above = min(1, max(0, aboveRoom / 28)), below = min(1, max(0, belowRoom / 28))
            let edge = height > 0 ? min(0.5, 28 / height) : 0
            scroll
                .mask {
                    LinearGradient(stops: [.init(color: .black.opacity(1 - above), location: 0), .init(color: .black, location: edge),
                                           .init(color: .black, location: 1 - edge), .init(color: .black.opacity(1 - below), location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                }
        }
    }
    @ViewBuilder private var scroll: some View {
        if #available(iOS 18.0, *) {
            ScrollView { content() }
                .onScrollGeometryChange(for: [Double].self) { g in
                    [Double(g.visibleRect.minY), Double(g.contentSize.height - g.visibleRect.maxY), Double(g.containerSize.height)]
                } action: { _, now in geometry = now }
        } else {
            ScrollView {
                content().background(GeometryReader { inner in
                    Color.clear.preference(key: MPXFadingScrollKey.self, value: inner.frame(in: .named(Self.space)))
                })
            }
            .coordinateSpace(.named(Self.space))
            .onPreferenceChange(MPXFadingScrollKey.self) { frame = $0 }
        }
    }
}
private struct MPXFadingScrollKey: PreferenceKey {
    static let defaultValue = CGRect.zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}

/// A system share sheet for a text.
struct MPXShareSheet: UIViewControllerRepresentable {
    let text: String
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [text], applicationActivities: nil) }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
