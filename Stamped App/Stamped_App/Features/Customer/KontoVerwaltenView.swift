import SwiftUI
import PhotosUI
import UIKit
import UserNotifications
import FirebaseFirestore
import FirebaseAuth

struct KontoVerwaltenView: View {
    @EnvironmentObject var vm: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var pushNotificationsEnabled = true
    
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var profileImageData: Data?
    
    @State private var showSavedAlert = false
    @State private var savedAlertTitle = "Gespeichert"
    @State private var savedAlertMessage = "Deine Kontodaten wurden in der Datenbank aktualisiert."
    @State private var shouldLogoutAfterEmailChange = false
    
    @State private var showValidationAlert = false
    @State private var validationMessage = ""
    @State private var showPasswordSheet = false
    @State private var showEmailPasswordSheet = false
    @State private var showRemoveImageAlert = false
    
    @State private var pendingEmail = ""
    @State private var emailChangePassword = ""
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var hasProfileImage: Bool {
        profileImageData != nil
    }
    
    private var didEmailChange: Bool {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() !=
        vm.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    avatarSection
                    
                    personalDetailsSection
                    
                    securitySection
                    
                    notificationsSection
                    
                    if let errorMessage = vm.errorMessage {
                        errorBox(errorMessage)
                    }
                    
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
            refreshAndLoadCurrentData()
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
        .alert(savedAlertTitle, isPresented: $showSavedAlert) {
            Button("OK", role: .cancel) {
                handleSavedAlertOK()
            }
        } message: {
            Text(savedAlertMessage)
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
                .environmentObject(vm)
        }
        .sheet(isPresented: $showEmailPasswordSheet) {
            emailPasswordConfirmationSheet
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
            .disabled(vm.isLoading)
            
            Spacer()
            
            Text("Konto verwalten")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Button("Speichern") {
                saveChanges()
            }
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(vm.isLoading ? .gray : activeColor)
            .disabled(vm.isLoading)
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
            .disabled(vm.isLoading)
            
            Text("Profilbild anpassen")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(activeColor)
            
            Text("Dieses Bild wird in Firestore gespeichert und auf deiner Profilseite angezeigt.")
                .font(.system(size: 13))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18)
            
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
                .disabled(vm.isLoading)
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
                    autocapitalization: .words,
                    isDisabled: vm.isLoading
                )
                
                Divider().padding(.leading, 48)
                
                KontoEditField(
                    label: "E-Mail",
                    icon: "envelope.fill",
                    placeholder: "deine@email.de",
                    text: $email,
                    keyboardType: .emailAddress,
                    autocapitalization: .never,
                    isDisabled: vm.isLoading
                )
                
