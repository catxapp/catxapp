import Foundation

enum AppTab: Hashable {
    case search
    case metals
    case cart
    case clients
    case settings
}

enum EarlyProTrialBannerDismissal {
    static let dismissedAtKey = "earlyProTrialBanner.dismissedAt"
    static let hideDuration: TimeInterval = 7 * 24 * 60 * 60
}

@MainActor
@Observable
final class AppModel {
    let catalog = CatalogStore()
    let pgm = PGMPriceService()
    let metalCharts = MetalChartStore()
    let nationalAverageHistory = PriceHistoryStore(fileName: "national-average-samples.json", minimumSpacing: 60)
    let settings = SettingsStore()
    let cart = CartStore()
    let savedCarts = SavedCartsStore()
    let clients = ClientsStore()
    let invoices = InvoiceArchiveStore()
    let subscription = SubscriptionManager()
    let recent = RecentSearchStore()
    let freeLookups = FreeLookupQuota()

    var searchQuery = ""
    var selectedTab: AppTab = .search
    var showPaywall = false
    var showProExitFeedback = false
    var paywallFocus: PaywallFocus = .essential
    var showSaveCartSheet = false
    var addToCartConverter: CatalyticConverter?
    var openPricingSettings = false
    var openInvoices = false
    var metalToOpen: MarketItem?
    var pendingSearchCode: String?
    /// Invoice creation is open. StoreKit messages wait until it closes.
    var invoiceSheetPresented = false
    private var reviewAfterSavedCart = false
    private var reviewAfterInvoice = false
    /// Paywall, the Pro question, or a billing problem in this launch. Skip the rating sheet.
    private var blockedReviewThisSession = false
    /// Last time the Search Pro-trial banner was closed. Hidden for 7 days after a dismiss.
    private(set) var earlyProTrialBannerDismissedAt: Date? = {
        let stored = UserDefaults.standard.double(forKey: EarlyProTrialBannerDismissal.dismissedAtKey)
        guard stored > 0 else { return nil }
        return Date(timeIntervalSince1970: stored)
    }()

    func bootstrap() async {
        freeLookups.refreshIfNeeded()
        await freeLookups.resolveLimit()
        subscription.startListeningForTransactions()
        subscription.startListeningForStoreMessages()
        await catalog.load()
        pgm.loadConfig()
        await refreshLiveMarket()
        await subscription.loadProducts()
        if subscription.hasLiveMarketAccess {
            Task { await metalCharts.refresh() }
        }
    }

    func price(for converter: CatalyticConverter) -> Double {
        let marginPercent = subscription.hasProAccess ? settings.marginPercent : 0
        return PriceCalculator.displayPrice(
            anchorPrice: converter.anchorPrice,
            marginPercent: marginPercent,
            anchorIndex: pgm.config?.anchorIndex ?? 1,
            currentIndex: pgm.currentIndex()
        )
    }

    /// Live Kitco-scaled median across positive catalog anchors (no Pro margin).
    var catalogMedianPayPrice: Double? {
        let anchorMedian = catalog.medianPositiveAnchorPrice
        guard catalog.isLoaded, anchorMedian > 0 else { return nil }
        return PriceCalculator.displayPrice(
            anchorPrice: anchorMedian,
            marginPercent: 0,
            anchorIndex: pgm.config?.anchorIndex ?? 1,
            currentIndex: pgm.currentIndex()
        )
    }

    func priceLabel(for converter: CatalyticConverter) -> String {
        PriceCalculator.formattedPrice(
            anchorPrice: converter.anchorPrice,
            displayPrice: price(for: converter)
        )
    }

    func searchResults(query: String, limit: Int = 25) async -> [CatalyticConverter] {
        await catalog.searchAsync(query: query, limit: limit)
    }

    /// Unlimited when subscribed; otherwise the local weekly free quota.
    var canPerformLookup: Bool {
        subscription.hasLookupAccess || freeLookups.hasRemaining
    }

    @discardableResult
    func performSearch() -> Bool {
        freeLookups.refreshIfNeeded()
        guard canPerformLookup else {
            presentPaywall(focus: .essential)
            return false
        }
        return true
    }

    /// Call when the user successfully views a converter price. Consumes a free lookup when not subscribed.
    /// Search uses `usedThisWeek` from that lookup to show the trial banner. A successful lookup does not auto-present the trial sheet.
    @discardableResult
    func recordSuccessfulLookup() -> Bool {
        if subscription.hasLookupAccess {
            AppReviewPrompt.recordSuccessfulLookup(allowPrompt: canAskForReview)
            return true
        }
        freeLookups.refreshIfNeeded()
        guard freeLookups.consume() else {
            presentPaywall(focus: .essential)
            return false
        }
        AppReviewPrompt.recordSuccessfulLookup(allowPrompt: canAskForReview && freeLookups.hasRemaining)
        return true
    }

