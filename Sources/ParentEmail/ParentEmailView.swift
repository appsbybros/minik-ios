import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// RootView's layer for the parents' email offer: the card over everything while it is up.
struct ParentEmailOverlay: View {
    let product: ProductVariant
    @ObservedObject private var offer = ParentEmailOffer.shared

    init(product: ProductVariant) {
        self.product = product
    }

    var body: some View {
        ZStack {
            if let session = offer.session {
                ParentEmailCard(session: session, product: product)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: offer.session != nil)
    }
}

/// Android dialog_parent_email.xml (the owner's popup picture of 2026-12-10, text of 2026-12-16) in the
/// rainbow-sky dialog look: Minik with a worksheet, the title and the gift pill; the form (headline
/// band, address, the unchecked Minik Club box, the cause of a failure right above the button that
/// tries again, skip and privacy); or "Sent!". A stray tap outside does not close it. It never speaks.
struct ParentEmailCard: View {
    @ObservedObject var session: ParentEmailSession
    let product: ProductVariant

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.openURL) private var openURL
    @ScaledMetric(relativeTo: .body) private var textPercent: CGFloat = 100
    @FocusState private var emailFocused: Bool

    init(session: ParentEmailSession, product: ProductVariant) {
        self.session = session
        self.product = product
    }

