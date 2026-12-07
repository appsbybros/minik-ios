import SwiftUI
import UIKit

// Android GameView.kt and PongOrientationHint.kt (MinikCrossPong e7fb968, 2039041, 0a88c47): the camera button's choice, the
// rotate button's choice (game screens follow the phone or a remembered orientation, menus stay portrait), the in-game tips and
// the short notice that shows them. Their es/ar/hi/nl rows are in MPTextCatalog (`cameraV36`).

private func viewText(_ en: String, _ he: String) -> String { MPText.t(en, he, MPText.language == "he") }

/// Android `CameraChoice`: false = the whole table (default), true = the follow camera, remembered for every game screen and
/// table size (`MPPreferences.crossCloseCamera`, Android `cross/close_camera`).
enum MPCameraChoice {
    /// What tapping the button does next (its label).
    static func action(_ on: Bool) -> String { on ? viewText("Whole table", "כל השולחן") : viewText("Follow camera", "מצלמה עוקבת") }
    /// Android `icon`: ic_view_mode (whole table next) or ic_camera (follow camera next).
    static func symbol(_ on: Bool) -> String { on ? "camera.viewfinder" : "camera.fill" }
    static func notice(_ on: Bool) -> String {
        on ? viewText("Follow camera: bigger courts that follow the ball. You always see who sends it to you.",
                      "מצלמה עוקבת: מגרשים גדולים יותר שעוקבים אחרי הכדור. תמיד רואים מי שולח אליכם את הכדור.")
           : viewText("Whole table: every player in view.", "כל השולחן: כל השחקנים במסך.")
    }
    /// Android `announce`: a 3.5 s notice after the button was tapped.
    @MainActor static func announce(_ on: Bool) { MPXGameNotice.shared.show(notice(on), seconds: 3.5) }
}

/// Android `OrientationChoice`: game screens follow the phone until the player taps the rotate button; then that choice is kept
/// for every game, also when the phone's rotation lock is on. Menus stay in portrait.
///
/// iOS: `MinikAppDelegate` returns `supported` for Multi Ping Pong; each game screen counts itself in with `.mpGameOrientation()`.
/// The choice is honoured on iPhone only. On iPad (Android: smallest width 600 dp and up, where a fixed orientation letterboxes
/// the game) every screen follows the real window, there is no rotate button and no rotate tip.
@MainActor enum MPOrientationChoice {
    static let follow = 0, landscape = 1, portrait = 2
    /// Android `honoured`.
    static var honoured: Bool { UIDevice.current.userInterfaceIdiom == .phone }
    private static var games = 0
    /// The interface orientations the app allows now (Android `requestedOrientation`).
    static var supported: UIInterfaceOrientationMask {
        if !honoured { return .all }
        if games <= 0 { return .portrait }
        switch MPPreferences().gameOrientation {
        case landscape: return .landscape
        case portrait: return .portrait
        default: return .allButUpsideDown
        }
    }
    /// Android `game(a)` / `menu(a)`: a game screen appears or goes away.
    static func enterGame() { games += 1; apply() }
    static func leaveGame() { games = max(0, games - 1); apply() }
    /// Android `landscape(a)`: the interface is wider than tall now.
    static var isLandscape: Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else { return false }
        return scene.effectiveGeometry.interfaceOrientation.isLandscape
    }
    /// Android `toggle`: the other orientation, remembered for every game.
    static func toggle() {
        guard honoured else { return }
        MPPreferences().gameOrientation = isLandscape ? portrait : landscape
        apply()
    }
    static func action(landscape: Bool) -> String {
        landscape ? viewText("Turn to portrait", "מעבר למצב אנכי") : viewText("Turn to landscape", "מעבר למצב אופקי")
    }
    /// Asks every window scene to re-read `supported` and to turn into it (also with the rotation lock on).
    static func apply() {
        Task { @MainActor in
            let mask = supported
            for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
                for window in scene.windows { window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations() }
                scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { _ in }
            }
        }
    }
}

/// Counts a game screen in for `MPOrientationChoice` while it is shown.
private struct MPGameOrientationModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .onAppear { MPOrientationChoice.enterGame() }
            .onDisappear { MPOrientationChoice.leaveGame(); MPXGameNotice.shared.hide() }
    }
}
extension View {
    /// A game screen: it may turn to landscape (MPOrientationChoice); menus stay portrait on iPhone.
    func mpGameOrientation() -> some View { modifier(MPGameOrientationModifier()) }
}

/// Android rotate button (`ic_rotate`, OrientationChoice.action): only where the choice is honoured (iPhone). Its label says
/// what the next tap does; an iPhone in landscape has a compact vertical size class.
struct MPXRotateTool: View {
    let fill: Color
    var tint: Color = .white
    @Environment(\.verticalSizeClass) private var vertical
    var body: some View {
        MPXTool(symbol: "rotate.right", label: MPOrientationChoice.action(landscape: vertical == .compact), fill: fill, tint: tint) {
            MPOrientationChoice.toggle()
        }
    }
}

