import Foundation
import CoreBluetooth
import Combine

// MARK: - Printer State
enum PrinterConnectionState: Equatable {
    case disconnected
    case scanning
    case connecting
    case connected
    case error(String)

    var description: String {
        switch self {
        case .disconnected: return "غير متصل"
        case .scanning: return "جاري البحث..."
        case .connecting: return "جاري الاتصال..."
        case .connected: return "متصل"
        case .error(let msg): return "خطأ: \(msg)"
        }
    }

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}

// MARK: - Discovered Printer
struct DiscoveredPrinter: Identifiable, Equatable {
    let id: UUID
    let name: String
    let peripheral: CBPeripheral

    static func == (lhs: DiscoveredPrinter, rhs: DiscoveredPrinter) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Bluetooth Printer Manager
/// Manages Bluetooth connection to thermal printers (POSbank, etc.)
@MainActor
final class BluetoothPrinterManager: NSObject, ObservableObject {
    static let shared = BluetoothPrinterManager()

    // MARK: - Published Properties
    @Published var connectionState: PrinterConnectionState = .disconnected
    @Published var discoveredPrinters: [DiscoveredPrinter] = []
    @Published var connectedPrinter: DiscoveredPrinter?
    @Published var isPrinting = false

    // MARK: - Bluetooth Properties
    private var centralManager: CBCentralManager!
    private var connectedPeripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?

    // MARK: - Serial Port Service UUIDs (common for thermal printers)
    private let serialServiceUUID = CBUUID(string: "49535343-FE7D-4AE5-8FA9-9FAFD205E455")
    private let serialWriteUUID = CBUUID(string: "49535343-8841-43F4-A8D4-ECBE34729BB3")

    // Alternative UUIDs for different printer models
    private let alternativeServiceUUID = CBUUID(string: "E7810A71-73AE-499D-8C15-FAA9AEF0C3F2")
    private let alternativeWriteUUID = CBUUID(string: "BEF8D6C9-9C21-4C9E-B632-BD58C1009F9F")

    // MARK: - Pending Operations
    private var pendingData: Data?
    private var printCompletion: ((Result<Void, Error>) -> Void)?

    // MARK: - Saved Printer (UserDefaults)
    private let savedPrinterKey = "savedPrinterUUID"

    // MARK: - Initialization
    private override init() {
        super.init()
        centralManager = CBCentralManager(delegate: nil, queue: nil)
        centralManager.delegate = self
    }

    // MARK: - Public Methods

    /// Start scanning for Bluetooth printers
    func startScanning() {
        guard centralManager.state == .poweredOn else {
            connectionState = .error("البلوتوث غير مفعل")
            return
        }

        discoveredPrinters = []
        connectionState = .scanning

        // Scan for all devices (printers don't always advertise specific services)
        centralManager.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
        )

        // Stop scanning after 10 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            self?.stopScanning()
        }
    }

    /// Stop scanning for devices
    func stopScanning() {
        centralManager.stopScan()
        if connectionState == .scanning {
            connectionState = .disconnected
        }
    }

    /// Connect to a discovered printer
    func connect(to printer: DiscoveredPrinter) {
        stopScanning()
        connectionState = .connecting
        connectedPeripheral = printer.peripheral
        centralManager.connect(printer.peripheral, options: nil)
    }

    /// Connect to saved printer
    func connectToSavedPrinter() {
        guard let savedUUID = UserDefaults.standard.string(forKey: savedPrinterKey),
              let uuid = UUID(uuidString: savedUUID) else {
            return
        }

        // Try to retrieve the peripheral
        let peripherals = centralManager.retrievePeripherals(withIdentifiers: [uuid])
        if let peripheral = peripherals.first {
            connectionState = .connecting
            connectedPeripheral = peripheral
            centralManager.connect(peripheral, options: nil)
        }
    }

    /// Disconnect from current printer
    func disconnect() {
        if let peripheral = connectedPeripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
        cleanup()
    }

    /// Print data to connected printer
    func print(data: Data, completion: @escaping (Result<Void, Error>) -> Void) {
        guard connectionState.isConnected,
              let characteristic = writeCharacteristic,
              let peripheral = connectedPeripheral else {
            completion(.failure(PrinterError.notConnected))
            return
        }

        isPrinting = true
        printCompletion = completion

        // Send data in chunks (max 20 bytes per write for BLE)
        sendDataInChunks(data, to: peripheral, characteristic: characteristic)
    }

    /// Print receipt using ReceiptBuilder
    func printReceipt(_ builder: ReceiptBuilder, completion: @escaping (Result<Void, Error>) -> Void) {
        print(data: builder.build(), completion: completion)
    }

    // MARK: - Private Methods

    private func sendDataInChunks(_ data: Data, to peripheral: CBPeripheral, characteristic: CBCharacteristic) {
        let chunkSize = 20  // BLE max payload
        var offset = 0

        while offset < data.count {
            let end = min(offset + chunkSize, data.count)
            let chunk = data.subdata(in: offset..<end)

            peripheral.writeValue(chunk, for: characteristic, type: .withResponse)
            offset = end
        }
    }

    private func cleanup() {
        connectedPeripheral = nil
        writeCharacteristic = nil
        connectedPrinter = nil
        connectionState = .disconnected
        isPrinting = false
    }

    private func savePrinter(_ peripheral: CBPeripheral) {
        UserDefaults.standard.set(peripheral.identifier.uuidString, forKey: savedPrinterKey)
    }
}

