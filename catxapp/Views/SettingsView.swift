import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @State private var showTelegramDisclaimer = false

    var body: some View {
        @Bindable var app = app
        @Bindable var settings = app.settings

        NavigationStack {
            Form {
                Section {
                    Picker("Appearance", selection: $settings.appearance) {
                        ForEach(AppAppearance.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Appearance")
                } footer: {
                    Text("Applies to the whole app.")
                }

                Section {
                    Picker("Language", selection: $settings.language) {
                        Text("System").tag(AppLanguage.system)
                        Text("English").tag(AppLanguage.english)
                        Text("Español").tag(AppLanguage.spanish)
                        Text("Polski").tag(AppLanguage.polish)
                    }
                } header: {
                    Text("Language")
                } footer: {
                    Text("Applies to the whole app.")
                }

                subscriptionSection
                pricingSection
                aboutSection
                debugSection
            }
            .transaction { $0.animation = nil }
            .navigationTitle("Settings")
            .navigationDestination(isPresented: $app.openPricingSettings) {
                PricingSettingsView()
            }
            .alert("A real person is on the other side", isPresented: $showTelegramDisclaimer) {
                Button("Cancel", role: .cancel) {}
                Button("Open Telegram") {
                    openURL(AppLinks.telegram)
                }
            } message: {
                Text("Please be polite. No insults, no spam, and no rude messages. We will stop the chat if that happens.")
            }
        }
    }

    private var subscriptionSection: some View {
        Section("Subscription") {
            if app.subscription.billingIssue != nil {
                Button {
                    Task {
                        let opened = await app.subscription.presentPaymentRecovery()
                        if !opened {
                            openURL(AppLinks.updatePaymentMethod)
                        }
                    }
                } label: {
                    Label("Payment failed — update payment method", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            }

            if app.subscription.isSubscribed {
                LabeledContent("Status", value: app.subscription.accessStatus.title)

                if let days = app.subscription.trialDaysRemaining, app.subscription.accessStatus == .trialActive {
                    LabeledContent("Trial remaining", value: L("\(days) days"))
                }

                if let tier = app.subscription.activeTier {
                    LabeledContent("Plan", value: planLabel(tier: tier, productID: app.subscription.activeProductID))
                }

                if app.subscription.hasProAccess {
                    Button("Manage Subscription") {
                        openURL(URL(string: "https://apps.apple.com/account/subscriptions")!)
                    }
                } else {
                    Button("Upgrade to Pro") {
                        app.presentPaywall(focus: .pro)
                    }
                }
            } else {
                LabeledContent("Status", value: L("Free"))
                LabeledContent(
                    "Lookups left",
                    value: "\(app.freeLookups.remaining) of \(app.freeLookups.weeklyLimit) this week"
                )
                Button("Subscribe") {
                    app.presentPaywall(focus: .essential)
                }
            }
        }
    }

    private var pricingSection: some View {
        Section("Pricing") {
            if app.subscription.hasProAccess {
                NavigationLink {
                    PricingSettingsView()
                } label: {
                    Text("Margin")
                }
            } else {
                Button {
                    app.presentPaywall(focus: .pro)
                } label: {
                    HStack {
                        Text("Margin")
                        Spacer()
                        Text("Pro")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var aboutSection: some View {
        Section("About") {
            Link(destination: AppLinks.support) {
                Label("Support", systemImage: "questionmark.circle")
            }

            Button {
                guard app.requireProAccess() else { return }
                showTelegramDisclaimer = true
            } label: {
                HStack {
                    Label("Telegram", systemImage: "paperplane")
                    Spacer()
                    if !app.subscription.hasProAccess {
                        Text("Pro")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Link(destination: AppLinks.privacyPolicy) {
                Label("Privacy Policy", systemImage: "hand.raised")
            }

            if app.subscription.isSubscribed, !app.subscription.isInIntroOfferPeriod {
                Link(destination: AppLinks.writeReview) {
                    Label("Rate CatXapp", systemImage: "star")
                }
            }

            if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
               let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
                LabeledContent("Version", value: "\(version) (\(build))")
            }
        }
    }

    @ViewBuilder
    private var debugSection: some View {
        #if DEBUG
        Section("Debug") {
            Picker("Access", selection: Binding(
                get: { app.subscription.accessStatus },
                set: { app.subscription.setDebugAccessStatus($0, tier: debugTier) }
            )) {
                ForEach(AccessStatus.allCases) { status in
                    Text(status.title).tag(status)
                }
            }

            Picker("Tier", selection: $debugTier) {
                ForEach(SubscriptionTier.allCases) { tier in
                    Text(tier.title).tag(tier)
                }
            }
            .onChange(of: debugTier) { _, tier in
                if app.subscription.accessStatus != .expired {
                    app.subscription.setDebugAccessStatus(app.subscription.accessStatus, tier: tier)
                }
            }

            Picker("Billing issue", selection: Binding<BillingIssue.Phase?>(
                get: { app.subscription.billingIssue?.phase },
                set: { app.subscription.setDebugBillingIssue($0, tier: debugTier) }
            )) {
                Text("None").tag(BillingIssue.Phase?.none)
                Text("Grace period").tag(BillingIssue.Phase?.some(.gracePeriod))
                Text("Billing retry").tag(BillingIssue.Phase?.some(.billingRetry))
            }

            LabeledContent("Free lookups left", value: "\(app.freeLookups.remaining)")
            Button("Reset free lookups week") {
                app.freeLookups.debugResetWeek()
            }
            Button("Exhaust free lookups") {
                app.freeLookups.debugExhaust()
            }
        }
        #endif
    }

    #if DEBUG
    @State private var debugTier: SubscriptionTier = .pro
    #endif

    private func planLabel(tier: SubscriptionTier, productID: String?) -> String {
        let billing = billingLabel(for: productID)
        if billing.isEmpty {
            return tier.title
        }
        return "\(tier.title) · \(billing)"
    }

    private func billingLabel(for productID: String?) -> String {
        switch productID {
        case SubscriptionProductID.essentialMonthly, SubscriptionProductID.proMonthly:
            L("Monthly")
        case SubscriptionProductID.essentialAnnual, SubscriptionProductID.proAnnual:
            L("Annual")
        case SubscriptionProductID.proLifetime:
            L("Lifetime")
        default:
            ""
        }
    }
}

#Preview {
    SettingsView()
        .environment(AppModel())
}
