import Foundation

// Port of ui/TripleShotGameFragment.kt (Android 26e145b), lines 1985-4397 (1985-4316 at 35474fa, 1978-4286 at 111205e,
// 1974-4281 at b0a04a9, 1960-4171 at 6b21d6b, 1960-4170 at fea74ed, 1953-4142 at 2ba5512 / 8720cf8): part 2 of the split
// class (DESIGN 2.9/2.10; spec 14-game2). Statement by statement, Kotlin names and member
// order kept. 6b21d6b (cbbbcf9): every player's and bot's name put into a sentence or a score line is isolated
// (model/PlayerNameText): `currentBotDisplayName`, the bot's live name, the result lines, the Live HORSE turn line,
// the live ranking and the opponents' score lines.
// fea74ed (fa940d5, fea74ed): `afterNetSettles` runs the answer review of a made basket once the net has finished
// moving (TripleShotCourtView.netSettleRemainingMs, game/NetReaction): the local HORSE resolution (the made-basket
// celebration now starts at once) and the bot match's bot shot wait for it, like part 1's own shot and Live HORSE.
// 111205e (9b10934): the bot match's name-and-score cell (`updateHud`) is ui/ScoreCell: the name (isolated by
// model/ScoreCellText, no longer here) and the score share a line only when both fit the cell at HUD_TEXT_SP,
// otherwise the score gets a line of its own, so a long name never has the score among its words.
// 35474fa (7706cc6, d1b80ca, d1323d4): the computer player's result says what its turn earned and why
// (game/BotTurnMessage: scored, still scored for the basket only after a wrong answer, missed with the answer's points,
// missed with none), with the turn's points ("1 point" by model/CountText) and the "correct answer is highlighted" line;
// the bot's turn now starts from the tap on the person's result (part 1, game/TurnResultFlow), so the companion's
// 260 ms bot response delay is gone. Debug builds log the bot's turn (TRIPLE_MSG botTurn, ALog.i under `#if DEBUG`).
// aada212 / e1aab01 (review of 2026-12-09, items 1, 2 and 4): the person's answer review (`buildFeedback`) is
// model/AnswerFeedbackText's paragraphs: a short centred heading, the correct answer when the person missed it, the
// explanation, then the shot and its points as one sentence, and "Tap anywhere to continue" centred
// (`feedbackParagraphs`: AlignmentSpan + RelativeSizeSpan half-line gaps; model/ResultLineText is gone). The answers are
// plain TextViews (`newAnswerView`: dark ink, no outline) on an opaque capsule, 16-17 sp for every length. How to shoot
// and Exit game share the bottom row (ui/GameBottomBar: `addChallengeExitLink`, `updateBottomBar`, `retireBottomBar`,
// `styleBottomButton`), brought above the tap overlay, which no longer has its own Exit game. The topic line sits
// right under the score bar, its letters centred in the band down to the question (`centreTopicInk`, rule 1).
//
// - Only methods, the nested `TutorialStep` enum (Kotlin L66-72) and `LiveTurnEvent` enum (L79-91), the nested
//   `TutorialFit` class (L3004 at 26e145b, assigned to this part) and the companion object live here. Every stored property of
//   the Kotlin class is declared by part 1 (TripleShotGameFragment.swift).
//   Kotlin `private` members are internal (split class). Companion constants are `static let` members, read as
//   `TripleShotGameFragment.NAME` from instance code.
// - `override fun onDestroyView()` (Kotlin L4243 at 26e145b) is `onDestroyView_impl()`; part 1 declares the forwarding
//   `override` stub (DESIGN 2.10).
// - Argument labels are the Kotlin parameter names (DESIGN 2.1).
// - Closures kept by views, the Handler, the court, the bot or Firebase capture `self` weakly (Android's GC
//   collects such cycles, ARC does not). Each of them re-checks `isAdded` / `ended` exactly like the Kotlin code,
//   so the behaviour is the same while the fragment exists.
// - Dead code kept (spec 14 section 1.2): `horseAttemptLabel` and `tapReviewText` are never called, as on Android.
// - Android 2ba5512: `horseScoreLabel` shows the whole name, then HorseMarks (letters in English, dots in Hebrew);
//   `qaHorseMarks` (debug launch extra "qaHorseMarks") is not ported (DESIGN 3: no debug launch extras on iOS) and
//   returns the real count, the release behaviour.
// - b0a04a9 (6aeefb4, f7aaf84, 357bf6f, c25a68f): HORSE's own shot-style window (`showHorseShotChoice`) is gone: its
//   choice is in the "How to shoot" window, `showControlsHelp` (ui/ShootingControlsWindow), which also changes the
//   controls (the sensors follow at once), holds a local game's clock while it is open and starts free practice's
//   first guide when it closes. `updateAnswerSpotBand` gives the court the band its answer spots must show in
//   (TripleShotCourtView.setAnswerSpotBand). The guide's panel stands at the bottom on a tall screen, with a question
//   and while aiming (`bottomPanelCap`, TutorialPanelPlacement.bottomPanelHeight, TUTORIAL_MIN_COURT_DP), and its
//   aim / pull / throw / free-play pages have touch-only texts when phone motion is off (`sensor.motionEnabled`).
// - No iOS-only control here: the exit control that replaces Android's system Back in every mode and phase
//   (spec 14 sections 8.22 and 10 Q6) is part 1's HUD exit button (`IOS_EXIT_BUTTON_ID`, DESIGN 12.3).

extension TripleShotGameFragment {

    /// Kotlin `private enum class TutorialStep` (L58-64). The ordinals 0-4 are the page numbers stored in
    /// `tutorialPage` / `tutorialProgress`.
    enum TutorialStep: String, KotlinEnum {
        case CHOOSE_ANSWER
        case AIM
        case PULL_BACK
        case THROW
        case FREE_PLAY
    }

    /**
     * A live player's last turn, shown under their score on the other players' screens. The Hebrew phrases are
     * what every app version sends, so they stay the values in the room; each screen shows them in its own
     * language.
     */
    enum LiveTurnEvent: String, KotlinEnum {
        case CORRECT_MADE
        case CORRECT_MISSED
        case WRONG_MADE
        case WRONG_MISSED
        case FINISHED

        var wire: String {
            switch self {
            case .CORRECT_MADE: return "ענה נכון וקלע \u{1F525}"
            case .CORRECT_MISSED: return "ענה נכון, החטיא"
            case .WRONG_MADE: return "קלע, אבל טעה בתשובה"
            case .WRONG_MISSED: return "החטיא וטעה"
            case .FINISHED: return "סיים"
            }
        }

        var label: AStringRes {
            switch self {
            case .CORRECT_MADE: return R.string.minik_swish_live_event_correct_made
            case .CORRECT_MISSED: return R.string.minik_swish_live_event_correct_missed
            case .WRONG_MADE: return R.string.minik_swish_live_event_wrong_made
            case .WRONG_MISSED: return R.string.minik_swish_live_event_wrong_missed
            case .FINISHED: return R.string.minik_swish_live_event_finished
            }
        }

        static func fromWire(_ value: String) -> LiveTurnEvent? {
            return LiveTurnEvent.allCases.first { $0.wire == value }
        }
    }

    /// Kotlin `private class TutorialFit(val natural: Int, val minimum: Int)` (L2898 at 111205e).
    final class TutorialFit {
        let natural: Int
        let minimum: Int

        init(natural: Int, minimum: Int) {
            self.natural = natural
            self.minimum = minimum
        }
    }

    func showHorseQuestionForHuman(category: QuestionCategory) {
        let q = nextHorseQuestion(category: category)
        horseQuestion = q
        selectedAnswerIndex = -1
        knowledgeAnswerRecorded = false
        feedbackShowing = false
        feedbackText.visibility = AView.GONE

        categoryText.text =
            q.category.labelFor(
                languageCode: (AConfigurationCompat.getLocales(resources.configuration)[0] ?? ALocale.getDefault())
                    .language
            )
        WholeText.question(questionText, readableQuestion(prompt: q.prompt), questionTextSizeFor(length: visibleLength(text: q.prompt)))
        if let questionScroll: AScrollView = view?.findViewById(R.id.questionScroll) { QuestionScroll.newQuestion(questionScroll) }
        questionText.background = questionReadableBackground()
        if let outlined = questionText as? OutlinedTextView {
            outlined.setOutlineColor(color: AColor.rgb(18, 35, 48))
            outlined.setOutlineWidthDp(dp: 0.45)
        }

        answerStrip.removeAllViews()
        answerViews.removeAll()
        addHorseAnswerViews(q: q)

        courtView.setHorseAnswerMode()
        courtView.randomizeBallSkin()
        sensor.prepareForAnswer()
        updateAnswerSelection()
        showQuestionUi()
    }

    func addHorseAnswerViews(q: TripleShotQuestion) {
        for (index, option) in q.answers.enumerated() {
            let tv = newAnswerView(q: q, index: index, text: option.text)
            answerStrip.addView(tv)
            answerViews.append(tv)
        }
    }

    /**
     * One answer of the question card, in every shooting game (owner 2026-12-09): larger, crisp letters (no outline
     * stroke around them, which blurred them) on an opaque card, starting at the reading edge (left in English,
     * right in Hebrew) with the same padding for A to D. The whole answer, on as many lines as it needs (WholeText):
     * never "..." or a cut line, even when the card then covers part of the hoop.
     */
    func newAnswerView(q: TripleShotQuestion, index: Int, text: String) -> ATextView {
        // androidx.appcompat.widget.AppCompatTextView: a plain TextView.
        let tv = ATextView()
        let params =
            ALinearLayout.LayoutParams(
                ALinearLayout.LayoutParams.MATCH_PARENT,
                ALinearLayout.LayoutParams.WRAP_CONTENT
            )
        params.topMargin = dp(v: 2)
        params.bottomMargin = dp(v: 2)
        tv.layoutParams = params
        tv.minHeight = dp(v: 44)
        tv.gravity = AGravity.START | AGravity.CENTER_VERTICAL
        tv.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        tv.layoutDirection = isHebrewUi() ? AView.LAYOUT_DIRECTION_RTL : AView.LAYOUT_DIRECTION_LTR
        tv.textDirection = AView.TEXT_DIRECTION_LOCALE
        tv.includeFontPadding = false
        tv.setPaddingRelative(dp(v: 12), dp(v: 8), dp(v: 12), dp(v: 8))
        tv.setLineSpacing(Float(dp(v: 1)), 1)
        WholeText.question(tv, answerDisplayText(index: index, text: text), answerTextSizeFor(length: visibleLength(text: text), answerCount: q.answers.count))
        tv.setTextColor(TripleShotGameFragment.ANSWER_INK)
        tv.setTypeface(tv.typeface, ATypeface.BOLD)
        tv.background = answerOutlineBackground(accentColor: answerAccentColor(index: index), selected: false)
        tv.isClickable = true
        tv.isFocusable = true
        tv.setOnClickListener { [weak self] _ in self?.selectAnswer(index: index) }
        return tv
    }

    /**
     * Shows the answer choices again after a HORSE shot and makes the correct answer
     * unmistakable. This is used for both the human and MINIK.
     */
    func showAnswerReview(
        question: TripleShotQuestion,
        selectedIndex: Int
    ) {
        guard let correctIndex = question.answers.firstIndex(where: { $0.qualityPercent >= 100 }) else { return }

        if answerViews.count != question.answers.count {
            answerStrip.removeAllViews()
            answerViews.removeAll()
            addHorseAnswerViews(q: question)
        }

        for (index, textView) in answerViews.enumerated() {
            let option = question.answers[index]
            let isCorrect = index == correctIndex
            let isWrongSelection = selectedIndex >= 0 && selectedIndex != correctIndex && index == selectedIndex

            textView.isClickable = false
            textView.isFocusable = false
            textView.setAlpha(isCorrect || isWrongSelection ? 1 : 0.82)
            let reviewText: String
            if isCorrect {
                reviewText = answerDisplayText(index: index, text: option.text, statusMark: "\u{2713}")
            } else if isWrongSelection {
                reviewText = answerDisplayText(index: index, text: option.text, statusMark: "\u{2717}")
            } else {
                reviewText = answerDisplayText(index: index, text: option.text)
            }
            WholeText.question(
                textView,
                reviewText,
                answerTextSizeFor(length: visibleLength(text: option.text), answerCount: question.answers.count)
            )
            if isCorrect {
                textView.background = horseAnswerReviewBackground(
                    strokeColor: AColor.rgb(34, 139, 82),
                    fillColor: AColor.rgb(107, 220, 145)
                )
            } else if isWrongSelection {
                textView.background = horseAnswerReviewBackground(
                    strokeColor: AColor.rgb(190, 55, 55),
                    fillColor: AColor.rgb(255, 145, 159)
                )
            } else {
                textView.background = answerOutlineBackground(
                    accentColor: answerAccentColor(index: index),
                    selected: false
                )
            }

            if let outlined = textView as? OutlinedTextView {
                outlined.setOutlineColor(color: AColor.rgb(18, 35, 48))
                outlined.setOutlineWidthDp(dp: isCorrect || isWrongSelection ? 0.8 : 0.5)
            }
        }
    }

