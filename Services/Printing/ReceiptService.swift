import Foundation
import UIKit

// MARK: - Receipt Service
/// Generates and prints receipts for TSH Retail Dora
@MainActor
final class ReceiptService: ObservableObject {
    static let shared = ReceiptService()

    // MARK: - Shop Info
    private let shopName = "TSH Retail Dora"
    private let shopNameArabic = "تي اس اتش ريتيل الدورة"
    private let shopPhone = "009647718181100"
    private let shopAddress = "بغداد - منطقة الدورة"

    // MARK: - Dependencies
    private let printerManager = BluetoothPrinterManager.shared

    // MARK: - Initialization
    private init() {}

    // MARK: - Generate Sale Receipt
    /// Generates a receipt for a completed sale
    func generateReceipt(for sale: Sale, salesperson: String) -> ReceiptBuilder {
        let builder = ReceiptBuilder(paperWidth: 32)

        // Header with shop info
        _ = builder
            .alignCenter()
            .doubleSize()
            .addLine(shopName)
            .normalSize()
            .addLine(shopNameArabic)
            .addLine(shopAddress)
            .addLine("هاتف: \(shopPhone)")
            .addDoubleSeparator()

        // Invoice info
        _ = builder
            .alignRight()
            .addTwoColumns(left: ArabicDateFormatter.format(sale.createdAt), right: "التاريخ:")
            .addTwoColumns(left: sale.invoiceNumber ?? "", right: "رقم الفاتورة:")
            .addTwoColumns(left: salesperson, right: "البائع:")

        // Customer info (if not walk-in)
        if sale.customerName != "عميل عابر" {
            _ = builder.addTwoColumns(left: sale.customerName, right: "العميل:")
        }

        _ = builder.addSeparator()

        // Items header
        _ = builder
            .alignCenter()
            .bold(true)
            .addLine("المنتجات")
            .bold(false)
            .addSeparator()

        // Items
        for item in sale.items {
            _ = builder
                .alignRight()
                .addLine(item.productName)
                .alignLeft()
                .addLine("  \(item.quantity) x \(CurrencyFormatter.formatIQD(item.unitPrice))")

            // Show item discount if any
            if item.discountAmount > 0 {
                _ = builder.addLine("  خصم: -\(CurrencyFormatter.formatIQD(item.discountAmount))")
            }

            _ = builder.addTwoColumns(
                left: CurrencyFormatter.formatIQD(item.lineTotal),
                right: "  المجموع:"
            )
        }

        _ = builder.addSeparator()

        // Totals
        _ = builder
            .addTwoColumns(left: CurrencyFormatter.formatIQD(sale.subtotal), right: "المجموع الفرعي:")

        // Invoice discount
        if sale.discountAmount > 0 {
            let discountText = sale.discountType == .percentage
                ? "الخصم (\(sale.discountAmount)%):"
                : "الخصم:"
            _ = builder.addTwoColumns(left: "-\(CurrencyFormatter.formatIQD(sale.discountAmount))", right: discountText)
        }

        _ = builder.addDoubleSeparator()

        // Grand total
        _ = builder
            .bold(true)
            .doubleSize()
            .addTwoColumns(left: CurrencyFormatter.formatIQD(sale.total), right: "الإجمالي:")
            .normalSize()
            .bold(false)
            .addSeparator()

        // Payment info
        let paymentMethod = sale.paymentMethod == .cash ? "نقدي" : "آجل"
        _ = builder.addTwoColumns(left: paymentMethod, right: "طريقة الدفع:")

        if sale.paymentMethod == .cash {
            _ = builder
                .addTwoColumns(left: CurrencyFormatter.formatIQD(sale.amountPaid), right: "المبلغ المدفوع:")
                .addTwoColumns(left: CurrencyFormatter.formatIQD(sale.amountPaid - sale.total), right: "الباقي:")
        } else {
            // Credit sale - show remaining balance
            _ = builder.addTwoColumns(left: CurrencyFormatter.formatIQD(sale.total), right: "مضاف للحساب:")
        }

        // Footer
        _ = builder
            .addSeparator()
            .alignCenter()
            .addEmptyLine()
            .addLine("شكراً لزيارتكم")
            .addLine("نتطلع لخدمتكم مجدداً")
            .addEmptyLine()
            .addLines(3)
            .cutPaper()

        return builder
    }

