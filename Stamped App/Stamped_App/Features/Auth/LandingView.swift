import SwiftUI

struct LandingView: View {
    @State private var showRegister = false
    @State private var showLogin = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                RotatingBackgroundView()
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    Spacer()
                    
                    VStack(spacing: 28) {
                        logoView
                        
                        titleSection
                    }
                    .padding(.top, 20)
                    
                    Spacer()
                    
                    bottomSection
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 18)
            }
            .navigationDestination(isPresented: $showRegister) {
                RegisterView()
            }
            .navigationDestination(isPresented: $showLogin) {
                LoginView()
            }
        }
    }
    
    private var logoView: some View {
        Image("AppLogo")
            .resizable()
            .scaledToFit()
            .frame(width: 148, height: 148)
            .shadow(
                color: Color.brandBrown.opacity(0.24),
                radius: 18,
                x: 0,
                y: 10
            )
            .accessibilityLabel("Stamped App Logo")
    }
    
    private var titleSection: some View {
        VStack(spacing: 13) {
            Text("Sammle Stempel,\nerhalte Rabatte")
                .font(.system(size: 35, weight: .bold, design: .rounded))
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .minimumScaleFactor(0.85)
            
            Text("Deine digitale Stempelkarte für lokale Lieblingsorte.")
                .font(.system(size: 17, weight: .regular, design: .rounded))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 10)
        }
    }
    
    private var bottomSection: some View {
        VStack(spacing: 18) {
            BrandButton(title: "Mit E-Mail registrieren", icon: "envelope.fill") {
                showRegister = true
            }
            .shadow(
                color: Color.brandBrown.opacity(0.18),
                radius: 18,
                x: 0,
                y: 10
            )
            
            Text("ODER")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.gray.opacity(0.8))
                .tracking(1.2)
                .padding(.top, 6)
            
            Button(action: {
                showLogin = true
            }) {
                HStack(spacing: 5) {
                    Text("Schon ein Konto?")
                        .foregroundColor(.gray)
                    
                    Text("Login")
                        .fontWeight(.bold)
                        .foregroundColor(.black)
                }
                .font(.system(size: 16, design: .rounded))
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
            
            Text("Durch die Registrierung stimmst du unseren AGB zu.")
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .multilineTextAlignment(.center)
                .foregroundColor(.gray.opacity(0.85))
                .padding(.horizontal, 16)
                .padding(.top, 20)
        }
    }
}
