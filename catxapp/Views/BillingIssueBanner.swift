import SwiftUI

struct TrialEndingBanner: View {
    let message: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "clock")
                .font(.title3)
                .foregroundStyle(.orange)

            Text(message)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.orange.opacity(0.12))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        }
        .accessibilityLabel(message)
    }
}

struct BillingIssueBanner: View {
    let issue: BillingIssue
    var onDismiss: (() -> Void)?

    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Button {
                Task { await fixPayment() }
            } label: {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: "creditcard.trianglebadge.exclamationmark")
                        .font(.title3)
                        .foregroundStyle(.orange)
                        .symbolRenderingMode(.hierarchical)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Text("Update")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.orange))
                }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens Apple payment settings")

            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("Close"))
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, onDismiss == nil ? 12 : 6)
        .padding(.vertical, 10)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.orange.opacity(0.12))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        }
    }

    private func fixPayment() async {
        let opened = await app.subscription.presentPaymentRecovery()
        if !opened {
            openURL(AppLinks.updatePaymentMethod)
        }
    }

    private var planName: String {
        issue.tier?.title ?? L("your plan")
    }

    private var title: String {
        switch issue.phase {
        case .gracePeriod: L("Payment failed")
        case .billingRetry: L("\(planName) is paused")
        }
    }

    private var message: String {
        switch issue.phase {
        case .gracePeriod:
            if let days = daysLeft {
                return days <= 0
                    ? L("Update your payment method today to keep \(planName).")
                    : L("Update your payment method to keep \(planName). Access ends in \(days) days.")
            }
            return L("Update your payment method to keep \(planName).")
        case .billingRetry:
            return L("Apple couldn't charge your card. Update your payment method to restore \(planName).")
        }
    }

    private var daysLeft: Int? {
        guard let end = issue.gracePeriodEnds else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: end).day
    }
}

#Preview {
    VStack(spacing: 12) {
        BillingIssueBanner(
            issue: BillingIssue(
                phase: .gracePeriod,
                tier: .pro,
                gracePeriodEnds: Calendar.current.date(byAdding: .day, value: 5, to: Date())
            ),
            onDismiss: {}
        )
        BillingIssueBanner(issue: BillingIssue(phase: .billingRetry, tier: .essential, gracePeriodEnds: nil))
    }
    .padding()
    .environment(AppModel())
}
