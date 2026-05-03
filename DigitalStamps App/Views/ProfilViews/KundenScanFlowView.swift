import SwiftUI
import AVFoundation
import UIKit

struct KundenScanFlowView: View {
    @EnvironmentObject var businessStore: BusinessStore
    
    @State private var activeStep: ScanStep = .scanner
    @State private var scannedCustomerCode = "928374"
    
    enum ScanStep {
        case scanner
        case manualInput
        case result
    }
    
    var body: some View {
        ZStack {
            switch activeStep {
            case .scanner:
                ScannerMainView(
                    activeStep: $activeStep,
                    scannedCustomerCode: $scannedCustomerCode
                )
                
            case .manualInput:
                ManualIDInputView(
                    activeStep: $activeStep,
                    customerID: $scannedCustomerCode
                )
                
            case .result:
                ScanResultView(
                    activeStep: $activeStep,
                    customerCode: scannedCustomerCode
                )
                .environmentObject(businessStore)
            }
        }
        .onAppear {
            businessStore.ensureDemoScanData()
        }
        .transition(.opacity)
        .animation(.default, value: activeStep)
    }
}

// MARK: - Scanner View

struct ScannerMainView: View {
    @Binding var activeStep: KundenScanFlowView.ScanStep
    @Binding var scannedCustomerCode: String
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var cameraError: String? = nil
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    VStack(spacing: 8) {
                        Text("Kundenidentifikation")
                            .font(.caption)
                            .foregroundColor(.gray)
                        
                        Text("Kunden-QR scannen")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                        
                        Text("Positioniere den QR-Code des Kunden im Rahmen. Der Scan startet automatisch.")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                            .padding(.horizontal, 30)
                    }
                    .padding(.top, 16)
                    
                    scannerBox
                    
                    if let cameraError {
                        Text(cameraError)
                            .font(.system(size: 13))
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                    
                    Button {
                        scannedCustomerCode = "928374"
                        activeStep = .result
                    } label: {
                        Text("Demo-Kunden scannen")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                            .background(activeColor)
                            .cornerRadius(16)
                    }
                    .padding(.horizontal, 24)
                    
                    Button {
                        activeStep = .manualInput
                    } label: {
                        HStack {
                            Image(systemName: "keyboard")
                            Text("ID manuell eingeben")
                        }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(activeColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(activeColor.opacity(0.25), lineWidth: 1)
                        )
                        .cornerRadius(16)
                    }
                    .padding(.horizontal, 24)
                    
                    Spacer(minLength: 40)
                }
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Scanner")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 21, weight: .medium))
                .foregroundColor(activeColor)
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .padding(.bottom, 16)
    }
    
    private var scannerBox: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30)
                .fill(Color.black)
                .frame(height: 360)
                .overlay(
                    QRCodeCameraScannerView(
                        onCodeScanned: { rawCode in
                            DispatchQueue.main.async {
                                scannedCustomerCode = rawCode
                                activeStep = .result
                            }
                        },
                        onError: { errorText in
                            DispatchQueue.main.async {
                                cameraError = errorText
                            }
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 30))
                )
            
            QRCornerFrame()
                .stroke(activeColor, lineWidth: 4)
                .frame(width: 240, height: 240)
            
            VStack {
                Spacer()
                
                Text("QR-Code im Rahmen halten")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.45))
                    .cornerRadius(18)
                    .padding(.bottom, 18)
            }
        }
        .padding(.horizontal, 24)
    }
}

// MARK: - Manuelle Eingabe

struct ManualIDInputView: View {
    @Binding var activeStep: KundenScanFlowView.ScanStep
    @Binding var customerID: String
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var canContinue: Bool {
        customerID.filter { $0.isNumber }.count >= 6
    }
    
    var body: some View {
        VStack(spacing: 20) {
            header
            
            VStack(spacing: 10) {
                Text("Kunden-ID eingeben")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                
                Text("Demo-ID: 928374")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            .padding(.top, 35)
            
            codeDisplay
                .padding(.vertical, 34)
            
            numberPad
                .padding(.horizontal, 30)
            
            Spacer()
            
            Button {
                activeStep = .result
            } label: {
                HStack {
                    Text("Kunden finden")
                    Image(systemName: "arrow.right")
                }
            }
            .buttonStyle(LargeBrandButtonStyle(isEnabled: canContinue))
            .disabled(!canContinue)
            
            Button("Zurück zum Scanner") {
                activeStep = .scanner
            }
            .font(.caption)
            .bold()
            .foregroundColor(.gray)
            .padding(.bottom, 30)
        }
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private var header: some View {
        HStack {
            Button(action: {
                activeStep = .scanner
            }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Manuelle Eingabe")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
    }
    
    private var codeDisplay: some View {
        HStack(spacing: 10) {
            ForEach(0..<8, id: \.self) { index in
                VStack(spacing: 8) {
                    Text(character(at: index))
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .frame(width: 24, height: 30)
                    
                    Rectangle()
                        .fill(index < customerID.count ? activeColor : Color.gray.opacity(0.25))
                        .frame(width: 28, height: 3)
                        .cornerRadius(2)
                }
            }
        }
    }
    
    private var numberPad: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 3),
            spacing: 16
        ) {
            ForEach(1...9, id: \.self) { number in
                digitButton("\(number)")
            }
            
            Color.clear.frame(height: 60)
            digitButton("0")
            
            Button {
                if !customerID.isEmpty {
                    customerID.removeLast()
                }
            } label: {
                Image(systemName: "delete.left")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .background(Color.white)
                    .cornerRadius(16)
            }
        }
    }
    
    private func digitButton(_ digit: String) -> some View {
        Button {
            if customerID.count < 8 {
                customerID.append(digit)
            }
        } label: {
            Text(digit)
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .background(Color.white)
                .cornerRadius(16)
        }
    }
    
    private func character(at index: Int) -> String {
        let digits = Array(customerID)
        return index < digits.count ? String(digits[index]) : ""
    }
}

// MARK: - Ergebnis View

struct ScanResultView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Binding var activeStep: KundenScanFlowView.ScanStep
    