    // MARK: - Generate Payment Receipt
    /// Generates a receipt for a partial payment
    func generatePaymentReceipt(
        customer: Customer,
        amount: Decimal,
        newBalance: Decimal,
        salesperson: String
    ) -> ReceiptBuilder {
        let builder = ReceiptBuilder(paperWidth: 32)

        // Header
        _ = builder
            .alignCenter()
            .doubleSize()
            .addLine(shopName)
            .normalSize()
            .addLine(shopNameArabic)
            .addLine(shopAddress)
            .addDoubleSeparator()
            .bold(true)
            .addLine("إيصال دفعة")
            .bold(false)
            .addSeparator()

        // Payment info
        _ = builder
            .alignRight()
            .addTwoColumns(left: ArabicDateFormatter.format(Date()), right: "التاريخ:")
            .addTwoColumns(left: customer.name, right: "العميل:")
            .addTwoColumns(left: salesperson, right: "البائع:")
            .addSeparator()

        // Amount
        _ = builder
            .doubleSize()
            .addTwoColumns(left: CurrencyFormatter.formatIQD(amount), right: "المبلغ المدفوع:")
            .normalSize()
            .addSeparator()

        // Balance info
        _ = builder
            .addTwoColumns(left: CurrencyFormatter.formatIQD(newBalance), right: "الرصيد المتبقي:")
            .addSeparator()

        // Footer
        _ = builder
            .alignCenter()
            .addEmptyLine()
            .addLine("شكراً لكم")
            .addLines(3)
            .cutPaper()

        return builder
    }

    // MARK: - Generate Return Receipt
    /// Generates a receipt for a return/refund
    func generateReturnReceipt(refund: Refund, salesperson: String) -> ReceiptBuilder {
        let builder = ReceiptBuilder(paperWidth: 32)

        // Header
        _ = builder
            .alignCenter()
            .doubleSize()
            .addLine(shopName)
            .normalSize()
            .addLine(shopNameArabic)
            .addDoubleSeparator()
            .bold(true)
            .addLine("إيصال مرتجع")
            .bold(false)
            .addSeparator()

        // Return info
        _ = builder
            .alignRight()
            .addTwoColumns(left: ArabicDateFormatter.format(refund.createdAt), right: "التاريخ:")
            .addTwoColumns(left: refund.originalZohoInvoiceId ?? refund.originalSaleId.uuidString, right: "رقم الفاتورة الأصلية:")
            .addTwoColumns(left: salesperson, right: "البائع:")
            .addSeparator()

        // Returned items
        _ = builder
            .alignCenter()
            .bold(true)
            .addLine("المنتجات المرتجعة")
            .bold(false)
            .addSeparator()

        for item in refund.items {
            _ = builder
                .alignRight()
                .addLine(item.productName)
                .addTwoColumns(left: "\(item.quantity)", right: "  الكمية:")
                .addTwoColumns(left: CurrencyFormatter.formatIQD(item.refundAmount), right: "  المبلغ:")
        }

        _ = builder.addSeparator()

        // Total refund
        _ = builder
            .doubleSize()
            .addTwoColumns(left: CurrencyFormatter.formatIQD(refund.totalRefund), right: "إجمالي المرتجع:")
            .normalSize()
            .addSeparator()

        // Refund method
        let methodText = refund.refundMethod == .cash ? "نقدي" : "خصم من الحساب"
        _ = builder.addTwoColumns(left: methodText, right: "طريقة الإرجاع:")

        // Reason
        if let reason = refund.reason, !reason.isEmpty {
            _ = builder.addTwoColumns(left: reason, right: "السبب:")
        }

        // Footer
        _ = builder
            .addSeparator()
            .alignCenter()
            .addEmptyLine()
            .addLine("شكراً لكم")
            .addLines(3)
            .cutPaper()

        return builder
    }

    // MARK: - Print Sale Receipt
    func printSaleReceipt(sale: Sale, salesperson: String, completion: @escaping (Result<Void, Error>) -> Void) {
        let receipt = generateReceipt(for: sale, salesperson: salesperson)
        printerManager.printReceipt(receipt, completion: completion)
    }

    // MARK: - Print Payment Receipt
    func printPaymentReceipt(
        customer: Customer,
        amount: Decimal,
        newBalance: Decimal,
        salesperson: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let receipt = generatePaymentReceipt(
            customer: customer,
            amount: amount,
            newBalance: newBalance,
            salesperson: salesperson
        )
        printerManager.printReceipt(receipt, completion: completion)
    }

    // MARK: - Print Return Receipt
    func printReturnReceipt(refund: Refund, salesperson: String, completion: @escaping (Result<Void, Error>) -> Void) {
        let receipt = generateReturnReceipt(refund: refund, salesperson: salesperson)
        printerManager.printReceipt(receipt, completion: completion)
    }

