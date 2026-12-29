import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var pickedTier: SubscriptionTier?
    @State private var pickedBilling: Billing?
    @State private var isPurchasing = false
    @State private var isRestoring = false
    @State private var errorMessage: String?
    @State private var proTrialEligible = true

    private enum Billing {
        case monthly
        case annual
        case lifetime
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 22) {
                        header
                        if canChooseTier {
                            tierPicker
                        }
                        featureCard
                        planSection
                        finePrint
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 56)
                    .padding(.bottom, 16)
                }

                bottomBar
            }

            closeButton
        }
        .background(Color(.systemGroupedBackground))
        .task(id: app.subscription.products.count) {
            if let info = app.subscription.proMonthlyProduct?.subscription {
                proTrialEligible = await info.isEligibleForIntroOffer
            }
            await app.subscription.refreshWinBackOffers()
        }
    }

    // MARK: Selection

    private var canChooseTier: Bool {
        !app.subscription.hasLookupAccess
    }

    private var tier: SubscriptionTier {
        if app.subscription.hasLookupAccess { return .pro }
        return pickedTier ?? app.paywallFocus.tier
    }

    private var isLookupGated: Bool {
        !app.subscription.hasLookupAccess && app.paywallFocus == .essential
    }

    private var billing: Billing {
        pickedBilling ?? (tier == .pro ? .monthly : .annual)
    }

    private var monthlyProduct: Product? {
        tier == .pro ? app.subscription.proMonthlyProduct : app.subscription.essentialMonthlyProduct
    }

    private var annualProduct: Product? {
        tier == .pro ? app.subscription.proAnnualProduct : app.subscription.essentialAnnualProduct
    }

    private var lifetimeProduct: Product? {
        tier == .pro ? app.subscription.proLifetimeProduct : nil
    }

    private var selectedProduct: Product? {
        switch billing {
        case .monthly: monthlyProduct ?? annualProduct
        case .annual: annualProduct ?? monthlyProduct
        case .lifetime: lifetimeProduct ?? monthlyProduct ?? annualProduct
        }
    }

    private func trialDayCount(_ product: Product?) -> Int? {
        guard hasTrial(product), let offer = product?.subscription?.introductoryOffer else { return nil }
        let periods = max(offer.period.value, 1) * max(offer.periodCount, 1)
        switch offer.period.unit {
        case .day: return periods
        case .week: return periods * 7
        default: return nil
        }
    }

    private func winBackMonths(_ offer: Product.SubscriptionOffer) -> Int {
        let periods = max(offer.period.value, 1) * max(offer.periodCount, 1)
        switch offer.period.unit {
        case .month: return periods
        case .year: return periods * 12
        default: return periods
        }
    }

    private func winBackDetail(_ offer: Product.SubscriptionOffer) -> String {
        let months = winBackMonths(offer)
        return L("\(offer.displayPrice) a month for \(months) months")
    }

    private func hasTrial(_ product: Product?) -> Bool {
        guard let product, product.id == SubscriptionProductID.proMonthly, proTrialEligible else { return false }
        return product.subscription?.introductoryOffer?.paymentMode == .freeTrial
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 10) {
            CatXappWordmark(font: .system(size: 30, weight: .bold))
                .padding(.bottom, 6)

            Text(title)
                .font(.title.bold())
                .multilineTextAlignment(.center)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var title: String {
        if app.subscription.hasLookupAccess {
            return L("Upgrade to Pro")
        }
        if isLookupGated && tier == .essential {
            return L("Keep looking up codes")
        }
        return L("Upgrade")
    }

    private var subtitle: String {
        app.subscription.hasLookupAccess
            ? L("Everything in Essential, plus the tools below.")
            : L("Choose a plan.")
    }

    private var closeButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.secondary)
                .frame(width: 32, height: 32)
                .background(Color(.tertiarySystemFill), in: Circle())
        }
        .padding(16)
        .accessibilityLabel("Close")
    }

    // MARK: Tier and features

    private var tierPicker: some View {
        Picker("Plan", selection: Binding(
            get: { tier },
            set: { newTier in
                pickedTier = newTier
                pickedBilling = nil
                errorMessage = nil
            }
        )) {
            Text(SubscriptionTier.pro.title).tag(SubscriptionTier.pro)
            Text(SubscriptionTier.essential.title).tag(SubscriptionTier.essential)
        }
        .pickerStyle(.segmented)
    }

    private var features: [String] {
        switch tier {
        case .essential:
            [
                L("Unlimited code lookups"),
                L("Live prices on every code"),
                L("Platinum and palladium charts"),
                L("National price average")
            ]
        case .pro:
            [
                L("Everything in Essential"),
                L("Cart with margin and saved loads"),
                L("Clients and signed invoices"),
                L("PDF export"),
                L("Live chat with a real person")
            ]
        }
    }

    private var featureCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(features, id: \.self) { feature in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: "checkmark")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.accentColor)
                    Text(feature)
                        .font(.callout)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
        }
    }

    // MARK: Plans

    @ViewBuilder
    private var planSection: some View {
        if monthlyProduct == nil && annualProduct == nil && lifetimeProduct == nil {
            #if DEBUG
            Text("Connect App Store products in App Store Connect to enable purchases. For Simulator testing, select Products.storekit in your Xcode scheme.")
                .font(.caption)
                .foregroundStyle(.secondary)
            #else
            Text("Plans are loading. Check your connection and try again.")
                .font(.caption)
                .foregroundStyle(.secondary)
            #endif
        } else {
            VStack(spacing: 10) {
                if let annualProduct {
                    planRow(.annual, product: annualProduct)
                }
                if let monthlyProduct {
                    planRow(.monthly, product: monthlyProduct)
                }
                if let lifetimeProduct {
                    planRow(.lifetime, product: lifetimeProduct)
                }
            }
        }
    }

    private func planRow(_ option: Billing, product: Product) -> some View {
        let isSelected = (selectedProduct?.id == product.id)
        let winBack = option == .monthly ? app.subscription.winBackOffer(for: product) : nil
        let trialDays = winBack == nil && option == .monthly ? trialDayCount(product) : nil

        return Button {
            pickedBilling = option
            errorMessage = nil
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(planTitle(option))
                        .font(.headline)
                        .foregroundStyle(.primary)
                    if let winBack {
                        Text(winBackDetail(winBack))
                            .font(.caption)
                            .foregroundStyle(Color.accentColor)
                    } else if let days = trialDays {
                        Text("\(days) days free")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color.accentColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.accentColor.opacity(0.14), in: Capsule())
                    } else if let detail = detail(for: option, product: product) {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(option == .annual ? Color.accentColor : Color.secondary)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(winBack?.displayPrice ?? product.displayPrice)
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)
                    Text(planPeriod(option))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .background(
                isSelected ? Color.accentColor.opacity(0.10) : Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.accentColor : AppTheme.border,
                        lineWidth: isSelected ? 2 : AppTheme.borderWidth
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func detail(for option: Billing, product: Product) -> String? {
        switch option {
        case .monthly:
            guard let days = trialDayCount(product) else { return nil }
            return L("\(days)-day free trial")
        case .annual:
            guard let monthlyProduct else { return L("Best value") }
            let yearOfMonths = monthlyProduct.price * 12
            guard yearOfMonths > 0, product.price < yearOfMonths else { return L("Best value") }
            let saving = (yearOfMonths - product.price) / yearOfMonths * 100
            let percent = Int((NSDecimalNumber(decimal: saving).doubleValue).rounded())
            return percent > 0
                ? L("Best value · Save \(percent)%")
                : L("Best value")
        case .lifetime:
            return L("One payment. Pro stays unlocked.")
        }
    }

    private func planTitle(_ option: Billing) -> String {
        switch option {
        case .annual: L("Annual")
        case .monthly: L("Monthly")
        case .lifetime: L("Lifetime")
        }
    }

    private func planPeriod(_ option: Billing) -> String {
        switch option {
        case .annual: L("/year")
        case .monthly: L("/month")
        case .lifetime: L("once")
        }
    }

    // MARK: Bottom bar

    private var bottomBar: some View {
        VStack(spacing: 12) {
            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            if let summary = priceSummary {
                Text(summary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                purchase()
            } label: {
                Group {
                    if isPurchasing {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text(buttonTitle)
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .foregroundStyle(.white)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .opacity(selectedProduct == nil ? 0.4 : 1)
            }
            .buttonStyle(.plain)
            .disabled(selectedProduct == nil || isPurchasing)

            HStack(spacing: 18) {
                Button {
                    restore()
                } label: {
                    if isRestoring {
                        ProgressView()
                    } else {
                        Text("Restore")
                    }
                }
                .disabled(isRestoring)

                Link("Privacy", destination: AppLinks.privacyPolicy)
                Link("Support", destination: AppLinks.support)
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(.bar)
    }

    private var buttonTitle: String {
        if billing == .lifetime { return L("Buy Pro") }
        if billing == .monthly, app.subscription.winBackOffer(for: selectedProduct) != nil {
            return L("Continue")
        }
        if hasTrial(selectedProduct) { return L("Start free trial") }
        if tier == .essential { return L("Get Essential") }
        return app.subscription.hasLookupAccess
            ? L("Upgrade to Pro")
            : L("Continue")
    }

    private var priceSummary: String? {
        guard let product = selectedProduct else { return nil }
        if billing == .lifetime {
            return L("\(product.displayPrice) once. Pro stays unlocked.")
        }
        let perMonth = billing == .annual && product.id != monthlyProduct?.id
        if billing == .monthly, let offer = app.subscription.winBackOffer(for: product) {
            let months = winBackMonths(offer)
            return L("\(offer.displayPrice) a month for \(months) months, then \(product.displayPrice)/month. Cancel anytime.")
        }
        if hasTrial(product) {
            let days = trialDayCount(product) ?? 3
            return L("Free for \(days) days, then \(product.displayPrice)/month. Cancel anytime.")
        }
        if perMonth {
            let monthly = product.priceFormatStyle.format(product.price / 12)
            return L("\(product.displayPrice) per year (\(monthly)/month). Cancel anytime.")
        }
        return L("\(product.displayPrice) per month. Cancel anytime.")
    }

    private var finePrint: some View {
        Text(billing == .lifetime
            ? L("Payment is charged to your Apple ID. Lifetime is a one-time purchase. Pro stays unlocked on this Apple ID. Use Restore if you reinstall CatXapp.")
            : L("Payment is charged to your Apple ID. Subscriptions renew automatically unless cancelled at least 24 hours before the period ends. Manage or cancel any time in your App Store account settings. A free trial turns into a paid subscription unless you cancel first."))
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 4)
    }

    // MARK: Actions

    private func purchase() {
        guard let product = selectedProduct, !isPurchasing else { return }
        let target = tier
        isPurchasing = true
        errorMessage = nil
        Task {
            do {
                let offer = billing == .monthly ? app.subscription.winBackOffer(for: product) : nil
                try await app.subscription.purchase(product, winBackOffer: offer)
                let succeeded = target == .pro
                    ? app.subscription.hasProAccess
                    : app.subscription.hasLookupAccess
                if succeeded {
                    dismiss()
                }
            } catch {
                errorMessage = L("Purchase could not be completed.")
            }
            isPurchasing = false
        }
    }

    private func restore() {
        Task {
            isRestoring = true
            errorMessage = nil
            await app.subscription.restorePurchases()
            isRestoring = false
            if app.subscription.hasLookupAccess {
                dismiss()
            } else {
                errorMessage = L("No active subscription found.")
            }
        }
    }
}

#Preview {
    PaywallView()
        .environment(AppModel())
}
