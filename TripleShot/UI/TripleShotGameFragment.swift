import Foundation

/// Port of `ui/TripleShotGameFragment.kt` (Android 26e145b), part 1: Kotlin lines 1-1984 at 26e145b and 35474fa (1-1977
/// at 111205e, 1-1973 at b0a04a9, 1-1959 at 6b21d6b and fea74ed, 1-1952 at 2ba5512 / 8720cf8) (DESIGN 2.9). Android 6b21d6b
/// (cbbbcf9): Live HORSE names in sentences (the current player, the winner, the final penalty list) are isolated
/// (model/PlayerNameText).
///
/// Android 35474fa (d1b80ca): the person's own Shooting Challenge result waits for a tap in every mode
/// (game/TurnResultFlow): against the computer that tap starts the computer player's turn (`runBotResponse`, part 2)
/// instead of a 260 ms timer, and the answer review shows under the person's result against the computer too
/// (`showQuestionUi`). Debug builds log each turn (TRIPLE_MSG humanTurn, ALog.i under `#if DEBUG`).
///
/// Android 111205e (9b10934): the bot's name-and-score cell (`botScoreText`) chooses one or two lines by its width
/// (ui/ScoreCell, part 2's `updateHud`), so a layout-change listener shows the HUD again once that width changes.
///
/// Android b0a04a9 (6aeefb4, bc12c16, f7aaf84, 357bf6f, c25a68f): the faint "?" is the "How to shoot" button (icon and
/// words, layout below) that opens the controls window (`showControlsHelp`, ui/ShootingControlsWindow) in every
/// shooting game, HORSE and live HORSE included; the window opens by itself the first time each shooting game is played
/// (ShootingControls.showAtStart; HORSE's own shot-style window that used to open by itself is in it now), and free
/// practice's first step-by-step guide waits until it is closed; the sensors follow the Controls choice
/// (`sensor.setMotionEnabled`); a global layout listener keeps the answer spots between the question card and the exit
/// button (`updateAnswerSpotBand`, part 2). The layout: the topic title 17 sp and not cut to one line, the help button a
/// white pill with the triple_help icon, the guide's Back and Next real buttons, the result's Home a real pink button.
///
/// Android aada212 / e1aab01 (review of 2026-12-09, items 1, 2 and 4): the topic line (`categoryText`) is the first
/// line of the question card, blue, right under the score bar, its letters centred in the band down to the question by
/// a pre-draw listener (`centreTopicInk`, part 2); How to shoot and Exit game are the bottom row (`gameBottomBar`,
/// ui/GameBottomBar: both raised buttons of one height and style, `styleBottomButton`; the card ends above the row);
/// the answers are `newAnswerView`s (part 2) and the answer review is `buildFeedback`'s paragraphs (an ACharSequence).
/// The new stored properties `gameBottomBar`, `exitAlwaysShown` and `bottomBarRetired` (Kotlin L169-174) are declared
/// below. Android's pre-draw listener is never removed (it keeps the fragment reachable from the window's observer
/// after the view is gone); here it captures the fragment weakly, the same behaviour without that leak.
///
/// This file declares the class, ALL stored properties of the whole Kotlin class (L93-240, the controls window state
/// of L2685-2690 and the tutorial placement state of L2993-3010 at 26e145b), every override of the
/// whole Kotlin file (DESIGN 2.10: `onDestroyView` forwards to `onDestroyView_impl` of part 2) and translates, in
/// Kotlin order, every member of L236-1984: config from the arguments, insets, court / sensor wiring, court touch
/// routing, the question / answer flow, the sensor listener, knowledge recording, `performShot`, the Live HORSE
/// dispatcher and the local HORSE turn loop up to the bot's choices. It also builds the view tree of
/// `res/layout/fragment_triple_shot_game.xml` in code (`TripleShotGameLayout`, registered for
/// `R.layout.fragment_triple_shot_game`), with the same ids, attributes and params as the XML.
///
/// Part 2 (Kotlin L1985-4397 at 26e145b, `TripleShotGameFragment+Part2.swift`, owner s-game2) holds the remaining methods, the
/// nested `TutorialStep` (Kotlin L66-72), `LiveTurnEvent` (L79-91) and `TutorialFit` (L3004 at 26e145b), and the companion
/// constants and `newInstance` as statics.
///
/// Android 2ba5512 (whole questions, owner 2026-12-02): questions, answers, HORSE messages and score-bar names are
/// shown with `WholeText` (no maxLines / ellipsis; a long word steps the size down), the question card's content
/// sits in `questionScroll` (scrolls only when the card would pass 80dp above the bottom) and each new question
/// starts it at the top (`QuestionScroll.newQuestion`); the HUD row grows a line for a long name; the remembered
/// HORSE shot style window opens by itself only once (`HorseShotChoice`).
///
/// Android fea74ed (fa940d5, fea74ed): the answer review after a basket waits until the net has finished moving
/// (`afterNetSettles`, part 2, from TripleShotCourtView.netSettleRemainingMs); the made-basket vibration comes at once.
///
/// Members are `internal` (Kotlin `private` inside a class split over several files, DESIGN 2.1). Argument labels are
/// the Kotlin parameter names (DESIGN 2.1). Units are Android pixels (DESIGN 2.5). Closures kept by views, the
/// Handler, the court, dialogs or Firebase capture `self` weakly (Android's GC collects such cycles, ARC does not);
/// each of them re-checks `isAdded` / `ended` exactly like the Kotlin code, so behaviour is unchanged while the
/// fragment exists.
///
/// iOS-only addition (DESIGN 2.8 / 12.3): Android leaves this screen with the system Back button in every mode and
/// phase (L324-331); iOS has none. The Kotlin OnBackPressedCallback is kept, and the layout gets one small exit
/// control at the top-end of the HUD row (`TripleShotGameFragment.IOS_EXIT_BUTTON_ID`: the app's `triple_close` art,
/// 36 x 36 dp, content description "Exit game" / "יציאה מהמשחק") that runs exactly what Back runs there:
/// `leaveGameToHome()`. The HUD keeps its XML geometry except that its end edge now stops at that control.
final class TripleShotGameFragment: AFragment, TripleShotSensorController.Listener {

    // Kotlin L58-64 `private enum class TutorialStep { CHOOSE_ANSWER, AIM, PULL_BACK, THROW, FREE_PLAY }` is declared
    // by part 2 (`extension TripleShotGameFragment { enum TutorialStep: String, KotlinEnum { ... } }`).

    let handler = AHandler(ALooper.getMainLooper())
    lazy var firebase: TripleShotFirebaseRepository = TripleShotFirebaseRepository()
    let scoring = TripleShotScoringEngine()
    var botOpponent: TripleShotBotOpponent? = nil
    var botTurnCounter = 0

    var horseEngine: HorseGameEngine? = nil
    var horseQuestion: TripleShotQuestion? = nil
    var horseQuestionCounter = 0
    var horsePendingCategory: QuestionCategory? = nil
    var horseSelectedCategory: QuestionCategory? = nil
    var horseTopicPromptShown = false
    var horseWaitingForSpot = false
    var horseTurnMessage = ""
    var horseRecentQuestionIds: [String] = []

    var horseMoveTouchActive = false
    var horseMoveLastX: Float = 0
    var horseMoveLastY: Float = 0
    var horseMoveDownX: Float = 0
    var horseMoveDownY: Float = 0
    var horseMoveHasDragged = false

    lazy var tutorialPreferences: ASharedPreferences =
        requireContext().getSharedPreferences(
            TripleShotGameFragment.TUTORIAL_PREFS,
            MODE_PRIVATE
        )

    /// Kotlin `lateinit var config`.
    var config: TripleShotGameConfig!
    /// Kotlin `lateinit var questions: List<TripleShotQuestion>` (the repository's lazy 4096-entry adaptive list).
    var questions: AdaptiveQuestionList!

    var questionIndex = 0
    var selectedAnswerIndex = -1

    /*
     * Knowledge progress is written as soon as the human locks an answer, not after
     * the basket. This keeps learning stats independent from shooting skill.
     * The guard prevents a double tap / recreated answer view from counting twice.
     */
    var knowledgeAnswerRecorded = false

    var shotInProgress = false
    var feedbackShowing = false
    var feedbackContinueAction: (() -> Void)? = nil
    var feedbackTapOverlay: AView? = nil
    /// Kotlin `private var persistentExit: Button?` (declared before addChallengeExitLink, L2728 at 111205e).
    var persistentExit: AButton? = nil

    // The controls window state (Android b0a04a9, declared by Kotlin before showControlsHelp, L2680-2685 at 111205e).

    /** The controls window opens by itself at this game's start (ShootingControls.showAtStart). */
    var controlsWindowAtStart = false
    /** Free practice's first step-by-step guide starts once the controls window that opened by itself is closed. */
    var tutorialAfterControls = false
    var controlsWindowShowing = false
    var clockHeldForControls = false
    var ended = false
    var secondsLeft = 90
    /// Write-only on Android (spec 13 §8.23); kept as it is.
    var fallbackSensors = false


    var tutorialActive = false
    var tutorialPage = TutorialStep.CHOOSE_ANSWER.ordinal
    var tutorialProgress = TutorialStep.CHOOSE_ANSWER.ordinal

    /// Write-only on Android (assigned in showQuestion and onShotPhaseChanged, never read).
    var currentShotPhase =
        TripleShotSensorController.ShotPhase.WAITING_FOR_ANSWER

    var sensor: TripleShotSensorController!
    var courtView: TripleShotCourtView!
    var gameBackground: AImageView!

    var scoreText: ATextView!
    var ballsText: ATextView!
    var timeText: ATextView!
    var botScoreText: ATextView!
    var questionText: ATextView!
    var categoryText: ATextView!
    var feedbackText: ATextView!
    var streakText: ATextView!

    var topHud: AView!
    var questionCard: AView!
    var answerStrip: ALinearLayout!

    var tutorialHelpButton: AButton!
    /** "How to shoot" and "Exit game" at the bottom of the screen ([updateBottomBar]). */
    var gameBottomBar: GameBottomBar!
    /** This game shows Exit game all the time (Shooting Challenge, HORSE), not only while a result waits for a tap. */
    var exitAlwaysShown = false
    /** The game is over (result window, HORSE's finish): the bottom row stays hidden. */
    var bottomBarRetired = false
    var tutorialCard: TutorialPanelCard!
    var tutorialTitle: ATextView!
    var tutorialBodyScroll: AView!
    var tutorialBody: ATextView!
    var tutorialPrevButton: AButton!
    var tutorialNextButton: AButton!
    var tutorialDismissButton: AButton!

    var opponentsScroll: AHorizontalScrollView!
    var opponentsContainer: ALinearLayout!

    // Tutorial panel placement state (declared by Kotlin before placeTutorialCard, L2887-2904 at 111205e).

    /** Whether [placeTutorialCard] last put the panel beside the question card. */
    var tutorialPlacedWide = false

    /** The question card is up; false while it is faded out for aiming and the shot. */
    var questionUiShown = false

    /** Edge the panel is docked to while the player aims and shoots; null while a question is shown. */
    var tutorialDockEdge: TutorialPanelPlacement.Edge? = nil

    /** Constraints [placeTutorialCard] last applied, so an unchanged placement does not lay the screen out again. */
    /// (Kotlin `List<Int>` of view ids and pixels; AndroidKit view ids are strings, so the pixels are kept as text.)
    var tutorialAppliedPlacement: [String]? = nil

    /// Kotlin `HashMap<String, TutorialFit>` (part 2 declares `TutorialFit`).
    var tutorialFitCache: [String: TutorialFit] = [:]

    /** While docked, the court's camera keeps following the player and the ball, so the free space is re-checked. */
    lazy var tutorialDockRefresh: ARunnable = ARunnable { [weak self] in
        guard let self else { return }
        if self.isAdded && self.view != nil { self.placeTutorialCard() }
    }

    var resultOverlay: AView!
    var resultScoreText: ATextView!
    var resultStatsText: ATextView!
    var resultRankText: ATextView!

    var answerViews: [ATextView] = []

    // A marker can be tapped as an alternative to the rectangular answer button.
    var pendingStationTap = -1
    var stationTapDownX: Float = 0
    var stationTapDownY: Float = 0

    var roomPlayersHandle:
        TripleShotFirebaseRepository.ListenerHandle? = nil
    var roomShotsHandle:
        TripleShotFirebaseRepository.ListenerHandle? = nil
    var liveHorseHandle:
        TripleShotFirebaseRepository.ListenerHandle? = nil
    /// Kotlin `mutableSetOf<String>()` (LinkedHashSet; part 2 uses its Kotlin `add` / `clear`).
    var seenLiveShotIds = KLinkedSet<String>()
    var latestLivePlayers: [LivePlayerState] = []
    var liveHorseState: LiveHorseState? = nil
    var liveHorseLastHandledTurn = -1
    var liveHorseFinishedShown = false

    /// Kotlin `private val clockRunnable = object : Runnable { ... }` (L177-209): one ARunnable instance, re-posted by
    /// identity. The Kotlin inner object holds the fragment strongly; here the capture is weak so the lazily created
    /// runnable does not keep the fragment alive forever (a posted run of a released fragment is a no-op, as the
    /// `!isAdded` return is on Android).
    lazy var clockRunnable: ARunnable = ARunnable(withSelf: { [weak self] runnable in
        guard let self else { return }
        if !self.isAdded || self.ended { return }

        /*
         * Shooting Challenge is a real wall-clock challenge: aiming, flight and
         * feedback do not pause the 60-second timer. If time expires while a ball
         * is already in flight, that shot is allowed to finish before results show.
         */
        if self.config.limitMode != GameLimitMode.BALLS_ONLY {
            if self.config.isMultiplayer && self.config.roomStartedAtMs > 0 {
                let deadline =
                    self.config.roomStartedAtMs + Int64(self.config.timeLimitSeconds) * 1000
                let remainingMs =
                    (deadline - ASystem.currentTimeMillis()).coerceAtLeast(0)
                self.secondsLeft = ((remainingMs + 999) / 1000).toInt()
            } else {
                self.secondsLeft = (self.secondsLeft - 1).coerceAtLeast(0)
            }
            self.updateHud()

            if self.secondsLeft <= 0 {
                if !self.shotInProgress && !self.feedbackShowing {
                    self.endGame()
                }
                return
            }
        }

        self.handler.postDelayed(runnable, 1000)
    })

    // MARK: - iOS-only exit control (DESIGN 12.3)

    /// View id of the iOS-only exit control the layout adds at the top-end of the HUD row (no Android counterpart).
    static let IOS_EXIT_BUTTON_ID = "tripleShotGameIosExitButton"

    /// Registers the Swift builder of `R.layout.fragment_triple_shot_game` once (ALayoutInflater).
    private static let layoutRegistration: Void = {
        ALayoutInflater.register(R.layout.fragment_triple_shot_game) { _ in
            TripleShotGameLayout.build()
        }
    }()

