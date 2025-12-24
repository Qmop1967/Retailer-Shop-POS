import SwiftUI

// MARK: - New Sale View
struct NewSaleView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var syncManager: SyncManager
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel = NewSaleViewModel()
    @State private var showProductPicker = false
    @State private var showCustomerPicker = false
    @State private var showCheckout = false
    @State private var showDiscountSheet = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Customer Selection
                customerSection

                Divider()

                // Cart Items
                cartSection

                // Cart Summary
                cartSummary
            }
            .background(Color.tshBackground)
            .navigationTitle("بيع جديد")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إلغاء") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarLeading) {
                    if !viewModel.cartItems.isEmpty {
                        Button("مسح") {
                            viewModel.clearCart()
                        }
                        .foregroundColor(.tshError)
                    }
                }
            }
            .sheet(isPresented: $showProductPicker) {
                ProductPickerView { product in
                    viewModel.addToCart(product: product)
                }
            }
            .sheet(isPresented: $showCustomerPicker) {
                CustomerPickerView { customer in
                    viewModel.selectCustomer(customer)
                }
            }
            .sheet(isPresented: $showCheckout) {
                CheckoutView(viewModel: viewModel) {
                    dismiss()
                }
            }
            .sheet(isPresented: $showDiscountSheet) {
                InvoiceDiscountSheet(
                    currentDiscount: viewModel.invoiceDiscount,
                    discountType: viewModel.invoiceDiscountType
                ) { amount, type in
                    viewModel.applyInvoiceDiscount(amount: amount, type: type)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            viewModel.setSalesperson(authViewModel.currentUser)
        }
    }

    // MARK: - Customer Section
    private var customerSection: some View {
        Button {
            showCustomerPicker = true
        } label: {
            HStack {
                Image(systemName: "chevron.left")
                    .foregroundColor(.tshTextSecondary)

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(viewModel.selectedCustomer?.name ?? "زبون نقدي")
                        .font(.headline)
                        .foregroundColor(.tshTextPrimary)

                    if let customer = viewModel.selectedCustomer, !customer.isWalkIn {
                        Text("المتاح: \(customer.formattedAvailableCredit)")
                            .font(.caption)
                            .foregroundColor(customer.creditStatus == .blocked ? .tshError : .tshSuccess)
                    }
                }

                Circle()
                    .fill(Color.tshPrimary.opacity(0.1))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: "person.fill")
                            .foregroundColor(.tshPrimary)
                    )
            }
            .padding()
            .background(Color.white)
        }
    }

    // MARK: - Cart Section
    private var cartSection: some View {
        ScrollView {
            if viewModel.cartItems.isEmpty {
                emptyCart
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.cartItems) { item in
                        CartItemRow(
                            item: item,
                            onQuantityChange: { newQuantity in
                                viewModel.updateQuantity(itemId: item.id, quantity: newQuantity)
                            },
                            onDiscountTap: {
                                // Show item discount sheet
                            },
                            onRemove: {
                                viewModel.removeFromCart(itemId: item.id)
                            }
                        )
                        Divider()
                    }
                }
                .background(Color.white)
            }
        }
    }

    // MARK: - Empty Cart
    private var emptyCart: some View {
        VStack(spacing: 20) {
            Image(systemName: "cart")
                .font(.system(size: 60))
                .foregroundColor(.tshTextSecondary.opacity(0.3))

            Text("السلة فارغة")
                .font(.headline)
                .foregroundColor(.tshTextSecondary)

            Button {
                showProductPicker = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("إضافة منتجات")
                }
                .font(.headline)
                .foregroundColor(.tshPrimary)
            }
        }
        .padding(.top, 60)
    }

    // MARK: - Cart Summary
    private var cartSummary: some View {
        VStack(spacing: 12) {
            // Add Product Button
            Button {
                showProductPicker = true
            } label: {
                HStack {
                    Text("إضافة منتج")
                    Image(systemName: "plus")
                }
                .font(.subheadline)
                .foregroundColor(.tshPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.tshPrimary.opacity(0.1))
                .cornerRadius(8)
            }

            // Summary
            VStack(spacing: 8) {
                HStack {
                    Text(CurrencyFormatter.formatIQD(viewModel.subtotal))
                        .foregroundColor(.tshTextPrimary)
                    Spacer()
                    Text("المجموع الفرعي")
                        .foregroundColor(.tshTextSecondary)
                }

                // Discount Row
                HStack {
                    Button {
                        showDiscountSheet = true
                    } label: {
                        if viewModel.invoiceDiscount > 0 {
                            Text(CurrencyFormatter.formatIQD(viewModel.invoiceDiscount))
                                .foregroundColor(.tshSuccess)
                        } else {
                            Text("إضافة خصم")
                                .foregroundColor(.tshPrimary)
                        }
                    }
                    Spacer()
                    Text("الخصم")
                        .foregroundColor(.tshTextSecondary)
                }

                Divider()

                HStack {
                    Text(CurrencyFormatter.formatIQD(viewModel.total))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.tshPrimary)
                    Spacer()
                    Text("الإجمالي")
                        .font(.headline)
                        .foregroundColor(.tshTextPrimary)
                }
            }
            .font(.subheadline)

            // Checkout Button
            Button {
                showCheckout = true
            } label: {
                HStack {
                    Text("(\(viewModel.cartItems.count) منتج)")
                    Spacer()
                    Text("متابعة للدفع")
                    Image(systemName: "arrow.left")
                }
                .tshPrimaryButton()
            }
            .disabled(viewModel.cartItems.isEmpty)
        }
        .padding()
        .background(Color.white)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: -4)
    }
}

