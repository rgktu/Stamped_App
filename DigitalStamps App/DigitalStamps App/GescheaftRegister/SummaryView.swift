import SwiftUI

struct SummaryView: View {
    @Binding var currentStep: Int
    
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    
    @State private var showFinalAlert = false
    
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
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var canSubmit: Bool {
        !businessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !legalForm.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            
            ProgressView(value: 1.0)
                .accentColor(brandBrown)
                .scaleEffect(x: 1, y: 2, anchor: .center)
            
            Text("Daten prüfen")
                .font(.system(size: 32, weight: .bold))
            
            Text("Bitte kontrollieren Sie Ihre Angaben ein letztes Mal, bevor Sie die Registrierung abschließen.")
                .font(.subheadline)
                .foregroundColor(.gray)
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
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
                                
                                Text("Ausgewählter Plan")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            
                            Spacer()
                            
                            Text("Inklusive")
                                .bold()
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.gray.opacity(0.1))
                        )
                    }
                }
                .padding(.bottom, 20)
            }
            
            VStack(spacing: 15) {
                Text("Durch Klicken auf \"Kostenpflichtig registrieren\" akzeptieren Sie unsere AGB und Datenschutzbestimmungen.")
                    .font(.system(size: 10))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                
                Button(action: {
                    showFinalAlert = true
                }) {
                    HStack {
                        Text("Kostenpflichtig registrieren")
                        Image(systemName: "chevron.right")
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
            }
        }
        .padding(.horizontal, 25)
        .alert(isPresented: $showFinalAlert) {
            Alert(
                title: Text("Registrierung abgeschickt"),
                message: Text("Vielen Dank! Deine Geschäftsdaten wurden gespeichert. Du kannst dein Geschäft jetzt im Profil und auf der Home-Seite sehen."),
                dismissButton: .default(Text("Verstanden"), action: finishBusinessOnboarding)
            )
        }
    }
    
    private func finishBusinessOnboarding() {
        withAnimation(.spring()) {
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
            
            authVM.isBusinessUpgradeFlow = false
            authVM.didRegister = false
            authVM.accountType = .business
            authVM.businessUserRole = .admin
            authVM.isAuthenticated = true
            authVM.isLoggedIn = true
            
            selectedMainTab = 3
            isLoggedIn = true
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
        }
    }
}