                if didEmailChange {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(activeColor)
                            .font(.system(size: 13, weight: .semibold))
                            .padding(.top, 1)
                        
                        Text("Für das Ändern deiner E-Mail musst du gleich dein aktuelles Passwort bestätigen. Danach erhältst du eine Bestätigungsmail an die neue Adresse.")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .lineSpacing(2)
                        
                        Spacer()
                    }
                    .padding(.top, 10)
                    .padding(.leading, 52)
                }
                
                Divider().padding(.leading, 48)
                
                KontoEditField(
                    label: "Telefon",
                    icon: "phone.fill",
                    placeholder: "Optional",
                    text: $phone,
                    keyboardType: .phonePad,
                    autocapitalization: .never,
                    isDisabled: vm.isLoading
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
                        
                        Text("Wird direkt in Firebase Authentication geändert")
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
            .disabled(vm.isLoading)
        }
    }
    

    // MARK: - Notifications
    
    private var notificationsSection: some View {
        AccountSectionCard(title: "Benachrichtigungen", systemImage: "bell.badge.fill") {
            VStack(alignment: .leading, spacing: 14) {
                Toggle(isOn: $pushNotificationsEnabled) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Push-Benachrichtigungen")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        Text("Angebote und wichtige Updates erhalten")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                    }
                }
                .tint(activeColor)
                .onChange(of: pushNotificationsEnabled) { _, newValue in
                    savePushNotificationSetting(enabled: newValue)
                    
                    if newValue {
                        UNUserNotificationCenter.current()
                            .requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
                                if let error {
                                    print("❌ Push Berechtigung Fehler:", error.localizedDescription)
                                }
                                
                                DispatchQueue.main.async {
                                    if granted {
                                        UIApplication.shared.registerForRemoteNotifications()
                                    } else {
                                        pushNotificationsEnabled = false
                                        savePushNotificationSetting(enabled: false)
                                    }
                                }
                            }
                    } else {
                        UIApplication.shared.unregisterForRemoteNotifications()
                    }
                }
                
                Text("Du kannst Push-Mitteilungen jederzeit wieder aktivieren oder deaktivieren.")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                    .lineSpacing(2)
            }
        }
    }
    
    // MARK: - Save Button
    
    private var saveButton: some View {
        Button(action: {
            saveChanges()
        }) {
            HStack(spacing: 10) {
                if vm.isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Änderungen speichern")
                }
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(vm.isLoading ? Color.gray.opacity(0.45) : activeColor)
            .cornerRadius(18)
            .shadow(color: vm.isLoading ? .clear : activeColor.opacity(0.22), radius: 12, x: 0, y: 6)
        }
        .disabled(vm.isLoading)
    }
    
    // MARK: - Email Password Sheet
    
    private var emailPasswordConfirmationSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Image(systemName: "envelope.badge.shield.half.filled")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundColor(activeColor)
                    
                    Text("E-Mail ändern")
                        .font(.system(size: 26, weight: .bold))
                    
                    Text("Bitte gib dein aktuelles Passwort ein. Danach senden wir eine Bestätigungsmail an deine neue E-Mail-Adresse. Die Änderung wird erst aktiv, nachdem du den Link bestätigst.")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .padding(.horizontal, 20)
                }
                .padding(.top, 30)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("NEUE E-MAIL")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.gray)
                        .tracking(1.1)
                    
                    Text(pendingEmail)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(15)
                        .background(Color.white)
                        .cornerRadius(14)
                }
                .padding(.horizontal, 20)
                
                SecureField("Aktuelles Passwort", text: $emailChangePassword)
                    .kontoSecureStyle()
                    .padding(.horizontal, 20)
                
                if let errorMessage = vm.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
                
                Button(action: {
                    confirmEmailChange()
                }) {
                    HStack {
                        if vm.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Bestätigungsmail senden")
                        }
                    }
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(vm.isLoading ? Color.gray.opacity(0.35) : activeColor)
                    .cornerRadius(16)
                }
                .padding(.horizontal, 20)
                .disabled(vm.isLoading)
                
                Spacer()
            }
            .background(Color(.systemGray6).opacity(0.55))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Schließen") {
                        emailChangePassword = ""
                        showEmailPasswordSheet = false
                        email = vm.email
                    }
                    .foregroundColor(activeColor)
                    .disabled(vm.isLoading)
                }
            }
        }
        .presentationDetents([.medium, .large])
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
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(13)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
    
    // MARK: - Functions
    
    private func refreshAndLoadCurrentData() {
        name = vm.fullName
        email = vm.email
        phone = vm.phoneNumber
        profileImageData = vm.profileImageData
        loadPushNotificationSetting()
        
        vm.refreshCurrentUserAndSyncEmail { _ in
            name = vm.fullName
            email = vm.email
            phone = vm.phoneNumber
            profileImageData = vm.profileImageData
            loadPushNotificationSetting()
        }
    }
    
    private func loadCurrentData() {
        name = vm.fullName
        email = vm.email
        phone = vm.phoneNumber
        profileImageData = vm.profileImageData
        
        vm.loadCurrentUserProfile {
            name = vm.fullName
            email = vm.email
            phone = vm.phoneNumber
            profileImageData = vm.profileImageData
        }
    }
    
    private func saveChanges() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        
        vm.errorMessage = nil
        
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
        
        vm.updateProfile(
            fullName: cleanName,
            phoneNumber: cleanPhone,
            profileImageData: profileImageData
        ) { success, message in
            if success {
                if didEmailChange {
                    pendingEmail = cleanEmail
                    emailChangePassword = ""
                    showEmailPasswordSheet = true
                } else {
                    shouldLogoutAfterEmailChange = false
                    savedAlertTitle = "Gespeichert"
                    savedAlertMessage = "Deine Kontodaten wurden in der Datenbank aktualisiert."
                    showSavedAlert = true
                }
            } else {
                validationMessage = message ?? "Die Änderungen konnten nicht gespeichert werden."
                showValidationAlert = true
            }
        }
    }
    
    private func confirmEmailChange() {
        let cleanPassword = emailChangePassword.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanPassword.isEmpty else {
            vm.errorMessage = "Bitte gib dein aktuelles Passwort ein."
            return
        }
        
        vm.updateEmail(
            newEmail: pendingEmail,
            currentPassword: cleanPassword
        ) { success, message in
            if success {
                let requestedEmail = pendingEmail
                
                emailChangePassword = ""
                showEmailPasswordSheet = false
                
                email = vm.email
                
                shouldLogoutAfterEmailChange = true
                savedAlertTitle = "Bestätigungsmail gesendet"
                savedAlertMessage = message ?? "Wir haben dir eine Bestätigungsmail an \(requestedEmail) gesendet. Bitte bestätige den Link in der E-Mail. Danach musst du dich erneut einloggen."
                showSavedAlert = true
            } else {
                vm.errorMessage = message ?? "Die E-Mail konnte nicht geändert werden."
            }
        }
    }
    

    private func savePushNotificationSetting(enabled: Bool) {
        guard let uid = Auth.auth().currentUser?.uid else {
            return
        }
        
        Firestore.firestore()
            .collection("users")
            .document(uid)
            .setData([
                "pushNotifications": enabled,
                "updatedAt": Timestamp(date: Date())
            ], merge: true) { error in
                if let error {
                    print("❌ Push Einstellung konnte nicht gespeichert werden:", error.localizedDescription)
                } else {
                    print("✅ Push Einstellung gespeichert: \(enabled)")
                }
            }
    }
    
    private func loadPushNotificationSetting() {
        guard let uid = Auth.auth().currentUser?.uid else {
            return
        }
        
        Firestore.firestore()
            .collection("users")
            .document(uid)
            .getDocument { snapshot, error in
                if let error {
                    print("❌ Push Einstellung konnte nicht geladen werden:", error.localizedDescription)
                    return
                }
                
                let enabled = snapshot?.data()?["pushNotifications"] as? Bool ?? true
                
                DispatchQueue.main.async {
                    pushNotificationsEnabled = enabled
                }
            }
    }
    
    private func handleSavedAlertOK() {
        if shouldLogoutAfterEmailChange {
            shouldLogoutAfterEmailChange = false
            vm.logout()
        }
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
            return normalizedImage.jpegData(compressionQuality: 0.45)
        }
        
        let croppedImage = UIImage(cgImage: croppedCGImage)
        let targetSize = CGSize(width: 260, height: 260)
        
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resizedImage = renderer.image { _ in
            croppedImage.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        
        return resizedImage.jpegData(compressionQuality: 0.45)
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
    var isDisabled: Bool = false
    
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
                    .disabled(isDisabled)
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
    @EnvironmentObject var vm: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var oldPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    
    @State private var showSavedAlert = false
    @State private var showErrorAlert = false
    @State private var errorText = ""
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var canSave: Bool {
        !oldPassword.isEmpty &&
        !newPassword.isEmpty &&
        newPassword.count >= 6 &&
        newPassword == confirmPassword &&
        !vm.isLoading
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
                    
                    Text("Dein Passwort wird direkt in Firebase Authentication geändert.")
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
                        .disabled(vm.isLoading)
                    
                    SecureField("Neues Passwort", text: $newPassword)
                        .kontoSecureStyle()
                        .disabled(vm.isLoading)
                    
                    SecureField("Neues Passwort bestätigen", text: $confirmPassword)
                        .kontoSecureStyle()
                        .disabled(vm.isLoading)
                }
                .padding(.horizontal, 20)
                
                if !errorText.isEmpty {
                    Text(errorText)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
                
                Button(action: {
                    savePassword()
                }) {
                    HStack {
                        if vm.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Passwort speichern")
                        }
                    }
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
                    .disabled(vm.isLoading)
                }
            }
            .alert("Passwort geändert", isPresented: $showSavedAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Dein Passwort wurde erfolgreich aktualisiert.")
            }
            .alert("Passwort prüfen", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorText)
            }
        }
        .presentationDetents([.medium, .large])
    }
    
    private func savePassword() {
        errorText = ""
        
        guard !oldPassword.isEmpty else {
            errorText = "Bitte gib dein aktuelles Passwort ein."
            showErrorAlert = true
            return
        }
        
        guard newPassword.count >= 6 else {
            errorText = "Das neue Passwort muss mindestens 6 Zeichen haben."
            showErrorAlert = true
            return
        }
        
        guard newPassword == confirmPassword else {
            errorText = "Die neuen Passwörter stimmen nicht überein."
            showErrorAlert = true
            return
        }
        
        vm.changePassword(
            currentPassword: oldPassword,
            newPassword: newPassword,
            confirmPassword: confirmPassword
        ) { success, message in
            if success {
                oldPassword = ""
                newPassword = ""
                confirmPassword = ""
                showSavedAlert = true
            } else {
                errorText = message ?? "Das Passwort konnte nicht geändert werden."
                showErrorAlert = true
            }
        }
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
            .environmentObject(AuthViewModel())
    }
}
