import Foundation
import StoreKit
import UIKit

enum SubscriptionProductID {
    static let essentialMonthly = "quantumficial.catxapp.essential.monthly"
    static let essentialAnnual = "quantumficial.catxapp.essential.annual"
    static let proMonthly = "quantumficial.catxapp.pro.monthly"
    static let proAnnual = "quantumficial.catxapp.pro.annual"
    static let proLifetime = "quantumficial.catxapp.pro.lifetime"

    static let essential = [essentialMonthly, essentialAnnual]
    static let pro = [proMonthly, proAnnual, proLifetime]
    static let all = essential + pro

    static func tier(for productID: String) -> SubscriptionTier? {
        if pro.contains(productID) { return .pro }
        if essential.contains(productID) { return .essential }
        return nil
    }
}

enum SubscriptionTier: String, CaseIterable, Identifiable, Sendable {
    case essential
    case pro

    var id: String { rawValue }

    var title: String {
        switch self {
        case .essential: L("Essential")
        case .pro: L("Pro")
        }
    }

    var subtitle: String {
        switch self {
        case .essential: "Code lookup & live PGM prices"
        case .pro: "Client mode, signed invoices, cart, PDF & live chat"
        }
    }
}

enum AccessStatus: String, CaseIterable, Identifiable, Sendable {
    case trialActive
    case subscribed
    case expired

    var id: String { rawValue }

    var title: String {
        switch self {
        case .trialActive: L("Free Trial")
        case .subscribed: L("Subscribed")
        case .expired: L("Subscription Required")
        }
    }
}

enum PaywallFocus: Equatable, Sendable {
    case essential
    case pro

    var tier: SubscriptionTier {
        switch self {
        case .essential: .essential
        case .pro: .pro
        }
    }
}

struct BillingIssue: Equatable, Sendable {
    enum Phase: Equatable, Sendable {
        /// Apple is retrying the charge; the user keeps access until `gracePeriodEnds`.
        case gracePeriod
        /// Grace period is over; access is revoked while Apple keeps retrying.
        case billingRetry
    }

    let phase: Phase
    let tier: SubscriptionTier?
    let gracePeriodEnds: Date?
}

@MainActor
@Observable
final class SubscriptionManager {
    private(set) var accessStatus: AccessStatus = .expired
    private(set) var activeTier: SubscriptionTier?
    private(set) var products: [Product] = []
    private(set) var isLoading = false
    private(set) var isSubscribed = false
    private(set) var isInIntroOfferPeriod = false
    private(set) var activeProductID: String?
    private(set) var subscriptionExpirationDate: Date?
    private(set) var billingIssue: BillingIssue?
    /// Grace-period banner closed for this launch. Billing retry stays visible.
    private(set) var graceBannerDismissed = false
    /// Eligible win-back offer for each monthly product ID. Prices come from StoreKit.
    private(set) var winBackOffersByProduct: [String: Product.SubscriptionOffer] = [:]
    private(set) var pendingStoreMessage: Message?

    /// Banner on the lookup screen. Hidden for this session after a grace-period dismiss.
    var visibleBillingIssue: BillingIssue? {
        guard let billingIssue else { return nil }
        if billingIssue.phase == .gracePeriod, graceBannerDismissed { return nil }
        return billingIssue
    }

    private var updatesTask: Task<Void, Never>?
    private var messagesTask: Task<Void, Never>?

    var hasLookupAccess: Bool {
        isSubscribed
    }

    /// Market strip, metals tab, and catalog average — Essential and Pro. Hidden on free.
    var hasLiveMarketAccess: Bool {
        hasLookupAccess
    }

    var hasProAccess: Bool {
        isSubscribed && activeTier == .pro
    }

