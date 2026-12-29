import Foundation

@MainActor
@Observable
final class CatalogStore {
    private(set) var converters: [CatalyticConverter] = []
    private(set) var supplier: String = ""
    private(set) var anchorDate: String = ""
    /// Median of positive PDF/list anchor prices (zeros excluded). Used for home market pulse.
    private(set) var medianPositiveAnchorPrice: Double = 0
    /// Highest list-price converters. Live rank matches this because every code uses the same index scale.
    private(set) var highestAnchorConverters: [CatalyticConverter] = []
    private(set) var loadError: String?
    private(set) var isLoaded = false

    private var byCode: [String: CatalyticConverter] = [:]
    private var searchIndex = CatalogSearchIndex.empty

    init() {}

    func load() async {
        guard !isLoaded else { return }

        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json") else {
            loadError = L("Catalog file missing from app bundle.")
            isLoaded = true
            return
        }

        do {
            let document = try await Task.detached(priority: .userInitiated) {
                let data = try Data(contentsOf: url)
                return try JSONDecoder().decode(CatalogDocument.self, from: data)
            }.value

            converters = document.entries
            supplier = document.supplier
            anchorDate = document.anchorDate
            highestAnchorConverters = document.entries
                .filter { $0.anchorPrice > 0 }
                .sorted { $0.anchorPrice > $1.anchorPrice }
                .prefix(8)
                .map { $0 }
            let positive = document.entries.map(\.anchorPrice).filter { $0 > 0 }.sorted()
            if positive.isEmpty {
                medianPositiveAnchorPrice = 0
            } else if positive.count % 2 == 1 {
                medianPositiveAnchorPrice = positive[positive.count / 2]
            } else {
                let mid = positive.count / 2
                medianPositiveAnchorPrice = (positive[mid - 1] + positive[mid]) / 2
            }
            byCode = Dictionary(
                document.entries.map { (CatalogSearchIndex.normalizeCodeForLookup($0.code), $0) },
                uniquingKeysWith: { first, _ in first }
            )
            searchIndex = CatalogSearchIndex.build(from: document.entries)
            loadError = nil
        } catch {
            loadError = L("Failed to load catalog.")
        }
        isLoaded = true
    }

    func converter(for code: String) -> CatalyticConverter? {
        byCode[CatalogSearchIndex.normalizeCodeForLookup(code)]
    }

    func search(query: String, limit: Int = CatalogSearchLimits.submitted) -> [CatalyticConverter] {
        searchIndex.search(query: query, limit: limit)
    }

    func searchAsync(query: String, limit: Int = CatalogSearchLimits.suggestions) async -> [CatalyticConverter] {
        let index = searchIndex
        return await Task.detached(priority: .userInitiated) {
            index.search(query: query, limit: limit)
        }.value
    }
}
