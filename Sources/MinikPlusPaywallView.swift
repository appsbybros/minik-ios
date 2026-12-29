import AppStoreCommerceKit
import StoreKit
import SwiftUI

/// Minik Plus and Minik Plus English: the texts of the free week and the buy wall, in the
/// interface language.
enum MinikPlusPaywallText {
    /// The app's name inside the texts: since Android dfa827a one name in both apps, minik_app_title
    /// ("Minik's Learning Adventure", "הרפתקת הלמידה של מיניק"); the store name is set in the store.
    /// The longer name was checked on the buy screen in every language (Android 44d5719).
    static func brandName(_ variant: ProductVariant, locale: InterfaceLocaleID) -> String {
        locale.text("minik.appTitle")
    }

    /// "N days left in your free week", with each language's plural forms.
    static func daysLeft(_ days: Int, locale: InterfaceLocaleID) -> String {
        locale.text("\(days) days left in your free week")
    }

    /// The App Store's price inside one of the window's sentences (Android PriceText, 29 December 2026). The price
    /// is formatted in the phone's language, its currency is the App Store account's country (an Israeli account
    /// sees shekels on an English screen too). A phone in Hebrew gives "‏199.00 ‏₪", with two right-to-left marks;
    /// inside an English sentence they made Android's button read "once, yours ₪ 64.00 forever" (the owner's
    /// backwards.jpeg). A left-to-right screen therefore drops every direction mark from the price; a
    /// right-to-left screen (Hebrew, Arabic) keeps it as the App Store gave it. The price and its sign never split
    /// over two lines.
    static func priceInSentence(_ price: String, locale: InterfaceLocaleID) -> String {
        let directionMarks: Set<Unicode.Scalar> = [
            "\u{200E}", "\u{200F}", "\u{061C}", "\u{202A}", "\u{202B}", "\u{202C}", "\u{202D}", "\u{202E}",
            "\u{2066}", "\u{2067}", "\u{2068}", "\u{2069}",
        ]
        var scalars = String.UnicodeScalarView()
        for scalar in price.unicodeScalars where locale.layoutDirection == .rightToLeft || !directionMarks.contains(scalar) {
            scalars.append(scalar)
        }
        return String(scalars)
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    /// The primary button: the App Store's price, or no price while it is not loaded.
    static func unlockButton(price: String?, locale: InterfaceLocaleID) -> String {
        guard let price else { return locale.text("Unlock everything") }
        return String(format: locale.text("Unlock everything – %@"), priceInSentence(price, locale: locale))
    }

    /// The monthly plan's button (Android paywall_monthly / paywall_monthly_with_price): "₪29.90 / month" with the
    /// App Store's price, "Monthly plan" while it is not loaded.
    static func monthlyButton(price: String?, locale: InterfaceLocaleID) -> String {
        guard let price else { return locale.text("Monthly plan") }
        return String(format: locale.text("%@ / month"), priceInSentence(price, locale: locale))
    }

    /// The one-time purchase's button (Android paywall_once / paywall_once_with_price).
    static func onceButton(price: String?, locale: InterfaceLocaleID) -> String {
        guard let price else { return locale.text("Pay once, yours forever") }
        return String(format: locale.text("%@ once, yours forever"), priceInSentence(price, locale: locale))
    }

    /// The window's main text: the two choices (Android paywall_body).
    static func body(brandName: String, sellsMonthlyPlan: Bool, locale: InterfaceLocaleID) -> String {
        guard sellsMonthlyPlan else {
            // A build without the monthly plan sells only the one-time purchase.
            return String(format: locale.text("Unlock all of %@ with a one-time purchase. No ads, no subscription."), brandName)
        }
        return String(
            format: locale.text("Unlock all of %@ with a monthly plan, or with a one-time purchase that unlocks everything forever. No ads."),
            brandName
        )
    }

    /// What App Review 3.1.2 wants next to a subscription's price: its name and length, that it renews by itself
    /// until cancelled, who charges it and how to cancel (Android paywall_monthly_terms, with Apple's wording).
    static func monthlyTerms(locale: InterfaceLocaleID) -> String {
        locale.text("Monthly plan: renews automatically every month until you cancel. Payment is charged to your Apple Account. Cancel any time in Settings, at least 24 hours before it renews.")
    }

    /// Why the App Store could not be used, in words (app-qa 18): offline, the App Store not answering, nothing
    /// to sell yet, or purchases turned off. Never a product ID or an error code: those go to the device log.
    static func storeProblem(_ problem: MinikStoreProblem, sellsMonthlyPlan: Bool, locale: InterfaceLocaleID) -> String {
        switch problem {
        case .offline:
            return locale.text("Can't reach the store right now. Check the internet and try again.")
        case .notAnswering:
            return locale.text("The App Store isn't answering right now. Please try again in a little while.")
        case .productUnavailable:
            if sellsMonthlyPlan {
                return locale.text("Purchases aren't available in the App Store right now. Please try again later.")
            }
            return locale.text("Unlock everything isn't available in the App Store right now. Please try again later.")
        case .purchasesNotAllowed:
            return locale.text("Purchases are turned off on this device. A parent can allow them in Settings > Screen Time.")
        }
    }

    /// The Parent Area's plan status (Android plus_plan_*). Nil when nothing was bought.
    static func planStatus(_ plan: MinikPlusPlan, brandName: String, locale: InterfaceLocaleID) -> String? {
        switch plan {
        case .none:
            return nil
        case .subscribed:
            return locale.text("Your monthly plan is active.")
        case .owned:
            return String(format: locale.text("All of %@ is yours forever."), brandName)
        case .ownedAndSubscribed:
            return String(
                format: locale.text("All of %@ is yours forever. You can cancel the monthly plan in Settings."),
                brandName
            )
        }
    }
}

/// Minik Plus: which of the two choices the window and the Parent Area offer (Android PaywallOffers). Each shows
/// with the App Store's price; while the App Store is being asked, or when it gave neither, both show without a
/// price (unavailable, with Try again); a choice the App Store answered without is hidden while the other one
/// can be bought.
struct MinikPlusChoices: Equatable {
    let showsMonthly: Bool
    let showsOnce: Bool
    /// Redeem code (an App Store offer code: a free week or month of the monthly plan, for new and lapsed
    /// subscribers) only where a code can help (app-qa 20): the App Store sells the monthly plan, and nothing is
    /// owned or subscribed. Owned forever or already on the plan, a code would give nothing.
    let showsRedeemCode: Bool