    var trialDaysRemaining: Int? {
        guard accessStatus == .trialActive, let expiration = subscriptionExpirationDate else { return nil }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: expiration).day ?? 0
        return max(0, days)
    }

    /// Shown when a Pro trial has 2 days or less left.
    var trialEndingMessage: String? {
        guard activeTier == .pro, let days = trialDaysRemaining, days <= 2 else { return nil }
        switch days {
        case 0: return L("Your Pro trial ends today.")
        case 1: return L("Your Pro trial ends tomorrow.")
        default: return L("Your Pro trial ends in \(days) days.")
        }
    }

    var essentialMonthlyProduct: Product? {
        products.first { $0.id == SubscriptionProductID.essentialMonthly }
    }

    var essentialAnnualProduct: Product? {
        products.first { $0.id == SubscriptionProductID.essentialAnnual }
    }

    var proMonthlyProduct: Product? {
        products.first { $0.id == SubscriptionProductID.proMonthly }
    }

    var proAnnualProduct: Product? {
        products.first { $0.id == SubscriptionProductID.proAnnual }
    }

    var proLifetimeProduct: Product? {
        products.first { $0.id == SubscriptionProductID.proLifetime }
    }

    func products(for tier: SubscriptionTier) -> [Product] {
        switch tier {
        case .essential:
            [essentialMonthlyProduct, essentialAnnualProduct].compactMap { $0 }
        case .pro:
            [proMonthlyProduct, proAnnualProduct].compactMap { $0 }
        }
    }

    func startListeningForTransactions() {
        guard updatesTask == nil else { return }

        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
    }

    /// StoreKit stops showing its own sheets once the app listens, so each message is held until the screen is clear.
    func startListeningForStoreMessages() {
        guard messagesTask == nil else { return }

        messagesTask = Task { [weak self] in
            for await message in Message.messages {
                guard let self else { return }
                self.pendingStoreMessage = message
            }
        }
    }

    func displayPendingStoreMessage(in scene: UIWindowScene) {
        guard let message = pendingStoreMessage else { return }
        do {
            try message.display(in: scene)
            pendingStoreMessage = nil
        } catch {
            // Leave the message pending and try again when the screen is clear.
        }
    }

    func winBackOffer(for product: Product?) -> Product.SubscriptionOffer? {
        guard let product else { return nil }
        return winBackOffersByProduct[product.id]
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }

        products = (try? await Product.products(for: SubscriptionProductID.all)) ?? []
        await refreshEntitlements()
        await refreshWinBackOffers()
    }

    /// Win-back offers are iOS 18. Eligibility and the local price both come from StoreKit.
    func refreshWinBackOffers() async {
        guard #available(iOS 18.0, *) else {
            winBackOffersByProduct = [:]
            return
        }

        var eligibleIDs = Set<String>()
        let groupIDs = Set(products.compactMap { $0.subscription?.subscriptionGroupID })
        for groupID in groupIDs {
            guard let statuses = try? await Product.SubscriptionInfo.status(for: groupID) else { continue }
            for status in statuses {
                guard case .verified(let renewal) = status.renewalInfo else { continue }
                eligibleIDs.formUnion(renewal.eligibleWinBackOfferIDs)
            }
        }

        var offers: [String: Product.SubscriptionOffer] = [:]
        for product in products {
            guard let winBackOffers = product.subscription?.winBackOffers else { continue }
            let eligible = winBackOffers.filter { offer in
                guard let id = offer.id else { return false }
                return eligibleIDs.contains(id)
            }
            // If more than one win-back is eligible, keep the longer offer.
            if let best = eligible.max(by: { offerMonths($0) < offerMonths($1) }) {
                offers[product.id] = best
            }
        }
        winBackOffersByProduct = offers
    }

    private func offerMonths(_ offer: Product.SubscriptionOffer) -> Int {
        let periods = max(offer.period.value, 1) * max(offer.periodCount, 1)
        switch offer.period.unit {
        case .month: return periods
        case .year: return periods * 12
        case .week: return max(1, periods / 4)
        case .day: return max(1, periods / 30)
        @unknown default: return periods
        }
    }

    func refreshEntitlements() async {
        var entitled = false
        var highestTier: SubscriptionTier?
        var productID: String?
        var inIntro = false
        var expiration: Date?

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard let tier = SubscriptionProductID.tier(for: transaction.productID) else { continue }

            entitled = true

            let shouldReplace: Bool
            if highestTier == nil {
                shouldReplace = true
            } else if tier == .pro, highestTier == .essential {
                shouldReplace = true
            } else if transaction.productID == SubscriptionProductID.proLifetime {
                shouldReplace = true
            } else {
                shouldReplace = false
            }

            if shouldReplace {
                highestTier = tier
                productID = transaction.productID
                // Introductory free trial only. A win-back offer is a paid period, so it is not a trial.
                // Win-back redemptions from the App Store use the same product IDs and land here too.
                inIntro = transaction.offerType == .introductory
                expiration = transaction.expirationDate
            }
        }

        isSubscribed = entitled
        activeTier = highestTier
        isInIntroOfferPeriod = entitled && inIntro
        activeProductID = productID
        subscriptionExpirationDate = expiration
        refreshAccessStatus()
        await refreshBillingIssue()
        await refreshWinBackOffers()
    }

    func dismissGraceBanner() {
        guard billingIssue?.phase == .gracePeriod else { return }
        graceBannerDismissed = true
    }

    /// Opens Apple's subscription sheet so the user can update a failed payment.
    /// Returns false when the sheet cannot be shown, so the caller can open the billing page.
    func presentPaymentRecovery() async -> Bool {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard let scene else { return false }
        do {
            try await AppStore.showManageSubscriptions(in: scene)
            await refreshEntitlements()
            return true
        } catch {
            return false
        }
    }

    private func refreshBillingIssue() async {
        if activeProductID == SubscriptionProductID.proLifetime {
            applyBillingIssue(nil)
            return
        }

        let groupIDs = Set(products.compactMap { $0.subscription?.subscriptionGroupID })
        guard !groupIDs.isEmpty else {
            applyBillingIssue(nil)
            return
        }

        var issue: BillingIssue?
        var readAnyStatus = false
        for groupID in groupIDs {
            guard let statuses = try? await Product.SubscriptionInfo.status(for: groupID) else { continue }
            readAnyStatus = true

            for status in statuses {
                guard case .verified(let renewalInfo) = status.renewalInfo else { continue }

                let phase: BillingIssue.Phase
                switch status.state {
                case .inGracePeriod:
                    phase = .gracePeriod
                case .inBillingRetryPeriod:
                    phase = .billingRetry
                default:
                    continue
                }

                let candidate = BillingIssue(
                    phase: phase,
                    tier: SubscriptionProductID.tier(for: renewalInfo.currentProductID),
                    gracePeriodEnds: renewalInfo.gracePeriodExpirationDate
                )
                if issue == nil || phase == .gracePeriod {
                    issue = candidate
                }
                if phase == .gracePeriod { break }
            }
            if issue?.phase == .gracePeriod { break }
        }

        // A failed status read must not leave yesterday's banner on screen.
        applyBillingIssue(readAnyStatus ? issue : nil)
    }

    private func applyBillingIssue(_ issue: BillingIssue?) {
        if issue?.phase != .gracePeriod {
            graceBannerDismissed = false
        }
        billingIssue = issue
    }

    func purchase(_ product: Product, winBackOffer: Product.SubscriptionOffer? = nil) async throws {
        let result: Product.PurchaseResult
        if #available(iOS 18.0, *), let winBackOffer {
            result = try await product.purchase(options: [.winBackOffer(winBackOffer)])
        } else {
            result = try await product.purchase()
        }
        switch result {
        case .success(let verification):
            if case .verified(let transaction) = verification {
                await transaction.finish()
                await refreshEntitlements()
            }
        case .userCancelled, .pending:
            break
        @unknown default:
            break
        }
    }

    func restorePurchases() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    func requiresPaywall() -> Bool {
        !hasLookupAccess
    }

    func purchaseButtonTitle(for product: Product) -> String {
        if let intro = product.subscription?.introductoryOffer, intro.paymentMode == .freeTrial {
            return "Start \(introPeriodLabel(intro)) Free Trial — then \(product.displayPrice)"
        }

        let periodSuffix: String
        switch product.subscription?.subscriptionPeriod.unit {
        case .year:
            periodSuffix = "/yr"
        case .month, .none:
            periodSuffix = "/mo"
        default:
            periodSuffix = ""
        }

        return "Subscribe — \(product.displayPrice)\(periodSuffix)"
    }

    #if DEBUG
    func setDebugBillingIssue(_ phase: BillingIssue.Phase?, tier: SubscriptionTier = .pro) {
        graceBannerDismissed = false
        billingIssue = phase.map {
            BillingIssue(
                phase: $0,
                tier: tier,
                gracePeriodEnds: $0 == .gracePeriod
                    ? Calendar.current.date(byAdding: .day, value: 12, to: Date())
                    : nil
            )
        }
    }

    func setDebugAccessStatus(_ status: AccessStatus, tier: SubscriptionTier = .pro) {
        accessStatus = status
        switch status {
        case .trialActive:
            isSubscribed = true
            activeTier = tier
            isInIntroOfferPeriod = true
            subscriptionExpirationDate = Calendar.current.date(byAdding: .day, value: 7, to: Date())
            activeProductID = tier == .pro
                ? SubscriptionProductID.proMonthly
                : SubscriptionProductID.essentialMonthly
        case .subscribed:
            isSubscribed = true
            activeTier = tier
            isInIntroOfferPeriod = false
            activeProductID = tier == .pro
                ? SubscriptionProductID.proMonthly
                : SubscriptionProductID.essentialMonthly
        case .expired:
            isSubscribed = false
            activeTier = nil
            isInIntroOfferPeriod = false
            subscriptionExpirationDate = nil
            activeProductID = nil
        }
    }
    #endif

    private func refreshAccessStatus() {
        guard isSubscribed else {
            accessStatus = .expired
            return
        }

        accessStatus = isInIntroOfferPeriod ? .trialActive : .subscribed
    }

    private func introPeriodLabel(_ offer: Product.SubscriptionOffer) -> String {
        let totalDays = offer.period.value * offer.periodCount
        switch offer.period.unit {
        case .day where totalDays == 14:
            return "14-Day"
        case .day:
            return "\(totalDays)-Day"
        case .week:
            return totalDays == 1 ? "1-Week" : "\(totalDays)-Week"
        case .month:
            return totalDays == 1 ? "1-Month" : "\(totalDays)-Month"
        case .year:
            return totalDays == 1 ? "1-Year" : "\(totalDays)-Year"
        @unknown default:
            return "14-Day"
        }
    }
}
