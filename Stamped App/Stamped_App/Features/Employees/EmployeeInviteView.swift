import SwiftUI

struct EmployeeInviteView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @Binding var showInviteView: Bool
    
    @State private var email = ""
    @State private var goToSuccess = false
    
    @State private var isSending = false
    @State private var errorMessage: String? = nil
    
    private let employeeService = BusinessEmployeeService()
    
    private let fixedRole = "Mitarbeiter"
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var businessName: String {
        let cleanName = businessStore.profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleanName.isEmpty ? "Geschäft" : cleanName
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Mitarbeiter einladen")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                        
                        Text("Gib die E-Mail eines bestehenden Stamped-Accounts ein. Die Einladung erscheint direkt in den Mitteilungen des Nutzers.")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                            .lineSpacing(4)
                    }
                    .padding(.top, 24)
                    
                    inputCard
                    
                    if let errorMessage {
                        errorBox(errorMessage)
                    }
                    
                    Button(action: sendInvite) {
                        HStack(spacing: 10) {
                            if isSending {
                                ProgressView()
                                    .tint(.white)
                                    .scaleEffect(0.85)
                                
                                Text("Wird gesendet...")
                            } else {
                                Text("Einladung senden")
                                Image(systemName: "paperplane")
                            }
                        }
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(canSend && !isSending ? brandBrown : Color.gray.opacity(0.35))
                        .cornerRadius(14)
                        .shadow(color: canSend && !isSending ? brandBrown.opacity(0.25) : .clear, radius: 14, x: 0, y: 8)
                    }
                    .disabled(!canSend || isSending)
                    
                    infoBox
                    
                    Spacer(minLength: 50)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $goToSuccess) {
            EmployeeInviteSuccessView(
                showInviteView: $showInviteView,
                invitedEmail: email
            )
            .environmentObject(businessStore)
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: {
                showInviteView = false
            }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Mitarbeiter einladen")
                .font(.system(size: 20, weight: .semibold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
        .padding(.horizontal, 24)
        .padding(.top, 18)
        .padding(.bottom, 18)
    }
    
    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 10) {
                Text("E-MAIL-ADRESSE")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(1.2)
                    .foregroundColor(.gray)
                
                TextField("beispiel@firma.de", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 17))
                    .padding(.vertical, 10)
                    .disabled(isSending)
                
                Divider()
            }
            
            VStack(alignment: .leading, spacing: 10) {
                Text("ROLLE")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(1.2)
                    .foregroundColor(.gray)
                
                HStack {
                    Text(fixedRole)
                        .font(.system(size: 17))
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Image(systemName: "lock.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(brandBrown.opacity(0.75))
                }
                .padding(.vertical, 10)
                
                Divider()
            }
        }
        .padding(26)
        .background(Color.white)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(brandBrown.opacity(0.85), lineWidth: 1)
        )
        .cornerRadius(14)
    }
    
    private var infoBox: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(brandBrown)
            
            Text("Es wird keine E-Mail verschickt. Die Einladung wird beim Nutzer direkt unter Mitteilungen angezeigt. Nach Annahme wird der Account automatisch zu einem Mitarbeiter-Account für dieses Geschäft.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(3)
        }
        .padding(16)
        .background(brandBrown.opacity(0.08))
        .cornerRadius(14)
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)
                .padding(.top, 1)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.red)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
    
    private var canSend: Bool {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return cleanEmail.contains("@") &&
        cleanEmail.contains(".") &&
        !fixedRole.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func sendInvite() {
        errorMessage = nil
        isSending = true
        
        employeeService.createInvitation(
            businessId: authVM.businessId,
            businessName: businessName,
            email: email,
            role: fixedRole
        ) { result in
            DispatchQueue.main.async {
                isSending = false
                
                switch result {
                case .success:
                    goToSuccess = true
                    
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}
