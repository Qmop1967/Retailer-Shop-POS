import Foundation

// MARK: - Currency Formatter
/// Handles IQD (Iraqi Dinar) currency formatting
struct CurrencyFormatter {
    // MARK: - Shared Formatter
    private static let iqdFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "ar_IQ")
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 0
        formatter.groupingSeparator = ","
        return formatter
    }()

    // MARK: - Format IQD
    /// Formats a Decimal value as IQD currency
    /// - Parameter amount: The amount in IQD
    /// - Returns: Formatted string like "1,500,000 د.ع"
    static func formatIQD(_ amount: Decimal) -> String {
        let number = NSDecimalNumber(decimal: amount)
        let formatted = iqdFormatter.string(from: number) ?? "0"
        return "\(formatted) د.ع"
    }

    /// Formats a Decimal value as IQD without the currency symbol
    /// - Parameter amount: The amount in IQD
    /// - Returns: Formatted string like "1,500,000"
    static func formatIQDWithoutSymbol(_ amount: Decimal) -> String {
        let number = NSDecimalNumber(decimal: amount)
        return iqdFormatter.string(from: number) ?? "0"
    }

    // MARK: - Parse IQD
    /// Parses a string to Decimal, handling Arabic numerals
    /// - Parameter string: The input string
    /// - Returns: Decimal value or nil if parsing fails
    static func parseIQD(_ string: String) -> Decimal? {
        // Remove currency symbol and spaces
        let cleaned = string
            .replacingOccurrences(of: "د.ع", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespaces)

        // Convert Arabic numerals to Western
        let western = convertArabicToWesternNumerals(cleaned)

        return Decimal(string: western)
    }

    // MARK: - Arabic Numeral Conversion
    private static func convertArabicToWesternNumerals(_ string: String) -> String {
        let arabicNumerals = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
        var result = string
        for (index, arabic) in arabicNumerals.enumerated() {
            result = result.replacingOccurrences(of: arabic, with: String(index))
        }
        return result
    }
}

// MARK: - Date Formatter
struct ArabicDateFormatter {
    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_IQ")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private static let dateOnlyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_IQ")
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter
    }()

    private static let timeOnlyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_IQ")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    static func format(_ date: Date) -> String {
        return dateFormatter.string(from: date)
    }

    static func formatDateOnly(_ date: Date) -> String {
        return dateOnlyFormatter.string(from: date)
    }

    static func formatTimeOnly(_ date: Date) -> String {
        return timeOnlyFormatter.string(from: date)
    }

    static func isToday(_ date: Date) -> Bool {
        return Calendar.current.isDateInToday(date)
    }

    static func isYesterday(_ date: Date) -> Bool {
        return Calendar.current.isDateInYesterday(date)
    }

    static func relativeDate(_ date: Date) -> String {
        if isToday(date) {
            return "اليوم"
        } else if isYesterday(date) {
            return "أمس"
        } else {
            return formatDateOnly(date)
        }
    }
}
