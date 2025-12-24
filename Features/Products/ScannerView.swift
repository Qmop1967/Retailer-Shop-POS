import SwiftUI
import AVFoundation

// MARK: - Scanner View
/// Camera view for scanning product barcodes
struct ScannerView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var syncManager: SyncManager

    @State private var scannedCode: String?
    @State private var foundProduct: Product?
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var torchOn = false
    @State private var isAuthorized = false

    let onProductScanned: (Product) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                // Camera Preview
                if isAuthorized {
                    BarcodeScannerViewRepresentable(
                        scannedCode: $scannedCode,
                        torchOn: $torchOn
                    )
                    .ignoresSafeArea()
                } else {
                    // Authorization prompt
                    VStack(spacing: 20) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.tshTextSecondary)

                        Text("يرجى السماح بالوصول للكاميرا")
                            .font(.headline)
                            .foregroundColor(.tshTextPrimary)

                        Text("نحتاج للوصول للكاميرا لمسح الباركود")
                            .font(.subheadline)
                            .foregroundColor(.tshTextSecondary)
                            .multilineTextAlignment(.center)

                        Button("فتح الإعدادات") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .tshPrimaryButton()
                        .padding(.horizontal, 40)
                    }
                    .padding()
                }

                // Overlay UI
                VStack {
                    Spacer()

                    // Scan Frame
                    scanFrame

                    Spacer()

                    // Bottom Controls
                    bottomControls
                }

                // Found Product Card
                if let product = foundProduct {
                    VStack {
                        Spacer()

                        ProductFoundCard(product: product) {
                            onProductScanned(product)
                            dismiss()
                        }
                        .padding()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .navigationTitle("مسح الباركود")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إغلاق") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Color.black.opacity(0.5), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .alert("خطأ", isPresented: $showError) {
                Button("حسناً", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .onChange(of: scannedCode) { newCode in
                if let code = newCode {
                    handleScannedCode(code)
                }
            }
            .onAppear {
                checkCameraPermission()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Scan Frame
    private var scanFrame: some View {
        ZStack {
            // Dark overlay with cutout
            Rectangle()
                .fill(Color.black.opacity(0.5))
                .mask(
                    ZStack {
                        Rectangle()
                        RoundedRectangle(cornerRadius: 16)
                            .frame(width: 280, height: 200)
                            .blendMode(.destinationOut)
                    }
                    .compositingGroup()
                )

            // Scan frame border
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.tshAccent, lineWidth: 3)
                .frame(width: 280, height: 200)

            // Corner accents
            VStack {
                HStack {
                    CornerShape()
                        .stroke(Color.tshAccent, lineWidth: 4)
                        .frame(width: 30, height: 30)
                    Spacer()
                    CornerShape()
                        .stroke(Color.tshAccent, lineWidth: 4)
                        .frame(width: 30, height: 30)
                        .rotationEffect(.degrees(90))
                }
                Spacer()
                HStack {
                    CornerShape()
                        .stroke(Color.tshAccent, lineWidth: 4)
                        .frame(width: 30, height: 30)
                        .rotationEffect(.degrees(-90))
                    Spacer()
                    CornerShape()
                        .stroke(Color.tshAccent, lineWidth: 4)
                        .frame(width: 30, height: 30)
                        .rotationEffect(.degrees(180))
                }
            }
            .frame(width: 260, height: 180)

            // Instruction text
            VStack {
                Spacer()
                    .frame(height: 220)

                Text("وجّه الكاميرا نحو الباركود")
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(8)
            }
        }
    }

    // MARK: - Bottom Controls
    private var bottomControls: some View {
        HStack(spacing: 40) {
            // Torch Button
            Button {
                torchOn.toggle()
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                        .font(.title2)
                    Text("الفلاش")
                        .font(.caption)
                }
                .foregroundColor(.white)
            }

            // Manual Entry Button
            Button {
                // TODO: Show manual barcode entry
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "keyboard")
                        .font(.title2)
                    Text("إدخال يدوي")
                        .font(.caption)
                }
                .foregroundColor(.white)
            }
        }
        .padding()
        .padding(.bottom, 20)
    }

    // MARK: - Helper Methods
    private func checkCameraPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            isAuthorized = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    isAuthorized = granted
                }
            }
        default:
            isAuthorized = false
        }
    }

    private func handleScannedCode(_ code: String) {
        // Search for product by barcode
        if let product = syncManager.getProductByBarcode(code) {
            withAnimation {
                foundProduct = product
            }

            // Auto-dismiss after delay if no action
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                if foundProduct?.barcode == code {
                    foundProduct = nil
                }
            }
        } else {
            errorMessage = "لم يتم العثور على منتج بهذا الباركود: \(code)"
            showError = true
            scannedCode = nil
        }
    }
}

