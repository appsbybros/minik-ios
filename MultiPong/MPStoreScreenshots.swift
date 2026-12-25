import Foundation

/// App Store captures only: the "App Store screenshots" workflow launches a Simulator build with
/// `-MinikScreenshotScene multi.<scene>`, `pong.play|guide|rival` or `home` and `-MinikOfflineSmoke YES`
/// (see appstore/screenshots.json and `StoreScreenshotScene`). Normal launches never pass these
/// arguments, so nothing here changes the game for players.
@MainActor enum MPStoreScreenshot {
    /// The fixed seed of every captured match: the same house players and the same first rallies.
    static let seed: Int64 = 20_261_024

    /// The open profile editor's card, and the Start & learn section around it: `multi.avatar` centres the card in a phone's
    /// menu (it fits between the menu's 28 pt fading edges on a 6.9" iPhone) and places the whole section low on an iPad.
    static let avatarAnchor = "store-avatar-choice"
    static let avatarSection = "store-avatar-section"
    /// `multi.tournament`: the first table of the first round, scrolled to the top of the room screen.
    static let tableAnchor = "store-table-0-0"

    private static var prepared = false

    /// Every capture starts from a fresh install: the identity, controls, journey, saved matches, rooms and
    /// menu sections an earlier capture left on the Simulator (keys "modern.*") are removed before the
    /// app reads them.
    static func prepare() {
        guard !prepared, StoreScreenshotScene.name != nil else { return }
        prepared = true
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("modern.") {
            defaults.removeObject(forKey: key)
        }
        // `-MinikScreenshotOrientation landscape` (Run Check scenes "name@landscape"): on iPhone the game screens turn as after
        // a tap on the rotate button; `turnIfLandscape` turns an iPad, whose screens follow the window.
        if StoreScreenshotScene.wantsLandscape { MPPreferences().gameOrientation = MPOrientationChoice.landscape }
    }

    /// iPad (MPOrientationChoice not honoured): a landscape capture turns the window itself.
    static func turnIfLandscape() {
        guard StoreScreenshotScene.name != nil, StoreScreenshotScene.wantsLandscape, !MPOrientationChoice.honoured else { return }
        StoreScreenshotScene.applyOrientation()
    }
}
