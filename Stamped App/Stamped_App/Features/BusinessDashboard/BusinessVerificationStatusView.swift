import SwiftUI

struct BusinessVerificationStatusView: View {
    let businessName: String
    let verificationStatus: String
    let isSubscriptionActive: Bool
    let selectedPlan: String
    let onRefresh: () -> Void
    let onRegisterAgain: () -> Void
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var cleanStatus: String {
        verificationStatus.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
    
    private var title: String {
        switch cleanStatus {
        case "approved":
            return isSubscriptionActive ? "Geschäft freigeschaltet" : "Freigabe abgeschlossen"
        case "rejected":
            return "Geschäft abgelehnt"
        case "suspended":
            return "Geschäft gesperrt"
        default:
            return "Geschäft wird geprüft"
        }
    }
    
    private var subtitle: String {
        switch cleanStatus {
        case "approved":
            if isSubscriptionActive {
                return "Dein Geschäft wurde von Stamped freigeschaltet. Du kannst jetzt Stempelkarten, Angebote, Mitarbeiter und Scanner nutzen."
            } else {
                return "Dein Geschäft wurde geprüft. Das Dummy-Abo ist aber noch nicht aktiviert. Sobald es aktiviert wurde, werden deine Business-Funktionen freigeschaltet."
            }
        case "rejected":
            return "Deine Geschäftsdaten wurden abgelehnt. Bitte prüfe deine Angaben und registriere dein Geschäft erneut."
        case "suspended":
            return "Dein Geschäft wurde gesperrt. Du hast aktuell keinen Zugriff auf die Business-Funktionen."
        default:
            return "Deine Geschäftsdaten wurden erfolgreich eingereicht. Stamped prüft deine Angaben. Bis zur Freigabe kannst du noch keine Business-Funktionen nutzen."
        }
    }
    
    private var icon: String {
        switch cleanStatus {
        case "approved":
            return isSubscriptionActive ? "checkmark.seal.fill" : "hourglass.badge.shield.half.filled"
        case "rejected":
            return "xmark.seal.fill"
        case "suspended":
            return "lock.shield.fill"
        default:
            return "hourglass.badge.shield.half.filled"
        }
    }
    
    private var iconColor: Color {
        switch cleanStatus {
        case "approved":
            return isSubscriptionActive ? .green : .orange
        case "rejected":
            return .red
        case "suspended":
            return .gray
        default:
            return .orange
        }
    }
    
    private var statusText: String {
        switch cleanStatus {
        case "approved":
            return isSubscriptionActive ? "FREIGESCHALTET" : "ABO WARTET"
        case "rejected":
            return "ABGELEHNT"
        case "suspended":
            return "GESPERRT"
        default:
            return "IN PRÜFUNG"
        }
    }
    
    private var shouldShowRegisterAgain: Bool {
        cleanStatus == "rejected"
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 26) {
                headerCard
                
                statusCard
                
                infoCard
                
                actionButtons
                
                Spacer(minLength: 90)
            }
            .padding(.horizontal, 22)
            .padding(.top, 22)
            .padding(.bottom, 40)
        }
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private var headerCard: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.13))
                    .frame(width: 96, height: 96)
                
                Image(systemName: icon)
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundColor(iconColor)
            }
            
            VStack(spacing: 7) {
                Text(title)
                    .font(.system(size: 29, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                
                Text(businessName.isEmpty ? "Dein Geschäft" : businessName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(brandBrown)
                    .multilineTextAlignment(.center)
                
                Text(subtitle)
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
        .shadow(color: Color.black.opacity(0.04), radius: 14, x: 0, y: 8)
    }
    
    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Status")
                    .font(.system(size: 21, weight: .bold))
                
                Spacer()
                
                Text(statusText)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(iconColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(iconColor.opacity(0.12))
                    .cornerRadius(12)
            }
            
            Divider()
            
            statusRow(label: "Prüfung", value: statusText)
            statusRow(label: "Plan", value: selectedPlan.isEmpty ? "Nicht angegeben" : selectedPlan)
            statusRow(label: "Dummy-Abo", value: isSubscriptionActive ? "Aktiv" : "Nicht aktiv")
            statusRow(label: "Business-Funktionen", value: canUseBusiness ? "Freigeschaltet" : "Gesperrt")
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 7)
    }
    
    private var infoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(brandBrown)
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 5) {
                Text("Warum sehe ich noch kein Dashboard?")
                    .font(.system(size: 15, weight: .bold))
                
                Text("Das Dashboard wird erst angezeigt, wenn dein Geschäft im Admin-System freigegeben wurde und das Dummy-Abo aktiv ist. Dadurch kann niemand die Business-Funktionen überspringen.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            
            Spacer()
        }
        .padding(16)
        .background(brandBrown.opacity(0.08))
        .cornerRadius(18)
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button(action: onRefresh) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.clockwise")
                    Text("Status aktualisieren")
                }
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(brandBrown)
                .cornerRadius(18)
            }
            .buttonStyle(.plain)
            
            if shouldShowRegisterAgain {
                Button(action: onRegisterAgain) {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.uturn.forward")
                        Text("Geschäft erneut registrieren")
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(brandBrown)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(brandBrown.opacity(0.18), lineWidth: 1)
                    )
                    .cornerRadius(18)
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private var canUseBusiness: Bool {
        cleanStatus == "approved" && isSubscriptionActive
    }
    
    private func statusRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14))
                .foregroundColor(.gray)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
                .multilineTextAlignment(.trailing)
        }
    }
}
