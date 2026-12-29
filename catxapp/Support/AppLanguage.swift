import Foundation

nonisolated enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system
    case english = "en"
    case spanish = "es"
    case polish = "pl"

    var id: String { rawValue }

    nonisolated(unsafe) static var selection: AppLanguage = .system

    var locale: Locale {
        switch self {
        case .system: .autoupdatingCurrent
        case .english: Locale(identifier: "en")
        case .spanish: Locale(identifier: "es")
        case .polish: Locale(identifier: "pl")
        }
    }
}

nonisolated func L(_ key: String.LocalizationValue) -> String {
    String(localized: key, locale: AppLanguage.selection.locale)
}
