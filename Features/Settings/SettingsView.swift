import SwiftUI

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var syncManager: SyncManager
    @EnvironmentObject var networkMonitor: NetworkMonitor

    @StateObject private var zohoAuth = ZohoAuthService.shared
    @StateObject private var printerManager = BluetoothPrinterManager.shared
    @State private var showLogoutAlert = false
    @State private var showZohoSetup = false
    @State private var showPrinterSettings = false

    var body: some View {
        NavigationStack {
            List {
                // Account Section
                accountSection

                // Zoho Section
                zohoSection

                // Printer Section
                printerSection

                // Sync Section
                syncSection

                // About Section
                aboutSection

                // Logout
                logoutSection
            }
            .navigationTitle("الإعدادات")
            .navigationBarTitleDisplayMode(.large)
            .alert("تسجيل الخروج", isPresented: $showLogoutAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("خروج", role: .destructive) {
                    authViewModel.logout()
                }
            } message: {
                Text("هل تريد تسجيل الخروج؟")
            }
            .sheet(isPresented: $showZohoSetup) {
                ZohoSetupView()
            }
            .sheet(isPresented: $showPrinterSettings) {
                PrinterSettingsView()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Account Section
    private var accountSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(authViewModel.currentUser?.email ?? "")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(authViewModel.currentUser?.name ?? "")
                        .font(.headline)
                        .foregroundColor(.tshTextPrimary)

                    Text("البائع")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                }

                Circle()
                    .fill(Color.tshPrimary.opacity(0.1))
                    .frame(width: 50, height: 50)
                    .overlay(
                        Text(String((authViewModel.currentUser?.name ?? "م").prefix(1)))
                            .font(.headline)
                            .foregroundColor(.tshPrimary)
                    )
            }
            .padding(.vertical, 8)
        } header: {
            Text("الحساب")
        }
    }

    // MARK: - Zoho Section
    private var zohoSection: some View {
        Section {
            // Connection Status
            HStack {
                HStack(spacing: 4) {
                    Circle()
                        .fill(zohoAuth.isAuthenticated ? Color.tshSuccess : Color.tshError)
                        .frame(width: 10, height: 10)

                    Text(zohoAuth.isAuthenticated ? "متصل" : "غير متصل")
                        .font(.caption)
                        .foregroundColor(zohoAuth.isAuthenticated ? .tshSuccess : .tshError)
                }

                Spacer()

                Text("حالة Zoho")
                    .foregroundColor(.tshTextSecondary)

                Image(systemName: "link.circle.fill")
                    .foregroundColor(zohoAuth.isAuthenticated ? .tshSuccess : .tshTextSecondary)
            }

            // Setup/Manage Button
            Button {
                showZohoSetup = true
            } label: {
                HStack {
                    Image(systemName: zohoAuth.isAuthenticated ? "gear" : "link")
                    Spacer()
                    Text(zohoAuth.isAuthenticated ? "إدارة الاتصال" : "ربط حساب Zoho")
                }
            }
        } header: {
            Text("Zoho Books & Inventory")
        } footer: {
            Text("المنظمة: \(ZohoConfig.organizationId)")
        }
    }

    // MARK: - Printer Section
    private var printerSection: some View {
        Section {
            // Printer Status
            HStack {
                HStack(spacing: 4) {
                    Circle()
                        .fill(printerManager.connectionState.isConnected ? Color.tshSuccess : Color.tshError)
                        .frame(width: 10, height: 10)

                    Text(printerManager.connectionState.isConnected ? "متصلة" : "غير متصلة")
                        .font(.caption)
                        .foregroundColor(printerManager.connectionState.isConnected ? .tshSuccess : .tshError)
                }

                Spacer()

                Text("حالة الطابعة")
                    .foregroundColor(.tshTextSecondary)

                Image(systemName: "printer.fill")
                    .foregroundColor(printerManager.connectionState.isConnected ? .tshSuccess : .tshTextSecondary)
            }

            // Connected Printer Name
            if let printer = printerManager.connectedPrinter {
                HStack {
                    Text(printer.name)
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)

                    Spacer()

                    Text("الطابعة")
                        .foregroundColor(.tshTextSecondary)

                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.tshSuccess)
                        .font(.caption)
                }
            }

            // Open Printer Settings
            Button {
                showPrinterSettings = true
            } label: {
                HStack {
                    Image(systemName: printerManager.connectionState.isConnected ? "gear" : "link")
                    Spacer()
                    Text(printerManager.connectionState.isConnected ? "إعدادات الطابعة" : "اتصال بالطابعة")
                }
            }
        } header: {
            Text("الطابعة")
        } footer: {
            Text("POSbank Bluetooth")
        }
    }

    // MARK: - Sync Section
    private var syncSection: some View {
        Section {
            // Connection Status
            HStack {
                HStack(spacing: 4) {
                    Circle()
                        .fill(networkMonitor.isConnected ? Color.tshSuccess : Color.tshError)
                        .frame(width: 10, height: 10)

                    Text(networkMonitor.isConnected ? "متصل" : "غير متصل")
                        .font(.caption)
                        .foregroundColor(networkMonitor.isConnected ? .tshSuccess : .tshError)
                }

                Spacer()

                Text("حالة الاتصال")
                    .foregroundColor(.tshTextSecondary)

                Image(systemName: networkMonitor.isConnected ? "wifi" : "wifi.slash")
                    .foregroundColor(networkMonitor.isConnected ? .tshSuccess : .tshError)
            }

            // Last Sync
            HStack {
                if let lastSync = syncManager.lastSyncDate {
                    Text(ArabicDateFormatter.format(lastSync))
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                } else {
                    Text("لم تتم المزامنة بعد")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                }

                Spacer()

                Text("آخر مزامنة")
                    .foregroundColor(.tshTextSecondary)

                Image(systemName: "clock")
                    .foregroundColor(.tshTextSecondary)
            }

            // Pending Items
            if syncManager.pendingItemsCount > 0 {
                HStack {
                    Text("\(syncManager.pendingItemsCount)")
                        .font(.caption)
                        .foregroundColor(.tshWarning)

                    Spacer()

                    Text("عناصر بانتظار المزامنة")
                        .foregroundColor(.tshTextSecondary)

                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundColor(.tshWarning)
                }
            }

            // Sync Now Button
            Button {
                Task {
                    await syncManager.syncAll()
                }
            } label: {
                HStack {
                    if syncManager.isSyncing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }

                    Spacer()

                    Text(syncManager.isSyncing ? "جاري المزامنة..." : "مزامنة الآن")
                }
            }
            .disabled(!networkMonitor.isConnected || syncManager.isSyncing)
        } header: {
            Text("المزامنة")
        }
    }

    // MARK: - About Section
    private var aboutSection: some View {
        Section {
            HStack {
                Text("1.0.0")
                    .foregroundColor(.tshTextSecondary)
                Spacer()
                Text("الإصدار")
                Image(systemName: "info.circle")
                    .foregroundColor(.tshTextSecondary)
            }

            HStack {
                Text("TSH Retail Dora")
                    .foregroundColor(.tshTextSecondary)
                Spacer()
                Text("المتجر")
                Image(systemName: "building.2")
                    .foregroundColor(.tshTextSecondary)
            }
        } header: {
            Text("حول التطبيق")
        }
    }

    // MARK: - Logout Section
    private var logoutSection: some View {
        Section {
            Button(role: .destructive) {
                showLogoutAlert = true
            } label: {
                HStack {
                    Spacer()
                    Text("تسجيل الخروج")
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                }
                .foregroundColor(.tshError)
            }
        }
    }
}

// MARK: - Preview
#Preview {
    SettingsView()
        .environmentObject(AuthViewModel())
        .environmentObject(SyncManager.shared)
        .environmentObject(NetworkMonitor.shared)
}
