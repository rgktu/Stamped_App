import SwiftUI

struct LoginView: View {
    @EnvironmentObject var vm: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var showForgot = false
    @State private var showValidationAlert = false
    @State private var validationMessage = ""
    
    @AppStorage("user_name") private var storedUserName = ""
    @AppStorage("user_email") private var storedUserEmail = ""
    @AppStorage("selectedMainTab") private var selectedMainTab = 0
    @AppStorage("last_logged_in_email") private var lastLoggedInEmail = ""
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        ZStack {
            RotatingBackgroundView()
                .ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                backButton
                
                Text("Willkommen zurück")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                
                inputSection
                
                errorArea
                
                forgotPasswordButton
                
                loginButton
                
                Spacer()
            }
            .padding(30)
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showForgot) {
            ForgotPassView()
                .environmentObject(vm)
        }
        .alert("Login prüfen", isPresented: $showValidationAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(validationMessage)
        }
        .onAppear {
            vm.errorMessage = nil
        }
        .onChange(of: vm.isLoggedIn) { _, newValue in
            if newValue {
                saveLoggedInUserLocally()
            }
        }
    }
    
    // MARK: - Back Button
    
    private var backButton: some View {
        Button(action: {
            dismiss()
        }) {
            Image(systemName: "chevron.left")
                .foregroundColor(.black)
                .padding(12)
                .background(Color.white)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .disabled(vm.isLoading)
    }
    
    // MARK: - Inputs
    
    private var inputSection: some View {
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
        .disabled(vm.isLoading)
    }
    
    // MARK: - Error Area
    
    private var errorArea: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            
            if let errorMessage = vm.errorMessage,
               !errorMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                errorBox(cleanLoginErrorText(errorMessage))
            }
        }
        .frame(height: 62)
        .clipped()
        .transaction { transaction in
            transaction.animation = nil
        }
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.red)
                .frame(width: 18)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .lineLimit(2)
                .minimumScaleFactor(0.88)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 52)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
    
    // MARK: - Forgot Password
    
    private var forgotPasswordButton: some View {
        Button(action: {
            showForgot = true
        }) {
            Text("Passwort vergessen?")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(brandBrown)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .buttonStyle(.plain)
        .disabled(vm.isLoading)
    }
    
    // MARK: - Login Button
    
    private var loginButton: some View {
        Button(action: {
            loginExistingAccount()
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(vm.isLoading ? Color.gray.opacity(0.45) : brandBrown)
                    .frame(height: 54)
                    .shadow(
                        color: vm.isLoading ? .clear : brandBrown.opacity(0.25),
                        radius: 10,
                        x: 0,
                        y: 6
                    )
                
                HStack(spacing: 10) {
                    if vm.isLoading {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.85)
                        
                        Text("Bitte warten...")
                            .font(.headline)
                            .foregroundColor(.white)
                    } else {
                        Text("Anmelden")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Image(systemName: "arrow.right")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 54)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .disabled(vm.isLoading)
        .transaction { transaction in
            transaction.animation = nil
        }
    }
    
    // MARK: - Login
    
    private func loginExistingAccount() {
        let cleanEmail = vm.email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = vm.password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        vm.errorMessage = nil
        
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
        
        vm.login()
    }
    
    // MARK: - Error Cleanup
    
    private func cleanLoginErrorText(_ text: String) -> String {
        let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lowercased = cleanText.lowercased()
        
        if lowercased.contains("bestätige") ||
            lowercased.contains("verify") ||
            lowercased.contains("verification") ||
            lowercased.contains("email-address") ||
            lowercased.contains("e-mail") && lowercased.contains("bestät") {
            return "Bitte bestätige zuerst deine E-Mail-Adresse."
        }
        
        if lowercased.contains("invalid-credential") ||
            lowercased.contains("wrong-password") ||
            lowercased.contains("wrong password") ||
            lowercased.contains("invalid credential") ||
            lowercased.contains("credential") ||
            lowercased.contains("password") ||
            lowercased.contains("user-not-found") ||
            lowercased.contains("no user") ||
            lowercased.contains("malformed") ||
            lowercased.contains("expired") ||
            lowercased.contains("invalid") ||
            lowercased.contains("wrong") {
            return "E-Mail oder Passwort ist falsch."
        }
        
        if lowercased.contains("network") ||
            lowercased.contains("internet") {
            return "Keine Internetverbindung. Bitte versuche es erneut."
        }
        
        if lowercased.contains("too many") ||
            lowercased.contains("too-many") {
            return "Zu viele Versuche. Bitte warte kurz und versuche es erneut."
        }
        
        if cleanText.count > 90 {
            return "Login fehlgeschlagen. Bitte prüfe deine Eingaben."
        }
        
        return cleanText.isEmpty ? "Login fehlgeschlagen. Bitte prüfe deine Eingaben." : cleanText
    }
    
    // MARK: - Local Display Cache
    
    private func saveLoggedInUserLocally() {
        let cleanEmail = vm.email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanName = vm.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !cleanName.isEmpty {
            storedUserName = cleanName
        } else if storedUserName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            storedUserName = displayNameFromEmail(cleanEmail)
        }
        
        storedUserEmail = cleanEmail
        lastLoggedInEmail = cleanEmail
        selectedMainTab = 0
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
    
    // MARK: - Validation
    
    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }
}
