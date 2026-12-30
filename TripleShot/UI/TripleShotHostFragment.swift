import Foundation

/// Port of `ui/TripleShotHostFragment.kt` (Android f5bc7f9), statement by statement (spec 18 §3.2, §4.2).
///
/// The navigator: one FrameLayout `tripleShotChildContainer` (its own view, `R.layout.fragment_triple_shot_host`, built
/// in code by `TripleShotHostLayout`) whose child FragmentManager swaps Home, Live setup, the three game screens,
/// League, Progress and Leaderboard, with Android's back stack ("live_setup", "game", "progress", "leaderboard";
/// Home and League are roots). It owns the activity's requested orientation for every screen: menus wait for the
/// portrait configuration (at most 12 retries 35 ms apart) before they are committed, 1v1 waits for its own
/// orientation the same way, team matches rotate with the sensor (SENSOR, `AActivityInfo` maps it to the iOS mask;
/// the iOS rotation lock is honoured, spec 18 §4.2.4).
///
/// Swift API: the Kotlin parameter names are the labels (DESIGN 2.1). The delayed retries capture the fragment
/// strongly for their 35 ms, like the Kotlin lambdas; each one re-checks `isAdded` first, as on Android.
/// `onDeviceConfigurationChanged` keeps its Kotlin role (forwarding in-process rotations to a visible team match).
///
/// f5bc7f9 (41e575c): Start shows a full-screen loading cover (spinner + "Loading the court...") at once; the game
/// screen is committed after that frame (postOnAnimation + post) and the cover stays until the game's 3D court has
/// every texture on the GPU (TripleShotWorldHostView.whenWorldReady), at most 15 s. Home and League hide it.
/// bd01803: Live setup also carries the chosen sub-subject topic keys.
final class TripleShotHostFragment: AFragment {

    /// Registers the Swift builder of `R.layout.fragment_triple_shot_host` once (ALayoutInflater).
    private static let layoutRegistration: Void = {
        ALayoutInflater.register(R.layout.fragment_triple_shot_host) { _ in
            TripleShotHostLayout.build()
        }
    }()

    /// Kotlin `TripleShotHostFragment : Fragment(R.layout.fragment_triple_shot_host)`.
    override init() {
        super.init(contentLayoutId: R.layout.fragment_triple_shot_host)
        _ = TripleShotHostFragment.layoutRegistration
    }

    override func onViewCreated(_ view: AView, _ savedInstanceState: ABundle?) {
        super.onViewCreated(view, savedInstanceState)
        if savedInstanceState == nil { showHome() }
    }

    func showHome() {
        hideMatchLoading()
        BasketballSoundscape.scene(activity: requireActivity(), value: .MENU)
        runWhenPortraitReady {
            self.childFragmentManager.beginTransaction()
                .replace(R.id.tripleShotChildContainer, TripleShotHomeFragment())
                .commit()
            _ = self.childFragmentManager.executePendingTransactions()
        }
    }

    /// Kotlin `selectedTopicKeys: Set<String>`: any sequence of keys (a KLinkedSet or a Set), kept in its order.
    func showLiveSetup<Keys: Sequence>(
        playerName: String,
        selectedCategories: KLinkedSet<QuestionCategory>,
        selectedTopicKeys: Keys,
        playerCharacterId: String
    ) where Keys.Element == String {
        let topicKeys = KLinkedSet(selectedTopicKeys)
        runWhenPortraitReady {
            self.childFragmentManager.beginTransaction()
                .replace(
                    R.id.tripleShotChildContainer,
                    TripleShotLiveSetupFragment.newInstance(
                        playerName: playerName,
                        selectedCategories: selectedCategories,
                        selectedTopicKeys: topicKeys,
                        playerCharacterId: playerCharacterId
                    )
                )
                .addToBackStack("live_setup")
                .commit()
        }
    }

    /**
     * The free game's ad (GameEndAds) may come first when this leaves a finished game's result: every way out of a
     * result (to the menu, the league, the leaderboard or the next game) goes through here, and nothing else asks
     * (Android cc31da2).
     */
    private func afterResult(_ action: @escaping () -> Void) {
        guard let activity = activity else { return }
        GameEndAds.afterGame(activity) { [weak self] in
            guard let self = self else { return }
            if self.isAdded { action() }
        }
    }

    func startGame(config: TripleShotGameConfig) { afterResult { [weak self] in self?.startGameNow(config: config) } }

