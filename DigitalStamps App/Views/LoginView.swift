//
//  LoginView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct LoginView: View {
    @StateObject var vm = AuthViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var showForgot = false
    @AppStorage("isLoggedIn") private var isLoggedIn = false

    var body: some View {
        ZStack {
            RotatingBackgroundView().ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left").padding(12).background(Color.white).clipShape(Circle())
                }
                
                Text("Willkommen zurück").font(.system(size: 34, weight: .bold, design: .rounded))
                
                VStack(spacing: 20) {
                    InputField(title: "E-Mail-Adresse", placeholder: "beispiel@mail.de", text: $vm.email)
                    InputField(title: "Passwort", placeholder: "********", text: $vm.password, isSecure: true)
                }
                
                Button(action: { showForgot = true }) {
                    Text("Passwort vergessen?").font(.system(size: 14, weight: .semibold)).foregroundColor(.brandBrown)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                
                // AKTION BEIM DRÜCKEN:
                BrandButton(title: "Anmelden", icon: "arrow.right") {
                    vm.login()
                    
                    // Nach erfolgreichem Login den globalen Status ändern
                    // Das triggert den Wechsel zur HomeView in deinem Root-View
                    withAnimation {
                        isLoggedIn = true
                    }
                }
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showForgot) { ForgotPassView() }
    }
}
