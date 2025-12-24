import SwiftUI

// MARK: - TSH Premium UI Components
/// Reusable premium components for TSH Retail Dora POS

// MARK: - Premium Header
struct TSHPremiumHeader: View {
    let title: String
    var subtitle: String? = nil
    var showSync: Bool = false
    var onSyncTap: (() -> Void)? = nil

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient.premiumNavy
                .ignoresSafeArea(edges: .top)

            VStack(spacing: TSHSpacing.xs) {
                HStack {
                    if showSync {
                        Button(action: { onSyncTap?() }) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.title3)
                                .foregroundColor(.white.opacity(0.8))
                                .rotationEffect(.degrees(showSync ? 360 : 0))
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: TSHSpacing.xxs) {
                        Text(title)
                            .font(TSHTypography.arabicHeading(28))
                            .foregroundColor(.white)

                        if let subtitle = subtitle {
                            Text(subtitle)
                                .font(TSHTypography.caption())
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
                .padding(.horizontal, TSHSpacing.lg)
                .padding(.bottom, TSHSpacing.md)
            }
        }
        .frame(height: 120)
    }
}

// MARK: - Premium Stat Card
struct TSHStatCard: View {
    let icon: String
    let value: String
    let label: String
    var color: Color = TSHColors.gold
    var isLarge: Bool = false

