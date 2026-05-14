import SwiftUI
import AVFoundation
import UIKit

struct KundenScanFlowView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    
    @State private var activeStep: ScanStep = .scanner
    @State private var scannedCode = ""
    @State private var syncError: String? = nil
    
    enum ScanStep {
        case scanner
        case manualInput
        case result
    }
    
    var body: some View {
        ZStack {
            if businessStore.activeStampCard == nil {
                ScannerNoActiveStampCardView()
            } else {
                switch activeStep {
                case .scanner:
                    ScannerMainView(
                        activeStep: $activeStep,
                        scannedCode: $scannedCode,
                        syncError: syncError
                    )
                    
                case .manualInput:
                    ManualIDInputView(
                        activeStep: $activeStep,
                        customerID: $scannedCode
                    )
                    
                case .result:
                    ScanResultView(
                        activeStep: $activeStep,
                        scannedCode: scannedCode
                    )
                    .environmentObject(businessStore)
                    .environmentObject(authVM)
                }
            }
        }
        .onAppear {
            businessStore.startBusinessContentLiveSync(
                businessId: authVM.businessId
            ) { errorMessage in
                syncError = errorMessage
            }
        }
        .onDisappear {
            businessStore.stopBusinessContentLiveSync()
        }
        .transition(.opacity)
        .animation(.default, value: activeStep)
    }
}

// MARK: - No Active Stamp Card State

struct ScannerNoActiveStampCardView: View {
    @Environment(\.dismiss) private var dismiss
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            Spacer()
            
            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .fill(activeColor.opacity(0.12))
                        .frame(width: 112, height: 112)
                    
                    Image(systemName: "ticket.badge.plus")
                        .font(.system(size: 52, weight: .semibold))
                        .foregroundColor(activeColor)
                }
                
                VStack(spacing: 10) {
                    Text("Keine aktive Stempelkarte")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                    
                    Text("Du kannst Kunden erst scannen und Stempel vergeben, wenn du mindestens eine aktive Stempelkarte erstellt hast.")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.horizontal, 30)
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    ScannerRequirementRow(
                        icon: "storefront.fill",
                        title: "Geschäft ist angelegt",
                        text: "Dein Geschäft wurde gespeichert."
                    )
                    
                    ScannerRequirementRow(
                        icon: "ticket.fill",
                        title: "Stempelkarte fehlt",
                        text: "Erstelle im Dashboard zuerst deine eigene Stempelkarte."
                    )
                    
                    ScannerRequirementRow(
                        icon: "qrcode.viewfinder",
                        title: "Scanner danach bereit",
                        text: "Sobald eine aktive Karte existiert, kannst du Kunden scannen."
                    )
                }
                .padding(18)
                .background(Color.white)
                .cornerRadius(22)
                .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 6)
                .padding(.horizontal, 24)
                
                Button(action: {
                    dismiss()
                }) {
                    Text("Zurück zum Dashboard")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(activeColor)
                        .cornerRadius(16)
                }
                .padding(.horizontal, 24)
            }
            
            Spacer()
            Spacer()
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
            
            Color.clear.frame(width: 22, height: 22)
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .padding(.bottom, 16)
    }
}

struct ScannerRequirementRow: View {
    let icon: String
    let title: String
    let text: String
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 12)
                .fill(activeColor.opacity(0.10))
                .frame(width: 42, height: 42)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(activeColor)
                )
            
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                
                Text(text)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(2)
            }
            
            Spacer()
        }
    }
}

// MARK: - Scanner View

struct ScannerMainView: View {
    @Binding var activeStep: KundenScanFlowView.ScanStep
    @Binding var scannedCode: String
    
    let syncError: String?
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var cameraError: String? = nil
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    titleSection
                    
                    if let syncError {
                        errorBox(syncError)
                    }
                    
                    scannerBox
                    
                    if let cameraError {
                        errorBox(cameraError)
                    }
                    
                    Button {
                        scannedCode = "928374"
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
                        scannedCode = ""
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
    
    private var titleSection: some View {
        VStack(spacing: 8) {
            Text("Kundenidentifikation")
                .font(.caption)
                .foregroundColor(.gray)
            
            Text("QR-Code scannen")
                .font(.system(size: 28, weight: .bold, design: .rounded))
            
            Text("Scanne den Kunden-QR für Stempel oder den Gewinn-QR zum Einlösen.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 30)
        }
        .padding(.top, 16)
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
                                scannedCode = rawCode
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
            
            ScannerCornerFrame()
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
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer()
        }
        .padding(14)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
        .padding(.horizontal, 24)
    }
}

// MARK: - Manual Input

struct ManualIDInputView: View {
    @Binding var activeStep: KundenScanFlowView.ScanStep
    @Binding var customerID: String
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var cleanCustomerID: String {
        customerID.filter { $0.isNumber }
    }
    
