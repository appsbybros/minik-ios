import Foundation

/// Port of `ui/NoAdsActivity.kt` (Android cc31da2).
///
/// The No ads window (owner, 2026-12-29), opened from Home and from Settings. Everything in the game stays playable;
/// paying only removes the ads between games:
/// - the monthly plan, with the App Store's price per month and the line that it renews and can be cancelled;
/// - the one-time purchase, with the App Store's price, yours forever;
/// - Restore purchase and "I have a code" (access codes, [CodesFirebase]).
/// Prices come only from the App Store (Product.displayPrice), placed in the sentence by [PriceText]. With no-ads
/// access the window shows the status instead (and Manage subscription while a monthly plan runs). Buying, restoring,
/// codes, Manage subscription and the two links go through the grown-ups' step (FamilyBridge.adultGate), as Settings'
/// outside links do. Built like Settings (BasketballJourneyActivity.settings): the same card, close X, buttons and
/// background.
///
/// iOS differences:
/// - The texts that name Google Play are the iOS words (NoAdsText): App Store, Apple Account, the device's Settings.
/// - Apple 3.1.2: the monthly plan's line names the plan and its length, the automatic renewal and how to cancel, and
///   two links follow it: Terms of Use (Apple's standard EULA) and the privacy policy (minik_swish_privacy_policy_url_ios).
/// - Restore purchase asks the App Store first (AppStore.sync); a player who cancels its sign-in gets no error.
/// - Manage subscription opens Apple's subscriptions sheet.
/// - Not ported: the debug-only QA states (qaCapture, qaState, language) of Android's screenshots. The purchases' App
///   Review screenshot is the App Store capture "tripleshot.noAds" (TripleShotScreenshot.sampleStorePrices).
final class NoAdsActivity: AActivity, NoAdsBillingListener {
    private var billing: NoAdsBilling!
    private var body: ALinearLayout!
    private var offers: ALinearLayout!
    private var statusBox: ALinearLayout!
    private var statusTitle: ATextView!
    private var statusDetail: ATextView!
    private var manageButton: TripleShotButton!
    private var monthlyFrame: AFrameLayout!
    private var monthlyButton: TripleShotButton!
    private var monthlyProgress: AProgressBar!
    private var monthlyTerms: ATextView!
    private var links: EqualHeightRow!
    private var onceFrame: AFrameLayout!
    private var onceButton: TripleShotButton!
    private var onceProgress: AProgressBar!
    private var storeError: ATextView!
    private var retryButton: TripleShotButton!
    private var message: ATextView!
    /** "Have a referral code?" (or the recorded agent's code), the window's last line. */
    private var agentLine: ATextView!

    /** The store's prices, once it answered (nil: not offered, or not answered yet). */
    private var monthlyPrice: String? = nil
    private var oncePrice: String? = nil
    /** The store answered the product question completely (a product missing from the answer is then not offered). */
    private var pricesAnswered = false
    /** The player tapped a choice, Restore or Try again here: the store's answer is scrolled into view. */
    private var playerActed = false

    private lazy var watchdog = PurchaseWatchdog { [weak self] in
        self?.onStoreProblemText(NoAdsText.get(R.string.no_ads_purchase_not_started))
    }
    private var accessListener: NoAdsAccess.ListenerToken? = nil

    private let ink = argbInt(0xff243850)
    private let errorInk = argbInt(0xffc62828)

    /** The screen in its texts' language, whatever the device's (AppLanguageContext). */
    override func attachBaseContext(_ newBase: AContext) { super.attachBaseContext(AppLanguageContext.wrap(newBase)) }

