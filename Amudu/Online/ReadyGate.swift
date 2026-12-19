import Foundation

/// Android `ReadyGate.kt` (5925fa6): the Ready step before a game starts (owner, 2026-12-16). The game can take a while
/// to load or to turn to landscape, so nothing moves until the player taps Ready.
///
/// Online, the host's Start opens the game for everyone at once (no Ready in the lobby any more), and the game itself
/// waits until every player has tapped Ready. After `askAfterMs` the host is asked whether to keep waiting or to start
/// without the missing players; a host who answers neither within `answerMs` hands the host role to the next player
/// who joined the room (one who has tapped Ready first), and so on.
///
/// Shared state, all within rules that already exist (members may write their own node; the host writes meta):
/// - members/<uid>: readyStep (this app has the Ready step), playReady (tapped Ready), joinedAt (server time).
/// - meta/readyGate: startedAt, promptAt (when the host is asked), done, excluded/<uid>, firstHost. Written by the
///   host; a room without it (an older host) has no Ready step.
/// Players whose app has no Ready step (older Android and iPhone versions) are never waited for.
enum ReadyGate {
    static let STEP = 1
    static let ASK_AFTER_MS: Int64 = 60_000
    static let ANSWER_MS: Int64 = 60_000
    /// The two minutes above (Android lets a debug build shorten them for device checks).
    static var askAfterMs = ASK_AFTER_MS
    static var answerMs = ANSWER_MS

    private static func node(_ value: Any?) -> Node { return AmuduCodec.node(value) }

    static func gate(_ meta: Node) -> Node { return node(meta["readyGate"]) }

    static func open(_ meta: Node) -> Bool {
        return meta.str("phase") == "playing" && !gate(meta).isEmpty && !gate(meta).flag("done")
    }

    static func excluded(_ meta: Node) -> Set<String> {
        return Set(node(gate(meta)["excluded"]).filter { AmuduCodec.boolean($0.value) == true }.map { $0.key })
    }

    static func promptAt(_ meta: Node) -> Int64 { return Kotlin.toLong(gate(meta).num("promptAt")) }

    /// Opened together with the game (the host's Start).
    static func opened(_ now: Int64, _ host: String) -> Node {
        return ["startedAt": now, "promptAt": now + askAfterMs, "done": false, "firstHost": host]
    }

    /// Everyone in the room in the order they joined it: the creator first, then each friend as they came in. Members
    /// from before joinedAt existed fall back to their place in the room.
    static func order(_ members: Node) -> [String] {
        func joined(_ id: String) -> Int64 {
            guard let n = AmuduCodec.number(node(members[id])["joinedAt"]) else { return Int64.max }
            return Kotlin.toLong(n)
        }
        func slot(_ id: String) -> Int {
            let text = node(members[id]).str("slot")
            guard let value = Int32(text) else { return Int(Int32.max) }
            return Int(value)
        }
        let keys = members.keys.sorted(by: Kotlin.less)
        return Kotlin.stableSorted(keys) { a, b in
            let ja = joined(a)
            let jb = joined(b)
            if ja != jb { return ja < jb }
            let sa = slot(a)
            let sb = slot(b)
            if sa != sb { return sa < sb }
            return Kotlin.less(a, b)
        }
    }

    /// The people (not house players) in the game who have the Ready step: the ones it waits for.
    static func players(_ members: Node, _ meta: Node) -> [String] {
        let out = excluded(meta)
        return order(members).filter { id in
            let m = node(members[id])
            return !m.flag("bot") && !m.flag("left") && m.num("readyStep") >= Double(STEP) && !out.contains(id)
        }
    }

    /// Players who have not tapped Ready yet, in join order.
    static func waiting(_ members: Node, _ meta: Node) -> [String] {
        return players(members, meta).filter { !node(members[$0]).flag("playReady") }
    }

    /// The host sees the "wait or start without them?" question from promptAt, while someone else is missing.
    static func asking(_ meta: Node, _ members: Node, _ uid: String, _ now: Int64) -> Bool {
        return open(meta) && meta.str("host") == uid && now >= promptAt(meta) && waiting(members, meta).contains { $0 != uid }
    }

    /// The host neither answered nor started within `answerMs` of being asked.
    static func handOverDue(_ meta: Node, _ now: Int64) -> Bool {
        return open(meta) && now >= promptAt(meta) + answerMs
    }

    /// Who takes the host role from `current`: the next player after them in join order who is connected and has the
    /// Ready step, preferring one who has tapped Ready (they are there to answer). Nil when nobody else can.
    static func nextHost(_ members: Node, _ meta: Node, _ current: String) -> String? {
        let ids = order(members)
        let out = excluded(meta)
        let able = ids.filter { id in
            let m = node(members[id])
            return id != current && !m.flag("bot") && !m.flag("left") && m.flag("connected") && m.num("readyStep") >= Double(STEP) &&
                !out.contains(id)
        }
        if able.isEmpty { return nil }
        let from = max(ids.firstIndex(of: current) ?? -1, 0)
        func distance(_ id: String) -> Int {
            return ((ids.firstIndex(of: id) ?? -1) - from + ids.count) % ids.count
        }
        let next = Kotlin.stableSorted(able) { distance($0) < distance($1) }
        return next.first { node(members[$0]).flag("playReady") } ?? next[0]
    }

    /// A game needs two players; house players count.
    static func canStartWithout(_ members: Node, _ meta: Node, _ missing: [String]) -> Bool {
        let out = excluded(meta)
        return members.filter { !missing.contains($0.key) && !out.contains($0.key) && !node($0.value).flag("left") }.count >= 2
    }
}

/// Android `ReadyNames`: lists of names in a sentence, per language ("Noa, Dan and Maya"; Hebrew "לנועה, לדן ולמאיה").
enum ReadyNames {
    private static func hebrewLetter(_ c: Character?) -> Bool {
        guard let s = c?.unicodeScalars.first else { return false }
        return s.value >= 0x05D0 && s.value <= 0x05EA
    }

    private static func arabicLetter(_ c: Character?) -> Bool {
        guard let s = c?.unicodeScalars.first else { return false }
        return s.value >= 0x0621 && s.value <= 0x064A
    }

    /// Hebrew prefixes join the word, with a hyphen before a name in other letters (ל-Mia).
    private static func attach(_ prefix: String, _ word: String) -> String {
        if prefix.isEmpty { return word }
        return hebrewLetter(word.first) ? prefix + word : "\(prefix)-\(word)"
    }

    /// `hebrewPrefix` goes before every name in Hebrew ("ל": waiting for each of them).
    static func list(_ names: [String], _ language: String, hebrewPrefix: String = "") -> String {
        if names.isEmpty { return "" }
        let items = language == "he" ? names.map { attach(hebrewPrefix, $0) } : names
        if items.count == 1 { return items[0] }
        let head = items.dropLast()
        let last = items[items.count - 1]
        switch language {
        case "he": return head.joined(separator: ", ") + " " + attach("ו", last)
        case "ar": return head.joined(separator: "، ") + (arabicLetter(last.first) ? " و\(last)" : " و \(last)")
        case "es": return head.joined(separator: ", ") + " y " + last
        case "hi": return head.joined(separator: ", ") + " और " + last
        case "nl": return head.joined(separator: ", ") + " en " + last
        default: return head.joined(separator: ", ") + " and " + last
        }
    }
}
