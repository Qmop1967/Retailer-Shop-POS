import SwiftUI

// MARK: - Product List View
struct ProductListView: View {
    @StateObject private var viewModel = ProductListViewModel()
    @State private var searchText = ""
    @State private var selectedCategory: ProductCategory?
    @State private var showScanner = false
    @State private var showImageRecognition = false
    @State private var isSearchFocused = false
    @State private var showZohoSetup = false

    // Animation States
    @State private var searchBarOpacity: Double = 0
    @State private var categoriesOpacity: Double = 0
    @State private var gridOpacity: Double = 0

    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                TSHColors.backgroundPrimary
                    .ignoresSafeArea()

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
                    premiumSearchBar
                        .opacity(searchBarOpacity)

                    // Category Filter
                    premiumCategoryFilter
                        .opacity(categoriesOpacity)

                    // Product Grid
                    productGrid
                        .opacity(gridOpacity)
                }
            }
            .navigationTitle("المنتجات")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    scanMenu
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        refreshButton
                        sortButton
                    }
                }
            }
            .sheet(isPresented: $showScanner) {
                BarcodeScannerView { barcode in
                    viewModel.searchByBarcode(barcode)
                    showScanner = false
                }
            }
            .sheet(isPresented: $showImageRecognition) {
                ImageRecognitionView { product in
                    // Handle recognized product
                    showImageRecognition = false
                }
            }
            .sheet(isPresented: $showZohoSetup) {
                ZohoSetupView()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            viewModel.loadProducts()
            viewModel.loadCategories()
            animateEntrance()
        }
        .refreshable {
            await viewModel.refreshData()
        }
    }

    // MARK: - Zoho Connection Banner
    private var zohoConnectionBanner: some View {
        Button {
            showZohoSetup = true
            TSHHaptics.impact(.medium)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "link.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.white)

                VStack(alignment: .trailing, spacing: 2) {
                    Text("يعرض بيانات تجريبية")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)

                    Text("اضغط لربط Zoho وعرض البيانات الحقيقية")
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
            TSHHaptics.impact(.light)
            viewModel.loadProducts()
            viewModel.loadCategories()
        } label: {
            ZStack {
                Circle()
                    .fill(TSHColors.backgroundSecondary)
                    .frame(width: 36, height: 36)

                if viewModel.isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: TSHColors.gold))
                        .scaleEffect(0.7)
                } else {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 14))
                        .foregroundColor(TSHColors.gold)
                }
            }
        }
        .disabled(viewModel.isLoading)
    }

    // MARK: - Entrance Animation
    private func animateEntrance() {
        withAnimation(.easeOut(duration: 0.4).delay(0.1)) {
            searchBarOpacity = 1
        }

        withAnimation(.easeOut(duration: 0.4).delay(0.2)) {
            categoriesOpacity = 1
        }

        withAnimation(.easeOut(duration: 0.5).delay(0.3)) {
            gridOpacity = 1
        }
    }

    // MARK: - Premium Search Bar
    private var premiumSearchBar: some View {
        HStack(spacing: 12) {
            // Clear Button
            if !searchText.isEmpty {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        searchText = ""
                        viewModel.searchProducts(query: "")
                    }
                    TSHHaptics.impact(.light)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(TSHColors.textSecondary)
                }
                .transition(.scale.combined(with: .opacity))
            }

            // Search Field
            TextField("ابحث عن منتج...", text: $searchText)
                .textFieldStyle(.plain)
                .font(.subheadline)
                .multilineTextAlignment(.trailing)
                .onChange(of: searchText) { newValue in
                    viewModel.searchProducts(query: newValue)
                }

            // Search Icon
            ZStack {
                Circle()
                    .fill(isSearchFocused ? LinearGradient.goldGradient : LinearGradient(colors: [TSHColors.backgroundTertiary], startPoint: .top, endPoint: .bottom))
                    .frame(width: 36, height: 36)

                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(isSearchFocused ? .white : TSHColors.textSecondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(TSHColors.backgroundSecondary)
                .shadow(
                    color: isSearchFocused ? TSHColors.gold.opacity(0.2) : Color.black.opacity(0.05),
                    radius: isSearchFocused ? 12 : 6,
                    x: 0,
                    y: 3
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isSearchFocused ? TSHColors.gold.opacity(0.5) : Color.clear, lineWidth: 1.5)
        )
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .onTapGesture {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isSearchFocused = true
            }
        }
    }

    // MARK: - Premium Category Filter
    private var premiumCategoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                // All Categories
                PremiumCategoryChip(
                    name: "الكل",
                    count: viewModel.products.count,
                    isSelected: selectedCategory == nil
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedCategory = nil
                        viewModel.filterByCategory(nil)
                    }
                    TSHHaptics.selection()
                }

                ForEach(viewModel.categories) { category in
                    PremiumCategoryChip(
                        name: category.name,
                        count: category.productCount,
                        isSelected: selectedCategory?.id == category.id
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedCategory = category
                            viewModel.filterByCategory(category.id)
                        }
                        TSHHaptics.selection()
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 12)
    }

    // MARK: - Product Grid
    private var productGrid: some View {
        ScrollView(showsIndicators: false) {
            if viewModel.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: TSHColors.gold))
                        .scaleEffect(1.2)

                    Text("جاري تحميل المنتجات...")
                        .font(.subheadline)
                        .foregroundColor(TSHColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 80)
            } else if viewModel.filteredProducts.isEmpty {
                premiumEmptyState
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 16) {
                    ForEach(Array(viewModel.filteredProducts.enumerated()), id: \.element.id) { index, product in
                        NavigationLink {
                            PremiumProductDetailView(product: product)
                        } label: {
                            PremiumProductCard(product: product)
                                .transition(.asymmetric(
                                    insertion: .scale(scale: 0.9).combined(with: .opacity),
                                    removal: .opacity
                                ))
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 100)
            }
        }
    }

    // MARK: - Premium Empty State
    private var premiumEmptyState: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(TSHColors.backgroundSecondary)
                    .frame(width: 100, height: 100)

                Image(systemName: "cube.box")
                    .font(.system(size: 44))
                    .foregroundColor(TSHColors.textSecondary.opacity(0.5))
            }

            VStack(spacing: 8) {
                Text("لا توجد منتجات")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(TSHColors.textPrimary)

                if !searchText.isEmpty {
                    Text("جرب البحث بكلمات مختلفة")
                        .font(.subheadline)
                        .foregroundColor(TSHColors.textSecondary)
                }
            }

            if !searchText.isEmpty {
                Button {
                    withAnimation {
                        searchText = ""
                        viewModel.searchProducts(query: "")
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.counterclockwise")
                        Text("إعادة تعيين البحث")
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(LinearGradient.goldGradient)
                    )
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Scan Menu
    private var scanMenu: some View {
        Menu {
            Button {
                showScanner = true
                TSHHaptics.impact(.medium)
            } label: {
                Label("مسح الباركود", systemImage: "barcode.viewfinder")
            }

            Button {
                showImageRecognition = true
                TSHHaptics.impact(.medium)
            } label: {
                Label("التعرف بالصورة", systemImage: "camera.viewfinder")
            }
        } label: {
            ZStack {
                Circle()
                    .fill(TSHColors.backgroundSecondary)
                    .frame(width: 36, height: 36)

                Image(systemName: "camera.fill")
                    .font(.system(size: 14))
                    .foregroundColor(TSHColors.gold)
            }
        }
    }

    // MARK: - Sort Button
    private var sortButton: some View {
        Button {
            TSHHaptics.impact(.light)
            // TODO: Show sort options
        } label: {
            ZStack {
                Circle()
                    .fill(TSHColors.backgroundSecondary)
                    .frame(width: 36, height: 36)

                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 14))
                    .foregroundColor(TSHColors.textPrimary)
            }
        }
    }
}

