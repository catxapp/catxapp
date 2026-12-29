import SwiftUI

struct ManualAddToCartSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    @State private var brandText = ""
    @State private var priceText = ""
    @State private var quantityText = "1"
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 16) {
                    brandField
                    priceField
                    quantityField

                    HStack {
                        Text("Line total")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(PriceCalculator.formatted(lineTotalPreview))
                            .font(.title3.bold())
                    }

                    if let validationMessage {
                        Text(validationMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                .padding()

                Spacer(minLength: 0)

                footerButtons
            }
            .navigationTitle("Add Manually")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
            }
        }
        .presentationDetents([.fraction(0.62), .large])
        .presentationDragIndicator(.visible)
    }

    private var brandField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Brand")
                .font(.subheadline.weight(.medium))
            TextField("Optional", text: $brandText)
                .textInputAutocapitalization(.words)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .appBorder(cornerRadius: 10)
            Text("Leave blank to show as Unknown.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var priceField: some View {
        VStack(alignment: .leading, spacing: 8) {
            requiredLabel("Price")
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
            .fixedSize(horizontal: false, vertical: true)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .appBorder(cornerRadius: 10)
        }
    }

    private var quantityField: some View {
        VStack(alignment: .leading, spacing: 8) {
            requiredLabel("Quantity")
            PadTextField(
                text: $quantityText,
                keyboard: .number,
                placeholder: "1",
                font: .monospacedDigitSystemFont(ofSize: 17, weight: .regular)
            )
            .frame(height: 22)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .fixedSize(horizontal: false, vertical: true)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .appBorder(cornerRadius: 10)
        }
    }

    private var footerButtons: some View {
        HStack(spacing: 12) {
            Button("Close") {
                dismiss()
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(.systemBackground))
            .foregroundStyle(.orange)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(.orange, lineWidth: 1)
            }

            Button("Add to cart") {
                submit()
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.accentColor)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding()
        .background(Color(.systemGroupedBackground))
    }

    private func requiredLabel(_ title: String.LocalizationValue) -> some View {
        HStack(spacing: 2) {
            Text(L(title))
            Text("*")
                .foregroundStyle(.red)
        }
        .font(.subheadline.weight(.medium))
    }

    private var lineTotalPreview: Double {
        guard let price = parsedPrice, let quantity = parsedQuantity else { return 0 }
        return price * Double(quantity)
    }

    private var parsedPrice: Double? {
        let trimmed = priceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(trimmed), value > 0 else { return nil }
        return value
    }

    private var parsedQuantity: Int? {
        let trimmed = quantityText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Int(trimmed), value >= 1 else { return nil }
        return value
    }

    private func submit() {
        guard let price = parsedPrice else {
            validationMessage = L("Enter a valid price greater than zero.")
            return
        }
        guard let quantity = parsedQuantity else {
            validationMessage = L("Enter a quantity of at least 1.")
            return
        }

        validationMessage = nil
        app.addManualCartItem(
            brand: brandText,
            unitPrice: price.rounded(),
            quantity: quantity
        )
        dismiss()
    }
}

#Preview {
    ManualAddToCartSheet()
        .environment(AppModel())
}