    let customerCode: String
    
    @State private var showStampSuccess = false
    @State private var showRewardSuccess = false
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var customer: BusinessCustomer? {
        businessStore.findCustomerForDemoScan(code: customerCode)
    }
    
    private var activeCard: StampCard? {
        businessStore.stampCards.first { $0.isActive && !$0.isDraft }
    }
    
    private var requiredStamps: Int {
        activeCard?.requiredStamps ?? 10
    }
    
    private var progressStamps: Int {
        guard let customer else { return 0 }
        let rest = customer.stampsCollected % requiredStamps
        return customer.stampsCollected > 0 && rest == 0 ? requiredStamps : rest
    }
    
    private var canRedeemReward: Bool {
        guard let customer else { return false }
        return customer.stampsCollected >= requiredStamps
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                Text("Kunden-Scan")
                    .font(.system(size: 22, weight: .bold))
                    .frame(maxWidth: .infinity)
                
                if let customer {
                    customerCard(customer)
                    stampCard
                    actionButtons(customer)
                } else {
                    notFoundState
                }
                
                Button("Zurück zum Scanner") {
                    activeStep = .scanner
                }
                .font(.caption)
                .bold()
                .foregroundColor(.gray)
                .padding(.bottom, 40)
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
        }
        .background(Color(.systemGray6).opacity(0.55))
        .alert("Stempel hinzugefügt", isPresented: $showStampSuccess) {
            Button("OK", role: .cancel) { }
        }
        .alert("Belohnung eingelöst", isPresented: $showRewardSuccess) {
            Button("OK", role: .cancel) { }
        }
    }
    
    private func customerCard(_ customer: BusinessCustomer) -> some View {
        VStack(spacing: 12) {
            Circle()
                .fill(activeColor.opacity(0.18))
                .frame(width: 96, height: 96)
                .overlay(
                    Text(customer.initials)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(activeColor)
                )
            
            Text(customer.name)
                .font(.system(size: 24, weight: .bold, design: .rounded))
            
            Text(customer.email)
                .font(.caption)
                .foregroundColor(.gray)
            
            Text("Kunden-ID: 928374")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(activeColor)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(Color.white)
        .cornerRadius(24)
    }
    
    private var stampCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(activeCard?.title ?? "Demo-Stempelkarte")
                .font(.system(size: 20, weight: .bold))
            
            Text("\(progressStamps) von \(requiredStamps) Stempel")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(activeColor)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 10) {
                ForEach(0..<requiredStamps, id: \.self) { index in
                    Circle()
                        .fill(index < progressStamps ? activeColor.opacity(0.18) : Color.clear)
                        .frame(width: 42, height: 42)
                        .overlay(
                            Circle()
                                .stroke(Color.gray.opacity(0.25), style: StrokeStyle(lineWidth: 1.2, dash: index < progressStamps ? [] : [3, 3]))
                        )
                        .overlay(
                            Image(systemName: index == requiredStamps - 1 ? "gift.fill" : (activeCard?.stampShape.systemImage ?? "seal"))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(activeColor)
                                .opacity(index < progressStamps || index == requiredStamps - 1 ? 1 : 0)
                        )
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
    }
    
    private func actionButtons(_ customer: BusinessCustomer) -> some View {
        VStack(spacing: 12) {
            Button {
                businessStore.addDemoStamp(to: customer.id)
                showStampSuccess = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Stempel geben")
                }
            }
            .buttonStyle(LargeBrandButtonStyle())
            
            Button {
                if businessStore.redeemDemoReward(for: customer.id) {
                    showRewardSuccess = true
                }
            } label: {
                HStack {
                    Image(systemName: "gift.fill")
                    Text("Belohnung einlösen")
                }
                .font(.headline)
                .foregroundColor(canRedeemReward ? .white : .gray.opacity(0.65))
                .frame(maxWidth: .infinity)
                .padding()
                .background(canRedeemReward ? activeColor : Color.gray.opacity(0.12))
                .cornerRadius(15)
            }
            .disabled(!canRedeemReward)
        }
    }
    
    private var notFoundState: some View {
        VStack(spacing: 18) {
            Image(systemName: "person.crop.circle.badge.xmark")
                .font(.system(size: 58, weight: .semibold))
                .foregroundColor(activeColor.opacity(0.55))
            
            Text("Kunde nicht gefunden")
                .font(.system(size: 24, weight: .bold, design: .rounded))
            
            Text("Nutze für den Demo-Test die ID 928374.")
                .font(.system(size: 15))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            Button("Demo-ID verwenden") {
                activeStep = .manualInput
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(activeColor)
        }
        .padding(24)
        .background(Color.white)
        .cornerRadius(24)
    }
}

