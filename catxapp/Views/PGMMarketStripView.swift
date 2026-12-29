import SwiftUI

struct PGMMarketStripView: View {
    let quote: PGMQuote?
    let isRefreshing: Bool
    let onRefresh: () -> Void
    let onSelect: (MetalID) -> Void

    var body: some View {
        HStack(spacing: 10) {
            marketLabel

            if quote != nil {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(MetalID.allCases) { metal in
                            if let price = price(for: metal) {
                                Button {
                                    onSelect(metal)
                                } label: {
                                    metalPill(metal: metal, price: price)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("Loading spot prices…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button(action: onRefresh) {
                Group {
                    if isRefreshing {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                    }
                }
                .frame(width: 28, height: 28)
                .background(Color(.tertiarySystemFill))
                .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(isRefreshing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
        }
    }

    private var marketLabel: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Circle()
                    .fill(Color.green.opacity(0.9))
                    .frame(width: 6, height: 6)
                Text("Market")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            if let updated = quote?.updatedAt {
                Text(updated.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(minWidth: 54, alignment: .leading)
    }

    private func price(for metal: MetalID) -> Double? {
        switch metal {
        case .platinum: quote?.pt
        case .palladium: quote?.pd
        case .rhodium: quote?.rh
        }
    }

    private func metalPill(metal: MetalID, price: Double) -> some View {
        HStack(spacing: 5) {
            Text(metal.symbol)
                .font(.caption2.weight(.bold))
                .foregroundStyle(metal.tint)
            Text(formattedMetal(price))
                .font(.caption.monospacedDigit().weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(metal.tint.opacity(0.22))
        .clipShape(Capsule())
        .overlay {
            Capsule()
                .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
        }
        .accessibilityLabel("\(metal.name) \(formattedMetal(price))")
    }

    private func formattedMetal(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)).locale(AppLanguage.selection.locale))
    }
}

#Preview {
    PGMMarketStripView(
        quote: PGMQuote(pt: 1700, pd: 1300, rh: 8700, updatedAt: Date()),
        isRefreshing: false,
        onRefresh: {},
        onSelect: { _ in }
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}