    /// Kotlin `TripleShotGameFragment : Fragment(R.layout.fragment_triple_shot_game)`.
    override init() {
        super.init(contentLayoutId: R.layout.fragment_triple_shot_game)
        _ = TripleShotGameFragment.layoutRegistration
    }

    // MARK: - Lifecycle (L211-666)

    override func onCreate(_ savedInstanceState: ABundle?) {
        super.onCreate(savedInstanceState)

        TripleShotQuestionRepository.initialize(context: requireContext())

        let mode =
            GameLimitMode.named(
                requireArguments().getString(TripleShotGameFragment.ARG_MODE) ?? ""
            ) ?? GameLimitMode.TIME_ONLY

        // runCatching { GameType.valueOf(...) }.getOrDefault(default): the parse first, then the default argument.
        let parsedGameType =
            GameType.named(
                requireArguments()
                    .getString(TripleShotGameFragment.ARG_GAME_TYPE) ?? ""
            )
        let roomArgument = requireArguments().getString(TripleShotGameFragment.ARG_ROOM)
        let defaultGameType =
            if
                mode == GameLimitMode.BALLS_ONLY &&
                (roomArgument == nil || roomArgument!.kotlinIsBlank)
            {
                GameType.PRACTICE
            } else {
                GameType.SHOOTING_CHALLENGE
            }
        let gameType = parsedGameType ?? defaultGameType

        // Topic keys win; arguments from before topics existed carry only subjects; nothing means every topic.
        let selection =
            QuestionTopicCatalog.selectionOf(
                requireArguments().getStringArrayList(TripleShotGameFragment.ARG_TOPICS),
                requireArguments().getStringArrayList(TripleShotGameFragment.ARG_CATEGORIES)
            )

        let playerNameArg = requireArguments().getString(TripleShotGameFragment.ARG_NAME) ?? ""
        let playerCharacterArg = requireArguments().getString(TripleShotGameFragment.ARG_PLAYER_CHARACTER) ?? ""
        let botCharacterArg = requireArguments().getString(TripleShotGameFragment.ARG_BOT_CHARACTER) ?? ""
        config = TripleShotGameConfig(
            playerName:
                playerNameArg.kotlinIsBlank ? "Player" : playerNameArg,
            gameType: gameType,
            limitMode: mode,
            selectedCategories: selection.categories,
            selectedTopicKeys: selection.keys,
            roomId: requireArguments().getString(TripleShotGameFragment.ARG_ROOM),
            roomStartedAtMs: requireArguments().getLong(TripleShotGameFragment.ARG_ROOM_STARTED_AT, 0),
            botMatch: requireArguments().getBoolean(TripleShotGameFragment.ARG_BOT_MATCH, false),
            playerCharacterId:
                playerCharacterArg.kotlinIsBlank ? TripleShotCharacterRoster.ID_WOMAN_DARK : playerCharacterArg,
            botCharacterId:
                botCharacterArg.kotlinIsBlank ? TripleShotCharacterRoster.ID_BOB : botCharacterArg,
            seed:
                requireArguments().getLong(
                    TripleShotGameFragment.ARG_SEED,
                    ASystem.currentTimeMillis()
                ),
            ballLimit:
                requireArguments().getInt(
                    TripleShotGameFragment.ARG_BALL_LIMIT,
                    20
                ),
            timeLimitSeconds:
                requireArguments().getInt(
                    TripleShotGameFragment.ARG_TIME_LIMIT_SECONDS,
                    gameType ==
                        GameType.SHOOTING_CHALLENGE
                        ? 60
                        : 90
                )
        )

        questions =
            TripleShotQuestionRepository.shuffledTopics(
                seed: config.seed,
                topics: config.selectedTopics
            )

        secondsLeft = config.timeLimitSeconds
    }

    override func onViewCreated(
        _ view: AView,
        _ savedInstanceState: ABundle?
    ) {
        super.onViewCreated(view, savedInstanceState)
        applyGameplayInsets(root: view, window: requireActivity().window)

        configureNavigationBar()

        /*
         * This screen is hosted inside TripleShotHostFragment rather than being pushed
         * onto the Activity back stack. Without an explicit callback Android therefore
         * treats Back as "leave/minimize the app". In every game mode Back now means
         * exactly what the result-screen Home button means: leave the current game and
         * return to MinikSwish home.
         */
        requireActivity().onBackPressedDispatcher.addCallback(
            viewLifecycleOwner,
            AOnBackPressedCallback(true) { [weak self] _ in
                self?.leaveGameToHome()
            }
        )
        // iOS-only (DESIGN 12.3): the on-screen stand-in for system Back, which on this screen always runs
        // leaveGameToHome() (the callback above).
        TripleShotGameFragment.game1RequireView(view, TripleShotGameFragment.IOS_EXIT_BUTTON_ID, AView.self)
            .setOnClickListener { [weak self] _ in
                self?.leaveGameToHome()
            }

        courtView = TripleShotGameFragment.game1RequireView(view, R.id.courtView, TripleShotCourtView.self)
        gameBackground = TripleShotGameFragment.game1RequireView(view, R.id.gameBackground, AImageView.self)

        courtView.setLocalCharacters(
            humanCharacterId: config.playerCharacterId,
            botCharacterId: config.botCharacterId
        )

        /*
         * CourtView physics and the visible background must use the exact same source-image
         * transform. This is especially important now that answer spots can live in bushes
         * and near the edges of the artwork, and also keeps tablets aligned.
         */
        let syncBackgroundTransform = { [weak self] in
            guard let self else { return }
            if self.courtView != nil && self.gameBackground != nil {
                self.courtView.applyBackgroundTransformTo(imageView: self.gameBackground)
            }
        }

        courtView.addOnLayoutChangeListener(AOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ in
            syncBackgroundTransform()
        })
        view.post { syncBackgroundTransform() }

        scoreText = TripleShotGameFragment.game1RequireView(view, R.id.scoreText, ATextView.self)
        ballsText = TripleShotGameFragment.game1RequireView(view, R.id.ballsText, ATextView.self)
        timeText = TripleShotGameFragment.game1RequireView(view, R.id.timeText, ATextView.self)
        botScoreText = TripleShotGameFragment.game1RequireView(view, R.id.botScoreText, ATextView.self)
        // Android 2ba5512 removed the score cells' layout listener (the short-name refit): WholeText refits the whole
        // name on every width change instead.
        // The name-and-score cell chooses one or two lines by its width (ScoreCell): show it again once that is known.
        botScoreText.addOnLayoutChangeListener(AOnLayoutChangeListener { [weak self] cell, left, _, right, _, oldLeft, _, oldRight, _ in
            if right - left != oldRight - oldLeft {
                cell.post { [weak self] in
                    guard let self else { return }
                    if self.isAdded && self.view != nil { self.updateHud() }
                }
            }
        })

        questionText = TripleShotGameFragment.game1RequireView(view, R.id.questionText, ATextView.self)
        let hebrewUi = ["he", "iw"].contains(resources.configuration.locales[0].language)
        questionText.textDirection = hebrewUi ? AView.TEXT_DIRECTION_RTL : AView.TEXT_DIRECTION_LTR
        questionText.layoutDirection = hebrewUi ? AView.LAYOUT_DIRECTION_RTL : AView.LAYOUT_DIRECTION_LTR
        categoryText = TripleShotGameFragment.game1RequireView(view, R.id.categoryText, ATextView.self)
        feedbackText = TripleShotGameFragment.game1RequireView(view, R.id.feedbackText, ATextView.self)
        streakText = TripleShotGameFragment.game1RequireView(view, R.id.streakText, ATextView.self)

        topHud = TripleShotGameFragment.game1RequireView(view, R.id.topHud, AView.self)
        questionCard = TripleShotGameFragment.game1RequireView(view, R.id.questionCard, AView.self)
        answerStrip = TripleShotGameFragment.game1RequireView(view, R.id.answerStrip, ALinearLayout.self)

        configureCenteredQuestionLayout()
        // The topic's letters sit in the middle of the space between the score bar and the question (owner 2026-12-09).
        categoryText.viewTreeObserver.addOnPreDrawListener(AOnPreDrawListener { [weak self] in
            self?.centreTopicInk()
            return true
        })

        // "How to shoot" beside "Exit game" at the bottom, alike in height and style (owner 2026-12-09, item 1.2).
        gameBottomBar = TripleShotGameFragment.game1RequireView(view, R.id.gameBottomBar, GameBottomBar.self)
        tutorialHelpButton =
            TripleShotGameFragment.game1RequireView(view, R.id.tutorialHelpButton, AButton.self)
        // ContextCompat.getColor(requireContext(), R.color.triple_shot_blue)
        styleBottomButton(button: tutorialHelpButton as! TripleShotButton, color: ContextCompat_getColor(R.color.triple_shot_blue))
        // `persistentExit = view.findViewById<TripleShotButton>(R.id.gameExitButton).apply { ... }`
        let gameExit = TripleShotGameFragment.game1RequireView(view, R.id.gameExitButton, TripleShotButton.self)
        styleBottomButton(button: gameExit, color: TripleShotGameFragment.EXIT_PINK)
        gameExit.setOnClickListener { [weak self] _ in self?.leaveGameToHome() }
        persistentExit = gameExit
        installTapToContinueOverlay(root: view)
        tutorialCard =
            TripleShotGameFragment.game1RequireView(view, R.id.tutorialCard, TutorialPanelCard.self)
        // A new view starts from the layout's own constraints.
        tutorialAppliedPlacement = nil
        tutorialFitCache.removeAll()
        tutorialDockEdge = nil
        questionUiShown = false
        tutorialTitle =
            TripleShotGameFragment.game1RequireView(view, R.id.tutorialTitle, ATextView.self)
        tutorialBodyScroll =
            TripleShotGameFragment.game1RequireView(view, R.id.tutorialBodyScroll, AView.self)
        tutorialBody =
            TripleShotGameFragment.game1RequireView(view, R.id.tutorialBody, ATextView.self)
        tutorialPrevButton =
            TripleShotGameFragment.game1RequireView(view, R.id.tutorialPrevButton, AButton.self)
        tutorialNextButton =
            TripleShotGameFragment.game1RequireView(view, R.id.tutorialNextButton, AButton.self)
        tutorialDismissButton =
            TripleShotGameFragment.game1RequireView(view, R.id.tutorialDismissButton, AButton.self)
        // Turning a large screen (orientation requests are ignored there) or resizing the window changes where the
        // panel fits; so does the question card growing or shrinking (feedback text, answer review, a new question).
        view.addOnLayoutChangeListener(AOnLayoutChangeListener { [weak self, weak view] _, left, top, right, bottom, oldLeft, oldTop, oldRight, oldBottom in
            guard let self, let view else { return }
            let resized = right - left != oldRight - oldLeft || bottom - top != oldBottom - oldTop
            let besideQuestion = self.isWideGameLayout() && self.isQuestionUiShown()
            if self.tutorialCard.visibility == AView.VISIBLE && (resized || besideQuestion != self.tutorialPlacedWide) {
                view.post { [weak self] in self?.placeTutorialCard() }
            }
        })
        questionCard.addOnLayoutChangeListener(AOnLayoutChangeListener { [weak self, weak view] _, left, _, right, bottom, oldLeft, _, oldRight, oldBottom in
            guard let self, let view else { return }
            if self.tutorialCard.visibility == AView.VISIBLE && (bottom != oldBottom || left != oldLeft || right != oldRight) {
                view.post { [weak self] in self?.placeTutorialCard() }
            }
        })

        // Answer spots stay between the question card and the exit button (owner 2026-12-04).
        view.viewTreeObserver.addOnGlobalLayoutListener(AOnGlobalLayoutListener { [weak self] in self?.updateAnswerSpotBand() })

        opponentsScroll =
            TripleShotGameFragment.game1RequireView(view, R.id.opponentsScroll, AHorizontalScrollView.self)
        opponentsContainer =
            TripleShotGameFragment.game1RequireView(view, R.id.opponentsContainer, ALinearLayout.self)

        resultOverlay =
            TripleShotGameFragment.game1RequireView(view, R.id.resultOverlay, AView.self)
        resultScoreText =
            TripleShotGameFragment.game1RequireView(view, R.id.resultScoreText, ATextView.self)
        resultStatsText =
            TripleShotGameFragment.game1RequireView(view, R.id.resultStatsText, ATextView.self)
        resultOverlay.addOnLayoutChangeListener(AOnLayoutChangeListener { [weak self, weak view] _, _, _, _, _, _, _, _, _ in
            guard let self, let view else { return }
            let panel = TripleShotGameFragment.game1RequireView(view, R.id.basketballResultScroll, AView.self)
            let lp = panel.layoutParams as! AFrameLayout.LayoutParams
            let density = self.resources.displayMetrics.density
            let wanted = min((500 * density).toInt(), self.resultOverlay.width - (32 * density).toInt()).coerceAtLeast(1)
            if lp.width != wanted { lp.width = wanted; panel.layoutParams = lp }
            let maxHeight = (Float(self.resultOverlay.height) - 32 * density).toInt().coerceAtLeast(1)
            if panel.height > maxHeight || (lp.height > 0 && panel.height < maxHeight) { lp.height = maxHeight; panel.layoutParams = lp }
        })
        resultRankText =
            TripleShotGameFragment.game1RequireView(view, R.id.resultRankText, ATextView.self)

        sensor =
            TripleShotSensorController(
                context: requireContext(),
                listener: self
            )
        // Touch only, or touch and phone motion (Settings and the "How to shoot" window, game/ShootingControls).
        sensor.setMotionEnabled(ShootingControls.usesMotion(ShootingControlsWindow.method(context: requireContext())))

