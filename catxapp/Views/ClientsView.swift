import SwiftUI

struct ClientsView: View {
    @Environment(AppModel.self) private var app
    @State private var editingClient: Client?
    @State private var isAddingClient = false
    @State private var clientToDelete: Client?
    @State private var isEditingCompany = false
    @State private var companyValidation: String?

    var body: some View {
        @Bindable var app = app
        @Bindable var clients = app.clients

        NavigationStack {
            Group {
                if app.subscription.hasProAccess {
                    clientsForm(clients: clients)
                } else {
                    lockedClientsForm
                }
            }
            .navigationTitle("Clients")
            .navigationDestination(isPresented: $app.openInvoices) {
                InvoicesView()
            }
            .onAppear {
                if app.subscription.hasProAccess, !isEditingCompany {
                    isEditingCompany = !app.clients.isCompanySaved
                }
            }
        }
        .sheet(isPresented: $isAddingClient) {
            ClientEditSheet(existing: nil) { client in
                app.clients.upsert(client)
            }
        }
        .sheet(item: $editingClient) { client in
            ClientEditSheet(existing: client) { updated in
                app.clients.upsert(updated)
            }
        }
        .alert("Delete client?", isPresented: Binding(
            get: { clientToDelete != nil },
            set: { if !$0 { clientToDelete = nil } }
        )) {
            Button("Cancel", role: .cancel) {
                clientToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let client = clientToDelete {
                    app.clients.delete(id: client.id)
                    clientToDelete = nil
                }
            }
        } message: {
            if let client = clientToDelete {
                Text("Delete \"\(client.name)\" permanently?")
            }
        }
    }

    private func clientsForm(clients: ClientsStore) -> some View {
        @Bindable var clients = clients

        return Form {
            Section {
                if app.clients.isCompanySaved && !isEditingCompany {
                    savedCompanyCard(company: clients.company)
                } else {
                    ContactFieldsEditor(
                        name: $clients.company.name,
                        address: $clients.company.address,
                        city: $clients.company.city,
                        state: $clients.company.state,
                        zip: $clients.company.zip,
                        phone: $clients.company.phone,
                        email: $clients.company.email,
                        taxID: $clients.company.taxID,
                        namePlaceholder: "Company name"
                    )

                    TextField("Signer name", text: $clients.company.signerName)
                        .textInputAutocapitalization(.words)
                    TextField("Payment info", text: $clients.company.paymentInfo, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Invoice notes (optional)", text: $clients.company.invoiceNotes, axis: .vertical)
                        .lineLimit(3...6)

                    if let companyValidation {
                        Text(companyValidation)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    Button("Save") {
                        guard app.requireProAccess() else { return }
                        saveCompany()
                    }
                    .fontWeight(.semibold)
                }
            } header: {
                Text("Your company")
            } footer: {
                if app.clients.isCompanySaved && !isEditingCompany {
                    Text("Used as Issued by on purchase invoices.")
                } else {
                    Text("Save to collapse this form. Leave notes blank to use the standard ownership terms.")
                }
            }

            Section {
                Button {
                    guard app.requireProAccess() else { return }
                    app.openInvoices = true
                } label: {
                    invoicesRow()
                }
            }

            Section {
                if clients.sortedClients.isEmpty {
                    Text("No clients yet. Add a customer to bill on invoices.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(clients.sortedClients) { client in
                        Button {
                            guard app.requireProAccess() else { return }
                            editingClient = client
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(client.name)
                                    .foregroundStyle(.primary)
                                if !client.subtitle.isEmpty {
                                    Text(client.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button("Delete", role: .destructive) {
                                guard app.requireProAccess() else { return }
                                clientToDelete = client
                            }
                        }
                    }
                }
            } header: {
                Text("Clients")
            }

            Section {
                Button {
                    guard app.requireProAccess() else { return }
                    isAddingClient = true
                } label: {
                    Label("Add client", systemImage: "plus")
                }
            }
        }
    }

    private var lockedClientsForm: some View {
        VStack {
            Spacer()
            VStack(spacing: 14) {
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)

                Text("Pro Feature")
                    .font(.title3.bold())

                Text("Upgrade to Pro for client mode, signed purchase invoices, and seller records.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button(app.subscription.hasLookupAccess ? L("Upgrade to Pro") : L("Start Pro Trial")) {
                    app.presentPaywall(focus: .pro)
                }
                .buttonStyle(.borderedProminent)
                .fontWeight(.semibold)
            }
            .padding(24)
            .frame(maxWidth: 320)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .appBorder(cornerRadius: 20)
            .padding(.horizontal, 28)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .contentShape(Rectangle())
        .onTapGesture {
            app.presentPaywall(focus: .pro)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Clients is a Pro feature")
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Opens the Pro subscription options")
    }

    private func invoicesRow() -> some View {
        HStack {
            Label("Invoices", systemImage: "doc.text")
            Spacer()
            Text("\(app.invoices.allInvoices.count)")
                .foregroundStyle(.secondary)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .foregroundStyle(.primary)
    }

    private func savedCompanyCard(company: CompanyProfile) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(.green)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(company.name)
                    .font(.headline)
                ForEach(company.addressLines.dropFirst(), id: \.self) { line in
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if !company.signerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(company.signerName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            Button("Edit") {
                guard app.requireProAccess() else { return }
                companyValidation = nil
                isEditingCompany = true
            }
            .font(.subheadline.weight(.medium))
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Company saved, \(company.name)")
    }

    private func saveCompany() {
        let trimmed = app.clients.company.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            companyValidation = L("Enter a company name.")
            return
        }
        companyValidation = nil
        var company = app.clients.company
        company.name = trimmed
        app.clients.company = company
        app.clients.isCompanySaved = true
        isEditingCompany = false
    }
}

#Preview {
    ClientsView()
        .environment(AppModel())
}
