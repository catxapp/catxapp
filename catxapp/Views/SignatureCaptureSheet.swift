import PencilKit
import SwiftUI

struct SignatureCanvas: UIViewRepresentable {
    @Binding var drawing: PKDrawing

    func makeCoordinator() -> Coordinator {
        Coordinator(drawing: $drawing)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawing = drawing
        canvas.drawingPolicy = .anyInput
        canvas.tool = PKInkingTool(.pen, color: SignatureCaptureSheet.inkBlack, width: 3)
        canvas.overrideUserInterfaceStyle = .light
        canvas.backgroundColor = .white
        canvas.isOpaque = true
        canvas.delegate = context.coordinator
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        context.coordinator.drawing = $drawing
        if uiView.drawing != drawing {
            uiView.drawing = drawing
        }
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var drawing: Binding<PKDrawing>

        init(drawing: Binding<PKDrawing>) {
            self.drawing = drawing
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            drawing.wrappedValue = canvasView.drawing
        }
    }
}

struct SignatureCaptureSheet: View {
    let client: Client
    let amount: Double
    let onCancel: () -> Void
    let onSigned: (UIImage) -> Void

    @State private var drawing = PKDrawing()
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(client.name)
                        .font(.headline)
                    ForEach(Array(client.addressLines.dropFirst().prefix(3)), id: \.self) { line in
                        Text(line)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    Text("Amount")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(PriceCalculator.formatted(amount))
                        .font(.title2.bold())
                }
                .padding(.vertical, 8)

                Text("Sign below")
                    .font(.subheadline.weight(.medium))

                SignatureCanvas(drawing: $drawing)
                    .environment(\.colorScheme, .light)
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .appBorder(cornerRadius: 12)

                if let validationMessage {
                    Text(validationMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                HStack {
                    Button("Clear") {
                        drawing = PKDrawing()
                        validationMessage = nil
                    }
                    Spacer()
                    Button("Use signature") {
                        confirm()
                    }
                    .buttonStyle(.borderedProminent)
                    .fontWeight(.semibold)
                }

                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("Signature")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
            }
        }
        .interactiveDismissDisabled()
    }

    private func confirm() {
        guard !drawing.strokes.isEmpty else {
            validationMessage = L("Ask the client to sign in the box.")
            return
        }

        let image = SignatureCaptureSheet.blackInkImage(from: drawing)
        onSigned(image)
    }

    static let inkBlack = UIColor(red: 0.07, green: 0.08, blue: 0.10, alpha: 1)

    /// Rasterize PencilKit strokes as true black. Do not use `PKDrawing.image(from:)` —
    /// in Dark Mode that API inverts ink to white, which disappears on the PDF.
    static func blackInkImage(from drawing: PKDrawing) -> UIImage {
        let padded = drawing.bounds.insetBy(dx: -20, dy: -20)
        let drawRect = CGRect(
            x: padded.minX,
            y: padded.minY,
            width: max(padded.width, 8),
            height: max(padded.height, 8)
        )

        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 3
        format.preferredRange = .standard

        let rendered = UIGraphicsImageRenderer(size: drawRect.size, format: format).image { rendererContext in
            let cg = rendererContext.cgContext
            cg.translateBy(x: -drawRect.minX, y: -drawRect.minY)
            cg.setStrokeColor(inkBlack.cgColor)
            cg.setFillColor(inkBlack.cgColor)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)

            for stroke in drawing.strokes {
                cg.saveGState()
                cg.concatenate(stroke.transform)
                let points = Array(stroke.path.interpolatedPoints(by: .distance(0.5)))
                if points.count < 2 {
                    if let only = points.first {
                        let radius = max(only.size.width, 2.6) / 2
                        cg.fillEllipse(in: CGRect(
                            x: only.location.x - radius,
                            y: only.location.y - radius,
                            width: radius * 2,
                            height: radius * 2
                        ))
                    }
                    cg.restoreGState()
                    continue
                }

                var previous = points[0]
                for point in points.dropFirst() {
                    cg.beginPath()
                    cg.move(to: previous.location)
                    cg.addLine(to: point.location)
                    cg.setLineWidth(max((previous.size.width + point.size.width) / 2, 2.4))
                    cg.strokePath()
                    previous = point
                }
                cg.restoreGState()
            }
        }

        if let data = rendered.pngData(), let flattened = UIImage(data: data) {
            return flattened
        }
        return rendered
    }
}