// MARK: - Premium Category Chip
struct PremiumCategoryChip: View {
    let name: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                isPressed = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                    isPressed = false
                }
                action()
            }
        }) {
            HStack(spacing: 6) {
                Text(name)
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))

                if isSelected {
                    Text("\(count)")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(isSelected ? TSHColors.gold : TSHColors.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(isSelected ? Color.white : TSHColors.backgroundTertiary)
                        )
                }
            }
            .foregroundColor(isSelected ? .white : TSHColors.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(isSelected ? LinearGradient.goldGradient : LinearGradient(colors: [TSHColors.backgroundSecondary], startPoint: .top, endPoint: .bottom))
                    .shadow(
                        color: isSelected ? TSHColors.gold.opacity(0.3) : Color.black.opacity(0.05),
                        radius: isSelected ? 8 : 4,
                        x: 0,
                        y: isSelected ? 4 : 2
                    )
            )
        }
        .scaleEffect(isPressed ? 0.95 : 1.0)
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Premium Product Card
struct PremiumProductCard: View {
    let product: Product

    @State private var isPressed = false
    @State private var imageLoaded = false

    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            // Product Image
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white)
                    .aspectRatio(1, contentMode: .fit)

                if let imageUrl = product.imageUrl {
                    AsyncImage(url: URL(string: imageUrl)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .padding(8)
                                .onAppear {
                                    withAnimation(.easeOut(duration: 0.3)) {
                                        imageLoaded = true
                                    }
                                }
                        case .failure:
                            Image(systemName: "cube.box.fill")
                                .font(.system(size: 36))
                                .foregroundColor(TSHColors.textSecondary.opacity(0.3))
                        case .empty:
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: TSHColors.gold))
                        @unknown default:
                            EmptyView()
                        }
                    }
                } else {
                    Image(systemName: "cube.box.fill")
                        .font(.system(size: 36))
                        .foregroundColor(TSHColors.textSecondary.opacity(0.3))
                }

                // Stock Badge
                VStack {
                    HStack {
                        Spacer()
                        premiumStockBadge
                    }
                    Spacer()
                }
                .padding(10)
            }

            // Product Info
            VStack(alignment: .trailing, spacing: 6) {
                // Product Name
                Text(product.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(TSHColors.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)

                // SKU
                Text(product.sku)
                    .font(.caption2)
                    .foregroundColor(TSHColors.textSecondary)

                // Price
                Text(product.formattedPrice)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundColor(TSHColors.gold)
            }
            .padding(.horizontal, 4)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(TSHColors.backgroundSecondary)
                .shadow(
                    color: Color.black.opacity(0.06),
                    radius: 10,
                    x: 0,
                    y: 4
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    product.stockStatus == .outOfStock ? Color.red.opacity(0.3) : Color.clear,
                    lineWidth: 1.5
                )
        )
        .scaleEffect(isPressed ? 0.96 : 1.0)
        .onTapGesture {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isPressed = true
            }

            TSHHaptics.impact(.light)

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    isPressed = false
                }
            }
        }
    }

    private var premiumStockBadge: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(stockColor)
                .frame(width: 6, height: 6)

            Text("\(product.stockLevel)")
                .font(.caption2.weight(.bold))
        }
        .foregroundColor(stockColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(stockColor.opacity(0.15))
        )
    }

    private var stockColor: Color {
        switch product.stockStatus {
        case .inStock: return .green
        case .lowStock: return .orange
        case .outOfStock: return .red
        }
    }
}

