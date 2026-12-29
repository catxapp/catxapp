import SwiftUI

enum MetalID: String, CaseIterable, Identifiable, Hashable, Sendable {
    case platinum
    case palladium
    case rhodium

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .platinum: "Pt"
        case .palladium: "Pd"
        case .rhodium: "Rh"
        }
    }

    var name: String {
        switch self {
        case .platinum: L("Platinum")
        case .palladium: L("Palladium")
        case .rhodium: L("Rhodium")
        }
    }

    var tint: Color {
        switch self {
        case .platinum: Color(red: 0.12, green: 0.45, blue: 0.98)
        case .palladium: Color(red: 0.0, green: 0.68, blue: 0.36)
        case .rhodium: Color(red: 0.96, green: 0.46, blue: 0.05)
        }
    }

    var yahooSymbol: String? {
        switch self {
        case .platinum: "PL=F"
        case .palladium: "PA=F"
        case .rhodium: nil
        }
    }

    func spotPrice(from quote: PGMQuote) -> Double {
        switch self {
        case .platinum: quote.pt
        case .palladium: quote.pd
        case .rhodium: quote.rh
        }
    }
}

enum MarketItem: Hashable, Identifiable {
    case metal(MetalID)
    case nationalAverage

    var id: String {
        switch self {
        case .metal(let metal): metal.rawValue
        case .nationalAverage: "nationalAverage"
        }
    }

    var title: String {
        switch self {
        case .metal(let metal): metal.name
        case .nationalAverage: L("National price average")
        }
    }

    var symbol: String {
        switch self {
        case .metal(let metal): metal.symbol
        case .nationalAverage: L("Avg")
        }
    }

    var tint: Color {
        switch self {
        case .metal(let metal): metal.tint
        case .nationalAverage: Color.accentColor
        }
    }

    var yahooSymbol: String? {
        switch self {
        case .metal(let metal): metal.yahooSymbol
        case .nationalAverage: nil
        }
    }

    var unitLabel: String {
        switch self {
        case .metal: L("Per troy ounce")
        case .nationalAverage: L("Per converter")
        }
    }
}

enum MetalChartRange: String, CaseIterable, Identifiable, Hashable, Sendable {
    case day
    case week
    case month
    case threeMonths
    case year

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: "1D"
        case .week: "1W"
        case .month: "1M"
        case .threeMonths: "3M"
        case .year: "1Y"
        }
    }

    var lookbackDays: Int {
        switch self {
        case .day: 1
        case .week: 7
        case .month: 31
        case .threeMonths: 93
        case .year: 366
        }
    }

    var usesIntraday: Bool {
        switch self {
        case .day, .week: true
        case .month, .threeMonths, .year: false
        }
    }
}

nonisolated struct MetalSample: Codable, Hashable, Identifiable, Sendable {
    let date: Date
    let price: Double

    var id: TimeInterval { date.timeIntervalSince1970 }
}

struct MetalHistoryRow: Identifiable, Hashable, Sendable {
    let title: String
    let percent: Double?

    var id: String { title }
}

struct MetalMarketStats: Hashable, Sendable {
    var dayHigh: Double?
    var dayLow: Double?
    var previousClose: Double?
    var week52High: Double?
    var week52Low: Double?

    var dayRange: Double? {
        guard let dayHigh, let dayLow else { return nil }
        let span = dayHigh - dayLow
        return span > 0 ? span : nil
    }
}

enum MetalMath {
    static func percentChange(from baseline: Double, to latest: Double) -> Double? {
        guard baseline > 0, latest.isFinite, baseline.isFinite else { return nil }
        return (latest - baseline) / baseline * 100
    }

    static func percentLookingBack(days: Int, points: [MetalSample], now: Date = Date()) -> Double? {
        let sorted = points.sorted { $0.date < $1.date }
        guard let latest = sorted.last else { return nil }
        guard let target = Calendar.current.date(byAdding: .day, value: -days, to: now) else { return nil }
        guard let baseline = sorted.last(where: { $0.date <= target }) else { return nil }
        guard baseline.date < latest.date else { return nil }
        return percentChange(from: baseline.price, to: latest.price)
    }

    static func historyRows(points: [MetalSample], now: Date = Date()) -> [MetalHistoryRow] {
        [
            MetalHistoryRow(title: L("24 hours"), percent: percentLookingBack(days: 1, points: points, now: now)),
            MetalHistoryRow(title: L("7 days"), percent: percentLookingBack(days: 7, points: points, now: now)),
            MetalHistoryRow(title: L("30 days"), percent: percentLookingBack(days: 30, points: points, now: now)),
            MetalHistoryRow(title: L("90 days"), percent: percentLookingBack(days: 90, points: points, now: now))
        ]
    }

