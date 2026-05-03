import SwiftUI

struct SubscriptionCancelView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 28) {
            header
            
            VStack(spacing: 16) {
                Text("Möchten Sie Ihr Abo wirklich kündigen?")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                
                Text("Ihr Zugang bleibt bis zum Ende des aktuellen Abrechnungszeitraums bestehen. Danach verlieren Sie den Zugriff auf Premium-Funktionen.")
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.top, 20)
            
            VStack(alignment: .leading, spacing: 20) {
                Text("Was Sie verlieren werden:")
                    .font(.system(size: 19, weight: .bold))
                
                CancelLossRow(icon: "ticket.fill", title: "Digitale Stempelkarten", text: "Ihre Kunden können keine weiteren Stempel mehr sammeln.")
                CancelLossRow(icon: "chart.bar.fill", title: "Erweiterte Analysen", text: "Kein Zugriff mehr auf detaillierte Kundenstatistiken.")
                CancelLossRow(icon: "bell.fill", title: "Kunden-Updates", text: "Automatische Benachrichtigungen werden deaktiviert.")
            }
            .padding(24)
            .background(Color.white)
            .cornerRadius(18)
            .shadow(color: Color.black.opacity(0.06), radius: 14, x: 0, y: 8)
            
            Button(action: {
                dismiss()
            }) {
                HStack {
                    Image(systemName: "heart")
                    Text("Abo behalten")
                }
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .background(brandBrown)
                .cornerRadius(13)
            }
            
            Button(action: {
                businessStore.subscription.isActive = false
                businessStore.subscription.nextBillingDate = "Gekündigt"
                dismiss()
            }) {
                Text("Kündigung bestätigen")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            Text("Haben Sie Fragen? Unser Support-Team ist jederzeit für Sie da.")
                .font(.system(size: 13))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.top, 20)
            
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 18)
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
    }
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Kündigung")
                .font(.system(size: 20, weight: .semibold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
    }
}
