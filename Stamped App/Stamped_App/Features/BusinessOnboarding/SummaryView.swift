import SwiftUI

struct SummaryView: View {
    @Binding var currentStep: Int
    
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    
    @State private var showFinalAlert = false
    @State private var showSuccessAlert = false
    @State private var showErrorAlert = false
    @State private var errorMessage = ""
    
    @State private var isSubmitting = false
    
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    @AppStorage("selectedMainTab") private var selectedMainTab = 0
    
    let businessName: String
    let category: String
    let address: String
    let legalForm: String
    let vatId: String
    let taxNumber: String
    let accountHolder: String
    let iban: String
    let bic: String
    let selectedPlan: SubscriptionPlan
    
    let selectedFileName: String?
    let selectedDocumentData: Data?
    let selectedDocumentContentType: String?
    
    private let businessService = BusinessService()
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var isResubmission: Bool {
        businessStore.profile.verificationStatus == .rejected &&
        !(authVM.businessId ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var submitButtonTitle: String {
        isResubmission ? "Neu einreichen" : "Geschäft einreichen"
    }
    
    private var successTitle: String {
        isResubmission ? "Neu eingereicht" : "Registrierung abgeschickt"
    }
    
    private var successMessage: String {
        if isResubmission {
            return "Deine neuen Geschäftsdaten wurden gespeichert. Die alte abgelehnte Einreichung wurde ersetzt. Dein Geschäft wird jetzt erneut von Stamped geprüft."
        }
        
        return "Deine Geschäftsdaten wurden gespeichert. Dein Geschäft wird jetzt von Stamped geprüft. Bis zur Freigabe ist es noch nicht öffentlich sichtbar."
    }
    
    private var canSubmit: Bool {
        !businessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !legalForm.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        selectedFileName != nil &&
        selectedDocumentData != nil &&
        selectedDocumentContentType != nil &&
        !isSubmitting
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            
            ProgressView(value: 1.0)
                .accentColor(brandBrown)
                .scaleEffect(x: 1, y: 2, anchor: .center)
            
            Text("Daten prüfen")
                .font(.system(size: 32, weight: .bold))
            
            Text(isResubmission ? "Bitte kontrolliere deine neuen Angaben, bevor du dein Geschäft erneut einreichst." : "Bitte kontrollieren Sie Ihre Angaben ein letztes Mal, bevor Sie die Registrierung abschließen.")
                .font(.subheadline)
                .foregroundColor(.gray)
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
                    if isResubmission {
                        resubmissionInfoCard
                    }
                    
                    SummaryCard(title: "Geschäftsdetails", targetStep: 2, currentStep: $currentStep) {
                        VStack(alignment: .leading, spacing: 12) {
                            SummaryDetail(label: "UNTERNEHMENSNAME", value: businessName.isEmpty ? "-" : businessName)
                            SummaryDetail(label: "KATEGORIE", value: category.isEmpty ? "-" : category)
                            SummaryDetail(label: "RECHTSFORM", value: legalForm.isEmpty ? "-" : legalForm)
                        }
                    }
                    
                    SummaryCard(title: "Standort", targetStep: 2, currentStep: $currentStep) {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "mappin.and.ellipse")
                                .foregroundColor(.gray)
                            
                            Text(address.isEmpty ? "-" : address)
                                .font(.system(size: 15))
                                .lineSpacing(4)
                        }
                    }
                    
                    SummaryCard(title: "Rechtliche Angaben", targetStep: 3, currentStep: $currentStep) {
                        VStack(alignment: .leading, spacing: 12) {
                            SummaryDetail(label: "UST-ID", value: vatId.isEmpty ? "-" : vatId)
                            SummaryDetail(label: "STEUERNUMMER", value: taxNumber.isEmpty ? "-" : taxNumber)
                        }
                    }
                    
                    SummaryCard(title: "Verifizierungsdokument", targetStep: 4, currentStep: $currentStep) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: selectedFileName == nil ? "doc.badge.exclamationmark" : "checkmark.doc.fill")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(selectedFileName == nil ? .red : .green)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(selectedFileName ?? "Kein Dokument ausgewählt")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.primary)
                                    .lineLimit(2)
                                
                                Text(selectedDocumentContentType ?? "Dokument fehlt")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                        }
                    }
                    
                    SummaryCard(title: "Bankverbindung", targetStep: 5, currentStep: $currentStep) {
                        VStack(alignment: .leading, spacing: 12) {
                            SummaryDetail(label: "KONTOINHABER", value: accountHolder.isEmpty ? "-" : accountHolder)
                            SummaryDetail(label: "IBAN", value: maskedIban)
                            SummaryDetail(label: "BIC", value: bic.isEmpty ? "-" : bic)
                        }
                    }
                    
                    SummaryCard(title: "Abonnement", targetStep: 1, currentStep: $currentStep, badge: "AUSGEWÄHLTER PLAN") {
                        HStack {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(brandBrown.opacity(0.1))
                                
                                Image(systemName: "star.fill")
                                    .foregroundColor(brandBrown)
                            }
                            .frame(width: 44, height: 44)
                            
                            VStack(alignment: .leading, spacing: 3) {
                                Text(selectedPlan.rawValue)
                                    .bold()
                                
                                Text(subscriptionHintText)
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            
                            Spacer()
                            
                            Text("Prüfung")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.orange)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.orange.opacity(0.12))
                                .cornerRadius(12)
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.gray.opacity(0.1))
                        )
                    }
                    
                    pendingInfoCard
                }
                .padding(.bottom, 20)
            }
            
            VStack(spacing: 15) {
                Text(isResubmission ? "Durch Klicken auf „Neu einreichen“ wird deine alte abgelehnte Einreichung ersetzt und dein Geschäft erneut zur Prüfung gesendet." : "Durch Klicken auf „Geschäft einreichen“ werden deine Angaben gespeichert und zur Prüfung an Stamped übermittelt.")
                    .font(.system(size: 10))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                
                Button(action: {
                    showFinalAlert = true
                }) {
                    HStack {
                        if isSubmitting {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text(submitButtonTitle)
                            Image(systemName: "chevron.right")
                        }
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(canSubmit ? brandBrown : Color.gray.opacity(0.45))
                    .cornerRadius(12)
                }
                .disabled(!canSubmit)
                
                Button(action: {
                    currentStep -= 1
                }) {
                    Text("Zurück")
                        .font(.headline)
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.gray.opacity(0.2))
                        )
                }
                .disabled(isSubmitting)
            }
        }
        .padding(.horizontal, 25)
        .disabled(isSubmitting)
        .opacity(isSubmitting ? 0.82 : 1.0)
        .alert(isResubmission ? "Geschäft neu einreichen?" : "Geschäft einreichen?", isPresented: $showFinalAlert) {
            Button("Abbrechen", role: .cancel) { }
            
            Button(isResubmission ? "Neu einreichen" : "Einreichen") {
                submitBusinessOnboarding()
            }
        } message: {
            Text(isResubmission ? "Deine alte abgelehnte Einreichung wird nach erfolgreicher neuer Einreichung ersetzt." : "Dein Geschäft wird in der Datenbank gespeichert und erscheint danach im Admin-Panel zur Prüfung.")
        }
        .alert(successTitle, isPresented: $showSuccessAlert) {
            Button("Verstanden") {
                finishAfterSuccessfulSubmit()
            }
        } message: {
            Text(successMessage)
        }
        .alert("Fehler", isPresented: $showErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
    
    // MARK: - Info Cards
    
    private var pendingInfoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hourglass.badge.shield.half.filled")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.orange)
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 5) {
                Text("Freigabe durch Stamped erforderlich")
                    .font(.system(size: 15, weight: .bold))
                
                Text("Nach dem Absenden sieht Joshua dein Geschäft im Admin-Panel. Erst nach Freigabe und aktivem Dummy-Abo wird dein Geschäft später öffentlich sichtbar.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            
            Spacer()
        }
        .padding(15)
        .background(Color.orange.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.orange.opacity(0.16), lineWidth: 1)
        )
        .cornerRadius(16)
    }
    
    private var resubmissionInfoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "arrow.clockwise.circle.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(brandBrown)
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 5) {
                Text("Erneute Einreichung")
                    .font(.system(size: 15, weight: .bold))
                
                Text("Dein vorheriges Geschäft wurde abgelehnt. Wenn du jetzt neu einreichst, wird die alte abgelehnte Version ersetzt und dein Geschäft geht wieder in Prüfung.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            
            Spacer()
        }
        .padding(15)
        .background(brandBrown.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(brandBrown.opacity(0.16), lineWidth: 1)
        )
        .cornerRadius(16)
    }
    
    // MARK: - Helpers
    
    private var subscriptionHintText: String {
        switch selectedPlan {
        case .trial:
            return "30 Tage Testphase nach Freigabe"
        case .pro, .premium:
            return "Wird nach Admin-Freigabe und Dummy-Abo aktiviert"
        }
    }
    
    private var maskedIban: String {
        let cleanIban = iban
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        
        guard cleanIban.count >= 8 else {
            return cleanIban.isEmpty ? "-" : cleanIban
        }
        
        let lastFour = cleanIban.suffix(4)
        return "•••• •••• •••• \(lastFour)"
    }
    
    // MARK: - Submit
    
    private func submitBusinessOnboarding() {
        guard let selectedFileName,
              let selectedDocumentData,
              let selectedDocumentContentType else {
            errorMessage = "Bitte lade ein Verifizierungsdokument hoch."
            showErrorAlert = true
            return
        }
        
        isSubmitting = true
        authVM.errorMessage = nil
        
        let previousBusinessId = isResubmission ? authVM.businessId : nil
        
        businessService.createBusinessFromOnboarding(
            businessName: businessName,
            category: category,
            address: address,
            legalForm: legalForm,
            vatId: vatId,
            taxNumber: taxNumber,
            accountHolder: accountHolder,
            iban: iban,
            bic: bic,
            selectedPlan: selectedPlan,
            documentFileName: selectedFileName,
            documentData: selectedDocumentData,
            documentContentType: selectedDocumentContentType,
            previousBusinessId: previousBusinessId
        ) { result in
            DispatchQueue.main.async {
                isSubmitting = false
                
                switch result {
                case .success(let businessId):
                    saveLocalBusinessCache(businessId: businessId)
                    showSuccessAlert = true
                    
                case .failure(let error):
                    errorMessage = error.localizedDescription
                    showErrorAlert = true
                }
            }
        }
    }
    
    private func saveLocalBusinessCache(businessId: String) {
        businessStore.saveFromOnboarding(
            businessName: businessName,
            category: category,
            address: address,
            legalForm: legalForm,
            vatId: vatId,
            taxNumber: taxNumber,
            accountHolder: accountHolder,
            iban: iban,
            bic: bic,
            selectedPlan: selectedPlan
        )
        
        businessStore.profile.verificationStatus = .pending
        businessStore.profile.verificationSubmittedAt = Date()
        businessStore.profile.verifiedAt = nil
        businessStore.profile.verificationMessage = "Dein Geschäft wurde eingereicht und wartet auf Freigabe."
        businessStore.profile.isPublished = false
        
        businessStore.subscription.isActive = false
        businessStore.subscription.status = .pendingVerification
        businessStore.subscription.isPaymentMethodVerified = false
        
        if selectedPlan == .trial {
            businessStore.subscription.trialStartedAt = nil
            businessStore.subscription.trialEndsAt = nil
            businessStore.subscription.hasUsedTrial = false
            businessStore.subscription.nextBillingDate = "Nach Freigabe"
        } else {
            businessStore.subscription.trialStartedAt = nil
            businessStore.subscription.trialEndsAt = nil
            businessStore.subscription.hasUsedTrial = false
            businessStore.subscription.nextBillingDate = "Nach Abo-Aktivierung"
        }
        
        authVM.businessId = businessId
        authVM.accountType = .business
        authVM.businessUserRole = .admin
        authVM.isBusinessUpgradeFlow = false
        authVM.didRegister = false
        authVM.isAuthenticated = true
    }
    
    private func finishAfterSuccessfulSubmit() {
        selectedMainTab = 3
        isLoggedIn = true
        
        withAnimation(.spring()) {
            authVM.isLoggedIn = true
        }
    }
}

// MARK: - Hilfs-Views

struct SummaryCard<Content: View>: View {
    let title: String
    let targetStep: Int
    @Binding var currentStep: Int
    var badge: String? = nil
    let content: Content
    
    init(
        title: String,
        targetStep: Int,
        currentStep: Binding<Int>,
        badge: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.targetStep = targetStep
        self._currentStep = currentStep
        self.badge = badge
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text(title)
                    .font(.headline)
                
                if let badge = badge {
                    Text(badge)
                        .font(.system(size: 8, weight: .bold))
                        .padding(4)
                        .background(Color.orange.opacity(0.1))
                        .foregroundColor(.orange)
                        .cornerRadius(4)
                }
                
                Spacer()
                
                Button(action: {
                    withAnimation {
                        currentStep = targetStep
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                        Text("Bearbeiten")
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color(red: 0.45, green: 0.31, blue: 0.22))
                }
            }
            
            content
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

struct SummaryDetail: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray)
            
            Text(value)
                .font(.system(size: 16))
                .foregroundColor(.primary)
                .textSelection(.enabled)
        }
    }
}
