import Foundation

// Port of `ui/TripleShotOneOnOneFragment.kt` (Android 01d5c69), part 1 of 2: lines 1-1676 (1-1671 at 26e145b, 1-1664 at
// 828407f, 1-1663 at 35474fa, 1-1661 at 111205e, 1-1657 at b0a04a9, 1-1635 at 6b21d6b, 1-1633 at fea74ed) (spec
// 15-one1). Android f443b0e (owner 2026-12-10): during the match Android's navigation is hidden as in the team games
// (`onViewCreated`: ui/GameSystemBars.hideForPlay; on iOS the home indicator) and `onDestroyView` brings it back for the
// menus through the activity's window (GameSystemBars.restore, without an isAdded check). Android aada212
// (review of 2026-12-09, item 2.2): the possession question's answers start at the reading edge (gravity START |
// CENTER_VERTICAL, layout direction by `isRtlUi()`, 12 dp padding at both sides) like the shooting games' answers; in
// both layouts the question title is @color/triple_shot_blue (item 1.1). Android 828407f: Back opens the same
// "Leave the game?" window as Exit game (`confirmLeaveGame`) instead of leaving at once, and so does the iOS-only exit
// control, which runs Back; after the game Back still goes home. Android 35474fa (0497a72): "Exit game" in the question
// box asks first (part 2's `confirmLeaveGame`, the stored `leaveDialog` of Kotlin L3183 is declared here), and
// `onDestroyView` closes that window. Android 111205e (9b10934): the bot's score cell chooses one or two
// lines by its width (ui/ScoreCell, part 2's `formatBotScoreText`), so a layout-change listener shows the HUD again
// once that width changes. Android b0a04a9 (7bcead3, 4d89240, c8a39a6): every defensive tap is answered on the
// status line (`setOneOnOneStealEventListener`: reaching, running to the ball, knocked loose, touched but kept, short,
// blocked by the body, gave up); a tap without the ball runs for it and reaches when close enough
// (`courtView.oneOnOneHumanStealTap()`), and a finger that starts moving steers again (`cancelOneOnOneStealChase`). The
// stored property `defenseHintsShown` (Kotlin L2049 at 35474fa) is declared here with the others.
// Android 6b21d6b (d01feaf): the court gets each player's size score (`ratings.sizeRating`, from the
// real height) where it took the old 0..100 height rating, and the real heights (`botHeightM`, `humanHeightM`).
//
// This file declares the class (DESIGN 2.9 / 2.10): every stored property of the whole Kotlin class, the nested
// types of lines 1-1627, the initialiser, every `override` of the whole Kotlin file, and the members of lines 1-1627
// (lifecycle wiring, the touch router, two-finger and press-and-hold gathers, the live-dribble pump fake, the shot
// press (jump shot, layup, dunk, fadeaway from the run), the release timing and release meter, the big % card, the
// shot-chance model, the seeded make/miss translation, the bot's fake/jump reads, the dribble-move detectors).
// Part 2 (`TripleShotOneOnOneFragment+Part2.swift`, lines 1677-3455 at 01d5c69) holds the ball-state handler, the sensor listener
// methods, the human release, the bot AI, the possession questions, the HUD, the end of
// the game, the rating helpers and the companion object (all constants, `newInstance`).
//
// The two XML layouts (res/layout and res/layout-land `fragment_triple_shot_one_on_one.xml`) are built in code by
// `TripleShotOneOnOneLayouts` at the end of this file, with the same ids, attributes and layout params; the variant
// follows the configuration orientation at inflation, like Android's `layout-land` qualifier. Android 2ba5512: in
// both, the question and answers sit in `oneOnOneQuestionScroll`, and the status line and the prompt have no
// maxLines / ellipsize. Android 6b21d6b (832ae1e): in both, the card holds a vertical LinearLayout with the scroll
// (0dp, weight 1: as tall as its content, shorter and scrolling only when the card has no more room) and, below it,
// Continue and Exit game, never cut off; the portrait card is match_parent wide (not 0dp) and its Exit game sits 26dp
// below Continue (16dp in landscape).
//
// Dead code (spec 15 section 3.9) is not ported: handleQuickShotTouch, setQuickShotBasePull, applyQuickShotPull,
// handleTapCandidate, convertQuickShotToPumpFake, enterShotAim, performPumpFake and handleJumpPadTouch have no
// production caller (quickShotActive is never set). Android f5bc7f9 deleted the other former dead members
// (beginTapShotFromCurrentPosition, handleHeldBallTap, startQuickShot, quickShotStillValid, releaseQuickShot).
// Their fields and the resets live code performs on them are kept. The DEBUG-only TRIPLE_INPUT log is not ported.

/**
 * V20 local 1v1 gameplay core.
 *
 * Current playable rules: drag to move (bodies cannot pass through one another); offense uses a live shot-quality
 * percentage; a pump fake commits the defender briefly; steals require geometric reach to the live ball; blocks are
 * physical ball-vs-hand collisions; inside/midrange baskets are 2, beyond the three-point line 3; first to 11 wins.
 */
final class TripleShotOneOnOneFragment: AFragment, TripleShotSensorController.Listener {

    /**
     * V20 keeps the high-level 1v1 flow explicit. The older booleans remain as rendering/input
     * details, but possession can no longer silently fall between unrelated callbacks.
     */
    enum Phase: String, KotlinEnum {
        case CHECK_BALL
        case LIVE_OFFENSE
        case SHOT_GATHER
        case BALL_IN_FLIGHT
        case REBOUND
        case DEAD_BALL
        case GAME_OVER
    }

    enum ControlMode: String, KotlinEnum {
        case SWIPE
        case ROTATE
    }

    // MARK: - Stored properties (all of the Kotlin class, L87-264 and L1530-1531)

    let handler = AHandler(ALooper.getMainLooper())
    lazy var firebase = TripleShotFirebaseRepository()

    var courtView: TripleShotCourtView!
    var backgroundView: AImageView!
    var humanScoreText: ATextView!
    var botScoreText: ATextView!
    var possessionText: ATextView!
    var statusText: ATextView!
    var shotMeterCard: ACardView!
    var releaseMeter: OneOnOneReleaseMeterView!
    var shotResultCard: ACardView!
    var shotResultPercent: ATextView!
    var shotResultWord: ATextView!
    var controlsCard: ACardView!
    var shootButton: AButton!
    var fakeButton: AButton!
    var blockButton: AButton!
    var jumpButton: AButton!
    var resultOverlay: AView!
    var resultTitle: ATextView!
    var resultScore: ATextView!

    var questionCard: ACardView!
    var questionTitle: ATextView!
    var questionPrompt: ATextView!
    var questionFeedback: ATextView!
    var questionContinueButton: AButton!
    /// Kotlin `lateinit var questionButtons: List<MaterialButton>` (set once in onViewCreated, never checked).
    var questionButtons: [AButton] = []

    var sensor: TripleShotSensorController!
    var sensorRunning = false
    var controlMode = ControlMode.SWIPE
    var sensorMoveLastNanos: Int64 = 0
    var humanProfile: TripleShotCharacterProfile!
    var botProfile: TripleShotCharacterProfile!
    var botBrain: TripleShotBotOpponent!

    var humanScore = 0
    var botScore = 0
    var humanHasBall = true
    var aiming = false
    var shotInProgress = false
    var ended = false
    var moveTouchActive = false
    var lastTouchX: Float = 0
    var lastTouchY: Float = 0
    var botPossessionSerial: Int64 = 0
    /** How many times this match already showed how to defend (minik_swish_one_on_one_defense_hint). Kotlin L2049. */
    var defenseHintsShown = 0
    /** The "Exit game?" window of the question box while it is open (Kotlin L3183, `confirmLeaveGame`, part 2). */
    var leaveDialog: AAlertDialog? = nil
    var botShotSearchAttempts = 0
    var botConsecutiveMisses = 0
    // Carries the attack's chosen left/right finishing channel into the layup/dunk gather.
    // Without this, an unguarded bot converges on the exact same rim-side spot every possession.
    var botPreferredFinishSideSign: Float = 1
    var reboundActive = false
    var aimStartedAtNanos: Int64 = 0
    var peakPullBackDuringAim: Float = 0
    var lastPumpFakeNanos: Int64 = 0
    var shotSequence: Int64 = 0
    var shotEscapeUsed = false
    var shotMeterRunnable: ARunnable? = nil
    var shotMeterStartedAtNanos: Int64 = 0
    var currentShotChancePercent = 0
    var pendingHeldShotChancePercent = 0
    var lockedShotChancePercent = 0
    var heldFinish = TripleShotCourtView.OneOnOneDriveFinish.JUMPER

    // Owner feedback 2026-11-30 (items 6, 7): pressing starts the jump, letting go throws at once and the
    // make chance is judged by the release timing (ShotRelease). The shot's kind comes from the run.
    var shotPlan: OneOnOneShotPlan.Plan? = nil
    var shotPressNanos: Int64 = 0
    var shotZoneAtTakeoff = ShotZone.MID_RANGE
    var shotReleaseRunnable: ARunnable? = nil
    var releaseMeterRunnable: ARunnable? = nil
    /// Kotlin `private val hideShotResultRunnable = Runnable { hideShotResult() }` (one removable instance).
    lazy var hideShotResultRunnable: ARunnable = ARunnable { [weak self] in self?.hideShotResult() }
    // The computer's possession has an invisible attack budget: it may take a long shot only at its end.
    var botPossessionStartedAtMs: Int64 = 0

    // V20.8 quick-flow controls (dead in production: nothing sets quickShotActive; live code still resets them).
    var quickShotActive = false
    var quickShotGeneration: Int64 = 0
    var quickShotStartedAtNanos: Int64 = 0
    var quickShotBasePull: Float = 0
    var quickShotPullOffset: Float = 0
    var quickShotFineAim: Float = 0
    var quickShotLastTouchX: Float = 0
    var quickShotLastTouchY: Float = 0
    var quickFinish = TripleShotCourtView.OneOnOneDriveFinish.JUMPER
    var tapDownX: Float = 0
    var tapDownY: Float = 0
    var tapDownNanos: Int64 = 0
    var tapMoved = false
    var lastTapUpNanos: Int64 = 0
    var lastTapX: Float = 0
    var lastTapY: Float = 0
    // Pump fake is deliberately discoverable again: two quick taps while live-dribbling.
    // A single tap does nothing on offense, so it can never accidentally become a shot.
    var lastDribbleFakeTapNanos: Int64 = 0
    var recentMoveIntensity01: Float = 0
    var recentMoveAtNanos: Int64 = 0
    var recentMoveDx: Float = 0
    var recentMoveDy: Float = 0
    var lastMoveEventTimeMs: Int64 = 0

    var phase = Phase.CHECK_BALL
    var botAttackRunnable: ARunnable? = nil

    /// Kotlin `Set<QuestionCategory>` (insertion-ordered; passed to the question repository).
    var selectedCategories: KLinkedSet<QuestionCategory> = KLinkedSet([QuestionCategory.GENERAL_KNOWLEDGE])
    /// Kotlin `List<TripleShotQuestion>`: the repository's lazy 4096-entry adaptive list, or the empty list.
    var possessionQuestions: AdaptiveQuestionList = AdaptiveQuestionList.emptyList()
    var possessionQuestionIndex = 0
    var possessionQuestionRound: Int64 = 0
    var possessionQuestionActive = false
    var humanWrongOnCurrentQuestion = false
    var botWrongOnCurrentQuestion = false
    var humanAnsweredCurrentQuestion = false
    var botAnsweredCurrentQuestion = false
    var botCorrectOnCurrentQuestion = false
    var possessionQuestionWinnerHuman: Bool? = nil
    var checkTransitionActive = false
    var botQuestionRunnable: ARunnable? = nil
    var botQuestionShownAtElapsedMs: Int64 = 0
    var botQuestionHardDeadlineMs: Int64 = 0
    var botQuestionAttemptNumber = 0
    /// Kotlin `mutableSetOf<Int>()`: only add / clear / membership (`in`), never iterated (DESIGN 2.3).
    var botQuestionWrongAnswerIndices = Set<Int>()
    var pendingQuestionWinnerHuman: Bool? = nil
    var pendingQuestionNeedsAnother = false

    // A legal picked-up dribble is terminal for that possession: after the first tap the human
    // may aim, fake or shoot, but may not resume moving/dribbling.
    var humanDribblePickedUp = false
    var heldShotFineAim: Float = 0
    var heldShotPull: Float = 0.34
    var heldAimTouched = false
    var heldReleaseCommitted = false
    var pendingHeldSingleTap: ARunnable? = nil
    var lastHeldTapNanos: Int64 = 0
    var holdPoseGeneration: Int64 = 0

    // One continuous gesture can be both movement and shooting: while the finger is moving it is
    // a dribble swipe; when that SAME finger becomes stationary for a short beat, it gathers into
    // the shot meter. Releasing after the gather shoots.
    var pressToAimRunnable: ARunnable? = nil
    var pressTurnedIntoShotHold = false
    var suppressHeldReleaseOnNextUp = false

    // Two-finger offense: the first finger owns movement; while it is still down, a second finger may
    // press-and-hold to gather/aim and RELEASE that second finger to shoot.
    var movementPointerId = AMotionEvent.INVALID_POINTER_ID
    var shotHoldPointerId = AMotionEvent.INVALID_POINTER_ID
    var dualTouchShotActive = false

    // The defender learns the last few shot fakes. True = fake, false = real release.
    var recentHumanShotFakes: [Bool] = []
    var botEvadeCooldownUntilElapsedMs: Int64 = 0

    var moveGestureStartedAtNanos: Int64 = 0
    var lastHorizontalMoveSign = 0
    var horizontalDirectionChanges = 0
    var verticalGestureStartedAtNanos: Int64 = 0
    var lastVerticalMoveSign = 0
    var verticalDirectionChanges = 0
    var jumpTouchDownX: Float = 0

    var playerName = ""
    var humanCharacterId = TripleShotCharacterRoster.ID_WOMAN_DARK
    var botCharacterId = TripleShotCharacterRoster.ID_WOMAN_DARK
    var gameOrientation = TripleShotGameOrientation.PORTRAIT
    var courtId = TripleShotCourtCatalog.DEFAULT_ID
    var seed: Int64 = ASystem.currentTimeMillis()
    /** Chosen in Play-vs-Bot setup; arguments saved before levels existed read as NORMAL. */
    var defenseLevel = DefenseLevel.DEFAULT
    var botDefense: DefenseTuning.OneOnOne = DefenseTuning.oneOnOne(level: DefenseLevel.DEFAULT)

    // MARK: - Construction

    /// `Fragment(R.layout.fragment_triple_shot_one_on_one)`: the default onCreateView inflates the layout, whose
    /// Swift builders (portrait and layout-land) are registered with ALayoutInflater on first use.
    override init() {
        _ = TripleShotOneOnOneFragment.layoutRegistration
        super.init(contentLayoutId: R.layout.fragment_triple_shot_one_on_one)
    }

    /// Registers the builder of R.layout.fragment_triple_shot_one_on_one (both resource variants) once.
    static let layoutRegistration: Void = {
        ALayoutInflater.register(R.layout.fragment_triple_shot_one_on_one) { inflater in
            TripleShotOneOnOneLayouts.inflate(inflater)
        }
    }()

    // MARK: - Lifecycle (L266-492)

