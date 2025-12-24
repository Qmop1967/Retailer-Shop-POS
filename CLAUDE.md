# TSH Retail Dora - POS Application

## Project Overview

A Point of Sale (POS) iOS application for **TSH Retail Dora** shop in Baghdad, Iraq. The app enables 1-3 salespeople to record transactions on 2-3 devices with offline capability, syncing with Zoho Books & Inventory as the source of truth.

### Shop Details
| Field | Value |
|-------|-------|
| Shop Name | TSH Retail Dora |
| Arabic Name | تي اس اتش ريتيل الدورة |
| Phone | 009647718181100 |
| Address | Dora Area, Baghdad (بغداد - منطقة الدورة) |
| Logo Path | `/Users/khaleelal-mulla/General/ Projects/Retailer Shop POS /TSH LOGO` |

---

## Technology Stack

| Layer | Technology |
|-------|------------|
| **Platform** | iOS 16+ (iPhone + iPad) - Swift/SwiftUI |
| **Local Database** | Core Data (offline-first) |
| **Backend** | Firebase (Firestore, Auth) |
| **Data Source** | Zoho Books + Zoho Inventory API |
| **Image Recognition** | Google Cloud Vision API |
| **Barcode Scanning** | AVFoundation |
| **Printer** | POSbank Bluetooth (ESC/POS protocol) |
| **Distribution** | TestFlight (private) |

---

## Project Structure

```
TSHRetailPOS/
├── App/
│   ├── TSHRetailPOSApp.swift          # App entry point with @main
│   └── Info.plist                      # App configuration
├── Core/
│   ├── Models/
│   │   ├── Product.swift               # Product model from Zoho Inventory
│   │   ├── Customer.swift              # Customer model from Zoho Books
│   │   ├── Sale.swift                  # Sale/Invoice model with SaleItem
│   │   ├── Payment.swift               # Partial payment & Refund models
│   │   └── Salesperson.swift           # Salesperson & DailySummary models
│   ├── CoreData/
│   │   ├── TSHRetailPOS.xcdatamodeld   # Core Data model
│   │   ├── PersistenceController.swift # Core Data stack
│   │   └── CoreDataEntities.swift      # NSManagedObject subclasses
│   └── Extensions/
│       └── Color+TSH.swift             # TSH brand colors
├── Features/
│   ├── Auth/
│   │   ├── LoginView.swift             # Login screen (Arabic RTL)
│   │   └── AuthViewModel.swift         # Auth state management
│   ├── Dashboard/
│   │   ├── DashboardView.swift         # Main dashboard
│   │   └── DashboardViewModel.swift    # Dashboard logic
│   ├── Products/
│   │   ├── ProductListView.swift       # Product catalog
│   │   ├── ProductDetailView.swift     # Product details
│   │   ├── ProductViewModel.swift      # Product logic
│   │   └── ScannerView.swift           # Barcode scanner
│   ├── Sales/
│   │   ├── NewSaleView.swift           # New sale screen
│   │   ├── CartView.swift              # Shopping cart
│   │   ├── CheckoutView.swift          # Checkout flow
│   │   └── SaleViewModel.swift         # Sale logic
│   ├── Customers/
│   │   ├── CustomerListView.swift      # Customer list
│   │   ├── CustomerDetailView.swift    # Customer details
│   │   └── CustomerViewModel.swift     # Customer logic
│   ├── Receipts/
│   │   ├── ReceiptView.swift           # Receipt preview
│   │   └── ReceiptViewModel.swift      # Receipt logic
│   ├── Returns/
│   │   ├── ReturnsView.swift           # Returns/refunds
│   │   └── ReturnsViewModel.swift      # Returns logic
│   ├── Reports/
│   │   ├── DailySummaryView.swift      # Daily report
│   │   ├── SalesHistoryView.swift      # Sales history
│   │   └── ReportsViewModel.swift      # Reports logic
│   └── Settings/
│       ├── SettingsView.swift          # App settings
│       └── PrinterSettingsView.swift   # Printer config
├── Services/
│   ├── Zoho/
│   │   ├── ZohoAuthService.swift       # Zoho OAuth 2.0
│   │   ├── ZohoInventoryService.swift  # Products & stock
│   │   └── ZohoBooksService.swift      # Customers & invoices
│   ├── Firebase/
│   │   ├── FirebaseAuthService.swift   # Firebase Auth operations
│   │   └── FirestoreService.swift      # Firestore database
│   ├── Sync/
│   │   ├── SyncManager.swift           # Sync orchestration
│   │   └── OfflineQueueManager.swift   # Offline queue
│   ├── Printing/
│   │   ├── BluetoothPrinterManager.swift # Bluetooth connection
│   │   ├── ESCPOSCommands.swift        # ESC/POS protocol
│   │   └── ReceiptService.swift        # Receipt generation
│   └── Vision/
│       ├── BarcodeScannerService.swift # Barcode scanning
│       └── ProductVisionService.swift  # Google Lens feature
├── Utilities/
│   ├── NetworkMonitor.swift            # Connectivity monitoring
│   ├── KeychainManager.swift           # Secure storage
│   └── CurrencyFormatter.swift         # IQD formatting & Arabic dates
├── Resources/
│   ├── ar.lproj/
│   │   └── Localizable.strings         # Arabic translations
│   └── Assets.xcassets/                # App icons & images
└── Firebase/
    └── GoogleService-Info.plist        # Firebase config
```

