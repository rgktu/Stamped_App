import SwiftUI

struct PlanChangeView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedPlan: SubscriptionPlan = .trial
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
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
                    Text("Plan übernehmen")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(brandBrown)
                        .cornerRadius(14)
                        .padding(.horizontal, 22)
                        .padding(.top, 12)
                }
                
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
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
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
        withAnimation(.spring()) {
            businessStore.updateSubscriptionPlan(selectedPlan)
        }
        
        dismiss()
    }
}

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
                    .stroke(isSelected ? brandBrown : Color.gray.opacity(0.15), lineWidth: isSelected ? 2 : 1)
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
                "Basis-Funktionen",
                "1 Benutzer",
                "E-Mail Support"
            ]
        case .pro:
            return [
                "Digitale Stempelkarten",
                "Kundenverwaltung",
                "Mitarbeiter-Verwaltung",
                "Team-Verwaltung"
            ]
        case .premium:
            return [
                "Alles aus Pro",
                "Erweiterte Analysen",
                "Premium-Support",
                "Mehrere Standorte"
            ]
        }
    }
}
