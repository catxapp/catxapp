import Foundation

struct CompanyProfile: Codable, Equatable, Sendable {
    var name: String = ""
    var address: String = ""
    var city: String = ""
    var state: String = ""
    var zip: String = ""
    var phone: String = ""
    var email: String = ""
    var taxID: String = ""
    var invoiceNotes: String = ""
    var paymentInfo: String = ""
    var signerName: String = ""

    var isConfigured: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var addressLines: [String] {
        Self.block(
            name: name,
            address: address,
            city: city,
            state: state,
            zip: zip,
            phone: phone,
            email: email,
            extra: taxID.isEmpty ? nil : L("Tax ID: \(taxID)")
        )
    }

    var ownershipNotes: String {
        var text = invoiceNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            text = L("The seller confirms they own the catalytic converters listed here and have the right to sell them.")
        }
        if let range = text.range(
            of: #"\s*When payment is received in full, title transfers to [^.]*\."#,
            options: [.regularExpression, .caseInsensitive]
        ) {
            text.removeSubrange(range)
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    enum CodingKeys: String, CodingKey {
        case name, address, city, state, zip, phone, email, taxID
        case invoiceNotes, paymentInfo, signerName
    }

    init(
        name: String = "",
        address: String = "",
        city: String = "",
        state: String = "",
        zip: String = "",
        phone: String = "",
        email: String = "",
        taxID: String = "",
        invoiceNotes: String = "",
        paymentInfo: String = "",
        signerName: String = ""
    ) {
        self.name = name
        self.address = address
        self.city = city
        self.state = state
        self.zip = zip
        self.phone = phone
        self.email = email
        self.taxID = taxID
        self.invoiceNotes = invoiceNotes
        self.paymentInfo = paymentInfo
        self.signerName = signerName
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        address = try container.decodeIfPresent(String.self, forKey: .address) ?? ""
        city = try container.decodeIfPresent(String.self, forKey: .city) ?? ""
        state = try container.decodeIfPresent(String.self, forKey: .state) ?? ""
        zip = try container.decodeIfPresent(String.self, forKey: .zip) ?? ""
        phone = try container.decodeIfPresent(String.self, forKey: .phone) ?? ""
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        taxID = try container.decodeIfPresent(String.self, forKey: .taxID) ?? ""
        invoiceNotes = try container.decodeIfPresent(String.self, forKey: .invoiceNotes) ?? ""
        paymentInfo = try container.decodeIfPresent(String.self, forKey: .paymentInfo) ?? ""
        signerName = try container.decodeIfPresent(String.self, forKey: .signerName) ?? ""
    }

    static func block(
        name: String,
        address: String,
        city: String,
        state: String,
        zip: String,
        phone: String,
        email: String,
        extra: String? = nil
    ) -> [String] {
        var lines: [String] = []
        func add(_ value: String) {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { lines.append(trimmed) }
        }
        add(name)
        add(address)
        let cityLine = [city, state].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: ", ")
        let cityZip = [cityLine, zip.trimmingCharacters(in: .whitespacesAndNewlines)].filter { !$0.isEmpty }.joined(separator: " ")
        add(cityZip)
        add(phone)
        add(email)
        if let extra { add(extra) }
        return lines
    }
}

struct Client: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var name: String
    var address: String
    var city: String
    var state: String
    var zip: String
    var phone: String
    var email: String

    var subtitle: String {
        let parts = [city, state].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        return parts.joined(separator: ", ")
    }

    var addressLines: [String] {
        CompanyProfile.block(
            name: name,
            address: address,
            city: city,
            state: state,
            zip: zip,
            phone: phone,
            email: email
        )
    }

    init(
        id: UUID = UUID(),
        name: String = "",
        address: String = "",
        city: String = "",
        state: String = "",
        zip: String = "",
        phone: String = "",
        email: String = ""
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.city = city
        self.state = state
        self.zip = zip
        self.phone = phone
        self.email = email
    }
}