    func showHorseAnswerReview(
        question: TripleShotQuestion,
        actor: HorseGameEngine.Player,
        answerCorrect: Bool
    ) {
        guard let correctIndex = question.answers.firstIndex(where: { $0.qualityPercent >= 100 }) else { return }

        // MINIK's question normally has no answer buttons while it is thinking. Build
        // them now, after the shot, so the player can read the question and right answer.
        if answerViews.count != question.answers.count {
            answerStrip.removeAllViews()
            answerViews.removeAll()
            addHorseAnswerViews(q: question)
        }

        for (index, textView) in answerViews.enumerated() {
            let option = question.answers[index]
            let isCorrect = index == correctIndex
            let isHumanWrongSelection =
                actor == HorseGameEngine.Player.HUMAN &&
                !answerCorrect &&
                index == selectedAnswerIndex

            textView.isClickable = false
            textView.isFocusable = false
            textView.setAlpha(isCorrect || isHumanWrongSelection ? 1 : 0.82)

            let reviewText: String
            if isCorrect {
                reviewText = answerDisplayText(index: index, text: option.text, statusMark: "\u{2713}")
            } else if isHumanWrongSelection {
                reviewText = answerDisplayText(index: index, text: option.text, statusMark: "\u{2717}")
            } else {
                reviewText = answerDisplayText(index: index, text: option.text)
            }
            WholeText.question(
                textView,
                reviewText,
                answerTextSizeFor(length: visibleLength(text: option.text), answerCount: question.answers.count)
            )

            if isCorrect {
                textView.background = horseAnswerReviewBackground(
                    strokeColor: AColor.rgb(34, 139, 82),
                    fillColor: AColor.rgb(107, 220, 145)
                )
            } else if isHumanWrongSelection {
                textView.background = horseAnswerReviewBackground(
                    strokeColor: AColor.rgb(190, 55, 55),
                    fillColor: AColor.rgb(255, 145, 159)
                )
            } else {
                textView.background = answerOutlineBackground(
                    accentColor: answerAccentColor(index: index),
                    selected: false
                )
            }

            if let outlined = textView as? OutlinedTextView {
                outlined.setOutlineColor(color: AColor.rgb(18, 35, 48))
                outlined.setOutlineWidthDp(
                    dp: isCorrect || isHumanWrongSelection ? 0.8 : 0.5
                )
            }
        }
    }

    func nextHorseQuestion(category: QuestionCategory) -> TripleShotQuestion {
        horseQuestionCounter += 1
        // Kotlin Long arithmetic: `config.seed xor (counter.toLong() * 0x9E3779B9L) xor ordinal.toLong()`.
        let seed =
            config.seed ^
            (horseQuestionCounter.toLong() &* 0x9E3779B9) ^
            category.ordinal.toLong()

        // The chosen subject's selected topics (a challenge from an older client may name another subject).
        let subjectTopics = config.selectedTopics.filter { $0.category == category }
        let pool = TripleShotQuestionRepository.shuffledTopics(
            seed: seed,
            topics: subjectTopics.isEmpty ? QuestionTopicCatalog.topicsOf(category) : subjectTopics
        )

        let chosen =
            pool.firstOrNull { !horseRecentQuestionIds.contains($0.id) }
                ?? pool.first()

        // MutableList.remove(element): the first occurrence.
        if let existing = horseRecentQuestionIds.firstIndex(of: chosen.id) {
            horseRecentQuestionIds.remove(at: existing)
        }
        horseRecentQuestionIds.append(chosen.id)
        while horseRecentQuestionIds.count > TripleShotGameFragment.HORSE_RECENT_QUESTION_MEMORY {
            horseRecentQuestionIds.remove(at: 0)
        }

        return chosen
    }

    func performHorseHumanShot(
        skill: ShotSkill,
        pullBackAtRelease: Float
    ) {
        guard let q = horseQuestion else { return }
        guard let chosen = q.answers.getOrNull(selectedAnswerIndex) else { return }

        shotInProgress = true
        hideQuestionUiForShot()
        feedbackText.visibility = AView.GONE
        restoreUiLayering()

        courtView.animateHorseShot(
            skill: skill,
            pullBackAtRelease: pullBackAtRelease.coerceAtLeast(TripleShotGameFragment.MIN_SHOT_PULLBACK),
            hot: false
        ) { [weak self] shotResult in
            guard let self else { return }
            if !self.isAdded || self.ended { return }

            let answerCorrect = chosen.qualityPercent >= 100
            self.resolveHorseAttempt(
                actor: HorseGameEngine.Player.HUMAN,
                answerCorrect: answerCorrect,
                made: shotResult.outcome.made,
                correctAnswerText:
                    q.answers.first(where: { $0.qualityPercent >= 100 })?.text ?? ""
            )
        }
    }

    func runBotHorseAttempt(category: QuestionCategory) {
        guard let bot = botOpponent else { return }
        let q = nextHorseQuestion(category: category)
        horseQuestion = q

        categoryText.text = q.category.labelFor(
            languageCode: (AConfigurationCompat.getLocales(resources.configuration)[0] ?? ALocale.getDefault())
                .language
        )
        WholeText.question(questionText, readableQuestion(prompt: q.prompt), questionTextSizeFor(length: visibleLength(text: q.prompt)))
        if let questionScroll: AScrollView = view?.findViewById(R.id.questionScroll) { QuestionScroll.newQuestion(questionScroll) }
        questionText.background = questionReadableBackground()
        answerStrip.removeAllViews()
        answerViews.removeAll()
        showQuestionUi()

        let turn = bot.prepareTurn(question: q, shotZone: courtView.currentBotShotZone())
        let answerCorrect = turn.answerQualityPercent >= 100

        handler.postDelayed({ [weak self] in
            guard let self else { return }
            if !self.isAdded || self.ended { return }

            self.shotInProgress = true
            self.hideQuestionUiForShot()
            self.restoreUiLayering()

            self.courtView.animateBotShot(
                skill: turn.skill,
                pullBackAtRelease: turn.pullBack,
                hot: false
            ) { [weak self] shotResult in
                guard let self else { return }
                if !self.isAdded || self.ended { return }

                // HORSE deliberately does not call bot.recordShot(): the 60-second score engine
                // is a separate mode. Here the real physics result goes only into HorseGameEngine.
                self.resolveHorseAttempt(
                    actor: HorseGameEngine.Player.BOT,
                    answerCorrect: answerCorrect,
                    made: shotResult.outcome.made,
                    correctAnswerText:
                        q.answers.first(where: { $0.qualityPercent >= 100 })?.text ?? ""
                )
            }
        }, TripleShotGameFragment.HORSE_BOT_THINK_DELAY_MS)
    }

    func resolveHorseAttempt(
        actor: HorseGameEngine.Player,
        answerCorrect: Bool,
        made: Bool,
        correctAnswerText: String
    ) {
        guard let engine = horseEngine else { return }
        let resolution = engine.resolveAttempt(
            player: actor,
            answerCorrect: answerCorrect,
            made: made
        )

        if made { courtView.celebrateHorseBasket(human: actor == HorseGameEngine.Player.HUMAN, dance: answerCorrect) }
        // The answer review opens over the basket: it waits until the net has finished moving (owner, 2026-12-03).
        afterNetSettles(made: made) { [weak self] in
            guard let self else { return }
            restoreUiLayering()
            shotInProgress = false
            feedbackShowing = true
            courtView.setShotGuidesVisible(visible: false)
            showQuestionUi()
            if let question = horseQuestion {
                showHorseAnswerReview(
                    question: question,
                    actor: actor,
                    answerCorrect: answerCorrect
                )
            }

            horseTurnMessage = horseResolutionShortText(resolution: resolution)
            updateHud()

            feedbackText.visibility = AView.VISIBLE
            feedbackText.maxLines = Int(Int32.max)
            feedbackText.layoutDirection = ["he", "iw"].contains(resources.configuration.locales[0].language) ? AView.LAYOUT_DIRECTION_RTL : AView.LAYOUT_DIRECTION_LTR
            feedbackText.textDirection = ["he", "iw"].contains(resources.configuration.locales[0].language) ? AView.TEXT_DIRECTION_RTL : AView.TEXT_DIRECTION_LTR
            feedbackText.gravity = AGravity.START | AGravity.CENTER_VERTICAL
            feedbackText.textDirection = ["he", "iw"].contains(resources.configuration.locales[0].language) ? AView.TEXT_DIRECTION_RTL : AView.TEXT_DIRECTION_LTR
            feedbackText.setText(
                horseReadableAttemptFeedback(
                    actor: actor,
                    answerCorrect: answerCorrect,
                    made: made,
                    correctAnswerText: correctAnswerText,
                    resolution: resolution
                ))

            if resolution.state.isGameOver {
                waitForTapToContinue { [weak self] in
                    self?.endHorseGame(winner: resolution.state.winner)
                }
                return
            }

            waitForTapToContinue { [weak self] in
                self?.advanceHorseTurn()
            }
        }
    }

    /** Arithmetic, code and Latin runs read left to right inside a Hebrew sentence (the repository already did it;
     * repeating is harmless). */
    func readableQuestion(prompt: String) -> String {
        return QuestionBidi.forDisplay(prompt, ["he", "iw"].contains(resources.configuration.locales[0].language))
    }

