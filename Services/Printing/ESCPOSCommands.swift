import Foundation

// MARK: - ESC/POS Commands
/// Standard ESC/POS protocol commands for thermal printers
enum ESCPOSCommands {
    // MARK: - Printer Control
    /// Initialize printer (reset to default state)
    static let initialize: [UInt8] = [0x1B, 0x40]

    /// Cut paper (full cut)
    static let cutPaper: [UInt8] = [0x1D, 0x56, 0x00]

    /// Cut paper (partial cut)
    static let partialCut: [UInt8] = [0x1D, 0x56, 0x01]

    /// Feed and cut paper
    static let feedAndCut: [UInt8] = [0x1D, 0x56, 0x42, 0x00]

    /// Line feed
    static let lineFeed: [UInt8] = [0x0A]

    /// Print and line feed
    static let printAndLineFeed: [UInt8] = [0x0A]

    /// Feed n lines
    static func feedLines(_ n: UInt8) -> [UInt8] {
        return [0x1B, 0x64, n]
    }

    // MARK: - Text Alignment
    /// Align left
    static let alignLeft: [UInt8] = [0x1B, 0x61, 0x00]

    /// Align center
    static let alignCenter: [UInt8] = [0x1B, 0x61, 0x01]

    /// Align right
    static let alignRight: [UInt8] = [0x1B, 0x61, 0x02]

    // MARK: - Text Style
    /// Bold on
    static let boldOn: [UInt8] = [0x1B, 0x45, 0x01]

    /// Bold off
    static let boldOff: [UInt8] = [0x1B, 0x45, 0x00]

    /// Underline on (1 dot)
    static let underlineOn: [UInt8] = [0x1B, 0x2D, 0x01]

    /// Underline off
    static let underlineOff: [UInt8] = [0x1B, 0x2D, 0x00]

    /// Double height on
    static let doubleHeightOn: [UInt8] = [0x1B, 0x21, 0x10]

    /// Double width on
    static let doubleWidthOn: [UInt8] = [0x1B, 0x21, 0x20]

    /// Double size (width + height)
    static let doubleSizeOn: [UInt8] = [0x1B, 0x21, 0x30]

    /// Normal size
    static let normalSize: [UInt8] = [0x1B, 0x21, 0x00]

    // MARK: - Character Set
    /// Select Arabic character set (Code Page 864)
    static let arabicCodePage: [UInt8] = [0x1B, 0x74, 0x1C]

    /// Select UTF-8 mode (if supported)
    static let utf8Mode: [UInt8] = [0x1B, 0x52, 0x00]

    // MARK: - Line Spacing
    /// Default line spacing
    static let defaultLineSpacing: [UInt8] = [0x1B, 0x32]

    /// Set line spacing to n dots
    static func setLineSpacing(_ n: UInt8) -> [UInt8] {
        return [0x1B, 0x33, n]
    }

    // MARK: - Barcode Printing
    /// Print barcode (Code 39)
    static func printBarcode(_ data: String) -> [UInt8] {
        var command: [UInt8] = [
            0x1D, 0x68, 0x50,  // Set barcode height (80 dots)
            0x1D, 0x77, 0x02,  // Set barcode width (2)
            0x1D, 0x48, 0x02,  // Print HRI below barcode
            0x1D, 0x6B, 0x04   // Select Code39
        ]
        command.append(contentsOf: data.utf8.map { UInt8($0) })
        command.append(0x00) // Null terminator
        return command
    }

    // MARK: - QR Code
    /// Print QR code
    static func printQRCode(_ data: String, size: UInt8 = 6) -> [UInt8] {
        let dataBytes = Array(data.utf8)
        let pL = UInt8((dataBytes.count + 3) % 256)
        let pH = UInt8((dataBytes.count + 3) / 256)

        var command: [UInt8] = []

        // Set QR code model
        command.append(contentsOf: [0x1D, 0x28, 0x6B, 0x04, 0x00, 0x31, 0x41, 0x32, 0x00])

        // Set QR code size
        command.append(contentsOf: [0x1D, 0x28, 0x6B, 0x03, 0x00, 0x31, 0x43, size])

        // Set error correction level (L)
        command.append(contentsOf: [0x1D, 0x28, 0x6B, 0x03, 0x00, 0x31, 0x45, 0x30])

        // Store QR code data
        command.append(contentsOf: [0x1D, 0x28, 0x6B, pL, pH, 0x31, 0x50, 0x30])
        command.append(contentsOf: dataBytes)

        // Print QR code
        command.append(contentsOf: [0x1D, 0x28, 0x6B, 0x03, 0x00, 0x31, 0x51, 0x30])

        return command
    }

    // MARK: - Cash Drawer
    /// Open cash drawer
    static let openCashDrawer: [UInt8] = [0x1B, 0x70, 0x00, 0x19, 0xFA]

    // MARK: - Status
    /// Get printer status
    static let getStatus: [UInt8] = [0x10, 0x04, 0x01]

