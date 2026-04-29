//
//  LandingView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct LandingView: View {
    @State private var showRegister = false
    @State private var showLogin = false
    
    var body: some View {
        NavigationStack { // Moderner Stack
            ZStack {
                RotatingBackgroundView().ignoresSafeArea()
                
                VStack(spacing: 30) {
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
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                    
                    VStack(spacing: 16) {
                        BrandButton(title: "Mit E-Mail registrieren", icon: "envelope.fill") {
                            showRegister = true
                        }
                        
                        BrandButton(title: "Mit Telefonnummer", icon: "phone.fill", backgroundColor: Color(red: 0.3, green: 0.2, blue: 0.1)) {
                            // Telefon Logik
                        }
                    }
                    
                    Button(action: { showLogin = true }) {
                        HStack(spacing: 4) {
                            Text("Schon ein Konto?").foregroundColor(.gray)
                            Text("Login").fontWeight(.bold).foregroundColor(.black)
                        }
                    }
                    
                    Text("Durch die Registrierung stimmst du unseren AGB zu.")
                        .font(.system(size: 11)).foregroundColor(.gray).multilineTextAlignment(.center)
                }
                .padding(30)
            }
            // Hier definieren wir, wo die Reise hingeht:
            .navigationDestination(isPresented: $showRegister) { RegisterView() }
            .navigationDestination(isPresented: $showLogin) { LoginView() }
        }
    }
}