    override func onCreate(_ savedInstanceState: ABundle?) {
        // The grown-ups' step and the code window take callbacks and are not restored after a recreation.
        super.onCreate(nil)
        FamilySkyUi.watch(root: window.decorView)
        TripleShotControls.watch(root: window.decorView)
        window.decorView.layoutDirection = resources.configuration.layoutDirection
        AWindowCompat.setDecorFitsSystemWindows(window, true)
        window.statusBarColor = argbInt(0xFFFFFDF5)
        AWindowCompat.getInsetsController(window, window.decorView).isAppearanceLightStatusBars = true
        buildWindow()
        billing = NoAdsBilling(listener: self)
        accessListener = NoAdsAccess.addListener { [weak self] _ in
            guard let self = self, !self.isFinishing else { return }
            self.renderStatus()
        }
        renderStatus()
        if let sample = TripleShotScreenshot.sampleStorePrices {
            // App Store captures only (the purchases' App Review screenshot): the Simulator has no products.
            onPricesLoaded(monthlyPrice: sample.monthly, oncePrice: sample.once, complete: true)
        } else {
            showPriceLoading()
            billing.connect()
        }
        // A purchase made on another device, a restored code or the store's answer may already remove the ads.
        NoAdsAccess.refresh { [weak self] _, _ in
            guard let self = self, !self.isFinishing else { return }
            self.renderStatus()
        }
    }

    override func onPause() {
        // The App Store's purchase sheet opened over the window: the purchase started.
        watchdog.cancel()
        super.onPause()
    }

    override func onResume() {
        super.onResume()
        // A pending payment may have completed meanwhile.
        if statusBox != nil { renderStatus() }
        if agentLine != nil { renderAgentLine() }
    }

    override func onDestroy() {
        watchdog.cancel()
        NoAdsAccess.removeListener(accessListener)
        accessListener = nil
        billing?.end()
        super.onDestroy()
    }

    // MARK: The window

    private func dp(_ v: Int) -> Int { return (Float(v) * resources.displayMetrics.density).toInt() }

    private func label(_ text: String, _ size: Float, bold: Bool = false, start: Bool = true) -> ATextView {
        let view = ATextView()
        view.text = text
        view.textSize = size
        view.setTextColor(ink)
        if bold { view.setTypeface(view.typeface, ATypeface.BOLD) }
        view.gravity = (start ? AGravity.START : AGravity.CENTER_HORIZONTAL) | AGravity.CENTER_VERTICAL
        view.textAlignment = start ? AView.TEXT_ALIGNMENT_VIEW_START : AView.TEXT_ALIGNMENT_CENTER
        view.textDirection = AView.TEXT_DIRECTION_LOCALE
        view.setPadding(dp(4), dp(6), dp(4), dp(6))
        return view
    }

    /** The game's raised button, as Settings' (TripleShotButton centres the letters on the face, ui-rules 1). */
    private func button(_ text: String, _ color: Int, _ action: @escaping () -> Void) -> TripleShotButton {
        let view = TripleShotButton()
        view.text = text
        view.isAllCaps = false
        view.textSize = 18
        view.minHeight = dp(56)
        view.minimumHeight = dp(56)
        view.gravity = AGravity.CENTER
        view.textDirection = AView.TEXT_DIRECTION_LOCALE
        // A long label wraps and the button grows: never cut (app-qa 2).
        view.maxLines = 4
        view.ellipsize = nil
        view.setPadding(dp(14), dp(10), dp(14), dp(10))
        view.setOnClickListener { _ in action() }
        FamilyMenu.style(v: view, color: color)
        view.setTextColor(FamilyMenu.INK)
        return view
    }

    private func spinner() -> AProgressBar {
        let view = AProgressBar()
        view.isIndeterminate = true
        view.visibility = AView.GONE
        // Above the raised button, at its end.
        view.translationZ = Float(dp(12))
        return view
    }

    /** A price button with its loading spinner at the end. */
    private func priceFrame(_ button: TripleShotButton, _ progress: AProgressBar) -> AFrameLayout {
        let frame = AFrameLayout()
        frame.addView(button, AFrameLayout.LayoutParams(-1, -2))
        let params = AFrameLayout.LayoutParams(dp(26), dp(26), AGravity.END | AGravity.CENTER_VERTICAL)
        params.marginEnd = dp(16)
        frame.addView(progress, params)
        return frame
    }

