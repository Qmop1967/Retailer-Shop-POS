import Foundation
import FirebaseAuth
import Combine

// MARK: - Firebase Auth Service
/// Handles all Firebase Authentication operations
@MainActor
final class FirebaseAuthService: ObservableObject {
    static let shared = FirebaseAuthService()

    // MARK: - Published Properties
    @Published private(set) var currentUser: User?
    @Published private(set) var isAuthenticated = false
    @Published private(set) var isLoading = false
    @Published var error: AuthError?

    // MARK: - Private Properties
    private var authStateListener: AuthStateDidChangeListenerHandle?

    // MARK: - Auth Error Types
    enum AuthError: LocalizedError {
        case invalidCredentials
        case invalidEmail
        case userNotFound
        case userDisabled
        case networkError
        case tooManyRequests
        case weakPassword
        case emailAlreadyInUse
        case unknown(String)

        var errorDescription: String? {
            switch self {
            case .invalidCredentials:
                return "كلمة المرور غير صحيحة"
            case .invalidEmail:
                return "البريد الإلكتروني غير صالح"
            case .userNotFound:
                return "المستخدم غير موجود"
            case .userDisabled:
                return "هذا الحساب معطل"
            case .networkError:
                return "خطأ في الاتصال بالشبكة"
            case .tooManyRequests:
                return "محاولات كثيرة، حاول لاحقاً"
            case .weakPassword:
                return "كلمة المرور ضعيفة"
            case .emailAlreadyInUse:
                return "البريد الإلكتروني مستخدم بالفعل"
            case .unknown(let message):
                return "خطأ: \(message)"
            }
        }
    }

    // MARK: - Initialization
    private init() {
        setupAuthStateListener()
    }

    deinit {
        if let listener = authStateListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
    }

    // MARK: - Auth State Listener
    private func setupAuthStateListener() {
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
            }
        }
    }

    // MARK: - Current User Info
    var currentUserId: String? {
        currentUser?.uid
    }

    var currentUserEmail: String? {
        currentUser?.email
    }

    var currentUserDisplayName: String? {
        currentUser?.displayName ?? currentUser?.email?.components(separatedBy: "@").first
    }

    // MARK: - Login
    /// Sign in with email and password
    /// - Parameters:
    ///   - email: User's email address
    ///   - password: User's password
    /// - Returns: The authenticated user's UID
    @discardableResult
    func login(email: String, password: String) async throws -> String {
        guard !email.isEmpty else {
            throw AuthError.invalidEmail
        }

        guard !password.isEmpty else {
            throw AuthError.invalidCredentials
        }

        isLoading = true
        error = nil

        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)

            // Update last login in Firestore
            try? await FirestoreService.shared.updateSalespersonLastLogin(userId: result.user.uid)

            isLoading = false
            return result.user.uid
        } catch let nsError as NSError {
            isLoading = false
            let authError = mapFirebaseError(nsError)
            error = authError
            throw authError
        }
    }

    // MARK: - Logout
    /// Sign out the current user
    func logout() throws {
        do {
            try Auth.auth().signOut()
            error = nil
        } catch {
            throw AuthError.unknown(error.localizedDescription)
        }
    }

    // MARK: - Password Reset
    /// Send password reset email
    /// - Parameter email: User's email address
    func sendPasswordReset(to email: String) async throws {
        guard !email.isEmpty else {
            throw AuthError.invalidEmail
        }

        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
        } catch let nsError as NSError {
            throw mapFirebaseError(nsError)
        }
    }

    // MARK: - Update Display Name
    /// Update the current user's display name
    /// - Parameter name: New display name
    func updateDisplayName(_ name: String) async throws {
        guard let user = currentUser else {
            throw AuthError.userNotFound
        }

        let changeRequest = user.createProfileChangeRequest()
        changeRequest.displayName = name
        try await changeRequest.commitChanges()
    }

    // MARK: - Reload User
    /// Reload current user data from Firebase
    func reloadUser() async throws {
        try await currentUser?.reload()
    }

    // MARK: - Check Auth State
    /// Check if there's a valid authenticated session
    func checkAuthState() -> Bool {
        return Auth.auth().currentUser != nil
    }

    // MARK: - Get ID Token
    /// Get the current user's ID token for API authentication
    /// - Parameter forceRefresh: Force token refresh
    /// - Returns: ID token string
    func getIdToken(forceRefresh: Bool = false) async throws -> String {
        guard let user = currentUser else {
            throw AuthError.userNotFound
        }

        return try await user.getIDToken()
    }

    // MARK: - Error Mapping
    private func mapFirebaseError(_ error: NSError) -> AuthError {
        switch error.code {
        case AuthErrorCode.wrongPassword.rawValue,
             AuthErrorCode.invalidCredential.rawValue:
            return .invalidCredentials
        case AuthErrorCode.invalidEmail.rawValue:
            return .invalidEmail
        case AuthErrorCode.userNotFound.rawValue:
            return .userNotFound
        case AuthErrorCode.userDisabled.rawValue:
            return .userDisabled
        case AuthErrorCode.networkError.rawValue:
            return .networkError
        case AuthErrorCode.tooManyRequests.rawValue:
            return .tooManyRequests
        case AuthErrorCode.weakPassword.rawValue:
            return .weakPassword
        case AuthErrorCode.emailAlreadyInUse.rawValue:
            return .emailAlreadyInUse
        default:
            return .unknown(error.localizedDescription)
        }
    }

    // MARK: - Clear Error
    func clearError() {
        error = nil
    }
}

// MARK: - Salesperson Helper Extension
extension FirebaseAuthService {
    /// Create a Salesperson object from the current authenticated user
    func getCurrentSalesperson() -> Salesperson? {
        guard let user = currentUser else { return nil }

        return Salesperson(
            id: user.uid,
            email: user.email ?? "",
            name: user.displayName ?? user.email?.components(separatedBy: "@").first ?? "مستخدم",
            isActive: true,
            createdAt: user.metadata.creationDate ?? Date(),
            lastLoginAt: user.metadata.lastSignInDate
        )
    }
}