// MARK: - Camera Scanner

struct QRCodeCameraScannerView: UIViewControllerRepresentable {
    let onCodeScanned: (String) -> Void
    let onError: (String) -> Void
    
    func makeUIViewController(context: Context) -> QRScannerViewController {
        let controller = QRScannerViewController()
        controller.onCodeScanned = onCodeScanned
        controller.onError = onError
        return controller
    }
    
    func updateUIViewController(_ uiViewController: QRScannerViewController, context: Context) { }
}

final class QRScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCodeScanned: ((String) -> Void)?
    var onError: ((String) -> Void)?
    
    private let captureSession = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var didScanCode = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        requestCameraPermissionAndStart()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.layer.bounds
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopSession()
    }
    
    private func requestCameraPermissionAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupScanner()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    granted ? self?.setupScanner() : self?.onError?("Kamera-Zugriff wurde abgelehnt.")
                }
            }
        case .denied, .restricted:
            onError?("Kamera-Zugriff ist nicht erlaubt.")
        @unknown default:
            onError?("Kamera konnte nicht gestartet werden.")
        }
    }
    
    private func setupScanner() {
        guard let device = AVCaptureDevice.default(for: .video) else {
            onError?("Keine Kamera gefunden.")
            return
        }
        
        do {
            let input = try AVCaptureDeviceInput(device: device)
            if captureSession.canAddInput(input) {
                captureSession.addInput(input)
            }
            
            let output = AVCaptureMetadataOutput()
            if captureSession.canAddOutput(output) {
                captureSession.addOutput(output)
                output.setMetadataObjectsDelegate(self, queue: .main)
                output.metadataObjectTypes = [.qr]
            }
            
            let layer = AVCaptureVideoPreviewLayer(session: captureSession)
            layer.videoGravity = .resizeAspectFill
            layer.frame = view.layer.bounds
            view.layer.insertSublayer(layer, at: 0)
            previewLayer = layer
            
            DispatchQueue.global(qos: .userInitiated).async {
                self.captureSession.startRunning()
            }
        } catch {
            onError?("Kamera-Fehler: \(error.localizedDescription)")
        }
    }
    
    private func stopSession() {
        if captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async {
                self.captureSession.stopRunning()
            }
        }
    }
    
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard !didScanCode else { return }
        guard let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = object.stringValue else { return }
        
        didScanCode = true
        AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))
        onCodeScanned?(value)
        stopSession()
    }
}

// MARK: - Helpers

extension BusinessStore {
    func ensureDemoScanData() {
        if customers.isEmpty {
            addCustomer(
                name: "Max Mustermann",
                email: "max.mustermann@example.com",
                stampsCollected: 0,
                rewardsRedeemed: 0,
                lastVisitText: "Gerade eben"
            )
        }
        
        if stampCards.first(where: { $0.isActive && !$0.isDraft }) == nil {
            addStampCard(
                title: "Kaffee-Liebhaber",
                rewardText: "Gratis Kaffee",
                stampsPerPurchase: 1,
                requiredStamps: 10,
                stampShape: .coffee,
                cardMaterial: .kraft,
                isDraft: false
            )
        }
        
        syncStats()
    }
    
    func findCustomerForDemoScan(code: String) -> BusinessCustomer? {
        let cleanCode = code.filter { $0.isNumber }
        
        if cleanCode == "928374" {
            return customers.first
        }
        
        return nil
    }
    
    func addDemoStamp(to customerId: UUID) {
        guard let index = customers.firstIndex(where: { $0.id == customerId }) else { return }
        customers[index].stampsCollected += 1
        customers[index].lastVisitText = "Gerade eben"
        stats.stampsToday += 1
        syncStats()
    }
    
    func redeemDemoReward(for customerId: UUID) -> Bool {
        guard let index = customers.firstIndex(where: { $0.id == customerId }) else { return false }
        let required = stampCards.first(where: { $0.isActive && !$0.isDraft })?.requiredStamps ?? 10
        
        guard customers[index].stampsCollected >= required else { return false }
        
        customers[index].stampsCollected -= required
        customers[index].rewardsRedeemed += 1
        customers[index].lastVisitText = "Gerade eben"
        syncStats()
        return true
    }
}

// MARK: - Button Style

struct LargeBrandButtonStyle: ButtonStyle {
    var isEnabled: Bool = true
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(isEnabled ? Color(red: 0.44, green: 0.31, blue: 0.22) : Color.gray.opacity(0.35))
            .cornerRadius(15)
            .padding(.horizontal)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
    }
}