    // MARK: - Print Test Receipt
    func printTestReceipt(completion: @escaping (Result<Void, Error>) -> Void) {
        let builder = ReceiptBuilder(paperWidth: 32)

        _ = builder
            .alignCenter()
            .doubleSize()
            .addLine(shopName)
            .normalSize()
            .addLine(shopNameArabic)
            .addDoubleSeparator()
            .bold(true)
            .addLine("طباعة تجريبية")
            .bold(false)
            .addSeparator()
            .alignRight()
            .addLine("هذه طباعة تجريبية للتأكد من")
            .addLine("عمل الطابعة بشكل صحيح")
            .addSeparator()
            .alignCenter()
            .addLine(ArabicDateFormatter.format(Date()))
            .addEmptyLine()
            .addLine("✓ الطابعة تعمل بنجاح")
            .addLines(3)
            .cutPaper()

        printerManager.printReceipt(builder, completion: completion)
    }

    // MARK: - Generate Receipt Image (for WhatsApp sharing)
    func generateReceiptImage(for sale: Sale, salesperson: String) -> UIImage? {
        let receiptWidth: CGFloat = 300
        let padding: CGFloat = 16

        // Calculate content
        var content: [(String, UIFont, NSTextAlignment)] = []

        content.append((shopName, .boldSystemFont(ofSize: 18), .center))
        content.append((shopNameArabic, .systemFont(ofSize: 14), .center))
        content.append((shopAddress, .systemFont(ofSize: 12), .center))
        content.append(("هاتف: \(shopPhone)", .systemFont(ofSize: 12), .center))
        content.append(("═══════════════════════", .systemFont(ofSize: 10), .center))
        content.append(("التاريخ: \(ArabicDateFormatter.format(sale.createdAt))", .systemFont(ofSize: 12), .right))
        content.append(("رقم الفاتورة: \(sale.invoiceNumber ?? "")", .systemFont(ofSize: 12), .right))
        content.append(("البائع: \(salesperson)", .systemFont(ofSize: 12), .right))

        if sale.customerName != "عميل عابر" {
            content.append(("العميل: \(sale.customerName)", .systemFont(ofSize: 12), .right))
        }

        content.append(("───────────────────────", .systemFont(ofSize: 10), .center))
        content.append(("المنتجات", .boldSystemFont(ofSize: 14), .center))
        content.append(("───────────────────────", .systemFont(ofSize: 10), .center))

        for item in sale.items {
            content.append((item.productName, .systemFont(ofSize: 12), .right))
            content.append(("  \(item.quantity) x \(CurrencyFormatter.formatIQD(item.unitPrice)) = \(CurrencyFormatter.formatIQD(item.lineTotal))", .systemFont(ofSize: 11), .left))
        }

        content.append(("───────────────────────", .systemFont(ofSize: 10), .center))
        content.append(("المجموع: \(CurrencyFormatter.formatIQD(sale.subtotal))", .systemFont(ofSize: 12), .right))

        if sale.discountAmount > 0 {
            content.append(("الخصم: -\(CurrencyFormatter.formatIQD(sale.discountAmount))", .systemFont(ofSize: 12), .right))
        }

        content.append(("═══════════════════════", .systemFont(ofSize: 10), .center))
        content.append(("الإجمالي: \(CurrencyFormatter.formatIQD(sale.total))", .boldSystemFont(ofSize: 16), .right))
        content.append(("═══════════════════════", .systemFont(ofSize: 10), .center))

        let paymentMethod = sale.paymentMethod == .cash ? "نقدي" : "آجل"
        content.append(("طريقة الدفع: \(paymentMethod)", .systemFont(ofSize: 12), .right))

        content.append(("", .systemFont(ofSize: 8), .center))
        content.append(("شكراً لزيارتكم", .systemFont(ofSize: 14), .center))

        // Calculate height
        var totalHeight: CGFloat = padding * 2
        for (_, font, _) in content {
            totalHeight += font.lineHeight + 4
        }

        // Create image
        let size = CGSize(width: receiptWidth, height: totalHeight)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { context in
            // Background
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            // Draw text
            var y = padding
            for (text, font, alignment) in content {
                let paragraphStyle = NSMutableParagraphStyle()
                paragraphStyle.alignment = alignment

                let attributes: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: UIColor.black,
                    .paragraphStyle: paragraphStyle
                ]

                let rect = CGRect(x: padding, y: y, width: receiptWidth - padding * 2, height: font.lineHeight + 4)
                text.draw(in: rect, withAttributes: attributes)
                y += font.lineHeight + 4
            }
        }
    }
}
