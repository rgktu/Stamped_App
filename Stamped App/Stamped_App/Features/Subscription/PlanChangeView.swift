import SwiftUI

struct PlanChangeView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedPlan: SubscriptionPlan = .trial
    @State private var isSaving = false
    @State private var errorMessage: String? = nil
    
    private let businessService = BusinessService()
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if let errorMessage {
                        errorBox(errorMessage)
                    }
                    
                    PlanOptionCard(
                        plan: .trial,
                        selectedPlan: $selectedPlan
                    )
                    
                    PlanOptionCard(
                        plan: .pro,
                        selectedPlan: $selectedPlan
                    )
                    
                    PlanOptionCard(
                        plan: .premium,
                        selectedPlan: $selectedPlan
                    )
                    
                    Spacer(minLength: 180)
                }
                .padding(.horizontal, 22)
                .padding(.top, 18)
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                Button(action: savePlan) {
                    HStack(spacing: 10) {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.85)
                            
                            Text("Wird gespeichert...")
                        } else {
                            Text("Plan übernehmen")
                        }
                    }
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(isSaving ? Color.gray.opacity(0.45) : brandBrown)
                    .cornerRadius(14)
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                }
                .disabled(isSaving)
                
                Color.clear.frame(height: 95)
            }
            .background(.ultraThinMaterial)
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            selectedPlan = businessStore.currentSubscriptionPlan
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
            .disabled(isSaving)
            
            Spacer()
            
            Text("Plan ändern")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .padding(.bottom, 14)
    }
    
    private func savePlan() {
        guard !isSaving else { return }
        
        let oldPlan = businessStore.currentSubscriptionPlan
        
        isSaving = true
        errorMessage = nil
        
        businessStore.updateSubscriptionPlan(selectedPlan)
        
        businessService.updateSubscriptionPlan(
            businessId: authVM.businessId,
            selectedPlan: selectedPlan
        ) { result in
            DispatchQueue.main.async {
                isSaving = false
                
                switch result {
                case .success:
                    dismiss()
                    
                case .failure(let error):
                    businessStore.updateSubscriptionPlan(oldPlan)
                    errorMessage = error.localizedDescription
                }
            }
        }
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
}

// MARK: - Plan Option Card

struct PlanOptionCard: View {
    let plan: SubscriptionPlan
    @Binding var selectedPlan: SubscriptionPlan
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var isSelected: Bool {
        selectedPlan == plan
    }
    
    var body: some View {
        Button(action: {
            selectedPlan = plan
        }) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(title)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.primary)
                        
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(price)
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(.primary)
                            
                            Text("/ Monat")
                                .font(.system(size: 13))
                                .foregroundColor(.gray)
                        }
                    }
                    
                    Spacer()
                    
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(isSelected ? brandBrown : .gray.opacity(0.35))
                }
                
                VStack(alignment: .leading, spacing: 11) {
                    ForEach(features, id: \.self) { feature in
                        HStack(spacing: 9) {
                            Image(systemName: "checkmark.circle")
                                .font(.system(size: 15))
                                .foregroundColor(brandBrown)
                            
                            Text(feature)
                                .font(.system(size: 15))
                                .foregroundColor(.primary)
                        }
                    }
                }
            }
            .padding(20)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        isSelected ? brandBrown : Color.gray.opacity(0.15),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }
    
    private var title: String {
        plan.rawValue
    }
    
    private var price: String {
        switch plan {
        case .trial:
            return "0 €"
        case .pro:
            return "19 €"
        case .premium:
            return "34 €"
        }
    }
    
    private var features: [String] {
        switch plan {
        case .trial:
            return [
                "30 Tage kostenlos testen",
                "1 Stempelkarte erstellen",
                "QR-Scanner testen",
                "Geschäft bleibt bis Verifizierung offline",
                "E-Mail Support"
            ]
            
        case .pro:
            return [
                "1 aktive Stempelkarte",
                "Angebote erstellen",
                "Geschäftsprofil veröffentlichen",
                "Bis zu 3 Mitarbeiterzugänge",
                "E-Mail Support"
            ]
            
        case .premium:
            return [
                "1 aktive Stempelkarte",
                "Unbegrenzte Angebote",
                "Bis zu 5 Mitarbeiterzugänge",
                "Premium-Support"
            ]
        }
    }
}
