import SwiftUI

struct PaymentMethodEditView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var accountHolder = ""
    @State private var iban = ""
    @State private var bic = ""
    @State private var showSavedAlert = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var canSave: Bool {
        !accountHolder.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        iban.replacingOccurrences(of: " ", with: "").count >= 12
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Zahlungsmethode")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                        
                        Text("Diese Daten werden für die monatliche Abrechnung deines Abos verwendet.")
                            .font(.system(size: 15))
                            .foregroundColor(.gray)
                            .lineSpacing(3)
                    }
                    
                    inputCard
                    
                    infoBox
                    
                    Button(action: savePaymentMethod) {
                        Text("Zahlungsmethode speichern")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                            .background(canSave ? brandBrown : Color.gray.opacity(0.35))
                            .cornerRadius(14)
                    }
                    .disabled(!canSave)
                    
                    if !businessStore.subscription.paymentLastDigits.isEmpty {
                        Button(role: .destructive, action: removePaymentMethod) {
                            Text("Zahlungsmethode entfernen")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                    }
                    
                    Spacer(minLength: 40)
                }
                .padding(24)
            }
            .background(Color(.systemGray6).opacity(0.55))
            .navigationTitle("Verwalten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") {
                        dismiss()
                    }
                    .foregroundColor(brandBrown)
                }
            }
            .onAppear {
                accountHolder = businessStore.profile.accountHolder
                iban = formattedIban(businessStore.profile.iban)
                bic = businessStore.profile.bic
            }
            .alert("Gespeichert", isPresented: $showSavedAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Deine Zahlungsmethode wurde aktualisiert.")
            }
        }
    }
    
    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 22) {
            inputField(
                title: "KONTOINHABER",
                placeholder: "Max Mustermann",
                text: $accountHolder
            )
            
            inputField(
                title: "IBAN",
                placeholder: "DE00 0000 0000 0000 0000 00",
                text: $iban,
                keyboard: .asciiCapable
            )
            
            inputField(
                title: "BIC",
                placeholder: "BANKDEFFXXX",
                text: $bic,
                keyboard: .asciiCapable
            )
        }
        .padding(22)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private func inputField(
        title: String,
        placeholder: String,
        text: Binding<String>,
        keyboard: UIKeyboardType = .default
    ) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .tracking(1.3)
                .foregroundColor(.gray)
            
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.system(size: 16))
                .padding(.vertical, 10)
            
            Divider()
        }
    }
    
    private var infoBox: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lock.shield")
                .foregroundColor(brandBrown)
            
            Text("Aktuell werden die Zahlungsdaten lokal gespeichert. Später kann diese Stelle direkt mit Stripe, RevenueCat oder deiner Datenbank verbunden werden.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(3)
        }
        .padding(15)
        .background(brandBrown.opacity(0.08))
        .cornerRadius(14)
    }
    
    private func savePaymentMethod() {
        businessStore.updatePaymentMethod(
            accountHolder: accountHolder,
            iban: iban,
            bic: bic
        )
        
        showSavedAlert = true
    }
    
    private func removePaymentMethod() {
        businessStore.updatePaymentMethod(
            accountHolder: "",
            iban: "",
            bic: ""
        )
        
        dismiss()
    }
    
    private func formattedIban(_ value: String) -> String {
        let clean = value.replacingOccurrences(of: " ", with: "").uppercased()
        return stride(from: 0, to: clean.count, by: 4).map { index in
            let start = clean.index(clean.startIndex, offsetBy: index)
            let end = clean.index(start, offsetBy: min(4, clean.distance(from: start, to: clean.endIndex)), limitedBy: clean.endIndex) ?? clean.endIndex
            return String(clean[start..<end])
        }.joined(separator: " ")
    }
}