    var body: some View {
        VStack(alignment: .trailing, spacing: TSHSpacing.sm) {
            HStack {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: isLarge ? 48 : 40, height: isLarge ? 48 : 40)

                    Image(systemName: icon)
                        .font(isLarge ? .title2 : .body)
                        .foregroundColor(color)
                }

                Spacer()

                Text(value)
                    .font(isLarge ? TSHTypography.display(28) : TSHTypography.price(20))
                    .foregroundColor(TSHColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Text(label)
                .font(TSHTypography.caption(13))
                .foregroundColor(TSHColors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(TSHSpacing.md)
        .background(TSHColors.cardBackground)
        .cornerRadius(TSHRadius.lg)
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Premium Product Card
struct TSHProductCard: View {
    let product: Product
    var onTap: (() -> Void)? = nil
    var onAddToCart: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .trailing, spacing: TSHSpacing.sm) {
            // Image with stock badge
            ZStack(alignment: .topLeading) {
                // Product image placeholder
                RoundedRectangle(cornerRadius: TSHRadius.md)
                    .fill(
                        LinearGradient(
                            colors: [Color.gray.opacity(0.1), Color.gray.opacity(0.05)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .aspectRatio(1, contentMode: .fit)
                    .overlay(
                        Image(systemName: "cube.box.fill")
                            .font(.system(size: 40))
                            .foregroundColor(Color.gray.opacity(0.3))
                    )

                // Stock badge
                HStack(spacing: TSHSpacing.xxs) {
                    Circle()
                        .fill(stockColor)
                        .frame(width: 6, height: 6)

                    Text("\(product.stockLevel)")
                        .font(TSHTypography.caption(11).bold())
                        .foregroundColor(.white)
                }
                .padding(.horizontal, TSHSpacing.xs)
                .padding(.vertical, TSHSpacing.xxs)
                .background(stockColor.opacity(0.9))
                .cornerRadius(TSHRadius.pill)
                .padding(TSHSpacing.xs)
            }

            // Product info
            VStack(alignment: .trailing, spacing: TSHSpacing.xxs) {
                Text(product.name)
                    .font(TSHTypography.subheading(14))
                    .foregroundColor(TSHColors.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)

                Text(product.sku)
                    .font(TSHTypography.caption(11))
                    .foregroundColor(TSHColors.textTertiary)

                // Price
                Text(product.formattedPrice)
                    .font(TSHTypography.price(16))
                    .foregroundColor(TSHColors.gold)
            }
            .padding(.horizontal, TSHSpacing.xs)

            // Add to cart button
            if let onAddToCart = onAddToCart {
                Button(action: {
                    TSHHaptics.medium()
                    onAddToCart()
                }) {
                    HStack(spacing: TSHSpacing.xxs) {
                        Image(systemName: "cart.badge.plus")
                            .font(.caption)
                        Text("أضف")
                            .font(TSHTypography.caption(12).bold())
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, TSHSpacing.sm)
                    .background(
                        product.isInStock
                            ? LinearGradient.goldGradient
                            : LinearGradient(colors: [Color.gray], startPoint: .leading, endPoint: .trailing)
                    )
                    .cornerRadius(TSHRadius.sm)
                }
                .disabled(!product.isInStock)
                .padding(.horizontal, TSHSpacing.xs)
            }
        }
        .padding(.bottom, TSHSpacing.sm)
        .background(TSHColors.cardBackground)
        .cornerRadius(TSHRadius.lg)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
        .onTapGesture {
            TSHHaptics.light()
            onTap?()
        }
    }

    private var stockColor: Color {
        switch product.stockStatus {
        case .inStock: return TSHColors.inStock
        case .lowStock: return TSHColors.lowStock
        case .outOfStock: return TSHColors.outOfStock
        }
    }
}

// MARK: - Premium Customer Card
struct TSHCustomerCard: View {
    let customer: Customer
    var onTap: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: TSHSpacing.md) {
            // Customer info
            VStack(alignment: .trailing, spacing: TSHSpacing.xxs) {
                Text(customer.name)
                    .font(TSHTypography.subheading())
                    .foregroundColor(TSHColors.textPrimary)

                if let phone = customer.phone {
                    HStack(spacing: TSHSpacing.xxs) {
                        Text(phone)
                            .font(TSHTypography.caption())
                            .foregroundColor(TSHColors.textSecondary)
                        Image(systemName: "phone.fill")
                            .font(.caption2)
                            .foregroundColor(TSHColors.textTertiary)
                    }
                }

                // Credit status
                HStack(spacing: TSHSpacing.xs) {
                    Text(customer.formattedCreditBalance)
                        .font(TSHTypography.caption(13).bold())
                        .foregroundColor(creditStatusColor)

                    Text("/")
                        .foregroundColor(TSHColors.textTertiary)

                    Text(customer.formattedCreditLimit)
                        .font(TSHTypography.caption(12))
                        .foregroundColor(TSHColors.textSecondary)
                }
            }

            Spacer()

            // Credit status indicator
            ZStack {
                Circle()
                    .fill(creditStatusColor.opacity(0.15))
                    .frame(width: 50, height: 50)

                VStack(spacing: 2) {
                    Image(systemName: creditStatusIcon)
                        .font(.body)
                        .foregroundColor(creditStatusColor)

                    Text(customer.creditStatus.arabicLabel)
                        .font(.system(size: 8, weight: .medium))
                        .foregroundColor(creditStatusColor)
                }
            }
        }
        .padding(TSHSpacing.md)
        .background(TSHColors.cardBackground)
        .cornerRadius(TSHRadius.lg)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 3)
        .onTapGesture {
            TSHHaptics.light()
            onTap?()
        }
    }

    private var creditStatusColor: Color {
        switch customer.creditStatus {
        case .available: return TSHColors.creditAvailable
        case .nearLimit: return TSHColors.creditNearLimit
        case .blocked: return TSHColors.creditBlocked
        }
    }

    private var creditStatusIcon: String {
        switch customer.creditStatus {
        case .available: return "checkmark.circle.fill"
        case .nearLimit: return "exclamationmark.triangle.fill"
        case .blocked: return "xmark.circle.fill"
        }
    }
}

// MARK: - Premium Quick Action Button
struct TSHQuickAction: View {
    let icon: String
    let title: String
    var color: Color = TSHColors.navy
    var isGold: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: {
            TSHHaptics.light()
            action()
        }) {
            VStack(spacing: TSHSpacing.sm) {
                ZStack {
                    RoundedRectangle(cornerRadius: TSHRadius.md)
                        .fill(isGold ? LinearGradient.goldGradient : LinearGradient(colors: [color.opacity(0.1)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 56, height: 56)

                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundColor(isGold ? .white : color)
                }

                Text(title)
                    .font(TSHTypography.caption(12))
                    .foregroundColor(TSHColors.textPrimary)
                    .multilineTextAlignment(.center)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Premium Search Bar
struct TSHSearchBar: View {
    @Binding var text: String
    var placeholder: String = "ابحث..."
    var onSearch: ((String) -> Void)? = nil

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: TSHSpacing.sm) {
            // Clear button
            if !text.isEmpty {
                Button(action: {
                    text = ""
                    onSearch?("")
                    TSHHaptics.light()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(TSHColors.textTertiary)
                }
                .transition(.scale.combined(with: .opacity))
            }

            // Text field
            TextField(placeholder, text: $text)
                .font(TSHTypography.body())
                .multilineTextAlignment(.trailing)
                .focused($isFocused)
                .onChange(of: text) { newValue in
                    onSearch?(newValue)
                }

            // Search icon
            Image(systemName: "magnifyingglass")
                .foregroundColor(isFocused ? TSHColors.gold : TSHColors.textSecondary)
                .animation(.easeInOut(duration: 0.2), value: isFocused)
        }
        .padding(TSHSpacing.sm)
        .background(TSHColors.secondaryBackground)
        .cornerRadius(TSHRadius.md)
        .overlay(
            RoundedRectangle(cornerRadius: TSHRadius.md)
                .stroke(isFocused ? TSHColors.gold : Color.clear, lineWidth: 2)
        )
        .animation(.easeInOut(duration: 0.2), value: isFocused)
    }
}

// MARK: - Premium Text Field
struct TSHTextField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var icon: String? = nil
    var keyboardType: UIKeyboardType = .default
    var isSecure: Bool = false

    @FocusState private var isFocused: Bool
    @State private var showPassword = false

    var body: some View {
        VStack(alignment: .trailing, spacing: TSHSpacing.xs) {
            // Label
            Text(title)
                .font(TSHTypography.caption(13))
                .foregroundColor(TSHColors.textSecondary)

            // Field
            HStack(spacing: TSHSpacing.sm) {
                // Toggle password visibility
                if isSecure {
                    Button(action: { showPassword.toggle() }) {
                        Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                            .foregroundColor(TSHColors.textTertiary)
                    }
                }

                // Input
                Group {
                    if isSecure && !showPassword {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                    }
                }
                .font(TSHTypography.body())
                .multilineTextAlignment(.trailing)
                .keyboardType(keyboardType)
                .focused($isFocused)

                // Icon
                if let icon = icon {
                    Image(systemName: icon)
                        .foregroundColor(isFocused ? TSHColors.gold : TSHColors.textSecondary)
                }
            }
            .padding(TSHSpacing.md)
            .background(TSHColors.cardBackground)
            .cornerRadius(TSHRadius.md)
            .overlay(
                RoundedRectangle(cornerRadius: TSHRadius.md)
                    .stroke(isFocused ? TSHColors.gold : Color.clear, lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
        }
    }
}

// MARK: - Premium Quantity Stepper
struct TSHQuantityStepper: View {
    @Binding var quantity: Int
    var min: Int = 1
    var max: Int = 999
    var onQuantityChanged: ((Int) -> Void)? = nil

    var body: some View {
        HStack(spacing: 0) {
            // Decrease
            Button(action: {
                if quantity > min {
                    quantity -= 1
                    TSHHaptics.light()
                    onQuantityChanged?(quantity)
                }
            }) {
                Image(systemName: "minus")
                    .font(.caption.bold())
                    .frame(width: 36, height: 36)
                    .foregroundColor(quantity > min ? .white : .white.opacity(0.5))
            }
            .disabled(quantity <= min)

            // Quantity
            Text("\(quantity)")
                .font(TSHTypography.subheading())
                .foregroundColor(.white)
                .frame(minWidth: 40)

            // Increase
            Button(action: {
                if quantity < max {
                    quantity += 1
                    TSHHaptics.light()
                    onQuantityChanged?(quantity)
                }
            }) {
                Image(systemName: "plus")
                    .font(.caption.bold())
                    .frame(width: 36, height: 36)
                    .foregroundColor(quantity < max ? .white : .white.opacity(0.5))
            }
            .disabled(quantity >= max)
        }
        .background(LinearGradient.goldGradient)
        .cornerRadius(TSHRadius.sm)
    }
}

// MARK: - Premium Badge
struct TSHBadge: View {
    let text: String
    var color: Color = TSHColors.gold
    var size: BadgeSize = .medium

    enum BadgeSize {
        case small, medium, large

        var font: Font {
            switch self {
            case .small: return TSHTypography.caption(10)
            case .medium: return TSHTypography.caption(12)
            case .large: return TSHTypography.caption(14)
            }
        }

        var padding: EdgeInsets {
            switch self {
            case .small: return EdgeInsets(top: 2, leading: 6, bottom: 2, trailing: 6)
            case .medium: return EdgeInsets(top: 4, leading: 10, bottom: 4, trailing: 10)
            case .large: return EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14)
            }
        }
    }

    var body: some View {
        Text(text)
            .font(size.font.bold())
            .foregroundColor(.white)
            .padding(size.padding)
            .background(color)
            .cornerRadius(TSHRadius.pill)
    }
}

// MARK: - Premium Sync Status Indicator
struct TSHSyncStatus: View {
    let isConnected: Bool
    let isSyncing: Bool
    var lastSynced: Date? = nil

    var body: some View {
        HStack(spacing: TSHSpacing.sm) {
            // Status text
            VStack(alignment: .trailing, spacing: TSHSpacing.xxs) {
                Text("حالة المزامنة")
                    .font(TSHTypography.caption(11))
                    .foregroundColor(TSHColors.textTertiary)

                Text(statusText)
                    .font(TSHTypography.caption(13).bold())
                    .foregroundColor(statusColor)
            }

            // Status indicator
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.2))
                    .frame(width: 32, height: 32)

                if isSyncing {
                    ProgressView()
                        .scaleEffect(0.7)
                        .tint(statusColor)
                } else {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 10, height: 10)
                }
            }
        }
        .padding(TSHSpacing.sm)
        .background(TSHColors.secondaryBackground)
        .cornerRadius(TSHRadius.md)
    }

    private var statusText: String {
        if isSyncing {
            return "جاري المزامنة..."
        } else if isConnected {
            return "تمت المزامنة"
        } else {
            return "غير متصل"
        }
    }

    private var statusColor: Color {
        if isSyncing {
            return TSHColors.info
        } else if isConnected {
            return TSHColors.success
        } else {
            return TSHColors.error
        }
    }
}

// MARK: - Premium Empty State
struct TSHEmptyState: View {
    let icon: String
    let title: String
    let message: String
    var buttonTitle: String? = nil
    var buttonAction: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: TSHSpacing.xl) {
            // Icon
            ZStack {
                Circle()
                    .fill(TSHColors.secondaryBackground)
                    .frame(width: 120, height: 120)

                Image(systemName: icon)
                    .font(.system(size: 48))
                    .foregroundColor(TSHColors.textTertiary)
            }
            .tshScaleIn()

            // Text
            VStack(spacing: TSHSpacing.sm) {
                Text(title)
                    .font(TSHTypography.heading(20))
                    .foregroundColor(TSHColors.textPrimary)

                Text(message)
                    .font(TSHTypography.body())
                    .foregroundColor(TSHColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .tshFadeIn(delay: 0.2)

            // Action button
            if let buttonTitle = buttonTitle, let buttonAction = buttonAction {
                Button(action: buttonAction) {
                    HStack(spacing: TSHSpacing.xs) {
                        Text(buttonTitle)
                        Image(systemName: "arrow.left")
                    }
                }
                .buttonStyle(TSHPrimaryButtonStyle())
                .frame(maxWidth: 200)
                .tshFadeIn(delay: 0.4)
            }
        }
        .padding(TSHSpacing.xxl)
    }
}

// MARK: - Premium Loading View
struct TSHLoadingView: View {
    var message: String = "جاري التحميل..."

