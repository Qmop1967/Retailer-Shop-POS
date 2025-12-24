import SwiftUI

// MARK: - Printer Settings View
/// View for connecting and managing Bluetooth thermal printer
struct PrinterSettingsView: View {
    @StateObject private var printerManager = BluetoothPrinterManager.shared
    @StateObject private var receiptService = ReceiptService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showTestPrintAlert = false
    @State private var testPrintMessage = ""
    @State private var isTestPrinting = false

    var body: some View {
        NavigationStack {
            List {
                // Connection Status Section
                connectionStatusSection

                // Connected Printer Section
                if printerManager.connectionState.isConnected {
                    connectedPrinterSection
                }

                // Discovered Printers Section
                if !printerManager.discoveredPrinters.isEmpty {
                    discoveredPrintersSection
                }

                // Actions Section
                actionsSection

                // Help Section
                helpSection
            }
            .navigationTitle("إعدادات الطابعة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("إغلاق") {
                        dismiss()
                    }
                }
            }
            .alert("نتيجة الطباعة", isPresented: $showTestPrintAlert) {
                Button("حسناً", role: .cancel) {}
            } message: {
                Text(testPrintMessage)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Connection Status Section
    private var connectionStatusSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(printerManager.connectionState.description)
                        .font(.subheadline)
                        .foregroundColor(statusColor)

                    if case .scanning = printerManager.connectionState {
                        Text("جاري البحث عن الأجهزة...")
                            .font(.caption)
                            .foregroundColor(.tshTextSecondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("حالة الاتصال")
                        .font(.subheadline)
                        .foregroundColor(.tshTextSecondary)

                    statusIndicator
                }
            }
        } header: {
            Text("الحالة")
        }
    }

    // MARK: - Connected Printer Section
    private var connectedPrinterSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(printerManager.connectedPrinter?.name ?? "طابعة")
                        .font(.headline)
                        .foregroundColor(.tshTextPrimary)

                    Text("متصلة")
                        .font(.caption)
                        .foregroundColor(.tshSuccess)
                }

                Spacer()

                Image(systemName: "printer.fill")
                    .font(.title2)
                    .foregroundColor(.tshSuccess)
            }

            // Disconnect Button
            Button(role: .destructive) {
                printerManager.disconnect()
            } label: {
                HStack {
                    Image(systemName: "xmark.circle")
                    Spacer()
                    Text("قطع الاتصال")
                }
            }

            // Test Print Button
            Button {
                performTestPrint()
            } label: {
                HStack {
                    if isTestPrinting {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                    } else {
                        Image(systemName: "doc.text")
                    }
                    Spacer()
                    Text("طباعة تجريبية")
                }
            }
            .disabled(isTestPrinting)
        } header: {
            Text("الطابعة المتصلة")
        }
    }

    // MARK: - Discovered Printers Section
    private var discoveredPrintersSection: some View {
        Section {
            ForEach(printerManager.discoveredPrinters) { printer in
                Button {
                    printerManager.connect(to: printer)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(printer.name)
                                .font(.subheadline)
                                .foregroundColor(.tshTextPrimary)

                            Text("اضغط للاتصال")
                                .font(.caption)
                                .foregroundColor(.tshTextSecondary)
                        }

                        Spacer()

                        if printerManager.connectionState == .connecting,
                           printerManager.connectedPrinter?.id == printer.id {
                            ProgressView()
                        } else {
                            Image(systemName: "chevron.left")
                                .foregroundColor(.tshTextSecondary)
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text("الأجهزة المتوفرة")
                Spacer()
                Text("\(printerManager.discoveredPrinters.count)")
                    .font(.caption)
                    .foregroundColor(.tshTextSecondary)
            }
        }
    }

    // MARK: - Actions Section
    private var actionsSection: some View {
        Section {
            // Scan Button
            Button {
                printerManager.startScanning()
            } label: {
                HStack {
                    if case .scanning = printerManager.connectionState {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                        Spacer()
                        Text("جاري البحث...")
                    } else {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                        Spacer()
                        Text("البحث عن الطابعات")
                    }
                }
            }
            .disabled(printerManager.connectionState == .scanning)
        } header: {
            Text("الإجراءات")
        }
    }

    // MARK: - Help Section
    private var helpSection: some View {
        Section {
            VStack(alignment: .trailing, spacing: 8) {
                HelpRow(number: "1", text: "تأكد من تشغيل البلوتوث")
                HelpRow(number: "2", text: "شغّل الطابعة وانتظر حتى تصبح جاهزة")
                HelpRow(number: "3", text: "اضغط على 'البحث عن الطابعات'")
                HelpRow(number: "4", text: "اختر الطابعة من القائمة")
            }
            .padding(.vertical, 4)
        } header: {
            Text("تعليمات الاتصال")
        } footer: {
            Text("الطابعة المدعومة: POSbank Bluetooth")
        }
    }

    // MARK: - Helper Views
    private var statusColor: Color {
        switch printerManager.connectionState {
        case .connected:
            return .tshSuccess
        case .connecting, .scanning:
            return .tshWarning
        case .disconnected:
            return .tshTextSecondary
        case .error:
            return .tshError
        }
    }

    private var statusIndicator: some View {
        Circle()
            .fill(statusColor)
            .frame(width: 12, height: 12)
    }

    // MARK: - Actions
    private func performTestPrint() {
        isTestPrinting = true

        receiptService.printTestReceipt { result in
            isTestPrinting = false

            switch result {
            case .success:
                testPrintMessage = "تمت الطباعة بنجاح!"
            case .failure(let error):
                testPrintMessage = "فشلت الطباعة: \(error.localizedDescription)"
            }

            showTestPrintAlert = true
        }
    }
}

// MARK: - Help Row
struct HelpRow: View {
    let number: String
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
                .font(.caption)
                .foregroundColor(.tshTextSecondary)

            Spacer()

            ZStack {
                Circle()
                    .fill(Color.tshPrimary.opacity(0.1))
                    .frame(width: 24, height: 24)

                Text(number)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.tshPrimary)
            }
        }
    }
}

// MARK: - Preview
#Preview {
    PrinterSettingsView()
}