    override func onCreate(_ savedInstanceState: ABundle?) {
        super.onCreate(savedInstanceState)

        TripleShotQuestionRepository.initialize(context: requireContext())

        let args = requireArguments()
        playerName = args.getString(Self.ARG_PLAYER_NAME) ?? ""
        humanCharacterId =
            args.getString(Self.ARG_HUMAN_CHARACTER_ID)
                ?? TripleShotCharacterRoster.ID_WOMAN_DARK
        botCharacterId =
            args.getString(Self.ARG_BOT_CHARACTER_ID)
                ?? TripleShotCharacterRoster.ID_WOMAN_DARK
        // `runCatching { valueOf(arg.orEmpty()) }.getOrDefault(PORTRAIT)`
        gameOrientation =
            TripleShotGameOrientation.named(args.getString(Self.ARG_GAME_ORIENTATION) ?? "")
                ?? TripleShotGameOrientation.PORTRAIT
        courtId = args.getString(Self.ARG_COURT_ID) ?? TripleShotCourtCatalog.DEFAULT_ID
        seed = args.getLong(Self.ARG_SEED, ASystem.currentTimeMillis())
        defenseLevel = DefenseLevel.fromName(name: args.getString(Self.ARG_DEFENSE_LEVEL))
        botDefense = DefenseTuning.oneOnOne(level: defenseLevel)

        // No subjects means a match without questions; topic keys narrow the subjects when present.
        // (Kotlin `Set` -> the insertion-ordered KLinkedSet, built from whatever ordered set parseCategories returns.)
        selectedCategories = KLinkedSet(QuestionTopicCatalog.parseCategories(names: args.getStringArrayList(Self.ARG_CATEGORIES)))
        let topics = QuestionTopicCatalog.resolve(
            keys: QuestionTopicCatalog.knownKeys(keys: args.getStringArrayList(Self.ARG_TOPICS)),
            categories: selectedCategories
        )
        possessionQuestions =
            selectedCategories.isEmpty || topics.isEmpty
                ? AdaptiveQuestionList.emptyList()
                : TripleShotQuestionRepository.shuffledTopics(
                    seed: seed ^ Self.QUESTION_SEED_SALT,
                    topics: topics
                )

        humanProfile =
            TripleShotCharacterRoster.find(id: humanCharacterId)
                ?? TripleShotCharacterRoster.womanDark
        botProfile =
            TripleShotCharacterRoster.find(id: botCharacterId)
                ?? TripleShotCharacterRoster.womanDark
    }

    override func onViewCreated(_ view: AView, _ savedInstanceState: ABundle?) {
        super.onViewCreated(view, savedInstanceState)
        applyGameplayInsets(root: view, window: requireActivity().window)
        // Android's navigation (a tablet's taskbar too) is hidden during the match, as in the team games (owner 2026-12-10).
        GameSystemBars.hideForPlay(requireActivity().window)

        courtView = view.findViewById(R.id.oneOnOneCourtView)
        backgroundView = view.findViewById(R.id.oneOnOneBackground)

        let selectedCourt = TripleShotCourtCatalog.find(id: courtId)
        backgroundView.setImageResource(
            selectedCourt.resolveBackgroundResId(context: requireContext(), orientation: gameOrientation)
        )
        courtView.setCourtStyle(style: selectedCourt)

        humanScoreText = view.findViewById(R.id.oneOnOneHumanScore)
        botScoreText = view.findViewById(R.id.oneOnOneBotScore)
        // Name and score choose one or two lines by the cell's width (ScoreCell): show them again once it is known.
        botScoreText.addOnLayoutChangeListener(AOnLayoutChangeListener { [weak self] cell, left, _, right, _, oldLeft, _, oldRight, _ in
            if right - left != oldRight - oldLeft {
                cell.post { [weak self] in
                    guard let self = self else { return }
                    if self.isAdded && self.view != nil { self.updateHud() }
                }
            }
        })
        possessionText = view.findViewById(R.id.oneOnOnePossession)
        statusText = view.findViewById(R.id.oneOnOneStatus)
        shotMeterCard = view.findViewById(R.id.oneOnOneShotMeterCard)
        releaseMeter = view.findViewById(R.id.oneOnOneReleaseMeter)
        shotResultCard = view.findViewById(R.id.oneOnOneShotResultCard)
        shotResultPercent = view.findViewById(R.id.oneOnOneShotResultPercent)
        shotResultWord = view.findViewById(R.id.oneOnOneShotResultWord)
        controlsCard = view.findViewById(R.id.oneOnOneControls)
        shootButton = view.findViewById(R.id.oneOnOneShootButton)
        fakeButton = view.findViewById(R.id.oneOnOneFakeButton)
        blockButton = view.findViewById(R.id.oneOnOneBlockButton)
        jumpButton = view.findViewById(R.id.oneOnOneJumpButton)
        resultOverlay = view.findViewById(R.id.oneOnOneResultOverlay)
        resultTitle = view.findViewById(R.id.oneOnOneResultTitle)
        resultScore = view.findViewById(R.id.oneOnOneResultScore)
        questionCard = view.findViewById(R.id.oneOnOneQuestionCard)
        questionTitle = view.findViewById(R.id.oneOnOneQuestionTitle)
        questionPrompt = view.findViewById(R.id.oneOnOneQuestionPrompt)
        questionFeedback = view.findViewById(R.id.oneOnOneQuestionFeedback)
        // Hebrew status and feedback lines read right to left even when they start with a (Latin) player name,
        // which bidiSafeName isolates: "Buddy 23 קלע — 2 נקודות." read left to right before (2026-12-02).
        let paragraph = isRtlUi() ? AView.TEXT_DIRECTION_RTL : AView.TEXT_DIRECTION_LTR
        for line in [statusText!, possessionText!, questionTitle!, questionFeedback!, resultTitle!, resultScore!] {
            line.textDirection = paragraph
        }
        questionContinueButton = view.findViewById(R.id.oneOnOneQuestionContinue)
        questionContinueButton.setOnClickListener { [weak self] _ in self?.continueAfterPossessionQuestion() }
        let questionExitButton: AButton = view.findViewById(R.id.oneOnOneQuestionExit)!
        questionExitButton.setOnClickListener { [weak self] _ in self?.confirmLeaveGame() }
        let answer1: AButton = view.findViewById(R.id.oneOnOneQuestionAnswer1)!
        let answer2: AButton = view.findViewById(R.id.oneOnOneQuestionAnswer2)!
        let answer3: AButton = view.findViewById(R.id.oneOnOneQuestionAnswer3)!
        let answer4: AButton = view.findViewById(R.id.oneOnOneQuestionAnswer4)!
        questionButtons = [answer1, answer2, answer3, answer4]
        for (index, button) in questionButtons.enumerated() {
            // Like the shooting games' answers (owner 2026-12-09, item 2.2): every answer starts at the reading edge
            // (left in English, right in Hebrew) with the same padding, instead of centred.
            button.gravity = AGravity.START | AGravity.CENTER_VERTICAL
            button.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
            button.layoutDirection = isRtlUi() ? AView.LAYOUT_DIRECTION_RTL : AView.LAYOUT_DIRECTION_LTR
            let side = (12 * resources.displayMetrics.density).toInt()
            button.setPaddingRelative(side, button.paddingTop, side, button.paddingBottom)
            button.setOnClickListener { [weak self] _ in self?.submitHumanPossessionAnswer(index: index) }
            QaTapLog.watch("1v1", index, button)
        }

        // Back asks first, like Exit game (owner 2026-12-06: "Yes let it ask"); Back again closes the window and play goes on.
        requireActivity().onBackPressedDispatcher.addCallback(
            viewLifecycleOwner,
            AOnBackPressedCallback(true) { [weak self] _ in self?.confirmLeaveGame() }
        )
        // iOS has no system Back (DESIGN 2.8 / 12.3, spec 15 section 10.2). The iOS-only exit control of the layout
        // runs the activity's Back dispatch, i.e. the callback above: it opens the "Leave the game?" window, exactly what
        // Android's Back key / edge swipe does on this screen (828407f). While that window shows, Back goes to the window
        // first (AActivity.onBackPressed), which closes it and play goes on, as on Android.
        let iosExitControl: AView? = view.findViewById(TripleShotOneOnOneLayouts.IOS_EXIT_CONTROL_ID)
        iosExitControl?.setOnClickListener { [weak self] _ in self?.activity?.onBackPressed() }

        let syncBackground: () -> Void = { [weak self] in
            guard let self = self else { return }
            if self.courtView != nil && self.backgroundView != nil {
                self.courtView.applyBackgroundTransformTo(imageView: self.backgroundView)
            }
        }
        courtView.addOnLayoutChangeListener(AOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ in syncBackground() })
        view.post { [weak self] in
            guard let self = self else { return }
            syncBackground()
            let boundary = self.controlsCard.y - self.dp(value: 8)
            if boundary > 0 { self.courtView.setGameplayBottomBoundary(boundaryY: boundary) }
        }

        // Alpha guardrail: if a picker somehow supplies a character whose gameplay pack is not
        // ready yet, the visual catalog already falls back safely.
        courtView.setLocalCharacters(
            humanCharacterId: humanProfile.id,
            botCharacterId: botProfile.id
        )
        courtView.setOneOnOneEnabled(
            enabled: true,
            seed: seed,
            botLabel: botProfile.displayName,
            botBlockRating: effectiveBlock(profile: botProfile),
            humanBlockRating: effectiveBlock(profile: humanProfile),
            botStealRating: botProfile.ratings.stealing,
            humanStealRating: humanProfile.ratings.stealing,
            botStrengthRating: botProfile.ratings.strength,
            humanStrengthRating: humanProfile.ratings.strength,
            botSpeedRating: botProfile.ratings.speed,
            humanSpeedRating: humanProfile.ratings.speed,
            botHeightRating: botProfile.ratings.sizeRating,
            humanHeightRating: humanProfile.ratings.sizeRating,
            botBallHandlingRating: botProfile.ratings.ballHandling,
            humanBallHandlingRating: humanProfile.ratings.ballHandling,
            botDefenseRating: botProfile.ratings.defense,
            humanDefenseRating: humanProfile.ratings.defense,
            botAgilityRating: botProfile.ratings.agility,
            humanAgilityRating: humanProfile.ratings.agility,
            botOffenseRating: botProfile.ratings.offense,
            humanOffenseRating: humanProfile.ratings.offense,
            botWeightRating: botProfile.ratings.weight,
            humanWeightRating: humanProfile.ratings.weight,
            botJumpRating: botProfile.ratings.jumping,
            humanJumpRating: humanProfile.ratings.jumping,
            defenseLevel: defenseLevel,
            botHeightM: botProfile.ratings.heightM,
            humanHeightM: humanProfile.ratings.heightM
        )

        courtView.setOneOnOneAutomaticBallStateListener { [weak self] state in
            guard let self = self else { return }
            self.handler.post { [weak self] in
                guard let self = self else { return }
                if !self.isAdded || self.ended { return }
                self.handleAutomaticBallState(state: state)
            }
        }

        // `TripleShotBotOpponent(...).also { it.start() }`
        let brain = TripleShotBotOpponent(
            displayName: botProfile.displayName,
            seed: seed ^ Self.BOT_BRAIN_SEED_SALT,
            characterProfile: botProfile,
            onStateChanged: { _ in }
        )
        brain.start()
        botBrain = brain

        sensor = TripleShotSensorController(context: requireContext(), listener: self)
        // Control selection belongs in the future Player/Settings surface, never inside a live
        // basketball possession. Existing preferences are still respected; new installs default
        // quietly to SWIPE until that settings screen is added.
        controlMode = loadControlMode() ?? ControlMode.SWIPE
        sensor.prepareForMovement()

        courtView.setOnTouchListener { [weak self] _, event in self?.handleCourtTouch(event: event) ?? true }

        // Legacy action buttons remain only as compatibility ids. V20.4 is gesture-driven.
        shootButton.setOnClickListener { _ in }
        fakeButton.setOnClickListener { _ in }
        blockButton.setOnClickListener { _ in }
        jumpButton.setOnClickListener { _ in }

        courtView.setOneOnOneBlockEventListener { [weak self] humanBlocked in
            guard let self = self else { return }
            self.handler.post { [weak self] in
                guard let self = self else { return }
                if !self.isAdded || self.ended { return }
                if humanBlocked {
                    self.statusText.setText(res: R.string.minik_swish_one_on_one_block_success)
                    _ = self.courtView.performHapticFeedback(AHapticFeedbackConstants.LONG_PRESS)
                }
            }
        }
        // Every defensive tap is answered on the status line (owner 2026-12-04: "I couldn't steal ... I tried to tap the
        // ball"): reaching, running to the ball, the ball knocked loose, touched but kept, short, or blocked by the body.
        // (The explicit label: the court view also has the positional form, so a trailing closure would be ambiguous.)
        courtView.setOneOnOneStealEventListener(listener: { [weak self] event in
            guard let self = self else { return }
            self.handler.post { [weak self] in
                guard let self = self else { return }
                if !self.isAdded || self.ended || self.humanHasBall { return }
                let name = self.bidiSafeName(raw: self.botProfile.displayName)
                switch event {
                case TripleShotCourtView.OneOnOneStealEvent.REACH:
                    self.statusText.text = self.getString(R.string.minik_swish_one_on_one_steal_reach)
                case TripleShotCourtView.OneOnOneStealEvent.RUN:
                    self.statusText.text = self.getString(R.string.minik_swish_team_steal_chase)
                case TripleShotCourtView.OneOnOneStealEvent.KNOCKED:
                    self.statusText.text = self.getString(R.string.minik_swish_one_on_one_steal_loose)
                case TripleShotCourtView.OneOnOneStealEvent.KEPT:
                    self.statusText.text = self.getString(R.string.minik_swish_one_on_one_steal_kept, name)
                case TripleShotCourtView.OneOnOneStealEvent.SHORT:
                    self.statusText.text = self.getString(R.string.minik_swish_one_on_one_steal_miss)
                case TripleShotCourtView.OneOnOneStealEvent.AROUND_BODY:
                    self.statusText.text = self.getString(R.string.minik_swish_one_on_one_steal_around_body, name)
                case TripleShotCourtView.OneOnOneStealEvent.GAVE_UP:
                    self.statusText.text = self.getString(R.string.minik_swish_team_steal_gave_up)
                }
                if event == TripleShotCourtView.OneOnOneStealEvent.KNOCKED {
                    _ = self.courtView.performHapticFeedback(AHapticFeedbackConstants.LONG_PRESS)
                }
            }
        })
        let homeButton: AButton = view.findViewById(R.id.oneOnOneHomeButton)!
        homeButton.setOnClickListener { [weak self] _ in self?.leaveToHome() }
        let againButton: AButton = view.findViewById(R.id.oneOnOneAgainButton)!
        // A new match from the result: the free game's ad may come first (GameEndAds, Android cc31da2).
        againButton.setOnClickListener { [weak self] _ in
            guard let self = self, let activity = self.activity else { return }
            GameEndAds.afterGame(activity) { [weak self] in
                guard let self = self else { return }
                if self.isAdded && self.ended { self.restartMatch() }
            }
        }

