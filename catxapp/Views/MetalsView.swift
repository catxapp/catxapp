import SwiftUI

struct MetalsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @State private var path: [MarketItem] = []

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if app.subscription.hasLiveMarketAccess {
                    metalList
                } else {
                    lockedList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Metals")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if app.subscription.hasLiveMarketAccess {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task {
                                await app.refreshLiveMarket(force: true)
                                await app.refreshMetals(force: true)
                            }
                        } label: {
                            if app.metalCharts.isRefreshing || app.pgm.isRefreshing {
                                ProgressView()
                            } else {
                                Image(systemName: "arrow.clockwise")
                            }
                        }
                        .disabled(app.metalCharts.isRefreshing || app.pgm.isRefreshing)
                        .accessibilityLabel("Refresh metal prices")
                    }
                }
            }
            .navigationDestination(for: MarketItem.self) { item in
                MetalDetailView(item: item)
            }
        }
        .task(id: marketSession) {
            guard app.subscription.hasLiveMarketAccess, app.selectedTab == .metals else { return }
            await app.refreshMetals()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15 * 60))
                guard !Task.isCancelled else { return }
                await app.refreshMetals()
            }
        }
        .onAppear(perform: openPendingMetal)
        .onChange(of: app.metalToOpen) { _, _ in
            openPendingMetal()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, app.selectedTab == .metals else { return }
            Task { await app.refreshMetals() }
        }
    }

    private var marketSession: String {
        let access = app.subscription.hasLiveMarketAccess ? "live" : "locked"
        let visible = app.selectedTab == .metals ? "visible" : "hidden"
        return "\(access)-\(visible)"
    }

    private var metalList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                statusHeader

                VStack(spacing: 12) {
                    ForEach(MetalID.allCases) { metal in
                        NavigationLink(value: MarketItem.metal(metal)) {
                            MetalRow(metal: metal)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("Global commodity market")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, -4)

                if let lastError = app.metalCharts.lastError, app.metalCharts.latestPrice(for: .platinum) == nil {
                    Text(lastError)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                NavigationLink(value: MarketItem.nationalAverage) {
                    NationalAverageRow()
                }
                .buttonStyle(.plain)

                HighestValueCodesCard()
            }
            .padding()
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private var lockedList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Live market details are on Essential")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ForEach(MetalID.allCases) { metal in
                    Button {
                        app.presentPaywall(focus: .essential)
                    } label: {
                        lockedRow(symbol: metal.symbol, title: metal.name, tint: metal.tint)
                    }
                    .buttonStyle(.plain)
                }

                Text("Global commodity market")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, -4)

                Button {
                    app.presentPaywall(focus: .essential)
                } label: {
                    lockedRow(symbol: L("Avg"), title: L("National price average"), tint: Color.accentColor)
                }
                .buttonStyle(.plain)

                Button {
                    app.presentPaywall(focus: .essential)
                } label: {
                    LockedMarketCard(
                        title: L("Highest-value codes"),
                        detail: L("Live prices for the most valuable converters")
                    )
                }
                .buttonStyle(.plain)
            }
            .padding()
        }
    }

    private var statusHeader: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(statusColor)
                .frame(width: 7, height: 7)
            Text(statusTitle)
                .font(.subheadline.weight(.semibold))
            if let updated = listUpdatedAt {
                Text("· Updated \(updated.formatted(date: .omitted, time: .shortened))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var statusTitle: String {
        if app.pgm.quote != nil { return L("Live") }
        if app.pgm.isRefreshing { return L("Updating") }
        return L("Market")
    }

    private var statusColor: Color {
        app.pgm.quote != nil ? MetalFormat.up : Color.secondary.opacity(0.6)
    }

    private func lockedRow(symbol: String, title: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            MetalBadge(symbol: symbol, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("Essential")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "lock.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.accentColor)
        }
        .metalCard()
        .accessibilityLabel("\(title) chart locked. Subscribe to Essential.")
    }

    private var listUpdatedAt: Date? {
        let chartDate = app.metalCharts.newestUpdate
        let quoteDate = app.pgm.quote?.updatedAt
        return [chartDate, quoteDate].compactMap { $0 }.max()
    }

    private func openPendingMetal() {
        guard app.subscription.hasLiveMarketAccess, let item = app.metalToOpen else { return }
        path = [item]
        app.metalToOpen = nil
    }
}

