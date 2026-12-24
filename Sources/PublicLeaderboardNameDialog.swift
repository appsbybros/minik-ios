import SwiftUI

/// Android's "New record!" dialog (LeaderboardPrivacyUi.choosePublicName, dialog_record_name.xml) as a card
/// over the hub, in the design of the child name dialog (ChildProfileDialog). The child types the public
/// leaderboard name, at most five characters with a counter under the field (PublicLeaderboardName), and
/// saves the record, or chooses "Not now". As on Android, a tap outside does not close it, and Save with no
/// name shows "Enter a name to save the record." under the field until the text changes.
struct PublicLeaderboardNameDialog: View {
    let isSaving: Bool
    let onSave: (String) -> Void
    let onNotNow: () -> Void
    private let qaScene: PublicLeaderboardNameQAScene?
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @ScaledMetric(relativeTo: .body) private var textPercent: CGFloat = 100
    @State private var draft = ""
    @State private var showsProblem = false
    @FocusState private var nameFocused: Bool

    private static let problemInk = MinikPretty.color(0xC2416E)

    init(
        isSaving: Bool,
        qaScene: PublicLeaderboardNameQAScene? = nil,
        onSave: @escaping (String) -> Void,
        onNotNow: @escaping () -> Void
    ) {
        self.isSaving = isSaving
        self.qaScene = qaScene
        self.onSave = onSave
        self.onNotNow = onNotNow
    }

    var body: some View {
        GeometryReader { geometry in
            let tablet = geometry.size.width >= 600
            let sizes = PublicLeaderboardNameDialogSizes(tablet: tablet, textScale: textScale)
            ZStack {
                Color.black.opacity(0.38)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                // Centred in the space the keyboard leaves; it scrolls only when that space is too small.
                ScrollView {
                    card(sizes)
                        .frame(width: max(1, min(geometry.size.width - 32, tablet ? 520 : 380)))
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .accessibilityAction(.escape) {
            if !isSaving { onNotNow() }
        }
        .onAppear(perform: applyQAScene)
    }

    private func card(_ sizes: PublicLeaderboardNameDialogSizes) -> some View {
        let shape = RoundedRectangle(cornerRadius: LanguageParentDialogBackground.cornerRadius, style: .continuous)
        return VStack(spacing: 0) {
            Text(verbatim: interfaceLocaleID.text("New record!"))
                .font(MinikPretty.titleFont(sizes.title))
                .foregroundStyle(MinikPretty.navy)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: interfaceLocaleID.text(
                "Great job! You reached a new place on the leaderboard. Enter a public name to save the record."
            ))
                .font(MinikPretty.bodyFont(sizes.bodyText))
                .foregroundStyle(MinikPretty.navy)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.top, sizes.messageGap)
            nameField(sizes)
                .padding(.top, sizes.titleGap)
            // Android's TextInputLayout: the error at the start, the counter at the end.
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                if showsProblem {
                    Text(verbatim: interfaceLocaleID.text("Enter a name to save the record."))
                        .font(MinikPretty.bodyFont(sizes.note))
                        .foregroundStyle(Self.problemInk)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Text(verbatim: "\(draft.utf16.count)/\(PublicLeaderboardName.maximumLength)")
                    .font(MinikPretty.bodyFont(sizes.note))
                    .foregroundStyle(MinikPretty.softInk)
                    .monospacedDigit()
                    .accessibilityHidden(true)
            }
            .padding(.top, 8)
            // Side by side, in two equal halves, when both labels fit there on one line; otherwise one
            // above the other (as Android's dialog stacks its buttons), so a long translation such as
            // "Rekord speichern" never makes one button taller than the other or breaks a word.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) {
                    notNowButton(sizes, sharingWidthWith: saveTitle)
                    saveButton(sizes, sharingWidthWith: notNowTitle)
                }
                VStack(spacing: 12) {
                    saveButton(sizes, sharingWidthWith: nil)
                    notNowButton(sizes, sharingWidthWith: nil)
                }
            }
            .disabled(isSaving)
            .padding(.top, sizes.buttonsGap)
        }
        .padding(.horizontal, sizes.padding)
        .padding(.top, sizes.padding)
        .padding(.bottom, sizes.padding - 2)
        .background {
            LanguageParentDialogBackground()
        }
        .overlay {
            shape
                .strokeBorder(LanguageParentPalette.dialogStroke, lineWidth: 2)
                .allowsHitTesting(false)
        }
        // The fixed navy text needs the light card in Dark Mode too.
        .environment(\.colorScheme, .light)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private var notNowTitle: String { interfaceLocaleID.text("Not now") }
    private var saveTitle: String { interfaceLocaleID.text("Save record") }