// MARK: - Premium Product Detail View
struct PremiumProductDetailView: View {
    let product: Product

    @State private var headerScale: CGFloat = 0.95
    @State private var headerOpacity: Double = 0
    @State private var detailsOpacity: Double = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                // Product Image
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color.white)
                        .frame(height: 280)
                        .shadow(color: Color.black.opacity(0.08), radius: 20, x: 0, y: 10)

                    if let imageUrl = product.imageUrl {
                        AsyncImage(url: URL(string: imageUrl)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .padding(24)
                        } placeholder: {
                            ProgressView()
                        }
                    } else {
                        Image(systemName: "cube.box.fill")
                            .font(.system(size: 80))
                            .foregroundColor(TSHColors.textSecondary.opacity(0.3))
                    }

                    // Stock Badge
                    VStack {
                        HStack {
                            Spacer()
                            stockBadge
                        }
                        Spacer()
                    }
                    .padding(20)
                }
                .scaleEffect(headerScale)
                .opacity(headerOpacity)
                .padding(.horizontal, 16)

                // Product Details
                VStack(alignment: .trailing, spacing: 20) {
                    // Name & SKU
                    VStack(alignment: .trailing, spacing: 8) {
                        Text(product.name)
                            .font(.title2.weight(.bold))
                            .foregroundColor(TSHColors.textPrimary)
                            .multilineTextAlignment(.trailing)

                        Text("SKU: \(product.sku)")
                            .font(.caption)
                            .foregroundColor(TSHColors.textSecondary)
                    }

                    // Price Card
                    HStack {
                        Spacer()

                        VStack(alignment: .trailing, spacing: 4) {
                            Text("السعر")
                                .font(.caption)
                                .foregroundColor(TSHColors.textSecondary)

                            Text(product.formattedPrice)
                                .font(.system(size: 28, weight: .bold, design: .serif))
                                .foregroundColor(TSHColors.gold)
                        }
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(TSHColors.backgroundSecondary)
                    )

                    // Stock Info
                    HStack {
                        Text("\(product.stockLevel) قطعة")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(stockColor)

                        Spacer()

                        Text("المخزون المتاح")
                            .font(.subheadline)
                            .foregroundColor(TSHColors.textSecondary)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(stockColor.opacity(0.1))
                    )

                    // Category
                    HStack {
                        Text(product.categoryName)
                            .font(.subheadline)
                            .foregroundColor(TSHColors.textPrimary)

                        Spacer()

                        Text("الفئة")
                            .font(.subheadline)
                            .foregroundColor(TSHColors.textSecondary)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(TSHColors.backgroundSecondary)
                    )

                    // Description
                    if let description = product.description, !description.isEmpty {
                        VStack(alignment: .trailing, spacing: 8) {
                            Text("الوصف")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(TSHColors.textPrimary)

                            Text(description)
                                .font(.subheadline)
                                .foregroundColor(TSHColors.textSecondary)
                                .multilineTextAlignment(.trailing)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(TSHColors.backgroundSecondary)
                        )
                    }
                }
                .opacity(detailsOpacity)
                .padding(.horizontal, 16)
            }
            .padding(.vertical, 16)
            .padding(.bottom, 100)
        }
        .background(TSHColors.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("تفاصيل المنتج")
        .navigationBarTitleDisplayMode(.inline)
        .environment(\.layoutDirection, .rightToLeft)
        .safeAreaInset(edge: .bottom) {
            addToCartButton
        }
        .onAppear {
            animateEntrance()
        }
    }

    private func animateEntrance() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
            headerScale = 1
            headerOpacity = 1
        }

        withAnimation(.easeOut(duration: 0.5).delay(0.3)) {
            detailsOpacity = 1
        }
    }

    private var stockBadge: some View {
        Text(product.stockStatus.arabicLabel)
            .font(.caption.weight(.semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(stockColor)
            )
    }

    private var stockColor: Color {
        switch product.stockStatus {
        case .inStock: return .green
        case .lowStock: return .orange
        case .outOfStock: return .red
        }
    }

    private var addToCartButton: some View {
        VStack(spacing: 0) {
            Divider()

            Button {
                TSHHaptics.impact(.medium)
                // Add to cart
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "cart.badge.plus")
                        .font(.system(size: 18, weight: .semibold))

                    Text("إضافة للسلة")
                        .font(.headline)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(product.stockStatus == .outOfStock ?
                              LinearGradient(colors: [Color.gray], startPoint: .leading, endPoint: .trailing) :
                              LinearGradient.goldGradient)
                )
            }
            .disabled(product.stockStatus == .outOfStock)
            .padding(16)
            .background(.ultraThinMaterial)
        }
    }
}

