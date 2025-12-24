import Foundation
import Combine
import Network

// MARK: - Sync Manager
/// Manages offline-first data synchronization between local storage, Firebase, and Zoho
@MainActor
final class SyncManager: ObservableObject {
    static let shared = SyncManager()

    // MARK: - Published Properties
    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var pendingItemsCount = 0
    @Published var syncError: String?
    @Published var syncProgress: Double = 0
    @Published var syncStatus: String = ""

    // MARK: - Services
    private let networkMonitor = NetworkMonitor.shared
    private let zohoAuth = ZohoAuthService.shared
    private let zohoInventory = ZohoInventoryService.shared
    private let zohoBooks = ZohoBooksService.shared

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Pending Items (stored in UserDefaults for simplicity, should use Core Data in production)
    private var pendingSales: [Sale] = []
    private var pendingPayments: [Payment] = []
    private var pendingRefunds: [Refund] = []

    // MARK: - Cached Data
    @Published var cachedProducts: [Product] = []
    @Published var cachedCustomers: [Customer] = []
    @Published var cachedCategories: [ProductCategory] = []

    // MARK: - Initialization
    private init() {
        loadLastSyncDate()
        setupNetworkMonitoring()
        loadPendingItems()
    }

    // MARK: - Load Last Sync Date
    private func loadLastSyncDate() {
        lastSyncDate = UserDefaults.standard.object(forKey: "lastSyncDate") as? Date
    }

