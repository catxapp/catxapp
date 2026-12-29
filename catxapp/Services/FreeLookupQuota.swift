import Foundation
import OSLog
import StoreKit

/// Weekly free code-lookup quota (no account).
/// Stored in Keychain so deleting/reinstalling the app on the same device does not reset it.
/// People who already had the app keep 10 lookups. A first download of build 15 or later gets 6.
@MainActor
@Observable
final class FreeLookupQuota {
    static let legacyWeeklyLimit = 10
    static let newWeeklyLimit = 6
    /// First 1.0.12 build. On iPhone, AppTransaction.originalAppVersion is this build number.
    static let firstLimitedBuild = 15

    private let logger = Logger(subsystem: "com.quantumficial.catxapp", category: "FreeLookupQuota")

    private enum Keys {
        static let usedCount = "freeLookup.usedCount"
        static let weekStart = "freeLookup.weekStart"
        static let firstInstall = "freeLookup.firstInstall"
        static let burnedAllInWeekOne = "freeLookup.burnedAllInWeekOne"
        static let weeklyLimit = "freeLookup.weeklyLimit"
        static let awaitingOriginalBuild = "freeLookup.awaitingOriginalBuild"
    }

    private(set) var usedThisWeek: Int = 0
    private(set) var burnedAllFiveInFirstWeek: Bool = false
    /// Starts at 10 until Apple's original-download record is read, so a returning user is not cut off offline.
    private(set) var weeklyLimit: Int = FreeLookupQuota.legacyWeeklyLimit
    private var limitIsFinal = false
    private var hadLocalHistory = false

    var remaining: Int {
        max(0, weeklyLimit - usedThisWeek)
    }

    var hasRemaining: Bool {
        remaining > 0
    }

    init() {
        migrateFromUserDefaultsIfNeeded()
        hadLocalHistory = Self.hasStoredHistory()
        restoreLimit()
        restore()
    }

    func refreshIfNeeded() {
        let weekStart = currentWeekStart()
        if storedWeekStart() != weekStart {
            usedThisWeek = 0
            KeychainStore.set(weekStart.timeIntervalSince1970, forKey: Keys.weekStart)
            persistUsedCount()
        }
    }

    /// Reads the original App Store download. Safe to call again if the first try was offline.
    func resolveLimit() async {
        if limitIsFinal { return }

        do {
            let result = try await AppTransaction.shared
            guard case .verified(let transaction) = result else {
                applyFallbackLimit()
                return
            }
            applyVerifiedLimit(transaction)
        } catch {
            logger.info("free_quota_app_transaction_unavailable")
            applyFallbackLimit()
        }
    }

    /// Returns `true` if the lookup is allowed. Subscribed callers should skip this and not consume.
    @discardableResult
    func consume() -> Bool {
        refreshIfNeeded()
        ensureFirstInstallRecorded()

        guard hasRemaining else {
            logger.info("free_quota_exhausted remaining=0")
            return false
        }

        usedThisWeek += 1
        persistUsedCount()
        logger.info("free_lookup_used count=\(self.usedThisWeek, privacy: .public) remaining=\(self.remaining, privacy: .public)")

        if usedThisWeek >= weeklyLimit {
            logger.info("free_quota_exhausted remaining=0")
            recordWeekOneBurnIfNeeded()
        }

        return true
    }

    #if DEBUG
    func debugResetWeek() {
        usedThisWeek = 0
        persistUsedCount()
        KeychainStore.set(currentWeekStart().timeIntervalSince1970, forKey: Keys.weekStart)
    }

    func debugExhaust() {
        refreshIfNeeded()
        usedThisWeek = weeklyLimit
        persistUsedCount()
        recordWeekOneBurnIfNeeded()
    }
    #endif

    private func restoreLimit() {
        if let stored = KeychainStore.int(forKey: Keys.weeklyLimit),
           stored == Self.legacyWeeklyLimit || stored == Self.newWeeklyLimit {
            weeklyLimit = stored
            limitIsFinal = true
            return
        }

        // History written by this build is not proof of an older install.
        if KeychainStore.bool(forKey: Keys.awaitingOriginalBuild) == true {
            return
        }

        if hadLocalHistory {
            setLimit(Self.legacyWeeklyLimit, final: true)
        }
    }

    private func applyVerifiedLimit(_ transaction: AppTransaction) {
        // Sandbox and App Review always report original version 1.0, which is not a real build number.
        if transaction.environment != .production {
            let keepLegacy = hadLocalHistory && KeychainStore.bool(forKey: Keys.awaitingOriginalBuild) != true
            setLimit(keepLegacy ? Self.legacyWeeklyLimit : Self.newWeeklyLimit, final: true)
            return
        }

        guard let originalBuild = Double(transaction.originalAppVersion) else {
            applyFallbackLimit()
            return
        }

        if originalBuild < Double(Self.firstLimitedBuild) {
            setLimit(Self.legacyWeeklyLimit, final: true)
        } else {
            setLimit(Self.newWeeklyLimit, final: true)
        }
    }