// MARK: - CBCentralManagerDelegate
extension BluetoothPrinterManager: CBCentralManagerDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            switch central.state {
            case .poweredOn:
                // Try to reconnect to saved printer
                connectToSavedPrinter()
            case .poweredOff:
                connectionState = .error("البلوتوث مغلق")
            case .unauthorized:
                connectionState = .error("يرجى السماح بالوصول للبلوتوث")
            case .unsupported:
                connectionState = .error("الجهاز لا يدعم البلوتوث")
            default:
                break
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                         advertisementData: [String: Any], rssi RSSI: NSNumber) {
        Task { @MainActor in
            // Filter by name - POSbank printers usually have identifiable names
            guard let name = peripheral.name, !name.isEmpty else { return }

            // Common printer name patterns
            let printerPatterns = ["POS", "Printer", "BT", "SPP", "Serial", "Thermal", "ESC"]
            let isPrinterLikely = printerPatterns.contains { name.uppercased().contains($0.uppercased()) }

            // Include all named devices or likely printers
            if !discoveredPrinters.contains(where: { $0.id == peripheral.identifier }) {
                let printer = DiscoveredPrinter(
                    id: peripheral.identifier,
                    name: name,
                    peripheral: peripheral
                )
                discoveredPrinters.append(printer)
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        Task { @MainActor in
            savePrinter(peripheral)
            peripheral.delegate = self
            peripheral.discoverServices([serialServiceUUID, alternativeServiceUUID])
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        Task { @MainActor in
            connectionState = .error(error?.localizedDescription ?? "فشل الاتصال")
            cleanup()
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        Task { @MainActor in
            if let error = error {
                connectionState = .error(error.localizedDescription)
            } else {
                connectionState = .disconnected
            }
            cleanup()
        }
    }
}

// MARK: - CBPeripheralDelegate
extension BluetoothPrinterManager: CBPeripheralDelegate {
    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        Task { @MainActor in
            if let error = error {
                connectionState = .error(error.localizedDescription)
                return
            }

            guard let services = peripheral.services else {
                connectionState = .error("لم يتم العثور على خدمات")
                return
            }

            for service in services {
                peripheral.discoverCharacteristics(
                    [serialWriteUUID, alternativeWriteUUID],
                    for: service
                )
            }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        Task { @MainActor in
            if let error = error {
                connectionState = .error(error.localizedDescription)
                return
            }

            guard let characteristics = service.characteristics else { return }

            for characteristic in characteristics {
                if characteristic.uuid == serialWriteUUID || characteristic.uuid == alternativeWriteUUID {
                    writeCharacteristic = characteristic
                    connectionState = .connected

                    // Find the printer in discovered list
                    if let printer = discoveredPrinters.first(where: { $0.id == peripheral.identifier }) {
                        connectedPrinter = printer
                    } else {
                        connectedPrinter = DiscoveredPrinter(
                            id: peripheral.identifier,
                            name: peripheral.name ?? "طابعة",
                            peripheral: peripheral
                        )
                    }

                    return
                }
            }

            // No write characteristic found, try discovering all characteristics
            for characteristic in characteristics {
                if characteristic.properties.contains(.write) || characteristic.properties.contains(.writeWithoutResponse) {
                    writeCharacteristic = characteristic
                    connectionState = .connected

                    if let printer = discoveredPrinters.first(where: { $0.id == peripheral.identifier }) {
                        connectedPrinter = printer
                    } else {
                        connectedPrinter = DiscoveredPrinter(
                            id: peripheral.identifier,
                            name: peripheral.name ?? "طابعة",
                            peripheral: peripheral
                        )
                    }
                    return
                }
            }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        Task { @MainActor in
            isPrinting = false

            if let error = error {
                printCompletion?(.failure(error))
            } else {
                printCompletion?(.success(()))
            }
            printCompletion = nil
        }
    }
}

// MARK: - Printer Errors
enum PrinterError: Error, LocalizedError {
    case notConnected
    case writeFailed
    case serviceNotFound
    case characteristicNotFound
    case bluetoothOff

    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "الطابعة غير متصلة"
        case .writeFailed:
            return "فشل إرسال البيانات"
        case .serviceNotFound:
            return "لم يتم العثور على خدمة الطابعة"
        case .characteristicNotFound:
            return "لم يتم العثور على خاصية الكتابة"
        case .bluetoothOff:
            return "البلوتوث غير مفعل"
        }
    }
}
