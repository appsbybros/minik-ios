import Foundation

// Port of model/RatingGroups.kt (Android 26e145b; new in aada212), statement by statement (Kotlin lines 1-44).
// Kotlin `object RatingGroups` -> an enum with static members. The nested `enum class Group(val en, val he)` and
// `enum class Rating(val en, val he, val value)` are `String, KotlinEnum` enums whose raw value is the Kotlin name; their
// constructor values are computed properties (`value` returns the Kotlin lambda, so `rating.value(r)` reads the same).
// A Kotlin `Pair<Group, List<Rating>>` is a `(first:, second:)` tuple, as in InkCentre. The Hebrew labels are \u{...}
// escapes of the Kotlin literals.

/**
 * A player's ratings in labelled groups (owner 2026-12-09, item 6.4: the league's long list of ratings was hard to
 * read; "group them in labelled sections with vibrant borders: Shooting in blue, Defense in green, Athleticism in
 * orange"). Every rating is in exactly one group, in the order shown. Handling and Offense (creating space, fakes,
 * keeping quality under pressure) are neither shooting, defense nor athleticism: they get a fourth group, Ball skills.
 * Height is shown as words under the name (CharacterHeightText), not here.
 *
 * Plain Kotlin, so the iOS port can copy it; the screen picks the colours from [Group].
 */
enum RatingGroups {
    enum Group: String, KotlinEnum {
        case SHOOTING
        case DEFENSE
        case ATHLETICISM
        case BALL_SKILLS

        var en: String {
            switch self {
            case .SHOOTING: return "Shooting"
            case .DEFENSE: return "Defense"
            case .ATHLETICISM: return "Athleticism"
            case .BALL_SKILLS: return "Ball skills"
            }
        }

        var he: String {
            switch self {
            // "קליעה"
            case .SHOOTING: return "\u{05E7}\u{05DC}\u{05D9}\u{05E2}\u{05D4}"
            // "הגנה"
            case .DEFENSE: return "\u{05D4}\u{05D2}\u{05E0}\u{05D4}"
            // "כושר גופני"
            case .ATHLETICISM: return "\u{05DB}\u{05D5}\u{05E9}\u{05E8} \u{05D2}\u{05D5}\u{05E4}\u{05E0}\u{05D9}"
            // "כישורי כדור"
            case .BALL_SKILLS: return "\u{05DB}\u{05D9}\u{05E9}\u{05D5}\u{05E8}\u{05D9} \u{05DB}\u{05D3}\u{05D5}\u{05E8}"
            }
        }
    }

    enum Rating: String, KotlinEnum {
        case INSIDE
        case MID_RANGE
        case THREE_POINT
        case DUNK
        case DEFENSE
        case BLOCK
        case STEAL
        case SPEED
        case AGILITY
        case JUMP
        case STRENGTH
        case WEIGHT
        case HANDLING
        case OFFENSE

        var en: String {
            switch self {
            case .INSIDE: return "Inside"
            case .MID_RANGE: return "Mid-range"
            case .THREE_POINT: return "Three-point"
            case .DUNK: return "Dunk"
            case .DEFENSE: return "Defense"
            case .BLOCK: return "Block"
            case .STEAL: return "Steal"
            case .SPEED: return "Speed"
            case .AGILITY: return "Agility"
            case .JUMP: return "Jump"
            case .STRENGTH: return "Strength"
            case .WEIGHT: return "Weight"
            case .HANDLING: return "Handling"
            case .OFFENSE: return "Offense"
            }
        }

        var he: String {
            switch self {
            // "מקרוב"
            case .INSIDE: return "\u{05DE}\u{05E7}\u{05E8}\u{05D5}\u{05D1}"
            // "מרחוק"
            case .MID_RANGE: return "\u{05DE}\u{05E8}\u{05D7}\u{05D5}\u{05E7}"
            // "שלשות"
            case .THREE_POINT: return "\u{05E9}\u{05DC}\u{05E9}\u{05D5}\u{05EA}"
            // "הטבעה"
            case .DUNK: return "\u{05D4}\u{05D8}\u{05D1}\u{05E2}\u{05D4}"
            // "הגנה"
            case .DEFENSE: return "\u{05D4}\u{05D2}\u{05E0}\u{05D4}"
            // "חסימה"
            case .BLOCK: return "\u{05D7}\u{05E1}\u{05D9}\u{05DE}\u{05D4}"
            // "חטיפה"
            case .STEAL: return "\u{05D7}\u{05D8}\u{05D9}\u{05E4}\u{05D4}"
            // "מהירות"
            case .SPEED: return "\u{05DE}\u{05D4}\u{05D9}\u{05E8}\u{05D5}\u{05EA}"
            // "זריזות"
            case .AGILITY: return "\u{05D6}\u{05E8}\u{05D9}\u{05D6}\u{05D5}\u{05EA}"
            // "קפיצה"
            case .JUMP: return "\u{05E7}\u{05E4}\u{05D9}\u{05E6}\u{05D4}"
            // "כוח"
            case .STRENGTH: return "\u{05DB}\u{05D5}\u{05D7}"
            // "משקל"
            case .WEIGHT: return "\u{05DE}\u{05E9}\u{05E7}\u{05DC}"
            // "שליטה"
            case .HANDLING: return "\u{05E9}\u{05DC}\u{05D9}\u{05D8}\u{05D4}"
            // "התקפה"
            case .OFFENSE: return "\u{05D4}\u{05EA}\u{05E7}\u{05E4}\u{05D4}"
            }
        }

        var value: (BasketballRatings) -> Int {
            switch self {
            case .INSIDE: return { $0.inside }
            case .MID_RANGE: return { $0.midRange }
            case .THREE_POINT: return { $0.threePoint }
            case .DUNK: return { $0.dunking }
            case .DEFENSE: return { $0.defense }
            case .BLOCK: return { $0.blocking }
            case .STEAL: return { $0.stealing }
            case .SPEED: return { $0.speed }
            case .AGILITY: return { $0.agility }
            case .JUMP: return { $0.jumping }
            case .STRENGTH: return { $0.strength }
            case .WEIGHT: return { $0.weight }
            case .HANDLING: return { $0.ballHandling }
            case .OFFENSE: return { $0.offense }
            }
        }
    }

    /** The groups in the order shown, each with its ratings. */
    static let groups: [(first: Group, second: [Rating])] = [
        (Group.SHOOTING, [Rating.INSIDE, Rating.MID_RANGE, Rating.THREE_POINT, Rating.DUNK]),
        (Group.DEFENSE, [Rating.DEFENSE, Rating.BLOCK, Rating.STEAL]),
        (Group.ATHLETICISM, [Rating.SPEED, Rating.AGILITY, Rating.JUMP, Rating.STRENGTH, Rating.WEIGHT]),
        (Group.BALL_SKILLS, [Rating.HANDLING, Rating.OFFENSE]),
    ]
}
