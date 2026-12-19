import SwiftUI

/// Android SettingSelector (cd336d3, owner's report 2): a white rounded selector box with a thin lilac edge, the chosen value in
/// 20 pt with its letters on the box's middle (owner's UI rule 1, `MPInkText`) and a drawn chevron at the end. The list shows
/// every value with a check on the chosen one.
struct MPXDropdown: View {
    let label: String
    let values: [String]
    @Binding var selected: Int
    var body: some View {
        Menu {
            Picker(label, selection: $selected) {
                ForEach(values.indices, id: \.self) { i in Text(values[i]).tag(i) }
            }
        } label: {
            HStack(spacing: 0) {
                MPInkText(selected >= 0 && selected < values.count ? values[selected] : "", size: 20, weight: .regular)
                    .foregroundStyle(Color(red: 40 / 255, green: 45 / 255, blue: 78 / 255))
                    .lineLimit(2).multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                MPXChevron().stroke(Color(red: 79 / 255, green: 53 / 255, blue: 126 / 255),
                                    style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))
                    .frame(width: 48, height: 48).padding(.trailing, 8).accessibilityHidden(true)
            }
            .padding(.leading, 12).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 151 / 255, green: 132 / 255, blue: 190 / 255), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(selected >= 0 && selected < values.count ? values[selected] : "")
    }
}

/// Android SettingSelector's chevron: a 20 pt wide "v" on the middle of its 48 pt box.
struct MPXChevron: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let middle = rect.midY
        p.move(to: CGPoint(x: rect.minX + rect.width * 0.29, y: middle - rect.height * 0.1))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.5, y: middle + rect.height * 0.1))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.71, y: middle - rect.height * 0.1))
        return p
    }
}

/// Android ControlSelector (0b03418, v36 report items 5 and 10): the one app-wide control difficulty as a titled selector with
/// the chosen level's explanation below it, or (the tutorial and the daily challenge, `explainAll`) all four explanations with the
/// chosen one bold. Every place that offers the choice (Settings, the Minik tutorial, the daily challenge, the team page) shows
/// and writes the same stored value (`MPPreferences.control`); `changed` runs after the player picks a different level.
struct MPXControlSelector: View {
    let preferences: MPPreferences
    let hebrew: Bool
    var ink: Color = MPXMenu.deepInk
    var titleSize: CGFloat = 18
    var helpSize: CGFloat = 15
    var explainAll = false
    var changed: (Int) -> Void = { _ in }
    @State private var position: Int? = nil
    private var stored: Int { MPControlChoice.normalize(preferences.control.rawValue) }
    var body: some View {
        // Android `show(ControlSetting.get)`: the stored value each time the selector appears (another screen may have changed it).
        let shown = position ?? MPControlChoice.position(stored)
        let value = MPControlChoice.at(shown)
        VStack(alignment: .leading, spacing: 0) {
            Text(MPText.t("Control difficulty", "רמת השליטה", hebrew)).font(.system(size: titleSize, weight: .bold)).foregroundStyle(ink)
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4).padding(.top, 10).padding(.bottom, 6)
            MPXDropdown(label: MPText.t("Control difficulty", "רמת השליטה", hebrew),
                        values: MPControlChoice.order.map { MPControlChoice.title($0, hebrew: hebrew) },
                        selected: Binding(get: { shown }, set: { pick($0) }))
            explanation(value).foregroundStyle(ink).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4).padding(.top, 8).padding(.bottom, 4)
        }
        .onAppear { position = MPControlChoice.position(stored) }
    }
    /// Android `onItemSelected`: explain the level; a different level is stored and reported.
    private func pick(_ index: Int) {
        position = index
        let value = MPControlChoice.at(index)
        if value == stored { return }
        preferences.control = MPLevel.control(value)
        changed(value)
    }
    /// Android `explain`: the chosen level's explanation, or every level's (a blank line between them) with the chosen one bold.
    @ViewBuilder private func explanation(_ value: Int) -> some View {
        if explainAll {
            VStack(alignment: .leading, spacing: helpSize * 1.2) {
                ForEach(MPControlChoice.order, id: \.self) { level in
                    Text(MPControlChoice.explanation(level))
                        .font(.system(size: helpSize, weight: level == MPControlChoice.normalize(value) ? .bold : .regular))
                        .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                }
            }
        } else {
            Text(MPControlChoice.explanation(value)).font(.system(size: helpSize))
        }
    }
}
