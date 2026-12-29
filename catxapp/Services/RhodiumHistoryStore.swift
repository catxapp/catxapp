import Foundation

@MainActor
@Observable
final class PriceHistoryStore {
    private(set) var samples: [MetalSample] = []

    private let fileName: String
    private let minimumSpacing: TimeInterval
    private let maxAge: TimeInterval = 370 * 24 * 60 * 60

    init(fileName: String, minimumSpacing: TimeInterval) {
        self.fileName = fileName
        self.minimumSpacing = minimumSpacing
        samples = Self.load(fileName: fileName)
    }

    func record(price: Double, at date: Date = Date(), force: Bool = false) {
        guard price > 0, price.isFinite else { return }
        if !force, let last = samples.last, date.timeIntervalSince(last.date) < minimumSpacing {
            return
        }

        var updated = samples
        if force, let last = updated.last, date.timeIntervalSince(last.date) < 5 {
            updated.removeLast()
        }
        updated.append(MetalSample(date: date, price: price))
        let cutoff = date.addingTimeInterval(-maxAge)
        updated.removeAll { $0.date < cutoff }
        samples = updated
        Self.save(samples, fileName: fileName)
    }

    private static func load(fileName: String) -> [MetalSample] {
        let url = MetalFileStore.fileURL(fileName)
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([MetalSample].self, from: data)) ?? []
    }

    private static func save(_ samples: [MetalSample], fileName: String) {
        let url = MetalFileStore.fileURL(fileName)
        guard let data = try? JSONEncoder().encode(samples) else { return }
        try? data.write(to: url, options: .atomic)
    }
}

enum MetalFileStore {
    nonisolated static func fileURL(_ name: String) -> URL {
        directory().appendingPathComponent(name)
    }

    nonisolated static func directory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = base.appendingPathComponent("MetalMarket", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
