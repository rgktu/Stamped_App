import SwiftUI

struct PhoneVerificationView: View {
    @StateObject var vm = AuthViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var registrationComplete = false
    
    var body: some View {
        ZStack {
            RotatingBackgroundView().ignoresSafeArea()
            
            VStack(spacing: 30) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left").padding(12).background(Color.white).clipShape(Circle())
                    }
                    Spacer()
                }
                
                VStack(spacing: 12) {
                    Text("SMS-Code eingeben")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("Der Code wurde an +49 \(vm.phoneNumber) gesendet.")
                        .font(.system(size: 15))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                }
                
                // Deine 6 OTP Boxen
                OTPField(code: $vm.otpCode)
                    .padding(.vertical)
                
                BrandButton(title: "Registrierung abschließen", icon: "checkmark.circle.fill") {
                    // Registrierung abschließen Logik
                    print("Erfolgreich mit Telefon registriert!")
                    registrationComplete = true
                }
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        // Hier könntest du nach Erfolg zur Hauptseite der App leiten
    }
}