        /*
         * Touch and sensors are intentionally active together.
         *
         * A tap on an A/B/C/D court marker selects that answer. Everywhere else,
         * once an answer is selected, the same court surface controls aim/arc/release.
         */
        courtView.setOnTouchListener { [weak self] _, event in
            guard let self else { return false }
            if feedbackShowing {
                return true
            }
            if shotInProgress || ended {
                return false
            }

            if isAnyHorseMode() && horseWaitingForSpot {
                /*
                 * HORSE setter movement is deliberately different from shooting input.
                 * Dragging still walks continuously, but a simple tap now means "walk here".
                 * Neither gesture confirms the location or launches a shot; the compact
                 * ready button is still the explicit confirmation step.
                 */
                switch event.actionMasked {
                case AMotionEvent.ACTION_DOWN:
                    horseMoveTouchActive = true
                    horseMoveLastX = event.x
                    horseMoveLastY = event.y
                    horseMoveDownX = event.x
                    horseMoveDownY = event.y
                    horseMoveHasDragged = false
                    return true

                case AMotionEvent.ACTION_MOVE:
                    if !horseMoveTouchActive { return true }

                    let totalDx = event.x - horseMoveDownX
                    let totalDy = event.y - horseMoveDownY
                    if abs(totalDx) > Float(dp(v: TripleShotGameFragment.HORSE_MOVE_TAP_SLOP_DP)) ||
                        abs(totalDy) > Float(dp(v: TripleShotGameFragment.HORSE_MOVE_TAP_SLOP_DP))
                    {
                        horseMoveHasDragged = true
                    }

                    let dx = event.x - horseMoveLastX
                    let dy = event.y - horseMoveLastY
                    horseMoveLastX = event.x
                    horseMoveLastY = event.y
                    courtView.moveHorseHumanByTouch(dx: dx, dy: dy)
                    return true

                case AMotionEvent.ACTION_UP:
                    if horseMoveTouchActive && !horseMoveHasDragged {
                        courtView.moveHorseHumanTo(x: event.x, y: event.y)
                    }
                    horseMoveTouchActive = false
                    horseMoveHasDragged = false
                    return true

                case AMotionEvent.ACTION_CANCEL:
                    horseMoveTouchActive = false
                    horseMoveHasDragged = false
                    return true

                default:
                    return false
                }
            } else {
                switch event.actionMasked {
                case AMotionEvent.ACTION_DOWN:
                    let station = courtView.findStationAt(x: event.x, y: event.y)
                    if let station {
                        pendingStationTap = station
                        stationTapDownX = event.x
                        stationTapDownY = event.y
                        return true
                    } else if selectedAnswerIndex >= 0 {
                        return sensor.handleTouchEvent(
                            event: event,
                            viewWidth: courtView.width,
                            viewHeight: courtView.height
                        )
                    } else {
                        return false
                    }

                case AMotionEvent.ACTION_MOVE:
                    if pendingStationTap >= 0 {
                        let movedTooFar =
                            abs(event.x - stationTapDownX) > Float(dp(v: TripleShotGameFragment.STATION_TAP_SLOP_DP)) ||
                                abs(event.y - stationTapDownY) > Float(dp(v: TripleShotGameFragment.STATION_TAP_SLOP_DP))

                        if movedTooFar {
                            pendingStationTap = -1
                        }
                        return true
                    } else if selectedAnswerIndex >= 0 {
                        return sensor.handleTouchEvent(
                            event: event,
                            viewWidth: courtView.width,
                            viewHeight: courtView.height
                        )
                    } else {
                        return false
                    }

                case AMotionEvent.ACTION_UP:
                    if pendingStationTap >= 0 {
                        let station = pendingStationTap
                        pendingStationTap = -1
                        selectAnswer(index: station)
                        return true
                    } else if selectedAnswerIndex >= 0 {
                        return sensor.handleTouchEvent(
                            event: event,
                            viewWidth: courtView.width,
                            viewHeight: courtView.height
                        )
                    } else {
                        return false
                    }

                case AMotionEvent.ACTION_CANCEL:
                    pendingStationTap = -1
                    if selectedAnswerIndex >= 0 {
                        return sensor.handleTouchEvent(
                            event: event,
                            viewWidth: courtView.width,
                            viewHeight: courtView.height
                        )
                    } else {
                        return false
                    }

                default:
                    return false
                }
            }
        }

        // "How to shoot" (it was a faint "?", owner 2026-12-04): the controls window, in every shooting game.
        tutorialHelpButton.setOnClickListener { [weak self] _ in self?.showControlsHelp() }
        updateBottomBar()
        if isAnyHorseMode() {
            let controls = requireContext().getSharedPreferences("basketball_controls", 0)
            let jump = controls.getBoolean(HorseShotChoice.PREF_JUMP, false)
            courtView.setHorseJumpShot(enabled: jump)
        }
        // The first time each shooting game is played, its controls are explained by themselves (HORSE's window also
        // holds its shot style, which used to open by itself at the first HORSE game).
        let controlsGame = ShootingControls.gameFor(isPracticeMode(), isAnyHorseMode(), config.isMultiplayer)
        controlsWindowAtStart =
            savedInstanceState == nil &&
                ShootingControls.showAtStart(controlsGame, ShootingControlsWindow.seenGames(context: requireContext()))
        if controlsWindowAtStart {
            view.post { [weak self] in
                guard let self else { return }
                if isAdded && !ended {
                    ShootingControlsWindow.markSeen(context: requireContext(), game: controlsGame)
                    if isAnyHorseMode() {
                        requireContext().getSharedPreferences("basketball_controls", 0).edit()
                            .putBoolean(HorseShotChoice.PREF_ASKED, true).apply()
                    }
                    showControlsHelp()
                }
            }
        }

        tutorialPrevButton.setOnClickListener { [weak self] _ in
            guard let self else { return }
            if tutorialPage > TutorialStep.CHOOSE_ANSWER.ordinal {
                tutorialPage -= 1
                updateTutorialUi()
            }
        }

        tutorialNextButton.setOnClickListener { [weak self] _ in
            guard let self else { return }
            if tutorialPage < tutorialProgress {
                tutorialPage += 1
                updateTutorialUi()
            }
        }

        tutorialDismissButton.setOnClickListener { [weak self] _ in
            self?.finishTutorialPermanently()
        }

        TripleShotGameFragment.game1RequireView(
            view, R.id.resultAgainButton, AButton.self
        ).setOnClickListener { [weak self] _ in
            guard let self else { return }
            // Kotlin `config.copy(seed = ..., roomId = null)`: the seed argument is evaluated first.
            let seed =
                if config.isMultiplayer {
                    config.seed
                } else {
                    ASystem.currentTimeMillis()
                }
            (parentFragment as? TripleShotHostFragment)?.startGame(
                config: config.copy(
                    roomId: nil,
                    seed: seed
                )
            )
        }

        TripleShotGameFragment.game1RequireView(
            view, R.id.resultHomeButton, AButton.self
        ).setOnClickListener { [weak self] _ in
            self?.leaveGameToHome()
        }

        TripleShotGameFragment.game1RequireView(
            view, R.id.resultLeaderboardButton, AButton.self
        ).setOnClickListener { [weak self] _ in
            (self?.parentFragment as? TripleShotHostFragment)?
                .showLeaderboard()
        }

        if config.isMultiplayer {
            subscribeOpponents()
        } else if config.isBotMatch {
            startBotOpponent()
        }

