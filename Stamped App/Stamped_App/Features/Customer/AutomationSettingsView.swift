//
//  AutomationSettingsView.swift
//  Stamped_App
//
//  Created by Göktu Sen on 25.05.26.
//

import SwiftUI
import FirebaseFirestore

struct AutomationSettingsView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var inactive14Enabled = true
    @State private var inactive28Enabled = true
    @State private var offerEndingSoonEnabled = true
    @State private var offerEndedEnabled = true
    @State private var quietHoursEnabled = true
    @State private var quietHoursStart = "22:00"
    @State private var quietHoursEnd = "06:00"
    @State private var birthdayAutomationEnabled = true
    
    @State private var birthdayMessage =
    "Hallo {name}, alles Gute zum Geburtstag! 🎉"
    
    @State private var birthdayGift =
    "Gratis Burger"
    
    @State private var inactive14Message =
    "Hallo {name}, wir vermissen dich! Komm bald wieder vorbei und sammle weiter Stempel."
    
    @State private var inactive28Message =
    "Hallo {name}, es ist schon eine Weile her. Schau mal wieder bei uns vorbei."
    
    @State private var offerEndingSoonMessage =
    "Hallo {name}, unser Angebot endet bald. Sichere es dir noch rechtzeitig."
    
    @State private var offerEndedMessage =
    "Hallo {name}, unser Angebot ist beendet. Schau bald wieder rein für neue Aktionen."
    
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var errorMessage: String? = nil
    @State private var savedMessage: String? = nil
    
    @State private var showAI = false
    @State private var aiTarget = ""
    
    private let db = Firestore.firestore()
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    infoCard
                    
                    if let errorMessage {
                        errorBox(errorMessage)
                    }
                    
                    if let savedMessage {
                        successBox(savedMessage)
                    }
                    
                    inactiveCustomersCard
                    
                    offerAutomationCard
                    
                    birthdayAutomationCard
                    
                    quietHoursCard
                    
                    saveButton
                    
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            loadSettings()
        }
        .sheet(isPresented: $showAI) {
            BusinessAIView(
                title: "KI Automationen",
                accentColor: brandBrown
            ) { suggestion in
                applyAISuggestion(suggestion)
            }
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Automationen")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Button(action: loadSettings) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(brandBrown)
            }
            .disabled(isLoading || isSaving)
            .opacity(isLoading || isSaving ? 0.45 : 1)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 18)
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: "bolt.badge.clock.fill")
                            .font(.system(size: 23, weight: .semibold))
                            .foregroundColor(brandBrown)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Automatische Benachrichtigungen")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    
                    Text("Lege fest, welche Nachrichten automatisch an Kundengruppen gesendet werden.")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineSpacing(3)
                }
            }
            
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "sparkles")
                    .foregroundColor(brandBrown)
                
                Text("Nutze KI, um professionelle Texte mit Emojis und persönlicher Ansprache zu erstellen.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            .padding(12)
            .background(brandBrown.opacity(0.08))
            .cornerRadius(14)
        }
        .automationCardStyle()
    }
    
    private var inactiveCustomersCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionHeader(
                icon: "person.crop.circle.badge.clock",
                title: "Inaktive Kunden"
            )
            
            automationToggle(
                title: "14 Tage inaktiv",
                subtitle: "Kunden erinnern, die 14 Tage nicht aktiv waren.",
                isOn: $inactive14Enabled
            )
            
            VStack(spacing: 12) {
                messageEditor(
                    title: "Nachricht für 14 Tage",
                    text: $inactive14Message
                )
                
                aiButton {
                    openAI(for: "inactive14")
                }
            }
            .disabled(!inactive14Enabled)
            .opacity(inactive14Enabled ? 1 : 0.45)
            
            Divider()
            
            automationToggle(
                title: "28 Tage inaktiv",
                subtitle: "Kunden stärker reaktivieren, wenn sie 28 Tage inaktiv waren.",
                isOn: $inactive28Enabled
            )
            
            VStack(spacing: 12) {
                messageEditor(
                    title: "Nachricht für 28 Tage",
                    text: $inactive28Message
                )
                
                aiButton {
                    openAI(for: "inactive28")
                }
            }
            .disabled(!inactive28Enabled)
            .opacity(inactive28Enabled ? 1 : 0.45)
        }
        .automationCardStyle()
    }
    
    private var offerAutomationCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionHeader(
                icon: "megaphone.fill",
                title: "Angebote"
            )
            
            automationToggle(
                title: "Angebot endet bald",
                subtitle: "Follower/Kunden erinnern, bevor ein Angebot endet.",
                isOn: $offerEndingSoonEnabled
            )
            
            VStack(spacing: 12) {
                messageEditor(
                    title: "Nachricht: endet bald",
                    text: $offerEndingSoonMessage
                )
                
                aiButton {
                    openAI(for: "offerEndingSoon")
                }
            }
            .disabled(!offerEndingSoonEnabled)
            .opacity(offerEndingSoonEnabled ? 1 : 0.45)
            
            Divider()
            
            automationToggle(
                title: "Angebot beendet",
                subtitle: "Follower/Kunden informieren, wenn ein Angebot abgelaufen ist.",
                isOn: $offerEndedEnabled
            )
            
            VStack(spacing: 12) {
                messageEditor(
                    title: "Nachricht: beendet",
                    text: $offerEndedMessage
                )
                
                aiButton {
                    openAI(for: "offerEnded")
                }
            }
            .disabled(!offerEndedEnabled)
            .opacity(offerEndedEnabled ? 1 : 0.45)
        }
        .automationCardStyle()
    }
    
    private var birthdayAutomationCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionHeader(
                icon: "birthday.cake.fill",
                title: "Geburtstage"
            )
            
            automationToggle(
                title: "Geburtstags-Automation",
                subtitle: "Kunden automatisch am Geburtstag benachrichtigen.",
                isOn: $birthdayAutomationEnabled
            )
            
            VStack(alignment: .leading, spacing: 8) {
                Text("NACHRICHT")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.gray)
                
                TextEditor(text: $birthdayMessage)
                    .frame(height: 110)
                    .padding(10)
                    .scrollContentBackground(.hidden)
                    .background(Color(.systemGray6))
                    .cornerRadius(14)
                
                Text("Nutze {name} für den Kundennamen.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                
                aiButton {
                    openAI(for: "birthday")
                }
            }
            .disabled(!birthdayAutomationEnabled)
            .opacity(birthdayAutomationEnabled ? 1 : 0.45)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("GESCHENK")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.gray)
                
                TextField(
                    "z. B. Gratis Burger",
                    text: $birthdayGift
                )
                .padding(14)
                .background(Color(.systemGray6))
                .cornerRadius(14)
            }
            .disabled(!birthdayAutomationEnabled)
            .opacity(birthdayAutomationEnabled ? 1 : 0.45)
        }
        .automationCardStyle()
    }
    
    private var quietHoursCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionHeader(
                icon: "moon.zzz.fill",
                title: "Ruhezeit"
            )
            
            Toggle(isOn: $quietHoursEnabled) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Keine Nachrichten nachts")
                        .font(.system(size: 16, weight: .bold))
                    
                    Text("Automatische Nachrichten werden zwischen 22:00 und 06:00 nicht gesendet.")
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                }
            }
            .tint(brandBrown)
            
            HStack(spacing: 12) {
                quietHourField(title: "Von", text: $quietHoursStart)
                quietHourField(title: "Bis", text: $quietHoursEnd)
            }
            .disabled(!quietHoursEnabled)
            .opacity(quietHoursEnabled ? 1 : 0.45)
        }
        .automationCardStyle()
    }
    
    private var saveButton: some View {
        Button(action: saveSettings) {
            HStack(spacing: 10) {
                if isSaving {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Automationen speichern")
                }
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(brandBrown)
            .cornerRadius(16)
        }
        .disabled(isSaving)
        .opacity(isSaving ? 0.65 : 1)
    }
    
    private func sectionHeader(icon: String, title: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .foregroundColor(brandBrown)
            
            Text(title)
                .font(.system(size: 20, weight: .bold))
        }
    }
    
    private func automationToggle(
        title: String,
        subtitle: String,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .lineSpacing(2)
            }
        }
        .tint(brandBrown)
    }
    
    private func messageEditor(
        title: String,
        text: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.gray)
            
            ZStack(alignment: .topLeading) {
                TextEditor(text: text)
                    .frame(minHeight: 95)
                    .padding(8)
                    .scrollContentBackground(.hidden)
                
                if text.wrappedValue.isEmpty {
                    Text("Nachricht eingeben...")
                        .font(.system(size: 15))
                        .foregroundColor(.gray.opacity(0.45))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 16)
                }
            }
            .background(Color(.systemGray6).opacity(0.75))
            .cornerRadius(14)
            
            HStack(spacing: 6) {
                Image(systemName: "person.fill")
                    .font(.system(size: 11, weight: .bold))
                
                Text("Nutze {name}, um Kunden persönlich anzusprechen.")
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundColor(brandBrown.opacity(0.85))
        }
    }
    
    private func aiButton(
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                Text("KI Vorschläge")
            }
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(brandBrown)
            .cornerRadius(14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func quietHourField(
        title: String,
        text: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.gray)
            
            TextField("22:00", text: text)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .padding(12)
                .background(Color(.systemGray6).opacity(0.75))
                .cornerRadius(12)
                .keyboardType(.numbersAndPunctuation)
        }
    }
    
    private func openAI(for target: String) {
        aiTarget = target
        showAI = true
    }
    
    private func applyAISuggestion(
        _ suggestion: AIContentSuggestion
    ) {
        switch aiTarget {
        case "inactive14":
            inactive14Message = suggestion.message
            
        case "inactive28":
            inactive28Message = suggestion.message
            
        case "offerEndingSoon":
            offerEndingSoonMessage = suggestion.message
            
        case "offerEnded":
            offerEndedMessage = suggestion.message
            
        case "birthday":
            birthdayMessage = suggestion.message
            if birthdayGift.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                birthdayGift = "Gratis Überraschung 🎁"
            }
            
        default:
            break
        }
    }
    
    private func loadSettings() {
        let cleanBusinessId = authVM.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            errorMessage = "Keine Business-ID gefunden."
            return
        }
        
        isLoading = true
        errorMessage = nil
        savedMessage = nil
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .collection("automationSettings")
            .document("main")
            .getDocument { snapshot, error in
                DispatchQueue.main.async {
                    isLoading = false
                    
                    if let error {
                        errorMessage = error.localizedDescription
                        return
                    }
                    
                    let data = snapshot?.data() ?? [:]
                    
                    inactive14Enabled = data["inactive14Enabled"] as? Bool ?? true
                    inactive28Enabled = data["inactive28Enabled"] as? Bool ?? true
                    offerEndingSoonEnabled = data["offerEndingSoonEnabled"] as? Bool ?? true
                    offerEndedEnabled = data["offerEndedEnabled"] as? Bool ?? true
                    quietHoursEnabled = data["quietHoursEnabled"] as? Bool ?? true
                    quietHoursStart = data["quietHoursStart"] as? String ?? "22:00"
                    quietHoursEnd = data["quietHoursEnd"] as? String ?? "06:00"
                    
                    inactive14Message = data["inactive14Message"] as? String ?? inactive14Message
                    inactive28Message = data["inactive28Message"] as? String ?? inactive28Message
                    offerEndingSoonMessage = data["offerEndingSoonMessage"] as? String ?? offerEndingSoonMessage
                    offerEndedMessage = data["offerEndedMessage"] as? String ?? offerEndedMessage
                    
                    birthdayAutomationEnabled =
                    data["birthdayAutomationEnabled"] as? Bool ?? true
                    
                    birthdayMessage =
                    data["birthdayMessage"] as? String ?? birthdayMessage
                    
                    birthdayGift =
                    data["birthdayGift"] as? String ?? birthdayGift
                }
            }
    }
    
    private func saveSettings() {
        let cleanBusinessId = authVM.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            errorMessage = "Keine Business-ID gefunden."
            return
        }
        
        isSaving = true
        errorMessage = nil
        savedMessage = nil
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .collection("automationSettings")
            .document("main")
            .setData([
                "inactive14Enabled": inactive14Enabled,
                "inactive28Enabled": inactive28Enabled,
                "offerEndingSoonEnabled": offerEndingSoonEnabled,
                "offerEndedEnabled": offerEndedEnabled,
                "quietHoursEnabled": quietHoursEnabled,
                "quietHoursStart": quietHoursStart,
                "quietHoursEnd": quietHoursEnd,
                "inactive14Message": inactive14Message,
                "inactive28Message": inactive28Message,
                "offerEndingSoonMessage": offerEndingSoonMessage,
                "offerEndedMessage": offerEndedMessage,
                "birthdayAutomationEnabled": birthdayAutomationEnabled,
                "birthdayMessage": birthdayMessage,
                "birthdayGift": birthdayGift,
                "updatedAt": Timestamp(date: Date())
            ], merge: true) { error in
                DispatchQueue.main.async {
                    isSaving = false
                    
                    if let error {
                        errorMessage = error.localizedDescription
                    } else {
                        savedMessage = "Automationen wurden gespeichert."
                    }
                }
            }
    }
    
    private func errorBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
            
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
    
    private func successBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.green)
                .lineSpacing(3)
            
            Spacer()
        }
        .padding(13)
        .background(Color.green.opacity(0.08))
        .cornerRadius(14)
    }
}

private extension View {
    func automationCardStyle() -> some View {
        self
            .padding(18)
            .background(Color.white)
            .cornerRadius(22)
            .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 6)
    }
}