    var body: some View {
        GeometryReader { geometry in
            let metrics = ParentEmailMetrics(size: geometry.size, textScale: textScale)
            ZStack {
                // Android's dialog dims the screen; a stray tap must not lose the offer.
                Color.black.opacity(0.32)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { emailFocused = false }
                    .accessibilityHidden(true)
                // 6b3abf6: scrolls when the screen (or the space above the keyboard) is too short.
                ScrollView {
                    card(metrics)
                        .frame(width: metrics.cardWidth)
                        .padding(.vertical, 16)
                        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        // Android Back: the same as skip (not while sending).
        .accessibilityAction(.escape) {
            guard session.phase != .sending else { return }
            leave(skipped: session.phase != .done)
        }
        .onAppear { session.appeared(context: context) }
        .onChange(of: session.email) { _, _ in session.emailChanged() }
        .onChange(of: session.error) { _, newError in announce(newError) }
    }

    private var textScale: CGFloat {
        min(1.3, max(0.9, textPercent / 100))
    }

    private var context: ParentEmailRequestContext {
        ParentEmailRequestContext.current(product: product, interfaceLocale: interfaceLocaleID)
    }

    // MARK: - Card

    private func card(_ metrics: ParentEmailMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics)
            if session.phase == .done {
                donePanel(metrics)
            } else {
                form(metrics)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background { LanguageParentDialogBackground() }
        .overlay {
            RoundedRectangle(cornerRadius: LanguageParentDialogBackground.cornerRadius, style: .continuous)
                .strokeBorder(LanguageParentPalette.dialogStroke, lineWidth: 2)
                .allowsHitTesting(false)
        }
    }

    private func header(_ metrics: ParentEmailMetrics) -> some View {
        HStack(spacing: 10) {
            Image(MinikPretty.Art.catStarPaper)
                .resizable()
                .scaledToFit()
                .frame(width: metrics.image, height: metrics.image)
                .accessibilityLabel(Text(verbatim: interfaceLocaleID.text("parentEmail.image_desc")))
            VStack(spacing: 8) {
                // After "Sent!" only the picture and the gift stay (Android hides the title).
                if session.phase != .done {
                    Text(verbatim: titleText)
                        .font(MinikPretty.titleFont(metrics.title))
                        .foregroundStyle(MinikPretty.navy)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)
                }
                giftPill(metrics)
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// The yellow "We have a gift for you!" pill (bg_pe_pill) with the gift at its start.
    private func giftPill(_ metrics: ParentEmailMetrics) -> some View {
        let text = interfaceLocaleID.text("parentEmail.gift")
        let shape = RoundedRectangle(cornerRadius: 40, style: .continuous)
        return HStack(spacing: 8) {
            ParentEmailGiftIcon()
                .frame(width: 24, height: 24)
            MinikInkCenteredText(text, fontSize: metrics.pill)
                .font(MinikPretty.titleFont(metrics.pill))
                .foregroundStyle(ParentEmailPalette.giftInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background {
            shape.fill(LinearGradient(
                colors: [ParentEmailPalette.giftTop, ParentEmailPalette.giftBottom],
                startPoint: .top,
                endPoint: .bottom
            ))
        }
        .overlay { shape.strokeBorder(ParentEmailPalette.giftRim, lineWidth: 2) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: text))
    }

    // MARK: - Form

    private func form(_ metrics: ParentEmailMetrics) -> some View {
        VStack(spacing: 0) {
            MinikInkCenteredText(interfaceLocaleID.text("parentEmail.headline"), fontSize: metrics.headline)
                .font(MinikPretty.titleFont(metrics.headline))
                .foregroundStyle(ParentEmailPalette.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(ParentEmailPalette.band)
                }
                .padding(.top, 14)

            Text(verbatim: interfaceLocaleID.text("parentEmail.subtitle"))
                .font(MinikPretty.bodyFont(metrics.body))
                .foregroundStyle(MinikPretty.navy)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.top, 10)

            emailField(metrics)
                .padding(.top, 14)

            Toggle(isOn: $session.club) {
                clubTexts(metrics)
            }
            .toggleStyle(ParentEmailCheckboxStyle(bodyMiddle: MinikPretty.firstLineBodyMiddle(
                interfaceLocaleID.text("parentEmail.club"),
                font: MinikPretty.bodyUIFont(metrics.small)
            )))
            .disabled(session.phase == .sending)
            .padding(.top, 10)

            if let message = errorText(session.error) {
                Text(verbatim: message)
                    .font(MinikPretty.bodyFont(metrics.small))
                    .foregroundStyle(ParentEmailPalette.error)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
            }

            sendButton(metrics)
                .padding(.top, 8)

            bottomLinks(metrics)
                .padding(.top, 12)
        }
    }

    /// bg_pretty_field with the envelope; the system font, as Android's EditText.
    private func emailField(_ metrics: ParentEmailMetrics) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let hint = interfaceLocaleID.text("parentEmail.email_hint")
        return HStack(spacing: 10) {
            ParentEmailEnvelopeIcon()
                .frame(width: metrics.icon, height: metrics.icon)
            TextField(
                text: $session.email,
                prompt: Text(verbatim: hint).foregroundColor(ParentEmailPalette.hint)
            ) {
                Text(verbatim: hint)
            }
            .font(.system(size: metrics.body))
            .foregroundStyle(MinikPretty.navy)
            .keyboardType(.emailAddress)
            .textContentType(.emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .onSubmit { send() }
            .focused($emailFocused)
            .disabled(session.phase == .sending)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: metrics.fieldHeight)
        .background(Color.white, in: shape)
        .overlay { shape.strokeBorder(MinikPretty.lavenderRim, lineWidth: 2) }
        .contentShape(shape)
        .onTapGesture { emailFocused = true }
    }

    private func clubTexts(_ metrics: ParentEmailMetrics) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: MinikPretty.keepingLastTwoWordsTogether(interfaceLocaleID.text("parentEmail.club")))
                .font(MinikPretty.bodyFont(metrics.small))
                .foregroundStyle(MinikPretty.navy)
            Text(verbatim: interfaceLocaleID.text("parentEmail.unsubscribe_note"))
                .font(.system(size: metrics.small))
                .foregroundStyle(ParentEmailPalette.quiet)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
    }

    /// bg_pretty_button_warm, with the spinner at its end while sending.
    private func sendButton(_ metrics: ParentEmailMetrics) -> some View {
        Button {
            send()
        } label: {
            MinikInkCenteredText(sendText, fontSize: metrics.button)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(MinikPretty.HeroButtonStyle(
            look: MinikPretty.PillLook.warm,
            fontSize: metrics.button,
            minHeight: metrics.buttonHeight
        ))
        // Not dimmed while sending: "Sending…" stays readable; a second tap does nothing.
        .allowsHitTesting(session.phase == .form)
        .overlay(alignment: .trailing) {
            if session.phase == .sending {
                ProgressView()
                    .tint(.white)
                    .frame(width: 24, height: 24)
                    .padding(.trailing, 22)
                    .padding(.bottom, 3)
                    .accessibilityHidden(true)
            }
        }
    }

    private func bottomLinks(_ metrics: ParentEmailMetrics) -> some View {
        HStack(spacing: 10) {
            Button {
                leave(skipped: true)
            } label: {
                MinikInkCenteredText(skipText, fontSize: metrics.body)
                    .font(MinikPretty.titleFont(metrics.body))
                    .foregroundStyle(ParentEmailPalette.skip)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                openPrivacyPolicy()
            } label: {
                Text(verbatim: interfaceLocaleID.text("parentEmail.privacy"))
                    .font(MinikPretty.bodyFont(metrics.small))
                    .foregroundStyle(ParentEmailPalette.quiet)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isLink)
        }
    }

    // MARK: - Sent

    private func donePanel(_ metrics: ParentEmailMetrics) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: interfaceLocaleID.text("parentEmail.done_title"))
                .font(MinikPretty.titleFont(metrics.title))
                .foregroundStyle(ParentEmailPalette.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.top, 14)
                .accessibilityAddTraits(.isHeader)

            Text(verbatim: interfaceLocaleID.text("parentEmail.done_text"))
                .font(MinikPretty.bodyFont(metrics.body))
                .foregroundStyle(MinikPretty.navy)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.top, 10)

            Button {
                leave(skipped: false)
            } label: {
                // Android: at least 180 dp wide with 28 dp at each side (the style adds 18).
                MinikInkCenteredText(doneButtonText, fontSize: metrics.button)
                    .frame(minWidth: 144)
                    .padding(.horizontal, 10)
            }
            .buttonStyle(MinikPretty.HeroButtonStyle(
                look: MinikPretty.PillLook.purple,
                fontSize: metrics.button,
                minHeight: metrics.buttonHeight
            ))
            .fixedSize(horizontal: true, vertical: false)
            .padding(.top, 16)
        }
    }