    private var canContinue: Bool {
        cleanCustomerID.count >= 6
    }
    
    var body: some View {
        VStack(spacing: 20) {
            header
            
            VStack(spacing: 10) {
                Text("Kunden-ID eingeben")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                
                Text("Beispiel-ID: 928374")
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
                customerID = cleanCustomerID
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
                        .fill(index < cleanCustomerID.count ? activeColor : Color.gray.opacity(0.25))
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
            if cleanCustomerID.count < 8 {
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
        let digits = Array(cleanCustomerID)
        return index < digits.count ? String(digits[index]) : ""
    }
}

// MARK: - Result View

struct ScanResultView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    
    @Binding var activeStep: KundenScanFlowView.ScanStep
    
    let scannedCode: String
    
    @State private var resolvedCustomer: BusinessCustomer? = nil
    @State private var isResolvingCustomer = false
    @State private var didResolveCustomer = false
    
    @State private var showStampSuccess = false
    @State private var showRewardSuccess = false
    @State private var showNotEnoughRewardAlert = false
    @State private var showNoCardAlert = false
    @State private var scanError: String? = nil
    @State private var isProcessingAction = false
    
    private let contentService = BusinessContentService()
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var isRewardQRCode: Bool {
        scannedCode.trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
            .hasPrefix("STAMPED-REWARD|")
    }
    
    private var normalizedCustomerCode: String {
        CustomerCodeParser.extractCustomerCode(from: scannedCode)
    }
    
    private var localCustomer: BusinessCustomer? {
        businessStore.findCustomerForScan(code: normalizedCustomerCode)
    }
    
    private var customer: BusinessCustomer? {
        localCustomer ?? resolvedCustomer
    }
    
    private var activeCard: StampCard? {
        businessStore.activeStampCard
    }
    
    private var requiredStamps: Int {
        activeCard?.requiredStamps ?? 0
    }
    
    private var progressStamps: Int {
        guard let customer else { return 0 }
        return businessStore.customerProgressStamps(customer)
    }
    
    private var availableRewards: Int {
        guard let customer else { return 0 }
        return businessStore.availableRewards(for: customer.id)
    }
    
    private var canRedeemReward: Bool {
        availableRewards > 0
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                Text(isRewardQRCode ? "Gewinn-Scan" : "Kunden-Scan")
                    .font(.system(size: 22, weight: .bold))
                    .frame(maxWidth: .infinity)
                
                if let scanError {
                    errorBox(scanError)
                }
                
                if activeCard == nil {
                    noActiveStampCardState
                } else if isProcessingAction && isRewardQRCode {
                    loadingState(title: "Gewinn wird eingelöst...", text: "Bitte kurz warten.")
                } else if isResolvingCustomer {
                    loadingState(title: "Kunde wird gesucht...", text: "Wir prüfen die Kunden-ID im Nutzerkonto.")
                } else if isRewardQRCode {
                    rewardQRCodeState
                } else if let customer {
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
        .onAppear {
            handleScanOnAppear()
        }
        .alert("Stempel hinzugefügt", isPresented: $showStampSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Der Stempel wurde dem Kundenkonto gutgeschrieben.")
        }
        .alert("Belohnung eingelöst", isPresented: $showRewardSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Die Belohnung wurde erfolgreich eingelöst.")
        }
        .alert("Keine Belohnung verfügbar", isPresented: $showNotEnoughRewardAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Dieser Kunde hat aktuell noch keine einlösbare Belohnung.")
        }
        .alert("Keine aktive Stempelkarte", isPresented: $showNoCardAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Erstelle zuerst im Dashboard eine Stempelkarte.")
        }
    }
    
    private func handleScanOnAppear() {
        guard activeCard != nil else { return }
        
        if isRewardQRCode {
            redeemScannedRewardQRCode()
        } else {
            resolveCustomerIfNeeded()
        }
    }
    
    private func resolveCustomerIfNeeded() {
        guard !didResolveCustomer else { return }
        didResolveCustomer = true
        
        guard activeCard != nil else { return }
        
        if localCustomer != nil {
            return
        }
        
        guard !normalizedCustomerCode.isEmpty else {
            scanError = "Die gescannte Kunden-ID ist ungültig."
            return
        }
        
        isResolvingCustomer = true
        scanError = nil
        
        contentService.findOrCreateBusinessCustomerFromGlobalCode(
            businessId: authVM.businessId,
            rawCustomerCode: normalizedCustomerCode
        ) { result in
            DispatchQueue.main.async {
                isResolvingCustomer = false
                
                switch result {
                case .success(let customer):
                    resolvedCustomer = customer
                    scanError = nil
                    
                case .failure(let error):
                    resolvedCustomer = nil
                    scanError = error.localizedDescription
                }
            }
        }
    }
    
    private func redeemScannedRewardQRCode() {
        guard !isProcessingAction else { return }
        
        guard let activeCard else {
            showNoCardAlert = true
            return
        }
        
        isProcessingAction = true
        scanError = nil
        
        contentService.redeemRewardFromPayload(
            businessId: authVM.businessId,
            rewardPayload: scannedCode,
            activeCard: activeCard
        ) { result in
            DispatchQueue.main.async {
                isProcessingAction = false
                
                switch result {
                case .success(let customer):
                    resolvedCustomer = customer
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    showRewardSuccess = true
                    
                case .failure(let error):
                    scanError = error.localizedDescription
                    
                    if (error as NSError).localizedDescription.contains("Belohnung") {
                        showNotEnoughRewardAlert = true
                    }
                }
            }
        }
    }
    
    private func loadingState(title: String, text: String) -> some View {
        VStack(spacing: 16) {
            ProgressView()
                .tint(activeColor)
                .scaleEffect(1.15)
            
            Text(title)
                .font(.system(size: 18, weight: .bold))
            
            Text(text)
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(24)
    }
    
    private var rewardQRCodeState: some View {
        VStack(spacing: 18) {
            Image(systemName: scanError == nil ? "checkmark.seal.fill" : "gift.fill")
                .font(.system(size: 58, weight: .semibold))
                .foregroundColor(scanError == nil ? .green : activeColor.opacity(0.55))
            
            Text(scanError == nil ? "Gewinn verarbeitet" : "Gewinn konnte nicht eingelöst werden")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
            
            if let customer {
                Text("Kunde: \(customer.name)")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
            
            Text(scanError == nil ? "Die Belohnung wurde erfolgreich beim Kunden abgezogen." : "Bitte prüfe den QR-Code oder löse die Belohnung im Demo-Modus per Button ein.")
                .font(.system(size: 15))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(24)
        .background(Color.white)
        .cornerRadius(24)
    }
    
    private var noActiveStampCardState: some View {
        VStack(spacing: 18) {
            Image(systemName: "ticket.badge.plus")
                .font(.system(size: 58, weight: .semibold))
                .foregroundColor(activeColor.opacity(0.55))
            
            Text("Keine aktive Stempelkarte")
                .font(.system(size: 24, weight: .bold, design: .rounded))
            
            Text("Erstelle zuerst im Dashboard eine Stempelkarte. Erst danach kannst du Kunden Stempel geben oder Belohnungen einlösen.")
                .font(.system(size: 15))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
            
            Button("Zurück zum Scanner") {
                activeStep = .scanner
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(activeColor)
        }
        .padding(24)
        .background(Color.white)
        .cornerRadius(24)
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
            
            Text(customer.email.isEmpty ? "Keine E-Mail hinterlegt" : customer.email)
                .font(.caption)
                .foregroundColor(.gray)
            
            Text("Kunden-ID: \(displayCustomerCode(customer))")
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
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(activeCard?.title ?? "Aktive Stempelkarte")
                        .font(.system(size: 20, weight: .bold))
                    
                    Text(activeCard?.rewardText ?? "Belohnung")
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                if availableRewards > 0 {
                    Text("\(availableRewards)x bereit")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(activeColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(activeColor.opacity(0.10))
                        .cornerRadius(14)
                }
            }
            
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
                                .stroke(
                                    Color.gray.opacity(0.25),
                                    style: StrokeStyle(
                                        lineWidth: 1.2,
                                        dash: index < progressStamps ? [] : [3, 3]
                                    )
                                )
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
                guard activeCard != nil else {
                    showNoCardAlert = true
                    return
                }
                
                isProcessingAction = true
                scanError = nil
                
                businessStore.addStampToCustomerRemote(customerId: customer.id) { success, errorMessage in
                    isProcessingAction = false
                    
                    if success {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        showStampSuccess = true
                    } else {
                        scanError = errorMessage ?? "Der Stempel konnte nicht gespeichert werden."
                    }
                }
            } label: {
                HStack {
                    if isProcessingAction {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "plus.circle.fill")
                        Text("Stempel geben")
                    }
                }
            }
            .buttonStyle(LargeBrandButtonStyle(isEnabled: !isProcessingAction))
            .disabled(isProcessingAction)
            
            Button {
                guard activeCard != nil else {
                    showNoCardAlert = true
                    return
                }
                
                isProcessingAction = true
                scanError = nil
                
                businessStore.redeemRewardForCustomerRemote(customerId: customer.id) { success, errorMessage in
                    isProcessingAction = false
                    
                    if success {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        showRewardSuccess = true
                    } else {
                        scanError = errorMessage ?? "Die Belohnung konnte nicht eingelöst werden."
                        showNotEnoughRewardAlert = true
                    }
                }
            } label: {
                HStack {
                    if isProcessingAction {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "gift.fill")
                        Text("Belohnung einlösen")
                    }
                }
                .font(.headline)
                .foregroundColor(canRedeemReward && !isProcessingAction ? .white : .gray.opacity(0.65))
                .frame(maxWidth: .infinity)
                .padding()
                .background(canRedeemReward && !isProcessingAction ? activeColor : Color.gray.opacity(0.12))
                .cornerRadius(15)
            }
            .disabled(!canRedeemReward || isProcessingAction)
        }
    }
    
    private var notFoundState: some View {
        VStack(spacing: 18) {
            Image(systemName: "person.crop.circle.badge.xmark")
                .font(.system(size: 58, weight: .semibold))
                .foregroundColor(activeColor.opacity(0.55))
            
            Text("Kunde nicht gefunden")
                .font(.system(size: 24, weight: .bold, design: .rounded))
            
            Text("Die gescannte oder eingegebene ID wurde weder in deiner Kundenliste noch als Nutzerkonto gefunden.")
                .font(.system(size: 15))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            Text("Gescannte ID: \(normalizedCustomerCode.isEmpty ? "-" : normalizedCustomerCode)")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(activeColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(activeColor.opacity(0.08))
                .cornerRadius(12)
            
            Button("Andere ID eingeben") {
                activeStep = .manualInput
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(activeColor)
        }
        .padding(24)
        .background(Color.white)
        .cornerRadius(24)
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
                .padding(.top, 1)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
    
    private func displayCustomerCode(_ customer: BusinessCustomer) -> String {
        let code = CustomerCodeParser.extractCustomerCode(from: customer.customerCode ?? "")
        return code.isEmpty ? "-" : code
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
                    if granted {
                        self?.setupScanner()
                    } else {
                        self?.onError?("Kamera-Zugriff wurde abgelehnt.")
                    }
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
    
    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard !didScanCode else { return }
        guard let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = object.stringValue else { return }
        
        didScanCode = true
        AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))
        onCodeScanned?(value)
        stopSession()
    }
}

// MARK: - Parser

enum CustomerCodeParser {
    static func extractCustomerCode(from rawValue: String) -> String {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let uppercased = trimmed.uppercased()
        
        if uppercased.hasPrefix("STAMPED-REWARD|") {
            let parts = trimmed.components(separatedBy: "|")
            
            for part in parts {
                if part.hasPrefix("customerCode=") {
                    return part
                        .replacingOccurrences(of: "customerCode=", with: "")
                        .filter { $0.isNumber }
                }
            }
        }
        
        if uppercased.contains("STAMPED-CUSTOMER-") {
            let parts = uppercased.components(separatedBy: "STAMPED-CUSTOMER-")
            
            if let last = parts.last {
                return last.filter { $0.isNumber }
            }
        }
        
        if uppercased.contains("DIGITALSTAMPS-CUSTOMER-") {
            let parts = uppercased.components(separatedBy: "DIGITALSTAMPS-CUSTOMER-")
            
            if let last = parts.last {
                return last.filter { $0.isNumber }
            }
        }
        
        return trimmed.filter { $0.isNumber }
    }
}

// MARK: - Scanner Corner Frame

struct ScannerCornerFrame: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let size: CGFloat = 30
        
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + size))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + size, y: rect.minY))
        
        path.move(to: CGPoint(x: rect.maxX - size, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + size))
        
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY - size))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + size, y: rect.maxY))
        
        path.move(to: CGPoint(x: rect.maxX - size, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - size))
        
        return path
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
            .background(
                isEnabled
                ? Color(red: 0.44, green: 0.31, blue: 0.22)
                : Color.gray.opacity(0.35)
            )
            .cornerRadius(15)
            .padding(.horizontal)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
    }
} 
