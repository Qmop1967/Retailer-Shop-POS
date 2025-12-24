import CoreData
import Foundation

// MARK: - Persistence Controller
/// Manages Core Data stack for offline data storage
final class PersistenceController {
    static let shared = PersistenceController()

    // MARK: - Preview Controller (for SwiftUI previews)
    static var preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        // Add sample data for previews
        let viewContext = controller.container.viewContext

        // Create sample products
        for i in 1...5 {
            let product = ProductEntity(context: viewContext)
            product.id = UUID().uuidString
            product.name = "منتج تجريبي \(i)"
            product.nameEn = "Sample Product \(i)"
            product.sku = "SKU-000\(i)"
            product.price = NSDecimalNumber(value: Double(i) * 1000)
            product.stockLevel = Int32(i * 10)
            product.isActive = true
            product.lastSynced = Date()
        }

        // Create sample customers
        for i in 1...3 {
            let customer = CustomerEntity(context: viewContext)
            customer.id = UUID().uuidString
            customer.name = "عميل تجريبي \(i)"
            customer.phone = "077000000\(i)"
            customer.creditLimit = NSDecimalNumber(value: Double(i) * 100000)
            customer.creditBalance = NSDecimalNumber(value: Double(i) * 10000)
            customer.lastSynced = Date()
        }

        do {
            try viewContext.save()
        } catch {
            print("Preview Core Data error: \(error)")
        }

        return controller
    }()

    // MARK: - Container
    let container: NSPersistentContainer

    // MARK: - View Context
    var viewContext: NSManagedObjectContext {
        container.viewContext
    }

    // MARK: - Background Context
    func newBackgroundContext() -> NSManagedObjectContext {
        let context = container.newBackgroundContext()
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return context
    }

    // MARK: - Initialization
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "TSHRetailPOS")

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        container.loadPersistentStores { description, error in
            if let error = error as NSError? {
                print("Core Data failed to load: \(error), \(error.userInfo)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    // MARK: - Save Context
    func save() {
        let context = viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }

    // MARK: - Save Background Context
    func saveBackground(_ context: NSManagedObjectContext) {
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("Failed to save background context: \(error)")
            }
        }
    }
}

// MARK: - Product Entity Operations
extension PersistenceController {

    /// Fetch all products from Core Data
    func fetchAllProducts() -> [Product] {
        let request: NSFetchRequest<ProductEntity> = ProductEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \ProductEntity.name, ascending: true)]

        do {
            let entities = try viewContext.fetch(request)
            return entities.map { $0.toProduct() }
        } catch {
            print("Failed to fetch products: \(error)")
            return []
        }
    }

    /// Save products from Zoho to Core Data
    func saveProducts(_ products: [Product]) {
        let context = newBackgroundContext()

        context.perform {
            // Delete existing products
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: ProductEntity.fetchRequest())
            _ = try? context.execute(deleteRequest)

            // Insert new products
            for product in products {
                let entity = ProductEntity(context: context)
                entity.id = product.id
                entity.name = product.name
                entity.nameEn = product.nameEn
                entity.sku = product.sku
                entity.barcode = product.barcode
                entity.categoryId = product.categoryId
                entity.categoryName = product.categoryName
                entity.price = NSDecimalNumber(decimal: product.price)
                entity.stockLevel = Int32(product.stockLevel)
                entity.imageUrl = product.imageUrl
                entity.productDescription = product.description
                entity.unit = product.unit
                entity.isActive = product.isActive
                entity.lastSynced = product.lastSynced ?? Date()
            }

            self.saveBackground(context)
        }
    }

    /// Find product by barcode
    func findProduct(byBarcode barcode: String) -> Product? {
        let request: NSFetchRequest<ProductEntity> = ProductEntity.fetchRequest()
        request.predicate = NSPredicate(format: "barcode == %@", barcode)
        request.fetchLimit = 1

        do {
            let results = try viewContext.fetch(request)
            return results.first?.toProduct()
        } catch {
            return nil
        }
    }

    /// Find product by ID
    func findProduct(byId id: String) -> Product? {
        let request: NSFetchRequest<ProductEntity> = ProductEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id)
        request.fetchLimit = 1

        do {
            let results = try viewContext.fetch(request)
            return results.first?.toProduct()
        } catch {
            return nil
        }
    }

    /// Update product stock level
    func updateProductStock(id: String, newStock: Int) {
        let request: NSFetchRequest<ProductEntity> = ProductEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id)

        do {
            let results = try viewContext.fetch(request)
            if let entity = results.first {
                entity.stockLevel = Int32(newStock)
                save()
            }
        } catch {
            print("Failed to update stock: \(error)")
        }
    }
}

// MARK: - Customer Entity Operations
extension PersistenceController {

