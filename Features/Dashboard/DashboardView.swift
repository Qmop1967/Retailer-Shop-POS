import SwiftUI

// MARK: - Dashboard View
struct DashboardView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var syncManager: SyncManager
    @EnvironmentObject var networkMonitor: NetworkMonitor

    @StateObject private var viewModel = DashboardViewModel()

    // MARK: - Animation States
    @State private var headerOpacity: Double = 0
    @State private var headerOffset: CGFloat = -20
    @State private var statsOpacity: Double = 0
    @State private var statsScale: CGFloat = 0.9
    @State private var actionsOpacity: Double = 0
    @State private var actionsOffset: CGFloat = 30
    @State private var syncOpacity: Double = 0
    @State private var salesOpacity: Double = 0

    var body: some View {
        NavigationStack {
            ZStack {
                // Premium Background
                TSHColors.backgroundPrimary
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Welcome Header
                        welcomeHeader
                            .opacity(headerOpacity)
                            .offset(y: headerOffset)

                        // Today's Stats
                        todayStatsSection
                            .opacity(statsOpacity)
                            .scaleEffect(statsScale)

                        // Quick Actions
                        quickActionsSection
                            .opacity(actionsOpacity)
                            .offset(y: actionsOffset)

                        // Sync Status
                        syncStatusSection
                            .opacity(syncOpacity)

                        // Recent Sales
                        recentSalesSection
                            .opacity(salesOpacity)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("الرئيسية")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    syncButton
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    notificationButton
                }
            }
            .refreshable {
                await viewModel.refreshData()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            viewModel.loadTodaySummary(salespersonId: authViewModel.currentUser?.id ?? "")
            animateEntrance()
        }
    }

    // MARK: - Entrance Animation
    private func animateEntrance() {
        // Header
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
            headerOpacity = 1
            headerOffset = 0
        }

        // Stats
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.2)) {
            statsOpacity = 1
            statsScale = 1
        }

        // Quick Actions
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.35)) {
            actionsOpacity = 1
            actionsOffset = 0
        }

        // Sync Status
        withAnimation(.easeOut(duration: 0.4).delay(0.5)) {
            syncOpacity = 1
        }

        // Recent Sales
        withAnimation(.easeOut(duration: 0.4).delay(0.6)) {
            salesOpacity = 1
        }
    }

    // MARK: - Welcome Header
    private var welcomeHeader: some View {
        HStack(spacing: 16) {
            // Date Badge
            VStack(alignment: .leading, spacing: 4) {
                Text("اليوم")
                    .font(.caption)
                    .foregroundColor(TSHColors.textSecondary)

                Text(ArabicDateFormatter.formatDateOnly(Date()))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(TSHColors.textPrimary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(TSHColors.backgroundSecondary)
            )

            Spacer()

            // Welcome Text
            VStack(alignment: .trailing, spacing: 4) {
                Text("مرحباً")
                    .font(.subheadline)
                    .foregroundColor(TSHColors.textSecondary)

                Text(authViewModel.currentUser?.name ?? "البائع")
                    .font(.title2.weight(.bold))
                    .foregroundColor(TSHColors.textPrimary)
            }

            // Avatar
            ZStack {
                Circle()
                    .fill(LinearGradient.goldGradient)
                    .frame(width: 50, height: 50)

                Text(String(authViewModel.currentUser?.name.prefix(1) ?? "U"))
                    .font(.title2.weight(.bold))
                    .foregroundColor(.white)
            }
            .shadow(color: TSHColors.gold.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(TSHColors.backgroundSecondary)
                .shadow(color: Color.black.opacity(0.08), radius: 15, x: 0, y: 5)
        )
    }

    // MARK: - Today Stats Section
    private var todayStatsSection: some View {
        VStack(alignment: .trailing, spacing: 16) {
            // Section Header
            HStack {
                Image(systemName: "chart.bar.fill")
                    .font(.caption)
                    .foregroundColor(TSHColors.gold)

                Spacer()

                Text("مبيعات اليوم")
                    .font(.headline.weight(.bold))
                    .foregroundColor(TSHColors.textPrimary)
            }

            // Stats Grid
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                PremiumStatCard(
                    title: "إجمالي المبيعات",
                    value: viewModel.summary.formattedTotalSales,
                    icon: "banknote.fill",
                    gradient: LinearGradient.goldGradient,
                    isHighlighted: true
                )

                PremiumStatCard(
                    title: "عدد المعاملات",
                    value: "\(viewModel.summary.totalTransactions)",
                    icon: "doc.text.fill",
                    gradient: LinearGradient(
                        colors: [TSHColors.navy, TSHColors.navy.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    isHighlighted: false
                )

                PremiumStatCard(
                    title: "المبيعات النقدية",
                    value: viewModel.summary.formattedCashSales,
                    icon: "dollarsign.circle.fill",
                    gradient: LinearGradient(
                        colors: [Color.green.opacity(0.8), Color.green.opacity(0.5)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    isHighlighted: false
                )

                PremiumStatCard(
                    title: "المبيعات الآجلة",
                    value: viewModel.summary.formattedCreditSales,
                    icon: "creditcard.fill",
                    gradient: LinearGradient(
                        colors: [Color.orange.opacity(0.8), Color.orange.opacity(0.5)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    isHighlighted: false
                )
            }
        }
    }

    // MARK: - Quick Actions Section
    private var quickActionsSection: some View {
        VStack(alignment: .trailing, spacing: 16) {
            Text("إجراءات سريعة")
                .font(.headline.weight(.bold))
                .foregroundColor(TSHColors.textPrimary)

            HStack(spacing: 12) {
                PremiumQuickAction(
                    title: "بيع جديد",
                    icon: "cart.fill.badge.plus",
                    color: TSHColors.gold,
                    isPrimary: true
                ) {
                    TSHHaptics.impact(.medium)
                    // Navigate to new sale
                }

                PremiumQuickAction(
                    title: "مسح باركود",
                    icon: "barcode.viewfinder",
                    color: TSHColors.navy,
                    isPrimary: false
                ) {
                    TSHHaptics.impact(.light)
                    // Open barcode scanner
                }

                PremiumQuickAction(
                    title: "البحث",
                    icon: "magnifyingglass",
                    color: TSHColors.navy,
                    isPrimary: false
                ) {
                    TSHHaptics.impact(.light)
                    // Open search
                }
            }
        }
    }

    // MARK: - Sync Status Section
    private var syncStatusSection: some View {
        VStack(spacing: 12) {
            // Zoho Connection Status
            HStack(spacing: 12) {
                // Zoho Icon
                ZStack {
                    Circle()
                        .fill(viewModel.isZohoConnected ? Color.green.opacity(0.15) : Color.orange.opacity(0.15))
                        .frame(width: 40, height: 40)

                    Image(systemName: viewModel.isZohoConnected ? "checkmark.circle.fill" : "link.circle")
                        .font(.system(size: 18))
                        .foregroundColor(viewModel.isZohoConnected ? .green : .orange)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Zoho \(viewModel.isZohoConnected ? "متصل" : "غير متصل")")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(TSHColors.textPrimary)

                    if viewModel.isZohoConnected {
                        Text("\(viewModel.productCount) منتج • \(viewModel.customerCount) عميل")
                            .font(.caption)
                            .foregroundColor(TSHColors.textSecondary)
                    } else {
                        Text("اضغط لربط حسابك")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }

                Spacer()

                if !viewModel.isZohoConnected {
                    NavigationLink {
                        ZohoSetupView()
                    } label: {
                        Text("ربط")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.orange))
                    }
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(TSHColors.backgroundTertiary)
            )

            // Network & Sync Status
            HStack(spacing: 16) {
                // Connection Status
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(networkMonitor.isConnected ? Color.green : Color.red)
                            .frame(width: 10, height: 10)

                        if networkMonitor.isConnected {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 10, height: 10)
                                .scaleEffect(1.5)
                                .opacity(0.3)
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(networkMonitor.isConnected ? "الإنترنت متصل" : "غير متصل")
                            .font(.caption.weight(.medium))
                            .foregroundColor(TSHColors.textPrimary)

                        if let lastSync = syncManager.lastSyncDate {
                            Text(ArabicDateFormatter.format(lastSync))
                                .font(.caption2)
                                .foregroundColor(TSHColors.textSecondary)
                        }
                    }
                }

                Spacer()

                // Pending Items
                if syncManager.pendingItemsCount > 0 {
                    HStack(spacing: 6) {
                        Text("\(syncManager.pendingItemsCount)")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.white)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(Color.orange))

                        Text("بانتظار المزامنة")
                            .font(.caption)
                            .foregroundColor(TSHColors.textSecondary)
                    }
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundColor(.green)

                        Text("تمت المزامنة")
                            .font(.caption)
                            .foregroundColor(TSHColors.textSecondary)
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(TSHColors.backgroundSecondary)
        )
    }

    // MARK: - Recent Sales Section
    private var recentSalesSection: some View {
        VStack(alignment: .trailing, spacing: 16) {
            // Section Header
            HStack {
                NavigationLink {
                    SalesHistoryView()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.caption.weight(.semibold))
                        Text("عرض الكل")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundColor(TSHColors.gold)
                }

                Spacer()

                Text("آخر المبيعات")
                    .font(.headline.weight(.bold))
                    .foregroundColor(TSHColors.textPrimary)
            }

            // Sales List
            if viewModel.recentSales.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "cart")
                        .font(.system(size: 40))
                        .foregroundColor(TSHColors.textSecondary.opacity(0.5))

                    Text("لا توجد مبيعات اليوم")
                        .font(.subheadline)
                        .foregroundColor(TSHColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(viewModel.recentSales.prefix(5).enumerated()), id: \.element.id) { index, sale in
                        PremiumSaleRow(sale: sale)

                        if index < min(4, viewModel.recentSales.count - 1) {
                            Divider()
                                .padding(.horizontal, 8)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(TSHColors.backgroundSecondary)
                .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
        )
    }

    // MARK: - Sync Button
    private var syncButton: some View {
        Button {
            TSHHaptics.impact(.medium)
            Task {
                await syncManager.syncAll()
            }
        } label: {
            ZStack {
                Circle()
                    .fill(TSHColors.backgroundSecondary)
                    .frame(width: 36, height: 36)

                if syncManager.isSyncing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: TSHColors.gold))
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(networkMonitor.isConnected ? TSHColors.gold : TSHColors.textSecondary)
                }
            }
        }
        .disabled(syncManager.isSyncing || !networkMonitor.isConnected)
    }

    // MARK: - Notification Button
    private var notificationButton: some View {
        Button {
            TSHHaptics.impact(.light)
            // Open notifications
        } label: {
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(TSHColors.backgroundSecondary)
                    .frame(width: 36, height: 36)

                Image(systemName: "bell.fill")
                    .font(.system(size: 14))
                    .foregroundColor(TSHColors.textPrimary)

                // Notification Badge (if any)
                if syncManager.pendingItemsCount > 0 {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .offset(x: 2, y: -2)
                }
            }
        }
    }
}