        courtView.whenWorldReady { [weak self] in
            guard let self = self else { return }
            if self.isAdded && !self.ended {
                BasketballSoundscape.effect(context: self.requireContext(), kind: BasketballSoundscape.Effect.WHISTLE)
                self.takeHumanPossession(showMessage: false)
            }
        }
        updateHud()
    }

    override func onResume() {
        super.onResume()
        syncSensorForControlMode()
    }

    override func onPause() {
        stopSensorIfRunning()
        super.onPause()
    }

    override func onDestroyView() {
        leaveDialog?.dismiss()
        leaveDialog = nil
        stopShotMeterUpdates(hide: true)
        quickShotGeneration += 1
        quickShotActive = false
        stopBotAttack()
        if let r = botQuestionRunnable { handler.removeCallbacks(r) }
        botQuestionRunnable = nil
        if let r = pendingHeldSingleTap { handler.removeCallbacks(r) }
        pendingHeldSingleTap = nil
        resetTouchPointerState()
        handler.removeCallbacksAndMessages(nil)
        if botBrain != nil { botBrain.stop() }
        if courtView != nil {
            courtView.setOnTouchListener(nil)
            courtView.setOneOnOneAutomaticBallStateListener(listener: nil)
            courtView.setOneOnOneBlockEventListener(listener: nil)
            courtView.setOneOnOneStealEventListener(listener: nil)
            courtView.setOneOnOneEnabled(enabled: false)
        }
        // Back to the menus: Android's navigation comes back, as after a team game. (Not isAdded: a fragment that is
        // being removed is no longer "added" while its view is destroyed, but its activity is still there.)
        if let window = activity?.window { GameSystemBars.restore(window) }
        super.onDestroyView()
    }

    // MARK: - Touch router (L494-771)

    /// The court's OnTouchListener (court view coordinates, px). Always consumes the event.
    func handleCourtTouch(event: AMotionEvent) -> Bool {
        // L496-497: the BuildConfig.DEBUG "TRIPLE_INPUT" log is debug-only (DESIGN 3).
        if ended { return true }
        if possessionQuestionActive || checkTransitionActive { return true }

        /*
         * Two-finger offense is the clean no-ambiguity path:
         *   finger A = movement/dribble
         *   finger B down = gather/aim while the run momentum is still fresh
         *   finger B up = release
         */
        if dualTouchShotActive {
            return handleDualTouchShotGesture(event: event)
        }

        if event.actionMasked == AMotionEvent.ACTION_POINTER_DOWN {
            let actionPointerId = event.getPointerId(event.actionIndex)
            if humanHasBall && !reboundActive && !shotInProgress && !aiming &&
                movementPointerId != AMotionEvent.INVALID_POINTER_ID &&
                actionPointerId != movementPointerId {
                beginDualTouchShotHold(pointerId: actionPointerId)
            } else if humanHasBall && humanDribblePickedUp && aiming && !shotInProgress {
                // Already in the air: a second finger cannot fake any more. The first finger still releases.
            } else {
                performContextTapAction()
            }
            return true
        }

        if shotInProgress && humanHasBall { return true }

        if quickShotActive {
            // handleQuickShotTouch(event): dead (quickShotActive is never set, spec 15 section 3.9).
            return true
        }

        if humanDribblePickedUp && aiming {
            handlePickedUpAimTouch(event: event)
            return true
        }

        if aiming { return true }

        switch event.actionMasked {
        case AMotionEvent.ACTION_DOWN:
            movementPointerId = event.getPointerId(event.actionIndex)
            shotHoldPointerId = AMotionEvent.INVALID_POINTER_ID
            dualTouchShotActive = false

            let foundIndex = event.findPointerIndex(movementPointerId)
            let index = foundIndex >= 0 ? foundIndex : 0
            let x = event.getX(index)
            let y = event.getY(index)
            tapDownX = x
            tapDownY = y
            tapDownNanos = ASystem.nanoTime()
            tapMoved = false
            pressTurnedIntoShotHold = false
            suppressHeldReleaseOnNextUp = false
            moveTouchActive = true
            lastTouchX = x
            lastTouchY = y
            lastMoveEventTimeMs = event.eventTime
            let now = tapDownNanos
            verticalGestureStartedAtNanos = now
            lastVerticalMoveSign = 0
            verticalDirectionChanges = 0
            if now - moveGestureStartedAtNanos > Self.CROSSOVER_GESTURE_WINDOW_MS * 1_000_000 {
                moveGestureStartedAtNanos = now
                lastHorizontalMoveSign = 0
                dribbleGesture.reset()
                horizontalDirectionChanges = 0
            }

            // One-finger fallback: stop that same finger briefly and it becomes a shot hold.
            // Continuous movement keeps resetting this timer, so a real swipe cannot fire it.
            schedulePressToAimShot()
            return true

        case AMotionEvent.ACTION_MOVE:
            if !moveTouchActive || movementPointerId == AMotionEvent.INVALID_POINTER_ID { return true }
            let index = event.findPointerIndex(movementPointerId)
            if index < 0 { return true }
            let x = event.getX(index)
            let y = event.getY(index)
            let rawDx = x - lastTouchX
            let rawDy = y - lastTouchY
            lastTouchX = x
            lastTouchY = y

            let totalFromDownX = x - tapDownX
            let totalFromDownY = y - tapDownY
            let totalFromDownDistance =
                ksqrt(totalFromDownX * totalFromDownX + totalFromDownY * totalFromDownY)
            if totalFromDownDistance > dp(value: Self.TAP_MOVE_SLOP_DP) && !tapMoved {
                tapMoved = true
                // A swipe steers the player again: an automatic run to the ball stops.
                courtView.cancelOneOnOneStealChase()
            }

            if controlMode == ControlMode.ROTATE {
                // In ROTATE mode the screen finger is action-only. The actual movement comes
                // from device tilt, but a moving finger still postpones the one-finger gather.
                schedulePressToAimShot()
                return true
            }

            let eventDtMs =
                (event.eventTime - lastMoveEventTimeMs)
                    .coerceIn(Self.MOVE_MIN_EVENT_DT_MS, Self.MOVE_MAX_EVENT_DT_MS)
            lastMoveEventTimeMs = event.eventTime

            let inputDx = rawDx * Self.MOVE_INPUT_SCALE
            let inputDy = rawDy * Self.MOVE_INPUT_SCALE
            let inputLen = ksqrt(inputDx * inputDx + inputDy * inputDy)
            let maxSpeedDpPerSec =
                Self.MOVE_BASE_SPEED_DP_PER_SEC +
                    humanProfile.ratings.speed.toFloat() * Self.MOVE_SPEED_RATING_DP_PER_SEC
            let maxStepPx =
                dp(value: maxSpeedDpPerSec * (eventDtMs.toFloat() / Float(1000))).coerceAtLeast(dp(value: 1.4))
            let movementScale: Float =
                (inputLen <= maxStepPx || inputLen <= Float(0.001)) ? 1 : maxStepPx / inputLen
            let moveDx = inputDx * movementScale
            let moveDy = inputDy * movementScale
            let actualLen = ksqrt(moveDx * moveDx + moveDy * moveDy)

            recentMoveIntensity01 =
                (actualLen / maxStepPx.coerceAtLeast(1)).coerceIn(0, 1)
            recentMoveAtNanos = ASystem.nanoTime()
            if actualLen > dp(value: 0.4) {
                recentMoveDx = moveDx
                recentMoveDy = moveDy
            }

            _ = courtView.moveOneOnOneHumanByTouch(dx: moveDx, dy: moveDy)
            if humanHasBall && !reboundActive {
                let spin = circularGesture.move(dx: rawDx, dy: rawDy, now: ASystemClock.elapsedRealtime())
                if spin != 0 {
                    _ = courtView.oneOnOneHumanSpin(directionSign: spin.toFloat())
                    statusText.setText(res: R.string.minik_swish_one_on_one_spin)
                } else {
                    detectCrossoverGesture(rawDx: rawDx)
                }
                detectHesitationGesture(rawDy: rawDy)
            }

            schedulePressToAimShot()
            return true

        case AMotionEvent.ACTION_POINTER_UP:
            let pointerId = event.getPointerId(event.actionIndex)
            if pointerId == movementPointerId {
                movementPointerId = AMotionEvent.INVALID_POINTER_ID
                moveTouchActive = false
                cancelPressToAimShot()
            }
            return true

        case AMotionEvent.ACTION_UP, AMotionEvent.ACTION_CANCEL:
            cancelPressToAimShot()
            let wasTap = !tapMoved && event.actionMasked == AMotionEvent.ACTION_UP
            movementPointerId = AMotionEvent.INVALID_POINTER_ID
            shotHoldPointerId = AMotionEvent.INVALID_POINTER_ID
            dualTouchShotActive = false
            moveTouchActive = false
            if wasTap {
                if humanHasBall && !reboundActive && !shotInProgress && !aiming {
                    handleLiveDribbleTapForPumpFake()
                } else if !humanHasBall {
                    performContextTapAction()
                }
            }
            return true

        default:
            break
        }

        return true
    }

    func beginDualTouchShotHold(pointerId: Int) {
        if pointerId == AMotionEvent.INVALID_POINTER_ID || ended || !humanHasBall || reboundActive ||
            shotInProgress || aiming || humanDribblePickedUp { return }

        cancelPressToAimShot()
        shotHoldPointerId = pointerId
        dualTouchShotActive = true

        // recentMoveDx/recentMoveDy were updated by the movement finger immediately before this
        // press. pickUpHumanDribble() therefore converts the live run into the correct moving
        // jumper / layup / dunk candidate instead of requiring the player to stop first.
        pickUpHumanDribble()
        if humanDribblePickedUp && aiming {
            pressTurnedIntoShotHold = true
            moveTouchActive = false
        } else {
            shotHoldPointerId = AMotionEvent.INVALID_POINTER_ID
            dualTouchShotActive = false
        }
    }

    func handleDualTouchShotGesture(event: AMotionEvent) -> Bool {
        switch event.actionMasked {
        case AMotionEvent.ACTION_MOVE:
            // The shot meter advances on its own. Movement-pointer velocity was captured at the
            // gather; continuing to drag now must not make the shooter skate across the court.
            return true

        case AMotionEvent.ACTION_POINTER_UP, AMotionEvent.ACTION_UP:
            let pointerId = event.getPointerId(event.actionIndex)
            if pointerId == movementPointerId {
                movementPointerId = AMotionEvent.INVALID_POINTER_ID
            }
            if pointerId == shotHoldPointerId {
                shotHoldPointerId = AMotionEvent.INVALID_POINTER_ID
                dualTouchShotActive = false
                pressTurnedIntoShotHold = false
                releaseJumpShotNow()
            }
            return true

        case AMotionEvent.ACTION_CANCEL:
            movementPointerId = AMotionEvent.INVALID_POINTER_ID
            shotHoldPointerId = AMotionEvent.INVALID_POINTER_ID
            dualTouchShotActive = false
            moveTouchActive = false
            // ACTION_CANCEL should never leave a gathered possession frozen: let the ball go now.
            releaseJumpShotNow()
            return true

        default:
            break
        }
        return true
    }

    func schedulePressToAimShot() {
        cancelPressToAimShot()
        if !humanHasBall || reboundActive || shotInProgress || aiming ||
            possessionQuestionActive || checkTransitionActive { return }

        let action = ARunnable { [weak self] in
            guard let self = self else { return }
            self.pressToAimRunnable = nil
            if !self.isAdded || self.ended || !self.moveTouchActive || !self.humanHasBall ||
                self.reboundActive || self.shotInProgress || self.aiming { return }

            self.pickUpHumanDribble()
            if self.humanDribblePickedUp && self.aiming {
                self.pressTurnedIntoShotHold = true
                self.moveTouchActive = false
            }
        }
        pressToAimRunnable = action
        handler.postDelayed(action, Self.PRESS_TO_AIM_START_MS)
    }

    func cancelPressToAimShot() {
        if let r = pressToAimRunnable { handler.removeCallbacks(r) }
        pressToAimRunnable = nil
    }

    func resetTouchPointerState() {
        cancelPressToAimShot()
        movementPointerId = AMotionEvent.INVALID_POINTER_ID
        shotHoldPointerId = AMotionEvent.INVALID_POINTER_ID
        dualTouchShotActive = false
        moveTouchActive = false
        pressTurnedIntoShotHold = false
        suppressHeldReleaseOnNextUp = false
        lastDribbleFakeTapNanos = 0
    }

    // MARK: - Live-dribble pump fake (L773-834)

    /**
     * Easy-to-remember pump fake: DOUBLE TAP while live-dribbling.
     *
     * Shooting itself remains press/hold/release. A single offensive tap therefore has no
     * basketball side effect; only the second tap inside the short window commits the fake.
     */
    func handleLiveDribbleTapForPumpFake() {
        if ended || !humanHasBall || reboundActive || shotInProgress || aiming { return }

        let now = ASystem.nanoTime()
        let gapMs: Int64 =
            lastDribbleFakeTapNanos == 0 ? Int64.max
            : (now - lastDribbleFakeTapNanos) / 1_000_000

        if gapMs <= Self.HELD_DOUBLE_TAP_MAX_GAP_MS {
            lastDribbleFakeTapNanos = 0
            performLiveDribblePumpFake()
        } else {
            lastDribbleFakeTapNanos = now
        }
    }

    func performLiveDribblePumpFake() {
        if ended || !humanHasBall || reboundActive || shotInProgress || aiming { return }
        if !courtView.prepareOneOnOneHumanShot(showArc: false) { return }

        humanDribblePickedUp = true
        aiming = true
        phase = Phase.SHOT_GATHER
        heldReleaseCommitted = false
        heldFinish = TripleShotCourtView.OneOnOneDriveFinish.JUMPER
        pendingHeldShotChancePercent = 0
        lockedShotChancePercent = 0

        let botBites = shouldBotBiteOnCurrentGather()
        recordHumanShotDecision(fake: true)
        courtView.setOneOnOneBotContestAllowed(allowed: botBites)
        if botBites { _ = courtView.oneOnOneBotBiteOnPumpFake() }
        courtView.setOneOnOneHumanHeldMotion(high: nil)
        courtView.setPullBack(normalized: Self.HOLD_FAKE_SET_PULL)
        statusText.setText(res: R.string.minik_swish_one_on_one_fake_rising)

        handler.postDelayed({ [weak self] in
            guard let self = self else { return }
            if !self.isAdded || self.ended || !self.humanHasBall || self.shotInProgress { return }

            self.courtView.oneOnOnePumpFakeCycle()
            self.courtView.cancelOneOnOneHumanAim(pumpFake: true)
            self.courtView.setOneOnOneBotContestAllowed(allowed: false)
            self.courtView.setOneOnOneHumanHeldMotion(high: nil)

            self.humanDribblePickedUp = false
            self.aiming = false
            self.heldReleaseCommitted = false
            self.heldFinish = TripleShotCourtView.OneOnOneDriveFinish.JUMPER
            self.phase = Phase.LIVE_OFFENSE
            self.statusText.setText(res: R.string.minik_swish_one_on_one_fake_success)
            self.sensor.prepareForMovement()
            self.updateControls()
        }, Self.HOLD_FAKE_UP_MS)
    }

    // L836-846 handleQuickShotTouch (dead): not ported.

    // MARK: - Picked-up aim touches (L848-874)

    /**
     * After the press the shooter is already going up. Dragging does nothing (the direction of the jump came
     * from the run before the press); letting go throws the ball at once (owner item 6: aim, stop, throw).
     */
    func handlePickedUpAimTouch(event: AMotionEvent) {
        switch event.actionMasked {
        case AMotionEvent.ACTION_DOWN:
            tapDownX = event.x
            tapDownY = event.y

        case AMotionEvent.ACTION_UP:
            pressTurnedIntoShotHold = false
            if suppressHeldReleaseOnNextUp {
                suppressHeldReleaseOnNextUp = false
                return
            }
            releaseJumpShotNow()

        case AMotionEvent.ACTION_CANCEL:
            pressTurnedIntoShotHold = false
            suppressHeldReleaseOnNextUp = false
            releaseJumpShotNow()

        default:
            break
        }
    }

    // MARK: - The shot press (L876-959)

    /**
     * The shot press (owner items 6 and 7). The run at this moment decides the shot: standing = jump shot in
     * place; running at the basket = layup (two steps) or, close, free and able, a dunk; running away =
     * fadeaway; any other run = a jump that drifts that way. A jump shot jumps right after a short gather and
     * is thrown the moment the finger lets go; still holding at the landing throws it anyway ("too late").
     */
    func pickUpHumanDribble() {
        if ended || !humanHasBall || reboundActive || shotInProgress || aiming ||
            humanDribblePickedUp { return }

        let plan = courtView.planOneOnOneHumanShot(dunkAbility: effectiveDunkAbility(profile: humanProfile))
        if !courtView.prepareOneOnOneHumanShot(showArc: false) { return }

        shotPlan = plan
        switch plan.kind {
        case .LAYUP: heldFinish = TripleShotCourtView.OneOnOneDriveFinish.LAYUP
        case .DUNK: heldFinish = TripleShotCourtView.OneOnOneDriveFinish.DUNK
        default: heldFinish = TripleShotCourtView.OneOnOneDriveFinish.JUMPER
        }
        // Three points or two is decided where the feet leave the floor.
        shotZoneAtTakeoff = courtView.currentHumanShotZone()
        shotPressNanos = ASystem.nanoTime()
        humanDribblePickedUp = true
        aiming = true
        phase = Phase.SHOT_GATHER
        heldShotFineAim = 0
        heldShotPull = Self.HOLD_VISUAL_LOW_PULL
        heldAimTouched = false
        heldReleaseCommitted = false
        shotEscapeUsed = false
        pendingHeldShotChancePercent = 0
        lockedShotChancePercent = 0
        lastHeldTapNanos = 0
        if let r = pendingHeldSingleTap { handler.removeCallbacks(r) }
        pendingHeldSingleTap = nil
        cancelShotReleaseTimer()
        hideShotResult()

        courtView.setFineAim(normalized: 0)
        courtView.setPullBack(normalized: heldShotPull)
        courtView.setOneOnOneBotContestAllowed(allowed: false)
        courtView.setOneOnOneHumanHeldMotion(high: nil)
        let untilMs = courtView.beginOneOnOneHumanShotMotion(plan: plan)
        ALog.i(
            "TRIPLE_PLAY",
            "humanShot plan=\(plan.kind.name) steps=\(plan.steps) drift=\(javaString(plan.driftX)),\(javaString(plan.driftZ)) " +
                "zone=\(shotZoneAtTakeoff.name) distM=\(javaString(courtView.oneOnOneDistanceToBasketM(human: true))) " +
                "lineM=\(javaString(courtView.oneOnOneThreeLineM(human: true)))"
        )

        switch heldFinish {
        case .JUMPER:
            let jumperText: AStringRes
            switch plan.kind {
            case .FADEAWAY: jumperText = R.string.minik_swish_one_on_one_fadeaway
            case .DRIFT_JUMPER: jumperText = R.string.minik_swish_one_on_one_side_step
            default: jumperText = R.string.minik_swish_one_on_one_gathered
            }
            statusText.setText(res: jumperText)
            startReleaseMeter()
            scheduleShotRelease(delayMs: untilMs) { [weak self] in self?.releaseJumpShotNow() }

        case .LAYUP:
            statusText.setText(res: R.string.minik_swish_one_on_one_layup)
            // Gather on the steps, ball up on the way to the rim, out of the hand at the top.
            let takeoffMs = Int64(plan.steps) * OneOnOneShotPlan.LAYUP_STEP_MS
            handler.postDelayed({ [weak self] in
                guard let self = self else { return }
                if !self.isAdded || self.ended || !self.humanDribblePickedUp || !self.aiming || self.shotInProgress { return }
                self.heldShotPull = Self.HOLD_RELEASE_SET_PULL
                self.courtView.setPullBack(normalized: self.heldShotPull)
            }, takeoffMs)
            scheduleShotRelease(delayMs: untilMs) { [weak self] in
                self?.releaseFinishNow(finish: TripleShotCourtView.OneOnOneDriveFinish.LAYUP)
            }

        case .DUNK:
            statusText.setText(res: R.string.minik_swish_one_on_one_dunk)
            scheduleShotRelease(delayMs: untilMs) { [weak self] in
                self?.releaseFinishNow(finish: TripleShotCourtView.OneOnOneDriveFinish.DUNK)
            }
        }
        updateControls()
    }

    // MARK: - Release timer, jump-shot release, layup / dunk release (L961-1060)

    func scheduleShotRelease(delayMs: Int64, action: @escaping () -> Void) {
        cancelShotReleaseTimer()
        let runnable = ARunnable { [weak self] in
            guard let self = self else { return }
            self.shotReleaseRunnable = nil
            if !self.isAdded || self.ended || !self.humanDribblePickedUp || !self.aiming || self.shotInProgress { return }
            action()
        }
        shotReleaseRunnable = runnable
        handler.postDelayed(runnable, delayMs.coerceAtLeast(0))
    }

    func cancelShotReleaseTimer() {
        if let r = shotReleaseRunnable { handler.removeCallbacks(r) }
        shotReleaseRunnable = nil
    }

    /** Letting go of a jump shot (or still holding at the landing): judge the timing and throw at once. */
    func releaseJumpShotNow() {
        if !isAdded || ended || !humanDribblePickedUp || !aiming || shotInProgress || heldReleaseCommitted ||
            heldFinish != TripleShotCourtView.OneOnOneDriveFinish.JUMPER { return }
        heldReleaseCommitted = true
        cancelShotReleaseTimer()
        let jumping = humanProfile.ratings.jumping
        let heldMs =
            ((ASystem.nanoTime() &- shotPressNanos) / 1_000_000).coerceIn(0, ShotRelease.landMs(jumping: jumping))
        let judgement = ShotRelease.judge(
            heldMs: heldMs,
            jumping: jumping,
            shooting: humanProfile.ratings.shootingFor(zone: shotZoneAtTakeoff)
        )
        let chance = ShotRelease.chance(basePercent: humanBaseChance(finish: heldFinish), judgement: judgement)
        stopReleaseMeter()
        let timingWord = getString(timingWordRes(timing: judgement.timing))
        let word: String
        if shotPlan?.kind == OneOnOneShotPlan.Kind.FADEAWAY {
            // Kotlin's separator: U+00B7 MIDDLE DOT between two spaces.
            word = getString(R.string.minik_swish_finish_fadeaway) + " \u{00B7} " + timingWord
        } else {
            word = timingWord
        }
        showShotResult(chancePercent: chance, word: word, color: timingColor(timing: judgement.timing))
        ALog.i(
            "TRIPLE_PLAY",
            "humanRelease heldMs=\(heldMs) timing=\(judgement.timing.name) factor=\(javaString(judgement.factor)) chance=\(chance)"
        )
        courtView.setOneOnOneBotContestAllowed(allowed: shouldBotJumpOnRealShot())
        recordHumanShotDecision(fake: false)
        heldShotPull = kmax(heldShotPull, Self.HOLD_RELEASE_SET_PULL)
        releaseHumanShot(
            skill: ShotSkill(aimError: 0, powerError: 0, arcError: 0, rawPeakGyro: 0, rawReleasePitchDeg: 0),
            pullBack01: heldShotPull.coerceIn(0.22, 1.12),
            releaseMs: heldMs,
            movingEscape: false,
            shotChancePercent: chance,
            finish: TripleShotCourtView.OneOnOneDriveFinish.JUMPER,
            zone: shotZoneAtTakeoff
        )
    }

    /** A layup lets go at the top of its jump, a dunk at take-off: no timing, the % is the finish's own. */
    func releaseFinishNow(finish: TripleShotCourtView.OneOnOneDriveFinish) {
        if !isAdded || ended || !humanDribblePickedUp || !aiming || shotInProgress || heldReleaseCommitted { return }
        heldReleaseCommitted = true
        cancelShotReleaseTimer()
        stopReleaseMeter()
        let zone = courtView.currentHumanShotZone()
        let chance = humanBaseChance(finish: finish).toInt().coerceIn(Self.MIN_SHOT_CHANCE_PERCENT, Self.MAX_SHOT_CHANCE_PERCENT)
        showShotResult(
            chancePercent: chance,
            word: getString(
                finish == TripleShotCourtView.OneOnOneDriveFinish.DUNK
                    ? R.string.minik_swish_finish_dunk
                    : R.string.minik_swish_finish_layup
            ),
            color: AColor.rgb(8, 126, 112)
        )
        ALog.i("TRIPLE_PLAY", "humanFinish=\(finish.name) chance=\(chance) zone=\(zone.name)")
        courtView.setOneOnOneBotContestAllowed(
            allowed: finish == TripleShotCourtView.OneOnOneDriveFinish.LAYUP && shouldBotJumpOnRealShot()
        )
        recordHumanShotDecision(fake: false)
        releaseHumanShot(
            skill: ShotSkill(aimError: 0, powerError: 0, arcError: 0, rawPeakGyro: 0, rawReleasePitchDeg: 0),
            pullBack01: Self.HOLD_RELEASE_SET_PULL,
            releaseMs: 0,
            movingEscape: false,
            shotChancePercent: chance,
            finish: finish,
            zone: zone
        )
    }

    func timingWordRes(timing: ShotRelease.Timing) -> AStringRes {
        switch timing {
        case .PERFECT: return R.string.minik_swish_release_perfect
        case .EARLY: return R.string.minik_swish_release_early
        case .LATE: return R.string.minik_swish_release_late
        case .TOO_EARLY: return R.string.minik_swish_release_too_early
        case .TOO_LATE: return R.string.minik_swish_release_too_late
        }
    }

    func timingColor(timing: ShotRelease.Timing) -> Int {
        switch timing {
        case .PERFECT: return AColor.rgb(24, 150, 74)
        case .EARLY, .LATE: return AColor.rgb(196, 122, 0)
        case .TOO_EARLY, .TOO_LATE: return AColor.rgb(206, 48, 48)
        }
    }

    // MARK: - Release meter and the big % card (L1062-1120)

    /** Release meter while the jump shot is held: fills from the gather to the landing, green = the top. */
    func startReleaseMeter() {
        stopReleaseMeter()
        let jumping = humanProfile.ratings.jumping
        let band = ShotRelease.perfectBand01(jumping: jumping, shooting: humanProfile.ratings.shootingFor(zone: shotZoneAtTakeoff))
        releaseMeter.setBand(start01: band.0, end01: band.1)
        releaseMeter.setProgress(value01: 0)
        shotMeterCard.visibility = AView.VISIBLE
        // `lateinit var tick: Runnable; tick = Runnable { ...; handler.postDelayed(tick, ...) }`
        let tick = ARunnable(withSelf: { [weak self] tick in
            guard let self = self else { return }
            if !self.isAdded || self.ended || !self.aiming || self.shotInProgress || self.heldReleaseCommitted {
                if self.releaseMeterRunnable === tick { self.releaseMeterRunnable = nil }
                return
            }
            let heldMs = (ASystem.nanoTime() &- self.shotPressNanos) / 1_000_000
            self.releaseMeter.setProgress(value01: ShotRelease.meter01(heldMs: heldMs, jumping: jumping))
            // The body follows the same clock: knees bend in the gather, the ball rises to the set point
            // on the way up and stays there at the top.
            let apex = ShotRelease.apexMs(jumping: jumping)
            let pull: Float
            if heldMs < ShotRelease.GATHER_MS {
                pull = Self.HOLD_VISUAL_LOW_PULL
            } else if heldMs < apex {
                pull = Self.HOLD_VISUAL_MID_PULL_START +
                    (Self.HOLD_RELEASE_SET_PULL - Self.HOLD_VISUAL_MID_PULL_START) *
                    ((heldMs - ShotRelease.GATHER_MS).toFloat() / (apex - ShotRelease.GATHER_MS).toFloat())
            } else {
                pull = Self.HOLD_RELEASE_SET_PULL
            }
            self.heldShotPull = pull.coerceIn(0.02, 0.82)
            self.courtView.setPullBack(normalized: self.heldShotPull)
            self.courtView.oneOnOneAdvanceBotDefenseDuringGather()
            self.handler.postDelayed(tick, Self.RELEASE_METER_TICK_MS)
        })
        releaseMeterRunnable = tick
        handler.post(tick)
    }

    func stopReleaseMeter() {
        if let r = releaseMeterRunnable { handler.removeCallbacks(r) }
        releaseMeterRunnable = nil
        if shotMeterCard != nil { shotMeterCard.visibility = AView.GONE }
    }

    /** The make chance, big, from the moment the ball leaves the hand until after its flight. */
    func showShotResult(chancePercent: Int, word: String, color: Int) {
        if shotResultCard == nil { return }
        shotMeterCard.visibility = AView.GONE
        shotResultPercent.text = getString(R.string.minik_swish_release_percent, chancePercent)
        shotResultWord.text = word
        shotResultWord.setTextColor(color)
        shotResultCard.strokeColor = color
        shotResultCard.visibility = AView.VISIBLE
        handler.removeCallbacks(hideShotResultRunnable)
        handler.postDelayed(hideShotResultRunnable, Self.SHOT_RESULT_VISIBLE_MS)
    }

    func hideShotResult() {
        handler.removeCallbacks(hideShotResultRunnable)
        if shotResultCard != nil { shotResultCard.visibility = AView.GONE }
    }

    // MARK: - Shot-chance model (L1122-1224)

    /**
     * The make chance before the timing: distance/zone and finish, the defender's contest, the ratings and
     * the movement (the old "hold longer = better" readiness is gone; timing now does that job).
     * A fadeaway moves away from the hand (smaller contest) but is a little harder; a drifting jump shot
     * costs a little.
     */
    func humanBaseChance(finish: TripleShotCourtView.OneOnOneDriveFinish) -> Float {
        let base = baseShotChance(profile: humanProfile, zone: shotZoneAtTakeoff, finish: finish)
        let plan = shotPlan
        let contest01 = courtView.oneOnOneHumanShotContest01()
        let offense01 = humanProfile.ratings.offense.toFloat() / Float(100)
        let fadeaway = plan?.kind == OneOnOneShotPlan.Kind.FADEAWAY
        let contestPenalty =
            contest01 * (Float(41) - offense01 * Float(11)) * botDefense.shotContestPenaltyScale *
                (fadeaway ? Self.FADEAWAY_CONTEST_SCALE : Float(1))
        let drift: Float = plan.map { khypot($0.driftX, $0.driftZ) } ?? 0
        let agility01 = humanProfile.ratings.agility.toFloat() / Float(100)
        let movementPenalty: Float
        if finish != TripleShotCourtView.OneOnOneDriveFinish.JUMPER {
            movementPenalty = 0
        } else if plan?.kind == OneOnOneShotPlan.Kind.DRIFT_JUMPER {
            movementPenalty =
                ((drift - OneOnOneShotPlan.DRIFT_MIN_M) / OneOnOneShotPlan.DRIFT_EXTRA_M).coerceIn(0, 1) *
                    (Float(6) - agility01 * Float(2.5)) + Float(1.5)
        } else if fadeaway {
            movementPenalty = Self.FADEAWAY_DIFFICULTY_PENALTY
        } else {
            movementPenalty = 0
        }
        return (base - contestPenalty - movementPenalty)
            .coerceIn(Self.MIN_SHOT_CHANCE_PERCENT.toFloat(), Self.MAX_SHOT_CHANCE_PERCENT.toFloat())
    }

    func stopShotMeterUpdates(hide: Bool) {
        if let r = releaseMeterRunnable { handler.removeCallbacks(r) }
        releaseMeterRunnable = nil
        if hide && shotMeterCard != nil { shotMeterCard.visibility = AView.GONE }
    }

    /** Possession changes stop the meter and any pending automatic release; the % card times out itself. */
    func hideShotMeter() {
        stopShotMeterUpdates(hide: true)
        cancelShotReleaseTimer()
        shotMeterStartedAtNanos = 0
        currentShotChancePercent = 0
        pendingHeldShotChancePercent = 0
        lockedShotChancePercent = 0
    }

    func calculateBotShotChance(
        zone: ShotZone,
        finish: TripleShotCourtView.OneOnOneDriveFinish
    ) -> Int {
        let base = baseShotChance(profile: botProfile, zone: zone, finish: finish)
        let contest01 = courtView.oneOnOneBotShotContest01()
        let offense01 = botProfile.ratings.offense.toFloat() / Float(100)
        let contestPenalty = contest01 * (Float(42) - offense01 * Float(10))
        let jumperPenalty: Float =
            finish == TripleShotCourtView.OneOnOneDriveFinish.JUMPER ? Self.BOT_JUMPER_FLOW_PENALTY : 0
        let raw = (base - contestPenalty - jumperPenalty).toInt()

        // If the defender has genuinely abandoned the rim, a close finish should feel like the
        // punishment it is in basketball. This is not a free score: a real late block can still
        // change the physical ball. Consecutive open misses raise the floor further.
        let openFinishFloor: Int
        if contest01 <= Float(0.10) {
            switch finish {
            case .DUNK:
                openFinishFloor = botConsecutiveMisses >= 2 ? 99 : 98
            case .LAYUP:
                openFinishFloor = botConsecutiveMisses >= 2 ? 98 : 95
            case .JUMPER:
                openFinishFloor = 0
            }
        } else {
            openFinishFloor = 0
        }

        let botMaxChance: Int =
            (contest01 <= Float(0.10) && finish != TripleShotCourtView.OneOnOneDriveFinish.JUMPER)
                ? Self.BOT_OPEN_FINISH_MAX_CHANCE_PERCENT
                : Self.MAX_SHOT_CHANCE_PERCENT

        return max(raw, openFinishFloor)
            .coerceIn(Self.MIN_SHOT_CHANCE_PERCENT, botMaxChance)
    }

    func baseShotChance(
        profile: TripleShotCharacterProfile,
        zone: ShotZone,
        finish: TripleShotCourtView.OneOnOneDriveFinish
    ) -> Float {
        switch finish {
        case .DUNK:
            return Float(70) + profile.ratings.dunking.toFloat() * Float(0.28)
        case .LAYUP:
            return Float(60) + profile.ratings.inside.toFloat() * Float(0.34)
        case .JUMPER:
            switch zone {
            case .INSIDE: return Float(48) + profile.ratings.inside.toFloat() * Float(0.44)
            case .MID_RANGE: return Float(38) + profile.ratings.midRange.toFloat() * Float(0.46)
            case .THREE_POINT: return Float(28) + profile.ratings.threePoint.toFloat() * Float(0.49)
            }
        }
    }

    // MARK: - Seeded make/miss translation (L1226-1301)

    /**
     * The displayed percentage is real. We roll once, then translate that decision back into the
     * existing physical ball engine: makes get a very clean launch; misses get a believable small
     * left/right or long/short error. Physical blocks can still turn a good roll into a miss.
     */
    func chanceDrivenSkill(
        baseSkill: ShotSkill,
        chancePercent: Int,
        sequence: Int64,
        salt: Int64,
        zone: ShotZone,
        finish: TripleShotCourtView.OneOnOneDriveFinish
    ) -> ShotSkill {
        let chance = chancePercent.coerceIn(Self.MIN_SHOT_CHANCE_PERCENT, Self.MAX_SHOT_CHANCE_PERCENT)
        // Kotlin `seed xor (sequence * salt) xor chance.toLong().shl(17)` (Long multiply wraps).
        let random = KotlinRandom(seed: seed ^ (sequence &* salt) ^ (chance.toLong() &<< 17))
        let madeRoll = random.nextInt(100) < chance

        if madeRoll {
            // Once the visible percentage roll says "make", send a true centre-line release.
            // A real defender hand may still block it; otherwise the physical shot should score.
            return baseSkill.copy(
                aimError: 0,
                powerError: 0,
                arcError: 0,
                rawPeakGyro: 0,
                rawReleasePitchDeg: 0
            )
        } else {
            let direction: Float = random.nextBoolean() ? 1 : -1

            /*
             * A miss should LOOK like a miss: inside/mid misses target the physical rim edge on
             * purpose (the rim is ~0.73 aim units from centre); long misses can be rim-outs or clear
             * long/short misses.
             */
            let rimTarget: Float
            switch finish {
            case .DUNK:
                rimTarget = direction * (Float(0.70) + random.nextFloat() * Float(0.05))
            case .LAYUP:
                rimTarget = direction * (Float(0.69) + random.nextFloat() * Float(0.07))
            case .JUMPER:
                switch zone {
                case .INSIDE: rimTarget = direction * (Float(0.70) + random.nextFloat() * Float(0.08))
                case .MID_RANGE: rimTarget = direction * (Float(0.72) + random.nextFloat() * Float(0.11))
                case .THREE_POINT: rimTarget = direction * (Float(0.74) + random.nextFloat() * Float(0.18))
                }
            }

            // Short-circuit: the extra nextFloat() is drawn only for three-point jumpers.
            let useLongShortMiss =
                zone == ShotZone.THREE_POINT &&
                    finish == TripleShotCourtView.OneOnOneDriveFinish.JUMPER &&
                    random.nextFloat() < Float(0.28)
            // Each branch draws nextBoolean() (the sign) before nextFloat() (the magnitude), left to right.
            let powerMiss: Float
            if useLongShortMiss {
                let sign: Float = random.nextBoolean() ? 1 : -1
                powerMiss = sign * (Float(0.050) + random.nextFloat() * Float(0.035))
            } else if finish != TripleShotCourtView.OneOnOneDriveFinish.JUMPER {
                // Close misses should not produce the same canned rebound every time.
                let sign: Float = random.nextBoolean() ? 1 : -1
                powerMiss = sign * (Float(0.010) + random.nextFloat() * Float(0.020))
            } else {
                let sign: Float = random.nextBoolean() ? 1 : -1
                powerMiss = sign * (Float(0.006) + random.nextFloat() * Float(0.012))
            }

            return baseSkill.copy(
                aimError: useLongShortMiss ? direction * Float(0.34) : rimTarget,
                powerError: powerMiss,
                arcError: 0,
                rawPeakGyro: 0,
                rawReleasePitchDeg: 0
            )
        }
    }

    // MARK: - Fake history and bot reads (L1303-1382)

    func recordHumanShotDecision(fake: Bool) {
        recentHumanShotFakes.append(fake)
        while recentHumanShotFakes.count > 3 { recentHumanShotFakes.remove(at: 0) }
    }

    /**
     * The bot learns only the last few gathers, like a defender reading tendencies rather than
     * cheating. Repeated fakes make the next jump less likely; repeated real shots make it more
     * likely. Mixed history stays genuinely uncertain.
     */
    func shouldBotBiteOnCurrentGather() -> Bool {
        let fakeRate: Float =
            recentHumanShotFakes.isEmpty ? 0.34
            : recentHumanShotFakes.filter { $0 }.count.toFloat() / recentHumanShotFakes.count.toFloat()
        let aggression01 = botProfile.tendencies.blockAggression.toFloat() / Float(100)
        let fakeCraft =
            (humanProfile.ratings.offense.toFloat() * Float(0.62) +
                humanProfile.ratings.ballHandling.toFloat() * Float(0.38)) / Float(100)
        let defenderDiscipline =
            (botProfile.ratings.defense.toFloat() * Float(0.68) +
                botProfile.ratings.agility.toFloat() * Float(0.32)) / Float(100)
        let skillEdge = (fakeCraft - defenderDiscipline).coerceIn(-0.65, 0.65)
        let base = Float(0.56) + aggression01 * Float(0.22)
        let learned = base + (Float(0.34) - fakeRate) * Float(0.72) + skillEdge * Float(0.22)
        // An easier defender is less disciplined, so a fake fools it more often (TOUGH = original).
        let chance = botDefense.fakeBiteChance(baseChance: learned.coerceIn(0.12, 0.94))
        // Kotlin `seed xor (shotSequence + 1L) * SALT xor recentHumanShotFakes.hashCode().toLong()`.
        let r = KotlinRandom(
            seed: seed ^ ((shotSequence &+ 1) &* Self.BOT_FAKE_READ_SEED_SALT) ^
                recentHumanShotFakes.javaHashCode.toLong()
        )
        return r.nextFloat() < chance
    }

    /**
     * A close defender may contest every shot positionally, but a physical BLOCK requires a real
     * jump decision. Blocking/Agility/Defense and block aggression affect that decision; recent
     * pump fakes make a disciplined defender less eager to leave the floor.
     */
    func shouldBotJumpOnRealShot() -> Bool {
        let pressure01 = courtView.oneOnOneHumanShotContest01()
        if pressure01 < Float(0.16) { return false }

        let block01 = botProfile.ratings.blocking.coerceIn(0, 100).toFloat() / Float(100)
        let agility01 = botProfile.ratings.agility.coerceIn(0, 100).toFloat() / Float(100)
        let defense01 = botProfile.ratings.defense.coerceIn(0, 100).toFloat() / Float(100)
        let aggression01 = botProfile.tendencies.blockAggression.coerceIn(0, 100).toFloat() / Float(100)
        let fakeRate: Float =
            recentHumanShotFakes.isEmpty ? 0.30
            : recentHumanShotFakes.filter { $0 }.count.toFloat() / recentHumanShotFakes.count.toFloat()
        let realRate = Float(1) - fakeRate

        // `0.05f + block01 * 0.25f + ... + realRate * 0.08f - fakeRate * 0.17f`, summed left to right.
        var rawReadChance = Float(0.05) + block01 * Float(0.25)
        rawReadChance = rawReadChance + agility01 * Float(0.08)
        rawReadChance = rawReadChance + defense01 * Float(0.07)
        rawReadChance = rawReadChance + aggression01 * Float(0.15)
        rawReadChance = rawReadChance + pressure01 * Float(0.27)
        rawReadChance = rawReadChance + realRate * Float(0.08)
        rawReadChance = rawReadChance - fakeRate * Float(0.17)

        // Sweet spot: a close defender should visibly challenge some real shots, but "close" must
        // never mean an automatic block. The floor controls jump ATTEMPTS only.
        let pressureFloor: Float
        if pressure01 >= Float(0.72) {
            pressureFloor = 0.54
        } else if pressure01 >= Float(0.48) {
            pressureFloor = 0.38
        } else if pressure01 >= Float(0.28) {
            pressureFloor = 0.23
        } else {
            pressureFloor = 0.07
        }
        // An easier defender leaves the floor for real shots less often (TOUGH x1 = original).
        let readChance =
            kmax(rawReadChance, pressureFloor).coerceIn(0.07, 0.74) * botDefense.realShotJumpScale

        let r = KotlinRandom(
            seed: seed ^ ((shotSequence &+ 1) &* Self.BOT_REAL_SHOT_READ_SEED_SALT) ^
                recentHumanShotFakes.javaHashCode.toLong()
        )
        return r.nextFloat() < readChance
    }

    // L1384-1391 setQuickShotBasePull / applyQuickShotPull and L1394-1432 handleTapCandidate (dead): not ported.

    // MARK: - Defensive taps (L1434-1472)

    /**
     * Context tap is defensive-first. On offense, shooting belongs to the primary press/hold/release
     * gesture; a second finger is only meaningful after the dribble has already been gathered, where
     * it becomes a pump fake.
     */
    func performContextTapAction() {
        if ended || possessionQuestionActive { return }

        if humanHasBall && humanDribblePickedUp && aiming {
            // Already rising into the shot: only letting go of the press matters now.
        } else if quickShotActive {
            // convertQuickShotToPumpFake(): quickShotActive is never set (spec 15 section 3.9), not ported.
        } else if !humanHasBall && reboundActive {
            if courtView.oneOnOneHumanJumpOrReboundAttempt(allowBlock: false) {
                statusText.setText(res: R.string.minik_swish_one_on_one_rebound_jump)
            }
        } else if !humanHasBall && shotInProgress && courtView.oneOnOneHumanShouldAttemptBlock() {
            if courtView.oneOnOneHumanBlockAttempt() {
                statusText.setText(res: R.string.minik_swish_one_on_one_block_timing)
            }
        } else if !humanHasBall && shotInProgress {
            if courtView.oneOnOneHumanJumpOrReboundAttempt(allowBlock: false) {
                statusText.setText(res: R.string.minik_swish_one_on_one_rebound_jump)
            }
        } else if !humanHasBall {
            // Reach now, or run to the ball and reach when close enough; the court view reports what happened.
            _ = courtView.oneOnOneHumanStealTap()
        }
    }

    // L1474-1518 convertQuickShotToPumpFake (dead): not ported.

    // MARK: - Momentum and dribble-move detectors (L1520-1561)

    func currentRecentMovementIntensity() -> Float {
        if recentMoveAtNanos == 0 { return 0 }
        let ageMs = (ASystem.nanoTime() - recentMoveAtNanos) / 1_000_000
        if ageMs >= Self.RECENT_MOVE_DECAY_MS { return 0 }
        // Preserve the last drive through the tap/double-tap recognition window.
        let remaining: Float =
            ageMs <= 300 ? 1
            : Float(1) - (ageMs - 300).toFloat() / (Self.RECENT_MOVE_DECAY_MS - 300).toFloat()
        return (recentMoveIntensity01 * remaining).coerceIn(0, 1)
    }

    /// Kotlin `private val circularGesture by lazy { CircularDribbleGesture(dp(14f)) }`.
    lazy var circularGesture = CircularDribbleGesture(minimumRadius: dp(value: 14))
    /// Kotlin `private val dribbleGesture by lazy { DribbleGesture(dp(18f)) }`.
    lazy var dribbleGesture = DribbleGesture(legDistance: dp(value: 18))

    func detectCrossoverGesture(rawDx: Float) {
        let sign = dribbleGesture.move(dx: rawDx, now: ASystemClock.elapsedRealtime())
        if sign == 0 { return }
        courtView.oneOnOneHumanCrossover(directionSign: sign.toFloat())
        statusText.setText(res: R.string.minik_swish_one_on_one_crossover)
    }

    /** Forward burst followed quickly by retreat = hesitation / step-back setup. */
    func detectHesitationGesture(rawDy: Float) {
        if abs(rawDy) < dp(value: Self.HESITATION_MIN_SEGMENT_DP) { return }
        let now = ASystem.nanoTime()
        if verticalGestureStartedAtNanos == 0 ||
            now - verticalGestureStartedAtNanos > Self.HESITATION_GESTURE_WINDOW_MS * 1_000_000 {
            verticalGestureStartedAtNanos = now
            lastVerticalMoveSign = 0
            verticalDirectionChanges = 0
        }

        let sign = rawDy < 0 ? -1 : 1
        if lastVerticalMoveSign != 0 && sign != lastVerticalMoveSign {
            verticalDirectionChanges += 1
        }
        // Only reward a real drive -> retreat change, not ordinary vertical jitter.
        if lastVerticalMoveSign < 0 && sign > 0 && verticalDirectionChanges >= 1 {
            courtView.oneOnOneHumanHesitation()
            statusText.setText(res: R.string.minik_swish_one_on_one_hesitation)
            verticalGestureStartedAtNanos = now
            verticalDirectionChanges = 0
        }
        lastVerticalMoveSign = sign
    }

    // L1563-1575 enterShotAim, L1577-1584 performPumpFake, L1586-1626 handleJumpPadTouch (no caller): not ported.
}

