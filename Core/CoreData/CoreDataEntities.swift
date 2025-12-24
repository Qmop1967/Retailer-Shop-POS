import CoreData
import Foundation

// MARK: - Product Entity
@objc(ProductEntity)
public class ProductEntity: NSManagedObject {
    @NSManaged public var id: String?
    @NSManaged public var name: String?
    @NSManaged public var nameEn: String?
    @NSManaged public var sku: String?
    @NSManaged public var barcode: String?
    @NSManaged public var categoryId: String?
    @NSManaged public var categoryName: String?
    @NSManaged public var price: NSDecimalNumber?
    @NSManaged public var stockLevel: Int32
    @NSManaged public var imageUrl: String?
    @NSManaged public var productDescription: String?
    @NSManaged public var unit: String?
    @NSManaged public var isActive: Bool
    @NSManaged public var lastSynced: Date?
}

extension ProductEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ProductEntity> {
        return NSFetchRequest<ProductEntity>(entityName: "ProductEntity")
    }

    func toProduct() -> Product {
        Product(
            id: id ?? "",
            name: name ?? "",
            nameEn: nameEn,
            sku: sku ?? "",
            barcode: barcode,
            categoryId: categoryId ?? "",
            categoryName: categoryName ?? "",
            price: price?.decimalValue ?? 0,
            stockLevel: Int(stockLevel),
            imageUrl: imageUrl,
            description: productDescription,
            unit: unit,
            isActive: isActive,
            lastSynced: lastSynced ?? Date()
        )
    }
}

// MARK: - Customer Entity
@objc(CustomerEntity)
public class CustomerEntity: NSManagedObject {
    @NSManaged public var id: String?
    @NSManaged public var name: String?
    @NSManaged public var phone: String?
    @NSManaged public var email: String?
    @NSManaged public var address: String?
    @NSManaged public var creditLimit: NSDecimalNumber?
    @NSManaged public var creditBalance: NSDecimalNumber?
    @NSManaged public var lastSynced: Date?
}

extension CustomerEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<CustomerEntity> {
        return NSFetchRequest<CustomerEntity>(entityName: "CustomerEntity")
    }

    func toCustomer() -> Customer {
        Customer(
            id: id ?? "",
            name: name ?? "",
            phone: phone,
            email: email,
            address: address,
            creditLimit: creditLimit?.decimalValue ?? 0,
            creditBalance: creditBalance?.decimalValue ?? 0,
            isActive: true,
            notes: nil,
            lastSynced: lastSynced ?? Date()
        )
    }
}

// MARK: - Category Entity
@objc(CategoryEntity)
public class CategoryEntity: NSManagedObject {
    @NSManaged public var id: String?
    @NSManaged public var name: String?
}

extension CategoryEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<CategoryEntity> {
        return NSFetchRequest<CategoryEntity>(entityName: "CategoryEntity")
    }
}

// MARK: - Pending Sale Entity
@objc(PendingSaleEntity)
public class PendingSaleEntity: NSManagedObject {
    @NSManaged public var id: String?
    @NSManaged public var invoiceNumber: String?
    @NSManaged public var customerId: String?
    @NSManaged public var customerName: String?
    @NSManaged public var subtotal: NSDecimalNumber?
    @NSManaged public var discountAmount: NSDecimalNumber?
    @NSManaged public var discountPercentage: NSDecimalNumber?
    @NSManaged public var discountType: String?
    @NSManaged public var total: NSDecimalNumber?
    @NSManaged public var paymentMethod: String?
    @NSManaged public var amountPaid: NSDecimalNumber?
    @NSManaged public var createdAt: Date?
    @NSManaged public var salespersonId: String?
    @NSManaged public var salespersonName: String?
    @NSManaged public var itemsJson: String?
    @NSManaged public var zohoInvoiceId: String?
}

extension PendingSaleEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<PendingSaleEntity> {
        return NSFetchRequest<PendingSaleEntity>(entityName: "PendingSaleEntity")
    }

    func toSale() -> Sale? {
        guard let id = id,
              let uuid = UUID(uuidString: id) else { return nil }

        var items: [SaleItem] = []
        if let json = itemsJson,
           let data = json.data(using: .utf8) {
            items = (try? JSONDecoder().decode([SaleItem].self, from: data)) ?? []
        }

        let discountTypeValue = DiscountType(rawValue: discountType ?? "fixed") ?? .fixed
        let paymentMethodValue = PaymentMethod(rawValue: paymentMethod ?? "cash") ?? .cash

        return Sale(
            id: uuid,
            zohoInvoiceId: zohoInvoiceId,
            invoiceNumber: invoiceNumber,
            customerId: customerId ?? "",
            customerName: customerName ?? "",
            salespersonId: salespersonId ?? "",
            salespersonName: salespersonName ?? "",
            items: items,
            subtotal: subtotal?.decimalValue ?? 0,
            discountAmount: discountAmount?.decimalValue ?? 0,
            discountType: discountTypeValue,
            total: total?.decimalValue ?? 0,
            paymentMethod: paymentMethodValue,
            amountPaid: amountPaid?.decimalValue ?? 0,
            status: .completed,
            syncStatus: .pending,
            createdAt: createdAt ?? Date(),
            syncedAt: nil
        )
    }
}

// MARK: - Pending Payment Entity
@objc(PendingPaymentEntity)
public class PendingPaymentEntity: NSManagedObject {
    @NSManaged public var id: String?
    @NSManaged public var customerId: String?
    @NSManaged public var customerName: String?
    @NSManaged public var amount: NSDecimalNumber?
    @NSManaged public var notes: String?
    @NSManaged public var createdAt: Date?
    @NSManaged public var salespersonId: String?
    @NSManaged public var salespersonName: String?
}

extension PendingPaymentEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<PendingPaymentEntity> {
        return NSFetchRequest<PendingPaymentEntity>(entityName: "PendingPaymentEntity")
    }

    func toPayment() -> Payment? {
        guard let id = id,
              let uuid = UUID(uuidString: id) else { return nil }

        return Payment(
            id: uuid,
            zohoPaymentId: nil,
            customerId: customerId ?? "",
            customerName: customerName ?? "",
            amount: amount?.decimalValue ?? 0,
            paymentDate: createdAt ?? Date(),
            notes: notes,
            salespersonId: salespersonId ?? "",
            salespersonName: salespersonName ?? "",
            syncStatus: .pending,
            createdAt: createdAt ?? Date(),
            syncedAt: nil
        )
    }
}

// MARK: - Pending Refund Entity
@objc(PendingRefundEntity)
public class PendingRefundEntity: NSManagedObject {
    @NSManaged public var id: String?
    @NSManaged public var originalInvoiceId: String?
    @NSManaged public var originalInvoiceNumber: String?
    @NSManaged public var customerId: String?
    @NSManaged public var customerName: String?
    @NSManaged public var itemsJson: String?
    @NSManaged public var totalRefund: NSDecimalNumber?
    @NSManaged public var refundMethod: String?
    @NSManaged public var reason: String?
    @NSManaged public var createdAt: Date?
    @NSManaged public var salespersonId: String?
    @NSManaged public var salespersonName: String?
}

extension PendingRefundEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<PendingRefundEntity> {
        return NSFetchRequest<PendingRefundEntity>(entityName: "PendingRefundEntity")
    }
}