/// Android `GameTips`: one short tip when a game screen opens, in turn, each at most twice in the app's lifetime.
enum MPGameTips {
    enum Tip: Int, CaseIterable {
        case landscape, camera, assist, sound
        /// Android `Tip.name` (the preference key).
        var name: String { ["LANDSCAPE", "CAMERA", "ASSIST", "SOUND"][rawValue] }
        var en: String {
            switch self {
            case .landscape: return "Tip: turn the phone sideways or tap the rotate button to play in landscape with a bigger table."
            case .camera: return "Tip: the camera button switches between the whole table and a closer camera that follows the ball."
            case .assist: return "Tip: need more time? Turn on Ball assistance in Settings: the camera zooms in and the ball slows down as it comes to you."
            case .sound: return "Tip: you can turn off the menu music or the game sounds in Settings."
            }
        }
        var he: String {
            switch self {
            case .landscape: return "טיפ: אפשר לסובב את הטלפון או להקיש על כפתור הסיבוב כדי לשחק במצב אופקי עם שולחן גדול יותר."
            case .camera: return "טיפ: כפתור המצלמה מחליף בין מבט על כל השולחן לבין מצלמה קרובה שעוקבת אחרי הכדור."
            case .assist: return "טיפ: צריכים עוד זמן? הפעילו בהגדרות את „עזרה בקבלת הכדור”: המצלמה מתקרבת והכדור מאט כשהוא מגיע אליכם."
            case .sound: return "טיפ: אפשר לכבות בהגדרות את המוזיקה בתפריט או את צלילי המשחק."
            }
        }
        var text: String { viewText(en, he) }
    }
    static let maxEach = 2
    /// The next tip after `last` (an ordinal, -1 = none yet) that is still useful and under its limit, or nil.
    static func next(_ shown: [Tip: Int], last: Int, landscape: Bool, assistOn: Bool, rotateButton: Bool = true, cameraButton: Bool = true) -> Tip? {
        let all = Tip.allCases
        for step in 1...all.count {
            let index = ((last + step) % all.count + all.count) % all.count
            let tip = all[index]
            if (shown[tip] ?? 0) >= maxEach { continue }
            if tip == .landscape && (landscape || !rotateButton) { continue }
            if tip == .camera && !cameraButton { continue }
            if tip == .assist && assistOn { continue }
            return tip
        }
        return nil
    }
    /// The next tip for this game screen (not yet recorded: see `record`); `cameraButton` = false on a screen without the camera
    /// button (the classic game), which never gets the tip that names it.
    @MainActor static func peek(_ preferences: MPPreferences, landscape: Bool, cameraButton: Bool = true) -> Tip? {
        let assistOn = preferences.receptionZoom || preferences.receptionSlow
        var shown: [Tip: Int] = [:]
        for tip in Tip.allCases { shown[tip] = preferences.gameTipShows(tip.name) }
        return next(shown, last: preferences.lastGameTip, landscape: landscape, assistOn: assistOn, rotateButton: MPOrientationChoice.honoured,
                    cameraButton: cameraButton)
    }
    /// Counts `tip` as shown (only a tip that was really shown uses up one of its `maxEach` showings).
    static func record(_ preferences: MPPreferences, _ tip: Tip) {
        preferences.setGameTipShows(tip.name, preferences.gameTipShows(tip.name) + 1)
        preferences.lastGameTip = tip.rawValue
    }
}

/// Android `GameNotice`: a short notice over the game (tips, camera changes). It wraps to as many lines as the text needs and
/// never takes touches, so play continues under it. Portrait: 96 pt above the bottom (MPXGameNoticeView). Android 5d4719b
/// (v36 owner: in landscape nothing but the strip covers the court): in landscape it takes the strip status's place for its few
/// seconds (MPXStrip, `slot`; the status returns after), at a smaller size if needed (15 pt down to 11 pt), or is not shown at
/// all: `show` returns false, so a tip that does not fit is not counted as seen (it waits for a later game).
@MainActor final class MPXGameNotice: ObservableObject {
    static let shared = MPXGameNotice()
    @Published private(set) var text: String?
    /// The notice on screen is in the strip's status place (Android `coverStatus`).
    @Published private(set) var inStrip = false
    /// Android `MatchSceneLayout.noticeSlot`: the landscape strip status's box, set by MPXStrip while it is on screen (nil in
    /// portrait and off the game screens).
    var slot: CGSize?
    private var serial = 0
    @discardableResult func show(_ text: String, seconds: Double) -> Bool {
        let landscape = MPOrientationChoice.isLandscape || slot != nil
        if landscape {
            guard let slot, MPXStripText.fitInBox(text, Double(slot.width), Double(slot.height), base: MPXStripText.noticeSize,
                                                  floor: MPXStripText.noticeFloor, bold: false).fits else { return false }
        }
        serial += 1
        let mine = serial
        inStrip = landscape
        self.text = text
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard let self, self.serial == mine else { return }
            self.text = nil
            self.inStrip = false
        }
        return true
    }
    /// Android `hide` and `orientation(landscape)`: the notice goes away (the screen turned or closed); the status returns.
    func hide() { serial += 1; if text != nil { text = nil }; if inStrip { inStrip = false } }
}

/// Where a game screen shows `MPXGameNotice` (Android: 96 dp above the bottom, centred, at most 520 dp wide).
struct MPXGameNoticeView: View {
    /// `MPXGameNotice.shared`.
    @ObservedObject var notice: MPXGameNotice
    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            ZStack(alignment: .bottom) {
                Color.clear
                if !wide, !notice.inStrip, let text = notice.text {
                    Text(text).font(.system(size: 15)).foregroundStyle(.white).multilineTextAlignment(.center)
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .frame(maxWidth: 520)
                        .background(Color(red: 0x16 / 255, green: 0x28 / 255, blue: 0x3a / 255).opacity(0xee / 255), in: RoundedRectangle(cornerRadius: 18))
                        .environment(\.layoutDirection, MPText.rtl ? .rightToLeft : .leftToRight)
                        .padding(.horizontal, 24).padding(.bottom, 96)
                        .transition(.opacity)
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: notice.text)
            // Android `GameNotice.orientation`: a notice placed for the other orientation goes away when the screen turns.
            .onChange(of: wide) { _, landscape in if notice.text != nil && notice.inStrip != landscape { notice.hide() } }
        }
        .allowsHitTesting(false)
    }
}
