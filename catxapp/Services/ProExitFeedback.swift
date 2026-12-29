import Foundation

enum ProExitFeedback {
    static let choices = [
        "Just looking for now",
        "I only need code lookup",
        "Too expensive",
        "Not sure what Pro adds",
        "I don't need a cart or invoices"
    ]

    static func label(for choice: String) -> String {
        switch choice {
        case "Just looking for now":
            L("Just looking for now")
        case "I only need code lookup":
            L("I only need code lookup")
        case "Too expensive":
            L("Too expensive")
        case "Not sure what Pro adds":
            L("Not sure what Pro adds")
        case "I don't need a cart or invoices":
            L("I don't need a cart or invoices")
        default:
            choice
        }
    }

    private static let askedKey = "proExitFeedback.asked"
    private static let formURL = URL(string: "https://docs.google.com/forms/d/e/1FAIpQLSe1rWd_Jx-zvOaQ777FHmm2A5rxwN5d4KqA9imArPIdZTNZiA/formResponse")!
    private static let field = "entry.1672366312"

    static var hasAsked: Bool {
        UserDefaults.standard.bool(forKey: askedKey)
    }

    static func markAsked() {
        UserDefaults.standard.set(true, forKey: askedKey)
    }

    static func submit(_ answer: String) async {
        guard choices.contains(answer) else { return }
        var request = URLRequest(url: formURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        let allowed = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+="))
        let value = answer.addingPercentEncoding(withAllowedCharacters: allowed) ?? answer
        request.httpBody = "\(field)=\(value)".data(using: .utf8)
        _ = try? await URLSession.shared.data(for: request)
    }
}
