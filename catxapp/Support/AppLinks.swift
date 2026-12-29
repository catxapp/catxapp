import Foundation

enum AppLinks {
    static let website = URL(string: "https://catxapp.com")!
    static let privacyPolicy = URL(string: "https://catxapp.com/privacy.html")!
    static let support = URL(string: "https://catxapp.com/support.html")!
    static let telegram = URL(string: "https://t.me/catxappsupport")!

    static let appStore = URL(string: "https://apps.apple.com/us/app/catxapp/id6784522794")!
    static let writeReview = URL(string: "https://apps.apple.com/app/id6784522794?action=write-review")!

    /// Apple's recommended deep link for fixing a failed subscription payment.
    static let updatePaymentMethod = URL(string: "https://apps.apple.com/account/billing")!
}
