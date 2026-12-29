import Foundation

enum PriceCalculator {
    static func displayPrice(
        anchorPrice: Double,
        marginPercent: Double,
        anchorIndex: Double,
        currentIndex: Double?
    ) -> Double {
        let base: Double
        if let currentIndex, anchorIndex > 0 {
            base = anchorPrice * (currentIndex / anchorIndex)
        } else {
            base = anchorPrice
        }

        // Positive margin = more profit for the yard = lower pay price.
        // Negative margin = pay the seller more than the catalog/live price.
        let raw = max(0, base * (1 - marginPercent / 100))
        return raw.rounded()
    }

    static func formattedPrice(anchorPrice: Double, displayPrice: Double) -> String {
        formatted(displayPrice)
    }

    static func formatted(_ value: Double) -> String {
        let amount = max(0, value)
        return amount.formatted(
            .currency(code: "USD")
                .precision(.fractionLength(0))
                .locale(AppLanguage.selection.locale)
        )
    }

    static func formattedCartUnitPrice(_ value: Double) -> String {
        formatted(value.rounded())
    }
}
