import SwiftUI

struct EditCartItemSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    let item: CartItem

    @State private var brandText = ""
    @State private var priceText = ""
    @State private var integrityText = "100"
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 16) {
                    if !item.isManual {
                        Text(item.code)
                            .font(.headline.monospaced())
                    }

                    brandField
                    priceField
                    integrityField

                    if let validationMessage {
                        Text(validationMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                .padding()

                Spacer(minLength: 0)

                Button("Save") {
                    save()
                }
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .padding()
            }
            .navigationTitle("Edit item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                brandText = item.category == "Unknown" ? "" : item.category
                priceText = String(format: "%.0f", item.unitPrice.rounded())
                integrityText = String(Int(item.integrityPercent.rounded()))
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var brandField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Brand")
                .font(.subheadline.weight(.medium))
            TextField("Unknown", text: $brandText)
                .textInputAutocapitalization(.words)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .appBorder(cornerRadius: 10)
        }
    }

    private var priceField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Price")
                .font(.subheadline.weight(.medium))
            HStack {
                PadTextField(
                    text: $priceText,
                    keyboard: .decimal,
                    placeholder: "0",
                    font: .monospacedDigitSystemFont(ofSize: 17, weight: .regular)
                )
                .frame(height: 22)
                Text("USD")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .appBorder(cornerRadius: 10)
        }
    }

    private var integrityField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How much is left")
                .font(.subheadline.weight(.medium))
            Text("100 means the cat is whole. Use 70 or 30 if it is burned or damaged.")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                PadTextField(
                    text: $integrityText,
                    keyboard: .number,
                    placeholder: "100",
                    font: .monospacedDigitSystemFont(ofSize: 17, weight: .regular)
                )
                .frame(height: 22)
                Text("%")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .appBorder(cornerRadius: 10)
        }
    }

    private func save() {
        let trimmedPrice = priceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let price = Double(trimmedPrice), price > 0 else {
            validationMessage = L("Enter a price greater than zero.")
            return
        }
        let digits = integrityText.filter(\.isNumber)
        guard let integrity = Double(digits), integrity >= 0, integrity <= 100 else {
            validationMessage = L("Enter a number from 0 to 100.")
            return
        }
        app.cart.updateDetails(
            for: item,
            brand: brandText,
            unitPrice: price.rounded(),
            integrityPercent: integrity
        )
        dismiss()
    }
}