private struct MetalRow: View {
    @Environment(AppModel.self) private var app
    let metal: MetalID

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                MetalBadge(symbol: metal.symbol, tint: metal.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(metal.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("Per troy ounce")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(priceText)
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)
                    Text(headlineChange)
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(MetalFormat.percentColor(dayChange))
                }
            }

            if sparkline.count >= 2 {
                MetalSparkline(points: sparkline, tint: sparklineTint, height: 44)
            }

            HStack(spacing: 8) {
                MetalPeriodChip(title: "1D", percent: dayChange)
                MetalPeriodChip(title: "1W", percent: weekChange)
                MetalPeriodChip(title: "1M", percent: monthChange)
                Spacer(minLength: 0)
            }

            if let highLow {
                Text("High \(MetalFormat.spot(highLow.high))   Low \(MetalFormat.spot(highLow.low))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .metalCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(metal.name), \(priceText), \(MetalFormat.percent(dayChange)) today")
    }

    private var priceText: String {
        guard let price else { return "—" }
        return MetalFormat.spot(price)
    }

    private var price: Double? {
        app.pgm.quote.map { metal.spotPrice(from: $0) }
    }

    private var headlineChange: String {
        if let dayChange {
            return "\(MetalFormat.percent(dayChange))  1D"
        }
        return MetalMath.trackingLabel(samples: historyPoints)
    }

    private var dayChange: Double? {
        MetalMath.percentLookingBack(days: 1, points: MetalMath.appendingLive(historyPoints, price: price))
    }

    private var weekChange: Double? {
        MetalMath.percentLookingBack(days: 7, points: MetalMath.appendingLive(historyPoints, price: price))
    }

    private var monthChange: Double? {
        MetalMath.percentLookingBack(days: 30, points: MetalMath.appendingLive(historyPoints, price: price))
    }

    private var historyPoints: [MetalSample] {
        switch metal {
        case .platinum, .palladium:
            app.metalCharts.dailyPoints(for: metal)
        case .rhodium:
            app.pgm.rhodiumHistory.samples
        }
    }

    private var sparklineTint: Color {
        guard let first = sparkline.first, let last = sparkline.last else { return MetalFormat.up }
        return last.price >= first.price ? MetalFormat.up : MetalFormat.down
    }

    private var sparkline: [MetalSample] {
        let points: [MetalSample]
        switch metal {
        case .platinum, .palladium:
            let day = app.metalCharts.points(for: metal, range: .day)
            points = day.count >= 2 ? day : app.metalCharts.sparkline(for: metal)
        case .rhodium:
            let day = MetalMath.displayPoints(app.pgm.rhodiumHistory.samples, range: .day)
            points = day.count >= 2 ? day : MetalMath.displayPoints(app.pgm.rhodiumHistory.samples, range: .month)
        }
        return points.count >= 2 ? points : []
    }

    private var highLow: (high: Double, low: Double)? {
        let dayPoints: [MetalSample]
        switch metal {
        case .platinum, .palladium:
            dayPoints = app.metalCharts.points(for: metal, range: .day)
        case .rhodium:
            dayPoints = MetalMath.displayPoints(app.pgm.rhodiumHistory.samples, range: .day)
        }
        if let range = MetalMath.highLow(dayPoints) { return range }
        return MetalMath.highLow(sparkline)
    }
}

private struct NationalAverageRow: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                MetalBadge(symbol: "Avg", tint: Color.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("National price average")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("Catalog median")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(priceText)
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)
                    Text(headlineChange)
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(MetalFormat.percentColor(dayChange))
                }
            }

            if sparkline.count >= 2 {
                MetalSparkline(points: sparkline, tint: sparklineTint, height: 44)
            }

            HStack(spacing: 8) {
                MetalPeriodChip(title: "1D", percent: dayChange)
                MetalPeriodChip(title: "1W", percent: weekChange)
                MetalPeriodChip(title: "1M", percent: monthChange)
                Spacer(minLength: 0)
            }
        }
        .metalCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("National price average, \(priceText), \(MetalFormat.percent(dayChange))")
    }

    private var priceText: String {
        guard let price = app.catalogMedianPayPrice else { return "—" }
        return PriceCalculator.formatted(price)
    }

    private var headlineChange: String {
        if let dayChange {
            return "\(MetalFormat.percent(dayChange))  1D"
        }
        return MetalMath.trackingLabel(samples: app.nationalAverageHistory.samples)
    }

    private var samples: [MetalSample] {
        MetalMath.appendingLive(app.nationalAverageHistory.samples, price: app.catalogMedianPayPrice)
    }

    private var dayChange: Double? { MetalMath.percentLookingBack(days: 1, points: samples) }
    private var weekChange: Double? { MetalMath.percentLookingBack(days: 7, points: samples) }
    private var monthChange: Double? { MetalMath.percentLookingBack(days: 30, points: samples) }

    private var sparkline: [MetalSample] {
        let points = MetalMath.displayPoints(app.nationalAverageHistory.samples, range: .month)
        return points.count >= 2 ? points : []
    }

    private var sparklineTint: Color { MetalFormat.percentColor(dayChange ?? monthChange) }
}

struct MetalBadge: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 40

    var body: some View {
        Text(symbol)
            .font(.caption.weight(.bold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.28), in: Circle())
    }
}

struct MetalSparkline: View {
    let points: [MetalSample]
    let tint: Color
    var height: CGFloat = 32

    var body: some View {
        Canvas { context, size in
            let samples = MetalMath.downsample(points, maxCount: 48)
            guard samples.count >= 2 else { return }
            let prices = samples.map(\.price)
            let low = prices.min() ?? 0
            let high = prices.max() ?? 1
            let span = max(high - low, 0.01)
            var path = Path()
            for (index, sample) in samples.enumerated() {
                let x = CGFloat(index) / CGFloat(samples.count - 1) * size.width
                let y = (1 - CGFloat((sample.price - low) / span)) * size.height
                let point = CGPoint(x: x, y: y)
                if index == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            context.stroke(
                path,
                with: .color(tint),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

extension View {
    func metalCard() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(.systemBackground))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
            }
    }
}