    private func buildWindow() {
        let root = AFrameLayout()
        root.setBackgroundColor(argbInt(0xFFFFFDF5))
        let picture = AImageView()
        picture.setImageResource(R.drawable.triple_shot_court_background)
        picture.setAlpha(0.22)
        picture.scaleType = AImageView.ScaleType.CENTER_CROP
        picture.contentDescription = nil
        root.addView(picture, AFrameLayout.LayoutParams(-1, -1))
        let scroll = AScrollView()
        scroll.isFillViewport = true
        scroll.setTag("no-ads-scroll")
        let panel = FamilyReadingPanel()
        let body = ALinearLayout()
        body.orientation = ALinearLayout.VERTICAL
        body.setPadding(dp(18), dp(18), dp(18), dp(24))
        let face = FamilySkyDrawable()
        face.setColor(argbInt(0xfaffffff))
        face.cornerRadius = Float(dp(22))
        body.background = face
        self.body = body
        let closeRow = ALinearLayout()
        closeRow.gravity = AGravity.END | AGravity.CENTER_VERTICAL
        closeRow.setPadding(0, dp(1), 0, dp(8))
        let close = TripleShotButton()
        close.isAllCaps = false
        close.setOnClickListener { [weak self] _ in self?.finish() }
        TripleShotControls.icon(button: close, kind: "close", label: getString(R.string.no_ads_close))
        close.setTag("fixed-close")
        TripleShotControls.keepInCorner(button: close)
        closeRow.addView(close, ALinearLayout.LayoutParams(dp(52), dp(52)))
        body.addView(closeRow)
        let title = label(getString(R.string.no_ads_title), 26, bold: true, start: false)
        title.setTag("no-ads-title")
        body.addView(title)

        // With no-ads access: what removes the ads, and Manage subscription while a monthly plan runs.
        statusBox = ALinearLayout()
        statusBox.orientation = ALinearLayout.VERTICAL
        statusBox.visibility = AView.GONE
        statusTitle = label("", 21, bold: true, start: false)
        statusTitle.setTextColor(FamilyMenu.INK)
        statusDetail = label("", 16)
        manageButton = button(getString(R.string.no_ads_manage_subscription), FamilyMenu.LEARN) { [weak self] in
            self?.adult { self?.openManageSubscription() }
        }
        statusBox.addView(statusTitle, params(top: 10))
        statusBox.addView(statusDetail, params(top: 6))
        statusBox.addView(manageButton, params(top: 14))
        body.addView(statusBox, ALinearLayout.LayoutParams(-1, -2))

        // Without it: the two ways to remove the ads, Restore purchase and "I have a code".
        offers = ALinearLayout()
        offers.orientation = ALinearLayout.VERTICAL
        offers.addView(label(getString(R.string.no_ads_intro), 16), params(top: 8))
        monthlyButton = button(getString(R.string.no_ads_monthly), FamilyMenu.LEARN) { [weak self] in
            self?.adult { self?.buy(.MONTHLY) }
        }
        monthlyButton.setTag("no-ads-monthly")
        monthlyProgress = spinner()
        monthlyFrame = priceFrame(monthlyButton, monthlyProgress)
        offers.addView(monthlyFrame, params(top: 14))
        monthlyTerms = label(NoAdsText.get(R.string.no_ads_monthly_terms), 14)
        monthlyTerms.setAlpha(0.9)
        offers.addView(monthlyTerms, params(top: 2))
        // Apple 3.1.2: working links to the Terms of Use (EULA) and the privacy policy, with the monthly plan.
        links = EqualHeightRow()
        links.setTag("no-ads-links")
        let terms = button(NoAdsText.pick(NoAdsText.termsOfUse), argbInt(0xffe3f0ff)) { [weak self] in
            self?.adult { self?.openLink(TripleShotStoreConfig.TERMS_OF_USE_URL) }
        }
        terms.textSize = 15
        terms.setTag("no-ads-terms")
        let privacy = button(NoAdsText.pick(NoAdsText.privacyPolicy), argbInt(0xffe3f0ff)) { [weak self] in
            guard let self = self else { return }
            let url = self.getString(R.string.minik_swish_privacy_policy_url_ios).ktrim()
            self.adult { self.openLink(url) }
        }
        privacy.textSize = 15
        privacy.setTag("no-ads-privacy")
        let termsParams = ALinearLayout.LayoutParams(0, -2, 1)
        termsParams.marginEnd = dp(5)
        links.addView(terms, termsParams)
        let privacyParams = ALinearLayout.LayoutParams(0, -2, 1)
        privacyParams.marginStart = dp(5)
        links.addView(privacy, privacyParams)
        offers.addView(links, params(top: 6))
        onceButton = button(getString(R.string.no_ads_once), FamilyMenu.PLAY) { [weak self] in
            self?.adult { self?.buy(.FULL_ACCESS) }
        }
        onceButton.setTag("no-ads-once")
        onceProgress = spinner()
        onceFrame = priceFrame(onceButton, onceProgress)
        offers.addView(onceFrame, params(top: 10))
        // The store's answer in the error colour, directly above the button that retries it (app-qa 18).
        storeError = label("", 15)
        storeError.setTextColor(errorInk)
        storeError.visibility = AView.GONE
        storeError.setTag("no-ads-error")
        offers.addView(storeError, params(top: 12))
        retryButton = button(getString(R.string.no_ads_try_again), argbInt(0xffffe082)) { [weak self] in
            guard let self = self else { return }
            self.playerActed = true
            self.showPriceLoading()
            self.billing.connect()
        }
        retryButton.visibility = AView.GONE
        retryButton.setTag("no-ads-retry")
        offers.addView(retryButton, params(top: 2))
        // Restore purchase and "I have a code" side by side, equally tall, growing with longer labels.
        let row = EqualHeightRow()
        row.setTag("no-ads-row")
        let restore = button(getString(R.string.no_ads_restore), FamilyMenu.SAVED) { [weak self] in
            self?.adult { self?.restore() }
        }
        restore.setTag("no-ads-restore")
        let restoreParams = ALinearLayout.LayoutParams(0, -2, 1)
        row.addView(restore, restoreParams)
        if TripleShotStoreConfig.OFFERS_ACCESS_CODES || TripleShotStoreConfig.REDEEMS_APP_STORE_OFFER_CODES {
            let code = button(getString(R.string.no_ads_code), argbInt(0xffffe082)) { [weak self] in self?.enterCode() }
            code.setTag("no-ads-code")
            restoreParams.marginEnd = dp(5)
            let codeParams = ALinearLayout.LayoutParams(0, -2, 1)
            codeParams.marginStart = dp(5)
            row.addView(code, codeParams)
        }
        offers.addView(row, params(top: 18))
        body.addView(offers, ALinearLayout.LayoutParams(-1, -2))

        // Answers of Restore purchase and "I have a code", under them.
        message = label("", 15)
        message.visibility = AView.GONE
        message.setTag("no-ads-message")
        body.addView(message, params(top: 10))

        // The sales agent's referral code (Android Basketball's NoAdsActivity, as Minik Plus's Parent Area): a small
        // line at the end, in every state, behind the grown-ups' step; once an agent is recorded it only says which code.
        agentLine = ATextView()
        agentLine.textSize = 15
        agentLine.setTextColor(ink)
        agentLine.gravity = AGravity.CENTER
        agentLine.textAlignment = AView.TEXT_ALIGNMENT_CENTER
        agentLine.textDirection = AView.TEXT_DIRECTION_LOCALE
        agentLine.includeFontPadding = false
        agentLine.minHeight = dp(48)
        agentLine.setPadding(dp(8), dp(6), dp(8), dp(6))
        agentLine.setTag("agent-code-entry")
        agentLine.setOnClickListener { [weak self] _ in
            guard let self = self, AgentReferrals.agentId() == nil else { return }
            self.adult { [weak self] in self?.openAgentCode() }
        }
        body.addView(agentLine, params(top: 14))
        renderAgentLine()

        let bodyParams = AFrameLayout.LayoutParams(resources.configuration.smallestScreenWidthDp >= 600 ? dp(680) : -1, -2,
                                                   AGravity.TOP | AGravity.CENTER_HORIZONTAL)
        bodyParams.setMargins(dp(14), dp(14), dp(14), dp(20))
        panel.addView(body, bodyParams)
        scroll.addView(panel)
        root.addView(scroll, AFrameLayout.LayoutParams(-1, -1))
        let frame = AFrameLayout()
        frame.setBackgroundColor(argbInt(0xFFFFFDF5))
        frame.addView(root, AFrameLayout.LayoutParams(-1, -1))
        AViewCompat.setOnApplyWindowInsetsListener(frame) { v, insets in
            let bars = insets.getInsets(AWindowInsetsCompat.Types.systemBars() | AWindowInsetsCompat.Types.displayCutout())
            v.setPadding(bars.left, bars.top, bars.right, bars.bottom)
            return insets
        }
        setContentView(frame)
        AViewCompat.requestApplyInsets(frame)
    }

