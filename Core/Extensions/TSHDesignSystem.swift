import SwiftUI

// MARK: - TSH Design System
/// Premium B2B wholesale design system for TSH Retail Dora POS
/// Supports Arabic RTL, dark mode, and luxury aesthetics

// MARK: - Brand Colors
struct TSHColors {
    // MARK: - Primary Brand (Gold Accent)
    static let gold = Color(red: 0.85, green: 0.65, blue: 0.13)
    static let goldLight = Color(red: 0.95, green: 0.85, blue: 0.45)
    static let goldDark = Color(red: 0.72, green: 0.53, blue: 0.04)

    // MARK: - Navy Brand (Primary)
    static let navy = Color(red: 0.118, green: 0.227, blue: 0.373)        // #1E3A5F
    static let navyLight = Color(red: 0.180, green: 0.353, blue: 0.561)   // #2E5A8F
    static let navyDark = Color(red: 0.075, green: 0.145, blue: 0.239)    // #13253D

    // MARK: - Semantic Colors
    static let success = Color(red: 0.063, green: 0.725, blue: 0.506)     // #10B981
    static let warning = Color(red: 0.961, green: 0.620, blue: 0.043)     // #F59E0B
    static let error = Color(red: 0.937, green: 0.267, blue: 0.267)       // #EF4444
    static let info = Color(red: 0.231, green: 0.510, blue: 0.965)        // #3B82F6

    // MARK: - Stock Status
    static let inStock = success
    static let lowStock = warning
    static let outOfStock = Color.gray

    // MARK: - Credit Status
    static let creditAvailable = success
    static let creditNearLimit = warning
    static let creditBlocked = error

    // MARK: - Adaptive Backgrounds
    static var primaryBackground: Color {
        Color(uiColor: .systemBackground)
    }

    static var secondaryBackground: Color {
        Color(uiColor: .secondarySystemBackground)
    }

    static var tertiaryBackground: Color {
        Color(uiColor: .tertiarySystemBackground)
    }

    static var cardBackground: Color {
        Color(uiColor: .secondarySystemBackground)
    }

    // Alternate naming for consistency with views
    static var backgroundPrimary: Color { primaryBackground }
    static var backgroundSecondary: Color { secondaryBackground }
    static var backgroundTertiary: Color { tertiaryBackground }

    // MARK: - Text Colors
    static var textPrimary: Color {
        Color(uiColor: .label)
    }

    static var textSecondary: Color {
        Color(uiColor: .secondaryLabel)
    }

    static var textTertiary: Color {
        Color(uiColor: .tertiaryLabel)
    }
}