    private func notNowButton(_ sizes: PublicLeaderboardNameDialogSizes, sharingWidthWith other: String?) -> some View {
        Button(action: onNotNow) {
            buttonLabel(notNowTitle, sizes: sizes, sharingWidthWith: other)
        }
        .buttonStyle(MinikPretty.HeroButtonStyle(
            look: MinikPretty.PillLook.white,
            fontSize: sizes.button,
            minHeight: sizes.buttonHeight
        ))
    }

    private func saveButton(_ sizes: PublicLeaderboardNameDialogSizes, sharingWidthWith other: String?) -> some View {
        Button(action: save) {
            // While saving, the spinner takes the label's place, so the button keeps its size.
            ZStack {
                buttonLabel(saveTitle, sizes: sizes, sharingWidthWith: other)
                    .opacity(isSaving ? 0 : 1)
                if isSaving {
                    ProgressView()
                        .tint(.white)
                }
            }
        }
        .buttonStyle(MinikPretty.HeroButtonStyle(
            look: MinikPretty.PillLook.purple,
            fontSize: sizes.button,
            minHeight: sizes.buttonHeight
        ))
    }

    /// A button's label, centred on its letters. Side by side, each label is as wide as the wider of the
    /// two (the other one is laid out invisibly behind it), so the row is chosen only when both fit.
    private func buttonLabel(
        _ title: String,
        sizes: PublicLeaderboardNameDialogSizes,
        sharingWidthWith other: String?
    ) -> some View {
        ZStack {
            if let other {
                Text(verbatim: other)
                    .lineLimit(1)
                    .hidden()
                    .accessibilityHidden(true)
            }
            MinikInkCenteredText(title, fontSize: sizes.button)
                .lineLimit(other == nil ? 2 : 1)
        }
        .frame(maxWidth: .infinity)
    }

    private func nameField(_ sizes: PublicLeaderboardNameDialogSizes) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return TextField(interfaceLocaleID.text("Public name"), text: $draft)
            .font(.system(size: sizes.field))
            .foregroundStyle(Color.black)
            // Android inputType="textCapWords".
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .focused($nameFocused)
            .onSubmit(save)
            .onChange(of: draft) { _, newValue in
                // android:maxLength="5"
                let limited = PublicLeaderboardName.limitedInput(newValue)
                if limited != newValue {
                    draft = limited
                }
                // Android clears the error as soon as the text changes.
                showsProblem = false
            }
            .disabled(isSaving)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: sizes.fieldHeight)
            .background(Color.white, in: shape)
            .overlay {
                shape.strokeBorder(showsProblem ? Self.problemInk : MinikPretty.lavenderRim, lineWidth: 2)
            }
    }

    private var textScale: CGFloat {
        min(1.4, max(0.9, textPercent / 100))
    }

    /// Android's positive button: a name that keeps the rules is saved, otherwise the message shows.
    private func save() {
        let name = PublicLeaderboardName.normalize(draft)
        guard PublicLeaderboardName.isValid(name) else {
            showsProblem = true
            nameFocused = true
            return
        }
        nameFocused = false
        onSave(name)
    }

    private func applyQAScene() {
        guard let qaScene else { return }
        draft = qaScene.draft(for: interfaceLocaleID)
        showsProblem = qaScene.showsProblem
        if qaScene.focusesField {
            nameFocused = true
        }
    }
}

