import Foundation

nonisolated enum YahooFuturesClient {
    private struct Response: Decodable {
        struct Chart: Decodable {
            struct Result: Decodable {
                struct Indicators: Decodable {
                    struct Quote: Decodable {
                        let close: [Double?]?
                    }

                    let quote: [Quote]?
                }

                let timestamp: [Int]?
                let indicators: Indicators?
            }

            let result: [Result]?
        }

        let chart: Chart
    }

    private struct CachedSeries: Codable {
        let points: [MetalSample]
        let fetchedAt: Date
    }

    nonisolated static func fetch(symbol: String, interval: String, range: String) async -> [MetalSample]? {
        guard let url = chartURL(symbol: symbol, interval: interval, range: range) else { return nil }

        var request = URLRequest(url: url)
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )
        request.timeoutInterval = 20

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(Response.self, from: data)
            guard let result = decoded.chart.result?.first else { return nil }
            return samples(timestamps: result.timestamp ?? [], closes: result.indicators?.quote?.first?.close ?? [])
        } catch {
            return nil
        }
    }

    nonisolated static func loadCache(symbol: String, interval: String, range: String) -> (points: [MetalSample], fetchedAt: Date)? {
        let url = cacheURL(symbol: symbol, interval: interval, range: range)
        guard let data = try? Data(contentsOf: url),
              let cached = try? JSONDecoder().decode(CachedSeries.self, from: data),
              !cached.points.isEmpty else {
            return nil
        }
        return (cached.points, cached.fetchedAt)
    }

    nonisolated static func saveCache(symbol: String, interval: String, range: String, points: [MetalSample], fetchedAt: Date = Date()) {
        guard !points.isEmpty, let data = try? JSONEncoder().encode(CachedSeries(points: points, fetchedAt: fetchedAt)) else {
            return
        }
        try? data.write(to: cacheURL(symbol: symbol, interval: interval, range: range), options: .atomic)
    }

    private nonisolated static func samples(timestamps: [Int], closes: [Double?]) -> [MetalSample] {
        zip(timestamps, closes).compactMap { timestamp, close in
            guard let close, close > 0, close.isFinite else { return nil }
            return MetalSample(date: Date(timeIntervalSince1970: TimeInterval(timestamp)), price: close)
        }
        .sorted { $0.date < $1.date }
    }

    private nonisolated static func chartURL(symbol: String, interval: String, range: String) -> URL? {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "=")
        let encoded = symbol.addingPercentEncoding(withAllowedCharacters: allowed) ?? symbol
        return URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=\(interval)&range=\(range)")
    }

    private nonisolated static func cacheURL(symbol: String, interval: String, range: String) -> URL {
        let safeSymbol = symbol.replacingOccurrences(of: "=", with: "_")
        return MetalFileStore.fileURL("\(safeSymbol)-\(interval)-\(range).json")
    }
}
