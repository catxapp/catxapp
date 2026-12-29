import Charts
import SwiftUI
import UIKit

private struct ChartPoint: Identifiable {
    let index: Int
    let date: Date
    let price: Double

    var id: Int { index }
}

struct MetalDetailView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var colorScheme
    let item: MarketItem
    @State private var selectedRange: MetalChartRange = .day
    @State private var selectedIndex: Int?
    @State private var haptic = UISelectionFeedbackGenerator()

    private let chartHeight: CGFloat = 290

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                terminalPanel
                historyCard
                MetalStatsGrid(
                    stats: marketStats,
                    longRangeLabel: longRangeLabel,
                    formatter: priceFormatter
                )
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: selectedRange) { _, range in
            selectedIndex = nil
            guard item.yahooSymbol != nil, range.usesIntraday else { return }
            Task { await app.refreshMetals() }
        }
    }

    // MARK: Panel

    private var terminalPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            chartArea
            rangeBar
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                MetalBadge(symbol: item.symbol, tint: item.tint, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.headline)
                    Text(headerSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }

            Text(priceText)
                .font(.system(size: 34, weight: .bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            HStack(spacing: 8) {
                if let change = headerChange {
                    Text(MetalFormat.percent(change.percent, decimals: 2))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(MetalFormat.percentColor(change.percent))
                    Text(MetalFormat.signedPrice(change.amount))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(MetalFormat.percentColor(change.percent))
                } else {
                    Text("—")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text(selectedRange.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.08), in: Capsule())
            }
        }
    }

    private var rangeBar: some View {
        HStack(spacing: 4) {
            ForEach(MetalChartRange.allCases) { range in
                Button {
                    selectedRange = range
                } label: {
                    Text(range.title)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(selectedRange == range ? Color.primary : Color.secondary)
                        .background {
                            if selectedRange == range {
                                Capsule().fill(Color.primary.opacity(0.12))
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Chart

    @ViewBuilder
    private var chartArea: some View {
        let pts = points
        if pts.count >= 2 {
            tradingChart(pts)
        } else if item.yahooSymbol != nil && app.metalCharts.isRefreshing {
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: chartHeight)
        } else {
            Text(placeholderMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: chartHeight, alignment: .center)
                .multilineTextAlignment(.center)
        }
    }

    private func tradingChart(_ pts: [ChartPoint]) -> some View {
        let lastPrice = livePrice ?? pts[pts.count - 1].price
        let domain = yDomain(for: pts, lastPrice: lastPrice)
        let span = domain.upperBound - domain.lowerBound
        let trend = trendColor(for: pts)
        let selected = selectedPoint(in: pts)

        return Chart {
            ForEach(pts) { point in
                AreaMark(
                    x: .value("Index", point.index),
                    yStart: .value("Base", domain.lowerBound),
                    yEnd: .value("Price", point.price)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [trend.opacity(0.28), trend.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.linear)

                LineMark(
                    x: .value("Index", point.index),
                    y: .value("Price", point.price)
                )
                .foregroundStyle(trend)
                .lineStyle(StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))
                .interpolationMethod(.linear)
            }

            if selected == nil {
                RuleMark(y: .value("Last", lastPrice))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .foregroundStyle(trend.opacity(0.75))
            }

            if let selected {
                RuleMark(x: .value("Index", selected.index))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(Color.secondary.opacity(0.9))

                RuleMark(y: .value("Price", selected.price))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(Color.secondary.opacity(0.9))

                PointMark(
                    x: .value("Index", selected.index),
                    y: .value("Price", selected.price)
                )
                .symbolSize(260)
                .foregroundStyle(trend.opacity(0.25))

                PointMark(
                    x: .value("Index", selected.index),
                    y: .value("Price", selected.price)
                )
                .symbolSize(48)
                .foregroundStyle(trend)
            }
        }
        .chartXScale(domain: 0...(pts.count - 1))
        .chartYScale(domain: domain)
        .chartXAxis {
            AxisMarks(values: xAxisValues(count: pts.count)) { value in
                AxisValueLabel {
                    if let index = value.as(Int.self), pts.indices.contains(index) {
                        Text(axisDate(pts[index].date))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 5)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
                    .foregroundStyle(gridColor)
                AxisValueLabel {
                    if let price = value.as(Double.self) {
                        Text(axisPrice(price, span: span))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geo in
                if let frame = proxy.plotFrame {
                    let plot = geo[frame]
                    ZStack(alignment: .topLeading) {
                        overlayTags(
                            plot: plot,
                            chartWidth: geo.size.width,
                            points: pts,
                            domain: domain,
                            trend: trend,
                            lastPrice: lastPrice,
                            selected: selected
                        )

                        Rectangle()
                            .fill(Color.clear)
                            .contentShape(Rectangle())
                            .gesture(scrubGesture(plot: plot, count: pts.count))
                    }
                }
            }
        }
        .frame(height: chartHeight)
        .accessibilityLabel("\(item.title) \(selectedRange.title) chart. Drag to see prices.")
    }

    @ViewBuilder
    private func overlayTags(
        plot: CGRect,
        chartWidth: CGFloat,
        points: [ChartPoint],
        domain: ClosedRange<Double>,
        trend: Color,
        lastPrice: Double,
        selected: ChartPoint?
    ) -> some View {
        if let selected {
            priceTag(
                text: tagPrice(selected.price),
                color: crosshairTagColor,
                y: yPosition(selected.price, plot: plot, domain: domain),
                chartWidth: chartWidth
            )

            let x = xPosition(selected.index, count: points.count, plot: plot)
            let halfWidth: CGFloat = 62
            Text(tooltipDate(selected.date))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(crosshairTagColor, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                .fixedSize()
                .position(
                    x: min(max(x, plot.minX + halfWidth), plot.maxX - halfWidth),
                    y: plot.maxY + 14
                )
        } else {
            priceTag(
                text: tagPrice(lastPrice),
                color: trend,
                y: yPosition(lastPrice, plot: plot, domain: domain),
                chartWidth: chartWidth
            )
        }
    }

    private func priceTag(text: String, color: Color, y: CGFloat, chartWidth: CGFloat) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold).monospacedDigit())
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .background(color, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            .frame(width: chartWidth, height: 18, alignment: .trailing)
            .offset(x: 8, y: y - 9)
            .allowsHitTesting(false)
    }

    private func scrubGesture(plot: CGRect, count: Int) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard count > 1, plot.width > 0 else { return }
                let fraction = (value.location.x - plot.minX) / plot.width
                let clamped = min(max(fraction, 0), 1)
                let index = Int((clamped * CGFloat(count - 1)).rounded())
                if index != selectedIndex {
                    selectedIndex = index
                    haptic.selectionChanged()
                }
            }
            .onEnded { _ in
                selectedIndex = nil
            }
    }

    // MARK: History

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Price history")
                .font(.headline)

            ForEach(historyRows) { row in
                HStack {
                    Text(row.title)
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(MetalFormat.percent(row.percent))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(MetalFormat.percentColor(row.percent))
                }
                .font(.subheadline)
            }
        }
        .metalCard()
    }

    // MARK: Data

    private var points: [ChartPoint] {
        let samples: [MetalSample]
        switch item {
        case .metal(let metal) where metal.yahooSymbol != nil:
            samples = app.metalCharts.points(for: metal, range: selectedRange)
        case .metal(.rhodium):
            samples = MetalMath.displayPoints(app.pgm.rhodiumHistory.samples, range: selectedRange)
        case .nationalAverage:
            samples = MetalMath.displayPoints(app.nationalAverageHistory.samples, range: selectedRange)
        case .metal:
            samples = []
        }
        return samples.enumerated().map { ChartPoint(index: $0.offset, date: $0.element.date, price: $0.element.price) }
    }

    private func selectedPoint(in pts: [ChartPoint]) -> ChartPoint? {
        guard let selectedIndex, pts.indices.contains(selectedIndex) else { return nil }
        return pts[selectedIndex]
    }

    private var livePrice: Double? {
        switch item {
        case .metal(let metal):
            app.pgm.quote.map { metal.spotPrice(from: $0) }
        case .nationalAverage:
            app.catalogMedianPayPrice
        }
    }

    private var displayedPrice: Double? {
        let pts = points
        if let selected = selectedPoint(in: pts) { return selected.price }
        return livePrice ?? pts.last?.price
    }

    private var priceText: String {
        guard let displayedPrice else { return "—" }
        if selectedPoint(in: points) != nil {
            return item == .nationalAverage ? PriceCalculator.formatted(displayedPrice) : MetalFormat.price(displayedPrice)
        }
        return item == .nationalAverage ? PriceCalculator.formatted(displayedPrice) : MetalFormat.spot(displayedPrice)
    }

    private var headerSubtitle: String {
        if let selected = selectedPoint(in: points) {
            return tooltipDate(selected.date)
        }
        return "\(item.unitLabel) · Global commodity market"
    }

    private var headerChange: (percent: Double, amount: Double)? {
        let pts = points
        guard let first = pts.first, pts.count >= 2, let current = displayedPrice else { return nil }
        guard let percent = MetalMath.percentChange(from: first.price, to: current) else { return nil }
        return (percent, current - first.price)
    }

    private var historyRows: [MetalHistoryRow] {
        MetalMath.historyRows(points: historySource)
    }

    private var historySource: [MetalSample] {
        switch item {
        case .metal(let metal) where metal.yahooSymbol != nil:
            app.metalCharts.dailyPoints(for: metal)
        case .metal(.rhodium):
            app.pgm.rhodiumHistory.samples
        case .nationalAverage:
            app.nationalAverageHistory.samples
        case .metal:
            []
        }
    }

    private var marketStats: MetalMarketStats {
        switch item {
        case .metal(let metal) where metal.yahooSymbol != nil:
            MetalMath.stats(
                intraday: app.metalCharts.points(for: metal, range: .day),
                daily: app.metalCharts.dailyPoints(for: metal),
                live: livePrice
            )
        case .metal(.rhodium):
            MetalMath.stats(
                intraday: MetalMath.displayPoints(app.pgm.rhodiumHistory.samples, range: .day),
                daily: app.pgm.rhodiumHistory.samples,
                live: livePrice
            )
        case .nationalAverage:
            MetalMath.stats(
                intraday: MetalMath.displayPoints(app.nationalAverageHistory.samples, range: .day),
                daily: app.nationalAverageHistory.samples,
                live: livePrice
            )
        case .metal:
            MetalMarketStats()
        }
    }

    private var longRangeLabel: String {
        switch item {
        case .metal(let metal) where metal.yahooSymbol != nil:
            L("52-week")
        default:
            L("Since tracking")
        }
    }

    private func priceFormatter(_ value: Double) -> String {
        item == .nationalAverage ? PriceCalculator.formatted(value) : MetalFormat.spot(value)
    }

    private var placeholderMessage: String {
        switch item {
        case .metal(let metal) where metal.yahooSymbol != nil:
            app.metalCharts.lastError ?? L("Chart unavailable right now.")
        case .nationalAverage:
            if app.nationalAverageHistory.samples.count < 2 {
                L("Average history fills in each time you open CatXapp or refresh prices.")
            } else {
                L("Not enough prices in this range yet.")
            }
        default:
            if historySource.count < 2 {
                L("Price history will show here as the market updates.")
            } else {
                L("Not enough prices in this range yet.")
            }
        }
    }

    // MARK: Geometry and formatting

    private func yDomain(for pts: [ChartPoint], lastPrice: Double) -> ClosedRange<Double> {
        let prices = pts.map(\.price) + [lastPrice]
        let low = prices.min() ?? 0
        let high = prices.max() ?? 0
        if high - low < 0.01 {
            return (low - 1)...(high + 1)
        }
        let pad = (high - low) * 0.1
        return (low - pad)...(high + pad)
    }

    private func xPosition(_ index: Int, count: Int, plot: CGRect) -> CGFloat {
        guard count > 1 else { return plot.minX }
        return plot.minX + CGFloat(index) / CGFloat(count - 1) * plot.width
    }

    private func yPosition(_ price: Double, plot: CGRect, domain: ClosedRange<Double>) -> CGFloat {
        let span = domain.upperBound - domain.lowerBound
        guard span > 0 else { return plot.midY }
        let fraction = (domain.upperBound - price) / span
        return plot.minY + CGFloat(fraction) * plot.height
    }

    private func xAxisValues(count: Int) -> [Int] {
        guard count > 3 else { return [] }
        let last = Double(count - 1)
        return [0.17, 0.5, 0.83].map { Int((last * $0).rounded()) }
    }

    private func trendColor(for pts: [ChartPoint]) -> Color {
        guard let first = pts.first, let last = pts.last else { return MetalFormat.up }
        return last.price >= first.price ? MetalFormat.up : MetalFormat.down
    }

    private func axisDate(_ date: Date) -> String {
        switch selectedRange {
        case .day:
            date.formatted(.dateTime.hour().minute())
        case .week:
            date.formatted(.dateTime.weekday(.abbreviated).hour())
        case .month, .threeMonths:
            date.formatted(.dateTime.month(.abbreviated).day())
        case .year:
            date.formatted(.dateTime.month(.abbreviated).year(.twoDigits))
        }
    }

    private func tooltipDate(_ date: Date) -> String {
        if selectedRange.usesIntraday {
            return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
        }
        return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year())
    }

    private func axisPrice(_ value: Double, span: Double) -> String {
        value.formatted(.number.precision(.fractionLength(span < 6 ? 1 : 0)))
    }

    private func tagPrice(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(2)))
    }

    private var panelBackground: Color {
        colorScheme == .dark ? Color(red: 0.075, green: 0.09, blue: 0.133) : Color(.systemBackground)
    }

    private var gridColor: Color {
        Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.14)
    }

    private var crosshairTagColor: Color {
        Color(red: 0.21, green: 0.23, blue: 0.27)
    }
}
