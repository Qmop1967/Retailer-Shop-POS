import SwiftUI

// MARK: - Customer List View
struct CustomerListView: View {
    @StateObject private var viewModel = CustomerListViewModel()
    @State private var searchText = ""
    @State private var selectedCustomer: Customer?
    @State private var showPaymentSheet = false
    @State private var showZohoSetup = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Zoho Connection Banner (if not connected)
                if viewModel.needsZohoConnection {
                    zohoConnectionBanner
                }

                // Error Banner
                if let error = viewModel.errorMessage {
                    errorBanner(error)
                }

                // Search Bar
                searchBar

                // Customer List
                customerList
            }
            .background(Color.tshBackground)
            .navigationTitle("العملاء")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    refreshButton
                }
            }
            .sheet(item: $selectedCustomer) { customer in
                CustomerDetailSheet(customer: customer)
            }
            .sheet(isPresented: $showZohoSetup) {
                ZohoSetupView()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            viewModel.loadCustomers()
        }
        .refreshable {
            await viewModel.refreshData()
        }
    }

    // MARK: - Zoho Connection Banner
    private var zohoConnectionBanner: some View {
        Button {
            showZohoSetup = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "link.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.white)

                VStack(alignment: .trailing, spacing: 2) {
                    Text("يعرض بيانات تجريبية")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)

                    Text("اضغط لربط Zoho وعرض العملاء الحقيقيين")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.9))
                }

                Spacer()

                Image(systemName: "chevron.left")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(12)
            .background(
                LinearGradient(
                    colors: [Color.orange, Color.orange.opacity(0.8)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
        }
    }

    // MARK: - Error Banner
    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.white)

            Text(message)
                .font(.caption)
                .foregroundColor(.white)
                .lineLimit(2)

            Spacer()

            Button {
                withAnimation {
                    viewModel.clearError()
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(12)
        .background(Color.red)
    }

    // MARK: - Refresh Button
    private var refreshButton: some View {
        Button {
            viewModel.loadCustomers()
        } label: {
            if viewModel.isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .tshPrimary))
                    .scaleEffect(0.8)
            } else {
                Image(systemName: "arrow.clockwise")
                    .foregroundColor(.tshPrimary)
            }
        }
        .disabled(viewModel.isLoading)
    }

    // MARK: - Search Bar
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.tshTextSecondary)

            TextField("ابحث عن عميل...", text: $searchText)
                .textFieldStyle(.plain)
                .multilineTextAlignment(.trailing)
                .onChange(of: searchText) { newValue in
                    viewModel.searchCustomers(query: newValue)
                }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    viewModel.searchCustomers(query: "")
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.tshTextSecondary)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .padding()
    }

    // MARK: - Customer List
    private var customerList: some View {
        ScrollView {
            if viewModel.isLoading {
                ProgressView()
                    .padding(.top, 50)
            } else if viewModel.filteredCustomers.isEmpty {
                emptyState
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.filteredCustomers) { customer in
                        CustomerRow(customer: customer) {
                            selectedCustomer = customer
                        }
                    }
                }
                .padding()
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2")
                .font(.system(size: 60))
                .foregroundColor(.tshTextSecondary.opacity(0.5))

            Text("لا يوجد عملاء")
                .font(.headline)
                .foregroundColor(.tshTextSecondary)
        }
        .padding(.top, 50)
    }
}

// MARK: - Customer Row
struct CustomerRow: View {
    let customer: Customer
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                // Credit Status Indicator
                VStack(alignment: .leading, spacing: 4) {
                    creditStatusBadge

                    Text(customer.formattedCreditBalance)
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                }

                Spacer()

                // Customer Info
                VStack(alignment: .trailing, spacing: 4) {
                    Text(customer.name)
                        .font(.headline)
                        .foregroundColor(.tshTextPrimary)

                    if let phone = customer.phone {
                        Text(phone)
                            .font(.caption)
                            .foregroundColor(.tshTextSecondary)
                    }

                    // Credit Info
                    HStack(spacing: 4) {
                        Text("الحد: \(customer.formattedCreditLimit)")
                            .font(.caption2)
                            .foregroundColor(.tshTextSecondary)
                    }
                }

