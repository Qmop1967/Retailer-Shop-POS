import SwiftUI

// MARK: - Sales History View
struct SalesHistoryView: View {
    @StateObject private var viewModel = SalesHistoryViewModel()
    @State private var selectedDate = Date()
    @State private var showDatePicker = false

    var body: some View {
        VStack(spacing: 0) {
            // Date Selector
            dateSelector

            // Sales List
            salesList
        }
        .background(Color.tshBackground)
        .navigationTitle("سجل المبيعات")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showDatePicker) {
            DatePickerSheet(selectedDate: $selectedDate) {
                viewModel.loadSales(for: selectedDate)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            viewModel.loadSales(for: selectedDate)
        }
    }

    // MARK: - Date Selector
    private var dateSelector: some View {
        HStack {
            Button {
                selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
                viewModel.loadSales(for: selectedDate)
            } label: {
                Image(systemName: "chevron.right")
                    .foregroundColor(.tshPrimary)
            }

            Spacer()

            Button {
                showDatePicker = true
            } label: {
                HStack {
                    Image(systemName: "calendar")
                    Text(ArabicDateFormatter.relativeDate(selectedDate))
                        .fontWeight(.medium)
                }
                .foregroundColor(.tshTextPrimary)
            }

            Spacer()

            Button {
                let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
                if tomorrow <= Date() {
                    selectedDate = tomorrow
                    viewModel.loadSales(for: selectedDate)
                }
            } label: {
                Image(systemName: "chevron.left")
                    .foregroundColor(canGoForward ? .tshPrimary : .tshTextSecondary.opacity(0.3))
            }
            .disabled(!canGoForward)
        }
        .padding()
        .background(Color.white)
    }

    private var canGoForward: Bool {
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
        return tomorrow <= Date()
    }

    // MARK: - Sales List
    private var salesList: some View {
        ScrollView {
            if viewModel.isLoading {
                ProgressView()
                    .padding(.top, 50)
            } else if viewModel.sales.isEmpty {
                emptyState
            } else {
                // Summary Card
                summaryCard

                // Sales List
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.sales) { sale in
                        NavigationLink {
                            SaleDetailView(sale: sale)
                        } label: {
                            SaleHistoryRow(sale: sale)
                        }
                    }
                }
                .padding()
            }
        }
    }

    // MARK: - Summary Card
    private var summaryCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(viewModel.sales.count)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.tshPrimary)
                    Text("معاملة")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(CurrencyFormatter.formatIQD(viewModel.totalSales))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.tshSuccess)
                    Text("إجمالي المبيعات")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .padding()
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text")
                .font(.system(size: 60))
                .foregroundColor(.tshTextSecondary.opacity(0.5))

            Text("لا توجد مبيعات")
                .font(.headline)
                .foregroundColor(.tshTextSecondary)

            Text(ArabicDateFormatter.formatDateOnly(selectedDate))
                .font(.subheadline)
                .foregroundColor(.tshTextSecondary.opacity(0.7))
        }
        .padding(.top, 50)
    }
}

// MARK: - Sale History Row
struct SaleHistoryRow: View {
    let sale: Sale

    var body: some View {
        HStack {
            // Amount & Status
            VStack(alignment: .leading, spacing: 4) {
                Text(sale.formattedTotal)
                    .font(.headline)
                    .foregroundColor(.tshPrimary)

                HStack(spacing: 4) {
                    Image(systemName: sale.syncStatus.icon)
                        .font(.caption2)
                    Text(sale.syncStatus.arabicLabel)
                        .font(.caption2)
                }
                .foregroundColor(syncStatusColor)
            }

            Spacer()

            // Customer & Time
            VStack(alignment: .trailing, spacing: 4) {
                Text(sale.customerName)
                    .font(.subheadline)
                    .foregroundColor(.tshTextPrimary)

                HStack(spacing: 8) {
                    Text(sale.paymentMethod.arabicLabel)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(sale.paymentMethod == .cash ? Color.tshSuccess.opacity(0.1) : Color.tshWarning.opacity(0.1))
                        .foregroundColor(sale.paymentMethod == .cash ? .tshSuccess : .tshWarning)
                        .cornerRadius(4)

                    Text(ArabicDateFormatter.formatTimeOnly(sale.createdAt))
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)
                }
            }

            Image(systemName: "chevron.left")
                .foregroundColor(.tshTextSecondary.opacity(0.5))
        }
        .padding()
        .tshCard()
    }

    private var syncStatusColor: Color {
        switch sale.syncStatus {
        case .synced: return .tshSuccess
        case .pending, .syncing: return .tshWarning
        case .failed: return .tshError
        }
    }
}

