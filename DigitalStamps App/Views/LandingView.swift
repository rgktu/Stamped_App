//
//  LandingView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct LandingView: View {
    // Diese Variablen steuern, welche Seite aufploppt
    @State private var showRegister = false
    @State private var showPhoneRegister = false
    @State private var showLogin = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Hintergrund-Effekt
                RotatingBackgroundView().ignoresSafeArea()
                
                VStack(spacing: 25) {
                    Spacer()
                    
                    // Logo Ticket
                    ZStack {
                        RoundedRectangle(cornerRadius: 22)
                            .fill(Color.brandBrown)
                            .frame(width: 85, height: 85)
                            .shadow(color: Color.brandBrown.opacity(0.3), radius: 15, x: 0, y: 10)
                        
                        Image(systemName: "ticket.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 40)
                            .foregroundColor(.white)
                    }
                    
                    VStack(spacing: 12) {
                        Text("Sammle Stempel,\nerhalte Rabatte")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .multilineTextAlignment(.center)
                        
                        Text("Deine digitale Stempelkarte.")
                            .font(.system(size: 17, design: .rounded))
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                    
                    // MARK: - Die Buttons (Hier war der Fehler)
                    VStack(spacing: 16) {
                        // Button 1: E-Mail
                        BrandButton(title: "Mit E-Mail registrieren", icon: "envelope.fill") {
                            showRegister = true
                        }
                        
                        // Button 2: Telefonnummer (Nur einmal!)
                        BrandButton(title: "Mit Telefonnummer", icon: "phone.fill", backgroundColor: Color(red: 0.3, green: 0.2, blue: 0.1)) {
                            showPhoneRegister = true
                        }
                    }
                    
                    Text("ODER")
                        .font(.caption2)
                        .foregroundColor(.gray)
                        .padding(.vertical, 8)
                    
                    // Login Link
                    Button(action: { showLogin = true }) {
                        HStack(spacing: 4) {
                            Text("Schon ein Konto?")
                                .foregroundColor(.gray)
                            Text("Login")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.black)
                        }
                    }
                    
                    Text("Durch die Registrierung stimmst du unseren AGB zu.")
                        .font(.system(size: 11))
                        .multilineTextAlignment(.center)
                        .foregroundColor(.gray)
                        .padding(.horizontal, 30)
                        .padding(.bottom, 10)
                }
                .padding(30)
            }
            // MARK: - Navigation Ziele
            // Das sorgt dafür, dass die Seiten wirklich aufgehen
            .navigationDestination(isPresented: $showRegister) { RegisterView() }
            .navigationDestination(isPresented: $showPhoneRegister) { PhoneRegistrationView() }
            .navigationDestination(isPresented: $showLogin) { LoginView() }
        }
    }
}