        if isLiveHorseMode() {
            hideTutorialCard()
            startLiveHorseMatch()
            updateHud()
            restoreUiLayering()
        } else if isBotHorseMode() {
            hideTutorialCard()
            startHorseMatch()
            updateHud()
            restoreUiLayering()
        } else {
            showQuestion()
            updateHud()

            if
                isPracticeMode() &&
                !tutorialPreferences.getBoolean(
                    TripleShotGameFragment.TUTORIAL_DONE_KEY,
                    false
                )
            {
                // After the controls window when it opens by itself (showControlsHelp starts it as it closes).
                if controlsWindowAtStart { tutorialAfterControls = true } else { startTutorial(replay: false) }
            } else {
                hideTutorialCard()
            }

            restoreUiLayering()
            handler.postDelayed(clockRunnable, 1000)
        }
    }

    override func onResume() {
        super.onResume()
        sensor.start()
        if isAnyHorseMode() && horseWaitingForSpot {
            sensor.prepareForMovement()
        }
    }

    override func onPause() {
        sensor.stop()
        super.onPause()
    }

    /// Kotlin `override fun onDestroyView()` (L3763-3786): its body is in part 2 (DESIGN 2.10).
    override func onDestroyView() {
        onDestroyView_impl()
    }

    func currentQuestion() -> TripleShotQuestion {
        questions.get(questionIndex % questions.size)
    }

    /**
     * Hebrew answer labels stay inside the Hebrew BiDi run (א/ב/ג/ד) instead of mixing
     * Latin A/B/C/D into RTL text. English keeps the familiar A/B/C/D convention.
     */
    func answerChoiceLabel(index: Int) -> String {
        let language = TripleShotGameFragment.game1ConfigurationLanguage(resources)
        if language == "he" || language == "iw" {
            return TripleShotGameFragment.HEBREW_ANSWER_LABELS.getOrNull(index) ?? String(index + 1)
        } else {
            // ('A'.code + index).toChar().toString(): one UTF-16 code unit.
            return String(utf16CodeUnits: [UInt16(truncatingIfNeeded: 65 + index)], count: 1)
        }
    }

    func answerDisplayText(
        index: Int,
        text: String,
        statusMark: String? = nil
    ) -> String {
        let label = answerChoiceLabel(index: index)
        if statusMark == nil || statusMark!.kotlinIsBlank {
            return "\(label). \(text)"
        } else {
            return "\(label). \(statusMark!) \(text)"
        }
    }

    // MARK: - Question flow (L697-1165)

    func showQuestion() {
        if ended { return }

        let q = currentQuestion()

        categoryText.text =
            q.category.labelFor(
                TripleShotGameFragment.game1ConfigurationLanguage(resources)
            )
        WholeText.question(questionText, readableQuestion(prompt: q.prompt), questionTextSizeFor(length: visibleLength(text: q.prompt)))
        if let questionScroll: AScrollView = view?.findViewById(R.id.questionScroll) { QuestionScroll.newQuestion(questionScroll) }
        questionText.background = questionReadableBackground()
        if let outlined = questionText as? OutlinedTextView {
            outlined.setOutlineColor(color: AColor.rgb(18, 35, 48))
            outlined.setOutlineWidthDp(dp: 0.45)
        }
        feedbackText.visibility = AView.GONE
        feedbackShowing = false

        selectedAnswerIndex = -1
        knowledgeAnswerRecorded = false

        currentShotPhase =
            TripleShotSensorController.ShotPhase.WAITING_FOR_ANSWER

        answerStrip.removeAllViews()
        answerViews.removeAll()

        for (index, option) in q.answers.enumerated() {
            let tv = newAnswerView(q: q, index: index, text: option.text)
            answerStrip.addView(tv)
            answerViews.append(tv)
        }

        // Keep the Android Back button, but also expose a small in-card exit affordance in the
        // timed Shooting Challenge. It is intentionally subtle so it never competes with answers.
        if config.gameType == GameType.SHOOTING_CHALLENGE || config.gameType == GameType.HORSE {
            addChallengeExitLink()
        }

        /*
         * The court owns the physical mapping. Shooting Challenge gets a new seeded 2D
         * arrangement for every question; practice stays on a stable beginner-friendly set.
         * Coordinates are based on the original artwork, so spots can safely include low
         * bushes instead of being restricted to one horizontal row.
         */
        courtView.prepareAnswerSpots(
            count: q.answers.count,
            // Kotlin `config.seed xor q.id.hashCode().toLong() xor questionIndex.toLong() * 97L` (`*` binds
            // tighter than the infix `xor`; hashCode is Java's String.hashCode, sign-extended).
            seed: config.seed ^ Int64(q.id.javaHashCode) ^ (Int64(questionIndex) &* 97),
            randomize: config.gameType == GameType.SHOOTING_CHALLENGE
        )
        courtView.clearStationSelection(animate: false)
        if config.isBotMatch && config.gameType == GameType.SHOOTING_CHALLENGE {
            courtView.prepareHumanChallengeTurn()
        }
        courtView.randomizeBallSkin()

        sensor.prepareForAnswer()

        updateAnswerSelection()
        showQuestionUi()
    }

    /**
     * Answer selection stays intentionally simple: tap an answer.
     *
     * After the tap, the physical/touch skill begins. This keeps the learning task
     * obvious while still making the actual shot fully skill based.
     */
    func selectAnswer(index: Int) {
        if shotInProgress || feedbackShowing || ended { return }

        let q: TripleShotQuestion
        if isAnyHorseMode() {
            guard let horse = horseQuestion else { return }
            q = horse
        } else {
            q = currentQuestion()
        }
        if !q.answers.indices.contains(index) { return }

        selectedAnswerIndex = index

        recordHumanKnowledgeAnswer(
            question: q,
            answerIndex: index
        )

        if isAnyHorseMode() {
            // In HORSE, A/B/C/D are knowledge choices only. The physical shot location was
            // already chosen by the setter and must remain identical for every obligated turn.
            courtView.setHorseAnswerMode()
            courtView.setFineAim(normalized: 0)
            courtView.setPullBack(normalized: 0)
            courtView.setShotGuidesVisible(visible: true)
        } else {
            courtView.setStation(
                index: index,
                animate: true
            )
            courtView.setFineAim(normalized: 0)
            courtView.setPullBack(normalized: 0)
            courtView.setShotGuidesVisible(visible: true)
        }

        updateAnswerSelection()

        // The current way the phone is held becomes the neutral pose for this shot.
        sensor.prepareForShot()

        fadeQuestionUiForAiming()

        view?.performHapticFeedback(
            AHapticFeedbackConstants.CLOCK_TICK
        )

        if !isAnyHorseMode() {
            unlockTutorialStep(step: TutorialStep.AIM)
        }
    }

    func updateAnswerSelection() {
        for (index, textView) in answerViews.enumerated() {
            let selected = index == selectedAnswerIndex
            let accent = answerAccentColor(index: index)

            textView.background = answerOutlineBackground(
                accentColor: accent,
                selected: selected
            )

            textView.setAlpha(selected ? 1 : 0.94)

            if let outlined = textView as? OutlinedTextView {
                outlined.setOutlineColor(color: AColor.rgb(18, 35, 48))
                outlined.setOutlineWidthDp(dp: selected ? 0.85 : 0.55)
            }
        }
    }

    // MARK: - TripleShotSensorController.Listener (L884-983)

    func onAimChanged(normalizedAim: Float) {
        if courtView == nil || shotInProgress { return }

        courtView.setFineAim(normalized: normalizedAim)

        if
            selectedAnswerIndex >= 0 &&
            abs(normalizedAim) >= TripleShotGameFragment.TUTORIAL_AIM_MOVEMENT
        {
            unlockTutorialStep(step: TutorialStep.PULL_BACK)
        }
    }

    func onPullBackChanged(
        normalizedPullBack: Float,
        armed: Bool
    ) {
        if courtView == nil || shotInProgress { return }

        courtView.setPullBack(normalized: normalizedPullBack)


        if armed {
            unlockTutorialStep(step: TutorialStep.THROW)
        }
    }

    func onShotPhaseChanged(
        phase: TripleShotSensorController.ShotPhase
    ) {
        currentShotPhase = phase

        if !isAdded { return }

        if
            phase == TripleShotSensorController.ShotPhase.ARMED
        {
            unlockTutorialStep(step: TutorialStep.THROW)
        }

    }

    func onShotGesture(
        skill: ShotSkill,
        pullBack01: Float
    ) {
        if
            !isAdded ||
            shotInProgress ||
            ended ||
            selectedAnswerIndex < 0
        {
            return
        }

        performShot(
            skill: skill,
            pullBackAtRelease: pullBack01
        )
    }

    func onSensorAvailability(
        hasRotation: Bool,
        hasGyro: Bool
    ) {
        if !isAdded { return }

        fallbackSensors =
            !hasRotation || !hasGyro

        if fallbackSensors {
            var missingParts: [String] = []
            if !hasRotation { missingParts.append(getString(R.string.minik_swish_sensor_rotation)) }
            if !hasGyro { missingParts.append(getString(R.string.minik_swish_sensor_gyroscope)) }
            let missing = missingParts.joined(separator: " + ")

            AToast.makeText(
                requireContext(),
                getString(R.string.minik_swish_sensor_missing, missing),
                AToast.LENGTH_LONG
            ).show()
        }

    }

    func onMovementChanged(horizontal: Float, vertical: Float) {
        if
            !isAdded ||
            courtView == nil ||
            !isAnyHorseMode() ||
            !horseWaitingForSpot ||
            shotInProgress ||
            feedbackShowing ||
            ended
        {
            return
        }

        courtView.moveHorseHumanByDevice(horizontal: horizontal, vertical: vertical)
    }

    func recordHumanKnowledgeAnswer(
        question: TripleShotQuestion,
        answerIndex: Int
    ) {
        if knowledgeAnswerRecorded { return }

        guard let chosen = question.answers.getOrNull(answerIndex) else { return }
        knowledgeAnswerRecorded = true

        /*
         * Every human knowledge attempt contributes to long-term learning progress,
         * regardless of whether the current mode is Practice, Challenge, Bot or HORSE.
         * Bot answers are never routed through this method.
         */
        let correctAnswer =
            question.answers.kMaxBy { $0.qualityPercent }?.text ?? ""

        TripleShotQuestionRepository.recordAnswer(questionId: question.id, selectedAnswerIndex: answerIndex)

        firebase.recordKnowledgeAnswer(
            playerName: config.playerName,
            category: question.category,
            correct: chosen.qualityPercent == question.answers.map { $0.qualityPercent }.max()!,
            questionId: question.id,
            prompt: question.prompt,
            selectedAnswer: chosen.text,
            correctAnswer: correctAnswer,
            qualityPercent: chosen.qualityPercent,
            gameType: config.gameType.name
        ) { _ in
            // Progress tracking must never interrupt gameplay if the network is offline.
            // Realtime Database will report a failure here, but the game continues normally.
        }
    }

    /**
     * No outcome is calculated here.
     *
     * CourtView launches the ball into TripleShotPhysics and returns only after the
     * actual flight / collisions have completed.
     */
    func performShot(
        skill: ShotSkill,
        pullBackAtRelease: Float
    ) {
        if selectedAnswerIndex < 0 { return }

        if isLiveHorseMode() {
            performLiveHorseHumanShot(
                skill: skill,
                pullBackAtRelease: pullBackAtRelease
            )
            return
        }

        if isBotHorseMode() {
            performHorseHumanShot(
                skill: skill,
                pullBackAtRelease: pullBackAtRelease
            )
            return
        }

        shotInProgress = true
        feedbackText.visibility = AView.GONE
        hideQuestionUiForShot()

        let q = currentQuestion()
        let chosen = q.answers[selectedAnswerIndex]

        // HOT HAND is already active while attempting the next shot after a 3+ streak.
        let hotDuringFlight =
            scoring.shootingStreak >= 3

        /*
         * CourtView normally sits below the UI so buttons/questions stay readable.
         * The GPU camera frames flight inside the gameplay world. Android HUD controls
         * retain their normal layer above the opaque GL surface throughout the shot.
         */
        restoreUiLayering()

        if config.isMultiplayer {
            publishLiveShotGesture(
                skill: skill,
                pullBackAtRelease: pullBackAtRelease,
                hotDuringFlight: hotDuringFlight
            )
        }

        courtView.animateShot(
            skill: skill,
            stationIndex: selectedAnswerIndex,
            answerCount: q.answers.count,
            pullBackAtRelease:
                pullBackAtRelease.coerceAtLeast(TripleShotGameFragment.MIN_SHOT_PULLBACK),
            hot: hotDuringFlight
        ) { [weak self] shotResult in
            guard let self else { return }
            if !isAdded || ended {
                return
            }

            // The hand feels the basket at once; only the answer review waits for the net.
            view?.performHapticFeedback(
                shotResult.outcome.made
                    ? AHapticFeedbackConstants.LONG_PRESS
                    : AHapticFeedbackConstants.CLOCK_TICK
            )

            // The answer review opens over the basket: it waits until the net has finished moving (owner, 2026-12-03).
            afterNetSettles(made: shotResult.outcome.made) { [weak self] in
                guard let self else { return }
                let outcome = shotResult.outcome

                /*
                 * Knowledge remains the main source of points.
                 * Basketball skill still matters because a real make adds basket points.
                 */
                let delta =
                    scoring.score(
                        answerQualityPercent: chosen.qualityPercent,
                        made: outcome.made
                    )

                courtView.setHotHand(
                    active: delta.shootingStreak >= 3
                )

                restoreUiLayering()
                // The answer review under the person's result, against the computer too: the result now waits for a tap.
                showQuestionUi()
                updateHud()

                feedbackShowing = true
                feedbackText.visibility = AView.VISIBLE
                feedbackText.maxLines = Int(Int32.max) // the whole correct answer and explanation

                // Kotlin `feedbackText.text = buildFeedback(...)`: a CharSequence with paragraph alignment spans.
                feedbackText.setText(
                    buildFeedback(
                        q: q,
                        quality: chosen.qualityPercent,
                        shotResult: shotResult,
                        delta: delta
                    )
                )

                showAnswerReview(
                    question: q,
                    selectedIndex: selectedAnswerIndex
                )
                // QA: the person's own turn, for comparison with the computer player's (TRIPLE_MSG botTurn).
                #if DEBUG
                ALog.i(
                    "TRIPLE_MSG",
                    "humanTurn quality=\(chosen.qualityPercent) made=\(outcome.made) kind=\(shotResult.kind) " +
                        "points=\(delta.totalPoints) total=\(scoring.totalScore) text=\(feedbackText.text.components(separatedBy: "\n").first ?? "")"
                )
                #endif

                publishLiveState(
                    quality: chosen.qualityPercent,
                    made: outcome.made
                )

                unlockTutorialStep(
                    step: TutorialStep.FREE_PLAY
                )

                // The person's result stays until they tap, in every mode (TurnResultFlow, 2026-12-05): against
                // the computer it vanished after 260 ms, when the computer player's turn began, though it says "Tap anywhere
                // to continue". Against the computer that tap starts the computer's turn; the question's turns are not over
                // yet, so shotInProgress stays set until the computer's result.
                if TurnResultFlow.afterPersonResult(config.isBotMatch) == TurnResultFlow.Next.COMPUTER_TURN {
                    waitForTapToContinue { [weak self] in
                        guard let self else { return }
                        if isAdded && !ended { runBotResponse(question: q) }
                    }
                } else {
                    shotInProgress = false
                    waitForTapToContinue { [weak self] in
                        guard let self else { return }
                        if shouldEndNow() {
                            endGame()
                        } else {
                            questionIndex += 1
                            showQuestion()
                        }
                    }
                }
            }
        }
    }

    // -------------------------------------------------------------------------
    // Local HORSE / חיובים vs MINIK
    // -------------------------------------------------------------------------

    func isBotHorseMode() -> Bool {
        config.isBotMatch && config.gameType == GameType.HORSE
    }

    func isLiveHorseMode() -> Bool {
        config.isMultiplayer && config.gameType == GameType.HORSE
    }

    func isAnyHorseMode() -> Bool {
        isBotHorseMode() || isLiveHorseMode()
    }

    // MARK: - Live HORSE (L1180-1549)

    func startLiveHorseMatch() {
        horseQuestion = nil
        horseQuestionCounter = 0
        horsePendingCategory = nil
        horseSelectedCategory = horseAvailableCategories().first
        horseTopicPromptShown = false
        horseWaitingForSpot = false
        horseMoveTouchActive = false
        horseRecentQuestionIds.removeAll()
        liveHorseLastHandledTurn = -1
        liveHorseFinishedShown = false
        courtView.clearHorseModeVisuals()

        answerStrip.removeAllViews()
        answerViews.removeAll()
        feedbackText.visibility = AView.GONE
        questionCard.visibility = AView.VISIBLE
        courtView.setHorseAnswerMode()
        sensor.prepareForAnswer()

        guard let room = config.roomId else { return }
        liveHorseHandle?.remove()
        liveHorseHandle =
            firebase.listenLiveHorseState(codeRaw: room) { [weak self] state in
                guard let self else { return }
                guard isAdded, !ended, let state else {
                    return
                }
                liveHorseState = state
                courtView.applyLiveHorseState(
                    state: state,
                    myUid: firebase.currentUid() ?? ""
                )
                handleLiveHorseState(state: state)
            }
    }

    func handleLiveHorseState(state: LiveHorseState) {
        if !isAdded || ended { return }

        let myUid = firebase.currentUid() ?? ""
        let mySpectatorSlot = state.spectatorSlots[myUid]

        if state.isFinished {
            showLiveHorseFinished(state: state)
            return
        }

        if mySpectatorSlot != nil {
            horseWaitingForSpot = false
            selectedAnswerIndex = -1
            sensor.prepareForAnswer()
            courtView.setShotGuidesVisible(visible: false)
            categoryText.text = ""
            WholeText.show(
                questionText,
                liveHorseText(
                    hebrew: "הודחתם מהחיובים \u{2014} אתם עדיין צופים במשחק",
                    english: "You are out of HORSE \u{2014} keep watching the match"
                ),
                TripleShotGameFragment.LIVE_HORSE_MESSAGE_SP
            )
            questionText.background = questionReadableBackground()
            answerStrip.removeAllViews()
            answerViews.removeAll()
            showQuestionUi()
            updateHud()
            return
        }

        if feedbackShowing { return }
        if state.turnNumber == liveHorseLastHandledTurn { return }
        liveHorseLastHandledTurn = state.turnNumber

        let currentName = PlayerNameText.isolate(name:
            latestLivePlayers
                .first { $0.uid == state.currentPlayerUid }
                .map { $0.name.kotlinIsBlank ? "Player" : $0.name }
                ?? "Player")

        if state.currentPlayerUid != myUid {
            horseWaitingForSpot = false
            selectedAnswerIndex = -1
            horseQuestion = nil
            sensor.prepareForAnswer()
            courtView.setHorseAnswerMode()
            courtView.setShotGuidesVisible(visible: false)

            categoryText.text = ""
            let waitingMessage: String =
                if state.phase == LiveHorseState.PHASE_SETTING {
                    liveHorseText(
                        hebrew: "התור של \(currentName) לבחור נושא ומיקום לחיוב\u{2026}",
                        english: "\(currentName) is choosing a topic and shot location\u{2026}"
                    )
                } else {
                    liveHorseText(
                        hebrew: "\(currentName) בתור \u{2014} צפו בזריקה",
                        english: "\(currentName) is up \u{2014} watch the shot"
                    )
                }
            WholeText.show(
                questionText,
                waitingMessage,
                TripleShotGameFragment.LIVE_HORSE_MESSAGE_SP
            )
            questionText.background = questionReadableBackground()
            answerStrip.removeAllViews()
            answerViews.removeAll()
            showQuestionUi()
            updateHud()
            return
        }

        switch state.phase {
        case LiveHorseState.PHASE_SETTING:
            horseTurnMessage =
                liveHorseText(
                    hebrew: "התור שלכם לקבוע חיוב",
                    english: "Your turn to set a challenge"
                )
            updateHud()
            promptHumanHorseTopic()

        case LiveHorseState.PHASE_ATTEMPT:
            let category: QuestionCategory
            if let named = QuestionCategory.named(state.challengeCategory) {
                category = named
            } else if let first = horseAvailableCategories().first {
                category = first
            } else {
                return
            }

            horseWaitingForSpot = false
            horseMoveTouchActive = false
            sensor.prepareForAnswer()

            courtView.moveHumanToHorseSourceSpot(
                sourceX: state.challengeSpotX,
                sourceY: state.challengeSpotY,
                spotId: state.challengeSpotId.kotlinIsBlank ? "LIVE_\(state.turnNumber)" : state.challengeSpotId,
                animate: true
            ) { [weak self] in
                guard let self else { return }
                if isAdded && !ended && liveHorseState?.turnNumber == state.turnNumber {
                    showHorseQuestionForHuman(category: category)
                }
            }

        default:
            break
        }
    }

    func confirmLiveHorseFreeSpot() {
        if !horseWaitingForSpot || ended { return }

        guard let room = config.roomId else { return }
        guard let category = horsePendingCategory ?? horseSelectedCategory else { return }
        guard let spotId = courtView.lockCurrentHorseFreeSpot() else { return }
        let source = courtView.currentPlayerSourcePosition()

        horseWaitingForSpot = false
        horseMoveTouchActive = false
        horsePendingCategory = nil
        sensor.prepareForAnswer()

        firebase.configureLiveHorseChallenge(
            roomCodeRaw: room,
            category: category,
            spotId: spotId,
            spotX: source.x,
            spotY: source.y
        ) { [weak self] result in
            guard let self else { return }
            if !isAdded { return }
            if case .failure = result {
                AToast.makeText(
                    requireContext(),
                    liveHorseText(
                        hebrew: "לא ניתן היה לקבוע את החיוב. נסו שוב.",
                        english: "Could not set the challenge. Try again."
                    ),
                    AToast.LENGTH_SHORT
                ).show()
                liveHorseLastHandledTurn = -1
                if let latest = liveHorseState { handleLiveHorseState(state: latest) }
            }
        }
    }

    func performLiveHorseHumanShot(
        skill: ShotSkill,
        pullBackAtRelease: Float
    ) {
        guard let room = config.roomId else { return }
        guard let q = horseQuestion else { return }
        guard let chosen = q.answers.getOrNull(selectedAnswerIndex) else { return }
        guard let stateAtRelease = liveHorseState else { return }
        let myUid = firebase.currentUid() ?? ""

        if
            stateAtRelease.currentPlayerUid != myUid ||
            stateAtRelease.phase != LiveHorseState.PHASE_ATTEMPT
        {
            return
        }

        shotInProgress = true
        hideQuestionUiForShot()
        feedbackText.visibility = AView.GONE
        restoreUiLayering()
        courtView.setLiveReplayCaptureEnabled(enabled: true)

        courtView.animateHorseShot(
            skill: skill,
            pullBackAtRelease: pullBackAtRelease.coerceAtLeast(TripleShotGameFragment.MIN_SHOT_PULLBACK),
            hot: false
        ) { [weak self] shotResult in
            guard let self else { return }
            if !isAdded || ended { return }

            courtView.setLiveReplayCaptureEnabled(enabled: false)
            let answerCorrect = chosen.qualityPercent >= 100
            let made = shotResult.outcome.made
            let source = courtView.currentPlayerSourcePosition()

            firebase.publishLiveShot(
                roomCodeRaw: room,
                event: LiveShotEvent(
                    playerUid: myUid,
                    playerName: config.playerName,
                    shotSpotX: source.x,
                    shotSpotY: source.y,
                    aimError: skill.aimError,
                    powerError: skill.powerError,
                    arcError: skill.arcError,
                    rawPeakGyro: skill.rawPeakGyro,
                    rawReleasePitchDeg: skill.rawReleasePitchDeg,
                    pullBack: pullBackAtRelease.coerceAtLeast(TripleShotGameFragment.MIN_SHOT_PULLBACK),
                    hotHand: false,
                    releasedAt: ASystem.currentTimeMillis(),
                    made: made,
                    samples: shotResult.replaySamples
                )
            )

            // The answer review opens over the basket: it waits until the net has finished moving.
            afterNetSettles(made: made) { [weak self] in
                guard let self else { return }
                restoreUiLayering()
                shotInProgress = false
                feedbackShowing = true
                courtView.setShotGuidesVisible(visible: false)
                showQuestionUi()
                showHorseAnswerReview(
                    question: q,
                    actor: HorseGameEngine.Player.HUMAN,
                    answerCorrect: answerCorrect
                )

                let correctAnswer =
                    q.answers.first { $0.qualityPercent >= 100 }?.text ?? ""

                feedbackText.visibility = AView.VISIBLE
                feedbackText.maxLines = Int(Int32.max) // the whole correct answer and explanation
                var feedback = ""
                if answerCorrect {
                    feedback += getString(R.string.minik_swish_horse_feedback_you_correct)
                } else {
                    feedback +=
                        getString(
                            R.string.minik_swish_horse_feedback_you_wrong,
                            correctAnswer.kotlinIsBlank
                                ? getString(R.string.minik_swish_horse_answer_unknown)
                                : correctAnswer
                        )
                }
                feedback += "\n"
                feedback +=
                    made
                        ? getString(R.string.minik_swish_horse_feedback_you_made)
                        : getString(R.string.minik_swish_horse_feedback_you_missed)
                feedback += "\n\n"
                feedback += tapToContinueHint()
                feedbackText.text = feedback

                firebase.resolveLiveHorseAttempt(
                    roomCodeRaw: room,
                    answerCorrect: answerCorrect,
                    made: made
                ) { [weak self] result in
                    guard let self else { return }
                    if !isAdded { return }

                    if case .failure = result {
                        AToast.makeText(
                            requireContext(),
                            liveHorseText(
                                hebrew: "לא ניתן היה לסנכרן את התור. בדקו את החיבור.",
                                english: "Could not sync the turn. Check your connection."
                            ),
                            AToast.LENGTH_SHORT
                        ).show()
                    }

                    waitForTapToContinue { [weak self] in
                        guard let self else { return }
                        if let latest = liveHorseState { handleLiveHorseState(state: latest) }
                    }
                }
            }
        }
    }

    func showLiveHorseFinished(state: LiveHorseState) {
        if liveHorseFinishedShown { return }
        liveHorseFinishedShown = true
        ended = true
        GameEndAds.gameFinished()
        shotInProgress = false
        feedbackShowing = false
        sensor.cancelShot()
        handler.removeCallbacks(clockRunnable)
        retireBottomBar()

        let myUid = firebase.currentUid() ?? ""
        let winnerName = PlayerNameText.isolate(name:
            latestLivePlayers
                .first { $0.uid == state.winnerUid }
                .map { $0.name.kotlinIsBlank ? "Player" : $0.name }
                ?? "Player")

        resultOverlay.visibility = AView.GONE
        resultScoreText.text =
            if state.winnerUid == myUid {
                liveHorseText(hebrew: "ניצחתם! \u{1F3C6}", english: "You won! \u{1F3C6}")
            } else {
                liveHorseText(hebrew: "ניצחון של \(winnerName)", english: "\(winnerName) won")
            }

        let ordered: [(name: String, penalties: Int)] =
            state.playerOrder.compactMap { (uid: String) -> (name: String, penalties: Int)? in
                guard let player = latestLivePlayers.first(where: { $0.uid == uid }) else { return nil }
                let penalties = state.penalties[uid] ?? 0
                return (name: PlayerNameText.isolate(name: player.name.kotlinIsBlank ? "Player" : player.name), penalties: penalties)
            }

        resultStatsText.text =
            ordered.map { entry in
                "\(entry.name) \u{2014} \(horsePenaltyDisplay(count: entry.penalties))"
            }.joined(separator: "\n")

        resultRankText.text =
            liveHorseText(
                hebrew: "כל המודחים נשארים בצד המגרש עד סוף המשחק.",
                english: "Eliminated players remain courtside as spectators."
            )

        questionCard.visibility = AView.GONE
        answerStrip.visibility = AView.GONE
        feedbackText.visibility = AView.GONE
        courtView.startLiveHorseCelebration(humanWon: state.winnerUid == myUid)
        // Every game ends with its result sound and clapping (owner, 2026-11-30); live HORSE had none.
        if let a = activity { BasketballSoundscape.result(activity: a, won: state.winnerUid == myUid, challenge: true) }
        restoreUiLayering()
        topHud.bringToFront()

        handler.postDelayed({ [weak self] in
            guard let self else { return }
            if !isAdded { return }
            restoreUiLayering()
            resultOverlay.visibility = AView.VISIBLE
            resultOverlay.bringToFront()
        }, TripleShotGameFragment.HORSE_END_CELEBRATION_MS)

        if let room = config.roomId {
            firebase.armFinishedRoomCleanupIfLast(roomCodeRaw: room)
        }
    }

    /** Earned H-O-R-S-E letters in English, the five dots of "חיובים" in Hebrew ([HorseMarks]). */
    func horsePenaltyDisplay(count: Int) -> String {
        return HorseMarks.result(count, isHebrewUi())
    }

    func liveHorseText(hebrew: String, english: String) -> String {
        let language = TripleShotGameFragment.game1ConfigurationLanguage(resources)
        return language == "he" || language == "iw" ? hebrew : english
    }

    // MARK: - Local HORSE (L1551-1948)

    func startHorseMatch() {
        horseEngine = HorseGameEngine(firstSetter: HorseGameEngine.Player.HUMAN)
        horseQuestion = nil
        horseQuestionCounter = 0
        horsePendingCategory = nil
        horseSelectedCategory = horseAvailableCategories().first
        horseTopicPromptShown = false
        horseWaitingForSpot = false
        horseMoveTouchActive = false
        horseTurnMessage = getString(R.string.minik_swish_horse_human_setting)
        horseRecentQuestionIds.removeAll()
        courtView.clearHorseModeVisuals()

        answerStrip.removeAllViews()
        answerViews.removeAll()
        feedbackText.visibility = AView.GONE
        questionCard.visibility = AView.VISIBLE
        courtView.setHorseAnswerMode()
        sensor.prepareForAnswer()

        // Start with the human setter so the first test immediately exposes the complete
        // topic -> location -> question -> physical shot flow.
        handler.postDelayed({ [weak self] in
            guard let self else { return }
            if isAdded && !ended {
                advanceHorseTurn()
            }
        }, 220)
    }

    func advanceHorseTurn() {
        if !isAdded || ended { return }

        guard let engine = horseEngine else { return }
        let state = engine.snapshot()

        if state.isGameOver {
            endHorseGame(winner: state.winner)
            return
        }

        selectedAnswerIndex = -1
        horseQuestion = nil
        horseWaitingForSpot = false
        horseMoveTouchActive = false
        feedbackShowing = false
        shotInProgress = false
        feedbackText.visibility = AView.GONE
        courtView.setFineAim(normalized: 0)
        courtView.setPullBack(normalized: 0)
        courtView.setShotGuidesVisible(visible: false)
        sensor.prepareForAnswer()

        if state.needsNewChallenge {
            if state.currentPlayer == HorseGameEngine.Player.HUMAN {
                horseTurnMessage = getString(R.string.minik_swish_horse_human_setting)
                updateHud()
                promptHumanHorseTopic()
            } else {
                horseTurnMessage = getString(
                    currentBotGenderedString(
                        maleRes: R.string.minik_swish_horse_bot_setting_male,
                        femaleRes: R.string.minik_swish_horse_bot_setting_female,
                        neutralRes: R.string.minik_swish_horse_bot_setting_neutral
                    ),
                    currentBotDisplayName()
                )
                updateHud()
                configureBotHorseChallenge()
            }
            return
        }

        guard let challenge = state.challenge else { return }

        if state.currentPlayer == HorseGameEngine.Player.HUMAN {
            horseTurnMessage =
                if challenge.established {
                    getString(R.string.minik_swish_horse_your_turn)
                } else {
                    getString(R.string.minik_swish_horse_human_setting)
                }
            updateHud()

            // Whoever is not shooting steps away so the two prototype characters do not
            // occupy the same physical challenge location.
            // Move one character at a time. Their dribble animation belongs to their own
            // walk, so the two characters no longer bounce the ball in sync.
            courtView.moveBotToHorseWaitingSpot(
                avoidSpotId: challenge.spotId,
                seed: horseVisualSeed(salt: 11),
                animate: true
            ) { [weak self] in
                guard let self else { return }
                if !isAdded || ended { return }

                courtView.moveHumanToHorseSpot(
                    spotId: challenge.spotId,
                    animate: true
                ) { [weak self] in
                    guard let self else { return }
                    if isAdded && !ended {
                        showHorseQuestionForHuman(category: challenge.category)
                    }
                }
            }
        } else {
            horseTurnMessage =
                if challenge.established {
                    getString(
                        currentBotGenderedString(
                            maleRes: R.string.minik_swish_horse_bot_turn_male,
                            femaleRes: R.string.minik_swish_horse_bot_turn_female,
                            neutralRes: R.string.minik_swish_horse_bot_turn_neutral
                        ),
                        currentBotDisplayName()
                    )
                } else {
                    getString(
                    currentBotGenderedString(
                        maleRes: R.string.minik_swish_horse_bot_setting_male,
                        femaleRes: R.string.minik_swish_horse_bot_setting_female,
                        neutralRes: R.string.minik_swish_horse_bot_setting_neutral
                    ),
                    currentBotDisplayName()
                )
                }
            updateHud()

            courtView.moveHumanToHorseWaitingSpot(
                avoidSpotId: challenge.spotId,
                seed: horseVisualSeed(salt: 23),
                animate: true
            ) { [weak self] in
                guard let self else { return }
                if !isAdded || ended { return }

                courtView.moveBotToHorseSpot(
                    spotId: challenge.spotId,
                    animate: true
                ) { [weak self] in
                    guard let self else { return }
                    if isAdded && !ended {
                        runBotHorseAttempt(category: challenge.category)
                    }
                }
            }
        }
    }

    func horseAvailableCategories() -> [QuestionCategory] {
        (config.selectedCategories.isEmpty
            ? QuestionTopicCatalog.pickerSubjects
            : config.selectedCategories.elements)
            .kSortedBy { $0.ordinal }
    }

    func promptHumanHorseTopic() {
        if !isAdded || ended { return }
        let categories = horseAvailableCategories()
        guard let current = horseSelectedCategory.flatMap({ categories.contains($0) ? $0 : nil }) ?? categories.first else { return }
        horseSelectedCategory = current
        beginHumanHorseSpotSelection(category: current)
    }

    func beginHumanHorseSpotSelection(category: QuestionCategory) {
        if !isAdded || ended { return }

        horseSelectedCategory = category
        horsePendingCategory = category
        horseWaitingForSpot = true
        horseMoveTouchActive = false
        selectedAnswerIndex = -1

        categoryText.text = ""
        let instructions = getString(R.string.minik_swish_horse_free_move_instructions) + "\n" + (["he", "iw"].contains(resources.configuration.locales[0].language) ? "אחרי בחירת התשובה: לחצו ומשכו כדי לכוון, ואז שחררו לזריקה." : "After choosing an answer: hold and pull to aim, then release to shoot.")
        WholeText.show(questionText, instructions, questionTextSizeFor(length: instructions.length))
        questionText.background = questionReadableBackground()

        answerStrip.removeAllViews()
        answerViews.removeAll()
        addHorseSetupControls(currentCategory: category)

        feedbackText.visibility = AView.GONE
        showQuestionUi()

        courtView.setHorseFreeMoveEnabled(enabled: true)
        courtView.moveBotToOpenWaitingSpot(
            seed: horseVisualSeed(salt: 17),
            animate: false
        )
        sensor.prepareForMovement()
    }

    func addHorseSetupControls(currentCategory: QuestionCategory) {
        let categories = horseAvailableCategories()
        if categories.isEmpty { return }

        let language =
            TripleShotGameFragment.game1ConfigurationLanguage(resources)
        let labels = categories.map { $0.labelFor(language) }
        let spinnerLabels = labels.map { "\($0)   \u{25BE}" }

        let spinner = ASpinner(ASpinner.MODE_DROPDOWN)
        let spinnerParams =
            ALinearLayout.LayoutParams(
                ALinearLayout.LayoutParams.MATCH_PARENT,
                dp(v: 52)
            )
        spinnerParams.topMargin = dp(v: 8)
        spinnerParams.bottomMargin = dp(v: 6)
        spinner.layoutParams = spinnerParams
        spinner.minimumHeight = dp(v: 52)
        spinner.textDirection = AView.TEXT_DIRECTION_LOCALE
        let spinnerFace = AGradientDrawable()
        spinnerFace.setColor(FamilyMenu.LEARN); spinnerFace.cornerRadius = dp(v: 14).toFloat()
        spinner.background = spinnerFace
        spinner.setPadding(dp(v: 8), 0, dp(v: 8), 0)
        let popup = AGradientDrawable()
        popup.setColor(AColor.WHITE); popup.cornerRadius = dp(v: 18).toFloat(); popup.setStroke(dp(v: 1), argbInt(0xffb8cde3))
        spinner.setPopupBackgroundDrawable(popup)

        let adapter = HorseTopicAdapter(
            requireContext(),
            android.R.layout.simple_spinner_item,
            spinnerLabels,
            language: language,
            dp: { [unowned self] in self.dp(v: $0) }
        )
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
        spinner.adapter = adapter

        let selectedIndex =
            categories.firstIndex(of: currentCategory) ?? 0
        spinner.setSelection(selectedIndex, false)
        spinner.onItemSelectedListener = ASimpleOnItemSelectedListener(
            onItemSelected: { [weak self] _, _, position, _ in
                guard let self else { return }
                guard let selected = categories.getOrNull(position) else { return }
                horseSelectedCategory = selected
                horsePendingCategory = selected
            },
            onNothingSelected: { _ in }
        )

        let readyButton = TripleShotButton()
        let readyParams =
            ALinearLayout.LayoutParams(
                ALinearLayout.LayoutParams.MATCH_PARENT,
                dp(v: 52)
            )
        readyParams.topMargin = dp(v: 8)
        readyButton.layoutParams = readyParams
        readyButton.minHeight = 0
        readyButton.minWidth = 0
        readyButton.setInsetTop(0)
        readyButton.setInsetBottom(0)
        readyButton.setAllCaps(false)
        readyButton.text = getString(R.string.minik_swish_horse_ready_to_aim)
        readyButton.textSize = 17
        readyButton.setTextColor(AColor.WHITE)
        readyButton.setBackgroundTintList(
            AColorStateList.valueOf(AColor.rgb(20, 129, 111))
        )
        readyButton.setOnClickListener { [weak self] _ in
            guard let self else { return }
            if isLiveHorseMode() { confirmLiveHorseFreeSpot() }
            else { confirmHumanHorseFreeSpot() }
        }

        answerStrip.addView(spinner)
        answerStrip.addView(readyButton)
        addChallengeExitLink()
    }

    func confirmHumanHorseFreeSpot() {
        if !horseWaitingForSpot || ended { return }

        guard let category = horsePendingCategory ?? horseSelectedCategory else { return }
        guard let engine = horseEngine else { return }
        guard let spotId = courtView.lockCurrentHorseFreeSpot() else { return }

        horseWaitingForSpot = false
        horseMoveTouchActive = false
        horsePendingCategory = nil
        sensor.prepareForAnswer()

        do {
            try engine.configureChallenge(
                player: HorseGameEngine.Player.HUMAN,
                category: category,
                spotId: spotId
            )
        } catch {
            return
        }

        advanceHorseTurn()
    }

    func configureBotHorseChallenge() {
        guard let engine = horseEngine else { return }
        let categories = horseAvailableCategories()

        if categories.isEmpty { return }

        let random = KotlinRandom(seed: horseVisualSeed(salt: 31))
        let category = categories[random.nextInt(categories.count)]
        let spotId = courtView.randomHorseSpotIdForBot(seed: horseVisualSeed(salt: 37))

        // Kotlin calls this without a catch: a rule violation crashes, as it does here.
        try! engine.configureChallenge(
            player: HorseGameEngine.Player.BOT,
            category: category,
            spotId: spotId
        )

        categoryText.text = getString(
                    currentBotGenderedString(
                        maleRes: R.string.minik_swish_horse_bot_setting_male,
                        femaleRes: R.string.minik_swish_horse_bot_setting_female,
                        neutralRes: R.string.minik_swish_horse_bot_setting_neutral
                    ),
                    currentBotDisplayName()
                )
        WholeText.show(
            questionText,
            getString(
                currentBotGenderedString(
                    maleRes: R.string.minik_swish_horse_bot_chose_male,
                    femaleRes: R.string.minik_swish_horse_bot_chose_female,
                    neutralRes: R.string.minik_swish_horse_bot_chose_neutral
                ),
                currentBotDisplayName(),
                category.labelFor(
                    TripleShotGameFragment.game1ConfigurationLanguage(resources)
                )
            ),
            14.5
        )
        questionText.background = questionReadableBackground()
        answerStrip.removeAllViews()
        answerViews.removeAll()
        showQuestionUi()

        handler.postDelayed({ [weak self] in
            guard let self else { return }
            if isAdded && !ended {
                advanceHorseTurn()
            }
        }, 520)
    }

    // MARK: - Part 1 helpers (iOS)

    /// `(ConfigurationCompat.getLocales(resources.configuration)[0] ?: Locale.getDefault()).language.orEmpty()`, the
    /// expression the Kotlin repeats at every language check; each call site keeps its own rule (he/iw, en, ...).
    static func game1ConfigurationLanguage(_ resources: AContextResources) -> String {
        (AConfigurationCompat.getLocales(resources.configuration).get(0) ?? ALocale.getDefault()).language
    }

    /// Kotlin `view.findViewById(R.id.x)` assigned to a non-null (lateinit) property: a missing view or a view of
    /// another class crashes at the assignment, as the Kotlin null check / cast does.
    static func game1RequireView<T: AView>(_ root: AView, _ id: String, _ type: T.Type) -> T {
        let found: T? = root.findViewById(id)
        return found!
    }
}

