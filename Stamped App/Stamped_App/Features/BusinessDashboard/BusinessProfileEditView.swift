import SwiftUI
import PhotosUI
import UIKit
import FirebaseFirestore

struct BusinessProfileEditView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var businessName = ""
    @State private var category = ""
    @State private var address = ""
    @State private var street = ""
    @State private var houseNumber = ""
    @State private var postalCode = ""
    @State private var city = ""
    @State private var district = ""
    @State private var federalState = ""
    @State private var description = ""
    @State private var legalForm = ""
    @State private var vatId = ""
    @State private var taxNumber = ""
    
    @State private var phoneNumber = ""
    @State private var email = ""
    @State private var websiteURL = ""
    @State private var instagramName = ""
    
    @State private var coverImageData: Data? = nil
    @State private var coverImageURL: String? = nil
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var didRemoveCoverImage = false
    
    @State private var showSavedAlert = false
    @State private var showMissingNameAlert = false
    @State private var isSaving = false
    @State private var errorMessage: String? = nil
    
    private let imageUploadService = FirebaseImageUploadService()
    private let liveSyncService = BusinessLiveSyncService()
    private let db = Firestore.firestore()
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private let categories = [
        "Restaurant",
        "Imbiss",
        "Café",
        "Bar",
        "Bäckerei",
        "Pizzeria",
        "Eisdiele",
        "Bistro"
    ]
    
    private let legalForms = [
        "Einzelunternehmen",
        "GmbH",
        "UG (haftungsbeschränkt)",
        "GbR",
        "OHG",
        "KG",
        "e.K."
    ]
    
    private let federalStates = [
        "Baden-Württemberg",
        "Bayern",
        "Berlin",
        "Brandenburg",
        "Bremen",
        "Hamburg",
        "Hessen",
        "Mecklenburg-Vorpommern",
        "Niedersachsen",
        "Nordrhein-Westfalen",
        "Rheinland-Pfalz",
        "Saarland",
        "Sachsen",
        "Sachsen-Anhalt",
        "Schleswig-Holstein",
        "Thüringen"
    ]
    
    private var cleanBusinessId: String {
        authVM.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    
    private var coverImageStoragePath: String {
        "businesses/\(cleanBusinessId)/images/cover/cover.jpg"
    }
    
    private var canSave: Bool {
        !businessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !isSaving
    }
    
    private var fullStructuredAddress: String {
        let line1 = "\(street.trimmingCharacters(in: .whitespacesAndNewlines)) \(houseNumber.trimmingCharacters(in: .whitespacesAndNewlines))"
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let line2 = "\(postalCode.trimmingCharacters(in: .whitespacesAndNewlines)) \(city.trimmingCharacters(in: .whitespacesAndNewlines))"
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        return [line1, line2]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                header
                
                publishWarningCard
                
                if let errorMessage {
                    errorBox(errorMessage)
                }
                
                coverImageSection
                
                publicInformationCard
                
                contactInformationCard
                
                legalInformationCard
                
                Spacer(minLength: 160)
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 40)
        }
        .safeAreaInset(edge: .bottom) {
            saveButton
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            loadCurrentProfile()
            loadContactDataFromFirestore()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        coverImageData = data
                        coverImageURL = nil
                        didRemoveCoverImage = false
                    }
                }
            }
        }
        .alert("Gespeichert", isPresented: $showSavedAlert) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("Dein Geschäftsprofil wurde aktualisiert.")
        }
        .alert("Name fehlt", isPresented: $showMissingNameAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Bitte gib mindestens den Namen deines Geschäfts ein.")
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: {
                dismiss()
            }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            .disabled(isSaving)
            
            Spacer()
            
            Text("\(businessTypeTitle)-Profil")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
    }
    
    private var publishWarningCard: some View {
        Group {
            if businessStore.profile.isPublished {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.green)
                        .padding(.top, 2)
                    
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Dein Geschäft ist aktuell online")
                            .font(.system(size: 15, weight: .bold))
                        
                        Text("Änderungen werden lokal gespeichert und zusätzlich in Firebase übertragen.")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .lineSpacing(3)
                    }
                    
                    Spacer()
                }
                .padding(16)
                .background(Color.green.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.green.opacity(0.16), lineWidth: 1)
                )
                .cornerRadius(18)
            } else {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.orange)
                        .padding(.top, 2)
                    
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Dein Geschäft ist noch offline")
                            .font(.system(size: 15, weight: .bold))
                        
                        Text("Hinterlege Name, Kategorie, PLZ und Stadt. Danach brauchst du eine aktive Stempelkarte, bevor du dein Geschäft veröffentlichen kannst.")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .lineSpacing(3)
                    }
                    
                    Spacer()
                }
                .padding(16)
                .background(Color.orange.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.orange.opacity(0.16), lineWidth: 1)
                )
                .cornerRadius(18)
            }
        }
    }
    
    private var coverImageSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Titelbild")
                    .font(.system(size: 22, weight: .bold))
                
                Spacer()
                
                Text("Empfohlen: 16:9")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(brandBrown)
            }
            
            ZStack(alignment: .bottomTrailing) {
                coverPreview
                    .frame(height: 190)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 18,
                            style: .continuous
                        )
                    )
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: 18,
                            style: .continuous
                        )
                        .stroke(
                            Color.black.opacity(0.06),
                            lineWidth: 1
                        )
                    )
                
                PhotosPicker(
                    selection: $selectedPhotoItem,
                    matching: .images
                ) {
                    Circle()
                        .fill(brandBrown)
                        .frame(width: 52, height: 52)
                        .overlay(
                            Image(systemName: "pencil")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(.white)
                        )
                        .shadow(
                            color: brandBrown.opacity(0.25),
                            radius: 10,
                            x: 0,
                            y: 5
                        )
                }
                .disabled(isSaving)
                .padding(14)
            }
            
            if coverImageData != nil || coverImageURL != nil {
                Button(role: .destructive) {
                    withAnimation(.spring()) {
                        coverImageData = nil
                        coverImageURL = nil
                        selectedPhotoItem = nil
                        didRemoveCoverImage = true
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "trash")
                        Text("Titelbild entfernen")
                    }
                    .font(.system(size: 14, weight: .semibold))
                }
                .disabled(isSaving)
            }
        }
    }
    
    @ViewBuilder
    private var coverPreview: some View {
        if let coverImageData,
           let uiImage = UIImage(data: coverImageData) {
            
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .overlay(
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.10),
                            Color.black.opacity(0.28)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            
        } else if let coverImageURL,
                  let url = URL(string: coverImageURL) {
            
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    ProgressView()
                        .tint(brandBrown)
                        .frame(
                            maxWidth: .infinity,
                            maxHeight: .infinity
                        )
                    
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .overlay(
                            LinearGradient(
                                colors: [
                                    Color.black.opacity(0.10),
                                    Color.black.opacity(0.28)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    
                case .failure:
                    placeholderCover
                    
                @unknown default:
                    placeholderCover
                }
            }
            
        } else {
            placeholderCover
        }
    }
    
    private var placeholderCover: some View {
        RoundedRectangle(
            cornerRadius: 18,
            style: .continuous
        )
        .fill(
            LinearGradient(
                colors: [
                    brandBrown.opacity(0.55),
                    brandBrown.opacity(0.22),
                    Color.white.opacity(0.8)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            VStack(spacing: 10) {
                Image(systemName: "photo")
                    .font(.system(size: 34))
                    .foregroundColor(.white.opacity(0.9))
                
                Text("Titelbild hinzufügen")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
            }
        )
    }
    
    private var publicInformationCard: some View {
        VStack(alignment: .leading, spacing: 22) {
            BusinessEditSectionHeader(
                icon: "storefront",
                title: "Allgemeine Informationen"
            )
            
            BusinessEditTextField(
                label: "NAME DES GESCHÄFTS",
                icon: "storefront",
                placeholder: "z. B. Café Central",
                text: $businessName
            )
            
            BusinessEditMenuField(
                label: "KATEGORIE",
                icon: "tent",
                placeholder: "Wählen Sie eine Kategorie",
                selection: $category,
                options: categories
            )
            
            BusinessEditSectionHeader(
                icon: "mappin.and.ellipse",
                title: "Adresse"
            )
            
            HStack(spacing: 10) {
                BusinessEditTextField(
                    label: "STRASSE",
                    icon: "road.lanes",
                    placeholder: "Musterstraße",
                    text: $street
                )
                
                BusinessEditTextField(
                    label: "NR.",
                    icon: "number",
                    placeholder: "12",
                    text: $houseNumber,
                    capitalization: .never
                )
                .frame(width: 100)
            }
            
            HStack(spacing: 10) {
                BusinessEditTextField(
                    label: "PLZ",
                    icon: "number",
                    placeholder: "60529",
                    text: $postalCode,
                    capitalization: .never,
                    keyboardType: .numberPad
                )
                .frame(width: 120)
                
                BusinessEditTextField(
                    label: "STADT",
                    icon: "building.2",
                    placeholder: "Frankfurt am Main",
                    text: $city
                )
            }
            
            BusinessEditTextField(
                label: "STADTTEIL / ORTSTEIL",
                icon: "map",
                placeholder: "z. B. Schwanheim",
                text: $district
            )
            
            BusinessEditMenuField(
                label: "BUNDESLAND",
                icon: "map.fill",
                placeholder: "Bundesland wählen",
                selection: $federalState,
                options: federalStates
            )
            
            BusinessEditTextArea(
                label: "KURZBESCHREIBUNG",
                icon: "text.alignleft",
                placeholder: "Beschreibe kurz dein Geschäft",
                text: $description,
                height: 130
            )
        }
        .businessEditCardStyle()
    }
    
    private var contactInformationCard: some View {
        VStack(alignment: .leading, spacing: 22) {
            BusinessEditSectionHeader(
                icon: "person.crop.circle.badge.questionmark",
                title: "Kontaktinformationen"
            )
            
            BusinessEditTextField(
                label: "TELEFONNUMMER",
                icon: "phone",
                placeholder: "+49 123 456789",
                text: $phoneNumber,
                capitalization: .never,
                keyboardType: .phonePad
            )
            
            BusinessEditTextField(
                label: "E-MAIL",
                icon: "envelope",
                placeholder: "kontakt@deingeschaeft.de",
                text: $email,
                capitalization: .never,
                keyboardType: .emailAddress
            )
            
            BusinessEditTextField(
                label: "WEBSITE",
                icon: "globe",
                placeholder: "www.deineseite.de",
                text: $websiteURL,
                capitalization: .never,
                keyboardType: .URL
            )
            
            BusinessEditTextField(
                label: "INSTAGRAM",
                icon: "camera",
                placeholder: "@deinaccount",
                text: $instagramName,
                capitalization: .never,
                keyboardType: .default
            )
        }
        .businessEditCardStyle()
    }
    
    private var legalInformationCard: some View {
        VStack(alignment: .leading, spacing: 22) {
            BusinessEditSectionHeader(
                icon: "doc.text",
                title: "Rechtliche Informationen"
            )
            
            BusinessEditMenuField(
                label: "RECHTSFORM",
                icon: "building.2",
                placeholder: "Wählen Sie Ihre Rechtsform",
                selection: $legalForm,
                options: legalForms
            )
            
            BusinessEditTextField(
                label: "UST-ID",
                icon: "number",
                placeholder: "DE123456789",
                text: $vatId,
                capitalization: .characters
            )
            
            BusinessEditTextField(
                label: "STEUERNUMMER",
                icon: "doc.plaintext",
                placeholder: "12/345/67890",
                text: $taxNumber
            )
            
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle")
                    .foregroundColor(brandBrown)
                
                Text("Diese Angaben werden für Rechnungsstellung und Verifizierung gespeichert. Zahlungsdaten verwaltest du separat in der Abo-Verwaltung.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            .padding(14)
            .background(brandBrown.opacity(0.08))
            .cornerRadius(14)
        }
        .businessEditCardStyle()
    }
    
    private var saveButton: some View {
        VStack(spacing: 0) {
            Button(action: saveProfile) {
                HStack(spacing: 10) {
                    if isSaving {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "square.and.arrow.down")
                        Text("Profil aktualisieren")
                    }
                }
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(canSave ? brandBrown : Color.gray.opacity(0.35))
                .cornerRadius(14)
                .padding(.horizontal, 22)
                .padding(.top, 12)
            }
            .disabled(!canSave)
            
            Color.clear.frame(height: 95)
        }
        .background(.ultraThinMaterial)
    }
    
    private var businessTypeTitle: String {
        let cleanCategory =
            category.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        if cleanCategory.isEmpty {
            return "Geschäft"
        }
        
        return cleanCategory
    }
    
    private func loadCurrentProfile() {
        businessName = businessStore.profile.businessName
        category = businessStore.profile.category
        address = businessStore.profile.address
        description = businessStore.profile.description
        legalForm = businessStore.profile.legalForm
        vatId = businessStore.profile.vatId
        taxNumber = businessStore.profile.taxNumber
        coverImageData = businessStore.profile.coverImageData
        coverImageURL = businessStore.profile.coverImageURL
        didRemoveCoverImage = false
    }
    
    private func loadContactDataFromFirestore() {
        guard !cleanBusinessId.isEmpty else {
            return
        }
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .getDocument { snapshot, _ in
                DispatchQueue.main.async {
                    let data = snapshot?.data() ?? [:]
                    
                    phoneNumber = data["phoneNumber"] as? String ?? ""
                    email = data["email"] as? String ?? ""
                    websiteURL = data["websiteURL"] as? String ?? ""
                    instagramName = data["instagramName"] as? String ?? ""
                    
                    street = data["street"] as? String ?? ""
                    houseNumber = data["houseNumber"] as? String ?? ""
                    postalCode = data["postalCode"] as? String ?? ""
                    city = data["city"] as? String ?? ""
                    district = data["district"] as? String ?? ""
                    federalState = data["federalState"] as? String ?? ""
                    
                    if street.isEmpty &&
                        postalCode.isEmpty &&
                        city.isEmpty {
                        address = data["address"] as? String ?? address
                    }
                }
            }
    }
    
    private func saveProfile() {
        let cleanName =
            businessName.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanCategory =
            category.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanStreet =
            street.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanHouseNumber =
            houseNumber.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanPostalCode =
            postalCode.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanCity =
            city.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanDistrict =
            district.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanFederalState =
            federalState.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanAddress = makeFullAddress(
            street: cleanStreet,
            houseNumber: cleanHouseNumber,
            postalCode: cleanPostalCode,
            city: cleanCity
        )
        
        let cleanDescription =
            description.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanLegalForm =
            legalForm.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanVatId =
            vatId.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .uppercased()
        
        let cleanTaxNumber =
            taxNumber.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanPhoneNumber =
            phoneNumber.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanEmail =
            email.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanWebsiteURL =
            websiteURL.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        let cleanInstagramName =
            instagramName.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        
        guard !cleanName.isEmpty else {
            showMissingNameAlert = true
            return
        }
        
        guard !cleanBusinessId.isEmpty else {
            errorMessage = "Keine Business-ID gefunden. Bitte logge dich neu ein."
            return
        }
        
        isSaving = true
        errorMessage = nil
        
        func finishSave(finalCoverURL: String?) {
            businessStore.profile.businessName = cleanName
            businessStore.profile.category = cleanCategory
            businessStore.profile.address = cleanAddress
            businessStore.profile.description = cleanDescription
            businessStore.profile.legalForm = cleanLegalForm
            businessStore.profile.vatId = cleanVatId
            businessStore.profile.taxNumber = cleanTaxNumber
            businessStore.profile.coverImageData = coverImageData
            businessStore.profile.coverImageURL = finalCoverURL
            
            businessStore.ensurePublishStateIsValid()
            
            liveSyncService.updateBusinessProfile(
                businessId: cleanBusinessId,
                businessName: cleanName,
                category: cleanCategory,
                address: cleanAddress,
                description: cleanDescription,
                legalForm: cleanLegalForm,
                vatId: cleanVatId,
                taxNumber: cleanTaxNumber,
                coverImageURL: finalCoverURL
            ) { result in
                DispatchQueue.main.async {
                    switch result {
                    case .success:
                        saveExtraBusinessDataToFirestore(
                            phoneNumber: cleanPhoneNumber,
                            email: cleanEmail,
                            websiteURL: cleanWebsiteURL,
                            instagramName: cleanInstagramName,
                            street: cleanStreet,
                            houseNumber: cleanHouseNumber,
                            postalCode: cleanPostalCode,
                            city: cleanCity,
                            district: cleanDistrict,
                            federalState: cleanFederalState,
                            address: cleanAddress,
                            finalCoverURL: finalCoverURL
                        )
                        
                    case .failure(let error):
                        isSaving = false
                        errorMessage = error.localizedDescription
                    }
                }
            }
        }
        
        if didRemoveCoverImage {
            imageUploadService.deleteImageIfExists(
                path: coverImageStoragePath
            ) {
                finishSave(finalCoverURL: nil)
            }
            return
        }
        
        if let coverImageData {
            imageUploadService.uploadImageData(
                coverImageData,
                path: coverImageStoragePath
            ) { result in
                DispatchQueue.main.async {
                    switch result {
                    case .success(let uploadedURL):
                        coverImageURL = uploadedURL
                        finishSave(finalCoverURL: uploadedURL)
                        
                    case .failure(let error):
                        isSaving = false
                        errorMessage = error.localizedDescription
                    }
                }
            }
        } else {
            finishSave(finalCoverURL: coverImageURL)
        }
    }
    
    private func saveExtraBusinessDataToFirestore(
        phoneNumber: String,
        email: String,
        websiteURL: String,
        instagramName: String,
        street: String,
        houseNumber: String,
        postalCode: String,
        city: String,
        district: String,
        federalState: String,
        address: String,
        finalCoverURL: String?
    ) {
        let searchCityKeywords = makeSearchKeywords(
            street: street,
            houseNumber: houseNumber,
            postalCode: postalCode,
            city: city,
            district: district,
            federalState: federalState,
            country: "Deutschland",
            address: address
        )
        
        let data: [String: Any] = [
            "phoneNumber": phoneNumber,
            "email": email,
            "websiteURL": websiteURL,
            "instagramName": instagramName,
            "street": street,
            "houseNumber": houseNumber,
            "postalCode": postalCode,
            "city": city,
            "district": district,
            "federalState": federalState,
            "country": "Deutschland",
            "address": address,
            "searchCityKeywords": searchCityKeywords,
            "updatedAt": Timestamp(date: Date())
        ]
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .setData(data, merge: true) { error in
                DispatchQueue.main.async {
                    isSaving = false
                    
                    if let error {
                        errorMessage = error.localizedDescription
                        return
                    }
                    
                    coverImageURL = finalCoverURL
                    didRemoveCoverImage = false
                    showSavedAlert = true
                }
            }
    }
    
    private func makeFullAddress(
        street: String,
        houseNumber: String,
        postalCode: String,
        city: String
    ) -> String {
        let line1 = "\(street) \(houseNumber)"
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let line2 = "\(postalCode) \(city)"
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        return [line1, line2]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
    
    private func makeSearchKeywords(
        street: String,
        houseNumber: String,
        postalCode: String,
        city: String,
        district: String,
        federalState: String,
        country: String,
        address: String
    ) -> [String] {
        let baseValues = [
            street,
            houseNumber,
            postalCode,
            city,
            district,
            federalState,
            country,
            address,
            "\(postalCode) \(city)",
            "\(city) \(district)",
            "\(district) \(city)",
            "\(street) \(houseNumber)"
        ]
        
        var keywords = Set<String>()
        
        for value in baseValues {
            let normalized = normalizeSearchText(value)
            
            if !normalized.isEmpty {
                keywords.insert(normalized)
            }
            
            for word in normalized.split(separator: " ") {
                let cleanWord = String(word)
                if cleanWord.count >= 2 {
                    keywords.insert(cleanWord)
                }
            }
        }
        
        return Array(keywords).sorted()
    }
    
    private func normalizeSearchText(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .folding(options: .diacriticInsensitive, locale: .current)
            .replacingOccurrences(of: "ß", with: "ss")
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
        .padding(14)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
    }
}

// MARK: - Components

private struct BusinessEditSectionHeader: View {
    let icon: String
    let title: String
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(brandBrown)
            
            Text(title)
                .font(.system(size: 20, weight: .bold))
        }
    }
}

private struct BusinessEditTextField: View {
    let label: String
    let icon: String
    let placeholder: String
    @Binding var text: String
    var capitalization: TextInputAutocapitalization = .words
    var keyboardType: UIKeyboardType = .default
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                Text(label)
                    .font(.caption.bold())
            }
            .foregroundColor(brandBrown)
            
            TextField(placeholder, text: $text)
                .font(.system(size: 16))
                .keyboardType(keyboardType)
                .textInputAutocapitalization(capitalization)
                .autocorrectionDisabled()
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                )
        }
    }
}

