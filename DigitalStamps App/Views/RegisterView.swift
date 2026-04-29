//
//  RegisterView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct RegisterView: View {
    @StateObject var vm = AuthViewModel()
    @State var acceptAGB = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Konto erstellen")
                .font(.largeTitle).bold()
            
            VStack(spacing: 15) {
                InputField(title: "Vollständiger Name", placeholder: "Max Mustermann", text: $vm.fullName)
                InputField(title: "E-Mail Adresse", placeholder: "name@beispiel.de", text: $vm.email)
                InputField(title: "Passwort", placeholder: "********", text: $vm.password, isSecure: true)
            }
            
            Toggle(isOn: $acceptAGB) {
                Text("Ich akzeptiere die AGB und Datenschutzbestimmungen.")
                    .font(.caption)
            }
            .toggleStyle(CheckboxStyle()) // Musst du noch definieren oder Standard nutzen
            
            BrandButton(title: "Jetzt registrieren") {
                vm.register()
            }
            
            Spacer()
        }
        .padding(30)
    }
}
