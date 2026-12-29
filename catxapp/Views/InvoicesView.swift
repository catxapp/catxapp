import SwiftUI

struct InvoicesView: View {
    @Environment(AppModel.self) private var app
    @State private var pdfShareItem: PDFShareItem?
    @State private var previewItem: PDFShareItem?
    @State private var invoiceToDelete: SavedInvoice?

    var body: some View {
        Group {
            if app.invoices.allInvoices.isEmpty {
                ContentUnavailableView(
                    "No invoices yet",
                    systemImage: "doc.text",
                    description: Text("Generated invoices are saved here so you can share them again.")
                )
            } else {
                List {
                    ForEach(app.invoices.allInvoices) { invoice in
                        VStack(alignment: .leading, spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(invoice.number)
                                    .font(.headline)
                                Text(invoice.clientName)
                                    .font(.subheadline)
                                Text(PriceCalculator.formatted(invoice.total))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text(invoice.createdAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            HStack(spacing: 8) {
                                Button("Preview") {
                                    guard app.requireProAccess() else { return }
                                    preview(invoice)
                                }
                                .buttonStyle(.bordered)
                                .disabled(!app.invoices.fileExists(for: invoice))

                                Button("Share") {
                                    guard app.requireProAccess() else { return }
                                    share(invoice)
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(!app.invoices.fileExists(for: invoice))

                                Button("Delete") {
                                    guard app.requireProAccess() else { return }
                                    invoiceToDelete = invoice
                                }
                                .buttonStyle(.bordered)
                                .tint(.red)
                            }
                            .font(.caption)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Invoices")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $pdfShareItem) { item in
            CartPDFShareSheet(url: item.url) {
                pdfShareItem = nil
            }
            .presentationBackground(.clear)
        }
        .sheet(item: $previewItem) { item in
            PDFPreviewSheet(url: item.url)
        }
        .alert("Delete invoice?", isPresented: Binding(
            get: { invoiceToDelete != nil },
            set: { if !$0 { invoiceToDelete = nil } }
        )) {
            Button("Cancel", role: .cancel) {
                invoiceToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let invoice = invoiceToDelete {
                    app.invoices.delete(id: invoice.id)
                    invoiceToDelete = nil
                }
            }
        } message: {
            if let invoice = invoiceToDelete {
                Text("Delete \(invoice.number) permanently?")
            }
        }
    }

    private func preview(_ invoice: SavedInvoice) {
        let url = app.invoices.fileURL(for: invoice)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        previewItem = PDFShareItem(url: url)
    }

    private func share(_ invoice: SavedInvoice) {
        let url = app.invoices.fileURL(for: invoice)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        pdfShareItem = PDFShareItem(url: url)
    }
}

#Preview {
    NavigationStack {
        InvoicesView()
            .environment(AppModel())
    }
}
