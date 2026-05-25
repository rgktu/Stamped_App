import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var vm: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var acceptAGB = false
    @State private var showValidationAlert = false
    @State private var validationMessage = ""
    
    @State private var showVerificationPage = false
    @State private var showLoginView = false
    @State private var registeredEmail = ""
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        Group {
            if showVerificationPage {
                verificationSentPage
            } else {
                registerForm
            }
        }
        .navigationBarHidden(true)
        .fullScreenCover(isPresented: $showLoginView) {
            NavigationStack {
                LoginView()
                    .environmentObject(vm)
            }
        }
        .alert("Registrierung prüfen", isPresented: $showValidationAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(validationMessage)
        }
        .onChange(of: vm.verificationEmailSent) { _, sent in
            if sent {
                registeredEmail = vm.email.trimmingCharacters(in: .whitespacesAndNewlines)
                
                withAnimation(.spring()) {
                    showVerificationPage = true
                }
            }
        }
    }
    
    // MARK: - Register Form
    
    private var registerForm: some View {
        VStack(alignment: .leading, spacing: 20) {
            
            Button(action: {
                dismiss()
            }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(.black)
                    .padding(.vertical, 10)
            }
            .disabled(vm.isLoading)
            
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
                VStack(alignment: .leading, spacing: 8) {

                    Text("Geburtsdatum")
                        .font(.system(size: 14, weight: .semibold))

                    DatePicker(
                        "",
                        selection: $vm.birthDate,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                }
            }
            .disabled(vm.isLoading)
            
            if let errorMessage = vm.errorMessage {
                errorBox(errorMessage)
            }
            
            Toggle(isOn: $acceptAGB) {
                Text("Ich akzeptiere die AGB und Datenschutzbestimmungen.")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            .toggleStyle(CheckboxStyle())
            .disabled(vm.isLoading)
            
            Spacer().frame(height: 10)
            
            registerButton
            
            infoBox
            
            Spacer()
        }
        .padding(30)
    }
    
    // MARK: - Verification Sent Page
    
    private var verificationSentPage: some View {
        VStack(spacing: 26) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 112, height: 112)
                
                Image(systemName: "envelope.badge.shield.half.filled")
                    .font(.system(size: 46, weight: .semibold))
                    .foregroundColor(brandBrown)
            }
            
            VStack(spacing: 12) {
                Text("Bestätigungsmail gesendet")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                
                Text("Wir haben dir eine E-Mail zur Bestätigung gesendet.")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                
                Text(registeredEmail.isEmpty ? vm.email : registeredEmail)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(brandBrown)
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
                
                Text("Bitte öffne dein Postfach, bestätige deine E-Mail-Adresse und logge dich danach mit deinen Daten ein.")
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 10)
            }
            
            VStack(spacing: 12) {
                Button(action: {
                    goToLoginAfterVerificationInfo()
                }) {
                    Text("OK, zum Login")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(brandBrown)
                        .cornerRadius(18)
                        .shadow(color: brandBrown.opacity(0.25), radius: 10, x: 0, y: 6)
                }
                .buttonStyle(.plain)
                
                Text("Du kannst dich erst einloggen, nachdem du den Link in der E-Mail bestätigt hast.")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .padding(.top, 8)
            
            Spacer()
        }
        .padding(30)
        .background(Color(.systemGray6).opacity(0.45))
    }
    
    // MARK: - Register Button
    
    private var registerButton: some View {
        Button(action: {
            registerFreshAccount()
        }) {
            HStack(spacing: 10) {
                if vm.isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("Jetzt registrieren")
                    
                    Image(systemName: "arrow.right")
                        .font(.system(size: 15, weight: .bold))
                }
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(canRegister && !vm.isLoading ? brandBrown : Color.gray.opacity(0.45))
            .cornerRadius(18)
            .shadow(
                color: canRegister && !vm.isLoading ? brandBrown.opacity(0.25) : .clear,
                radius: 10,
                x: 0,
                y: 6
            )
        }
        .buttonStyle(.plain)
        .disabled(!canRegister || vm.isLoading)
    }
    
    // MARK: - Info Box
    
    private var infoBox: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "envelope.badge.shield.half.filled")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(brandBrown)
                .padding(.top, 1)
            
            Text("Nach der Registrierung musst du deine E-Mail bestätigen. Erst danach kannst du dich einloggen.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(13)
        .background(Color.white.opacity(0.8))
        .cornerRadius(14)
    }
    
    // MARK: - Error Box
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
                .padding(.top, 1)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
    
    // MARK: - Validation
    
    private var canRegister: Bool {
        acceptAGB &&
        !vm.fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !vm.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !vm.password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Register
    
    private func registerFreshAccount() {
        let cleanName = vm.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = vm.email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = vm.password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        vm.errorMessage = nil
        vm.verificationEmailSent = false
        vm.needsEmailVerification = false
        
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
        
        registeredEmail = cleanEmail
        
        LocalAppDataResetter.resetForFreshRegistration()
        businessStore.resetAllBusinessData()
        
        vm.fullName = cleanName
        vm.email = cleanEmail
        vm.password = cleanPassword
        vm.confirmPassword = ""
        vm.phoneNumber = ""
        vm.profileImageData = nil
        
        vm.accountType = .undecided
        vm.businessUserRole = .admin
        vm.businessId = nil
        
        vm.isBusinessUpgradeFlow = false
        vm.isLoggedIn = false
        vm.didRegister = false
        vm.isAuthenticated = false
        
        vm.register()
    }
    
    private func goToLoginAfterVerificationInfo() {
        let emailForLogin = registeredEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        
        vm.password = ""
        vm.confirmPassword = ""
        vm.errorMessage = nil
        vm.isLoading = false
        
        vm.isLoggedIn = false
        vm.didRegister = false
        vm.isAuthenticated = false
        vm.needsEmailVerification = false
        vm.verificationEmailSent = false
        vm.isBusinessUpgradeFlow = false
        
        vm.accountType = .undecided
        vm.businessUserRole = .admin
        vm.businessId = nil
        
        vm.email = emailForLogin
        
        showLoginView = true
    }
    
    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }
}
