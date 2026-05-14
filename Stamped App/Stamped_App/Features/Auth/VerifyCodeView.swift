//
//  VerifyCodeView.swift
//  Stamped App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct VerifyCodeView: View {
    @StateObject private var vm = AuthViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var onGoToLogin: (() -> Void)? = nil
    
    @State private var showNewPass = false
    
    var body: some View {
        ZStack {
            RotatingBackgroundView()
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                HStack {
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
                    
                    Spacer()
                }
                
                Text("Code verifizieren")
                    .font(.title.bold())
                
                OTPField(code: $vm.otpCode)
                
                BrandButton(title: "Bestätigen") {
                    showNewPass = true
                }
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showNewPass) {
            NewPasswordView {
                onGoToLogin?()
            }
        }
    }
}
