import SwiftUI

private struct OnboardingPage: Identifiable {
    let id: Int
    let title: String
    let body: String
    let symbol: String
    let accent: Color
    let showsPro: Bool
}

struct OnboardingView: View {
    var onFinish: () -> Void
    /// Called after `onFinish` when the last-page primary action starts the Pro trial.
    var onStartTrial: () -> Void = {}

    @State private var page = 0
    @Environment(\.colorScheme) private var colorScheme

    private static let brandBlue = Color(red: 0.231, green: 0.510, blue: 0.965)
    private static let violet = Color(red: 0.49, green: 0.36, blue: 0.98)
    private static let profitGreen = Color(red: 0.0, green: 0.72, blue: 0.45)
    private static let invoiceTeal = Color(red: 0.05, green: 0.66, blue: 0.78)

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            id: 0,
            title: L("What's it worth?"),
            body: L("Type the code. CatXapp shows the buy price right away."),
            symbol: "magnifyingglass",
            accent: brandBlue,
            showsPro: false
        ),
        OnboardingPage(
            id: 1,
            title: L("Code is rusty?"),
            body: L("You don't need the whole code. Type the letters you can still read. CatXapp finds the matches. Check it's the right one before you pay."),
            symbol: "text.viewfinder",
            accent: violet,
            showsPro: false
        ),
        OnboardingPage(
            id: 2,
            title: L("Prices change every day."),
            body: L("The app uses today's platinum, palladium, and rhodium prices. Tap refresh to update them."),
            symbol: "chart.line.uptrend.xyaxis",
            accent: MetalID.rhodium.tint,
            showsPro: false
        ),
        OnboardingPage(
            id: 3,
            title: L("Keep your profit."),
            body: L("Set your margin once. Every price follows it. If a cat is damaged, lower the price."),
            symbol: "percent",
            accent: profitGreen,
            showsPro: true
        ),
        OnboardingPage(
            id: 4,
            title: L("Finish the buy."),
            body: L("Add cats to a cart, even ones with no code. Save your sellers. Make a one-page invoice, get a signature, and send the PDF. Try Pro free for 3 days."),
            symbol: "signature",
            accent: invoiceTeal,
            showsPro: true
        )
    ]

    private var current: OnboardingPage { pages[page] }
    private var isLastPage: Bool { page == pages.count - 1 }

    var body: some View {
        ZStack {
            backdrop

            VStack(spacing: 0) {
                header

                TabView(selection: $page) {
                    ForEach(pages) { item in
                        pageContent(item)
                            .tag(item.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                footer
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: page)
        .sensoryFeedback(.selection, trigger: page)
    }

    // MARK: Chrome

    private var backdrop: some View {
        ZStack {
            Color(.systemGroupedBackground)

            Circle()
                .fill(current.accent.opacity(colorScheme == .dark ? 0.38 : 0.22))
                .frame(width: 420, height: 420)
                .blur(radius: 90)
                .offset(x: -120, y: -260)

            Circle()
                .fill(Self.brandBlue.opacity(colorScheme == .dark ? 0.22 : 0.12))
                .frame(width: 360, height: 360)
                .blur(radius: 100)
                .offset(x: 150, y: 260)

            gridPattern
                .opacity(colorScheme == .dark ? 0.07 : 0.05)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var gridPattern: some View {
        Canvas { context, size in
            let step: CGFloat = 28
            var path = Path()
            var x: CGFloat = 0
            while x <= size.width {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                x += step
            }
            var y: CGFloat = 0
            while y <= size.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                y += step
            }
            context.stroke(path, with: .color(.primary), lineWidth: 0.5)
        }
        .mask(
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .center)
        )
    }

    private var header: some View {
        HStack {
            CatXappWordmark(font: .title2.bold())
            Spacer()
            if !isLastPage {
                Button("Skip", action: onFinish)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(.ultraThinMaterial))
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .frame(height: 52)
    }

    private var footer: some View {
        VStack(spacing: 20) {
            HStack(spacing: 6) {
                ForEach(pages) { item in
                    Capsule()
                        .fill(item.id <= page ? current.accent : Color.primary.opacity(0.14))
                        .frame(height: 5)
                        .frame(maxWidth: item.id == page ? 40 : 18)
                }
            }
            .frame(maxWidth: 180)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Page \(page + 1) of \(pages.count)")

            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    if page > 0 {
                        Button {
                            page -= 1
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.body.weight(.bold))
                                .frame(width: 56, height: 56)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L("Back"))
                        .transition(.move(edge: .leading).combined(with: .opacity))
                    }

                    Button {
                        if isLastPage {
                            onFinish()
                            onStartTrial()
                        } else {
                            page += 1
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(isLastPage ? L("Start 3-day trial") : L("Next"))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            Image(systemName: isLastPage ? "checkmark" : "arrow.right")
                                .font(.body.weight(.bold))
                        }
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            LinearGradient(
                                colors: [current.accent, current.accent.opacity(0.78)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                        )
                        .shadow(color: current.accent.opacity(0.35), radius: 16, y: 8)
                        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if isLastPage {
                    Button(action: onFinish) {
                        Text(L("Look up a code first"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    // MARK: Page

    private func pageContent(_ item: OnboardingPage) -> some View {
        VStack(spacing: 28) {
            Spacer(minLength: 8)

            ZStack(alignment: .topTrailing) {
                illustration(for: item.id)
                    .frame(maxWidth: 340)
                    .shadow(color: item.accent.opacity(0.22), radius: 30, y: 18)
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)

                iconBadge(item)
                    .offset(x: 10, y: -40)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(verbatim: String(format: "%02d", item.id + 1))
                        .font(.caption.weight(.heavy).monospacedDigit())
                        .foregroundStyle(item.accent)
                    Rectangle()
                        .fill(item.accent.opacity(0.4))
                        .frame(width: 24, height: 2)
                    if item.showsPro {
                        Text("Pro")
                            .font(.caption2.weight(.heavy))
                            .textCase(.uppercase)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(item.accent))
                    }
                }
                .accessibilityHidden(!item.showsPro)

                Text(item.title)
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .foregroundStyle(.primary)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)

                Text(item.body)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 8)
        }
        .padding(.horizontal, 24)
    }

    private func iconBadge(_ item: OnboardingPage) -> some View {
        Image(systemName: item.symbol)
            .font(.title3.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: 52, height: 52)
            .background(
                LinearGradient(
                    colors: [item.accent, item.accent.opacity(0.7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(.white.opacity(0.35), lineWidth: 1)
            }
            .shadow(color: item.accent.opacity(0.45), radius: 12, y: 6)
            .symbolEffect(.bounce, value: page == item.id)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func illustration(for id: Int) -> some View {
        switch id {
        case 0: priceCard
        case 1: partialCard
        case 2: metalCard
        case 3: marginCard
        default: invoiceCard
        }
    }

    // MARK: Illustrations

    private var priceCard: some View {
        let accent = pages[0].accent
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(accent)
                Text(verbatim: "12596678")
                    .font(.body.monospaced().weight(.semibold))
                Rectangle()
                    .fill(accent)
                    .frame(width: 2, height: 20)
                Spacer()
            }
            .padding(14)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(accent.opacity(0.5), lineWidth: 1.5)
            }

            HStack(alignment: .center, spacing: 14) {
                Image(systemName: "car.side.fill")
                    .font(.title3)
                    .foregroundStyle(accent)
                    .frame(width: 48, height: 48)
                    .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: "GM")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(verbatim: "12596678")
                        .font(.headline.monospaced())
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(verbatim: "$161")
                        .font(.system(.title, design: .rounded).weight(.heavy))
                    liveTag(accent: accent)
                }
            }
        }
        .padding(18)
        .onboardingCard()
    }

    private var partialCard: some View {
        let accent = pages[1].accent
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(accent)
                Text(verbatim: "BC34")
                    .font(.body.monospaced().weight(.bold))
                    .foregroundStyle(accent)
                Spacer()
                Text("rusty stamp")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color(.tertiarySystemFill)))
            }
            .padding(.bottom, 14)

            VStack(spacing: 6) {
                partialRow(code: "BC34 DA", price: "$423", selected: true, accent: accent)
                partialRow(code: "BC34 CA", price: "$612", selected: false, accent: accent)
                partialRow(code: "BC34 GA", price: "$1", selected: false, accent: accent)
            }
        }
        .padding(18)
        .onboardingCard()
    }

    private func partialRow(code: String, price: String, selected: Bool, accent: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(selected ? accent : Color.secondary.opacity(0.5))
            highlightedCode(code, prefix: "BC34", accent: accent)
            Spacer()
            Text(verbatim: price)
                .font(.subheadline.weight(.bold).monospacedDigit())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(
            selected ? accent.opacity(0.12) : Color(.tertiarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .overlay {
            if selected {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(accent.opacity(0.6), lineWidth: 1.5)
            }
        }
    }

    private func highlightedCode(_ code: String, prefix: String, accent: Color) -> some View {
        var text = AttributedString(code)
        text.font = .subheadline.monospaced()
        if let range = text.range(of: prefix) {
            text[range].foregroundColor = accent
            text[range].font = .subheadline.monospaced().weight(.bold)
        }
        return Text(text)
    }

    private var metalCard: some View {
        VStack(spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(MetalFormat.up)
                        .frame(width: 7, height: 7)
                    Text("Market")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "arrow.clockwise")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color(.tertiarySystemFill)))
            }

            metalRow(.platinum, price: "$1,482", points: [0.35, 0.42, 0.38, 0.55, 0.5, 0.68, 0.74])
            metalRow(.palladium, price: "$1,106", points: [0.6, 0.52, 0.56, 0.44, 0.5, 0.58, 0.62])
            metalRow(.rhodium, price: "$7,250", points: [0.3, 0.36, 0.5, 0.46, 0.62, 0.7, 0.82])
        }
        .padding(18)
        .onboardingCard()
    }

    private func metalRow(_ metal: MetalID, price: String, points: [CGFloat]) -> some View {
        HStack(spacing: 12) {
            Text(metal.symbol)
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(metal.tint)
                .frame(width: 40, height: 40)
                .background(metal.tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            Text(metal.name)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 6)

            Sparkline(points: points)
                .stroke(metal.tint, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .frame(width: 54, height: 22)

            Text(verbatim: price)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .frame(minWidth: 58, alignment: .trailing)
        }
    }

    private var marginCard: some View {
        let accent = pages[3].accent
        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your margin")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(verbatim: "15%")
                    .font(.system(.title, design: .rounded).weight(.heavy))
                    .foregroundStyle(accent)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(colors: [accent.opacity(0.7), accent], startPoint: .leading, endPoint: .trailing))
                        .frame(width: proxy.size.width * 0.38)
                    Circle()
                        .fill(.white)
                        .frame(width: 22, height: 22)
                        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                        .overlay { Circle().strokeBorder(accent, lineWidth: 3) }
                        .offset(x: proxy.size.width * 0.38 - 11)
                }
            }
            .frame(height: 22)

            VStack(spacing: 10) {
                HStack {
                    Text("List price")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(verbatim: "$394")
                        .strikethrough()
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)

                HStack {
                    Text("You pay")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(verbatim: "$335")
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                }
                .padding(12)
                .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(18)
        .onboardingCard()
    }

    private var invoiceCard: some View {
        let accent = pages[4].accent
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("PURCHASE INVOICE")
                        .font(.caption2.weight(.heavy))
                        .tracking(0.8)
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Text(verbatim: "INV-0008")
                        .font(.caption2.weight(.bold).monospaced())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(.white.opacity(0.16)))
                }
                Text("Your company")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [Color(red: 0.10, green: 0.18, blue: 0.28), accent.opacity(0.85)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "cart.fill")
                        .foregroundStyle(accent)
                    Text("Catalytic Converters")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer()
                    Text("14 pcs")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(verbatim: "$4,290")
                        .font(.subheadline.weight(.heavy).monospacedDigit())
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Seller signature")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    HStack(alignment: .bottom) {
                        Text(verbatim: "Mark")
                            .font(.custom("Snell Roundhand", size: 30, relativeTo: .title2))
                        Spacer()
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(accent)
                    }
                    Rectangle()
                        .fill(Color.primary.opacity(0.15))
                        .frame(height: 1)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        }
    }

    private func liveTag(accent: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(MetalFormat.up)
                .frame(width: 6, height: 6)
            Text("Live")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
        }
    }
}

private struct Sparkline: Shape {
    let points: [CGFloat]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard points.count > 1 else { return path }
        let step = rect.width / CGFloat(points.count - 1)
        for (index, value) in points.enumerated() {
            let point = CGPoint(x: CGFloat(index) * step, y: rect.height * (1 - value))
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        return path
    }
}

private extension View {
    func onboardingCard() -> some View {
        self
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
    }
}

#Preview("Light") {
    OnboardingView(onFinish: {})
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    OnboardingView(onFinish: {})
        .preferredColorScheme(.dark)
}
