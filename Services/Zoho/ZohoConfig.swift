import Foundation

// MARK: - Zoho Configuration
/// Configuration constants for Zoho API integration
/// TSH Retail Dora POS - Zoho Books & Inventory
enum ZohoConfig {
    // MARK: - OAuth Credentials
    static let clientId = "1000.NZTUETVGN3R6N9D3MM41FTWT7TEBHU"
    static let clientSecret = "89eedf3e5525d0f9c2372f7f6340b98e5a7fde7db9"
    static let organizationId = "748369814"

    // MARK: - Redirect URI
    /// Web redirect URI for OAuth callback
    static let redirectUri = "https://books.zoho.com"

    // MARK: - API Base URLs
    /// Zoho uses regional domains - .com for US, check your Zoho region
    static let accountsBaseUrl = "https://accounts.zoho.com"
    static let booksBaseUrl = "https://www.zohoapis.com/books/v3"
    static let inventoryBaseUrl = "https://www.zohoapis.com/inventory/v1"

    // MARK: - OAuth Endpoints
    static let authorizationUrl = "\(accountsBaseUrl)/oauth/v2/auth"
    static let tokenUrl = "\(accountsBaseUrl)/oauth/v2/token"
    static let revokeUrl = "\(accountsBaseUrl)/oauth/v2/token/revoke"

    // MARK: - OAuth Scopes
    /// Required scopes for POS operations
    static let scopes = [
        "ZohoBooks.fullaccess.all",
        "ZohoInventory.fullaccess.all"
    ].joined(separator: ",")

    // MARK: - Business Configuration
    /// TSH Retail Dora specific settings
    enum Business {
        static let locationName = "TSH Retail Dora"
        static let warehouseName = "Dora Store"
        static let salespersonEmail = "misma273@gmail.com"
    }

    // MARK: - Keychain Keys
    enum KeychainKeys {
        static let accessToken = "zoho_access_token"
        static let refreshToken = "zoho_refresh_token"
        static let tokenExpiry = "zoho_token_expiry"
    }

    // MARK: - Build Authorization URL
    static func buildAuthorizationUrl(state: String) -> URL? {
        var components = URLComponents(string: authorizationUrl)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectUri),
            URLQueryItem(name: "scope", value: scopes),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent"),
            URLQueryItem(name: "state", value: state)
        ]
        return components?.url
    }
}

// MARK: - Zoho Error Types
enum ZohoError: Error, LocalizedError {
    case invalidCredentials
    case tokenExpired
    case refreshFailed
    case networkError(Error)
    case apiError(code: Int, message: String)
    case decodingError(Error)
    case noData
    case unauthorized
    case rateLimited
    case serverError

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "بيانات الاعتماد غير صالحة"
        case .tokenExpired:
            return "انتهت صلاحية الجلسة"
        case .refreshFailed:
            return "فشل تحديث الجلسة"
        case .networkError(let error):
            return "خطأ في الشبكة: \(error.localizedDescription)"
        case .apiError(_, let message):
            return message
        case .decodingError:
            return "خطأ في معالجة البيانات"
        case .noData:
            return "لا توجد بيانات"
        case .unauthorized:
            return "غير مصرح"
        case .rateLimited:
            return "تجاوز الحد المسموح من الطلبات"
        case .serverError:
            return "خطأ في الخادم"
        }
    }
}

// MARK: - Zoho API Response Wrapper
struct ZohoResponse<T: Decodable>: Decodable {
    let code: Int
    let message: String
    let data: T?

    enum CodingKeys: String, CodingKey {
        case code
        case message
        case data
    }
}

// MARK: - Zoho Token Response
struct ZohoTokenResponse: Decodable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int
    let tokenType: String
    let scope: String?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case tokenType = "token_type"
        case scope
    }
}
