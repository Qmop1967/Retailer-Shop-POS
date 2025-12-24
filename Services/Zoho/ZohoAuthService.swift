import Foundation
import AuthenticationServices
import KeychainAccess
import UIKit

// MARK: - Zoho Auth Service
/// Handles OAuth 2.0 authentication with Zoho APIs
@MainActor
final class ZohoAuthService: NSObject, ObservableObject {
    static let shared = ZohoAuthService()

    // MARK: - Published Properties
    @Published var isAuthenticated = false
    @Published var isAuthenticating = false
    @Published var authError: String?
    @Published var showCodeEntry = false
    @Published var authorizationUrl: URL?

    // MARK: - Private Properties
    private let keychain = Keychain(service: "com.tsh.retailpos.zoho")
    private var authState: String = ""

    // MARK: - Token Properties
    private(set) var accessToken: String? {
        get { try? keychain.get(ZohoConfig.KeychainKeys.accessToken) }
        set {
            if let value = newValue {
                try? keychain.set(value, key: ZohoConfig.KeychainKeys.accessToken)
            } else {
                try? keychain.remove(ZohoConfig.KeychainKeys.accessToken)
            }
        }
    }

    private(set) var refreshToken: String? {
        get { try? keychain.get(ZohoConfig.KeychainKeys.refreshToken) }
        set {
            if let value = newValue {
                try? keychain.set(value, key: ZohoConfig.KeychainKeys.refreshToken)
            } else {
                try? keychain.remove(ZohoConfig.KeychainKeys.refreshToken)
            }
        }
    }

    private var tokenExpiry: Date? {
        get {
            guard let expiryString = try? keychain.get(ZohoConfig.KeychainKeys.tokenExpiry),
                  let interval = TimeInterval(expiryString) else { return nil }
            return Date(timeIntervalSince1970: interval)
        }
        set {
            if let date = newValue {
                try? keychain.set(String(date.timeIntervalSince1970), key: ZohoConfig.KeychainKeys.tokenExpiry)
            } else {
                try? keychain.remove(ZohoConfig.KeychainKeys.tokenExpiry)
            }
        }
    }

    // MARK: - Initialization
    private override init() {
        super.init()
        checkAuthStatus()
    }

    // MARK: - Check Auth Status
    func checkAuthStatus() {
        isAuthenticated = accessToken != nil && refreshToken != nil
    }

    // MARK: - Start OAuth Flow
    /// Opens Safari for OAuth authorization
    func startOAuthFlow() {
        isAuthenticating = true
        authError = nil

        // Generate random state for CSRF protection
        authState = UUID().uuidString

        guard let authUrl = ZohoConfig.buildAuthorizationUrl(state: authState) else {
            isAuthenticating = false
            authError = "فشل إنشاء رابط التفويض"
            return
        }

        // Store the URL for display
        authorizationUrl = authUrl

        // Open in Safari
        UIApplication.shared.open(authUrl) { success in
            if !success {
                Task { @MainActor in
                    self.isAuthenticating = false
                    self.authError = "فشل فتح المتصفح"
                }
            } else {
                Task { @MainActor in
                    // Show code entry after opening Safari
                    self.showCodeEntry = true
                }
            }
        }
    }

    // MARK: - Complete OAuth with Code
    /// Exchanges the authorization code for tokens
    func completeOAuthWithCode(_ code: String) async throws {
        isAuthenticating = true
        authError = nil

        do {
            try await exchangeCodeForTokens(code: code)
            isAuthenticated = true
            showCodeEntry = false
            isAuthenticating = false
        } catch {
            isAuthenticating = false
            authError = error.localizedDescription
            throw error
        }
    }

    // MARK: - Exchange Code for Tokens
    private func exchangeCodeForTokens(code: String) async throws {
        let url = URL(string: ZohoConfig.tokenUrl)!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let params = [
            "grant_type": "authorization_code",
            "client_id": ZohoConfig.clientId,
            "client_secret": ZohoConfig.clientSecret,
            "redirect_uri": ZohoConfig.redirectUri,
            "code": code
        ]

        request.httpBody = params
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
            .joined(separator: "&")
            .data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ZohoError.networkError(NSError(domain: "", code: -1))
        }

        guard httpResponse.statusCode == 200 else {
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorMessage = errorJson["error"] as? String {
                throw ZohoError.apiError(code: httpResponse.statusCode, message: errorMessage)
            }
            throw ZohoError.apiError(code: httpResponse.statusCode, message: "Token exchange failed")
        }

        let tokenResponse = try JSONDecoder().decode(ZohoTokenResponse.self, from: data)

        // Store tokens
        accessToken = tokenResponse.accessToken
        if let refresh = tokenResponse.refreshToken {
            refreshToken = refresh
        }
        tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn))
        isAuthenticated = true
    }

    // MARK: - Refresh Access Token
    func refreshAccessToken() async throws {
        guard let refresh = refreshToken else {
            throw ZohoError.tokenExpired
        }

        let url = URL(string: ZohoConfig.tokenUrl)!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let params = [
            "grant_type": "refresh_token",
            "client_id": ZohoConfig.clientId,
            "client_secret": ZohoConfig.clientSecret,
            "refresh_token": refresh
        ]

        request.httpBody = params
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
            .joined(separator: "&")
            .data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            // Refresh failed - need to re-authenticate
            await logout()
            throw ZohoError.refreshFailed
        }

        let tokenResponse = try JSONDecoder().decode(ZohoTokenResponse.self, from: data)

        accessToken = tokenResponse.accessToken
        tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn))
    }

    // MARK: - Get Valid Access Token
    /// Returns a valid access token, refreshing if necessary
    func getValidAccessToken() async throws -> String {
        // Check if token exists
        guard let token = accessToken else {
            throw ZohoError.unauthorized
        }

        // Check if token is expired or about to expire (within 5 minutes)
        if let expiry = tokenExpiry, Date() > expiry.addingTimeInterval(-300) {
            try await refreshAccessToken()
            guard let newToken = accessToken else {
                throw ZohoError.refreshFailed
            }
            return newToken
        }

        return token
    }

    // MARK: - Logout
    func logout() async {
        // Revoke token if possible
        if let token = accessToken {
            await revokeToken(token)
        }

        // Clear stored credentials
        accessToken = nil
        refreshToken = nil
        tokenExpiry = nil
        isAuthenticated = false
        showCodeEntry = false
    }

    // MARK: - Revoke Token
    private func revokeToken(_ token: String) async {
        let url = URL(string: ZohoConfig.revokeUrl)!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let params = ["token": token]
        request.httpBody = params
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "&")
            .data(using: .utf8)

        _ = try? await URLSession.shared.data(for: request)
    }

    // MARK: - Cancel Auth
    func cancelAuth() {
        isAuthenticating = false
        showCodeEntry = false
        authError = nil
    }

    // MARK: - Extract Code from URL
    /// Helper to extract authorization code from a pasted URL
    static func extractCode(from urlString: String) -> String? {
        // Handle both full URL and just the code
        if urlString.contains("code=") {
            guard let url = URL(string: urlString),
                  let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
                return nil
            }
            return code
        } else {
            // Assume it's just the code
            let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
    }
}