    var body: some View {
        VStack(spacing: TSHSpacing.lg) {
            // Animated loading indicator
            ZStack {
                Circle()
                    .stroke(TSHColors.gold.opacity(0.2), lineWidth: 4)
                    .frame(width: 60, height: 60)

                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(
                        LinearGradient.goldGradient,
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 60, height: 60)
                    .rotationEffect(.degrees(-90))
                    .modifier(RotatingModifier())
            }

            Text(message)
                .font(TSHTypography.body())
                .foregroundColor(TSHColors.textSecondary)
        }
    }
}

struct RotatingModifier: ViewModifier {
    @State private var rotation: Double = 0

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(rotation))
            .onAppear {
                withAnimation(
                    .linear(duration: 1)
                    .repeatForever(autoreverses: false)
                ) {
                    rotation = 360
                }
            }
    }
}

// MARK: - Premium Toast
struct TSHToast: View {
    let message: String
    var type: ToastType = .success
    @Binding var isShowing: Bool

    enum ToastType {
        case success, warning, error, info

        var icon: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .error: return "xmark.circle.fill"
            case .info: return "info.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .success: return TSHColors.success
            case .warning: return TSHColors.warning
            case .error: return TSHColors.error
            case .info: return TSHColors.info
            }
        }
    }

    var body: some View {
        if isShowing {
            HStack(spacing: TSHSpacing.sm) {
                Text(message)
                    .font(TSHTypography.body())
                    .foregroundColor(.white)

                Image(systemName: type.icon)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, TSHSpacing.lg)
            .padding(.vertical, TSHSpacing.md)
            .background(type.color)
            .cornerRadius(TSHRadius.pill)
            .shadow(color: type.color.opacity(0.3), radius: 8, x: 0, y: 4)
            .transition(.move(edge: .top).combined(with: .opacity))
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                    withAnimation(.easeOut(duration: 0.3)) {
                        isShowing = false
                    }
                }
            }
        }
    }
}

// MARK: - Previews
#Preview("Components") {
    ScrollView {
        VStack(spacing: TSHSpacing.xl) {
            TSHPremiumHeader(title: "الرئيسية", subtitle: "مرحباً بك", showSync: true)

            VStack(spacing: TSHSpacing.md) {
                HStack(spacing: TSHSpacing.md) {
                    TSHStatCard(icon: "banknote", value: "2,500,000", label: "إجمالي المبيعات", color: TSHColors.success)
                    TSHStatCard(icon: "doc.text", value: "12", label: "عدد المعاملات", color: TSHColors.info)
                }

                TSHSyncStatus(isConnected: true, isSyncing: false)

                TSHSearchBar(text: .constant(""))

                TSHEmptyState(
                    icon: "cart",
                    title: "السلة فارغة",
                    message: "أضف منتجات للبدء",
                    buttonTitle: "تصفح المنتجات",
                    buttonAction: {}
                )
            }
            .padding(TSHSpacing.md)
        }
    }
    .background(TSHColors.primaryBackground)
    .tshRTL()
}
