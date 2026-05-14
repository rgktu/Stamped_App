import SwiftUI
import UIKit

struct CreateStampCardView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    private let editingCard: StampCard?
    
    @State private var title: String
    @State private var rewardText: String
    @State private var stampsPerPurchase: Int
    @State private var requiredStamps: Int
    
    @State private var selectedShape: StampShape
    @State private var selectedMaterial: StampCardMaterial
    @State private var logoImageData: Data?
    @State private var backgroundImageData: Data?
    @State private var logoImageURL: String?
    @State private var backgroundImageURL: String?
    @State private var logoImageStoragePath: String?
    @State private var backgroundImageStoragePath: String?
    @State private var stampColorHex: String
    @State private var roundness: Double
    @State private var inkDensity: Double
    @State private var selectedVisualMaterialKey: String
    @State private var customMaterialHex: String
    
    @State private var showDesignView = false
    @State private var showMissingDataAlert = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var existingCardFromStore: StampCard? {
        businessStore.managedStampCard
    }
    
    private var cardToEdit: StampCard? {
        editingCard ?? existingCardFromStore
    }
    
    private var isEditing: Bool {
        cardToEdit != nil
    }
    
    init(editingCard: StampCard? = nil) {
        self.editingCard = editingCard
        
        _title = State(initialValue: editingCard?.title ?? "Kaffee-Liebhaber")
        _rewardText = State(initialValue: editingCard?.rewardText ?? "")
        _stampsPerPurchase = State(initialValue: editingCard?.stampsPerPurchase ?? 1)
        _requiredStamps = State(initialValue: editingCard?.requiredStamps ?? 10)
        
        _selectedShape = State(initialValue: editingCard?.stampShape ?? .coffee)
        _selectedMaterial = State(initialValue: editingCard?.cardMaterial ?? .kraft)
        _logoImageData = State(initialValue: editingCard?.logoImageData)
        _backgroundImageData = State(initialValue: editingCard?.backgroundImageData)
        _logoImageURL = State(initialValue: editingCard?.logoImageURL)
        _backgroundImageURL = State(initialValue: editingCard?.backgroundImageURL)
        _logoImageStoragePath = State(initialValue: editingCard?.logoImageStoragePath)
        _backgroundImageStoragePath = State(initialValue: editingCard?.backgroundImageStoragePath)
        _stampColorHex = State(initialValue: editingCard?.stampColorHex ?? "#8B5E3C")
        _roundness = State(initialValue: editingCard?.roundness ?? 0.70)
        _inkDensity = State(initialValue: editingCard?.inkDensity ?? 0.85)
        _selectedVisualMaterialKey = State(initialValue: editingCard?.selectedVisualMaterialKey ?? "customColor")
        _customMaterialHex = State(initialValue: editingCard?.customMaterialHex ?? "#C8A27A")
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                header
                
                Button {
                    showDesignView = true
                } label: {
                    StampCardLivePreview(
                        title: title,
                        rewardText: rewardText,
                        requiredStamps: requiredStamps,
                        stampsPerPurchase: stampsPerPurchase,
                        currentStamps: stampsPerPurchase,
                        selectedShape: selectedShape,
                        logoImageData: logoImageData,
                        backgroundImageData: backgroundImageData,
                        logoImageURL: logoImageURL,
                        backgroundImageURL: backgroundImageURL,
                        stampColorHex: stampColorHex,
                        roundness: roundness,
                        inkDensity: inkDensity,
                        selectedVisualMaterialKey: selectedVisualMaterialKey,
                        customMaterialHex: customMaterialHex,
                        height: 190
                    )
                }
                .buttonStyle(.plain)
                
                detailsSection
                
                infoBox
                
                saveButton
                
                Spacer(minLength: 140)
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, 30)
        }
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $showDesignView) {
            StampCardDesignView(
                selectedShape: $selectedShape,
                selectedMaterial: $selectedMaterial,
                logoImageData: $logoImageData,
                backgroundImageData: $backgroundImageData,
                logoImageURL: $logoImageURL,
                backgroundImageURL: $backgroundImageURL,
                logoImageStoragePath: $logoImageStoragePath,
                backgroundImageStoragePath: $backgroundImageStoragePath,
                stampColorHex: $stampColorHex,
                roundness: $roundness,
                inkDensity: $inkDensity,
                selectedVisualMaterialKey: $selectedVisualMaterialKey,
                customMaterialHex: $customMaterialHex,
                previewTitle: title,
                previewRewardText: rewardText,
                previewRequiredStamps: requiredStamps,
                previewStampsPerPurchase: stampsPerPurchase
            )
        }
        .onAppear {
            applyExistingCardIfNeeded()
        }
        .alert("Angaben fehlen", isPresented: $showMissingDataAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Bitte gib eine Belohnung ein, bevor du die Stempelkarte speicherst.")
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
            
            Text(isEditing ? "Stempelkarte verwalten" : "Stempelkarte erstellen")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
    }
    
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 10) {
                Image(systemName: "gearshape")
                    .foregroundColor(brandBrown)
                
                Text("Details der Karte")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
            }
            
            VStack(alignment: .leading, spacing: 10) {
                Text("TITEL")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(1.2)
                    .foregroundColor(.gray)
                
                TextField("z. B. Kaffee-Liebhaber", text: $title)
                    .font(.system(size: 16))
                    .padding()
                    .background(Color.white)
                    .cornerRadius(15)
            }
            
            VStack(alignment: .leading, spacing: 10) {
                Text("BELOHNUNG")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(1.2)
                    .foregroundColor(.gray)
                
                TextField("z. B. Gratis Kaffee oder 5€ Rabatt", text: $rewardText)
                    .font(.system(size: 16))
                    .padding()
                    .background(Color.white)
                    .cornerRadius(15)
            }
            
            VStack(spacing: 0) {
                counterRow(
                    title: "Stempel pro Kauf",
                    subtitle: "Wie viele Stempel ein Scan gibt",
                    value: $stampsPerPurchase,
                    range: 1...10
                )
                
                Divider()
                
                counterRow(
                    title: "Benötigte Stempel",
                    subtitle: "Ziel für die Belohnung",
                    value: $requiredStamps,
                    range: 1...30
                )
            }
            .background(Color.white)
            .cornerRadius(18)
            
            Button(action: {
                showDesignView = true
            }) {
                HStack {
                    Image(systemName: "paintpalette")
                    Text("Design anpassen")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(brandBrown)
                .padding(18)
                .background(Color.white)
                .cornerRadius(18)
            }
        }
    }
    
    private func counterRow(
        title: String,
        subtitle: String,
        value: Binding<Int>,
        range: ClosedRange<Int>
    ) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            HStack(spacing: 16) {
                Button(action: {
                    if value.wrappedValue > range.lowerBound {
                        value.wrappedValue -= 1
                    }
                }) {
                    Image(systemName: "minus")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(brandBrown)
                        .frame(width: 36, height: 36)
                        .background(Color(.systemGray6))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                
                Text("\(value.wrappedValue)")
                    .font(.system(size: 22, weight: .bold))
                    .frame(width: 34)
                
                Button(action: {
                    if value.wrappedValue < range.upperBound {
                        value.wrappedValue += 1
                    }
                }) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(brandBrown)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
    }
    
    private var infoBox: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(brandBrown)
            
            Text("Pro Geschäft gibt es nur eine Stempelkarte. Beim Speichern wird diese Karte erstellt oder die bestehende Karte aktualisiert.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .lineSpacing(3)
        }
        .padding(16)
        .background(brandBrown.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(brandBrown.opacity(0.20), lineWidth: 1)
        )
        .cornerRadius(16)
    }
    
    private var saveButton: some View {
        Button(action: saveCard) {
            HStack(spacing: 10) {
                Image(systemName: isEditing ? "checkmark.circle" : "plus.circle")
                Text(isEditing ? "Änderungen speichern" : "Stempelkarte speichern")
            }
            .font(.system(size: 18, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(brandBrown)
            .cornerRadius(18)
            .shadow(color: brandBrown.opacity(0.25), radius: 14, x: 0, y: 8)
        }
        .buttonStyle(.plain)
    }
    
    private func applyExistingCardIfNeeded() {
        guard editingCard == nil else { return }
        guard let existingCard = businessStore.managedStampCard else { return }
        
        title = existingCard.title
        rewardText = existingCard.rewardText
        stampsPerPurchase = existingCard.stampsPerPurchase
        requiredStamps = existingCard.requiredStamps
        selectedShape = existingCard.stampShape
        selectedMaterial = existingCard.cardMaterial
        logoImageData = existingCard.logoImageData
        backgroundImageData = existingCard.backgroundImageData
        logoImageURL = existingCard.logoImageURL
        backgroundImageURL = existingCard.backgroundImageURL
        logoImageStoragePath = existingCard.logoImageStoragePath
        backgroundImageStoragePath = existingCard.backgroundImageStoragePath
        stampColorHex = existingCard.stampColorHex
        roundness = existingCard.roundness
        inkDensity = existingCard.inkDensity
        selectedVisualMaterialKey = existingCard.selectedVisualMaterialKey
        customMaterialHex = existingCard.customMaterialHex
    }
    
    private func saveCard() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanReward = rewardText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanReward.isEmpty else {
            showMissingDataAlert = true
            return
        }
        
        if let card = cardToEdit {
            var updatedCard = card
            
            updatedCard.title = cleanTitle.isEmpty ? "Stempelkarte" : cleanTitle
            updatedCard.rewardText = cleanReward
            updatedCard.stampsPerPurchase = max(1, stampsPerPurchase)
            updatedCard.requiredStamps = max(1, requiredStamps)
            updatedCard.stampShape = selectedShape
            updatedCard.cardMaterial = selectedMaterial
            updatedCard.logoImageData = logoImageData
            updatedCard.backgroundImageData = backgroundImageData
            updatedCard.logoImageURL = logoImageURL
            updatedCard.backgroundImageURL = backgroundImageURL
            updatedCard.logoImageStoragePath = logoImageStoragePath
            updatedCard.backgroundImageStoragePath = backgroundImageStoragePath
            updatedCard.stampColorHex = stampColorHex
            updatedCard.roundness = roundness
            updatedCard.inkDensity = inkDensity
            updatedCard.selectedVisualMaterialKey = selectedVisualMaterialKey
            updatedCard.customMaterialHex = customMaterialHex
            updatedCard.isDraft = false
            updatedCard.isActive = true
            
            businessStore.updateStampCard(updatedCard)
        } else {
            businessStore.addStampCard(
                title: cleanTitle.isEmpty ? "Stempelkarte" : cleanTitle,
                rewardText: cleanReward,
                stampsPerPurchase: stampsPerPurchase,
                requiredStamps: requiredStamps,
                stampShape: selectedShape,
                cardMaterial: selectedMaterial,
                logoImageData: logoImageData,
                backgroundImageData: backgroundImageData,
                logoImageURL: logoImageURL,
                backgroundImageURL: backgroundImageURL,
                logoImageStoragePath: logoImageStoragePath,
                backgroundImageStoragePath: backgroundImageStoragePath,
                stampColorHex: stampColorHex,
                roundness: roundness,
                inkDensity: inkDensity,
                selectedVisualMaterialKey: selectedVisualMaterialKey,
                customMaterialHex: customMaterialHex,
                isDraft: false
            )
        }
        
        dismiss()
    }
}