    // MARK: - Texts

    private var titleText: String {
        // After the free week: "Just before you start…"; in the Parent Area: what the offer is.
        session.isAfterTrial
            ? interfaceLocaleID.text("parentEmail.title_after_trial")
            : interfaceLocaleID.text("parentEmail.entry_title")
    }

    private var skipText: String {
        session.isAfterTrial
            ? interfaceLocaleID.text("parentEmail.skip_after_trial")
            : interfaceLocaleID.text("parentEmail.skip_later")
    }

    private var doneButtonText: String {
        session.isAfterTrial
            ? interfaceLocaleID.text("parentEmail.done_play")
            : interfaceLocaleID.text("parentEmail.done_close")
    }

    private var sendText: String {
        switch session.sendTitle {
        case .send: return interfaceLocaleID.text("parentEmail.send")
        case .sending: return interfaceLocaleID.text("parentEmail.sending")
        case .retry: return interfaceLocaleID.text("parentEmail.retry")
        }
    }

    private func errorText(_ outcome: ParentEmailRules.Outcome?) -> String? {
        guard let outcome else { return nil }
        switch outcome {
        case .sent: return nil
        case .invalidEmail: return interfaceLocaleID.text("parentEmail.error_email")
        case .offline: return interfaceLocaleID.text("parentEmail.error_offline")
        case .server: return interfaceLocaleID.text("parentEmail.error_server")
        case .limit: return interfaceLocaleID.text("parentEmail.error_limit")
        case .refused: return interfaceLocaleID.text("parentEmail.error_refused")
        }
    }

    // MARK: - Actions

    private func send() {
        guard session.phase == .form else { return }
        if session.send(context: context) {
            emailFocused = false
        } else {
            emailFocused = true
        }
    }

    private func leave(skipped: Bool) {
        emailFocused = false
        session.leave(skipped: skipped, context: context)
    }

    /// The app's privacy policy (MinikReleaseInformation, the same link as the Parent Area's).
    private func openPrivacyPolicy() {
        if let url = MinikReleaseInformation.load().url(for: .privacyPolicy) {
            openURL(url)
        }
    }

