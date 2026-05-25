import SwiftUI
import Combine
import FirebaseAuth

// MARK: - Global Enums

enum SubscriptionPlan: String, CaseIterable, Codable {
    case trial = "30-Tägige Testphase"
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
    
    private let userService = UserService()
    
    // MARK: - Felder
    
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var fullName = ""
    @Published var phoneNumber = ""
    @Published var profileImageData: Data? = nil
    @Published var birthDate = Date()

    @Published var preferredNotificationHour = 15
    
    @Published var businessId: String? = nil
    
    @Published var otpCode: [String] = Array(repeating: "", count: 6)
    
    // MARK: - Status
    
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var isAuthenticated = false
    @Published var didRegister = false
    @Published var needsEmailVerification = false
    @Published var verificationEmailSent = false
    @Published var pendingEmailChangeMessage: String? = nil
    
    // MARK: - AppStorage / Navigation
    
    @AppStorage("savedAccountType") var accountType: AccountType = .undecided
    @AppStorage("businessUserRole") var businessUserRole: BusinessUserRole = .admin
    @AppStorage("isLoggedIn") var isLoggedIn = false
    @AppStorage("isBusinessUpgradeFlow") var isBusinessUpgradeFlow = false
    
    // MARK: - Account Logik
    
    @Published var selectedPlan: SubscriptionPlan = .trial
    
    // MARK: - Init
    
    init() {
        checkExistingFirebaseSession()
    }
    
    // MARK: - Rollen-Helpers
    
    private var cleanBusinessId: String {
        businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    
    var hasBusinessId: Bool {
        !cleanBusinessId.isEmpty
    }
    
    var isCustomerAccount: Bool {
        accountType == .customer
    }
    
    var isBusinessAdmin: Bool {
        accountType == .business &&
        businessUserRole == .admin &&
        hasBusinessId
    }
    
    var isEmployeeAccount: Bool {
        accountType == .employee &&
        businessUserRole == .employee &&
        hasBusinessId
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
    
    
    
    
    private func forceCustomerAccountAfterEmployeeRemoval(
        completion: (() -> Void)? = nil
    ) {
        accountType = .customer
        businessUserRole = .admin
        businessId = nil
        didRegister = false
        isBusinessUpgradeFlow = false
        isAuthenticated = true
        isLoggedIn = true
        
        userService.resetCurrentUserToCustomer { [weak self] error in
            DispatchQueue.main.async {
                if let error {
                    print("Reset zu Kunde fehlgeschlagen: \(error.localizedDescription)")
                } else {
                    print("Entfernter Mitarbeiter wurde automatisch zu Kunde zurückgesetzt.")
                }
                
                self?.accountType = .customer
                self?.businessUserRole = .admin
                self?.businessId = nil
                completion?()
            }
        }
    }
    
    
    
    
    // MARK: - Account Sanitizer
    
    private func sanitizeAccountState() {
        let cleanId = cleanBusinessId
        
        if accountType == .customer {
            businessUserRole = .admin
            businessId = nil
            return
        }
        
        if accountType == .employee {
            if cleanId.isEmpty || businessUserRole != .employee {
                accountType = .customer
                businessUserRole = .admin
                businessId = nil
                return
            }
        }
        
        if accountType == .business {
            if cleanId.isEmpty {
                businessUserRole = .admin
                return
            }
        }
        
        if accountType == .undecided {
            businessUserRole = .admin
            businessId = nil
        }
    }
    
    // MARK: - Navigation Guard
    
    private func applyNavigationStateAfterUserLoad() {
        sanitizeAccountState()
        
        if accountType == .undecided {
            isLoggedIn = false
            didRegister = true
            isBusinessUpgradeFlow = false
            return
        }
        
        if accountType == .business {
            if !hasBusinessId {
                isLoggedIn = false
                didRegister = false
                isBusinessUpgradeFlow = false
                return
            }
        }
        
        if accountType == .employee {
            if !hasBusinessId {
                accountType = .customer
                businessUserRole = .admin
                businessId = nil
                didRegister = false
                isBusinessUpgradeFlow = false
                isLoggedIn = true
                return
            }
        }
        
        didRegister = false
        isBusinessUpgradeFlow = false
        isLoggedIn = true
    }
    
    // MARK: - Nach Mitarbeiter-Einladung neu laden
    
    func reloadUserProfileAndApplyNavigation(completion: (() -> Void)? = nil) {
        isLoading = true
        errorMessage = nil
        
        loadCurrentUserProfile { [weak self] in
            guard let self else { return }
            
            self.syncFirebaseAuthEmailIfNeeded {
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.isAuthenticated = true
                    self.needsEmailVerification = false
                    self.applyNavigationStateAfterUserLoad()
                    completion?()
                }
            }
        }
    }
    
    func applyEmployeeInvitationAcceptedLocally(
        businessId: String,
        completion: (() -> Void)? = nil
    ) {
        let cleanBusinessId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessId.isEmpty else {
            reloadUserProfileAndApplyNavigation(completion: completion)
            return
        }
        
        self.accountType = .employee
        self.businessUserRole = .employee
        self.businessId = cleanBusinessId
        self.didRegister = false
        self.isBusinessUpgradeFlow = false
        self.isAuthenticated = true
        self.isLoggedIn = true
        
        reloadUserProfileAndApplyNavigation(completion: completion)
    }
    
    func forceCustomerAccountLocally() {
        accountType = .customer
        businessUserRole = .admin
        businessId = nil
        didRegister = false
        isBusinessUpgradeFlow = false
        isAuthenticated = true
        isLoggedIn = true
    }
    
    // MARK: - Existing Session
    
    func checkExistingFirebaseSession() {
        guard let user = Auth.auth().currentUser else {
            isAuthenticated = false
            isLoggedIn = false
            didRegister = false
            needsEmailVerification = false
            accountType = .undecided
            businessUserRole = .admin
            businessId = nil
            return
        }
        
        user.reload { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                if let error = error {
                    print("Session reload error: \(error.localizedDescription)")
                    self.isAuthenticated = false
                    self.isLoggedIn = false
                    self.didRegister = false
                    return
                }
                
                guard let refreshedUser = Auth.auth().currentUser else {
                    self.isAuthenticated = false
                    self.isLoggedIn = false
                    self.didRegister = false
                    return
                }
                
                guard refreshedUser.isEmailVerified else {
                    self.isAuthenticated = true
                    self.isLoggedIn = false
                    self.didRegister = false
                    self.needsEmailVerification = true
                    
                    do {
                        try Auth.auth().signOut()
                    } catch {
                        print(error.localizedDescription)
                    }
                    
                    return
                }
                
                self.isAuthenticated = true
                self.needsEmailVerification = false
                
                self.loadCurrentUserProfile {
                    self.syncFirebaseAuthEmailIfNeeded {
                        self.applyNavigationStateAfterUserLoad()
                    }
                }
            }
        }
    }
    
