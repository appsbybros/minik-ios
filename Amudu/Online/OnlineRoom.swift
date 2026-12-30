import Foundation

#if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseDatabase)
import FirebaseCore
import FirebaseAuth
import FirebaseDatabase

/// A flag a Firebase transaction block (which runs outside the main actor) can read.
private final class SharedFlag: @unchecked Sendable {
    var value = false
}

/// Android `OnlineRoom`: private Realtime Database rooms under `minikAmudu/rooms/{CODE}`.
/// Paths, field names, enum names, transactions, leases and huddle rules are identical to Android, so iOS and
/// Android phones share rooms. Firebase is used only when this app's GoogleService-Info.plist is bundled.
/// A family-league round uses the league's fixed code (`fixedCode`) and `meta/league` = the league id.
@MainActor final class OnlineRoom {
    static let appName = "minik-amudu-production"
    static let root = "minikAmudu/rooms/"

    struct Connection {
        let auth: Auth
        let database: Database
    }

    private static var connections: [String: Connection] = [:]
    /// Kotlin `openAttempts`: a canceled lookup must not remove the same user's newer successful join.
    private static var openAttempts: [String: String] = [:]

    /// The named Firebase app, created only from a bundled plist for this bundle ID with a database URL (shared with
    /// `FamilyLeague`, as on Android).
    static func connection() -> Connection? {
        if let existing = connections[appName] { return existing }
        let app: FirebaseApp
        if let configured = FirebaseApp.app(name: appName) {
            app = configured
        } else {
            guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
                  let options = FirebaseOptions(contentsOfFile: path),
                  let url = options.databaseURL, !url.isEmpty,
                  options.bundleID == Bundle.main.bundleIdentifier else { return nil }
            FirebaseApp.configure(name: appName, options: options)
            guard let created = FirebaseApp.app(name: appName) else { return nil }
            app = created
        }
        let made = Connection(auth: Auth.auth(app: app), database: Database.database(app: app))
        connections[appName] = made
        return made
    }

    private(set) var uid = ""
    /// Android `onOpenFailed`: until the room is joined, every status goes here instead of the page.
    var onOpenFailed: (@MainActor (String) -> Void)?
    private weak var model: AppModel?
    private let identity: Member
    private let cfg: GameConfig
    private let house: [String]
    private let leagueId: String
    private let fixedCode: String
    private var auth: Auth?
    private var db: Database?
    private var room: DatabaseReference?
    private var code = ""
    private var meta: Node = [:]
    private var members: Node = [:]
    private var world: AmuduEngine?
    private weak var view: ArenaView?
    private var closed = false {
        didSet { closedFlag.value = closed }
    }
    private let closedFlag = SharedFlag()
    private var active = true
    /// Android `connected`: the Realtime Database `.info/connected` state.
    private var isConnected = false
    private var authority = false
    private var claiming = false
    private var loading = false
    private var starting = false
    private var resultBusy = false
    private var joined = false
    private let openAttempt = UUID().uuidString.lowercased()
    private var openTimeout: DispatchWorkItem?
    private var status: @MainActor (String) -> Void = { _ in }
    private var listeners: [(DatabaseReference, UInt)] = []
    private var commandsHandle: UInt?
    private var userCommands: [String: UInt] = [:]
    private var pending: [(String, GameCommand)] = []
    private var lastHeartbeat: Int64 = 0
    private var lastPublish: Int64 = 0
    private var signature = ""
    private var latest: Node = [:]
    private var version = 0
    private var applied = -1
    private var received: Int64 = 0
    private var huddleId = ""
    private var huddleMeta: Node = [:]
    private var huddleResult: Node = [:]
    private var huddleWriting = false
    private(set) var huddleSuggestions: [String: String] = [:]
    private(set) var huddleVotes: [String: String] = [:]
    private var reconciling = false
    private var oldMembers: Node = [:]
    private var replacingLeader = false
    private var serverOffset: Int64 = 0
    private var huddleCommitted = false
    private var publishedEvent = 0
    private var deleting = false
    private var disconnectDelete = false
    private var seenResult = false
    private var inflightSnapshots = 0
    private var snapshotBaseline: Node = [:]
    private var snapshotEpoch: Int64 = 0
    private let playback = SnapshotPlayback()
    private let motionPublication = MotionPublication()
    private var publishedHuddle = 0
    private var creatingHuddle = false
    private var nextHuddleAttempt: Int64 = 0
    /// The room rules refused a two-minute nickname vote (rules not updated yet): votes are 30 s from then on.
    private var rulesCapHuddle = false
    private var cleaning = false
    private var pump: Timer?
    private var clockOpened = false

    init(model: AppModel, identity: Member, config: GameConfig, house: [String], leagueId: String = "", fixedCode: String = "") {
        self.model = model
        self.identity = identity
        self.cfg = config
        self.house = house
        self.leagueId = leagueId
        self.fixedCode = fixedCode
    }

    private func now() -> Int64 {
        return Int64(Date().timeIntervalSince1970 * 1000) + serverOffset
    }

    private func tr(_ en: String, _ he: String) -> String {
        return GameText.t(en, he, hebrew: AppText.language == "he")
    }

    private func node(_ value: Any?) -> Node { return AmuduCodec.node(value) }

    private func slotNumber(_ n: Node) -> Int { return Int(n.str("slot")) ?? 0 }

    private func currentAttempt() -> Bool {
        return OnlineRoom.openAttempts["\(uid)/\(code)"] == openAttempt
    }

    private func markAttempt() {
        OnlineRoom.openAttempts["\(uid)/\(code)"] = openAttempt
    }