// MARK: - Gradients
extension LinearGradient {
    // Gold gradient for primary CTAs
    static var goldGradient: LinearGradient {
        LinearGradient(
            colors: [TSHColors.goldDark, TSHColors.gold, TSHColors.goldLight],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // Premium gold for special elements
    static var premiumGold: LinearGradient {
        LinearGradient(
            colors: [
                TSHColors.gold.opacity(0.9),
                TSHColors.goldLight.opacity(0.8),
                TSHColors.gold
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // Navy gradient for headers
    static var navyGradient: LinearGradient {
        LinearGradient(
            colors: [TSHColors.navyDark, TSHColors.navy, TSHColors.navyLight],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // Premium navy header
    static var premiumNavy: LinearGradient {
        LinearGradient(
            colors: [TSHColors.navy, TSHColors.navyLight],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // Success gradient
    static var successGradient: LinearGradient {
        LinearGradient(
            colors: [TSHColors.success.opacity(0.8), TSHColors.success],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    // Error gradient
    static var errorGradient: LinearGradient {
        LinearGradient(
            colors: [TSHColors.error.opacity(0.8), TSHColors.error],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

// MARK: - Radial Gradients
extension RadialGradient {
    static var goldRadial: RadialGradient {
        RadialGradient(
            colors: [TSHColors.goldLight, TSHColors.gold, TSHColors.goldDark],
            center: .center,
            startRadius: 0,
            endRadius: 100
        )
    }
}

// MARK: - Typography
struct TSHTypography {
    // Display - Hero text, large prices
    static func display(_ size: CGFloat = 32) -> Font {
        .system(size: size, weight: .bold, design: .serif)
    }

    // Price - Always serif for luxury feel
    static func price(_ size: CGFloat = 18) -> Font {
        .system(size: size, weight: .bold, design: .serif)
    }

    // Heading - Section titles
    static func heading(_ size: CGFloat = 24) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }

    // Subheading - Card titles
    static func subheading(_ size: CGFloat = 17) -> Font {
        .system(size: size, weight: .medium, design: .default)
    }

    // Body - Regular text
    static func body(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }

    // Caption - Labels, metadata
    static func caption(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }

    // Arabic optimized fonts
    static func arabicHeading(_ size: CGFloat = 24) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func arabicBody(_ size: CGFloat = 16) -> Font {
        .system(size: size, weight: .medium, design: .default)
    }
}

// MARK: - Spacing
struct TSHSpacing {
    static let xxxs: CGFloat = 2
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    static let xxxl: CGFloat = 48
}

// MARK: - Corner Radius
struct TSHRadius {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let pill: CGFloat = 100
    static let circle: CGFloat = .infinity
}

// MARK: - Shadows
struct TSHShadow {
    // Subtle shadow for cards
    static func subtle() -> some View {
        Color.black.opacity(0.05)
    }

    // Medium shadow for elevated elements
    static let medium = (color: Color.black.opacity(0.1), radius: CGFloat(8), x: CGFloat(0), y: CGFloat(4))

    // Strong shadow for modals
    static let strong = (color: Color.black.opacity(0.15), radius: CGFloat(16), x: CGFloat(0), y: CGFloat(8))

    // Gold glow for premium buttons
    static let goldGlow = (color: TSHColors.gold.opacity(0.4), radius: CGFloat(12), x: CGFloat(0), y: CGFloat(4))
}

// MARK: - View Modifiers

// Card Style Modifier
struct TSHCardStyle: ViewModifier {
    var padding: CGFloat = TSHSpacing.md
    var cornerRadius: CGFloat = TSHRadius.lg
    var shadowEnabled: Bool = true

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(TSHColors.cardBackground)
            .cornerRadius(cornerRadius)
            .shadow(
                color: shadowEnabled ? .black.opacity(0.06) : .clear,
                radius: shadowEnabled ? 8 : 0,
                x: 0,
                y: shadowEnabled ? 4 : 0
            )
    }
}

// Premium Button Style
struct TSHPrimaryButtonStyle: ButtonStyle {
    var isEnabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                Group {
                    if isEnabled {
                        LinearGradient.goldGradient
                    } else {
                        Color.gray.opacity(0.5)
                    }
                }
            )
            .cornerRadius(TSHRadius.md)
            .shadow(
                color: isEnabled ? TSHColors.gold.opacity(0.3) : .clear,
                radius: isEnabled ? 8 : 0,
                x: 0,
                y: isEnabled ? 4 : 0
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// Secondary Button Style
struct TSHSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(TSHColors.gold)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(TSHColors.gold.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: TSHRadius.md)
                    .stroke(TSHColors.gold, lineWidth: 1.5)
            )
            .cornerRadius(TSHRadius.md)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// Outline Button Style
struct TSHOutlineButtonStyle: ButtonStyle {
    var color: Color = TSHColors.textSecondary

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundColor(color)
            .padding(.horizontal, TSHSpacing.md)
            .padding(.vertical, TSHSpacing.sm)
            .background(Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: TSHRadius.sm)
                    .stroke(color.opacity(0.5), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - View Extensions
extension View {
    // Apply TSH card style
    func tshCard(padding: CGFloat = TSHSpacing.md, cornerRadius: CGFloat = TSHRadius.lg, shadow: Bool = true) -> some View {
        modifier(TSHCardStyle(padding: padding, cornerRadius: cornerRadius, shadowEnabled: shadow))
    }

    // Apply RTL environment
    func tshRTL() -> some View {
        self.environment(\.layoutDirection, .rightToLeft)
    }

    // Shimmer loading effect
    func tshShimmer(isActive: Bool = true) -> some View {
        self.modifier(ShimmerModifier(isActive: isActive))
    }

    // Bounce animation on tap
    func tshBounce() -> some View {
        self.modifier(BounceModifier())
    }

    // Slide in animation
    func tshSlideIn(from edge: Edge = .trailing, delay: Double = 0) -> some View {
        self.modifier(SlideInModifier(edge: edge, delay: delay))
    }

    // Fade in animation
    func tshFadeIn(delay: Double = 0) -> some View {
        self.modifier(FadeInModifier(delay: delay))
    }

    // Scale in animation
    func tshScaleIn(delay: Double = 0) -> some View {
        self.modifier(ScaleInModifier(delay: delay))
    }

    // Glass morphism effect
    func tshGlass(cornerRadius: CGFloat = TSHRadius.lg) -> some View {
        self
            .background(.ultraThinMaterial)
            .cornerRadius(cornerRadius)
    }

    // Premium glow effect
    func tshGlow(color: Color = TSHColors.gold, radius: CGFloat = 12) -> some View {
        self
            .shadow(color: color.opacity(0.4), radius: radius, x: 0, y: 4)
    }
}

// MARK: - Animation Modifiers

struct ShimmerModifier: ViewModifier {
    let isActive: Bool
    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    if isActive {
                        LinearGradient(
                            colors: [
                                .clear,
                                .white.opacity(0.4),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geometry.size.width * 2)
                        .offset(x: phase * geometry.size.width * 2 - geometry.size.width)
                        .onAppear {
                            withAnimation(
                                .linear(duration: 1.5)
                                .repeatForever(autoreverses: false)
                            ) {
                                phase = 1
                            }
                        }
                    }
                }
            )
            .mask(content)
    }
}

struct BounceModifier: ViewModifier {
    @State private var isPressed = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isPressed)
            .onTapGesture {
                isPressed = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    isPressed = false
                }
            }
    }
}

struct SlideInModifier: ViewModifier {
    let edge: Edge
    let delay: Double
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .offset(x: offsetX, y: offsetY)
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(delay)) {
                    isVisible = true
                }
            }
    }

    private var offsetX: CGFloat {
        guard !isVisible else { return 0 }
        switch edge {
        case .leading: return -50
        case .trailing: return 50
        default: return 0
        }
    }

    private var offsetY: CGFloat {
        guard !isVisible else { return 0 }
        switch edge {
        case .top: return -50
        case .bottom: return 50
        default: return 0
        }
    }
}

struct FadeInModifier: ViewModifier {
    let delay: Double
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                withAnimation(.easeOut(duration: 0.4).delay(delay)) {
                    isVisible = true
                }
            }
    }
}

struct ScaleInModifier: ViewModifier {
    let delay: Double
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isVisible ? 1 : 0.8)
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(delay)) {
                    isVisible = true
                }
            }
    }
}