// MARK: - Layouts (res/layout and res/layout-land fragment_triple_shot_one_on_one.xml)

/// The two XML layouts of the 1v1 screen, built in code exactly like LayoutInflater builds them: every view with the
/// same class, id, attributes (in px / sp, rounded like Resources.getDimension / getDimensionPixelSize) and layout
/// params, children added before their parent is added to its own parent. Android picks `layout-land` when the
/// configuration orientation is landscape at inflation (the host locks the orientation before committing the
/// fragment); `inflate` does the same.
///
/// iOS-only addition: one exit control (`IOS_EXIT_CONTROL_ID`, see `iosExitControl`), because Android exits this
/// screen during live play only through the system Back key / edge swipe; the root (TripleShotOneOnOneRootLayout)
/// hides it while the question card or the result overlay is up.
enum TripleShotOneOnOneLayouts {
    static let PARENT = AConstraintLayout.LayoutParams.PARENT_ID
    static let MATCH = AViewGroup.LayoutParams.MATCH_PARENT
    static let WRAP = AViewGroup.LayoutParams.WRAP_CONTENT
    /// Id of the iOS-only exit control (not an Android id).
    static let IOS_EXIT_CONTROL_ID = "oneOnOneIosExitControl"

    /// The layout builder registered for R.layout.fragment_triple_shot_one_on_one.
    static func inflate(_ inflater: ALayoutInflater) -> AView {
        let configuration = AContextResources.shared.configuration
        if configuration.orientation == AConfiguration.ORIENTATION_LANDSCAPE {
            return buildLandscape()
        }
        return buildPortrait()
    }