    private func params(top: Int) -> ALinearLayout.LayoutParams {
        let params = ALinearLayout.LayoutParams(-1, -2)
        params.topMargin = dp(top)
        return params
    }

    private var rtl: Bool { return resources.configuration.layoutDirection == AView.LAYOUT_DIRECTION_RTL }

    /** "29.90 ₪ / month" in the screen's direction ([PriceText]). */
    func monthlyLabel(_ formattedPrice: String) -> String {
        return PriceText.label(getString(R.string.no_ads_monthly_with_price), formattedPrice, rtlScreen: rtl)
    }

    /** "199.00 ₪ once, yours forever" in the screen's direction ([PriceText]). */
    func onceLabel(_ formattedPrice: String) -> String {
        return PriceText.label(getString(R.string.no_ads_once_with_price), formattedPrice, rtlScreen: rtl)
    }

    // MARK: Status

    private func renderStatus() {
        let status = NoAdsAccess.status()
        let offering = NoAdsPlanPolicy.showsOffers(status)
        offers.visibility = offering ? AView.VISIBLE : AView.GONE
        statusBox.visibility = offering ? AView.GONE : AView.VISIBLE
        if !offering { message.visibility = AView.GONE }
        switch status {
        case .OWNED: show(R.string.no_ads_status_owned, R.string.no_ads_status_owned_detail)
        case .OWNED_AND_SUBSCRIBED: show(R.string.no_ads_status_owned, R.string.no_ads_status_owned_and_subscribed_detail)
        case .SUBSCRIBED: show(R.string.no_ads_status_subscribed, R.string.no_ads_status_subscribed_detail)
        case .CODE: show(R.string.no_ads_status_code, R.string.no_ads_status_code_detail)
        case .NONE: break
        }
        manageButton.visibility = NoAdsPlanPolicy.showsManageSubscription(status) ? AView.VISIBLE : AView.GONE
    }

