import SwiftUI

struct HighlightedSearchText: View {
    let text: String
    let query: String
    var font: Font = .subheadline

    var body: some View {
        highlightedText
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var highlightedText: Text {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            return Text(text).font(font).foregroundStyle(.primary)
        }

        guard let matchRange = text.range(
            of: trimmedQuery,
            options: [.caseInsensitive, .diacriticInsensitive]
        ) else {
            return nonMatchText(text)
        }

        var composed = Text("")
        if matchRange.lowerBound > text.startIndex {
            composed = composed + nonMatchText(String(text[..<matchRange.lowerBound]))
        }
        composed = composed + matchText(String(text[matchRange]))
        if matchRange.upperBound < text.endIndex {
            composed = composed + nonMatchText(String(text[matchRange.upperBound...]))
        }
        return composed
    }

    private func nonMatchText(_ string: String) -> Text {
        Text(string)
            .font(font.weight(.regular))
            .foregroundStyle(.tertiary)
    }

    private func matchText(_ string: String) -> Text {
        Text(string)
            .font(font.weight(.bold))
            .foregroundStyle(Color.accentColor)
    }
}
