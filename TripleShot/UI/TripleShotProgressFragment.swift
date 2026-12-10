import Foundation

// Port of ui/TripleShotProgressFragment.kt (Android 35474fa), statement by statement (spec 25 sections 4.1,
// 6.1, 7.1, 8.1-8.8). res/layout/fragment_triple_shot_progress.xml is built in code by
// `TripleShotProgressFragment.Layout` (same tree, ids, attributes and layout params) and registered with
// ALayoutInflater, so `Fragment(R.layout.fragment_triple_shot_progress)` inflates it like Android.
//
// Android 2ba5512: offline, or with no answer after ProgressLoad.TIMEOUT_MS, the screen says why and shows "Try again"
// (progressRetryButton) instead of a spinner that turns forever; `isOnline` reads AndroidKit's AConnectivityManager
// (the iOS network path, AKitAdditionsUI.swift). Saved questions and answers are whole (WholeText) and the game of
// each saved answer is named in the screen's language (`gameTypeLabel`, internal for the parity tests).
//
// The effective look comes from the restylers the hosting activity installs on its decor view (TripleShotDemoActivity:
// FamilySkyUi.watch + FamilyFormStyle, then TripleShotControls.watch), exactly as on Android: the "‹" back button
// becomes the triple_close icon in a new END-aligned row at the top of progressShell (the 44 dp spacer View is
// removed), the tab buttons get FamilySkyDrawable faces (radius 18 dp, recoloured by showTab's tints), and the
// history badges' 20 dp FamilySkyDrawable pills are flattened to 8 dp GradientDrawables (non-clickable TextViews).
//
// Android 6b21d6b (8ff9833, d44b16d, ba39b97): "Weekly trend" and "Monthly trend" are graphs (ProgressTrendChart) of
// model/ProgressTrend's points over every saved answer (`data.answers`), in UTC weeks (Monday first) and months, with
// the caption under the weekly title; the "W42/26" rows (addTrendRows, groupAttempts, weekKey, monthKey) are gone.
// Each subject with sub-subjects (model/ProgressTopics) opens and closes them under its card (`addSubSubjects`,
// `openSubjects` kept while the screen is open); a subject's and a sub-subject's numbers are drawn by the same
// `addScoreRows`, whose title starts at the screen's start side (TEXT_ALIGNMENT_VIEW_START). The open/close row's
// `?android:attr/selectableItemBackground` (a ripple, transparent at rest) is not set: AndroidKit draws no ripples
// (DESIGN), so the row keeps no background, its resting look.
//
// Android 111205e (9b10934): each saved question reads in its own language's direction (model/QuestionDirection),
// whatever the screen's language: a question with a Hebrew letter right to left with its code runs isolated, any other
// left to right, from its start edge (TEXT_ALIGNMENT_TEXT_START); an answer inside "Your answer: ..." is isolated in
// its own direction (`QuestionDirection.inSentence`). The screen's own lines (the answer lines and the date / game
// footer) go the app language's way (`screenTextDirection`), not the device default locale's (TEXT_DIRECTION_LOCALE).
//
// Android 35474fa (fee4748): a count of exactly one has its own text (model/CountText): "1 answer" /
// "\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D4} \u{05D0}\u{05D7}\u{05EA}" and "1 correct" through `answersText` and
// `correctText`, and a graph point of one answer `minik_swish_progress_trend_point_one`. The period card's local
// TextView is also called `answersText`, so that card calls the helper as `self.answersText(count:)`.
//
// Quirks kept (spec 4.1.5): `dashboard` is written and never read; a correct attempt whose stored answer texts differ
// also shows the correct-answer line; an unknown category key is shown raw; the history date uses the device time
// zone and default locale (Gregorian), the graphs UTC.
// No iOS-only control: the screen's own X (progressBackButton) does what Android's Back callback does.
// Kotlin-private helpers the parity tests call (sumBuckets) are internal.

/**
 * Learning dashboard. It is intentionally read-only: the game remains the place where answers
 * are made; this screen is the calm place where a player can understand progress and revisit work.
 */
final class TripleShotProgressFragment: AFragment {

    private lazy var firebase = TripleShotFirebaseRepository()

    private var progressTab: AButton!
    private var historyTab: AButton!
    private var progressScroll: AScrollView!
    private var historyScroll: AScrollView!
    private var progressContent: ALinearLayout!
    private var historyContent: ALinearLayout!
    private var loading: AProgressBar!
    private var errorText: ATextView!
    private var retryButton: AButton!

    private var dashboard: TripleShotFirebaseRepository.KnowledgeDashboard? = nil

    /// `Fragment(R.layout.fragment_triple_shot_progress)`: the default onCreateView inflates the layout, whose Swift
    /// builder is registered with ALayoutInflater on first use.
    override init() {
        _ = TripleShotProgressFragment.layoutRegistration
        super.init(contentLayoutId: R.layout.fragment_triple_shot_progress)
    }

    /// Registers the builder of R.layout.fragment_triple_shot_progress once.
    static let layoutRegistration: Void = {
        ALayoutInflater.register(R.layout.fragment_triple_shot_progress) { inflater in
            TripleShotProgressFragment.Layout.inflate(inflater)
        }
    }()