// MARK: - res/layout/fragment_triple_shot_game.xml

/// The view tree of `res/layout/fragment_triple_shot_game.xml`, built in code with the XML's ids, attributes and
/// layout params (DESIGN 2.8), in XML order. Dimensions are read like the Android inflater reads them: sizes,
/// margins, paddings, text sizes, corner radii of buttons and stroke widths as pixel sizes (`getDimensionPixelSize`,
/// rounded), elevations and card corner radii as exact dimensions (`getDimension`). Styles are the AndroidKit widget
/// styles (`Widget.MaterialComponents.Button.OutlinedButton` -> `.OUTLINED`, `...TextButton` -> `.TEXT`). The
/// app-wide restylers (FamilySkyUi / FamilyFormStyle / TripleShotControls) run on this tree from the activity's decor
/// view, as on Android.
///
/// One iOS-only element is added (DESIGN 12.3): the exit control `TripleShotGameFragment.IOS_EXIT_BUTTON_ID` at the
/// top-end of the HUD row; the HUD's end edge is constrained to it instead of to the parent.
enum TripleShotGameLayout {

    /// `getDimensionPixelSize` of an XML `Ndp`.
    static func px(_ dp: Float) -> Int {
        ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_DIP, dp)
    }

    /// `getDimension` of an XML `Ndp`.
    static func dimen(_ dp: Float) -> Float {
        ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_DIP, dp)
    }

    /// `android:textStyle="bold"` (TextView.setTypefaceFromAttrs: the family's normal face, then setTypeface(tf, BOLD)).
    static func bold(_ textView: ATextView) {
        textView.setTypeface(textView.typeface, ATypeface.BOLD)
    }

    static func build() -> AView {
        let MATCH = AViewGroup.LayoutParams.MATCH_PARENT
        let WRAP = AViewGroup.LayoutParams.WRAP_CONTENT
        let PARENT = AConstraintLayout.LayoutParams.PARENT_ID

        // <androidx.constraintlayout.widget.ConstraintLayout match_parent x match_parent layoutDirection="locale"
        //  background="#101820">
        let root = AConstraintLayout()
        root.layoutParams = AViewGroup.LayoutParams(MATCH, MATCH)
        root.layoutDirection = AView.LAYOUT_DIRECTION_LOCALE
        root.setBackgroundColor(AColor.parseColor("#101820"))

        // <ImageView @+id/gameBackground 0dp x 0dp scaleType="matrix" src="@drawable/triple_shot_court_background"
        //  constrained to the four parent edges>
        let gameBackground = AImageView()
        gameBackground.viewId = R.id.gameBackground
        gameBackground.scaleType = AImageView.ScaleType.MATRIX
        gameBackground.setImageResource(R.drawable.triple_shot_court_background)
        let gameBackgroundParams = AConstraintLayout.LayoutParams(0, 0)
        gameBackgroundParams.bottomToBottom = PARENT
        gameBackgroundParams.endToEnd = PARENT
        gameBackgroundParams.startToStart = PARENT
        gameBackgroundParams.topToTop = PARENT
        root.addView(gameBackground, gameBackgroundParams)

        // <com.appsbybros.minik.swish.view.TripleShotCourtView @+id/courtView 0dp x 0dp, four parent edges>
        let courtView = TripleShotCourtView()
        courtView.viewId = R.id.courtView
        let courtParams = AConstraintLayout.LayoutParams(0, 0)
        courtParams.bottomToBottom = PARENT
        courtParams.endToEnd = PARENT
        courtParams.startToStart = PARENT
        courtParams.topToTop = PARENT
        root.addView(courtView, courtParams)

        // V18: one thin HUD row for the whole match. Keeping each value in a separate
        // TextView prevents RTL/BiDi from scrambling Hebrew, numbers and emoji.
        // The row is 38dp, and only grows when a cell needs a second line: a long name is shown whole.
        // <LinearLayout @+id/topHud 0dp x wrap minHeight 38dp marginStart 6 marginTop 5 marginEnd 6 background
        //  triple_shot_panel elevation 5dp gravity center_vertical horizontal paddingStart/End 5dp, start/end/top to
        //  parent>
        let topHud = ALinearLayout()
        topHud.viewId = R.id.topHud
        topHud.minimumHeight = px(38)
        topHud.setBackgroundResource(R.drawable.triple_shot_panel)
        topHud.elevation = dimen(5)
        topHud.gravity = AGravity.CENTER_VERTICAL
        topHud.orientation = ALinearLayout.HORIZONTAL
        topHud.setPaddingRelative(px(5), 0, px(5), 0)
        let topHudParams = AConstraintLayout.LayoutParams(0, WRAP)
        topHudParams.marginStart = px(6)
        topHudParams.topMargin = px(5)
        // iOS-only (DESIGN 12.3): the end edge stops at the exit control (XML: endToEnd parent, marginEnd 6dp).
        topHudParams.marginEnd = px(3)
        topHudParams.endToStart = TripleShotGameFragment.IOS_EXIT_BUTTON_ID
        topHudParams.startToStart = PARENT
        topHudParams.topToTop = PARENT

        func hudCell(_ id: String, _ weight: Float, _ color: String, _ sp: Float) -> ATextView {
            let cell = ATextView()
            cell.viewId = id
            cell.gravity = AGravity.CENTER
            cell.maxLines = 1
            cell.setTextColor(AColor.parseColor(color))
            cell.textDirection = AView.TEXT_DIRECTION_LOCALE
            cell.applyXmlTextSize(sp)
            bold(cell)
            cell.layoutParams = ALinearLayout.LayoutParams(0, MATCH, weight)
            return cell
        }
        // <TextView @+id/timeText 0dp x match weight 0.82 center maxLines 1 #142129 locale 12.5sp bold>
        topHud.addView(hudCell(R.id.timeText, 0.82, "#142129", 12.5))
        // <TextView @+id/scoreText weight 0.95 ... #142129 12.5sp bold>
        topHud.addView(hudCell(R.id.scoreText, 0.95, "#142129", 12.5))
        // <TextView @+id/botScoreText weight 1.0 #6B3EB4 12.5sp bold gone> (Android 2ba5512: no maxLines, singleLine or
        // ellipsize: the whole bot name wraps to a second line, so the cell keeps TextView's default maxLines)
        let botScoreText = hudCell(R.id.botScoreText, 1.0, "#6B3EB4", 12.5)
        botScoreText.maxLines = Int(Int32.max)
        botScoreText.visibility = AView.GONE
        topHud.addView(botScoreText)
        // <TextView @+id/ballsText weight 1.0 #142129 12.5sp bold gone>
        let ballsText = hudCell(R.id.ballsText, 1.0, "#142129", 12.5)
        ballsText.visibility = AView.GONE
        topHud.addView(ballsText)
        // <TextView @+id/streakText weight 1.25 #6B3EB4 12.5sp bold>
        topHud.addView(hudCell(R.id.streakText, 1.25, "#6B3EB4", 12.5))
        root.addView(topHud, topHudParams)

        // Question / answers / score live over the LEFT forest (obsolete XML comment: the runtime
        // configureCenteredQuestionLayout() centres the card at 90 %).
        // The card is as tall as the whole question, its answers and the feedback. Only when that is taller than
        // the screen above How to shoot and Exit game (gameBottomBar) does the part under the subject line scroll
        // (questionScroll).
        // <LinearLayout @+id/questionCard 0dp x wrap marginLeft 7 marginTop 3 marginBottom 8 gravity
        //  center_horizontal vertical paddingStart/End 3dp elevation 6dp constrainedHeight bottom to top of
        //  gameBottomBar goneMarginBottom 80dp horizontal_bias 0 left/right to parent, top to bottom of topHud,
        //  vertical_bias 0, width_percent 0.58> (Android aada212: it ends above the bottom row, 80dp from the bottom
        //  while that row is gone)
        let questionCard = ALinearLayout()
        questionCard.viewId = R.id.questionCard
        questionCard.gravity = AGravity.CENTER_HORIZONTAL
        questionCard.orientation = ALinearLayout.VERTICAL
        questionCard.setPaddingRelative(px(3), 0, px(3), 0)
        questionCard.elevation = dimen(6)
        let questionCardParams = AConstraintLayout.LayoutParams(0, WRAP)
        questionCardParams.leftMargin = px(7)
        questionCardParams.topMargin = px(3)
        questionCardParams.bottomMargin = px(8)
        questionCardParams.constrainedHeight = true
        questionCardParams.bottomToTop = R.id.gameBottomBar
        questionCardParams.goneBottomMargin = px(80)
        questionCardParams.horizontalBias = 0
        questionCardParams.leftToLeft = PARENT
        questionCardParams.rightToRight = PARENT
        questionCardParams.topToBottom = R.id.topHud
        questionCardParams.verticalBias = 0
        questionCardParams.matchConstraintPercentWidth = 0.58
        questionCardParams.matchConstraintDefaultWidth = AConstraintLayout.LayoutParams.MATCH_CONSTRAINT_PERCENT

        // Owner 2026-12-04 (bb9): the topic title as big as the old "?" or bigger.
        // Owner 2026-12-09 (1.1): blue, and centred up and down between the score bar and the question (the card has
        // no top margin, so this band is the whole space between them; centreTopicInk centres the letters in it).
        // "How to shoot" moved to the bottom, beside "Exit game" (gameBottomBar).
        //   <OutlinedTextView @+id/categoryText match x wrap minHeight 38dp gravity center includeFontPadding false
        //    paddingTop/Bottom 4dp paddingStart/End 8dp @color/triple_shot_blue locale 17sp bold>
        let categoryText = OutlinedTextView()
        categoryText.viewId = R.id.categoryText
        // android:minHeight on a TextView: both View's minimum and TextView's minimum.
        categoryText.minimumHeight = px(38)
        categoryText.minHeight = px(38)
        categoryText.gravity = AGravity.CENTER
        categoryText.includeFontPadding = false
        categoryText.setPaddingRelative(px(8), px(4), px(8), px(4))
        categoryText.setTextColor(R.color.triple_shot_blue)
        categoryText.textDirection = AView.TEXT_DIRECTION_LOCALE
        categoryText.applyXmlTextSize(17)
        bold(categoryText)
        categoryText.layoutParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        questionCard.addView(categoryText)

        //   <ScrollView @+id/questionScroll match x wrap fillViewport false overScrollMode never scrollbars vertical>
        let questionScroll = AScrollView()
        questionScroll.viewId = R.id.questionScroll
        questionScroll.isFillViewport = false
        questionScroll.overScrollMode = AView.OVER_SCROLL_NEVER
        questionScroll.isVerticalScrollBarEnabled = true
        questionScroll.layoutParams = ALinearLayout.LayoutParams(MATCH, WRAP)

        //   <LinearLayout match x wrap gravity center_horizontal vertical>
        let questionColumn = ALinearLayout()
        questionColumn.gravity = AGravity.CENTER_HORIZONTAL
        questionColumn.orientation = ALinearLayout.VERTICAL
        questionColumn.layoutParams = AFrameLayout.LayoutParams(MATCH, WRAP)

        //   The whole question, on as many lines as it needs (WholeText); never "..." or a clipped line.
        //   <OutlinedTextView @+id/questionText match x wrap gravity center includeFontPadding false
        //    lineSpacingExtra 1dp paddingHorizontal 7dp paddingVertical 5dp #142129 locale 15.5sp bold>
        let questionText = OutlinedTextView()
        questionText.viewId = R.id.questionText
        questionText.gravity = AGravity.CENTER
        questionText.includeFontPadding = false
        questionText.setLineSpacing(Float(px(1)), 1)
        questionText.setPadding(px(7), px(5), px(7), px(5))
        questionText.setTextColor(AColor.parseColor("#142129"))
        questionText.textDirection = AView.TEXT_DIRECTION_LOCALE
        questionText.applyXmlTextSize(15.5)
        bold(questionText)
        questionText.layoutParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        questionColumn.addView(questionText)

        //   <TextView @+id/horseMoveHelpDismissText wrap x 32dp layout_gravity center_horizontal gravity center
        //    minWidth 64dp paddingHorizontal 8dp text minik_swish_horse_move_help_dismiss #1769AA locale 12.5sp bold
        //    gone> (never referenced in code)
        let horseMoveHelpDismissText = ATextView()
        horseMoveHelpDismissText.viewId = R.id.horseMoveHelpDismissText
        horseMoveHelpDismissText.gravity = AGravity.CENTER
        horseMoveHelpDismissText.minWidth = px(64)
        horseMoveHelpDismissText.minimumWidth = px(64)
        horseMoveHelpDismissText.setPadding(px(8), 0, px(8), 0)
        horseMoveHelpDismissText.setText(res: R.string.minik_swish_horse_move_help_dismiss)
        horseMoveHelpDismissText.setTextColor(AColor.parseColor("#1769AA"))
        horseMoveHelpDismissText.textDirection = AView.TEXT_DIRECTION_LOCALE
        horseMoveHelpDismissText.applyXmlTextSize(12.5)
        bold(horseMoveHelpDismissText)
        horseMoveHelpDismissText.visibility = AView.GONE
        let horseMoveHelpParams = ALinearLayout.LayoutParams(WRAP, px(32))
        horseMoveHelpParams.gravity = AGravity.CENTER_HORIZONTAL
        horseMoveHelpDismissText.layoutParams = horseMoveHelpParams
        questionColumn.addView(horseMoveHelpDismissText)

        //   Answers are created dynamically as thin transparent outlined capsules.
        //   <LinearLayout @+id/answerStrip match x wrap marginTop 3dp gravity center vertical>
        let answerStrip = ALinearLayout()
        answerStrip.viewId = R.id.answerStrip
        answerStrip.gravity = AGravity.CENTER
        answerStrip.orientation = ALinearLayout.VERTICAL
        let answerStripParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        answerStripParams.topMargin = px(3)
        answerStrip.layoutParams = answerStripParams
        questionColumn.addView(answerStrip)

        //   <OutlinedTextView @+id/feedbackText match x wrap marginTop 4dp background triple_shot_feedback_panel
        //    gravity center includeFontPadding false lineSpacingExtra 1dp paddingHorizontal 8dp paddingVertical 6dp
        //    #142129 locale 16sp bold gone> (Android 2ba5512: no maxLines)
        let feedbackText = OutlinedTextView()
        feedbackText.viewId = R.id.feedbackText
        feedbackText.setBackgroundResource(R.drawable.triple_shot_feedback_panel)
        feedbackText.gravity = AGravity.CENTER
        feedbackText.includeFontPadding = false
        feedbackText.setLineSpacing(Float(px(1)), 1)
        feedbackText.setPadding(px(8), px(6), px(8), px(6))
        feedbackText.setTextColor(AColor.parseColor("#142129"))
        feedbackText.textDirection = AView.TEXT_DIRECTION_LOCALE
        feedbackText.applyXmlTextSize(16)
        bold(feedbackText)
        feedbackText.visibility = AView.GONE
        let feedbackParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        feedbackParams.topMargin = px(4)
        feedbackText.layoutParams = feedbackParams
        questionColumn.addView(feedbackText)
        questionScroll.addView(questionColumn)
        questionCard.addView(questionScroll)
        root.addView(questionCard, questionCardParams)

        // "How to shoot" and "Exit game" side by side at the bottom (owner 2026-12-09, item 1.2: the help button was
        // too tall in the question card; "preferred placement: at the bottom of the screen beside Exit game"). One
        // shared bar for every shooting game: both buttons are 52dp tall and painted alike (styleBottomButton). Exit
        // game shows where the game always had it (Shooting Challenge, HORSE) and, in the other games, while a result
        // waits for a tap; How to shoot alone is centred. Above the live players' strip when that shows. GameBottomBar
        // narrows the buttons' side padding, then their letters, on a screen too narrow for both.
        // <GameBottomBar @+id/gameBottomBar wrap x wrap marginStart/End 12dp marginBottom 8dp gravity center
        //  horizontal constrainedWidth bottom to top of opponentsScroll, end/start to parent, goneMarginBottom 20dp>
        let gameBottomBar = GameBottomBar()
        gameBottomBar.viewId = R.id.gameBottomBar
        gameBottomBar.gravity = AGravity.CENTER
        gameBottomBar.orientation = ALinearLayout.HORIZONTAL
        let gameBottomBarParams = AConstraintLayout.LayoutParams(WRAP, WRAP)
        gameBottomBarParams.marginStart = px(12)
        gameBottomBarParams.marginEnd = px(12)
        gameBottomBarParams.bottomMargin = px(8)
        gameBottomBarParams.constrainedWidth = true
        gameBottomBarParams.bottomToTop = R.id.opponentsScroll
        gameBottomBarParams.endToEnd = PARENT
        gameBottomBarParams.startToStart = PARENT
        gameBottomBarParams.goneBottomMargin = px(20)

        //   <TripleShotButton @+id/tutorialHelpButton wrap x 52dp contentDescription/text
        //    @string/minik_swish_controls_help_button icon @drawable/triple_help iconGravity textStart iconPadding 6dp
        //    iconSize 22dp>
        let help = TripleShotButton()
        help.viewId = R.id.tutorialHelpButton
        help.contentDescription = getString(R.string.minik_swish_controls_help_button)
        help.setText(res: R.string.minik_swish_controls_help_button)
        help.setIconResource(R.drawable.triple_help)
        help.setIconGravity(AButton.ICON_GRAVITY_TEXT_START)
        help.setIconPadding(px(6))
        help.setIconSize(px(22))
        help.layoutParams = ALinearLayout.LayoutParams(WRAP, px(52))
        gameBottomBar.addView(help)

        //   <TripleShotButton @+id/gameExitButton wrap x 52dp marginStart 12dp
        //    text @string/minik_swish_one_on_one_exit_game gone>
        let gameExitButton = TripleShotButton()
        gameExitButton.viewId = R.id.gameExitButton
        gameExitButton.setText(res: R.string.minik_swish_one_on_one_exit_game)
        gameExitButton.visibility = AView.GONE
        let gameExitParams = ALinearLayout.LayoutParams(WRAP, px(52))
        gameExitParams.marginStart = px(12)
        gameExitButton.layoutParams = gameExitParams
        gameBottomBar.addView(gameExitButton)
        root.addView(gameBottomBar, gameBottomBarParams)

        // Small per-shot animation selector. Hidden until an answer is locked. (Never referenced in code.)
        // <TripleShotButton @+id/shotStyleButton style OutlinedButton wrap x 34dp marginTop 4dp marginEnd 7dp
        //  insetTop/Bottom 0 minWidth/minHeight 0 paddingStart/End 8dp text minik_swish_shot_style_pro
        //  contentDescription minik_swish_shot_style_change allCaps false #142129 10.5sp bold gone backgroundTint
        //  #E6FFFDF5 cornerRadius 11dp end to parent, top to bottom of topHud, strokeColor #A0087E70 strokeWidth 1dp>
        let shotStyleButton = TripleShotButton(style: .OUTLINED)
        shotStyleButton.viewId = R.id.shotStyleButton
        shotStyleButton.setText(res: R.string.minik_swish_shot_style_pro)
        shotStyleButton.contentDescription = getString(R.string.minik_swish_shot_style_change)
        shotStyleButton.setAllCaps(false)
        shotStyleButton.setTextColor(AColor.parseColor("#142129"))
        shotStyleButton.applyXmlTextSize(10.5)
        bold(shotStyleButton)
        shotStyleButton.minWidth = 0
        shotStyleButton.minimumWidth = 0
        shotStyleButton.minHeight = 0
        shotStyleButton.minimumHeight = 0
        shotStyleButton.visibility = AView.GONE
        shotStyleButton.setInsetTop(0)
        shotStyleButton.setInsetBottom(0)
        shotStyleButton.setCornerRadius(px(11))
        shotStyleButton.setStrokeColor(AColorStateList.valueOf(AColor.parseColor("#A0087E70")))
        shotStyleButton.setStrokeWidth(px(1))
        shotStyleButton.setBackgroundTintList(AColorStateList.valueOf(AColor.parseColor("#E6FFFDF5")))
        // android:paddingStart / paddingEnd only: the style's top / bottom padding stays (insets are 0 here).
        shotStyleButton.applyXmlPaddingRelative(px(8), shotStyleButton.paddingTop, px(8), shotStyleButton.paddingBottom)
        let shotStyleParams = AConstraintLayout.LayoutParams(WRAP, px(34))
        shotStyleParams.topMargin = px(4)
        shotStyleParams.marginEnd = px(7)
        shotStyleParams.endToEnd = PARENT
        shotStyleParams.topToBottom = R.id.topHud
        root.addView(shotStyleButton, shotStyleParams)

        // <HorizontalScrollView @+id/opponentsScroll 0dp x wrap marginStart/End/Bottom 8dp fillViewport
        //  scrollbars none gone, bottom/end/start to parent>
        let opponentsScroll = AHorizontalScrollView()
        opponentsScroll.viewId = R.id.opponentsScroll
        opponentsScroll.isFillViewport = true
        opponentsScroll.isHorizontalScrollBarEnabled = false
        opponentsScroll.isVerticalScrollBarEnabled = false
        opponentsScroll.visibility = AView.GONE
        let opponentsScrollParams = AConstraintLayout.LayoutParams(0, WRAP)
        opponentsScrollParams.marginStart = px(8)
        opponentsScrollParams.marginEnd = px(8)
        opponentsScrollParams.bottomMargin = px(8)
        opponentsScrollParams.bottomToBottom = PARENT
        opponentsScrollParams.endToEnd = PARENT
        opponentsScrollParams.startToStart = PARENT
        //   <LinearLayout @+id/opponentsContainer wrap x wrap horizontal>
        let opponentsContainer = ALinearLayout()
        opponentsContainer.viewId = R.id.opponentsContainer
        opponentsContainer.orientation = ALinearLayout.HORIZONTAL
        opponentsScroll.addView(opponentsContainer, AFrameLayout.LayoutParams(WRAP, WRAP))
        root.addView(opponentsScroll, opponentsScrollParams)

        // Tutorial intentionally remains a real translucent card: it is temporary teaching UI.
        // placeTutorialCard() decides where it stands. While a question is shown it sits under the question card
        // (beside it on a wide screen) and never covers the question or its answers. While the player aims and
        // shoots it docks in the free space the court view reports, away from the player, the basket, the ball's
        // path and the answer spots. The card is as tall as its page up to a cap set from that space; past the cap
        // only the body text scrolls, so the title and the buttons are never cut off.
        // <TutorialPanelCard @+id/tutorialCard 0dp x wrap marginStart/End 14dp marginTop/Bottom 8dp gone
        //  cardBackgroundColor #CCFFFFFF cardCornerRadius 18dp cardElevation 4dp bottom/end/start to parent,
        //  top to bottom of questionCard, vertical_bias 0 width_max 620dp strokeColor #AA32BFA8 strokeWidth 2dp>
        let tutorialCard = TutorialPanelCard()
        tutorialCard.viewId = R.id.tutorialCard
        tutorialCard.visibility = AView.GONE
        tutorialCard.setCardBackgroundColor(AColor.parseColor("#CCFFFFFF"))
        tutorialCard.radius = dimen(18)
        tutorialCard.cardElevation = dimen(4)
        tutorialCard.setStrokeColor(AColorStateList.valueOf(AColor.parseColor("#AA32BFA8")))
        tutorialCard.strokeWidth = px(2)
        let tutorialCardParams = AConstraintLayout.LayoutParams(0, WRAP)
        tutorialCardParams.marginStart = px(14)
        tutorialCardParams.topMargin = px(8)
        tutorialCardParams.marginEnd = px(14)
        tutorialCardParams.bottomMargin = px(8)
        tutorialCardParams.bottomToBottom = PARENT
        tutorialCardParams.endToEnd = PARENT
        tutorialCardParams.startToStart = PARENT
        tutorialCardParams.topToBottom = R.id.questionCard
        tutorialCardParams.verticalBias = 0
        tutorialCardParams.matchConstraintMaxWidth = px(620)

        //   <LinearLayout match x wrap vertical paddingStart 14 paddingTop 9 paddingEnd 14 paddingBottom 8>
        let tutorialColumn = ALinearLayout()
        tutorialColumn.orientation = ALinearLayout.VERTICAL
        tutorialColumn.setPaddingRelative(px(14), px(9), px(14), px(8))

        //     <TextView @+id/tutorialTitle match x wrap gravity center @color/triple_shot_green 16sp bold>
        let tutorialTitle = ATextView()
        tutorialTitle.viewId = R.id.tutorialTitle
        tutorialTitle.gravity = AGravity.CENTER
        tutorialTitle.setTextColor(R.color.triple_shot_green)
        tutorialTitle.applyXmlTextSize(16)
        bold(tutorialTitle)
        tutorialTitle.layoutParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        tutorialColumn.addView(tutorialTitle)

        //     Takes the height left under the panel's cap; the text scrolls when that is short.
        //     <ScrollView @+id/tutorialBodyScroll match x 0dp marginTop 4dp weight 1 fadingEdgeLength 18dp
        //      fillViewport false requiresFadingEdge vertical scrollbars vertical>
        let tutorialBodyScroll = AFadingEdgeScrollView()
        tutorialBodyScroll.viewId = R.id.tutorialBodyScroll
        tutorialBodyScroll.fadingEdgeLengthPx = px(18)
        tutorialBodyScroll.isFillViewport = false
        tutorialBodyScroll.isVerticalScrollBarEnabled = true
        let tutorialBodyScrollParams = ALinearLayout.LayoutParams(MATCH, 0, 1)
        tutorialBodyScrollParams.topMargin = px(4)
        tutorialBodyScroll.layoutParams = tutorialBodyScrollParams
        tutorialColumn.addView(tutorialBodyScroll)

        //       <TextView @+id/tutorialBody match x wrap gravity center lineSpacingExtra 2dp
        //        @color/triple_shot_ink 14sp>
        let tutorialBody = ATextView()
        tutorialBody.viewId = R.id.tutorialBody
        tutorialBody.gravity = AGravity.CENTER
        tutorialBody.setLineSpacing(Float(px(2)), 1)
        tutorialBody.setTextColor(R.color.triple_shot_ink)
        tutorialBody.applyXmlTextSize(14)
        tutorialBody.layoutParams = AFrameLayout.LayoutParams(MATCH, WRAP)
        tutorialBodyScroll.addView(tutorialBody)

        //     <LinearLayout match x 40dp marginTop 4dp gravity center horizontal>
        let tutorialButtons = ALinearLayout()
        tutorialButtons.gravity = AGravity.CENTER
        tutorialButtons.orientation = ALinearLayout.HORIZONTAL
        let tutorialButtonsParams = ALinearLayout.LayoutParams(MATCH, px(40))
        tutorialButtonsParams.topMargin = px(4)
        tutorialButtons.layoutParams = tutorialButtonsParams

        // Back and Next are real buttons, not green text (owner, 2026-12-04, of the results' Home: "kinda strange that
        // the 'Home' is not a button but a link").
        //       <TripleShotButton @+id/tutorialPrevButton 0dp x 40dp weight 1 marginEnd 4dp insetTop/Bottom 0
        //        minWidth/minHeight 0 @string/minik_swish_tutorial_previous allCaps false backgroundTint #B8D9FF
        //        cornerRadius 14dp>
        //       <TripleShotButton @+id/tutorialNextButton 0dp x 40dp weight 1 marginStart 4dp insetTop/Bottom 0
        //        minWidth/minHeight 0 @string/minik_swish_tutorial_next allCaps false #FFFFFF
        //        backgroundTint @color/triple_shot_green cornerRadius 14dp>
        func tutorialNavButton(_ id: String, _ text: AStringRes, next: Bool) -> TripleShotButton {
            let button = TripleShotButton()
            button.viewId = id
            let params = ALinearLayout.LayoutParams(0, px(40), 1)
            if next { params.marginStart = px(4) } else { params.marginEnd = px(4) }
            button.layoutParams = params
            button.setText(res: text)
            button.setAllCaps(false)
            if next { button.setTextColor(AColor.parseColor("#FFFFFF")) }
            button.minWidth = 0
            button.minimumWidth = 0
            button.minHeight = 0
            button.minimumHeight = 0
            button.setInsetTop(0)
            button.setInsetBottom(0)
            button.setCornerRadius(px(14))
            button.setBackgroundTintList(AColorStateList.valueOf(next ? R.color.triple_shot_green : AColor.parseColor("#B8D9FF")))
            return button
        }
        tutorialButtons.addView(tutorialNavButton(R.id.tutorialPrevButton, R.string.minik_swish_tutorial_previous, next: false))
        tutorialButtons.addView(tutorialNavButton(R.id.tutorialNextButton, R.string.minik_swish_tutorial_next, next: true))
        tutorialColumn.addView(tutorialButtons)

        //     <TripleShotButton @+id/tutorialDismissButton style TextButton wrap x 36dp layout_gravity
        //      center_horizontal insetTop/Bottom 0 minHeight 0 allCaps false @color/triple_shot_purple>
        let tutorialDismissButton = TripleShotButton(style: .TEXT)
        tutorialDismissButton.viewId = R.id.tutorialDismissButton
        let dismissParams = ALinearLayout.LayoutParams(WRAP, px(36))
        dismissParams.gravity = AGravity.CENTER_HORIZONTAL
        tutorialDismissButton.layoutParams = dismissParams
        tutorialDismissButton.setText(res: R.string.minik_swish_tutorial_dismiss)
        tutorialDismissButton.setAllCaps(false)
        tutorialDismissButton.setTextColor(R.color.triple_shot_purple)
        tutorialDismissButton.minHeight = 0
        tutorialDismissButton.minimumHeight = 0
        tutorialDismissButton.setInsetTop(0)
        tutorialDismissButton.setInsetBottom(0)
        tutorialColumn.addView(tutorialDismissButton)
        tutorialCard.addView(tutorialColumn, AFrameLayout.LayoutParams(MATCH, WRAP))
        root.addView(tutorialCard, tutorialCardParams)

        // <FrameLayout @+id/resultOverlay 0dp x 0dp background #990B1D21 clickable focusable gone, four parent edges>
        let resultOverlay = AFrameLayout()
        resultOverlay.viewId = R.id.resultOverlay
        resultOverlay.setBackgroundColor(AColor.parseColor("#990B1D21"))
        resultOverlay.isClickable = true
        resultOverlay.isFocusable = true
        resultOverlay.visibility = AView.GONE
        let resultOverlayParams = AConstraintLayout.LayoutParams(0, 0)
        resultOverlayParams.bottomToBottom = PARENT
        resultOverlayParams.endToEnd = PARENT
        resultOverlayParams.startToStart = PARENT
        resultOverlayParams.topToTop = PARENT

        //   <ScrollView @+id/basketballResultScroll match x wrap layout_gravity center layout_margin 16dp
        //    fillViewport false>
        let resultScroll = AScrollView()
        resultScroll.viewId = R.id.basketballResultScroll
        resultScroll.isFillViewport = false
        let resultScrollParams = AFrameLayout.LayoutParams(MATCH, WRAP, AGravity.CENTER)
        resultScrollParams.setMargins(px(16), px(16), px(16), px(16))

        //     <MaterialCardView match x wrap layout_gravity center layout_margin 0dp cardBackgroundColor #FFFDF5
        //      cardCornerRadius 24dp cardElevation 8dp>
        let resultCard = ACardView()
        resultCard.setCardBackgroundColor(AColor.parseColor("#FFFDF5"))
        resultCard.radius = dimen(24)
        resultCard.cardElevation = dimen(8)
        let resultCardParams = AFrameLayout.LayoutParams(MATCH, WRAP, AGravity.CENTER)
        resultCardParams.setMargins(0, 0, 0, 0)

        //       <LinearLayout match x wrap gravity center_horizontal vertical padding 22dp>
        let resultColumn = ALinearLayout()
        resultColumn.gravity = AGravity.CENTER_HORIZONTAL
        resultColumn.orientation = ALinearLayout.VERTICAL
        resultColumn.setPadding(px(22), px(22), px(22), px(22))

        //         <TextView wrap x wrap text triple_shot_results @color/triple_shot_ink 28sp bold>
        let resultTitle = ATextView()
        resultTitle.setText(res: R.string.triple_shot_results)
        resultTitle.setTextColor(R.color.triple_shot_ink)
        resultTitle.applyXmlTextSize(28)
        bold(resultTitle)
        resultTitle.layoutParams = ALinearLayout.LayoutParams(WRAP, WRAP)
        resultColumn.addView(resultTitle)

        //         <TextView @+id/resultScoreText match x wrap marginTop 10dp gravity center triple_shot_green 42sp bold>
        let resultScoreText = ATextView()
        resultScoreText.viewId = R.id.resultScoreText
        resultScoreText.gravity = AGravity.CENTER
        resultScoreText.setTextColor(R.color.triple_shot_green)
        resultScoreText.applyXmlTextSize(42)
        bold(resultScoreText)
        let resultScoreParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        resultScoreParams.topMargin = px(10)
        resultScoreText.layoutParams = resultScoreParams
        resultColumn.addView(resultScoreText)

        //         <TextView @+id/resultStatsText match x wrap marginTop 8dp gravity center lineSpacingExtra 3dp
        //          triple_shot_ink 16sp>
        let resultStatsText = ATextView()
        resultStatsText.viewId = R.id.resultStatsText
        resultStatsText.gravity = AGravity.CENTER
        resultStatsText.setLineSpacing(Float(px(3)), 1)
        resultStatsText.setTextColor(R.color.triple_shot_ink)
        resultStatsText.applyXmlTextSize(16)
        let resultStatsParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        resultStatsParams.topMargin = px(8)
        resultStatsText.layoutParams = resultStatsParams
        resultColumn.addView(resultStatsText)

        //         <TextView @+id/resultRankText match x wrap marginTop 8dp gravity center triple_shot_purple 18sp bold>
        let resultRankText = ATextView()
        resultRankText.viewId = R.id.resultRankText
        resultRankText.gravity = AGravity.CENTER
        resultRankText.setTextColor(R.color.triple_shot_purple)
        resultRankText.applyXmlTextSize(18)
        bold(resultRankText)
        let resultRankParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        resultRankParams.topMargin = px(8)
        resultRankText.layoutParams = resultRankParams
        resultColumn.addView(resultRankText)

        //         <TripleShotButton @+id/resultLeaderboardButton match x 52dp marginTop 16dp text
        //          triple_shot_leaderboard allCaps false backgroundTint triple_shot_purple cornerRadius 17dp>
        let leaderboardButton = TripleShotButton()
        leaderboardButton.viewId = R.id.resultLeaderboardButton
        leaderboardButton.setText(res: R.string.triple_shot_leaderboard)
        leaderboardButton.setAllCaps(false)
        leaderboardButton.setCornerRadius(px(17))
        leaderboardButton.setBackgroundTintList(AColorStateList.valueOf(R.color.triple_shot_purple))
        let leaderboardParams = ALinearLayout.LayoutParams(MATCH, px(52))
        leaderboardParams.topMargin = px(16)
        leaderboardButton.layoutParams = leaderboardParams
        resultColumn.addView(leaderboardButton)

        //         <LinearLayout match x wrap marginTop 8dp horizontal>
        let resultButtons = ALinearLayout()
        resultButtons.orientation = ALinearLayout.HORIZONTAL
        let resultButtonsParams = ALinearLayout.LayoutParams(MATCH, WRAP)
        resultButtonsParams.topMargin = px(8)
        resultButtons.layoutParams = resultButtonsParams

        //           <TripleShotButton @+id/resultAgainButton 0dp x 50dp weight 1 text triple_shot_play_again
        //            allCaps false backgroundTint triple_shot_green cornerRadius 17dp>
        let againButton = TripleShotButton()
        againButton.viewId = R.id.resultAgainButton
        againButton.setText(res: R.string.triple_shot_play_again)
        againButton.setAllCaps(false)
        againButton.setCornerRadius(px(17))
        againButton.setBackgroundTintList(AColorStateList.valueOf(R.color.triple_shot_green))
        againButton.layoutParams = ALinearLayout.LayoutParams(0, px(50), 1)
        resultButtons.addView(againButton)

        // A real button, like Home in the 1-on-1 and team results (owner, 2026-12-04: "kinda strange that the 'Home' is
        // not a button but a link"). An outlined button has no fill, so the sky style drew it as bare text.
        //           <TripleShotButton @+id/resultHomeButton 0dp x 50dp marginStart 8dp weight 1 text triple_shot_home
        //            allCaps false #FFFFFF backgroundTint #E91E63 cornerRadius 17dp>
        let homeButton = TripleShotButton()
        homeButton.viewId = R.id.resultHomeButton
        homeButton.setText(res: R.string.triple_shot_home)
        homeButton.setAllCaps(false)
        homeButton.setTextColor(AColor.parseColor("#FFFFFF"))
        homeButton.setCornerRadius(px(17))
        homeButton.setBackgroundTintList(AColorStateList.valueOf(AColor.parseColor("#E91E63")))
        let homeParams = ALinearLayout.LayoutParams(0, px(50), 1)
        homeParams.marginStart = px(8)
        homeButton.layoutParams = homeParams
        resultButtons.addView(homeButton)
        resultColumn.addView(resultButtons)

        resultCard.addView(resultColumn, AFrameLayout.LayoutParams(MATCH, WRAP))
        resultScroll.addView(resultCard, resultCardParams)
        resultOverlay.addView(resultScroll, resultScrollParams)
        root.addView(resultOverlay, resultOverlayParams)

        // iOS-only (DESIGN 12.3): the exit control that stands in for system Back (no XML counterpart). 36 x 36 dp at
        // the top-end (left in RTL), vertically centred on the 30 dp HUD row, above every elevation-0 layer (court,
        // result overlay, tap-to-continue overlay) like the HUD; the app's red `triple_close` art fitted in 24 dp.
        let exitButton = AImageView()
        exitButton.viewId = TripleShotGameFragment.IOS_EXIT_BUTTON_ID
        exitButton.scaleType = AImageView.ScaleType.FIT_CENTER
        exitButton.setImageResource(R.drawable.triple_close)
        exitButton.setPadding(px(6), px(6), px(6), px(6))
        exitButton.elevation = dimen(5)
        exitButton.isClickable = true
        exitButton.isFocusable = true
        exitButton.contentDescription = getString(R.string.minik_swish_one_on_one_exit_game)
        let exitParams = AConstraintLayout.LayoutParams(px(36), px(36))
        exitParams.topMargin = px(2)
        exitParams.marginEnd = px(3)
        exitParams.endToEnd = PARENT
        exitParams.topToTop = PARENT
        root.addView(exitButton, exitParams)

        return root
    }
}