    static func slice(_ points: [MetalSample], days: Int, now: Date = Date()) -> [MetalSample] {
        guard let start = Calendar.current.date(byAdding: .day, value: -days, to: now) else {
            return points.sorted { $0.date < $1.date }
        }
        return points.filter { $0.date >= start }.sorted { $0.date < $1.date }
    }

    static func dailyLast(_ points: [MetalSample], calendar: Calendar = .current) -> [MetalSample] {
        var lastByDay: [Date: MetalSample] = [:]
        for point in points.sorted(by: { $0.date < $1.date }) {
            lastByDay[calendar.startOfDay(for: point.date)] = point
        }
        return lastByDay.keys.sorted().compactMap { lastByDay[$0] }
    }

    static func displayPoints(_ points: [MetalSample], range: MetalChartRange, now: Date = Date()) -> [MetalSample] {
        let window = slice(points, days: range.lookbackDays, now: now)
        switch range {
        case .day, .week:
            return window
        case .month, .threeMonths, .year:
            return dailyLast(window)
        }
    }

    static func downsample(_ points: [MetalSample], maxCount: Int) -> [MetalSample] {
        guard points.count > maxCount, maxCount > 1 else { return points }
        let step = Double(points.count - 1) / Double(maxCount - 1)
        return (0..<maxCount).map { index in
            points[min(Int((Double(index) * step).rounded()), points.count - 1)]
        }
    }

    static func appendingLive(_ points: [MetalSample], price: Double?, at date: Date = Date()) -> [MetalSample] {
        guard let price, price > 0 else { return points.sorted { $0.date < $1.date } }
        var sorted = points.sorted { $0.date < $1.date }
        if let last = sorted.last, Calendar.current.isDate(last.date, inSameDayAs: date), date >= last.date {
            sorted[sorted.count - 1] = MetalSample(date: date, price: price)
        } else if sorted.last.map({ $0.date < date }) != false {
            sorted.append(MetalSample(date: date, price: price))
        }
        return sorted
    }

    static func highLow(_ points: [MetalSample]) -> (high: Double, low: Double)? {
        let prices = points.map(\.price)
        guard let high = prices.max(), let low = prices.min() else { return nil }
        return (high, low)
    }

    static func previousClose(daily: [MetalSample], now: Date = Date(), calendar: Calendar = .current) -> Double? {
        let today = calendar.startOfDay(for: now)
        return daily
            .sorted { $0.date < $1.date }
            .last { calendar.startOfDay(for: $0.date) < today }?
            .price
    }

    static func stats(intraday: [MetalSample], daily: [MetalSample], live: Double?, now: Date = Date()) -> MetalMarketStats {
        let calendar = Calendar.current
        let todayIntraday = intraday.filter { calendar.isDate($0.date, inSameDayAs: now) }
        let dayPoints = todayIntraday.isEmpty ? slice(daily, days: 1, now: now) : todayIntraday
        var dayPrices = dayPoints.map(\.price)
        if let live { dayPrices.append(live) }

        let yearPoints = slice(daily, days: 366, now: now)
        var yearPrices = yearPoints.map(\.price)
        if let live { yearPrices.append(live) }

        return MetalMarketStats(
            dayHigh: dayPrices.max(),
            dayLow: dayPrices.min(),
            previousClose: previousClose(daily: daily, now: now),
            week52High: yearPrices.max(),
            week52Low: yearPrices.min()
        )
    }

    static func trackingLabel(samples: [MetalSample]) -> String {
        guard let first = samples.min(by: { $0.date < $1.date }) else {
            return L("Tracking starts on the next refresh")
        }
        let started = first.date.formatted(date: .abbreviated, time: .omitted)
        if samples.count < 2 {
            return L("Tracking since \(started)")
        }
        return L("Not enough history yet")
    }
}

enum MetalFormat {
    static func price(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(2)).locale(AppLanguage.selection.locale))
    }

    static func spot(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)).locale(AppLanguage.selection.locale))
    }

    static let up = Color(red: 0.0, green: 0.75, blue: 0.53)
    static let down = Color(red: 0.96, green: 0.27, blue: 0.36)

    static func percent(_ value: Double?, decimals: Int = 1) -> String {
        guard let value else { return "—" }
        let number = value.formatted(.number.precision(.fractionLength(decimals)).sign(strategy: .always(includingZero: false)))
        return "\(number)%"
    }

    static func signedPrice(_ value: Double) -> String {
        let amount = abs(value).formatted(.currency(code: "USD").precision(.fractionLength(2)).locale(AppLanguage.selection.locale))
        return value < 0 ? "−\(amount)" : "+\(amount)"
    }

    static func percentColor(_ value: Double?) -> Color {
        guard let value else { return .secondary }
        if value > 0 { return up }
        if value < 0 { return down }
        return .secondary
    }
}