    init(sellsMonthlyPlan: Bool, monthlyLoaded: Bool, onceLoaded: Bool, plan: MinikPlusPlan = .none) {
        let nothingToSell = !monthlyLoaded && !onceLoaded
        showsMonthly = sellsMonthlyPlan && (monthlyLoaded || nothingToSell)
        showsOnce = onceLoaded || nothingToSell
        showsRedeemCode = sellsMonthlyPlan && monthlyLoaded && plan == .none
    }

    @MainActor
    init(_ commerce: MinikCommerceController) {
        self.init(
            sellsMonthlyPlan: commerce.sellsMonthlyPlan,
            monthlyLoaded: commerce.monthlyProduct != nil,
            onceLoaded: commerce.fullAccessProduct != nil,
            plan: commerce.plan
        )
    }
}

/// The colours of the window's buttons in every state, as on Android (activity_paywall): Start free week blue,
/// the monthly plan warm, the one-time purchase purple, Continue blue.
enum MinikPlusButtonLooks {
    static let startFreeWeek = MinikPretty.PillLook.blue
    static let monthly = MinikPretty.PillLook.warm
    static let once = MinikPretty.PillLook.purple
    static let `continue` = MinikPretty.PillLook.blue
}

/// One full-screen view for the welcome before the free week ("Try Minik Plus free for 7 days"),
/// the wall after it ("Your free week is over") and the buy screen a grown-up opens during it.
/// It covers every activity; each store action and link waits for the grown-up check.
@MainActor
struct MinikPlusPaywallView: View {
    @ObservedObject var commerce: MinikCommerceController
    let variant: ProductVariant
    /// The parent started the free week here (RootView starts the play reminders, Android 6095509).
    let onFreeWeekStarted: () -> Void

    @Environment(\.interfaceLocaleID) private var interfaceLocale
    @Environment(\.openURL) private var openURL
    @ScaledMetric(relativeTo: .body) private var textPercent: CGFloat = 100
    @State private var gatedAction: MinikPlusPaywallAction?
    /// Unlocked by the grown-up check; it runs once the check's sheet has gone.
    @State private var pendingAction: MinikPlusPaywallAction?
    @State private var restoreFoundNothing = false
    /// Apple's offer code sheet (Redeem code), after the grown-up check.
    @State private var showsOfferCodeRedemption = false
    private let releaseInformation = MinikReleaseInformation.load()