    override func onViewCreated(_ view: AView, _ savedInstanceState: ABundle?) {
        super.onViewCreated(view, savedInstanceState)
        applyGameplayInsets(root: view, window: requireActivity().window)
        AWindowCompat.getInsetsController(requireActivity().window, view).isAppearanceLightStatusBars = true

        progressTab = view.findViewById(R.id.progressTabButton)
        historyTab = view.findViewById(R.id.historyTabButton)
        progressScroll = view.findViewById(R.id.progressScroll)
        historyScroll = view.findViewById(R.id.historyScroll)
        progressContent = view.findViewById(R.id.progressContent)
        historyContent = view.findViewById(R.id.historyContent)
        loading = view.findViewById(R.id.progressLoading)
        errorText = view.findViewById(R.id.progressError)
        retryButton = view.findViewById(R.id.progressRetryButton)
        retryButton.setOnClickListener { [weak self] _ in self?.load() }

        let backButton: AButton = view.findViewById(R.id.progressBackButton)!
        backButton.setOnClickListener { [weak self] _ in
            (self?.parentFragment as? TripleShotHostFragment)?.backToHome()
        }

        requireActivity().onBackPressedDispatcher.addCallback(
            viewLifecycleOwner,
            AOnBackPressedCallback(true) { [weak self] _ in
                (self?.parentFragment as? TripleShotHostFragment)?.backToHome()
            }
        )

        progressTab.setOnClickListener { [weak self] _ in self?.showTab(progress: true) }
        historyTab.setOnClickListener { [weak self] _ in self?.showTab(progress: false) }
        showTab(progress: true)
        load()
    }

    /** Counts load attempts, so an answer that arrives after "Try again" is not shown twice. */
    private var loadGeneration = 0

    /**
     * The spinner turns only while the answers are really loading (owner, 2026-12-02: offline it turned forever).
     * Offline, or with no answer after [ProgressLoad.TIMEOUT_MS], a message gives the real cause and "Try again"
     * loads once more. Answers that still arrive after the timeout are shown.
     */
    private func load() {
        loadGeneration += 1
        let generation = loadGeneration
        errorText.visibility = AView.GONE
        retryButton.visibility = AView.GONE
        if !isOnline() {
            showLoadProblem(problem: ProgressLoad.problem(online: false, timedOut: false))
            return
        }
        loading.visibility = AView.VISIBLE
        loading.postDelayed({ [weak self] in
            guard let self = self else { return }
            if self.isAdded && generation == self.loadGeneration && self.loading.visibility == AView.VISIBLE {
                self.showLoadProblem(problem: ProgressLoad.problem(online: self.isOnline(), timedOut: true))
            }
        }, ProgressLoad.TIMEOUT_MS)
        firebase.loadKnowledgeDashboard(attemptLimit: 500) { [weak self] result in
            guard let self = self else { return }
            if !self.isAdded || generation != self.loadGeneration { return }
            self.loading.visibility = AView.GONE
            switch result {
            case .success(let it):
                self.errorText.visibility = AView.GONE
                self.retryButton.visibility = AView.GONE
                self.dashboard = it
                self.renderProgress(data: it)
                self.renderHistory(data: it)
            case .failure:
                self.showLoadProblem(problem: ProgressLoad.problem(online: self.isOnline(), timedOut: false))
            }
        }
    }

    private func showLoadProblem(problem: ProgressLoad.Problem) {
        loading.visibility = AView.GONE
        let message: AStringRes
        switch problem {
        case .OFFLINE: message = R.string.minik_swish_progress_offline
        case .NO_ANSWER: message = R.string.minik_swish_progress_no_answer
        case .FAILED: message = R.string.minik_swish_progress_load_error
        }
        errorText.setText(res: message)
        errorText.visibility = AView.VISIBLE
        retryButton.visibility = AView.VISIBLE
    }

