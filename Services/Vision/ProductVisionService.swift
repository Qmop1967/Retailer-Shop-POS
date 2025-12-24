import Foundation
import UIKit
import Vision
import SwiftUI

// MARK: - Product Vision Service
/// Handles product image recognition using Vision framework and Google Cloud Vision API
@MainActor
final class ProductVisionService: ObservableObject {
    static let shared = ProductVisionService()

    // MARK: - Published Properties
    @Published var isProcessing = false
    @Published var recognizedLabels: [String] = []
    @Published var error: String?

    // MARK: - Dependencies
    private let syncManager = SyncManager.shared

    // MARK: - Google Cloud Vision API
    // Note: For production, store API key securely (not in code)
    private let googleVisionAPIKey = ""  // User should add their API key
    private let googleVisionEndpoint = "https://vision.googleapis.com/v1/images:annotate"

    // MARK: - Initialization
    private init() {}

    // MARK: - Recognize Product from Image
    /// Analyzes an image and returns matching products
    func recognizeProduct(from image: UIImage) async -> [Product] {
        isProcessing = true
        error = nil
        recognizedLabels = []

        // Try on-device Vision first (faster, no API key needed)
        let onDeviceLabels = await analyzeWithVision(image: image)
        recognizedLabels = onDeviceLabels

        // Search for matching products
        let matchedProducts = searchProductsFromLabels(onDeviceLabels)

        // If no matches and we have an API key, try Google Cloud Vision
        if matchedProducts.isEmpty && !googleVisionAPIKey.isEmpty {
            if let cloudLabels = await analyzeWithGoogleVision(image: image) {
                recognizedLabels.append(contentsOf: cloudLabels)
                let cloudMatches = searchProductsFromLabels(cloudLabels)
                isProcessing = false
                return cloudMatches
            }
        }

        isProcessing = false
        return matchedProducts
    }

    // MARK: - On-Device Vision Analysis
    /// Uses Apple's Vision framework for image analysis (no network required)
    private func analyzeWithVision(image: UIImage) async -> [String] {
        guard let cgImage = image.cgImage else { return [] }

        return await withCheckedContinuation { continuation in
            var detectedLabels: [String] = []

            // Create classification request
            let classificationRequest = VNClassifyImageRequest { request, error in
                guard error == nil,
                      let observations = request.results as? [VNClassificationObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                // Get top 10 labels with confidence > 0.3
                detectedLabels = observations
                    .filter { $0.confidence > 0.3 }
                    .prefix(10)
                    .map { $0.identifier }
            }

            // Create text recognition request (for product labels/names)
            let textRequest = VNRecognizeTextRequest { request, error in
                guard error == nil,
                      let observations = request.results as? [VNRecognizedTextObservation] else {
                    return
                }

                let recognizedText = observations
                    .compactMap { $0.topCandidates(1).first?.string }
                    .filter { $0.count > 2 }

                detectedLabels.append(contentsOf: recognizedText)
            }
            textRequest.recognitionLevel = .accurate
            textRequest.recognitionLanguages = ["ar", "en"]

            // Execute requests
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

            do {
                try handler.perform([classificationRequest, textRequest])
                continuation.resume(returning: Array(Set(detectedLabels)))
            } catch {
                print("Vision error: \(error)")
                continuation.resume(returning: [])
            }
        }
    }

    // MARK: - Google Cloud Vision API
    /// Uses Google Cloud Vision for more detailed analysis
    private func analyzeWithGoogleVision(image: UIImage) async -> [String]? {
        guard !googleVisionAPIKey.isEmpty else { return nil }

        // Resize image for API (max 4MB)
        guard let resizedImage = resizeImage(image, maxDimension: 1024),
              let imageData = resizedImage.jpegData(compressionQuality: 0.8) else {
            return nil
        }

        let base64Image = imageData.base64EncodedString()

        // Build request
        let requestBody: [String: Any] = [
            "requests": [
                [
                    "image": [
                        "content": base64Image
                    ],
                    "features": [
                        ["type": "LABEL_DETECTION", "maxResults": 15],
                        ["type": "TEXT_DETECTION"],
                        ["type": "LOGO_DETECTION", "maxResults": 5],
                        ["type": "OBJECT_LOCALIZATION", "maxResults": 10]
                    ]
                ]
            ]
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody),
              let url = URL(string: "\(googleVisionEndpoint)?key=\(googleVisionAPIKey)") else {
            return nil
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                return nil
            }

            return parseGoogleVisionResponse(data)
        } catch {
            print("Google Vision API error: \(error)")
            return nil
        }
    }

    // MARK: - Parse Google Vision Response
    private func parseGoogleVisionResponse(_ data: Data) -> [String] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let responses = json["responses"] as? [[String: Any]],
              let firstResponse = responses.first else {
            return []
        }

        var labels: [String] = []

        // Extract labels
        if let labelAnnotations = firstResponse["labelAnnotations"] as? [[String: Any]] {
            for annotation in labelAnnotations {
                if let description = annotation["description"] as? String {
                    labels.append(description)
                }
            }
        }

        // Extract text
        if let textAnnotations = firstResponse["textAnnotations"] as? [[String: Any]],
           let firstText = textAnnotations.first,
           let fullText = firstText["description"] as? String {
            // Split text into words
            let words = fullText.components(separatedBy: .whitespacesAndNewlines)
                .filter { $0.count > 2 }
            labels.append(contentsOf: words)
        }