    /// Free users see the Search trial banner after the first successful lookup this week, unless they dismissed it.
    var showsEarlyProTrialBanner: Bool {
        guard !subscription.isSubscribed else { return false }
        guard freeLookups.usedThisWeek >= 1 else { return false }
        if let dismissedAt = earlyProTrialBannerDismissedAt,
           Date().timeIntervalSince(dismissedAt) < EarlyProTrialBannerDismissal.hideDuration {
            return false
        }
        return true
    }

    /// The weekly free-lookups caption opens the Pro trial paywall when 2 or fewer lookups remain.
    var freeLookupsCaptionOpensTrial: Bool {
        !subscription.isSubscribed && freeLookups.remaining <= 2
    }

    func dismissEarlyProTrialBanner() {
        let now = Date()
        earlyProTrialBannerDismissedAt = now
        UserDefaults.standard.set(now.timeIntervalSince1970, forKey: EarlyProTrialBannerDismissal.dismissedAtKey)
    }

    func presentAddToCart(_ converter: CatalyticConverter) {
        guard subscription.hasProAccess else {
            presentPaywall(focus: .pro)
            return
        }
        addToCartConverter = converter
    }

    func presentPaywall(focus: PaywallFocus) {
        blockedReviewThisSession = true
        paywallFocus = focus
        showPaywall = true
    }

    /// Shown after the paywall closes without Pro. An answer hides it for good. Closing it does not.
    func considerProExitFeedback() {
        blockedReviewThisSession = true
        let askFeedback = !subscription.hasProAccess && !ProExitFeedback.hasAsked
        guard askFeedback else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            guard !showPaywall, !subscription.hasProAccess, !ProExitFeedback.hasAsked else { return }
            showProExitFeedback = true
        }
    }

    @discardableResult
    func requireProAccess() -> Bool {
        guard subscription.hasProAccess else {
            presentPaywall(focus: .pro)
            return false
        }
        return true
    }

    func confirmAddToCart(unitPrice: Double, quantity: Int, integrityPercent: Double) {
        guard let converter = addToCartConverter else { return }
        cart.add(
            code: converter.code,
            category: converter.category,
            addedAnchorPrice: converter.anchorPrice,
            unitPrice: unitPrice,
            quantity: quantity,
            integrityPercent: integrityPercent
        )
        selectedTab = .search
        addToCartConverter = nil
    }

    func noteInvoiceSaved() {
        reviewAfterInvoice = true
    }

    func reviewAfterInvoiceIfNeeded() {
        guard reviewAfterInvoice else { return }
        reviewAfterInvoice = false
        AppReviewPrompt.recordSavedInvoice(allowPrompt: canAskForReview)
    }

    private var canAskForReview: Bool {
        !blockedReviewThisSession && subscription.billingIssue == nil
    }

    func dismissAddToCart() {
        addToCartConverter = nil
    }

    func addManualCartItem(brand: String, unitPrice: Double, quantity: Int) {
        let trimmedBrand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        cart.add(
            code: "",
            category: trimmedBrand.isEmpty ? "Unknown" : trimmedBrand,
            addedAnchorPrice: unitPrice,
            unitPrice: unitPrice,
            quantity: quantity,
            integrityPercent: 100
        )
        selectedTab = .cart
    }

    func saveCurrentCart(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !cart.items.isEmpty else { return }
        savedCarts.save(name: trimmed, items: cart.items)
        showSaveCartSheet = false
        reviewAfterSavedCart = true
    }

    func reviewAfterSavedCartIfNeeded() {
        guard reviewAfterSavedCart else { return }
        reviewAfterSavedCart = false
        AppReviewPrompt.recordSavedCart(allowPrompt: canAskForReview)
    }

    func loadSavedCart(_ savedCart: SavedCart) {
        cart.load(items: savedCart.items)
    }

    func refreshLiveMarket(force: Bool = false) async {
        await pgm.refresh(force: force)
        captureNationalAverage(force: force)
    }

    func captureNationalAverage(force: Bool = false) {
        guard let median = catalogMedianPayPrice else { return }
        nationalAverageHistory.record(price: median, force: force)
    }

    func refreshCartWithLiveMarketPrices() async -> Int {
        await refreshLiveMarket(force: true)
        return cart.applyLiveMarketPrices { code in
            guard let converter = catalog.converter(for: code) else { return nil }
            return price(for: converter)
        }
    }

    func openMetal(_ metal: MetalID) {
        openMarketItem(.metal(metal))
    }

    func openMarketItem(_ item: MarketItem) {
        guard subscription.hasLiveMarketAccess else {
            presentPaywall(focus: .essential)
            return
        }
        metalToOpen = item
        selectedTab = .metals
    }

    func refreshMetals(force: Bool = false) async {
        guard subscription.hasLiveMarketAccess else { return }
        await metalCharts.refresh(force: force)
    }

    func openCatalogCode(_ code: String) {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        pendingSearchCode = trimmed
        selectedTab = .search
    }

    func openClientsTab() {
        selectedTab = .clients
    }

    func openInvoicesList() {
        selectedTab = .clients
        openInvoices = true
    }

    func openPricingSettingsScreen() {
        guard subscription.hasProAccess else {
            presentPaywall(focus: .pro)
            return
        }
        selectedTab = .settings
        openPricingSettings = true
    }
}
