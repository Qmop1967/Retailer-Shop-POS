import SwiftUI

// MARK: - Premium Login View
struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    // Pre-fill with test account for easy testing (remove in production)
    #if DEBUG
    @State private var email = "salesperson1@tshpos.test"
    @State private var password = "Test123456!"
    #else
    @State private var email = ""
    @State private var password = ""
    #endif

    @State private var isPasswordVisible = false
    @State private var showForgotPassword = false
    @State private var forgotPasswordEmail = ""
    @State private var showPasswordResetAlert = false
    @FocusState private var focusedField: Field?

    // Animation states
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0
    @State private var formOpacity: Double = 0
    @State private var formOffset: CGFloat = 30

    enum Field {
        case email
        case password
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    // Premium Logo Section
                    premiumLogoSection
                        .frame(height: geometry.size.height * 0.38)

                    // Login Form
                    premiumLoginForm
                        .padding(.horizontal, TSHSpacing.xl)
                        .padding(.top, TSHSpacing.xxl)
                        .opacity(formOpacity)
                        .offset(y: formOffset)

                    Spacer()

                    // Footer
                    premiumFooter
                        .padding(.bottom, TSHSpacing.xl)
                }
                .frame(minHeight: geometry.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(TSHColors.primaryBackground)
        .environment(\.layoutDirection, .rightToLeft)
        .onTapGesture {
            focusedField = nil
        }
        .sheet(isPresented: $showForgotPassword) {
            premiumForgotPasswordSheet
        }
        .alert("تم الإرسال", isPresented: $showPasswordResetAlert) {
            Button("حسناً", role: .cancel) { }
        } message: {
            Text("تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني")
        }
        .onAppear {
            animateEntrance()
        }
    }

    // MARK: - Premium Logo Section
    private var premiumLogoSection: some View {
        ZStack {
            // Animated gradient background
            LinearGradient.premiumNavy
                .overlay(
                    // Decorative circles
                    GeometryReader { geo in
                        ZStack {
                            Circle()
                                .fill(TSHColors.gold.opacity(0.1))
                                .frame(width: 200, height: 200)
                                .offset(x: -geo.size.width * 0.3, y: -50)
                                .blur(radius: 30)

                            Circle()
                                .fill(TSHColors.navyLight.opacity(0.3))
                                .frame(width: 300, height: 300)
                                .offset(x: geo.size.width * 0.4, y: 100)
                                .blur(radius: 40)
                        }
                    }
                )

            VStack(spacing: TSHSpacing.lg) {
                // Logo container with glow
                ZStack {
                    // Glow effect
                    Circle()
                        .fill(TSHColors.gold.opacity(0.3))
                        .frame(width: 110, height: 110)
                        .blur(radius: 20)

                    // Logo background
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [TSHColors.gold.opacity(0.2), TSHColors.goldDark.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)
                        .overlay(
                            Circle()
                                .stroke(TSHColors.gold.opacity(0.5), lineWidth: 2)
                        )

                    // Logo icon
                    Image(systemName: "cart.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [TSHColors.goldLight, TSHColors.gold],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)

                // Shop name with premium styling
                VStack(spacing: TSHSpacing.xs) {
                    Text("TSH Retail Dora")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.white, .white.opacity(0.9)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                    Text("نظام نقاط البيع")
                        .font(TSHTypography.arabicBody(18))
                        .foregroundColor(.white.opacity(0.85))

                    // Gold accent line
                    RoundedRectangle(cornerRadius: 2)
                        .fill(LinearGradient.goldGradient)
                        .frame(width: 60, height: 3)
                        .padding(.top, TSHSpacing.xs)
                }
                .opacity(logoOpacity)
            }
        }
        .clipShape(PremiumHeaderShape())
    }

    // MARK: - Premium Login Form
    private var premiumLoginForm: some View {
        VStack(spacing: TSHSpacing.lg) {
            // Title
            HStack {
                Spacer()
                VStack(alignment: .trailing, spacing: TSHSpacing.xxs) {
                    Text("تسجيل الدخول")
                        .font(TSHTypography.arabicHeading(26))
                        .foregroundColor(TSHColors.textPrimary)

                    Text("أدخل بياناتك للمتابعة")
                        .font(TSHTypography.caption(14))
                        .foregroundColor(TSHColors.textSecondary)
                }
            }

            // Email Field
            VStack(alignment: .trailing, spacing: TSHSpacing.xs) {
                Text("البريد الإلكتروني")
                    .font(TSHTypography.caption(13))
                    .foregroundColor(TSHColors.textSecondary)

                HStack(spacing: TSHSpacing.sm) {
                    TextField("example@email.com", text: $email)
                        .font(TSHTypography.body())
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .email)
                        .multilineTextAlignment(.trailing)
                        .submitLabel(.next)
                        .onSubmit {
                            focusedField = .password
                        }

                    ZStack {
                        Circle()
                            .fill(TSHColors.gold.opacity(focusedField == .email ? 0.15 : 0.08))
                            .frame(width: 40, height: 40)

                        Image(systemName: "envelope.fill")
                            .foregroundColor(focusedField == .email ? TSHColors.gold : TSHColors.textSecondary)
                    }
                }
                .padding(TSHSpacing.md)
                .background(TSHColors.cardBackground)
                .cornerRadius(TSHRadius.lg)
                .overlay(
                    RoundedRectangle(cornerRadius: TSHRadius.lg)
                        .stroke(focusedField == .email ? TSHColors.gold : Color.clear, lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
                .animation(.easeInOut(duration: 0.2), value: focusedField)
            }

            // Password Field
            VStack(alignment: .trailing, spacing: TSHSpacing.xs) {
                Text("كلمة المرور")
                    .font(TSHTypography.caption(13))
                    .foregroundColor(TSHColors.textSecondary)

                HStack(spacing: TSHSpacing.sm) {
                    Button {
                        isPasswordVisible.toggle()
                        TSHHaptics.light()
                    } label: {
                        Image(systemName: isPasswordVisible ? "eye.slash.fill" : "eye.fill")
                            .foregroundColor(TSHColors.textSecondary)
                            .frame(width: 24, height: 24)
                    }

                    Group {
                        if isPasswordVisible {
                            TextField("", text: $password)
                        } else {
                            SecureField("", text: $password)
                        }
                    }
                    .font(TSHTypography.body())
                    .focused($focusedField, equals: .password)
                    .multilineTextAlignment(.trailing)
                    .submitLabel(.go)
                    .onSubmit {
                        performLogin()
                    }

                    ZStack {
                        Circle()
                            .fill(TSHColors.gold.opacity(focusedField == .password ? 0.15 : 0.08))
                            .frame(width: 40, height: 40)

                        Image(systemName: "lock.fill")
                            .foregroundColor(focusedField == .password ? TSHColors.gold : TSHColors.textSecondary)
                    }
                }
                .padding(TSHSpacing.md)
                .background(TSHColors.cardBackground)
                .cornerRadius(TSHRadius.lg)
                .overlay(
                    RoundedRectangle(cornerRadius: TSHRadius.lg)
                        .stroke(focusedField == .password ? TSHColors.gold : Color.clear, lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
                .animation(.easeInOut(duration: 0.2), value: focusedField)
            }

            // Forgot Password Link
            Button {
                forgotPasswordEmail = email
                showForgotPassword = true
                TSHHaptics.light()
            } label: {
                Text("نسيت كلمة المرور؟")
                    .font(TSHTypography.caption(14))
                    .foregroundColor(TSHColors.gold)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)

            // Error Message
            if let error = authViewModel.errorMessage {
                HStack(spacing: TSHSpacing.sm) {
                    Text(error)
                        .font(TSHTypography.caption(13))
                        .foregroundColor(TSHColors.error)
                        .multilineTextAlignment(.trailing)

                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(TSHColors.error)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(TSHSpacing.sm)
                .background(TSHColors.error.opacity(0.1))
                .cornerRadius(TSHRadius.sm)
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }

            // Login Button
            Button {
                performLogin()
            } label: {
                HStack(spacing: TSHSpacing.sm) {
                    if authViewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.9)
                    } else {
                        Text("دخول")
                            .font(TSHTypography.arabicHeading(18))

                        Image(systemName: "arrow.left")
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, TSHSpacing.md)
                .background(
                    Group {
                        if isFormValid {
                            LinearGradient.goldGradient
                        } else {
                            Color.gray.opacity(0.4)
                        }
                    }
                )
                .foregroundColor(.white)
                .cornerRadius(TSHRadius.lg)
                .shadow(
                    color: isFormValid ? TSHColors.gold.opacity(0.4) : .clear,
                    radius: isFormValid ? 12 : 0,
                    x: 0,
                    y: isFormValid ? 6 : 0
                )
            }
            .disabled(!isFormValid || authViewModel.isLoading)
            .scaleEffect(authViewModel.isLoading ? 0.98 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: authViewModel.isLoading)
            .padding(.top, TSHSpacing.sm)

            #if DEBUG
            // Test account info (only in debug builds)
            VStack(spacing: TSHSpacing.xs) {
                Divider()
                    .padding(.vertical, TSHSpacing.sm)

                HStack(spacing: TSHSpacing.xs) {
                    Text("حساب تجريبي")
                        .font(TSHTypography.caption(11))
                        .foregroundColor(TSHColors.textTertiary)

                    Image(systemName: "testtube.2")
                        .font(.caption2)
                        .foregroundColor(TSHColors.textTertiary)
                }

                Text("salesperson1@tshpos.test")
                    .font(TSHTypography.caption(11))
                    .foregroundColor(TSHColors.textTertiary.opacity(0.7))
            }
            #endif
        }
    }

    // MARK: - Premium Footer
    private var premiumFooter: some View {
        VStack(spacing: TSHSpacing.sm) {
            // Brand line
            HStack(spacing: TSHSpacing.xs) {
                Rectangle()
                    .fill(TSHColors.gold.opacity(0.3))
                    .frame(width: 40, height: 1)

                Image(systemName: "diamond.fill")
                    .font(.caption2)
                    .foregroundColor(TSHColors.gold.opacity(0.5))

                Rectangle()
                    .fill(TSHColors.gold.opacity(0.3))
                    .frame(width: 40, height: 1)
            }

            Text("TSH Retail Dora")
                .font(TSHTypography.caption(13))
                .foregroundColor(TSHColors.textSecondary)

            Text("بغداد - الدورة")
                .font(TSHTypography.caption(11))
                .foregroundColor(TSHColors.textTertiary)

            Text("الإصدار 1.0.0")
                .font(TSHTypography.caption(10))
                .foregroundColor(TSHColors.textTertiary.opacity(0.7))
        }
    }

    // MARK: - Premium Forgot Password Sheet
    private var premiumForgotPasswordSheet: some View {
        NavigationStack {
            VStack(spacing: TSHSpacing.xl) {
                // Icon with glow
                ZStack {
                    Circle()
                        .fill(TSHColors.gold.opacity(0.2))
                        .frame(width: 90, height: 90)
                        .blur(radius: 15)

                    Circle()
                        .fill(TSHColors.gold.opacity(0.1))
                        .frame(width: 80, height: 80)

                    Image(systemName: "key.fill")
                        .font(.system(size: 36))
                        .foregroundColor(TSHColors.gold)
                }
                .padding(.top, TSHSpacing.xxl)

                // Title
                VStack(spacing: TSHSpacing.sm) {
                    Text("إعادة تعيين كلمة المرور")
                        .font(TSHTypography.arabicHeading(22))
                        .foregroundColor(TSHColors.textPrimary)

                    Text("أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة تعيين كلمة المرور")
                        .font(TSHTypography.body(14))
                        .foregroundColor(TSHColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, TSHSpacing.lg)
                }

                // Email Field
                HStack(spacing: TSHSpacing.sm) {
                    TextField("البريد الإلكتروني", text: $forgotPasswordEmail)
                        .font(TSHTypography.body())
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .multilineTextAlignment(.trailing)

                    Image(systemName: "envelope.fill")
                        .foregroundColor(TSHColors.textSecondary)
                }
                .padding(TSHSpacing.md)
                .background(TSHColors.secondaryBackground)
                .cornerRadius(TSHRadius.lg)
                .padding(.horizontal, TSHSpacing.lg)

                // Send Button
                Button {
                    Task {
                        await authViewModel.sendPasswordReset(email: forgotPasswordEmail)
                        showForgotPassword = false
                        showPasswordResetAlert = true
                    }
                } label: {
                    Text("إرسال الرابط")
                        .font(TSHTypography.arabicHeading(16))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, TSHSpacing.md)
                        .background(
                            forgotPasswordEmail.contains("@")
                                ? LinearGradient.goldGradient
                                : LinearGradient(colors: [Color.gray], startPoint: .leading, endPoint: .trailing)
                        )
                        .foregroundColor(.white)
                        .cornerRadius(TSHRadius.lg)
                }
                .disabled(!forgotPasswordEmail.contains("@"))
                .padding(.horizontal, TSHSpacing.lg)

                Spacer()
            }
            .environment(\.layoutDirection, .rightToLeft)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إغلاق") {
                        showForgotPassword = false
                    }
                    .foregroundColor(TSHColors.gold)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Validation
    private var isFormValid: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty &&
        !password.isEmpty &&
        email.contains("@")
    }

    // MARK: - Perform Login
    private func performLogin() {
        guard isFormValid, !authViewModel.isLoading else { return }
        focusedField = nil
        TSHHaptics.medium()
        Task {
            await authViewModel.login(email: email, password: password)
        }
    }

    // MARK: - Animations
    private func animateEntrance() {
        // Logo animation
        withAnimation(.spring(response: 0.8, dampingFraction: 0.7).delay(0.1)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }

        // Form animation
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.4)) {
            formOpacity = 1.0
            formOffset = 0
        }
    }
}

// MARK: - Premium Header Shape
struct PremiumHeaderShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.maxX, y: 0))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 40))

        // Smooth curve at bottom
        path.addCurve(
            to: CGPoint(x: 0, y: rect.maxY - 40),
            control1: CGPoint(x: rect.maxX - rect.width * 0.3, y: rect.maxY + 20),
            control2: CGPoint(x: rect.width * 0.3, y: rect.maxY + 20)
        )

        path.closeSubpath()
        return path
    }
}

// MARK: - Preview
#Preview {
    LoginView()
        .environmentObject(AuthViewModel())
}
