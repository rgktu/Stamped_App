import SwiftUI

struct BusinessOnboardingView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    
    @State private var currentStep = 1
    @State private var showInfoSheet = false
    
    @State private var navigationDirection: StepNavigationDirection = .forward
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    @State private var businessName = ""
    @State private var category = ""
    @State private var address = ""
    @State private var legalForm = ""
    @State private var vatId = ""
    @State private var taxNumber = ""
    @State private var accountHolder = ""
    @State private var iban = ""
    @State private var bic = ""
    @State private var selectedFileName: String? = nil
    
    private enum StepNavigationDirection {
        case forward
        case backward
    }
    
    private var stepBinding: Binding<Int> {
        Binding(
            get: {
                currentStep
            },
            set: { newStep in
                changeStep(to: newStep)
            }
        )
    }
    
    private var stepTransition: AnyTransition {
        switch navigationDirection {
        case .forward:
            return .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            )
            
        case .backward:
            return .asymmetric(
                insertion: .move(edge: .leading).combined(with: .opacity),
                removal: .move(edge: .trailing).combined(with: .opacity)
            )
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ZStack {
                content
                    .id(currentStep)
                    .transition(stepTransition)
            }
            
            if currentStep == 1 {
                planFooter
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showInfoSheet) {
            TrialInfoView()
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: handleBack) {
                Image(systemName: "arrow.left")
                    .font(.title2)
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            if currentStep > 1 {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Geschäft registrieren")
                        .font(.caption2)
                        .foregroundColor(.gray)
                    
                    Text("Schritt \(String(format: "%02d", currentStep)) von 06")
                        .font(.caption.bold())
                }
            }
        }
        .padding(.horizontal, 25)
        .padding(.top, 20)
        .padding(.bottom, currentStep == 1 ? 0 : 8)
    }
    
    // MARK: - Content
    
    @ViewBuilder
    private var content: some View {
        if currentStep == 1 {
            SubscriptionSelectionView(
                selectedPlan: $authVM.selectedPlan,
                showDetails: $showInfoSheet
            )
        } else if currentStep == 2 {
            BusinessDetailsView(
                currentStep: stepBinding,
                businessName: $businessName,
                category: $category,
                address: $address
            )
        } else if currentStep == 3 {
            LegalInformationView(
                currentStep: stepBinding,
                legalForm: $legalForm,
                vatId: $vatId,
                taxNumber: $taxNumber
            )
        } else if currentStep == 4 {
            DocumentUploadView(
                currentStep: stepBinding,
                selectedFileName: $selectedFileName
            )
        } else if currentStep == 5 {
            BankDetailsView(
                currentStep: stepBinding,
                accountHolder: $accountHolder,
                iban: $iban,
                bic: $bic
            )
        } else if currentStep == 6 {
            SummaryView(
                currentStep: stepBinding,
                businessName: businessName,
                category: category,
                address: address,
                legalForm: legalForm,
                vatId: vatId,
                taxNumber: taxNumber,
                accountHolder: accountHolder,
                iban: iban,
                bic: bic,
                selectedPlan: authVM.selectedPlan
            )
            .environmentObject(authVM)
            .environmentObject(businessStore)
        }
    }
    
    // MARK: - Footer
    
    private var planFooter: some View {
        VStack(spacing: 15) {
            HStack(spacing: 5) {
                Image(systemName: "checkmark.shield.fill")
                Text("Jederzeit kündbar • Sicher & verschlüsselt")
            }
            .font(.caption)
            .foregroundColor(.gray)
            
            Button(action: {
                changeStep(to: 2)
            }) {
                HStack {
                    Text("Plan wählen & weiter")
                        .fontWeight(.bold)
                    
                    Image(systemName: "arrow.right")
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(brandBrown)
                .cornerRadius(12)
            }
        }
        .padding(25)
        .background(Color(.systemBackground))
    }
    
    // MARK: - Logic
    
    private func changeStep(to newStep: Int) {
        let clampedStep = min(max(newStep, 1), 6)
        
        guard clampedStep != currentStep else {
            return
        }
        
        navigationDirection = clampedStep > currentStep ? .forward : .backward
        
        withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
            currentStep = clampedStep
        }
    }
    
    private func handleBack() {
        if currentStep > 1 {
            changeStep(to: currentStep - 1)
        } else {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                if authVM.isBusinessUpgradeFlow {
                    authVM.cancelBusinessUpgradeFlow()
                } else {
                    authVM.accountType = .undecided
                    authVM.didRegister = true
                    authVM.isLoggedIn = false
                }
            }
        }
    }
}

// MARK: - Trial Info View

struct TrialInfoView: View {
    @Environment(\.dismiss) private var dismiss
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.gray.opacity(0.3))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .center, spacing: 30) {
                    VStack(spacing: 15) {
                        Image(systemName: "clock.badge.checkmark.fill")
                            .font(.system(size: 50))
                            .foregroundColor(brandBrown)
                        
                        Text("Deine Testphase")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                        
                        Text("Regelungen zur Nutzung nach Ablauf")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 10)
                    
                    VStack(spacing: 20) {
                        InfoRow(
                            icon: "hourglass.start",
                            title: "5 Tage volle Power",
                            text: "Nutze alle Funktionen der App ohne Einschränkungen, um uns kennenzulernen."
                        )
                        
                        InfoRow(
                            icon: "lock.fill",
                            title: "Deaktivierung",
                            text: "Nach 5 Tagen werden die Funktionen pausiert. Deine Daten bleiben vorerst sicher."
                        )
                        
                        InfoRow(
                            icon: "calendar.badge.clock",
                            title: "7 Tage Entscheidungszeit",
                            text: "Du hast eine Woche Zeit, ein Abo zu wählen. Danach werden ungenutzte Accounts gelöscht."
                        )
                        
                        InfoRow(
                            icon: "infinity",
                            title: "Nahtloser Übergang",
                            text: "Wähle innerhalb der Frist ein Abo und arbeite direkt ohne Datenverlust weiter."
                        )
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 40)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }
}

struct InfoRow: View {
    let icon: String
    let title: String
    let text: String
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            ZStack {
                Circle()
                    .fill(brandBrown.opacity(0.1))
                    .frame(width: 44, height: 44)
                
                Image(systemName: icon)
                    .foregroundColor(brandBrown)
                    .font(.system(size: 18, weight: .semibold))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                
                Text(text)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.03), radius: 5, x: 0, y: 2)
    }
}
