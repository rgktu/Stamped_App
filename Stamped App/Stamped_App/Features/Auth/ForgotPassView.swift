//
//  ForgotPassView.swift
//  Stamped App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct ForgotPassView: View {
    @StateObject private var vm = AuthViewModel()
    @Environment(\.dismiss) private var dismiss
    
    @State private var showSuccessAlert = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        ZStack {
            RotatingBackgroundView()
                .ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                backButton
                
                titleSection
                
                InputField(
                    title: "E-Mail",
                    placeholder: "name@beispiel.de",
                    text: $vm.email
                )
                
                if let errorMessage = vm.errorMessage {
                    errorBox(errorMessage)
                }
                
                Button(action: sendResetMail) {
                    HStack(spacing: 10) {
                        if vm.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "paperplane.fill")
                            Text("Reset-Link senden")
                        }
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(vm.isLoading ? Color.gray.opacity(0.45) : brandBrown)
                    .cornerRadius(40)
                    .shadow(
                        color: vm.isLoading ? .clear : brandBrown.opacity(0.25),
                        radius: 10,
                        x: 0,
                        y: 6
                    )
                }
                .disabled(vm.isLoading)
                .buttonStyle(.plain)
                
                infoBox
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .alert("E-Mail gesendet", isPresented: $showSuccessAlert) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("Wir haben dir einen Link zum Zurücksetzen deines Passworts gesendet. Bitte prüfe dein E-Mail-Postfach.")
        }
    }
    
    private var backButton: some View {
        Button(action: {
            dismiss()
        }) {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.black)
                .padding(12)
                .background(Color.white)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }
    
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Passwort vergessen?")
                .font(.system(size: 34, weight: .bold))
            
            Text("Gib deine E-Mail-Adresse ein. Du bekommst dann einen sicheren Link von Firebase, mit dem du dein Passwort neu setzen kannst.")
                .font(.system(size: 15))
                .foregroundColor(.gray)
                .lineSpacing(4)
        }
    }
    
    private var infoBox: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(brandBrown)
                .padding(.top, 1)
            
            Text("Der Link wird direkt von Firebase verschickt. Dein Passwort wird nicht in der App angezeigt oder lokal gespeichert.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(15)
        .background(Color.white.opacity(0.85))
        .cornerRadius(16)
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
                .padding(.top, 1)
            
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(.red)
                .lineSpacing(3)
                .multilineTextAlignment(.leading)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
    
    private func sendResetMail() {
        vm.sendResetCode()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            if vm.errorMessage == nil && !vm.isLoading {
                showSuccessAlert = true
            }
        }
    }
}
