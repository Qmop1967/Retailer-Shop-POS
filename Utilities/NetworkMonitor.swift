import Foundation
import Network
import Combine

// MARK: - Network Monitor
/// Monitors network connectivity status
@MainActor
final class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()

    @Published var isConnected: Bool = true
    @Published var connectionType: ConnectionType = .unknown

    private let monitor: NWPathMonitor
    private let queue = DispatchQueue(label: "NetworkMonitor")

    enum ConnectionType {
        case wifi
        case cellular
        case wiredEthernet
        case unknown

        var arabicLabel: String {
            switch self {
            case .wifi: return "واي فاي"
            case .cellular: return "بيانات الهاتف"
            case .wiredEthernet: return "سلكي"
            case .unknown: return "غير معروف"
            }
        }

        var icon: String {
            switch self {
            case .wifi: return "wifi"
            case .cellular: return "antenna.radiowaves.left.and.right"
            case .wiredEthernet: return "cable.connector"
            case .unknown: return "questionmark.circle"
            }
        }
    }

    private init() {
        monitor = NWPathMonitor()
        startMonitoring()
    }

    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                self?.isConnected = path.status == .satisfied
                self?.updateConnectionType(path)
            }
        }
        monitor.start(queue: queue)
    }

    func stopMonitoring() {
        monitor.cancel()
    }

    private func updateConnectionType(_ path: NWPath) {
        if path.usesInterfaceType(.wifi) {
            connectionType = .wifi
        } else if path.usesInterfaceType(.cellular) {
            connectionType = .cellular
        } else if path.usesInterfaceType(.wiredEthernet) {
            connectionType = .wiredEthernet
        } else {
            connectionType = .unknown
        }
    }
}

// MARK: - Connectivity Banner View Model
extension NetworkMonitor {
    var statusMessage: String {
        if isConnected {
            return "متصل بالإنترنت"
        } else {
            return "غير متصل - الوضع غير متصل"
        }
    }

    var statusIcon: String {
        if isConnected {
            return "wifi"
        } else {
            return "wifi.slash"
        }
    }
}
