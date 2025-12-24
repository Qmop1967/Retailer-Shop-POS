import SwiftUI

// MARK: - Main Tab View
struct MainTabView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var syncManager: SyncManager
    @EnvironmentObject var networkMonitor: NetworkMonitor

    @State private var selectedTab: Tab = .dashboard
    @State private var showNewSale = false

    enum Tab: Int, CaseIterable {
        case dashboard = 0
        case products = 1
        case newSale = 2
        case customers = 3
        case settings = 4

        var title: String {
            switch self {
            case .dashboard: return "الرئيسية"
            case .products: return "المنتجات"
            case .newSale: return "بيع جديد"
            case .customers: return "العملاء"
            case .settings: return "الإعدادات"
            }
        }

        var icon: String {
            switch self {
            case .dashboard: return "house.fill"
            case .products: return "cube.box.fill"
            case .newSale: return "plus.circle.fill"
            case .customers: return "person.2.fill"
            case .settings: return "gearshape.fill"
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Main Content
            TabView(selection: $selectedTab) {
                DashboardView()
                    .tag(Tab.dashboard)

                ProductListView()
                    .tag(Tab.products)

                // Placeholder for center button
                Color.clear
                    .tag(Tab.newSale)

                CustomerListView()
                    .tag(Tab.customers)

                SettingsView()
                    .tag(Tab.settings)
            }

            // Custom Tab Bar
            customTabBar

            // Offline Banner
            if !networkMonitor.isConnected {
                offlineBanner
            }
        }
        .sheet(isPresented: $showNewSale) {
            NewSaleView()
                .environmentObject(authViewModel)
                .environmentObject(syncManager)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Custom Tab Bar
    private var customTabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                if tab == .newSale {
                    // Center button (New Sale)
                    newSaleButton
                } else {
                    tabButton(tab)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background(
            Color.white
                .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: -4)
        )
    }

    // MARK: - Tab Button
    private func tabButton(_ tab: Tab) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.icon)
                    .font(.system(size: 22))

                Text(tab.title)
                    .font(.caption2)
            }
            .foregroundColor(selectedTab == tab ? .tshPrimary : .tshTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }

    // MARK: - New Sale Button
    private var newSaleButton: some View {
        Button {
            showNewSale = true
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(Color.tshPrimary)
                        .frame(width: 56, height: 56)
                        .shadow(color: Color.tshPrimary.opacity(0.4), radius: 8, x: 0, y: 4)

                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                }
                .offset(y: -16)

                Text("بيع جديد")
                    .font(.caption2)
                    .foregroundColor(.tshPrimary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Offline Banner
    private var offlineBanner: some View {
        VStack {
            HStack {
                Text("الوضع غير متصل - سيتم المزامنة عند الاتصال")
                    .font(.caption)
                    .foregroundColor(.white)

                Image(systemName: "wifi.slash")
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.tshWarning)
            .cornerRadius(8)
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top, 8)
    }
}

// MARK: - Preview
#Preview {
    MainTabView()
        .environmentObject(AuthViewModel())
        .environmentObject(SyncManager.shared)
        .environmentObject(NetworkMonitor.shared)
}
