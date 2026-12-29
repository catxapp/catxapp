import SwiftUI
import UIKit

enum AppTheme {
    /// Crisp outline that stays visible on white; lightens for dark mode.
    static let border = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            UIColor.white.withAlphaComponent(0.28)
        } else {
            UIColor.black.withAlphaComponent(0.55)
        }
    })

    static let borderWidth: CGFloat = 1
}

extension View {
    func appBorder(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: style)
                .strokeBorder(AppTheme.border, lineWidth: AppTheme.borderWidth)
        }
    }
}
