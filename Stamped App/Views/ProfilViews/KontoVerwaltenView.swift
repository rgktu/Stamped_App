import SwiftUI
import PhotosUI
import UIKit

struct KontoVerwaltenView: View {
    @Environment(\.dismiss) private var dismiss
    
    @AppStorage("user_name") private var storedName = "Max Mustermann"
    @AppStorage("user_email") private var storedEmail = "max.mustermann@example.com"
    @AppStorage("user_phone") private var storedPhone = ""
    @AppStorage("profile_image_data") private var storedProfileImageData: Data?
    
    @State private var name = ""
    @State private var email = ""
    @State private var phone = ""
    
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var profileImageData: Data?
    
    @State private var showSavedAlert = false
    @State private var showValidationAlert = false
    @State private var validationMessage = ""
    @State private var showPasswordSheet = false
    @State private var showRemoveImageAlert = false
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var hasProfileImage: Bool {
        profileImageData != nil
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    avatarSection
                    
                    personalDetailsSection
                    
                    securitySection
                    
                    saveButton
                    
                    Spacer(minLength: 120)
                }
                .padding(.horizontal, 20)
                .padding(.top, 22)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            loadCurrentData()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let compressedData = compressProfileImageData(data) {
                    await MainActor.run {
                        profileImageData = compressedData
                    }
                }
            }
        }
        .alert("Gespeichert", isPresented: $showSavedAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Deine Kontodaten wurden aktualisiert.")
        }
        .alert("Eingaben prüfen", isPresented: $showValidationAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(validationMessage)
        }
        .alert("Profilbild entfernen?", isPresented: $showRemoveImageAlert) {
            Button("Abbrechen", role: .cancel) { }
            
            Button("Entfernen", role: .destructive) {
                withAnimation(.spring()) {
                    profileImageData = nil
                    selectedPhotoItem = nil
                }
            }
        } message: {
            Text("Dein aktuelles Profilbild wird entfernt. Es wird erst endgültig gespeichert, wenn du die Änderungen speicherst.")
        }
        .sheet(isPresented: $showPasswordSheet) {
            PasswordChangeSheet()
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: {
                dismiss()
            }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundColor(.black)
                    .frame(width: 42, height: 42)
            }
            
            Spacer()
            
            Text("Konto verwalten")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Button("Speichern") {
                saveChanges()
            }
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(activeColor)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .background(Color.white)
    }
    
    // MARK: - Avatar
    
    private var avatarSection: some View {
        VStack(spacing: 14) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    profileImage
                    
                    Circle()
                        .fill(activeColor)
                        .frame(width: 38, height: 38)
                        .overlay(
                            Image(systemName: "camera.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                        )
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 3)
                        )
                        .offset(x: -4, y: -4)
                }
            }
            .buttonStyle(.plain)
            
            Text("Profilbild anpassen")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(activeColor)
            
            Text("Dieses Bild wird direkt auf deiner Profilseite angezeigt.")
                .font(.system(size: 13))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            if hasProfileImage {
                Button(role: .destructive) {
                    showRemoveImageAlert = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "trash")
                        Text("Profilbild entfernen")
                    }
                    .font(.system(size: 13, weight: .semibold))
                }
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 6)
    }
    
    private var profileImage: some View {
        Group {
            if let profileImageData,
               let uiImage = UIImage(data: profileImageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle()
                    .fill(activeColor.opacity(0.16))
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 48, weight: .semibold))
                            .foregroundColor(activeColor.opacity(0.65))
                    )
            }
        }
        .frame(width: 118, height: 118)
        .clipShape(Circle())
        .overlay(
            Circle()
                .stroke(Color.white, lineWidth: 4)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 8)
    }
    
    // MARK: - Personal Details
    
    private var personalDetailsSection: some View {
        AccountSectionCard(title: "Persönliche Details", systemImage: "person.text.rectangle") {
            VStack(spacing: 0) {
                KontoEditField(
                    label: "Name",
                    icon: "person.fill",
                    placeholder: "Dein Name",
                    text: $name,
                    keyboardType: .default,
                    autocapitalization: .words
                )
                
                Divider().padding(.leading, 48)
                
                KontoEditField(
                    label: "E-Mail",
                    icon: "envelope.fill",
                    placeholder: "deine@email.de",
                    text: $email,
                    keyboardType: .emailAddress,
                    autocapitalization: .never
                )
                
                Divider().padding(.leading, 48)
                
                KontoEditField(
                    label: "Telefon",
                    icon: "phone.fill",
                    placeholder: "Optional",
                    text: $phone,
                    keyboardType: .phonePad,
                    autocapitalization: .never
                )
            }
        }
    }
    
    // MARK: - Security
    
    private var securitySection: some View {
        AccountSectionCard(title: "Sicherheit", systemImage: "lock.fill") {
            Button(action: {
                showPasswordSheet = true
            }) {
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(activeColor.opacity(0.12))
                        .frame(width: 38, height: 38)
                        .overlay(
                            Image(systemName: "key.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(activeColor)
                        )
                    
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Passwort ändern")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        Text("Frontend-Vorschau für spätere Backend-Anbindung")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.gray.opacity(0.45))
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
    }
    
    // MARK: - Save Button
    
    private var saveButton: some View {
        Button(action: {
            saveChanges()
        }) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                Text("Änderungen speichern")
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(activeColor)
            .cornerRadius(18)
            .shadow(color: activeColor.opacity(0.22), radius: 12, x: 0, y: 6)
        }
    }
    
    // MARK: - Functions
    
    private func loadCurrentData() {
        name = storedName
        email = storedEmail
        phone = storedPhone
        profileImageData = storedProfileImageData
    }
    
    private func saveChanges() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty else {
            validationMessage = "Bitte gib mindestens deinen Namen ein."
            showValidationAlert = true
            return
        }
        
        guard !cleanEmail.isEmpty else {
            validationMessage = "Bitte gib deine E-Mail-Adresse ein."
            showValidationAlert = true
            return
        }
        
        guard isValidEmail(cleanEmail) else {
            validationMessage = "Bitte gib eine gültige E-Mail-Adresse ein."
            showValidationAlert = true
            return
        }
        
        storedName = cleanName
        storedEmail = cleanEmail
        storedPhone = cleanPhone
        storedProfileImageData = profileImageData
        
        showSavedAlert = true
    }
    
    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }
    
    private func compressProfileImageData(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else {
            return nil
        }
        
        let normalizedImage = image.normalizedForAppStorage()
        let side = min(normalizedImage.size.width, normalizedImage.size.height)
        
        let cropRect = CGRect(
            x: (normalizedImage.size.width - side) / 2,
            y: (normalizedImage.size.height - side) / 2,
            width: side,
            height: side
        )
        
        guard let cgImage = normalizedImage.cgImage,
              let croppedCGImage = cgImage.cropping(to: cropRect) else {
            return normalizedImage.jpegData(compressionQuality: 0.78)
        }
        
        let croppedImage = UIImage(cgImage: croppedCGImage)
        let targetSize = CGSize(width: 700, height: 700)
        
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resizedImage = renderer.image { _ in
            croppedImage.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        
        return resizedImage.jpegData(compressionQuality: 0.78)
    }
}

