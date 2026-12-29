import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var app
    @FocusState private var isSearchFocused: Bool
    @State private var searchText = ""
    @State private var suggestionResults: [CatalyticConverter] = []
    @State private var submittedResults: [CatalyticConverter] = []
    @State private var isSearchSubmitted = false
    @State private var selectedResultCode: String?
    @State private var searchDebounceTask: Task<Void, Never>?

    private let suggestionsMaxHeight: CGFloat = 280
    private let searchBarHeight: CGFloat = 48

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                CatXappWordmark()
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let issue = app.subscription.visibleBillingIssue {
                    BillingIssueBanner(
                        issue: issue,
                        onDismiss: issue.phase == .gracePeriod
                            ? { app.subscription.dismissGraceBanner() }
                            : nil
                    )
                }

                if let trialMessage = app.subscription.trialEndingMessage {
                    TrialEndingBanner(message: trialMessage)
                }

                if app.showsEarlyProTrialBanner {
                    EarlyProTrialBanner(
                        onStartTrial: {
                            dismissSearchKeyboard()
                            app.presentPaywall(focus: .pro)
                        },
                        onDismiss: {
                            app.dismissEarlyProTrialBanner()
                        }
                    )
                }

                searchSection

                scrollableContent
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Pricing") {
                        dismissSearchKeyboard()
                        app.openPricingSettingsScreen()
                    }
                    .font(.subheadline.weight(.medium))
                }
            }
            .background(Color(.systemGroupedBackground))
            .scrollDismissesKeyboard(.immediately)
            .onAppear {
                app.freeLookups.refreshIfNeeded()
                consumePendingSearch()
            }
            .onChange(of: app.pendingSearchCode) { _, _ in
                consumePendingSearch()
            }
        }
    }

    private var scrollableContent: some View {
        Group {
            if isSearchSubmitted, !showSuggestions {
                submittedResultsSection
            }

            selectedDetailSection

            if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                placeholderSection
            }

            if !app.recent.codes.isEmpty, !isSearchFocused, !isSearchSubmitted {
                recentSection
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var searchSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            searchBar

            if app.subscription.hasLiveMarketAccess {
                PGMMarketStripView(
                    quote: app.pgm.quote,
                    isRefreshing: app.pgm.isRefreshing,
                    onRefresh: {
                        dismissSearchKeyboard()
                        Task { await app.refreshLiveMarket(force: true) }
                    },
                    onSelect: { metal in
                        dismissSearchKeyboard()
                        app.openMetal(metal)
                    }
                )
            } else {
                lockedMarketStrip
            }

            if app.subscription.hasLiveMarketAccess, let median = app.catalogMedianPayPrice {
                catalogAverageRow(median: median)
            } else if !app.subscription.hasLiveMarketAccess {
                lockedCatalogAverageRow
            }

            HStack {
                if let days = app.subscription.trialDaysRemaining, app.subscription.accessStatus == .trialActive {
                    Text("\(days) days left in free trial")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if !app.subscription.isSubscribed {
                    freeLookupsCaption
                }
                Spacer()
            }

            if let loadError = app.catalog.loadError {
                Text(loadError)
                    .font(.caption)
                    .foregroundStyle(.red)
            } else if app.catalog.isLoaded && app.catalog.converters.isEmpty {
                Text("Catalog is empty — delete the app and rebuild in Xcode.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .overlay(alignment: .topLeading) {
            if showSuggestions {
                SuggestionsDropdownView(
                    results: suggestionResults,
                    query: searchText,
                    maxHeight: suggestionsMaxHeight,
                    onSelect: selectSuggestion
                )
                .padding(.top, searchBarHeight + 4)
            }
        }
        .zIndex(1)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            TextField("Enter code or brand", text: $searchText)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.title3.monospaced())
                .focused($isSearchFocused)
                .submitLabel(.search)
                .onSubmit {
                    submitSearch()
                }
                .onChange(of: searchText) { _, newValue in
                    if isSearchFocused {
                        isSearchSubmitted = false
                        // Selecting a suggestion/recent sets searchText programmatically. Don't
                        // wipe the selection in that case or free lookups get burned with no price.
                        if let selected = selectedResultCode,
                           selected.caseInsensitiveCompare(newValue) != .orderedSame {
                            selectedResultCode = nil
                        }
                    }
                    scheduleSuggestionSearch(for: newValue)
                }

            if !searchText.isEmpty {
                Button {
                    clearSearch()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            if isSearchFocused {
                Button("Done") {
                    dismissSearchKeyboard()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.accentColor)
            } else {
                Image(systemName: "magnifyingglass")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(height: searchBarHeight)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    isSearchFocused ? Color.accentColor : AppTheme.border,
                    lineWidth: isSearchFocused ? 1.5 : AppTheme.borderWidth
                )
        }
    }

    @ViewBuilder
    private var submittedResultsSection: some View {
        if submittedResults.isEmpty {
            ContentUnavailableView.search(text: searchText)
                .frame(maxHeight: .infinity)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text(submittedResultsHeader)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(submittedResults.enumerated()), id: \.element.id) { index, converter in
                            Button {
                                selectResult(converter)
                            } label: {
                                SearchResultRow(
                                    converter: converter,
                                    query: searchText,
                                    priceLabel: searchResultPriceLabel(for: converter),
                                    isSelected: selectedResultCode == converter.code
                                )
                            }
                            .buttonStyle(.plain)

                            if index < submittedResults.count - 1 {
                                Divider()
                                    .padding(.leading, 16)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .scrollDismissesKeyboard(.interactively)
                .frame(maxHeight: submittedResultsListHeight)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
                }
            }
        }
    }

    @ViewBuilder
    private var selectedDetailSection: some View {
        if let converter = selectedConverter, !showSuggestions, shouldShowDetail {
            ConverterRow(converter: converter)
                .padding(14)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
                }
        }
    }

    @ViewBuilder
    private var placeholderSection: some View {
        if !app.catalog.isLoaded {
            ProgressView("Loading catalog…")
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        } else if !isSearchFocused, !isSearchSubmitted, searchText.isEmpty {
            ContentUnavailableView(
                "Search converters",
                systemImage: "text.magnifyingglass",
                description: Text("Type a full or partial code.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent")
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(app.recent.codes, id: \.self) { code in
                        Button(code) {
                            openRecentCode(code)
                        }
                        .font(.caption.monospaced())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(Capsule())
                        .overlay {
                            Capsule()
                                .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
                        }
                    }
                }
            }
        }
    }

    private var showSuggestions: Bool {
        isSearchFocused
            && !searchText.trimmingCharacters(in: .whitespaces).isEmpty
            && !suggestionResults.isEmpty
    }

    private var submittedResultsListHeight: CGFloat {
        // Match SearchResultRow: two text lines + horizontal/vertical padding + list inset.
        let rowHeight: CGFloat = 72
        let listInset: CGFloat = 8
        let contentHeight = CGFloat(submittedResults.count) * rowHeight + listInset
        return min(max(contentHeight, rowHeight + listInset), 360)
    }

    private var shouldShowDetail: Bool {
        !isSearchSubmitted || selectedResultCode != nil
    }

    @ViewBuilder
    private var freeLookupsCaption: some View {
        let remaining = app.freeLookups.remaining
        let label = remaining > 0
            ? L("\(remaining) free lookups left this week")
            : L("Free lookups used — subscribe to continue")
        let color: Color = remaining > 0
            ? (app.freeLookupsCaptionOpensTrial ? Color.accentColor : Color.secondary)
            : Color.orange

        if app.freeLookupsCaptionOpensTrial {
            Button {
                dismissSearchKeyboard()
                app.presentPaywall(focus: .pro)
            } label: {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(color)
            }
            .buttonStyle(.plain)
            .accessibilityHint(L("Opens the Pro trial"))
        } else {
            Text(label)
                .font(.caption)
                .foregroundStyle(color)
        }
    }

    private var lockedMarketStrip: some View {
        Button {
            dismissSearchKeyboard()
            app.presentPaywall(focus: .essential)
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(Color.secondary.opacity(0.45))
                            .frame(width: 6, height: 6)
                        Text("Market")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Text("Live PGM")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .frame(minWidth: 54, alignment: .leading)

                Text("Pt · Pd · Rh")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Label("Unlock", systemImage: "lock.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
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
        .buttonStyle(.plain)
        .accessibilityLabel("Live PGM market strip locked. Subscribe to Essential to unlock.")
    }

    private func catalogAverageRow(median: Double) -> some View {
        Button {
            dismissSearchKeyboard()
            app.openMarketItem(.nationalAverage)
        } label: {
            HStack(spacing: 6) {
                Text("National Price Average")
                    .foregroundStyle(.secondary)
                Spacer(minLength: 8)
                Text(PriceCalculator.formatted(median))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.primary)
                Text("· live")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .appBorder(cornerRadius: 10)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("National price average \(PriceCalculator.formatted(median)), live market adjusted")
    }

    private var lockedCatalogAverageRow: some View {
        Button {
            dismissSearchKeyboard()
            app.presentPaywall(focus: .essential)
        } label: {
            HStack(spacing: 6) {
                Text("National Price Average")
                    .foregroundStyle(.secondary)
                Spacer(minLength: 8)
                Label("Unlock", systemImage: "lock.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .appBorder(cornerRadius: 10)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("National price average locked. Subscribe to Essential to unlock.")
    }

    private func searchResultPriceLabel(for converter: CatalyticConverter) -> String {
        if app.subscription.hasLookupAccess || selectedResultCode == converter.code {
            return app.priceLabel(for: converter)
        }
        return "Tap to view"
    }

    private var submittedResultsHeader: String {
        let count = submittedResults.count
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let noun = count == 1 ? "code" : "codes"
        return "\(count) \(noun) matching \"\(query)\""
    }

    private var selectedConverter: CatalyticConverter? {
        if let code = selectedResultCode {
            return app.catalog.converter(for: code)
        }
        // Exact-match live preview is unlimited-subscriber only (free tier must tap a result).
        if app.subscription.hasLookupAccess, !isSearchSubmitted {
            return app.catalog.converter(for: searchText)
        }
        return nil
    }

    private func scheduleSuggestionSearch(for query: String) {
        searchDebounceTask?.cancel()

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            suggestionResults = []
            return
        }

        searchDebounceTask = Task {
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }

            let results = await app.catalog.searchAsync(
                query: query,
                limit: CatalogSearchLimits.suggestions
            )
            guard !Task.isCancelled else { return }
            suggestionResults = results
        }
    }

    private func dismissSearchKeyboard() {
        isSearchFocused = false
    }

    private func clearSearch() {
        searchDebounceTask?.cancel()
        searchText = ""
        app.searchQuery = ""
        suggestionResults = []
        submittedResults = []
        isSearchSubmitted = false
        selectedResultCode = nil
        dismissSearchKeyboard()
    }

    private func submitSearch() {
        guard app.performSearch() else { return }

        searchDebounceTask?.cancel()
        let query = searchText
        app.searchQuery = query
        isSearchFocused = false
        isSearchSubmitted = true
        selectedResultCode = nil
        suggestionResults = []

        Task {
            submittedResults = await app.catalog.searchAsync(
                query: query,
                limit: CatalogSearchLimits.submitted
            )
        }
    }

    private func selectSuggestion(_ converter: CatalyticConverter) {
        guard app.recordSuccessfulLookup() else { return }
        searchDebounceTask?.cancel()
        selectedResultCode = converter.code
        suggestionResults = []
        isSearchSubmitted = false
        isSearchFocused = false
        searchText = converter.code
        app.searchQuery = converter.code
        app.recent.add(converter.code)
    }

    private func selectResult(_ converter: CatalyticConverter) {
        guard app.recordSuccessfulLookup() else { return }
        dismissSearchKeyboard()
        selectedResultCode = converter.code
        app.recent.add(converter.code)
    }

    private func consumePendingSearch() {
        guard let code = app.pendingSearchCode else { return }
        app.pendingSearchCode = nil
        openRecentCode(code)
    }

    private func openRecentCode(_ code: String) {
        guard app.performSearch() else { return }
        guard app.recordSuccessfulLookup() else { return }
        searchDebounceTask?.cancel()
        selectedResultCode = code
        suggestionResults = []
        isSearchSubmitted = false
        isSearchFocused = false
        searchText = code
        app.searchQuery = code
        app.recent.add(code)
    }
}

private struct SuggestionsDropdownView: View {
    let results: [CatalyticConverter]
    let query: String
    let maxHeight: CGFloat
    let onSelect: (CatalyticConverter) -> Void

    private let rowHeight: CGFloat = 44

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(spacing: 0) {
                ForEach(Array(results.enumerated()), id: \.element.id) { index, converter in
                    Button {
                        onSelect(converter)
                    } label: {
                        SuggestionRow(converter: converter, query: query)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index < results.count - 1 {
                        Divider()
                            .padding(.leading, 14)
                    }
                }
            }
        }
        .frame(height: dropdownHeight)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
        }
        .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
        .allowsHitTesting(true)
    }

    private var dropdownHeight: CGFloat {
        min(CGFloat(results.count) * rowHeight, maxHeight)
    }
}

private struct SuggestionRow: View {
    let converter: CatalyticConverter
    let query: String

    var body: some View {
        HStack(spacing: 6) {
            HighlightedSearchText(
                text: converter.code,
                query: query,
                font: .callout.monospaced()
            )
            Text("|")
                .foregroundStyle(.tertiary)
            HighlightedSearchText(
                text: converter.category,
                query: query,
                font: .subheadline
            )
            .lineLimit(1)
        }
    }
}

private struct SearchResultRow: View {
    let converter: CatalyticConverter
    let query: String
    let priceLabel: String
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HighlightedSearchText(
                    text: converter.code,
                    query: query,
                    font: .body.monospaced()
                )
                Text(converter.category)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(priceLabel)
                .font(.body.bold())
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(isSelected ? Color.accentColor.opacity(0.12) : Color.clear)
        .contentShape(Rectangle())
    }
}

struct ConverterRow: View {
    @Environment(AppModel.self) private var app
    let converter: CatalyticConverter

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(converter.code)
                    .font(.headline.monospaced())
                Text(converter.category)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(app.priceLabel(for: converter))
                    .font(.title2.bold())
            }

            Button {
                app.presentAddToCart(converter)
            } label: {
                Image(systemName: "cart.badge.plus")
                    .font(.title3)
                    .symbolRenderingMode(.hierarchical)
            }
            .buttonStyle(.plain)
            .foregroundStyle(app.subscription.hasProAccess ? Color.accentColor : .secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            guard app.canPerformLookup else {
                app.presentPaywall(focus: .essential)
                return
            }
            app.recent.add(converter.code)
        }
    }
}

#Preview {
    HomeView()
        .environment(AppModel())
}