private struct BusinessEditMenuField: View {
    let label: String
    let icon: String
    let placeholder: String
    @Binding var selection: String
    let options: [String]
    
    @State private var showOptions = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var displayText: String {
        selection.isEmpty ? placeholder : selection
    }
    
    private var displayColor: Color {
        selection.isEmpty ? Color.gray.opacity(0.55) : Color.primary
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                Text(label)
                    .font(.caption.bold())
            }
            .foregroundColor(brandBrown)
            
            Button(action: {
                showOptions = true
            }) {
                HStack {
                    Text(displayText)
                        .font(.system(size: 16))
                        .foregroundColor(displayColor)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(brandBrown.opacity(0.75))
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .confirmationDialog(
                placeholder,
                isPresented: $showOptions,
                titleVisibility: .visible
            ) {
                ForEach(options, id: \.self) { option in
                    Button(option) {
                        selection = option
                    }
                }
                
                if !selection.isEmpty {
                    Button("Auswahl entfernen", role: .destructive) {
                        selection = ""
                    }
                }
                
                Button("Abbrechen", role: .cancel) { }
            }
        }
    }
}

private struct BusinessEditTextArea: View {
    let label: String
    let icon: String
    let placeholder: String
    @Binding var text: String
    let height: CGFloat
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                Text(label)
                    .font(.caption.bold())
            }
            .foregroundColor(brandBrown)
            
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(.system(size: 16))
                        .foregroundColor(.gray.opacity(0.5))
                        .padding(.horizontal, 15)
                        .padding(.vertical, 15)
                }
                
                TextEditor(text: $text)
                    .font(.system(size: 16))
                    .frame(height: height)
                    .padding(10)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
            }
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

// MARK: - Style

private extension View {
    func businessEditCardStyle() -> some View {
        self
            .padding(22)
            .background(Color.white)
            .cornerRadius(20)
            .shadow(
                color: Color.black.opacity(0.05),
                radius: 12,
                x: 0,
                y: 7
            )
    }
}
