import Foundation
import FirebaseFirestore

// MARK: - Firestore Service
/// Handles all Firestore database operations
final class FirestoreService {
    static let shared = FirestoreService()

    private let db = Firestore.firestore()

    private init() {
        // Configure Firestore settings
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings(sizeBytes: NSNumber(value: 100 * 1024 * 1024)) // 100MB cache
        db.settings = settings
    }

    // MARK: - Collections
    private enum Collection: String {
        case salespeople = "salespeople"
        case sales = "sales"
        case syncQueue = "syncQueue"
        case settings = "settings"
    }

    // MARK: - Salesperson Operations

    func updateSalespersonLastLogin(userId: String) async throws {
        try await db.collection(Collection.salespeople.rawValue)
            .document(userId)
            .setData([
                "lastLoginAt": FieldValue.serverTimestamp()
            ], merge: true)
    }

    func getSalesperson(userId: String) async throws -> Salesperson? {
        let document = try await db.collection(Collection.salespeople.rawValue)
            .document(userId)
            .getDocument()

        guard document.exists, let data = document.data() else {
            return nil
        }

        return Salesperson(
            id: document.documentID,
            email: data["email"] as? String ?? "",
            name: data["name"] as? String ?? "",
            isActive: data["isActive"] as? Bool ?? true,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
            lastLoginAt: (data["lastLoginAt"] as? Timestamp)?.dateValue()
        )
    }

    // MARK: - Sales Operations

    func saveSale(_ sale: Sale) async throws {
        let data: [String: Any] = [
            "id": sale.id.uuidString,
            "zohoInvoiceId": sale.zohoInvoiceId as Any,
            "customerId": sale.customerId,
            "customerName": sale.customerName,
            "salespersonId": sale.salespersonId,
            "salespersonName": sale.salespersonName,
            "subtotal": NSDecimalNumber(decimal: sale.subtotal).doubleValue,
            "discountAmount": NSDecimalNumber(decimal: sale.discountAmount).doubleValue,
            "discountType": sale.discountType.rawValue,
            "total": NSDecimalNumber(decimal: sale.total).doubleValue,
            "paymentMethod": sale.paymentMethod.rawValue,
            "amountPaid": NSDecimalNumber(decimal: sale.amountPaid).doubleValue,
            "status": sale.status.rawValue,
            "syncStatus": sale.syncStatus.rawValue,
            "createdAt": Timestamp(date: sale.createdAt),
            "syncedAt": sale.syncedAt.map { Timestamp(date: $0) } as Any,
            "items": sale.items.map { item in
                [
                    "id": item.id.uuidString,
                    "productId": item.productId,
                    "productName": item.productName,
                    "sku": item.sku,
                    "quantity": item.quantity,
                    "unitPrice": NSDecimalNumber(decimal: item.unitPrice).doubleValue,
                    "discountAmount": NSDecimalNumber(decimal: item.discountAmount).doubleValue,
                    "discountType": item.discountType.rawValue
                ]
            }
        ]

        try await db.collection(Collection.sales.rawValue)
            .document(sale.id.uuidString)
            .setData(data)
    }

    func getSalesForSalesperson(salespersonId: String, date: Date) async throws -> [Sale] {
        let startOfDay = Calendar.current.startOfDay(for: date)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!

        let snapshot = try await db.collection(Collection.sales.rawValue)
            .whereField("salespersonId", isEqualTo: salespersonId)
            .whereField("createdAt", isGreaterThanOrEqualTo: Timestamp(date: startOfDay))
            .whereField("createdAt", isLessThan: Timestamp(date: endOfDay))
            .order(by: "createdAt", descending: true)
            .getDocuments()

        return snapshot.documents.compactMap { doc -> Sale? in
            // TODO: Parse document to Sale
            return nil
        }
    }

    // MARK: - Sync Queue Operations

    func addToSyncQueue(type: String, data: [String: Any]) async throws {
        try await db.collection(Collection.syncQueue.rawValue)
            .addDocument(data: [
                "type": type,
                "data": data,
                "status": "pending",
                "createdAt": FieldValue.serverTimestamp()
            ])
    }

    func getPendingSyncItems() async throws -> [(id: String, type: String, data: [String: Any])] {
        let snapshot = try await db.collection(Collection.syncQueue.rawValue)
            .whereField("status", isEqualTo: "pending")
            .order(by: "createdAt")
            .getDocuments()

        return snapshot.documents.compactMap { doc in
            guard let type = doc.data()["type"] as? String,
                  let data = doc.data()["data"] as? [String: Any] else {
                return nil
            }
            return (id: doc.documentID, type: type, data: data)
        }
    }

    func markSyncItemCompleted(id: String, zohoId: String?) async throws {
        var updateData: [String: Any] = [
            "status": "completed",
            "syncedAt": FieldValue.serverTimestamp()
        ]

        if let zohoId = zohoId {
            updateData["zohoId"] = zohoId
        }

        try await db.collection(Collection.syncQueue.rawValue)
            .document(id)
            .updateData(updateData)
    }
}