// MARK: - Premium Stat Card
struct PremiumStatCard: View {
    let title: String
    let value: String
    let icon: String
    let gradient: LinearGradient
    let isHighlighted: Bool

    @State private var isPressed = false

    var body: some View {
        VStack(alignment: .trailing, spacing: 12) {
            // Icon
            HStack {
                Spacer()

                ZStack {
                    Circle()
                        .fill(isHighlighted ? Color.white.opacity(0.2) : TSHColors.backgroundTertiary)
                        .frame(width: 40, height: 40)

                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundColor(isHighlighted ? .white : TSHColors.textSecondary)
                }
            }

            Spacer()

            // Value
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .serif))
                .foregroundColor(isHighlighted ? .white : TSHColors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            // Title
            Text(title)
                .font(.caption)
                .foregroundColor(isHighlighted ? Color.white.opacity(0.8) : TSHColors.textSecondary)
        }
        .padding(16)
        .frame(height: 140)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(isHighlighted ? gradient : LinearGradient(colors: [TSHColors.backgroundSecondary], startPoint: .top, endPoint: .bottom))
                .shadow(
                    color: isHighlighted ? TSHColors.gold.opacity(0.3) : Color.black.opacity(0.05),
                    radius: isHighlighted ? 12 : 8,
                    x: 0,
                    y: isHighlighted ? 6 : 4
                )
        )
        .scaleEffect(isPressed ? 0.96 : 1.0)
        .onTapGesture {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isPressed = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    isPressed = false
                }
            }

            TSHHaptics.impact(.light)
        }
    }
}

