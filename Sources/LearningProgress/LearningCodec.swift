import Foundation

/// The text a child's `LearningProfile` is saved as (Android LearningCodec, the same "LP1" text): compact, readable,
/// and safe to grow (unknown lines are skipped, so an older app reads a newer file). One line per area history and
/// per item, then the item's answers, tab-separated:
///
///     LP1
///     A  letters  14  20  57                         area, first right, first total, independent answers
///     I  letters  letter_by_ear  ב                    area, skill, item
///     1765900000000  3  catch_letters  he  2  1830    time, flags (1 right, 2 first try, 4 helped), game,
///                                                     language, level, response ms, chosen (empty: none)
enum LearningCodec {
    private static let header = "LP1"
    private static let rightFlag = 1
    private static let firstFlag = 2
    private static let helpedFlag = 4

    static func encode(_ profile: LearningProfile) -> String {
        var out = header + "\n"
        for area in profile.areaOrder {
            guard let h = profile.areas[area] else { continue }
            out += "A\t\(area.key)\t\(h.firstRight)\t\(h.firstTotal)\t\(h.independent)\n"
        }
        for item in profile.itemOrder {
            out += "I\t\(item.area.key)\t\(esc(item.skill))\t\(esc(item.item))\n"
            for a in profile.attempts(item) {
                let flags = (a.right ? rightFlag : 0) | (a.firstTry ? firstFlag : 0) | (a.helped ? helpedFlag : 0)
                out += "\(a.time)\t\(flags)\t\(esc(a.game))\t\(esc(a.lang))\t\(a.level)\t\(a.responseMs)\t\(a.chosen.map(esc) ?? "")\n"
            }
        }
        return out
    }

    static func decode(_ text: String?) -> LearningProfile {
        var profile = LearningProfile()
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return profile }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        guard lines.first?.trimmingCharacters(in: .whitespacesAndNewlines) == header else { return profile }
        var current: LearningItem?
        for line in lines.dropFirst() where !line.isEmpty {
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            switch f[0] {
            case "A":
                current = nil
                guard f.count > 1, let area = LearningArea.byKey(f[1]) else { continue }
                let n = f.dropFirst(2).map { Int($0) ?? 0 }
                if n.count >= 3 {
                    profile.setHistory(LearningAreaHistory(firstRight: n[0], firstTotal: n[1], independent: n[2]), for: area)
                }
            case "I":
                if f.count >= 4, let area = LearningArea.byKey(f[1]) {
                    let key = LearningItem(area: area, skill: unesc(f[2]), item: unesc(f[3]))
                    profile.ensureItem(key)
                    current = key
                } else {
                    current = nil
                }
            default:
                guard let key = current, f.count >= 7,
                      let time = Int64(f[0]), let flags = Int(f[1]) else { continue }
                profile.append(LearningAttempt(
                    time: time,
                    right: flags & rightFlag != 0,
                    firstTry: flags & firstFlag != 0,
                    helped: flags & helpedFlag != 0,
                    game: unesc(f[2]),
                    lang: unesc(f[3]),
                    level: Int(f[4]) ?? 0,
                    responseMs: Int64(f[5]) ?? -1,
                    chosen: f[6].isEmpty ? nil : unesc(f[6])
                ), to: key)
            }
        }
        profile.dropEmptyItems()
        return profile
    }

    private static func esc(_ s: String) -> String {
        s.replacingOccurrences(of: "%", with: "%25")
            .replacingOccurrences(of: "\t", with: "%09")
            .replacingOccurrences(of: "\n", with: "%0A")
            .replacingOccurrences(of: "\r", with: "%0D")
    }

    private static func unesc(_ s: String) -> String {
        s.replacingOccurrences(of: "%0D", with: "\r")
            .replacingOccurrences(of: "%0A", with: "\n")
            .replacingOccurrences(of: "%09", with: "\t")
            .replacingOccurrences(of: "%25", with: "%")
    }
}