    // MARK: Attribute helpers

    /// A dp dimension read with getDimensionPixelSize (sizes, margins, paddings, button radii, stroke widths).
    static func px(_ dp: Float) -> Int {
        return ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_DIP, dp)
    }

    /// A dp dimension read with getDimension (MaterialCardView cardCornerRadius / cardElevation).
    static func pxF(_ dp: Float) -> Float {
        return ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_DIP, dp)
    }

    /// `android:textStyle="bold"` under the theme's android:fontFamily "sans": setTypeface(create("sans"), BOLD).
    static func bold(_ view: ATextView) {
        view.setTypeface(ATypeface.create("sans", ATypeface.NORMAL), ATypeface.BOLD)
    }

    /// A <TextView> with gravity, textColor, textSize (sp) and optional bold textStyle.
    static func text(_ id: String?, gravity: Int, color: Int, sizeSp: Float, bold isBold: Bool) -> ATextView {
        let view = ATextView()
        if let id = id { view.viewId = id }
        view.setGravity(gravity)
        view.setTextColor(color)
        view.applyXmlTextSize(sizeSp)
        if isBold { bold(view) }
        return view
    }

    /// A <MaterialCardView> with cardBackgroundColor, cardCornerRadius, cardElevation and optional stroke.
    static func card(_ id: String?, background: Int, radiusDp: Float, elevationDp: Float,
                     strokeColor: Int?, strokeWidthDp: Float) -> ACardView {
        let card = ACardView()
        if let id = id { card.viewId = id }
        card.setCardBackgroundColor(background)
        card.radius = pxF(radiusDp)
        card.cardElevation = pxF(elevationDp)
        if let strokeColor = strokeColor { card.strokeColor = strokeColor }
        if strokeWidthDp > 0 { card.strokeWidth = px(strokeWidthDp) }
        return card
    }

    /// A vertical <LinearLayout> with paddingHorizontal / paddingVertical.
    static func column(horizontalPaddingDp: Float, verticalPaddingDp: Float) -> ALinearLayout {
        let column = ALinearLayout()
        column.orientation = ALinearLayout.VERTICAL
        column.setPadding(px(horizontalPaddingDp), px(verticalPaddingDp), px(horizontalPaddingDp), px(verticalPaddingDp))
        return column
    }

    /// LinearLayout.LayoutParams with an optional weight and layout_marginTop.
    static func linear(_ width: Int, _ height: Int, weight: Float = 0, topDp: Float = 0) -> ALinearLayout.LayoutParams {
        let lp = weight != 0 ? ALinearLayout.LayoutParams(width, height, weight) : ALinearLayout.LayoutParams(width, height)
        if topDp != 0 { lp.topMargin = px(topDp) }
        return lp
    }

    /// ConstraintLayout.LayoutParams constrained to the parent on the given sides.
    static func constrained(_ width: Int, _ height: Int, top: Bool = false, bottom: Bool = false,
                            start: Bool = false, end: Bool = false) -> AConstraintLayout.LayoutParams {
        let lp = AConstraintLayout.LayoutParams(width, height)
        if top { lp.topToTop = PARENT }
        if bottom { lp.bottomToBottom = PARENT }
        if start { lp.startToStart = PARENT }
        if end { lp.endToEnd = PARENT }
        return lp
    }

    /// 0dp x 0dp constrained to all four parent edges (fills the padded root).
    static func fillParent() -> AConstraintLayout.LayoutParams {
        return constrained(0, 0, top: true, bottom: true, start: true, end: true)
    }

    /// MaterialButton XML insets: android:insetLeft/Right/Top/Bottom (the padding keeps its distance to the face).
    static func insets(_ button: AButton, left: Int, top: Int, right: Int, bottom: Int) {
        button.applyXmlHorizontalInsets(left, right)
        button.setInsetTop(top)
        button.setInsetBottom(bottom)
    }

    /// android:minWidth / android:minHeight on a TextView: both View's minimum and TextView's minimum.
    static func minSize(_ view: ATextView, widthDp: Float?, heightDp: Float?) {
        if let w = widthDp {
            view.minimumWidth = px(w)
            view.minWidth = px(w)
        }
        if let h = heightDp {
            view.minimumHeight = px(h)
            view.minHeight = px(h)
        }
    }

    /// <ScrollView oneOnOneQuestionScroll> fillViewport false, overScrollMode never. Android 6b21d6b (832ae1e): in both
    /// layouts it is match_parent x 0dp with weight 1, the first child of the card's vertical LinearLayout (Continue
    /// and Exit game sit below it, outside the scroll).
    static func questionScrollView() -> AScrollView {
        let scroll = AScrollView()
        scroll.viewId = R.id.oneOnOneQuestionScroll
        scroll.isFillViewport = false
        scroll.overScrollMode = AView.OVER_SCROLL_NEVER
        return scroll
    }

    // MARK: Shared parts

    /// <ConstraintLayout> root: match_parent, background #101820, layoutDirection locale (see
    /// TripleShotOneOnOneRootLayout for its one iOS-only rule).
    static func root() -> AConstraintLayout {
        let root = TripleShotOneOnOneRootLayout()
        root.layoutParams = AViewGroup.LayoutParams(MATCH, MATCH)
        root.setBackgroundColor(argbInt(0xFF101820))
        root.layoutDirection = AView.LAYOUT_DIRECTION_LOCALE
        return root
    }

    /// <ImageView oneOnOneBackground> (scaleType matrix, src triple_shot_court_background) and
    /// <TripleShotCourtView oneOnOneCourtView>, both 0dp x 0dp to all parent edges.
    static func addBackgroundAndCourt(_ root: AConstraintLayout) {
        let background = AImageView()
        background.viewId = R.id.oneOnOneBackground
        background.scaleType = AImageView.ScaleType.MATRIX
        background.setImageResource(R.drawable.triple_shot_court_background)
        root.addView(background, fillParent())

        let court = TripleShotCourtView()
        court.viewId = R.id.oneOnOneCourtView
        root.addView(court, fillParent())
    }

    /// The HUD row and status inside the HUD card. Android 2ba5512: the status line has no maxLines or ellipsize in
    /// either layout (the whole line).
    static func hudContent(verticalPaddingDp: Float, scoreSp: Float, possessionSp: Float, statusSp: Float,
                           statusTopDp: Float) -> ALinearLayout {
        let content = column(horizontalPaddingDp: 10, verticalPaddingDp: verticalPaddingDp)

        let row = ALinearLayout()
        row.orientation = ALinearLayout.HORIZONTAL
        row.setGravity(AGravity.CENTER_VERTICAL)

        let human = text(R.id.oneOnOneHumanScore, gravity: AGravity.START, color: argbInt(0xFF142129),
                         sizeSp: scoreSp, bold: true)
        row.addView(human, linear(0, WRAP, weight: 1))

        let possession = text(R.id.oneOnOnePossession, gravity: AGravity.CENTER, color: argbInt(0xFF087E70),
                              sizeSp: possessionSp, bold: true)
        possession.setPadding(px(7), possession.paddingTop, px(7), possession.paddingBottom)
        row.addView(possession, linear(WRAP, WRAP))

        let bot = text(R.id.oneOnOneBotScore, gravity: AGravity.END, color: argbInt(0xFF6B3EB4),
                       sizeSp: scoreSp, bold: true)
        row.addView(bot, linear(0, WRAP, weight: 1))

        content.addView(row, linear(MATCH, WRAP))

        let status = text(R.id.oneOnOneStatus, gravity: AGravity.CENTER, color: argbInt(0xFF46545B),
                          sizeSp: statusSp, bold: false)
        status.setText(res: R.string.minik_swish_one_on_one_start_hint)
        content.addView(status, linear(MATCH, WRAP, topDp: statusTopDp))
        return content
    }

    /// The jump-shot release meter card's content (owner 2026-11-30): <OneOnOneReleaseMeterView oneOnOneReleaseMeter>
    /// match_parent x `meterHeightDp`, then <TextView oneOnOneReleaseHint> match x wrap, marginTop `hintTopDp`, gravity
    /// center, includeFontPadding false, text minik_swish_release_hint, #142129, `hintSp`, bold. A vertical LinearLayout
    /// with paddingHorizontal `horizontalPaddingDp` and paddingTop = paddingBottom = `verticalPaddingDp`.
    static func releaseMeterContent(horizontalPaddingDp: Float, verticalPaddingDp: Float, meterHeightDp: Float,
                                    hintTopDp: Float, hintSp: Float) -> ALinearLayout {
        let content = column(horizontalPaddingDp: horizontalPaddingDp, verticalPaddingDp: verticalPaddingDp)
        let meter = OneOnOneReleaseMeterView()
        meter.viewId = R.id.oneOnOneReleaseMeter
        content.addView(meter, linear(MATCH, px(meterHeightDp)))
        let hint = text(R.id.oneOnOneReleaseHint, gravity: AGravity.CENTER, color: argbInt(0xFF142129),
                        sizeSp: hintSp, bold: true)
        hint.includeFontPadding = false
        hint.setText(res: R.string.minik_swish_release_hint)
        content.addView(hint, linear(MATCH, WRAP, topDp: hintTopDp))
        return content
    }

    /// <MaterialCardView oneOnOneShotResultCard> (the make chance, big, from the moment the ball leaves the hand and
    /// during its flight): wrap x wrap, minWidth, gone, #F5FFFDF8, radius, elevation, stroke #B0087E70 2dp. Inside, a
    /// vertical LinearLayout wrap x wrap, layout_gravity center, gravity center_horizontal, the given paddings, with
    /// <TextView oneOnOneShotResultPercent> (wrap, gravity center, includeFontPadding false, #142129, bold) and
    /// <TextView oneOnOneShotResultWord> (wrap, marginTop, gravity center, includeFontPadding false, bold; no XML
    /// colour: the game sets it when the card is shown).
    static func shotResultCard(minWidthDp: Float, radiusDp: Float, elevationDp: Float, horizontalPaddingDp: Float,
                               topPaddingDp: Float, bottomPaddingDp: Float, percentSp: Float, wordSp: Float,
                               wordTopDp: Float) -> ACardView {
        let resultCard = card(R.id.oneOnOneShotResultCard, background: argbInt(0xF5FFFDF8), radiusDp: radiusDp,
                              elevationDp: elevationDp, strokeColor: argbInt(0xB0087E70), strokeWidthDp: 2)
        resultCard.minimumWidth = px(minWidthDp)
        resultCard.visibility = AView.GONE
        let content = ALinearLayout()
        content.setGravity(AGravity.CENTER_HORIZONTAL)
        content.orientation = ALinearLayout.VERTICAL
        content.setPadding(px(horizontalPaddingDp), px(topPaddingDp), px(horizontalPaddingDp), px(bottomPaddingDp))
        let percent = text(R.id.oneOnOneShotResultPercent, gravity: AGravity.CENTER, color: argbInt(0xFF142129),
                           sizeSp: percentSp, bold: true)
        percent.includeFontPadding = false
        content.addView(percent, linear(WRAP, WRAP))
        let word = ATextView()
        word.viewId = R.id.oneOnOneShotResultWord
        word.setGravity(AGravity.CENTER)
        word.includeFontPadding = false
        word.applyXmlTextSize(wordSp)
        bold(word)
        content.addView(word, linear(WRAP, WRAP, topDp: wordTopDp))
        resultCard.addView(content, AFrameLayout.LayoutParams(WRAP, WRAP, AGravity.CENTER))
        return resultCard
    }

    /// <FrameLayout oneOnOneResultOverlay>: 0dp x 0dp to all edges, #B8000000, clickable, focusable, gone.
    static func resultOverlay(card: ACardView, cardParams: AFrameLayout.LayoutParams) -> AFrameLayout {
        let overlay = AFrameLayout()
        overlay.viewId = R.id.oneOnOneResultOverlay
        overlay.setBackgroundColor(argbInt(0xB8000000))
        overlay.isClickable = true
        overlay.isFocusable = true
        overlay.visibility = AView.GONE
        overlay.addView(card, cardParams)
        return overlay
    }

    /// iOS-only exit control (DESIGN 2.8 / 12.3, spec 15 section 10.2): the app's own close icon (triple_close, the
    /// icon TripleShotControls gives "Exit" buttons) in a 44 dp touch target at the end edge, below the HUD card in
    /// portrait and beside the centred HUD card in landscape. Z 0 and added before the result overlay, so the overlay
    /// and the question card (elevation 10) are drawn above it; the root hides it while either of them is visible
    /// (both have their own exit button). VoiceOver label: the question card's "Exit game" string.
    static func iosExitControl(_ root: AConstraintLayout, landscape: Bool) {
        let control = AImageView()
        control.viewId = IOS_EXIT_CONTROL_ID
        control.scaleType = AImageView.ScaleType.FIT_CENTER
        control.setImageResource(R.drawable.triple_close)
        control.setPadding(px(8), px(8), px(8), px(8))
        control.isClickable = true
        control.isFocusable = true
        control.contentDescription = AResources.getString(R.string.minik_swish_one_on_one_question_exit)
        let lp = AConstraintLayout.LayoutParams(px(44), px(44))
        lp.marginEnd = px(8)
        lp.endToEnd = PARENT
        if landscape {
            lp.topMargin = px(5)
            lp.topToTop = PARENT
        } else {
            lp.topMargin = px(8)
            lp.topToBottom = R.id.oneOnOneHudCard
        }
        root.addView(control, lp)
    }

    // MARK: Portrait (res/layout)

    static func buildPortrait() -> AView {
        let root = self.root()
        addBackgroundAndCourt(root)

        // oneOnOneHudCard: 0dp x wrap, marginStart/End 8dp, marginTop 6dp, #EFFFFDF7, radius 18, elevation 5,
        // stroke #D9FFFFFF 1dp; top/start/end to parent.
        let hud = card(R.id.oneOnOneHudCard, background: argbInt(0xEFFFFDF7), radiusDp: 18, elevationDp: 5,
                       strokeColor: argbInt(0xD9FFFFFF), strokeWidthDp: 1)
        hud.addView(hudContent(verticalPaddingDp: 7, scoreSp: 15, possessionSp: 11, statusSp: 11,
                               statusTopDp: 2),
                    AFrameLayout.LayoutParams(MATCH, WRAP))
        let hudParams = constrained(0, WRAP, top: true, start: true, end: true)
        hudParams.marginStart = px(8)
        hudParams.topMargin = px(6)
        hudParams.marginEnd = px(8)
        root.addView(hud, hudParams)

        // Jump-shot release meter (owner 2026-11-30): shown while the shot is held. No percentage before the ball
        // leaves the hand; the green band is the top of the jump.
        // oneOnOneShotMeterCard: 250dp x wrap, marginTop 8dp, gone, #F2FFFDF8, radius 18, elevation 5,
        // stroke #B0087E70 1dp; below the HUD, start/end to parent. Meter 24dp, hint 14sp 4dp below it.
        let meterCard = card(R.id.oneOnOneShotMeterCard, background: argbInt(0xF2FFFDF8), radiusDp: 18, elevationDp: 5,
                             strokeColor: argbInt(0xB0087E70), strokeWidthDp: 1)
        meterCard.visibility = AView.GONE
        meterCard.addView(releaseMeterContent(horizontalPaddingDp: 14, verticalPaddingDp: 8, meterHeightDp: 24,
                                              hintTopDp: 4, hintSp: 14),
                          AFrameLayout.LayoutParams(MATCH, WRAP))
        let meterParams = constrained(px(250), WRAP, start: true, end: true)
        meterParams.topMargin = px(8)
        meterParams.topToBottom = R.id.oneOnOneHudCard
        root.addView(meterCard, meterParams)

        // The make chance, big, from the moment the ball leaves the hand and during its flight.
        // oneOnOneShotResultCard: wrap x wrap, marginTop 8dp, minWidth 170dp, radius 20, elevation 6; below the HUD,
        // start/end to parent. Content paddingHorizontal 22dp, top 4dp, bottom 11dp; 38sp %, 16sp word 2dp below.
        let resultChanceCard = shotResultCard(minWidthDp: 170, radiusDp: 20, elevationDp: 6, horizontalPaddingDp: 22,
                                              topPaddingDp: 4, bottomPaddingDp: 11, percentSp: 38, wordSp: 16,
                                              wordTopDp: 2)
        let resultChanceParams = constrained(WRAP, WRAP, start: true, end: true)
        resultChanceParams.topMargin = px(8)
        resultChanceParams.topToBottom = R.id.oneOnOneHudCard
        root.addView(resultChanceCard, resultChanceParams)

        // The whole question and every whole answer (owner, 2026-12-02). The card grows with them; only when it
        // would be taller than the screen do the question and answers scroll. Continue and Exit game stay below them,
        // never cut off (2026-12-03).
        // match_parent, not 0dp: ConstraintLayout measured a 0dp card's height at the parent's full width (without
        // its margins), where a long question fitted on one line fewer, and kept that height, so Exit game was cut.
        // oneOnOneQuestionCard: match_parent x wrap, marginStart/End 14dp, marginTop 10dp, marginBottom 12dp,
        // clickable, focusable, gone, #E6FFFDF8, radius 22, elevation 10, stroke #B0087E70 1dp, constrainedHeight,
        // vertical_bias 0; below the HUD, bottom/start/end to parent.
        let questionCard = card(R.id.oneOnOneQuestionCard, background: argbInt(0xE6FFFDF8), radiusDp: 22,
                                elevationDp: 10, strokeColor: argbInt(0xB0087E70), strokeWidthDp: 1)
        questionCard.isClickable = true
        questionCard.isFocusable = true
        questionCard.visibility = AView.GONE
        // <LinearLayout match x wrap vertical>: the scroll, then Continue and Exit game.
        let cardColumn = ALinearLayout()
        cardColumn.orientation = ALinearLayout.VERTICAL
        // 0dp and weight 1: as tall as its content, and shorter (scrolling) only when the card has no more room.
        // <ScrollView oneOnOneQuestionScroll match x 0dp weight 1 fillViewport false overScrollMode never>
        let questionScroll = questionScrollView()
        // <LinearLayout match x wrap vertical paddingStart/Top/End 12dp>
        let questionContent = ALinearLayout()
        questionContent.orientation = ALinearLayout.VERTICAL
        questionContent.setPaddingRelative(px(12), px(12), px(12), 0)
        // @color/triple_shot_blue (Android aada212, review 2026-12-09 item 1.1; was #7042B8).
        let title = text(R.id.oneOnOneQuestionTitle, gravity: AGravity.CENTER, color: R.color.triple_shot_blue,
                         sizeSp: 12, bold: true)
        questionContent.addView(title, linear(MATCH, WRAP))
        let prompt = text(R.id.oneOnOneQuestionPrompt, gravity: AGravity.CENTER, color: argbInt(0xFF142129),
                          sizeSp: 17, bold: true)
        prompt.textDirection = AView.TEXT_DIRECTION_LOCALE
        questionContent.addView(prompt, linear(MATCH, WRAP, topDp: 5))
        let answerIds = [R.id.oneOnOneQuestionAnswer1, R.id.oneOnOneQuestionAnswer2,
                         R.id.oneOnOneQuestionAnswer3, R.id.oneOnOneQuestionAnswer4]
        for (index, answerId) in answerIds.enumerated() {
            // TripleShotButton, style Widget.MaterialComponents.Button.OutlinedButton.
            let answer = TripleShotButton(style: AButton.Style.OUTLINED)
            answer.viewId = answerId
            minSize(answer, widthDp: nil, heightDp: 42)
            answer.setAllCaps(false)
            answer.setTextColor(argbInt(0xFF142129))
            answer.textDirection = AView.TEXT_DIRECTION_LOCALE
            answer.applyXmlTextSize(14)
            answer.cornerRadius = px(14)
            answer.strokeColor = AColorStateList.valueOf(argbInt(0x80087E70))
            questionContent.addView(answer, linear(MATCH, WRAP, topDp: index == 0 ? 8 : 5))
        }
        let feedback = text(R.id.oneOnOneQuestionFeedback, gravity: AGravity.CENTER, color: argbInt(0xFF46545B),
                            sizeSp: 11, bold: true)
        questionContent.addView(feedback, linear(MATCH, WRAP, topDp: 6))
        // <LinearLayout match x wrap vertical paddingStart/End/Bottom 12dp>: Continue and Exit game.
        let actions = ALinearLayout()
        actions.orientation = ALinearLayout.VERTICAL
        actions.setPaddingRelative(px(12), 0, px(12), px(12))
        let continueButton = TripleShotButton()
        continueButton.viewId = R.id.oneOnOneQuestionContinue
        continueButton.setText(res: R.string.minik_swish_one_on_one_question_continue)
        continueButton.setAllCaps(false)
        continueButton.setTextColor(argbInt(0xFFFFFFFF))
        continueButton.applyXmlTextSize(14)
        bold(continueButton)
        continueButton.visibility = AView.GONE
        continueButton.setBackgroundTintList(AColorStateList.valueOf(argbInt(0xFF087E70)))
        continueButton.cornerRadius = px(15)
        actions.addView(continueButton, linear(MATCH, px(44), topDp: 9))
        // Far enough below the answers not to be tapped by mistake (owner, 2026-12-03).
        // TripleShotButton, style Widget.MaterialComponents.Button.TextButton: wrap x 48dp, centre_horizontal,
        // marginTop 26dp, minHeight/minWidth 0, paddingHorizontal 10dp, insetTop/insetBottom 0, backgroundTint #E91E63.
        let exitButton = TripleShotButton(style: AButton.Style.TEXT)
        exitButton.viewId = R.id.oneOnOneQuestionExit
        minSize(exitButton, widthDp: 0, heightDp: 0)
        exitButton.setInsetBottom(0)
        exitButton.setInsetTop(0)
        // paddingHorizontal replaces the style's 8dp sides; the style's 4dp top/bottom stay (+ the 0 insets).
        exitButton.setPadding(px(10), exitButton.paddingTop, px(10), exitButton.paddingBottom)
        exitButton.setText(res: R.string.minik_swish_one_on_one_question_exit)
        exitButton.setAllCaps(false)
        exitButton.setTextColor(argbInt(0xFFFFFFFF))
        exitButton.applyXmlTextSize(17)
        exitButton.setBackgroundTintList(AColorStateList.valueOf(argbInt(0xFFE91E63)))
        let exitParams = linear(WRAP, px(48), topDp: 26)
        exitParams.gravity = AGravity.CENTER_HORIZONTAL
        actions.addView(exitButton, exitParams)
        questionScroll.addView(questionContent, AFrameLayout.LayoutParams(MATCH, WRAP))
        cardColumn.addView(questionScroll, linear(MATCH, 0, weight: 1))
        cardColumn.addView(actions, linear(MATCH, WRAP))
        questionCard.addView(cardColumn, AFrameLayout.LayoutParams(MATCH, WRAP))
        let questionParams = constrained(MATCH, WRAP, bottom: true, start: true, end: true)
        questionParams.marginStart = px(14)
        questionParams.topMargin = px(10)
        questionParams.marginEnd = px(14)
        questionParams.bottomMargin = px(12)
        questionParams.constrainedHeight = true
        questionParams.verticalBias = 0
        questionParams.topToBottom = R.id.oneOnOneHudCard
        root.addView(questionCard, questionParams)

        // oneOnOneControls (legacy, always GONE at runtime): wrap x wrap, invisible, marginBottom 10dp, #C91A2631,
        // radius 30, elevation 8, stroke #B076E6DC 1dp; bottom/start/end to parent.
        let controls = card(R.id.oneOnOneControls, background: argbInt(0xC91A2631), radiusDp: 30, elevationDp: 8,
                            strokeColor: argbInt(0xB076E6DC), strokeWidthDp: 1)
        controls.visibility = AView.INVISIBLE
        let controlsRow = ALinearLayout()
        controlsRow.setGravity(AGravity.CENTER)
        controlsRow.orientation = ALinearLayout.HORIZONTAL
        controlsRow.setPadding(px(8), px(7), px(8), px(7))
        controlsRow.addView(
            portraitRoundControl(R.id.oneOnOneShootButton, style: AButton.Style.FILLED, sizeDp: 70,
                                 textRes: R.string.minik_swish_one_on_one_shoot, textColor: argbInt(0xFFFFFFFF),
                                 textSp: 12, tint: argbInt(0xD7087E70), radiusDp: 35, stroke: argbInt(0xFF82FFF0)),
            roundControlParams(sizeDp: 70))
        controlsRow.addView(
            portraitRoundControl(R.id.oneOnOneBlockButton, style: AButton.Style.FILLED, sizeDp: 70,
                                 textRes: R.string.minik_swish_one_on_one_block, textColor: argbInt(0xFFFFFFFF),
                                 textSp: 12, tint: argbInt(0xD77042B8), radiusDp: 35, stroke: argbInt(0xFFD7BCFF)),
            roundControlParams(sizeDp: 70))
        controlsRow.addView(
            portraitRoundControl(R.id.oneOnOneJumpButton, style: AButton.Style.OUTLINED, sizeDp: 64,
                                 textRes: R.string.minik_swish_one_on_one_jump, textColor: argbInt(0xFFAEEBFF),
                                 textSp: 11, tint: argbInt(0xBE202C3B), radiusDp: 32, stroke: argbInt(0xFF71D7FF)),
            roundControlParams(sizeDp: 64))
        // Pump fake is gesture-driven; the old id stays as a zero-size compatibility fallback.
        let fake = TripleShotButton()
        fake.viewId = R.id.oneOnOneFakeButton
        fake.visibility = AView.GONE
        fake.setText(res: R.string.minik_swish_one_on_one_fake)
        controlsRow.addView(fake, linear(px(1), px(1)))
        controls.addView(controlsRow, AFrameLayout.LayoutParams(WRAP, WRAP))
        let controlsParams = constrained(WRAP, WRAP, bottom: true, start: true, end: true)
        controlsParams.bottomMargin = px(10)
        root.addView(controls, controlsParams)

        iosExitControl(root, landscape: false)

        // oneOnOneResultOverlay: the card is match x wrap, layout_gravity center, layout_margin 26dp, #FFFDF8,
        // radius 26, elevation 12; padding 22dp, gravity center.
        let resultCard = card(nil, background: argbInt(0xFFFFFDF8), radiusDp: 26, elevationDp: 12,
                              strokeColor: nil, strokeWidthDp: 0)
        let resultContent = column(horizontalPaddingDp: 22, verticalPaddingDp: 22)
        resultContent.setGravity(AGravity.CENTER)
        let resultTitle = text(R.id.oneOnOneResultTitle, gravity: AGravity.CENTER, color: argbInt(0xFF142129),
                               sizeSp: 26, bold: true)
        resultContent.addView(resultTitle, linear(MATCH, WRAP))
        let resultScore = text(R.id.oneOnOneResultScore, gravity: AGravity.CENTER, color: argbInt(0xFF7042B8),
                               sizeSp: 18, bold: true)
        resultContent.addView(resultScore, linear(MATCH, WRAP, topDp: 7))
        let buttons = ALinearLayout()
        buttons.orientation = ALinearLayout.HORIZONTAL
        let home = TripleShotButton(style: AButton.Style.OUTLINED)
        home.viewId = R.id.oneOnOneHomeButton
        home.setText(res: R.string.minik_swish_one_on_one_home)
        home.setAllCaps(false)
        home.cornerRadius = px(16)
        let homeParams = linear(0, px(48), weight: 1)
        homeParams.marginEnd = px(6)
        buttons.addView(home, homeParams)
        let again = TripleShotButton()
        again.viewId = R.id.oneOnOneAgainButton
        again.setText(res: R.string.minik_swish_one_on_one_again)
        again.setAllCaps(false)
        again.setBackgroundTintList(AColorStateList.valueOf(argbInt(0xFF087E70)))
        again.cornerRadius = px(16)
        let againParams = linear(0, px(48), weight: 1)
        againParams.marginStart = px(6)
        buttons.addView(again, againParams)
        resultContent.addView(buttons, linear(MATCH, WRAP, topDp: 18))
        resultCard.addView(resultContent, AFrameLayout.LayoutParams(MATCH, WRAP))
        let resultCardParams = AFrameLayout.LayoutParams(MATCH, WRAP, AGravity.CENTER)
        resultCardParams.setMargins(px(26), px(26), px(26), px(26))
        root.addView(resultOverlay(card: resultCard, cardParams: resultCardParams), fillParent())

        return root
    }

    /// The portrait legacy round controls (TripleShotButton, 70/64 dp, gone, minWidth/minHeight 0, all insets 0,
    /// padding 4dp, textAllCaps false, bold, backgroundTint, cornerRadius, strokeColor, strokeWidth 1dp).
    static func portraitRoundControl(_ id: String, style: AButton.Style, sizeDp: Float, textRes: AStringRes,
                                     textColor: Int, textSp: Float, tint: Int, radiusDp: Float,
                                     stroke: Int) -> AButton {
        let button = TripleShotButton(style: style)
        button.viewId = id
        button.visibility = AView.GONE
        minSize(button, widthDp: 0, heightDp: 0)
        insets(button, left: 0, top: 0, right: 0, bottom: 0)
        button.applyXmlPadding(px(4), px(4), px(4), px(4))
        button.setText(res: textRes)
        button.setAllCaps(false)
        button.setTextColor(textColor)
        button.applyXmlTextSize(textSp)
        bold(button)
        button.setBackgroundTintList(AColorStateList.valueOf(tint))
        button.cornerRadius = px(radiusDp)
        button.strokeColor = AColorStateList.valueOf(stroke)
        button.strokeWidth = px(1)
        return button
    }

    /// width = height = size, layout_marginHorizontal 3dp.
    static func roundControlParams(sizeDp: Float) -> ALinearLayout.LayoutParams {
        let lp = linear(px(sizeDp), px(sizeDp))
        lp.leftMargin = px(3)
        lp.rightMargin = px(3)
        return lp
    }

    // MARK: Landscape (res/layout-land)

    static func buildLandscape() -> AView {
        let root = self.root()
        addBackgroundAndCourt(root)

        // Compact landscape HUD: 440dp x wrap, marginTop 5dp, #EFFFFDF7, radius 16, elevation 4,
        // stroke #D9FFFFFF 1dp; top/start/end to parent (centred).
        let hud = card(R.id.oneOnOneHudCard, background: argbInt(0xEFFFFDF7), radiusDp: 16, elevationDp: 4,
                       strokeColor: argbInt(0xD9FFFFFF), strokeWidthDp: 1)
        hud.addView(hudContent(verticalPaddingDp: 5, scoreSp: 14, possessionSp: 10.5, statusSp: 9.5,
                               statusTopDp: 1),
                    AFrameLayout.LayoutParams(MATCH, WRAP))
        let hudParams = constrained(px(440), WRAP, top: true, start: true, end: true)
        hudParams.topMargin = px(5)
        root.addView(hud, hudParams)

        // Jump-shot release meter (owner 2026-11-30): shown while the shot is held.
        // oneOnOneShotMeterCard: 230dp x wrap, marginStart 8dp, marginTop 6dp, gone, #F2FFFDF8, radius 16,
        // elevation 4, stroke #B0087E70 1dp; below the HUD, start to parent. Meter 20dp, hint 12.5sp 3dp below it.
        let meterCard = card(R.id.oneOnOneShotMeterCard, background: argbInt(0xF2FFFDF8), radiusDp: 16, elevationDp: 4,
                             strokeColor: argbInt(0xB0087E70), strokeWidthDp: 1)
        meterCard.visibility = AView.GONE
        meterCard.addView(releaseMeterContent(horizontalPaddingDp: 12, verticalPaddingDp: 6, meterHeightDp: 20,
                                              hintTopDp: 3, hintSp: 12.5),
                          AFrameLayout.LayoutParams(MATCH, WRAP))
        let meterParams = constrained(px(230), WRAP, start: true)
        meterParams.marginStart = px(8)
        meterParams.topMargin = px(6)
        meterParams.topToBottom = R.id.oneOnOneHudCard
        root.addView(meterCard, meterParams)

        // The make chance, big, from the moment the ball leaves the hand and during its flight.
        // oneOnOneShotResultCard: wrap x wrap, marginStart 8dp, marginTop 6dp, minWidth 160dp, radius 18,
        // elevation 5; below the HUD, start to parent. Content paddingHorizontal 18dp, top 2dp, bottom 9dp;
        // 34sp %, 14sp word 1dp below.
        let resultChanceCard = shotResultCard(minWidthDp: 160, radiusDp: 18, elevationDp: 5, horizontalPaddingDp: 18,
                                              topPaddingDp: 2, bottomPaddingDp: 9, percentSp: 34, wordSp: 14,
                                              wordTopDp: 1)
        let resultChanceParams = constrained(WRAP, WRAP, start: true)
        resultChanceParams.marginStart = px(8)
        resultChanceParams.topMargin = px(6)
        resultChanceParams.topToBottom = R.id.oneOnOneHudCard
        root.addView(resultChanceCard, resultChanceParams)

        // Questions are a compact 2x2 overlay in landscape; it disappears before live play. The whole question and
        // every whole answer (owner, 2026-12-02): the card grows with them, and only scrolls when it would be taller
        // than the screen.
        // 560dp x wrap, marginTop/Bottom 6dp, clickable, focusable, gone, #F4FFFDF8, radius 20, elevation 10,
        // stroke #B0087E70 1dp, constrainedHeight; centred (all four parent edges).
        let questionCard = card(R.id.oneOnOneQuestionCard, background: argbInt(0xF4FFFDF8), radiusDp: 20,
                                elevationDp: 10, strokeColor: argbInt(0xB0087E70), strokeWidthDp: 1)
        questionCard.isClickable = true
        questionCard.isFocusable = true
        questionCard.visibility = AView.GONE
        // The question and answers scroll when the card has no more room; Continue and Exit game stay below them,
        // never cut off (2026-12-03). <LinearLayout match x wrap vertical>
        let cardColumn = ALinearLayout()
        cardColumn.orientation = ALinearLayout.VERTICAL
        // <ScrollView oneOnOneQuestionScroll match x 0dp weight 1 fillViewport false overScrollMode never>
        let questionScroll = questionScrollView()
        // <LinearLayout match x wrap vertical paddingStart/Top/End 10dp>
        let questionContent = ALinearLayout()
        questionContent.orientation = ALinearLayout.VERTICAL
        questionContent.setPaddingRelative(px(10), px(10), px(10), 0)
        // @color/triple_shot_blue (Android aada212, review 2026-12-09 item 1.1; was #7042B8).
        let title = text(R.id.oneOnOneQuestionTitle, gravity: AGravity.CENTER, color: R.color.triple_shot_blue,
                         sizeSp: 10.5, bold: true)
        questionContent.addView(title, linear(MATCH, WRAP))
        let prompt = text(R.id.oneOnOneQuestionPrompt, gravity: AGravity.CENTER, color: argbInt(0xFF142129),
                          sizeSp: 15, bold: true)
        prompt.textDirection = AView.TEXT_DIRECTION_LOCALE
        questionContent.addView(prompt, linear(MATCH, WRAP, topDp: 3))
        questionContent.addView(
            landscapeAnswerRow(R.id.oneOnOneQuestionAnswer1, R.id.oneOnOneQuestionAnswer2),
            linear(MATCH, WRAP, topDp: 6))
        questionContent.addView(
            landscapeAnswerRow(R.id.oneOnOneQuestionAnswer3, R.id.oneOnOneQuestionAnswer4),
            linear(MATCH, WRAP, topDp: 3))
        let feedback = text(R.id.oneOnOneQuestionFeedback, gravity: AGravity.CENTER, color: argbInt(0xFF46545B),
                            sizeSp: 9.5, bold: true)
        questionContent.addView(feedback, linear(MATCH, WRAP, topDp: 3))
        // <LinearLayout match x wrap horizontal gravity center paddingStart/End/Bottom 10dp>
        let actions = ALinearLayout()
        actions.setGravity(AGravity.CENTER)
        actions.orientation = ALinearLayout.HORIZONTAL
        actions.setPaddingRelative(px(10), 0, px(10), px(10))
        let continueButton = AButton()
        continueButton.viewId = R.id.oneOnOneQuestionContinue
        continueButton.setText(res: R.string.minik_swish_one_on_one_question_continue)
        continueButton.setAllCaps(false)
        continueButton.setTextColor(argbInt(0xFFFFFFFF))
        continueButton.applyXmlTextSize(12)
        bold(continueButton)
        continueButton.visibility = AView.GONE
        continueButton.setBackgroundTintList(AColorStateList.valueOf(argbInt(0xFF087E70)))
        continueButton.cornerRadius = px(13)
        actions.addView(continueButton, linear(px(210), px(38), topDp: 4))
        // TripleShotButton, style Widget.MaterialComponents.Button.TextButton: wrap x 48dp, marginStart 5dp,
        // marginTop 16dp, minHeight/minWidth 0 (default insets), backgroundTint #E91E63.
        let exitButton = TripleShotButton(style: AButton.Style.TEXT)
        exitButton.viewId = R.id.oneOnOneQuestionExit
        minSize(exitButton, widthDp: 0, heightDp: 0)
        exitButton.setText(res: R.string.minik_swish_one_on_one_question_exit)
        exitButton.setAllCaps(false)
        exitButton.setTextColor(argbInt(0xFFFFFFFF))
        exitButton.applyXmlTextSize(17)
        exitButton.setBackgroundTintList(AColorStateList.valueOf(argbInt(0xFFE91E63)))
        let exitParams = linear(WRAP, px(48), topDp: 16)
        exitParams.marginStart = px(5)
        actions.addView(exitButton, exitParams)
        questionScroll.addView(questionContent, AFrameLayout.LayoutParams(MATCH, WRAP))
        cardColumn.addView(questionScroll, linear(MATCH, 0, weight: 1))
        cardColumn.addView(actions, linear(MATCH, WRAP))
        questionCard.addView(cardColumn, AFrameLayout.LayoutParams(MATCH, WRAP))
        let questionParams = constrained(px(560), WRAP, top: true, bottom: true, start: true, end: true)
        questionParams.topMargin = px(6)
        questionParams.bottomMargin = px(6)
        questionParams.constrainedHeight = true
        root.addView(questionCard, questionParams)

        // Kept as compatibility ids; gameplay is gesture driven: a 1dp x 1dp invisible card at bottom-start with
        // four 1dp gone MaterialButtons.
        let controls = ACardView()
        controls.viewId = R.id.oneOnOneControls
        controls.visibility = AView.INVISIBLE
        let controlsRow = ALinearLayout()
        controlsRow.orientation = ALinearLayout.HORIZONTAL
        for id in [R.id.oneOnOneShootButton, R.id.oneOnOneFakeButton, R.id.oneOnOneBlockButton, R.id.oneOnOneJumpButton] {
            let button = AButton()
            button.viewId = id
            button.visibility = AView.GONE
            controlsRow.addView(button, linear(px(1), px(1)))
        }
        controls.addView(controlsRow, AFrameLayout.LayoutParams(px(1), px(1)))
        root.addView(controls, constrained(px(1), px(1), bottom: true, start: true))

        iosExitControl(root, landscape: true)

        // oneOnOneResultOverlay: the card is 520dp x wrap, layout_gravity center, #FFFDF8, radius 22,
        // elevation 12; padding 16dp, gravity center.
        let resultCard = card(nil, background: argbInt(0xFFFFFDF8), radiusDp: 22, elevationDp: 12,
                              strokeColor: nil, strokeWidthDp: 0)
        let resultContent = column(horizontalPaddingDp: 16, verticalPaddingDp: 16)
        resultContent.setGravity(AGravity.CENTER)
        let resultTitle = text(R.id.oneOnOneResultTitle, gravity: AGravity.CENTER, color: argbInt(0xFF142129),
                               sizeSp: 22, bold: true)
        resultContent.addView(resultTitle, linear(MATCH, WRAP))
        let resultScore = text(R.id.oneOnOneResultScore, gravity: AGravity.CENTER, color: argbInt(0xFF7042B8),
                               sizeSp: 16, bold: true)
        resultContent.addView(resultScore, linear(MATCH, WRAP, topDp: 4))
        let buttons = ALinearLayout()
        buttons.orientation = ALinearLayout.HORIZONTAL
        // Filled pink like the portrait Home button; the game-over code tints it pink with white text.
        let home = AButton()
        home.viewId = R.id.oneOnOneHomeButton
        home.setText(res: R.string.minik_swish_one_on_one_home)
        home.setAllCaps(false)
        home.setTextColor(argbInt(0xFFFFFFFF))
        home.setBackgroundTintList(AColorStateList.valueOf(argbInt(0xFFE91E63)))
        home.cornerRadius = px(14)
        let homeParams = linear(0, px(42), weight: 1)
        homeParams.marginEnd = px(5)
        buttons.addView(home, homeParams)
        let again = AButton()
        again.viewId = R.id.oneOnOneAgainButton
        again.setText(res: R.string.minik_swish_one_on_one_again)
        again.setAllCaps(false)
        again.setBackgroundTintList(AColorStateList.valueOf(argbInt(0xFF087E70)))
        again.cornerRadius = px(14)
        let againParams = linear(0, px(42), weight: 1)
        againParams.marginStart = px(5)
        buttons.addView(again, againParams)
        resultContent.addView(buttons, linear(MATCH, WRAP, topDp: 10))
        resultCard.addView(resultContent, AFrameLayout.LayoutParams(MATCH, WRAP))
        let resultCardParams = AFrameLayout.LayoutParams(px(520), WRAP, AGravity.CENTER)
        root.addView(resultOverlay(card: resultCard, cardParams: resultCardParams), fillParent())

        return root
    }

    /// One landscape answer row: two MaterialButtons (OutlinedButton), width 0 weight 1, wrap height,
    /// marginEnd 3dp / marginStart 3dp, minHeight 38dp, textAllCaps false, #142129, textDirection locale, 12sp,
    /// cornerRadius 12dp, strokeColor #80087E70.
    static func landscapeAnswerRow(_ firstId: String, _ secondId: String) -> ALinearLayout {
        let row = ALinearLayout()
        row.orientation = ALinearLayout.HORIZONTAL
        for (index, answerId) in [firstId, secondId].enumerated() {
            let answer = AButton(style: AButton.Style.OUTLINED)
            answer.viewId = answerId
            minSize(answer, widthDp: nil, heightDp: 38)
            answer.setAllCaps(false)
            answer.setTextColor(argbInt(0xFF142129))
            answer.textDirection = AView.TEXT_DIRECTION_LOCALE
            answer.applyXmlTextSize(12)
            answer.cornerRadius = px(12)
            answer.strokeColor = AColorStateList.valueOf(argbInt(0x80087E70))
            let lp = linear(0, WRAP, weight: 1)
            if index == 0 { lp.marginEnd = px(3) } else { lp.marginStart = px(3) }
            row.addView(answer, lp)
        }
        return row
    }
}

/// The layout root of both variants: Android's <ConstraintLayout> plus one iOS-only rule. The iOS exit control yields
/// to the question card and the result overlay (each carries its own exit button: "Exit game" / "Home"), so the screen
/// looks like Android's while one of them is up (the translucent card and the dim scrim would otherwise show it
/// through). Their GONE <-> VISIBLE changes always request a layout, so the rule runs at the start of onLayout.
final class TripleShotOneOnOneRootLayout: AConstraintLayout {
    override func onLayout(_ changed: Bool, _ left: Int, _ top: Int, _ right: Int, _ bottom: Int) {
        syncIosExitControl()
        super.onLayout(changed, left, top, right, bottom)
    }

    func syncIosExitControl() {
        guard let control: AView = findViewById(TripleShotOneOnOneLayouts.IOS_EXIT_CONTROL_ID) else { return }
        let question: AView? = findViewById(R.id.oneOnOneQuestionCard)
        let overlay: AView? = findViewById(R.id.oneOnOneResultOverlay)
        let covered = question?.visibility == AView.VISIBLE || overlay?.visibility == AView.VISIBLE
        let wanted = covered ? AView.INVISIBLE : AView.VISIBLE
        if control.visibility != wanted { control.visibility = wanted }
    }
}
