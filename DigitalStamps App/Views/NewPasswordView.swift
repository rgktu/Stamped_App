//
//  NewPasswordView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct NewPasswordView: View {
    @StateObject var vm = AuthViewModel()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            RotatingBackgroundView().ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left").foregroundColor(.black)
                        .padding(12).background(Color.white).clipShape(Circle())
                }
                
                Text("Passwort ändern")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                
                VStack(spacing: 20) {
                    InputField(title: "NEUES PASSWORT", placeholder: "********", text: $vm.password, isSecure: true)
                    InputField(title: "PASSWORT BESTÄTIGEN", placeholder: "********", text: $vm.confirmPassword, isSecure: true)
                }
                
                HStack(spacing: 15) {
                    Image(systemName: "shield.checkered")
                        .font(.title2)
                        .foregroundColor(.brandBrown)
                    Text("Ihre Sicherheit hat Priorität. Wir verwenden modernste Verschlüsselung.")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.white.opacity(0.6))
                .cornerRadius(12)
                
                BrandButton(title: "Passwort speichern", icon: "lock.fill") {
                    print("Passwort wurde geändert!")
                    // Hier könntest du zur LandingView zurückspringen
                }
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
    }
}
