import Foundation

/// Port of `ui/TripleShotLeaderboardFragment.kt` (Android 01d5c69), statement by statement (spec 25 §4.2,
/// §7.2; repository spec 05 §4.11), plus `res/layout/fragment_triple_shot_leaderboard.xml` built in code
/// (`TripleShotLeaderboardLayout`, registered for `R.layout.fragment_triple_shot_leaderboard`).
///
/// The global top 20 by best score (tab 0) or by best shooting streak (tab 1). The tab labels follow the configuration
/// language (Hebrew for he/iw, else English; the texts' language since b472e60, AppLanguageContext), as on Android;
/// the empty text and the back text are string resources
/// (minik_swish_leaderboard_empty, minik_swish_progress_back). Android 8720cf8: a problem is shown in place of the list
/// (`showProblem`: the leaderboardEmpty text) as OnlineProblemText's short message, never Firebase's own text
/// (f18906f); offline the screen says so at once instead of turning the spinner forever, and a sign-in or a load that
/// gets no answer within OnlineProblem.ANSWER_TIMEOUT_MS says so too (3c4608f). Each attempt has its `loadSerial`: a
/// response, or the "no answer" check, is used only while its attempt is the latest and the view that asked for it is
/// still the fragment's view; a failed load keeps the old rows under the message.
///
/// Swift notes: argument labels are the Kotlin parameter names (DESIGN 2.1); units are Android pixels (DESIGN 2.5).
/// The tab listener, the back button and callback, the "no answer" check and the Firebase callbacks capture `self`
/// weakly and re-check the fragment's view like the Kotlin lambdas.
///
/// Back (Android 39c407d): Android's Back goes Home, as from My progress and the league (an OnBackPressedCallback on
/// the view's lifecycle, kept here); iOS has no system Back, so the screen's own X (`leaderboardBackButton`, converted
/// by TripleShotControls) is the exit, as on Android. No iOS-only control is added.
///
/// Insets: as on Android, `applyGameplayInsets` pads the whole layout root by the system-bar and display-cutout insets
/// (white status-bar icons, then light ones: the Kotlin sets isAppearanceLightStatusBars = true right after).
///
/// Android aada212 (review of 2026-12-09, item 5): the title is blue (@color/triple_shot_blue), Scores and Streak and
/// the chosen tab's underline a vibrant green (@color/triple_shot_vibrant_green, in the layout and in code), and the
/// numbers window (ui/LeaderboardInfoWindow) opens with a new screen (`savedInstanceState == nil`) until "Don't show
/// this again" is ticked.
///
/// Android dc8aec4 (owner 2026-12-10): a round (i) beside the title (`leaderboardInfoButton`, TripleShotControls' "info"
/// icon, read aloud as @string/minik_swish_leaderboard_info_button) opens the numbers window at any time, ticked or not
/// (`LeaderboardInfoWindow.show`); the window's box shows the saved choice. Its click listener holds the fragment
/// weakly. The title is as wide as its text with 72 dp kept on both sides, so it stays centred, and the (i) sits at its
/// end (mirrored to its left in Hebrew).
final class TripleShotLeaderboardFragment: AFragment {

    private lazy var firebase: TripleShotFirebaseRepository = TripleShotFirebaseRepository()
    private let adapter = TripleShotLeaderboardAdapter()
    private var progress: AProgressBar!
    private var empty: ATextView!

    /// Registers the Swift builder of `R.layout.fragment_triple_shot_leaderboard` once (ALayoutInflater).
    private static let layoutRegistration: Void = {
        ALayoutInflater.register(R.layout.fragment_triple_shot_leaderboard) { _ in
            TripleShotLeaderboardLayout.build()
        }
    }()

    /// Kotlin `TripleShotLeaderboardFragment : Fragment(R.layout.fragment_triple_shot_leaderboard)`.
    override init() {
        super.init(contentLayoutId: R.layout.fragment_triple_shot_leaderboard)
        _ = TripleShotLeaderboardFragment.layoutRegistration
    }

