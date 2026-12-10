import Foundation

// Android cross/CrossStance.kt (MinikCrossPong 0b03418, v36 round; landscape strip 5d4719b): CrossStance and CrossTiming.

/// Where a player stands and which hand returns the ball, in the seat's own frame (u lateral, toward the right hand). The engine
/// keeps the local player's forehand racket point (the "anchor"); the body stands `hand` to its left. A ball on the body's right
/// is a forehand, a ball on its left a backhand (owner, v36 report item 7), so the player never has to walk round the ball for a
/// forehand. Both hands aim in exactly the same way.
enum CrossStance {
    /// Body centre to racket in the contact pose, in world units (the characters' art measures .26-.28).
    static let hand = 0.27
    /// Android `BODY`: the body may stand this far either side of the arm's centre line (the arm itself is
    /// +-`CrossGeometry.half`).
    static let bodyLimit = CrossGeometry.half + 0.05
    /// The forehand anchor's range. The right limit lets the body reach `bodyLimit` right of centre (item 6.1); the left limit is
    /// the strike zone's edge, as before.
    static let anchorLeft = -CrossGeometry.strikeHalf
    static let anchorRight = bodyLimit + hand
    static func body(_ anchorU: Double) -> Double { anchorU - hand }
    static func anchor(_ bodyU: Double) -> Double { bodyU + hand }
    /// A ball on the body's left is played with the backhand.
    static func backhand(_ bodyU: Double, _ ballU: Double) -> Bool { ballU < bodyU }
    /// Where the racket meets the ball for that hand.
    static func hit(_ bodyU: Double, backhand: Bool) -> Double { backhand ? bodyU - hand : bodyU + hand }
    /// The ball is in reach: within `tolerance` of the forehand or backhand racket, or between the body and a racket.
    static func reaches(_ bodyU: Double, _ ballU: Double, _ tolerance: Double) -> Bool { abs(ballU - bodyU) <= hand + tolerance }

    /// House players choose the hand that needs the shorter walk from where their body stands now; on a tie, the forehand.
    /// `currentBackhand` is the hand of their last approach.
    static func houseBackhand(_ racketU: Double, _ currentBackhand: Bool, _ ballU: Double) -> Bool {
        let stand = currentBackhand ? racketU + hand : racketU - hand
        let fore = abs(ballU - hand - stand)
        let back = abs(ballU + hand - stand)
        return back + houseForehandBias < fore
    }
    static let houseForehandBias = 0.05
    /// Android 5d4719b `BACKHAND_LEFT`: the leftmost anchor at which a backhand can meet a ball: the ball is left of the body and
    /// no further left than the strike zone's edge, so the body stands inside the zone (`anchorLeft` + `hand`). Further left a
    /// swing can only miss; the landscape camera keeps no room for a backhand there, and none is drawn (v36 duel framing).
    static let backhandLeft = anchorLeft + hand
    static func backhandMeetsBall(_ anchorU: Double) -> Bool { anchorU >= backhandLeft - 1e-9 }
}

/// When the local player's tap or swipe may start a return, by control level, around the planned contact (the ball near the end
/// of the arm, found on a copy of the ball, so every table size and ball speed is measured, not a fixed depth). The ball must be
/// close in time (`early` seconds) or in distance (`near` world units, so a slow ball on a 4-player table counts as close), or
/// have bounced on the player's side and be due within twice `early` (a cross-court ball that bounced in front of the player and
/// runs sideways to the arm's edge). Until then a sideways drag keeps moving the player (v36 report item 18.4). `late` seconds
/// after the planned contact the chance is gone. Beginner returns by itself when in reach; Pro is a swipe through the ball.
enum CrossTiming {
    static func early(_ control: CrossControl) -> Double {
        switch control {
        case .starter: return starterEarly
        case .standard: return standardEarly
        case .beginner, .pro: return 0
        }
    }
    static func late(_ control: CrossControl) -> Double {
        switch control {
        case .starter: return starterLate
        case .standard: return standardLate
        case .beginner: return beginnerLate
        case .pro: return 0
        }
    }
    static func near(_ control: CrossControl) -> Double {
        switch control {
        case .starter: return starterNear
        case .standard: return standardNear
        case .beginner, .pro: return 0
        }
    }
    /// `wait` = seconds from now to the planned contact (negative once it has passed); `distance` = world units from the ball to
    /// that contact point; `bounced` = the ball has made its receiving bounce on the player's side.
    static func armable(_ control: CrossControl, wait: Double, distance: Double, bounced: Bool = false) -> Bool {
        (control == .starter || control == .standard) && wait >= -late(control) - 1e-9 &&
            (wait <= early(control) + 1e-9 || distance <= near(control) + 1e-9 || (bounced && wait <= 2 * early(control) + 1e-9))
    }
    /// How far the ball may be from the player's racket for each level (world units).
    static func tolerance(_ control: CrossControl, _ tapSpatialTolerance: Double) -> Double {
        control == .beginner ? CrossEngine.autoReach : tapSpatialTolerance
    }
    /// The classic 2-player game (y 0 = far end, 1 = the player's end; its tap timing is measured at y .82): the same windows, its
    /// table length (`classicLength` cross units) converting distances. Only how EARLY a tap or aim may start is limited here; the
    /// classic contact keeps its own timing window.
    static func classicArmable(_ control: CrossControl, y: Double, vy: Double, bounced: Bool) -> Bool {
        if control != .starter && control != .standard { return false }
        let ahead = classicContactY - y
        let wait: Double
        if ahead <= 0 { wait = 0 } else if vy > 1e-6 { wait = ahead / vy } else { wait = .infinity }
        return wait <= early(control) + 1e-9 || ahead * classicLength <= near(control) + 1e-9 || (bounced && wait <= 2 * early(control) + 1e-9)
    }
    static let classicContactY = 0.82
    static let classicLength = 2 * CrossGeometry.reach
    static let starterEarly = 0.40
    static let standardEarly = 0.32
    static let starterNear = 0.40
    static let standardNear = 0.35
    static let starterLate = 0.25
    static let standardLate = 0.12
    static let beginnerLate = 0.20
}