        // Extract logos
        if let logoAnnotations = firstResponse["logoAnnotations"] as? [[String: Any]] {
            for annotation in logoAnnotations {
                if let description = annotation["description"] as? String {
                    labels.append(description)
                }
            }
        }

        // Extract objects
        if let objectAnnotations = firstResponse["localizedObjectAnnotations"] as? [[String: Any]] {
            for annotation in objectAnnotations {
                if let name = annotation["name"] as? String {
                    labels.append(name)
                }
            }
        }

        return Array(Set(labels))
    }

    // MARK: - Search Products from Labels
    /// Matches detected labels against product catalog
    private func searchProductsFromLabels(_ labels: [String]) -> [Product] {
        let products = syncManager.cachedProducts
        var matchedProducts: [(product: Product, score: Int)] = []

        for product in products {
            var score = 0

            for label in labels {
                let labelLower = label.lowercased()

                // Check product name (Arabic)
                if product.name.localizedCaseInsensitiveContains(label) {
                    score += 10
                }

                // Check English name if available
                if let nameEn = product.nameEn,
                   nameEn.localizedCaseInsensitiveContains(label) {
                    score += 10
                }

                // Check SKU
                if product.sku.localizedCaseInsensitiveContains(label) {
                    score += 15
                }

                // Check category
                if product.categoryName.localizedCaseInsensitiveContains(label) {
                    score += 5
                }

                // Check description
                if let description = product.description,
                   description.localizedCaseInsensitiveContains(label) {
                    score += 3
                }
            }

            if score > 0 {
                matchedProducts.append((product, score))
            }
        }

        // Sort by score and return top matches
        return matchedProducts
            .sorted { $0.score > $1.score }
            .prefix(10)
            .map { $0.product }
    }

    // MARK: - Helper: Resize Image
    private func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage? {
        let scale = min(maxDimension / image.size.width, maxDimension / image.size.height)
        if scale >= 1 { return image }

        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        UIGraphicsBeginImageContextWithOptions(newSize, true, 1)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return resized
    }

    // MARK: - Clear State
    func clear() {
        isProcessing = false
        recognizedLabels = []
        error = nil
    }
}

// MARK: - Product Image Picker View
/// SwiftUI view for capturing or selecting product images
struct ProductImagePickerView: View {
    @StateObject private var visionService = ProductVisionService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showImagePicker = false
    @State private var showCamera = false
    @State private var selectedImage: UIImage?
    @State private var matchedProducts: [Product] = []

    let onProductSelected: (Product) -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 50))
                        .foregroundColor(.tshPrimary)

                    Text("البحث بالصورة")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("التقط صورة للمنتج أو اختر من المعرض")
                        .font(.subheadline)
                        .foregroundColor(.tshTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)

                // Image Preview
                if let image = selectedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 200)
                        .cornerRadius(12)
                        .padding()
                }

                // Processing Indicator
                if visionService.isProcessing {
                    VStack(spacing: 12) {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .tshPrimary))

                        Text("جاري تحليل الصورة...")
                            .font(.subheadline)
                            .foregroundColor(.tshTextSecondary)
                    }
                    .padding()
                }

                // Recognized Labels
                if !visionService.recognizedLabels.isEmpty {
                    VStack(alignment: .trailing, spacing: 8) {
                        Text("تم التعرف على:")
                            .font(.caption)
                            .foregroundColor(.tshTextSecondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(visionService.recognizedLabels.prefix(8), id: \.self) { label in
                                    Text(label)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.tshPrimary.opacity(0.1))
                                        .cornerRadius(8)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Matched Products
                if !matchedProducts.isEmpty {
                    VStack(alignment: .trailing, spacing: 8) {
                        Text("المنتجات المطابقة:")
                            .font(.subheadline)
                            .fontWeight(.medium)

                        ScrollView {
                            LazyVStack(spacing: 8) {
                                ForEach(matchedProducts) { product in
                                    ProductMatchRow(product: product) {
                                        onProductSelected(product)
                                        dismiss()
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }

                Spacer()

                // Action Buttons
                HStack(spacing: 12) {
                    // Camera Button
                    Button {
                        showCamera = true
                    } label: {
                        HStack {
                            Image(systemName: "camera.fill")
                            Text("التقاط صورة")
                        }
                        .tshPrimaryButton()
                    }

                    // Gallery Button
                    Button {
                        showImagePicker = true
                    } label: {
                        HStack {
                            Image(systemName: "photo.fill")
                            Text("من المعرض")
                        }
                        .tshSecondaryButton()
                    }
                }
                .padding()
            }
            .navigationTitle("البحث بالصورة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إغلاق") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(image: $selectedImage, sourceType: .photoLibrary)
            }
            .sheet(isPresented: $showCamera) {
                ImagePicker(image: $selectedImage, sourceType: .camera)
            }
            .onChange(of: selectedImage) { newImage in
                if let image = newImage {
                    Task {
                        matchedProducts = await visionService.recognizeProduct(from: image)
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - Product Match Row
struct ProductMatchRow: View {
    let product: Product
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack {
                // Product Info
                VStack(alignment: .trailing, spacing: 4) {
                    Text(product.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.tshTextPrimary)

                    Text(CurrencyFormatter.formatIQD(product.price))
                        .font(.caption)
                        .foregroundColor(.tshPrimary)
                }

                Spacer()

                // Chevron
                Image(systemName: "chevron.left")
                    .foregroundColor(.tshTextSecondary)
            }
            .padding()
            .background(Color.white)
            .cornerRadius(8)
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
    }
}

// MARK: - Image Picker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    let sourceType: UIImagePickerController.SourceType

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                 didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.image = image
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
