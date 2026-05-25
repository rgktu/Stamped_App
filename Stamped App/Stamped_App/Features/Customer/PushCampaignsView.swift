//
//  PushCampaignsView.swift
//  Stamped_App
//
//  Created by Göktu Sen on 25.05.26.
//

import SwiftUI
import FirebaseFirestore

struct PushCampaignsView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var campaigns: [PushCampaign] = []
    @State private var titleText = ""
    @State private var messageText = ""
    @State private var selectedSegment: PushTargetSegment = .allCustomers
    @State private var scheduledAt = Date()
    @State private var isScheduled = false
    @State private var isSaving = false
    @State private var errorMessage: String? = nil
    @State private var showAISheet = false
    
    private let db = Firestore.firestore()
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    infoCard
                    formCard
                    
                    if let errorMessage {
                        errorBox(errorMessage)
                    }
                    
                    campaignsSection
                    
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
            }
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            loadCampaigns()
        }
        .sheet(isPresented: $showAISheet) {
            BusinessAIView(
                title: "KI Push Kampagnen",
                accentColor: brandBrown,
                context: .push
            ) { suggestion in
                titleText = suggestion.title
                messageText = suggestion.message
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
            
            Text("Push & Kampagnen")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 18)
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 54, height: 54)
                    .overlay(
                        Image(systemName: "megaphone.fill")
                            .font(.system(size: 23, weight: .semibold))
                            .foregroundColor(brandBrown)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Marketing Center")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    
                    Text("Nachrichten vorbereiten, Zielgruppe wählen und später als Push senden.")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineSpacing(3)
                }
            }
            
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.orange)
                
                Text("Echte Handy-Pushs werden später über FCM/APNs und Cloud Functions aktiviert. Aktuell speichern wir Kampagnen sauber in Firestore.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            .padding(12)
            .background(Color.orange.opacity(0.08))
            .cornerRadius(14)
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private var formCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Neue Kampagne")
                .font(.system(size: 21, weight: .bold))
            
            HStack(spacing: 10) {
                
                Button {
                    
                    showAISheet = true
                    
                } label: {
                    
                    HStack(spacing: 8) {
                        
                        Image(systemName: "sparkles")
                        
                        Text("KI generieren")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(brandBrown)
                    .cornerRadius(12)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Betreff")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.gray)
                
                TextField("z. B. Wir vermissen dich!", text: $titleText)
                    .padding(13)
                    .background(Color(.systemGray6))
                    .cornerRadius(13)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Nachricht")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.gray)
                
                TextEditor(text: $messageText)
                    .frame(minHeight: 110)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(13)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Zielgruppe")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.gray)
                
                Picker("Zielgruppe", selection: $selectedSegment) {
                    ForEach(PushTargetSegment.allCases) { segment in
                        Text(segment.title).tag(segment)
                    }
                }
                .pickerStyle(.menu)
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(13)
            }
            
            Toggle("Für später planen", isOn: $isScheduled)
                .font(.system(size: 15, weight: .semibold))
            
            if isScheduled {
                DatePicker(
                    "Sendezeit",
                    selection: $scheduledAt,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.compact)
            }
            
            Button(action: saveCampaign) {
                HStack {
                    if isSaving {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: isScheduled ? "calendar.badge.clock" : "paperplane.fill")
                        Text(isScheduled ? "Kampagne planen" : "Kampagne speichern")
                    }
                }
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(canSave ? brandBrown : Color.gray.opacity(0.35))
                .cornerRadius(16)
            }
            .disabled(!canSave || isSaving)
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    private var campaignsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Gespeicherte Kampagnen")
                    .font(.system(size: 22, weight: .bold))
                
                Spacer()
                
                Text("\(campaigns.count)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(brandBrown)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(brandBrown.opacity(0.10))
                    .cornerRadius(14)
            }
            
            if campaigns.isEmpty {
                emptyCampaigns
            } else {
                VStack(spacing: 12) {
                    ForEach(campaigns) { campaign in
                        PushCampaignRow(campaign: campaign)
                    }
                }
            }
        }
    }
    
    private var emptyCampaigns: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 36, weight: .semibold))
                .foregroundColor(brandBrown.opacity(0.45))
            
            Text("Noch keine Kampagnen")
                .font(.system(size: 18, weight: .bold))
            
            Text("Sobald du eine Nachricht speicherst oder planst, erscheint sie hier.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(20)
    }
    
    private var canSave: Bool {
        !titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func saveCampaign() {
        let cleanBusinessId = authVM.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            errorMessage = "Keine Business-ID gefunden."
            return
        }
        
        guard canSave else {
            errorMessage = "Bitte Betreff und Nachricht ausfüllen."
            return
        }
        
        isSaving = true
        errorMessage = nil
        
        let campaignId = UUID().uuidString
        let now = Date()
        let status = isScheduled ? "scheduled" : "draft"
        
        let data: [String: Any] = [
            "id": campaignId,
            "businessId": cleanBusinessId,
            "title": titleText.trimmingCharacters(in: .whitespacesAndNewlines),
            "message": messageText.trimmingCharacters(in: .whitespacesAndNewlines),
            "targetSegment": selectedSegment.rawValue,
            "targetSegmentTitle": selectedSegment.title,
            "scheduledAt": Timestamp(date: isScheduled ? scheduledAt : now),
            "sendAfter": "06:00",
            "sendBefore": "22:00",
            "quietHoursEnabled": true,
            "status": status,
            "createdAt": Timestamp(date: now),
            "updatedAt": Timestamp(date: now)
        ]
        
        let campaignRef = db.collection("businesses")
            .document(cleanBusinessId)
            .collection("pushCampaigns")
            .document(campaignId)
        
        campaignRef.setData(data, merge: true) { error in
            DispatchQueue.main.async {
                if let error {
                    self.errorMessage = error.localizedDescription
                    self.isSaving = false
                    return
                }
                
                if self.isScheduled {
                    self.createScheduledJob(
                        businessId: cleanBusinessId,
                        campaignId: campaignId,
                        runAt: self.scheduledAt
                    )
                } else {
                    self.isSaving = false
                    self.resetForm()
                    self.loadCampaigns()
                }
            }
        }
    }
    
    private func createScheduledJob(
        businessId: String,
        campaignId: String,
        runAt: Date
    ) {
        let jobId = UUID().uuidString
        
        db.collection("scheduledJobs")
            .document(jobId)
            .setData([
                "id": jobId,
                "kind": "customPush",
                "businessId": businessId,
                "campaignId": campaignId,
                "runAt": Timestamp(date: adjustedRunAtRespectingQuietHours(runAt)),
                "status": "scheduled",
                "createdAt": Timestamp(date: Date()),
                "updatedAt": Timestamp(date: Date())
            ], merge: true) { error in
                DispatchQueue.main.async {
                    self.isSaving = false
                    
                    if let error {
                        self.errorMessage = error.localizedDescription
                    } else {
                        self.resetForm()
                        self.loadCampaigns()
                    }
                }
            }
    }
    
    private func adjustedRunAtRespectingQuietHours(_ date: Date) -> Date {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        
        if hour >= 22 {
            return calendar.date(
                bySettingHour: 6,
                minute: 0,
                second: 0,
                of: calendar.date(byAdding: .day, value: 1, to: date) ?? date
            ) ?? date
        }
        
        if hour < 6 {
            return calendar.date(
                bySettingHour: 6,
                minute: 0,
                second: 0,
                of: date
            ) ?? date
        }
        
        return date
    }
    
    private func loadCampaigns() {
        let cleanBusinessId = authVM.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            campaigns = []
            return
        }
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .collection("pushCampaigns")
            .order(by: "createdAt", descending: true)
            .getDocuments { snapshot, error in
                DispatchQueue.main.async {
                    if let error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    
                    self.campaigns = snapshot?.documents.compactMap {
                        PushCampaign(documentId: $0.documentID, data: $0.data())
                    } ?? []
                }
            }
    }
    
    private func resetForm() {
        titleText = ""
        messageText = ""
        selectedSegment = .allCustomers
        scheduledAt = Date()
        isScheduled = false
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
    // MARK: - Row
    
    struct PushCampaignRow: View {
        let campaign: PushCampaign
        
        private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
        
        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(campaign.title)
                            .font(.system(size: 17, weight: .bold))
                        
                        Text(campaign.message)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                    
                    Spacer()
                    
                    Text(campaign.statusText)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(campaign.statusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(campaign.statusColor.opacity(0.10))
                        .cornerRadius(10)
                }
                
                HStack(spacing: 8) {
                    Label(campaign.targetSegmentTitle, systemImage: "person.3.fill")
                    Text("•")
                    Label(campaign.scheduledText, systemImage: "calendar")
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(brandBrown.opacity(0.85))
            }
            .padding(15)
            .background(Color.white)
            .cornerRadius(18)
            .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 4)
        }
    }
    
    // MARK: - Models
    
    struct PushCampaign: Identifiable {
        let id: String
        let title: String
        let message: String
        let targetSegment: String
        let targetSegmentTitle: String
        let scheduledAt: Date
        let status: String
        
        init?(documentId: String, data: [String: Any]) {
            self.id = data["id"] as? String ?? documentId
            self.title = data["title"] as? String ?? ""
            self.message = data["message"] as? String ?? ""
            self.targetSegment = data["targetSegment"] as? String ?? "allCustomers"
            self.targetSegmentTitle = data["targetSegmentTitle"] as? String ?? "Alle Kunden"
            self.scheduledAt = (data["scheduledAt"] as? Timestamp)?.dateValue() ?? Date()
            self.status = data["status"] as? String ?? "draft"
        }
        
        var statusText: String {
            switch status {
            case "scheduled":
                return "GEPLANT"
            case "sent":
                return "GESENDET"
            case "cancelled":
                return "ABGEBROCHEN"
            case "failed":
                return "FEHLER"
            default:
                return "ENTWURF"
            }
        }
        
        var statusColor: Color {
            switch status {
            case "scheduled":
                return .blue
            case "sent":
                return .green
            case "cancelled":
                return .gray
            case "failed":
                return .red
            default:
                return .orange
            }
        }
        
        var scheduledText: String {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "de_DE")
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            return formatter.string(from: scheduledAt)
        }
    }
    
    enum PushTargetSegment: String, CaseIterable, Identifiable {
        case allCustomers
        case followers
        case active
        case inactive14
        case inactive28
        case lostCustomer
        
        var id: String { rawValue }
        
        var title: String {
            switch self {
            case .allCustomers:
                return "Alle Kunden"
            case .followers:
                return "Follower"
            case .active:
                return "Aktive Kunden"
            case .inactive14:
                return "14 Tage inaktiv"
            case .inactive28:
                return "28 Tage inaktiv"
            case .lostCustomer:
                return "Verlorene Kunden"
            }
        }
    }
    
    
    // MARK: - Business AI Generator
    
    enum BusinessAIContext {
        case offer
        case push
        case automation
    }
    
    struct AIContentSuggestion: Identifiable {
        let id = UUID()
        let title: String
        let message: String
    }
    
    struct BusinessAIView: View {
        let title: String
        let accentColor: Color
        let context: BusinessAIContext
        let onSelect: (AIContentSuggestion) -> Void
        
        @Environment(\.dismiss) private var dismiss
        
        @State private var idea = ""
        @State private var tone = "Modern"
        @State private var suggestions: [AIContentSuggestion] = []
        @State private var isGenerating = false
        @State private var generationCount = 0
        
        private let tones = [
            "Modern",
            "Freundlich",
            "Premium",
            "Jung",
            "Luxus",
            "Energiegeladen",
        ]
        
        var body: some View {
            NavigationStack {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        headerCard
                        ideaCard
                        toneCard
                        generateButton
                        
                        if !suggestions.isEmpty {
                            suggestionsCard
                        }
                        
                        Spacer(minLength: 40)
                    }
                    .padding(20)
                }
                .background(Color(.systemGray6).opacity(0.8))
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Schließen") {
                            dismiss()
                        }
                        .foregroundColor(accentColor)
                    }
                }
            }
            .presentationDetents([.large])
        }
        
        private var headerCard: some View {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(accentColor.opacity(0.13))
                        .frame(width: 58, height: 58)
                        .overlay(
                            Image(systemName: "sparkles")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(accentColor)
                        )
                    
                    Spacer()
                    
                    Text("AI")
                        .font(.system(size: 13, weight: .black))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(accentColor)
                        .cornerRadius(20)
                }
                
                Text("KI Marketing Assistent")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                
                Text("Erstelle professionelle Texte mit Emojis, klarer Botschaft und direkter Übernahme.")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            .padding(20)
            .background(Color.white)
            .cornerRadius(24)
            .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
        }
        
        private var ideaCard: some View {
            VStack(alignment: .leading, spacing: 10) {
                Text("Worum geht es?")
                    .font(.system(size: 17, weight: .bold))
                
                TextField(placeholderText, text: $idea)
                    .padding(15)
                    .background(Color.white)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.black.opacity(0.06), lineWidth: 1)
                    )
            }
        }
        
        private var toneCard: some View {
            VStack(alignment: .leading, spacing: 10) {
                Text("Tonart")
                    .font(.system(size: 17, weight: .bold))
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(tones, id: \.self) { item in
                            Button {
                                withAnimation(.spring()) {
                                    tone = item
                                }
                            } label: {
                                Text(item)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(tone == item ? .white : .primary)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 11)
                                    .background(tone == item ? accentColor : Color.white)
                                    .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        
        private var generateButton: some View {
            Button {
                generateSuggestions()
            } label: {
                HStack(spacing: 10) {
                    if isGenerating {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: suggestions.isEmpty ? "sparkles" : "arrow.clockwise")
                    }
                    
                    Text(suggestions.isEmpty ? "KI-Vorschläge generieren" : "Weitere generieren")
                }
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .background(accentColor)
                .cornerRadius(18)
                .shadow(color: accentColor.opacity(0.22), radius: 12, x: 0, y: 7)
            }
            .disabled(isGenerating)
            .opacity(isGenerating ? 0.7 : 1)
        }
        
        private var suggestionsCard: some View {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Vorschläge")
                        .font(.system(size: 22, weight: .bold))
                    
                    Spacer()
                    
                    Text("\(suggestions.count)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(accentColor.opacity(0.10))
                        .cornerRadius(14)
                }
                
                ForEach(suggestions) { suggestion in
                    Button {
                        onSelect(suggestion)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(suggestion.title)
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.primary)
                                .multilineTextAlignment(.leading)
                            
                            Text(suggestion.message)
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.leading)
                                .lineSpacing(3)
                            
                            HStack {
                                Spacer()
                                
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.down.circle.fill")
                                    Text("Übernehmen")
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(accentColor)
                            }
                        }
                        .padding(18)
                        .background(Color.white)
                        .cornerRadius(22)
                        .shadow(color: Color.black.opacity(0.035), radius: 9, x: 0, y: 5)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        
        private var placeholderText: String {
            switch context {
            case .offer:
                return "z. B. doppelte Stempel, gratis Kaffee, Sommeraktion"
            case .push:
                return "z. B. Kunden zurückholen, Wochenendaktion, neue Aktion"
            case .automation:
                return "z. B. Geburtstag, inaktive Kunden, Angebot endet bald"
            }
        }
        
        private func generateSuggestions() {
            isGenerating = true
            generationCount += 1
            
            let cleanIdea = idea.trimmingCharacters(in: .whitespacesAndNewlines)
            let topic = cleanIdea.isEmpty ? defaultTopic : cleanIdea
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                suggestions = makeSuggestions(topic: topic)
                isGenerating = false
            }
        }
        
        private var defaultTopic: String {
            switch context {
            case .offer:
                return "Spezialangebot"
            case .push:
                return "exklusive Aktion"
            case .automation:
                return "besondere Nachricht"
            }
        }
        
        private func makeSuggestions(topic: String) -> [AIContentSuggestion] {
            
            let lowerTopic = topic.lowercased()
            
            let emojis = [
                "🔥", "✨", "🎉", "🚀", "😍",
                "🥳", "💛", "⚡", "🎁", "☕️",
                "🍔", "💥", "🌟", "📣", "❤️"
            ]
            
            let openings = [
                "Nur heute",
                "Exklusiv für dich",
                "Jetzt neu",
                "Verpasse es nicht",
                "Nur kurze Zeit",
                "Für unsere Stammkunden",
                "Heute besonders",
                "Mega Aktion",
                "Special Deal",
                "Top Angebot"
            ]
            
            let endings = [
                "Komm vorbei 😍",
                "Jetzt sichern ✨",
                "Nur solange verfügbar 🔥",
                "Wir freuen uns auf dich 💛",
                "Nicht verpassen 🚀",
                "Nur für kurze Zeit 🎉",
                "Jetzt entdecken ⭐️",
                "Heute lohnt es sich 🥳",
                "Direkt vorbeikommen ☕️",
                "Jetzt profitieren 💥"
            ]
            
            let benefits = [
                "mehr Stempel",
                "exklusive Vorteile",
                "gratis Extras",
                "doppelte Belohnungen",
                "besondere Aktionen",
                "Treue-Boni",
                "coole Überraschungen",
                "VIP Vorteile",
                "starke Rabatte",
                "neue Specials"
            ]
            
            var results: [AIContentSuggestion] = []
            
            for _ in 0..<6 {
                
                let emoji =
                emojis.randomElement() ?? "🔥"
                
                let opening =
                openings.randomElement() ?? "Jetzt neu"
                
                let ending =
                endings.randomElement() ?? "Jetzt sichern"
                
                let benefit =
                benefits.randomElement() ?? "Vorteile"
                
                let title: String
                let message: String
                
                switch context {
                    
                case .offer:
                    
                    title =
                    "\(emoji) \(opening): \(topic)"
                    
                    message =
                    "\(emoji) Entdecke jetzt unser \(lowerTopic) und sichere dir \(benefit). \(ending)"
                    
                case .push:
                    
                    title =
                    "\(emoji) \(topic) wartet auf dich"
                    
                    message =
                    "Wir haben etwas Besonderes vorbereitet: \(lowerTopic). Sichere dir jetzt \(benefit) und komm vorbei 😍"
                    
                case .automation:
                    
                    title =
                    "\(emoji) Automatische Nachricht"
                    
                    message =
                    "Hallo {name}, heute wartet etwas Besonderes auf dich ✨ Mit unserem \(lowerTopic) bekommst du \(benefit). \(ending)"
                }
                
                results.append(
                    AIContentSuggestion(
                        title: title,
                        message: message
                    )
                )
            }
            
            return results
        }
    }
}
