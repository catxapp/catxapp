import SwiftUI

struct ContactFieldsEditor: View {
    @Binding var name: String
    @Binding var address: String
    @Binding var city: String
    @Binding var state: String
    @Binding var zip: String
    @Binding var phone: String
    @Binding var email: String
    var taxID: Binding<String>?
    var namePlaceholder: String

    var body: some View {
        TextField(namePlaceholder, text: $name)
            .textInputAutocapitalization(.words)
        TextField("Address", text: $address)
            .textInputAutocapitalization(.words)
        TextField("City", text: $city)
            .textInputAutocapitalization(.words)
        HStack {
            TextField("State", text: $state)
                .textInputAutocapitalization(.characters)
            TextField("ZIP", text: $zip)
                .keyboardType(.numbersAndPunctuation)
        }
        TextField("Phone", text: $phone)
            .keyboardType(.phonePad)
        TextField("Email", text: $email)
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        if let taxID {
            TextField("Tax ID / EIN (optional)", text: taxID)
                .textInputAutocapitalization(.characters)
        }
    }
}

struct ClientEditSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existing: Client?
    let onSave: (Client) -> Void

    @State private var name = ""
    @State private var address = ""
    @State private var city = ""
    @State private var state = ""
    @State private var zip = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ContactFieldsEditor(
                        name: $name,
                        address: $address,
                        city: $city,
                        state: $state,
                        zip: $zip,
                        phone: $phone,
                        email: $email,
                        taxID: nil,
                        namePlaceholder: "Client name"
                    )
                }

                if let validationMessage {
                    Section {
                        Text(validationMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(existing == nil ? "New Client" : "Edit Client")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { submit() }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                guard let existing else { return }
                name = existing.name
                address = existing.address
                city = existing.city
                state = existing.state
                zip = existing.zip
                phone = existing.phone
                email = existing.email
            }
        }
    }

    private func submit() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            validationMessage = L("Enter a client name.")
            return
        }
        let client = Client(
            id: existing?.id ?? UUID(),
            name: trimmed,
            address: address,
            city: city,
            state: state,
            zip: zip,
            phone: phone,
            email: email
        )
        onSave(client)
        dismiss()
    }
}
