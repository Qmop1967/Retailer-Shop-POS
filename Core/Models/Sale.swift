import Foundation

// MARK: - Sale Model
/// Represents a sale transaction (invoice)
struct Sale: Identifiable, Codable {
    let id: UUID
    var zohoInvoiceId: String?      // Populated after sync to Zoho
    var invoiceNumber: String?      // Local invoice number

    // Customer
    var customerId: String
    var customerName: String

    // Salesperson
    var salespersonId: String
    var salespersonName: String

    // Items
    var items: [SaleItem]

    // Amounts
    var subtotal: Decimal           // Before discount
    var discountAmount: Decimal     // Invoice-level discount
    var discountType: DiscountType
    var total: Decimal              // Final amount

    // Payment
    var paymentMethod: PaymentMethod
    var amountPaid: Decimal
    var amountDue: Decimal {
        return total - amountPaid
    }

    // Status
    var status: SaleStatus
    var syncStatus: SyncStatus

    // Timestamps
    var createdAt: Date
    var syncedAt: Date?

    // MARK: - Computed Properties

    var formattedTotal: String {
        return CurrencyFormatter.formatIQD(total)
    }

    var formattedSubtotal: String {
        return CurrencyFormatter.formatIQD(subtotal)
    }

    var formattedDiscount: String {
        return CurrencyFormatter.formatIQD(discountAmount)
    }

    var itemCount: Int {
        return items.reduce(0) { $0 + $1.quantity }
    }

    var isFullyPaid: Bool {
        return amountDue <= 0
    }

    // MARK: - Initializer (for new sales)
    init(
        id: UUID = UUID(),
        customerId: String,
        customerName: String,
        salespersonId: String,
        salespersonName: String,
        items: [SaleItem] = [],
        discountAmount: Decimal = 0,
        discountType: DiscountType = .fixed,
        paymentMethod: PaymentMethod = .cash,
        amountPaid: Decimal = 0
    ) {
        self.id = id
        self.customerId = customerId
        self.customerName = customerName
        self.salespersonId = salespersonId
        self.salespersonName = salespersonName
        self.items = items
        self.discountAmount = discountAmount
        self.discountType = discountType
        self.paymentMethod = paymentMethod
        self.amountPaid = amountPaid
        self.status = .completed
        self.syncStatus = .pending
        self.createdAt = Date()

        // Calculate totals
        self.subtotal = items.reduce(0) { $0 + $1.lineTotal }

        // Calculate total inline (can't call calculateTotal() before self is fully initialized)
        switch discountType {
        case .fixed:
            self.total = max(self.subtotal - discountAmount, 0)
        case .percentage:
            let discountValue = self.subtotal * (discountAmount / 100)
            self.total = max(self.subtotal - discountValue, 0)
        }
    }

    // MARK: - Full Initializer (for Core Data restoration)
    init(
        id: UUID,
        zohoInvoiceId: String?,
        invoiceNumber: String?,
        customerId: String,
        customerName: String,
        salespersonId: String,
        salespersonName: String,
        items: [SaleItem],
        subtotal: Decimal,
        discountAmount: Decimal,
        discountType: DiscountType,
        total: Decimal,
        paymentMethod: PaymentMethod,
        amountPaid: Decimal,
        status: SaleStatus,
        syncStatus: SyncStatus,
        createdAt: Date,
        syncedAt: Date?
    ) {
        self.id = id
        self.zohoInvoiceId = zohoInvoiceId
        self.invoiceNumber = invoiceNumber
        self.customerId = customerId
        self.customerName = customerName
        self.salespersonId = salespersonId
        self.salespersonName = salespersonName
        self.items = items
        self.subtotal = subtotal
        self.discountAmount = discountAmount
        self.discountType = discountType
        self.total = total
        self.paymentMethod = paymentMethod
        self.amountPaid = amountPaid
        self.status = status
        self.syncStatus = syncStatus
        self.createdAt = createdAt
        self.syncedAt = syncedAt
    }

