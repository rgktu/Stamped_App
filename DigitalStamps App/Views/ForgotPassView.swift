//
//  ForgotPassView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct ForgotPassView: View {
    @StateObject var vm = AuthViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var showVerify = false
    
    var body: some View {
        ZStack {
            RotatingBackgroundView().ignoresSafeArea()
            VStack(alignment: .leading, spacing: 25) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left").padding(12).background(Color.white).clipShape(Circle())
                }
                Text("Passwort vergessen?").font(.system(size: 34, weight: .bold))
                InputField(title: "E-Mail", placeholder: "name@beispiel.de", text: $vm.email)
                
                BrandButton(title: "Code senden", icon: "paperplane.fill") {
                    showVerify = true
                }
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showVerify) { VerifyCodeView() }
    }
}
