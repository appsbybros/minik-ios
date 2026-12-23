import SwiftUI

/// The child's learning language under the child's name (Android a9a3f88, fragment_intro_plus.xml
/// learningLanguageRow): "Learning language:" and a Hebrew | English switch. One tap, no grown-up check; it changes
/// only what the child learns (games, voice, their own progress per language), never the screen language. The
/// language names are written in their own language, the same in every screen language. Hidden in English Only.
struct LearningLanguageSwitchRow: View {
    let learnedLanguage: LanguageIdentifier
    let tablet: Bool
    let labelSize: CGFloat
    let optionTextSize: CGFloat
    let onSelect: (LanguageIdentifier) -> Void
    @Environment(\.interfaceLocaleID) private var locale

    // pretty_intro_lang_* (phone / sw600dp).
    private var height: CGFloat { tablet ? 54 : 42 }
    private var inset: CGFloat { tablet ? 5 : 4 }
    private var minOptionWidth: CGFloat { tablet ? 104 : 72 }
    private var optionPadding: CGFloat { tablet ? 14 : 10 }

    var body: some View {
        let texts = LearningTexts(locale: locale, englishOnly: false)
        HStack(spacing: 0) {
            Text(verbatim: texts.text("choose_learning_language"))
                .font(MinikPretty.bodyFont(labelSize))
                .foregroundStyle(MinikPretty.navy)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 6)
                .padding(.trailing, 8)
                .accessibilityHidden(true)
            HStack(spacing: 0) {
                option("עברית", language: .hebrew, spoken: texts.text("hebrew"))
                option("English", language: .english, spoken: texts.text("english"))
            }
            .padding(.horizontal, inset)
            .frame(height: height)
            .background {
                Capsule(style: .continuous)
                    .fill(Color.white)
                    .overlay { Capsule(style: .continuous).strokeBorder(MinikPretty.lavenderRim, lineWidth: 2) }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: texts.text("choose_learning_language")))
        }
    }

    private func option(_ name: String, language: LanguageIdentifier, spoken: String) -> some View {
        let chosen = learnedLanguage == language
        return Button {
            // Already this one: nothing (Android onLearningOptionTapped).
            if !chosen { onSelect(language) }
        } label: {
            MinikInkCenteredText(name, fontSize: optionTextSize)
                .font(MinikPretty.titleFont(optionTextSize))
                .foregroundStyle(chosen ? Color.white : LearningTexts.purpleText)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, optionPadding)
                .frame(minWidth: minOptionWidth)
                .frame(maxHeight: .infinity)
                .background {
                    if chosen {
                        Capsule(style: .continuous).fill(MinikPretty.color(0x7B61E8))
                    }
                }
                .padding(.vertical, inset)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: spoken))
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

/// Learning Progress's button under Practice (Android learningProgressButton, bg_lp_home_button): "Learning Progress"
/// and what it shows, with the chart; it opens the screen after the grown-up check.
struct LearningProgressHomeButton: View {
    let tablet: Bool
    let action: () -> Void
    @Environment(\.interfaceLocaleID) private var locale

    var body: some View {
        let texts = LearningTexts(locale: locale, englishOnly: false)
        let title = texts.text("title")
        let subtitle = texts.text("home_subtitle")
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        Button(action: action) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: title)
                        .font(MinikPretty.titleFont(tablet ? 28 : 21))
                        .foregroundStyle(MinikPretty.navy)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(verbatim: subtitle)
                        .font(.system(size: tablet ? 16 : 12))
                        .foregroundStyle(LearningTexts.subtitle)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                LearningIconView(icon: .chart)
                    .frame(width: tablet ? 44 : 34, height: tablet ? 44 : 34)
            }
            .padding(.leading, 18)
            .padding(.trailing, 16)
            .padding(.top, 8)
            .padding(.bottom, 11)
            .frame(maxWidth: .infinity, minHeight: tablet ? 84 : 68)
            .background {
                ZStack {
                    shape.fill(MinikPretty.color(0x241A66, opacity: Double(0x22) / 255)).offset(y: 3)
                    shape.fill(Color.white)
                    shape.strokeBorder(MinikPretty.color(0x9B83F5), lineWidth: 2.5)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(MinikPretty.PressScaleStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(title). \(subtitle)"))
        .accessibilityAddTraits(.isButton)
    }
}
