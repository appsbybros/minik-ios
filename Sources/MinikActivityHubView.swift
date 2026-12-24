import SwiftUI
import UIKit

struct MinikActivityHubView: View {
    private enum Route {
        case language(LanguageActivityKind, LanguageIdentifier, UUID)
        case math(MathProductionActivityID, MathCurriculumLevelID, UUID)
        case ticTacToe(UUID)
        /// Android LetterBridgeFragment, a Plus game (ProductConfiguration.showsLetterBridge).
        case letterBridge(LanguageIdentifier, UUID)
        /// Android ToyStoreFragment, a Plus game (ProductConfiguration.showsToyStore).
        case toyStore(UUID)
        case pingPong(UUID)
        case parentArea
        case progress
        case records(returnToParentArea: Bool)
        case recordsLeaderboard([RemoteRecordPlacement])
        /// Android Minik Math Plus MathDailyScreen: the daily math journey's page.
        case mathDaily
        /// Android Minik Math Plus LearningProgressScreen (dc12a5c), from the Parent Area.
        case mathLearningProgress
        /// Minik Plus Learning Progress (Android LearningProgressDialog, 856ec95): from the Parent Area's
        /// Progress button, or from the intro's button after the grown-up check.
        case learningProgress(fromParentArea: Bool)
    }

    let configuration: ProductConfiguration
    @ObservedObject private var interfaceLocaleController: InterfaceLocaleController
    @ObservedObject private var learningReminderController: LearningReminderController
    /// Minik Plus and Minik Plus English: the practice reminders (the owner, 2026-12-23). Off in the other apps.
    @ObservedObject private var practiceReminderController: PracticeReminderController
    /// A tapped practice reminder (PracticeReminderNotificationDelegate).
    @ObservedObject private var practiceReminderTaps: PracticeReminderTaps
    @ObservedObject private var commerceController: MinikCommerceController
    private let adCoordinator: MinikAdCoordinator

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The Math hub's card and level text follow Dynamic Type, within what the cards hold.
    @ScaledMetric(relativeTo: .body) private var hubTextPercent: CGFloat = 100
    @State private var selectedLanguage: LanguageIdentifier
    @State private var mathLevelController: MathLevelController
    @State private var languageActivitySessionID = ActivitySessionID()
    @State private var mathActivitySessionID = ActivitySessionID()
    @State private var route: Route?
    /// The grown-up check before the Parent Area, and whether it was passed.
    @State private var parentAreaGateIsPresented = false
    @State private var parentAreaGatePassed = false
    /// One grown-up check opens the Parent Area for one visit, its own pages included.
    @State private var parentAreaVisit = ParentAreaVisit()
    /// The grown-up check was asked for by the intro's Learning Progress button, not the Parent Area.
    @State private var gateOpensLearningProgress = false
    /// The next Toy Store is a Learning Progress focused round (change rounds only, nothing saved).
    @State private var toyStoreChangeRounds = false
    /// The game opened from a Learning Progress suggestion plays its focused round (Android ARG_FOCUS): Catch the
    /// Letters (the letters mixed up) and the Hebrew Magic Lab (one topic). Nil for a game opened from the menu.
    @State private var learningFocus: LearningFocus?
    @State private var languageMenuIsPresented = false
    @State private var hasShownLanguageOpening = false
    /// The Top 20 opened by itself over the intro (RecordsAutoShowPolicy).
    @State private var recordsAutoPresented = false
    /// A dialog of the intro itself (a child's name, the grown-up check) is open.
    @State private var introIsCovered = false
    @State private var languageRewards = RewardState()
    @State private var languageWordBonusRun = 0
    @State private var pingPongCompletedMatchCount = 0
    @State private var languageLevelSettings: LanguageParentLevelSettings
    @State private var languageAutoState: LanguageAutoProgressionState
    /// Android LevelUpDialogFragment while it is open.
    @State private var languageLevelUp: LanguageLevelUpAnnouncement?
    @State private var publicAliasPromptIsPresented = false
    @State private var publicAliasChoices: [PublicLeaderboardAlias] = []
    @State private var publicAliasIsSaving = false
    @State private var pendingPublicationNoticeIsPresented = false
    @State private var lastPendingNoticeKey: String?
    /// The playing child's public Top 20 controls; replaced when another child plays.
    @State private var publicLeaderboardController: PublicLeaderboardController
    /// The children on this device and whose progress is in place (Android IntroScreen).
    @StateObject private var childProfiles: ChildProfileStore
    /// The daily math journey (Android Math Plus AppState's daily route): the saved journey,
    /// whether its activity is being played now, and whether a stage was just completed
    /// (Android dailyActive and dailyFinished, kept while the app runs).
    @State private var mathDailyJourney = MathDailyJourneyRepository().load()
    @State private var mathDailyIsPlaying = false
    @State private var mathDailyFinished = false
    /// Android Math Plus AppState's practice records (dc12a5c): the launch whose round was
    /// already counted, and the level of the launch's latest answer.
    @State private var mathPracticeRoundLaunchID: UUID?
    @State private var mathPracticeAnswerLevel: (launchID: UUID, levelID: MathCurriculumLevelID)?
    /// Android AppState.finishDemo (dc12a5c): examples finished or skipped while the app runs.
    @State private var finishedMathDemos: Set<MathProductionActivityID> = []
    /// Where the Math hub's board and rows are while it scrolls, for its "More below" cue.
    @State private var hubScrollTracker = MinikHubScrollTracker()
    @State private var mathHubContinuesBelow = false

    private let mathFactory: MathActivitySessionFactory
    private let mathM1Factory: MathM1ActivitySessionFactory?
    private let mathM2Factory: MathM2ActivitySessionFactory?
    private let mathM3Factory: MathM3ActivitySessionFactory?
    private let mathM4Factory: MathM4ActivitySessionFactory?
    private let mathM5Factory: MathM5ActivitySessionFactory?
    private let mathM6Factory: MathM6ActivitySessionFactory?
    private let mathM7Factory: MathM7ActivitySessionFactory?
    private let mathM8Factory: MathM8ActivitySessionFactory?
    private let mathM9Factory: MathM9ActivitySessionFactory?
    private let mathM10Factory: MathM10ActivitySessionFactory?
    private let progressRepository: LocalProgressRepository
    @State private var wordRewardService: LanguageWordPracticeRewardService
    private let rewardRepository: LocalRewardRepository
    private let rewardService: LocalRewardService
    /// The playing child's record submissions, under that child's own public identity.
    @State private var rewardRecordSubmissionService: RewardRecordSubmissionService
    private let injectedRecordsRepository: (any RecordsRepository)?
    /// The online Top 20 is set up in this build (Android's fireBaseInitiated), so
    /// it may open by itself.
    private let publicRecordsConfigured: Bool
    @State private var outcomeDispatcher: ActivityOutcomeDispatcher
    /// Runs only while a practice or game screen is open and the app is active; the
    /// dispatcher measures each answer's practice time with it.
    @State private var practiceClock: PracticeTimeClock

    private let learnedLanguageRepository: LearnedLanguageRepository
    private let languageLevelRepository: LanguageParentLevelSettingsRepository
    private let languageAutoRepository: LanguageAutoProgressRepository

    @MainActor
    init(
        configuration: ProductConfiguration,
        interfaceLocaleController: InterfaceLocaleController,
        learningReminderController: LearningReminderController,
        practiceReminderController: PracticeReminderController,
        commerceController: MinikCommerceController,
        adCoordinator: MinikAdCoordinator,
        learnedLanguageRepository: LearnedLanguageRepository = LearnedLanguageRepository(),
        languageLevelRepository: LanguageParentLevelSettingsRepository = LanguageParentLevelSettingsRepository(),
        languageAutoRepository: LanguageAutoProgressRepository = LanguageAutoProgressRepository(),
        remoteRecordsRepository: (any RecordsRepository)? = nil
    ) {
        self.configuration = configuration
        self.interfaceLocaleController = interfaceLocaleController
        self.learningReminderController = learningReminderController
        self.practiceReminderController = practiceReminderController
        _practiceReminderTaps = ObservedObject(wrappedValue: PracticeReminderTaps.shared)
        self.commerceController = commerceController
        self.adCoordinator = adCoordinator
        self.learnedLanguageRepository = learnedLanguageRepository
        self.languageLevelRepository = languageLevelRepository
        self.languageAutoRepository = languageAutoRepository
        StoreScreenshotSampleData.seedIfNeeded(product: configuration.variant)
        // Before anything per child is loaded: an exchange of children that a
        // stopped app left half done is completed first.
        let activeLearner = ChildProfileStore.activeLearnerAfterRecovery(for: configuration.variant)
        // Learning Progress (Android a9a3f88): Hebrew and English progress apart, once, before any is read.
        ChildProfileStore.splitLearningLanguageProgressOnce(for: configuration.variant)
        _childProfiles = StateObject(wrappedValue: ChildProfileStore(product: configuration.variant))
        self.mathFactory = MathActivitySessionFactory(configuration: configuration)
        let progressRepository = LocalProgressRepository()
        self.progressRepository = progressRepository
        let rewardRepository = LocalRewardRepository()
        let rewardService = LocalRewardService(repository: rewardRepository)
        self.rewardRepository = rewardRepository
        self.rewardService = rewardService
        // The playing child's own public identity, alias and pending best (the
        // guest keeps the identity the app had before child profiles).
        let records = ChildProfileRecordsComposition.make(
            product: configuration.variant,
            ownerID: activeLearner.rewardOwnerID,
            injectedRepository: remoteRecordsRepository
        )
        let rewardRecordSubmissionService = records.submission
        _rewardRecordSubmissionService = State(initialValue: rewardRecordSubmissionService)
        self.injectedRecordsRepository = remoteRecordsRepository
        self.publicRecordsConfigured = records.isConfigured
        _publicLeaderboardController = State(initialValue: PublicLeaderboardController(
            service: rewardRecordSubmissionService
        ))
        let wordRewardService = LanguageWordPracticeRewardService(repository: rewardRepository)
        _wordRewardService = State(initialValue: wordRewardService)
        _languageRewards = State(initialValue: ((try? rewardRepository.loadLedger()) ?? RewardLedger()).state(
            for: RewardScope(ownerID: .localDefault, product: configuration.variant)
        ))
        let practiceClock = PracticeTimeClock()
        _practiceClock = State(initialValue: practiceClock)
        _outcomeDispatcher = State(initialValue: ActivityOutcomeDispatcher(
            progressSink: progressRepository,
            rewardHandler: { event in
                if let rewardEvent = LanguageLetterPairsRewardMapper.rewardEvent(for: event) {
                    _ = try rewardService.process(rewardEvent, policy: .androidLetterPairsReference)
                }
                if let rewardEvent = LanguageTowerRewardMapper.rewardEvent(for: event) {
                    _ = try rewardService.process(rewardEvent, policy: .androidTowerReference)
                }
                if let rewardEvent = LanguagePictureMemoryRewardMapper.rewardEvent(for: event) {
                    _ = try rewardService.process(rewardEvent, policy: .androidPictureMemoryReference)
                }
                // Letter Bridge: +1 point for a brick in its place, 0 and the streak ended for a
                // wrong one (Android scoreCorrect and scoreWrong).
                if let rewardEvent = LetterBridgeRewardMapper.rewardEvent(for: event) {
                    _ = try rewardService.process(rewardEvent, policy: .androidLetterBridgeReference)
                }
                // Clap the Syllables: +1 point and the streak for a right answer, 0 and the streak
                // ended for a wrong one (Android scoreCorrect and scoreWrong).
                if let rewardEvent = SyllablesRewardMapper.rewardEvent(for: event) {
                    _ = try rewardService.process(rewardEvent, policy: .androidSyllablesReference)
                }
                // The flying-Minik games, Big · Small · Equal and the Number and Shape Bridges: +1 point and the
                // streak for a right answer, 0 and the streak ended for a wrong one (Android scoreCorrect and
                // scoreWrong in each fragment).
                if let rewardEvent = CatchGameRewardMapper.rewardEvent(for: event) {
                    _ = try rewardService.process(rewardEvent, policy: .androidCatchGamesReference)
                }
                if let rewardEvent = BigSmallEqualRewardMapper.rewardEvent(for: event) {
                    _ = try rewardService.process(rewardEvent, policy: .androidBigSmallEqualReference)
                }
                if let rewardEvent = SequenceBridgeRewardMapper.rewardEvent(for: event) {
                    _ = try rewardService.process(rewardEvent, policy: .androidSequenceBridgeReference)
                }
                try wordRewardService.processAttempt(event)
            },
            practiceClock: practiceClock
        ))
        self.mathM1Factory = configuration.variant == .minikMath
            ? MathM1ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM2Factory = configuration.variant == .minikMath
            ? MathM2ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM3Factory = configuration.variant == .minikMath
            ? MathM3ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM4Factory = configuration.variant == .minikMath
            ? MathM4ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM5Factory = configuration.variant == .minikMath
            ? MathM5ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM6Factory = configuration.variant == .minikMath
            ? MathM6ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM7Factory = configuration.variant == .minikMath
            ? MathM7ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM8Factory = configuration.variant == .minikMath
            ? MathM8ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM9Factory = configuration.variant == .minikMath
            ? MathM9ActivitySessionFactory(configuration: configuration)
            : nil
        self.mathM10Factory = configuration.variant == .minikMath
            ? MathM10ActivitySessionFactory(configuration: configuration)
            : nil
        _selectedLanguage = State(initialValue:
            learnedLanguageRepository.load(for: configuration)
                ?? Self.defaultLearnedLanguage(for: configuration)
        )
        let initialLanguageSettings = configuration.contentDomain == .language
            ? languageLevelRepository.load(for: configuration.variant)
            : .androidDefault
        _languageLevelSettings = State(initialValue: initialLanguageSettings)
        _languageAutoState = State(initialValue: languageAutoRepository.load(
            scope: LanguageAutoScope(product: configuration.variant),
            currentLevel: initialLanguageSettings.wordLevel
        ))
        let persistedMathState = LocalMathLevelRepository().load()
        let mathController = MathLevelController(state: persistedMathState)
        _mathLevelController = State(initialValue: mathController)
    }

