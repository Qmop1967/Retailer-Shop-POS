import Foundation

// MARK: - Zoho Inventory Service
/// Handles all Zoho Inventory API operations
/// Fetches products, categories, and stock levels from Zoho Inventory
final class ZohoInventoryService {
    static let shared = ZohoInventoryService()

    private let authService = ZohoAuthService.shared
    private let baseUrl = ZohoConfig.inventoryBaseUrl
    private let organizationId = ZohoConfig.organizationId

    private init() {}

    // MARK: - Generic API Request
    private func makeRequest<T: Decodable>(
        endpoint: String,
        method: String = "GET",
        queryParams: [String: String]? = nil,
        body: [String: Any]? = nil
    ) async throws -> T {
        let token = try await authService.getValidAccessToken()

        var urlString = "\(baseUrl)\(endpoint)?organization_id=\(organizationId)"

        if let params = queryParams {
            for (key, value) in params {
                urlString += "&\(key)=\(value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value)"
            }
        }

        guard let url = URL(string: urlString) else {
            throw ZohoError.apiError(code: -1, message: "Invalid URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Zoho-oauthtoken \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let body = body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ZohoError.networkError(NSError(domain: "", code: -1))
        }

        switch httpResponse.statusCode {
        case 200...299:
            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                print("Decoding error: \(error)")
                throw ZohoError.decodingError(error)
            }
        case 401:
            throw ZohoError.unauthorized
        case 429:
            throw ZohoError.rateLimited
        case 500...599:
            throw ZohoError.serverError
        default:
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let message = errorJson["message"] as? String {
                throw ZohoError.apiError(code: httpResponse.statusCode, message: message)
            }
            throw ZohoError.apiError(code: httpResponse.statusCode, message: "Unknown error")
        }
    }

    // MARK: - Fetch All Items (Products)
    /// Fetches all active items from Zoho Inventory
    func fetchAllItems(page: Int = 1, perPage: Int = 200) async throws -> [Product] {
        let response: ZohoItemsResponse = try await makeRequest(
            endpoint: "/items",
            queryParams: [
                "page": String(page),
                "per_page": String(perPage),
                "filter_by": "Status.Active"
            ]
        )

        return response.items.map { item in
            Product(
                id: item.itemId,
                name: item.name,
                nameEn: item.name, // Zoho may not have Arabic names
                sku: item.sku ?? "",
                barcode: item.ean ?? item.upc,
                categoryId: item.categoryId ?? "",
                categoryName: item.categoryName ?? "غير مصنف",
                price: Decimal(item.rate),
                stockLevel: Int(item.actualAvailableStock ?? item.stockOnHand ?? 0),
                imageUrl: item.imageUrl,
                description: item.description,
                unit: item.unit,
                isActive: item.status == "active",
                lastSynced: Date()
            )
        }
    }

    // MARK: - Fetch Item by ID
    func fetchItem(itemId: String) async throws -> Product {
        let response: ZohoItemDetailResponse = try await makeRequest(
            endpoint: "/items/\(itemId)"
        )

        let item = response.item
        return Product(
            id: item.itemId,
            name: item.name,
            nameEn: item.name,
            sku: item.sku ?? "",
            barcode: item.ean ?? item.upc,
            categoryId: item.categoryId ?? "",
            categoryName: item.categoryName ?? "غير مصنف",
            price: Decimal(item.rate),
            stockLevel: Int(item.actualAvailableStock ?? item.stockOnHand ?? 0),
            imageUrl: item.imageUrl,
            description: item.description,
            unit: item.unit,
            isActive: item.status == "active",
            lastSynced: Date()
        )
    }

    // MARK: - Fetch Item by Barcode
    func fetchItemByBarcode(_ barcode: String) async throws -> Product? {
        let response: ZohoItemsResponse = try await makeRequest(
            endpoint: "/items",
            queryParams: ["ean": barcode]
        )

        guard let item = response.items.first else {
            // Try UPC if EAN not found
            let upcResponse: ZohoItemsResponse = try await makeRequest(
                endpoint: "/items",
                queryParams: ["upc": barcode]
            )
            guard let upcItem = upcResponse.items.first else {
                return nil
            }
            return convertToProduct(upcItem)
        }

        return convertToProduct(item)
    }

    // MARK: - Fetch Categories
    func fetchCategories() async throws -> [ProductCategory] {
        let response: ZohoCategoriesResponse = try await makeRequest(
            endpoint: "/categories"
        )

        return response.categories.map { category in
            ProductCategory(
                id: category.categoryId,
                name: category.categoryName,
                nameEn: category.categoryName,
                parentId: nil,
                imageUrl: nil,
                productCount: 0
            )
        }
    }

