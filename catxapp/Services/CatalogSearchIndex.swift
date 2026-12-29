import Foundation

nonisolated enum CatalogSearchLimits {
    static let suggestions = 25
    static let submitted = 100
}

nonisolated struct CatalogSearchIndex: Sendable {
    struct Entry: Sendable {
        let converter: CatalyticConverter
        let normalizedCode: String
        let categoryUpper: String
        let normalizedCategory: String
    }

    let entries: [Entry]

    static let empty = CatalogSearchIndex(entries: [])

    static func build(from converters: [CatalyticConverter]) -> CatalogSearchIndex {
        CatalogSearchIndex(entries: converters.map { converter in
            Entry(
                converter: converter,
                normalizedCode: normalizeCode(converter.code),
                categoryUpper: converter.category.uppercased(),
                normalizedCategory: normalizeCode(converter.category)
            )
        })
    }

    func search(query: String, limit: Int) -> [CatalyticConverter] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, limit > 0 else { return [] }

        let normalized = Self.normalizeCode(trimmed)
        let tokens = Self.codeTokens(trimmed)
        let brandQuery = trimmed.uppercased()

        var matches: [Entry] = []
        matches.reserveCapacity(min(limit * 4, entries.count))

        for entry in entries {
            if matchesCode(entry, query: normalized, tokens: tokens)
                || matchesBrand(entry, query: brandQuery, normalized: normalized) {
                matches.append(entry)
            }
        }

        return matches
            .sorted { lhs, rhs in
                sortRank(for: lhs, query: normalized, tokens: tokens, brandQuery: brandQuery)
                    < sortRank(for: rhs, query: normalized, tokens: tokens, brandQuery: brandQuery)
            }
            .prefix(limit)
            .map(\.converter)
    }

    static func normalizeCodeForLookup(_ value: String) -> String {
        normalizeCode(value)
    }

    private func matchesCode(_ entry: Entry, query: String, tokens: [String]) -> Bool {
        if entry.normalizedCode.contains(query) { return true }
        // "TAN YC3C" is the same stamp as "YC3C TAN".
        guard tokens.count >= 2 else { return false }
        return tokens.allSatisfy { entry.normalizedCode.contains($0) }
    }

    private func matchesBrand(_ entry: Entry, query: String, normalized: String) -> Bool {
        entry.categoryUpper.contains(query) || entry.normalizedCategory.contains(normalized)
    }

    private func sortRank(for entry: Entry, query: String, tokens: [String], brandQuery: String) -> (Int, Int, Int, Int, Int, String) {
        if matchesCode(entry, query: query, tokens: tokens) {
            let exact = entry.normalizedCode == query || sameWords(entry, tokens: tokens) ? 0 : 1
            let prefix = entry.normalizedCode.hasPrefix(query) ? 0 : 1
            let zeroPrice = entry.converter.anchorPrice <= 0 ? 1 : 0
            let shortCode = entry.normalizedCode.count < 3 ? 1 : 0
            return (0, exact, prefix, zeroPrice, shortCode, entry.normalizedCode)
        }

        let brandExact = entry.categoryUpper == brandQuery ? 0 : 1
        let brandPrefix = entry.categoryUpper.hasPrefix(brandQuery) ? 0 : 1
        let zeroPrice = entry.converter.anchorPrice <= 0 ? 1 : 0
        return (1, brandExact, brandPrefix, zeroPrice, 0, entry.normalizedCode)
    }

    /// Same words, either order: "TAN YC3C" and "YC3C TAN".
    private func sameWords(_ entry: Entry, tokens: [String]) -> Bool {
        guard tokens.count >= 2 else { return false }
        let codeWords = Self.codeTokens(entry.converter.code)
        guard codeWords.count == tokens.count else { return false }
        return codeWords.sorted() == tokens.sorted()
    }

    private static func codeTokens(_ value: String) -> [String] {
        value
            .uppercased()
            .split { $0.isWhitespace || $0 == "," }
            .map(String.init)
            .filter { !$0.isEmpty }
    }

    private static func normalizeCode(_ value: String) -> String {
        value
            .uppercased()
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
    }
}