    private func applyFallbackLimit() {
        if limitIsFinal { return }
        let awaiting = KeychainStore.bool(forKey: Keys.awaitingOriginalBuild) == true
        if hadLocalHistory && !awaiting {
            setLimit(Self.legacyWeeklyLimit, final: true)
            return
        }
        #if targetEnvironment(simulator)
        // Simulator builds cannot read AppTransaction, so a fresh install uses the new limit.
        setLimit(Self.newWeeklyLimit, final: true)
        return
        #else
        // Leave the temporary 10 in place and try Apple's record again on the next launch or foreground.
        weeklyLimit = Self.legacyWeeklyLimit
        KeychainStore.set(true, forKey: Keys.awaitingOriginalBuild)
        #endif
    }

    private func setLimit(_ limit: Int, final: Bool) {
        weeklyLimit = limit
        limitIsFinal = final
        if final {
            KeychainStore.set(limit, forKey: Keys.weeklyLimit)
            KeychainStore.set(false, forKey: Keys.awaitingOriginalBuild)
        }
        logger.info("free_quota_limit limit=\(limit, privacy: .public) final=\(final, privacy: .public)")
    }

    private func restore() {
        ensureFirstInstallRecorded()
        burnedAllFiveInFirstWeek = KeychainStore.bool(forKey: Keys.burnedAllInWeekOne) ?? false
        let weekStart = currentWeekStart()
        if storedWeekStart() != weekStart {
            usedThisWeek = 0
            KeychainStore.set(weekStart.timeIntervalSince1970, forKey: Keys.weekStart)
            persistUsedCount()
        } else {
            usedThisWeek = KeychainStore.int(forKey: Keys.usedCount) ?? 0
        }
    }

    private func persistUsedCount() {
        KeychainStore.set(usedThisWeek, forKey: Keys.usedCount)
    }

    private func ensureFirstInstallRecorded() {
        if KeychainStore.double(forKey: Keys.firstInstall) != nil { return }
        KeychainStore.set(Date().timeIntervalSince1970, forKey: Keys.firstInstall)
    }

    private func firstInstallDate() -> Date? {
        guard let value = KeychainStore.double(forKey: Keys.firstInstall), value > 0 else { return nil }
        return Date(timeIntervalSince1970: value)
    }

    private func recordWeekOneBurnIfNeeded() {
        guard !burnedAllFiveInFirstWeek,
              let install = firstInstallDate(),
              usedThisWeek >= weeklyLimit else { return }

        let weekEnd = Calendar.current.date(byAdding: .day, value: 7, to: install) ?? install
        guard Date() < weekEnd else { return }

        burnedAllFiveInFirstWeek = true
        KeychainStore.set(true, forKey: Keys.burnedAllInWeekOne)
        logger.info("free_quota_burned_all_week_one")
    }

    private func currentWeekStart() -> Date {
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
        return calendar.date(from: components) ?? calendar.startOfDay(for: now)
    }

    private func storedWeekStart() -> Date? {
        guard let value = KeychainStore.double(forKey: Keys.weekStart), value > 0 else { return nil }
        return Date(timeIntervalSince1970: value)
    }

    private static func hasStoredHistory() -> Bool {
        KeychainStore.double(forKey: Keys.firstInstall) != nil
            || KeychainStore.int(forKey: Keys.usedCount) != nil
            || KeychainStore.double(forKey: Keys.weekStart) != nil
    }

    /// One-time copy from UserDefaults so existing installs keep their used count.
    private func migrateFromUserDefaultsIfNeeded() {
        let defaults = UserDefaults.standard
        guard KeychainStore.double(forKey: Keys.firstInstall) == nil,
              defaults.object(forKey: Keys.firstInstall) != nil
                || defaults.object(forKey: Keys.usedCount) != nil
                || defaults.object(forKey: Keys.weekStart) != nil else { return }

        if defaults.object(forKey: Keys.usedCount) != nil {
            KeychainStore.set(defaults.integer(forKey: Keys.usedCount), forKey: Keys.usedCount)
        }
        let week = defaults.double(forKey: Keys.weekStart)
        if week > 0 {
            KeychainStore.set(week, forKey: Keys.weekStart)
        }
        let install = defaults.double(forKey: Keys.firstInstall)
        if install > 0 {
            KeychainStore.set(install, forKey: Keys.firstInstall)
        }
        if defaults.object(forKey: Keys.burnedAllInWeekOne) != nil {
            KeychainStore.set(defaults.bool(forKey: Keys.burnedAllInWeekOne), forKey: Keys.burnedAllInWeekOne)
        }

        logger.info("free_quota_migrated_userdefaults_to_keychain")
    }
}