// MARK: - Corner Shape
struct CornerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        return path
    }
}

// MARK: - Product Found Card
struct ProductFoundCard: View {
    let product: Product
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                // Product Info
                VStack(alignment: .trailing, spacing: 4) {
                    Text(product.name)
                        .font(.headline)
                        .foregroundColor(.tshTextPrimary)
                        .lineLimit(2)

                    Text("SKU: \(product.sku)")
                        .font(.caption)
                        .foregroundColor(.tshTextSecondary)

                    Text(CurrencyFormatter.formatIQD(product.price))
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.tshPrimary)
                }

                Spacer()

                // Product Image Placeholder
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.tshPrimary.opacity(0.1))
                    .frame(width: 60, height: 60)
                    .overlay(
                        Image(systemName: "cube.box")
                            .foregroundColor(.tshPrimary)
                    )
            }

            // Stock Status
            HStack {
                Text(product.stockStatus.arabicLabel)
                    .font(.caption)
                    .foregroundColor(product.stockStatus == .outOfStock ? .tshError : .tshSuccess)

                Spacer()

                Text("المخزون: \(product.stockLevel)")
                    .font(.caption)
                    .foregroundColor(.tshTextSecondary)
            }

            // Add Button
            Button(action: onAdd) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("إضافة للسلة")
                }
                .tshPrimaryButton()
            }
            .disabled(product.stockLevel == 0)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: -5)
    }
}

// MARK: - Barcode Scanner View Representable
struct BarcodeScannerViewRepresentable: UIViewRepresentable {
    @Binding var scannedCode: String?
    @Binding var torchOn: Bool

    func makeUIView(context: Context) -> BarcodeScannerUIView {
        let view = BarcodeScannerUIView()
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ uiView: BarcodeScannerUIView, context: Context) {
        uiView.setTorch(on: torchOn)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, BarcodeScannerDelegate {
        let parent: BarcodeScannerViewRepresentable

        init(_ parent: BarcodeScannerViewRepresentable) {
            self.parent = parent
        }

        func barcodeScannerDidScan(code: String, type: AVMetadataObject.ObjectType) {
            DispatchQueue.main.async {
                self.parent.scannedCode = code
            }
        }

        func barcodeScannerDidFail(error: BarcodeScannerError) {
            print("Scanner error: \(error.localizedDescription)")
        }
    }
}

// MARK: - Barcode Scanner UIView
class BarcodeScannerUIView: UIView {
    weak var delegate: BarcodeScannerDelegate?

    private let scanner = BarcodeScannerService()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupScanner()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupScanner()
    }

    private func setupScanner() {
        scanner.delegate = self.delegate as? BarcodeScannerDelegate ?? self

        scanner.checkCameraAuthorization { [weak self] authorized in
            guard authorized else { return }

            if self?.scanner.setupSession() == true {
                if let previewLayer = self?.scanner.getPreviewLayer(for: self?.bounds ?? .zero) {
                    DispatchQueue.main.async {
                        self?.layer.insertSublayer(previewLayer, at: 0)
                    }
                }
                self?.scanner.startScanning()
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if let previewLayer = layer.sublayers?.first as? AVCaptureVideoPreviewLayer {
            previewLayer.frame = bounds
        }
    }

    func setTorch(on: Bool) {
        scanner.toggleTorch(on: on)
    }

    deinit {
        scanner.cleanup()
    }
}

// MARK: - BarcodeScannerUIView + BarcodeScannerDelegate
extension BarcodeScannerUIView: BarcodeScannerDelegate {
    func barcodeScannerDidScan(code: String, type: AVMetadataObject.ObjectType) {
        // Forward to the actual delegate
        delegate?.barcodeScannerDidScan(code: code, type: type)
    }

    func barcodeScannerDidFail(error: BarcodeScannerError) {
        delegate?.barcodeScannerDidFail(error: error)
    }
}

// MARK: - Preview
#Preview {
    ScannerView { product in
        print("Scanned: \(product.name)")
    }
    .environmentObject(SyncManager.shared)
}