    func open(join: String?, onStatus: @escaping @MainActor (String) -> Void) {
        status = { [weak self] text in
            guard let self, !self.closed else { return }
            if !self.joined, let failed = self.onOpenFailed {
                self.openTimeout?.cancel()
                failed(text)
            } else {
                onStatus(text)
            }
        }
        if join != nil {
            openTimeout = afterDelay(15) { [weak self] in
                guard let self, !self.closed, !self.joined else { return }
                self.status(self.tr("Could not connect. Check your connection and try again.", "לא הצלחנו להתחבר. בדקו את החיבור ונסו שוב."))
            }
        }
        guard let link = OnlineRoom.connection() else {
            status(tr("Online activation is pending.", "הפעלת האונליין עדיין בהמתנה."))
            return
        }
        auth = link.auth
        db = link.database
        let connectivity = link.database.reference(withPath: ".info/connected")
        let connectivityHandle = connectivity.observe(.value, with: { [weak self] snapshot in
            MainActor.assumeIsolated {
                guard let self else { return }
                let wasConnected = self.isConnected
                self.isConnected = (snapshot.value as? Bool) == true
                self.view?.networkWaiting = !self.isConnected
                if self.isConnected && !wasConnected && self.active && self.room != nil && !Kotlin.isBlank(self.uid) &&
                    self.members[self.uid] != nil {
                    self.registerPresence()
                    self.snapshotBaseline = [:]
                }
            }
        }, withCancel: { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isConnected = false
                self.view?.networkWaiting = true
            }
        })
        listeners.append((connectivity, connectivityHandle))
        if let user = link.auth.currentUser {
            connected(user.uid, join)
            return
        }
        let signIn = link.auth
        Task { @MainActor [weak self] in
            do {
                let result = try await signIn.signInAnonymously()
                self?.connected(result.user.uid, join)
            } catch {
                self?.fail(error)
            }
        }
    }

    private func connected(_ id: String, _ join: String?) {
        if closed { return }
        uid = id
        guard let database = db else { return }
        let clockRef = database.reference(withPath: ".info/serverTimeOffset")
        clockOpened = false
        let handle = clockRef.observe(.value, with: { [weak self] snapshot in
            MainActor.assumeIsolated {
                guard let self, !self.closed else { return }
                self.serverOffset = (snapshot.value as? NSNumber)?.int64Value ?? 0
                if !self.clockOpened {
                    self.clockOpened = true
                    if let join { self.enter(join) } else { self.create() }
                }
            }
        }, withCancel: { [weak self] error in
            MainActor.assumeIsolated {
                guard let self, !self.closed else { return }
                self.fail(error)
            }
        })
        listeners.append((clockRef, handle))
    }

    private var inLeague: Bool { return !Kotlin.isBlank(leagueId) }

    private func create() {
        guard let database = db else { return }
        let previous = model?.rememberedRoom()
        if Kotlin.isBlank(fixedCode) {
            let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
            var made = ""
            for _ in 0..<6 { made.append(alphabet[Int.random(in: 0..<alphabet.count)]) }
            code = made
        } else {
            code = fixedCode
        }
        let r = database.reference(withPath: OnlineRoom.root + code)
        room = r
        markAttempt()
        let stamp = now()
        var roster: [(String, Node)] = []
        var hostNode = AmuduCodec.member(identity.copy(id: uid))
        hostNode["slot"] = "0"
        hostNode.merge(joining()) { _, joining in joining }
        roster.append((uid, hostNode))
        // A league keeps its own chosen house players; a private room never reuses a human avatar.
        let candidates = inLeague ? house : AmuduCharacters.availableBots(humans: [identity], requested: house)
        let bots = Array(candidates.prefix(max(cfg.participants - 1, 0)))
        for (i, id) in bots.enumerated() {
            let c = AmuduCharacters.get(id)
            let m = Member(inLeague ? "house_\(id)" : "house\(i)", id, c.name(hebrew: identity.hebrew), bot: true, hebrew: identity.hebrew)
            var n = AmuduCodec.member(m)
            n["slot"] = String(i + 1)
            roster.append((m.id, n))
        }
        var memberNodes: Node = [:]
        var slots: Node = [:]
        for (id, n) in roster {
            memberNodes[id] = n
            slots[n.str("slot")] = id
        }
        var metaNode: Node = [:]
        metaNode["host"] = uid
        metaNode["phase"] = "lobby"
        metaNode["leaseUntil"] = stamp + 8000
        metaNode["epoch"] = 1
        metaNode["seed"] = stamp
        metaNode["league"] = leagueId
        metaNode["config"] = AmuduCodec.config(cfg)
        let initial: Node = ["meta": metaNode, "members": memberNodes, "slots": slots]
        r.setValue(initial) { [weak self] error, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let error {
                    self.fail(error)
                    return
                }
                if self.inLeague { self.model?.leagueRoomCreated() }
                self.listen()
                self.removeOldLobby(previous)
            }
        }
    }

    /// A lobby this host left behind (the app was closed while it waited in another app) goes when they open a new one.
    private func removeOldLobby(_ previous: String?) {
        guard let old = previous, old != code, let database = db else { return }
        let ref = database.reference(withPath: OnlineRoom.root + old)
        let me = uid
        Task { @MainActor in
            guard let snapshot = try? await ref.child("meta").getData() else { return }
            let n = AmuduCodec.node(snapshot.value)
            if n.str("phase") == "lobby" && n.str("host") == me { ref.removeValue { _, _ in } }
        }
    }

    private func enter(_ value: String) {
        if closed { return }
        guard let database = db else { return }
        if inLeague {
            enterRoom(value)
            return
        }
        let lookup = database.reference(withPath: "minikAmudu/leagueCodes/\(value)")
        Task { @MainActor [weak self] in
            do {
                let found = try await lookup.getData()
                guard let self else { return }
                if found.exists() {
                    self.status(self.tr("This code belongs to a league. Join it from Family league.", "הקוד הזה שייך לליגה. הצטרפו דרך ליגה משפחתית."))
                } else {
                    self.enterRoom(value)
                }
            } catch {
                self?.fail(error)
            }
        }
    }

    private func enterRoom(_ value: String) {
        if closed { return }
        guard let database = db else { return }
        code = value
        let r = database.reference(withPath: OnlineRoom.root + code)
        room = r
        markAttempt()
        let me = uid
        Task { @MainActor [weak self] in
            do {
                let snapshot = try await r.child("meta").getData()
                guard let self, !self.closed else { return }
                if !snapshot.exists() {
                    self.model?.forgetRoom(self.code)
                    self.status(self.tr("Room not found.", "החדר לא נמצא."))
                    return
                }
                self.meta = self.node(snapshot.value)
                if self.node(self.meta["config"]).num("controlsRevision") != 2.0 {
                    self.status(self.tr("Everyone needs the latest SPUD version for these controls and paint balloons.",
                                        "כולם צריכים את הגרסה העדכנית של עמודו בשביל השליטה החדשה ובלוני הצבע."))
                    return
                }
                if self.meta.str("phase") == "finished" {
                    self.model?.expiredRoom(self.code)
                    return
                }
                let required = self.meta.str("league")
                if !Kotlin.isBlank(required) && required != self.leagueId {
                    self.status(self.tr("Join this game through your family league.", "הצטרפו למשחק דרך הליגה המשפחתית."))
                    return
                }
                let mine = try await r.child("members/" + me).getData()
                if mine.exists() {
                    self.listen()
                } else if self.meta.str("phase") != "lobby" {
                    self.status(self.tr("This game has already started.", "המשחק כבר התחיל."))
                } else {
                    self.claimSlot(0)
                }
            } catch {
                self?.fail(error)
            }
        }
    }

    private func claimSlot(_ index: Int) {
        if closed { return }
        guard let r = room else { return }
        if Double(index) >= node(meta["config"]).num("participants", 6.0) {
            status(tr("This room is full.", "החדר מלא."))
            return
        }
        let me = uid
        let closedNow = closedFlag
        r.child("slots/\(index)").runTransactionBlock({ data in
            if closedNow.value { return TransactionResult.abort() }
            if let current = data.value, !(current is NSNull), (current as? String) != me {
                return TransactionResult.abort()
            }
            data.value = me
            return TransactionResult.success(withValue: data)
        }, andCompletionBlock: { [weak self] error, committed, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if self.closed {
                    if committed && self.currentAttempt() { r.child("slots/\(index)").removeValue() }
                    return
                }
                if let error {
                    self.fail(error)
                    return
                }
                if !committed {
                    self.claimSlot(index + 1)
                    return
                }
                var n = AmuduCodec.member(self.identity.copy(id: me))
                n["slot"] = String(index)
                n.merge(self.joining()) { _, joining in joining }
                // "ready" is set at once: the lobby has no Ready any more, and an older host still waits for it before Start.
                n["ready"] = true
                r.child("members/" + me).setValue(n) { [weak self] failure, _ in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        if let failure {
                            self.fail(failure)
                            return
                        }
                        if self.closed {
                            if self.currentAttempt() {
                                r.child("members/\(me)/connected").setValue(false)
                                r.updateChildValues(["members/" + me: NSNull(), "slots/\(index)": NSNull()])
                            }
                        } else {
                            self.listen()
                        }
                    }
                }
            }
        })
    }

    /// Android `registerPresence`: onDisconnect is one-shot, so it is registered again after every restored connection.
    private func registerPresence() {
        guard let r = room else { return }
        let me = uid
        r.child("members/\(me)/connected").onDisconnectSetValue(false) { [weak self] error, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let error {
                    self.fail(error, "presence")
                    return
                }
                if self.active && !self.closed {
                    r.child("members/" + me).updateChildValues(["connected": true, "motionProtocol": MotionState.VERSION, "gameProtocol": 2,
                                                                "readyStep": ReadyGate.STEP])
                }
            }
        }
    }

    private func listen() {
        guard !closed, room != nil else { return }
        joined = true
        openTimeout?.cancel()
        registerPresence()
        watch("meta") { [weak self] n in
            guard let self else { return }
            if n.isEmpty {
                self.model?.expiredRoom(self.code)
                return
            }
            self.meta = n
            self.maintainCleanup()
            self.syncRole()
            self.maybeWorld()
            self.lobby()
            if ReadyGate.excluded(self.meta).contains(self.uid) && !self.leftOut {
                self.leftOut = true
                self.model?.leftOutOfGame(self.code)
                return
            }
            self.readyUi()
        }
        watch("members") { [weak self] n in
            self?.membersChanged(n)
        }
        watch("public") { [weak self] n in
            guard let self else { return }
            if !self.authority && !n.isEmpty {
                self.latest = n
                LagDiagnostics.snapshot(n, self.now())
                self.received = uptimeMs()
                self.version += 1
                self.maybeWorld()
            }
        }
        startPump()
    }

    /// The human members that are connected (Kotlin `members.filter{!bot && connected}.keys`).
    private func connectedHumans() -> Set<String> {
        return Set(members.filter { !node($0.value).flag("bot") && node($0.value).flag("connected") }.map { $0.key })
    }

    private func membersChanged(_ n: Node) {
        let humansElsewhere = n.filter { $0.key != uid && !node($0.value).flag("bot") }
        if oldMembers.isEmpty && !humansElsewhere.isEmpty { model?.sound("connected") }
        if !oldMembers.isEmpty {
            if humansElsewhere.contains(where: { oldMembers[$0.key] == nil }) { model?.sound("connected") }
            let becameReady = humansElsewhere.contains { entry in
                let before = node(oldMembers[entry.key])
                return node(entry.value).flag("playReady") && !before.isEmpty && !before.flag("playReady")
            }
            if becameReady { model?.sound("ready") }
        }
        // No members at all means the whole room was deleted (the meta watcher says the room has ended and keeps the
        // results on screen); only a room that still has others in it can have removed this player.
        let removed = members[uid] != nil && !n.isEmpty && n[uid] == nil
        oldMembers = n
        members = n
        if removed {
            model?.removedFromLobby(code)
            return
        }
        readyUi()
        maintainCleanup()
        if authority && !starting && !reconciling && meta.str("phase") == "lobby" {
            let humanArt = n.values.filter { !node($0).flag("bot") }.map { node($0).str("character") }
            let botArt = n.values.filter { node($0).flag("bot") }.map { node($0).str("character") }
            if Kotlin.isBlank(meta.str("league")) && (botArt.contains(where: { humanArt.contains($0) }) || Set(botArt).count != botArt.count) {
                reconcileBots(fillAlone: false) {}
            }
        }
        lobby()
        maybeWorld()
        world?.connectedHumanIds = connectedHumans()
        if authority { applyDepartures() }
        if authority, let w = world {
            for a in w.actors where !a.member.bot && !node(members[a.member.id]).flag("connected") { a.move = V.zero }
        }
    }

    private func watch(_ path: String, _ block: @escaping @MainActor (Node) -> Void) {
        guard let r = room else { return }
        let ref = r.child(path)
        let handle = ref.observe(.value, with: { [weak self] snapshot in
            MainActor.assumeIsolated {
                guard let self, !self.closed, !self.deleting else { return }
                block(self.node(snapshot.value))
            }
        }, withCancel: { [weak self] error in
            MainActor.assumeIsolated {
                // A finished game's room is deleted once everyone has seen the scores; the listeners then lose their
                // permission. That is the end of the game, not an error (the owner, 2026-12-23: "the host got an error
                // and no game over").
                guard let self, !self.closed, !self.gameOver() else { return }
                self.fail(error, path)
            }
        })
        listeners.append((ref, handle))
    }

    private func lobby() {
        if meta.str("phase") != "lobby" || members.isEmpty || closed { return }
        let sig = AmuduCodec.describe(members) + meta.str("host")
        if sig == signature { return }
        signature = sig
        let players = ReadyGate.order(members).map { AmuduCodec.readMember(node(members[$0])) }
        model?.lobby(code: code, players: players, uid: uid, host: authority, onStart: { [weak self] in
            self?.start()
        }, gameConfig: try? AmuduCodec.readConfig(node(meta["config"])))
    }

    private func start() {
        if !authority || starting || meta.str("phase") != "lobby" { return }
        if reconciling {
            status(tr("Updating the house players. Tap Start in a moment.", "מעדכנים את שחקני הבית. לחצו התחלה בעוד רגע."))
            return
        }
        guard let r = room else { return }
        // Alone with house players: the room is removed and the match is played on this phone.
        if members.values.filter({ !node($0).flag("bot") }).count == 1 {
            let nodes = Kotlin.stableSorted(members.values.map { node($0) }) { slotNumber($0) < slotNumber($1) }
            let roster = nodes.map { AmuduCodec.readMember($0) }
            if roster.count < 2 {
                status(tr("Choose at least one house player.", "בחרו לפחות שחקן בית אחד."))
                return
            }
            starting = true
            deleting = true
            r.removeValue { [weak self] error, _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    if let error {
                        self.starting = false
                        self.deleting = false
                        self.fail(error)
                        return
                    }
                    do {
                        let config = try AmuduCodec.readConfig(self.node(self.meta["config"])).with(participants: roster.count)
                        let seed = self.now()
                        let e = try AmuduEngine(members: roster, config: config, seed: seed, id: self.code + "-" + String(self.now()))
                        let me = self.uid
                        let roomCode = self.code
                        let league = self.meta.str("league")
                        self.close(leave: false)
                        self.model?.offlineRoom(e, uid: me, code: roomCode, leagueId: league)
                    } catch {
                        self.starting = false
                        self.deleting = false
                        self.fail(error)
                    }
                }
            }
            return
        }
        starting = true
        reconcileBots(fillAlone: false) { [weak self] in
            guard let self, let r = self.room else { return }
            let me = self.uid
            let lease = self.now() + 8000
            // The game opens for everyone now, and waits in it until each player taps Ready.
            let gate = ReadyGate.opened(self.now(), me)
            r.child("meta").runTransactionBlock({ d in
                let host = d.childData(byAppendingPath: "host").value as? String
                let phase = d.childData(byAppendingPath: "phase").value as? String
                if host != me || phase != "lobby" { return TransactionResult.abort() }
                d.childData(byAppendingPath: "phase").value = "playing"
                d.childData(byAppendingPath: "leaseUntil").value = lease
                d.childData(byAppendingPath: "readyGate").value = gate
                return TransactionResult.success(withValue: d)
            }, andCompletionBlock: { [weak self] error, _, _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.starting = false
                    if let error { self.fail(error) }
                }
            })
        }
    }

    private func reconcileBots(fillAlone: Bool, done: @escaping @MainActor () -> Void) {
        guard let r = room else { return }
        if !Kotlin.isBlank(meta.str("league")) {
            r.child("members/\(uid)/ready").setValue(true) { [weak self] error, _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    if let error {
                        self.starting = false
                        self.fail(error)
                    } else {
                        done()
                    }
                }
            }
            return
        }
        reconciling = true
        let humans = members.values.map { AmuduCodec.readMember(node($0)) }.filter { !$0.bot }
        let bots = Kotlin.stableSorted(members.values.map { node($0) }.filter { $0.flag("bot") }) { slotNumber($0) < slotNumber($1) }
        let capacity = Kotlin.toInt(node(meta["config"]).num("participants", Double(cfg.participants)))
        let desired = (fillAlone && humans.count == 1) ? capacity - 1 : bots.count
        let ids = Array(AmuduCharacters.availableBots(humans: humans, requested: bots.map { $0.str("character") }, fillTo: desired).prefix(max(desired, 0)))
        var update: [AnyHashable: Any] = ["members/" + uid + "/ready": true]
        var used = Set(members.values.map { slotNumber(node($0)) })
        for (i, id) in ids.enumerated() {
            let previous: Node? = i < bots.count ? bots[i] : nil
            let slot: String
            if let previous {
                slot = previous.str("slot")
            } else {
                guard let free = (0..<max(capacity, 0)).first(where: { !used.contains($0) }) else { continue }
                used.insert(free)
                slot = String(free)
            }
            let bid = previous?.str("id") ?? ("houseAuto" + slot)
            let m = Member(bid, id, AmuduCharacters.get(id).name(hebrew: identity.hebrew), bot: true, hebrew: identity.hebrew)
            var n = AmuduCodec.member(m)
            n["slot"] = slot
            update["members/" + bid] = n
            update["slots/" + slot] = bid
        }
        let values = update
        Task { @MainActor [weak self] in
            do {
                _ = try await r.updateChildValues(values)
                let snapshot = try await r.child("members").getData()
                guard let self else { return }
                self.members = self.node(snapshot.value)
                self.reconciling = false
                done()
            } catch {
                guard let self else { return }
                self.starting = false
                self.reconciling = false
                self.fail(error)
            }
        }
    }

    // MARK: The Ready step (Android 5925fa6, `ReadyGate`): the game waits until every player taps Ready; the host may
    // start without them.

    private var readyOverlay: ReadyOverlay?
    private var leftOut = false
    private var gateWriting = false
    private var lastReadyUi: Int64 = 0
    private var handingOver = false
    private var handOverSent = false
    private var handOverTo = ""

    private func joining() -> Node {
        return ["readyStep": ReadyGate.STEP, "joinedAt": ServerValue.timestamp()]
    }

    /// Kotlin `value == false` on a transaction's data: only a stored Boolean false.
    nonisolated static func storedFalse(_ value: Any?) -> Bool {
        guard let n = value as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID() else { return false }
        return !n.boolValue
    }

    /// This player still has to tap Ready (a room opened by an older host has no Ready step).
    func readyGateOpen() -> Bool {
        return ReadyGate.open(meta) && !ReadyGate.excluded(meta).contains(uid)
    }

    func attachReady(_ o: ReadyOverlay) {
        readyOverlay = o
        o.onReady = { [weak self] in self?.tapReady() }
        o.onKeepWaiting = { [weak self] in self?.keepWaiting() }
        o.onStartNow = { [weak self] in self?.startNow() }
        readyUi()
    }

    private func tapReady() {
        room?.child("members/\(uid)/playReady").setValue(true) { [weak self] error, _ in
            MainActor.assumeIsolated {
                if let error { self?.fail(error, "ready") }
            }
        }
    }

    private func keepWaiting() {
        if !authority || !ReadyGate.open(meta) || handingOver { return }
        room?.child("meta/readyGate/promptAt").setValue(now() + ReadyGate.askAfterMs) { [weak self] error, _ in
            MainActor.assumeIsolated {
                if let error { self?.fail(error, "ready") }
            }
        }
    }

    private func startNow() {
        if !authority || !ReadyGate.open(meta) || handingOver { return }
        guard let r = room else { return }
        let missing = ReadyGate.waiting(members, meta).filter { $0 != uid }
        if !ReadyGate.canStartWithout(members, meta, missing) { return }
        // The host's game is the real one: the missing players leave it now, and their apps are told by excluded.
        if let e = world { for id in missing { e.depart(id) } }
        r.child("members/\(uid)/playReady").setValue(true)
        var update: [AnyHashable: Any] = ["meta/readyGate/done": true]
        for id in missing { update["meta/readyGate/excluded/\(id)"] = true }
        r.updateChildValues(update) { [weak self] error, _ in
            MainActor.assumeIsolated {
                if let error { self?.fail(error, "start without waiting players") }
            }
        }
    }

    private func readyTick(_ stamp: Int64) {
        if readyOverlay != nil && stamp - lastReadyUi >= 400 {
            lastReadyUi = stamp
            readyUi()
        }
    }

    /// What the Ready screen shows, from the room as everyone sees it.
    private func readyUi() {
        guard let o = readyOverlay else { return }
        if !ReadyGate.open(meta) {
            if meta.str("phase") != "lobby" {
                readyOverlay = nil
                model?.readyDone()
            }
            return
        }
        let waiting = ReadyGate.waiting(members, meta)
        let hebrew = identity.hebrew
        let name: (String) -> String = { [members] id in
            AmuduCodec.readMember(AmuduCodec.node(members[id])).displayName(hebrew: hebrew)
        }
        let players = ReadyGate.players(members, meta).map { id -> ReadyOverlay.Player in
            let m = node(members[id])
            return ReadyOverlay.Player(id: id, name: name(id), character: m.str("character"), ready: m.flag("playReady"), you: id == uid)
        }
        let others = waiting.filter { $0 != uid }
        o.show(ReadyOverlay.State(meReady: !waiting.contains(uid), players: players, waiting: others.map(name),
                                  asking: ReadyGate.asking(meta, members, uid, now()),
                                  canStart: ReadyGate.canStartWithout(members, meta, others),
                                  hostNow: authority && ReadyGate.gate(meta).str("firstHost") != uid))
    }

    /// The host holds its game while the Ready step is open, closes it when everyone is ready, and hands the host role
    /// on when it was asked and did not answer in time.
    private func readyHost(_ e: AmuduEngine, _ stamp: Int64) {
        let open = ReadyGate.open(meta)
        e.readyHold = open
        if !open || gateWriting { return }
        guard let r = room else { return }
        if handingOver {
            // No snapshot may still be on its way: after the hand-over the rules refuse this player's writes.
            if !handOverSent && inflightSnapshots == 0 {
                handOverSent = true
                handOver()
            }
            return
        }
        if ReadyGate.waiting(members, meta).isEmpty {
            gateWriting = true
            r.child("meta/readyGate/done").setValue(true) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.gateWriting = false }
            }
            return
        }
        if ReadyGate.handOverDue(meta, stamp) {
            guard let next = ReadyGate.nextHost(members, meta, uid) else {
                gateWriting = true
                r.child("meta/readyGate/promptAt").setValue(stamp) { [weak self] _, _ in
                    MainActor.assumeIsolated { self?.gateWriting = false }
                }
                return
            }
            handOverTo = next
            handOverSent = false
            handingOver = true
        }
    }

    private func handOver() {
        guard let r = room else {
            handingOver = false
            return
        }
        let next = handOverTo
        let me = uid
        let stamp = now()
        r.child("meta").runTransactionBlock({ d in
            let host = d.childData(byAppendingPath: "host").value as? String
            let phase = d.childData(byAppendingPath: "phase").value as? String
            let gate = d.childData(byAppendingPath: "readyGate")
            if host != me || phase != "playing" || !OnlineRoom.storedFalse(gate.childData(byAppendingPath: "done").value) {
                return TransactionResult.abort()
            }
            d.childData(byAppendingPath: "host").value = next
            let epoch = (d.childData(byAppendingPath: "epoch").value as? NSNumber)?.int64Value ?? 0
            d.childData(byAppendingPath: "epoch").value = epoch + 1
            d.childData(byAppendingPath: "leaseUntil").value = stamp + 8000
            gate.childData(byAppendingPath: "promptAt").value = stamp
            return TransactionResult.success(withValue: d)
        }, andCompletionBlock: { [weak self] error, _, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.handingOver = false
                if let error { self.fail(error, "ready host") }
            }
        })
    }

    /// Android `applyDepartures`: members who left a started game stop playing.
    private func applyDepartures() {
        for (id, value) in members where node(value).flag("left") { world?.depart(id) }
    }

    /// Android `canFinishGame`: only the host finishes a running shared game.
    func canFinishGame() -> Bool {
        return authority && world != nil && world?.result == nil
    }

    func endGame() {
        if !authority {
            status(tr("Only the room host can finish the game for everyone.", "רק מארח החדר יכול לסיים את המשחק לכולם."))
            return
        }
        world?.finish()
    }

    private func syncRole() {
        let next = meta.str("host") == uid && meta.str("phase") != "finished"
        if next != authority {
            snapshotEpoch += 1
            inflightSnapshots = 0
            snapshotBaseline = [:]
            motionPublication.reset()
            authority = next
            if authority {
                world = nil
                latest = [:]
            } else {
                stopCommands()
                view?.remote = true
            }
            maybeWorld()
        }
    }

    private func maybeWorld() {
        if closed || members.isEmpty || meta.str("phase") == "lobby" || loading { return }
        if world != nil { return }
        if authority {
            guard let r = room else { return }
            loading = true
            Task { @MainActor [weak self] in
                do {
                    let snapshot = try await r.child("checkpoint").getData()
                    guard let self else { return }
                    self.loading = false
                    if self.closed || !self.authority { return }
                    let engine: AmuduEngine
                    if snapshot.exists() {
                        engine = try AmuduCodec.create(self.node(snapshot.value))
                    } else {
                        let nodes = Kotlin.stableSorted(self.members.values.map { self.node($0) }) { self.slotNumber($0) < self.slotNumber($1) }
                        let roster = nodes.map { AmuduCodec.readMember($0) }
                        let config = try AmuduCodec.readConfig(self.node(self.meta["config"])).with(participants: self.members.count)
                        let seed = Kotlin.toLong(self.meta.num("seed"))
                        engine = try AmuduEngine(members: roster, config: config, seed: seed, id: self.code + "-" + String(seed))
                    }
                    self.world = engine
                    engine.onlineHuddles = true
                    engine.readyHold = ReadyGate.open(self.meta)
                    for a in engine.actors where !a.member.bot && !self.node(self.members[a.member.id]).flag("connected") { a.move = V.zero }
                    self.watchCommands()
                    self.model?.present(engine, uid: self.uid, network: self)
                } catch {
                    self?.loading = false
                    self?.fail(error)
                }
            }
        } else if !latest.isEmpty && SnapshotGuard.playable(latest) {
            guard let engine = try? AmuduCodec.create(latest) else { return }
            world = engine
            engine.onlineHuddles = true
            model?.present(engine, uid: uid, network: self)
        }
    }

    func attach(_ v: ArenaView) {
        view = v
        v.remote = !authority
        v.networkWaiting = !isConnected
        v.sendCommand = { [weak self] cmd in
            guard let self else { return }
            if self.authority {
                _ = self.world?.command(self.uid, UUID().uuidString.lowercased(), cmd)
                return
            }
            let key: String
            switch cmd {
            case .move: key = "move"
            case .aim: key = "aim"
            default: key = UUID().uuidString.lowercased()
            }
            if let index = self.pending.firstIndex(where: { $0.0 == key }) {
                self.pending[index] = (key, cmd)
            } else {
                self.pending.append((key, cmd))
            }
            if key != "move" && key != "aim" { self.flush() }
        }
        v.remoteUpdate = { [weak self, weak v] in
            guard let self, let v else { return }
            self.remoteUpdate(v)
        }
    }

    /// Guests play the known motion continuously between snapshots (`SnapshotPlayback`); the host alone decides
    /// catches, possession and score.
    private func remoteUpdate(_ v: ArenaView) {
        if !SnapshotGuard.playable(latest) { return }
        let frameNow = uptimeMs()
        let processingAt = DispatchTime.now().uptimeNanoseconds
        if version != applied {
            let serverNow = Double(now())
            playback.accept(v.engine, latest, received, Kotlin.clamp((serverNow - latest.num("publishedAt", serverNow)) / 1000.0, 0.0, 0.30))
            applied = version
        }
        playback.render(v.engine, frameNow)
        let elapsed = DispatchTime.now().uptimeNanoseconds &- processingAt
        LagDiagnostics.processing(Int64(elapsed / 1000))
    }

    private func watchCommands() {
        stopCommands()
        guard let r = room else { return }
        let ref = r.child("commands")
        commandsHandle = ref.observe(.childAdded, with: { [weak self] snapshot in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.listenUserCommands(snapshot.key)
            }
        }, withCancel: { [weak self] error in
            MainActor.assumeIsolated {
                guard let self, self.authority, !self.closed else { return }
                self.fail(error)
            }
        })
    }

    private func listenUserCommands(_ id: String) {
        if userCommands[id] != nil { return }
        guard let r = room else { return }
        let ref = r.child("commands/" + id)
        let handle = ref.observe(.childAdded, with: { [weak self] snapshot in
            MainActor.assumeIsolated {
                guard let self, self.authority else { return }
                if let cmd = AmuduCodec.readCommand(self.node(snapshot.value)) {
                    _ = self.world?.command(id, snapshot.key, cmd)
                }
                snapshot.ref.removeValue()
            }
        }, withCancel: { [weak self] error in
            MainActor.assumeIsolated {
                guard let self, self.authority, !self.closed else { return }
                self.fail(error)
            }
        })
        userCommands[id] = handle
    }

    private func stopCommands() {
        guard let r = room else { return }
        if let handle = commandsHandle { r.child("commands").removeObserver(withHandle: handle) }
        commandsHandle = nil
        for (id, handle) in userCommands { r.child("commands/" + id).removeObserver(withHandle: handle) }
        userCommands.removeAll()
    }

    private func flush() {
        if meta.str("phase") != "playing" || world?.result != nil {
            pending.removeAll()
            return
        }
        guard !pending.isEmpty, let r = room else { return }
        // Push keys keep the commands in the order they were given (Android `room.push().key`).
        var update: [String: Any] = [:]
        var types: [String] = []
        for (_, cmd) in pending {
            var n = AmuduCodec.command(cmd)
            let type = n.str("type")
            if !types.contains(type) { types.append(type) }
            n["at"] = ServerValue.timestamp()
            update[r.childByAutoId().key ?? UUID().uuidString.lowercased()] = n
        }
        pending.removeAll()
        let sentAt = uptimeMs()
        LagDiagnostics.sending(update)
        r.child("commands/" + uid).updateChildValues(update) { [weak self] error, _ in
            MainActor.assumeIsolated {
                LagDiagnostics.ack(uptimeMs() - sentAt, command: true)
                if let error { self?.fail(error, "command " + types.joined(separator: ", ")) }
            }
        }
    }

    private func startPump() {
        pump?.invalidate()
        pump = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.closed else { return }
                self.cycle()
            }
        }
    }

    private func cycle() {
        guard active, isConnected, let r = room, !meta.isEmpty else { return }
        if meta.str("phase") == "finished" {
            pending.removeAll()
            maintainCleanup()
            return
        }
        let stamp = now()
        if let database = db { LagDiagnostics.upload(database.reference(), uid: uid, host: authority) }
        view?.networkWaiting = !authority && (received == 0 || uptimeMs() - received > 4500)
        readyTick(stamp)
        if authority && !handingOver && stamp - lastHeartbeat > 2000 {
            lastHeartbeat = stamp
            r.child("meta/leaseUntil").setValue(stamp + 8000)
        }
        if !authority && meta.str("phase") == "playing" && meta.num("leaseUntil") < Double(stamp) && !claiming { claim() }
        flush()
        guard let e = world else { return }
        if authority { applyDepartures() }
        if authority { e.connectedHumanIds = connectedHumans() }
        let event = e.events.last?.id ?? 0
        let interval: Int64 = event > publishedEvent ? 50 : Int64(1000 / e.config.snapshotHz)
        if authority { readyHost(e, stamp) }
        if authority && !handingOver && inflightSnapshots < 4 && stamp - lastPublish >= interval {
            lastPublish = stamp
            publishedEvent = event
            let publishingHuddle = e.phase == .huddle ? e.huddleSerial : 0
            // Older Android/iOS clients retain legacy snapshots until they advertise support.
            let motionReady = members.values.map { node($0) }.filter { !$0.flag("bot") && $0.flag("connected") }
                .allSatisfy { Kotlin.toInt($0.num("motionProtocol")) >= MotionState.VERSION }
            var shared = motionPublication.encode(e, AmuduCodec.shared(e), motionReady)
            shared["publishedAt"] = stamp
            // While the Ready screen is open the players see a paused game: without this their playback clock (and older
            // apps' too) would run ahead of the held game by the whole wait. Only the public copy: the checkpoint a new host
            // starts from stays unpaused, and that host holds its game from meta/readyGate itself.
            var visible = SnapshotWire.presentation(shared)
            if e.readyHold { visible["sharedPause"] = true }
            let next: Node = ["public": visible, "checkpoint": AmuduCodec.checkpoint(e, shared: shared)]
            let delta = SnapshotDelta.between(snapshotBaseline, next)
            if JSONSerialization.isValidJSONObject(delta) {
                snapshotBaseline = next
                let epoch = snapshotEpoch
                inflightSnapshots += 1
                let sentAt = uptimeMs()
                LagDiagnostics.sending(delta)
                r.updateChildValues(delta) { [weak self] error, _ in
                    MainActor.assumeIsolated {
                        LagDiagnostics.ack(uptimeMs() - sentAt)
                        guard let self else { return }
                        if epoch == self.snapshotEpoch {
                            if let error {
                                self.snapshotBaseline = [:]
                                self.fail(error, "snapshot")
                            } else {
                                self.publishedHuddle = publishingHuddle
                            }
                            self.inflightSnapshots = max(self.inflightSnapshots - 1, 0)
                        }
                    }
                }
            } else {
                // A non-finite number cannot be stored; the next publication sends the whole state again.
                snapshotBaseline = [:]
            }
            if let result = e.result, !resultBusy {
                resultBusy = true
                let value = AmuduCodec.outcome(result)
                r.child("results/final").runTransactionBlock({ d in
                    if let current = d.value, !(current is NSNull) { return TransactionResult.abort() }
                    d.value = value
                    return TransactionResult.success(withValue: d)
                }, andCompletionBlock: { [weak self] error, _, _ in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        if let error {
                            self.resultBusy = false
                            self.fail(error)
                        } else {
                            self.recordResult(e, r)
                        }
                    }
                })
            }
        }
        manageHuddle(e)
    }

    /// After `results/final`: a league round is recorded in the league before the room is marked finished.
    private func recordResult(_ e: AmuduEngine, _ r: DatabaseReference) {
        let league = meta.str("league")
        guard !Kotlin.isBlank(league), let database = db else {
            r.child("meta/phase").setValue("finished")
            return
        }
        FamilyLeague.record(database, league, e, error: { [weak self] error in
            self?.resultBusy = false
            self?.fail(error)
        }, done: {
            r.child("meta/phase").setValue("finished")
            database.reference(withPath: "minikAmudu/leagues/\(league)/activeRoom").removeValue()
        })
    }

    private func claim() {
        guard let r = room else { return }
        claiming = true
        let me = uid
        let stamp = now()
        let answer = ReadyGate.answerMs
        r.child("meta").runTransactionBlock({ d in
            let lease = (d.childData(byAppendingPath: "leaseUntil").value as? NSNumber)?.int64Value ?? Int64.max
            if lease >= stamp || (d.childData(byAppendingPath: "phase").value as? String) != "playing" { return TransactionResult.abort() }
            d.childData(byAppendingPath: "host").value = me
            let epoch = (d.childData(byAppendingPath: "epoch").value as? NSNumber)?.int64Value ?? 0
            d.childData(byAppendingPath: "epoch").value = epoch + 1
            d.childData(byAppendingPath: "leaseUntil").value = stamp + 8000
            // A Ready step whose host was asked and never answered asks the new host at once (Android 5925fa6).
            let gate = d.childData(byAppendingPath: "readyGate")
            let prompt = (gate.childData(byAppendingPath: "promptAt").value as? NSNumber)?.int64Value ?? 0
            if OnlineRoom.storedFalse(gate.childData(byAppendingPath: "done").value) && prompt + answer <= stamp {
                gate.childData(byAppendingPath: "promptAt").value = stamp
            }
            return TransactionResult.success(withValue: d)
        }, andCompletionBlock: { [weak self] error, _, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.claiming = false
                if let error { self.fail(error) }
            }
        })
    }

    private func connectedHumanLeader(_ e: AmuduEngine, excluding target: String) -> String? {
        let keys = members.filter { entry in
            let n = node(entry.value)
            return entry.key != target && e.actor(entry.key)?.active == true && !n.flag("bot") && n.flag("connected")
        }.map { $0.key }
        return keys.min(by: Kotlin.less)
    }

    private func manageHuddle(_ e: AmuduEngine) {
        if e.phase != .huddle { return }
        guard let r = room else { return }
        let id = "h\(e.huddleSerial)"
        if id != huddleId {
            huddleId = id
            huddleMeta = [:]
            huddleResult = [:]
            huddleSuggestions = [:]
            huddleVotes = [:]
            huddleWriting = false
            huddleCommitted = false
            watch("huddles/\(id)/meta") { [weak self] n in
                guard let self else { return }
                let first = self.huddleMeta.isEmpty
                self.huddleMeta = n
                if first && !n.isEmpty && self.uid != n.str("target") {
                    self.watch("huddles/\(id)/suggestions") { [weak self] s in
                        self?.huddleSuggestions = AmuduCodec.stringMap(s).mapValues { Words.fromWire($0) }
                    }
                    self.watch("huddles/\(id)/votes") { [weak self] s in self?.huddleVotes = AmuduCodec.stringMap(s) }
                }
            }
            watch("huddles/\(id)/result") { [weak self] n in
                guard let self else { return }
                self.huddleResult = n
                if !n.isEmpty && !self.huddleWriting { self.huddleCommitted = true }
            }
        }
        // Rules intentionally require the public phase to be committed first. A local
        // optimistic snapshot is insufficient; wait for the completed publication.
        if authority && huddleMeta.isEmpty && publishedHuddle == e.huddleSerial && !creatingHuddle && now() >= nextHuddleAttempt {
            let leader = connectedHumanLeader(e, excluding: e.huddleTarget)
            // Two minutes to choose (the owner, 2026-12-23). Until the room rules allow it, they refuse a vote longer
            // than 30 s: then this one, and every later one in this app session, is 30 s, without an error on screen.
            let seconds = rulesCapHuddle ? min(e.config.huddleSeconds, AmuduCodec.RULES_HUDDLE_SECONDS) : e.config.huddleSeconds
            creatingHuddle = true
            var value: Node = [:]
            value["target"] = e.huddleTarget
            value["leader"] = leader ?? uid
            value["deadline"] = now() + Kotlin.toLong(seconds * 1000)
            value["botOnly"] = leader == nil
            value["seconds"] = seconds
            r.child("huddles/\(id)/meta").setValue(value) { [weak self] error, _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.creatingHuddle = false
                    self.nextHuddleAttempt = self.now() + 1000
                    if let error {
                        self.huddleMeta = [:]
                        if seconds > AmuduCodec.RULES_HUDDLE_SECONDS && !self.rulesCapHuddle {
                            self.rulesCapHuddle = true
                            self.nextHuddleAttempt = 0
                        } else {
                            self.fail(error)
                        }
                    }
                }
            }
        }
        if authority && !huddleResult.isEmpty && (huddleMeta.str("leader") != uid || huddleCommitted) {
            _ = e.applyHuddle(Words.fromWire(huddleResult.str("name")))
            return
        }
        if authority && !huddleMeta.isEmpty && !replacingLeader {
            let current = huddleMeta.str("leader")
            if !node(members[current]).flag("connected") {
                let replacement = connectedHumanLeader(e, excluding: e.huddleTarget)
                replacingLeader = true
                let change: [AnyHashable: Any] = ["leader": replacement ?? uid, "botOnly": replacement == nil]
                r.child("huddles/\(id)/meta").updateChildValues(change) { [weak self] _, _ in
                    MainActor.assumeIsolated { self?.replacingLeader = false }
                }
            }
        }
        castLeavingVote(e)
        if huddleMeta.isEmpty || huddleMeta.str("leader") != uid || huddleWriting { return }
        let target = huddleMeta.str("target")
        // No word anyone in the match already has, in the named player's gender (owner, 2026-12-18; Android 3ef1ec6).
        let female = e.actor(target).map { AmuduCharacters.isFemale($0.member.character) }
        if huddleMeta.flag("botOnly") {
            if Double(now()) > huddleMeta.num("deadline") {
                huddleWriting = true
                writeHuddleResult(r, id, name: Words.fallback(e.huddleSerial, hebrew: identity.hebrew, used: Words.assigned(e.actors), female: female),
                                  winner: "house")
            }
            return
        }
        let bots = members.filter { $0.key != target && e.actor($0.key)?.active == true && node($0.value).flag("bot") }
        let botIds = bots.keys.sorted(by: Kotlin.less)
        var used = Array(huddleSuggestions.values) + Words.assigned(e.actors)
        for bid in botIds where huddleSuggestions[bid] == nil {
            let word = Words.uniqueSuggestion(Int(Kotlin.hashCode(bid)), hebrew: node(bots[bid]).flag("hebrew"), used: used, female: female)
            if !Kotlin.isBlank(word) {
                used.append(word)
                r.child("huddles/\(id)/suggestions/\(bid)").setValue(word)
            }
        }
        if !huddleSuggestions.isEmpty {
            let keys = huddleSuggestions.keys.sorted(by: Kotlin.less)
            for bid in botIds where huddleVotes[bid] == nil {
                r.child("huddles/\(id)/votes/\(bid)").setValue(keys[Kotlin.floorMod(Int(Kotlin.hashCode(bid)), keys.count)])
            }
        }
        let eligible = members.keys.filter { $0 != target && e.actor($0)?.active == true }
        let deadline = huddleMeta.num("deadline")
        // The vote's own length ("seconds"; older hosts wrote none and used the game's setting).
        let voteSeconds = huddleMeta.num("seconds", e.config.huddleSeconds)
        let early = Double(now()) >= deadline - voteSeconds * 1000 + 2000 && eligible.allSatisfy { huddleVotes[$0] != nil }
        if Double(now()) >= deadline || early {
            let fallback = Words.fallback(e.huddleSerial, hebrew: identity.hebrew, used: Words.assigned(e.actors), female: female)
            let eligibleProposals = huddleSuggestions.filter { $0.key.hasPrefix("word_") || (e.actor($0.key)?.active == true && $0.key != target) }
            let eligibleVotes = huddleVotes.filter { e.actor($0.key)?.active == true && $0.key != target }
            // The children decide; the house players' votes only break a tie (Android OnlineRoom, 2026-12-23).
            let humans = Set(members.filter { !node($0.value).flag("bot") }.map { $0.key })
            let winner = AmuduEngine.huddleWinner(proposals: Set(eligibleProposals.keys), votes: eligibleVotes, humans: humans)
            huddleWriting = true
            let name = winner.flatMap { huddleSuggestions[$0] } ?? fallback
            writeHuddleResult(r, id, name: name, winner: winner ?? "fallback")
        }
    }

    private func writeHuddleResult(_ r: DatabaseReference, _ id: String, name: String, winner: String) {
        // An apostrophe travels as U+01C0 (Words.toWire): the room rules accept only letters.
        let value: [String: Any] = ["name": Words.toWire(name), "winner": winner, "at": ServerValue.timestamp()]
        r.child("huddles/\(id)/result").setValue(value) { [weak self] error, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let error {
                    self.huddleWriting = false
                    self.huddleCommitted = false
                    self.huddleResult = [:]
                    self.fail(error)
                } else {
                    self.huddleCommitted = true
                }
            }
        }
    }

    func huddleRemainingSeconds() -> Int {
        if !huddleMeta.isEmpty {
            return max(Kotlin.toInt(ceil((huddleMeta.num("deadline") - Double(now())) / 1000.0)), 0)
        }
        let deadline = world?.huddleDeadline ?? 0.0
        let time = world?.time ?? 0.0
        return max(Kotlin.toInt(ceil(deadline - time)), 0)
    }

    /// Android `propose`: one person may offer several distinct words; a deterministic, normalized key prevents two
    /// people submitting the same word concurrently, and the proposer votes for it.
    func propose(_ text: String) {
        if world?.actor(uid)?.active != true || Kotlin.isBlank(huddleId) || !Words.validSuggestion(text) || huddleMeta.str("target") == uid { return }
        guard let r = room else { return }
        let word = Words.tidy(text)
        if huddleSuggestions.values.contains(where: { Words.normalize($0) == Words.normalize(word) }) { return }
        if let w = world, Words.taken(word, Words.assigned(w.actors)) { return }
        let h = huddleId
        let key = "word_" + Words.proposalKey(word)
        let me = uid
        let wire = Words.toWire(word)
        r.child("huddles/\(h)/suggestions/\(key)").runTransactionBlock({ d in
            if let current = d.value, !(current is NSNull) { return TransactionResult.abort() }
            d.value = wire
            return TransactionResult.success(withValue: d)
        }, andCompletionBlock: { [weak self] error, committed, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let error {
                    self.fail(error, "nickname")
                    return
                }
                if committed && h == self.huddleId {
                    r.child("huddles/\(h)/votes/\(me)").setValue(key) { [weak self] failure, _ in
                        MainActor.assumeIsolated {
                            if let failure { self?.fail(failure, "nickname vote") }
                        }
                    }
                }
            }
        })
    }

    func vote(_ id: String) {
        if world?.actor(uid)?.active != true || huddleSuggestions[id] == nil || huddleMeta.str("target") == uid { return }
        guard let r = room else { return }
        r.child("huddles/\(huddleId)/votes/\(uid)").setValue(id) { [weak self] error, _ in
            MainActor.assumeIsolated {
                if let error { self?.fail(error) }
            }
        }
    }

    /// This player closed the nickname window without voting (the owner, 2026-12-29: the X made everyone wait until the
    /// time ran out). The room ends the vote early only when everyone has voted, so this player votes for the word that is
    /// winning now: one more vote for the leader keeps it the leader (`AmuduEngine.huddleWinner`), so it changes nothing.
    /// With no word yet, the vote is cast as soon as one comes (`manageHuddle`).
    func leaveHuddle() {
        guard let e = world else { return }
        if e.phase != .huddle || e.actor(uid)?.active != true || huddleMeta.isEmpty || huddleMeta.str("target") == uid || huddleVotes[uid] != nil { return }
        leftHuddle = huddleId
        castLeavingVote(e)
    }

    private var leftHuddle = ""

    private func castLeavingVote(_ e: AmuduEngine) {
        if leftHuddle != huddleId || huddleVotes[uid] != nil || !huddleResult.isEmpty { return }
        guard let r = room else { return }
        let target = huddleMeta.str("target")
        let proposals = Set(huddleSuggestions.keys.filter { $0.hasPrefix("word_") || (e.actor($0)?.active == true && $0 != target) })
        let votes = huddleVotes.filter { e.actor($0.key)?.active == true && $0.key != target }
        let humans = Set(members.filter { !node($0.value).flag("bot") }.map { $0.key })
        guard let leader = AmuduEngine.huddleWinner(proposals: proposals, votes: votes, humans: humans) else { return }
        leftHuddle = ""
        // Best effort: if the vote has just ended, the room refuses it, and that needs no message.
        r.child("huddles/\(huddleId)/votes/\(uid)").setValue(leader)
    }

    /// Android `setPaused`: only the last active human pauses the shared match (Command.Pause).
    func setPaused(_ value: Bool) {
        guard let e = world else { return }
        if e.activeHumans > 1 || e.actor(uid)?.active != true { return }
        if authority {
            if e.command(uid, UUID().uuidString.lowercased(), .pause(value: value)), let r = room {
                snapshotBaseline = [:]
                motionPublication.reset()
                let update: [AnyHashable: Any] = ["public": AmuduCodec.shared(e), "checkpoint": AmuduCodec.checkpoint(e)]
                if JSONSerialization.isValidJSONObject(update) { r.updateChildValues(update) }
            }
        } else {
            if let index = pending.firstIndex(where: { $0.0 == "pause" }) {
                pending[index] = ("pause", .pause(value: value))
            } else {
                pending.append(("pause", .pause(value: value)))
            }
            flush()
        }
    }

    func background() {
        setPaused(true)
        if !deleting, let r = room, !uid.isEmpty {
            if meta.str("phase") == "playing" && world?.result == nil {
                pending.removeAll { $0.0 == "move" }
                pending.append(("move", .move(V.zero)))
                flush()
            }
            world?.actor(uid)?.move = V.zero
            r.child("members/\(uid)/connected").setValue(false)
            if authority && meta.str("phase") == "playing" { r.child("meta/leaseUntil").setValue(0) }
        }
        active = false
        pending.removeAll()
        // The host may be sending the code on WhatsApp: the waiting lobby stays (the owner, 2026-12-23).
        if disconnectDelete && room != nil && !closed { keepRoomOnDisconnect() }
    }

    func foreground() {
        if closed { return }
        active = true
        setPaused(false)
        if room != nil && !uid.isEmpty {
            registerPresence()
            maintainCleanup()
        }
    }

    /// Android `close(leave = true)`: leaving a lobby removes this player (the host's lobby removes the room); leaving
    /// a started game marks the player as departed. `leave = false` only stops listening.
    func close(leave: Bool = true) {
        if closed { return }
        if leave, let r = room, !uid.isEmpty {
            if meta.str("phase") == "lobby" && authority {
                deleting = true
                r.removeValue()
                model?.forgetRoom(code)
            } else if meta.str("phase") == "lobby" {
                deleting = true
                let slot = node(members[uid]).str("slot")
                if !Kotlin.isBlank(slot) { r.updateChildValues(["members/" + uid: NSNull(), "slots/" + slot: NSNull()]) }
                model?.forgetRoom(code)
            } else {
                r.child("members/" + uid).updateChildValues(["connected": false, "left": true]) { [weak self] error, _ in
                    MainActor.assumeIsolated {
                        if error == nil { self?.cleanupIfUnused() }
                    }
                }
                model?.forgetRoom(code)
            }
        }
        if leave { background() }
        closed = true
        pump?.invalidate()
        pump = nil
        openTimeout?.cancel()
        detach()
        view?.sendCommand = nil
        view?.remoteUpdate = nil
    }

    /// Android `resultsVisible`: this player has seen the results; the room may be removed once everyone has.
    func resultsVisible() {
        if seenResult { return }
        guard let r = room else { return }
        seenResult = true
        r.child("members/\(uid)/resultsSeen").setValue(true) { [weak self] error, _ in
            MainActor.assumeIsolated {
                if error == nil { self?.maintainCleanup() }
            }
        }
        model?.forgetRoom(code)
    }

    func hasShownResult() -> Bool { return seenResult }

    func leaveLobby(_ done: () -> Void) {
        close()
        done()
    }

    private func maintainCleanup() {
        guard !closed, !deleting, let r = room, !members.isEmpty else { return }
        let humans = members.filter { !node($0.value).flag("bot") }
        let alone = !humans.contains { $0.key != uid && node($0.value).flag("connected") }
        // A lobby with only its host in it goes away if the app is closed, but not while the host is in another app:
        // they may be sending the code on WhatsApp (the owner, 2026-12-23: the room closed and nobody could join).
        let deleteOnDisconnect = alone && meta.str("phase") == "lobby" && active
        if deleteOnDisconnect && !disconnectDelete {
            disconnectDelete = true
            r.onDisconnectRemoveValue { [weak self] error, _ in
                MainActor.assumeIsolated {
                    if error != nil { self?.disconnectDelete = false }
                }
            }
        } else if !deleteOnDisconnect && disconnectDelete {
            keepRoomOnDisconnect()
        }
        if meta.str("phase") == "finished" && humans.allSatisfy({ !node($0.value).flag("connected") || node($0.value).flag("resultsSeen") }) {
            cleanupIfUnused()
        }
    }

    private func keepRoomOnDisconnect() {
        guard let r = room else { return }
        disconnectDelete = false
        // Cancelling a parent disconnect operation also cancels its child registrations.
        let me = uid
        r.cancelDisconnectOperations { [weak self] error, _ in
            MainActor.assumeIsolated {
                guard let self, error == nil, !self.closed else { return }
                r.child("members/\(me)/connected").onDisconnectSetValue(false)
            }
        }
    }

    private func cleanupIfUnused() {
        guard let r = room else { return }
        if cleaning { return }
        cleaning = true
        Task { @MainActor [weak self] in
            let snapshot = try? await r.child("members").getData()
            guard let self else { return }
            guard let snapshot else {
                self.cleaning = false
                return
            }
            self.removeIfUnused(r, self.node(snapshot.value))
        }
    }

    /// Removal rules recheck current connections; a concurrent reconnect wins.
    private func removeIfUnused(_ r: DatabaseReference, _ current: Node) {
        let humans = current.values.map { node($0) }.filter { !$0.flag("bot") }
        let finished = meta.str("phase") == "finished"
        if humans.contains(where: { $0.flag("connected") && (!finished || !$0.flag("resultsSeen")) }) {
            cleaning = false
            return
        }
        // This phone stops listening first, so deleting the room cannot show it an error.
        deleting = true
        if closed || finished { detach() }
        let roomCode = code
        r.removeValue { [weak self] error, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if error == nil {
                    self.model?.forgetRoom(roomCode)
                } else {
                    self.deleting = false
                    self.cleaning = false
                }
            }
        }
    }

    /// The scores are on screen or due: nothing the room does from now on is worth an error message.
    private func gameOver() -> Bool {
        return seenResult || world?.result != nil || meta.str("phase") == "finished"
    }

    private func detach() {
        for (ref, handle) in listeners { ref.removeObserver(withHandle: handle) }
        listeners.removeAll()
        stopCommands()
    }

    private func fail(_ error: Error, _ operation: String = "connection") {
        LagDiagnostics.error(operation)
        if !closed && !(gameOver() && operation != "nickname") { status(OnlineErrors.message(error)) }
        let tag = "SpudOnline"
        NSLog("%@ %@: %@", tag, operation, String(describing: type(of: error)))
    }
}

