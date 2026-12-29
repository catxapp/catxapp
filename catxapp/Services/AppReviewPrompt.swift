import Foundation
import StoreKit
import UIKit

/// Asks for an App Store rating after a finished win, not after a paywall or a new purchase.
/// Apple still rate-limits how often the system dialog can appear.
@MainActor
enum AppReviewPrompt {
    private static let lookupCountKey = "appReview.successfulLookups"
    private static let firstSeenKey = "appReview.firstSeenAt"
    private static let savedCartCountKey = "appReview.savedCarts"
    private static let savedInvoiceCountKey = "appReview.savedInvoices"
    private static let lastRequestKey = "appReview.lastRequestAt"
    private static let lastVersionKey = "appReview.lastPromptedVersion"
    private static let threshold = 25
    private static let repeatWinThreshold = 2
    private static let minimumDaysBeforeLookupPrompt = 1
    private static let minimumDaysBetweenRequests = 120
    private static var isWaiting = false

    /// Call when someone successfully checks a converter code.
    /// `allowPrompt` stays false for the rest of a launch that showed the paywall or a billing problem,
    /// and when a free user has no lookups left.
    static func recordSuccessfulLookup(allowPrompt: Bool) {
        let defaults = UserDefaults.standard
        if defaults.double(forKey: firstSeenKey) == 0 {
            defaults.set(Date().timeIntervalSince1970, forKey: firstSeenKey)
        }
        let count = defaults.integer(forKey: lookupCountKey) + 1
        defaults.set(count, forKey: lookupCountKey)
        guard allowPrompt, count >= threshold else { return }
        let elapsed = Date().timeIntervalSince1970 - defaults.double(forKey: firstSeenKey)
        guard elapsed >= Double(minimumDaysBeforeLookupPrompt) * 24 * 60 * 60 else { return }
        requestAfterSuccess()
    }

    /// Counts a saved cart. The first one never asks. The second and later can.
    static func recordSavedCart(allowPrompt: Bool) {
        recordRepeatWin(key: savedCartCountKey, allowPrompt: allowPrompt)
    }

    /// Counts a saved invoice. The first one never asks. The second and later can.
    static func recordSavedInvoice(allowPrompt: Bool) {
        recordRepeatWin(key: savedInvoiceCountKey, allowPrompt: allowPrompt)
    }

    private static func recordRepeatWin(key: String, allowPrompt: Bool) {
        let defaults = UserDefaults.standard
        let count = defaults.integer(forKey: key) + 1
        defaults.set(count, forKey: key)
        guard allowPrompt, count >= repeatWinThreshold else { return }
        requestAfterSuccess()
    }

    /// Waits until the person is still in the app, then asks once for this version.
    private static func requestAfterSuccess() {
        let defaults = UserDefaults.standard
        guard !isWaiting, canRequestReview(defaults: defaults) else { return }
        isWaiting = true

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            isWaiting = false
            guard canRequestReview(defaults: defaults), let scene = foregroundScene else { return }
            defaults.set(Date().timeIntervalSince1970, forKey: lastRequestKey)
            defaults.set(currentVersion, forKey: lastVersionKey)
            AppStore.requestReview(in: scene)
        }
    }

    private static func canRequestReview(defaults: UserDefaults) -> Bool {
        let version = currentVersion
        if !version.isEmpty, defaults.string(forKey: lastVersionKey) == version {
            return false
        }
        let last = defaults.double(forKey: lastRequestKey)
        guard last > 0 else { return true }
        let elapsed = Date().timeIntervalSince1970 - last
        return elapsed >= Double(minimumDaysBetweenRequests) * 24 * 60 * 60
    }

    private static var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    private static var foregroundScene: UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
    }
}