/// Kotlin `object : ArrayAdapter<String>(requireContext(), simple_spinner_item, spinnerLabels)` of
/// addHorseSetupControls: every row and the selected view in the readable HORSE topic style.
private final class HorseTopicAdapter: AArrayAdapter<String> {
    private let language: String
    private let dp: (Int) -> Int

    init(_ context: AContext, _ resource: String, _ objects: [String], language: String, dp: @escaping (Int) -> Int) {
        self.language = language
        self.dp = dp
        super.init(context, resource, objects)
    }

    private func readable(_ view: AView) -> AView {
        if let text = view as? ATextView {
            text.setTextColor(argbInt(0xff17243b)); text.textSize = 17
            text.layoutDirection = ["he", "iw"].contains(language) ? AView.LAYOUT_DIRECTION_RTL : AView.LAYOUT_DIRECTION_LTR
            text.textDirection = AView.TEXT_DIRECTION_LOCALE; text.gravity = AGravity.START | AGravity.CENTER_VERTICAL
            text.minHeight = dp(48); text.setPadding(dp(12), dp(8), dp(12), dp(8))
        }
        return view
    }

    override func getView(_ position: Int, _ convertView: AView?, _ parent: AViewGroup) -> AView {
        readable(super.getView(position, convertView, parent))
    }

    override func getDropDownView(_ position: Int, _ convertView: AView?, _ parent: AViewGroup) -> AView {
        readable(super.getDropDownView(position, convertView, parent))
    }
}
