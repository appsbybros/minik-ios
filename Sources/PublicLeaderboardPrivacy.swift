import Combine
import Foundation

/// The avatar symbols that earlier iOS versions published with their generated aliases (`avatar_id`).
/// A record published then may still carry one, and the Top 20 shows it. Public names typed since the
/// owner's decision of 2026-12-24 are published without an avatar, as on Android.
enum PublicLeaderboardAvatar: String, CaseIterable, Codable, Sendable {
    case bolt
    case leaf
    case moon
    case rainbow
    case rocket
    case star

    var symbolName: String {
        switch self {
        case .bolt: return "bolt.fill"
        case .leaf: return "leaf.fill"
        case .moon: return "moon.stars.fill"
        case .rainbow: return "rainbow"
        case .rocket: return "rocket.fill"
        case .star: return "star.fill"
        }
    }
}

/// The public leaderboard name, typed by the child in the "New record!" dialog, as on Android
/// (LeaderboardContract.kt PublicAliases, LeaderboardPrivacyUi.choosePublicName, dialog_record_name.xml).
/// It is required (not blank after trimming) and has at most five characters, counted as Android counts
/// them (UTF-16 code units, so an emoji counts as two). It is published as the shared `user_name` field,
/// so Android and iOS names stand in the same Top 20, and it is never taken from the local child profile
/// name. It replaced iOS's generated "Adjective Noun Number" aliases (the owner, 2026-12-24).
enum PublicLeaderboardName {
    /// Android PublicAliases.MAX_LENGTH and the field's android:maxLength.
    static let maximumLength = 5

    /// firestore.rules accepts a `user_name` of 1...32 characters with no leading or trailing whitespace.
    static let maximumRemoteLength = 32

    /// Android PublicAliases.normalize: the typed text without the spaces before and after it.
    static func normalize(_ input: String) -> String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Android PublicAliases.isValid: not empty, already trimmed, at most five characters. Like the Top 20
    /// (validatedRemoteName), it also refuses control characters and direction overrides, which no
    /// keyboard types but a paste could bring, so iOS never publishes a name it would not show.
    static func isValid(_ value: String) -> Bool {
        !value.isEmpty
            && value == normalize(value)
            && value.utf16.count <= maximumLength
            && validatedRemoteName(value) == value
    }

    /// The field's android:maxLength="5": what is typed or pasted beyond five characters is dropped.
    /// Whole characters are kept, so a letter with its marks or an emoji is never cut in half.
    static func limitedInput(_ input: String) -> String {
        guard input.utf16.count > maximumLength else { return input }
        var kept = ""
        for character in input {
            let longer = kept + String(character)
            guard longer.utf16.count <= maximumLength else { break }
            kept = longer
        }
        return kept
    }

    /// A remote record's public name, shown as published by either platform: Android's and iOS's typed
    /// names, and the generated aliases of earlier iOS versions. Control characters, line separators and
    /// bidirectional embeddings, overrides and isolates are refused so a name cannot reorder or hide the
    /// rest of the row; such a record shows as "Player".
    static func validatedRemoteName(_ value: String) -> String? {
        let normalized = normalize(value)
        guard !normalized.isEmpty,
              normalized.count <= maximumRemoteLength,
              !normalized.unicodeScalars.contains(where: isDisallowedRemoteScalar) else {
            return nil
        }
        return normalized
    }

    private static func isDisallowedRemoteScalar(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .control, .lineSeparator, .paragraphSeparator:
            return true
        default:
            return (0x202A...0x202E).contains(scalar.value) || (0x2066...0x2069).contains(scalar.value)
        }
    }
}

struct PublicLeaderboardLocalState: Equatable, Sendable, Codable {
    var participationEnabled = true
    /// The public name the child typed (PublicLeaderboardName). As on Android it is kept for this
    /// child's later records.
    var selectedAlias: String?
    var pendingCandidate: RewardRecordCandidate?
    /// The best values shown when the child last chose "Not now". The alias
    /// prompt returns only after a better score, as on Android.
    var dismissedAliasPromptCandidate: RewardRecordCandidate?

    private enum CodingKeys: String, CodingKey {
        case participationEnabled
        // A new key: earlier versions saved a generated alias, an object, under "selectedAlias".
        case selectedAlias = "publicName"
        case pendingCandidate
        case dismissedAliasPromptCandidate
    }

    init(
        participationEnabled: Bool = true,
        selectedAlias: String? = nil,
        pendingCandidate: RewardRecordCandidate? = nil,
        dismissedAliasPromptCandidate: RewardRecordCandidate? = nil
    ) {
        self.participationEnabled = participationEnabled
        self.selectedAlias = selectedAlias
        self.pendingCandidate = pendingCandidate
        self.dismissedAliasPromptCandidate = dismissedAliasPromptCandidate
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // As Android's LeaderboardState.read, a saved name that breaks the rules counts as none. The
        // generated alias an earlier version saved is not read either: that child types a public name
        // with the next record that reaches the Top 20, while the parent's choice and the waiting best stay.
        let savedName = try? container.decodeIfPresent(String.self, forKey: .selectedAlias)
        selectedAlias = savedName.flatMap { PublicLeaderboardName.isValid($0) ? $0 : nil }
        pendingCandidate = try container.decodeIfPresent(RewardRecordCandidate.self, forKey: .pendingCandidate)
        dismissedAliasPromptCandidate = try container.decodeIfPresent(
            RewardRecordCandidate.self,
            forKey: .dismissedAliasPromptCandidate
        )
        // Approval-gated v1 data has no explicit opt-out preference. Preserve
        // its alias/pending candidate while adopting the new enabled default.
        participationEnabled = try container.decodeIfPresent(
            Bool.self,
            forKey: .participationEnabled
        ) ?? true
    }

