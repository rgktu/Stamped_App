import SwiftUI
import PhotosUI
import UIKit

struct BusinessProfileEditView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var businessName = ""
    @State private var category = ""
    @State private var address = ""
    @State private var description = ""
    @State private var legalForm = ""
    @State private var vatId = ""
    @State private var taxNumber = ""
    
    @State private var coverImageData: Data? = nil
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    
    @State private var showSavedAlert = false
    @State private var showMissingNameAlert = false
    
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
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var canSave: Bool {
        !businessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                header
                
                coverImageSection
                
                publicInformationCard
                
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
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        coverImageData = data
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
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundColor(.black)
            }
            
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
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.black.opacity(0.06), lineWidth: 1)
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
                        .shadow(color: brandBrown.opacity(0.25), radius: 10, x: 0, y: 5)
                }
                .padding(14)
            }
            
            if coverImageData != nil {
                Button(role: .destructive) {
                    withAnimation(.spring()) {
                        coverImageData = nil
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "trash")
                        Text("Titelbild entfernen")
                    }
                    .font(.system(size: 14, weight: .semibold))
                }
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
        } else {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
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
            
            BusinessEditTextArea(
                label: "GESCHÄFTSADRESSE",
                icon: "location",
                placeholder: "Straße, Hausnummer, PLZ und Stadt",
                text: $address,
                height: 90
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
                    Image(systemName: "square.and.arrow.down")
                    Text("Profil aktualisieren")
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
            
            Color.clear.frame(height: 95)
        }
        .background(.ultraThinMaterial)
    }
    
    private var businessTypeTitle: String {
        let cleanCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        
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
    }
    
    private func saveProfile() {
        let cleanName = businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty else {
            showMissingNameAlert = true
            return
        }
        
        businessStore.profile.businessName = cleanName
        businessStore.profile.category = category.trimmingCharacters(in: .whitespacesAndNewlines)
        businessStore.profile.address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        businessStore.profile.description = description.trimmingCharacters(in: .whitespacesAndNewlines)
        businessStore.profile.legalForm = legalForm.trimmingCharacters(in: .whitespacesAndNewlines)
        businessStore.profile.vatId = vatId
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        businessStore.profile.taxNumber = taxNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        businessStore.profile.coverImageData = coverImageData
        
        showSavedAlert = true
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
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                Text(label)
                    .font(.caption.bold())
            }
            .foregroundColor(brandBrown)
            
            Menu {
                ForEach(options, id: \.self) { option in
                    Button(option) {
                        selection = option
                    }
                }
            } label: {
                HStack {
                    Text(selection.isEmpty ? placeholder : selection)
                        .foregroundColor(selection.isEmpty ? .gray : .primary)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .font(.system(size: 16))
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
            .shadow(color: Color.black.opacity(0.05), radius: 12, x: 0, y: 7)
    }
}