    private func show(_ title: AStringRes, _ detail: AStringRes) {
        statusTitle.text = NoAdsText.get(title)
        statusDetail.text = NoAdsText.get(detail)
    }

    // MARK: Prices and the store

    /** Each choice with its price once the store gave it ([PaywallOffers]); spinners on the ones still waiting. */
    private func renderChoices(loading: Bool, busy: Bool = false) {
        let state = PaywallOffers.decide(answered: pricesAnswered, monthlyPrice: monthlyPrice, oncePrice: oncePrice)
        monthlyFrame.visibility = state.showMonthly ? AView.VISIBLE : AView.GONE
        monthlyTerms.visibility = state.showMonthlyTerms ? AView.VISIBLE : AView.GONE
        links.visibility = state.showMonthlyTerms ? AView.VISIBLE : AView.GONE
        onceFrame.visibility = state.showOnce ? AView.VISIBLE : AView.GONE
        monthlyButton.text = state.monthlyPrice.map { monthlyLabel($0) } ?? getString(R.string.no_ads_monthly)
        onceButton.text = state.oncePrice.map { onceLabel($0) } ?? getString(R.string.no_ads_once)
        monthlyProgress.visibility = busy || (loading && state.monthlyPrice == nil) ? AView.VISIBLE : AView.GONE
        onceProgress.visibility = busy || (loading && state.oncePrice == nil) ? AView.VISIBLE : AView.GONE
    }

