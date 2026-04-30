import SwiftUI
import Combine

class AuthViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var fullName = ""
    @Published var phoneNumber = ""
    
    @Published var otpCode: [String] = Array(repeating: "", count: 6)
    
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var isAuthenticated = false
    
    func login() {
        guard !email.isEmpty && !password.isEmpty else {
            self.errorMessage = "Bitte fülle alle Felder aus."
            return
        }
        
        isLoading = true
        // Simulierter Login-Prozess
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.isLoading = false
            self.isAuthenticated = true // Dies triggert den Wechsel
            print("Login erfolgreich für: \(self.email)")
        }
    }
    
    func register() {
        guard !fullName.isEmpty && !email.isEmpty else {
            self.errorMessage = "Bitte alle Daten angeben."
            return
        }
        print("Registrierung gestartet für \(fullName)")
    }
    
    func sendResetCode() {
        print("Code an \(email) gesendet.")
    }
}