    private func startGameNow(config: TripleShotGameConfig) {
        // Owner (2026-11-30): tapping Start must show something at once, not a frozen screen. Building the game
        // screen blocks the main thread for a moment, so the loading cover is drawn first and the game screen
        // is built right after that frame (the setup window closes meanwhile).
        // The orientation requests below stay immediate; only the fragment commit waits for that frame.
        showMatchLoading()
        BasketballSoundscape.scene(activity: requireActivity(), value: .COURT)
        let destination: AFragment
        switch config.gameType {
        case GameType.ONE_ON_ONE: destination = TripleShotOneOnOneFragment.newInstance(config: config)
        case GameType.TEAM_MATCH: destination = TripleShotTeamMatchFragment.newInstance(config: config)
        default: destination = TripleShotGameFragment.newInstance(config: config)
        }

        func commitNow() {
            if !isAdded { return }
            childFragmentManager.beginTransaction()
                .replace(R.id.tripleShotChildContainer, destination)
                .addToBackStack("game")
                .commit()
            _ = childFragmentManager.executePendingTransactions()
            hideMatchLoadingWhenReady(destination: destination)
        }

        func commitDestination() {
            guard let host = view else {
                commitNow()
                return
            }
            host.postOnAnimation { _ = host.post { commitNow() } }
        }

        switch config.gameType {
        case GameType.TEAM_MATCH:
            // Team mode owns a source-space state model and can reflow the same live match when
            // the sensor rotates. No Activity/Fragment recreation is needed.
            if requireActivity().requestedOrientation != AActivityInfo.SCREEN_ORIENTATION_SENSOR {
                requireActivity().requestedOrientation = AActivityInfo.SCREEN_ORIENTATION_SENSOR
            }
            commitDestination()

        case GameType.ONE_ON_ONE:
            /*
             * 1v1 deliberately keeps its mature orientation-specific XML during this milestone.
             * There is no setup choice anymore: we detect how the device is physically held,
             * rotate FIRST, and only then create the Fragment so Android inflates the correct
             * layout/layout-land resource. Keeping it locked during that match prevents a
             * mid-possession reset of the mature 1v1 state machine.
             */
            let targetLandscape = config.gameOrientation == TripleShotGameOrientation.LANDSCAPE
            let requested =
                targetLandscape ? AActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                : AActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            if requireActivity().requestedOrientation != requested {
                requireActivity().requestedOrientation = requested
            }

            func commitWhenConfigurationMatches(attempt: Int = 0) {
                if !isAdded { return }
                let isLandscape =
                    resources.configuration.orientation == AConfiguration.ORIENTATION_LANDSCAPE
                if isLandscape == targetLandscape || attempt >= 12 {
                    commitDestination()
                } else {
                    requireActivity().window.decorView.postDelayed(
                        { commitWhenConfigurationMatches(attempt: attempt + 1) },
                        35
                    )
                }
            }
            commitWhenConfigurationMatches()

        default:
            if requireActivity().requestedOrientation != AActivityInfo.SCREEN_ORIENTATION_PORTRAIT {
                requireActivity().requestedOrientation = AActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            }
            commitDestination()
        }
    }

    func onDeviceConfigurationChanged(newConfig: AConfiguration) {
        let active = childFragmentManager.findFragmentById(R.id.tripleShotChildContainer)
        if let active = active as? TripleShotTeamMatchFragment {
            active.onDeviceOrientationChanged(orientation: newConfig.orientation)
        }
    }

    func showLeague() { afterResult { [weak self] in self?.showLeagueNow() } }

    private func showLeagueNow() {
        hideMatchLoading()
        BasketballSoundscape.scene(activity: requireActivity(), value: .MENU)
        childFragmentManager.popBackStack(nil, AFragmentManager.POP_BACK_STACK_INCLUSIVE)
        runWhenPortraitReady {
            self.childFragmentManager.beginTransaction()
                .replace(R.id.tripleShotChildContainer, TripleShotLeagueFragment())
                .commit()
        }
    }

    func showProgress() {
        BasketballSoundscape.scene(activity: requireActivity(), value: .MENU)
        runWhenPortraitReady {
            self.childFragmentManager.beginTransaction()
                .replace(R.id.tripleShotChildContainer, TripleShotProgressFragment())
                .addToBackStack("progress")
                .commit()
        }
    }

    func showLeaderboard() { afterResult { [weak self] in self?.showLeaderboardNow() } }

    private func showLeaderboardNow() {
        BasketballSoundscape.scene(activity: requireActivity(), value: .MENU)
        runWhenPortraitReady {
            self.childFragmentManager.beginTransaction()
                .replace(R.id.tripleShotChildContainer, TripleShotLeaderboardFragment())
                .addToBackStack("leaderboard")
                .commit()
        }
    }

