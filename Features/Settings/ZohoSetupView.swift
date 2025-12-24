import SwiftUI

// MARK: - Zoho Setup View
/// View for connecting to Zoho Books & Inventory
struct ZohoSetupView: View {
    @StateObject private var zohoAuth = ZohoAuthService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var isConnecting = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var authCode = ""
    @State private var showSuccessAlert = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Header
                headerSection

                Spacer()

                // Show code entry if waiting for code, otherwise show status
                if zohoAuth.showCodeEntry {
                    codeEntrySection
                } else {
                    connectionStatusSection
                }

                Spacer()

                // Actions
                if !zohoAuth.showCodeEntry {
                    actionsSection
                }
            }
            .padding()
            .background(Color.tshBackground)
            .navigationTitle("ربط Zoho")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إغلاق") {
                        if zohoAuth.showCodeEntry {
                            zohoAuth.cancelAuth()
                        }
                        dismiss()
                    }
                }
            }
            .alert("خطأ", isPresented: $showError) {
                Button("حسناً", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .alert("نجاح", isPresented: $showSuccessAlert) {
                Button("حسناً", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("تم ربط حساب Zoho بنجاح!")
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Zoho Logo placeholder
            ZStack {
                Circle()
                    .fill(Color.tshPrimary.opacity(0.1))
                    .frame(width: 100, height: 100)

                Image(systemName: "link.circle.fill")
                    .font(.system(size: 50))
                    .foregroundColor(.tshPrimary)
            }

            Text("ربط حساب Zoho")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.tshTextPrimary)

            Text("قم بربط حسابك في Zoho Books و Inventory لمزامنة المنتجات والعملاء والفواتير")
                .font(.subheadline)
                .foregroundColor(.tshTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }

    // MARK: - Connection Status Section
    private var connectionStatusSection: some View {
        VStack(spacing: 16) {
            // Status Card
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(zohoAuth.isAuthenticated ? "متصل" : "غير متصل")
                        .font(.subheadline)
                        .foregroundColor(zohoAuth.isAuthenticated ? .tshSuccess : .tshTextSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("حالة الاتصال")
                        .font(.subheadline)
                        .foregroundColor(.tshTextSecondary)

                    Circle()
                        .fill(zohoAuth.isAuthenticated ? Color.tshSuccess : Color.tshError)
                        .frame(width: 12, height: 12)
                }
            }
            .padding()
            .tshCard()

            // Features that will sync
            VStack(alignment: .trailing, spacing: 12) {
                Text("سيتم مزامنة:")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.tshTextPrimary)

                FeatureRow(icon: "cube.box.fill", text: "المنتجات من Zoho Inventory")
                FeatureRow(icon: "person.2.fill", text: "العملاء من Zoho Books")
                FeatureRow(icon: "chart.bar.fill", text: "مستويات المخزون")
                FeatureRow(icon: "doc.text.fill", text: "الفواتير إلى Zoho Books")
                FeatureRow(icon: "creditcard.fill", text: "الحدود الائتمانية")
            }
            .padding()
            .background(Color.white)
            .cornerRadius(12)
        }
    }

    // MARK: - Code Entry Section
    private var codeEntrySection: some View {
        VStack(spacing: 20) {
            // Instructions
            VStack(spacing: 12) {
                Image(systemName: "doc.on.clipboard")
                    .font(.system(size: 40))
                    .foregroundColor(.tshPrimary)

                Text("أدخل رمز التفويض")
                    .font(.headline)
                    .foregroundColor(.tshTextPrimary)

                Text("بعد تسجيل الدخول في Zoho، انسخ الرمز من الرابط (code=XXXXX) والصقه هنا")
                    .font(.caption)
                    .foregroundColor(.tshTextSecondary)
                    .multilineTextAlignment(.center)
            }

            // Code Input Field
            VStack(alignment: .trailing, spacing: 8) {
                Text("رمز التفويض")
                    .font(.caption)
                    .foregroundColor(.tshTextSecondary)

                TextField("الصق الرمز أو الرابط الكامل هنا", text: $authCode)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .multilineTextAlignment(.center)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
            .padding()
            .background(Color.white)
            .cornerRadius(12)

            // Submit Button
            Button {
                Task {
                    await submitAuthCode()
                }
            } label: {
                HStack {
                    if zohoAuth.isAuthenticating {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Image(systemName: "checkmark.circle")
                        Text("تأكيد الرمز")
                    }
                }
                .tshPrimaryButton()
            }
            .disabled(authCode.isEmpty || zohoAuth.isAuthenticating)

            // Cancel Button
            Button {
                zohoAuth.cancelAuth()
                authCode = ""
            } label: {
                HStack {
                    Image(systemName: "xmark.circle")
                    Text("إلغاء")
                }
                .tshSecondaryButton()
            }

            // Help Text
            if let url = zohoAuth.authorizationUrl {
                VStack(spacing: 8) {
                    Text("إذا لم يفتح المتصفح تلقائياً:")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)

                    Button {
                        UIApplication.shared.open(url)
                    } label: {
                        Text("افتح صفحة تسجيل الدخول")
                            .font(.caption)
                            .foregroundColor(.tshPrimary)
                    }
                }
            }
        }
    }

    // MARK: - Submit Auth Code
    private func submitAuthCode() async {
        // Extract code from URL or use as-is
        guard let code = ZohoAuthService.extractCode(from: authCode) else {
            errorMessage = "الرمز غير صالح"
            showError = true
            return
        }

        do {
            try await zohoAuth.completeOAuthWithCode(code)
            authCode = ""
            showSuccessAlert = true
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    // MARK: - Actions Section
    private var actionsSection: some View {
        VStack(spacing: 12) {
            if zohoAuth.isAuthenticated {
                // Already connected - show disconnect option
                Button {
                    Task {
                        await zohoAuth.logout()
                    }
                } label: {
                    HStack {
                        Image(systemName: "xmark.circle")
                        Text("قطع الاتصال")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.tshError.opacity(0.1))
                    .foregroundColor(.tshError)
                    .cornerRadius(12)
                }

                // Test Connection Button
                Button {
                    Task {
                        await testConnection()
                    }
                } label: {
                    HStack {
                        Image(systemName: "checkmark.circle")
                        Text("اختبار الاتصال")
                    }
                    .tshSecondaryButton()
                }
            } else {
                // Not connected - show connect button
                Button {
                    Task {
                        await connectToZoho()
                    }
                } label: {
                    HStack {
                        if isConnecting {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Image(systemName: "link")
                            Text("ربط حساب Zoho")
                        }
                    }
                    .tshPrimaryButton()
                }
                .disabled(isConnecting)
            }

            // Info text
            Text("سيتم فتح صفحة تسجيل الدخول في Zoho")
                .font(.caption)
                .foregroundColor(.tshTextSecondary)
        }
    }

    // MARK: - Connect to Zoho
    private func connectToZoho() async {
        // startOAuthFlow opens Safari and sets showCodeEntry = true
        zohoAuth.startOAuthFlow()
    }

    // MARK: - Test Connection
    private func testConnection() async {
        do {
            // Try to fetch a simple resource to test connection
            let _ = try await ZohoInventoryService.shared.fetchCategories()
            // Show success
            errorMessage = "الاتصال يعمل بشكل صحيح!"
            showError = true
        } catch {
            errorMessage = "فشل الاتصال: \(error.localizedDescription)"
            showError = true
        }
    }
}

// MARK: - Feature Row
struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.tshSuccess)
                .font(.caption)

            Spacer()

            Text(text)
                .font(.caption)
                .foregroundColor(.tshTextSecondary)

            Image(systemName: icon)
                .foregroundColor(.tshPrimary)
                .font(.caption)
        }
    }
}

// MARK: - Preview
#Preview {
    ZohoSetupView()
}