// MARK: - Date Picker Sheet
struct DatePickerSheet: View {
    @Binding var selectedDate: Date
    let onSelect: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DatePicker(
                "اختر التاريخ",
                selection: $selectedDate,
                in: ...Date(),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .environment(\.locale, Locale(identifier: "ar"))
            .padding()
            .navigationTitle("اختر التاريخ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("تم") {
                        onSelect()
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarLeading) {
                    Button("إلغاء") {
                        dismiss()
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Sale Detail View
struct SaleDetailView: View {
    let sale: Sale
    @State private var showReprintConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header
                VStack(spacing: 8) {
                    Text(sale.formattedTotal)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.tshPrimary)

                    Text(sale.paymentMethod.arabicLabel)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(sale.paymentMethod == .cash ? Color.tshSuccess.opacity(0.1) : Color.tshWarning.opacity(0.1))
                        .foregroundColor(sale.paymentMethod == .cash ? .tshSuccess : .tshWarning)
                        .cornerRadius(8)
                }
                .padding()

                // Info Card
                VStack(spacing: 12) {
                    InfoRow(label: "العميل", value: sale.customerName)
                    InfoRow(label: "البائع", value: sale.salespersonName)
                    InfoRow(label: "التاريخ", value: ArabicDateFormatter.format(sale.createdAt))
                    InfoRow(label: "حالة المزامنة", value: sale.syncStatus.arabicLabel)
                }
                .padding()
                .tshCard()

                // Items
                VStack(alignment: .trailing, spacing: 12) {
                    Text("المنتجات")
                        .font(.headline)
                        .foregroundColor(.tshTextPrimary)

                    ForEach(sale.items) { item in
                        HStack {
                            Text(item.formattedLineTotal)
                                .foregroundColor(.tshPrimary)

                            Spacer()

                            VStack(alignment: .trailing) {
                                Text(item.productName)
                                    .foregroundColor(.tshTextPrimary)
                                Text("\(item.quantity) × \(item.formattedUnitPrice)")
                                    .font(.caption)
                                    .foregroundColor(.tshTextSecondary)
                            }
                        }
                        .padding(.vertical, 4)

                        if item.id != sale.items.last?.id {
                            Divider()
                        }
                    }
                }
                .padding()
                .tshCard()

                // Actions
                VStack(spacing: 12) {
                    Button {
                        // TODO: Reprint receipt
                    } label: {
                        HStack {
                            Image(systemName: "printer")
                            Text("إعادة طباعة الفاتورة")
                        }
                        .tshPrimaryButton()
                    }

                    Button {
                        // TODO: Share via WhatsApp
                    } label: {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text("مشاركة عبر واتساب")
                        }
                        .tshSecondaryButton()
                    }
                }
                .padding()
            }
            .padding()
        }
        .background(Color.tshBackground)
        .navigationTitle("تفاصيل الفاتورة")
        .navigationBarTitleDisplayMode(.inline)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Info Row
struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(value)
                .foregroundColor(.tshTextPrimary)
            Spacer()
            Text(label)
                .foregroundColor(.tshTextSecondary)
        }
    }
}

// MARK: - Sales History View Model
@MainActor
class SalesHistoryViewModel: ObservableObject {
    @Published var sales: [Sale] = []
    @Published var isLoading = false

    var totalSales: Decimal {
        sales.reduce(0) { $0 + $1.total }
    }

    func loadSales(for date: Date) {
        isLoading = true
        // TODO: Load from Core Data/Firebase
        sales = [Sale.sample]
        isLoading = false
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        SalesHistoryView()
    }
}