    override func onViewCreated(_ view: AView, _ savedInstanceState: ABundle?) {
        super.onViewCreated(view, savedInstanceState)

        applyGameplayInsets(root: view, window: requireActivity().window)
        AWindowCompat.getInsetsController(requireActivity().window, view).isAppearanceLightStatusBars = true
        let he = ["he", "iw"].contains(resources.configuration.locales[0].language)
        progress = TripleShotLeaderboardFragment.leaderboardRequireView(view, R.id.leaderboardProgress, AProgressBar.self)
        empty = TripleShotLeaderboardFragment.leaderboardRequireView(view, R.id.leaderboardEmpty, ATextView.self)
        empty.setText(res: R.string.minik_swish_leaderboard_empty)

        let list = TripleShotLeaderboardFragment.leaderboardRequireView(view, R.id.leaderboardList, ARecyclerView.self)
        list.layoutManager = ALinearLayoutManager(requireContext())
        list.adapter = adapter

        let tabs = TripleShotLeaderboardFragment.leaderboardRequireView(view, R.id.leaderboardTabs, ATabLayout.self)
        // Scores and Streak, and the chosen tab's underline, in a vibrant green (owner 2026-12-09, item 5.1).
        // ContextCompat.getColor(requireContext(), R.color.triple_shot_vibrant_green)
        let tabGreen = ContextCompat_getColor(R.color.triple_shot_vibrant_green)
        tabs.setBackgroundColor(AColor.TRANSPARENT)
        tabs.setTabTextColors(tabGreen, tabGreen)
        tabs.setSelectedTabIndicatorColor(tabGreen)
        tabs.addTab(tabs.newTab().setText(he ? "קליעות" : "Scores"))
        tabs.addTab(tabs.newTab().setText(he ? "רצף" : "Streak"))
        for i in kuntil(0, tabs.tabCount) {
            let custom = ATextView()
            custom.text = tabs.getTabAt(i)?.text ?? ""; custom.textSize = 18; custom.setTextColor(tabGreen)
            custom.gravity = AGravity.CENTER
            custom.setTypeface(custom.typeface, ATypeface.BOLD); custom.minHeight = (48 * resources.displayMetrics.density).toInt()
            tabs.getTabAt(i)?.customView = custom
        }
        tabs.addOnTabSelectedListener(
            ASimpleOnTabSelectedListener(
                onTabSelected: { [weak self] tab in
                    self?.load(
                        mode: tab.position == 0
                            ? TripleShotLeaderboardAdapter.SortMode.SCORE
                            : TripleShotLeaderboardAdapter.SortMode.SHOOTING_STREAK
                    )
                },
                onTabUnselected: { _ in },
                onTabReselected: { _ in }
            )
        )

        TripleShotLeaderboardFragment.leaderboardRequireView(view, R.id.leaderboardBackButton, AButton.self)
            .setOnClickListener { [weak self] _ in
                (self?.parentFragment as? TripleShotHostFragment)?.backToHome()
            }
        // Android's Back goes Home too, as from My progress and the league (it used to close the app).
        requireActivity().onBackPressedDispatcher.addCallback(
            viewLifecycleOwner,
            AOnBackPressedCallback(true) { [weak self] _ in
                (self?.parentFragment as? TripleShotHostFragment)?.backToHome()
            }
        )

        // What pts, \u{1F3C0} and \u{1F9E0} mean, until "Don't show this again" is ticked (owner 2026-12-09, item 5.2).
        if savedInstanceState == nil { LeaderboardInfoWindow.showIfWanted(context: requireContext()) }
        // The (i) beside the title opens it at any time, ticked or not (owner 2026-12-10); its box shows the saved choice.
        let info = TripleShotLeaderboardFragment.leaderboardRequireView(view, R.id.leaderboardInfoButton, AButton.self)
        TripleShotControls.icon(button: info, kind: "info", label: getString(R.string.minik_swish_leaderboard_info_button))
        info.setOnClickListener { [weak self] _ in
            guard let self else { return }
            LeaderboardInfoWindow.show(context: requireContext())
        }

        // Offline, Firebase would wait without answering and the spinner would turn forever ([OnlineProblemText]).
        if let it = OnlineProblemText.offline(requireContext()) {
            showProblem(message: it)
            return
        }
        progress.visibility = AView.VISIBLE
        loadSerial += 1
        let serial = loadSerial
        watchForNoAnswer(serial: serial, action: "Leaderboard sign-in")
        firebase.ensureAnonymousAuth { [weak self] result in
            guard let self, self.view === view, serial == self.loadSerial else { return }
            switch result {
            case .success:
                load(mode: TripleShotLeaderboardAdapter.SortMode.SCORE)
            case .failure(let error):
                showProblem(message: OnlineProblemText.message(requireContext(), error, "Leaderboard sign-in"))
            }
        }
    }

