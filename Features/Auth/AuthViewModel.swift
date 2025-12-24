import Foundation
import Combine

// MARK: - Auth View Model
/// Manages authentication state for the UI layer
@MainActor
final class AuthViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var currentUser: Salesperson?

    // MARK: - Dependencies
    private let authService = FirebaseAuthService.shared

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization
    init() {
        setupBindings()
    }

    // MARK: - Setup Bindings
    private func setupBindings() {
        // Observe auth state changes from the service
        authService.$isAuthenticated
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isAuth in
                self?.isAuthenticated = isAuth
                if isAuth {
                    self?.currentUser = self?.authService.getCurrentSalesperson()
                } else {
                    self?.currentUser = nil
                }
            }
            .store(in: &cancellables)

        // Observe loading state
        authService.$isLoading
            .receive(on: DispatchQueue.main)
            .assign(to: &$isLoading)

        // Observe errors
        authService.$error
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                self?.errorMessage = error?.errorDescription
            }
            .store(in: &cancellables)

        // Initial state check
        if authService.checkAuthState() {
            isAuthenticated = true
            currentUser = authService.getCurrentSalesperson()
        }
    }

    // MARK: - Login
    /// Authenticate user with email and password
    /// - Parameters:
    ///   - email: User's email address
    ///   - password: User's password
    func login(email: String, password: String) async {
        // Validate input
        guard !email.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "يرجى إدخال البريد الإلكتروني"
            return
        }

        guard !password.isEmpty else {
            errorMessage = "يرجى إدخال كلمة المرور"
            return
        }

        // Clear previous error
        errorMessage = nil

        do {
            _ = try await authService.login(
                email: email.trimmingCharacters(in: .whitespaces),
                password: password
            )

            // Update current user after successful login
            currentUser = authService.getCurrentSalesperson()

        } catch let error as FirebaseAuthService.AuthError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = "فشل تسجيل الدخول: \(error.localizedDescription)"
        }
    }

    // MARK: - Logout
    /// Sign out the current user
    func logout() {
        do {
            try authService.logout()
            currentUser = nil
            errorMessage = nil
        } catch {
            errorMessage = "فشل تسجيل الخروج"
        }
    }

    // MARK: - Password Reset
    /// Send password reset email
    /// - Parameter email: User's email address
    func sendPasswordReset(email: String) async {
        guard !email.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "يرجى إدخال البريد الإلكتروني"
            return
        }

        do {
            try await authService.sendPasswordReset(
                to: email.trimmingCharacters(in: .whitespaces)
            )
            // Show success message (not an error)
            errorMessage = nil
        } catch let error as FirebaseAuthService.AuthError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = "فشل إرسال رابط إعادة تعيين كلمة المرور"
        }
    }

    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
        authService.clearError()
    }

    // MARK: - Current User ID
    var currentUserId: String {
        authService.currentUserId ?? ""
    }

    // MARK: - Current User Name
    var currentUserName: String {
        currentUser?.name ?? authService.currentUserDisplayName ?? "مستخدم"
    }
}