    private func announce(_ outcome: ParentEmailRules.Outcome?) {
        #if canImport(UIKit)
        guard let message = errorText(outcome) else { return }
        UIAccessibility.post(notification: .announcement, argument: message)
        #endif
    }
}

/// Android parent_email_dimens.xml: phones, and values-sw600dp on iPad (both sides at least 600
/// points). Text follows Dynamic Type from these sizes.
struct ParentEmailMetrics {
    let tablet: Bool
    let cardWidth: CGFloat
    let image: CGFloat
    let title: CGFloat
    let pill: CGFloat
    let headline: CGFloat
    let body: CGFloat
    let small: CGFloat
    let button: CGFloat
    let fieldHeight: CGFloat
    let buttonHeight: CGFloat
    let icon: CGFloat

    init(size: CGSize, textScale: CGFloat) {
        let isTablet = min(size.width, size.height) >= 600
        func value(_ phone: CGFloat, _ tabletValue: CGFloat) -> CGFloat {
            isTablet ? tabletValue : phone
        }
        tablet = isTablet
        // 94% of the screen, at most pe_max_width.
        cardWidth = max(1, min(size.width * 0.94, value(420, 600)))
        image = value(92, 140)
        title = value(22, 32) * textScale
        pill = value(16, 22) * textScale
        headline = value(18, 26) * textScale
        body = value(15, 21) * textScale
        small = value(13, 18) * textScale
        button = value(18, 26) * textScale
        fieldHeight = value(52, 72)
        buttonHeight = value(58, 82)
        icon = value(24, 34)
    }
}

/// The offer's colours (dialog_parent_email.xml, bg_pe_band, bg_pe_pill, bg_pe_entry).
enum ParentEmailPalette {
    static let headline = MinikPretty.color(0x4B2A9A)
    static let band = MinikPretty.color(0xEFE6FF)
    static let giftInk = MinikPretty.color(0x3B2A6B)
    static let giftTop = MinikPretty.color(0xFFF07A)
    static let giftBottom = MinikPretty.color(0xFFD83A)
    static let giftRim = MinikPretty.color(0xF2C200)
    static let hint = MinikPretty.color(0x8A849A)
    static let quiet = MinikPretty.color(0x6E6880)
    static let error = MinikPretty.color(0xC62828)
    static let skip = MinikPretty.color(0x5A3BB0)
    static let checkbox = MinikPretty.color(0x7A4FD6)
    static let entryFill = MinikPretty.color(0xF7F2FF)
    static let entryRim = MinikPretty.color(0xD9C9FF)
}

/// The Material check box of the club line (tinted #7A4FD6, 40 points to tap), read with its text as
/// one control. Android 2026-12-28 (ParentEmailDialog.alignClubBox): the box's middle sits on the middle of the
/// letters of the text's first line (`bodyMiddle` above its base line). Top-aligned, as before, Android's box sat
/// 4-5 dp below that line, between the first two lines of the longer sentence; this card was laid out the same way.
private struct ParentEmailCheckboxStyle: ToggleStyle {
    let bodyMiddle: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .fill(configuration.isOn ? ParentEmailPalette.checkbox : Color.white)
                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .strokeBorder(ParentEmailPalette.checkbox, lineWidth: 2)
                    if configuration.isOn {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Color.white)
                    }
                }
                .frame(width: 18, height: 18)
                .frame(width: 40, height: 40)
                .alignmentGuide(.firstTextBaseline) { dimensions in
                    dimensions[VerticalAlignment.center] + bodyMiddle
                }
                configuration.label
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// ic_pe_gift: a purple gift with a yellow ribbon (24 × 24 viewport).
struct ParentEmailGiftIcon: View {
    var body: some View {
        Canvas { context, size in
            let unit = min(size.width, size.height) / 24
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x * unit, y: y * unit)
            }
            func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Path {
                Path(CGRect(x: x * unit, y: y * unit, width: width * unit, height: height * unit))
            }
            let ribbon = MinikPretty.color(0xFFC928)
            context.fill(box(4, 11, 16, 10), with: .color(MinikPretty.color(0x9B6BEA)))
            context.fill(box(3, 7.5, 18, 4), with: .color(MinikPretty.color(0xB48CF5)))
            context.fill(box(10.6, 7.5, 2.8, 13.5), with: .color(ribbon))
            var bow = Path()
            bow.move(to: point(12, 7.6))
            bow.addCurve(to: point(6.6, 6.1), control1: point(10.4, 4.4), control2: point(7, 4.2))
            bow.addCurve(to: point(12, 7.6), control1: point(6.2, 7.9), control2: point(9.4, 8.2))
            bow.closeSubpath()
            bow.move(to: point(12, 7.6))
            bow.addCurve(to: point(17.4, 6.1), control1: point(13.6, 4.4), control2: point(17, 4.2))
            bow.addCurve(to: point(12, 7.6), control1: point(17.8, 7.9), control2: point(14.6, 8.2))
            bow.closeSubpath()
            context.fill(bow, with: .color(ribbon))
        }
        .accessibilityHidden(true)
    }
}