    private func runWhenPortraitReady(attempt: Int = 0, action: @escaping () -> Void) {
        if !isAdded { return }
        restorePortraitShell()
        let portrait = resources.configuration.orientation != AConfiguration.ORIENTATION_LANDSCAPE
        if portrait || attempt >= 12 {
            action()
        } else {
            requireActivity().window.decorView.postDelayed(
                { self.runWhenPortraitReady(attempt: attempt + 1, action: action) },
                35
            )
        }
    }

    private func restorePortraitShell() {
        if !isAdded { return }
        if requireActivity().requestedOrientation != AActivityInfo.SCREEN_ORIENTATION_PORTRAIT {
            requireActivity().requestedOrientation = AActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        }
    }

    private var matchLoading: AView? = nil
    /// Kotlin `Runnable { hideMatchLoading() }` (one instance, so removeCallbacks finds it).
    private lazy var loadingTimeout: ARunnable = ARunnable { [weak self] in self?.hideMatchLoading() }

    /** A spinner and "Loading the court..." over everything, from the Start tap until the court is drawn. */
    private func showMatchLoading() {
        guard let container = view as? AFrameLayout else { return }
        let overlay: AView
        if let existing = matchLoading {
            overlay = existing
        } else {
            let density = resources.displayMetrics.density
            let layout = ALinearLayout()
            layout.orientation = ALinearLayout.VERTICAL
            layout.gravity = AGravity.CENTER
            layout.setBackgroundColor(AColor.parseColor("#FF101724"))
            layout.isClickable = true
            layout.isFocusable = true
            layout.setTag("match-loading")
            // Above the game screen that is added underneath it while it loads.
            layout.translationZ = 64 * density
            let spinner = AProgressBar()
            spinner.indeterminateTintList = AColorStateList.valueOf(AColor.parseColor("#7FF5D6"))
            let spinnerSize = (52 * density).toInt()
            layout.addView(spinner, ALinearLayout.LayoutParams(spinnerSize, spinnerSize))
            let label = ATextView()
            label.text = getString(R.string.minik_swish_loading_match)
            label.textSize = 18
            label.setTypeface(label.typeface, ATypeface.BOLD)
            label.setTextColor(AColor.WHITE)
            label.gravity = AGravity.CENTER
            label.includeFontPadding = false
            label.textDirection = AView.TEXT_DIRECTION_LOCALE
            let labelLp = ALinearLayout.LayoutParams(-2, -2)
            labelLp.topMargin = (16 * density).toInt()
            layout.addView(label, labelLp)
            matchLoading = layout
            container.addView(layout, AFrameLayout.LayoutParams(-1, -1))
            overlay = layout
        }
        overlay.visibility = AView.VISIBLE
        overlay.bringToFront()
        _ = container.removeCallbacks(loadingTimeout)
        // Never leave a blocking cover if the court cannot draw for some reason.
        _ = container.postDelayed(loadingTimeout, 15_000)
    }

    func hideMatchLoading() {
        matchLoading?.visibility = AView.GONE
        _ = view?.removeCallbacks(loadingTimeout)
    }

    /** The cover stays until the game's 3D court has every texture on the GPU (or at once if it has none). */
    private func hideMatchLoadingWhenReady(destination: AFragment) {
        guard let root = destination.view else {
            hideMatchLoading()
            return
        }
        func findWorld(_ v: AView) -> TripleShotWorldHostView? {
            if let world = v as? TripleShotWorldHostView { return world }
            guard let g = v as? AViewGroup else { return nil }
            for index in 0..<g.childCount {
                if let child = g.getChildAt(index), let found = findWorld(child) { return found }
            }
            return nil
        }
        _ = root.post { [weak self] in
            if let world = findWorld(root) {
                world.whenWorldReady(action: { self?.hideMatchLoading() })
            } else {
                self?.hideMatchLoading()
            }
        }
    }

    func backToHome() { afterResult { [weak self] in self?.backToHomeNow() } }

    private func backToHomeNow() {
        childFragmentManager.popBackStack(
            nil,
            AFragmentManager.POP_BACK_STACK_INCLUSIVE
        )
        showHome()
    }
}

/// `res/layout/fragment_triple_shot_host.xml` built in code (same id, attributes and params as the XML).
enum TripleShotHostLayout {
    static func build() -> AView {
        // <FrameLayout @+id/tripleShotChildContainer match_parent x match_parent />
        let container = AFrameLayout()
        container.viewId = R.id.tripleShotChildContainer
        container.layoutParams = AViewGroup.LayoutParams(
            AViewGroup.LayoutParams.MATCH_PARENT,
            AViewGroup.LayoutParams.MATCH_PARENT
        )
        return container
    }
}
