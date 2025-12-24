import Foundation

// MARK: - Customer Model
/// Represents a customer synced from Zoho Books
struct Customer: Identifiable, Codable, Hashable {
    let id: String                  // Zoho Contact ID
    var name: String
    var phone: String?
    var email: String?
    var address: String?
    var creditLimit: Decimal        // Maximum credit allowed (IQD)
    var creditBalance: Decimal      // Current outstanding balance (IQD)
    var isActive: Bool
    var notes: String?
    var lastSynced: Date

    // MARK: - Computed Properties

    var formattedCreditLimit: String {
        return CurrencyFormatter.formatIQD(creditLimit)
    }

    var formattedCreditBalance: String {
        return CurrencyFormatter.formatIQD(creditBalance)
    }

    var availableCredit: Decimal {
        return creditLimit - creditBalance
    }

    var formattedAvailableCredit: String {
        return CurrencyFormatter.formatIQD(availableCredit)
    }

    var creditUtilization: Double {
        guard creditLimit > 0 else { return 0 }
        return Double(truncating: (creditBalance / creditLimit) as NSNumber)
    }

    var creditStatus: CreditStatus {
        if creditBalance >= creditLimit {
            return .blocked
        } else if creditUtilization >= 0.8 {
            return .nearLimit
        } else {
            return .available
        }
    }

    /// Check if customer can make a purchase on credit
    func canMakeCreditPurchase(amount: Decimal) -> Bool {
        return (creditBalance + amount) <= creditLimit
    }
}

// MARK: - Credit Status
enum CreditStatus {
    case available
    case nearLimit
    case blocked

    var arabicLabel: String {
        switch self {
        case .available: return "متاح"
        case .nearLimit: return "قريب من الحد"
        case .blocked: return "محظور"
        }
    }

    var color: String {
        switch self {
        case .available: return "green"
        case .nearLimit: return "orange"
        case .blocked: return "red"
        }
    }
}

// MARK: - Walk-in Customer
extension Customer {
    /// Default walk-in customer for cash sales
    static let walkIn = Customer(
        id: "walk_in",
        name: "زبون نقدي",
        phone: nil,
        email: nil,
        address: nil,
        creditLimit: 0,
        creditBalance: 0,
        isActive: true,
        notes: nil,
        lastSynced: Date()
    )

    /// Check if this is a walk-in customer
    var isWalkIn: Bool {
        return id == "walk_in"
    }
}

// MARK: - Sample Data
extension Customer {
    static let sample = Customer(
        id: "contact_001",
        name: "أحمد محمد",
        phone: "07701234567",
        email: "ahmed@email.com",
        address: "بغداد - الدورة",
        creditLimit: 5000000,
        creditBalance: 1500000,
        isActive: true,
        notes: "زبون منتظم",
        lastSynced: Date()
    )

    static let samples: [Customer] = [
        sample,
        Customer(
            id: "contact_002",
            name: "علي حسين",
            phone: "07709876543",
            email: nil,
            address: "بغداد - الكرادة",
            creditLimit: 3000000,
            creditBalance: 2800000,
            isActive: true,
            notes: nil,
            lastSynced: Date()
        ),
        Customer(
            id: "contact_003",
            name: "محل السعادة",
            phone: "07705555555",
            email: "saada@shop.com",
            address: "بغداد - الدورة",
            creditLimit: 10000000,
            creditBalance: 0,
            isActive: true,
            notes: "متجر تجزئة",
            lastSynced: Date()
        )
    ]
}