// MARK: - Product List View Model
@MainActor
class ProductListViewModel: ObservableObject {
    @Published var products: [Product] = []
    @Published var filteredProducts: [Product] = []
    @Published var categories: [ProductCategory] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var needsZohoConnection = false
    @Published var lastSyncTime: Date?

    private let zohoAuth = ZohoAuthService.shared
    private let inventoryService = ZohoInventoryService.shared

    // MARK: - Load Products
    func loadProducts() {
        guard zohoAuth.isAuthenticated else {
            needsZohoConnection = true
            // Load sample data for demo/testing
            products = Product.samples
            filteredProducts = products
            return
        }

        needsZohoConnection = false
        isLoading = true
        errorMessage = nil

        Task {
            do {
                // Fetch products from Zoho Inventory
                let zohoProducts = try await inventoryService.fetchAllItems()

                await MainActor.run {
                    self.products = zohoProducts
                    self.filteredProducts = zohoProducts
                    self.lastSyncTime = Date()
                    self.isLoading = false

                    // Update category product counts
                    self.updateCategoryCounts()
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = "فشل تحميل المنتجات: \(error.localizedDescription)"
                    self.isLoading = false

                    // Fall back to sample data on error
                    if self.products.isEmpty {
                        self.products = Product.samples
                        self.filteredProducts = self.products
                    }
                }
            }
        }
    }

