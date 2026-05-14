import SwiftUI

struct SubscriptionSelectionView: View {
    @Binding var selectedPlan: SubscriptionPlan
    @Binding var showDetails: Bool
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 5) {
                Text("Wählen Sie Ihr Abo")
                    .font(.system(size: 28, weight: .bold))
                
                Text("Finden Sie das passende Paket für Ihr Unternehmen.")
                    .foregroundColor(.gray)
                    .font(.subheadline)
                    .padding(.bottom, 20)
                
                VStack(spacing: 16) {
                    PlanCard(
                        plan: .trial,
                        price: "0€",
                        features: [
                            "30 Tage kostenlos testen",
                            "1 Stempelkarte erstellen",
                            "QR-Scanner testen",
                            "Geschäft bleibt bis Verifizierung offline",
                            "E-Mail Support"
                        ],
                        isSelected: selectedPlan == .trial,
                        showDetails: $showDetails
                    )
                    .onTapGesture {
                        selectedPlan = .trial
                    }
                    
                    PlanCard(
                        plan: .pro,
                        price: "19€",
                        features: [
                            "1 aktive Stempelkarte",
                            "Angebote erstellen",
                            "Geschäftsprofil veröffentlichen",
                            "Bis zu 3 Mitarbeiterzugänge",
                            "E-Mail Support"
                        ],
                        isSelected: selectedPlan == .pro,
                        isRecommended: true,
                        showDetails: $showDetails
                    )
                    .onTapGesture {
                        selectedPlan = .pro
                    }
                    
                    PlanCard(
                        plan: .premium,
                        price: "34€",
                        features: [
                            "1 aktive Stempelkarte",
                            "Unbegrenzte Angebote",
                            "Bis zu 5 Mitarbeiterzugänge",
                            "Premium-Support"
                        ],
                        isSelected: selectedPlan == .premium,
                        showDetails: $showDetails
                    )
                    .onTapGesture {
                        selectedPlan = .premium
                    }
                }
            }
            .padding(.horizontal, 25)
        }
    }
}

// MARK: - Einzelne Abo-Karte

struct PlanCard: View {
    let plan: SubscriptionPlan
    let price: String
    let features: [String]
    let isSelected: Bool
    var isRecommended: Bool = false
    @Binding var showDetails: Bool
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text(plan.rawValue)
                        .font(.headline)
                    
                    HStack(alignment: .bottom, spacing: 2) {
                        Text(price)
                            .font(.system(size: 30, weight: .bold))
                        
                        Text("/Monat")
                            .font(.caption)
                            .foregroundColor(.gray)
                            .padding(.bottom, 5)
                    }
                }
                
                Spacer()
                
                if isRecommended {
                    Text("☆ EMPFOHLEN")
                        .font(.system(size: 10, weight: .bold))
                        .padding(5)
                        .background(brandBrown)
                        .foregroundColor(.white)
                        .cornerRadius(5)
                }
            }
            
            ForEach(features, id: \.self) { feature in
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle")
                        .foregroundColor(brandBrown)
                    
                    Text(feature)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                }
            }
            
            if plan == .trial {
                Button(action: {
                    showDetails = true
                }) {
                    Text("mehr erfahren")
                        .font(.caption)
                        .foregroundColor(brandBrown)
                        .padding(.vertical, 5)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(15)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(
                    isSelected ? brandBrown : Color.gray.opacity(0.2),
                    lineWidth: isSelected ? 2 : 1
                )
        )
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
}
