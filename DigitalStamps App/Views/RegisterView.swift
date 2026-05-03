import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var vm: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var acceptAGB = false
    @State private var showValidationAlert = false
    @State private var validationMessage = ""
    
    @AppStorage("user_name") private var storedUserName = ""
    @AppStorage("user_email") private var storedUserEmail = ""
    @AppStorage("user_phone") private var storedUserPhone = ""
    @AppStorage("profile_image_data") private var storedProfileImageData: Data?
    @AppStorage("selectedMainTab") private var selectedMainTab = 0
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    @AppStorage("last_logged_in_email") private var lastLoggedInEmail = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(.black)
                    .padding(.vertical, 10)
            }
            
            Text("Konto erstellen")
                .font(.system(size: 32, weight: .bold, design: .rounded))
            
            VStack(spacing: 15) {
                InputField(
                    title: "Vollständiger Name",
                    placeholder: "Max Mustermann",
                    text: $vm.fullName
                )
                
                InputField(
                    title: "E-Mail Adresse",
                    placeholder: "name@beispiel.de",
                    text: $vm.email
                )
                
                InputField(
                    title: "Passwort",
                    placeholder: "********",
                    text: $vm.password,
                    isSecure: true
                )
            }
            
            if let errorMessage = vm.errorMessage {
                Text(errorMessage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Toggle(isOn: $acceptAGB) {
                Text("Ich akzeptiere die AGB und Datenschutzbestimmungen.")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            .toggleStyle(CheckboxStyle())
            
            Spacer().frame(height: 10)
            
            BrandButton(title: vm.isLoading ? "Bitte warten..." : "Jetzt registrieren") {
                registerFreshAccount()
            }
            .disabled(!canRegister || vm.isLoading)
            .opacity(canRegister && !vm.isLoading ? 1.0 : 0.5)
            
            Spacer()
        }
        .padding(30)
        .navigationBarHidden(true)
        .alert("Registrierung prüfen", isPresented: $showValidationAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(validationMessage)
        }
    }
    
    private var canRegister: Bool {
        acceptAGB &&
        !vm.fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !vm.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !vm.password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func registerFreshAccount() {
        let cleanName = vm.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = vm.email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = vm.password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty else {
            validationMessage = "Bitte gib deinen vollständigen Namen ein."
            showValidationAlert = true
            return
        }
        
        guard isValidEmail(cleanEmail) else {
            validationMessage = "Bitte gib eine gültige E-Mail-Adresse ein."
            showValidationAlert = true
            return
        }
        
        guard cleanPassword.count >= 6 else {
            validationMessage = "Das Passwort muss mindestens 6 Zeichen haben."
            showValidationAlert = true
            return
        }
        
        guard acceptAGB else {
            validationMessage = "Bitte akzeptiere die AGB und Datenschutzbestimmungen."
            showValidationAlert = true
            return
        }
        
        // 1. Alte lokale User-/Business-Daten komplett entfernen
        LocalAppDataResetter.resetForFreshRegistration()
        
        // 2. BusinessStore im Speicher ebenfalls leeren
        businessStore.resetAllBusinessData()
        
        // 3. Neue Profildaten speichern
        storedUserName = cleanName
        storedUserEmail = cleanEmail
        storedUserPhone = ""
        storedProfileImageData = nil
        selectedMainTab = 0
        isLoggedIn = false
        lastLoggedInEmail = cleanEmail
        
        // 4. AuthViewModel sauber setzen
        vm.fullName = cleanName
        vm.email = cleanEmail
        vm.password = cleanPassword
        vm.confirmPassword = ""
        vm.phoneNumber = ""
        vm.accountType = .undecided
        vm.businessUserRole = .admin
        vm.isBusinessUpgradeFlow = false
        vm.isLoggedIn = false
        vm.didRegister = false
        vm.isAuthenticated = false
        
        // 5. Registrierung abschließen
        vm.register()
    }
    
    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }
}
