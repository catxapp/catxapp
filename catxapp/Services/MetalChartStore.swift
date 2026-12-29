import Foundation

@MainActor
@Observable
final class MetalChartStore {
    private(set) var isRefreshing = false
    private(set) var lastError: String?

    private var daily: [MetalID: [MetalSample]] = [:]
    private var intraday: [String: [MetalSample]] = [:]
    private var lastSuccessAt: Date?

    private let futures = [MetalID.platinum, MetalID.palladium]
    private let cooldown: TimeInterval = 60
    private let seriesSpecs: [(MetalChartRange, String, String)] = [
        (.year, "1d", "1y"),
        (.day, "5m", "1d"),
        (.week, "15m", "5d")
    ]

    init() {
        loadCache()
    }

    func latestPrice(for metal: MetalID) -> Double? {
        newestSample(for: metal)?.price
    }

    func updatedAt(for metal: MetalID) -> Date? {
        newestSample(for: metal)?.date
    }

    var newestUpdate: Date? {
        futures.compactMap { updatedAt(for: $0) }.max()
    }

    func sparkline(for metal: MetalID) -> [MetalSample] {
        let points = MetalMath.slice(daily[metal] ?? [], days: 30)
        return points.count >= 2 ? points : []
    }

    func dailyPoints(for metal: MetalID) -> [MetalSample] {
        daily[metal] ?? []
    }

    func points(for metal: MetalID, range: MetalChartRange) -> [MetalSample] {
        switch range {
        case .day, .week:
            return intraday[key(metal, range)] ?? []
        case .month, .threeMonths, .year:
            return MetalMath.slice(daily[metal] ?? [], days: range.lookbackDays)
        }
    }

    func refresh(force: Bool = false) async {
        guard !isRefreshing else { return }
        let requests = pendingRequests(force: force)
        guard !requests.isEmpty else { return }

        let showSpinner = force || futures.allSatisfy { (daily[$0] ?? []).isEmpty }
        if showSpinner {
            isRefreshing = true
        }
        defer {
            if showSpinner {
                isRefreshing = false
            }
        }

        let results = await withTaskGroup(of: FetchOutcome.self) { group in
            for request in requests {
                let symbol = request.symbol
                group.addTask {
                    let points = await YahooFuturesClient.fetch(
                        symbol: symbol,
                        interval: request.interval,
                        range: request.yahooRange
                    )
                    return FetchOutcome(request: request, points: points)
                }
            }

            var collected: [FetchOutcome] = []
            for await outcome in group {
                collected.append(outcome)
            }
            return collected
        }

        var anySuccess = false
        var nextDaily = daily
        var nextIntraday = intraday
        for outcome in results {
            guard let points = outcome.points, !points.isEmpty else {
                continue
            }
            anySuccess = true
            switch outcome.request.range {
            case .year:
                nextDaily[outcome.request.metal] = points
            case .day, .week:
                nextIntraday[key(outcome.request.metal, outcome.request.range)] = points
            case .month, .threeMonths:
                break
            }
            YahooFuturesClient.saveCache(
                symbol: outcome.request.symbol,
                interval: outcome.request.interval,
                range: outcome.request.yahooRange,
                points: points
            )
        }
        daily = nextDaily
        intraday = nextIntraday

        if anySuccess {
            lastSuccessAt = Date()
        }
        let stillEmpty = futures.allSatisfy { (daily[$0] ?? []).isEmpty }
        lastError = stillEmpty ? L("Could not load market prices.") : nil
    }

    private func pendingRequests(force: Bool) -> [FetchRequest] {
        let withinCooldown = !force && lastSuccessAt.map { Date().timeIntervalSince($0) < cooldown } == true
        return futures.flatMap { metal in
            guard let symbol = metal.yahooSymbol else { return [FetchRequest]() }
            return seriesSpecs.compactMap { spec in
                let request = FetchRequest(
                    metal: metal,
                    symbol: symbol,
                    range: spec.0,
                    interval: spec.1,
                    yahooRange: spec.2
                )
                if points(for: metal, range: spec.0).isEmpty { return request }
                return withinCooldown ? nil : request
            }
        }
    }

    private func newestSample(for metal: MetalID) -> MetalSample? {
        let candidates = (daily[metal] ?? [])
            + (intraday[key(metal, .day)] ?? [])
            + (intraday[key(metal, .week)] ?? [])
        return candidates.max { $0.date < $1.date }
    }

    private func loadCache() {
        for metal in futures {
            guard let symbol = metal.yahooSymbol else { continue }
            for spec in seriesSpecs {
                guard let cached = YahooFuturesClient.loadCache(symbol: symbol, interval: spec.1, range: spec.2) else {
                    continue
                }
                store(cached.points, metal: metal, range: spec.0)
            }
        }
    }

    private func store(_ points: [MetalSample], metal: MetalID, range: MetalChartRange) {
        switch range {
        case .year:
            var updated = daily
            updated[metal] = points
            daily = updated
        case .day, .week:
            var updated = intraday
            updated[key(metal, range)] = points
            intraday = updated
        case .month, .threeMonths:
            break
        }
    }

    private func key(_ metal: MetalID, _ range: MetalChartRange) -> String {
        "\(metal.rawValue)-\(range.rawValue)"
    }
}

private struct FetchRequest: Sendable {
    let metal: MetalID
    let symbol: String
    let range: MetalChartRange
    let interval: String
    let yahooRange: String
}

private struct FetchOutcome: Sendable {
    let request: FetchRequest
    let points: [MetalSample]?
}
