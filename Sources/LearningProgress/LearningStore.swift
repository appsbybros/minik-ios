import Foundation

/// One child's day for the two small cards (accuracy and practice time): the answers the games reported, right and
/// wrong, and the seconds a game was open. Android reads the same numbers from its charts' data (daily counts and
/// "practice:<slot>:<day>:seconds"); iOS keeps them here, beside the learning record.
struct LearningDay: Hashable, Sendable {
    var right = 0
    var wrong = 0
    var seconds: Double = 0
}

/// Where each child's `LearningProfile` lives (Android LearningStore): one small file per child id in the app's own
/// Application Support folder (learning_progress/<id>.lp, the "LP1" text), nothing on any server; and the child's
/// days for the small cards (<id>.days). Everything runs on one serial queue, so a game never waits for it: an answer
/// is added in memory at once and written a moment later (several answers together). The folder is part of the
/// device backup, as Android's backup rules include it (856ec95).
final class LearningStore: @unchecked Sendable {
    static let folderName = "learning_progress"
    private static let saveDelay: TimeInterval = 1.5
    /// Days kept for the small cards (they look at the last 30; Android's purgeOldStats keeps its charts' days).
    static let daysKept = 62

    static let shared = LearningStore(folder: LearningStore.defaultFolder())

    private let folder: URL
    private let queue = DispatchQueue(label: "minik.learning-store")
    private var cache: [String: LearningProfile] = [:]
    private var dirty: Set<String> = []
    private var days: [String: [String: LearningDay]] = [:]
    private var dirtyDays: Set<String> = []
    private var saveScheduled = false

    init(folder: URL) {
        self.folder = folder
    }