    // MARK: - Separator Lines
    /// Single line separator (32 chars for 58mm paper, 48 for 80mm)
    static func separator(width: Int = 32, char: String = "-") -> String {
        return String(repeating: char, count: width)
    }

    /// Double line separator
    static func doubleSeparator(width: Int = 32) -> String {
        return String(repeating: "=", count: width)
    }
}

// MARK: - Receipt Builder
/// Builds formatted receipt data for ESC/POS printers
class ReceiptBuilder {
    private var data: Data = Data()
    private let paperWidth: Int  // Characters per line

    // MARK: - Initialization
    init(paperWidth: Int = 32) {  // 32 for 58mm, 48 for 80mm
        self.paperWidth = paperWidth
        reset()
    }

    // MARK: - Reset
    func reset() -> ReceiptBuilder {
        data = Data()
        append(ESCPOSCommands.initialize)
        return self
    }

    // MARK: - Append Commands
    private func append(_ bytes: [UInt8]) {
        data.append(contentsOf: bytes)
    }

    private func appendText(_ text: String) {
        if let textData = text.data(using: .utf8) {
            data.append(textData)
        }
    }

    // MARK: - Text Methods
    func addText(_ text: String) -> ReceiptBuilder {
        appendText(text)
        return self
    }

    func addLine(_ text: String = "") -> ReceiptBuilder {
        appendText(text)
        append(ESCPOSCommands.lineFeed)
        return self
    }

    func addEmptyLine() -> ReceiptBuilder {
        append(ESCPOSCommands.lineFeed)
        return self
    }

    func addLines(_ count: Int) -> ReceiptBuilder {
        append(ESCPOSCommands.feedLines(UInt8(min(count, 255))))
        return self
    }

    // MARK: - Alignment
    func alignLeft() -> ReceiptBuilder {
        append(ESCPOSCommands.alignLeft)
        return self
    }

    func alignCenter() -> ReceiptBuilder {
        append(ESCPOSCommands.alignCenter)
        return self
    }

    func alignRight() -> ReceiptBuilder {
        append(ESCPOSCommands.alignRight)
        return self
    }

    // MARK: - Text Styles
    func bold(_ enabled: Bool = true) -> ReceiptBuilder {
        append(enabled ? ESCPOSCommands.boldOn : ESCPOSCommands.boldOff)
        return self
    }

    func doubleSize(_ enabled: Bool = true) -> ReceiptBuilder {
        append(enabled ? ESCPOSCommands.doubleSizeOn : ESCPOSCommands.normalSize)
        return self
    }

    func normalSize() -> ReceiptBuilder {
        append(ESCPOSCommands.normalSize)
        return self
    }

    // MARK: - Separators
    func addSeparator(_ char: String = "-") -> ReceiptBuilder {
        appendText(ESCPOSCommands.separator(width: paperWidth, char: char))
        append(ESCPOSCommands.lineFeed)
        return self
    }

    func addDoubleSeparator() -> ReceiptBuilder {
        appendText(ESCPOSCommands.doubleSeparator(width: paperWidth))
        append(ESCPOSCommands.lineFeed)
        return self
    }

    // MARK: - Two Column Layout (for RTL Arabic)
    /// Prints two items on same line - for Arabic RTL, value on left, label on right
    func addTwoColumns(left: String, right: String) -> ReceiptBuilder {
        let leftLen = left.count
        let rightLen = right.count
        let spaces = max(1, paperWidth - leftLen - rightLen)
        let line = left + String(repeating: " ", count: spaces) + right
        return addLine(line)
    }

    // MARK: - Receipt Item Line
    /// Format: quantity x price = total (right aligned for Arabic)
    func addItemLine(name: String, qty: Int, price: Decimal, total: Decimal) -> ReceiptBuilder {
        // Item name on first line
        _ = alignRight()
        _ = addLine(name)

        // Details on second line (left side)
        _ = alignLeft()
        let details = "  \(qty) x \(CurrencyFormatter.formatIQD(price)) = \(CurrencyFormatter.formatIQD(total))"
        _ = addLine(details)

        return self
    }

    // MARK: - Barcode & QR
    func addBarcode(_ data: String) -> ReceiptBuilder {
        _ = alignCenter()
        append(ESCPOSCommands.printBarcode(data))
        append(ESCPOSCommands.lineFeed)
        return self
    }

    func addQRCode(_ data: String, size: UInt8 = 6) -> ReceiptBuilder {
        _ = alignCenter()
        append(ESCPOSCommands.printQRCode(data, size: size))
        append(ESCPOSCommands.lineFeed)
        return self
    }

    // MARK: - Finalize
    func cutPaper() -> ReceiptBuilder {
        append(ESCPOSCommands.feedLines(3))
        append(ESCPOSCommands.feedAndCut)
        return self
    }

    func openCashDrawer() -> ReceiptBuilder {
        append(ESCPOSCommands.openCashDrawer)
        return self
    }

    // MARK: - Build
    func build() -> Data {
        return data
    }
}