    /**
     * True when the phone has a network that reaches the internet. Kotlin reads ConnectivityManager
     * (`getSystemService(...) ?: return true`, `activeNetwork ?: return false`,
     * `getNetworkCapabilities(network) ?: return false`, `hasCapability(NET_CAPABILITY_INTERNET)`); AndroidKit's
     * AConnectivityManager answers from the iOS network path (AKitAdditionsUI.swift).
     */
    private func isOnline() -> Bool {
        let connectivity = AConnectivityManager.shared
        guard let network = connectivity.activeNetwork else { return false }
        guard let capabilities = connectivity.getNetworkCapabilities(network) else { return false }
        return capabilities.hasCapability(ANetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    private func showTab(progress: Bool) {
        progressScroll.visibility = progress ? AView.VISIBLE : AView.GONE
        historyScroll.visibility = progress ? AView.GONE : AView.VISIBLE

        let selected = AColor.parseColor("#0B8B78")
        let unselected = AColor.TRANSPARENT
        let selectedText = AColor.WHITE
        let unselectedText = AColor.parseColor("#36515B")
        progressTab.backgroundTintList = AColorStateList.valueOf(progress ? selected : unselected)
        historyTab.backgroundTintList = AColorStateList.valueOf(!progress ? selected : unselected)
        progressTab.setTextColor(progress ? selectedText : unselectedText)
        historyTab.setTextColor(!progress ? selectedText : unselectedText)
    }

    private func renderProgress(data: TripleShotFirebaseRepository.KnowledgeDashboard) {
        progressContent.removeAllViews()

        let all = sumBuckets(values: data.allTime.values)
        let week = sumBuckets(values: data.currentWeek.values)
        let month = sumBuckets(values: data.currentMonth.values)

        let hero = ACardView()
        hero.radius = dp(value: 24).toFloat()
        hero.cardElevation = dp(value: 3).toFloat()
        hero.setCardBackgroundColor(AColor.parseColor("#F8FFFFFF"))
        hero.strokeColor = AColor.parseColor("#445FA99C")
        hero.strokeWidth = dp(value: 1)
        let heroBody = ALinearLayout()
        heroBody.orientation = ALinearLayout.VERTICAL
        heroBody.gravity = AGravity.CENTER
        heroBody.setPadding(dp(value: 18), dp(value: 18), dp(value: 18), dp(value: 18))
        hero.addView(heroBody)
        let allTimeText = ATextView()
        allTimeText.text = getString(R.string.minik_swish_progress_all_time)
        allTimeText.textSize = 15
        allTimeText.setTextColor(AColor.parseColor("#5A6A70"))
        allTimeText.gravity = AGravity.CENTER
        heroBody.addView(allTimeText)
        let allPercentText = ATextView()
        allPercentText.text = "\(all.accuracyPercent)%"
        allPercentText.textSize = 42
        allPercentText.setTypeface(allPercentText.typeface, ATypeface.BOLD)
        allPercentText.setTextColor(AColor.parseColor("#0B8B78"))
        allPercentText.gravity = AGravity.CENTER
        heroBody.addView(allPercentText)
        let allCountsText = ATextView()
        allCountsText.text = answersText(count: all.total) + "  \u{2022}  " + correctText(count: all.correct)
        allCountsText.textSize = 15
        allCountsText.setTextColor(AColor.parseColor("#42545C"))
        allCountsText.gravity = AGravity.CENTER
        heroBody.addView(allCountsText)
        progressContent.addView(hero, matchWrap(top: 2))

        let periodRow = ALinearLayout()
        periodRow.orientation = ALinearLayout.HORIZONTAL
        periodRow.gravity = AGravity.CENTER
        periodRow.addView(periodCard(title: getString(R.string.minik_swish_progress_this_week), bucket: week), weighted(end: 5))
        periodRow.addView(periodCard(title: getString(R.string.minik_swish_progress_this_month), bucket: month), weighted(start: 5))
        progressContent.addView(periodRow, matchWrap(top: 10))

        // Graphs instead of "W42/26" rows (owner, 2026-12-03). Weeks and months in UTC, like the cards above.
        addSectionTitle(parent: progressContent, title: getString(R.string.minik_swish_progress_weekly_trend))
        addCaption(parent: progressContent, caption: getString(R.string.minik_swish_progress_trend_caption))
        addTrendChart(parent: progressContent, answers: data.answers, period: ProgressTrend.Period.WEEK)

        addSectionTitle(parent: progressContent, title: getString(R.string.minik_swish_progress_monthly_trend))
        addTrendChart(parent: progressContent, answers: data.answers, period: ProgressTrend.Period.MONTH)

        addSectionTitle(parent: progressContent, title: getString(R.string.minik_swish_progress_categories))
        let language = currentLanguageCode()
        // QuestionCategory.values() (declaration order) -> filter -> STABLE sortedByDescending (ties keep enum order).
        let categories = QuestionCategory.allCases
            .map { category -> (first: QuestionCategory, second: TripleShotFirebaseRepository.KnowledgeBucket) in
                (first: category, second: data.allTime[category.name] ?? TripleShotFirebaseRepository.KnowledgeBucket())
            }
            .filter { $0.second.total > 0 }
            .kSortedByDescending { $0.second.total }

        if categories.isEmpty {
            addEmptyText(parent: progressContent, textValue: getString(R.string.minik_swish_progress_no_data))
        } else {
            for (category, bucket) in categories {
                let breakdown = ProgressTopics.breakdown(answers: data.answers, subject: category, subjectTotal: bucket.total)
                progressContent.addView(categoryCard(category: category, title: category.labelFor(languageCode: language), bucket: bucket, breakdown: breakdown, language: language), matchWrap(top: 7))
            }
        }
    }

    private func renderHistory(data: TripleShotFirebaseRepository.KnowledgeDashboard) {
        historyContent.removeAllViews()
        if data.attempts.isEmpty {
            addEmptyText(parent: historyContent, textValue: getString(R.string.minik_swish_progress_history_empty))
            return
        }
        let language = currentLanguageCode()
        for attempt in data.attempts {
            // `runCatching { QuestionCategory.valueOf(attempt.category) }.getOrNull()`
            let category = QuestionCategory.named(attempt.category)
            let categoryLabel = category?.labelFor(languageCode: language) ?? attempt.category
            historyContent.addView(historyCard(attempt: attempt, categoryLabel: categoryLabel), matchWrap(top: 7))
        }
    }

    private func periodCard(title: String, bucket: TripleShotFirebaseRepository.KnowledgeBucket) -> AView {
        let card = ACardView()
        card.radius = dp(value: 20).toFloat()
        card.cardElevation = 0
        card.setCardBackgroundColor(AColor.parseColor("#F3FFFFFF"))
        card.strokeColor = AColor.parseColor("#335B7B83")
        card.strokeWidth = dp(value: 1)
        let body = ALinearLayout()
        body.orientation = ALinearLayout.VERTICAL
        body.gravity = AGravity.CENTER
        body.setPadding(dp(value: 10), dp(value: 14), dp(value: 10), dp(value: 14))
        card.addView(body)
        let titleText = ATextView()
        titleText.text = title
        titleText.textSize = 14
        titleText.setTextColor(AColor.parseColor("#5D6B71"))
        titleText.gravity = AGravity.CENTER
        body.addView(titleText)
        let percentText = ATextView()
        percentText.text = "\(bucket.accuracyPercent)%"
        percentText.textSize = 27
        percentText.setTypeface(percentText.typeface, ATypeface.BOLD)
        percentText.setTextColor(AColor.parseColor("#7042B8"))
        percentText.gravity = AGravity.CENTER
        body.addView(percentText)
        let answersText = ATextView()
        answersText.text = self.answersText(count: bucket.total)
        answersText.textSize = 11
        answersText.setTextColor(AColor.parseColor("#65747A"))
        answersText.gravity = AGravity.CENTER
        body.addView(answersText)
        return card
    }

    /** Subjects whose sub-subjects are open; kept while the screen is open. */
    private var openSubjects = Set<QuestionCategory>()

    private func categoryCard(
        category: QuestionCategory,
        title: String,
        bucket: TripleShotFirebaseRepository.KnowledgeBucket,
        breakdown: ProgressTopics.Breakdown,
        language: String
    ) -> AView {
        let card = ACardView()
        card.radius = dp(value: 18).toFloat()
        card.cardElevation = 0
        card.setCardBackgroundColor(AColor.parseColor("#F5FFFFFF"))
        let body = ALinearLayout()
        body.orientation = ALinearLayout.VERTICAL
        body.setPadding(dp(value: 14), dp(value: 12), dp(value: 14), dp(value: 12))
        card.addView(body)
        addScoreRows(body: body, title: title, percent: bucket.accuracyPercent, correct: bucket.correct, total: bucket.total, titleSize: 16)
        if !breakdown.rows.isEmpty { addSubSubjects(body: body, category: category, subject: title, breakdown: breakdown, language: language) }
        return card
    }

    /**
     * A subject's sub-subjects (owner, 2026-12-03: "CSS and HTML are not the same"), each with the same numbers as
     * the subject, under a row that opens and closes them. Answers saved before sub-subjects existed count in the
     * subject only; a line says how many.
     */
    private func addSubSubjects(
        body: ALinearLayout,
        category: QuestionCategory,
        subject: String,
        breakdown: ProgressTopics.Breakdown,
        language: String
    ) {
        let list = ALinearLayout()
        list.orientation = ALinearLayout.VERTICAL
        list.setPaddingRelative(dp(value: 12), 0, 0, dp(value: 2))
        for row in breakdown.rows {
            let divider = AView()
            divider.setBackgroundColor(AColor.parseColor("#E3ECEA"))
            let dividerParams = ALinearLayout.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, dp(value: 1))
            dividerParams.topMargin = dp(value: 8)
            dividerParams.bottomMargin = dp(value: 8)
            list.addView(divider, dividerParams)
            addScoreRows(body: list, title: row.topic.labelFor(languageCode: language), percent: row.percent, correct: row.correct, total: row.total, titleSize: 15)
        }
        if breakdown.withoutTopic > 0 {
            let without = ATextView()
            without.text = getString(R.string.minik_swish_progress_without_sub_subject, breakdown.withoutTopic)
            without.textSize = 11
            without.setTextColor(AColor.parseColor("#68777D"))
            without.setPadding(0, dp(value: 10), 0, 0)
            list.addView(without)
        }
        let toggle = ATextView()
        toggle.textSize = 14
        toggle.setTypeface(toggle.typeface, ATypeface.BOLD)
        toggle.setTextColor(AColor.parseColor("#0B6F62"))
        toggle.gravity = AGravity.CENTER_VERTICAL | AGravity.START
        toggle.includeFontPadding = false
        toggle.minHeight = dp(value: 44)
        toggle.isClickable = true
        toggle.isFocusable = true
        // `background = getDrawable(?android:attr/selectableItemBackground)`: a ripple, transparent at rest; AndroidKit
        // draws no ripples (see the file header).
        // Kotlin's local `fun show(open)`; it reaches the views it changes through weak references (the toggle's click
        // listener holds it: a cycle the JVM collects and ARC does not).
        let rowCount = breakdown.rows.count
        let show: (Bool) -> Void = { [weak self, weak list, weak toggle] isOpen in
            guard let self = self, let list = list, let toggle = toggle else { return }
            list.visibility = isOpen ? AView.VISIBLE : AView.GONE
            let label = self.getString(R.string.minik_swish_progress_sub_subjects, rowCount)
            let spannable = ASpannableString(label + (isOpen ? "  \u{25B4}" : "  \u{25BE}"))
            spannable.setSpan(ARelativeSizeSpan(1.5), label.utf16.count, spannable.length, ASpanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            toggle.setText(spannable)
            toggle.contentDescription = self.getString(
                isOpen ? R.string.minik_swish_progress_hide_sub_subjects : R.string.minik_swish_progress_show_sub_subjects,
                subject
            )
        }
        show(openSubjects.contains(category))
        toggle.setOnClickListener { [weak self] _ in
            guard let self = self else { return }
            let isOpen = !self.openSubjects.contains(category)
            if isOpen { self.openSubjects.insert(category) } else { self.openSubjects.remove(category) }
            show(isOpen)
        }
        let toggleParams = ALinearLayout.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        toggleParams.topMargin = dp(value: 4)
        body.addView(toggle, toggleParams)
        body.addView(list)
    }

    /** Name and %, a bar, then "correct / answers": the same for a subject and its sub-subjects. */
    private func addScoreRows(body: ALinearLayout, title: String, percent: Int, correct: Int, total: Int, titleSize: Float) {
        let row = ALinearLayout()
        row.orientation = ALinearLayout.HORIZONTAL
        row.gravity = AGravity.CENTER_VERTICAL
        let titleText = ATextView()
        titleText.text = title
        // A Latin name ("Java") starts at the screen's start side in Hebrew too, away from the percentage.
        titleText.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        titleText.textSize = titleSize
        titleText.setTypeface(titleText.typeface, ATypeface.BOLD)
        titleText.setTextColor(AColor.parseColor("#24353D"))
        row.addView(titleText, ALinearLayout.LayoutParams(0, AViewGroup.LayoutParams.WRAP_CONTENT, 1))
        let accuracyText = ATextView()
        accuracyText.text = getString(R.string.minik_swish_progress_accuracy_format, percent)
        accuracyText.textSize = titleSize - 1
        accuracyText.setTypeface(accuracyText.typeface, ATypeface.BOLD)
        accuracyText.setTextColor(AColor.parseColor("#0B8B78"))
        row.addView(accuracyText)
        body.addView(row)
        let bar = AProgressBar(nil, android.R.attr.progressBarStyleHorizontal)
        bar.max = 100
        bar.progress = percent
        bar.progressTintList = AColorStateList.valueOf(AColor.parseColor("#0B8B78"))
        bar.progressBackgroundTintList = AColorStateList.valueOf(AColor.parseColor("#DCE9E6"))
        let barParams = ALinearLayout.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, dp(value: 8))
        barParams.topMargin = dp(value: 8)
        body.addView(bar, barParams)
        let countsText = ATextView()
        countsText.text = correctText(count: correct) + " / " + answersText(count: total)
        countsText.textSize = 11
        countsText.setTextColor(AColor.parseColor("#68777D"))
        countsText.setPadding(0, dp(value: 5), 0, 0)
        body.addView(countsText)
    }

    private func historyCard(
        attempt: TripleShotFirebaseRepository.KnowledgeAttemptRecord,
        categoryLabel: String
    ) -> AView {
        let card = ACardView()
        card.radius = dp(value: 18).toFloat()
        card.cardElevation = dp(value: 1).toFloat()
        card.setCardBackgroundColor(AColor.parseColor("#F8FFFFFF"))
        card.strokeColor = AColor.parseColor(attempt.correct ? "#334FAE85" : "#33C56A64")
        card.strokeWidth = dp(value: 1)
        let body = ALinearLayout()
        body.orientation = ALinearLayout.VERTICAL
        body.setPadding(dp(value: 14), dp(value: 12), dp(value: 14), dp(value: 13))
        card.addView(body)

        let top = ALinearLayout()
        top.orientation = ALinearLayout.HORIZONTAL
        top.gravity = AGravity.CENTER_VERTICAL
        let categoryText = ATextView()
        categoryText.text = categoryLabel
        categoryText.textSize = 11
        categoryText.setTypeface(categoryText.typeface, ATypeface.BOLD)
        categoryText.setTextColor(AColor.parseColor("#7042B8"))
        top.addView(categoryText, ALinearLayout.LayoutParams(0, AViewGroup.LayoutParams.WRAP_CONTENT, 1))
        let badge = ATextView()
        badge.text = getString(attempt.correct ? R.string.minik_swish_progress_correct_badge : R.string.minik_swish_progress_wrong_badge)
        badge.textSize = 11
        badge.setTypeface(badge.typeface, ATypeface.BOLD)
        badge.setTextColor(AColor.WHITE)
        badge.background = pill(color: attempt.correct ? "#0B8B78" : "#B9534D")
        badge.setPadding(dp(value: 9), dp(value: 4), dp(value: 9), dp(value: 4))
        top.addView(badge)
        body.addView(top)

        let promptText = ATextView()
        promptText.setTypeface(promptText.typeface, ATypeface.BOLD)
        promptText.setTextColor(AColor.parseColor("#1B2B32"))
        promptText.setPadding(0, dp(value: 8), 0, 0)
        // The question in its own language's direction, from its start edge, whatever the screen's language
        // (screenshots 2026-12-04: a Hebrew question in the English screen read "INCLUDE (name)" before its Hebrew).
        // Kotlin `attempt.prompt.ifBlank { attempt.questionId }`.
        let prompt = attempt.prompt.kotlinIsBlank ? attempt.questionId : attempt.prompt
        promptText.textDirection = QuestionDirection.isRtl(prompt) ? AView.TEXT_DIRECTION_RTL : AView.TEXT_DIRECTION_LTR
        promptText.textAlignment = AView.TEXT_ALIGNMENT_TEXT_START
        WholeText.question(promptText, QuestionDirection.display(prompt), 17)
        body.addView(promptText)

        addAnswerLine(parent: body, label: getString(R.string.minik_swish_progress_your_answer), value: attempt.selectedAnswer, positive: attempt.correct)
        if !attempt.correct || attempt.correctAnswer != attempt.selectedAnswer {
            addAnswerLine(parent: body, label: getString(R.string.minik_swish_progress_correct_answer), value: attempt.correctAnswer, positive: true)
        }

        let date: String
        if attempt.answeredAt > 0 {
            date = ASimpleDateFormat("dd/MM/yyyy HH:mm", ALocale.getDefault()).format(ADate(attempt.answeredAt))
        } else {
            date = ""
        }
        let footer = ATextView()
        // `listOf(date, gameTypeLabel(attempt.gameType)).filter { it.isNotBlank() }.joinToString(" • ")`
        footer.text = [date, gameTypeLabel(saved: attempt.gameType)]
            .filter { !$0.kotlinIsBlank }
            .joined(separator: " \u{2022} ")
        footer.textDirection = screenTextDirection()
        footer.textSize = 10
        footer.setTextColor(AColor.parseColor("#7B888D"))
        footer.setPadding(0, dp(value: 8), 0, 0)
        body.addView(footer)
        return card
    }

    /**
     * The game a saved answer came from, in the screen's language (owner, 2026-12-02: Hebrew showed "TEAM MATCH").
     * Saves keep the GameType name; one that this version does not know is shown as saved.
     * (Kotlin-private; internal for the parity tests.)
     */
    func gameTypeLabel(saved: String) -> String {
        // `runCatching { GameType.valueOf(saved) }.getOrNull() ?: return saved.replace('_', ' ')`
        guard let type = GameType.named(saved) else { return saved.replacingOccurrences(of: "_", with: " ") }
        let label: AStringRes
        switch type {
        case .PRACTICE: label = R.string.minik_swish_progress_game_practice
        case .SHOOTING_CHALLENGE: label = R.string.minik_swish_progress_game_shooting_challenge
        case .HORSE: label = R.string.minik_swish_progress_game_horse
        case .ONE_ON_ONE: label = R.string.minik_swish_progress_game_one_on_one
        case .TEAM_MATCH: label = R.string.minik_swish_progress_game_team_match
        }
        return getString(label)
    }

    /** The screen's language direction for its own lines, from the app's language rather than the device default. */
    private func screenTextDirection() -> Int { return rtlUi() ? AView.TEXT_DIRECTION_RTL : AView.TEXT_DIRECTION_LTR }

    /** A Hebrew screen (the charts' direction). Saved questions and answers take their own (QuestionDirection). */
    private func rtlUi() -> Bool { return ["he", "iw"].contains(resources.configuration.locales[0].language) }

    private func addAnswerLine(parent: ALinearLayout, label: String, value: String, positive: Bool) {
        let line = ATextView()
        line.setTextColor(AColor.parseColor(positive ? "#246B59" : "#9C4B47"))
        line.setPadding(0, dp(value: 7), 0, 0)
        // The line goes the screen language's way (its language, not the device's default one); the answer is
        // isolated in its own direction inside it (QuestionDirection).
        line.textDirection = screenTextDirection()
        // `"$label: ${QuestionDirection.inSentence(value.ifBlank { "\u{2014}" })}"`, whole (Android 2ba5512).
        WholeText.question(line, "\(label): \(QuestionDirection.inSentence(value.kotlinIsBlank ? "\u{2014}" : value))", 14)
        parent.addView(line)
    }

    private func addSectionTitle(parent: ALinearLayout, title: String) {
        let section = ATextView()
        section.text = title
        section.textSize = 17
        section.setTypeface(section.typeface, ATypeface.BOLD)
        section.setTextColor(AColor.parseColor("#1B3038"))
        section.setPadding(dp(value: 3), dp(value: 18), dp(value: 3), dp(value: 5))
        parent.addView(section)
    }

    private func addCaption(parent: ALinearLayout, caption: String) {
        let captionText = ATextView()
        captionText.text = caption
        captionText.textSize = 12
        captionText.setTextColor(AColor.parseColor("#5F6F76"))
        captionText.setPadding(dp(value: 3), 0, dp(value: 3), dp(value: 6))
        parent.addView(captionText)
    }

    /**
     * The weekly or monthly graph ([ProgressTrend], drawn by [ProgressTrendChart]) on a card the width of the
     * screen, or the "not enough answers yet" text.
     */
    private func addTrendChart(
        parent: ALinearLayout,
        answers: [ProgressAnswer],
        period: ProgressTrend.Period
    ) {
        let utc = ATimeZone.getTimeZone("UTC")
        let points = ProgressTrend.points(answers: answers, period: period, nowMs: ASystem.currentTimeMillis(), zone: utc)
        if points.isEmpty {
            addEmptyText(parent: parent, textValue: getString(R.string.minik_swish_progress_no_data))
            return
        }
        let locale = resources.configuration.locales[0]
        let rtl = rtlUi()
        let format = ASimpleDateFormat(period == ProgressTrend.Period.WEEK ? "d MMM" : "LLL", locale)
        format.timeZone = utc
        let yearFormat = ASimpleDateFormat("LLL yyyy", locale)
        yearFormat.timeZone = utc
        func calendarOf(_ ms: Int64) -> ACalendar {
            let calendar = ACalendar.getInstance(utc)
            calendar.timeInMillis = ms
            return calendar
        }
        // `points.map { YEAR }.distinct().size > 1`
        let manyYears = Set(points.map { calendarOf($0.startMs).get(ACalendar.YEAR) }).count > 1
        let labels: [String] = points.map { (point) -> String in
            let january = calendarOf(point.startMs).get(ACalendar.MONTH) == ACalendar.JANUARY
            if period == ProgressTrend.Period.MONTH && manyYears && january {
                return yearFormat.format(ADate(point.startMs))
            }
            return format.format(ADate(point.startMs))
        }
        let chart = ProgressTrendChart()
        chart.columns = points.enumerated().map { (i, point) in ProgressTrendChart.Column(labels[i], point) }
        // Hebrew dates read right to left (the day on the right), in a graph whose time runs left to right.
        chart.rightToLeftLabels = rtl
        chart.contentDescription = points.enumerated().map { (i, point) -> String in
            if let it = point.percent {
                if CountText.form(point.total) == CountText.Form.ONE {
                    return getString(R.string.minik_swish_progress_trend_point_one, labels[i], it)
                }
                return getString(R.string.minik_swish_progress_trend_point, labels[i], it, point.total)
            }
            return getString(R.string.minik_swish_progress_trend_empty_point, labels[i])
        }.joined(separator: "; ")
        let card = ACardView()
        card.radius = dp(value: 18).toFloat()
        card.cardElevation = 0
        card.setCardBackgroundColor(AColor.parseColor("#F5FFFFFF"))
        let chartParams = AFrameLayout.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        chartParams.setMargins(dp(value: 6), dp(value: 8), dp(value: 10), dp(value: 6))
        card.addView(chart, chartParams)
        parent.addView(card, matchWrap(top: 2))
    }

    /// Sums totals and corrects (private in Kotlin).
    func sumBuckets(values: [TripleShotFirebaseRepository.KnowledgeBucket]) -> TripleShotFirebaseRepository.KnowledgeBucket {
        return TripleShotFirebaseRepository.KnowledgeBucket(
            total: values.reduce(0) { $0 + $1.total },
            correct: values.reduce(0) { $0 + $1.correct }
        )
    }

    private func addEmptyText(parent: ALinearLayout, textValue: String) {
        let empty = ATextView()
        empty.text = textValue
        empty.textSize = 15
        empty.setTextColor(AColor.parseColor("#65757B"))
        empty.gravity = AGravity.CENTER
        empty.setPadding(dp(value: 18), dp(value: 18), dp(value: 18), dp(value: 18))
        parent.addView(empty)
    }

    private func pill(color: String) -> FamilySkyDrawable {
        let face = FamilySkyDrawable()
        face.shape = AGradientDrawable.RECTANGLE
        face.cornerRadius = dp(value: 20).toFloat()
        face.setColor(AColor.parseColor(color))
        return face
    }

    /** "1 answer" / "\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D4} \u{05D0}\u{05D7}\u{05EA}", or "%d answers" / "%d ..." ([CountText]). */
    private func answersText(count: Int) -> String {
        if CountText.form(count) == CountText.Form.ONE { return getString(R.string.minik_swish_progress_answers_one) }
        return getString(R.string.minik_swish_progress_answers_format, count)
    }

    /** "1 correct" / "\u{05E0}\u{05DB}\u{05D5}\u{05E0}\u{05D4} \u{05D0}\u{05D7}\u{05EA}", or "%d correct" / "%d ..." ([CountText]). */
    private func correctText(count: Int) -> String {
        if CountText.form(count) == CountText.Form.ONE { return getString(R.string.minik_swish_progress_correct_one) }
        return getString(R.string.minik_swish_progress_correct_format, count)
    }

    /// `(ConfigurationCompat.getLocales(configuration)[0] ?: Locale.getDefault())?.language`.
    private func currentLanguageCode() -> String {
        return (AConfigurationCompat.getLocales(resources.configuration)[0] ?? ALocale.getDefault()).language
    }

    private func dp(value: Int) -> Int { return (value.toFloat() * resources.displayMetrics.density).toInt() }

    private func matchWrap(top: Int = 0) -> ALinearLayout.LayoutParams {
        let params = ALinearLayout.LayoutParams(AViewGroup.LayoutParams.MATCH_PARENT, AViewGroup.LayoutParams.WRAP_CONTENT)
        params.topMargin = dp(value: top)
        return params
    }

    private func weighted(start: Int = 0, end: Int = 0) -> ALinearLayout.LayoutParams {
        let params = ALinearLayout.LayoutParams(0, AViewGroup.LayoutParams.WRAP_CONTENT, 1)
        params.marginStart = dp(value: start)
        params.marginEnd = dp(value: end)
        return params
    }
}

// MARK: - res/layout/fragment_triple_shot_progress.xml

extension TripleShotProgressFragment {
    /// The XML layout as Android inflates it: ConstraintLayout (#FFFDF5) > [ImageView progressBackground (court art,
    /// centerCrop, alpha 0.22, all four edges), LinearLayout progressShell (vertical, ≤ 520 dp wide, centred, padding
    /// 16/18/16/12) > header row (back button, title column, 44 dp spacer), tab card, spinner, error text, two
    /// ScrollViews with their content columns]. XML dimensions are read like Android: layout sizes, margins, paddings,
    /// text sizes, button corner radii and stroke widths as whole pixels (getDimensionPixelSize), card corner radius
    /// and elevation as float pixels (getDimension).
    enum Layout {
        static let PARENT = AConstraintLayout.LayoutParams.PARENT_ID
        static let MATCH = AViewGroup.LayoutParams.MATCH_PARENT
        static let WRAP = AViewGroup.LayoutParams.WRAP_CONTENT