// MARK: - Konto Edit Field

struct KontoEditField: View {
    let label: String
    let icon: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var autocapitalization: TextInputAutocapitalization = .words
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12)
                .fill(activeColor.opacity(0.10))
                .frame(width: 38, height: 38)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(activeColor)
                )
            
            VStack(alignment: .leading, spacing: 5) {
                Text(label.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                    .foregroundColor(.gray)
                
                TextField(placeholder, text: $text)
                    .font(.system(size: 16, weight: .medium))
                    .keyboardType(keyboardType)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(autocapitalization)
            }
        }
        .padding(.vertical, 14)
    }
}

// MARK: - Section Card

struct AccountSectionCard<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: Content
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 9) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(activeColor)
                
                Text(title)
                    .font(.system(size: 19, weight: .bold))
            }
            
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 6)
    }
}

// MARK: - Password Sheet

struct PasswordChangeSheet: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var oldPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var showSavedAlert = false
    @State private var showErrorAlert = false
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var canSave: Bool {
        !oldPassword.isEmpty &&
        !newPassword.isEmpty &&
        newPassword.count >= 6 &&
        newPassword == confirmPassword
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                VStack(spacing: 8) {
                    Image(systemName: "lock.rotation")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundColor(activeColor)
                    
                    Text("Passwort ändern")
                        .font(.system(size: 26, weight: .bold))
                    
                    Text("Diese Ansicht ist für das Frontend vorbereitet. Die echte Passwortänderung verbinden wir später mit dem Backend.")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .padding(.horizontal, 20)
                }
                .padding(.top, 26)
                
                VStack(spacing: 12) {
                    SecureField("Aktuelles Passwort", text: $oldPassword)
                        .kontoSecureStyle()
                    
                    SecureField("Neues Passwort", text: $newPassword)
                        .kontoSecureStyle()
                    
                    SecureField("Neues Passwort bestätigen", text: $confirmPassword)
                        .kontoSecureStyle()
                }
                .padding(.horizontal, 20)
                
                Button(action: {
                    if canSave {
                        showSavedAlert = true
                    } else {
                        showErrorAlert = true
                    }
                }) {
                    Text("Passwort speichern")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(canSave ? activeColor : Color.gray.opacity(0.35))
                        .cornerRadius(16)
                }
                .padding(.horizontal, 20)
                .disabled(!canSave)
                
                Spacer()
            }
            .background(Color(.systemGray6).opacity(0.55))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Schließen") {
                        dismiss()
                    }
                    .foregroundColor(activeColor)
                }
            }
            .alert("Passwort vorbereitet", isPresented: $showSavedAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Die UI funktioniert. Die echte Speicherung verbinden wir später mit dem Backend.")
            }
            .alert("Passwort prüfen", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Bitte fülle alle Felder aus. Das neue Passwort muss mindestens 6 Zeichen haben und beide Eingaben müssen übereinstimmen.")
            }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Secure Field Style

private extension View {
    func kontoSecureStyle() -> some View {
        self
            .font(.system(size: 16, weight: .medium))
            .padding(15)
            .background(Color.white)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.gray.opacity(0.18), lineWidth: 1)
            )
    }
}

// MARK: - Image Helper

private extension UIImage {
    func normalizedForAppStorage() -> UIImage {
        if imageOrientation == .up {
            return self
        }
        
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

// MARK: - Preview

struct KontoVerwaltenView_Previews: PreviewProvider {
    static var previews: some View {
        KontoVerwaltenView()
    }
}