    /// Fetch all customers from Core Data
    func fetchAllCustomers() -> [Customer] {
        let request: NSFetchRequest<CustomerEntity> = CustomerEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \CustomerEntity.name, ascending: true)]

        do {
            let entities = try viewContext.fetch(request)
            return entities.map { $0.toCustomer() }
        } catch {
            print("Failed to fetch customers: \(error)")
            return []
        }
    }

    /// Save customers from Zoho to Core Data
    func saveCustomers(_ customers: [Customer]) {
        let context = newBackgroundContext()

        context.perform {
            // Delete existing customers
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: CustomerEntity.fetchRequest())
            _ = try? context.execute(deleteRequest)

            // Insert new customers
            for customer in customers {
                let entity = CustomerEntity(context: context)
                entity.id = customer.id
                entity.name = customer.name
                entity.phone = customer.phone
                entity.email = customer.email
                entity.address = customer.address
                entity.creditLimit = NSDecimalNumber(decimal: customer.creditLimit)
                entity.creditBalance = NSDecimalNumber(decimal: customer.creditBalance)
                entity.lastSynced = customer.lastSynced ?? Date()
            }

            self.saveBackground(context)
        }
    }

    /// Find customer by ID
    func findCustomer(byId id: String) -> Customer? {
        let request: NSFetchRequest<CustomerEntity> = CustomerEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id)
        request.fetchLimit = 1

        do {
            let results = try viewContext.fetch(request)
            return results.first?.toCustomer()
        } catch {
            return nil
        }
    }

    /// Update customer credit balance
    func updateCustomerBalance(id: String, newBalance: Decimal) {
        let request: NSFetchRequest<CustomerEntity> = CustomerEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id)

        do {
            let results = try viewContext.fetch(request)
            if let entity = results.first {
                entity.creditBalance = NSDecimalNumber(decimal: newBalance)
                save()
            }
        } catch {
            print("Failed to update balance: \(error)")
        }
    }
}

// MARK: - Pending Sale Operations
extension PersistenceController {

    /// Save pending sale for offline sync
    func savePendingSale(_ sale: Sale) {
        let context = viewContext

        let entity = PendingSaleEntity(context: context)
        entity.id = sale.id.uuidString
        entity.invoiceNumber = sale.invoiceNumber
        entity.customerId = sale.customerId
        entity.customerName = sale.customerName
        entity.subtotal = NSDecimalNumber(decimal: sale.subtotal)
        entity.discountAmount = NSDecimalNumber(decimal: sale.discountAmount)
        entity.discountType = sale.discountType.rawValue
        entity.total = NSDecimalNumber(decimal: sale.total)
        entity.paymentMethod = sale.paymentMethod.rawValue
        entity.amountPaid = NSDecimalNumber(decimal: sale.amountPaid)
        entity.createdAt = sale.createdAt
        entity.salespersonId = sale.salespersonId
        entity.salespersonName = sale.salespersonName

        // Encode items as JSON
        if let itemsData = try? JSONEncoder().encode(sale.items) {
            entity.itemsJson = String(data: itemsData, encoding: .utf8)
        }

        save()
    }

    /// Fetch all pending sales
    func fetchPendingSales() -> [Sale] {
        let request: NSFetchRequest<PendingSaleEntity> = PendingSaleEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \PendingSaleEntity.createdAt, ascending: true)]

        do {
            let entities = try viewContext.fetch(request)
            return entities.compactMap { $0.toSale() }
        } catch {
            print("Failed to fetch pending sales: \(error)")
            return []
        }
    }

    /// Delete pending sale after sync
    func deletePendingSale(id: String) {
        let request: NSFetchRequest<PendingSaleEntity> = PendingSaleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id)

        do {
            let results = try viewContext.fetch(request)
            for entity in results {
                viewContext.delete(entity)
            }
            save()
        } catch {
            print("Failed to delete pending sale: \(error)")
        }
    }

    /// Count pending sales
    func countPendingSales() -> Int {
        let request: NSFetchRequest<PendingSaleEntity> = PendingSaleEntity.fetchRequest()

        do {
            return try viewContext.count(for: request)
        } catch {
            return 0
        }
    }
}

// MARK: - Category Operations
extension PersistenceController {

    /// Save categories from Zoho
    func saveCategories(_ categories: [ProductCategory]) {
        let context = newBackgroundContext()

        context.perform {
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: CategoryEntity.fetchRequest())
            _ = try? context.execute(deleteRequest)

            for category in categories {
                let entity = CategoryEntity(context: context)
                entity.id = category.id
                entity.name = category.name
            }

            self.saveBackground(context)
        }
    }

    /// Fetch all categories
    func fetchCategories() -> [ProductCategory] {
        let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \CategoryEntity.name, ascending: true)]

        do {
            let entities = try viewContext.fetch(request)
            return entities.map { ProductCategory(id: $0.id ?? "", name: $0.name ?? "") }
        } catch {
            return []
        }
    }
}

// MARK: - Clear All Data
extension PersistenceController {

    /// Clear all cached data (for logout)
    func clearAllData() {
        let context = newBackgroundContext()

        context.perform {
            let entityNames = ["ProductEntity", "CustomerEntity", "CategoryEntity", "PendingSaleEntity"]

            for entityName in entityNames {
                let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
                let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
                _ = try? context.execute(deleteRequest)
            }

            self.saveBackground(context)
        }
    }
}
