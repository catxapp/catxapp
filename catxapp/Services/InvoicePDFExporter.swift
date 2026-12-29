import UIKit

enum InvoicePDFExporter {
    static func exportURL(
        cart: SavedCart,
        company: CompanyProfile,
        client: Client,
        invoiceNumber: String,
        signatureImage: UIImage? = nil
    ) -> URL? {
        guard let data = generatePDFData(
            cart: cart,
            company: company,
            client: client,
            invoiceNumber: invoiceNumber,
            signatureImage: signatureImage
        ) else { return nil }

        let filename = "\(invoiceNumber).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func generatePDFData(
        cart: SavedCart,
        company: CompanyProfile,
        client: Client,
        invoiceNumber: String,
        signatureImage: UIImage?
    ) -> Data? {
        let pageWidth: CGFloat = 612
        let pageHeight: CGFloat = 792
        let margin: CGFloat = 44
        let contentWidth = pageWidth - margin * 2
        let pieceCount = cart.items.reduce(0) { $0 + $1.quantity }

        let ink = UIColor(red: 0.11, green: 0.14, blue: 0.18, alpha: 1)
        let muted = UIColor(red: 0.38, green: 0.42, blue: 0.47, alpha: 1)
        let accent = UIColor(red: 0.12, green: 0.37, blue: 0.62, alpha: 1)
        let band = UIColor(red: 0.10, green: 0.18, blue: 0.28, alpha: 1)
        let hairline = UIColor(red: 0.78, green: 0.81, blue: 0.84, alpha: 1)
        let panel = UIColor(red: 0.96, green: 0.97, blue: 0.98, alpha: 1)

        let titleFont = UIFont.systemFont(ofSize: 13, weight: .semibold)
        let companyFont = UIFont.systemFont(ofSize: 18, weight: .bold)
        let labelFont = UIFont.systemFont(ofSize: 8, weight: .semibold)
        let bodyFont = UIFont.systemFont(ofSize: 10, weight: .regular)
        let summaryFont = UIFont.systemFont(ofSize: 14, weight: .semibold)
        let headerFont = UIFont.systemFont(ofSize: 8, weight: .semibold)
        let totalFont = UIFont.systemFont(ofSize: 16, weight: .bold)
        let footerFont = UIFont.systemFont(ofSize: 8, weight: .regular)

        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))

        return renderer.pdfData { context in
            var y: CGFloat = 0

            func drawWrapped(
                _ text: String,
                in rect: CGRect,
                font: UIFont,
                color: UIColor,
                alignment: NSTextAlignment = .left
            ) -> CGFloat {
                let style = NSMutableParagraphStyle()
                style.alignment = alignment
                style.lineBreakMode = .byWordWrapping
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: color,
                    .paragraphStyle: style
                ]
                let attributed = NSAttributedString(string: text, attributes: attrs)
                let height = ceil(attributed.boundingRect(
                    with: CGSize(width: rect.width, height: 200),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    context: nil
                ).height)
                attributed.draw(in: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: max(height, 12)))
                return height
            }

            context.beginPage()

            band.setFill()
            UIBezierPath(rect: CGRect(x: 0, y: 0, width: pageWidth, height: 92)).fill()
            accent.setFill()
            UIBezierPath(rect: CGRect(x: 0, y: 92, width: pageWidth, height: 4)).fill()

            L("PURCHASE INVOICE").draw(
                at: CGPoint(x: margin, y: 22),
                withAttributes: [.font: titleFont, .foregroundColor: UIColor.white.withAlphaComponent(0.72)]
            )
            company.name.draw(
                at: CGPoint(x: margin, y: 42),
                withAttributes: [.font: companyFont, .foregroundColor: UIColor.white]
            )

            let meta = "\(invoiceNumber)\n\(formattedDate(Date()))"
            meta.draw(
                in: CGRect(x: pageWidth - margin - 180, y: 28, width: 180, height: 44),
                withAttributes: [
                    .font: bodyFont,
                    .foregroundColor: UIColor.white,
                    .paragraphStyle: rightAlignedStyle()
                ]
            )

            y = 118

            let colWidth = (contentWidth - 28) / 2
            L("ISSUED BY").draw(
                at: CGPoint(x: margin, y: y),
                withAttributes: [.font: labelFont, .foregroundColor: accent]
            )
            L("SELLER").draw(
                at: CGPoint(x: margin + colWidth + 28, y: y),
                withAttributes: [.font: labelFont, .foregroundColor: accent]
            )
            y += 16

            let issuedHeight = drawWrapped(
                partyBlock(company: company),
                in: CGRect(x: margin, y: y, width: colWidth, height: 90),
                font: bodyFont,
                color: ink
            )
            let sellerHeight = drawWrapped(
                client.addressLines.joined(separator: "\n"),
                in: CGRect(x: margin + colWidth + 28, y: y, width: colWidth, height: 90),
                font: bodyFont,
                color: ink
            )

            let divider = UIBezierPath()
            divider.move(to: CGPoint(x: margin + colWidth + 14, y: y - 14))
            divider.addLine(to: CGPoint(x: margin + colWidth + 14, y: y + max(issuedHeight, sellerHeight)))
            hairline.setStroke()
            divider.lineWidth = 0.8
            divider.stroke()

            y += max(issuedHeight, sellerHeight) + 24

            let summaryRect = CGRect(x: margin, y: y, width: contentWidth, height: 62)
            panel.setFill()
            UIBezierPath(roundedRect: summaryRect, cornerRadius: 8).fill()

            L("DESCRIPTION").draw(
                at: CGPoint(x: margin + 16, y: y + 12),
                withAttributes: [.font: labelFont, .foregroundColor: muted]
            )
            L("QTY").draw(
                in: CGRect(x: pageWidth - margin - 250, y: y + 12, width: 60, height: 12),
                withAttributes: [
                    .font: labelFont,
                    .foregroundColor: muted,
                    .paragraphStyle: rightAlignedStyle()
                ]
            )
            L("TOTAL").draw(
                in: CGRect(x: pageWidth - margin - 160, y: y + 12, width: 144, height: 12),
                withAttributes: [
                    .font: labelFont,
                    .foregroundColor: muted,
                    .paragraphStyle: rightAlignedStyle()
                ]
            )

            L("Catalytic Converters").draw(
                at: CGPoint(x: margin + 16, y: y + 32),
                withAttributes: [.font: summaryFont, .foregroundColor: ink]
            )
            L("\(pieceCount) pcs").draw(
                in: CGRect(x: pageWidth - margin - 250, y: y + 34, width: 60, height: 18),
                withAttributes: [
                    .font: bodyFont,
                    .foregroundColor: ink,
                    .paragraphStyle: rightAlignedStyle()
                ]
            )
            PriceCalculator.formatted(cart.total).draw(
                in: CGRect(x: pageWidth - margin - 160, y: y + 30, width: 144, height: 24),
                withAttributes: [
                    .font: totalFont,
                    .foregroundColor: ink,
                    .paragraphStyle: rightAlignedStyle()
                ]
            )
            y += 82

            let dueRect = CGRect(x: pageWidth - margin - 220, y: y, width: 220, height: 36)
            band.setFill()
            UIBezierPath(roundedRect: dueRect, cornerRadius: 4).fill()
            L("AMOUNT DUE").draw(
                at: CGPoint(x: dueRect.minX + 12, y: dueRect.minY + 11),
                withAttributes: [.font: headerFont, .foregroundColor: UIColor.white.withAlphaComponent(0.75)]
            )
            PriceCalculator.formatted(cart.total).draw(
                in: CGRect(x: dueRect.minX + 90, y: dueRect.minY + 8, width: 118, height: 20),
                withAttributes: [
                    .font: totalFont,
                    .foregroundColor: UIColor.white,
                    .paragraphStyle: rightAlignedStyle()
                ]
            )
            y += 56

            L("TERMS").draw(
                at: CGPoint(x: margin, y: y),
                withAttributes: [.font: labelFont, .foregroundColor: accent]
            )
            y += 14
            let notesHeight = drawWrapped(
                company.ownershipNotes,
                in: CGRect(x: margin, y: y, width: contentWidth, height: 70),
                font: footerFont,
                color: muted
            )
            y += notesHeight + 16

            let payment = company.paymentInfo.trimmingCharacters(in: .whitespacesAndNewlines)
            if !payment.isEmpty {
                L("PAYMENT").draw(
                    at: CGPoint(x: margin, y: y),
                    withAttributes: [.font: labelFont, .foregroundColor: accent]
                )
                y += 14
                let payHeight = drawWrapped(
                    payment,
                    in: CGRect(x: margin, y: y, width: contentWidth, height: 40),
                    font: bodyFont,
                    color: ink
                )
                y += payHeight + 20
            }

            let rule = UIBezierPath()
            rule.move(to: CGPoint(x: margin, y: y))
            rule.addLine(to: CGPoint(x: pageWidth - margin, y: y))
            accent.setStroke()
            rule.lineWidth = 1.2
            rule.stroke()
            y += 16

            let signer = company.signerName.trimmingCharacters(in: .whitespacesAndNewlines)
            L("PREPARED BY").draw(
                at: CGPoint(x: margin, y: y),
                withAttributes: [.font: labelFont, .foregroundColor: muted]
            )
            L("SELLER ACKNOWLEDGEMENT").draw(
                at: CGPoint(x: margin + contentWidth / 2 + 12, y: y),
                withAttributes: [.font: labelFont, .foregroundColor: muted]
            )
            y += 20
            (signer.isEmpty ? company.name : signer).draw(
                at: CGPoint(x: margin, y: y),
                withAttributes: [.font: bodyFont, .foregroundColor: ink]
            )

            let signArea = CGRect(
                x: margin + contentWidth / 2 + 12,
                y: y - 6,
                width: contentWidth / 2 - 12,
                height: 88
            )

            if let signatureImage {
                let fitted = aspectFit(signatureImage.size, in: signArea)
                if let cgImage = signatureImage.cgImage {
                    UIImage(cgImage: cgImage, scale: signatureImage.scale, orientation: .up)
                        .draw(in: fitted)
                } else {
                    signatureImage.draw(in: fitted)
                }
            }

            L("Prices are estimates. Verify before purchase.")
                .draw(
                    in: CGRect(x: margin, y: pageHeight - 36, width: contentWidth, height: 14),
                    withAttributes: [.font: footerFont, .foregroundColor: muted]
                )
        }
    }

    private static func aspectFit(_ size: CGSize, in rect: CGRect) -> CGRect {
        guard size.width > 0, size.height > 0 else { return rect }
        let scale = min(rect.width / size.width, rect.height / size.height)
        let width = size.width * scale
        let height = size.height * scale
        return CGRect(
            x: rect.minX,
            y: rect.midY - height / 2,
            width: width,
            height: height
        )
    }

    private static func partyBlock(company: CompanyProfile) -> String {
        var lines = CompanyProfile.block(
            name: company.name,
            address: company.address,
            city: company.city,
            state: company.state,
            zip: company.zip,
            phone: company.phone,
            email: company.email
        )
        if !company.taxID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append(L("Tax ID \(company.taxID)"))
        }
        return lines.joined(separator: "\n")
    }

    private static func rightAlignedStyle() -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.alignment = .right
        return style
    }

    private static func formattedDate(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .omitted)
    }
}