    /** Counts load attempts, so that a "no answer" or a late answer from an earlier one changes nothing. */
    private var loadSerial = 0

    /** The problem's short message in place of the list (never Firebase's own text, which goes to the log). */
    private func showProblem(message: String) {
        progress.visibility = AView.GONE
        empty.text = message
        empty.visibility = AView.VISIBLE
    }

    private func watchForNoAnswer(serial: Int, action: String) {
        view?.postDelayed({ [weak self] in
            guard let self else { return }
            if isAdded && serial == loadSerial && progress.visibility == AView.VISIBLE {
                showProblem(message: OnlineProblemText.noAnswer(requireContext(), action))
            }
        }, OnlineProblem.ANSWER_TIMEOUT_MS)
    }

    private func load(mode: TripleShotLeaderboardAdapter.SortMode) {
        if let it = OnlineProblemText.offline(requireContext()) {
            showProblem(message: it)
            return
        }
        progress.visibility = AView.VISIBLE
        empty.visibility = AView.GONE
        loadSerial += 1
        let serial = loadSerial
        watchForNoAnswer(serial: serial, action: "Leaderboard")
        let activeView = view
        let consume: (Result<[LeaderboardEntry], Error>) -> Void = { [weak self] result in
            guard let self else { return }
            if isAdded && view === activeView && serial == loadSerial {
                progress.visibility = AView.GONE
                switch result {
                case .success(let items):
                    adapter.submit(newItems: items, mode: mode)
                    empty.setText(res: R.string.minik_swish_leaderboard_empty)
                    empty.visibility = items.isEmpty ? AView.VISIBLE : AView.GONE
                case .failure(let error):
                    showProblem(message: OnlineProblemText.message(requireContext(), error, "Leaderboard"))
                }
            }
        }

        switch mode {
        case TripleShotLeaderboardAdapter.SortMode.SCORE:
            firebase.loadTopByScore(callback: consume)
        case TripleShotLeaderboardAdapter.SortMode.SHOOTING_STREAK:
            firebase.loadTopByShootingStreak(callback: consume)
        }
    }

    /// `view.findViewById(id)` used as a non-null value (crashes when missing, like Kotlin's check).
    private static func leaderboardRequireView<T: AView>(_ root: AView, _ id: String, _ type: T.Type) -> T {
        let found: T? = root.findViewById(id)
        return found!
    }
}

// MARK: - res/layout/fragment_triple_shot_leaderboard.xml

/// The view tree of `res/layout/fragment_triple_shot_leaderboard.xml`, built in code with the XML's ids, attributes
/// and constraints in XML order (DESIGN 2.8). Sizes, margins, paddings, text sizes and the button corner radius are
/// pixel sizes (`getDimensionPixelSize`, rounded). The back button is a `Widget.MaterialComponents.Button.OutlinedButton`
/// TripleShotButton with the text @string/minik_swish_progress_back ("חזרה" / "Back"); the app-wide TripleShotControls
/// turns it into the red close X (its parent is a ConstraintLayout, so it stays at its constraints, top 19 dp / end
/// 16 dp) with that text as its accessibility label.
///
enum TripleShotLeaderboardLayout {

