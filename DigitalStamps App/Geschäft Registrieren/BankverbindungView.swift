import SwiftUI

struct BankverbindungView: View {
    @Environment(\.dismiss) var dismiss
    
    // --- ViewModel wieder aktiviert ---
    @EnvironmentObject var regVM: BusinessRegistrationViewModel
    
    // State für die Navigation
    
    
    // Callback für den Erfolg
    var onSuccess: () -> Void = {}
    
    // Design-Konstanten
    let brandBrown = Color(red: 139/255, green: 90/255, blue: 51/255)
    let backgroundBeige = Color(red: 252/255, green: 251/255, blue: 249/255)
    
    // Hilfsvariable für die Validierung
    var isFormValid: Bool {
        // Einfache Prüfung: Name nicht leer und IBAN (mind. 15 Zeichen für DE)
        !regVM.accountHolder.isEmpty && regVM.iban.count >= 15
    }
    
    var body: some View {
        ZStack {
            backgroundBeige.ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 0) {
                
                // --- Header Titel ---
                Text("Geschäft registrieren")
                    .font(.system(size: 16, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)

                // --- Navigation & Progress ---
                Group {
                    HStack {
                        Button(action: { dismiss() }) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                        }
                        Spacer()
                        Text("Schritt 04 von 05")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                    }
                    .padding(.top, 10)
                    
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(0.1))
                                .frame(height: 6)
                            Capsule()
                                .fill(brandBrown)
                                .frame(width: geo.size.width * 0.8, height: 6)
                        }
                    }
                    .frame(height: 6)
                    .padding(.top, 15)
                }
                .padding(.horizontal, 20)
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Bankverbindung")
                            .font(.system(size: 32, weight: .bold))
                        
                        Text("Hinterlegen Sie Ihr Geschäftskonto für die monatliche Abrechnung.")
                            .font(.system(size: 15))
                            .foregroundColor(.gray)
                            .lineSpacing(2)
                        
                        // --- Formular-Karte ---
                        VStack(alignment: .leading, spacing: 20) {
                            
                            // Kontoinhaber
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Kontoinhaber")
                                    .font(.system(size: 13, weight: .semibold))
                                
                                TextField("Name des Unternehmens oder Inhabers", text: $regVM.accountHolder)
                                    .bankFieldStyle()
                            }
                            
                            // IBAN
                            VStack(alignment: .leading, spacing: 8) {
                                Text("IBAN")
                                    .font(.system(size: 13, weight: .semibold))
                                
                                TextField("DE00 0000 0000 0000 0000 00", text: $regVM.iban)
                                    .bankFieldStyle()
                                    .keyboardType(.asciiCapable)
                                    .onChange(of: regVM.iban) { oldValue, newValue in
                                        let filtered = newValue.uppercased().replacingOccurrences(of: " ", with: "")
                                        if !filtered.hasPrefix("DE") {
                                            regVM.iban = "DE" + filtered.filter { $0.isNumber }
                                        } else {
                                            regVM.iban = filtered
                                        }
                                    }
                            }
                            
                            // BIC
                            VStack(alignment: .leading, spacing: 8) {
                                Text("BIC")
                                    .font(.system(size: 13, weight: .semibold))
                                
                                TextField("ABCDEF1XXX", text: $regVM.bic)
                                    .bankFieldStyle()
                                    .onChange(of: regVM.bic) { oldValue, newValue in
                                        regVM.bic = newValue.uppercased()
                                    }
                            }
                            
                            // Sicherheits-Hinweis
                            HStack(spacing: 15) {
                                ZStack {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "lock.fill")
                                        .foregroundColor(brandBrown)
                                        .font(.system(size: 14))
                                }
                                
                                Text("Ihre Daten werden sicher verschlüsselt übertragen und niemals unbefugt an Dritte weitergegeben.")
                                    .font(.system(size: 12))
                                    .foregroundColor(.gray.opacity(0.8))
                                    .lineSpacing(2)
                            }
                            .padding(15)
                            .background(Color(red: 249/255, green: 246/255, blue: 244/255))
                            .cornerRadius(12)
                            
                            // Weiter Button
                            Button(action: {
                                navigateToStep5 = true
                            }) {
                                HStack {
                                    Text("Weiter")
                                        .font(.system(size: 18, weight: .semibold))
                                    Image(systemName: "arrow.right")
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(isFormValid ? brandBrown : Color.gray.opacity(0.5))
                                .cornerRadius(12)
                            }
                            .disabled(!isFormValid)
                            .padding(.top, 10)
                        }
                        .padding(20)
                        .background(Color.white)
                        .cornerRadius(20)
                        .shadow(color: Color.black.opacity(0.03), radius: 15, x: 0, y: 10)
                        .padding(.top, 25)
                        
                        // Security Badges
                        HStack(spacing: 30) {
                            BadgeView(text: "SSL SECURE")
                            BadgeView(text: "DSGVO KONFORM")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 20)
                        .padding(.bottom, 30)
                    }
                    .padding(.top, 35)
                    .padding(.horizontal, 20)
                }
            }
        }
        .navigationBarHidden(true)
        
        
    }
}

// MARK: - Hilfsvariablen & Unteransichten

struct BadgeView: View {
    let text: String
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.shield.fill")
            Text(text)
        }
        .font(.system(size: 10, weight: .bold))
        .foregroundColor(.gray.opacity(0.6))
    }
}

private extension View {
    func bankFieldStyle() -> some View {
        self
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
            )
    }
}

#Preview {
    NavigationStack {
        BankverbindungView()
            .environmentObject(BusinessRegistrationViewModel())
    }
}
