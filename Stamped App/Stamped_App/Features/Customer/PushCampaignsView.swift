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
    @State private var aiIdea = ""
    @State private var aiTone = "Modern"

    @State private var generatedTitles: [String] = []
    @State private var generatedMessages: [String] = []

    @State private var isGeneratingAI = false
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

            aiGeneratorSheet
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

                        if isGeneratingAI {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "sparkles")
                        }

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
            if !generatedTitles.isEmpty {

                VStack(alignment: .leading, spacing: 10) {

                    Text("KI-Vorschläge Betreff")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.gray)

                    ForEach(generatedTitles, id: \.self) { suggestion in

                        Button {

                            titleText = suggestion

                        } label: {

                            HStack {

                                VStack(alignment: .leading, spacing: 4) {

                                    Text(suggestion)
                                        .font(.system(size: 14, weight: .semibold))

                                    Text("Tippen zum Übernehmen")
                                        .font(.system(size: 11))
                                        .foregroundColor(.gray)
                                }

                                Spacer()

                                Image(systemName: "arrow.down.circle.fill")
                                    .foregroundColor(brandBrown)
                            }
                            .padding(14)
                            .background(Color(.systemGray6))
                            .cornerRadius(14)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if !generatedMessages.isEmpty {

                VStack(alignment: .leading, spacing: 10) {

                    Text("KI-Vorschläge Nachricht")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.gray)

                    ForEach(generatedMessages, id: \.self) { suggestion in

                        Button {

                            messageText = suggestion

                        } label: {

                            HStack(alignment: .top) {

                                VStack(alignment: .leading, spacing: 4) {

                                    Text(suggestion)
                                        .font(.system(size: 14))
                                        .multilineTextAlignment(.leading)

                                    Text("Tippen zum Übernehmen")
                                        .font(.system(size: 11))
                                        .foregroundColor(.gray)
                                }

                                Spacer()

                                Image(systemName: "arrow.down.circle.fill")
                                    .foregroundColor(brandBrown)
                            }
                            .padding(14)
                            .background(Color(.systemGray6))
                            .cornerRadius(14)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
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
    private var aiGeneratorSheet: some View {

        NavigationStack {

            ScrollView {

                VStack(spacing: 20) {

                    VStack(alignment: .leading, spacing: 10) {

                        Text("Worum geht es?")
                            .font(.system(size: 16, weight: .bold))

                        TextField(
                            "z. B. Sommeraktion oder Kundenreaktivierung",
                            text: $aiIdea
                        )
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(14)
                    }

                    VStack(alignment: .leading, spacing: 10) {

                        Text("Tonart")
                            .font(.system(size: 16, weight: .bold))

                        Picker("Ton", selection: $aiTone) {

                            Text("Modern").tag("Modern")
                            Text("Freundlich").tag("Freundlich")
                            Text("Luxus").tag("Luxus")
                            Text("Jung").tag("Jung")
                            Text("Premium").tag("Premium")
                        }
                        .pickerStyle(.segmented)
                    }

                    Button {

                        generateAISuggestions()

                    } label: {

                        HStack {

                            Image(systemName: "sparkles")

                            Text("3 KI-Vorschläge generieren")
                        }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(brandBrown)
                        .cornerRadius(16)
                    }
                }
                .padding(20)
            }
            .navigationTitle("KI Push")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func generateAISuggestions() {

        isGeneratingAI = true

        let idea = aiIdea.isEmpty
            ? "Spezialaktion"
            : aiIdea

        generatedTitles = [

            "\(idea) nur heute",
            "\(idea) exklusiv sichern",
            "\(idea) für kurze Zeit"
        ]

        generatedMessages = [

            "Hallo {name}, entdecke jetzt unser \(idea.lowercased()) und sichere dir exklusive Vorteile.",

            "Nur für kurze Zeit verfügbar: \(idea.lowercased()) mit besonderen Extras für unsere Kunden.",

            "Jetzt vorbeikommen und von unserem \(idea.lowercased()) profitieren."
        ]

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {

            isGeneratingAI = false
        }
    }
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
