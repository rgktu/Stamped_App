import SwiftUI

struct LoginView: View {
    @EnvironmentObject var vm: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var showForgot = false
    @State private var showValidationAlert = false
    @State private var validationMessage = ""
    
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    @AppStorage("user_name") private var storedUserName = ""
    @AppStorage("user_email") private var storedUserEmail = ""
    @AppStorage("selectedMainTab") private var selectedMainTab = 0
    @AppStorage("last_logged_in_email") private var lastLoggedInEmail = ""
    
    var body: some View {
        ZStack {
            RotatingBackgroundView()
                .ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .padding(12)
                        .background(Color.white)
                        .clipShape(Circle())
                }
                
                Text("Willkommen zurück")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                
                VStack(spacing: 20) {
                    InputField(
                        title: "E-Mail-Adresse",
                        placeholder: "beispiel@mail.de",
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
                
                Button(action: { showForgot = true }) {
                    Text("Passwort vergessen?")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.brandBrown)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                
                BrandButton(title: vm.isLoading ? "Bitte warten..." : "Anmelden", icon: "arrow.right") {
                    loginExistingAccount()
                }
                .disabled(vm.isLoading)
                .opacity(vm.isLoading ? 0.6 : 1.0)
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showForgot) {
            ForgotPassView()
        }
        .alert("Login prüfen", isPresented: $showValidationAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(validationMessage)
        }
    }
    
    private func loginExistingAccount() {
        let cleanEmail = vm.email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = vm.password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard isValidEmail(cleanEmail) else {
            validationMessage = "Bitte gib eine gültige E-Mail-Adresse ein."
            showValidationAlert = true
            return
        }
        
        guard !cleanPassword.isEmpty else {
            validationMessage = "Bitte gib dein Passwort ein."
            showValidationAlert = true
            return
        }
        
        vm.email = cleanEmail
        vm.password = cleanPassword
        
        // Frontend-Demo:
        // Wenn kein Name gespeichert ist, wird ein Name aus der E-Mail erstellt.
        if storedUserName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            storedUserName = displayNameFromEmail(cleanEmail)
        }
        
        storedUserEmail = cleanEmail
        lastLoggedInEmail = cleanEmail
        selectedMainTab = 0
        
        vm.login()
        
        withAnimation(.spring()) {
            isLoggedIn = true
            vm.isLoggedIn = true
        }
    }
    
    private func displayNameFromEmail(_ email: String) -> String {
        let namePart = email.components(separatedBy: "@").first ?? "User"
        
        let cleaned = namePart
            .replacingOccurrences(of: ".", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
        
        let parts = cleaned
            .split(separator: " ")
            .map { part in
                part.prefix(1).uppercased() + part.dropFirst()
            }
        
        let result = parts.joined(separator: " ")
        return result.isEmpty ? "User" : result
    }
    
    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }
}
