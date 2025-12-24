import SwiftUI

// MARK: - TSH Brand Colors
extension Color {
    // Primary brand colors
    static let tshPrimary = Color(hex: "#1E3A5F")       // Deep navy blue
    static let tshSecondary = Color(hex: "#2E5A88")    // Medium blue
    static let tshAccent = Color(hex: "#F5A623")       // Gold/Orange accent

    // Background colors
    static let tshBackground = Color(hex: "#F5F7FA")   // Light gray background
    static let tshCardBackground = Color.white
    static let tshDarkBackground = Color(hex: "#1A1A2E")

    // Text colors
    static let tshTextPrimary = Color(hex: "#1A1A2E")
    static let tshTextSecondary = Color(hex: "#6B7280")
    static let tshTextLight = Color.white

    // Status colors
    static let tshSuccess = Color(hex: "#10B981")      // Green
    static let tshWarning = Color(hex: "#F59E0B")      // Orange
    static let tshError = Color(hex: "#EF4444")        // Red
    static let tshInfo = Color(hex: "#3B82F6")         // Blue

    // Gradient
    static var tshGradient: LinearGradient {
        LinearGradient(
            colors: [tshPrimary, tshSecondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Hex Color Initializer
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - View Modifiers
extension View {
    /// Apply TSH card style
    func tshCard() -> some View {
        self
            .background(Color.tshCardBackground)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }

    /// Apply TSH primary button style
    func tshPrimaryButton() -> some View {
        self
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.tshPrimary)
            .cornerRadius(12)
    }

    /// Apply TSH secondary button style
    func tshSecondaryButton() -> some View {
        self
            .font(.headline)
            .foregroundColor(.tshPrimary)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.tshPrimary.opacity(0.1))
            .cornerRadius(12)
    }

    /// Apply status badge style
    func statusBadge(color: Color) -> some View {
        self
            .font(.caption)
            .fontWeight(.medium)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color)
            .cornerRadius(6)
    }
}

// Note: TSHPrimaryButtonStyle and TSHSecondaryButtonStyle are now defined in TSHDesignSystem.swift

// MARK: - Text Styles
extension Font {
    static let tshTitle = Font.system(size: 28, weight: .bold)
    static let tshHeadline = Font.system(size: 20, weight: .semibold)
    static let tshSubheadline = Font.system(size: 16, weight: .medium)
    static let tshBody = Font.system(size: 14, weight: .regular)
    static let tshCaption = Font.system(size: 12, weight: .regular)
    static let tshPrice = Font.system(size: 18, weight: .bold)
}
