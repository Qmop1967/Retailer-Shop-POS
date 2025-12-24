import Foundation
import AVFoundation
import UIKit

// MARK: - Barcode Scanner Delegate
protocol BarcodeScannerDelegate: AnyObject {
    func barcodeScannerDidScan(code: String, type: AVMetadataObject.ObjectType)
    func barcodeScannerDidFail(error: BarcodeScannerError)
}

// MARK: - Barcode Scanner Error
enum BarcodeScannerError: Error, LocalizedError {
    case cameraUnavailable
    case cameraAccessDenied
    case cameraAccessRestricted
    case setupFailed
    case invalidCode

    var errorDescription: String? {
        switch self {
        case .cameraUnavailable:
            return "الكاميرا غير متوفرة"
        case .cameraAccessDenied:
            return "يرجى السماح بالوصول للكاميرا من الإعدادات"
        case .cameraAccessRestricted:
            return "الوصول للكاميرا مقيد"
        case .setupFailed:
            return "فشل إعداد الماسح"
        case .invalidCode:
            return "رمز غير صالح"
        }
    }
}

// MARK: - Barcode Scanner Service
/// Handles barcode scanning using AVFoundation
final class BarcodeScannerService: NSObject {

    // MARK: - Properties
    weak var delegate: BarcodeScannerDelegate?

    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var isScanning = false

    // Supported barcode types for products
    private let supportedTypes: [AVMetadataObject.ObjectType] = [
        .ean8,
        .ean13,
        .upce,
        .code39,
        .code93,
        .code128,
        .pdf417,
        .qr,
        .dataMatrix
    ]

    // MARK: - Camera Authorization
    func checkCameraAuthorization(completion: @escaping (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    completion(granted)
                }
            }
        case .denied:
            delegate?.barcodeScannerDidFail(error: .cameraAccessDenied)
            completion(false)
        case .restricted:
            delegate?.barcodeScannerDidFail(error: .cameraAccessRestricted)
            completion(false)
        @unknown default:
            completion(false)
        }
    }

    // MARK: - Setup Session
    func setupSession() -> Bool {
        guard let videoCaptureDevice = AVCaptureDevice.default(for: .video) else {
            delegate?.barcodeScannerDidFail(error: .cameraUnavailable)
            return false
        }

        let captureSession = AVCaptureSession()
        self.captureSession = captureSession

        do {
            let input = try AVCaptureDeviceInput(device: videoCaptureDevice)

            if captureSession.canAddInput(input) {
                captureSession.addInput(input)
            } else {
                delegate?.barcodeScannerDidFail(error: .setupFailed)
                return false
            }

            let metadataOutput = AVCaptureMetadataOutput()

            if captureSession.canAddOutput(metadataOutput) {
                captureSession.addOutput(metadataOutput)

                metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
                metadataOutput.metadataObjectTypes = supportedTypes.filter {
                    metadataOutput.availableMetadataObjectTypes.contains($0)
                }
            } else {
                delegate?.barcodeScannerDidFail(error: .setupFailed)
                return false
            }

            return true

        } catch {
            delegate?.barcodeScannerDidFail(error: .setupFailed)
            return false
        }
    }

    // MARK: - Preview Layer
    func getPreviewLayer(for frame: CGRect) -> AVCaptureVideoPreviewLayer? {
        guard let session = captureSession else { return nil }

        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.frame = frame
        previewLayer.videoGravity = .resizeAspectFill

        self.previewLayer = previewLayer
        return previewLayer
    }

    // MARK: - Start/Stop Scanning
    func startScanning() {
        guard let session = captureSession, !session.isRunning else { return }

        isScanning = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession?.startRunning()
        }
    }

    func stopScanning() {
        guard let session = captureSession, session.isRunning else { return }

        isScanning = false
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession?.stopRunning()
        }
    }

    // MARK: - Torch Control
    func toggleTorch(on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video),
              device.hasTorch else { return }

        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
        } catch {
            print("Torch error: \(error)")
        }
    }

    // MARK: - Focus
    func focus(at point: CGPoint) {
        guard let device = AVCaptureDevice.default(for: .video),
              device.isFocusPointOfInterestSupported else { return }

        do {
            try device.lockForConfiguration()
            device.focusPointOfInterest = point
            device.focusMode = .autoFocus
            device.unlockForConfiguration()
        } catch {
            print("Focus error: \(error)")
        }
    }

    // MARK: - Cleanup
    func cleanup() {
        stopScanning()
        captureSession = nil
        previewLayer = nil
    }

    deinit {
        cleanup()
    }
}

// MARK: - AVCaptureMetadataOutputObjectsDelegate
extension BarcodeScannerService: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(_ output: AVCaptureMetadataOutput,
                       didOutput metadataObjects: [AVMetadataObject],
                       from connection: AVCaptureConnection) {

        guard isScanning,
              let metadataObject = metadataObjects.first,
              let readableObject = metadataObject as? AVMetadataMachineReadableCodeObject,
              let stringValue = readableObject.stringValue else {
            return
        }

        // Pause scanning briefly to avoid duplicate scans
        isScanning = false

        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        // Play system sound
        AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))

        // Notify delegate
        delegate?.barcodeScannerDidScan(code: stringValue, type: readableObject.type)

        // Re-enable scanning after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.isScanning = true
        }
    }
}
