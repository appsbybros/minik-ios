import SwiftUI

/// Learning Progress: one area's details, opened by tapping its card (Android LearningAreaDialog, 1013d4b), over the
/// main screen and behind the same grown-up check. Per item, the four soft states (grey when there is not enough to
/// go on, never a made-up number); the letters board for Letters and English; the activities; the mix-ups the games
/// saw, worded about the games; and the trend. Feelings & sequence shows what was done, with no score.
@MainActor
struct LearningAreaView: View {
    let area: LearningArea
    let data: LearningScreenData
    let englishOnly: Bool
    let metrics: LearningProgressMetrics
    let onPractise: (LearningRecommendation) -> Void
    let onBack: () -> Void
    /// QA captures only: the letter of the board chosen at first.
    var initialItem: String?
    /// QA captures only: open scrolled to "Areas to practice" (the mix-ups the games saw).
    var scrollsToPatterns = false

    @Environment(\.interfaceLocaleID) private var locale
    /// The tapped item and its activity (nil: a letter of the board); one card at a time on the screen.
    @State private var selected: LearningSelection?

    private struct LearningSelection: Hashable {
        let item: String
        let skill: String?
    }

    private var texts: LearningTexts { LearningTexts(locale: locale, englishOnly: englishOnly) }
    private var m: LearningProgressMetrics { metrics }
    private static let patternsID = "learning-progress.patterns"

