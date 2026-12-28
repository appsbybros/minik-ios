import AVFoundation
import Foundation

/// The video of Minik crossing the bridge (Letter, Number and Shape Bridge) speaks the interface language (the owner,
/// 2026-12-28; Android letterbridge.BridgeVideo): the Hebrew video only when the interface language is Hebrew, the
/// English video for every other interface language, and always the English one in Minik Plus English. That app
/// bundles no Hebrew video (project.yml excludes it; Scripts/english_only_bundle.py checks the built app).
enum LetterBridgeVideo {
    static let hebrew = "letter_bridge_success_hebrew"
    static let english = "letter_bridge_success_english"

    #if MINIK_PLUS_ENGLISH
    static let isEnglishOnlyApp = true
    #else
    static let isEnglishOnlyApp = false
    #endif

    /// The video's file name, without ".mp4".
    static func name(interfaceLocale: InterfaceLocaleID, englishOnly: Bool = isEnglishOnlyApp) -> String {
        !englishOnly && interfaceLocale == .hebrew ? hebrew : english
    }

    /// The video's file in the app; the English one if the Hebrew video is not in it.
    static func url(
        interfaceLocale: InterfaceLocaleID,
        englishOnly: Bool = isEnglishOnlyApp,
        bundle: Bundle = .main
    ) -> URL? {
        bundle.url(forResource: name(interfaceLocale: interfaceLocale, englishOnly: englishOnly), withExtension: "mp4")
            ?? bundle.url(forResource: english, withExtension: "mp4")
    }

    /// A player loaded with the video for `interfaceLocale` (loaded at once, so it starts at once; Android
    /// prepareImmediately).
    static func player(interfaceLocale: InterfaceLocaleID) -> AVPlayer? {
        url(interfaceLocale: interfaceLocale).map { AVPlayer(url: $0) }
    }

    /// The interface language changed: the player gets that language's video, unless it already has it.
    static func load(_ player: AVPlayer?, interfaceLocale: InterfaceLocaleID) {
        guard let player, let url = url(interfaceLocale: interfaceLocale) else { return }
        if let current = (player.currentItem?.asset as? AVURLAsset)?.url, current == url { return }
        player.replaceCurrentItem(with: AVPlayerItem(url: url))
    }
}