    // MARK: - Calculations

    private func calculateTotal() -> Decimal {
        switch discountType {
        case .fixed:
            return max(subtotal - discountAmount, 0)
        case .percentage:
            let discountValue = subtotal * (discountAmount / 100)
            return max(subtotal - discountValue, 0)
        }
    }

    mutating func recalculateTotals() {
        self.subtotal = items.reduce(0) { $0 + $1.lineTotal }
        self.total = calculateTotal()
    }
}

// MARK: - Sale Item
struct SaleItem: Identifiable, Codable {
    let id: UUID
    var productId: String
    var productName: String
    var sku: String
    var quantity: Int
    var unitPrice: Decimal          // Price per unit (IQD)
    var discountAmount: Decimal     // Per-item discount
    var discountType: DiscountType

    var lineTotal: Decimal {
        let baseTotal = unitPrice * Decimal(quantity)
        switch discountType {
        case .fixed:
            return max(baseTotal - discountAmount, 0)
        case .percentage:
            let discountValue = baseTotal * (discountAmount / 100)
            return max(baseTotal - discountValue, 0)
        }
    }

    var formattedLineTotal: String {
        return CurrencyFormatter.formatIQD(lineTotal)
    }

    var formattedUnitPrice: String {
        return CurrencyFormatter.formatIQD(unitPrice)
    }

    init(
        id: UUID = UUID(),
        productId: String,
        productName: String,
        sku: String,
        quantity: Int = 1,
        unitPrice: Decimal,
        discountAmount: Decimal = 0,
        discountType: DiscountType = .fixed
    ) {
        self.id = id
        self.productId = productId
        self.productName = productName
        self.sku = sku
        self.quantity = quantity
        self.unitPrice = unitPrice
        self.discountAmount = discountAmount
        self.discountType = discountType
    }
}

// MARK: - Enums

enum PaymentMethod: String, Codable, CaseIterable {
    case cash = "cash"
    case credit = "credit"

    var arabicLabel: String {
        switch self {
        case .cash: return "نقدي"
        case .credit: return "آجل"
        }
    }

    var icon: String {
        switch self {
        case .cash: return "banknote"
        case .credit: return "creditcard"
        }
    }
}

enum DiscountType: String, Codable {
    case fixed = "fixed"
    case percentage = "percentage"

    var arabicLabel: String {
        switch self {
        case .fixed: return "مبلغ ثابت"
        case .percentage: return "نسبة مئوية"
        }
    }
}

enum SaleStatus: String, Codable {
    case draft = "draft"
    case completed = "completed"
    case cancelled = "cancelled"
    case refunded = "refunded"

    var arabicLabel: String {
        switch self {
        case .draft: return "مسودة"
        case .completed: return "مكتملة"
        case .cancelled: return "ملغية"
        case .refunded: return "مرتجعة"
        }
    }
}

enum SyncStatus: String, Codable {
    case pending = "pending"
    case syncing = "syncing"
    case synced = "synced"
    case failed = "failed"

    var arabicLabel: String {
        switch self {
        case .pending: return "بانتظار المزامنة"
        case .syncing: return "جاري المزامنة"
        case .synced: return "تمت المزامنة"
        case .failed: return "فشل المزامنة"
        }
    }

    var icon: String {
        switch self {
        case .pending: return "clock"
        case .syncing: return "arrow.triangle.2.circlepath"
        case .synced: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Sample Data
extension Sale {
    static let sample = Sale(
        customerId: Customer.sample.id,
        customerName: Customer.sample.name,
        salespersonId: "user_001",
        salespersonName: "محمد",
        items: [
            SaleItem(
                productId: Product.sample.id,
                productName: Product.sample.name,
                sku: Product.sample.sku,
                quantity: 2,
                unitPrice: Product.sample.price
            )
        ],
        discountAmount: 0,
        discountType: .fixed,
        paymentMethod: .cash,
        amountPaid: 5000
    )
}
