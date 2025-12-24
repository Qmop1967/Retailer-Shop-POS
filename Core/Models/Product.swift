import Foundation

// MARK: - Product Model
/// Represents a product synced from Zoho Inventory
struct Product: Identifiable, Codable, Hashable {
    let id: String                  // Zoho Item ID
    var name: String                // Arabic name
    var nameEn: String?             // English name (optional)
    var sku: String
    var barcode: String?
    var categoryId: String
    var categoryName: String
    var price: Decimal              // Price in IQD
    var stockLevel: Int
    var imageUrl: String?
    var description: String?
    var unit: String?               // e.g., "piece", "kg"
    var isActive: Bool
    var lastSynced: Date

    // MARK: - Computed Properties

    var formattedPrice: String {
        return CurrencyFormatter.formatIQD(price)
    }

    var isInStock: Bool {
        return stockLevel > 0
    }

    var stockStatus: StockStatus {
        switch stockLevel {
        case 0:
            return .outOfStock
        case 1...5:
            return .lowStock
        default:
            return .inStock
        }
    }
}

// MARK: - Stock Status
enum StockStatus {
    case inStock
    case lowStock
    case outOfStock

    var arabicLabel: String {
        switch self {
        case .inStock: return "متوفر"
        case .lowStock: return "كمية قليلة"
        case .outOfStock: return "نفذ"
        }
    }

    var color: String {
        switch self {
        case .inStock: return "green"
        case .lowStock: return "orange"
        case .outOfStock: return "red"
        }
    }
}

// MARK: - Product Category
struct ProductCategory: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var nameEn: String?
    var parentId: String?
    var imageUrl: String?
    var productCount: Int

    init(id: String, name: String, nameEn: String? = nil, parentId: String? = nil, imageUrl: String? = nil, productCount: Int = 0) {
        self.id = id
        self.name = name
        self.nameEn = nameEn
        self.parentId = parentId
        self.imageUrl = imageUrl
        self.productCount = productCount
    }
}

// MARK: - Sample Data (for development)
extension Product {
    static let sample = Product(
        id: "item_001",
        name: "حليب المراعي كامل الدسم 1 لتر",
        nameEn: "Almarai Full Cream Milk 1L",
        sku: "MLK001",
        barcode: "6281007012345",
        categoryId: "cat_dairy",
        categoryName: "منتجات الألبان",
        price: 2500,
        stockLevel: 50,
        imageUrl: nil,
        description: "حليب طازج كامل الدسم",
        unit: "قطعة",
        isActive: true,
        lastSynced: Date()
    )

    static let samples: [Product] = [
        sample,
        Product(
            id: "item_002",
            name: "عصير المراعي برتقال 1 لتر",
            nameEn: "Almarai Orange Juice 1L",
            sku: "JCE001",
            barcode: "6281007012346",
            categoryId: "cat_beverages",
            categoryName: "المشروبات",
            price: 3000,
            stockLevel: 30,
            imageUrl: nil,
            description: nil,
            unit: "قطعة",
            isActive: true,
            lastSynced: Date()
        ),
        Product(
            id: "item_003",
            name: "أرز بسمتي أبو كاس 5 كيلو",
            nameEn: "Abu Kas Basmati Rice 5kg",
            sku: "RIC001",
            barcode: "6281007012347",
            categoryId: "cat_rice",
            categoryName: "الأرز",
            price: 15000,
            stockLevel: 3,
            imageUrl: nil,
            description: nil,
            unit: "كيس",
            isActive: true,
            lastSynced: Date()
        )
    ]
}
