import SwiftUI

struct SubscriptionManagementView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var showPaymentSheet = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                header
                
                currentPlanCard
                
                paymentMethodCard
                
                Spacer(minLength: 140)
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 40)
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showPaymentSheet) {
            PaymentMethodEditView()
                .environmentObject(businessStore)
        }
        .onAppear {
            businessStore.refreshNextBillingDateIfNeeded()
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
            
            Text("Abo verwalten")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
    }
    
    private var currentPlanCard: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("AKTUELLER PLAN")
                        .font(.system(size: 12, weight: .bold))
                        .tracking(1.4)
                        .foregroundColor(.gray)
                    
                    Text(planTitle)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(planPrice)
                            .font(.system(size: 28, weight: .bold))
                        
                        Text("/ Monat")
                            .font(.system(size: 13))
                            .foregroundColor(.gray)
                    }
                }
                
                Spacer()
                
                Text("AKTIV")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(brandBrown)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(brandBrown.opacity(0.10))
                    .cornerRadius(18)
            }
            
            Divider()
            
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(brandBrown)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(nextBillingTitle)
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                    
                    Text(businessStore.subscription.nextBillingDate)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                }
            }
            
            VStack(alignment: .leading, spacing: 13) {
                Text("INKLUSIVE LEISTUNGEN")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(1.4)
                    .foregroundColor(.gray)
                
                ForEach(planFeatures, id: \.self) { feature in
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle")
                            .foregroundColor(brandBrown)
                        
                        Text(feature)
                            .font(.system(size: 15))
                    }
                }
            }
            
            NavigationLink(destination: PlanChangeView().environmentObject(businessStore)) {
                Text("Plan ändern")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(brandBrown)
                    .cornerRadius(14)
            }
        }
        .padding(22)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 8)
    }
    
    private var paymentMethodCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("ZAHLUNGSMETHODE")
                .font(.system(size: 13, weight: .bold))
                .tracking(1.4)
                .foregroundColor(.gray)
            
            Button(action: {
                showPaymentSheet = true
            }) {
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(.systemGray6))
                        .frame(width: 48, height: 48)
                        .overlay(
                            Image(systemName: paymentIcon)
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(brandBrown)
                        )
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(paymentTitle)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        Text(paymentSubtitle)
                            .font(.system(size: 13))
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                    
                    Text("Verwalten")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(brandBrown)
                }
                .padding(16)
                .background(Color.white)
                .cornerRadius(18)
                .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)
        }
    }
    
    private var planTitle: String {
        businessStore.subscription.planName
    }
    
    private var planPrice: String {
        switch businessStore.currentSubscriptionPlan {
        case .trial:
            return "0 €"
        case .pro:
            return "19 €"
        case .premium:
            return "34 €"
        }
    }
    
    private var nextBillingTitle: String {
        businessStore.currentSubscriptionPlan == .trial ? "Testphase endet am" : "Nächste Abrechnung am"
    }
    
    private var planFeatures: [String] {
        switch businessStore.currentSubscriptionPlan {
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
    
    private var paymentIcon: String {
        businessStore.subscription.paymentLastDigits.isEmpty ? "creditcard" : "building.columns"
    }
    
    private var paymentTitle: String {
        if businessStore.subscription.paymentLastDigits.isEmpty {
            return "Keine Zahlungsmethode"
        } else {
            return "\(businessStore.subscription.paymentMethodName) •••• \(businessStore.subscription.paymentLastDigits)"
        }
    }
    
    private var paymentSubtitle: String {
        if businessStore.profile.accountHolder.isEmpty {
            return "Noch keine Zahlungsdaten hinterlegt"
        } else {
            return businessStore.profile.accountHolder
        }
    }
}