        /// A dp dimension read with getDimensionPixelSize.
        static func px(_ dp: Float) -> Int {
            return ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_DIP, dp)
        }

        /// A dp dimension read with getDimension (MaterialCardView cardCornerRadius / cardElevation).
        static func pxF(_ dp: Float) -> Float {
            return ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_DIP, dp)
        }

        /// `android:textStyle="bold"` under the theme's android:fontFamily "sans".
        static func bold(_ view: ATextView) {
            view.setTypeface(ATypeface.create("sans", ATypeface.NORMAL), ATypeface.BOLD)
        }

        /// 0dp x 0dp constrained to the four parent edges.
        static func fillParent() -> AConstraintLayout.LayoutParams {
            let params = AConstraintLayout.LayoutParams(0, 0)
            params.topToTop = PARENT
            params.bottomToBottom = PARENT
            params.startToStart = PARENT
            params.endToEnd = PARENT
            return params
        }

        /// The builder registered for R.layout.fragment_triple_shot_progress.
        static func inflate(_ inflater: ALayoutInflater) -> AView {
            let root = AConstraintLayout()
            root.layoutParams = AViewGroup.LayoutParams(MATCH, MATCH)
            root.setBackgroundColor(argbInt(0xFFFFFDF5))

            // <ImageView progressBackground>: 0dp x 0dp, alpha 0.22, centerCrop, triple_shot_court_background,
            // contentDescription @null.
            let background = AImageView()
            background.viewId = R.id.progressBackground
            background.setAlpha(0.22)
            background.scaleType = AImageView.ScaleType.CENTER_CROP
            background.setImageResource(R.drawable.triple_shot_court_background)
            root.addView(background, fillParent())

            // <LinearLayout progressShell>: 0dp x 0dp, vertical, paddingStart/End 16dp, paddingTop 18dp,
            // paddingBottom 12dp, constraintWidth_max 520dp.
            let shell = ALinearLayout()
            shell.viewId = R.id.progressShell
            shell.orientation = ALinearLayout.VERTICAL
            shell.setPaddingRelative(px(16), px(18), px(16), px(12))

            // Header row: match x wrap, gravity center_vertical, horizontal.
            let header = ALinearLayout()
            header.gravity = AGravity.CENTER_VERTICAL
            header.orientation = ALinearLayout.HORIZONTAL

            // <TripleShotButton progressBackButton> style TextButton: 44dp x 44dp, minWidth 0dp, text "‹", 28sp,
            // #17343E, contentDescription @string/minik_swish_progress_back.
            let back = TripleShotButton(style: AButton.Style.TEXT)
            back.viewId = R.id.progressBackButton
            back.minimumWidth = 0
            back.minWidth = 0
            back.text = "\u{2039}"
            back.applyXmlTextSize(28)
            back.setTextColor(argbInt(0xFF17343E))
            back.contentDescription = AResources.getString(R.string.minik_swish_progress_back)
            header.addView(back, ALinearLayout.LayoutParams(px(44), px(44)))

            // Title column: 0dp x wrap, weight 1, vertical, gravity center.
            let titles = ALinearLayout()
            titles.orientation = ALinearLayout.VERTICAL
            titles.gravity = AGravity.CENTER
            let title = ATextView()
            title.setText(res: R.string.minik_swish_progress_title)
            title.setTextColor(argbInt(0xFF142129))
            title.applyXmlTextSize(25)
            bold(title)
            titles.addView(title, ALinearLayout.LayoutParams(WRAP, WRAP))
            let subtitle = ATextView()
            subtitle.setText(res: R.string.minik_swish_progress_subtitle)
            subtitle.setTextColor(argbInt(0xFF5F6F76))
            subtitle.applyXmlTextSize(15)
            titles.addView(subtitle, ALinearLayout.LayoutParams(WRAP, WRAP))
            header.addView(titles, ALinearLayout.LayoutParams(0, WRAP, 1))

            // A plain <View> 44dp x 44dp (TripleShotControls removes it when it moves the back button).
            let spacer = AView()
            header.addView(spacer, ALinearLayout.LayoutParams(px(44), px(44)))
            shell.addView(header, ALinearLayout.LayoutParams(MATCH, WRAP))

            // <MaterialCardView>: match x 52dp, marginTop 12dp, #F4FFFFFF, radius 18dp, elevation 0dp,
            // stroke #334F7C86 1dp.
            let tabCard = ACardView()
            tabCard.setCardBackgroundColor(argbInt(0xF4FFFFFF))
            tabCard.radius = pxF(18)
            tabCard.cardElevation = pxF(0)
            tabCard.strokeColor = argbInt(0x334F7C86)
            tabCard.strokeWidth = px(1)
            let tabs = ALinearLayout()
            tabs.orientation = ALinearLayout.HORIZONTAL
            tabs.setPadding(px(4), px(4), px(4), px(4))

            // <TripleShotButton progressTabButton>: 0dp x match, weight 1, textAllCaps false, bold, cornerRadius 14dp.
            let progressTab = TripleShotButton()
            progressTab.viewId = R.id.progressTabButton
            progressTab.setText(res: R.string.minik_swish_progress_tab_progress)
            progressTab.setAllCaps(false)
            bold(progressTab)
            progressTab.cornerRadius = px(14)
            tabs.addView(progressTab, ALinearLayout.LayoutParams(0, MATCH, 1))

            // <TripleShotButton historyTabButton> style TextButton: 0dp x match, weight 1, textAllCaps false,
            // cornerRadius 14dp.
            let historyTab = TripleShotButton(style: AButton.Style.TEXT)
            historyTab.viewId = R.id.historyTabButton
            historyTab.setText(res: R.string.minik_swish_progress_tab_questions)
            historyTab.setAllCaps(false)
            historyTab.cornerRadius = px(14)
            tabs.addView(historyTab, ALinearLayout.LayoutParams(0, MATCH, 1))
            tabCard.addView(tabs, AFrameLayout.LayoutParams(MATCH, MATCH))
            let tabCardParams = ALinearLayout.LayoutParams(MATCH, px(52))
            tabCardParams.topMargin = px(12)
            shell.addView(tabCard, tabCardParams)

            // <ProgressBar progressLoading>: 36dp x 36dp, layout_gravity center, marginTop 28dp.
            let loading = AProgressBar()
            loading.viewId = R.id.progressLoading
            let loadingParams = ALinearLayout.LayoutParams(px(36), px(36))
            loadingParams.gravity = AGravity.CENTER
            loadingParams.topMargin = px(28)
            shell.addView(loading, loadingParams)

            // <TextView progressError>: match x wrap, marginTop 16dp, gravity center, #8C3B3B, 15sp, gone.
            let error = ATextView()
            error.viewId = R.id.progressError
            error.gravity = AGravity.CENTER
            error.setTextColor(argbInt(0xFF8C3B3B))
            error.applyXmlTextSize(15)
            error.visibility = AView.GONE
            let errorParams = ALinearLayout.LayoutParams(MATCH, WRAP)
            errorParams.topMargin = px(16)
            shell.addView(error, errorParams)

            // Shown with progressError: try loading again (needs the internet). Android 2ba5512.
            // <TripleShotButton progressRetryButton>: wrap x 52dp, layout_gravity center_horizontal, marginTop 12dp,
            // minWidth 160dp, paddingHorizontal 24dp, text minik_swish_progress_retry, textAllCaps false, 17sp, gone,
            // backgroundTint #0B8B78, cornerRadius 18dp.
            let retry = TripleShotButton()
            retry.viewId = R.id.progressRetryButton
            retry.minimumWidth = px(160)
            retry.minWidth = px(160)
            // paddingHorizontal replaces the style's sides (a MaterialButton has no horizontal insets); the style's
            // top / bottom padding and insets stay.
            retry.setPadding(px(24), retry.paddingTop, px(24), retry.paddingBottom)
            retry.setText(res: R.string.minik_swish_progress_retry)
            retry.setAllCaps(false)
            retry.applyXmlTextSize(17)
            retry.visibility = AView.GONE
            retry.setBackgroundTintList(AColorStateList.valueOf(argbInt(0xFF0B8B78)))
            retry.cornerRadius = px(18)
            let retryParams = ALinearLayout.LayoutParams(WRAP, px(52))
            retryParams.gravity = AGravity.CENTER_HORIZONTAL
            retryParams.topMargin = px(12)
            shell.addView(retry, retryParams)

            // <ScrollView progressScroll / historyScroll>: match x 0dp, weight 1, marginTop 10dp, clipToPadding false,
            // overScrollMode never, gone; each holds a vertical match x wrap column with paddingBottom 28dp.
            for (scrollId, contentId) in [(R.id.progressScroll, R.id.progressContent), (R.id.historyScroll, R.id.historyContent)] {
                let scroll = AScrollView()
                scroll.viewId = scrollId
                scroll.clipToPadding = false
                scroll.overScrollMode = AView.OVER_SCROLL_NEVER
                scroll.visibility = AView.GONE
                let content = ALinearLayout()
                content.viewId = contentId
                content.orientation = ALinearLayout.VERTICAL
                content.setPadding(0, 0, 0, px(28))
                scroll.addView(content, AFrameLayout.LayoutParams(MATCH, WRAP))
                let scrollParams = ALinearLayout.LayoutParams(MATCH, 0, 1)
                scrollParams.topMargin = px(10)
                shell.addView(scroll, scrollParams)
            }

            let shellParams = fillParent()
            shellParams.matchConstraintMaxWidth = px(520)
            root.addView(shell, shellParams)
            return root
        }
    }
}