    static func defaultFolder() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent(folderName, isDirectory: true)
    }

    /// Adds `answer` for `childID` (in the background).
    func add(_ answer: LearningAnswer, childID: String, time: Int64 = LearningStore.now()) {
        queue.async {
            var profile = self.profileOf(childID)
            profile.add(answer, time: time)
            self.cache[childID] = profile
            self.dirty.insert(childID)
            self.scheduleSave()
        }
    }

    /// Adds to the child's day `day` ("yyyyMMdd"): an answer (`right` true or false) and/or practice seconds.
    func addToDay(childID: String, day: String, right: Bool?, seconds: Double) {
        queue.async {
            var record = self.daysOf(childID)
            var entry = record[day] ?? LearningDay()
            if let right {
                if right { entry.right += 1 } else { entry.wrong += 1 }
            }
            if seconds.isFinite, seconds > 0 { entry.seconds += seconds }
            record[day] = entry
            if record.count > Self.daysKept {
                for old in record.keys.sorted().prefix(record.count - Self.daysKept) { record[old] = nil }
            }
            self.days[childID] = record
            self.dirtyDays.insert(childID)
            self.scheduleSave()
        }
    }

    /// A copy of `childID`'s record. Waits for the store's queue: call it off the main thread when you can
    /// (`profile(of:)` does).
    func load(childID: String) -> LearningProfile {
        queue.sync { profileOf(childID) }
    }

    func loadDays(childID: String) -> [String: LearningDay] {
        queue.sync { daysOf(childID) }
    }

    /// The record and the days, read on the store's queue without blocking the caller.
    func snapshot(childID: String) async -> (LearningProfile, [String: LearningDay]) {
        await withCheckedContinuation { continuation in
            queue.async {
                continuation.resume(returning: (self.profileOf(childID), self.daysOf(childID)))
            }
        }
    }

    /// Every child's days, those still waiting to be written too (the practice reminders: a day of practice of any
    /// child, as Android reads every child's "stats" keys). Read on the store's queue without blocking the caller.
    func allDays() async -> [[String: LearningDay]] {
        await withCheckedContinuation { continuation in
            queue.async {
                // The days in memory (the newest), then the files of the children not loaded (read, not cached).
                var result: [[String: LearningDay]] = []
                var loadedFiles = Set<String>()
                for (childID, record) in self.days {
                    result.append(record)
                    loadedFiles.insert(self.file(childID, ext: "days").lastPathComponent)
                }
                let files = (try? FileManager.default.contentsOfDirectory(at: self.folder, includingPropertiesForKeys: nil)) ?? []
                for file in files where file.pathExtension == "days" && !loadedFiles.contains(file.lastPathComponent) {
                    result.append(Self.parseDays(try? String(contentsOf: file, encoding: .utf8)))
                }
                continuation.resume(returning: result)
            }
        }
    }

    /// Writes what is waiting now (the app goes to the background). Does not block.
    func flush() {
        queue.async { self.saveDirty() }
    }

    /// Writes what is waiting and waits for it (tests).
    func flushAndWait() {
        queue.sync { saveDirty() }
    }

    /// A child was removed: its learning record goes with it.
    func deleteChild(_ childID: String) {
        queue.sync {
            cache[childID] = nil
            dirty.remove(childID)
            days[childID] = nil
            dirtyDays.remove(childID)
            try? FileManager.default.removeItem(at: file(childID, ext: "lp"))
            try? FileManager.default.removeItem(at: file(childID, ext: "days"))
        }
    }

    static func now() -> Int64 {
        Int64((Date().timeIntervalSince1970 * 1000).rounded())
    }

    /// "yyyyMMdd" in the device's calendar day, as Android's SimpleDateFormat("yyyyMMdd").
    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d%02d%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    // MARK: Files (the queue only)

    private func file(_ childID: String, ext: String) -> URL {
        let safe = String(childID.unicodeScalars.map { scalar -> Character in
            let ok = (scalar.value < 128) && (CharacterSet.alphanumerics.contains(scalar) || scalar == "_" || scalar == "-")
            return ok ? Character(scalar) : "_"
        })
        return folder.appendingPathComponent("\(safe).\(ext)")
    }

    private func profileOf(_ childID: String) -> LearningProfile {
        if let cached = cache[childID] { return cached }
        let text = try? String(contentsOf: file(childID, ext: "lp"), encoding: .utf8)
        let profile = LearningCodec.decode(text)
        cache[childID] = profile
        return profile
    }

    private func daysOf(_ childID: String) -> [String: LearningDay] {
        if let cached = days[childID] { return cached }
        let record = Self.parseDays(try? String(contentsOf: file(childID, ext: "days"), encoding: .utf8))
        days[childID] = record
        return record
    }

    private static func parseDays(_ text: String?) -> [String: LearningDay] {
        var record: [String: LearningDay] = [:]
        for line in (text ?? "").split(separator: "\n") {
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard f.count >= 4, f[0].count == 8 else { continue }
            record[f[0]] = LearningDay(right: Int(f[1]) ?? 0, wrong: Int(f[2]) ?? 0, seconds: Double(f[3]) ?? 0)
        }
        return record
    }

    private func scheduleSave() {
        guard !saveScheduled else { return }
        saveScheduled = true
        queue.asyncAfter(deadline: .now() + Self.saveDelay) { self.saveDirty() }
    }

    private func saveDirty() {
        saveScheduled = false
        guard !dirty.isEmpty || !dirtyDays.isEmpty else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for id in dirty {
            guard let profile = cache[id] else { continue }
            if (try? Data(LearningCodec.encode(profile).utf8).write(to: file(id, ext: "lp"), options: .atomic)) != nil {
                dirty.remove(id)
            }
        }
        for id in dirtyDays {
            guard let record = days[id] else { continue }
            let text = record.keys.sorted().map { day -> String in
                let d = record[day] ?? LearningDay()
                return "\(day)\t\(d.right)\t\(d.wrong)\t\(d.seconds)"
            }.joined(separator: "\n")
            if (try? Data(text.utf8).write(to: file(id, ext: "days"), options: .atomic)) != nil {
                dirtyDays.remove(id)
            }
        }
    }
}