    private var languageFactory: LanguageActivitySessionFactory {
        LanguageActivitySessionFactory(
            configuration: configuration,
            vocabularyLevel: languageLevelSettings.wordLevel,
            vocabularyRamp: languageAutoState.ramp
        )
    }

    private var reloadedLanguageFactory: LanguageActivitySessionFactory {
        let settings = languageLevelRepository.load(for: configuration.variant)
        let state = languageAutoRepository.load(
            scope: LanguageAutoScope(product: configuration.variant),
            currentLevel: settings.wordLevel
        )
        return LanguageActivitySessionFactory(
            configuration: configuration,
            vocabularyLevel: settings.wordLevel,
            vocabularyRamp: state.ramp
        )
    }

    var body: some View {
        ZStack {
            destination
                .environment(\.languageRewardState, languageRewards)
                .environment(\.languageWordBonusRun, languageWordBonusRun)
                .environment(\.languageEncouragementEnabled, EncouragementPreferenceRepository().load(for: configuration.variant))
                .environment(\.mathReadAloudEnabled, MathReadAloudPreferenceRepository().load())
        }
        .overlay {
            if configuration.contentDomain == .language, case .parentArea = route {
                ZStack {
                    Color.black.opacity(0.18).ignoresSafeArea()
                    parentAreaContent
                }
            }
        }
        .overlay {
            if let levelUp = languageLevelUp {
                LanguageLevelUpView(announcement: levelUp) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        languageLevelUp = nil
                    }
                }
                .id(levelUp.id)
                .transition(.opacity)
            }
        }
        .overlay {
            if recordsAutoPresented {
                LanguageRecordsDialog(product: configuration.variant, offersAutomaticOptOut: true) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        recordsAutoPresented = false
                    }
                }
                .transition(.opacity)
            }
        }
        .overlay {
            if configuration.contentDomain == .language && !hasShownLanguageOpening {
                LanguageOpeningView(onFinish: { hasShownLanguageOpening = true })
            }
        }
        .overlay {
            if publicAliasPromptIsPresented {
                publicAliasPrompt
            } else if pendingPublicationNoticeIsPresented {
                pendingPublicationNotice
            }
        }
        // iOS only (owner, 2 November 2026): the Parent Area opens after the grown-up check,
        // so its settings are parental controls (App Store age rating: Parental Controls = Yes).
        // Android's Parent Area opens without one; keep this gate when porting from Android.
        // Every app that shows ParentAreaView opens it only here (owner, 15 November 2026: the
        // App Review reply for Minik Plus), and the check covers the whole visit: the actions
        // inside run without asking again. The Parent Area opens once the check's sheet has
        // gone, as one sheet cannot open while another is closing.
        .sheet(isPresented: $parentAreaGateIsPresented, onDismiss: {
            let opensLearningProgress = gateOpensLearningProgress
            gateOpensLearningProgress = false
            if parentAreaGatePassed {
                parentAreaGatePassed = false
                if opensLearningProgress {
                    // The intro's Learning Progress button (Android: behind the parents' check, over the intro).
                    route = .learningProgress(fromParentArea: false)
                } else {
                    parentAreaVisit.grownUpCheckPassed()
                    route = .parentArea
                }
            }
        }) {
            ParentalGateView(
                onCancel: { parentAreaGateIsPresented = false },
                onUnlock: {
                    parentAreaGatePassed = true
                    parentAreaGateIsPresented = false
                }
            )
        }
        .sheet(isPresented: parentAreaPresented) {
            parentAreaContent
                // The family card opened from the Parent Area is drawn here, above the sheet (only
                // the FamilyOverlay that appeared last draws it).
                .overlay { if configuration.variant.showsFamilyMessages { FamilyOverlay() } }
                .presentationDetents([.fraction(0.82), .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(.clear)
                .presentationCornerRadius(34)
                // The hub's light rainbow-sky design: the sheet stays light as well.
                .preferredColorScheme(.light)
        }
        .onChange(of: scenePhase) { oldPhase, newPhase in
            guard configuration.contentDomain == .language,
                  oldPhase != .background,
                  newPhase == .background else { return }
            languageAutoState.applicationDidStop()
            languageAutoRepository.save(languageAutoState)
        }
        .onChange(of: practiceIsOnScreen, initial: true) { wasOnScreen, onScreen in
            practiceClock.setRunning(onScreen)
            // Learning Progress: the day's practice time (Android practice:<slot>:<day>:seconds).
            LearningRecorder.practiceVisible(onScreen)
            // The practice reminders: today may be a day of practice now, so today's reminder may go.
            if wasOnScreen && !onScreen {
                Task { await practiceReminderController.practiceChanged() }
            }
        }
        // The practice reminders (Android PracticeRemindersHome): the first-launch prompt and a tapped weekly
        // progress message wait until the home screen itself shows; any tapped reminder brings the home screen.
        .task(id: practiceReminderWaitsForHome) {
            await waitForHomeForPracticeReminders()
        }
        .onChange(of: practiceReminderTaps.homeRequests) { _, _ in
            openHomeFromPracticeReminder()
        }
        .onAppear(perform: syncLearningRecorder)
        .onChange(of: languageLevelSettings.wordLevel) { _, _ in syncLearningRecorder() }
        // Leaving the Parent Area and its pages ends the visit: the next one asks again.
        .onChange(of: routeBelongsToParentAreaVisit) { _, belongs in
            if !belongs { parentAreaVisit.leave() }
        }
        .onChange(of: hasShownLanguageOpening) { _, hasShown in
            if hasShown {
                presentRecordsAutomaticallyIfAllowed()
            }
        }
        // Android retries a pending deletion whenever the app comes to the front
        // (RecordsDetails, onActivityStarted).
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                cleanUpDeletedChildrenPublicRecords()
            }
        }
        .onAppear(perform: applyStoreScreenshotScene)
        // Android's intro selects the last chosen child when it opens (selectUser),
        // which brings back that child's interface language if another is showing.
        .onAppear(perform: followChildInterfaceLanguage)
        // Public records of children deleted earlier whose deletion did not finish.
        .onAppear(perform: cleanUpDeletedChildrenPublicRecords)
    }

    /// Android IntroFragment opens the Top 20 by itself once the opening is over.
    /// It now does so only as RecordsAutoShowPolicy allows: once per launch, with
    /// "show automatically" on and at least 100 points; never over another screen
    /// or in the App Store screenshot scenes.
    private func presentRecordsAutomaticallyIfAllowed() {
        guard configuration.contentDomain == .language,
              StoreScreenshotScene.name == nil,
              route == nil,
              !languageMenuIsPresented,
              // Opened from the weekly progress message: the parent asked to see the progress, so it comes first
              // (the parents' gate, then Learning Progress), not the children's Top 20 (Android 6c04ada).
              !practiceReminderTaps.openProgressPending,
              publicRecordsConfigured,
              RecordsAutoShowPolicy.claimAutomaticShowing(points: languageRewards.points) else { return }
        withAnimation(.easeOut(duration: 0.2)) {
            recordsAutoPresented = true
        }
    }

    /// App Store screenshot captures open one screen at launch; see StoreScreenshotScene.
    private func applyStoreScreenshotScene() {
        guard let scene = StoreScreenshotScene.name, route == nil else { return }
        hasShownLanguageOpening = scene != "opening"
        if let raw = StoreScreenshotScene.value(after: "language"),
           let activity = LanguageActivityKind(rawValue: raw) {
            launchLanguageActivity(activity)
        } else if let raw = StoreScreenshotScene.value(after: "math"),
                  let activity = MathProductionActivityID(rawValue: raw) {
            route = .math(activity, selectedMathLevelID, UUID())
            mathActivitySessionID = ActivitySessionID()
        } else if scene == "progress" {
            route = .progress
        } else if scene == "parents" || MinikPlusQAScene.current?.opensParentPurchases == true {
            // App Store screenshot captures and the Purchases page's QA captures (minikqa.plus.parent.*) only.
            parentAreaVisit.grownUpCheckPassed()
            route = .parentArea
        } else if scene == "menu" || scene == "menu.games" || LanguageMenuQAScene.opensMenu(scene) {
            // The Language activity menu; "menu.games" scrolls it to its end and
            // "minikqa.menu.<category>" to that category (LanguageMenuView.applyStoreScreenshotScroll).
            languageMenuIsPresented = true
        }
    }

    private var parentAreaContent: some View {
        ParentAreaView(
            configuration: configuration,
            interfaceLocaleController: interfaceLocaleController,
            selectedLanguage: selectedLanguage,
            languageLevelSettings: languageLevelSettings,
            mathLevelState: configuration.contentDomain == .math ? mathLevelController.state : nil,
            learningReminderController: learningReminderController,
            practiceReminderController: practiceReminderController.isEnabled ? practiceReminderController : nil,
            commerceController: commerceController,
            publicLeaderboardController: publicLeaderboardController,
            onSelectLanguage: selectLearnedLanguage,
            onSetLanguageLevels: setLanguageLevels,
            onSetMathMode: setMathLevelMode,
            onSelectMathLevel: selectManualMathLevel,
            // Minik Plus: Learning Progress, whose second tab has the charts (Android 856ec95).
            onShowProgress: {
                route = LearningRecorder.isAvailable(in: configuration.variant)
                    ? .learningProgress(fromParentArea: true)
                    : .progress
            },
            onShowRecords: { route = .records(returnToParentArea: true) },
            onShowLearningProgress: configuration.contentDomain == .math
                ? { route = .mathLearningProgress }
                : nil,
            onExit: { route = nil }
        )
    }

    @ViewBuilder
    private var destination: some View {
        switch route {
        case .none, .parentArea:
            if configuration.contentDomain == .language {
                languageHome
            } else {
                hubBody
            }
        case .language(let activity, let language, let launchID):
            languageDestination(for: activity, language: language)
                .id(launchID)
        case .math(let activity, let levelID, let launchID):
            mathDestination(for: activity, levelID: levelID)
                .id(launchID)
                // Android MathDailyScreen: the journey's progress line above the day's activity.
                .safeAreaInset(edge: .top, spacing: 0) {
                    if mathDailyIsPlaying {
                        mathDailyProgressLine
                    }
                }
        case .mathDaily:
            MathDailyJourneyView(
                state: mathDailyJourney,
                isFinished: mathDailyFinished,
                onStart: startMathDailyActivity,
                onNext: acknowledgeMathDaily,
                onClose: closeMathDaily
            )
        case .ticTacToe(let launchID):
            TicTacToeView(
                onResolvedRound: recordLanguageTicTacToeCompletion,
                onCompletedRound: { recordLanguageAdOpportunity(.languageTicTacToe) },
                onExit: returnToHub
            )
                .id(launchID)
        case .letterBridge(let language, let launchID):
            LetterBridgeView(
                language: language,
                onAttempt: recordLetterBridgeAttempt,
                onExit: returnToHub
            )
                .id(launchID)
        case .toyStore(let launchID):
            ToyStoreView(learnsHebrew: toyStoreLearnsHebrew, changeRounds: toyStoreChangeRounds,
                         onAnswer: recordToyStoreAnswer, onExit: returnToHub)
                .id(launchID)
        case .pingPong(let launchID):
            MathPingPongChooser(
                commerce: commerceController,
                onCompletedMatch: { recordLanguageAdOpportunity(.mathRound) },
                onExit: returnToHub
            )
                .id(launchID)
        case .progress:
            ProgressStatisticsView(
                model: progressReadModel,
                onBack: returnFromParentAreaPage
            )
        case .learningProgress(let fromParentArea):
            LearningProgressView(
                configuration: configuration,
                childProfiles: childProfiles,
                learnedLanguage: selectedLanguage,
                onPractice: practiceFromLearningProgress,
                onClose: {
                    if fromParentArea {
                        returnFromParentAreaPage()
                    } else {
                        route = nil
                    }
                }
            )
        case .mathLearningProgress:
            MathLearningProgressView(
                records: MathPracticeHistoryRepository().load(),
                levelID: selectedMathLevelID,
                onPractice: startMathPractice,
                onBack: returnFromParentAreaPage
            )
        case .records(let returnToParentArea):
            RecordsStreaksView(
                model: recordsReadModel,
                onBack: {
                    if returnToParentArea {
                        returnFromParentAreaPage()
                    } else {
                        route = nil
                    }
                }
            )
        case .recordsLeaderboard(let highlightedPlacements):
            RecordsLeaderboardView(
                product: configuration.variant,
                highlightedPlacements: highlightedPlacements,
                onClose: returnToHub
            )
        }
    }

    /// The Parent Area or one of its own pages (Progress, Records, Learning progress) is open.
    private var routeBelongsToParentAreaVisit: Bool {
        switch route {
        case .parentArea, .progress, .mathLearningProgress:
            return true
        case .learningProgress(let fromParentArea):
            return fromParentArea
        case .records(let returnToParentArea):
            return returnToParentArea
        default:
            return false
        }
    }

    /// Back from a Parent Area page: to the Parent Area within the visit the grown-up check
    /// opened, else to the hub, never into the Parent Area without the check.
    private func returnFromParentAreaPage() {
        route = parentAreaVisit.backFromPageOpensParentArea ? .parentArea : nil
    }

    /// A practice or game screen is open and the app is active: practice time runs.
    private var practiceIsOnScreen: Bool {
        guard scenePhase == .active else { return false }
        switch route {
        case .language, .math, .ticTacToe, .letterBridge, .toyStore, .pingPong: return true
        case .parentArea, .progress, .records, .recordsLeaderboard, .mathDaily, .mathLearningProgress, .none,
             .learningProgress:
            return false
        }
    }

    /// The practice reminders have something for the home screen: the first-launch prompt, or a tapped weekly
    /// progress message.
    private var practiceReminderWaitsForHome: Bool {
        practiceReminderController.isEnabled
            && (practiceReminderTaps.openProgressPending || practiceReminderController.firstPromptPending)
    }

    /// The home screen itself, with nothing over it (Android IntroScreen.homeScreenShowing): the app in front, the
    /// opening animation over, the intro with no game, menu, Plus window, dialog, check or offer above it.
    private var practiceReminderHomeShowing: Bool {
        configuration.contentDomain == .language
            && UIApplication.shared.applicationState == .active
            && hasShownLanguageOpening
            && route == nil
            && !languageMenuIsPresented
            && !commerceController.showsPaywall
            && !parentAreaGateIsPresented
            && !recordsAutoPresented
            && languageLevelUp == nil
            && !publicAliasPromptIsPresented
            && !pendingPublicationNoticeIsPresented
            && !introIsCovered
            && ParentEmailOffer.shared.session == nil
    }

    /// Android PracticeRemindersHome.watch: every 700 ms; it acts once the home screen showed at two checks in a row,
    /// so a dialog that is just opening or closing is not run over. The progress message first (Learning Progress
    /// through the parents' gate), then the system's first-launch prompt, once.
    private func waitForHomeForPracticeReminders() async {
        guard practiceReminderWaitsForHome else { return }
        var steadyChecks = 0
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            steadyChecks = practiceReminderHomeShowing ? steadyChecks + 1 : 0
            guard steadyChecks >= 2 else { continue }
            steadyChecks = 0
            if practiceReminderTaps.takeOpenProgress() {
                if LearningRecorder.isAvailable(in: configuration.variant) {
                    gateOpensLearningProgress = true
                    parentAreaGateIsPresented = true
                }
            } else if practiceReminderController.firstPromptPending {
                // Its own task: this one ends as soon as nothing waits any more.
                let controller = practiceReminderController
                Task { await controller.askAtFirstLaunch() }
                return
            } else {
                return
            }
        }
    }

    /// A tapped practice reminder opens the home screen (Android: MainActivity with CLEAR_TOP), from a game too.
    private func openHomeFromPracticeReminder() {
        guard practiceReminderController.isEnabled, configuration.contentDomain == .language else { return }
        if route != nil {
            returnToHub()
        }
        languageMenuIsPresented = false
    }

    private var parentAreaPresented: Binding<Bool> {
        Binding(
            get: {
                if configuration.contentDomain != .language, case .parentArea = route { return true }
                return false
            },
            set: { isPresented in
                if !isPresented, case .parentArea = route {
                    route = nil
                }
            }
        )
    }

    /// The menu's Trophy opens the Top 20 as a dialog over the menu itself, as
    /// Android's RecordsLeaderboardDialogFragment does, so it needs no route.
    @ViewBuilder
    private var languageHome: some View {
        if languageMenuIsPresented {
            LanguageMenuView(
                configuration: configuration,
                learnedLanguage: selectedLanguage,
                onSelect: launchLanguageActivity,
                onHome: { languageMenuIsPresented = false; route = nil }
            )
        } else {
            LanguageIntroView(
                rewards: languageRewards,
                variant: configuration.variant,
                childProfiles: childProfiles,
                commerceController: commerceController,
                onLearnerChanged: learnerDidChange,
                onPractice: {
                    guard activitiesAreUnlocked() else { return }
                    languageMenuIsPresented = true
                },
                onParentArea: { parentAreaGateIsPresented = true },
                // Learning Progress (Android a9a3f88 and 856ec95): the learning language under the child's
                // name, one tap, no grown-up check; the button under Practice, behind the check.
                learnedLanguage: selectedLanguage,
                onSelectLearnedLanguage: configuration.isLearningLanguageSelectionAvailable
                    ? selectLearnedLanguage : nil,
                onLearningProgress: LearningRecorder.isAvailable(in: configuration.variant) ? {
                    gateOpensLearningProgress = true
                    parentAreaGateIsPresented = true
                } : nil,
                onCoverChanged: { introIsCovered = $0 }
            )
        }
    }

    /// A child was added, chosen or deleted on the Intro, so every per-child value
    /// in place now belongs to the learner on screen: the app takes that child's
    /// interface language, the hub reloads what it keeps in memory, and the Top 20
    /// follows that learner's own public identity.
    private func learnerDidChange() {
        followChildInterfaceLanguage()
        refreshLanguageRewards()
        languageWordBonusRun = 0
        selectedLanguage = learnedLanguageRepository.load(for: configuration)
            ?? Self.defaultLearnedLanguage(for: configuration)
        if configuration.contentDomain == .language {
            let settings = languageLevelRepository.load(for: configuration.variant)
            languageLevelSettings = settings
            languageAutoState = languageAutoRepository.load(
                scope: LanguageAutoScope(product: configuration.variant),
                currentLevel: settings.wordLevel
            )
        }
        let records = ChildProfileRecordsComposition.make(
            product: configuration.variant,
            ownerID: childProfiles.activeLearner.rewardOwnerID,
            injectedRepository: injectedRecordsRepository
        )
        rewardRecordSubmissionService = records.submission
        publicLeaderboardController = PublicLeaderboardController(service: records.submission)
        lastPendingNoticeKey = nil
        cleanUpDeletedChildrenPublicRecords()
        syncLearningRecorder()
    }

    /// Android IntroScreen.selectUser, which runs for the added child, the chosen
    /// child, and the first child left after a deletion: a child with an
    /// interface language of their own brings it back. When the last child was
    /// deleted, the guest's values return but the language on screen stays, as
    /// setNoUsersExistView changes no language.
    private func followChildInterfaceLanguage() {
        guard case .child(_) = childProfiles.activeLearner else { return }
        interfaceLocaleController.applyLearnerChoice()
    }

    /// Android deletes a removed child's public Top 20 records
    /// (LeaderboardState.removeSlot). Each deleted child's records are deleted
    /// through that child's own identity, right after the deletion and again at
    /// later launches and whenever the app comes back to the front, until it
    /// succeeds, as Android's outbox keeps the deletion pending until then.
    private func cleanUpDeletedChildrenPublicRecords() {
        guard configuration.contentDomain == .language else { return }
        let profiles = childProfiles
        for ownerID in profiles.beginPublicRecordCleanups() {
            let submission = ChildProfileRecordsComposition.make(
                product: configuration.variant,
                ownerID: ownerID
            ).submission
            Task {
                // Deletion is offered only once participation is off, as in the Parent Area.
                _ = await submission.setParticipationEnabled(false)
                let deleted = await submission.deletePublicRecords()
                await MainActor.run {
                    profiles.finishPublicRecordCleanup(for: ownerID, deleted: deleted)
                }
            }
        }
    }

    /// Minik Plus: no activity, game or practice opens while the free week has not started or is
    /// over; the welcome screen or the wall (RootView) shows instead. The other apps are never locked.
    private func activitiesAreUnlocked() -> Bool {
        !commerceController.evaluateAccess()
    }

    private func launchLanguageActivity(_ activity: LanguageActivityKind) {
        guard activitiesAreUnlocked() else { return }
        // A game whose flag is off in this product opens nothing (ActivityCatalog.isLanguageActivity).
        guard ActivityCatalog.isLanguageActivity(activity, availableIn: configuration) else { return }
        // Android's gameIsShown guard: a second tap while a new game opens does not open it again.
        guard !newPlusGameIsOpen else { return }
        languageActivitySessionID = ActivitySessionID()
        try? wordRewardService.beginSession(languageActivitySessionID, product: configuration.variant)
        languageWordBonusRun = wordRewardService.cleanWordRun
        // A game opened from the menu plays as usual; practiceFromLearningProgress sets its focus after this.
        learningFocus = nil
        switch activity {
        case .ticTacToe:
            route = .ticTacToe(UUID())
        case .letterBridge:
            // English Only always plays the English words (Android englishOnly).
            route = .letterBridge(configuration.fixedLearnedLanguage ?? selectedLanguage, UUID())
        case .toyStore:
            // The store's screen follows the interface language; what it says follows the learned
            // language (toyStoreLearnsHebrew, Android f885564).
            toyStoreChangeRounds = false
            route = .toyStore(UUID())
        default:
            route = .language(activity, selectedLanguage, UUID())
        }
    }

    private var newPlusGameIsOpen: Bool {
        switch route {
        case .letterBridge, .toyStore: return true
        case .language(let activity, _, _): return Self.opensFullScreenOverMenu(activity)
        default: return false
        }
    }

    /// The Plus games Android opens as a dialog over the menu, once (its gameIsShown guard), and iOS full screen.
    private static func opensFullScreenOverMenu(_ activity: LanguageActivityKind) -> Bool {
        switch activity {
        case .syllables, .catchLetters, .letterForms, .magicLab, .catchNumbers, .numberBridge, .shapeBridge,
             .bigSmallEqual, .catchShapes, .cinema:
            return true
        default:
            return false
        }
    }

    /// The Math hub in the rainbow-sky design (Android Minik Math Plus, Rainbow Sky):
    /// the Minik Math logo and Parent Area on the sky, and a glass panel with the
    /// current level and the activity sections as pastel cards under colored section
    /// pills. The cards sit in plain rows rather than a lazy grid, so the board
    /// scrolls without jumps. On iPad the sizes and spacing grow and the cards take
    /// three or four columns, a tablet layout rather than an enlarged phone one.
    private var hubBody: some View {
        GeometryReader { geometry in
            let metrics = MinikHubMetrics(size: geometry.size)
            let panelWidth = max(1, min(metrics.panelMaxWidth, geometry.size.width - 2 * metrics.panelMargin))
            let contentWidth = max(1, panelWidth - 2 * metrics.panelPadding)
            let showsMoreBelowRow = configuration.contentDomain == .math
            ScrollViewReader { proxy in
                VStack(spacing: 0) {
                    hubHeader(metrics)
                    MinikGlassPanel(padding: 0, cornerRadius: metrics.panelRadius) {
                        ScrollView {
                            hubBoard(metrics: metrics, contentWidth: contentWidth)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        .scrollIndicators(.hidden)
                        .background {
                            MinikHubPositionProbe { rect in
                                hubScrollTracker.viewport = rect
                                refreshMathHubContinuation()
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: metrics.panelRadius, style: .continuous))
                    }
                    .frame(width: panelWidth)
                    .frame(maxHeight: .infinity)
                    .padding(.top, metrics.panelTopMargin)
                    .padding(.bottom, showsMoreBelowRow ? 0 : metrics.panelBottomMargin)

                    // Android Math Plus HubScreen (menu discovery, 2026-10-13): a row of its own
                    // under the panel, so the cue never covers a card.
                    if showsMoreBelowRow {
                        mathMoreBelowRow(metrics, proxy: proxy)
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
            }
        }
        // A background never sizes the layout (see MinikHomeScreen).
        .background {
            MinikSkyBackground()
        }
    }

    /// The logo at the start; the Top 20 (only products with a public leaderboard;
    /// like Android Math, iOS Math has none) and Parent Area at the end.
    private func hubHeader(_ metrics: MinikHubMetrics) -> some View {
        HStack(alignment: .center, spacing: metrics.headerGap) {
            MinikArtworkImage(
                name: configuration.contentDomain == .math ? MinikPretty.Art.mathLogo : MinikVisualAsset.logo
            )
            .frame(width: metrics.logoSize, height: metrics.logoSize)
            .shadow(color: MinikPretty.shadowInk.opacity(0.18), radius: 4, x: 0, y: 2)

            Spacer(minLength: 0)

            if RemoteRecordsConfiguration.androidCompatible(for: configuration.variant) != nil {
                Button {
                    route = .recordsLeaderboard([])
                } label: {
                    MinikArtworkImage(name: MinikVisualAsset.trophy)
                        .padding(metrics.trophyPadding)
                        .frame(width: metrics.roundButton, height: metrics.roundButton)
                        .background {
                            MinikPretty.RoundButtonBackground()
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(MinikPretty.PressScaleStyle())
                .accessibilityLabel(String(localized: "Top 20 records"))
            }

            Button {
                parentAreaGateIsPresented = true
            } label: {
                Text(interfaceLocaleID.text("Parent Area"))
                    .padding(.horizontal, 4)
            }
            .buttonStyle(MinikPretty.HeroButtonStyle(
                look: MinikPretty.PillLook.purple,
                fontSize: metrics.parentButtonTextSize,
                minHeight: metrics.parentButtonHeight
            ))
            .accessibilityHint(String(localized: "Opens learning settings and progress"))
        }
        .padding(.horizontal, metrics.screenMargin)
        .padding(.top, metrics.topMargin)
    }

    private func hubBoard(metrics: MinikHubMetrics, contentWidth: CGFloat) -> some View {
        let columns = hubColumnCount(metrics, contentWidth: contentWidth)
        let cardWidth = max(1, (contentWidth - metrics.cardGap * CGFloat(columns - 1)) / CGFloat(columns))
        return VStack(spacing: 0) {
            VStack(spacing: 0) {
                if configuration.contentDomain == .math {
                    // Android Math Plus HubScreen (7682b75): the daily math journey first.
                    mathDailyButton(metrics)
                        .padding(.bottom, metrics.sectionGap)
                        .id(MinikHubScrollID.daily)
                        .background { hubScrollTargetProbe(MinikHubScrollID.daily) }
                    mathLevelCard(metrics)
                        .padding(.bottom, metrics.sectionTopGap)
                        .id(MinikHubScrollID.level)
                        .background { hubScrollTargetProbe(MinikHubScrollID.level) }
                }

                ForEach(ActivityCatalog.mathSections(
                    for: configuration,
                    levelID: selectedMathLevelID
                )) { section in
                    VStack(spacing: 0) {
                        hubSectionBanner(id: section.id, title: section.title, metrics: metrics)
                            .padding(.bottom, metrics.sectionGap)
                            .id(MinikHubScrollID.banner(section.id))
                            .background { hubScrollTargetProbe(MinikHubScrollID.banner(section.id)) }
                        mathCardRows(
                            section.activities,
                            sectionID: section.id,
                            columns: columns,
                            cardWidth: cardWidth,
                            metrics: metrics
                        )
                    }
                    .padding(.bottom, metrics.sectionTopGap)
                }

                ForEach(ActivityCatalog.productGameSections(for: configuration)) { section in
                    VStack(spacing: 0) {
                        hubSectionBanner(id: section.id, title: section.title, metrics: metrics)
                            .padding(.bottom, metrics.sectionGap)
                            .id(MinikHubScrollID.banner(section.id))
                            .background { hubScrollTargetProbe(MinikHubScrollID.banner(section.id)) }
                        gameCardRows(
                            section.activities,
                            sectionID: section.id,
                            columns: columns,
                            cardWidth: cardWidth,
                            metrics: metrics
                        )
                    }
                    .padding(.bottom, metrics.sectionTopGap)
                }
            }
            .padding(.horizontal, metrics.panelPadding)
            .padding(.top, metrics.panelPaddingTop)
            .padding(.bottom, max(0, metrics.panelPaddingBottom - metrics.sectionTopGap))

            // The end of the board: once it is in view, "More below" goes away.
            Color.clear
                .frame(height: 1)
                .id(MinikHubScrollID.end)
                .background {
                    MinikHubPositionProbe { rect in
                        hubScrollTracker.endMinY = rect.minY
                        refreshMathHubContinuation()
                    }
                }
        }
    }

    /// Android's daily journey entry in every app: the yellow #FFE082 button with #282D4E ink.
    private func mathDailyButton(_ metrics: MinikHubMetrics) -> some View {
        Button {
            route = .mathDaily
        } label: {
            Text(verbatim: String(localized: "Daily math journey"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(MinikPretty.HeroButtonStyle(
            look: Self.mathDailyLook,
            fontSize: metrics.levelTitleSize * hubTextScale,
            minHeight: metrics.parentButtonHeight + 4
        ))
    }

    private static let mathDailyLook = MinikPretty.PillLook(
        top: MinikPretty.color(0xFFE082),
        bottom: MinikPretty.color(0xFFE082),
        lip: MinikPretty.color(0xDEC067),
        rim: Color.white,
        ink: MinikPretty.color(0x282D4E),
        inkShadow: Color.clear
    )

    private func hubScrollTargetProbe(_ id: String) -> some View {
        MinikHubPositionProbe { rect in
            hubScrollTracker.targetMinY[id] = rect.minY
        }
    }

    /// Android Math Plus's "More below ⌄" (menu discovery): shown while the board goes on
    /// below the panel; a tap moves the board on by about two thirds of the panel.
    private func mathMoreBelowRow(_ metrics: MinikHubMetrics, proxy: ScrollViewProxy) -> some View {
        ZStack {
            if mathHubContinuesBelow {
                Button {
                    scrollMathHubFurther(using: proxy)
                } label: {
                    Text(verbatim: String(localized: "More below") + "  ⌄")
                        .font(MinikPretty.titleFont((metrics.tablet ? 19 : 16) * hubTextScale))
                        .foregroundStyle(MinikPretty.color(0x233B5C))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: String(localized: "More below")))
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: metrics.tablet ? 52 : 46)
        .padding(.bottom, metrics.tablet ? 6 : 2)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: mathHubContinuesBelow)
    }

    private func refreshMathHubContinuation() {
        let viewport = hubScrollTracker.viewport
        guard configuration.contentDomain == .math, viewport.height > 0 else { return }
        let continues = hubScrollTracker.endMinY > viewport.maxY + 1
        if continues != mathHubContinuesBelow {
            mathHubContinuesBelow = continues
        }
    }

    /// Android scrolls 65% of the board's height per tap. Here the furthest row that starts
    /// within that distance moves to the top, so nothing is skipped (as in the Language menu).
    private func scrollMathHubFurther(using proxy: ScrollViewProxy) {
        let viewport = hubScrollTracker.viewport
        guard viewport.height > 0 else { return }
        let distance = viewport.height * 0.65
        var target: String?
        var anchor = UnitPoint.top
        let ordered = hubScrollTracker.targetMinY.sorted { $0.value < $1.value }
        for entry in ordered {
            let distanceFromTop = entry.value - viewport.minY
            if distanceFromTop <= 1 { continue }
            if distanceFromTop <= distance {
                target = entry.key
                continue
            }
            if target == nil {
                target = entry.key
                anchor = distanceFromTop <= viewport.height ? .top : .bottom
            }
            break
        }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.4)) {
            if let target {
                proxy.scrollTo(target, anchor: anchor)
            } else {
                proxy.scrollTo(MinikHubScrollID.end, anchor: .bottom)
            }
        }
    }

    /// The current level, as Android Math Plus's level card: Minik on the rainbow,
    /// the level and what it practises, on a white tile.
    private func mathLevelCard(_ metrics: MinikHubMetrics) -> some View {
        HStack(spacing: metrics.tablet ? 18 : 12) {
            MinikArtworkImage(name: MinikPretty.Art.welcome)
                .frame(
                    width: metrics.levelArtHeight * MinikPretty.Art.welcomeAspect,
                    height: metrics.levelArtHeight
                )
            VStack(alignment: .leading, spacing: 4) {
                Text(selectedMathLevel.title)
                    .font(MinikPretty.titleFont(metrics.levelTitleSize * hubTextScale))
                    .foregroundStyle(MinikPretty.navy)
                    .fixedSize(horizontal: false, vertical: true)
                Text(selectedMathLevel.subtitle)
                    .font(MinikPretty.bodyFont(metrics.levelSubtitleSize * hubTextScale))
                    .foregroundStyle(MinikPretty.softInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(metrics.tablet ? 8 : 2)
        .minikChoiceTile(selected: false)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(
            format: mathLevelController.state.mode == .automatic
                ? String(localized: "Automatic math level: %@")
                : String(localized: "Manual math level: %@"),
            selectedMathLevel.title
        ))
    }

    /// The sections' colored pills, as in the language menu.
    private func hubSectionBanner(id: String, title: String, metrics: MinikHubMetrics) -> some View {
        let look: MinikPretty.PillLook
        let icon: MinikPretty.SectionBanner.Icon
        switch id {
        case "math-learn":
            look = MinikPretty.PillLook.bannerPurple
            icon = MinikPretty.SectionBanner.Icon.art(MinikPretty.Art.iconBook)
        case "math-practice":
            look = MinikPretty.PillLook.bannerBlue
            icon = MinikPretty.SectionBanner.Icon.symbol("plus.forwardslash.minus")
        case "math-games":
            look = MinikPretty.PillLook.bannerWarm
            icon = MinikPretty.SectionBanner.Icon.art(MinikPretty.Art.iconGames)
        default:
            look = MinikPretty.PillLook.bannerPurple
            icon = MinikPretty.SectionBanner.Icon.symbol("sparkles")
        }
        return MinikPretty.SectionBanner(
            title: title,
            look: look,
            icon: icon,
            tablet: metrics.tablet,
            scale: metrics.scale
        )
    }

    private func mathCardRows(
        _ activities: [MathProductionActivityID],
        sectionID: String,
        columns: Int,
        cardWidth: CGFloat,
        metrics: MinikHubMetrics
    ) -> some View {
        let rows = Self.rowsOf(activities, columns: columns)
        return VStack(spacing: metrics.cardGap) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(alignment: .top, spacing: metrics.cardGap) {
                    ForEach(row) { activity in
                        hubCard(
                            title: activity.title,
                            subtitle: activity.subtitle,
                            tint: Self.cardTint(for: activity),
                            visual: Self.cardVisual(for: activity),
                            width: cardWidth,
                            metrics: metrics
                        ) {
                            if activity.launchRoute(for: selectedMathLevelID) == .pingPong {
                                pingPongCompletedMatchCount = 0
                            }
                            route = .math(activity, selectedMathLevelID, UUID())
                            mathActivitySessionID = ActivitySessionID()
                        }
                    }
                }
                // The cards of a row are as tall as the tallest; a short last row is centred.
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .id(MinikHubScrollID.row(sectionID, index))
                .background { hubScrollTargetProbe(MinikHubScrollID.row(sectionID, index)) }
            }
        }
    }

    private func gameCardRows(
        _ games: [ProductGameKind],
        sectionID: String,
        columns: Int,
        cardWidth: CGFloat,
        metrics: MinikHubMetrics
    ) -> some View {
        let rows = Self.rowsOf(games, columns: columns)
        return VStack(spacing: metrics.cardGap) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(alignment: .top, spacing: metrics.cardGap) {
                    ForEach(row) { game in
                        hubCard(
                            title: game.title,
                            subtitle: game.subtitle,
                            tint: MinikPretty.CardTint.blue,
                            visual: MinikHubCardVisual(art: PingPongAssetNames.minikPong),
                            width: cardWidth,
                            metrics: metrics
                        ) {
                            switch game {
                            case .pingPong:
                                pingPongCompletedMatchCount = 0
                                route = .pingPong(UUID())
                            }
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .id(MinikHubScrollID.row(sectionID, index))
                .background { hubScrollTargetProbe(MinikHubScrollID.row(sectionID, index)) }
            }
        }
    }

    /// A pastel card (bg_menu_card_*): its picture on top and a white strip with the
    /// navy name and the soft-ink description under it.
    private func hubCard(
        title: String,
        subtitle: String,
        tint: MinikPretty.CardTint,
        visual: MinikHubCardVisual,
        width: CGFloat,
        metrics: MinikHubMetrics,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: metrics.cardLabelGap) {
                hubCardVisual(visual, metrics: metrics)
                    .frame(maxWidth: .infinity)
                    .frame(height: metrics.cardArtHeight)
                VStack(spacing: 2) {
                    Text(title)
                        .font(MinikPretty.titleFont(metrics.cardTitleSize * hubTextScale))
                        .foregroundStyle(MinikPretty.navy)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.75)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(subtitle)
                        .font(MinikPretty.bodyFont(metrics.cardSubtitleSize * hubTextScale))
                        .foregroundStyle(MinikPretty.softInk)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background {
                    RoundedRectangle(cornerRadius: metrics.cardLabelRadius, style: .continuous)
                        .fill(Color.white.opacity(0.94))
                }
            }
            .padding(.horizontal, metrics.cardPadding)
            .padding(.top, metrics.cardPadding)
            .padding(.bottom, metrics.cardPaddingBottom)
            .frame(width: width)
            .frame(maxHeight: .infinity)
            .background {
                MinikPretty.CardBackground(tint: tint, cornerRadius: metrics.cardRadius)
            }
            .contentShape(RoundedRectangle(cornerRadius: metrics.cardRadius, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(title) + Text(verbatim: ". ") + Text(subtitle))
        }
        .buttonStyle(MinikPretty.PressScaleStyle())
    }

    @ViewBuilder
    private func hubCardVisual(_ visual: MinikHubCardVisual, metrics: MinikHubMetrics) -> some View {
        if let art = visual.art {
            MinikArtworkImage(name: art)
        } else {
            HStack(spacing: 4) {
                if let glyph = visual.leadingGlyph {
                    hubGlyph(glyph, metrics: metrics)
                }
                if let objectName = visual.objectName, visual.objectCount > 0 {
                    HStack(spacing: 2) {
                        ForEach(0..<visual.objectCount, id: \.self) { _ in
                            Image(objectName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: metrics.objectSize, height: metrics.objectSize)
                        }
                    }
                }
                if let glyph = visual.trailingGlyph {
                    hubGlyph(glyph, metrics: metrics)
                }
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                RoundedRectangle(cornerRadius: metrics.cardLabelRadius, style: .continuous)
                    .fill(Color.white.opacity(0.55))
            }
            // Sums read left to right in every language.
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
        }
    }

    private func hubGlyph(_ text: String, metrics: MinikHubMetrics) -> some View {
        Text(verbatim: text)
            .font(MinikPretty.titleFont(metrics.glyphSize))
            .foregroundStyle(MinikPretty.navy)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    private var hubTextScale: CGFloat {
        min(1.6, max(0.9, hubTextPercent / 100))
    }

    /// Two columns on phones, three or four as the width allows (iPad, landscape);
    /// accessibility text sizes get one column on phones and two on iPad.
    private func hubColumnCount(_ metrics: MinikHubMetrics, contentWidth: CGFloat) -> Int {
        if dynamicTypeSize.isAccessibilitySize {
            return metrics.tablet ? 2 : 1
        }
        let fitting = Int((contentWidth + metrics.cardGap) / (metrics.cardMinWidth + metrics.cardGap))
        return min(4, max(2, fitting))
    }

    private static func rowsOf<Item>(_ items: [Item], columns: Int) -> [[Item]] {
        let size = max(1, columns)
        var rows: [[Item]] = []
        var start = 0
        while start < items.count {
            let end = min(start + size, items.count)
            rows.append(Array(items[start..<end]))
            start = end
        }
        return rows
    }

    private static func cardTint(for activity: MathProductionActivityID) -> MinikPretty.CardTint {
        switch activity {
        case .learnMath, .buildMath:
            return .pink
        case .mathCards, .visualToAnswer, .pingPong:
            return .blue
        case .mathPairs, .mathTower:
            return .mint
        case .buildNumber, .mathMixed:
            return .yellow
        case .buildQuantity, .mathSoccer:
            return .peach
        case .answerToRepresentation, .mathMemory:
            return .lavender
        }
    }

    /// The Minik cats where an activity has one (Android Plus menu art), otherwise a
    /// little sum with counting objects, as Android Math Plus's hub cards.
    private static func cardVisual(for activity: MathProductionActivityID) -> MinikHubCardVisual {
        switch activity {
        case .learnMath:
            return MinikHubCardVisual(art: MinikPretty.Art.catStarPaper)
        case .mathCards:
            // The facts table.
            return MinikHubCardVisual(leadingGlyph: "3 × 4 = 12")
        case .mathPairs:
            return MinikHubCardVisual(art: MinikPretty.Art.pairs)
        case .buildNumber:
            return MinikHubCardVisual(leadingGlyph: "10 + 7")
        case .buildQuantity:
            return MinikHubCardVisual(objectName: "math_object_apple", objectCount: 5)
        case .visualToAnswer:
            return MinikHubCardVisual(objectName: "math_object_balloon", objectCount: 3, trailingGlyph: "= ?")
        case .answerToRepresentation:
            return MinikHubCardVisual(leadingGlyph: "4 =", objectName: "math_object_bee", objectCount: 4)
        case .buildMath:
            return MinikHubCardVisual(leadingGlyph: "□ + □")
        case .mathMixed:
            return MinikHubCardVisual(leadingGlyph: "+ − × ÷")
        case .mathSoccer:
            return MinikHubCardVisual(art: MinikPretty.Art.soccer)
        case .mathTower:
            return MinikHubCardVisual(art: MinikPretty.Art.tower)
        case .mathMemory:
            return MinikHubCardVisual(art: MinikPretty.Art.memory)
        case .pingPong:
            return MinikHubCardVisual(art: PingPongAssetNames.minikPong)
        }
    }

    @ViewBuilder
    private func languageDestination(
        for activity: LanguageActivityKind,
        language: LanguageIdentifier
    ) -> some View {
        switch activity {
        case .learn:
            if let session = languageFactory.makeLearnSession(for: language) {
                LearnView(
                    session: session,
                    presentation: .language,
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .multipleChoice:
            if let session = languageFactory.makeMultipleChoiceSession(for: language) {
                MultipleChoiceView(
                    session: session,
                    progressActivityFamily: .multipleChoice,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .firstLetterChoices:
            // Android WriteScreen: the whole level word list, checked for a level up at
            // its end, then the next list.
            if let session = languageFactory.makeFirstLetterChoicesLevelListSession(for: language) {
                MultipleChoiceView(
                    session: session,
                    progressActivityFamily: .multipleChoice,
                    presentation: .firstLetterPictureToLetter,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    languageAutoEvaluationLevel: languageLevelSettings.wordLevel,
                    onLanguagePoolExhausted: recordLanguagePoolBoundary,
                    nextLanguageAutoEvaluationLevel: {
                        languageLevelRepository.load(for: configuration.variant).wordLevel
                    },
                    makeNextSession: {
                        reloadedLanguageFactory.makeFirstLetterChoicesLevelListSession(for: language)
                    },
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .firstLetterPictures:
            if let session = languageFactory.makeFirstLetterPicturesLevelListSession(for: language) {
                MultipleChoiceView(
                    session: session,
                    progressActivityFamily: .multipleChoice,
                    presentation: .firstLetterLetterToPicture,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    languageAutoEvaluationLevel: languageLevelSettings.wordLevel,
                    onLanguagePoolExhausted: recordLanguagePoolBoundary,
                    nextLanguageAutoEvaluationLevel: {
                        languageLevelRepository.load(for: configuration.variant).wordLevel
                    },
                    makeNextSession: {
                        reloadedLanguageFactory.makeFirstLetterPicturesLevelListSession(for: language)
                    },
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .build:
            if let session = languageFactory.makeBuildSession(for: language) {
                BuildView(
                    session: session,
                    progressActivityFamily: .buildWord,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .pairs:
            if let session = languageFactory.makePairsSession(for: language) {
                PairsView(
                    session: session,
                    progressActivityFamily: .pairs,
                    languageSkillID: LanguageSkillIDs.letterWordAssociation,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .memory:
            if let session = languageFactory.makeMemorySession(for: language) {
                MemoryView(
                    session: session,
                    progressActivityFamily: .memory,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .wordBuild:
            if let session = languageFactory.makeWordBuildSession(for: language) {
                BuildView(
                    session: session,
                    progressActivityFamily: .buildWord,
                    presentation: .word,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onWordCompleted: { recordLanguageWordCompletion($0, activity: activity) },
                    languageAutoEvaluationLevel: languageLevelSettings.wordLevel,
                    onLanguagePoolExhausted: recordLanguagePoolBoundary,
                    nextLanguageAutoEvaluationLevel: {
                        languageLevelRepository.load(for: configuration.variant).wordLevel
                    },
                    makeNextSession: {
                        reloadedLanguageFactory.makeWordBuildSession(for: language)
                    },
                    onComplete: returnToHub,
                    onAdvance: { recordLanguageAdOpportunity(.languageWriteScreen) },
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .letterPairs:
            if let session = languageFactory.makeLetterPairsSession(for: language) {
                PairsView(
                    session: session,
                    progressActivityFamily: .pairs,
                    languageSkillID: LanguageSkillIDs.initialLetterAssociation,
                    makeNextSession: {
                        languageFactory.makeLetterPairsSession(for: language)
                    },
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .imageToWord:
            // Android WriteScreen: the whole level word list, checked for a level up at
            // its end, then the next list.
            if let session = languageFactory.makeImageToWordLevelListSession(for: language) {
                MultipleChoiceView(
                    session: session,
                    progressActivityFamily: .multipleChoice,
                    presentation: .pictureToWord,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    languageAutoEvaluationLevel: languageLevelSettings.wordLevel,
                    onLanguagePoolExhausted: recordLanguagePoolBoundary,
                    nextLanguageAutoEvaluationLevel: {
                        languageLevelRepository.load(for: configuration.variant).wordLevel
                    },
                    makeNextSession: {
                        reloadedLanguageFactory.makeImageToWordLevelListSession(for: language)
                    },
                    onComplete: returnToHub,
                    onAdvance: { recordLanguageAdOpportunity(.languageWriteScreen) },
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .wordToImage:
            if let session = languageFactory.makeWordToImageLevelListSession(for: language) {
                MultipleChoiceView(
                    session: session,
                    progressActivityFamily: .multipleChoice,
                    presentation: .wordToPicture,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    languageAutoEvaluationLevel: languageLevelSettings.wordLevel,
                    onLanguagePoolExhausted: recordLanguagePoolBoundary,
                    nextLanguageAutoEvaluationLevel: {
                        languageLevelRepository.load(for: configuration.variant).wordLevel
                    },
                    makeNextSession: {
                        reloadedLanguageFactory.makeWordToImageLevelListSession(for: language)
                    },
                    onComplete: returnToHub,
                    onAdvance: { recordLanguageAdOpportunity(.languageWriteScreen) },
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .wordMemory:
            if let session = languageFactory.makeWordMemorySession(for: language) {
                MemoryView(
                    session: session,
                    progressActivityFamily: .memory,
                    presentation: .languagePicture,
                    makeNextSession: {
                        languageFactory.makeWordMemorySession(for: language)
                    },
                    onLanguageGameCompleted: { eventID in
                        recordLanguagePictureMemoryCompletion(eventID: eventID)
                    },
                    onRoundCompleted: {
                        recordLanguageAdOpportunity(.languagePictureMemory)
                    },
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onComplete: returnToHub,
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .wordCards:
            if let session = languageFactory.makeWordCardsSession(for: language) {
                CardsView(session: session, onExit: returnToHub)
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .mixed:
            if let session = languageFactory.makeMixedPracticeSession(for: language) {
                LanguageMixedPracticeView(
                    session: session,
                    sessionFactory: languageFactory,
                    makeSessionFactory: { reloadedLanguageFactory },
                    learnedLanguage: language,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onWordCompleted: { recordLanguageWordCompletion($0, activity: activity) },
                    onLanguagePoolExhausted: recordLanguagePoolBoundary,
                    onAdOpportunity: {
                        recordLanguageAdOpportunity(.languageWriteScreen)
                    },
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .soccer:
            if let practiceSession = languageFactory.makeSoccerPracticeSession(for: language) {
                LanguageSoccerView(
                    practiceSession: practiceSession,
                    productionConfiguration: LanguageSoccerProductionConfiguration(
                        parentSoccerLevel: languageLevelSettings.soccerLevel
                    ),
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onMatchResolved: recordLanguageSoccerCompletion,
                    onWordCompleted: { recordLanguageAdOpportunity(.languageSoccer) },
                    onPoolExhausted: recordLanguagePoolBoundary,
                    makeNextPracticeSession: {
                        reloadedLanguageFactory.makeSoccerPracticeSession(for: language)
                    },
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .tower:
            if let practiceSession = languageFactory.makeTowerPracticeSession(for: language) {
                TowerView(
                    languagePracticeSession: practiceSession,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onWordCompleted: {
                        recordLanguageTowerCompletion($0)
                        recordLanguageAdOpportunity(.languageTower)
                    },
                    onPoolExhausted: recordLanguagePoolBoundary,
                    makeNextPracticeSession: {
                        reloadedLanguageFactory.makeTowerPracticeSession(for: language)
                    },
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .ticTacToe:
            // Defensive destination for direct callers. Normal hub routing uses
            // Route.ticTacToe and never passes the learned language into the game.
            TicTacToeView(
                onResolvedRound: recordLanguageTicTacToeCompletion,
                onCompletedRound: { recordLanguageAdOpportunity(.languageTicTacToe) },
                onExit: returnToHub
            )
        case .letterBridge, .toyStore:
            // Defensive destination for direct callers. Normal hub routing uses Route.letterBridge
            // and Route.toyStore, and only when the product's flag is on.
            if !ActivityCatalog.isLanguageActivity(activity, availableIn: configuration) {
                unavailableActivityView(title: activity.title)
            } else if activity == .letterBridge {
                LetterBridgeView(
                    language: configuration.fixedLearnedLanguage ?? language,
                    onAttempt: recordLetterBridgeAttempt,
                    onExit: returnToHub
                )
            } else {
                ToyStoreView(learnsHebrew: toyStoreLearnsHebrew, onAnswer: recordToyStoreAnswer, onExit: returnToHub)
            }
        case .syllables:
            // English Only always plays the English words (Android englishOnly).
            SyllablesView(
                language: configuration.fixedLearnedLanguage ?? language,
                onAttempt: recordSyllablesAttempt,
                onExit: returnToHub
            )
        case .rhymes, .opposites, .oddOneOut:
            if let game = PictureGame(rawValue: activity.rawValue) {
                // English Only always plays the English words (Android englishOnly).
                PictureGameView(
                    game: game,
                    language: configuration.fixedLearnedLanguage ?? language,
                    onAttempt: { recordLanguageAttempt($0, activity: activity) },
                    onExit: returnToHub
                )
            } else {
                unavailableActivityView(title: activity.title)
            }
        case .catchLetters, .letterForms, .catchNumbers, .catchShapes:
            // Android CatchGameFragment: letters and forms in the learned language, numbers and shapes said in it;
            // English Only always English. A Learning Progress suggestion opens Catch the Letters' focused round.
            let learned = configuration.fixedLearnedLanguage ?? language
            let game = Self.catchGame(of: activity)
            CatchGameView(
                game: game,
                language: learned,
                focus: game == .letters ? learningFocus : nil,
                onAnswer: { recordCatchAnswer($0, game: game, language: learned) },
                onExit: returnToHub
            )
        case .bigSmallEqual:
            BigSmallEqualView(
                language: configuration.fixedLearnedLanguage ?? language,
                onAttempt: recordBigSmallEqualAttempt,
                onExit: returnToHub
            )
        case .numberBridge, .shapeBridge:
            SequenceBridgeView(
                kind: activity == .numberBridge ? .numbers : .shapes,
                language: configuration.fixedLearnedLanguage ?? language,
                onAttempt: recordSequenceBridgeAttempt,
                onExit: returnToHub
            )
        case .magicLab:
            // Android openMagicLab: phonics for English Only and a child who learns English, else the nikud; only
            // the Hebrew lab has a focused round. The screen follows the interface language.
            let course = MagicLabCourseKind.forLearner(
                englishOnly: configuration.variant == .minikPlusEnglish,
                learned: configuration.fixedLearnedLanguage ?? language
            )
            MagicLabView(
                course: course,
                englishOnly: configuration.variant == .minikPlusEnglish,
                focusTopic: course == .hebrew ? magicLabFocusTopic : nil,
                onAnswer: recordMagicLabAnswer,
                onLearning: { LearningRecorder.record(LearningGameReports.magicLabAnswer($0)) },
                onExit: returnToHub
            )
        case .cinema:
            // The films in the learned language (English Only: English); everything else follows the interface.
            CinemaView(
                learnedLanguage: configuration.fixedLearnedLanguage ?? language,
                englishOnly: configuration.variant == .minikPlusEnglish,
                onAnswer: recordCinemaAnswer,
                onExit: returnToHub
            )
        }
    }

    private static func catchGame(of activity: LanguageActivityKind) -> CatchGameKind {
        switch activity {
        case .letterForms: return .forms
        case .catchNumbers: return .numbers
        case .catchShapes: return .shapes
        default: return .letters
        }
    }

    /// The Hebrew Magic Lab's topic for a Learning Progress suggestion (Android MagicLabFragment.focusTopic); the lab
    /// opens it only when the child has reached it.
    private var magicLabFocusTopic: Int? {
        guard let focus = learningFocus, focus.game == .magicLab else { return nil }
        return MagicLabLearning.focusTopic(skill: focus.skill, item: focus.items.first)?.rawValue
    }

    /// Android GameVoice.learnsHebrew: the Toy Store speaks Hebrew to a child who learns Hebrew
    /// (never in Minik Plus English) and English to every other child (f885564).
    private var toyStoreLearnsHebrew: Bool {
        configuration.variant != .minikPlusEnglish
            && (configuration.fixedLearnedLanguage ?? selectedLanguage) == .hebrew
    }

    @ViewBuilder
    private func mathDestination(
        for activity: MathProductionActivityID,
        levelID: MathCurriculumLevelID
    ) -> some View {
        if !finishedMathDemos.contains(activity),
           MathActivityDemoRepository().needsDemo(activity) {
            // Android ActivityScreen (dc12a5c): the first opening starts with the example.
            MathActivityDemoView(
                activity: activity,
                onFinish: { finishMathDemo(activity) },
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .pingPong {
            MathPingPongChooser(
                commerce: commerceController,
                onCompletedMatch: { recordLanguageAdOpportunity(.mathRound) },
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m1Production,
                  let mathM1Factory,
                  let session = mathM1Factory.makeSession(for: activity) {
            MathM1SessionView(
                session: session,
                sessionFactory: mathM1Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m2Production,
                  let mathM2Factory,
                  let session = mathM2Factory.makeSession(for: activity) {
            MathM2SessionView(
                session: session,
                sessionFactory: mathM2Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m3Production,
                  let mathM3Factory,
                  let session = mathM3Factory.makeSession(for: activity) {
            MathM3SessionView(
                session: session,
                sessionFactory: mathM3Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m4Production,
                  let mathM4Factory,
                  let session = mathM4Factory.makeSession(for: activity) {
            MathM4SessionView(
                session: session,
                sessionFactory: mathM4Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m5Production,
                  let mathM5Factory,
                  let session = mathM5Factory.makeSession(for: activity) {
            MathM5SessionView(
                session: session,
                sessionFactory: mathM5Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m6Production,
                  let mathM6Factory,
                  let session = mathM6Factory.makeSession(for: activity) {
            MathM6SessionView(
                session: session,
                sessionFactory: mathM6Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m7Production,
                  let mathM7Factory,
                  let session = mathM7Factory.makeSession(for: activity) {
            MathM7SessionView(
                session: session,
                sessionFactory: mathM7Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m8Production,
                  let mathM8Factory,
                  let session = mathM8Factory.makeSession(for: activity) {
            MathM8SessionView(
                session: session,
                sessionFactory: mathM8Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m9Production,
                  let mathM9Factory,
                  let session = mathM9Factory.makeSession(for: activity) {
            MathM9SessionView(
                session: session,
                sessionFactory: mathM9Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if activity.launchRoute(for: levelID) == .m10Production,
                  let mathM10Factory,
                  let session = mathM10Factory.makeSession(for: activity) {
            MathM10SessionView(
                session: session,
                sessionFactory: mathM10Factory,
                onAttempt: { recordMathAttempt($0, activity: activity) },
                onComplete: completeMathRound,
                onExit: returnToHub
            )
        } else if case .curriculumEngine(let engine)? = activity.launchRoute(for: levelID),
                  let session = mathFactory.makeSession(for: engine, levelID: levelID) {
            switch session {
            case .learn(let session):
                LearnView(session: session, onComplete: returnToHub, onExit: returnToHub)
            case .multipleChoice(let session):
                MultipleChoiceView(session: session, onComplete: returnToHub, onExit: returnToHub)
            case .build(let session):
                BuildView(session: session, onComplete: returnToHub, onExit: returnToHub)
            case .tower(let session):
                TowerView(session: session, onComplete: returnToHub, onExit: returnToHub)
            case .pairs(let session):
                PairsView(session: session, onComplete: returnToHub, onExit: returnToHub)
            case .memory(let session):
                MemoryView(session: session, onComplete: returnToHub, onExit: returnToHub)
            case .soccer(let session):
                SoccerView(session: session, onComplete: returnToHub, onExit: returnToHub)
            }
        } else {
            unavailableActivityView(title: activity.title)
        }
    }

    private func unavailableActivityView(title: String) -> some View {
        MinikHomeUnavailableView(
            title: String(
                format: String(localized: "%@ is unavailable right now"),
                title
            ),
            message: "This activity could not be loaded for the current product or content set.",
            onBack: returnToHub
        )
    }

    private func returnToHub() {
        // The stage's celebration page has already replaced the day's activity; a late
        // completion from that activity must not leave it. Only its own Close does.
        if case .mathDaily = route {
            return
        }
        // Android MathDailyScreen: leaving the day's activity, or finishing its round, goes
        // back to the daily page; the answers counted so far stay.
        if mathDailyIsPlaying {
            mathDailyIsPlaying = false
            if case .math = route {
                route = .mathDaily
                return
            }
        }
        if configuration.contentDomain == .language {
            languageMenuIsPresented = true
            switch route {
            // Android checkRecordsBeforeClosing: Letter Bridge and the Toy Store run it on Close too.
            case .language, .ticTacToe, .letterBridge, .toyStore:
                submitLanguageRewardRecordCandidate()
            default:
                break
            }
        }
        route = nil
        // Minik Plus: a free week that ended during the activity brings the wall up now.
        commerceController.evaluateAccess()
    }

    private func submitLanguageRewardRecordCandidate() {
        let state = ((try? rewardRepository.loadLedger()) ?? RewardLedger()).state(
            for: RewardScope(ownerID: .localDefault, product: configuration.variant)
        )
        // The record belongs to the playing child's own public identity; the
        // submission keeps it even if another child is chosen meanwhile.
        let profiles = childProfiles
        let learner = profiles.activeLearner
        let scope = RewardScope(ownerID: learner.rewardOwnerID, product: configuration.variant)
        let noticeKey = "\(state.points)-\(state.bestStreak)"
        let rewardRecordSubmissionService = self.rewardRecordSubmissionService
        Task {
            let result = await rewardRecordSubmissionService.submit(
                state: state,
                scope: scope,
                achievedAt: Date()
            )
            await MainActor.run {
                // An alias prompt or Top 20 for a child no longer playing is not shown.
                guard profiles.activeLearner == learner else { return }
                handleRecordSubmission(result, noticeKey: noticeKey)
            }
        }
    }

    private var publicAliasPrompt: some View {
        ZStack {
            Color.black.opacity(0.38).ignoresSafeArea()
            VStack(spacing: 18) {
                Text("Great score!")
                    .font(.title.bold())
                    .foregroundStyle(Color(red: 0.12, green: 0.37, blue: 0.46))
                Text("Choose a fun public alias for the online leaderboard.")
                    .font(.body.weight(.medium))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(red: 0.27, green: 0.45, blue: 0.53))

                VStack(spacing: 10) {
                    ForEach(publicAliasChoices) { alias in
                        Button {
                            selectPublicAlias(alias)
                        } label: {
                            publicAliasChoiceLabel(alias)
                        }
                        .buttonStyle(MinikPretty.PressScaleStyle())
                        .disabled(publicAliasIsSaving)
                        .opacity(publicAliasIsSaving ? 0.5 : 1)
                    }
                }

                Button("Show different aliases") { rerollPublicAliases() }
                    .buttonStyle(.plain)
                    .disabled(publicAliasIsSaving)

                Text("Nothing is shared before you choose a public alias.")
                    .font(.footnote.weight(.medium))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(red: 0.35, green: 0.47, blue: 0.52))

                HStack(spacing: 14) {
                    Button("Not now") {
                        publicAliasPromptIsPresented = false
                        Task { await rewardRecordSubmissionService.dismissPublicAliasPrompt() }
                    }
                        .buttonStyle(.bordered)
                        .disabled(publicAliasIsSaving)
                }
                if publicAliasIsSaving {
                    ProgressView()
                        .accessibilityLabel(String(localized: "Choosing alias"))
                }
            }
            // Narrower margins than the other notices, so the aliases keep the width
            // of a 375-point iPhone (the owner's QA, 25 October 2026: they were cut).
            .padding(20)
            .frame(maxWidth: 480)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            // The fixed teal and navy text needs the light card in Dark Mode too.
            .environment(\.colorScheme, .light)
            .padding(16)
        }
        .transition(.opacity)
        .accessibilityAddTraits(.isModal)
    }

    /// One alias to choose: the whole alias, wrapped onto a second line when it
    /// is too wide (never cut), in navy on white with the design's lavender rim.
    private func publicAliasChoiceLabel(_ alias: PublicLeaderboardAlias) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return HStack(spacing: 10) {
            if let avatar = alias.avatar {
                Image(systemName: avatar.symbolName)
                    .foregroundStyle(MinikPretty.purple)
                    .frame(width: 24)
            }
            Text(verbatim: alias.publicAlias)
                .font(.headline)
                .foregroundStyle(MinikPretty.navy)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
            Image(systemName: "checkmark.circle")
                .foregroundStyle(MinikPretty.purple)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(Color.white, in: shape)
        .overlay {
            shape.strokeBorder(MinikPretty.lavenderRim, lineWidth: 1.5)
        }
        .contentShape(shape)
    }

    private var pendingPublicationNotice: some View {
        ZStack {
            Color.black.opacity(0.38).ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Color(red: 0.24, green: 0.64, blue: 0.45))
                    .accessibilityHidden(true)
                Text("Saved on this device")
                    .font(.title2.bold())
                    .foregroundStyle(Color(red: 0.12, green: 0.37, blue: 0.46))
                Text("This score is ready to publish when Online leaderboard is on and Firebase is available.")
                    .font(.body.weight(.medium))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(red: 0.27, green: 0.45, blue: 0.53))
                Button("Done") { pendingPublicationNoticeIsPresented = false }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
            .padding(28)
            .frame(maxWidth: 480)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(24)
        }
        .transition(.opacity)
        .accessibilityAddTraits(.isModal)
    }

    /// `noticeKey` identifies the local best; "Saved on this device" is shown at
    /// most once per best, and never for a parent opt-out or an unconfigured build.
    private func handleRecordSubmission(_ result: RewardRecordSyncResult, noticeKey: String? = nil) {
        switch result {
        case .publicAliasRequired:
            rerollPublicAliases()
            publicAliasPromptIsPresented = true
        case .participationDisabled, .notConfigured:
            publicAliasPromptIsPresented = false
        case .failed:
            publicAliasPromptIsPresented = false
            if noticeKey == nil || noticeKey != lastPendingNoticeKey {
                lastPendingNoticeKey = noticeKey
                pendingPublicationNoticeIsPresented = true
            }
        case .saved(let placements):
            publicAliasPromptIsPresented = false
            if !placements.isEmpty {
                route = .recordsLeaderboard(placements)
            }
        case .noEligibleValue, .noNewRecord:
            break
        }
    }

    private func selectPublicAlias(_ alias: PublicLeaderboardAlias) {
        publicAliasIsSaving = true
        Task {
            let result = await rewardRecordSubmissionService.selectPublicAliasAndRetry(alias)
            await MainActor.run {
                publicAliasIsSaving = false
                publicAliasPromptIsPresented = false
                handleRecordSubmission(result)
            }
        }
    }

    private func rerollPublicAliases() {
        publicAliasChoices = PublicLeaderboardAliasGenerator().choices()
    }

    /// Like Android Math, a finished Math round is an ad opportunity.
    private func completeMathRound() {
        recordMathPracticeRound()
        recordLanguageAdOpportunity(.mathRound)
        returnToHub()
    }

    private func recordLanguageAdOpportunity(_ opportunity: MinikAdOpportunity) {
        let removesAds = commerceController.isRemoveAdsActive
        let ownershipResolved = commerceController.ownershipResolved
        Task {
            await adCoordinator.record(opportunity, isRemoveAdsActive: removesAds, ownershipResolved: ownershipResolved)
        }
    }

    private func recordPingPongCompletedMatch() {
        pingPongCompletedMatchCount += 1
        let isOpportunity = PingPongInterstitialPolicy().isOpportunity(
            afterCompletedMatch: pingPongCompletedMatchCount
        )
        guard isOpportunity else { return }
        let removesAds = commerceController.isRemoveAdsActive
        let ownershipResolved = commerceController.ownershipResolved
        Task {
            await adCoordinator.record(.pingPongMatch, isRemoveAdsActive: removesAds, ownershipResolved: ownershipResolved)
        }
    }

    private func selectLearnedLanguage(_ language: LanguageIdentifier) {
        guard configuration.allowsLearnedLanguage(language) else { return }
        selectedLanguage = configuration.fixedLearnedLanguage ?? language
        learnedLanguageRepository.save(selectedLanguage, for: configuration)
        // Android LearningLanguage.use (a9a3f88): the words level and its progress of the language now in use
        // (Minik Plus keeps them apart per learning language).
        if configuration.contentDomain == .language {
            let settings = languageLevelRepository.load(for: configuration.variant)
            languageLevelSettings = settings
            languageAutoState = languageAutoRepository.load(
                scope: LanguageAutoScope(product: configuration.variant),
                currentLevel: settings.wordLevel
            )
        }
        syncLearningRecorder()
    }

    /// Learning Progress: who plays, in which learning language and at which word level (LearningRecorder).
    private func syncLearningRecorder() {
        LearningRecorder.configure(
            product: configuration.variant,
            learner: childProfiles.activeLearner,
            learnedLanguage: configuration.fixedLearnedLanguage ?? selectedLanguage,
            wordLevel: LanguageVocabularyLevel.allCases.firstIndex(of: languageLevelSettings.wordLevel).map { $0 + 1 } ?? 1
        )
        installLearningProgressFilms()
    }

    /// Learning Progress's Feelings & sequence: the films a child finished in either learning language, of the films
    /// the app has (Android LearningScreen.filmsDone over CinemaLibrary), read for any child from ChildProfileStore.
    private func installLearningProgressFilms() {
        guard LearningRecorder.isAvailable(in: configuration.variant),
              ActivityCatalog.isLanguageActivity(.cinema, availableIn: configuration) else {
            LearningProgressFilms.progress = nil
            return
        }
        let profiles = childProfiles
        LearningProgressFilms.progress = { learner in
            let films = CinemaLibrary.bundled?.films().map(\.film.id) ?? []
            let done = LearningScreen.filmsDone(
                films,
                hebrewDone: profiles.storedValue(CinemaProgressRepository.key, of: learner) as? String,
                englishDone: profiles.storedValue(CinemaProgressRepository.englishKey, of: learner) as? String
            )
            return (done: done, total: films.count)
        }
    }

    /// A Learning Progress suggestion's Practice (Android IntroScreen.openFromLearningProgress): first the
    /// suggestion's child and learning language (the grown-up agreed on the screen), then the practice menu with
    /// the game open over it.
    private func practiceFromLearningProgress(_ request: LearningPracticeRequest) {
        if request.learner != childProfiles.activeLearner {
            switch request.learner {
            case .guest:
                break
            case .child(let id):
                childProfiles.selectChild(id)
            }
            learnerDidChange()
        }
        if let wanted = request.language, configuration.isLearningLanguageSelectionAvailable,
           wanted != selectedLanguage {
            selectLearnedLanguage(wanted)
        }
        route = nil
        guard activitiesAreUnlocked() else { return }
        languageMenuIsPresented = true
        let activity = request.activity
        launchLanguageActivity(activity)
        // The Toy Store's focused round: change rounds (subtraction), its level and stars untouched.
        if activity == .toyStore, request.focus?.game == .toyStore {
            toyStoreChangeRounds = true
        }
        // Catch the Letters and the Hebrew Magic Lab take the focus (Android openCatchGame and openMagicLab with
        // requestedFocus); the other games open as from the menu.
        if let focus = request.focus, focus.game == request.game,
           activity == .catchLetters || activity == .magicLab {
            learningFocus = focus
        }
    }

    private func setMathLevelMode(_ mode: MathLevelMode) {
        guard configuration.contentDomain == .math else { return }
        switch mode {
        case .automatic:
            mathLevelController.returnToAutomatic()
        case .manual:
            mathLevelController.setManualLevel(mathLevelController.state.activeLevelID)
        }
        LocalMathLevelRepository().save(mathLevelController.state)
    }

    private func selectManualMathLevel(_ levelID: MathCurriculumLevelID) {
        guard configuration.contentDomain == .math,
              mathLevelController.state.mode == .manual else { return }
        mathLevelController.setManualLevel(levelID)
        LocalMathLevelRepository().save(mathLevelController.state)
    }

    private var selectedMathLevel: MathCurriculumLevelDescriptor {
        MathCurriculumPolicy.level(for: selectedMathLevelID)
            ?? MathCurriculumPolicy.defaultRunnableLevel
    }

    private var selectedMathLevelID: MathCurriculumLevelID {
        mathLevelController.state.activeLevelID
    }

    private func recordMathAttempt(
        _ attempt: ActivityAttemptData,
        activity: MathProductionActivityID
    ) {
        let context = ActivityEventContext(
            product: .minikMath,
            activityID: ProgressActivityID(rawValue: "math.\(activity.rawValue)"),
            curriculumStageID: attempt.mathLevelID?.curriculumStageID,
            skillID: attempt.skillID
        )
        if let event = ActivityEvent(
            sessionID: mathActivitySessionID,
            context: context,
            kind: .gradedAttempt,
            occurredAt: Date(),
            attemptData: attempt
        ) {
            try? outcomeDispatcher.dispatch(event)
        }
        mathLevelController.record(attempt)
        LocalMathLevelRepository().save(mathLevelController.state)
        recordMathPracticeAnswer(attempt, activity: activity)
        recordMathDailyAnswer(attempt, activity: activity)
    }

    // MARK: - Practice records (Android Minik Math Plus PracticeHistory, dc12a5c)

    /// Android AppState.recordAnswer: the answer joins its activity's record at the level it
    /// was asked at. Points, rewards and the automatic level are handled as before.
    private func recordMathPracticeAnswer(_ attempt: ActivityAttemptData, activity: MathProductionActivityID) {
        let levelID = attempt.mathLevelID ?? selectedMathLevelID
        if case .math(_, _, let launchID) = route {
            mathPracticeAnswerLevel = (launchID: launchID, levelID: levelID)
        }
        guard MathPracticeHistory.counts(attempt) else { return }
        MathPracticeHistoryRepository().recordAnswer(
            attempt.result == .correct,
            activity: activity,
            levelID: levelID
        )
    }

    /// Android completePracticeRound: a finished round or a completed daily stage counts once
    /// for the activity that was opened, at the level of its latest answer.
    private func recordMathPracticeRound() {
        guard case .math(let activity, let levelID, let launchID) = route,
              mathPracticeRoundLaunchID != launchID else { return }
        mathPracticeRoundLaunchID = launchID
        let answeredLevel = mathPracticeAnswerLevel.flatMap { $0.launchID == launchID ? $0.levelID : nil }
        MathPracticeHistoryRepository().recordRound(activity: activity, levelID: answeredLevel ?? levelID)
    }

    /// Android LearningProgressScreen's "Practice this activity": the activity at the current
    /// level, as from the hub, so closing it returns to the hub.
    private func startMathPractice(_ activity: MathProductionActivityID) {
        mathDailyIsPlaying = false
        route = .math(activity, selectedMathLevelID, UUID())
        mathActivitySessionID = ActivitySessionID()
    }

    private func finishMathDemo(_ activity: MathProductionActivityID) {
        MathActivityDemoRepository().finishDemo(activity)
        finishedMathDemos.insert(activity)
    }

    // MARK: - Daily math journey (Android Minik Math Plus MathDailyScreen)

    /// Let's start!: the activity of the day at the learner's current level.
    private func startMathDailyActivity() {
        mathDailyFinished = false
        mathDailyIsPlaying = true
        route = .math(mathDailyJourney.activity, selectedMathLevelID, UUID())
        mathActivitySessionID = ActivitySessionID()
    }

    /// Android MathDailyScreen (64da76d): leaving the stage's celebration ends a round, so it is
    /// an ad opportunity like the end of a practice round; the ad covers the daily page.
    private func acknowledgeMathDaily() {
        recordLanguageAdOpportunity(.mathRound)
        mathDailyFinished = false
    }

    private func closeMathDaily() {
        mathDailyIsPlaying = false
        route = nil
    }

    /// Android AppState.recordDaily: only answers in the day's activity, played from the
    /// daily page, count. The answer that reaches the goal completes the stage and shows the
    /// celebration at once, as Android does.
    private func recordMathDailyAnswer(_ attempt: ActivityAttemptData, activity: MathProductionActivityID) {
        guard mathDailyIsPlaying,
              !mathDailyFinished,
              activity == mathDailyJourney.activity,
              MathDailyJourneyPolicy.counts(attempt) else { return }
        var journey = mathDailyJourney
        let completed = journey.recordCountedAnswer(on: MinikLearningDay.string())
        mathDailyJourney = journey
        MathDailyJourneyRepository().save(journey)
        guard completed else { return }
        recordMathPracticeRound()
        mathDailyIsPlaying = false
        mathDailyFinished = true
        route = .mathDaily
    }

    /// Android ActivityFrame's daily line (LocalDailyProgress) under the activity's header.
    private var mathDailyProgressLine: some View {
        Text(verbatim: String(
            format: String(localized: "Correct answers: %lld of %lld"),
            Int64(mathDailyJourney.answers),
            Int64(mathDailyJourney.goal)
        ))
        .font(MinikPretty.titleFont(16))
        .foregroundStyle(MinikPretty.navy)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 14)
        .padding(.vertical, 5)
        .background {
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.94))
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(MinikPretty.lavenderRim, lineWidth: 1.5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 3)
        .frame(maxWidth: .infinity)
        .accessibilityAddTraits(.updatesFrequently)
    }

    /// The playing child's points after a play (Android AppSharedPreferencesCache.savePoints).
    /// Choosing another child changes the points shown without play, so learnerDidChange
    /// refreshes them without this.
    private func refreshLanguageRewardsAfterPlay() {
        languageRewards = ((try? rewardRepository.loadLedger()) ?? RewardLedger()).state(
            for: RewardScope(ownerID: .localDefault, product: configuration.variant)
        )
    }

    private func recordLanguageAttempt(
        _ attempt: ActivityAttemptData,
        activity: LanguageActivityKind
    ) {
        let context = ActivityEventContext(
            product: configuration.variant,
            activityID: ProgressActivityID(rawValue: "language.\(activity.rawValue)"),
            skillID: attempt.skillID
        )
        guard let event = ActivityEvent(
            sessionID: languageActivitySessionID,
            context: context,
            kind: .gradedAttempt,
            occurredAt: Date(),
            attemptData: attempt
        ) else { return }
        try? outcomeDispatcher.dispatch(event)
        if let autoActivity = LanguageAutoEvidenceRouting.attemptActivity(
            for: attempt.activityFamily
        ),
           let contentItemID = attempt.languageContentItemID,
           let vocabularyLevel = attempt.languageVocabularyLevel {
            languageAutoState.record(
                id: event.id,
                evidence: LanguageAutoAttemptEvidence(
                    contentItemID: contentItemID,
                    vocabularyLevel: vocabularyLevel,
                    activity: autoActivity,
                    result: attempt.result
                )
            )
            languageAutoRepository.save(languageAutoState)
        }
        languageWordBonusRun = wordRewardService.cleanWordRun
        refreshLanguageRewardsAfterPlay()
    }

    private func recordLanguageWordCompletion(_ completion: LanguageWordCompletion, activity: LanguageActivityKind) {
        guard configuration.contentDomain == .language, activity == .wordBuild || activity == .mixed else { return }
        let now = Date()
        if let autoActivity = LanguageAutoEvidenceRouting.completionActivity(for: activity),
           let vocabularyLevel = completion.vocabularyLevel {
            languageAutoState.record(
                id: completion.id,
                evidence: LanguageAutoAttemptEvidence(
                    contentItemID: completion.contentItemID,
                    vocabularyLevel: vocabularyLevel,
                    activity: autoActivity,
                    result: .correct
                )
            )
            languageAutoRepository.save(languageAutoState)
        }
        try? wordRewardService.processCompletion(completion, sessionID: languageActivitySessionID,
                                                product: configuration.variant, occurredAt: now)
        if let event = ActivityEvent(id: completion.id, sessionID: languageActivitySessionID,
            context: ActivityEventContext(product: configuration.variant,
                activityID: ProgressActivityID(rawValue: "language.\(activity.rawValue)"), skillID: LanguageSkillIDs.wordConstruction),
            kind: .completed, occurredAt: now) {
            try? outcomeDispatcher.dispatch(event)
        }
        languageWordBonusRun = wordRewardService.cleanWordRun
        refreshLanguageRewardsAfterPlay()
    }

    private func setLanguageLevels(_ settings: LanguageParentLevelSettings) {
        guard configuration.contentDomain == .language else { return }
        languageLevelSettings = settings
        languageLevelRepository.save(settings, for: configuration.variant)
        languageAutoState.synchronizeCurrentLevel(settings.wordLevel)
        languageAutoRepository.save(languageAutoState)
    }

    private func recordLanguagePoolBoundary(_ boundary: LanguageAutoPoolBoundary) {
        guard configuration.contentDomain == .language else { return }
        var updatedSettings = languageLevelSettings
        let evaluation = languageAutoState.evaluate(
            boundary,
            settings: &updatedSettings
        )
        if case .promoted = evaluation {
            languageLevelSettings = updatedSettings
            languageLevelRepository.save(updatedSettings, for: configuration.variant)
        }
        languageAutoRepository.save(languageAutoState)
        // Android LevelUpDialogFragment, over whichever game reached the level up; the
        // game goes on with the new level's words.
        if let announcement = LanguageLevelUpAnnouncement(evaluation: evaluation) {
            withAnimation(.easeOut(duration: 0.2)) {
                languageLevelUp = announcement
            }
        }
    }

    private func recordLanguageTowerCompletion(_ completion: LanguageTowerCompletion) {
        guard configuration.contentDomain == .language else { return }
        let event = ActivityEvent(
            id: completion.id,
            sessionID: languageActivitySessionID,
            context: ActivityEventContext(
                product: configuration.variant,
                activityID: ProgressActivityID(rawValue: "language.tower"),
                skillID: LanguageSkillIDs.wordConstruction
            ),
            kind: .completed,
            occurredAt: Date()
        )
        guard let event else { return }
        try? outcomeDispatcher.dispatch(event)
        refreshLanguageRewardsAfterPlay()
    }

    private func recordLanguagePictureMemoryCompletion(eventID: UUID) {
        let event = ActivityEvent(
            id: eventID,
            sessionID: languageActivitySessionID,
            context: ActivityEventContext(
                product: configuration.variant,
                activityID: ProgressActivityID(rawValue: "language.wordMemory"),
                skillID: LanguageSkillIDs.wordImageAssociation
            ),
            kind: .completed,
            occurredAt: Date()
        )
        guard let event else { return }
        try? outcomeDispatcher.dispatch(event)
        refreshLanguageRewardsAfterPlay()
    }

    private func recordLanguageSoccerCompletion(_ outcome: LanguageSoccerMatchOutcome) {
        let eventID = UUID()
        let occurredAt = Date()
        if let reward = LanguageSoccerRewardMapper.rewardEvent(
            sourceEventID: eventID,
            product: configuration.variant,
            outcome: outcome,
            occurredAt: occurredAt
        ) {
            _ = try? rewardService.process(reward, policy: .androidSoccerReference)
        }
        refreshLanguageRewardsAfterPlay()
    }

    /// A brick dropped on a slot, right or wrong: progress (language.letterBridge, as Android's
    /// incDailyOutcome counts it) and, through the dispatcher's reward handler, points and streak.
    /// No ad opportunity: Android's LetterBridgeFragment has none, and the Plus apps show no ads.
    private func recordLetterBridgeAttempt(_ attempt: LetterBridgeAttempt) {
        if let data = LetterBridgeProgressReporting.attemptData(for: attempt) {
            recordLanguageAttempt(data, activity: .letterBridge)
        }
        // Learning Progress (Android LetterBridgeFragment.drop): the picture's last letter and the brick's.
        if case .letterBridge(let language, _) = route {
            LearningRecorder.record(LearningGameReports.letterBridgeAnswer(attempt, language: language))
        }
    }

    /// An answer in Clap the Syllables (a tap on a number that was not tried yet): progress
    /// (language.syllables) and, through the reward handler, points and streak. No ad
    /// opportunity, as Android's SyllablesFragment.
    private func recordSyllablesAttempt(_ attempt: SyllablesAttempt) {
        if let data = SyllablesProgressReporting.attemptData(for: attempt) {
            recordLanguageAttempt(data, activity: .syllables)
        }
        // Learning Progress (Android SyllablesFragment.answer: LearningAnswers.syllablesAnswer).
        LearningRecorder.record(LearningGameReports.syllablesAnswer(attempt))
    }

    /// A tap on a flying Minik, right or wrong: progress (language.catchLetters, .letterForms, .catchNumbers,
    /// .catchShapes) and, through the reward handler, points and streak; then Learning Progress (Android
    /// CatchGameFragment.onFlyerTapped). No ad opportunity, as on Android.
    private func recordCatchAnswer(_ answer: CatchGameAnswer, game: CatchGameKind, language: LanguageIdentifier) {
        if let data = CatchGameProgressReporting.attemptData(for: answer) {
            recordLanguageAttempt(data, activity: Self.activity(ofCatch: game))
        }
        LearningRecorder.record(LearningGameReports.catchAnswer(answer, spokenHebrew: language == .hebrew))
    }

    private static func activity(ofCatch game: CatchGameKind) -> LanguageActivityKind {
        switch game {
        case .letters: return .catchLetters
        case .forms: return .letterForms
        case .numbers: return .catchNumbers
        case .shapes: return .catchShapes
        }
    }

    /// A sign put in the middle square of Big · Small · Equal: progress (language.bigSmallEqual), points and streak,
    /// and Learning Progress (Android BigSmallEqualFragment.placeSign).
    private func recordBigSmallEqualAttempt(_ attempt: BigSmallEqualAttempt) {
        if let data = BigSmallEqualProgressReporting.attemptData(for: attempt) {
            recordLanguageAttempt(data, activity: .bigSmallEqual)
        }
        LearningRecorder.record(LearningGameReports.bigSmallEqualAnswer(attempt))
    }

    /// A brick dropped on a gap of the Number or Shape Bridge: progress (language.numberBridge, .shapeBridge),
    /// points and streak, and Learning Progress (Android SequenceBridgeFragment.drop).
    private func recordSequenceBridgeAttempt(_ attempt: SequenceBridgeAttempt) {
        if let data = SequenceBridgeProgressReporting.attemptData(for: attempt) {
            recordLanguageAttempt(data, activity: attempt.kind == .numbers ? .numberBridge : .shapeBridge)
        }
        LearningRecorder.record(LearningGameReports.sequenceBridgeAnswer(attempt))
    }

    /// Every card or bottle chosen in the Magic Lab: +1 point and +1 streak when right, the streak reset when wrong
    /// (Android MagicLabFragment.scoreCorrect / scoreWrong). Learning Progress comes through the lab's onLearning.
    private func recordMagicLabAnswer(_ answer: MagicLabAnswer) {
        if let reward = MagicLabRewardMapper.rewardEvent(
            sourceEventID: UUID(),
            product: configuration.variant,
            answer: answer,
            occurredAt: Date()
        ) {
            _ = try? rewardService.process(reward, policy: .androidMagicLabReference)
        }
        refreshLanguageRewardsAfterPlay()
    }

    /// A story picture dropped on a place or a feeling chosen in Minik's Cinema: points and streak (Android
    /// CinemaFragment.scoreCorrect / scoreWrong) and Learning Progress (cinemaOrderAnswer / cinemaFeelingAnswer).
    private func recordCinemaAnswer(_ answer: CinemaAnswer) {
        if let reward = CinemaRewardMapper.rewardEvent(
            sourceEventID: UUID(),
            product: configuration.variant,
            answer: answer,
            occurredAt: Date()
        ) {
            _ = try? rewardService.process(reward, policy: .androidCinemaReference)
        }
        refreshLanguageRewardsAfterPlay()
        LearningRecorder.record(LearningGameReports.cinemaAnswer(answer))
    }

    /// Every Done and Pay in the Toy Store: +1 point and +1 streak when right, 0 and the streak
    /// reset when wrong (Android scoreCorrect and scoreWrong). No ad opportunity, as on Android.
    private func recordToyStoreAnswer(_ answer: ToyStoreAnswer) {
        if let reward = ToyStoreRewardMapper.rewardEvent(
            sourceEventID: UUID(),
            product: configuration.variant,
            answer: answer,
            occurredAt: Date()
        ) {
            _ = try? rewardService.process(reward, policy: .androidToyStoreReference)
        }
        refreshLanguageRewardsAfterPlay()
    }

    private func recordLanguageTicTacToeCompletion(_ outcome: TicTacToeOutcome) {
        let eventID = UUID()
        let occurredAt = Date()
        if let reward = LanguageTicTacToeRewardMapper.rewardEvent(
            sourceEventID: eventID,
            product: configuration.variant,
            outcome: outcome,
            occurredAt: occurredAt
        ) {
            _ = try? rewardService.process(reward, policy: .androidTicTacToeReference)
        }
        refreshLanguageRewardsAfterPlay()
    }

    private func refreshLanguageRewards() {
        languageRewards = ((try? rewardRepository.loadLedger()) ?? RewardLedger()).state(
            for: RewardScope(ownerID: .localDefault, product: configuration.variant)
        )
    }

    private var progressReadModel: EducationalProgressReadModel {
        EducationalProgressReadModelBuilder.make(
            snapshot: (try? progressRepository.loadSnapshot()) ?? ProgressSnapshot(),
            product: configuration.variant,
            mathLevelState: configuration.contentDomain == .math
                ? mathLevelController.state
                : nil
        )
    }

    private var recordsReadModel: LocalRecordsReadModel {
        LocalRecordsReadModelBuilder.make(
            ledger: (try? rewardRepository.loadLedger()) ?? RewardLedger(),
            product: configuration.variant
        )
    }

    private var headerSubtitle: String {
        switch configuration.contentDomain {
        case .language:
            return String(localized: "Jump into playful reading activities.")
        case .math:
            return String(localized: "Pick a math adventure and start playing.")
        case .game:
            return String(localized: "Play with Minik.")
        }
    }

    private static func defaultLearnedLanguage(for configuration: ProductConfiguration) -> LanguageIdentifier {
        configuration.fixedLearnedLanguage ??
            configuration.allowedLearnedLanguages.sorted { $0.rawValue < $1.rawValue }.first ??
            .english
    }
}

/// The hub's sizes: the phone values, and on iPad (both sides at least 600 points)
/// larger ones, a little larger still on the bigger iPads, as Android's sw600dp
/// dimensions are.
private struct MinikHubMetrics {
    let tablet: Bool
    let scale: CGFloat

    init(size: CGSize) {
        let shortSide = min(size.width, size.height)
        let isTablet = shortSide >= 600
        tablet = isTablet
        scale = isTablet ? min(1.3, max(1, shortSide / 744)) : 1
    }

    private func value(_ phone: CGFloat, _ tabletValue: CGFloat) -> CGFloat {
        tablet ? tabletValue * scale : phone
    }

    // The logo row on the sky.
    var logoSize: CGFloat { value(64, 104) }
    var headerGap: CGFloat { value(10, 18) }
    var roundButton: CGFloat { value(52, 76) }
    var trophyPadding: CGFloat { value(11, 15) }
    var parentButtonTextSize: CGFloat { value(17, 23) }
    var parentButtonHeight: CGFloat { value(48, 60) }
    var screenMargin: CGFloat { value(14, 32) }
    var topMargin: CGFloat { value(6, 16) }

    // The glass panel.
    var panelMargin: CGFloat { value(12, 32) }
    var panelTopMargin: CGFloat { value(8, 14) }
    var panelBottomMargin: CGFloat { value(10, 18) }
    var panelRadius: CGFloat { value(28, 36) }
    var panelMaxWidth: CGFloat { value(720, 900) }
    var panelPadding: CGFloat { value(12, 22) }
    var panelPaddingTop: CGFloat { value(14, 22) }
    var panelPaddingBottom: CGFloat { value(24, 34) }

    // Sections and cards.
    var sectionTopGap: CGFloat { value(20, 28) }
    var sectionGap: CGFloat { value(10, 14) }
    var cardGap: CGFloat { value(12, 18) }
    var cardMinWidth: CGFloat { value(140, 200) }
    var cardPadding: CGFloat { value(6, 10) }
    var cardPaddingBottom: CGFloat { value(9, 13) }
    var cardRadius: CGFloat { value(22, 26) }
    var cardArtHeight: CGFloat { value(84, 128) }
    var cardLabelGap: CGFloat { value(4, 6) }
    var cardLabelRadius: CGFloat { value(16, 18) }
    var cardTitleSize: CGFloat { value(15, 20) }
    var cardSubtitleSize: CGFloat { value(12, 15) }
    var glyphSize: CGFloat { value(26, 36) }
    var objectSize: CGFloat { value(20, 28) }

    // The level card.
    var levelArtHeight: CGFloat { value(58, 92) }
    var levelTitleSize: CGFloat { value(19, 26) }
    var levelSubtitleSize: CGFloat { value(14, 18) }
}

/// What a hub card shows above its name: a Minik picture, or a little sum with
/// counting objects.
private struct MinikHubCardVisual {
    var art: String? = nil
    var leadingGlyph: String? = nil
    var objectName: String? = nil
    var objectCount: Int = 0
    var trailingGlyph: String? = nil
}

/// Where the Math hub's board, its rows and its end are while it scrolls. A plain class, so
/// recording positions as the board moves does not redraw the hub.
private final class MinikHubScrollTracker {
    var viewport: CGRect = .zero
    var endMinY: CGFloat = 0
    var targetMinY: [String: CGFloat] = [:]
}

/// The scroll targets of the Math hub's board.
private enum MinikHubScrollID {
    static let daily = "math-hub.daily"
    static let level = "math-hub.level"
    static let end = "math-hub.end"

    static func banner(_ sectionID: String) -> String {
        "math-hub.banner." + sectionID
    }

    static func row(_ sectionID: String, _ index: Int) -> String {
        "math-hub.row.\(sectionID).\(index)"
    }
}

/// Reports a view's frame in global coordinates when it appears and whenever it moves, as
/// scrolling does (as LanguageMenuPositionProbe does for the Language menu).
private struct MinikHubPositionProbe: View {
    let report: (CGRect) -> Void

    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .onAppear { report(proxy.frame(in: .global)) }
                .onChange(of: proxy.frame(in: .global)) { _, rect in
                    report(rect)
                }
        }
    }
}
