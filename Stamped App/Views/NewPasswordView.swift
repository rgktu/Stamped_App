//
//  NewPasswordView.swift
//  Stamped App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct NewPasswordView: View {
    @StateObject private var vm = AuthViewModel()
    @Environment(\.dismiss) private var dismiss
    
    // Diese Funktion wird von außen übergeben.
    // Sie soll den kompletten Passwort-Flow schließen und zur Login/Register-Seite zurückgehen.
    var onGoToLogin: (() -> Void)? = nil
    
    @State private var showSavedAlert = false
    
    private var canSave: Bool {
        !vm.password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !vm.confirmPassword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        vm.password == vm.confirmPassword
    }
    
    var body: some View {
        ZStack {
            RotatingBackgroundView()
                .ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                Button(action: {
                    dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.black)
                        .padding(12)
                        .background(Color.white)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                
                Text("Passwort ändern")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                
                VStack(spacing: 20) {
                    InputField(
                        title: "NEUES PASSWORT",
                        placeholder: "********",
                        text: $vm.password,
                        isSecure: true
                    )
                    
                    InputField(
                        title: "PASSWORT BESTÄTIGEN",
                        placeholder: "********",
                        text: $vm.confirmPassword,
                        isSecure: true
                    )
                }
                
                if !vm.confirmPassword.isEmpty && vm.password != vm.confirmPassword {
                    Text("Die Passwörter stimmen nicht überein.")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.red)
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
                    showSavedAlert = true
                }
                .disabled(!canSave)
                .opacity(canSave ? 1.0 : 0.55)
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .alert("Passwort gespeichert", isPresented: $showSavedAlert) {
            Button("Zum Login") {
                if let onGoToLogin {
                    onGoToLogin()
                } else {
                    dismiss()
                }
            }
        } message: {
            Text("Dein Passwort wurde geändert. Du kannst dich jetzt anmelden.")
        }
    }
}