// MARK: - Cart Item Row
struct CartItemRow: View {
    let item: SaleItem
    let onQuantityChange: (Int) -> Void
    let onDiscountTap: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Remove Button
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.tshError.opacity(0.7))
            }

            // Quantity Stepper
            HStack(spacing: 8) {
                Button {
                    if item.quantity > 1 {
                        onQuantityChange(item.quantity - 1)
                    }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .foregroundColor(.tshPrimary)
                }

                Text("\(item.quantity)")
                    .font(.headline)
                    .frame(width: 30)

                Button {
                    onQuantityChange(item.quantity + 1)
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.tshPrimary)
                }
            }

            Spacer()

            // Product Info
            VStack(alignment: .trailing, spacing: 4) {
                Text(item.productName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.tshTextPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)

                Text(item.formattedUnitPrice)
                    .font(.caption)
                    .foregroundColor(.tshTextSecondary)

                if item.discountAmount > 0 {
                    Text("خصم: \(CurrencyFormatter.formatIQD(item.discountAmount))")
                        .font(.caption)
                        .foregroundColor(.tshSuccess)
                }

                Text(item.formattedLineTotal)
                    .font(.headline)
                    .foregroundColor(.tshPrimary)
            }
        }
        .padding()
    }
}

// MARK: - Product Picker View
struct ProductPickerView: View {
    let onSelect: (Product) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var products = Product.samples

    var filteredProducts: [Product] {
        if searchText.isEmpty {
            return products
        }
        return products.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.tshTextSecondary)
                    TextField("ابحث عن منتج...", text: $searchText)
                        .multilineTextAlignment(.trailing)
                }
                .padding()
                .background(Color.white)

                // Products
                List(filteredProducts) { product in
                    Button {
                        onSelect(product)
                        dismiss()
                    } label: {
                        HStack {
                            Text(product.formattedPrice)
                                .font(.headline)
                                .foregroundColor(.tshPrimary)

                            Spacer()

                            VStack(alignment: .trailing) {
                                Text(product.name)
                                    .foregroundColor(.tshTextPrimary)
                                Text("المخزون: \(product.stockLevel)")
                                    .font(.caption)
                                    .foregroundColor(.tshTextSecondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("اختر منتج")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إغلاق") {
                        dismiss()
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Customer Picker View
struct CustomerPickerView: View {
    let onSelect: (Customer) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var customers = Customer.samples

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Walk-in option
                Button {
                    onSelect(Customer.walkIn)
                    dismiss()
                } label: {
                    HStack {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.tshTextSecondary)
                        Spacer()
                        Text("زبون نقدي")
                            .foregroundColor(.tshTextPrimary)
                        Image(systemName: "banknote")
                            .foregroundColor(.tshSuccess)
                    }
                    .padding()
                    .background(Color.white)
                }

                Divider()

                // Search
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.tshTextSecondary)
                    TextField("ابحث عن عميل...", text: $searchText)
                        .multilineTextAlignment(.trailing)
                }
                .padding()
                .background(Color.tshBackground)

                // Customers
                List(customers) { customer in
                    Button {
                        onSelect(customer)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(customer.creditStatus.arabicLabel)
                                    .font(.caption)
                                    .foregroundColor(customer.creditStatus == .blocked ? .tshError : .tshSuccess)
                                Text(customer.formattedAvailableCredit)
                                    .font(.caption)
                                    .foregroundColor(.tshTextSecondary)
                            }

                            Spacer()

                            Text(customer.name)
                                .foregroundColor(.tshTextPrimary)
                        }
                    }
                }
            }
            .navigationTitle("اختر عميل")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إغلاق") {
                        dismiss()
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Invoice Discount Sheet
struct InvoiceDiscountSheet: View {
    let currentDiscount: Decimal
    let discountType: DiscountType
    let onApply: (Decimal, DiscountType) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""
    @State private var selectedType: DiscountType = .fixed

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Discount Type
                Picker("نوع الخصم", selection: $selectedType) {
                    Text("مبلغ ثابت").tag(DiscountType.fixed)
                    Text("نسبة مئوية").tag(DiscountType.percentage)
                }
                .pickerStyle(.segmented)

