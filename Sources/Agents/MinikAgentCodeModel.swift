import Foundation

/// The referral code on the Parent Area's Purchases page (behind the grown-up check): a small "Have a referral
/// code?" link that opens a field. A code is saved only when the owner's `referrers` list has it; then the line says
/// "Referral code: <code>" and cannot be changed (Android agents/AgentCodeEntry.kt and AgentCodeDialog.kt).
@MainActor
final class MinikAgentCodeModel: ObservableObject {
    enum Phase: Equatable {
        /// Only the link (or the recorded code) shows.
        case closed
        case editing
        case checking
        case saved
        case notFound
        case noConnection
        /// The server refused or did not answer in time.
        case failed
    }

    /// How long "Checking…" may show before the page says the code couldn't be checked (Android: 20 seconds).
    static let answerTimeout: Duration = .seconds(20)

    @Published private(set) var phase: Phase = .closed
    @Published var code = ""
    /// The agent this install is recorded with, as the owner's list spells it.
    @Published private(set) var recordedID: String?

    /// Nil in the apps without agents (and without Firebase): the page then shows nothing of this.
    private let engine: MinikAgentReferralEngine?
    private let timeout: Duration
    private var attempt = 0
    private var startedQAScene = false

    /// The Parent Area keeps one (outside its pages, which SwiftUI may build again) and asks the App Store again when
    /// `recordedID` changes, so a purchase made just before the code was typed counts as the agent's sale.
    init(engine: MinikAgentReferralEngine?, timeout: Duration = MinikAgentCodeModel.answerTimeout) {
        self.engine = engine
        self.timeout = timeout
        recordedID = engine?.agent?.id
    }

    var isAvailable: Bool { engine != nil }

    var isRecorded: Bool { recordedID != nil }

    /// True while the field is open (editing, checking, or showing the answer).
    var isOpen: Bool { phase != .closed }

    /// The field and Save take no input while checking and after the code was saved.
    var acceptsInput: Bool { phase != .checking && phase != .saved }

    var canSave: Bool {
        acceptsInput && !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func open() {
        guard !isRecorded, phase == .closed else { return }
        phase = .editing
    }

    /// Cancel, or Close after the code was saved.
    func close() {
        attempt += 1
        phase = .closed
        if !isRecorded { code = "" }
    }

    /// The parent edited the code: an earlier answer no longer applies.
    func codeChanged() {
        if phase == .notFound || phase == .noConnection || phase == .failed { phase = .editing }
    }

    func submit() {
        guard canSave, let engine else { return }
        attempt += 1
        let current = attempt
        phase = .checking
        engine.saveTypedCode(code) { [weak self] result, id in
            Task { @MainActor in self?.answered(result, id: id, attempt: current) }
        }
        let timeout = timeout
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: timeout)
            guard let self, self.attempt == current, self.phase == .checking else { return }
            self.phase = .failed
        }
    }

    private func answered(_ result: MinikAgentReferralEngine.TypedResult, id: String?, attempt current: Int) {
        switch result {
        case .saved, .already:
            // A late answer (after the timeout, or after Cancel) still counts: the agent is recorded.
            recordedID = id ?? engine?.agent?.id
            if let recordedID { code = recordedID }
            if attempt == current, phase == .checking || phase == .failed { phase = .saved }
        case .notFound, .noConnection, .failed:
            guard attempt == current, phase == .checking else { return }
            phase = result == .notFound ? .notFound : result == .noConnection ? .noConnection : .failed
        }
    }

    /// QA captures (minikqa.plus.parent.agent*): opens the field and sends the scene's code.
    func startQAScene(_ scene: MinikPlusQAScene) {
        guard scene.agentAnswer != nil, !startedQAScene else { return }
        startedQAScene = true
        open()
        if let typed = scene.agentTypedCode {
            code = typed
            submit()
        }
    }
}
