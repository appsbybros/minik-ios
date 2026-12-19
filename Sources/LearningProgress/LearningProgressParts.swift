import SwiftUI

/// Android res/values(-sw600dp)/dimens_learning_progress.xml: the phone sizes, and the iPad's from the sw600dp file.
struct LearningProgressMetrics {
    let tablet: Bool

    private func size(_ phone: CGFloat, _ pad: CGFloat) -> CGFloat { tablet ? pad : phone }

    var maxWidth: CGFloat { size(560, 720) }
    var pad: CGFloat { size(12, 20) }
    var minik: CGFloat { size(50, 72) }
    var title: CGFloat { size(23, 32) }
    var titleIcon: CGFloat { size(24, 34) }
    var subtitle: CGFloat { size(13, 17) }
    var pickerHeight: CGFloat { size(42, 56) }
    var childName: CGFloat { size(18, 24) }
    var gap: CGFloat { size(10, 14) }
    var sectionTitle: CGFloat { size(18, 24) }
    var adviceIconWidth: CGFloat { size(34, 46) }
    var adviceIconHeight: CGFloat { size(24, 32) }
    var recIconWidth: CGFloat { size(42, 58) }
    var recIconHeight: CGFloat { size(30, 40) }
    var recTitle: CGFloat { size(15, 20) }
    var recDetail: CGFloat { size(12, 16) }
    var practiseHeight: CGFloat { size(34, 46) }
    var practiseText: CGFloat { size(13, 17) }
    var body: CGFloat { size(14, 18) }
    var statIcon: CGFloat { size(34, 46) }
    var statLabel: CGFloat { size(13, 17) }
    var statValue: CGFloat { size(23, 32) }
    var note: CGFloat { size(11, 14) }
    var areaIconWidth: CGFloat { size(40, 54) }
    var areaIconHeight: CGFloat { size(26, 36) }
    var areaName: CGFloat { size(15, 20) }
    var areaValue: CGFloat { size(22, 30) }
    var areaValueSmall: CGFloat { size(14, 18) }
    var areaState: CGFloat { size(12, 16) }
    var bar: CGFloat { size(7, 10) }
    var tabHeight: CGFloat { size(46, 60) }
    var tabText: CGFloat { size(15, 20) }
    var homeButtonHeight: CGFloat { size(68, 84) }
    var homeTitle: CGFloat { size(21, 28) }
    var homeSubtitle: CGFloat { size(12, 16) }
    var homeIcon: CGFloat { size(34, 44) }
    var boardCell: CGFloat { size(40, 54) }
    var chipText: CGFloat { size(15, 19) }
    var itemBig: CGFloat { size(30, 40) }
}

// MARK: - Backgrounds (Android res/drawable/bg_lp_*.xml)

/// bg_pretty_dialog: white, very round, a soft lavender edge, a faint shadow 3 below.
struct LearningDialogBackground: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(MinikPretty.color(0x3A2C7A, opacity: 0.10))
                .offset(y: 3)
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white)
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(MinikPretty.color(0xE6DEFF), lineWidth: 2)
        }
    }
}

/// bg_lp_card: white to a faint lavender, a lavender rim, a soft shadow 2 below.
struct LearningCardBackground: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(MinikPretty.color(0x3A2C7A, opacity: Double(0x14) / 255))
                .offset(y: 2)
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color.white, MinikPretty.color(0xF7F4FF)], startPoint: .top, endPoint: .bottom
                ))
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(MinikPretty.color(0xE6DEFF), lineWidth: 1.5)
        }
    }
}

/// bg_lp_advice: "What to practise?" in a warm-to-lavender box with a purple rim.
struct LearningAdviceBackground: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(MinikPretty.color(0x4B3C8C, opacity: Double(0x1A) / 255))
                .offset(y: 2)
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(LinearGradient(
                    colors: [MinikPretty.color(0xFFF8E8), MinikPretty.color(0xF7F2FF), MinikPretty.color(0xEFE8FF)],
                    startPoint: .top, endPoint: .bottom
                ))
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(MinikPretty.color(0xB9A6F5), lineWidth: 2)
        }
    }
}

