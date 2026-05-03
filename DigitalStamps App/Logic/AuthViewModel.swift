import SwiftUI
import Combine

// MARK: - Global Enums

enum SubscriptionPlan: String, CaseIterable, Codable {
    case trial = "5-Tägige Testphase"
    case pro = "Pro"
    case premium = "Premium"
}

enum AccountType: String {
    case undecided
    case customer
    case business
    case employee
}

enum BusinessUserRole: String {
    case admin
    case employee
}

// MARK: - ViewModel

final class AuthViewModel: ObservableObject {
    
    // MARK: - Felder
    
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var fullName = ""
    @Published var phoneNumber = ""
    
    @Published var otpCode: [String] = Array(repeating: "", count: 6)
    
    // MARK: - Status
    
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var isAuthenticated = false
    @Published var didRegister = false
    
    // MARK: - AppStorage / Navigation
    
    @AppStorage("savedAccountType") var accountType: AccountType = .undecided
    @AppStorage("businessUserRole") var businessUserRole: BusinessUserRole = .admin
    @AppStorage("isLoggedIn") var isLoggedIn = false
    @AppStorage("isBusinessUpgradeFlow") var isBusinessUpgradeFlow = false
    
    // MARK: - Account Logik
    
    @Published var selectedPlan: SubscriptionPlan = .trial
    
    // MARK: - Rollen-Helpers
    
    var isCustomerAccount: Bool {
        accountType == .customer
    }
    
    var isBusinessAdmin: Bool {
        accountType == .business && businessUserRole == .admin
    }
    
    var isEmployeeAccount: Bool {
        accountType == .employee || businessUserRole == .employee
    }
    
    var canScanCustomers: Bool {
        isBusinessAdmin || isEmployeeAccount
    }
    
    var canManageBusiness: Bool {
        isBusinessAdmin
    }
    
    var canManageEmployees: Bool {
        isBusinessAdmin
    }
    
    var canManageSubscription: Bool {
        isBusinessAdmin
    }
    
    var canEditBusinessProfile: Bool {
        isBusinessAdmin
    }
    
    var roleTitle: String {
        if isBusinessAdmin {
            return "Business Admin"
        }
        
        if isEmployeeAccount {
            return "Mitarbeiter Account"
        }
        
        if isCustomerAccount {
            return "Kunden Account"
        }
        
        return "Account"
    }
    
    // MARK: - Login
    
    func login() {
        errorMessage = nil
        
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanEmail.isEmpty, !cleanPassword.isEmpty else {
            errorMessage = "Bitte fülle alle Felder aus."
            return
        }
        
        guard isValidEmail(cleanEmail) else {
            errorMessage = "Bitte gib eine gültige E-Mail-Adresse ein."
            return
        }
        
        isLoading = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.isLoading = false
            self.isAuthenticated = true
            self.isLoggedIn = true
            
            print("Login erfolgreich für: \(cleanEmail)")
        }
    }
    
    // MARK: - Registrierung
    
    func register() {
        errorMessage = nil
        
        let cleanName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty, !cleanEmail.isEmpty, !cleanPassword.isEmpty else {
            errorMessage = "Bitte alle Daten angeben."
            return
        }
        
        guard isValidEmail(cleanEmail) else {
            errorMessage = "Bitte gib eine gültige E-Mail-Adresse ein."
            return
        }
        
        guard cleanPassword.count >= 6 else {
            errorMessage = "Das Passwort muss mindestens 6 Zeichen haben."
            return
        }
        
        isLoading = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.isLoading = false
            self.didRegister = true
            self.isAuthenticated = true
            self.isLoggedIn = false
            self.accountType = .undecided
            self.businessUserRole = .admin
            self.isBusinessUpgradeFlow = false
            
            print("Registrierung abgeschlossen für \(cleanName)")
        }
    }
    
    // MARK: - Geschäft registrieren aus bestehendem Account
    
    func startBusinessRegistrationFromExistingAccount() {
        isBusinessUpgradeFlow = true
        didRegister = true
        accountType = .business
        businessUserRole = .admin
        isLoggedIn = false
        
        print("Bestehender Kunde startet Geschäftsregistrierung.")
    }
    
    // MARK: - Business-Upgrade abbrechen
    
    func cancelBusinessUpgradeFlow() {
        isBusinessUpgradeFlow = false
        didRegister = false
        accountType = .customer
        businessUserRole = .admin
        isLoggedIn = true
        
        print("Geschäftsregistrierung abgebrochen. Zurück zum Profil.")
    }
    
    // MARK: - Mitarbeiter-Modus für später
    
    func switchToEmployeeAccount() {
        accountType = .employee
        businessUserRole = .employee
        isLoggedIn = true
        isAuthenticated = true
        
        print("Mitarbeiter-Modus aktiviert.")
    }
    
    func switchToBusinessAdminAccount() {
        accountType = .business
        businessUserRole = .admin
        isLoggedIn = true
        isAuthenticated = true
        
        print("Business-Admin-Modus aktiviert.")
    }
    
    // MARK: - Account-Auswahl
    
    func finishAsCustomer() {
        accountType = .customer
        businessUserRole = .admin
        isBusinessUpgradeFlow = false
        didRegister = false
        isAuthenticated = true
        isLoggedIn = true
    }
    
    func startBusinessOnboardingAfterSelection() {
        accountType = .business
        businessUserRole = .admin
        isBusinessUpgradeFlow = false
        didRegister = false
        isAuthenticated = true
        isLoggedIn = false
    }
    
    // MARK: - Logout
    
    func logout() {
        accountType = .undecided
        businessUserRole = .admin
        isAuthenticated = false
        didRegister = false
        isBusinessUpgradeFlow = false
        isLoggedIn = false
        
        email = ""
        password = ""
        confirmPassword = ""
        fullName = ""
        phoneNumber = ""
        otpCode = Array(repeating: "", count: 6)
        
        print("User abgemeldet und Navigation zurückgesetzt.")
    }
    
    // MARK: - Reset
    
    func resetInputFields() {
        email = ""
        password = ""
        confirmPassword = ""
        fullName = ""
        phoneNumber = ""
        otpCode = Array(repeating: "", count: 6)
        errorMessage = nil
        isLoading = false
    }
    
    func sendResetCode() {
        print("Code an \(email) gesendet.")
    }
    
    // MARK: - Validation
    
    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }
}