// MARK: - Haptic Feedback
struct TSHHaptics {
    // Impact feedback types
    enum ImpactStyle {
        case light, medium, heavy, soft, rigid
    }

    // Notification types
    enum NotificationType {
        case success, warning, error
    }

    // Original API
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func heavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    // Alternate API with enum parameters
    static func impact(_ style: ImpactStyle) {
        switch style {
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .heavy:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .soft:
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        case .rigid:
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        }
    }

    static func notification(_ type: NotificationType) {
        switch type {
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}

// MARK: - Preview Provider
#Preview("Design System") {
    ScrollView {
        VStack(spacing: TSHSpacing.xl) {
            // Colors
            VStack(alignment: .leading, spacing: TSHSpacing.sm) {
                Text("Colors")
                    .font(TSHTypography.heading())

                HStack(spacing: TSHSpacing.xs) {
                    ColorSwatch(color: TSHColors.gold, name: "Gold")
                    ColorSwatch(color: TSHColors.navy, name: "Navy")
                    ColorSwatch(color: TSHColors.success, name: "Success")
                    ColorSwatch(color: TSHColors.error, name: "Error")
                }
            }

            // Buttons
            VStack(alignment: .leading, spacing: TSHSpacing.sm) {
                Text("Buttons")
                    .font(TSHTypography.heading())

                Button("Primary Button") {}
                    .buttonStyle(TSHPrimaryButtonStyle())

                Button("Secondary Button") {}
                    .buttonStyle(TSHSecondaryButtonStyle())
            }

            // Cards
            VStack(alignment: .leading, spacing: TSHSpacing.sm) {
                Text("Cards")
                    .font(TSHTypography.heading())

                VStack(alignment: .leading, spacing: TSHSpacing.xs) {
                    Text("Premium Card")
                        .font(TSHTypography.subheading())
                    Text("With shadow and rounded corners")
                        .font(TSHTypography.caption())
                        .foregroundColor(TSHColors.textSecondary)
                }
                .tshCard()
            }
        }
        .padding(TSHSpacing.lg)
    }
    .background(TSHColors.primaryBackground)
}

struct ColorSwatch: View {
    let color: Color
    let name: String

    var body: some View {
        VStack(spacing: TSHSpacing.xxs) {
            RoundedRectangle(cornerRadius: TSHRadius.sm)
                .fill(color)
                .frame(width: 60, height: 60)
            Text(name)
                .font(TSHTypography.caption())
        }
    }
}