    // MARK: - Fetch Warehouses
    func fetchWarehouses() async throws -> [ZohoWarehouse] {
        let response: ZohoWarehousesResponse = try await makeRequest(
            endpoint: "/warehouses"
        )
        return response.warehouses
    }

    // MARK: - Fetch Stock for Warehouse
    /// Fetches stock levels for a specific warehouse (Dora Store)
    func fetchStockForWarehouse(warehouseName: String = ZohoConfig.Business.warehouseName) async throws -> [String: Int] {
        // First get warehouse ID
        let warehouses = try await fetchWarehouses()
        guard let warehouse = warehouses.first(where: { $0.warehouseName == warehouseName }) else {
            throw ZohoError.apiError(code: 404, message: "Warehouse not found: \(warehouseName)")
        }

        // Fetch items with warehouse stock
        let response: ZohoItemsResponse = try await makeRequest(
            endpoint: "/items",
            queryParams: ["warehouse_id": warehouse.warehouseId]
        )

        var stockLevels: [String: Int] = [:]
        for item in response.items {
            // Find stock for this specific warehouse
            if let warehouseStock = item.warehouses?.first(where: { $0.warehouseId == warehouse.warehouseId }) {
                stockLevels[item.itemId] = Int(warehouseStock.warehouseActualAvailableStock ?? warehouseStock.warehouseStockOnHand ?? 0)
            } else {
                stockLevels[item.itemId] = Int(item.actualAvailableStock ?? item.stockOnHand ?? 0)
            }
        }

        return stockLevels
    }

    // MARK: - Helper: Convert to Product
    private func convertToProduct(_ item: ZohoItem) -> Product {
        Product(
            id: item.itemId,
            name: item.name,
            nameEn: item.name,
            sku: item.sku ?? "",
            barcode: item.ean ?? item.upc,
            categoryId: item.categoryId ?? "",
            categoryName: item.categoryName ?? "غير مصنف",
            price: Decimal(item.rate),
            stockLevel: Int(item.actualAvailableStock ?? item.stockOnHand ?? 0),
            imageUrl: item.imageUrl,
            description: item.description,
            unit: item.unit,
            isActive: item.status == "active",
            lastSynced: Date()
        )
    }
}

// MARK: - Zoho Inventory API Models

struct ZohoItemsResponse: Decodable {
    let code: Int
    let message: String
    let items: [ZohoItem]

    enum CodingKeys: String, CodingKey {
        case code
        case message
        case items
    }
}

struct ZohoItemDetailResponse: Decodable {
    let code: Int
    let message: String
    let item: ZohoItem
}

struct ZohoItem: Decodable {
    let itemId: String
    let name: String
    let sku: String?
    let ean: String?
    let upc: String?
    let description: String?
    let rate: Double
    let unit: String?
    let status: String
    let categoryId: String?
    let categoryName: String?
    let imageUrl: String?
    let stockOnHand: Double?
    let actualAvailableStock: Double?
    let warehouses: [ZohoItemWarehouse]?

    enum CodingKeys: String, CodingKey {
        case itemId = "item_id"
        case name
        case sku
        case ean
        case upc
        case description
        case rate
        case unit
        case status
        case categoryId = "category_id"
        case categoryName = "category_name"
        case imageUrl = "image_url"
        case stockOnHand = "stock_on_hand"
        case actualAvailableStock = "actual_available_stock"
        case warehouses
    }
}

struct ZohoItemWarehouse: Decodable {
    let warehouseId: String
    let warehouseName: String
    let warehouseStockOnHand: Double?
    let warehouseActualAvailableStock: Double?

    enum CodingKeys: String, CodingKey {
        case warehouseId = "warehouse_id"
        case warehouseName = "warehouse_name"
        case warehouseStockOnHand = "warehouse_stock_on_hand"
        case warehouseActualAvailableStock = "warehouse_actual_available_stock"
    }
}

struct ZohoCategoriesResponse: Decodable {
    let code: Int
    let message: String
    let categories: [ZohoCategory]
}

struct ZohoCategory: Decodable {
    let categoryId: String
    let categoryName: String

    enum CodingKeys: String, CodingKey {
        case categoryId = "category_id"
        case categoryName = "category_name"
    }
}

struct ZohoWarehousesResponse: Decodable {
    let code: Int
    let message: String
    let warehouses: [ZohoWarehouse]
}

struct ZohoWarehouse: Decodable {
    let warehouseId: String
    let warehouseName: String
    let address: String?
    let city: String?
    let isActive: Bool

    enum CodingKeys: String, CodingKey {
        case warehouseId = "warehouse_id"
        case warehouseName = "warehouse_name"
        case address
        case city
        case isActive = "is_active"
    }
}
