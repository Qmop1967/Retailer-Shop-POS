import Foundation

// MARK: - Payment Model
/// Represents a partial payment from a customer toward their credit balance
struct Payment: Identifiable, Codable {
    let id: UUID
    var zohoPaymentId: String?      // Populated after sync to Zoho

    var customerId: String
    var customerName: String
    var amount: Decimal             // Payment amount (IQD)
    var paymentDate: Date
    var notes: String?

    var salespersonId: String
    var salespersonName: String

    var syncStatus: SyncStatus
    var createdAt: Date
    var syncedAt: Date?

    var formattedAmount: String {
        return CurrencyFormatter.formatIQD(amount)
    }

    // Initializer for new payments
    init(
        id: UUID = UUID(),
        customerId: String,
        customerName: String,
        amount: Decimal,
        notes: String? = nil,
        salespersonId: String,
        salespersonName: String
    ) {
        self.id = id
        self.customerId = customerId
        self.customerName = customerName
        self.amount = amount
        self.paymentDate = Date()
        self.notes = notes
        self.salespersonId = salespersonId
        self.salespersonName = salespersonName
        self.syncStatus = .pending
        self.createdAt = Date()
    }

    // Full initializer for Core Data restoration
    init(
        id: UUID,
        zohoPaymentId: String?,
        customerId: String,
        customerName: String,
        amount: Decimal,
        paymentDate: Date,
        notes: String?,
        salespersonId: String,
        salespersonName: String,
        syncStatus: SyncStatus,
        createdAt: Date,
        syncedAt: Date?
    ) {
        self.id = id
        self.zohoPaymentId = zohoPaymentId
        self.customerId = customerId
        self.customerName = customerName
        self.amount = amount
        self.paymentDate = paymentDate
        self.notes = notes
        self.salespersonId = salespersonId
        self.salespersonName = salespersonName
        self.syncStatus = syncStatus
        self.createdAt = createdAt
        self.syncedAt = syncedAt
    }
}

// MARK: - Refund Model
/// Represents a refund/return transaction
struct Refund: Identifiable, Codable {
    let id: UUID
    var zohoRefundId: String?       // Populated after sync to Zoho

    var originalSaleId: UUID
    var originalZohoInvoiceId: String?

    var customerId: String
    var customerName: String

    var items: [RefundItem]
    var totalRefund: Decimal

    var refundMethod: RefundMethod
    var reason: String?

    var salespersonId: String
    var salespersonName: String

    var syncStatus: SyncStatus
    var createdAt: Date
    var syncedAt: Date?

    var formattedTotal: String {
        return CurrencyFormatter.formatIQD(totalRefund)
    }

    init(
        id: UUID = UUID(),
        originalSaleId: UUID,
        originalZohoInvoiceId: String? = nil,
        customerId: String,
        customerName: String,
        items: [RefundItem],
        refundMethod: RefundMethod,
        reason: String? = nil,
        salespersonId: String,
        salespersonName: String
    ) {
        self.id = id
        self.originalSaleId = originalSaleId
        self.originalZohoInvoiceId = originalZohoInvoiceId
        self.customerId = customerId
        self.customerName = customerName
        self.items = items
        self.totalRefund = items.reduce(0) { $0 + $1.refundAmount }
        self.refundMethod = refundMethod
        self.reason = reason
        self.salespersonId = salespersonId
        self.salespersonName = salespersonName
        self.syncStatus = .pending
        self.createdAt = Date()
    }
}

// MARK: - Refund Item
struct RefundItem: Identifiable, Codable {
    let id: UUID
    var productId: String
    var productName: String
    var quantity: Int               // Quantity being returned
    var refundAmount: Decimal       // Amount to refund for this item

    var formattedRefundAmount: String {
        return CurrencyFormatter.formatIQD(refundAmount)
    }

    init(
        id: UUID = UUID(),
        productId: String,
        productName: String,
        quantity: Int,
        refundAmount: Decimal
    ) {
        self.id = id
        self.productId = productId
        self.productName = productName
        self.quantity = quantity
        self.refundAmount = refundAmount
    }
}

// MARK: - Refund Method
enum RefundMethod: String, Codable, CaseIterable {
    case cash = "cash"
    case creditAdjustment = "credit_adjustment"

    var arabicLabel: String {
        switch self {
        case .cash: return "نقدي"
        case .creditAdjustment: return "خصم من الرصيد"
        }
    }
}
