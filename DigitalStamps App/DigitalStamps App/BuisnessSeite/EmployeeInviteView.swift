import SwiftUI

struct EmployeeInviteView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    @Binding var showInviteView: Bool
    
    
    
    @State private var email = ""
    @State private var selectedRole = "Staff"
    @State private var showRolePicker = false
    @State private var goToSuccess = false
    
    
    
    private let roles = ["Staff", "Manager"]
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Mitarbeiter einladen")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                        
                        Text("Lade ein neues Teammitglied ein. Die Person erhält später per E-Mail einen Einladungslink und kann nach der Anmeldung Stempel vergeben.")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                            .lineSpacing(4)
                    }
                    .padding(.top, 24)
                    
                    inputCard
                    
                    Button(action: sendInvite) {
                        HStack(spacing: 10) {
                            Text("Einladung senden")
                            Image(systemName: "paperplane")
                        }
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(canSend ? brandBrown : Color.gray.opacity(0.35))
                        .cornerRadius(14)
                        .shadow(color: canSend ? brandBrown.opacity(0.25) : .clear, radius: 14, x: 0, y: 8)
                    }
                    .disabled(!canSend)
                    
                    infoBox
                    
                    Spacer(minLength: 50)
                }
                .padding(.horizontal, 24)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .confirmationDialog("Rolle auswählen", isPresented: $showRolePicker) {
            ForEach(roles, id: \.self) { role in
                Button(role) {
                    selectedRole = role
                }
            }
            
            Button("Abbrechen", role: .cancel) { }
        }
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
                
                Divider()
            }
            
            VStack(alignment: .leading, spacing: 10) {
                Text("ROLLE")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(1.2)
                    .foregroundColor(.gray)
                
                Button(action: {
                    showRolePicker = true
                }) {
                    HStack {
                        Text(selectedRole.isEmpty ? "Rolle auswählen" : selectedRole)
                            .font(.system(size: 17))
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Image(systemName: "chevron.down")
                            .foregroundColor(brandBrown)
                    }
                    .padding(.vertical, 10)
                }
                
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
            
            Text("Die Einladung wird als ausstehend gespeichert. Erst wenn der Mitarbeiter den Einladungslink bestätigt und sich anmeldet, wird er als aktiver Mitarbeiter gezählt.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(3)
        }
        .padding(16)
        .background(brandBrown.opacity(0.08))
        .cornerRadius(14)
    }
    
    private var canSend: Bool {
        email.trimmingCharacters(in: .whitespacesAndNewlines).contains("@") &&
        email.trimmingCharacters(in: .whitespacesAndNewlines).contains(".")
    }
    
    private func sendInvite() {
        businessStore.createEmployeeInvitation(email: email, role: selectedRole)
        goToSuccess = true
    }
}