    private func showPriceLoading(busy: Bool = false) {
        storeError.visibility = AView.GONE
        retryButton.visibility = AView.GONE
        renderChoices(loading: true, busy: busy)
    }

    func onPricesLoaded(monthlyPrice: String?, oncePrice: String?, complete: Bool) {
        self.monthlyPrice = monthlyPrice
        self.oncePrice = oncePrice
        pricesAnswered = complete
        renderChoices(loading: false)
        if complete {
            storeError.visibility = AView.GONE
            retryButton.visibility = AView.GONE
        } else {
            // A question failed: its choice waits without a price, with the reason and Try again.
            showStoreProblem(billing.lastProblem)
        }
    }

    func onStoreUnavailable(_ problem: StoreProblem) {
        watchdog.cancel()
        renderChoices(loading: false)
        showStoreProblem(problem)
    }

    private func showStoreProblem(_ problem: StoreProblem) {
        onStoreProblemText(NoAdsText.get(problem.messageRes))
    }

    private func onStoreProblemText(_ text: String) {
        storeError.text = text
        storeError.setTextColor(errorInk)
        storeError.visibility = AView.VISIBLE
        retryButton.visibility = AView.VISIBLE
        renderChoices(loading: false)
        reveal(storeError, retryButton)
    }

    func onPurchased() {
        watchdog.cancel()
        AToast.makeText(self, getString(R.string.no_ads_thank_you), AToast.LENGTH_LONG).show()
        renderStatus()
    }

    func onPending() {
        watchdog.cancel()
        renderChoices(loading: false)
        // Not an error: the payment is on its way.
        storeError.text = NoAdsText.get(R.string.no_ads_pending)
        storeError.setTextColor(ink)
        storeError.visibility = AView.VISIBLE
        retryButton.visibility = AView.GONE
        reveal(storeError, storeError)
    }

    func onCanceled() {
        // Stay; the player can choose again.
        watchdog.cancel()
    }

    /** After the player acted, the answer under the choices is scrolled into view (it may be below a small screen). */
    private func reveal(_ top: AView, _ bottom: AView) {
        if !playerActed { return }
        top.post { [weak self, weak top, weak bottom] in
            guard let self = self, let top = top, let bottom = bottom else { return }
            if self.isFinishing || top.visibility != AView.VISIBLE { return }
            let end = bottom.visibility == AView.VISIBLE ? bottom.bottom - top.top : top.height
            top.requestRectangleOnScreen(ARect(0, 0, top.width, end), false)
        }
    }

    // MARK: Actions

    private func adult(_ action: @escaping () -> Void) {
        FamilyBridge.adultGate(self) { action() }
    }

    private func buy(_ product: NoAdsProduct) {
        playerActed = true
        message.visibility = AView.GONE
        watchdog.start()
        billing.launchPurchase(product)
    }