    init(commerce: MinikCommerceController, variant: ProductVariant, onFreeWeekStarted: @escaping () -> Void = {}) {
        self.commerce = commerce
        self.variant = variant
        self.onFreeWeekStarted = onFreeWeekStarted
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // An opaque layer that takes every touch: nothing under the wall can be reached.
                MinikPretty.sky
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {}
                    .accessibilityHidden(true)
                MinikSkyBackground()
                ScrollView {
                    content(width: geometry.size.width)
                        .frame(maxWidth: 540)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 20)
                        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
            }
        }
        .accessibilityAddTraits(.isModal)
        .sheet(item: $gatedAction, onDismiss: runPendingAction) { action in
            ParentalGateView(
                onCancel: { gatedAction = nil },
                onUnlock: {
                    pendingAction = action
                    gatedAction = nil
                }
            )
        }
        .offerCodeRedemption(isPresented: $showsOfferCodeRedemption) { _ in
            Task { await commerce.offerCodeRedemptionFinished() }
        }
        // Offline at launch, or the products not available yet: the App Store is asked again while
        // the window is up, and a later answer fills in the prices.
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                if !commerce.hasProductToSell, !commerce.isBusy {
                    await commerce.reloadStore()
                }
            }
        }
    }

    private func content(width: CGFloat) -> some View {
        MinikGlassPanel(padding: 0, cornerRadius: 28) {
            VStack(spacing: 14) {
                if canClose {
                    HStack {
                        Spacer(minLength: 0)
                        Button {
                            commerce.dismissRequestedPaywall()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(MinikPretty.softInk)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: interfaceLocale.text("Close")))
                    }
                }

                let artWidth = max(1, min(320, width * 0.7))
                MinikArtworkImage(name: MinikPretty.Art.welcome)
                    .frame(width: artWidth, height: artWidth / MinikPretty.Art.welcomeAspect)
                    .accessibilityHidden(true)

                Text(verbatim: interfaceLocale.text("For parents"))
                    .font(MinikPretty.bodyFont(15 * textScale))
                    .foregroundStyle(MinikPretty.purple)

                Text(verbatim: headline)
                    .font(MinikPretty.titleFont(28 * textScale))
                    .foregroundStyle(MinikPretty.navy)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text(verbatim: MinikPlusPaywallText.body(
                    brandName: brandName,
                    sellsMonthlyPlan: commerce.sellsMonthlyPlan,
                    locale: interfaceLocale
                ))
                .font(MinikPretty.bodyFont(18 * textScale))
                .foregroundStyle(MinikPretty.navy)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

                if commerce.plusAccess == .trialNotStarted {
                    // Before the week starts the app says how long it lasts, that everything is
                    // locked after it, and what unlocking costs.
                    Text(verbatim: freeWeekTerms)
                        .font(MinikPretty.bodyFont(16 * textScale))
                        .foregroundStyle(MinikPretty.softInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                actionButtons
                    .padding(.top, 4)

                statusMessage

                links
            }
            .padding(.horizontal, 22)
            .padding(.top, canClose ? 6 : 22)
            .padding(.bottom, 20)
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        VStack(spacing: 12) {
            if commerce.plusAccess == .trialNotStarted {
                Button {
                    request(.startFreeWeek)
                } label: {
                    MinikInkCenteredText(interfaceLocale.text("Start free week"), fontSize: 22 * textScale)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(MinikPretty.HeroButtonStyle(
                    look: MinikPlusButtonLooks.startFreeWeek,
                    fontSize: 22 * textScale,
                    minHeight: 58
                ))
                .disabled(commerce.isBusy)
                .accessibilityHint(Text(verbatim: interfaceLocale.text("Opens a grown-up check before contacting the App Store")))
            }

            // The two choices (owner, 24 December 2026; Android paywallMonthlyButton and paywallBuyButton): first
            // the monthly plan with the line that says it renews and how to cancel, then the one-time purchase.
            let choices = MinikPlusChoices(commerce)
            if choices.showsMonthly {
                VStack(spacing: 8) {
                    choiceButton(
                        MinikPlusPaywallText.monthlyButton(price: commerce.monthlyProduct?.displayPrice, locale: interfaceLocale),
                        look: MinikPlusButtonLooks.monthly,
                        product: commerce.monthlyProduct,
                        action: .subscribeMonthly
                    )
                    Text(verbatim: MinikPlusPaywallText.monthlyTerms(locale: interfaceLocale))
                        .font(MinikPretty.bodyFont(13 * textScale))
                        .foregroundStyle(MinikPretty.softInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
            }
            if choices.showsOnce {
                choiceButton(
                    commerce.sellsMonthlyPlan
                        ? MinikPlusPaywallText.onceButton(price: commerce.fullAccessProduct?.displayPrice, locale: interfaceLocale)
                        : MinikPlusPaywallText.unlockButton(price: commerce.fullAccessProduct?.displayPrice, locale: interfaceLocale),
                    look: MinikPlusButtonLooks.once,
                    product: commerce.fullAccessProduct,
                    action: .unlock
                )
            }

            if canClose {
                // During the free week (the daily window or the chip): back to the app. Leaving
                // the window buys nothing, so it needs no grown-up check, and it works while the
                // App Store is still being asked.
                Button {
                    commerce.dismissRequestedPaywall()
                } label: {
                    MinikInkCenteredText(interfaceLocale.text("Continue"), fontSize: 20 * textScale)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(MinikPretty.HeroButtonStyle(
                    look: MinikPlusButtonLooks.continue,
                    fontSize: 20 * textScale,
                    minHeight: 54
                ))
            }

            Button {
                request(.restore)
            } label: {
                MinikInkCenteredText(interfaceLocale.text("Restore Purchases"), fontSize: 18 * textScale)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(MinikPretty.HeroButtonStyle(
                look: MinikPretty.PillLook.white,
                fontSize: 18 * textScale,
                minHeight: 50
            ))
            .disabled(commerce.isBusy)
            .accessibilityHint(Text(verbatim: interfaceLocale.text("Opens a grown-up check before restoring App Store purchases")))

            if choices.showsRedeemCode {
                // An App Store offer code (a free week or month of the monthly plan, App Review 3.1.1: no codes of
                // the app's own). Apple's redemption sheet, after the grown-up check.
                Button {
                    request(.redeemCode)
                } label: {
                    MinikInkCenteredText(interfaceLocale.text("Redeem code"), fontSize: 18 * textScale)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(MinikPretty.HeroButtonStyle(
                    look: MinikPretty.PillLook.white,
                    fontSize: 18 * textScale,
                    minHeight: 50
                ))
                .disabled(commerce.isBusy)
                .accessibilityHint(Text(verbatim: interfaceLocale.text("Opens a grown-up check before contacting the App Store")))
            }
        }
    }

    /// One of the two choices: the App Store's price, or none and unavailable while it is not loaded. The spinner
    /// shows only while the App Store is being asked; when it did not answer (or has no such product yet) the
    /// button stays without a price, unavailable, and the message below offers Try again.
    private func choiceButton(
        _ title: String,
        look: MinikPretty.PillLook,
        product: CommerceProduct?,
        action: MinikPlusPaywallAction
    ) -> some View {
        Button {
            request(action)
        } label: {
            HStack(spacing: 10) {
                MinikInkCenteredText(title, fontSize: 22 * textScale)
                if product == nil && commerce.status == .loading {
                    ProgressView()
                        .tint(.white)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(MinikPretty.HeroButtonStyle(look: look, fontSize: 22 * textScale, minHeight: 58))
        .disabled(commerce.isBusy || product == nil)
        .opacity(product == nil && commerce.status != .loading ? 0.55 : 1)
        .accessibilityHint(Text(verbatim: interfaceLocale.text("Opens a grown-up check before contacting the App Store")))
    }

    @ViewBuilder
    private var statusMessage: some View {
        if commerce.isBusy {
            ProgressView {
                Text(verbatim: busyMessage)
                    .font(MinikPretty.bodyFont(15 * textScale))
                    .foregroundStyle(MinikPretty.softInk)
            }
        } else if outcomeMessage != nil || isStoreUnavailable || commerce.status == .failed {
            VStack(spacing: 8) {
                if let outcome = outcomeMessage {
                    Text(verbatim: outcome)
                        .font(MinikPretty.bodyFont(15 * textScale))
                        .foregroundStyle(MinikPretty.softInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if isStoreUnavailable || commerce.status == .failed {
                    storeUnavailableMessage
                }
            }
        }
    }

    /// The App Store did not answer, or it has neither product yet: the choices wait without a price,
    /// and Try again asks once more (the window also asks every 15 s). The message names the real
    /// reason; only a device that is offline is told to check the internet.
    private var storeUnavailableMessage: some View {
        VStack(spacing: 8) {
            Text(verbatim: storeProblemMessage)
                .font(MinikPretty.bodyFont(15 * textScale))
                .foregroundStyle(MinikPretty.color(0xC2416E))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            // The App Store's own answer (its error and code, or the missing product IDs) goes to the device log
            // only (MinikCommerceController.storeProblemDetail): no developer line in the player's UI (app-qa 21).
            Button {
                Task { await commerce.reloadStore() }
            } label: {
                Text(verbatim: interfaceLocale.text("Try again"))
                    .font(MinikPretty.titleFont(16 * textScale))
                    .foregroundStyle(MinikPretty.purple)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        }
    }

    /// Nothing to sell: the App Store did not answer, or has neither product yet.
    private var isStoreUnavailable: Bool {
        !commerce.hasProductToSell && commerce.status != .loading
    }

    /// Privacy Policy, Terms of Use (Apple's standard EULA, App Review 3.1.2 for the monthly plan) and
    /// Support, small, each behind the grown-up check. They wrap onto two lines where one is too narrow.
    private var links: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) { linkButtons }
            VStack(spacing: 0) { linkButtons }
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var linkButtons: some View {
        if releaseInformation.url(for: .privacyPolicy) != nil {
            linkButton(interfaceLocale.text("Privacy Policy"), action: .privacyPolicy)
        }
        if releaseInformation.url(for: .termsOfUse) != nil {
            linkButton(interfaceLocale.text("Terms of Use"), action: .termsOfUse)
        }
        if releaseInformation.url(for: .support) != nil {
            linkButton(interfaceLocale.text("Support"), action: .support)
        }
    }

    private func linkButton(_ title: String, action: MinikPlusPaywallAction) -> some View {
        Button {
            request(action)
        } label: {
            Text(verbatim: title)
                .font(MinikPretty.bodyFont(14 * textScale))
                .underline()
                .foregroundStyle(MinikPretty.softInk)
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(verbatim: interfaceLocale.text("Opens a grown-up check before leaving the app")))
    }

    // MARK: - Texts

    private var brandName: String {
        MinikPlusPaywallText.brandName(variant, locale: interfaceLocale)
    }

    private var headline: String {
        switch commerce.plusAccess {
        case .trialNotStarted:
            return String(format: interfaceLocale.text("Try %@ free for 7 days"), brandName)
        case .trialEnded:
            return interfaceLocale.text("Your free week is over")
        case .trial(let daysLeft):
            return MinikPlusPaywallText.daysLeft(daysLeft, locale: interfaceLocale)
        case .fullAccess:
            return interfaceLocale.text("Thank you! Everything is unlocked.")
        }
    }

    private var freeWeekTerms: String {
        if commerce.sellsMonthlyPlan {
            // Android paywall_start_terms: no price in it, the two buttons carry the prices.
            return interfaceLocale.text("After the free week, the whole app is locked until you choose the monthly plan or the one-time purchase.")
        }
        guard let price = commerce.fullAccessProduct?.displayPrice else {
            return interfaceLocale.text("Your free week lasts 7 days. After that, the whole app is locked until you unlock it with a one-time purchase.")
        }
        return String(
            format: interfaceLocale.text("Your free week lasts 7 days. After that, the whole app is locked until you unlock it with a one-time purchase of %@."),
            MinikPlusPaywallText.priceInSentence(price, locale: interfaceLocale)
        )
    }

    private var storeProblemMessage: String {
        MinikPlusPaywallText.storeProblem(commerce.storeProblem, sellsMonthlyPlan: commerce.sellsMonthlyPlan, locale: interfaceLocale)
    }

    private var busyMessage: String {
        switch commerce.status {
        case .purchasing:
            return interfaceLocale.text("Contacting the App Store…")
        case .restoring:
            return interfaceLocale.text("Restoring purchases…")
        default:
            return interfaceLocale.text("Checking purchases…")
        }
    }

    private var outcomeMessage: String? {
        switch commerce.status {
        case .pending:
            return interfaceLocale.text("Purchase approval is pending.")
        case .cancelled:
            return interfaceLocale.text("Purchase cancelled.")
        case .ready where restoreFoundNothing:
            return interfaceLocale.text("No earlier purchase was found.")
        default:
            return nil
        }
    }

    // MARK: - Actions

    /// The wall closes by itself once the app is unlocked; during the free week the buy screen a
    /// grown-up opened can be closed.
    private var canClose: Bool {
        !commerce.plusAccess.isLocked
    }

    private var textScale: CGFloat {
        min(1.3, max(0.9, textPercent / 100))
    }

    private func request(_ action: MinikPlusPaywallAction) {
        restoreFoundNothing = false
        gatedAction = action
    }

    private func runPendingAction() {
        guard let action = pendingAction else { return }
        pendingAction = nil
        switch action {
        case .startFreeWeek:
            Task {
                await commerce.startFreeWeek()
                if case .trial = commerce.plusAccess {
                    onFreeWeekStarted()
                }
                // Android 5700e01: the parents' worksheets-by-email offer, once, once the week has started.
                if !commerce.plusAccess.isLocked { ParentEmailOffer.shared.showAfterFreeWeek(product: variant) }
            }
        case .unlock:
            Task { await commerce.purchaseFullAccess() }
        case .subscribeMonthly:
            Task { await commerce.purchaseMonthlyPlan() }
        case .redeemCode:
            showsOfferCodeRedemption = true
        case .restore:
            Task {
                await commerce.restorePurchases()
                restoreFoundNothing = commerce.status == .ready && commerce.plusAccess != .fullAccess
            }
        case .privacyPolicy:
            if let url = releaseInformation.url(for: .privacyPolicy) { openURL(url) }
        case .termsOfUse:
            if let url = releaseInformation.url(for: .termsOfUse) { openURL(url) }
        case .support:
            if let url = releaseInformation.url(for: .support) { openURL(url) }
        }
    }
}

private enum MinikPlusPaywallAction: String, Identifiable {
    case startFreeWeek
    case unlock
    case subscribeMonthly
    case restore
    case redeemCode
    case privacyPolicy
    case termsOfUse
    case support

    var id: String { rawValue }
}

/// The note after full access was bought or restored; the wall has closed and the app goes on
/// where it was.
struct MinikPlusUnlockThanks: View {
    @Environment(\.interfaceLocaleID) private var interfaceLocale

    init() {}

    var body: some View {
        Label {
            Text(verbatim: interfaceLocale.text("Thank you! Everything is unlocked."))
        } icon: {
            Image(systemName: "checkmark.seal.fill")
        }
        .font(MinikPretty.titleFont(17))
        .foregroundStyle(MinikPretty.color(0x1F8A5B))
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background {
            Capsule(style: .continuous)
                .fill(Color.white)
                .shadow(color: MinikPretty.shadowInk.opacity(0.18), radius: 10, x: 0, y: 4)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
    }
}

/// Minik Plus: the small "N days left in your free week" chip on the main screen. A tap opens the
/// grown-up check, then the buy screen (the intro holds the check's sheet). It shows nothing
/// outside the free week.
struct MinikPlusFreeWeekChip: View {
    @ObservedObject var commerce: MinikCommerceController
    let fontSize: CGFloat
    let onTap: () -> Void
    @Environment(\.interfaceLocaleID) private var interfaceLocale

    init(commerce: MinikCommerceController, fontSize: CGFloat, onTap: @escaping () -> Void) {
        self.commerce = commerce
        self.fontSize = fontSize
        self.onTap = onTap
    }

    var body: some View {
        if case .trial(let daysLeft) = commerce.plusAccess {
            Button(action: onTap) {
                Label {
                    Text(verbatim: MinikPlusPaywallText.daysLeft(daysLeft, locale: interfaceLocale))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                } icon: {
                    Image(systemName: "gift.fill")
                }
                .font(MinikPretty.bodyFont(fontSize))
                .foregroundStyle(MinikPretty.color(0x6A55D6))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .background {
                    Capsule(style: .continuous)
                        .fill(MinikPretty.lavender)
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(MinikPretty.lavenderRim, lineWidth: 1.5)
                        }
                }
            }
            .buttonStyle(MinikPretty.PressScaleStyle())
            .accessibilityHint(Text(verbatim: interfaceLocale.text("Opens a grown-up check before contacting the App Store")))
        }
    }
}