/// ic_pe_envelope: an outlined envelope for the address field (24 × 24 viewport).
struct ParentEmailEnvelopeIcon: View {
    var body: some View {
        Canvas { context, size in
            let unit = min(size.width, size.height) / 24
            let ink = MinikPretty.color(0x6A5D8C)
            let stroke = StrokeStyle(lineWidth: 1.8 * unit, lineCap: .round, lineJoin: .round)
            let frame = Path(CGRect(x: 3.5 * unit, y: 6.5 * unit, width: 17 * unit, height: 11 * unit))
            context.stroke(frame, with: .color(ink), style: stroke)
            var flap = Path()
            flap.move(to: CGPoint(x: 3.8 * unit, y: 7 * unit))
            flap.addLine(to: CGPoint(x: 12 * unit, y: 13.2 * unit))
            flap.addLine(to: CGPoint(x: 20.2 * unit, y: 7 * unit))
            context.stroke(flap, with: .color(ink), style: stroke)
        }
        .accessibilityHidden(true)
    }
}

/// Android item_parent_email_entry.xml (ParentEmailEntry): the Parent Area line "Free worksheets by
/// email" with its "Sign up" pill, shown until the parent signs up, in Minik Plus and Minik Plus
/// English only. It brings its own 14-point gap above it, so nothing is left when it is hidden.
struct ParentEmailEntry: View {
    let product: ProductVariant
    let tablet: Bool
    @ObservedObject private var offer = ParentEmailOffer.shared
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @ScaledMetric(relativeTo: .body) private var textPercent: CGFloat = 100

    init(product: ProductVariant, tablet: Bool) {
        self.product = product
        self.tablet = tablet
    }

    var body: some View {
        if ParentEmailRules.entryInParentsArea(enabled: ParentEmailRules.isEnabled(for: product), state: offer.state) {
            entry
                .padding(.top, 14)
        }
    }

    private var textScale: CGFloat {
        min(1.3, max(0.9, textPercent / 100))
    }

    private var entry: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let titleSize = (tablet ? 22 : 15) * textScale
        let buttonSize = (tablet ? 22 : 15) * textScale
        return HStack(spacing: 10) {
            ParentEmailGiftIcon()
                .frame(width: tablet ? 34 : 24, height: tablet ? 34 : 24)
            Text(verbatim: interfaceLocaleID.text("parentEmail.entry_title"))
                .font(MinikPretty.titleFont(titleSize))
                .foregroundStyle(MinikPretty.navy)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                offer.showFromParentsArea()
            } label: {
                MinikInkCenteredText(interfaceLocaleID.text("parentEmail.entry_button"), fontSize: buttonSize)
                    .lineLimit(1)
            }
            .buttonStyle(MinikPretty.HeroButtonStyle(
                look: MinikPretty.PillLook.purple,
                fontSize: buttonSize,
                minHeight: tablet ? 64 : 52
            ))
            .fixedSize()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(ParentEmailPalette.entryFill, in: shape)
        .overlay { shape.strokeBorder(ParentEmailPalette.entryRim, lineWidth: 2) }
    }
}