// MARK: - Premium Quick Action
struct PremiumQuickAction: View {
    let title: String
    let icon: String
    let color: Color
    let isPrimary: Bool
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isPressed = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    isPressed = false
                }
                action()
            }
        }) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(isPrimary ? LinearGradient.goldGradient : LinearGradient(colors: [TSHColors.backgroundTertiary], startPoint: .top, endPoint: .bottom))
                        .frame(width: 52, height: 52)
                        .shadow(
                            color: isPrimary ? TSHColors.gold.opacity(0.4) : Color.clear,
                            radius: 8,
                            x: 0,
                            y: 4
                        )

                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(isPrimary ? .white : color)
                }

                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundColor(TSHColors.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(TSHColors.backgroundSecondary)
            )
        }
        .scaleEffect(isPressed ? 0.94 : 1.0)
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Premium Sale Row
struct PremiumSaleRow: View {
    let sale: Sale

    var body: some View {
        HStack(spacing: 12) {
            // Amount
            VStack(alignment: .leading, spacing: 2) {
                Text(sale.formattedTotal)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundColor(TSHColors.gold)

                // Payment method badge
                Text(sale.paymentMethod.arabicLabel)
                    .font(.caption2.weight(.medium))
                    .foregroundColor(sale.paymentMethod == .cash ? .green : .orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(sale.paymentMethod == .cash ? Color.green.opacity(0.15) : Color.orange.opacity(0.15))
                    )
            }

            Spacer()

            // Customer & Time
            VStack(alignment: .trailing, spacing: 4) {
                Text(sale.customerName)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(TSHColors.textPrimary)
                    .lineLimit(1)

                Text(ArabicDateFormatter.formatTimeOnly(sale.createdAt))
                    .font(.caption)
                    .foregroundColor(TSHColors.textSecondary)
            }

            // Chevron
            Image(systemName: "chevron.left")
                .font(.caption)
                .foregroundColor(TSHColors.textSecondary.opacity(0.5))
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - Dashboard View Model
@MainActor
class DashboardViewModel: ObservableObject {
    @Published var summary = DailySummary(
        salespersonId: "",
        salespersonName: ""
    )
    @Published var recentSales: [Sale] = []
    @Published var isLoading = false
    @Published var isZohoConnected = false
    @Published var productCount = 0
    @Published var customerCount = 0

    private let zohoAuth = ZohoAuthService.shared
    private let inventoryService = ZohoInventoryService.shared
    private let booksService = ZohoBooksService.shared

    func loadTodaySummary(salespersonId: String) {
        // Check Zoho connection status
        isZohoConnected = zohoAuth.isAuthenticated

        // For now, using sample data
        summary = DailySummary(
            salespersonId: salespersonId,
            salespersonName: "محمد",
            totalSales: 2500000,
            totalTransactions: 12,
            cashSales: 1800000,
            creditSales: 700000
        )

        recentSales = [Sale.sample]

        // Load counts if connected to Zoho
        if isZohoConnected {
            Task {
                await loadZohoCounts()
            }
        }
    }

    // MARK: - Load Zoho Counts
    private func loadZohoCounts() async {
        do {
            let products = try await inventoryService.fetchAllItems()
            let customers = try await booksService.fetchAllCustomers()

            await MainActor.run {
                self.productCount = products.count
                self.customerCount = customers.count
            }
        } catch {
            // Silently fail - just won't show counts
            print("Failed to load Zoho counts: \(error)")
        }
    }

    func refreshData() async {
        isLoading = true
        TSHHaptics.impact(.light)

        // Check Zoho connection
        isZohoConnected = zohoAuth.isAuthenticated

        if isZohoConnected {
            await loadZohoCounts()
        }

        try? await Task.sleep(nanoseconds: 500_000_000)
        isLoading = false
        TSHHaptics.notification(.success)
    }
}

// MARK: - Preview
#Preview {
    DashboardView()
        .environmentObject(AuthViewModel())
        .environmentObject(SyncManager.shared)
        .environmentObject(NetworkMonitor.shared)
}
