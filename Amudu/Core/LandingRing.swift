import Foundation

/// Android `core/LandingRing.kt` (Spud 0.36): the ring that marks where the ball will land (and where it lies until it is
/// picked up) is a help for the player whose name was called, on that player's own screen only (the owner, 2026-12-22).
/// In a bot's turn or another online player's turn, everyone else sees only the ball's shadow (`BallShadow`, cast by the
/// sun or the night lights).
enum LandingRing {
    static func visible(_ e: AmuduEngine, _ ownId: String) -> Bool {
        return !ownId.isEmpty && e.called == ownId && (e.phase == .air || e.phase == .retrieve)
    }
}
