import SwiftUI

struct BusinessAccessDestinationView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    
    var body: some View {
        Group {
            if businessStore.canAccessBusinessDashboard {
                BusinessDashboardView()
                    .environmentObject(authVM)
                    .environmentObject(businessStore)
            } else {
                BusinessAccessStatusScreen()
                    .environmentObject(authVM)
                    .environmentObject(businessStore)
            }
        }
    }
}

struct BusinessAccessStatusScreen: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var isReloading = false
    @State private var reloadMessage: String? = nil
    @State private var reloadError: String? = nil
    
    private let businessService = BusinessService()
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var state: BusinessAccessState {
        businessStore.businessAccessState
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                header
                statusHeroCard
                reloadStatusCard
                businessInfoCard
                lockedFeaturesCard
                
                if state == .rejected {
                    resubmitCard
                }
                
                supportInfoCard
                Spacer(minLength: 80)
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 40)
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            reloadBusinessStatus()
            
            businessStore.startBusinessLiveSync(
                businessId: authVM.businessId
            ) { errorMessage in
                reloadError = errorMessage
            }
        }
        .onDisappear {
            businessStore.stopBusinessLiveSync()
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: {
                dismiss()
            }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Geschäftsstatus")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
    }
    
    private var statusHeroCard: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.13))
                    .frame(width: 96, height: 96)
                
                Image(systemName: iconName)
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundColor(iconColor)
            }
            
            VStack(spacing: 9) {
                Text(statusBadgeText)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.4)
                    .foregroundColor(iconColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(iconColor.opacity(0.10))
                    .cornerRadius(16)
                
                Text(title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                
                Text(message)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 8)
            }
        }
        .padding(.vertical, 34)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(28)
        .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 7)
    }
    
    private var reloadStatusCard: some View {
        VStack(spacing: 12) {
            Button(action: reloadBusinessStatus) {
                HStack(spacing: 10) {
                    if isReloading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.clockwise")
                        Text("Status neu laden")
                    }
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(isReloading ? Color.gray.opacity(0.45) : brandBrown)
                .cornerRadius(16)
            }
            .buttonStyle(.plain)
            .disabled(isReloading)
            
            if let reloadMessage {
                Text(reloadMessage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.green)
                    .multilineTextAlignment(.center)
            }
            
            if let reloadError {
                Text(reloadError)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.025), radius: 8, x: 0, y: 4)
    }
    
    private var businessInfoCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            cardHeader(icon: "storefront.fill", title: "Eingereichtes Geschäft")
            
            BusinessStatusInfoRow(label: "Name", value: safeValue(businessStore.profile.businessName))
            BusinessStatusInfoRow(label: "Kategorie", value: safeValue(businessStore.profile.category))
            BusinessStatusInfoRow(label: "Adresse", value: safeValue(businessStore.profile.address))
            BusinessStatusInfoRow(label: "Plan", value: businessStore.subscription.planName)
            BusinessStatusInfoRow(label: "Abo-Status", value: businessStore.subscriptionStatusText)
            BusinessStatusInfoRow(label: "Payment", value: safeValue(BusinessAdminSyncStorage.paymentStatus))
        }
        .businessStatusCardStyle()
    }
    
    private var lockedFeaturesCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            cardHeader(icon: "lock.fill", title: "Gesperrte Funktionen")
            
            VStack(spacing: 11) {
                lockedFeatureRow("Dashboard")
                lockedFeatureRow("QR-Scanner")
                lockedFeatureRow("Stempelkarten")
                lockedFeatureRow("Angebote")
                lockedFeatureRow("Kundenliste")
                lockedFeatureRow("Mitarbeiterverwaltung")
            }
        }
        .businessStatusCardStyle()
    }
    
    private var resubmitCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "arrow.clockwise.circle.fill")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundColor(brandBrown)
                    .padding(.top, 2)
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("Erneut einreichen")
                        .font(.system(size: 17, weight: .bold))
                    
                    Text("Du kannst dein Geschäft neu registrieren. Nach erfolgreicher neuer Einreichung wird die alte abgelehnte Version ersetzt.")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineSpacing(3)
                }
                
                Spacer()
            }
            
            Button(action: startResubmission) {
                HStack {
                    Text("Geschäft neu einreichen")
                    Image(systemName: "arrow.right")
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(brandBrown)
                .cornerRadius(16)
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(brandBrown.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(brandBrown.opacity(0.15), lineWidth: 1)
        )
        .cornerRadius(22)
    }
    
    private var supportInfoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(brandBrown)
                .padding(.top, 2)
            
            Text("Der Status aktualisiert sich automatisch, sobald im Admin-Panel etwas geändert wird. Falls nötig, kannst du zusätzlich manuell neu laden.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.025), radius: 8, x: 0, y: 4)
    }
    
    private var title: String {
        switch state {
        case .noBusiness:
            return "Kein Geschäft gefunden"
        case .pending:
            return "Dein Geschäft wird geprüft"
        case .approved:
            return "Geschäft freigeschaltet"
        case .rejected:
            return "Geschäft abgelehnt"
        case .suspended:
            return "Geschäft gesperrt"
        case .noSubscription:
            return "Abo noch nicht aktiv"
        case .trialExpired:
            return "Testphase abgelaufen"
        }
    }
    
    private var message: String {
        switch state {
        case .noBusiness:
            return "Für diesen Account wurde noch kein Geschäft vollständig registriert."
        case .pending:
            return "Deine Geschäftsdaten wurden eingereicht und werden aktuell von Stamped geprüft. Bis zur Freigabe sind Dashboard, Scanner, Stempelkarten, Angebote und Mitarbeiterverwaltung gesperrt."
        case .approved:
            return "Dein Geschäft wurde freigeschaltet."
        case .rejected:
            let reason = businessStore.profile.verificationMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            return reason.isEmpty ? "Deine Geschäftseinreichung wurde abgelehnt. Du kannst deine Angaben korrigieren und dein Geschäft erneut einreichen." : reason
        case .suspended:
            return "Dein Geschäft wurde vorübergehend gesperrt. Dashboard, Scanner, Stempelkarten, Angebote und Mitarbeiterverwaltung sind gesperrt."
        case .noSubscription:
            return "Dein Geschäft wurde geprüft, aber dein Abo ist noch nicht aktiv. Sobald das Dummy-Abo im Admin-Panel aktiviert wurde, werden die Business-Funktionen freigeschaltet."
        case .trialExpired:
            return "Deine 30-tägige Testphase ist abgelaufen. Wähle Pro oder Premium, damit deine Business-Funktionen wieder freigeschaltet werden können."
        }
    }
    
    private var iconName: String {
        switch state {
        case .noBusiness:
            return "building.2"
        case .pending:
            return "hourglass.badge.shield.half.filled"
        case .approved:
            return "checkmark.seal.fill"
        case .rejected:
            return "xmark.seal.fill"
        case .suspended:
            return "lock.shield.fill"
        case .noSubscription:
            return "creditcard.fill"
        case .trialExpired:
            return "clock.badge.exclamationmark"
        }
    }
    
    private var iconColor: Color {
        switch state {
        case .approved:
            return .green
        case .rejected, .suspended, .trialExpired:
            return .red
        case .pending, .noSubscription:
            return .orange
        case .noBusiness:
            return .gray
        }
    }
    
    private var statusBadgeText: String {
        switch state {
        case .noBusiness:
            return "NICHT VORHANDEN"
        case .pending:
            return "IN PRÜFUNG"
        case .approved:
            return "FREIGESCHALTET"
        case .rejected:
            return "ABGELEHNT"
        case .suspended:
            return "GESPERRT"
        case .noSubscription:
            return "ABO OFFEN"
        case .trialExpired:
            return "ABGELAUFEN"
        }
    }
    
    private func cardHeader(icon: String, title: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .foregroundColor(brandBrown)
            
            Text(title)
                .font(.system(size: 19, weight: .bold))
        }
    }
    
    private func lockedFeatureRow(_ title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.gray)
                .frame(width: 18)
            
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.primary)
            
            Spacer()
        }
        .padding(12)
        .background(Color(.systemGray6).opacity(0.65))
        .cornerRadius(13)
    }
    
    private func safeValue(_ value: String) -> String {
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? "-" : clean
    }
    
    private func reloadBusinessStatus() {
        let cleanBusinessId = authVM.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            reloadMessage = nil
            reloadError = "Keine Business-ID gefunden. Bitte einmal neu einloggen."
            return
        }
        
        isReloading = true
        reloadMessage = nil
        reloadError = nil
        
        businessService.fetchBusiness(businessId: cleanBusinessId) { result in
            DispatchQueue.main.async {
                isReloading = false
                
                switch result {
                case .success(let data):
                    businessStore.applyFirestoreBusinessData(data)
                    reloadMessage = "Status wurde aktualisiert."
                    reloadError = nil
                    
                case .failure(let error):
                    reloadMessage = nil
                    reloadError = error.localizedDescription
                }
            }
        }
    }
    
    private func startResubmission() {
        withAnimation(.spring()) {
            authVM.isBusinessUpgradeFlow = true
            authVM.didRegister = false
            authVM.accountType = .business
            authVM.businessUserRole = .admin
            authVM.isLoggedIn = false
            authVM.isAuthenticated = true
        }
    }
}

struct BusinessStatusInfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(.gray)
            
            Spacer(minLength: 16)
            
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
                .multilineTextAlignment(.trailing)
        }
    }
}

private extension View {
    func businessStatusCardStyle() -> some View {
        self
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .cornerRadius(22)
            .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 6)
    }
}
