import Foundation
import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable, Sendable {
    case dark
    case light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dark: L("Dark")
        case .light: L("Light")
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .dark: .dark
        case .light: .light
        }
    }
}

@MainActor
@Observable
final class SettingsStore {
    var marginPercent: Double {
        didSet { UserDefaults.standard.set(marginPercent, forKey: Keys.marginPercent) }
    }

    var appearance: AppAppearance {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarding) }
    }

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Keys.language)
            AppLanguage.selection = language
        }
    }

    private enum Keys {
        static let marginPercent = "settings.marginPercent"
        static let appearance = "settings.appearance"
        static let onboarding = "settings.hasCompletedOnboarding"
        static let language = "settings.language"
    }

    init() {
        marginPercent = UserDefaults.standard.object(forKey: Keys.marginPercent) as? Double ?? 0
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Keys.onboarding)
        if let raw = UserDefaults.standard.string(forKey: Keys.appearance),
           let saved = AppAppearance(rawValue: raw) {
            appearance = saved
        } else {
            appearance = .dark
        }
        if let raw = UserDefaults.standard.string(forKey: Keys.language),
           let saved = AppLanguage(rawValue: raw) {
            language = saved
        } else {
            language = .system
        }
        AppLanguage.selection = language
    }
}
