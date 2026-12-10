import Foundation

// Android ProfileAvatar.kt (MinikCrossPong 920d2a7, v36 round), shared by the game logic and the screens.

/// The character that stands for the player until they choose one (owner's report 16.1: Flare, not Miniko). A saved "" means the
/// player chose an icon instead of a character.
enum MPProfileAvatar {
    /// Android `ProfileAvatar.DEFAULT`.
    static let defaultCharacter = "flare"
    /// The player's character for in-game pictures: the saved one, else `defaultCharacter` (also for an icon choice).
    static func character(_ saved: String?) -> String { saved.flatMap { MPRoster.find($0)?.id } ?? defaultCharacter }
}
