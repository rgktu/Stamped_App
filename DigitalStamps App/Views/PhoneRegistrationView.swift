import SwiftUI

struct PhoneRegistrationView: View {
    @StateObject var vm = AuthViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var showVerify = false
    
    var body: some View {
        ZStack {
            RotatingBackgroundView().ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                // Back Button
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .padding(12).background(Color.white).clipShape(Circle())
                }
                
                VStack(alignment: .leading, spacing: 15) {
                    Text("Telefon-Registrierung")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    
                    Text("Wir senden dir einen Bestätigungscode an deine Nummer.")
                        .font(.system(size: 16))
                        .foregroundColor(.gray)
                }
                
                // Eingabefeld für Telefonnummer
                VStack(alignment: .leading, spacing: 8) {
                    Text("TELEFONNUMMER")
                        .font(.system(size: 13, weight: .bold))
                    
                    HStack {
                        Text("+49") // Ländervorwahl fest oder als Auswahl
                            .fontWeight(.bold)
                            .padding(.leading)
                        
                        TextField("151 12345678", text: $vm.phoneNumber)
                            .keyboardType(.phonePad) // Zeigt nur Nummern-Tastatur
                            .padding()
                    }
                    .frame(height: 55)
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.brandBorder, lineWidth: 1))
                }
                
                BrandButton(title: "Code anfordern", icon: "message.fill") {
                    // Logik zum SMS senden
                    showVerify = true
                }
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showVerify) {
            PhoneVerificationView() // Weiter zum nächsten Screen
        }
    }
}