    // MARK: - Network Monitoring
    private func setupNetworkMonitoring() {
        networkMonitor.$isConnected
            .removeDuplicates()
            .sink { [weak self] isConnected in
                if isConnected {
                    Task {
                        await self?.syncPendingItems()
                    }
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Load Pending Items
    private func loadPendingItems() {
        // TODO: Load from Core Data
        updatePendingCount()
    }

    private func updatePendingCount() {
        pendingItemsCount = pendingSales.count + pendingPayments.count + pendingRefunds.count
    }

    // MARK: - Sync All
    /// Performs a full sync with Zoho and Firebase
    func syncAll() async {
        guard networkMonitor.isConnected else {
            syncError = "لا يوجد اتصال بالإنترنت"
            return
        }

        guard zohoAuth.isAuthenticated else {
            syncError = "يرجى ربط حساب Zoho أولاً"
            return
        }

        guard !isSyncing else { return }

        isSyncing = true
        syncError = nil
        syncProgress = 0
        syncStatus = "جاري بدء المزامنة..."

        do {
            // Step 1: Sync pending items to Zoho (20%)
            syncStatus = "جاري رفع المعاملات المعلقة..."
            await syncPendingItems()
            syncProgress = 0.2

            // Step 2: Fetch categories from Zoho Inventory (30%)
            syncStatus = "جاري تحميل الفئات..."
            try await fetchCategories()
            syncProgress = 0.3

            // Step 3: Fetch products from Zoho Inventory (50%)
            syncStatus = "جاري تحميل المنتجات..."
            try await fetchProducts()
            syncProgress = 0.5

            // Step 4: Fetch customers from Zoho Books (70%)
            syncStatus = "جاري تحميل العملاء..."
            try await fetchCustomers()
            syncProgress = 0.7

            // Step 5: Fetch stock levels for Dora Store (90%)
            syncStatus = "جاري تحديث المخزون..."
            try await updateStockLevels()
            syncProgress = 0.9

            // Step 6: Save sync date (100%)
            lastSyncDate = Date()
            UserDefaults.standard.set(lastSyncDate, forKey: "lastSyncDate")
            syncProgress = 1.0
            syncStatus = "تمت المزامنة بنجاح"

            isSyncing = false
        } catch {
            syncError = mapSyncError(error)
            syncStatus = "فشلت المزامنة"
            isSyncing = false
        }
    }

    // MARK: - Fetch Categories
    private func fetchCategories() async throws {
        cachedCategories = try await zohoInventory.fetchCategories()
        // TODO: Save to Core Data
    }

    // MARK: - Fetch Products
    private func fetchProducts() async throws {
        var allProducts: [Product] = []
        var page = 1
        var hasMore = true

        while hasMore {
            let products = try await zohoInventory.fetchAllItems(page: page, perPage: 200)
            allProducts.append(contentsOf: products)

            if products.count < 200 {
                hasMore = false
            } else {
                page += 1
            }

            // Update progress incrementally
            syncProgress = 0.3 + (Double(page) / 10.0) * 0.2 // 30% to 50%
        }

        cachedProducts = allProducts
        // TODO: Save to Core Data
    }

    // MARK: - Fetch Customers
    private func fetchCustomers() async throws {
        var allCustomers: [Customer] = []
        var page = 1
        var hasMore = true

        while hasMore {
            let customers = try await zohoBooks.fetchAllCustomers(page: page, perPage: 200)
            allCustomers.append(contentsOf: customers)

            if customers.count < 200 {
                hasMore = false
            } else {
                page += 1
            }

            syncProgress = 0.5 + (Double(page) / 10.0) * 0.2 // 50% to 70%
        }

        cachedCustomers = allCustomers
        // TODO: Save to Core Data
    }

    // MARK: - Update Stock Levels
    private func updateStockLevels() async throws {
        let stockLevels = try await zohoInventory.fetchStockForWarehouse(warehouseName: ZohoConfig.Business.warehouseName)

        // Update cached products with stock levels
        cachedProducts = cachedProducts.map { product in
            var updated = product
            if let stock = stockLevels[product.id] {
                updated = Product(
                    id: product.id,
                    name: product.name,
                    nameEn: product.nameEn,
                    sku: product.sku,
                    barcode: product.barcode,
                    categoryId: product.categoryId,
                    categoryName: product.categoryName,
                    price: product.price,
                    stockLevel: stock,
                    imageUrl: product.imageUrl,
                    description: product.description,
                    unit: product.unit,
                    isActive: product.isActive,
                    lastSynced: Date()
                )
            }
            return updated
        }
        // TODO: Update Core Data
    }

    // MARK: - Sync Pending Items
    func syncPendingItems() async {
        guard networkMonitor.isConnected && zohoAuth.isAuthenticated else { return }

        // Sync pending sales
        for sale in pendingSales {
            do {
                let invoiceId = try await zohoBooks.createInvoice(sale: sale)
                print("Sale synced to Zoho: \(invoiceId)")
                removePendingSale(sale)
            } catch {
                print("Failed to sync sale: \(error)")
                // Keep in queue for retry
            }
        }

        // Sync pending payments
        for payment in pendingPayments {
            do {
                let paymentId = try await zohoBooks.recordPayment(
                    amount: payment.amount,
                    customerId: payment.customerId,
                    notes: payment.notes
                )
                print("Payment synced to Zoho: \(paymentId)")
                removePendingPayment(payment)
            } catch {
                print("Failed to sync payment: \(error)")
            }
        }

        // Sync pending refunds
        for refund in pendingRefunds {
            do {
                let creditNoteId = try await zohoBooks.createCreditNote(refund: refund)
                print("Refund synced to Zoho: \(creditNoteId)")
                removePendingRefund(refund)
            } catch {
                print("Failed to sync refund: \(error)")
            }
        }

        updatePendingCount()
    }

    // MARK: - Add Pending Items
    func addPendingSale(_ sale: Sale) {
        pendingSales.append(sale)
        savePendingItems()
        updatePendingCount()

        // Try immediate sync if online
        if networkMonitor.isConnected && zohoAuth.isAuthenticated {
            Task {
                await syncPendingItems()
            }
        }
    }

    func addPendingPayment(_ payment: Payment) {
        pendingPayments.append(payment)
        savePendingItems()
        updatePendingCount()

        if networkMonitor.isConnected && zohoAuth.isAuthenticated {
            Task {
                await syncPendingItems()
            }
        }
    }

    func addPendingRefund(_ refund: Refund) {
        pendingRefunds.append(refund)
        savePendingItems()
        updatePendingCount()

        if networkMonitor.isConnected && zohoAuth.isAuthenticated {
            Task {
                await syncPendingItems()
            }
        }
    }

    // MARK: - Remove Pending Items
    private func removePendingSale(_ sale: Sale) {
        pendingSales.removeAll { $0.id == sale.id }
        savePendingItems()
    }

    private func removePendingPayment(_ payment: Payment) {
        pendingPayments.removeAll { $0.id == payment.id }
        savePendingItems()
    }

    private func removePendingRefund(_ refund: Refund) {
        pendingRefunds.removeAll { $0.id == refund.id }
        savePendingItems()
    }

    // MARK: - Save Pending Items
    private func savePendingItems() {
        // TODO: Save to Core Data for persistence
    }

    // MARK: - Get Product by ID
    func getProduct(id: String) -> Product? {
        return cachedProducts.first { $0.id == id }
    }

    // MARK: - Get Product by Barcode
    func getProductByBarcode(_ barcode: String) -> Product? {
        return cachedProducts.first { $0.barcode == barcode }
    }

    // MARK: - Get Customer by ID
    func getCustomer(id: String) -> Customer? {
        return cachedCustomers.first { $0.id == id }
    }

    // MARK: - Search Products
    func searchProducts(query: String) -> [Product] {
        guard !query.isEmpty else { return cachedProducts }

        return cachedProducts.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.sku.localizedCaseInsensitiveContains(query) ||
            ($0.barcode?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    // MARK: - Search Customers
    func searchCustomers(query: String) -> [Customer] {
        guard !query.isEmpty else { return cachedCustomers }

        return cachedCustomers.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            ($0.phone?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    // MARK: - Error Mapping
    private func mapSyncError(_ error: Error) -> String {
        if let zohoError = error as? ZohoError {
            return zohoError.localizedDescription
        }
        return "خطأ في المزامنة: \(error.localizedDescription)"
    }
}
