import SwiftUI

struct ProExitFeedbackSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var sheetHeight: CGFloat = 360

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }

            Text("What stopped you from going Pro?")
                .font(.title3.bold())
                .padding(.trailing, 8)

            Text("Optional. One tap.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(ProExitFeedback.choices, id: \.self) { choice in
                    Button {
                        ProExitFeedback.markAsked()
                        Task { await ProExitFeedback.submit(choice) }
                        dismiss()
                    } label: {
                        Text(ProExitFeedback.label(for: choice))
                            .font(.subheadline.weight(.medium))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .padding(.horizontal, 8)
                            .background(Color(.secondarySystemFill), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: ProExitSheetHeightKey.self, value: proxy.size.height)
            }
        }
        .onPreferenceChange(ProExitSheetHeightKey.self) { newHeight in
            guard newHeight > 1, abs(newHeight - sheetHeight) > 1 else { return }
            sheetHeight = newHeight
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .modifier(ProExitSheetFit(height: sheetHeight))
        .presentationDragIndicator(.visible)
    }
}

private struct ProExitSheetFit: ViewModifier {
    let height: CGFloat

    func body(content: Content) -> some View {
        // A measured height detent is reliable on every iOS version;
        // presentationSizing(.fitted) opened full-height on newer iOS.
        content
            .presentationDetents([.height(height)])
            .presentationContentInteraction(.resizes)
    }
}

private struct ProExitSheetHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