                // Amount Input
                TextField("0", text: $amount)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 40, weight: .bold))
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(12)

                Text(selectedType == .percentage ? "%" : "د.ع")
                    .foregroundColor(.tshTextSecondary)

                Spacer()

                Button {
                    let value = Decimal(string: amount) ?? 0
                    onApply(value, selectedType)
                    dismiss()
                } label: {
                    Text("تطبيق الخصم")
                        .tshPrimaryButton()
                }
            }
            .padding()
            .background(Color.tshBackground)
            .navigationTitle("خصم الفاتورة")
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
        .onAppear {
            selectedType = discountType
            if currentDiscount > 0 {
                amount = "\(currentDiscount)"
            }
        }
    }
}

// MARK: - Checkout View
struct CheckoutView: View {
    @ObservedObject var viewModel: NewSaleViewModel
    let onComplete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPaymentMethod: PaymentMethod = .cash
    @State private var isProcessing = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Summary
                VStack(spacing: 12) {
                    HStack {
                        Text(CurrencyFormatter.formatIQD(viewModel.subtotal))
                        Spacer()
                        Text("المجموع الفرعي")
                    }

                    if viewModel.invoiceDiscount > 0 {
                        HStack {
                            Text("- \(CurrencyFormatter.formatIQD(viewModel.invoiceDiscount))")
                                .foregroundColor(.tshSuccess)
                            Spacer()
                            Text("الخصم")
                        }
                    }

                    Divider()

                    HStack {
                        Text(CurrencyFormatter.formatIQD(viewModel.total))
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.tshPrimary)
                        Spacer()
                        Text("الإجمالي")
                            .font(.headline)
                    }
                }
                .padding()
                .tshCard()

                // Payment Method
                VStack(alignment: .trailing, spacing: 12) {
                    Text("طريقة الدفع")
                        .font(.headline)

                    HStack(spacing: 12) {
                        PaymentMethodButton(
                            method: .cash,
                            isSelected: selectedPaymentMethod == .cash
                        ) {
                            selectedPaymentMethod = .cash
                        }

                        PaymentMethodButton(
                            method: .credit,
                            isSelected: selectedPaymentMethod == .credit,
                            isDisabled: viewModel.selectedCustomer?.isWalkIn == true
                        ) {
                            selectedPaymentMethod = .credit
                        }
                    }

                    // Credit warning
                    if selectedPaymentMethod == .credit,
                       let customer = viewModel.selectedCustomer,
                       !customer.canMakeCreditPurchase(amount: viewModel.total) {
                        HStack {
                            Text("لا يمكن إتمام البيع - تجاوز الحد الائتماني")
                                .font(.caption)
                                .foregroundColor(.tshError)
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.tshError)
                        }
                        .padding()
                        .background(Color.tshError.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                .padding()
                .tshCard()

                Spacer()

                // Complete Button
                Button {
                    completeSale()
                } label: {
                    if isProcessing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.tshPrimary)
                            .cornerRadius(12)
                    } else {
                        Text("إتمام البيع")
                            .tshPrimaryButton()
                    }
                }
                .disabled(isProcessing || !canComplete)
            }
            .padding()
            .background(Color.tshBackground)
            .navigationTitle("الدفع")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("رجوع") {
                        dismiss()
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var canComplete: Bool {
        if selectedPaymentMethod == .credit {
            guard let customer = viewModel.selectedCustomer,
                  !customer.isWalkIn,
                  customer.canMakeCreditPurchase(amount: viewModel.total) else {
                return false
            }
        }
        return true
    }

    private func completeSale() {
        isProcessing = true

        Task {
            viewModel.completeSale(paymentMethod: selectedPaymentMethod)
            try? await Task.sleep(nanoseconds: 500_000_000)
            isProcessing = false
            onComplete()
        }
    }
}