---

## Firebase Configuration

### Project Details
- **Project Name**: TSH Retail POS
- **Console**: https://console.firebase.google.com/

### Test Account
| Field | Value |
|-------|-------|
| Email | `salesperson1@tshpos.test` |
| Password | `Test123456!` |
| UID | `pvApgfDY7fcyCwXqZsXhO6vF...` |

### Firestore Security Rules
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### Firestore Collections
```
/salespeople/{uid}
  - name: String
  - email: String
  - createdAt: Timestamp
  - lastLoginAt: Timestamp

/sales/{saleId}
  - salespersonId: String
  - customerId: String
  - total: Number
  - status: String
  - createdAt: Timestamp
  - zohoInvoiceId: String

/syncQueue/{queueId}
  - type: String (sale/payment/refund)
  - data: Map
  - status: String (pending/processing/completed/failed)
  - createdAt: Timestamp
```

---

## Zoho Integration

### Configuration
| Setting | Value |
|---------|-------|
| Business Location | TSH Retail Dora |
| Warehouse | Dora Store |
| Organization | misma273@gmail.com |

### OAuth Setup
- Client ID and Secret stored in `ZohoAuthService.swift`
- Tokens stored securely in Keychain
- Automatic token refresh

### API Endpoints Used

**Zoho Inventory:**
- `GET /items` - Fetch all products
- `GET /items/{item_id}` - Single product
- `GET /itemgroups` - Categories

**Zoho Books:**
- `GET /contacts` - Customers
- `GET /contacts/{contact_id}` - Customer with credit info
- `POST /invoices` - Create sale invoice
- `POST /customerpayments` - Record partial payment
- `POST /creditnotes` - Process refund

---

## Key Models

### Product
```swift
struct Product {
    let id: String              // Zoho Item ID
    var name: String            // Arabic name
    var nameEn: String?         // English name
    var sku: String
    var barcode: String?
    var categoryId: String
    var categoryName: String
    var price: Decimal          // IQD
    var stockLevel: Int
    var imageUrl: String?
    var description: String?
    var unit: String?
    var isActive: Bool
    var lastSynced: Date
}
```

### Customer
```swift
struct Customer {
    let id: String              // Zoho Contact ID
    var name: String
    var phone: String?
    var email: String?
    var address: String?
    var creditLimit: Decimal    // Maximum credit (IQD)
    var creditBalance: Decimal  // Outstanding balance (IQD)
    var isActive: Bool
    var notes: String?
    var lastSynced: Date
}
```

### Sale
```swift
struct Sale {
    let id: UUID
    var zohoInvoiceId: String?
    var invoiceNumber: String?
    var customerId: String
    var customerName: String
    var salespersonId: String
    var salespersonName: String
    var items: [SaleItem]
    var subtotal: Decimal
    var discountAmount: Decimal
    var discountType: DiscountType  // .fixed or .percentage
    var total: Decimal
    var paymentMethod: PaymentMethod // .cash or .credit
    var amountPaid: Decimal
    var status: SaleStatus
    var syncStatus: SyncStatus
    var createdAt: Date
    var syncedAt: Date?
}
```

---

## Brand Colors

Defined in `Color+TSH.swift`:

```swift
static let tshPrimary = Color(hex: "1E3A5F")      // Deep navy blue
static let tshSecondary = Color(hex: "2E5A8F")    // Medium blue
static let tshAccent = Color(hex: "E8B84A")       // Gold accent
static let tshBackground = Color(hex: "F5F7FA")   // Light gray
static let tshTextPrimary = Color(hex: "1A1A2E")  // Dark text
static let tshTextSecondary = Color(hex: "6B7280") // Gray text
static let tshSuccess = Color(hex: "10B981")      // Green
static let tshError = Color(hex: "EF4444")        // Red
static let tshWarning = Color(hex: "F59E0B")      // Orange
```