    // MARK: - Load Categories
    func loadCategories() {
        guard zohoAuth.isAuthenticated else {
            // Sample categories for demo
            categories = [
                ProductCategory(id: "cat_dairy", name: "منتجات الألبان", productCount: 45),
                ProductCategory(id: "cat_beverages", name: "المشروبات", productCount: 78),
                ProductCategory(id: "cat_rice", name: "الأرز", productCount: 23),
                ProductCategory(id: "cat_snacks", name: "الوجبات الخفيفة", productCount: 120)
            ]
            return
        }

        Task {
            do {
                let zohoCategories = try await inventoryService.fetchCategories()

                await MainActor.run {
                    self.categories = zohoCategories
                    self.updateCategoryCounts()
                }
            } catch {
                await MainActor.run {
                    // Keep sample categories on error
                    if self.categories.isEmpty {
                        self.categories = [
                            ProductCategory(id: "cat_all", name: "الكل", productCount: self.products.count)
                        ]
                    }
                }
            }
        }
    }

    // MARK: - Update Category Counts
    private func updateCategoryCounts() {
        categories = categories.map { category in
            var updated = category
            updated.productCount = products.filter { $0.categoryId == category.id }.count
            return updated
        }
    }

    // MARK: - Refresh Data
    func refreshData() async {
        loadProducts()
        loadCategories()
    }

    // MARK: - Search Products
    func searchProducts(query: String) {
        if query.isEmpty {
            filteredProducts = products
        } else {
            filteredProducts = products.filter {
                $0.name.localizedCaseInsensitiveContains(query) ||
                $0.sku.localizedCaseInsensitiveContains(query) ||
                ($0.barcode?.localizedCaseInsensitiveContains(query) ?? false)
            }
        }
    }

    // MARK: - Filter by Category
    func filterByCategory(_ categoryId: String?) {
        if let categoryId = categoryId {
            filteredProducts = products.filter { $0.categoryId == categoryId }
        } else {
            filteredProducts = products
        }
    }

    // MARK: - Search by Barcode
    func searchByBarcode(_ barcode: String) {
        // First try local search
        if let product = products.first(where: { $0.barcode == barcode }) {
            filteredProducts = [product]
            return
        }

        // If not found locally and connected to Zoho, search remotely
        guard zohoAuth.isAuthenticated else { return }

        Task {
            do {
                if let product = try await inventoryService.fetchItemByBarcode(barcode) {
                    await MainActor.run {
                        self.filteredProducts = [product]
                        // Add to local cache if not already there
                        if !self.products.contains(where: { $0.id == product.id }) {
                            self.products.append(product)
                        }
                    }
                }
            } catch {
                // Barcode not found - show empty results
                await MainActor.run {
                    self.filteredProducts = []
                }
            }
        }
    }

    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
    }
}

// MARK: - Placeholder Views
struct BarcodeScannerView: View {
    let onScan: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(TSHColors.backgroundSecondary)
                        .frame(width: 120, height: 120)

                    Image(systemName: "barcode.viewfinder")
                        .font(.system(size: 50))
                        .foregroundColor(TSHColors.gold)
                }

                Text("ماسح الباركود")
                    .font(.title2.weight(.bold))
                    .foregroundColor(TSHColors.textPrimary)

                Text("قم بتوجيه الكاميرا نحو الباركود")
                    .font(.subheadline)
                    .foregroundColor(TSHColors.textSecondary)

                // TODO: Implement camera barcode scanner
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(TSHColors.backgroundPrimary)
            .navigationTitle("مسح الباركود")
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

struct ImageRecognitionView: View {
    let onRecognize: (Product) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(TSHColors.backgroundSecondary)
                        .frame(width: 120, height: 120)

                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 50))
                        .foregroundColor(TSHColors.gold)
                }

                Text("التعرف بالصورة")
                    .font(.title2.weight(.bold))
                    .foregroundColor(TSHColors.textPrimary)

                Text("التقط صورة للمنتج للتعرف عليه")
                    .font(.subheadline)
                    .foregroundColor(TSHColors.textSecondary)

                // TODO: Implement Google Lens integration
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(TSHColors.backgroundPrimary)
            .navigationTitle("التعرف بالصورة")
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

// MARK: - Preview
#Preview {
    ProductListView()
}
