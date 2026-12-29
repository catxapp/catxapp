import SwiftUI

struct GenerateInvoiceSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    let savedCart: SavedCart
    var onNeedCompany: () -> Void = {}
    var onGenerated: (URL) -> Void

    @State private var selectedClientID: UUID?
    @State private var isAddingClient = false
    @State private var validationMessage: String?
    @State private var askForSignature = false
    @State private var signingClient: Client?
    @State private var pendingPreview = false
    @State private var previewItem: PDFShareItem?
    @State private var deferredPreview: DeferredSignaturePreview?

    private struct DeferredSignaturePreview: Equatable {
        let client: Client
        let image: UIImage?

        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.client.id == rhs.client.id && lhs.image === rhs.image
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if !app.clients.company.isConfigured {
                    missingCompanyView
                } else {
                    clientPicker
                }
            }
            .navigationTitle("Generate Invoice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                if app.clients.company.isConfigured {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Generate") { startInvoice(save: true) }
                            .fontWeight(.semibold)
                    }
                }
            }
            .sheet(isPresented: $isAddingClient) {
                ClientEditSheet(existing: nil) { client in
                    app.clients.upsert(client)
                    selectedClientID = client.id
                }
            }
            .sheet(item: $signingClient, onDismiss: {
                if let deferred = deferredPreview {
                    deferredPreview = nil
                    presentPreview(client: deferred.client, signatureImage: deferred.image)
                }
            }) { client in
                SignatureCaptureSheet(
                    client: client,
                    amount: savedCart.total,
                    onCancel: {
                        signingClient = nil
                        pendingPreview = false
                        deferredPreview = nil
                    },
                    onSigned: { image in
                        if pendingPreview {
                            pendingPreview = false
                            deferredPreview = DeferredSignaturePreview(client: client, image: image)
                            signingClient = nil
                        } else {
                            signingClient = nil
                            exportInvoice(client: client, signatureImage: image)
                        }
                    }
                )
                .presentationDetents([.large])
            }
            .sheet(item: $previewItem) { item in
                PDFPreviewSheet(url: item.url)
            }
            .onAppear {
                if selectedClientID == nil {
                    selectedClientID = app.clients.sortedClients.first?.id
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var missingCompanyView: some View {
        ContentUnavailableView {
            Label("Company details needed", systemImage: "building.2")
        } description: {
            Text("Add your company name and address in Clients before generating an invoice.")
        } actions: {
            Button("Add company info") {
                dismiss()
                onNeedCompany()
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var clientPicker: some View {
        List {
            Section {
                if app.clients.sortedClients.isEmpty {
                    Text("No saved clients yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(app.clients.sortedClients) { client in
                        Button {
                            selectedClientID = client.id
                            validationMessage = nil
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(client.name)
                                        .foregroundStyle(.primary)
                                    if !client.subtitle.isEmpty {
                                        Text(client.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if selectedClientID == client.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                    }
                }

                Button {
                    isAddingClient = true
                } label: {
                    Label("Add new client", systemImage: "plus")
                }
            } header: {
                Text("Bill to")
            } footer: {
                Text("Invoice for \(savedCart.name) · \(PriceCalculator.formatted(savedCart.total))")
            }

            Section {
                Toggle("Ask for signature", isOn: $askForSignature)
            } footer: {
                Text("Opens a signing pad before the invoice PDF is created.")
            }

            Section {
                Button("Preview") {
                    startInvoice(save: false)
                }
            } footer: {
                Text("Opens the invoice PDF without saving it to Invoices.")
            }

            if let validationMessage {
                Section {
                    Text(validationMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
    }

    private func startInvoice(save: Bool) {
        guard app.requireProAccess() else { return }
        guard let clientID = selectedClientID, let client = app.clients.client(id: clientID) else {
            validationMessage = L("Choose or add a client.")
            return
        }

        if askForSignature {
            pendingPreview = !save
            signingClient = client
            return
        }

        if save {
            exportInvoice(client: client, signatureImage: nil)
        } else {
            presentPreview(client: client, signatureImage: nil)
        }
    }

    private func presentPreview(client: Client, signatureImage: UIImage?) {
        let invoiceNumber = String(format: "INV-%04d", app.clients.nextInvoiceSequence + 1)
        guard let url = InvoicePDFExporter.exportURL(
            cart: savedCart,
            company: app.clients.company,
            client: client,
            invoiceNumber: invoiceNumber,
            signatureImage: signatureImage
        ) else {
            validationMessage = L("Could not create the invoice PDF.")
            return
        }
        previewItem = PDFShareItem(url: url)
    }

    private func exportInvoice(client: Client, signatureImage: UIImage?) {
        let invoiceNumber = String(format: "INV-%04d", app.clients.nextInvoiceSequence + 1)
        guard let url = InvoicePDFExporter.exportURL(
            cart: savedCart,
            company: app.clients.company,
            client: client,
            invoiceNumber: invoiceNumber,
            signatureImage: signatureImage
        ) else {
            validationMessage = L("Could not create the invoice PDF.")
            return
        }

        _ = app.clients.consumeNextInvoiceNumber()
        app.invoices.save(
            pdfURL: url,
            number: invoiceNumber,
            clientName: client.name,
            loadName: savedCart.name,
            total: savedCart.total
        )
        app.noteInvoiceSaved()
        onGenerated(url)
        dismiss()
    }
}
