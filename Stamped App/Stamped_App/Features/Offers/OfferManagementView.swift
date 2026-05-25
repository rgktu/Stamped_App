import SwiftUI
import FirebaseFirestore

struct OfferManagementView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    @State private var showCreateSheet = false
    @State private var selectedOfferToEdit: BusinessOffer? = nil
    @State private var offerToDelete: BusinessOffer? = nil
    @State private var showDeleteAlert = false
    @State private var isDeleting = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    private let offersService = OffersService()
    
    private var filteredOffers: [BusinessOffer] {
        let sorted = businessStore.offers.sorted { $0.createdAt > $1.createdAt }
        
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return sorted
        }
        
        return sorted.filter { offer in
            offer.title.localizedCaseInsensitiveContains(searchText) ||
            offer.description.localizedCaseInsensitiveContains(searchText) ||
            offer.type.rawValue.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    private var activeCount: Int {
        businessStore.offers.filter { $0.isActive && !$0.isExpired }.count
    }
    
    private var pausedCount: Int {
        businessStore.offers.filter { !$0.isActive && !$0.isExpired }.count
    }
    
    private var expiredCount: Int {
        businessStore.offers.filter { $0.isExpired }.count
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    summaryCard
                    
                    searchBar
                    
                    if filteredOffers.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 12) {
                            ForEach(filteredOffers) { offer in
                                OfferRow(offer: offer)
                                    .onTapGesture {
                                        selectedOfferToEdit = offer
                                    }
                                    .contextMenu {
                                        Button {
                                            toggleOfferActive(offer)
                                        } label: {
                                            Label(
                                                offer.isActive ? "Pausieren" : "Aktivieren",
                                                systemImage: offer.isActive ? "pause.circle" : "play.circle"
                                            )
                                        }
                                        
                                        Button {
                                            selectedOfferToEdit = offer
                                        } label: {
                                            Label("Bearbeiten", systemImage: "pencil")
                                        }
                                        
                                        Button(role: .destructive) {
                                            offerToDelete = offer
                                            showDeleteAlert = true
                                        } label: {
                                            Label("Angebot löschen", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                    
                    Spacer(minLength: 160)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
            }
        }
        .safeAreaInset(edge: .bottom) {
            createButton
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showCreateSheet) {
            OfferEditorSheet(existingOffer: nil)
                .environmentObject(businessStore)
                .environmentObject(authVM)
        }
        .sheet(item: $selectedOfferToEdit) { offer in
            OfferEditorSheet(existingOffer: offer)
                .environmentObject(businessStore)
                .environmentObject(authVM)
        }
        .alert("Angebot löschen?", isPresented: $showDeleteAlert) {
            Button("Abbrechen", role: .cancel) {
                offerToDelete = nil
            }
            
            Button("Löschen", role: .destructive) {
                deleteSelectedOffer()
            }
        } message: {
            Text("Dieses Angebot wird dauerhaft gelöscht.")
        }
        .onAppear {
            businessStore.loadOffersFromFirestore()
        }
    }
    
    // MARK: - Actions
    
    private func toggleOfferActive(_ offer: BusinessOffer) {
        var updatedOffer = offer
        updatedOffer.isActive.toggle()
        
        businessStore.updateOffer(updatedOffer)
        
        Task {
            do {
                try await offersService.updateOffer(updatedOffer)
                await MainActor.run {
                    businessStore.loadOffersFromFirestore()
                }
            } catch {
                print("❌ Angebot konnte nicht aktualisiert werden:", error.localizedDescription)
            }
        }
    }
    
    private func deleteSelectedOffer() {
        guard let offerToDelete else { return }
        
        isDeleting = true
        
        Task {
            do {
                try await offersService.deleteOffer(offerToDelete)
                
                await MainActor.run {
                    businessStore.removeOffer(offerToDelete)
                    self.offerToDelete = nil
                    self.isDeleting = false
                    businessStore.loadOffersFromFirestore()
                }
            } catch {
                await MainActor.run {
                    print("❌ Angebot konnte nicht gelöscht werden:", error.localizedDescription)
                    self.offerToDelete = nil
                    self.isDeleting = false
                }
            }
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("Angebote")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Button(action: {
                showCreateSheet = true
            }) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(brandBrown)
            }
            .frame(width: 23, height: 23)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 18)
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    // MARK: - Summary
    
    private var summaryCard: some View {
        VStack(spacing: 18) {
            HStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 18)
                    .fill(brandBrown.opacity(0.12))
                    .frame(width: 58, height: 58)
                    .overlay(
                        Image(systemName: "megaphone.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(brandBrown)
                    )
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(businessStore.offers.count) Angebote")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    
                    Text("Aktionen für Kunden und Follower")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                
                Spacer()
            }
            
            Divider()
            
            HStack {
                OfferMiniStat(title: "AKTIV", value: "\(activeCount)")
                
                Spacer()
                
                OfferMiniStat(title: "PAUSIERT", value: "\(pausedCount)")
                
                Spacer()
                
                OfferMiniStat(title: "ABGELAUFEN", value: "\(expiredCount)")
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
    
    // MARK: - Search
    
    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18))
                .foregroundColor(.gray)
            
            TextField("Angebote suchen...", text: $searchText)
                .font(.system(size: 15))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray.opacity(0.45))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
    
    // MARK: - Empty
    
    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: searchText.isEmpty ? "megaphone" : "magnifyingglass")
                .font(.system(size: 42, weight: .semibold))
                .foregroundColor(brandBrown.opacity(0.55))
            
            Text(searchText.isEmpty ? "Noch keine Angebote" : "Keine Treffer")
                .font(.system(size: 21, weight: .bold))
            
            Text(searchText.isEmpty ? "Erstelle Aktionen wie doppelte Stempel, Rabatte oder Gratis-Artikel. Follower können später darüber Mitteilungen erhalten." : "Es wurde kein Angebot gefunden, das zu deiner Suche passt.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 42)
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Button
    
    private var createButton: some View {
        VStack(spacing: 0) {
            Button(action: {
                showCreateSheet = true
            }) {
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                    Text("Angebot erstellen")
                }
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(brandBrown)
                .cornerRadius(14)
                .shadow(color: brandBrown.opacity(0.25), radius: 14, x: 0, y: 8)
                .padding(.horizontal, 24)
                .padding(.top, 14)
            }
            
            Color.clear.frame(height: 92)
        }
        .background(
            LinearGradient(
                colors: [
                    Color(.systemGray6).opacity(0),
                    Color(.systemGray6).opacity(0.95),
                    Color(.systemGray6)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

// MARK: - Offer Row

struct OfferRow: View {
    let offer: BusinessOffer
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var statusColor: Color {
        if offer.isExpired {
            return .gray
        }
        
        return offer.isActive ? .green : .orange
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            RoundedRectangle(cornerRadius: 17)
                .fill(brandBrown.opacity(0.12))
                .frame(width: 58, height: 58)
                .overlay(
                    Image(systemName: offer.type.iconName)
                        .font(.system(size: 23, weight: .semibold))
                        .foregroundColor(brandBrown)
                )
            
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(offer.title)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        
                        Text(offer.type.rawValue)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(brandBrown)
                    }
                    
                    Spacer()
                    
                    Text(offer.statusText.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(statusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(statusColor.opacity(0.12))
                        .cornerRadius(12)
                }
                
                Text(offer.description)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .lineLimit(2)
                
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                    Text("Gültig bis \(formattedDate(offer.validUntil))")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
            }
            
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.gray.opacity(0.35))
                .padding(.top, 21)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 4)
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

// MARK: - Editor Sheet

struct OfferEditorSheet: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    let existingOffer: BusinessOffer?
    
    @State private var title: String
    @State private var description: String
    @State private var selectedType: BusinessOfferType
    @State private var startsAt: Date
    @State private var validUntil: Date
    @State private var isActive: Bool
    @State private var notifyOnCreate: Bool
    @State private var notifyBeforeEnd: Bool
    @State private var notifyAtEnd: Bool
    
    @State private var showValidationAlert = false
    @State private var showBusinessIdAlert = false
    @State private var showSaveErrorAlert = false
    @State private var saveErrorText = ""
    @State private var isSaving = false
    @State private var aiOfferIdea = ""
    @State private var aiTone = "Modern"

    @State private var generatedTitleSuggestions: [String] = []
    @State private var generatedDescriptionSuggestions: [String] = []

    @State private var isGeneratingTitle = false
    @State private var isGeneratingDescription = false

    @State private var showAIGeneratorSheet = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    private let offersService = OffersService()
    private let planningService = OfferPlanningService()
    
    private var isEditing: Bool {
        existingOffer != nil
    }
    
    private var cleanBusinessId: String {
        if let existingBusinessId = existingOffer?.businessId.trimmingCharacters(in: .whitespacesAndNewlines),
           !existingBusinessId.isEmpty {
            return existingBusinessId
        }
        
        return authVM.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    
    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !isSaving
    }
    
    init(existingOffer: BusinessOffer?) {
        self.existingOffer = existingOffer
        
        _title = State(initialValue: existingOffer?.title ?? "")
        _description = State(initialValue: existingOffer?.description ?? "")
        let defaultStart = Date()
        let defaultEnd = Calendar.current.date(byAdding: .day, value: 7, to: defaultStart) ?? defaultStart

        _selectedType = State(initialValue: existingOffer?.type ?? .doubleStamps)
        _startsAt = State(initialValue: existingOffer?.createdAt ?? defaultStart)
        _validUntil = State(initialValue: existingOffer?.validUntil ?? defaultEnd)
        _isActive = State(initialValue: existingOffer?.isActive ?? true)
        _notifyOnCreate = State(initialValue: existingOffer == nil)
        _notifyBeforeEnd = State(initialValue: true)
        _notifyAtEnd = State(initialValue: false)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    typeSection
                    
                    detailsSection
                    
                    validitySection
                    
                    statusSection
                    
                    saveButton
                    
                    Spacer(minLength: 50)
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
            }
            .background(Color(.systemGray6).opacity(0.55))
            .navigationTitle(isEditing ? "Angebot bearbeiten" : "Neues Angebot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Schließen") {
                        dismiss()
                    }
                    .foregroundColor(brandBrown)
                    .disabled(isSaving)
                }
            }
            .alert("Angaben prüfen", isPresented: $showValidationAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Bitte gib einen Titel und eine Beschreibung ein.")
            }
            .alert("Business-ID fehlt", isPresented: $showBusinessIdAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Dieses Angebot kann nicht gespeichert werden, weil keine Business-ID gefunden wurde. Bitte logge dich neu ein.")
            }
            .alert("Fehler beim Speichern", isPresented: $showSaveErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(saveErrorText)
            }
        }
        .presentationDetents([.large])
        .sheet(isPresented: $showAIGeneratorSheet) {

            aiGeneratorSheet
        }
    }
    
    private var typeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(icon: "square.grid.2x2.fill", title: "Art der Aktion")
            
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                ForEach(BusinessOfferType.allCases) { type in
                    Button(action: {
                        withAnimation(.spring()) {
                            selectedType = type
                        }
                    }) {
                        VStack(spacing: 8) {
                            Image(systemName: type.iconName)
                                .font(.system(size: 20, weight: .semibold))
                            
                            Text(type.rawValue)
                                .font(.system(size: 12, weight: .bold))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                        }
                        .foregroundColor(selectedType == type ? .white : .primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 88)
                        .background(selectedType == type ? brandBrown : Color.white)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(
                                    selectedType == type ? Color.clear : Color.gray.opacity(0.14),
                                    lineWidth: 1
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving)
                }
            }
        }
        .offerCardStyle()
    }
    
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(icon: "text.alignleft", title: "Details")
            
            HStack(spacing: 10) {

                Button {
                    showAIGeneratorSheet = true
                } label: {

                    HStack(spacing: 8) {

                        if isGeneratingTitle {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "sparkles")
                        }

                        Text("Betreff generieren")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(brandBrown)
                    .cornerRadius(12)
                }

                Button {
                    showAIGeneratorSheet = true
                } label: {

                    HStack(spacing: 8) {

                        if isGeneratingDescription {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "text.bubble.fill")
                        }

                        Text("Beschreibung generieren")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(brandBrown)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(brandBrown.opacity(0.12))
                    .cornerRadius(12)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("TITEL")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.gray)
                
                TextField("z. B. Heute doppelte Stempel", text: $title)
                    .font(.system(size: 16))
                    .padding()
                    .background(Color.white)
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.gray.opacity(0.18), lineWidth: 1)
                    )
                    .disabled(isSaving)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("BESCHREIBUNG")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.gray)
                
                ZStack(alignment: .topLeading) {
                    if description.isEmpty {
                        Text("Beschreibe kurz, was Kunden erhalten.")
                            .font(.system(size: 16))
                            .foregroundColor(.gray.opacity(0.5))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 15)
                    }
                    
                    TextEditor(text: $description)
                        .font(.system(size: 16))
                        .frame(minHeight: 120)
                        .padding(10)
                        .scrollContentBackground(.hidden)
                        .disabled(isSaving)
                }
                .background(Color.white)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.gray.opacity(0.18), lineWidth: 1)
                )
            }
            if !generatedTitleSuggestions.isEmpty {

                VStack(alignment: .leading, spacing: 10) {

                    Text("KI-Vorschläge Titel")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.gray)

                    ForEach(generatedTitleSuggestions, id: \.self) { suggestion in

                        Button {

                            title = suggestion

                        } label: {

                            HStack {

                                VStack(alignment: .leading, spacing: 4) {

                                    Text(suggestion)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.primary)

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

            if !generatedDescriptionSuggestions.isEmpty {

                VStack(alignment: .leading, spacing: 10) {

                    Text("KI-Vorschläge Beschreibung")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.gray)

                    ForEach(generatedDescriptionSuggestions, id: \.self) { suggestion in

                        Button {

                            description = suggestion

                        } label: {

                            HStack(alignment: .top) {

                                VStack(alignment: .leading, spacing: 4) {

                                    Text(suggestion)
                                        .font(.system(size: 14))
                                        .foregroundColor(.primary)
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
        .offerCardStyle()
    }
    
    private var validitySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(icon: "calendar.badge.clock", title: "Gültigkeit")
            
            DatePicker(
                "Gültig bis",
                selection: $validUntil,
                displayedComponents: .date
            )
            .datePickerStyle(.compact)
            .font(.system(size: 16, weight: .semibold))
            .disabled(isSaving)
        }
        .offerCardStyle()
    }
    
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(icon: "switch.2", title: "Status")
            
            Toggle(isOn: $isActive) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isActive ? "Angebot ist aktiv" : "Angebot ist pausiert")
                        .font(.system(size: 16, weight: .bold))
                    
                    Text("Aktive Angebote können Kunden angezeigt werden. Neue aktive Angebote können Follower benachrichtigen.")
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                }
            }
            .tint(brandBrown)
            .disabled(isSaving)
        }
        .offerCardStyle()
    }
    
    private var saveButton: some View {
        Button(action: saveOffer) {
            HStack(spacing: 10) {
                if isSaving {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                    Text(isEditing ? "Änderungen speichern" : "Angebot erstellen")
                }
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(canSave ? brandBrown : Color.gray.opacity(0.35))
            .cornerRadius(16)
        }
        .disabled(!canSave)
    }
    
    private func sectionHeader(icon: String, title: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .foregroundColor(brandBrown)
            
            Text(title)
                .font(.system(size: 19, weight: .bold))
        }
    }
    
    private func saveOffer() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanTitle.isEmpty, !cleanDescription.isEmpty else {
            showValidationAlert = true
            return
        }
        
        guard !cleanBusinessId.isEmpty else {
            showBusinessIdAlert = true
            return
        }
        
        isSaving = true
        
        let finalOffer: BusinessOffer
        
        if var existingOffer {
            existingOffer.title = cleanTitle
            existingOffer.description = cleanDescription
            existingOffer.type = selectedType
            existingOffer.validUntil = validUntil
            existingOffer.isActive = isActive
            finalOffer = existingOffer
        } else {
            finalOffer = BusinessOffer(
                firestoreId: nil,
                id: UUID(),
                businessId: cleanBusinessId,
                title: cleanTitle,
                description: cleanDescription,
                type: selectedType,
                validUntil: validUntil,
                isActive: isActive,
                createdAt: Date()
            )
        }
        
        Task {
            do {
                if isEditing {
                    try await offersService.updateOffer(finalOffer)
                } else {
                    try await offersService.createOffer(finalOffer)
                }
                
                await MainActor.run {
                    if isEditing {
                        businessStore.updateOffer(finalOffer)
                    }
                    
                    businessStore.loadOffersFromFirestore()
                    isSaving = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    saveErrorText = error.localizedDescription
                    showSaveErrorAlert = true
                }
            }
        }
    }

    private var aiGeneratorSheet: some View {

    NavigationStack {

        ScrollView {

            VStack(spacing: 20) {

                VStack(alignment: .leading, spacing: 10) {

                    Text("Was für ein Angebot ist geplant?")
                        .font(.system(size: 16, weight: .bold))

                    TextField(
                        "z. B. Sommeraktion für Kaffee",
                        text: $aiOfferIdea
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
                        Text("Luxus").tag("Luxus")
                        Text("Freundlich").tag("Freundlich")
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
        .navigationTitle("KI-Angebote")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private func generateAISuggestions() {

    isGeneratingTitle = true
    isGeneratingDescription = true

    let idea = aiOfferIdea.isEmpty
        ? "Spezialangebot"
        : aiOfferIdea

    generatedTitleSuggestions = [

        "\(idea) nur heute",
        "\(idea) exklusiv sichern",
        "\(idea) für kurze Zeit"
    ]

    generatedDescriptionSuggestions = [

        "Entdecke jetzt unser \(idea.lowercased()) und sichere dir exklusive Vorteile.",

        "Nur für kurze Zeit verfügbar: \(idea.lowercased()) mit besonderen Extras für unsere Kunden.",

        "Jetzt vorbeikommen und von unserem \(idea.lowercased()) profitieren."
    ]

    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {

        isGeneratingTitle = false
        isGeneratingDescription = false
    }
}

}

// MARK: - Offer Planning Service

private final class OfferPlanningService {
    private let db = Firestore.firestore()

    func savePlanning(
        offer: BusinessOffer,
        startsAt: Date,
        validUntil: Date,
        notifyOnCreate: Bool,
        notifyBeforeEnd: Bool,
        notifyAtEnd: Bool
    ) async throws {
        let offerId = offer.firestoreId ?? offer.id.uuidString
        let cleanBusinessId = offer.businessId.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanBusinessId.isEmpty else {
            return
        }

        let offerRef = db.collection("offers").document(offerId)

        try await offerRef.setData([
            "startsAt": Timestamp(date: startsAt),
            "validUntil": Timestamp(date: validUntil),
            "notifyOnCreate": notifyOnCreate,
            "notifyBeforeEnd": notifyBeforeEnd,
            "notifyAtEnd": notifyAtEnd,
            "updatedAt": Timestamp(date: Date())
        ], merge: true)

        try await createOrUpdateScheduledJobs(
            offerId: offerId,
            businessId: cleanBusinessId,
            offerTitle: offer.title,
            startsAt: startsAt,
            validUntil: validUntil,
            notifyOnCreate: notifyOnCreate,
            notifyBeforeEnd: notifyBeforeEnd,
            notifyAtEnd: notifyAtEnd
        )
    }

    private func createOrUpdateScheduledJobs(
        offerId: String,
        businessId: String,
        offerTitle: String,
        startsAt: Date,
        validUntil: Date,
        notifyOnCreate: Bool,
        notifyBeforeEnd: Bool,
        notifyAtEnd: Bool
    ) async throws {
        if notifyOnCreate {
            try await upsertJob(
                jobId: "offerStart_\(offerId)",
                kind: "offerStart",
                businessId: businessId,
                offerId: offerId,
                offerTitle: offerTitle,
                runAt: adjustedRunAtRespectingQuietHours(startsAt)
            )
        } else {
            try? await db.collection("scheduledJobs").document("offerStart_\(offerId)").delete()
        }

        if notifyBeforeEnd {
            let reminderDate = Calendar.current.date(byAdding: .hour, value: -24, to: validUntil) ?? validUntil

            try await upsertJob(
                jobId: "offerEndingSoon_\(offerId)",
                kind: "offerEndingSoon",
                businessId: businessId,
                offerId: offerId,
                offerTitle: offerTitle,
                runAt: adjustedRunAtRespectingQuietHours(reminderDate)
            )
        } else {
            try? await db.collection("scheduledJobs").document("offerEndingSoon_\(offerId)").delete()
        }

        if notifyAtEnd {
            try await upsertJob(
                jobId: "offerEnded_\(offerId)",
                kind: "offerEnded",
                businessId: businessId,
                offerId: offerId,
                offerTitle: offerTitle,
                runAt: adjustedRunAtRespectingQuietHours(validUntil)
            )
        } else {
            try? await db.collection("scheduledJobs").document("offerEnded_\(offerId)").delete()
        }
    }

    private func upsertJob(
        jobId: String,
        kind: String,
        businessId: String,
        offerId: String,
        offerTitle: String,
        runAt: Date
    ) async throws {
        try await db.collection("scheduledJobs")
            .document(jobId)
            .setData([
                "id": jobId,
                "kind": kind,
                "businessId": businessId,
                "offerId": offerId,
                "offerTitle": offerTitle,
                "runAt": Timestamp(date: runAt),
                "status": "scheduled",
                "createdAt": Timestamp(date: Date()),
                "updatedAt": Timestamp(date: Date())
            ], merge: true)
    }

    private func adjustedRunAtRespectingQuietHours(_ date: Date) -> Date {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)

        if hour >= 22 {
            let nextDay = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            return calendar.date(bySettingHour: 6, minute: 0, second: 0, of: nextDay) ?? date
        }

        if hour < 6 {
            return calendar.date(bySettingHour: 6, minute: 0, second: 0, of: date) ?? date
        }

        return date
    }
}


// MARK: - Mini Components

struct OfferMiniStat: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray)
            
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.primary)
        }
    }
}

// MARK: - Style

private extension View {
    func offerCardStyle() -> some View {
        self
            .padding(18)
            .background(Color.white)
            .cornerRadius(22)
            .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 6)
    }
}
