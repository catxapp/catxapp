import Foundation

@MainActor
@Observable
final class ClientsStore {
    var company: CompanyProfile {
        didSet { persist() }
    }

    var isCompanySaved: Bool {
        didSet { persist() }
    }

    private(set) var clients: [Client] = []
    private(set) var nextInvoiceSequence: Int = 0

    private enum Keys {
        static let company = "clients.company"
        static let companySaved = "clients.companySaved"
        static let clients = "clients.list"
        static let invoiceSequence = "clients.invoiceSequence"
    }

    init() {
        let loadedCompany: CompanyProfile
        if let data = UserDefaults.standard.data(forKey: Keys.company),
           let decoded = try? JSONDecoder().decode(CompanyProfile.self, from: data) {
            loadedCompany = decoded
        } else {
            loadedCompany = CompanyProfile()
        }

        let loadedSaved: Bool
        if UserDefaults.standard.object(forKey: Keys.companySaved) != nil {
            loadedSaved = UserDefaults.standard.bool(forKey: Keys.companySaved)
        } else {
            loadedSaved = loadedCompany.isConfigured
        }

        let loadedClients: [Client]
        if let data = UserDefaults.standard.data(forKey: Keys.clients),
           let decoded = try? JSONDecoder().decode([Client].self, from: data) {
            loadedClients = decoded
        } else {
            loadedClients = []
        }

        company = loadedCompany
        isCompanySaved = loadedSaved
        clients = loadedClients
        nextInvoiceSequence = UserDefaults.standard.integer(forKey: Keys.invoiceSequence)
    }

    var sortedClients: [Client] {
        clients.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    func client(id: UUID) -> Client? {
        clients.first { $0.id == id }
    }

    func upsert(_ client: Client) {
        if let index = clients.firstIndex(where: { $0.id == client.id }) {
            clients[index] = client
        } else {
            clients.append(client)
        }
        persist()
    }

    func delete(id: UUID) {
        clients.removeAll { $0.id == id }
        persist()
    }

    func consumeNextInvoiceNumber() -> String {
        nextInvoiceSequence += 1
        persist()
        return String(format: "INV-%04d", nextInvoiceSequence)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(company) {
            UserDefaults.standard.set(data, forKey: Keys.company)
        }
        if let data = try? JSONEncoder().encode(clients) {
            UserDefaults.standard.set(data, forKey: Keys.clients)
        }
        UserDefaults.standard.set(isCompanySaved, forKey: Keys.companySaved)
        UserDefaults.standard.set(nextInvoiceSequence, forKey: Keys.invoiceSequence)
    }
}