    var body: some View {
        let details = LearningDetails.details(data.profile, area: area, englishOnly: englishOnly)
        return VStack(spacing: 0) {
            header
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if area == .feelings {
                            feelings(details)
                        } else {
                            areaContent(details)
                        }
                    }
                    .padding(.bottom, 8)
                }
                .scrollIndicators(.hidden)
                .padding(.top, 6)
                .onAppear {
                    guard scrollsToPatterns else { return }
                    DispatchQueue.main.async { reader.scrollTo(Self.patternsID, anchor: .top) }
                }
            }
        }
        .padding(.horizontal, m.pad)
        .padding(.top, 10)
        .padding(.bottom, m.pad)
        .background { LearningDialogBackground() }
        .onAppear {
            if let initialItem, selected == nil { selected = LearningSelection(item: initialItem, skill: nil) }
        }
    }

    // MARK: Header: back, the area's icon and name, the child

    private var header: some View {
        VStack(spacing: 3) {
            HStack(spacing: 6) {
                LearningAreaIconView(asset: texts.areaIcon(area))
                    .frame(width: m.areaIconWidth, height: m.areaIconHeight)
                Text(verbatim: texts.areaName(area))
                    .font(MinikPretty.titleFont(m.title))
                    .foregroundStyle(MinikPretty.navy)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(verbatim: data.name ?? texts.text("guest"))
                .font(.system(size: m.subtitle))
                .foregroundStyle(LearningTexts.subtitle)
                .lineLimit(1)
        }
        .padding(.horizontal, 44)
        .frame(maxWidth: .infinity, minHeight: 44)
        .overlay(alignment: .leading) {
            Button(action: onBack) {
                LearningIconView(icon: .chevron)
                    .rotationEffect(.degrees(180))
                    .padding(9)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: texts.text("detail_back")))
        }
    }

    // MARK: An area

    @ViewBuilder
    private func areaContent(_ details: LearningAreaDetails) -> some View {
        summaryCard(details)
        legend
            .padding(.top, 10)
        if !details.board.isEmpty {
            sectionTitle(texts.text("detail_board"))
            Text(verbatim: texts.text("detail_tap_letter"))
                .font(.system(size: m.note))
                .foregroundStyle(LearningTexts.greyDark)
                .padding(.top, 2)
            board(details.board)
                .padding(.top, 6)
            itemCardIfSelected(skill: nil)
        }
        if !details.skills.isEmpty {
            sectionTitle(texts.text("detail_activities"))
            ForEach(details.skills, id: \.skill) { state in
                skillRow(name: texts.skillName(state.skill), judgement: state.judgement, answers: state.answers, compact: false)
                    .padding(.top, 8)
                if !state.items.isEmpty {
                    LearningFlowLayout(spacing: 6) {
                        ForEach(state.items, id: \.item) { cell in
                            chip(cell, skill: state.skill, square: false)
                        }
                    }
                    .padding(.top, 6)
                    itemCardIfSelected(skill: state.skill)
                }
            }
        }
        if area == .reading && details.voiceAll > 0 {
            rowText(texts.text("detail_voice", texts.number(details.voiceHelped), texts.number(details.voiceAll)))
                .padding(.top, 8)
        }
        if area == .words && details.skills.contains(where: { LearningDetails.wordSkills.contains($0.skill) }) {
            sectionTitle(texts.text("detail_words_mistakes"))
            if details.repeatedWords.isEmpty {
                rowText(texts.text("detail_no_words")).padding(.top, 6)
            } else {
                LearningFlowLayout(spacing: 6) {
                    ForEach(details.repeatedWords, id: \.word) { entry in
                        LearningChip(
                            text: entry.word, fontSize: m.chipText, mastery: .strengthen, square: false, selected: false
                        )
                    }
                }
                .padding(.top, 6)
            }
        }
        if !details.skills.isEmpty {
            let patterns = details.patterns.filter { texts.hasPatterns($0.item.skill) }
            sectionTitle(texts.text("detail_patterns"))
                .id(Self.patternsID)
            if patterns.isEmpty {
                rowText(texts.text("detail_no_patterns")).padding(.top, 6)
            }
            ForEach(Array(patterns.enumerated()), id: \.offset) { _, pattern in
                rowText(texts.pattern(pattern)).padding(.top, 6)
            }
        }
    }

    /// The area's percent and state, its bar, and the trend ("At first 60%, now 85%"), or why there is none yet.
    private func summaryCard(_ details: LearningAreaDetails) -> some View {
        let judgement = details.judgement
        let practised = !details.skills.isEmpty
        let shown = practised && judgement.mastery != .notEnough && judgement.percent != nil
        let percent = judgement.percent ?? 0
        let value = shown ? texts.percent(percent) : texts.text(practised ? "state_not_enough" : "not_practised")
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Text(verbatim: value)
                    .font(MinikPretty.titleFont(shown ? m.areaValue : m.areaValueSmall))
                    .foregroundStyle(shown ? LearningTexts.textColor(judgement.mastery) : LearningTexts.grey)
                if shown {
                    Text(verbatim: texts.stateName(judgement.mastery))
                        .font(MinikPretty.titleFont(m.areaState))
                        .foregroundStyle(LearningTexts.textColor(judgement.mastery))
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Spacer(minLength: 0)
                }
            }
            LearningBar(fraction: shown ? Double(percent) / 100 : 0, color: LearningTexts.color(judgement.mastery))
                .frame(height: m.bar)
                .padding(.top, 6)
            if practised {
                HStack(spacing: 6) {
                    LearningIconView(icon: .chart)
                        .frame(width: 18, height: 18)
                    Text(verbatim: details.trend.map {
                        "\(texts.text("detail_trend")): "
                            + texts.text("trend", texts.percent($0.firstPercent), texts.percent($0.nowPercent))
                    } ?? texts.text("detail_trend_later"))
                    .font(.system(size: m.recDetail))
                    .foregroundStyle(LearningTexts.greyDark)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, 8)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background { LearningCardBackground() }
        .accessibilityElement(children: .combine)
    }

    /// The four states and their colours, two to a row.
    private var legend: some View {
        VStack(spacing: 4) {
            ForEach([[LearningMastery.good, .learning], [.strengthen, .notEnough]], id: \.self) { pair in
                HStack(spacing: 0) {
                    ForEach(pair, id: \.self) { mastery in
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(LearningTexts.softColor(mastery))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .strokeBorder(LearningTexts.color(mastery), lineWidth: 1.5)
                                }
                                .frame(width: 14, height: 14)
                            Text(verbatim: texts.stateName(mastery))
                                .font(MinikPretty.titleFont(m.note * 1.1))
                                .foregroundStyle(LearningTexts.textColor(mastery))
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    // MARK: The letters board and the items

    private func board(_ cells: [LearningItemState]) -> some View {
        // The alphabet in its own direction, whatever the screen's: א on the right, A on the left.
        let hebrew = cells.first.map { $0.item.unicodeScalars.first.map { $0.value >= 0x05D0 && $0.value <= 0x05EA } ?? false } ?? false
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: m.boardCell), spacing: 6)], spacing: 6) {
            ForEach(cells, id: \.item) { cell in
                chip(cell, skill: nil, square: true)
                    .environment(\.layoutDirection, locale.layoutDirection)
            }
        }
        .environment(\.layoutDirection, hebrew ? .rightToLeft : .leftToRight)
    }

    private func chip(_ cell: LearningItemState, skill: String?, square: Bool) -> some View {
        let text = skill == nil ? texts.boardLetter(cell.item) : texts.label(skill: skill!, item: cell.item)
        let spoken = skill == nil ? texts.letter(cell.item) : text
        let selection = LearningSelection(item: cell.item, skill: skill)
        return Button {
            selected = selected == selection ? nil : selection
        } label: {
            LearningChip(
                text: text,
                fontSize: square ? m.areaValueSmall * 1.35 : m.chipText,
                mastery: cell.judgement.mastery,
                square: square,
                selected: selected == selection
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(spoken). \(texts.stateName(cell.judgement.mastery))"))
        .accessibilityAddTraits(selected == selection ? .isSelected : [])
    }

    @ViewBuilder
    private func itemCardIfSelected(skill: String?) -> some View {
        if let selected, selected.skill == skill {
            itemCard(LearningDetails.item(data.profile, area: area, item: selected.item, skill: skill), skill: skill)
                .padding(.top, 8)
        }
    }

    /// A tapped item: tries, right the first time, per activity, its mix-ups, and a Practice button for its game.
    private func itemCard(_ detail: LearningItemDetail, skill: String?) -> some View {
        let name = skill == nil ? texts.letter(detail.item) : texts.label(skill: skill!, item: detail.item)
        let mastery = detail.judgement.mastery
        let firstTry = detail.judgement.percent.map { texts.percent($0) } ?? texts.text("state_not_enough")
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Text(verbatim: name)
                    .font(MinikPretty.titleFont(skill == nil ? m.itemBig : m.areaValue))
                    .foregroundStyle(MinikPretty.navy)
                Text(verbatim: detail.tries == 0 ? texts.text("not_practised") : texts.stateName(mastery))
                    .font(MinikPretty.titleFont(m.areaState * 1.1))
                    .foregroundStyle(LearningTexts.textColor(mastery))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if detail.tries > 0 {
                small(texts.text("detail_tries", texts.number(detail.tries)) + "   ·   " + texts.text("detail_first_try", firstTry))
                    .padding(.top, 6)
                if detail.bySkill.count > 1 || skill == nil {
                    ForEach(detail.bySkill, id: \.skill) { entry in
                        skillRow(name: texts.skillName(entry.skill), judgement: entry.judgement, answers: nil, compact: true)
                            .padding(.top, 6)
                    }
                }
                ForEach(Array(detail.patterns.filter { texts.hasPatterns($0.item.skill) }.prefix(2).enumerated()), id: \.offset) {
                    _, pattern in
                    small(texts.pattern(pattern)).padding(.top, 6)
                }
                if let practice = detail.practice {
                    HStack {
                        Spacer(minLength: 0)
                        LearningPractiseButton(metrics: m, accessibilityName: name) { onPractise(practice) }
                    }
                    .padding(.top, 8)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background { LearningRowBackground() }
    }

    /// An activity: its name, its percent or "not enough information" in grey, a bar, and how many answers.
    private func skillRow(name: String, judgement: LearningJudgement, answers: Int?, compact: Bool) -> some View {
        let shown = judgement.mastery != .notEnough && judgement.percent != nil
        let row = VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(verbatim: name)
                    .font(MinikPretty.titleFont(compact ? m.recDetail : m.recTitle))
                    .foregroundStyle(MinikPretty.navy)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if shown {
                    Text(verbatim: texts.percent(judgement.percent ?? 0))
                        .font(MinikPretty.titleFont(compact ? m.recTitle : m.areaName))
                        .foregroundStyle(LearningTexts.textColor(judgement.mastery))
                } else {
                    Text(verbatim: texts.text("state_not_enough"))
                        .font(MinikPretty.titleFont(m.note))
                        .foregroundStyle(LearningTexts.grey)
                }
            }
            LearningBar(
                fraction: shown ? Double(judgement.percent ?? 0) / 100 : 0, color: LearningTexts.color(judgement.mastery)
            )
            .frame(height: compact ? 5 : 6)
            .padding(.top, 4)
            if let answers {
                small(texts.text("detail_tries", texts.number(answers)))
                    .padding(.top, 3)
            }
        }
        return Group {
            if compact {
                row
            } else {
                row.padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background { LearningRowBackground() }
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Feelings & sequence: what was done, without a score

    private func feelings(_ details: LearningAreaDetails) -> some View {
        let lines = [
            data.films > 0 ? texts.text("films", texts.number(data.filmsDone), texts.number(data.films)) : nil,
            texts.text("detail_feelings_count", texts.number(details.feelingAnswers)),
            texts.text("detail_stories_count", texts.number(details.stories))
        ].compactMap { $0 }
        return VStack(alignment: .leading, spacing: 0) {
            small(texts.text("detail_no_score"))
            ForEach(lines, id: \.self) { line in
                Text(verbatim: line)
                    .font(MinikPretty.titleFont(m.recTitle))
                    .foregroundStyle(LearningTexts.purpleText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background { LearningCardBackground() }
    }

    // MARK: Small pieces

    private func sectionTitle(_ text: String) -> some View {
        Text(verbatim: text)
            .font(MinikPretty.titleFont(m.sectionTitle))
            .foregroundStyle(MinikPretty.navy)
            .padding(.top, 14)
            .accessibilityAddTraits(.isHeader)
    }

    private func small(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.system(size: m.recDetail))
            .foregroundStyle(LearningTexts.greyDark)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func rowText(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.system(size: m.body))
            .foregroundStyle(LearningTexts.rowText)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background { LearningRowBackground() }
    }
}
