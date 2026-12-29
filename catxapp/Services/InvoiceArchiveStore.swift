import Foundation

struct SavedInvoice: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let number: String
    let clientName: String
    let loadName: String
    let total: Double
    let createdAt: Date
    let fileName: String
}

@MainActor
@Observable
final class InvoiceArchiveStore {
    private(set) var invoices: [SavedInvoice] = []

    private let storageKey = "invoices.archive"

    init() {
        restore()
    }

    var allInvoices: [SavedInvoice] {
        invoices.sorted { $0.createdAt > $1.createdAt }
    }

    func fileURL(for invoice: SavedInvoice) -> URL {
        Self.directory.appendingPathComponent(invoice.fileName)
    }

    func fileExists(for invoice: SavedInvoice) -> Bool {
        FileManager.default.fileExists(atPath: fileURL(for: invoice).path)
    }

    @discardableResult
    func save(
        pdfURL: URL,
        number: String,
        clientName: String,
        loadName: String,
        total: Double
    ) -> SavedInvoice? {
        guard ensureDirectory() else { return nil }

        let id = UUID()
        let invoice = SavedInvoice(
            id: id,
            number: number,
            clientName: clientName,
            loadName: loadName,
            total: total,
            createdAt: Date(),
            fileName: "\(id.uuidString).pdf"
        )
        let destination = fileURL(for: invoice)

        do {
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: pdfURL, to: destination)
        } catch {
            return nil
        }

        invoices.insert(invoice, at: 0)
        persist()
        return invoice
    }

    func delete(id: UUID) {
        if let invoice = invoices.first(where: { $0.id == id }) {
            try? FileManager.default.removeItem(at: fileURL(for: invoice))
        }
        invoices.removeAll { $0.id == id }
        persist()
    }

    private static var directory: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("Invoices", isDirectory: true)
    }

    private func ensureDirectory() -> Bool {
        do {
            try FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true)
            return true
        } catch {
            return false
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(invoices) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func restore() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([SavedInvoice].self, from: data) else { return }
        invoices = decoded
    }
}