    mutating func stage(_ candidate: RewardRecordCandidate) {
        guard let existing = pendingCandidate else {
            pendingCandidate = candidate
            return
        }
        let points = max(existing.points, candidate.points)
        let streak = max(existing.bestStreak, candidate.bestStreak)
        guard points != existing.points || streak != existing.bestStreak else { return }
        pendingCandidate = RewardRecordCandidate(
            scope: candidate.scope,
            points: points,
            bestStreak: streak,
            achievedAt: candidate.achievedAt
        )
    }
}

enum PublicLeaderboardLocalStoreError: Error, Equatable, Sendable {
    case encodingFailed
}

protocol PublicLeaderboardAliasProviding: Sendable {
    /// The child's typed public name (PublicLeaderboardName), if there is one.
    func selectedPublicAlias() async -> String?
}

protocol PublicLeaderboardParticipationProviding: Sendable {
    func isLeaderboardParticipationEnabled() async -> Bool
}

protocol PublicLeaderboardStateStoring:
    PublicLeaderboardAliasProviding,
    PublicLeaderboardParticipationProviding,
    Sendable {
    func loadState() async -> PublicLeaderboardLocalState
    func saveState(_ state: PublicLeaderboardLocalState) async throws
}

actor UserDefaultsPublicLeaderboardStateStore: PublicLeaderboardStateStoring {
    private static let schemaVersion = 1

    private struct Envelope: Codable {
        let schemaVersion: Int
        let state: PublicLeaderboardLocalState
    }

    let scope: RewardScope
    private let userDefaults: UserDefaults
    private let storageKeyPrefix: String

    init(
        scope: RewardScope,
        userDefaults: UserDefaults = .standard,
        storageKeyPrefix: String = "minik.public-leaderboard.v1"
    ) {
        self.scope = scope
        self.userDefaults = userDefaults
        self.storageKeyPrefix = storageKeyPrefix
    }

    func loadState() async -> PublicLeaderboardLocalState {
        guard let data = userDefaults.data(forKey: storageKey),
              let envelope = try? JSONDecoder().decode(Envelope.self, from: data),
              envelope.schemaVersion == Self.schemaVersion,
              envelope.state.pendingCandidate?.scope == nil
                || envelope.state.pendingCandidate?.scope == scope else {
            return PublicLeaderboardLocalState()
        }
        return envelope.state
    }

    func saveState(_ state: PublicLeaderboardLocalState) async throws {
        guard state.pendingCandidate?.scope == nil || state.pendingCandidate?.scope == scope,
              let data = try? JSONEncoder().encode(Envelope(
                schemaVersion: Self.schemaVersion,
                state: state
              )) else {
            throw PublicLeaderboardLocalStoreError.encodingFailed
        }
        userDefaults.set(data, forKey: storageKey)
    }

    func selectedPublicAlias() async -> String? {
        (await loadState()).selectedAlias
    }

    func isLeaderboardParticipationEnabled() async -> Bool {
        (await loadState()).participationEnabled
    }

    private var storageKey: String {
        "\(storageKeyPrefix).\(scope.product.rawValue).\(scope.ownerID.rawValue)"
    }
}

@MainActor
final class PublicLeaderboardController: ObservableObject {
    enum Status: Equatable {
        case idle
        case working
        case enabled
        case enabledWaitingForAlias
        case enabledPendingRetry
        case disabled
        case deleted
        case failed
    }

    @Published private(set) var localState = PublicLeaderboardLocalState()
    @Published private(set) var status: Status = .idle

    private let service: RewardRecordSubmissionService

    init(service: RewardRecordSubmissionService) {
        self.service = service
    }

    var participationEnabled: Bool { localState.participationEnabled }
    /// The child's public name. As on Android, the Parent Area shows it and does not change it.
    var selectedAlias: String? { localState.selectedAlias }
    var hasPendingPublication: Bool { localState.pendingCandidate != nil }
    var isWorking: Bool { status == .working }

    func refresh() async {
        localState = await service.localState()
    }

    func setParticipationEnabled(_ enabled: Bool) async {
        status = .working
        let result = await service.setParticipationEnabled(enabled)
        localState = await service.localState()
        guard enabled else {
            status = .disabled
            return
        }

        switch result {
        case .saved, .noEligibleValue, .noNewRecord:
            status = .enabled
        case .publicAliasRequired:
            status = .enabledWaitingForAlias
        case .notConfigured, .participationDisabled:
            status = .enabledPendingRetry
        case .failed:
            status = localState.participationEnabled ? .enabledPendingRetry : .failed
        }
    }

    func deletePublicRecords() async {
        status = .working
        let deleted = await service.deletePublicRecords()
        localState = await service.localState()
        status = deleted ? .deleted : .failed
    }
}