    func horseReadableAttemptFeedback(
        actor: HorseGameEngine.Player, answerCorrect: Bool, made: Bool,
        correctAnswerText: String, resolution: HorseGameEngine.Resolution
    ) -> ACharSequence {
        let he = ["he", "iw"].contains(resources.configuration.locales[0].language)
        func tr(_ en: String, _ h: String) -> String { he ? h : en }
        let answer = answerCorrect ? tr("\u{2713} Correct answer", "\u{2713} תשובה נכונה") : tr("\u{2717} Wrong answer", "\u{2717} תשובה שגויה")
        let shot = made ? tr("\u{2713} Basket!", "\u{2713} סל!") : tr("\u{2717} Missed shot", "\u{2717} החטאה")
        let rows: [(String, Bool)] = [(answer, true), (tr("Correct answer: ", "התשובה הנכונה: ") + correctAnswerText, false),
            (shot, true), (horseResolutionLongText(actor: actor, resolution: resolution), false), (tapToContinueHint(), true)]
        // SpannableStringBuilder: the text first, then one AlignmentSpan.Standard per row (UTF-16 ranges).
        var text = ""
        var ranges: [(Int, Int, Bool)] = []
        for (i, (row, center)) in rows.enumerated() {
            let start = text.length; text += row
            ranges.append((start, text.length, center))
            if i < rows.count - 1 { text += "\n" }
        }
        let result = ASpannableString(text)
        for (start, end, center) in ranges {
            result.setSpan(AAlignmentSpan.Standard(center ? ALayout.Alignment.ALIGN_CENTER : ALayout.Alignment.ALIGN_NORMAL),
                           start, end, ASpanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
        return result
    }

    /// Never called (as on Android; spec 14 section 1.2).
    func horseAttemptLabel(answerCorrect: Bool, made: Bool) -> String {
        if answerCorrect && made { return getString(R.string.minik_swish_horse_correct_make) }
        if answerCorrect { return getString(R.string.minik_swish_horse_correct_miss) }
        if made { return getString(R.string.minik_swish_horse_wrong_make) }
        return getString(R.string.minik_swish_horse_wrong_miss)
    }

    func horseResolutionLongText(
        actor: HorseGameEngine.Player,
        resolution: HorseGameEngine.Resolution
    ) -> String {
        let human = actor == HorseGameEngine.Player.HUMAN
        let botName = currentBotDisplayName()

        switch resolution.type {
        case .CHALLENGE_ESTABLISHED:
            if human {
                return getString(
                    R.string.minik_swish_horse_challenge_established_you,
                    botName
                )
            } else {
                return getString(currentBotGenderedString(maleRes: R.string.minik_swish_horse_challenge_established_bot_male, femaleRes: R.string.minik_swish_horse_challenge_established_bot_female, neutralRes: R.string.minik_swish_horse_challenge_established_bot_neutral), botName)
            }

        case .SETTER_FAILED:
            if human {
                return getString(
                    R.string.minik_swish_horse_setter_failed_you,
                    botName
                )
            } else {
                return getString(currentBotGenderedString(maleRes: R.string.minik_swish_horse_setter_failed_bot_male, femaleRes: R.string.minik_swish_horse_setter_failed_bot_female, neutralRes: R.string.minik_swish_horse_setter_failed_bot_neutral), botName)
            }

        case .CONTINUE_NO_PENALTY:
            if human {
                return getString(R.string.minik_swish_horse_continue_clean_you)
            } else {
                return getString(currentBotGenderedString(maleRes: R.string.minik_swish_horse_continue_clean_bot_male, femaleRes: R.string.minik_swish_horse_continue_clean_bot_female, neutralRes: R.string.minik_swish_horse_continue_clean_bot_neutral), botName)
            }

        case .CONTINUE_WITH_PENALTY:
            if human {
                return getString(R.string.minik_swish_horse_continue_penalty_you)
            } else {
                return getString(currentBotGenderedString(maleRes: R.string.minik_swish_horse_continue_penalty_bot_male, femaleRes: R.string.minik_swish_horse_continue_penalty_bot_female, neutralRes: R.string.minik_swish_horse_continue_penalty_bot_neutral), botName)
            }

        case .CHALLENGE_ENDED_NO_PENALTY:
            if human {
                return getString(R.string.minik_swish_horse_end_clean_you)
            } else {
                return getString(currentBotGenderedString(maleRes: R.string.minik_swish_horse_end_clean_bot_male, femaleRes: R.string.minik_swish_horse_end_clean_bot_female, neutralRes: R.string.minik_swish_horse_end_clean_bot_neutral), botName)
            }

        case .CHALLENGE_ENDED_WITH_PENALTY:
            if human {
                return getString(R.string.minik_swish_horse_end_penalty_you)
            } else {
                return getString(currentBotGenderedString(maleRes: R.string.minik_swish_horse_end_penalty_bot_male, femaleRes: R.string.minik_swish_horse_end_penalty_bot_female, neutralRes: R.string.minik_swish_horse_end_penalty_bot_neutral), botName)
            }

        case .GAME_OVER:
            if resolution.state.winner == HorseGameEngine.Player.HUMAN {
                return getString(R.string.minik_swish_horse_you_win, currentBotDisplayName())
            } else {
                return getString(currentBotGenderedString(maleRes: R.string.minik_swish_horse_bot_wins_male, femaleRes: R.string.minik_swish_horse_bot_wins_female, neutralRes: R.string.minik_swish_horse_bot_wins_neutral), botName)
            }
        }
    }

    func horseResolutionShortText(
        resolution: HorseGameEngine.Resolution
    ) -> String {
        switch resolution.type {
        case .CHALLENGE_ESTABLISHED:
            return getString(R.string.minik_swish_horse_short_established)
        case .SETTER_FAILED:
            return getString(R.string.minik_swish_horse_short_setter_failed)
        case .CONTINUE_NO_PENALTY:
            return getString(R.string.minik_swish_horse_short_continue)
        case .CONTINUE_WITH_PENALTY:
            return getString(R.string.minik_swish_horse_short_continue_penalty)
        case .CHALLENGE_ENDED_NO_PENALTY:
            return getString(R.string.minik_swish_horse_short_end)
        case .CHALLENGE_ENDED_WITH_PENALTY:
            return getString(R.string.minik_swish_horse_short_end_penalty)
        case .GAME_OVER:
            return getString(R.string.minik_swish_horse_short_game_over)
        }
    }

    func endHorseGame(winner: HorseGameEngine.Player?) {
        if ended { return }

        ended = true
        botOpponent?.stop()
        sensor.cancelShot()
        handler.removeCallbacksAndMessages(nil)
        courtView.setHorseFreeMoveEnabled(enabled: false)
        courtView.setHorseSpotPickerVisible(visible: false)
        courtView.setShotGuidesVisible(visible: false)

        let state = horseEngine?.snapshot()
        let humanPenalties = state?.humanPenalties ?? 0
        let botPenalties = state?.botPenalties ?? 0
        let humanWon = winner == HorseGameEngine.Player.HUMAN
        BasketballSoundscape.result(activity: requireActivity(), won: humanWon, challenge: true)
        retireBottomBar()

        resultScoreText.text = humanWon ? "\u{1F3C6}" : "\u{1F916}"
        resultStatsText.text =
            getString(
                R.string.minik_swish_character_horse_penalties,
                humanPenalties,
                currentBotDisplayName(),
                botPenalties
            )
        if humanWon {
            resultRankText.text = getString(R.string.minik_swish_horse_you_win, currentBotDisplayName())
        } else {
            resultRankText.text = getString(currentBotGenderedString(maleRes: R.string.minik_swish_horse_bot_wins_male, femaleRes: R.string.minik_swish_horse_bot_wins_female, neutralRes: R.string.minik_swish_horse_bot_wins_neutral), currentBotDisplayName())
        }

        // Kotlin `view?.findViewById<MaterialButton>(R.id.resultLeaderboardButton)?.visibility = View.GONE`.
        let leaderboardButton: AView? = view?.findViewById(R.id.resultLeaderboardButton)
        leaderboardButton?.visibility = AView.GONE

        /*
         * Let the court own a short visible finish before the result card covers it:
         * winner jumps, loser sits, and a human victory gets moving colored spotlights.
         * This path is HORSE-only and never changes solo/practice/challenge rendering.
         */
        feedbackText.visibility = AView.GONE
        questionCard.visibility = AView.GONE
        answerStrip.visibility = AView.GONE
        resultOverlay.visibility = AView.GONE

        if winner != nil {
            courtView.startHorseMatchCelebration(humanWon: humanWon)
            restoreUiLayering()
            topHud.bringToFront()
        }

        handler.postDelayed({ [weak self] in
            guard let self else { return }
            if !self.isAdded { return }
            self.restoreUiLayering()
            self.resultOverlay.visibility = AView.VISIBLE
            self.resultOverlay.bringToFront()
        }, TripleShotGameFragment.HORSE_END_CELEBRATION_MS)
    }

    /// Not reproducible by design (includes `System.nanoTime()`).
    func horseVisualSeed(salt: Int) -> Int64 {
        return config.seed ^
            (horseQuestionCounter.toLong() &* 1009) ^
            (salt.toLong() &* 7919) ^
            ASystem.nanoTime()
    }

    func runBotResponse(question: TripleShotQuestion) {
        guard let bot = botOpponent else {
            feedbackShowing = false
            shotInProgress = false
            if shouldEndNow() {
                endGame()
            } else {
                questionIndex += 1
                showQuestion()
            }
            return
        }

        feedbackText.visibility = AView.GONE
        hideQuestionUiForShot()
        restoreUiLayering()

        /*
         * The bot really answers the same question. Its chosen answer maps to the exact same
         * answer station table as the human, so it no longer teleports to an unrelated easy
         * corner. Same answer = same shot location; different answer = that answer's location.
         */
        let answerPlan = bot.chooseAnswer(question: question)
        let botZone =
            courtView.shotZoneForAnswer(
                index: answerPlan.selectedAnswerIndex,
                answerCount: question.answers.count
            )
        let turn = bot.prepareTurn(question: question, shotZone: botZone, answerPlan: answerPlan)
        let hotDuringFlight = bot.snapshot().shootingStreak >= 3
        // `question.id.hashCode().toLong()`: the Int32 hash, sign-extended.
        let movementSeed =
            config.seed ^
            question.id.javaHashCode.toLong() ^
            (botTurnCounter.toLong() &* 977)

        // Kotlin local `fun launchVisibleBotShot()`; a closure so that `self` can be captured weakly.
        let launchVisibleBotShot: () -> Void = { [weak self] in
            guard let self else { return }
            self.courtView.animateBotShot(
                skill: turn.skill,
                pullBackAtRelease: turn.pullBack,
                hot: hotDuringFlight
            ) { [weak self] shotResult in
                guard let self else { return }
                if !self.isAdded || self.ended {
                    return
                }

                // The answer review opens over the basket: it waits until the net has finished moving.
                self.afterNetSettles(made: shotResult.outcome.made) { [weak self] in
                    guard let self else { return }
                    let botScoreBefore = bot.snapshot().score
                    bot.recordShot(
                        turn: turn,
                        made: shotResult.outcome.made
                    )

                    let botState = bot.snapshot()
                    self.courtView.setBotHotHand(active: botState.shootingStreak >= 3)
                    self.restoreUiLayering()

                    self.botTurnCounter += 1
                    self.shotInProgress = false
                    self.feedbackShowing = true
                    self.showQuestionUi()
                    self.showAnswerReview(
                        question: question,
                        selectedIndex: turn.selectedAnswerIndex
                    )

                    let botName = self.currentBotDisplayName()
                    let correctAnswer =
                        question.answers
                            .kMaxBy { $0.qualityPercent }?
                            .text ?? ""
                    let answerLine: String
                    if turn.answerQualityPercent == 100 {
                        answerLine = self.getString(
                            R.string.minik_swish_feedback_named_bot_answer_correct,
                            botName
                        )
                    } else if turn.answerQualityPercent > 0 {
                        answerLine = self.getString(
                            R.string.minik_swish_feedback_named_bot_answer_partial,
                            botName,
                            turn.answerQualityPercent
                        )
                    } else {
                        answerLine = self.getString(
                            R.string.minik_swish_feedback_named_bot_answer_wrong,
                            botName,
                            correctAnswer
                        )
                    }
                    // What this turn earned and why (BotTurnMessage, owner 2026-12-05): "answered incorrectly" and
                    // then "scored" read as a contradiction, though a basket after a wrong answer counts for the
                    // person too, for the basket only.
                    let turnPoints = botState.score - botScoreBefore
                    let pointsText: String
                    if CountText.form(turnPoints) == CountText.Form.ONE {
                        pointsText = self.getString(R.string.minik_swish_feedback_bot_points_one)
                    } else {
                        pointsText = self.getString(R.string.minik_swish_feedback_bot_points, turnPoints)
                    }
                    let shotLine: String
                    switch BotTurnMessage.shotLine(turn.answerQualityPercent, shotResult.outcome.made) {
                    case BotTurnMessage.ShotLine.MADE:
                        shotLine = self.getString(R.string.minik_swish_feedback_named_bot_scored, botName, pointsText)
                    case BotTurnMessage.ShotLine.MADE_AFTER_WRONG_ANSWER:
                        shotLine = self.getString(R.string.minik_swish_feedback_named_bot_scored_wrong_answer, botName, pointsText)
                    case BotTurnMessage.ShotLine.MISSED_ANSWER_POINTS:
                        shotLine = self.getString(R.string.minik_swish_feedback_named_bot_missed_answer_points, botName, pointsText)
                    case BotTurnMessage.ShotLine.MISSED_NO_POINTS:
                        shotLine = self.getString(R.string.minik_swish_feedback_named_bot_missed_no_points, botName)
                    }
                    let highlightLine = self.getString(R.string.minik_swish_feedback_correct_highlighted)

                    self.feedbackText.visibility = AView.VISIBLE
                    self.feedbackText.maxLines = Int(Int32.max) // the whole correct answer and explanation
                    self.feedbackText.text =
                        "\(answerLine)\n\(shotLine)\n\(highlightLine)\n\n\(self.tapToContinueHint())"
                    // QA: which turn the computer player's message describes, and what the turn really scored.
                    #if DEBUG
                    ALog.i(
                        "TRIPLE_MSG",
                        "botTurn quality=\(turn.answerQualityPercent) made=\(shotResult.outcome.made) kind=\(shotResult.kind) " +
                            "points=\(turnPoints) total=\(botState.score) text=\(answerLine) | \(shotLine)"
                    )
                    #endif

                    self.waitForTapToContinue { [weak self] in
                        guard let self else { return }
                        if self.shouldEndNow() {
                            self.endGame()
                        } else {
                            self.questionIndex += 1
                            self.showQuestion()
                        }
                    }
                }
            }
        }

        // Vacate the bot's answer spot first, then let the bot walk/dribble into its choice.
        courtView.moveHumanToChallengeWaitingSpot(
            avoidAnswerIndex: turn.selectedAnswerIndex,
            answerCount: question.answers.count,
            seed: movementSeed,
            animate: true
        ) { [weak self] in
            guard let self else { return }
            if !self.isAdded || self.ended { return }

            self.courtView.moveBotToAnswerStation(
                index: turn.selectedAnswerIndex,
                answerCount: question.answers.count,
                animate: true
            ) { [weak self] in
                guard let self else { return }
                if !self.isAdded || self.ended { return }
                launchVisibleBotShot()
            }
        }
    }

    /**
     * The part of the court the answer spots must show in, so every letter can be read and tapped (owner 2026-12-04:
     * "Answer spots must always be fully on screen and readable"): below the score bar and the question card, above
     * the exit button and the live players' strip, with room for the letter. The court view's camera frames the
     * spots inside it while an answer can be chosen.
     */
    func updateAnswerSpotBand() {
        if !isAdded || courtView == nil || courtView.height <= 0 { return }
        let offset = Float(courtView.top) + courtView.translationY
        var top = Float(Swift.max(topHud.bottom, isQuestionUiShown() ? questionCard.bottom : 0))
        var bottom = Float(courtView.bottom)
        // The step-by-step guide's panel at the bottom: the players, the answer spots and the ball stay above it.
        var framePlayers = false
        if tutorialCard != nil && tutorialCard.visibility == AView.VISIBLE && tutorialCard.height > 0 &&
            tutorialDockEdge == TutorialPanelPlacement.Edge.BOTTOM {
            bottom = kmin(bottom, Float(tutorialCard.top))
            framePlayers = true
        }
        // Above How to shoot and Exit game.
        if gameBottomBar != nil && gameBottomBar.visibility == AView.VISIBLE && gameBottomBar.height > 0 {
            bottom = kmin(bottom, Float(gameBottomBar.top))
        }
        if opponentsScroll != nil && opponentsScroll.visibility == AView.VISIBLE && opponentsScroll.height > 0 {
            bottom = kmin(bottom, Float(opponentsScroll.top))
        }
        top += Float(dp(v: TripleShotGameFragment.ANSWER_SPOT_LETTER_ROOM_DP))
        bottom -= Float(dp(v: TripleShotGameFragment.ANSWER_SPOT_BOTTOM_GAP_DP))
        courtView.setAnswerSpotBand(top - offset, bottom - offset, framePlayers)
    }

    // Kotlin L2680-2685 (at 111205e): `controlsWindowAtStart`, `tutorialAfterControls`, `controlsWindowShowing` and
    // `clockHeldForControls` are stored properties, declared in part 1.

    /**
     * "How to shoot" (game/ShootingControls, owner 2026-12-04): how to aim, build the arc and shoot by touch, what phone
     * motion adds, HORSE's spot and shot style, and the way to change the controls. A local game's clock waits while
     * it is open; a live room's clock is shared and cannot.
     */
    func showControlsHelp() {
        if !isAdded || ended || controlsWindowShowing { return }
        let context = requireContext()
        controlsWindowShowing = true
        if !config.isMultiplayer && !isAnyHorseMode() && config.limitMode != GameLimitMode.BALLS_ONLY && !clockHeldForControls {
            handler.removeCallbacks(clockRunnable)
            clockHeldForControls = true
        }
        let horseStyle: ShootingControlsWindow.HorseStyle?
        if isAnyHorseMode() {
            horseStyle = ShootingControlsWindow.HorseStyle(jump: ShootingControlsWindow.horseJump(context: context)) { [weak self] jump in
                context.getSharedPreferences("basketball_controls", 0).edit().putBoolean(HorseShotChoice.PREF_JUMP, jump).apply()
                if let self = self, self.courtView != nil { self.courtView.setHorseJumpShot(enabled: jump) }
            }
        } else {
            horseStyle = nil
        }
        ShootingControlsWindow.showHelp(
            context: context,
            horse: isAnyHorseMode(),
            horseStyle: horseStyle,
            // The step-by-step guide the old "?" opened stays one tap away, in every shooting game.
            stepByStep: { [weak self] in
                guard let self = self else { return }
                self.tutorialAfterControls = false
                self.startTutorial(replay: true)
            },
            onMethodChanged: { [weak self] method in
                guard let self = self else { return }
                if self.sensor != nil { self.sensor.setMotionEnabled(ShootingControls.usesMotion(method)) }
                if self.tutorialActive { self.updateTutorialUi() } // its pages speak of the phone only when phone motion is on
            },
            onClosed: { [weak self] in
                guard let self = self else { return }
                self.controlsWindowShowing = false
                if self.clockHeldForControls {
                    self.clockHeldForControls = false
                    if self.isAdded && !self.ended { self.handler.postDelayed(self.clockRunnable, 1000) }
                }
                if self.tutorialAfterControls && self.isAdded && !self.ended {
                    self.tutorialAfterControls = false
                    self.startTutorial(replay: false)
                }
            }
        )
    }

    // Kotlin `private var persistentExit: Button?` ("Exit game, in the bottom row beside How to shoot") is a stored
    // property, declared in part 1.

    /** Shooting Challenge and HORSE show Exit game all the time, not only while a result waits for a tap. */
    func addChallengeExitLink() {
        if exitAlwaysShown { return }
        exitAlwaysShown = true
        updateBottomBar()
    }

    /**
     * The bottom row (owner 2026-12-09, item 1.2): How to shoot in every shooting game, Exit game beside it where the
     * game always shows it and, in the other games, while a result waits for a tap (it used to be on the tap overlay).
     * Gone once the game is over.
     */
    func updateBottomBar() {
        if gameBottomBar == nil { return }
        let exitShown = exitAlwaysShown || feedbackTapOverlay?.visibility == AView.VISIBLE
        persistentExit?.visibility = exitShown ? AView.VISIBLE : AView.GONE
        gameBottomBar.visibility = bottomBarRetired || ended ? AView.GONE : AView.VISIBLE
    }

    /** The game is over: How to shoot and Exit game go for good (the result window has its own buttons). */
    func retireBottomBar() {
        bottomBarRetired = true
        updateBottomBar()
    }

    /**
     * How to shoot and Exit game look alike (owner 2026-12-09: "keep both buttons the same height and style"): the
     * raised button face in a strong colour, white letters of the same size, the same padding. Exit game keeps its
     * pink, How to shoot is the app's blue with its "?".
     */
    func styleBottomButton(button: TripleShotButton, color: Int) {
        button.isAllCaps = false
        button.textSize = 17
        button.maxLines = 1
        button.gravity = AGravity.CENTER
        button.minWidth = 0
        button.minimumWidth = 0
        button.minHeight = dp(v: 48)
        button.insetTop = 0
        button.insetBottom = 0
        button.setPaddingRelative(dp(v: 24), dp(v: 10), dp(v: 24), dp(v: 10))
        button.setTextColor(AColor.WHITE)
        FamilySkyUi.button(button: button, colors: AColorStateList.valueOf(color))
        button.iconTint = nil
        gameBottomBar.setNormal(button: button, textPx: button.textSize, padding: dp(v: 24))
    }

    /**
     * The person's result (owner 2026-12-09, item 2.1; [AnswerFeedbackText]): the heading centred, the correct answer
     * and the explanation from the reading edge, then the shot with its points in plain words and "Tap anywhere to
     * continue", centred. One builder for practice, the Shooting Challenge against the computer and live rooms; HORSE
     * shows its own lines.
     */
    func buildFeedback(
        q: TripleShotQuestion,
        quality: Int,
        shotResult: TripleShotCourtView.ShotResult,
        delta: ScoreDelta
    ) -> ACharSequence {
        let correctAnswer =
            q.answers
                .kMaxBy { $0.qualityPercent }?
                .text ?? ""

        let heading: String
        switch AnswerFeedbackText.heading(quality) {
        case .CORRECT: heading = getString(R.string.minik_swish_feedback_heading_correct)
        case .PARTIAL: heading = getString(R.string.minik_swish_feedback_answer_partial, quality)
        case .INCORRECT: heading = getString(R.string.minik_swish_feedback_heading_wrong)
        }
        let correctLine: String? =
            AnswerFeedbackText.showsCorrectAnswer(quality)
                ? getString(R.string.minik_swish_feedback_correct_answer, PlayerNameText.isolate(correctAnswer))
                : nil

        let shotPart: String
        switch shotResult.kind {
        case .SWISH:
            shotPart = getString(R.string.minik_swish_feedback_shot_swish)

        case .RIM_IN:
            shotPart = getString(R.string.minik_swish_feedback_shot_rim_in)

        case .BANK_IN:
            shotPart = getString(R.string.minik_swish_feedback_shot_bank_in)

        case .RIM_OUT:
            shotPart = getString(R.string.minik_swish_feedback_shot_rim_out)

        case .BACKBOARD_OUT:
            shotPart = getString(R.string.minik_swish_feedback_shot_backboard_out)

        case .AIRBALL:
            shotPart = getString(R.string.minik_swish_feedback_shot_airball)

        case .INVALID_BELOW:
            shotPart = getString(R.string.minik_swish_feedback_shot_invalid_below)
        }

        func count(_ points: Int) -> String {
            return CountText.form(points) == CountText.Form.ONE
                ? getString(R.string.minik_swish_feedback_bot_points_one)
                : getString(R.string.minik_swish_feedback_bot_points, points)
        }
        let pointsPart: String
        switch AnswerFeedbackText.points(delta.knowledgePoints, delta.basketPoints) {
        case .ANSWER_AND_BASKET:
            pointsPart = getString(
                R.string.minik_swish_feedback_points_answer_and_basket, count(delta.totalPoints), delta.knowledgePoints, delta.basketPoints
            )
        case .BASKET_ONLY_WRONG_ANSWER:
            pointsPart = getString(R.string.minik_swish_feedback_points_basket_only, count(delta.basketPoints))
        case .ANSWER_ONLY:
            pointsPart = getString(R.string.minik_swish_feedback_points_answer_only, count(delta.knowledgePoints))
        case .NONE:
            pointsPart = getString(R.string.minik_swish_feedback_points_none)
        }

        let paragraphs = AnswerFeedbackText.paragraphs(
            heading: heading,
            correctLine: correctLine,
            explanation: q.explanation,
            shotLine: AnswerFeedbackText.shotLine(shotPart, pointsPart),
            tapHint: tapToContinueHint()
        )
        return feedbackParagraphs(paragraphs: paragraphs)
    }

    /**
     * [paragraphs] as one text: each paragraph centred or from the reading edge (left in English, right in Hebrew: the
     * feedback's text direction follows the app's language), and half a line of space where one asks for it.
     */
    func feedbackParagraphs(paragraphs: [AnswerFeedbackText.Paragraph]) -> ACharSequence {
        // SpannableStringBuilder: the text first, then the spans on the same UTF-16 ranges (ASpannableString).
        var text = ""
        // Paragraph spans must end at a paragraph's end, so they are set once the whole text is there.
        var ranges: [(start: Int, end: Int, span: AnyObject)] = []
        for (index, paragraph) in paragraphs.enumerated() {
            if index > 0 { text += "\n" }
            if paragraph.gapBefore && index > 0 {
                let gap = text.length
                text += "\n"
                ranges.append((gap, text.length, ARelativeSizeSpan(0.5) as AnyObject))
            }
            let start = text.length
            text += paragraph.text
            let alignment = paragraph.centred ? ALayout.Alignment.ALIGN_CENTER : ALayout.Alignment.ALIGN_NORMAL
            // The paragraph's end: past its line break, or the end of the text.
            let end = index < paragraphs.count - 1 ? text.length + 1 : -1
            ranges.append((start, end, AAlignmentSpan.Standard(alignment) as AnyObject))
        }
        let result = ASpannableString(text)
        for (start, end, span) in ranges {
            let flags = span is AAlignmentSpan.Standard ? ASpanned.SPAN_PARAGRAPH : ASpanned.SPAN_EXCLUSIVE_EXCLUSIVE
            result.setSpan(span, start, end < 0 ? result.length : end, flags)
        }
        return result
    }

    func publishLiveShotGesture(
        skill: ShotSkill,
        pullBackAtRelease: Float,
        hotDuringFlight: Bool
    ) {
        guard let room = config.roomId else { return }
        guard let uid = firebase.currentUid() else { return }
        let sourceSpot = courtView.currentPlayerSourcePosition()

        firebase.publishLiveShot(
            roomCodeRaw: room,
            event: LiveShotEvent(
                playerUid: uid,
                playerName: config.playerName,
                shotSpotX: sourceSpot.x,
                shotSpotY: sourceSpot.y,
                aimError: skill.aimError,
                powerError: skill.powerError,
                arcError: skill.arcError,
                rawPeakGyro: skill.rawPeakGyro,
                rawReleasePitchDeg: skill.rawReleasePitchDeg,
                pullBack: pullBackAtRelease.coerceAtLeast(TripleShotGameFragment.MIN_SHOT_PULLBACK),
                hotHand: hotDuringFlight,
                releasedAt: ASystem.currentTimeMillis()
            )
        )
    }

    func publishLiveState(
        quality: Int,
        made: Bool
    ) {
        guard let room =
            config.roomId else { return }

        let uid =
            firebase.currentUid() ?? ""

        // The Hebrew wire phrase in every locale; each receiving screen shows it in its own language (LiveTurnEvent).
        let turnEvent: LiveTurnEvent
        if quality == 100 && made {
            turnEvent = .CORRECT_MADE
        } else if quality == 100 {
            turnEvent = .CORRECT_MISSED
        } else if made {
            turnEvent = .WRONG_MADE
        } else {
            turnEvent = .WRONG_MISSED
        }
        let event = turnEvent.wire

        firebase.updateLiveState(
            roomCodeRaw: room,
            state: LivePlayerState(
                uid: uid,
                name: config.playerName,
                score: scoring.totalScore,
                knowledgeStreak: scoring.knowledgeStreak,
                shootingStreak: scoring.shootingStreak,
                bestKnowledgeStreak: scoring.bestKnowledgeStreak,
                bestShootingStreak: scoring.bestShootingStreak,
                correctAnswers: scoring.correctAnswers,
                madeShots: scoring.madeShots,
                shots: scoring.shots,
                lastEvent: event
            )
        )
    }

    func configureCenteredQuestionLayout() {
        let params = questionCard.layoutParams
        if let params = params as? AConstraintLayout.LayoutParams {
            params.width = 0
            params.startToStart = AConstraintLayout.LayoutParams.PARENT_ID
            params.endToEnd = AConstraintLayout.LayoutParams.PARENT_ID
            // Kotlin `-1` = ConstraintLayout.LayoutParams.UNSET (AndroidKit anchors are view-id strings).
            params.leftToLeft = AConstraintLayout.LayoutParams.UNSET
            params.rightToRight = AConstraintLayout.LayoutParams.UNSET
            params.horizontalBias = 0.5
            params.matchConstraintPercentWidth = TripleShotGameFragment.QUESTION_CARD_WIDTH_PERCENT
            params.matchConstraintMaxWidth = dp(v: 560)
            params.marginStart = dp(v: 10)
            params.marginEnd = dp(v: 10)
            // Right under the score bar: the topic line's band is the whole space down to the question (centreTopicInk).
            params.topMargin = 0
            questionCard.layoutParams = params
        }
    }

    /**
     * The topic ("Programming") in the middle of the space between the score bar and the question's box, measured on
     * its letters (owner 2026-12-09, item 1.1; rule 1). Its line is already about there; this moves the painted
     * letters by the font's own offset, never the layout.
     */
    func centreTopicInk() {
        if categoryText == nil || questionCard == nil || categoryText.height == 0 { return }
        if categoryText.text.isEmpty { return }
        guard let scroll: AView = view?.findViewById(R.id.questionScroll) else { return }
        guard let middle = letterMiddle(categoryText) else { return }
        let bandTop = Float(topHud.bottom)
        let bandBottom = Float(questionCard.top + scroll.top)
        let dy = InkCentre.shift(bandTop, bandBottom, Float(questionCard.top + categoryText.top) + middle)
        if abs(categoryText.translationY - dy) > 0.5 { categoryText.translationY = dy }
    }

    /** Wider than tall: a landscape phone or a large screen held sideways. */
    func isWideGameLayout() -> Bool {
        let root = view
        if let root = root, root.width > 0 && root.height > 0 { return root.width > root.height }
        return resources.configuration.orientation == AConfiguration.ORIENTATION_LANDSCAPE
    }

    // The placement state (`tutorialPlacedWide`, `questionUiShown`, `tutorialDockEdge`, `tutorialAppliedPlacement`,
    // `tutorialFitCache`, `tutorialDockRefresh`) is stored by part 1; `TutorialFit` is declared above.

    func isQuestionUiShown() -> Bool {
        return questionUiShown && questionCard.visibility == AView.VISIBLE
    }

    func refreshTutorialPlacement() {
        if tutorialCard != nil && (tutorialCard.visibility == AView.VISIBLE || tutorialPlacedWide) {
            placeTutorialCard()
        }
    }

    /**
     * Where the tutorial panel stands, in either language.
     *
     * While a question is shown it never covers the question or its answers: under the question card on a tall
     * screen; on a wide one the question card moves to the start side and the panel stands beside it.
     *
     * While the player aims and shoots (the question card is faded out) it docks in the free space next to what the
     * court view draws: the player, the basket, the ball's path and the answer spots, normally at the bottom edge
     * (see [TutorialPanelPlacement]). The court's camera follows the player and the ball, so the space is checked
     * again a few times a second while docked.
     *
     * The panel is as tall as its page. When the space is shorter, its height cap shrinks it and only the body
     * text scrolls ([TutorialPanelCard]); the title and the buttons always show. Hiding the panel restores the
     * centred question card.
     */
    func placeTutorialCard() {
        if tutorialCard == nil || questionCard == nil { return }
        guard let root = view else { return }
        guard let panel = tutorialCard.layoutParams as? AConstraintLayout.LayoutParams else { return }
        guard let question = questionCard.layoutParams as? AConstraintLayout.LayoutParams else { return }
        handler.removeCallbacks(tutorialDockRefresh)
        let unset = AConstraintLayout.LayoutParams.UNSET
        let parent = AConstraintLayout.LayoutParams.PARENT_ID
        let shown = tutorialCard.visibility == AView.VISIBLE
        let wide = shown && isWideGameLayout()
        let questionUp = isQuestionUiShown()
        let beside = wide && questionUp
        tutorialPlacedWide = beside

        let questionPercent = beside
            ? TripleShotGameFragment.WIDE_QUESTION_CARD_WIDTH_PERCENT
            : TripleShotGameFragment.QUESTION_CARD_WIDTH_PERCENT
        let questionBias: Float = beside ? 0 : 0.5
        if question.matchConstraintPercentWidth != questionPercent || question.horizontalBias != questionBias {
            question.matchConstraintPercentWidth = questionPercent
            question.horizontalBias = questionBias
            questionCard.layoutParams = question
        }
        if !shown {
            tutorialDockEdge = nil
            return
        }
        // Called before the screen has a size: the layout's own constraints (under the question card) hold until
        // the root's layout listener places the panel again.
        if root.width <= 0 || root.height <= 0 { return }

        let contentLeft = root.paddingLeft
        let contentTop = root.paddingTop
        let contentRight = root.width - root.paddingRight
        let contentBottom = root.height - root.paddingBottom
        let bottomLimit = tutorialBottomLimit(contentBottom: contentBottom)
        let fullWidth = Swift.min(contentRight - contentLeft - 2 * dp(v: 14), dp(v: 620)).coerceAtLeast(1)

        var topToBottom = unset
        var topToTop = unset
        var bottomToBottom = unset
        var startToStart = unset
        var startToEnd = unset
        var endToEnd = unset
        var width = 0
        var topMargin = 0
        var bottomMargin = 0
        var marginStart = 0
        var marginEnd = 0
        let cap: Int
        if beside {
            tutorialDockEdge = nil
            topToBottom = R.id.topHud
            // Below the shot-style button, which shares this corner while aiming.
            topMargin = dp(v: 46)
            startToEnd = R.id.questionCard
            endToEnd = parent
            marginStart = dp(v: 10)
            marginEnd = dp(v: 10)
            bottomToBottom = parent
            bottomMargin = contentBottom - bottomLimit
            let estimatedWidth = Swift.min(
                (Float(contentRight - contentLeft) * (1 - TripleShotGameFragment.WIDE_QUESTION_CARD_WIDTH_PERCENT)).roundToInt() - dp(v: 20),
                dp(v: 620)
            )
            cap = Swift.max(bottomLimit - (topHud.bottom + dp(v: 46)), tutorialFit(width: estimatedWidth).minimum)
        } else if questionUp {
            // At the bottom, above the exit button; the camera keeps the players and the answer spots between the
            // question card and the panel (updateAnswerSpotBand). It used to hang under the question card, over the
            // player's legs and an answer spot (owner 2026-12-04).
            tutorialDockEdge = TutorialPanelPlacement.Edge.BOTTOM
            startToStart = parent
            endToEnd = parent
            marginStart = dp(v: 14)
            marginEnd = dp(v: 14)
            bottomToBottom = parent
            bottomMargin = contentBottom - bottomLimit
            cap = bottomPanelCap(free: TutorialPanelPlacement.Box(contentLeft, questionCard.bottom + dp(v: 8), contentRight, bottomLimit),
                                 width: fullWidth)
        } else if !wide {
            // Aiming and shooting on a tall screen: the same place, the court framed above it.
            tutorialDockEdge = TutorialPanelPlacement.Edge.BOTTOM
            // `root.findViewById<View>(R.id.shotStyleButton)?.takeIf { it.visibility == View.VISIBLE }?.bottom ?: 0`
            let shotStyleButton: AView? = root.findViewById(R.id.shotStyleButton)
            let shotStyleBottom = shotStyleButton != nil && shotStyleButton!.visibility == AView.VISIBLE ? shotStyleButton!.bottom : 0
            startToStart = parent
            endToEnd = parent
            marginStart = dp(v: 14)
            marginEnd = dp(v: 14)
            bottomToBottom = parent
            bottomMargin = contentBottom - bottomLimit
            cap = bottomPanelCap(free: TutorialPanelPlacement.Box(contentLeft, Swift.max(topHud.bottom, shotStyleBottom) + dp(v: 6),
                                                                  contentRight, bottomLimit),
                                 width: fullWidth)
        } else {
            // `root.findViewById<View>(R.id.shotStyleButton)?.takeIf { it.visibility == View.VISIBLE }?.bottom ?: 0`
            let shotStyleButton: AView? = root.findViewById(R.id.shotStyleButton)
            let shotStyleBottom = shotStyleButton != nil && shotStyleButton!.visibility == AView.VISIBLE ? shotStyleButton!.bottom : 0
            let safe = TutorialPanelPlacement.Box(
                contentLeft,
                Swift.max(topHud.bottom, shotStyleBottom) + dp(v: 6),
                contentRight,
                bottomLimit
            )
            // In whole 8dp steps, so the camera's small moves do not resize the panel all the time.
            func sideWidth(_ band: TutorialPanelPlacement.Box) -> Int {
                let w = Swift.min(band.width - 2 * dp(v: 8), dp(v: TripleShotGameFragment.TUTORIAL_MAX_SIDE_WIDTH_DP)).coerceAtLeast(dp(v: 8))
                return w - w % dp(v: 8)
            }
            func widthFor(_ dock: TutorialPanelPlacement.Dock) -> Int {
                switch dock.edge {
                case .LEFT, .RIGHT: return sideWidth(dock.band)
                default: return fullWidth
                }
            }
            let dock = TutorialPanelPlacement.choose(
                safe: safe,
                action: courtActionBox(),
                gap: dp(v: TripleShotGameFragment.TUTORIAL_DOCK_GAP_DP),
                wide: wide,
                minSideWidth: dp(v: TripleShotGameFragment.TUTORIAL_MIN_SIDE_WIDTH_DP),
                current: tutorialDockEdge
            ) { tutorialFit(width: widthFor($0)).natural }
            tutorialDockEdge = dock.edge
            switch dock.edge {
            case .TOP, .BOTTOM:
                if dock.edge == .TOP {
                    topToTop = parent
                    topMargin = dock.band.top - contentTop
                } else {
                    bottomToBottom = parent
                    bottomMargin = contentBottom - dock.band.bottom
                }
                startToStart = parent
                endToEnd = parent
                marginStart = dp(v: 14)
                marginEnd = dp(v: 14)

            case .LEFT, .RIGHT:
                topToTop = parent
                topMargin = dock.band.top - contentTop
                width = sideWidth(dock.band)
                let onLeft = dock.edge == .LEFT
                let outer =
                    onLeft ? dock.band.left - contentLeft + dp(v: 8) : contentRight - dock.band.right + dp(v: 8)
                // Start/end follow the layout direction; the physical side maps onto one of them.
                let rtl = root.layoutDirection == AView.LAYOUT_DIRECTION_RTL
                if onLeft != rtl {
                    startToStart = parent
                    marginStart = outer
                } else {
                    endToEnd = parent
                    marginEnd = outer
                }
            }
            cap = tutorialCap(space: dock.band.height, fit: tutorialFit(width: widthFor(dock)))
            handler.postDelayed(tutorialDockRefresh, TripleShotGameFragment.TUTORIAL_DOCK_REFRESH_MS)
        }

        // Kotlin `listOf(...)` of ids and pixels: ids are view-id strings in AndroidKit, so the pixels are compared as
        // their decimal text (each position holds one kind, so equality is unchanged).
        let placement: [String] = [
            topToBottom, topToTop, bottomToBottom, startToStart, startToEnd, endToEnd,
            String(width), String(topMargin), String(bottomMargin), String(marginStart), String(marginEnd)
        ]
        if placement != tutorialAppliedPlacement {
            tutorialAppliedPlacement = placement
            panel.topToBottom = topToBottom
            panel.topToTop = topToTop
            panel.bottomToTop = unset
            panel.bottomToBottom = bottomToBottom
            panel.startToStart = startToStart
            panel.startToEnd = startToEnd
            panel.endToStart = unset
            panel.endToEnd = endToEnd
            panel.leftToLeft = unset
            panel.leftToRight = unset
            panel.rightToLeft = unset
            panel.rightToRight = unset
            panel.width = width
            panel.height = AViewGroup.LayoutParams.WRAP_CONTENT
            // Not constrainedHeight: with it ConstraintLayout kept an earlier page's height. The cap below does it.
            panel.constrainedHeight = false
            panel.verticalBias = 0
            panel.matchConstraintMaxWidth = dp(v: 620)
            panel.topMargin = topMargin
            panel.bottomMargin = bottomMargin
            panel.marginStart = marginStart
            panel.marginEnd = marginEnd
            tutorialCard.layoutParams = panel
        }
        tutorialCard.maxHeightPx = cap
    }

    /** The height cap of the panel at the bottom of [free] (TutorialPanelPlacement.bottomPanelHeight); 0 when the page fits. */
    func bottomPanelCap(free: TutorialPanelPlacement.Box, width: Int) -> Int {
        let fit = tutorialFit(width: width)
        let height = TutorialPanelPlacement.bottomPanelHeight(free: free, natural: fit.natural, minimum: fit.minimum,
                                                              minCourt: dp(v: TripleShotGameFragment.TUTORIAL_MIN_COURT_DP))
        return fit.natural <= height ? 0 : height
    }

    /** No cap when the page fits; otherwise the space, but never less than the title, two lines and the buttons. */
    func tutorialCap(space: Int, fit: TutorialFit) -> Int {
        return fit.natural <= space ? 0 : Swift.max(space - space.coerceAtLeast(0) % dp(v: 4), fit.minimum)
    }

    /**
     * Height the current tutorial page needs at [width] pixels, and the least height that still shows its title,
     * two lines of its text and all of its buttons.
     */
    func tutorialFit(width: Int) -> TutorialFit {
        let key = "\(width)|\(tutorialTitle.text)|\(tutorialBody.text)|\(tutorialNextButton.text)"
        if let cached = tutorialFitCache[key] { return cached }
        let natural = tutorialCard.naturalHeight(width: width)
        let body = tutorialBodyScroll.measuredHeight
        let twoLines = 2 * tutorialBody.lineHeight + tutorialBody.paddingTop + tutorialBody.paddingBottom
        if tutorialFitCache.count > 32 { tutorialFitCache.removeAll() }
        let fit = TutorialFit(natural: natural, minimum: natural - body + Swift.min(body, twoLines))
        tutorialFitCache[key] = fit
        return fit
    }

    /** Lowest pixel the tutorial panel may reach: above the bottom exit button and the opponents' strip. */
    func tutorialBottomLimit(contentBottom: Int) -> Int {
        var limit = contentBottom - dp(v: 8)
        // Above How to shoot and Exit game (the bottom row shows during the whole game).
        if gameBottomBar != nil && gameBottomBar.visibility == AView.VISIBLE {
            limit = Swift.min(
                limit,
                gameBottomBar.height > 0
                    ? gameBottomBar.top - dp(v: 6)
                    : contentBottom - dp(v: TripleShotGameFragment.EXIT_BUTTON_BAND_DP)
            )
        }
        if opponentsScroll != nil && opponentsScroll.visibility == AView.VISIBLE && opponentsScroll.height > 0 {
            limit = Swift.min(limit, opponentsScroll.top - dp(v: 6))
        }
        return limit
    }

    /** What the court view draws for this shot, in the root's pixels; null until the world has been framed. */
    func courtActionBox() -> TutorialPanelPlacement.Box? {
        if courtView == nil || courtView.width <= 0 { return nil }
        guard let r = courtView.gameplayScreenBounds() else { return nil }
        let dx = Float(courtView.left) + courtView.translationX
        let dy = Float(courtView.top) + courtView.translationY
        // kotlin.math.floor / ceil on Float, then Float.toInt().
        return TutorialPanelPlacement.Box(
            (r.left + dx).rounded(.down).toInt(),
            (r.top + dy).rounded(.down).toInt(),
            (r.right + dx).rounded(.up).toInt(),
            (r.bottom + dy).rounded(.up).toInt()
        )
    }

    func installTapToContinueOverlay(root: AView) {
        guard let parent = root as? AViewGroup else { return }
        if feedbackTapOverlay != nil { return }

        let overlay = AFrameLayout()
        overlay.visibility = AView.GONE
        overlay.isClickable = true
        overlay.isFocusable = true
        overlay.setBackgroundColor(AColor.TRANSPARENT)
        overlay.setOnClickListener { [weak self] _ in self?.continueAfterFeedback() }

        // Exit game (and How to shoot) stay in the bottom row, which is brought above this overlay (waitForTapToContinue).

        if parent is AConstraintLayout {
            let lp = AConstraintLayout.LayoutParams(0, 0)
            lp.startToStart = AConstraintLayout.LayoutParams.PARENT_ID
            lp.endToEnd = AConstraintLayout.LayoutParams.PARENT_ID
            lp.topToTop = AConstraintLayout.LayoutParams.PARENT_ID
            lp.bottomToBottom = AConstraintLayout.LayoutParams.PARENT_ID
            parent.addView(overlay, lp)
        } else {
            parent.addView(
                overlay,
                AViewGroup.LayoutParams(
                    AViewGroup.LayoutParams.MATCH_PARENT,
                    AViewGroup.LayoutParams.MATCH_PARENT
                )
            )
        }

        feedbackTapOverlay = overlay
    }

    /**
     * Runs [action] once a made basket's net has finished moving (game/NetReaction), so an answer review or question
     * that opens over the basket never hides the ball going through (owner, 2026-12-03). A miss runs it at once.
     */
    func afterNetSettles(made: Bool, action: @escaping () -> Void) {
        let waitMs: Int64 = made ? courtView.netSettleRemainingMs() : 0
        if waitMs <= 0 {
            action()
            return
        }
        handler.postDelayed({ [weak self] in
            guard let self else { return }
            if isAdded && !ended { action() }
        }, waitMs)
    }

    func waitForTapToContinue(action: @escaping () -> Void) {
        feedbackContinueAction = action
        feedbackShowing = true
        if let overlay = feedbackTapOverlay {
            overlay.visibility = AView.VISIBLE
            overlay.bringToFront()
        }
        // How to shoot and Exit game stay above the overlay, so they still take their own taps.
        if gameBottomBar != nil { gameBottomBar.bringToFront() }
        updateBottomBar()
        refreshTutorialPlacement()
    }

    func continueAfterFeedback() {
        if !feedbackShowing || ended { return }
        guard let action = feedbackContinueAction else { return }

        feedbackContinueAction = nil
        feedbackTapOverlay?.visibility = AView.GONE
        feedbackShowing = false
        feedbackText.visibility = AView.GONE
        updateBottomBar()
        action()
        refreshTutorialPlacement()
    }

    func tapToContinueHint() -> String {
        if ["he", "iw"].contains((AConfigurationCompat.getLocales(resources.configuration)[0] ?? ALocale.getDefault()).language) {
            return "לחצו בכל מקום כדי להמשיך"
        } else {
            return "Tap anywhere to continue"
        }
    }

    /// Never called (as on Android; spec 14 section 1.2).
    func tapReviewText(hebrew: String, english: String) -> String {
        return (["he", "iw"].contains((AConfigurationCompat.getLocales(resources.configuration)[0] ?? ALocale.getDefault()).language) ? hebrew : english) +
            "\n\n" + tapToContinueHint()
    }

    func showQuestionUi() {
        if questionCard == nil { return }

        // CourtView temporarily comes to the front during a flying ball. Put the readable
        // question layer back on top every time a new question appears so the player model
        // can never hide an answer before selection.
        restoreUiLayering()
        questionCard.bringToFront()
        questionCard.visibility = AView.VISIBLE
        questionCard.animate().cancel()
        questionCard.animate()
            .alpha(1)
            .setDuration(TripleShotGameFragment.UI_FADE_IN_MS)
            .start()

        for answerView in answerViews { answerView.isClickable = selectedAnswerIndex < 0 }
        questionUiShown = true
        refreshTutorialPlacement()
    }

    func fadeQuestionUiForAiming() {
        if questionCard == nil { return }

        for answerView in answerViews { answerView.isClickable = false }
        questionCard.animate().cancel()
        questionCard.animate()
            .alpha(TripleShotGameFragment.AIMING_UI_ALPHA)
            .setDuration(TripleShotGameFragment.UI_FADE_AIM_MS)
            .start()
        // The card fades out completely while aiming: the court below it is what the player needs to see.
        questionUiShown = false
        refreshTutorialPlacement()
    }

    func hideQuestionUiForShot() {
        if questionCard == nil { return }

        for answerView in answerViews { answerView.isClickable = false }
        questionCard.animate().cancel()
        questionCard.animate()
            .alpha(0)
            .setDuration(TripleShotGameFragment.UI_FADE_SHOT_MS)
            .start()
        questionUiShown = false
        refreshTutorialPlacement()
    }

    /**
     * Transparent answer capsule: only a thin colored outline in normal state.
     * Selection adds a very light tint but never blocks the forest / court artwork.
     */
    func answerOutlineBackground(
        accentColor: Int,
        selected: Bool
    ) -> AGradientDrawable {
        let drawable = FamilySkyDrawable()
        drawable.shape = AGradientDrawable.RECTANGLE
        drawable.cornerRadius = dp(v: 11).toFloat()

        // Readable at a glance under a 60-second clock (owner 2026-12-09: the answers were hard to read): opaque,
        // so the forest no longer shows through the letters. Selection gets a warmer tint.
        drawable.setColor(
            selected ? AColor.rgb(255, 247, 220) : AColor.rgb(255, 253, 247)
        )
        drawable.setStroke(
            dp(v: selected ? 2 : 1),
            selected ? accentColor : AColor.argb(220, AColor.red(accentColor), AColor.green(accentColor), AColor.blue(accentColor))
        )
        return drawable
    }

    func horseAnswerReviewBackground(
        strokeColor: Int,
        fillColor: Int
    ) -> AGradientDrawable {
        let drawable = FamilySkyDrawable()
        drawable.shape = AGradientDrawable.RECTANGLE
        drawable.cornerRadius = dp(v: 11).toFloat()
        drawable.setColor(fillColor)
        drawable.setStroke(dp(v: 2), strokeColor)
        return drawable
    }

    func questionReadableBackground() -> AGradientDrawable {
        let drawable = FamilySkyDrawable()
        drawable.shape = AGradientDrawable.RECTANGLE
        drawable.cornerRadius = dp(v: 12).toFloat()
        drawable.setColor(AColor.argb(224, 255, 252, 242))
        drawable.setStroke(dp(v: 1), AColor.argb(205, 35, 60, 74))
        return drawable
    }

    func answerAccentColor(index: Int) -> Int {
        switch index % 4 {
        case 0: return AColor.rgb(232, 137, 31)   // A - orange
        case 1: return AColor.rgb(43, 119, 196)   // B - blue
        case 2: return AColor.rgb(181, 66, 146)   // C - magenta
        default: return AColor.rgb(35, 145, 94)   // D - green
        }
    }

    /** Length without the invisible direction isolates that Hebrew questions carry around code. */
    func visibleLength(text: String) -> Int {
        // Kotlin `text.count { it.code !in 0x2066..0x2069 }` over UTF-16 chars.
        return text.utf16.filter { !(0x2066...0x2069).contains($0) }.count
    }

    func questionTextSizeFor(length: Int) -> Float {
        if length <= 58 { return 18.2 }
        if length <= 92 { return 17.2 }
        if length <= 130 { return 16.2 }
        return 15.2
    }

    /**
     * The answers' letters (owner 2026-12-09: "hard to read at a glance... sharper and/or larger"; "readability takes
     * priority over keeping the hoop visible"). One size for every length: a long answer wraps onto more lines
     * instead of getting smaller ([length] is kept for the callers; WholeText still steps down a single word that is
     * wider than the card).
     */
    func answerTextSizeFor(
        length: Int,
        answerCount: Int
    ) -> Float {
        switch answerCount {
        case 4: return 16
        case 3: return 16.5
        default: return 17
        }
    }

    /**
     * Keeps the Android three-button navigation bar readable on devices where the
     * default theme gives us a light bar with light icons. The status bar is left
     * untouched; only the bottom system navigation area is styled to match the game.
     */
    func configureNavigationBar() {
        let window = requireActivity().window

        window.navigationBarColor = AColor.parseColor("#101820")
        AWindowCompat.getInsetsController(
            window,
            window.decorView
        ).isAppearanceLightNavigationBars = false

        // `Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q`: always true (AndroidKit models a current Android).
        window.isNavigationBarContrastEnforced = false
    }

    /**
     * Android HUD and controls remain above the opaque GPU world in every gameplay phase.
     */
    func restoreUiLayering() {
        if !isAdded { return }

        topHud.bringToFront()
        opponentsScroll.bringToFront()
        streakText.bringToFront()
        feedbackText.bringToFront()
        questionCard.bringToFront()
        answerStrip.bringToFront()
        if gameBottomBar != nil { gameBottomBar.bringToFront() }
        tutorialCard.bringToFront()
        resultOverlay.bringToFront()
    }

    func isHebrewUi() -> Bool {
        return ["he", "iw"].contains(resources.configuration.locales[0].language)
    }

    /// QA (debug builds only): launch extra "qaHorseMarks" = "you,bot" shows those marks in the bar (display only).
    /// Not ported (DESIGN 3): the iOS app has no debug launch extras, so this is always the release branch (`real`).
    func qaHorseMarks(index: Int, real: Int) -> Int {
        return real
    }

    /**
     * A player's cell in the HORSE score bar (owner, 2026-12-02): the whole name (a long one wraps to a second line,
     * see [WholeText]), then the marks and their count. English shows H-O-R-S-E with the earned letters coloured;
     * Hebrew ("חיובים", a wrong answer adds a "סימון") shows five dots that fill one by one, ●●○○○ ([HorseMarks]).
     */
    func horseScoreLabel(label: ATextView, name: String, count: Int) -> ACharSequence {
        let hebrew = isHebrewUi()
        label.contentDescription = "\(name) \(HorseMarks.count(count))"
        let prefix = "\(name)\n"
        let text = ASpannableString(prefix + HorseMarks.bar(count, hebrew) + " " + HorseMarks.count(count))
        let colors = [argbInt(0xffff9f43), argbInt(0xff3498db), argbInt(0xffff5b67), argbInt(0xff158569), argbInt(0xffd49b00)]
        let notYet = hebrew ? argbInt(0xff7b888d) : AColor.BLACK
        for i in kuntil(0, HorseMarks.MAX) {
            text.setSpan(
                AForegroundColorSpan(i < count ? colors[i] : notYet),
                prefix.length + i, prefix.length + i + 1, ASpanned.SPAN_EXCLUSIVE_EXCLUSIVE
            )
        }
        return text
    }

    func updateHud() {
        if isLiveHorseMode() {
            let state = liveHorseState
            let myUid = firebase.currentUid() ?? ""
            timeText.text = getString(R.string.minik_swish_bot_mode_horse)
            scoreText.text = "\(liveHorseText(hebrew: "אני", english: "You")) \(state?.penalties[myUid] ?? 0)/5"
            botScoreText.visibility = AView.GONE
            let streak: String
            if let state {
                if !state.winnerUid.kotlinIsBlank {
                    streak = liveHorseText(hebrew: "המשחק הסתיים", english: "Match finished")
                } else if state.spectatorSlots[myUid] != nil {
                    streak = liveHorseText(hebrew: "צופים", english: "Spectating")
                } else if state.currentPlayerUid == myUid {
                    streak = liveHorseText(hebrew: "התור שלכם", english: "Your turn")
                } else {
                    let currentPlayer = latestLivePlayers.first(where: { $0.uid == state.currentPlayerUid })
                    let rawName: String
                    if let currentPlayer {
                        rawName = currentPlayer.name.kotlinIsBlank ? "Player" : currentPlayer.name
                    } else {
                        rawName = "Player"
                    }
                    let name = PlayerNameText.isolate(name: rawName)
                    streak = liveHorseText(hebrew: "התור של \(name)", english: "\(name)'s turn")
                }
            } else {
                streak = liveHorseText(hebrew: "מתחברים לחדר\u{2026}", english: "Connecting\u{2026}")
            }
            WholeText.show(
                streakText,
                streak,
                TripleShotGameFragment.HUD_TEXT_SP, TripleShotGameFragment.HUD_MIN_TEXT_SP
            )
            ballsText.visibility = AView.GONE
            return
        }

        if isBotHorseMode() {
            let state = horseEngine?.snapshot()
            timeText.text = getString(R.string.minik_swish_bot_mode_horse)
            // Whole names (owner, 2026-12-02: "Mia Essen… 0/5" was cut): the bar grows a line instead.
            scoreText.setTextColor(argbInt(0xff158569))
            WholeText.show(scoreText, horseScoreLabel(label: scoreText, name: liveHorseText(hebrew: "אני", english: "You"), count: qaHorseMarks(index: 0, real: state?.humanPenalties ?? 0)), TripleShotGameFragment.HUD_TEXT_SP, TripleShotGameFragment.HUD_MIN_TEXT_SP)
            botScoreText.visibility = AView.VISIBLE
            botScoreText.setTextColor(argbInt(0xffff5b67))
            WholeText.show(botScoreText, horseScoreLabel(label: botScoreText, name: currentBotDisplayName(), count: qaHorseMarks(index: 1, real: state?.botPenalties ?? 0)), TripleShotGameFragment.HUD_TEXT_SP, TripleShotGameFragment.HUD_MIN_TEXT_SP)
            WholeText.show(streakText, horseTurnMessage, TripleShotGameFragment.HUD_TEXT_SP, TripleShotGameFragment.HUD_MIN_TEXT_SP)
            ballsText.visibility = AView.GONE
            return
        }

        /*
         * V18: one thin, always-readable HUD row at the very top.
         * Bot streaks are intentionally not shown; only the player's two streaks remain.
         * The separate TextViews also avoid RTL/BiDi reordering of Hebrew, numbers and emoji.
         */
        if isPracticeMode() {
            timeText.text = liveHorseText(hebrew: "אימון", english: "Practice")
        } else if config.limitMode == GameLimitMode.BALLS_ONLY {
            timeText.text = "\u{23F1} --"
        } else {
            timeText.text = "\u{23F1} \(secondsLeft.coerceAtLeast(0))"
        }

        if config.isBotMatch || config.isMultiplayer {
            scoreText.text = "\(liveHorseText(hebrew: "אני", english: "You")) \(scoring.totalScore)"
        } else {
            scoreText.text = "\(liveHorseText(hebrew: "ניקוד", english: "Score")) \(scoring.totalScore)"
        }

        let botState = botOpponent?.snapshot()
        botScoreText.visibility =
            config.isBotMatch ? AView.VISIBLE : AView.GONE
        // The whole bot name (owner, 2026-12-02): a long one wraps to a second line of the bar, never "Mia Ess…".
        let botScoreLine: String
        if config.isBotMatch {
            // The score on a line of its own when the name and score do not fit on one (screenshots 2026-12-04:
            // Hebrew showed "Mia Essence / 0 Skies"); the name is isolated ([ScoreCell]).
            let botName: String
            // `botState?.name?.takeIf { it.isNotBlank() } ?: currentBotDisplayName()`
            if let botState {
                botName = !botState.name.kotlinIsBlank ? botState.name : currentBotDisplayName()
            } else {
                botName = currentBotDisplayName()
            }
            botScoreLine = ScoreCell.text(botScoreText, botName, "\(botState?.score ?? 0)", sp: TripleShotGameFragment.HUD_TEXT_SP)
        } else {
            botScoreLine = ""
        }
        WholeText.show(
            botScoreText,
            botScoreLine,
            TripleShotGameFragment.HUD_TEXT_SP, TripleShotGameFragment.HUD_MIN_TEXT_SP
        )

        streakText.text =
            "\u{1F9E0} \(scoring.knowledgeStreak)    \u{1F3C0} \(scoring.shootingStreak)"

        /*
         * Shot count is useful in unlimited Practice / ball-limited modes, but it must not
         * create a second HUD row in the 60-second challenge.
         */
        let showBalls =
            isPracticeMode() || config.limitMode == GameLimitMode.BALLS_ONLY
        ballsText.visibility = showBalls ? AView.VISIBLE : AView.GONE
        if isPracticeMode() {
            ballsText.text = getString(R.string.minik_swish_hud_shots, scoring.shots)
        } else {
            ballsText.text = "\u{1F3C0} \(scoring.shots)/\(config.ballLimit)"
        }
    }

    /** Practice is intentionally unlimited. The player leaves when they are done. */
    func shouldEndNow() -> Bool {
        if isPracticeMode() || isAnyHorseMode() { return false }

        let ballsDone =
            config.limitMode != GameLimitMode.TIME_ONLY &&
            scoring.shots >= config.ballLimit

        let timeDone =
            config.limitMode != GameLimitMode.BALLS_ONLY &&
            secondsLeft <= 0

        return ballsDone || timeDone
    }

    /**
     * Shared exit path for the Android Back button and the result-screen Home button.
     * Marking the game as ended before navigating prevents a delayed shot/bot/feedback
     * callback from trying to update this Fragment while the host is returning home.
     */
    func leaveGameToHome() {
        if !isAdded { return }

        ended = true
        shotInProgress = false
        feedbackShowing = false
        handler.removeCallbacksAndMessages(nil)
        botOpponent?.stop()
        if sensor != nil {
            sensor.cancelShot()
        }
        if let room = config.roomId {
            firebase.leaveRoomAndCleanupIfLast(roomCodeRaw: room)
        }

        (parentFragment as? TripleShotHostFragment)?.backToHome()
    }

    func isPracticeMode() -> Bool {
        return config.isPractice
    }

    func endGame() {
        if ended { return }

        ended = true
        // The result is on screen: leaving it may show the free game's ad (GameEndAds, through the host; cc31da2).
        GameEndAds.gameFinished()
        retireBottomBar()

        botOpponent?.stop()
        sensor.cancelShot()
        handler.removeCallbacksAndMessages(nil)
        feedbackContinueAction = nil; feedbackShowing = false
        feedbackTapOverlay?.visibility = AView.GONE
        questionCard.animate().cancel(); questionCard.visibility = AView.GONE
        answerStrip.visibility = AView.GONE; feedbackText.visibility = AView.GONE
        tutorialActive = false; hideTutorialCard()

        // `(100f * correctAnswers / shots).roundToInt()`: Float maths, then Math.round.
        let accuracy =
            scoring.shots == 0
                ? 0
                : (Float(100) * scoring.correctAnswers.toFloat() / scoring.shots.toFloat()).roundToInt()

        let shooting =
            scoring.shots == 0
                ? 0
                : (Float(100) * scoring.madeShots.toFloat() / scoring.shots.toFloat()).roundToInt()

        resultOverlay.visibility = AView.VISIBLE
        resultOverlay.bringToFront()

        resultScoreText.text =
            String(scoring.totalScore)

        let hebrew = ["he", "iw"].contains(resources.configuration.locales[0].language)
        resultStatsText.text = hebrew
            ? "\u{1F9E0} ידע: \(accuracy)% (\(scoring.correctAnswers)/\(scoring.shots))\n\u{1F3C0} קליעות: \(shooting)% (\(scoring.madeShots)/\(scoring.shots))\n\u{1F525} רצף ידע: \(scoring.bestKnowledgeStreak) \u{2022} רצף קליעות: \(scoring.bestShootingStreak)"
            : "\u{1F9E0} Answers: \(accuracy)% (\(scoring.correctAnswers)/\(scoring.shots))\n\u{1F3C0} Baskets: \(shooting)% (\(scoring.madeShots)/\(scoring.shots))\n\u{1F525} Best answer streak: \(scoring.bestKnowledgeStreak) \u{2022} Basket streak: \(scoring.bestShootingStreak)"

        let botState = botOpponent?.snapshot()
        BasketballSoundscape.result(activity: requireActivity(), won: botState != nil ? scoring.totalScore > botState!.score : scoring.madeShots > 0, challenge: true)

        if config.isBotMatch, let botState {
            // Kotlin `resultStatsText.append(...)` (ATextView has no append; the visible text is the same).
            resultStatsText.text = resultStatsText.text +
                "\n\n" +
                getString(
                    R.string.minik_swish_opponent_score_line,
                    PlayerNameText.isolate(name: botState.name),
                    botState.score
                )

            if scoring.totalScore > botState.score {
                resultRankText.text = getString(
                    R.string.minik_swish_character_bot_result_win,
                    PlayerNameText.isolate(name: botState.name),
                    scoring.totalScore,
                    botState.score
                )
            } else if scoring.totalScore < botState.score {
                resultRankText.text = getString(
                    R.string.minik_swish_character_bot_result_loss,
                    PlayerNameText.isolate(name: botState.name),
                    scoring.totalScore,
                    botState.score
                )
            } else {
                resultRankText.text = getString(
                    R.string.minik_swish_character_bot_result_tie,
                    PlayerNameText.isolate(name: botState.name),
                    scoring.totalScore
                )
            }
        } else {
            if config.isMultiplayer {
                resultRankText.text = getString(R.string.minik_swish_result_live_summary)
            } else if config.isRanked {
                resultRankText.text = getString(R.string.minik_swish_result_saving)
            } else {
                resultRankText.text = getString(R.string.minik_swish_result_practice_unranked)
            }
        }

        if config.isMultiplayer {
            publishLiveFinishedState()
            if let room = config.roomId {
                firebase.markRoomFinished(roomCodeRaw: room) { [weak self] _ in
                    guard let self else { return }
                    if self.isAdded {
                        self.firebase.armFinishedRoomCleanupIfLast(roomCodeRaw: room)
                    }
                }
            }
            renderLiveResult()
        }

        if config.isRanked {
            firebase.saveLeaderboardBest(
                playerName: config.playerName,
                score: scoring.totalScore,
                bestShootingStreak: scoring.bestShootingStreak,
                bestKnowledgeStreak: scoring.bestKnowledgeStreak,
                correctAnswers: scoring.correctAnswers,
                shots: scoring.shots,
                madeShots: scoring.madeShots,
                selectedCategories: config.selectedCategories
            ) { [weak self] saveResult in
                guard let self else { return }
                if !self.isAdded {
                    return
                }

                switch saveResult {
                case .success(let entry):
                    self.firebase.getScoreRank(
                        score: entry.bestScore
                    ) { [weak self] rankResult in
                        guard let self else { return }
                        if !self.isAdded {
                            return
                        }

                        switch rankResult {
                        case .success(let rank):
                            self.resultRankText.text = self.getString(R.string.minik_swish_result_best_rank, entry.bestScore, rank)
                        case .failure:
                            self.resultRankText.text = self.getString(R.string.minik_swish_result_best, entry.bestScore)
                        }
                    }
                case .failure:
                    self.resultRankText.text =
                        self.getString(R.string.minik_swish_result_rank_failed)
                }
            }
        }
    }

    func publishLiveFinishedState() {
        guard let room = config.roomId else { return }
        firebase.updateLiveState(
            roomCodeRaw: room,
            state: LivePlayerState(
                uid: firebase.currentUid() ?? "",
                name: config.playerName,
                score: scoring.totalScore,
                knowledgeStreak: scoring.knowledgeStreak,
                shootingStreak: scoring.shootingStreak,
                bestKnowledgeStreak: scoring.bestKnowledgeStreak,
                bestShootingStreak: scoring.bestShootingStreak,
                correctAnswers: scoring.correctAnswers,
                madeShots: scoring.madeShots,
                shots: scoring.shots,
                lastEvent: LiveTurnEvent.FINISHED.wire,
                finished: true
            )
        )
    }

    func renderLiveResult() {
        if !config.isMultiplayer || resultRankText == nil { return }

        let myUid = firebase.currentUid() ?? ""
        let me = LivePlayerState(
            uid: myUid,
            name: config.playerName,
            score: scoring.totalScore
        )
        // filter + plus, then the stable `sortedByDescending { score }` and `take(4)`.
        let merged = Array(
            (latestLivePlayers.filter { $0.uid != myUid } + [me])
                .kSortedByDescending { $0.score }
                .prefix(4)
        )

        if merged.isEmpty { return }

        resultRankText.text =
            merged.enumerated().map { index, player in
                "\(index + 1). \(PlayerNameText.isolate(name: player.name.kotlinIsBlank ? "Player" : player.name)) \u{2014} \(player.score)"
            }.joined(separator: "   \u{2022}   ")
    }

    /**
     * Starts the local visible opponent. The bot has no autonomous timer: it waits on court,
     * takes one real physics shot immediately after the human's shot, then walks to a new spot.
     * No Firebase traffic is used for a bot match.
     */
    func currentBotProfile() -> TripleShotCharacterProfile {
        return TripleShotCharacterRoster.find(id: config.botCharacterId)
            ?? TripleShotCharacterRoster.bob
    }

    /** The bot's name, isolated for the sentences it goes into ([PlayerNameText]). */
    func currentBotDisplayName() -> String {
        if let name = botOpponent?.snapshot().name, !name.kotlinIsBlank {
            return PlayerNameText.isolate(name: name)
        }
        return PlayerNameText.isolate(name: currentBotProfile().displayName)
    }

    /// Kotlin `neutralRes: Int = maleRes`: `nil` stands for "the male resource".
    func currentBotGenderedString(
        maleRes: AStringRes,
        femaleRes: AStringRes,
        neutralRes: AStringRes? = nil
    ) -> AStringRes {
        let neutralRes = neutralRes ?? maleRes
        switch currentBotProfile().gender {
        case .MALE: return maleRes
        case .FEMALE: return femaleRes
        case .NEUTRAL: return neutralRes
        }
    }

    func startBotOpponent() {
        let botProfile =
            TripleShotCharacterRoster.find(id: config.botCharacterId)
                ?? TripleShotCharacterRoster.bob

        let botDisplayName = botProfile.displayName

        let bot = TripleShotBotOpponent(
            displayName: botDisplayName,
            seed: config.seed,
            characterProfile: botProfile,
            onStateChanged: { [weak self] _ in
                guard let self else { return }
                if self.isAdded && !self.ended {
                    self.updateHud()
                }
            }
        )

        botOpponent = bot
        botTurnCounter = 0

        // Bot score lives only in the top HUD. The bottom opponent card is reserved for Live.
        opponentsContainer.removeAllViews()
        opponentsScroll.visibility = AView.GONE
        updateHud()

        courtView.setBotOpponentEnabled(
            enabled: true,
            seed: config.seed ^ TripleShotGameFragment.BOT_COURT_SEED_SALT,
            label: botDisplayName
        )

        // setBotOpponentEnabled() owns the generic local-bot setup and therefore gives the
        // freshly-created bot a visible held ball. In the 60-second challenge the human is the
        // first shooter, so normalize ownership immediately on the SAME UI turn. This prevents
        // the one-frame "two balls" flash before showQuestion() gets a chance to prepare the turn.
        if config.gameType == GameType.SHOOTING_CHALLENGE {
            courtView.prepareHumanChallengeTurn()
            // setBotOpponentEnabled() reposts itself when CourtView has not been laid out yet.
            // That deferred call used to re-enable the bot ball after the immediate normalization,
            // producing the visible one-frame "two balls" flash. Post one final normalization
            // behind that setup pass so the first rendered challenge frame has exactly one ball.
            courtView.post { [weak self] in
                guard let self else { return }
                if self.isAdded && !self.ended && self.config.gameType == GameType.SHOOTING_CHALLENGE {
                    self.courtView.prepareHumanChallengeTurn()
                }
            }
        }
        bot.start()
    }

    func subscribeOpponents() {
        guard let room = config.roomId else { return }

        opponentsScroll.visibility = AView.VISIBLE
        game2SetClear(&seenLiveShotIds)

        roomPlayersHandle =
            firebase.listenRoomPlayers(codeRaw: room) { [weak self] players in
                guard let self else { return }
                if !self.isAdded {
                    return
                }

                self.latestLivePlayers = players
                let myUid = self.firebase.currentUid()
                let opponents = Array(
                    players
                        .filter { $0.uid != myUid }
                        .prefix(3)
                )

                self.renderOpponents(players: opponents)
                if self.courtView != nil {
                    self.courtView.setLiveOpponents(players: opponents)
                    if self.isLiveHorseMode() {
                        if let state = self.liveHorseState {
                            self.courtView.applyLiveHorseState(
                                state: state,
                                myUid: self.firebase.currentUid() ?? ""
                            )
                        }
                    }
                }
                if self.isLiveHorseMode() {
                    if let state = self.liveHorseState { self.handleLiveHorseState(state: state) }
                }
                if self.ended && self.config.isMultiplayer {
                    self.renderLiveResult()
                    self.firebase.armFinishedRoomCleanupIfLast(roomCodeRaw: room)
                }
            }

        roomShotsHandle =
            firebase.listenLiveShots(roomCodeRaw: room) { [weak self] event in
                guard let self else { return }
                if !self.isAdded || self.ended || self.courtView == nil {
                    return
                }
                let myUid = self.firebase.currentUid()
                if event.playerUid == myUid {
                    return
                }
                if event.id.kotlinIsBlank || !game2SetAdd(&self.seenLiveShotIds, event.id) {
                    return
                }
                self.courtView.playLiveRemoteShot(event: event)
            }
    }

    func renderOpponents(
        players: [LivePlayerState]
    ) {
        opponentsContainer.removeAllViews()

        if players.isEmpty {
            opponentsScroll.visibility = AView.GONE
            return
        }

        opponentsScroll.visibility = AView.VISIBLE

        for p in players {
            // ContextCompat.getColor(requireContext(), R.color.triple_shot_ink)
            let inkColor =
                ContextCompat_getColor(
                    R.color.triple_shot_ink
                )

            let chip = ALinearLayout()
            chip.orientation = ALinearLayout.VERTICAL
            chip.gravity = AGravity.START
            chip.textDirection = AView.TEXT_DIRECTION_LOCALE

            chip.setBackgroundResource(
                R.drawable.triple_shot_panel
            )

            chip.setPadding(
                dp(v: 10),
                dp(v: 6),
                dp(v: 10),
                dp(v: 6)
            )

            let chipParams =
                ALinearLayout.LayoutParams(
                    ALinearLayout.LayoutParams.WRAP_CONTENT,
                    ALinearLayout.LayoutParams.WRAP_CONTENT
                )
            chipParams.marginEnd = dp(v: 6)
            chip.layoutParams = chipParams

            let scoreLine = ATextView()
            scoreLine.setTextColor(inkColor)
            scoreLine.textSize = 12.5
            scoreLine.gravity = AGravity.START
            scoreLine.textDirection = AView.TEXT_DIRECTION_LOCALE
            scoreLine.text =
                getString(
                    R.string.minik_swish_opponent_score_line,
                    PlayerNameText.isolate(name: p.name),
                    p.score
                )

            let streakLine = ATextView()
            streakLine.setTextColor(inkColor)
            streakLine.textSize = 11.5
            streakLine.gravity = AGravity.START
            streakLine.textDirection = AView.TEXT_DIRECTION_LOCALE
            streakLine.text =
                getString(
                    R.string.minik_swish_opponent_streaks_line,
                    p.knowledgeStreak,
                    p.shootingStreak
                )

            chip.addView(scoreLine)
            chip.addView(streakLine)

            if !p.lastEvent.kotlinIsBlank && p.lastEvent != "\u{2026}" {
                let lastEventLine = ATextView()
                lastEventLine.setTextColor(inkColor)
                lastEventLine.textSize = 11.5
                lastEventLine.gravity = AGravity.START
                lastEventLine.textDirection = AView.TEXT_DIRECTION_LOCALE
                // Shown in this player's language, whatever the sender's language was.
                lastEventLine.text = LiveTurnEvent.fromWire(p.lastEvent).map { getString($0.label) } ?? p.lastEvent
                chip.addView(lastEventLine)
            }

            opponentsContainer.addView(chip)
        }
    }

    /**
     * replay=true is intentionally read-only: it opens every help page without resetting
     * the current answer/shot. The small ? button can therefore be used safely at any time.
     */
    func startTutorial(replay: Bool) {
        if !isAdded || ended || shotInProgress { return }

        tutorialActive = true
        tutorialPage =
            TutorialStep.CHOOSE_ANSWER.ordinal

        tutorialProgress =
            replay
                ? TutorialStep.FREE_PLAY.ordinal
                : TutorialStep.CHOOSE_ANSWER.ordinal

        tutorialCard.visibility = AView.VISIBLE

        updateTutorialUi()
    }

    /**
     * Unlocks the next help page when the real game action has been demonstrated.
     *
     * If the player manually pressed "back" to reread an older page, we do NOT yank
     * them forward; the new page simply becomes available via the Next button.
     */
    func unlockTutorialStep(step: TutorialStep) {
        if !tutorialActive { return }

        let newProgress = step.ordinal
        if newProgress <= tutorialProgress { return }

        let previousProgress = tutorialProgress
        tutorialProgress = newProgress

        if tutorialPage == previousProgress {
            tutorialPage = newProgress
        }

        updateTutorialUi()
    }

    func finishTutorialPermanently() {
        tutorialPreferences
            .edit()
            .putBoolean(
                TripleShotGameFragment.TUTORIAL_DONE_KEY,
                true
            )
            .apply()

        tutorialActive = false
        hideTutorialCard()
    }

    func hideTutorialCard() {
        if tutorialCard != nil {
            tutorialCard.visibility = AView.GONE
            handler.removeCallbacks(tutorialDockRefresh)
            tutorialDockEdge = nil
            // A wide screen gave the panel the side of the question card: centre the card again.
            if tutorialPlacedWide { placeTutorialCard() }
        }
    }

    /// The texts are string resources (Hebrew or English by the device language), including the "Next" label.
    func updateTutorialUi() {
        if !tutorialActive || !isAdded { return }

        tutorialCard.visibility = AView.VISIBLE

        let step =
            TutorialStep.allCases[
                tutorialPage.coerceIn(
                    0,
                    TutorialStep.allCases.count - 1
                )
            ]

        // The pages speak of the phone only when phone motion is on (game/ShootingControls, Android b0a04a9).
        let motion = sensor.motionEnabled
        let title: AStringRes
        let body: AStringRes
        switch step {
        case .CHOOSE_ANSWER: title = R.string.minik_swish_tutorial_choose_title; body = R.string.minik_swish_tutorial_choose_body
        case .AIM:
            title = R.string.minik_swish_tutorial_aim_title
            body = motion ? R.string.minik_swish_tutorial_aim_body : R.string.minik_swish_tutorial_aim_body_touch
        case .PULL_BACK:
            title = R.string.minik_swish_tutorial_pull_title
            body = motion ? R.string.minik_swish_tutorial_pull_body : R.string.minik_swish_tutorial_pull_body_touch
        case .THROW:
            title = R.string.minik_swish_tutorial_throw_title
            body = motion ? R.string.minik_swish_tutorial_throw_body : R.string.minik_swish_tutorial_throw_body_touch
        case .FREE_PLAY:
            title = R.string.minik_swish_tutorial_free_title
            body = motion ? R.string.minik_swish_tutorial_free_body : R.string.minik_swish_tutorial_free_body_touch
        }
        tutorialTitle.setText(res: title)
        tutorialBody.setText(res: body)
        tutorialBodyScroll.scrollTo(0, 0)

        tutorialPrevButton.isEnabled =
            tutorialPage > TutorialStep.CHOOSE_ANSWER.ordinal

        tutorialPrevButton.setAlpha(
            tutorialPrevButton.isEnabled ? 1 : 0.35
        )

        tutorialNextButton.isEnabled =
            tutorialPage < tutorialProgress

        tutorialNextButton.setAlpha(
            tutorialNextButton.isEnabled ? 1 : 0.35
        )

        tutorialNextButton.setText(
            res: tutorialPage >= TutorialStep.FREE_PLAY.ordinal
                ? R.string.minik_swish_tutorial_next_plain
                : R.string.minik_swish_tutorial_next
        )
        placeTutorialCard()
    }

    /// `(v * resources.displayMetrics.density).roundToInt()`: Int * Float is a Float product, then Math.round.
    func dp(v: Int) -> Int {
        return (
            v.toFloat() *
                resources.displayMetrics.density
        )
            .roundToInt()
    }

    /// Body of `override fun onDestroyView()` (Kotlin L4135 at 111205e); part 1 declares the `override` stub.
    func onDestroyView_impl() {
        handler.removeCallbacksAndMessages(nil)

        roomPlayersHandle?.remove()
        roomPlayersHandle = nil
        roomShotsHandle?.remove()
        roomShotsHandle = nil
        liveHorseHandle?.remove()
        liveHorseHandle = nil

        botOpponent?.stop()
        botOpponent = nil

        feedbackContinueAction = nil
        persistentExit = nil
        feedbackTapOverlay = nil

        if courtView != nil {
            courtView.setBotOpponentEnabled(enabled: false)
            courtView.clearLiveOpponents()
            courtView.setOnTouchListener(nil)
        }

        super.onDestroyView()
    }

    // MARK: - companion object (Kotlin L4161-4285 at 111205e)

    static let STATION_TAP_SLOP_DP = 18
    static let HORSE_MOVE_TAP_SLOP_DP = 10
    static let ARG_NAME = "name"
    static let ARG_GAME_TYPE = "game_type"
    static let ARG_MODE = "mode"
    static let ARG_CATEGORIES = "categories"
    static let ARG_TOPICS = "topics"
    static let ARG_ROOM = "room"
    static let ARG_ROOM_STARTED_AT = "room_started_at"
    static let ARG_BOT_MATCH = "bot_match"
    static let ARG_PLAYER_CHARACTER = "player_character"
    static let ARG_BOT_CHARACTER = "bot_character"
    static let ARG_SEED = "seed"
    static let ARG_BALL_LIMIT = "ball_limit"
    static let ARG_TIME_LIMIT_SECONDS = "time_limit_seconds"

    /** Above an answer spot's floor point: its letter (14dp) and a gap below the question card. */
    static let ANSWER_SPOT_LETTER_ROOM_DP = 26
    /** Between an answer spot's point and the exit button: the spot's ring and a gap. */
    static let ANSWER_SPOT_BOTTOM_GAP_DP = 14

    static let TUTORIAL_PREFS =
        "minik_swish_tutorial"

    static let TUTORIAL_DONE_KEY =
        "shooting_tutorial_completed"

    static let TUTORIAL_AIM_MOVEMENT: Float = 0.18
    static let MIN_SHOT_PULLBACK: Float = 0.24

    static let AIMING_UI_ALPHA: Float = 0
    static let UI_FADE_AIM_MS: Int64 = 170
    static let UI_FADE_SHOT_MS: Int64 = 110
    static let UI_FADE_IN_MS: Int64 = 170

    static let HORSE_BOT_THINK_DELAY_MS: Int64 = 620
    static let QUESTION_CARD_WIDTH_PERCENT: Float = 0.90
    /** Question card width on a wide screen while the tutorial panel stands beside it. */
    static let WIDE_QUESTION_CARD_WIDTH_PERCENT: Float = 0.56
    /** How often the docked tutorial panel re-checks the free space while the court's camera moves. */
    static let TUTORIAL_DOCK_REFRESH_MS: Int64 = 400
    /** Clear space between the docked tutorial panel and the player, basket, ball path or answer spots. */
    static let TUTORIAL_DOCK_GAP_DP = 10
    static let TUTORIAL_MIN_SIDE_WIDTH_DP = 220
    /** The court keeps at least this much height between the question card and the guide's panel. */
    static let TUTORIAL_MIN_COURT_DP = 230
    static let TUTORIAL_MAX_SIDE_WIDTH_DP = 360
    /** The bottom exit button (52dp tall, 20dp above the bottom edge) plus a little air. */
    static let EXIT_BUTTON_BAND_DP = 78
    /** Exit game's pink, as everywhere in the app (TripleShotControls). */
    static let EXIT_PINK = argbInt(0xffe91e63)
    /** The answers' letters: dark ink, no outline (owner 2026-12-09: sharper answers). */
    static let ANSWER_INK = AColor.rgb(16, 30, 40)
    static let HORSE_END_CELEBRATION_MS: Int64 = 2800
    static let HEBREW_ANSWER_LABELS = ["\u{5D0}", "\u{5D1}", "\u{5D2}", "\u{5D3}"]
    static let HORSE_RECENT_QUESTION_MEMORY = 8
    /** Live HORSE "someone else's turn" messages in the question card. */
    static let LIVE_HORSE_MESSAGE_SP: Float = 16.2
    /** The score bar's text (fragment_triple_shot_game.xml) and the smallest it steps down to for a long name. */
    static let HUD_TEXT_SP: Float = 12.5
    static let HUD_MIN_TEXT_SP: Float = 10
    static let BOT_COURT_SEED_SALT: Int64 = 0x424F54434F555254

    static func newInstance(
        config: TripleShotGameConfig
    ) -> TripleShotGameFragment {
        let fragment = TripleShotGameFragment()
        let arguments = ABundle()
        arguments.putString(
            ARG_NAME,
            config.playerName
        )
        arguments.putString(
            ARG_GAME_TYPE,
            config.gameType.name
        )
        arguments.putString(
            ARG_MODE,
            config.limitMode.name
        )
        arguments.putStringArrayList(
            ARG_CATEGORIES,
            config.selectedCategories.elements
                .kSortedBy { $0.ordinal }
                .map { $0.name }
        )
        // Kotlin `sorted()` (String.compareTo); topic keys are ASCII, where Swift's order is the same.
        arguments.putStringArrayList(
            ARG_TOPICS,
            config.selectedTopicKeys.elements.sorted()
        )
        arguments.putString(
            ARG_ROOM,
            config.roomId
        )
        arguments.putLong(
            ARG_ROOM_STARTED_AT,
            config.roomStartedAtMs
        )
        arguments.putBoolean(
            ARG_BOT_MATCH,
            config.botMatch
        )
        arguments.putString(
            ARG_PLAYER_CHARACTER,
            config.playerCharacterId
        )
        arguments.putString(
            ARG_BOT_CHARACTER,
            config.botCharacterId
        )
        arguments.putLong(
            ARG_SEED,
            config.seed
        )
        arguments.putInt(
            ARG_BALL_LIMIT,
            config.ballLimit
        )
        arguments.putInt(
            ARG_TIME_LIMIT_SECONDS,
            config.timeLimitSeconds
        )
        fragment.arguments = arguments
        return fragment
    }
}

// MARK: - Part 2 helpers (iOS)

/// Kotlin `MutableSet<String>.add(e)` / `clear()` on part 1's `seenLiveShotIds` (Kotlin `mutableSetOf`, used for
/// membership only): the same calls work whether part 1 holds it as a Swift `Set` or as a `KLinkedSet`.
private func game2SetAdd(_ set: inout Set<String>, _ element: String) -> Bool { return set.insert(element).inserted }
private func game2SetAdd(_ set: inout KLinkedSet<String>, _ element: String) -> Bool { return set.add(element) }
private func game2SetClear(_ set: inout Set<String>) { set.removeAll() }
private func game2SetClear(_ set: inout KLinkedSet<String>) { set.clear() }