---

## Build & Run Instructions

### Prerequisites
- Xcode 15+
- iOS 16+ Simulator or device
- Firebase GoogleService-Info.plist configured
- Zoho API credentials

### Build Commands
```bash
# Navigate to project
cd "/Users/khaleelal-mulla/General/ Projects/Retailer Shop POS /TSHRetailPOS"

# Generate Xcode project (if using XcodeGen)
xcodegen generate

# Build for simulator
xcodebuild -project TSHRetailPOS.xcodeproj \
  -scheme TSHRetailPOS \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro,OS=18.5' \
  build

# Run in simulator
xcrun simctl boot "80008D57-995C-4C35-A107-21275C36410B"
xcrun simctl install booted ~/Library/Developer/Xcode/DerivedData/TSHRetailPOS-*/Build/Products/Debug-iphonesimulator/TSHRetailPOS.app
xcrun simctl launch booted com.tsh.retailpos
```

### Bundle Identifier
`com.tsh.retailpos`

---

## Implementation Status

### Completed ✅
- [x] Project structure setup
- [x] Core Data models & persistence
- [x] Firebase Auth integration
- [x] Firebase Firestore setup
- [x] Zoho OAuth authentication
- [x] Zoho Inventory service (products)
- [x] Zoho Books service (customers, invoices)
- [x] Login view with Arabic RTL
- [x] Dashboard with sales stats
- [x] Product list with search
- [x] Customer list with search
- [x] Barcode scanner (AVFoundation)
- [x] Google Vision product recognition
- [x] Bluetooth printer manager (ESC/POS)
- [x] Receipt service (generate & print)
- [x] Printer settings view
- [x] Sync manager
- [x] Network monitor
- [x] Currency formatter (IQD)
- [x] Arabic date formatter

### In Progress 🔄
- [ ] New sale flow (cart, checkout)
- [ ] Returns/refunds processing
- [ ] Daily reports
- [ ] Sales history

### Pending 📋
- [ ] Offline queue management
- [ ] Background sync
- [ ] WhatsApp receipt sharing
- [ ] TestFlight distribution

---

## Common Issues & Fixes

### 1. onChange iOS 17+ API
Use single-parameter closure for iOS 16 compatibility:
```swift
// ❌ iOS 17+ only
.onChange(of: value) { _, newValue in }

// ✅ iOS 16 compatible
.onChange(of: value) { newValue in }
```

### 2. Enum Equatable for associated values
Add `Equatable` conformance:
```swift
enum PrinterConnectionState: Equatable {
    case connected
    case error(String)  // Has associated value
}
```

### 3. Firebase getIDToken API
```swift
// ❌ Old API
try await user.getIDToken(forcingRefresh: true)

// ✅ Current API
try await user.getIDToken()
```

### 4. Firestore PersistentCacheSettings
```swift
// ❌ Wrong type
PersistentCacheSettings(sizeBytes: 100 * 1024 * 1024)

// ✅ Correct type
PersistentCacheSettings(sizeBytes: NSNumber(value: 100 * 1024 * 1024))
```

---

## Debug Mode Features

In `DEBUG` builds, the login screen pre-fills test credentials:
```swift
#if DEBUG
@State private var email = "salesperson1@tshpos.test"
@State private var password = "Test123456!"
#else
@State private var email = ""
@State private var password = ""
#endif
```

---

## Arabic UI Notes

- All views use `.environment(\.layoutDirection, .rightToLeft)`
- Text alignment: `.multilineTextAlignment(.trailing)`
- Navigation: Right-to-left flow
- Date format: Arabic numerals via `ArabicDateFormatter`
- Currency: IQD with Arabic formatting

---

## Printer Integration

### POSbank Bluetooth Printer
- Protocol: ESC/POS
- Paper width: 58mm (32 characters)
- Connection: CoreBluetooth
- Receipt format: Arabic RTL

### Receipt Types
1. **Sale Receipt** - Invoice with items, totals, payment
2. **Payment Receipt** - Partial payment confirmation
3. **Return Receipt** - Refund documentation
4. **Test Receipt** - Printer connectivity test

---

## Contact & Resources

- **Firebase Console**: https://console.firebase.google.com/
- **Zoho API Docs**: https://www.zoho.com/inventory/api/
- **Zoho Books API**: https://www.zoho.com/books/api/

---

*Last updated: December 24, 2024*