                // Avatar
                Circle()
                    .fill(Color.tshPrimary.opacity(0.1))
                    .frame(width: 50, height: 50)
                    .overlay(
                        Text(String(customer.name.prefix(1)))
                            .font(.headline)
                            .foregroundColor(.tshPrimary)
                    )
            }
            .padding()
            .tshCard()
        }
    }

    private var creditStatusBadge: some View {
        Text(customer.creditStatus.arabicLabel)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(creditStatusColor)
            .cornerRadius(6)
    }

    private var creditStatusColor: Color {
        switch customer.creditStatus {
        case .available: return .tshSuccess
        case .nearLimit: return .tshWarning
        case .blocked: return .tshError
        }
    }
}

// MARK: - Customer Detail Sheet
struct CustomerDetailSheet: View {
    let customer: Customer
    @Environment(\.dismiss) private var dismiss
    @State private var showRecordPayment = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Customer Header
                    customerHeader

                    // Credit Info Card
                    creditInfoCard

                    // Contact Info
                    contactInfoCard

                    // Actions
                    actionsSection
                }
                .padding()
            }
            .background(Color.tshBackground)
            .navigationTitle("تفاصيل العميل")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إغلاق") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showRecordPayment) {
                RecordPaymentView(customer: customer)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var customerHeader: some View {
        VStack(spacing: 12) {
            Circle()
                .fill(Color.tshPrimary.opacity(0.1))
                .frame(width: 80, height: 80)
                .overlay(
                    Text(String(customer.name.prefix(1)))
                        .font(.largeTitle)
                        .foregroundColor(.tshPrimary)
                )

            Text(customer.name)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.tshTextPrimary)
        }
    }

    private var creditInfoCard: some View {
        VStack(spacing: 16) {
            Text("معلومات الائتمان")
                .font(.headline)
                .foregroundColor(.tshTextPrimary)
                .frame(maxWidth: .infinity, alignment: .trailing)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("المتبقي")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                    Text(customer.formattedAvailableCredit)
                        .font(.headline)
                        .foregroundColor(.tshSuccess)
                }

                Spacer()

                VStack(alignment: .center, spacing: 4) {
                    Text("المستحق")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                    Text(customer.formattedCreditBalance)
                        .font(.headline)
                        .foregroundColor(.tshWarning)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("الحد الأقصى")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                    Text(customer.formattedCreditLimit)
                        .font(.headline)
                        .foregroundColor(.tshPrimary)
                }
            }

            // Progress Bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.tshBackground)
                        .frame(height: 8)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(creditProgressColor)
                        .frame(width: geometry.size.width * customer.creditUtilization, height: 8)
                }
            }
            .frame(height: 8)
        }
        .padding()
        .tshCard()
    }

    private var creditProgressColor: Color {
        switch customer.creditStatus {
        case .available: return .tshSuccess
        case .nearLimit: return .tshWarning
        case .blocked: return .tshError
        }
    }

    private var contactInfoCard: some View {
        VStack(spacing: 12) {
            Text("معلومات الاتصال")
                .font(.headline)
                .foregroundColor(.tshTextPrimary)
                .frame(maxWidth: .infinity, alignment: .trailing)

            if let phone = customer.phone {
                HStack {
                    Button {
                        if let url = URL(string: "tel:\(phone)") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Image(systemName: "phone.fill")
                            .foregroundColor(.tshPrimary)
                    }

                    Spacer()

                    Text(phone)
                        .foregroundColor(.tshTextPrimary)

                    Image(systemName: "phone")
                        .foregroundColor(.tshTextSecondary)
                }
            }

            if let address = customer.address {
                HStack {
                    Spacer()

                    Text(address)
                        .foregroundColor(.tshTextPrimary)

                    Image(systemName: "location")
                        .foregroundColor(.tshTextSecondary)
                }
            }
        }
        .padding()
        .tshCard()
    }

    private var actionsSection: some View {
        VStack(spacing: 12) {
            Button {
                showRecordPayment = true
            } label: {
                HStack {
                    Image(systemName: "banknote")
                    Text("تسجيل دفعة")
                }
                .tshPrimaryButton()
            }

            NavigationLink {
                CustomerPaymentHistoryView(customer: customer)
            } label: {
                HStack {
                    Image(systemName: "clock.arrow.circlepath")
                    Text("سجل المدفوعات")
                }
                .tshSecondaryButton()
            }
        }
    }
}

