import SwiftUI

struct HighestValueCodesCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let converters = app.catalog.highestAnchorConverters
        if !converters.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Highest-value codes")
                    .font(.headline)

                ForEach(Array(converters.enumerated()), id: \.element.id) { index, converter in
                    Button {
                        app.openCatalogCode(converter.code)
                    } label: {
                        HStack(spacing: 10) {
                            Text(converter.code)
                                .font(.subheadline.monospaced().weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(converter.category)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(app.priceLabel(for: converter))
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.primary)
                        }
                    }
                    .buttonStyle(.plain)

                    if index < converters.count - 1 {
                        Divider()
                    }
                }

                Text("Live catalog prices. Tap a code to open it in Search.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .metalCard()
        }
    }
}

struct MetalPeriodChip: View {
    let title: String
    let percent: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(MetalFormat.percent(percent))
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(MetalFormat.percentColor(percent))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct MetalStatsGrid: View {
    let stats: MetalMarketStats
    let longRangeLabel: String
    let formatter: (Double) -> String

    var body: some View {
        let items = rows
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("Market details")
                    .font(.headline)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(items, id: \.title) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(item.value)
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.primary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .metalCard()
        }
    }

    private var rows: [(title: String, value: String)] {
        var items: [(String, String)] = []
        if let value = stats.dayHigh { items.append((L("Day high"), formatter(value))) }
        if let value = stats.dayLow { items.append((L("Day low"), formatter(value))) }
        if let value = stats.previousClose { items.append((L("Prev close"), formatter(value))) }
        if let value = stats.dayRange { items.append((L("Day range"), formatter(value))) }
        if let value = stats.week52High { items.append((L("\(longRangeLabel) high"), formatter(value))) }
        if let value = stats.week52Low { items.append((L("\(longRangeLabel) low"), formatter(value))) }
        return items
    }
}

struct LockedMarketCard: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "lock.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.accentColor)
        }
        .metalCard()
    }
}
