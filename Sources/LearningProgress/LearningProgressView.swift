import SwiftUI

/// The films a learner finished, of all (Android LearningScreen.filmsDone over CinemaLibrary). The hub sets it in the
/// Plus apps (MinikActivityHubView.installLearningProgressFilms); unset, Feelings & sequence says "not practised yet".
@MainActor
enum LearningProgressFilms {
    static var progress: (@MainActor (ChildProfileLearner) -> (done: Int, total: Int))?
}

/// Everything the screen shows for one learner.
struct LearningScreenData {
    let learner: ChildProfileLearner
    let name: String?
    let profile: LearningProfile
    let practice: LearningPracticeSummary
    let areas: [LearningAreaSummary]
    let recommendations: [LearningRecommendation]
    let advice: LearningAdviceState
    let filmsDone: Int
    let films: Int
    let learnsHebrew: Bool
}

/// Learning Progress (מעקב התקדמות), Minik Plus, behind the grown-up check (Android LearningProgressDialog, 856ec95
/// and 1013d4b): per child, "What to practise?" (up to three suggestions from the child's own answers, each opening
/// its game), accuracy and daily practice time, and the area cards; a card opens its details. The second tab opens
/// the existing charts for the same child. Nothing here is made up: an area without enough answers says so.
@MainActor
struct LearningProgressView: View {
    let configuration: ProductConfiguration
    @ObservedObject var childProfiles: ChildProfileStore
    /// The learning language in use (the playing child's).
    let learnedLanguage: LanguageIdentifier
    let onPractice: (LearningPracticeRequest) -> Void
    let onClose: () -> Void
    /// QA captures only (LearningProgressQAScene): the learner shown first, an area's details open (with a letter
    /// chosen), the question before practising as another child, or the charts tab.
    var initialLearner: ChildProfileLearner?
    var qaArea: LearningArea?
    var qaItem: String?
    var qaSwitch = false
    var qaCharts = false
    /// QA captures only: the area's details open scrolled to "Areas to practice".
    var qaPatterns = false

    @Environment(\.interfaceLocaleID) private var locale
    @State private var qaApplied = false
    @State private var shown: ChildProfileLearner?
    @State private var data: LearningScreenData?
    @State private var openArea: LearningArea?
    @State private var chartsAreOpen = false
    @State private var pendingSwitch: LearningSwitchRequest?

    private var englishOnly: Bool { configuration.variant == .minikPlusEnglish }
    private var texts: LearningTexts { LearningTexts(locale: locale, englishOnly: englishOnly) }