    // MARK: - Login
    
    func login() {
        errorMessage = nil
        needsEmailVerification = false
        
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanEmail.isEmpty,
              !cleanPassword.isEmpty else {
            errorMessage = "Bitte fülle alle Felder aus."
            return
        }
        
        guard isValidEmail(cleanEmail) else {
            errorMessage = "Bitte gib eine gültige E-Mail-Adresse ein."
            return
        }
        
        isLoading = true
        
        Auth.auth().signIn(withEmail: cleanEmail, password: cleanPassword) { [weak self] result, error in
            guard let self else { return }
            
            if let error = error {
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.errorMessage = self.readableAuthError(error)
                }
                return
            }
            
            guard let user = result?.user else {
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.errorMessage = "Login fehlgeschlagen. Bitte versuche es erneut."
                }
                return
            }
            
            user.reload { [weak self] reloadError in
                guard let self else { return }
                
                DispatchQueue.main.async {
                    if let reloadError = reloadError {
                        self.isLoading = false
                        self.errorMessage = self.readableAuthError(reloadError)
                        return
                    }
                    
                    guard let refreshedUser = Auth.auth().currentUser else {
                        self.isLoading = false
                        self.errorMessage = "Login fehlgeschlagen. Bitte versuche es erneut."
                        return
                    }
                    
                    guard refreshedUser.isEmailVerified else {
                        self.isLoading = false
                        self.isAuthenticated = true
                        self.isLoggedIn = false
                        self.didRegister = false
                        self.needsEmailVerification = true
                        self.errorMessage = "Bitte bestätige zuerst deine E-Mail-Adresse."
                        
                        do {
                            try Auth.auth().signOut()
                        } catch {
                            print(error.localizedDescription)
                        }
                        
                        return
                    }
                    
                    self.isAuthenticated = true
                    self.needsEmailVerification = false
                    
                    self.loadCurrentUserProfile {
                        self.syncFirebaseAuthEmailIfNeeded {
                            self.isLoading = false
                            self.applyNavigationStateAfterUserLoad()
                            print("Firebase Login erfolgreich für: \(cleanEmail)")
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Registrierung
    
    func register() {
        errorMessage = nil
        needsEmailVerification = false
        verificationEmailSent = false
        
        let cleanName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty,
              !cleanEmail.isEmpty,
              !cleanPassword.isEmpty else {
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
        
        Auth.auth().createUser(withEmail: cleanEmail, password: cleanPassword) { [weak self] result, error in
            guard let self else { return }
            
            if let error = error {
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.errorMessage = self.readableAuthError(error)
                }
                return
            }
            
            guard let user = result?.user else {
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.errorMessage = "Registrierung fehlgeschlagen. Bitte versuche es erneut."
                }
                return
            }
            
            self.userService.createUserDocument(
                fullName: cleanName,
                email: cleanEmail,
                accountType: "undecided",
                businessUserRole: "admin",
                birthDate: self.birthDate,
                preferredNotificationHour: self.preferredNotificationHour
            ) { [weak self] userDocumentError in
                guard let self else { return }
                
                if let userDocumentError = userDocumentError {
                    DispatchQueue.main.async {
                        self.isLoading = false
                        self.errorMessage = userDocumentError.localizedDescription
                    }
                    return
                }
                
                user.sendEmailVerification { [weak self] verificationError in
                    guard let self else { return }
                    
                    DispatchQueue.main.async {
                        self.isLoading = false
                        
                        if let verificationError = verificationError {
                            self.errorMessage = self.readableAuthError(verificationError)
                            return
                        }
                        
                        self.didRegister = false
                        self.isAuthenticated = false
                        self.isLoggedIn = false
                        self.needsEmailVerification = true
                        self.verificationEmailSent = true
                        self.businessId = nil
                        
                        self.accountType = .undecided
                        self.businessUserRole = .admin
                        self.isBusinessUpgradeFlow = false
                        
                        do {
                            try Auth.auth().signOut()
                        } catch {
                            print(error.localizedDescription)
                        }
                        
                        print("Registrierung erfolgreich. Bestätigungsmail wurde an \(cleanEmail) gesendet.")
                    }
                }
            }
        }
    }
    
    // MARK: - Bestätigungsmail erneut senden
    
    func resendVerificationEmail(completion: ((Bool, String?) -> Void)? = nil) {
        errorMessage = nil
        
        guard let user = Auth.auth().currentUser else {
            completion?(false, "Bitte logge dich erneut ein, um die Bestätigungsmail neu zu senden.")
            return
        }
        
        isLoading = true
        
        user.sendEmailVerification { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    let message = self.readableAuthError(error)
                    self.errorMessage = message
                    completion?(false, message)
                    return
                }
                
                self.verificationEmailSent = true
                completion?(true, nil)
            }
        }
    }
    
    // MARK: - Firestore User laden
    
    func loadCurrentUserProfile(completion: (() -> Void)? = nil) {
        userService.fetchCurrentUser { [weak self] result in
            guard let self else { return }
            
            DispatchQueue.main.async {
                switch result {
                case .success(let userProfile):
                    self.fullName = userProfile.fullName
                    self.email = userProfile.email
                    self.phoneNumber = userProfile.phoneNumber
                    
                    let loadedAccountType = AccountType(rawValue: userProfile.accountType) ?? .undecided
                    let loadedBusinessRole = BusinessUserRole(rawValue: userProfile.businessUserRole) ?? .admin
                    let loadedBusinessId = userProfile.businessId?
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    self.accountType = loadedAccountType
                    self.businessUserRole = loadedBusinessRole
                    self.businessId = (loadedBusinessId?.isEmpty ?? true) ? nil : loadedBusinessId
                    
                    if let base64 = userProfile.profileImageBase64,
                       let imageData = Data(base64Encoded: base64) {
                        self.profileImageData = imageData
                    } else {
                        self.profileImageData = nil
                    }
                    
                    if self.accountType == .employee {
                        let cleanBusinessId = self.businessId?
                            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                        
                        guard !cleanBusinessId.isEmpty else {
                            self.forceCustomerAccountAfterEmployeeRemoval(completion: completion)
                            return
                        }
                        
                        self.userService.validateEmployeeMembership(
                            businessId: cleanBusinessId
                        ) { isStillActiveEmployee in
                            DispatchQueue.main.async {
                                if isStillActiveEmployee {
                                    print("User-Profil geladen: \(userProfile.email), aktiver Mitarbeiter, businessId: \(cleanBusinessId)")
                                    completion?()
                                } else {
                                    self.forceCustomerAccountAfterEmployeeRemoval(completion: completion)
                                }
                            }
                        }
                        
                        return
                    }
                    
                    if self.accountType == .customer {
                        self.businessUserRole = .admin
                        self.businessId = nil
                    }
                    
                    print("User-Profil geladen: \(userProfile.email), Rolle: \(self.accountType.rawValue), businessId: \(self.businessId ?? "nil")")
                    
                case .failure(let error):
                    print("User-Profil konnte nicht geladen werden: \(error.localizedDescription)")
                }
                
                completion?()
            }
        }
    }
    
    // MARK: - Profil aktualisieren
    
    func updateProfile(
        fullName: String,
        phoneNumber: String,
        profileImageData: Data?,
        completion: @escaping (Bool, String?) -> Void
    ) {
        errorMessage = nil
        
        let cleanName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPhone = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty else {
            completion(false, "Bitte gib deinen Namen ein.")
            return
        }
        
        isLoading = true
        
        userService.updateUserProfile(
            fullName: cleanName,
            phoneNumber: cleanPhone,
            profileImageData: profileImageData
        ) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    completion(false, error.localizedDescription)
                    return
                }
                
                self.fullName = cleanName
                self.phoneNumber = cleanPhone
                self.profileImageData = profileImageData
                
                completion(true, nil)
            }
        }
    }
    
    // MARK: - E-Mail ändern
    
    func updateEmail(
        newEmail: String,
        currentPassword: String,
        completion: @escaping (Bool, String?) -> Void
    ) {
        errorMessage = nil
        pendingEmailChangeMessage = nil
        
        let cleanEmail = newEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = currentPassword.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard isValidEmail(cleanEmail) else {
            completion(false, "Bitte gib eine gültige E-Mail-Adresse ein.")
            return
        }
        
        guard !cleanPassword.isEmpty else {
            completion(false, "Bitte gib dein aktuelles Passwort ein, um die E-Mail zu ändern.")
            return
        }
        
        guard let user = Auth.auth().currentUser,
              let currentEmail = user.email else {
            completion(false, "Aktueller User konnte nicht gefunden werden.")
            return
        }
        
        if currentEmail.lowercased() == cleanEmail.lowercased() {
            completion(false, "Diese E-Mail-Adresse ist bereits deine aktuelle E-Mail.")
            return
        }
        
        isLoading = true
        
        let credential = EmailAuthProvider.credential(
            withEmail: currentEmail,
            password: cleanPassword
        )
        
        user.reauthenticate(with: credential) { [weak self] _, reauthError in
            guard let self else { return }
            
            if let reauthError = reauthError {
                DispatchQueue.main.async {
                    self.isLoading = false
                    completion(false, self.readableAuthError(reauthError))
                }
                return
            }
            
            user.sendEmailVerification(beforeUpdatingEmail: cleanEmail) { [weak self] updateError in
                guard let self else { return }
                
                DispatchQueue.main.async {
                    self.isLoading = false
                    
                    if let updateError = updateError {
                        completion(false, self.readableAuthError(updateError))
                        return
                    }
                    
                    self.pendingEmailChangeMessage = "Wir haben dir eine Bestätigungsmail an \(cleanEmail) gesendet. Deine E-Mail wird erst geändert, wenn du den Link bestätigst."
                    completion(true, self.pendingEmailChangeMessage)
                }
            }
        }
    }
    
    // MARK: - Firebase Auth E-Mail mit Firestore synchronisieren
    
    func syncFirebaseAuthEmailIfNeeded(completion: (() -> Void)? = nil) {
        guard let authEmail = Auth.auth().currentUser?.email else {
            completion?()
            return
        }
        
        let cleanAuthEmail = authEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLocalEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanAuthEmail.isEmpty,
              cleanAuthEmail.lowercased() != cleanLocalEmail.lowercased() else {
            completion?()
            return
        }
        
        userService.updateEmailInFirestore(email: cleanAuthEmail) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    print("E-Mail Sync Fehler: \(error.localizedDescription)")
                } else {
                    self?.email = cleanAuthEmail
                    print("Firestore E-Mail mit Firebase Auth synchronisiert: \(cleanAuthEmail)")
                }
                
                completion?()
            }
        }
    }
    
    // MARK: - E-Mail nach App-Rückkehr prüfen
    
    func refreshCurrentUserAndSyncEmail(completion: ((Bool) -> Void)? = nil) {
        guard let user = Auth.auth().currentUser else {
            completion?(false)
            return
        }
        
        user.reload { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                if let error = error {
                    print("Firebase User Reload Fehler: \(error.localizedDescription)")
                    completion?(false)
                    return
                }
                
                self.syncFirebaseAuthEmailIfNeeded {
                    self.loadCurrentUserProfile {
                        self.applyNavigationStateAfterUserLoad()
                        completion?(true)
                    }
                }
            }
        }
    }
    
    // MARK: - Passwort ändern
    
    func changePassword(
        currentPassword: String,
        newPassword: String,
        confirmPassword: String,
        completion: @escaping (Bool, String?) -> Void
    ) {
        errorMessage = nil
        
        let cleanCurrent = currentPassword.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNew = newPassword.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanConfirm = confirmPassword.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanCurrent.isEmpty else {
            completion(false, "Bitte gib dein aktuelles Passwort ein.")
            return
        }
        
        guard cleanNew.count >= 6 else {
            completion(false, "Das neue Passwort muss mindestens 6 Zeichen haben.")
            return
        }
        
        guard cleanNew == cleanConfirm else {
            completion(false, "Die neuen Passwörter stimmen nicht überein.")
            return
        }
        
        guard let user = Auth.auth().currentUser,
              let currentEmail = user.email else {
            completion(false, "Aktueller User konnte nicht gefunden werden.")
            return
        }
        
        isLoading = true
        
        let credential = EmailAuthProvider.credential(
            withEmail: currentEmail,
            password: cleanCurrent
        )
        
        user.reauthenticate(with: credential) { [weak self] _, reauthError in
            guard let self else { return }
            
            if let reauthError = reauthError {
                DispatchQueue.main.async {
                    self.isLoading = false
                    completion(false, self.readableAuthError(reauthError))
                }
                return
            }
            
            user.updatePassword(to: cleanNew) { updateError in
                DispatchQueue.main.async {
                    self.isLoading = false
                    
                    if let updateError = updateError {
                        completion(false, self.readableAuthError(updateError))
                        return
                    }
                    
                    completion(true, nil)
                }
            }
        }
    }
    
    // MARK: - Geschäft registrieren aus bestehendem Account
    
    func startBusinessRegistrationFromExistingAccount() {
        isLoading = true
        errorMessage = nil
        
        userService.updateAccountType(
            accountType: "business",
            businessUserRole: "admin"
        ) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                
                self.isBusinessUpgradeFlow = true
                self.didRegister = false
                self.accountType = .business
                self.businessUserRole = .admin
                self.businessId = nil
                self.isLoggedIn = false
                self.isAuthenticated = true
                
                print("Bestehender Kunde startet Geschäftsregistrierung.")
            }
        }
    }
    
    // MARK: - Business-Upgrade abbrechen
    
    func cancelBusinessUpgradeFlow() {
        isLoading = true
        errorMessage = nil
        
        userService.updateAccountType(
            accountType: "customer",
            businessUserRole: "admin"
        ) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                
                self.isBusinessUpgradeFlow = false
                self.didRegister = false
                self.accountType = .customer
                self.businessUserRole = .admin
                self.businessId = nil
                self.isLoggedIn = true
                self.isAuthenticated = true
                
                print("Geschäftsregistrierung abgebrochen. Zurück zum Profil.")
            }
        }
    }
    
    // MARK: - Mitarbeiter-Modus
    
    func switchToEmployeeAccount() {
        isLoading = true
        errorMessage = nil
        
        userService.updateAccountType(
            accountType: "employee",
            businessUserRole: "employee"
        ) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                
                self.accountType = .employee
                self.businessUserRole = .employee
                self.applyNavigationStateAfterUserLoad()
                
                print("Mitarbeiter-Modus aktiviert.")
            }
        }
    }
    
    func switchToBusinessAdminAccount() {
        isLoading = true
        errorMessage = nil
        
        userService.updateAccountType(
            accountType: "business",
            businessUserRole: "admin"
        ) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                
                self.accountType = .business
                self.businessUserRole = .admin
                self.applyNavigationStateAfterUserLoad()
                
                print("Business-Admin-Modus aktiviert.")
            }
        }
    }
    
    // MARK: - Account-Auswahl
    
    func finishAsCustomer() {
        isLoading = true
        errorMessage = nil
        
        userService.updateAccountType(
            accountType: "customer",
            businessUserRole: "admin"
        ) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                
                self.accountType = .customer
                self.businessUserRole = .admin
                self.businessId = nil
                self.isBusinessUpgradeFlow = false
                self.didRegister = false
                self.isAuthenticated = true
                self.isLoggedIn = true
                
                print("Account-Auswahl gespeichert: customer")
            }
        }
    }
    
    func startBusinessOnboardingAfterSelection() {
        isLoading = true
        errorMessage = nil
        
        userService.updateAccountType(
            accountType: "business",
            businessUserRole: "admin"
        ) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                
                self.accountType = .business
                self.businessUserRole = .admin
                self.businessId = nil
                self.isBusinessUpgradeFlow = false
                self.didRegister = false
                self.isAuthenticated = true
                self.isLoggedIn = false
                
                print("Account-Auswahl gespeichert: business, Onboarding erforderlich")
            }
        }
    }
    
    // MARK: - Business Onboarding Abschluss später
    
    func markBusinessOnboardingCompleted(businessId: String) {
        let cleanBusinessId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanBusinessId.isEmpty else { return }
        
        self.businessId = cleanBusinessId
        
        userService.updateBusinessId(businessId: cleanBusinessId) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                
                self.isBusinessUpgradeFlow = false
                self.didRegister = false
                self.isAuthenticated = true
                self.isLoggedIn = true
                self.applyNavigationStateAfterUserLoad()
            }
        }
    }
    
    // MARK: - Logout
    
    func logout() {
        do {
            try Auth.auth().signOut()
        } catch {
            print(error.localizedDescription)
        }
        
        accountType = .undecided
        businessUserRole = .admin
        businessId = nil
        isAuthenticated = false
        didRegister = false
        isBusinessUpgradeFlow = false
        isLoggedIn = false
        needsEmailVerification = false
        verificationEmailSent = false
        
        email = ""
        password = ""
        confirmPassword = ""
        fullName = ""
        phoneNumber = ""
        profileImageData = nil
        otpCode = Array(repeating: "", count: 6)
        errorMessage = nil
        isLoading = false
        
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
        errorMessage = nil
        
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanEmail.isEmpty else {
            errorMessage = "Bitte gib deine E-Mail-Adresse ein."
            return
        }
        
        guard isValidEmail(cleanEmail) else {
            errorMessage = "Bitte gib eine gültige E-Mail-Adresse ein."
            return
        }
        
        isLoading = true
        
        Auth.auth().sendPasswordReset(withEmail: cleanEmail) { [weak self] error in
            guard let self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = self.readableAuthError(error)
                    return
                }
                
                print("Passwort-Reset E-Mail wurde an \(cleanEmail) gesendet.")
            }
        }
    }
    
    // MARK: - Validation
    
    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        
        return value.range(
            of: pattern,
            options: .regularExpression
        ) != nil
    }
    
    private func readableAuthError(_ error: Error) -> String {
        let nsError = error as NSError
        
        guard let errorCode = AuthErrorCode(rawValue: nsError.code) else {
            return error.localizedDescription
        }
        
        switch errorCode {
        case .invalidEmail:
            return "Diese E-Mail-Adresse ist ungültig."
        case .emailAlreadyInUse:
            return "Diese E-Mail-Adresse wird bereits verwendet."
        case .weakPassword:
            return "Das Passwort ist zu schwach. Bitte nutze mindestens 6 Zeichen."
        case .wrongPassword:
            return "E-Mail oder Passwort ist falsch."
        case .userNotFound:
            return "E-Mail oder Passwort ist falsch."
        case .invalidCredential:
            return "E-Mail oder Passwort ist falsch."
        case .networkError:
            return "Netzwerkfehler. Bitte prüfe deine Internetverbindung."
        case .tooManyRequests:
            return "Zu viele Versuche. Bitte warte kurz und versuche es erneut."
        case .requiresRecentLogin:
            return "Bitte melde dich erneut an und versuche es nochmal."
        default:
            return "Die Aktion konnte nicht durchgeführt werden. Bitte prüfe deine Eingaben."
        }
    }
}