/// bg_lp_row: a white row with a thin lavender rim.
struct LearningRowBackground: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.white)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(MinikPretty.color(0xECE6FF), lineWidth: 1)
            }
    }
}

// MARK: - Bar, Practice button, chips

/// LearningBarView: a rounded light track, filled from the start side to `fraction` in `color`.
struct LearningBar: View {
    let fraction: Double
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let filled = fraction <= 0 ? 0 : max(height, proxy.size.width * min(1, fraction))
            ZStack(alignment: .leading) {
                Capsule().fill(MinikPretty.color(0xE8EAF2))
                if filled > 0 {
                    Capsule().fill(color).frame(width: filled)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// item_learning_recommendation's recPractise: the lavender pill with ▶ and "Practice". The ▶ moves with the text,
/// so it stays level with the letters (Android 6562fb4).
struct LearningPractiseButton: View {
    let metrics: LearningProgressMetrics
    let accessibilityName: String
    let action: () -> Void
    @Environment(\.interfaceLocaleID) private var locale

    var body: some View {
        let label = LearningTexts(locale: locale, englishOnly: false).text("practise")
        Button(action: action) {
            HStack(spacing: 5) {
                LearningIconView(icon: .play, tint: LearningTexts.purpleText)
                    .frame(width: 10, height: 10)
                Text(verbatim: label)
                    .font(MinikPretty.titleFont(metrics.practiseText))
                    .foregroundStyle(LearningTexts.purpleText)
                    .lineLimit(1)
                    .fixedSize()
            }
            .offset(y: MinikPretty.inkCenterOffset(label, fontSize: metrics.practiseText))
            .padding(.leading, 10)
            .padding(.trailing, 12)
            .frame(height: metrics.practiseHeight)
            .background {
                Capsule(style: .continuous)
                    .fill(LinearGradient(
                        colors: [MinikPretty.color(0xF0EBFF), MinikPretty.color(0xE1D8FF)],
                        startPoint: .top, endPoint: .bottom
                    ))
                    .overlay { Capsule(style: .continuous).strokeBorder(MinikPretty.color(0xC9BBFA), lineWidth: 1) }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(MinikPretty.PressScaleStyle())
        .accessibilityLabel(Text(verbatim: "\(label): \(accessibilityName)"))
    }
}

/// LearningChipView: a letter of the board (a soft square) or an item of an activity (a pill), in its state's
/// colours; the chosen one has a ring.
struct LearningChip: View {
    let text: String
    let fontSize: CGFloat
    let mastery: LearningMastery
    let square: Bool
    let selected: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        Text(verbatim: text)
            .font(MinikPretty.titleFont(fontSize))
            .foregroundStyle(LearningTexts.textColor(mastery))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .offset(y: MinikPretty.inkCenterOffset(text, fontSize: fontSize))
            .padding(.horizontal, square ? 2 : 12)
            .padding(.vertical, 6)
            .frame(minWidth: square ? nil : fontSize * 1.3 + 12, maxWidth: square ? .infinity : nil)
            .frame(height: square ? nil : fontSize * 1.3 + 12)
            .aspectRatio(square ? 1 : nil, contentMode: .fit)
            .background(shape.fill(LearningTexts.softColor(mastery)))
            .overlay {
                if selected {
                    shape.strokeBorder(
                        mastery == .notEnough ? LearningTexts.grey : LearningTexts.color(mastery), lineWidth: 2.5
                    )
                }
            }
            .contentShape(shape)
    }
}

/// LearningGridView's pills: as many to a row as fit, from the start side.
struct LearningFlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// The red close X of the pretty design (minik_close_button), 38 square with 6 around the picture.
struct LearningCloseButton: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            MinikArtworkImage(name: MinikVisualAsset.close)
                .padding(6)
                .frame(width: 38, height: 38)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label))
    }
}