/// The dialog's sizes on phones and on iPad (the child name dialog's sizes).
private struct PublicLeaderboardNameDialogSizes {
    let title: CGFloat
    let bodyText: CGFloat
    let note: CGFloat
    let field: CGFloat
    let fieldHeight: CGFloat
    let button: CGFloat
    let buttonHeight: CGFloat
    let padding: CGFloat
    let messageGap: CGFloat
    let titleGap: CGFloat
    let buttonsGap: CGFloat

    init(tablet: Bool, textScale: CGFloat) {
        let fieldText: CGFloat = (tablet ? 24 : 18) * textScale
        let minimumFieldHeight: CGFloat = tablet ? 56 : 48
        title = (tablet ? 32 : 24) * textScale
        bodyText = (tablet ? 22 : 17) * textScale
        note = (tablet ? 19 : 15) * textScale
        field = fieldText
        fieldHeight = max(minimumFieldHeight, fieldText * 1.33 + 16)
        button = (tablet ? 24 : 18) * textScale
        buttonHeight = tablet ? 60 : 50
        padding = tablet ? 30 : 22
        messageGap = tablet ? 12 : 8
        titleGap = tablet ? 22 : 18
        buttonsGap = tablet ? 24 : 18
    }
}

/// QA captures of the public leaderboard name: launch with `-MinikScreenshotScene minikqa.recordname.<state>`
/// and `-AppleLanguages (he)` and so on. The dialog scenes show the "New record!" dialog over the hub in a set
/// state (nothing is saved unless Save is tapped); the Parent Area scenes open its Online leaderboard page
/// after writing, or clearing, the playing child's public name on this simulator.
enum PublicLeaderboardNameQAScene: String, CaseIterable {
    /// The empty dialog, the field focused (the keyboard up).
    case dialog
    /// The language's sample name typed, the keyboard up.
    case typed
    /// Five characters, the most a name can have, the keyboard up.
    case full
    /// "Save record" tapped with no name: the message under the field, the keyboard down.
    case error
    /// The Parent Area's Online leaderboard page with no public name yet.
    case parents
    /// The same page with the sample name saved.
    case parentsNamed = "parents.named"

    static let prefix = "minikqa.recordname"

    static var current: PublicLeaderboardNameQAScene? {
        StoreScreenshotScene.value(after: prefix).flatMap(PublicLeaderboardNameQAScene.init(rawValue:))
    }

    var opensParentArea: Bool {
        self == .parents || self == .parentsNamed
    }

    var focusesField: Bool {
        self == .dialog || self == .typed || self == .full
    }

    var showsProblem: Bool {
        self == .error
    }

    func draft(for locale: InterfaceLocaleID) -> String {
        switch self {
        case .typed, .parentsNamed:
            return Self.sampleName(for: locale)
        case .full:
            switch locale {
            case .hebrew: return "אביגל"
            case .arabic: return "ريماس"
            case .russian: return "Настя"
            default: return "Sofia"
            }
        case .dialog, .error, .parents:
            return ""
        }
    }

    static func sampleName(for locale: InterfaceLocaleID) -> String {
        switch locale {
        case .hebrew: return "נועה"
        case .arabic: return "سارة"
        case .russian: return "Маша"
        default: return "Maya"
        }
    }

    /// The Parent Area scenes: the playing child's saved public name, or none.
    static func saveName(_ name: String?, scope: RewardScope) async {
        let store = UserDefaultsPublicLeaderboardStateStore(scope: scope)
        var state = await store.loadState()
        state.selectedAlias = name
        try? await store.saveState(state)
    }
}