    private func restore() {
        playerActed = true
        message.visibility = AView.GONE
        showPriceLoading(busy: true)
        NoAdsAccess.refresh(syncWithAppStore: true) { [weak self] hasNoAds, storeAnswered in
            guard let self = self, !self.isFinishing, !self.isDestroyed else { return }
            if hasNoAds {
                self.onPurchased()
            } else if !storeAnswered {
                // The App Store didn't answer the restore (a player who cancelled its sign-in just stays here).
                if let problem = NoAdsBilling.lastSyncProblem { self.onStoreUnavailable(problem) } else { self.renderChoices(loading: false) }
            } else {
                if self.pricesAnswered {
                    self.onPricesLoaded(monthlyPrice: self.monthlyPrice, oncePrice: self.oncePrice, complete: true)
                } else {
                    self.billing.connect()
                }
                self.showMessage(NoAdsText.get(R.string.no_ads_restore_none))
            }
        }
    }

    /** "I have a code": the code window, or, until the code server is set up, a friendly "not available yet". */
    private func enterCode() {
        message.visibility = AView.GONE
        if !TripleShotStoreConfig.OFFERS_ACCESS_CODES && TripleShotStoreConfig.REDEEMS_APP_STORE_OFFER_CODES {
            // iOS: Apple's own offer-code sheet (App Review 3.1.1); a redeemed code shows up as an App Store entitlement.
            adult { [weak self] in
                guard let self = self, !self.isFinishing else { return }
                NoAdsBilling.presentOfferCodeRedeemSheet(self) { [weak self] in
                    guard let self = self, !self.isFinishing else { return }
                    self.renderStatus()
                }
            }
            return
        }
        if !CodesFirebase.isConfigured {
            showMessage(getString(R.string.no_ads_code_not_available))
            return
        }
        adult { [weak self] in
            guard let self = self, !self.isFinishing else { return }
            CodeEntryDialog.show(self) { [weak self] accepted in
                guard let self = self, accepted else { return }
                AToast.makeText(self, self.getString(R.string.no_ads_code_accepted), AToast.LENGTH_LONG).show()
                self.renderStatus()
            }
        }
    }

    /** The last line: hidden without easycallandanswer's options; the recorded code; or "Have a referral code?". */
    private func renderAgentLine() {
        agentLine.visibility = AgentReferrals.enabled ? AView.VISIBLE : AView.GONE
        if !AgentReferrals.enabled { return }
        if let agent = AgentReferrals.agentId() {
            agentLine.text = getString(R.string.agent_code_recorded, agent)
            agentLine.paintFlags = agentLine.paintFlags & ~APaint.UNDERLINE_TEXT_FLAG
            agentLine.isClickable = false
            agentLine.isFocusable = false
        } else {
            agentLine.text = getString(R.string.agent_code_entry)
            agentLine.paintFlags = agentLine.paintFlags | APaint.UNDERLINE_TEXT_FLAG
            agentLine.isClickable = true
            agentLine.isFocusable = true
        }
    }

    private func openAgentCode() {
        if isFinishing { return }
        AgentCodeDialog.show(self) { [weak self] in self?.renderAgentLine() }
    }

    private func showMessage(_ text: String) {
        message.text = text
        message.visibility = AView.VISIBLE
        playerActed = true
        reveal(message, message)
    }

    private func openManageSubscription() {
        NoAdsBilling.showManageSubscriptions(self) { [weak self] in
            guard let self = self else { return }
            AToast.makeText(self, NoAdsText.get(R.string.no_ads_cannot_open_link), AToast.LENGTH_LONG).show()
        }
    }

    /** Terms of Use or the privacy policy in the browser. */
    private func openLink(_ url: String) {
        do {
            try startActivity(AIntent(AIntent.ACTION_VIEW, AUri.parse(url)))
        } catch {
            AToast.makeText(self, getString(R.string.minik_swish_cannot_open_link), AToast.LENGTH_LONG).show()
        }
    }

    /** Opens the window (Home's No ads button and Settings). */
    static func open(_ context: AContext) {
        do {
            try context.startActivity(AIntent(context, NoAdsActivity.self))
        } catch {
            ALog.w("NoAdsActivity", "The No ads window could not open: \(error)")
        }
    }
}