    /// `getDimensionPixelSize` of an XML `Ndp`.
    static func px(_ dp: Float) -> Int {
        ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_DIP, dp)
    }

    /// `android:textStyle="bold"` (TextView.setTypefaceFromAttrs: the family's face, then setTypeface(tf, BOLD)).
    static func bold(_ textView: ATextView) {
        textView.setTypeface(textView.typeface, ATypeface.BOLD)
    }

    static func build() -> AView {
        let MATCH = AViewGroup.LayoutParams.MATCH_PARENT
        let WRAP = AViewGroup.LayoutParams.WRAP_CONTENT
        let PARENT = AConstraintLayout.LayoutParams.PARENT_ID

        // <androidx.constraintlayout.widget.ConstraintLayout match_parent x match_parent background #FFFDF5>
        let root = AConstraintLayout()
        root.layoutParams = AViewGroup.LayoutParams(MATCH, MATCH)
        root.setBackgroundColor(AColor.parseColor("#FFFDF5"))

        // <ImageView 0dp x 0dp alpha 0.24 scaleType centerCrop src @drawable/triple_shot_court_background,
        //  constrained to the four parent edges>
        let background = AImageView()
        background.setAlpha(Float(0.24))
        background.scaleType = AImageView.ScaleType.CENTER_CROP
        background.setImageResource(R.drawable.triple_shot_court_background)
        let backgroundParams = AConstraintLayout.LayoutParams(0, 0)
        backgroundParams.bottomToBottom = PARENT
        backgroundParams.endToEnd = PARENT
        backgroundParams.startToStart = PARENT
        backgroundParams.topToTop = PARENT
        root.addView(background, backgroundParams)

        // The title stays centred on the screen: the same room is kept on both sides for the (i) beside it.
        // <TextView @+id/leaderboardTitle wrap x wrap marginStart 72dp marginTop 12dp marginEnd 72dp gravity center
        //  text @string/triple_shot_leaderboard @color/triple_shot_blue 28sp bold, layout_constrainedWidth true,
        //  start/end to parent, top to bottom of leaderboardBackButton> (Android aada212: the title is blue, owner
        //  2026-12-09, item 5; Android dc8aec4: wrap_content, constrained, 72 dp at both sides for the (i))
        let title = ATextView()
        title.viewId = R.id.leaderboardTitle
        title.gravity = AGravity.CENTER
        title.setText(res: R.string.triple_shot_leaderboard)
        title.setTextColor(R.color.triple_shot_blue)
        title.applyXmlTextSize(28)
        bold(title)
        let titleParams = AConstraintLayout.LayoutParams(WRAP, WRAP)
        titleParams.marginStart = px(72)
        titleParams.topMargin = px(12)
        titleParams.marginEnd = px(72)
        titleParams.constrainedWidth = true
        titleParams.endToEnd = PARENT
        titleParams.startToStart = PARENT
        titleParams.topToBottom = R.id.leaderboardBackButton
        root.addView(title, titleParams)

        // (i): opens what the numbers mean at any time (owner 2026-12-10), at the title's end, centred on it.
        // <TripleShotButton @+id/leaderboardInfoButton style OutlinedButton 52dp x 52dp marginStart 2dp
        //  contentDescription @string/minik_swish_leaderboard_info_button textAllCaps false, bottom to bottom of
        //  leaderboardTitle, start to end of leaderboardTitle, top to top of leaderboardTitle> (Android dc8aec4; the
        //  fragment gives it TripleShotControls' "info" icon)
        let info = TripleShotButton(style: .OUTLINED)
        info.viewId = R.id.leaderboardInfoButton
        info.contentDescription = AResources.getString(R.string.minik_swish_leaderboard_info_button)
        info.setAllCaps(false)
        let infoParams = AConstraintLayout.LayoutParams(px(52), px(52))
        infoParams.marginStart = px(2)
        infoParams.bottomToBottom = R.id.leaderboardTitle
        infoParams.startToEnd = R.id.leaderboardTitle
        infoParams.topToTop = R.id.leaderboardTitle
        root.addView(info, infoParams)

        // <com.google.android.material.tabs.TabLayout @+id/leaderboardTabs 0dp x wrap marginStart 16dp marginTop 12dp
        //  marginEnd 16dp, start/end to parent, top to bottom of leaderboardTitle, background @android:color/transparent,
        //  tabIndicatorColor, tabSelectedTextColor and tabTextColor @color/triple_shot_vibrant_green> (Android aada212:
        //  the tabs and their underline in a vibrant green, owner 2026-12-09, item 5.1)
        let tabs = ATabLayout()
        tabs.viewId = R.id.leaderboardTabs
        tabs.setBackgroundColor(AColor.TRANSPARENT)
        tabs.setSelectedTabIndicatorColor(R.color.triple_shot_vibrant_green)
        // TabLayout(context, attrs): tabTextColor, then tabSelectedTextColor merged into it.
        tabs.setTabTextColors(R.color.triple_shot_vibrant_green, R.color.triple_shot_vibrant_green)
        let tabsParams = AConstraintLayout.LayoutParams(0, WRAP)
        tabsParams.marginStart = px(16)
        tabsParams.topMargin = px(12)
        tabsParams.marginEnd = px(16)
        tabsParams.endToEnd = PARENT
        tabsParams.startToStart = PARENT
        tabsParams.topToBottom = R.id.leaderboardTitle
        root.addView(tabs, tabsParams)

        // <androidx.recyclerview.widget.RecyclerView @+id/leaderboardList 0dp x 0dp marginStart 12dp marginTop 8dp
        //  marginEnd 12dp clipToPadding false paddingBottom 12dp, bottom/start/end to parent, top to bottom of
        //  leaderboardTabs>
        let list = ARecyclerView()
        list.viewId = R.id.leaderboardList
        list.clipToPadding = false
        list.setPadding(0, 0, 0, px(12))
        let listParams = AConstraintLayout.LayoutParams(0, 0)
        listParams.marginStart = px(12)
        listParams.topMargin = px(8)
        listParams.marginEnd = px(12)
        listParams.bottomToBottom = PARENT
        listParams.endToEnd = PARENT
        listParams.startToStart = PARENT
        listParams.topToBottom = R.id.leaderboardTabs
        root.addView(list, listParams)

        // <ProgressBar @+id/leaderboardProgress wrap x wrap, constrained to the four parent edges>
        let progress = AProgressBar()
        progress.viewId = R.id.leaderboardProgress
        let progressParams = AConstraintLayout.LayoutParams(WRAP, WRAP)
        progressParams.bottomToBottom = PARENT
        progressParams.endToEnd = PARENT
        progressParams.startToStart = PARENT
        progressParams.topToTop = PARENT
        root.addView(progress, progressParams)

        // <TextView @+id/leaderboardEmpty wrap x wrap text @string/minik_swish_leaderboard_empty @color/triple_shot_ink 18sp gone,
        //  constrained to the four parent edges>
        let empty = ATextView()
        empty.viewId = R.id.leaderboardEmpty
        empty.setText(res: R.string.minik_swish_leaderboard_empty)
        empty.setTextColor(R.color.triple_shot_ink)
        empty.applyXmlTextSize(18)
        empty.visibility = AView.GONE
        let emptyParams = AConstraintLayout.LayoutParams(WRAP, WRAP)
        emptyParams.bottomToBottom = PARENT
        emptyParams.endToEnd = PARENT
        emptyParams.startToStart = PARENT
        emptyParams.topToTop = PARENT
        root.addView(empty, emptyParams)

        // <TripleShotButton @+id/leaderboardBackButton style OutlinedButton 52dp x 52dp marginStart 16dp marginEnd 16dp
        //  marginTop 19dp text @string/minik_swish_progress_back textAllCaps false cornerRadius 17dp, top to parent, end to parent,
        //  strokeColor @color/triple_shot_green>
        let back = TripleShotButton(style: .OUTLINED)
        back.viewId = R.id.leaderboardBackButton
        back.setText(res: R.string.minik_swish_progress_back)
        back.setAllCaps(false)
        back.setCornerRadius(px(17))
        back.setStrokeColor(AColorStateList.valueOf(R.color.triple_shot_green))
        let backParams = AConstraintLayout.LayoutParams(px(52), px(52))
        backParams.marginStart = px(16)
        backParams.marginEnd = px(16)
        backParams.topMargin = px(19)
        backParams.topToTop = PARENT
        backParams.endToEnd = PARENT
        root.addView(back, backParams)

        return root
    }
}
