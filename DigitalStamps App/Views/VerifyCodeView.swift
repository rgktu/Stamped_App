//
//  VerifyCodeView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct VerifyCodeView: View {
    @StateObject var vm = AuthViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var showNewPass = false
    
    var body: some View {
        ZStack {
            RotatingBackgroundView().ignoresSafeArea()
            VStack(spacing: 30) {
                HStack {
                    Button(action: { dismiss() }) { Image(systemName: "chevron.left").padding(12).background(Color.white).clipShape(Circle()) }
                    Spacer()
                }
                Text("Code verifizieren").font(.title.bold())
                OTPField(code: $vm.otpCode)
                
                BrandButton(title: "Bestätigen") { showNewPass = true }
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showNewPass) { NewPasswordView() }
    }
}