    var body: some View {
        GeometryReader { proxy in
            let metrics = LearningProgressMetrics(tablet: min(proxy.size.width, proxy.size.height) >= 600)
            ZStack {
                mainPanel(metrics)
                    .frame(width: min(proxy.size.width * 0.96, metrics.maxWidth))
                    .frame(height: max(1, min(proxy.size.height * 0.95, proxy.size.height - 16)))
                if let area = openArea, let data {
                    LearningAreaView(
                        area: area,
                        data: data,
                        englishOnly: englishOnly,
                        metrics: metrics,
                        onPractise: { practise($0, in: data) },
                        onBack: { openArea = nil },
                        initialItem: area == qaArea ? qaItem : nil,
                        scrollsToPatterns: area == qaArea && qaPatterns
                    )
                    .frame(width: min(proxy.size.width * 0.96, metrics.maxWidth))
                    .frame(height: max(1, min(proxy.size.height * 0.95, proxy.size.height - 16)))
                    .transition(.opacity)
                    .zIndex(1)
                }
                if let request = pendingSwitch {
                    LearningSwitchDialog(
                        request: request,
                        metrics: metrics,
                        onCancel: { pendingSwitch = nil },
                        onContinue: {
                            pendingSwitch = nil
                            onPractice(request.practice)
                        }
                    )
                    .zIndex(2)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .background { MinikSkyBackground() }
        .overlay {
            if chartsAreOpen {
                ProgressStatisticsView(model: chartsModel, onBack: { chartsAreOpen = false })
                    .transition(.opacity)
            }
        }
        .task(id: shownLearner) { await load(shownLearner) }
        .onAppear {
            if shown == nil { shown = initialLearner ?? startingLearner }
            if qaCharts { chartsAreOpen = true }
        }
    }

    // MARK: The child picker: names only

    /// The children in their order; the child playing without a name only while no child is chosen.
    private var entries: [ChildProfileLearner] {
        let children = childProfiles.children.map { ChildProfileLearner.child($0.id) }
        if childProfiles.activeLearner == .guest || children.isEmpty { return [.guest] + children }
        return children
    }

    private var startingLearner: ChildProfileLearner {
        entries.contains(childProfiles.activeLearner) ? childProfiles.activeLearner : (entries.first ?? .guest)
    }

    private var shownLearner: ChildProfileLearner { shown ?? startingLearner }

    private func name(of learner: ChildProfileLearner) -> String? {
        guard case .child(let id) = learner else { return nil }
        return childProfiles.children.first { $0.id == id }?.name
    }

    private func step(_ by: Int) {
        let list = entries
        guard list.count > 1 else { return }
        let index = list.firstIndex(of: shownLearner) ?? 0
        shown = list[(index + by + list.count) % list.count]
        openArea = nil
    }

    // MARK: Reading the learner's record

    private func learnsHebrew(_ learner: ChildProfileLearner) -> Bool {
        if englishOnly { return false }
        if learner == childProfiles.activeLearner {
            return (configuration.fixedLearnedLanguage ?? learnedLanguage) == .hebrew
        }
        let key = ChildProfileStoredKey.learnedLanguage(for: configuration.variant).name
        return LearningLanguageProgress.learnsHebrew(
            storedLanguage: childProfiles.storedValue(key, of: learner) as? String,
            userDefaults: .standard,
            product: configuration.variant
        )
    }

    private func load(_ learner: ChildProfileLearner) async {
        let snapshot = await LearningRecorder.store.snapshot(childID: LearningRecorder.childID(for: learner))
        guard learner == shownLearner else { return }
        let profile = snapshot.0
        let films = LearningProgressFilms.progress?(learner) ?? (done: 0, total: 0)
        let judged = LearningScreen.judgedAreas(englishOnly: englishOnly)
        let recommendations = LearningRules.recommendations(profile, areas: judged)
        data = LearningScreenData(
            learner: learner,
            name: name(of: learner),
            profile: profile,
            practice: LearningScreen.practiceSummary(days: snapshot.1, since: LearningScreen.since(now: Date())),
            areas: judged.map { LearningRules.summary(profile, $0) },
            recommendations: recommendations,
            advice: LearningScreen.adviceState(profile, areas: judged, recommendations: recommendations),
            filmsDone: films.done,
            films: films.total,
            learnsHebrew: learnsHebrew(learner)
        )
        if !qaApplied, let data {
            qaApplied = true
            if let qaArea { openArea = qaArea }
            if qaSwitch, let first = data.recommendations.first { practise(first, in: data) }
        }
    }

    /// The charts tab: the same learner's charts (another child's are read where ChildProfileStore keeps them).
    private var chartsModel: EducationalProgressReadModel {
        let data = childProfiles.storedValue("minik.activity-progress.v1", of: shownLearner) as? Data
        let snapshot = data.flatMap { try? LocalProgressRepository.snapshot(from: $0) } ?? ProgressSnapshot()
        return EducationalProgressReadModelBuilder.make(snapshot: snapshot, product: configuration.variant, mathLevelState: nil)
    }

    // MARK: Practice: the suggestion's game, for its child, in its language

    private func practise(_ rec: LearningRecommendation, in data: LearningScreenData) {
        let lang = LearningScreen.needsLanguage(rec.game) && !englishOnly ? rec.lang : nil
        // Catch the Letters, the Magic Lab and the Toy Store open a focused round; the other games open as usual.
        let request = LearningPracticeRequest(
            learner: data.learner,
            language: lang.map { LanguageIdentifier(rawValue: $0) },
            game: rec.game,
            focus: LearningFocus.of(rec, profile: data.profile)
        )
        let otherChild = data.learner != childProfiles.activeLearner
        let otherLanguage = lang != nil && (lang == "he") != data.learnsHebrew
        guard otherChild || otherLanguage else {
            onPractice(request)
            return
        }
        var lines: [String] = []
        if otherChild { lines.append(texts.text("switch_child", data.name ?? texts.text("guest"))) }
        if otherLanguage { lines.append(texts.text("switch_language", texts.text(lang == "he" ? "hebrew" : "english"))) }
        pendingSwitch = LearningSwitchRequest(
            title: data.name ?? texts.text("title"),
            message: lines.joined(separator: "\n"),
            practice: request
        )
    }

    // MARK: Drawing

    private func mainPanel(_ m: LearningProgressMetrics) -> some View {
        VStack(spacing: 0) {
            header(m)
            picker(m)
                .padding(.top, 8)
            ScrollView {
                content(m)
                    .padding(.bottom, 4)
            }
            .scrollIndicators(.hidden)
            .padding(.top, m.gap)
            tabs(m)
                .padding(.top, m.gap)
        }
        .padding(.horizontal, m.pad)
        .padding(.top, 10)
        .padding(.bottom, m.pad)
        .background { LearningDialogBackground() }
    }

    /// Minik at the start, the title and its subtitle in the middle, the close X at the end.
    private func header(_ m: LearningProgressMetrics) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 6) {
                LearningIconView(icon: .chart)
                    .frame(width: m.titleIcon, height: m.titleIcon)
                Text(verbatim: texts.text("title"))
                    .font(MinikPretty.titleFont(m.title))
                    .foregroundStyle(MinikPretty.navy)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(verbatim: texts.text("subtitle"))
                .font(.system(size: m.subtitle))
                .foregroundStyle(LearningTexts.subtitle)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, m.minik)
        .padding(.trailing, 38)
        .frame(maxWidth: .infinity, minHeight: m.minik)
        .overlay(alignment: .leading) {
            MinikArtworkImage(name: englishOnly ? "minik_pretty_menu_cat_abc_book" : "minik_pretty_menu_cat_hebrew_book")
                .frame(width: m.minik, height: m.minik)
        }
        .overlay(alignment: .topTrailing) {
            LearningCloseButton(label: locale.text("Close"), action: onClose)
                .frame(width: 38, height: 38)
        }
    }

    /// bg_lp_pill: the previous and next arrows around the name; the name's letters in the pill's middle.
    private func picker(_ m: LearningProgressMetrics) -> some View {
        let name = name(of: shownLearner) ?? texts.text("guest")
        let many = entries.count > 1
        return HStack(spacing: 0) {
            arrow(previous: true, enabled: many)
            Text(verbatim: name)
                .font(MinikPretty.titleFont(m.childName))
                .foregroundStyle(MinikPretty.navy)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .offset(y: MinikPretty.inkCenterOffset(name, fontSize: m.childName))
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            arrow(previous: false, enabled: many)
        }
        .padding(.horizontal, 4)
        .frame(height: m.pickerHeight)
        .background {
            Capsule(style: .continuous)
                .fill(Color.white)
                .overlay { Capsule(style: .continuous).strokeBorder(MinikPretty.color(0xDCD2FF), lineWidth: 2) }
        }
    }

    private func arrow(previous: Bool, enabled: Bool) -> some View {
        Button { step(previous ? -1 : 1) } label: {
            LearningIconView(icon: .chevron)
                .rotationEffect(.degrees(previous ? 180 : 0))
                .padding(8)
                .frame(width: 40)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0)
        .disabled(!enabled)
        .accessibilityHidden(!enabled)
        .accessibilityLabel(Text(verbatim: texts.text(previous ? "previous" : "next")))
    }

    @ViewBuilder
    private func content(_ m: LearningProgressMetrics) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            advice(m)
            HStack(spacing: m.gap) {
                statCard(
                    m, icon: .target, label: texts.text("accuracy"),
                    value: data?.practice.accuracy.map { texts.percent($0) },
                    valueColor: MinikPretty.color(0x2E9E57), empty: texts.text("no_data_yet"),
                    note: texts.text("accuracy_note", texts.number(LearningConfig.default.statsDays))
                )
                statCard(
                    m, icon: .timer, label: texts.text("time"),
                    value: data?.practice.minutesPerDay.map { texts.text("minutes", texts.number($0)) },
                    valueColor: MinikPretty.color(0x2B7FD0), empty: texts.text("no_games_yet"),
                    note: texts.text("time_note", texts.number(LearningConfig.default.statsDays))
                )
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, m.gap)
            Text(verbatim: texts.text("areas_title"))
                .font(MinikPretty.titleFont(m.sectionTitle))
                .foregroundStyle(MinikPretty.navy)
                .padding(.leading, 4)
                .padding(.top, m.gap)
                .accessibilityAddTraits(.isHeader)
            areaCards(m)
        }
    }

    // "What to practise?" first, right under the picker.
    private func advice(_ m: LearningProgressMetrics) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                MinikArtworkImage(name: "learning_progress_icon_thinking")
                    .frame(width: m.adviceIconWidth, height: m.adviceIconHeight)
                Text(verbatim: texts.text("advice_title"))
                    .font(MinikPretty.titleFont(m.sectionTitle))
                    .foregroundStyle(MinikPretty.navy)
                    .accessibilityAddTraits(.isHeader)
            }
            if let data {
                switch data.advice {
                case .recommendations:
                    ForEach(Array(data.recommendations.enumerated()), id: \.offset) { _, rec in
                        recommendationRow(rec, data: data, m: m)
                            .padding(.top, 6)
                    }
                case .allGood:
                    adviceText(texts.text("all_good"), m)
                case .learningTheChild:
                    adviceText(data.name.map { texts.text("learning_child", $0) } ?? texts.text("learning_short"), m)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background { LearningAdviceBackground() }
    }

    private func adviceText(_ text: String, _ m: LearningProgressMetrics) -> some View {
        Text(verbatim: text)
            .font(.system(size: m.body))
            .foregroundStyle(MinikPretty.navy)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background { LearningRowBackground() }
            .padding(.top, 6)
    }

    private func recommendationRow(_ rec: LearningRecommendation, data: LearningScreenData, m: LearningProgressMetrics)
        -> some View {
        let title = texts.titleOf(rec)
        return HStack(spacing: 0) {
            LearningAreaIconView(asset: texts.iconOf(rec.area, skill: rec.skill))
                .frame(width: m.recIconWidth, height: m.recIconHeight)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(MinikPretty.titleFont(m.recTitle))
                    .foregroundStyle(MinikPretty.navy)
                    .lineLimit(2)
                Text(verbatim: texts.detailOf(rec))
                    .font(.system(size: m.recDetail))
                    .foregroundStyle(LearningTexts.subtitle)
                    .lineLimit(3)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 8)
            .padding(.trailing, 6)
            LearningPractiseButton(metrics: m, accessibilityName: title) { practise(rec, in: data) }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(minHeight: 52)
        .background { LearningRowBackground() }
    }

    private func statCard(
        _ m: LearningProgressMetrics, icon: LearningIcon, label: String, value: String?, valueColor: Color,
        empty: String, note: String
    ) -> some View {
        HStack(spacing: 6) {
            LearningIconView(icon: icon)
                .frame(width: m.statIcon, height: m.statIcon)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: label)
                    .font(MinikPretty.titleFont(m.statLabel))
                    .foregroundStyle(MinikPretty.navy)
                    .lineLimit(2)
                if let value {
                    Text(verbatim: value)
                        .font(MinikPretty.titleFont(m.statValue))
                        .foregroundStyle(valueColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                } else {
                    // "Noch keine Antworten" needs two lines on a phone.
                    Text(verbatim: empty)
                        .font(MinikPretty.titleFont(m.areaValueSmall))
                        .foregroundStyle(LearningTexts.grey)
                        .lineLimit(2)
                }
                Text(verbatim: note)
                    .font(.system(size: m.note))
                    .foregroundStyle(LearningTexts.greyDark)
                    .lineLimit(2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { LearningCardBackground() }
        .accessibilityElement(children: .combine)
    }

    // The area cards, two per row; an odd card keeps its half width.
    private func areaCards(_ m: LearningProgressMetrics) -> some View {
        let areas = LearningScreen.areas(englishOnly: englishOnly)
        let rows = stride(from: 0, to: areas.count, by: 2).map { Array(areas[$0 ..< min($0 + 2, areas.count)]) }
        return VStack(spacing: m.gap) {
            ForEach(rows, id: \.self) { pair in
                HStack(spacing: m.gap) {
                    ForEach(pair, id: \.self) { area in
                        areaCard(area, m)
                    }
                    if pair.count == 1 {
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, m.gap)
    }

    private func areaCard(_ area: LearningArea, _ m: LearningProgressMetrics) -> some View {
        let look = areaLook(area)
        return Button {
            if data != nil { openArea = area }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Text(verbatim: texts.areaName(area))
                        .font(MinikPretty.titleFont(m.areaName))
                        .foregroundStyle(MinikPretty.navy)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    LearningAreaIconView(asset: texts.areaIcon(area))
                        .frame(width: m.areaIconWidth, height: m.areaIconHeight)
                }
                HStack(spacing: 2) {
                    Text(verbatim: look.value)
                        .font(MinikPretty.titleFont(look.valueSize(m)))
                        .foregroundStyle(look.valueColor)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    LearningIconView(icon: .chevron)
                        .frame(width: 16, height: 16)
                }
                .padding(.top, 4)
                LearningBar(fraction: look.fraction, color: look.barColor)
                    .frame(height: m.bar)
                    .padding(.top, 5)
                if let state = look.state {
                    Text(verbatim: state)
                        .font(MinikPretty.titleFont(m.areaState))
                        .foregroundStyle(look.stateColor)
                        .lineLimit(2)
                        .padding(.top, 4)
                }
                if let trend = look.trend {
                    Text(verbatim: trend)
                        .font(.system(size: m.note))
                        .foregroundStyle(LearningTexts.greyDark)
                        .lineLimit(2)
                        .padding(.top, 2)
                }
                Spacer(minLength: 0)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 10)
            .padding(.top, 8)
            .padding(.bottom, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background { LearningCardBackground() }
            .contentShape(Rectangle())
        }
        .buttonStyle(MinikPretty.PressScaleStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: ([texts.areaName(area), look.value] + [look.state, look.trend].compactMap { $0 })
            .joined(separator: ". ")))
        .accessibilityHint(Text(verbatim: texts.text("detail_open")))
        .accessibilityAddTraits(.isButton)
    }

    private struct AreaLook {
        var value: String
        var small: Bool
        var valueColor: Color
        var fraction: Double
        var barColor: Color
        var state: String?
        var stateColor: Color
        var trend: String?

        func valueSize(_ m: LearningProgressMetrics) -> CGFloat { small ? m.areaValueSmall : m.areaValue }
    }

    private func areaLook(_ area: LearningArea) -> AreaLook {
        let notPractised = AreaLook(
            value: texts.text("not_practised"), small: true, valueColor: LearningTexts.grey, fraction: 0,
            barColor: LearningTexts.grey, state: nil, stateColor: LearningTexts.grey, trend: nil
        )
        guard let data else { return notPractised }
        if area == .feelings {
            // Feelings & sequence: what was done, no percent.
            guard data.filmsDone > 0, data.films > 0 else { return notPractised }
            return AreaLook(
                value: texts.text("films", texts.number(data.filmsDone), texts.number(data.films)), small: true,
                valueColor: LearningTexts.purpleText, fraction: Double(data.filmsDone) / Double(data.films),
                barColor: MinikPretty.color(0xB59CF7), state: texts.text("films_note"),
                stateColor: LearningTexts.greyDark, trend: nil
            )
        }
        guard let summary = data.areas.first(where: { $0.area == area }) else { return notPractised }
        let judgement = summary.judgement
        guard summary.practised, judgement.mastery != .notEnough, let percent = judgement.percent else {
            var look = notPractised
            if summary.practised { look.value = texts.text("state_not_enough") }
            return look
        }
        return AreaLook(
            value: texts.percent(percent), small: false, valueColor: LearningTexts.textColor(judgement.mastery),
            fraction: Double(percent) / 100, barColor: LearningTexts.color(judgement.mastery),
            state: texts.stateName(judgement.mastery), stateColor: LearningTexts.textColor(judgement.mastery),
            trend: summary.trend.map { texts.text("trend", texts.percent($0.firstPercent), texts.percent($0.nowPercent)) }
        )
    }

    /// The tabs: this screen, and the existing charts (סקירת התקדמות) of the same learner.
    private func tabs(_ m: LearningProgressMetrics) -> some View {
        let profileTab = texts.text("tab_profile")
        let chartsTab = texts.text("stats_main_title")
        return HStack(spacing: m.gap) {
            MinikInkCenteredText(profileTab, fontSize: m.tabText)
                .font(MinikPretty.titleFont(m.tabText))
                .foregroundStyle(Color.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(LinearGradient(
                            colors: [MinikPretty.color(0x7B61E8), MinikPretty.color(0x9B83F5)],
                            startPoint: .leading, endPoint: .trailing
                        ))
                }
                .accessibilityAddTraits([.isSelected, .isHeader])
            Button { chartsAreOpen = true } label: {
                MinikInkCenteredText(chartsTab, fontSize: m.tabText)
                    .font(MinikPretty.titleFont(m.tabText))
                    .foregroundStyle(LearningTexts.purpleText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.white)
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(MinikPretty.color(0xDCD2FF), lineWidth: 1.5)
                            }
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(MinikPretty.PressScaleStyle())
        }
        .frame(height: m.tabHeight)
    }
}

/// Before practising as another child, or in the other learning language: the parents agree (Android
/// LearningSwitchDialog).
struct LearningSwitchRequest: Hashable {
    let title: String
    let message: String
    let practice: LearningPracticeRequest
}

@MainActor
struct LearningSwitchDialog: View {
    let request: LearningSwitchRequest
    let metrics: LearningProgressMetrics
    let onCancel: () -> Void
    let onContinue: () -> Void
    @Environment(\.interfaceLocaleID) private var locale

    var body: some View {
        let texts = LearningTexts(locale: locale, englishOnly: false)
        let titleSize: CGFloat = metrics.tablet ? 30 : 24
        let textSize: CGFloat = metrics.tablet ? 21 : 17
        let buttonSize: CGFloat = metrics.tablet ? 22 : 19
        ZStack {
            Color.black.opacity(0.32).ignoresSafeArea()
                .onTapGesture(perform: onCancel)
            VStack(spacing: 0) {
                Text(verbatim: request.title)
                    .font(MinikPretty.titleFont(titleSize))
                    .foregroundStyle(MinikPretty.navy)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: request.message)
                    .font(.system(size: textSize))
                    .foregroundStyle(MinikPretty.color(0x222222))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 14)
                HStack(spacing: 16) {
                    Button(action: onCancel) {
                        MinikInkCenteredText(texts.text("cancel"), fontSize: buttonSize)
                            .padding(.horizontal, 20)
                    }
                    .buttonStyle(MinikPretty.HeroButtonStyle(
                        look: MinikPretty.PillLook.white, fontSize: buttonSize, minHeight: metrics.tablet ? 60 : 50
                    ))
                    Button(action: onContinue) {
                        MinikInkCenteredText(texts.text("continue_text"), fontSize: buttonSize)
                            .padding(.horizontal, 20)
                    }
                    .buttonStyle(MinikPretty.HeroButtonStyle(
                        look: MinikPretty.PillLook.yellow, fontSize: buttonSize, minHeight: metrics.tablet ? 60 : 50
                    ))
                }
                .padding(.top, 20)
            }
            .padding(metrics.tablet ? 28 : 22)
            .frame(maxWidth: metrics.tablet ? 520 : 400)
            .background { LearningDialogBackground() }
            .padding(.horizontal, 16)
            .accessibilityAddTraits(.isModal)
        }
    }
}