#else

/// Builds without the Firebase packages keep the same API and stay offline.
@MainActor final class OnlineRoom {
    private(set) var huddleSuggestions: [String: String] = [:]
    private(set) var huddleVotes: [String: String] = [:]
    var onOpenFailed: (@MainActor (String) -> Void)?

    init(model: AppModel, identity: Member, config: GameConfig, house: [String], leagueId: String = "", fixedCode: String = "") {}

    func open(join: String?, onStatus: @escaping @MainActor (String) -> Void) {
        let text = GameText.t("Online activation is pending.", "הפעלת האונליין עדיין בהמתנה.", hebrew: AppText.language == "he")
        if let failed = onOpenFailed { failed(text) } else { onStatus(text) }
    }

    func attach(_ v: ArenaView) {}
    func readyGateOpen() -> Bool { return false }
    func attachReady(_ o: ReadyOverlay) {}
    func canFinishGame() -> Bool { return false }
    func endGame() {}
    func setPaused(_ value: Bool) {}
    func huddleRemainingSeconds() -> Int { return 0 }
    func propose(_ text: String) {}
    func vote(_ id: String) {}
    func leaveHuddle() {}
    func background() {}
    func foreground() {}
    func close(leave: Bool = true) {}
    func resultsVisible() {}
    func hasShownResult() -> Bool { return false }
    func leaveLobby(_ done: () -> Void) { done() }
}

#endif