// MARK: - Payment Method Button
struct PaymentMethodButton: View {
    let method: PaymentMethod
    let isSelected: Bool
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: method.icon)
                    .font(.title2)
                Text(method.arabicLabel)
                    .font(.subheadline)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(isSelected ? Color.tshPrimary : Color.white)
            .foregroundColor(isSelected ? .white : (isDisabled ? .tshTextSecondary : .tshTextPrimary))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.clear : Color.tshTextSecondary.opacity(0.2), lineWidth: 1)
            )
        }
        .disabled(isDisabled)
    }
}

// MARK: - New Sale View Model
@MainActor
class NewSaleViewModel: ObservableObject {
    @Published var cartItems: [SaleItem] = []
    @Published var selectedCustomer: Customer? = Customer.walkIn
    @Published var invoiceDiscount: Decimal = 0
    @Published var invoiceDiscountType: DiscountType = .fixed

    private var salesperson: Salesperson?

    var subtotal: Decimal {
        cartItems.reduce(0) { $0 + $1.lineTotal }
    }

    var total: Decimal {
        switch invoiceDiscountType {
        case .fixed:
            return max(subtotal - invoiceDiscount, 0)
        case .percentage:
            let discountValue = subtotal * (invoiceDiscount / 100)
            return max(subtotal - discountValue, 0)
        }
    }

    func setSalesperson(_ user: Salesperson?) {
        self.salesperson = user
    }

    func selectCustomer(_ customer: Customer) {
        selectedCustomer = customer
    }

    func addToCart(product: Product) {
        if let index = cartItems.firstIndex(where: { $0.productId == product.id }) {
            cartItems[index] = SaleItem(
                id: cartItems[index].id,
                productId: product.id,
                productName: product.name,
                sku: product.sku,
                quantity: cartItems[index].quantity + 1,
                unitPrice: product.price
            )
        } else {
            cartItems.append(SaleItem(
                productId: product.id,
                productName: product.name,
                sku: product.sku,
                quantity: 1,
                unitPrice: product.price
            ))
        }
    }

    func updateQuantity(itemId: UUID, quantity: Int) {
        if let index = cartItems.firstIndex(where: { $0.id == itemId }) {
            if quantity <= 0 {
                cartItems.remove(at: index)
            } else {
                var item = cartItems[index]
                item = SaleItem(
                    id: item.id,
                    productId: item.productId,
                    productName: item.productName,
                    sku: item.sku,
                    quantity: quantity,
                    unitPrice: item.unitPrice,
                    discountAmount: item.discountAmount,
                    discountType: item.discountType
                )
                cartItems[index] = item
            }
        }
    }

    func removeFromCart(itemId: UUID) {
        cartItems.removeAll { $0.id == itemId }
    }

    func clearCart() {
        cartItems.removeAll()
        invoiceDiscount = 0
    }

    func applyInvoiceDiscount(amount: Decimal, type: DiscountType) {
        invoiceDiscount = amount
        invoiceDiscountType = type
    }

    func completeSale(paymentMethod: PaymentMethod) {
        let sale = Sale(
            customerId: selectedCustomer?.id ?? "walk_in",
            customerName: selectedCustomer?.name ?? "زبون نقدي",
            salespersonId: salesperson?.id ?? "",
            salespersonName: salesperson?.name ?? "",
            items: cartItems,
            discountAmount: invoiceDiscount,
            discountType: invoiceDiscountType,
            paymentMethod: paymentMethod,
            amountPaid: paymentMethod == .cash ? total : 0
        )

        // Add to sync queue
        SyncManager.shared.addPendingSale(sale)

        // Clear cart
        clearCart()
        selectedCustomer = Customer.walkIn
    }
}

// MARK: - Preview
#Preview {
    NewSaleView()
        .environmentObject(AuthViewModel())
        .environmentObject(SyncManager.shared)
}
