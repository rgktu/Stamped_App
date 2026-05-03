import SwiftUI

struct BankDetailsView: View {
    @Binding var currentStep: Int
    @Binding var accountHolder: String
    @Binding var iban: String
    @Binding var bic: String
    
    let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 25) {
            ProgressView(value: 0.95)
                .accentColor(brandBrown)
                .scaleEffect(x: 1, y: 2, anchor: .center)
                .padding(.top, 10)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Bankverbindung")
                    .font(.system(size: 32, weight: .bold))
                
                Text("Hinterlegen Sie Ihr Geschäftskonto für die monatliche Abrechnung.")
                    .foregroundColor(.gray)
                    .font(.body)
            }
            
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Kontoinhaber").font(.caption.bold())
                    TextField("Name des Unternehmens oder Inhabers", text: $accountHolder)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("IBAN").font(.caption.bold())
                    TextField("DE00 0000 0000 0000 0000 00", text: $iban)
                        .autocapitalization(.allCharacters)
                        .keyboardType(.asciiCapable)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("BIC").font(.caption.bold())
                    TextField("ABCDEF1XXX", text: $bic)
                        .autocapitalization(.allCharacters)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2)))
                }
                
                HStack(spacing: 15) {
                    ZStack {
                        Circle()
                            .fill(Color.gray.opacity(0.1))
                            .frame(width: 40, height: 40)
                        Image(systemName: "lock.fill")
                            .foregroundColor(.gray)
                            .font(.system(size: 14))
                    }
                    
                    Text("Ihre Daten werden sicher verschlüsselt übertragen und niemals unbefugt an Dritte weitergegeben.")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .lineSpacing(4)
                }
                .padding()
                .background(Color.gray.opacity(0.05))
                .cornerRadius(16)
            }
            .padding()
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.05), radius: 10)
            
            Spacer()
            
            Button(action: {
                withAnimation { currentStep = 6 }
            }) {
                HStack {
                    Text("Weiter")
                    Image(systemName: "arrow.right")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(isFormValid ? brandBrown : Color.gray.opacity(0.5))
                .cornerRadius(40)
            }
            .disabled(!isFormValid)
        }
        .padding(.horizontal, 25)
    }
    
    private var isFormValid: Bool {
        !accountHolder.isEmpty && !iban.isEmpty && iban.count >= 15
    }
}
