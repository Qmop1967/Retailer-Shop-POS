import Foundation

// MARK: - Salesperson Model
/// Represents a salesperson/user of the POS system
struct Salesperson: Identifiable, Codable {
    let id: String                  // Firebase Auth UID
    var email: String
    var name: String
    var isActive: Bool
    var createdAt: Date
    var lastLoginAt: Date?

    init(
        id: String,
        email: String,
        name: String,
        isActive: Bool = true,
        createdAt: Date = Date(),
        lastLoginAt: Date? = nil
    ) {
        self.id = id
        self.email = email
        self.name = name
        self.isActive = isActive
        self.createdAt = createdAt
        self.lastLoginAt = lastLoginAt
    }
}

// MARK: - Daily Summary Model
/// Represents daily sales summary for a salesperson
struct DailySummary: Identifiable {
    var id: String { date.formatted(.iso8601) }
    var date: Date
    var salespersonId: String
    var salespersonName: String

    var totalSales: Decimal
    var totalTransactions: Int
    var cashSales: Decimal
    var creditSales: Decimal
    var totalRefunds: Decimal
    var totalPaymentsReceived: Decimal

    var netSales: Decimal {
        return totalSales - totalRefunds
    }

    var formattedTotalSales: String {
        return CurrencyFormatter.formatIQD(totalSales)
    }

    var formattedCashSales: String {
        return CurrencyFormatter.formatIQD(cashSales)
    }

    var formattedCreditSales: String {
        return CurrencyFormatter.formatIQD(creditSales)
    }

    var formattedNetSales: String {
        return CurrencyFormatter.formatIQD(netSales)
    }

    init(
        date: Date = Date(),
        salespersonId: String,
        salespersonName: String,
        totalSales: Decimal = 0,
        totalTransactions: Int = 0,
        cashSales: Decimal = 0,
        creditSales: Decimal = 0,
        totalRefunds: Decimal = 0,
        totalPaymentsReceived: Decimal = 0
    ) {
        self.date = date
        self.salespersonId = salespersonId
        self.salespersonName = salespersonName
        self.totalSales = totalSales
        self.totalTransactions = totalTransactions
        self.cashSales = cashSales
        self.creditSales = creditSales
        self.totalRefunds = totalRefunds
        self.totalPaymentsReceived = totalPaymentsReceived
    }
}

// MARK: - Top Selling Product
struct TopSellingProduct: Identifiable {
    let id: String
    let productId: String
    let productName: String
    let quantitySold: Int
    let totalRevenue: Decimal

    var formattedRevenue: String {
        return CurrencyFormatter.formatIQD(totalRevenue)
    }
}