// MARK: - Record Payment View
struct RecordPaymentView: View {
    let customer: Customer
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Amount Input
                VStack(alignment: .trailing, spacing: 8) {
                    Text("المبلغ")
                        .font(.subheadline)
                        .foregroundColor(.tshTextSecondary)

                    TextField("0", text: $amount)
                        .keyboardType(.numberPad)
                        .font(.system(size: 32, weight: .bold))
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)

                    Text("الرصيد المستحق: \(customer.formattedCreditBalance)")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                }

                // Notes
                VStack(alignment: .trailing, spacing: 8) {
                    Text("ملاحظات (اختياري)")
                        .font(.subheadline)
                        .foregroundColor(.tshTextSecondary)

                    TextField("", text: $notes)
                        .multilineTextAlignment(.trailing)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                }

                Spacer()

                // Submit Button
                Button {
                    // TODO: Record payment
                    dismiss()
                } label: {
                    Text("تسجيل الدفعة")
                        .tshPrimaryButton()
                }
                .disabled(amount.isEmpty)
            }
            .padding()
            .background(Color.tshBackground)
            .navigationTitle("تسجيل دفعة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إلغاء") {
                        dismiss()
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Payment History View
struct CustomerPaymentHistoryView: View {
    let customer: Customer

    var body: some View {
        List {
            // TODO: Show payment history
            Text("سجل المدفوعات")
        }
        .navigationTitle("سجل المدفوعات")
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Customer List View Model
@MainActor
class CustomerListViewModel: ObservableObject {
    @Published var customers: [Customer] = []
    @Published var filteredCustomers: [Customer] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var needsZohoConnection = false
    @Published var lastSyncTime: Date?

    private let zohoAuth = ZohoAuthService.shared
    private let booksService = ZohoBooksService.shared

    // MARK: - Load Customers
    func loadCustomers() {
        guard zohoAuth.isAuthenticated else {
            needsZohoConnection = true
            // Load sample data for demo/testing
            customers = Customer.samples
            filteredCustomers = customers
            return
        }

        needsZohoConnection = false
        isLoading = true
        errorMessage = nil

        Task {
            do {
                // Fetch customers from Zoho Books
                let zohoCustomers = try await booksService.fetchAllCustomers()

                await MainActor.run {
                    self.customers = zohoCustomers
                    self.filteredCustomers = zohoCustomers
                    self.lastSyncTime = Date()
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = "فشل تحميل العملاء: \(error.localizedDescription)"
                    self.isLoading = false

                    // Fall back to sample data on error
                    if self.customers.isEmpty {
                        self.customers = Customer.samples
                        self.filteredCustomers = self.customers
                    }
                }
            }
        }
    }

    // MARK: - Refresh Data
    func refreshData() async {
        loadCustomers()
    }

    // MARK: - Search Customers
    func searchCustomers(query: String) {
        if query.isEmpty {
            filteredCustomers = customers
        } else {
            filteredCustomers = customers.filter {
                $0.name.localizedCaseInsensitiveContains(query) ||
                ($0.phone?.localizedCaseInsensitiveContains(query) ?? false) ||
                ($0.email?.localizedCaseInsensitiveContains(query) ?? false)
            }
        }
    }

    // MARK: - Refresh Customer Balance
    func refreshCustomerBalance(_ customerId: String) async -> Decimal? {
        guard zohoAuth.isAuthenticated else { return nil }

        do {
            let balance = try await booksService.getCustomerBalance(customerId: customerId)
            // Update local customer data
            if let index = customers.firstIndex(where: { $0.id == customerId }) {
                customers[index].creditBalance = balance
                // Update filtered list too
                if let filteredIndex = filteredCustomers.firstIndex(where: { $0.id == customerId }) {
                    filteredCustomers[filteredIndex].creditBalance = balance
                }
            }
            return balance
        } catch {
            return nil
        }
    }

    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
    }
}

// MARK: - Preview
#Preview {
    CustomerListView()
}
