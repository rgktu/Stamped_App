import SwiftUI
import PhotosUI
import UIKit

struct StampCardDesignView: View {
    @Binding var selectedShape: StampShape
    @Binding var selectedMaterial: StampCardMaterial
    @Binding var logoImageData: Data?
    @Binding var backgroundImageData: Data?
    @Binding var logoImageURL: String?
    @Binding var backgroundImageURL: String?
    @Binding var logoImageStoragePath: String?
    @Binding var backgroundImageStoragePath: String?
    @Binding var stampColorHex: String
    @Binding var roundness: Double
    @Binding var inkDensity: Double
    @Binding var selectedVisualMaterialKey: String
    @Binding var customMaterialHex: String
    
    let previewTitle: String
    let previewRewardText: String
    let previewRequiredStamps: Int
    let previewStampsPerPurchase: Int
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var draftShape: StampShape
    @State private var draftMaterial: StampCardMaterial
    @State private var draftLogoImageData: Data?
    @State private var draftBackgroundImageData: Data?
    @State private var draftLogoImageURL: String?
    @State private var draftBackgroundImageURL: String?
    @State private var draftLogoImageStoragePath: String?
    @State private var draftBackgroundImageStoragePath: String?
    @State private var draftStampColorHex: String
    @State private var draftRoundness: Double
    @State private var draftInkDensity: Double
    @State private var draftSelectedVisualMaterialKey: String
    @State private var draftCustomMaterialHex: String
    
    @State private var selectedLogoPhotoItem: PhotosPickerItem?
    @State private var selectedBackgroundPhotoItem: PhotosPickerItem?
    @State private var showLogoPicker = false
    @State private var showBackgroundPicker = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private let quickStampColors = [
        "#8B5E3C",
        "#1F2A44",
        "#E2554A",
        "#7B5CE6",
        "#E8A23A",
        "#00A388"
    ]
    
    init(
        selectedShape: Binding<StampShape>,
        selectedMaterial: Binding<StampCardMaterial>,
        logoImageData: Binding<Data?>,
        backgroundImageData: Binding<Data?>,
        logoImageURL: Binding<String?>,
        backgroundImageURL: Binding<String?>,
        logoImageStoragePath: Binding<String?>,
        backgroundImageStoragePath: Binding<String?>,
        stampColorHex: Binding<String>,
        roundness: Binding<Double>,
        inkDensity: Binding<Double>,
        selectedVisualMaterialKey: Binding<String>,
        customMaterialHex: Binding<String>,
        previewTitle: String,
        previewRewardText: String,
        previewRequiredStamps: Int,
        previewStampsPerPurchase: Int
    ) {
        self._selectedShape = selectedShape
        self._selectedMaterial = selectedMaterial
        self._logoImageData = logoImageData
        self._backgroundImageData = backgroundImageData
        self._logoImageURL = logoImageURL
        self._backgroundImageURL = backgroundImageURL
        self._logoImageStoragePath = logoImageStoragePath
        self._backgroundImageStoragePath = backgroundImageStoragePath
        self._stampColorHex = stampColorHex
        self._roundness = roundness
        self._inkDensity = inkDensity
        self._selectedVisualMaterialKey = selectedVisualMaterialKey
        self._customMaterialHex = customMaterialHex
        
        self.previewTitle = previewTitle
        self.previewRewardText = previewRewardText
        self.previewRequiredStamps = previewRequiredStamps
        self.previewStampsPerPurchase = previewStampsPerPurchase
        
        self._draftShape = State(initialValue: selectedShape.wrappedValue)
        self._draftMaterial = State(initialValue: selectedMaterial.wrappedValue)
        self._draftLogoImageData = State(initialValue: logoImageData.wrappedValue)
        self._draftBackgroundImageData = State(initialValue: backgroundImageData.wrappedValue)
        self._draftLogoImageURL = State(initialValue: logoImageURL.wrappedValue)
        self._draftBackgroundImageURL = State(initialValue: backgroundImageURL.wrappedValue)
        self._draftLogoImageStoragePath = State(initialValue: logoImageStoragePath.wrappedValue)
        self._draftBackgroundImageStoragePath = State(initialValue: backgroundImageStoragePath.wrappedValue)
        self._draftStampColorHex = State(initialValue: stampColorHex.wrappedValue)
        self._draftRoundness = State(initialValue: roundness.wrappedValue)
        self._draftInkDensity = State(initialValue: inkDensity.wrappedValue)
        self._draftSelectedVisualMaterialKey = State(initialValue: selectedVisualMaterialKey.wrappedValue)
        self._draftCustomMaterialHex = State(initialValue: customMaterialHex.wrappedValue)
    }
    
    private var accentColor: Color {
        Color(hex: draftStampColorHex) ?? brandBrown
    }
    
    private var backgroundOptions: [BackgroundOption] {
        [
            BackgroundOption(
                key: "customColor",
                title: "Eigene Farbe auswählen",
                subtitle: "Selbst wählen",
                type: .customColor,
                startHex: draftCustomMaterialHex,
                endHex: draftCustomMaterialHex,
                linkedMaterial: .kraft
            ),
            BackgroundOption(
                key: "mocha",
                title: "Mocha Verlauf",
                subtitle: "Warm & klassisch",
                type: .gradient,
                startHex: "#C8A27A",
                endHex: "#8B5E3C",
                linkedMaterial: .kraft
            ),
            BackgroundOption(
                key: "creamSunset",
                title: "Cream Sunset",
                subtitle: "Sanft & edel",
                type: .gradient,
                startHex: "#F2E1C2",
                endHex: "#D6A77A",
                linkedMaterial: .classicWhite
            ),
            BackgroundOption(
                key: "berry",
                title: "Berry Glow",
                subtitle: "Lebendig",
                type: .gradient,
                startHex: "#D96C75",
                endHex: "#F2B880",
                linkedMaterial: .classicWhite
            ),
            BackgroundOption(
                key: "ocean",
                title: "Ocean",
                subtitle: "Modern",
                type: .gradient,
                startHex: "#355C7D",
                endHex: "#6C8FB3",
                linkedMaterial: .classicWhite
            ),
            BackgroundOption(
                key: "emerald",
                title: "Emerald",
                subtitle: "Frisch",
                type: .gradient,
                startHex: "#159B86",
                endHex: "#7AD3C2",
                linkedMaterial: .recycling
            ),
            BackgroundOption(
                key: "violet",
                title: "Violet",
                subtitle: "Kreativ",
                type: .gradient,
                startHex: "#7A5AF8",
                endHex: "#C084FC",
                linkedMaterial: .classicWhite
            ),
            BackgroundOption(
                key: "backgroundImage",
                title: "Eigenes Hintergrundbild",
                subtitle: "Bild hochladen",
                type: .backgroundImage,
                startHex: "#FFFFFF",
                endHex: "#F4F4F4",
                linkedMaterial: .classicWhite
            )
        ]
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                header
                
                StampCardLivePreview(
                    title: previewTitle,
                    rewardText: previewRewardText,
                    requiredStamps: previewRequiredStamps,
                    stampsPerPurchase: previewStampsPerPurchase,
                    currentStamps: previewStampsPerPurchase,
                    selectedShape: draftShape,
                    logoImageData: draftLogoImageData,
                    backgroundImageData: draftBackgroundImageData,
                    logoImageURL: draftLogoImageURL,
                    backgroundImageURL: draftBackgroundImageURL,
                    stampColorHex: draftStampColorHex,
                    roundness: draftRoundness,
                    inkDensity: draftInkDensity,
                    selectedVisualMaterialKey: draftSelectedVisualMaterialKey,
                    customMaterialHex: draftCustomMaterialHex,
                    height: 205
                )
                
                shapeSection
                backgroundSection
                slidersSection
                colorSection
                infoSection
                confirmButton
                
                Spacer(minLength: 130)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .background(Color(.systemGray6).opacity(0.45))
        .navigationBarBackButtonHidden(true)
        .photosPicker(
            isPresented: $showLogoPicker,
            selection: $selectedLogoPhotoItem,
            matching: .images
        )
        .photosPicker(
            isPresented: $showBackgroundPicker,
            selection: $selectedBackgroundPhotoItem,
            matching: .images
        )
        .onChange(of: selectedLogoPhotoItem) { _, newItem in
            guard let newItem else { return }
            
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        draftLogoImageData = data
                        draftLogoImageURL = nil
                        draftLogoImageStoragePath = nil
                        draftShape = .custom
                    }
                }
                
                await MainActor.run {
                    selectedLogoPhotoItem = nil
                }
            }
        }
        .onChange(of: selectedBackgroundPhotoItem) { _, newItem in
            guard let newItem else { return }
            
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        draftBackgroundImageData = data
                        draftBackgroundImageURL = nil
                        draftBackgroundImageStoragePath = nil
                        draftSelectedVisualMaterialKey = "backgroundImage"
                        draftMaterial = .classicWhite
                    }
                }
                
                await MainActor.run {
                    selectedBackgroundPhotoItem = nil
                }
            }
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.black)
                    .frame(width: 40, height: 40)
                    .background(Color.white)
                    .clipShape(Circle())
            }
            
            Spacer()
            
            Text("Stempelkarte designen")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Color.clear.frame(width: 40, height: 40)
        }
    }
    
    private var shapeSection: some View {
        DesignSectionCard(title: "Stempel-Symbol", systemImage: "seal") {
            HStack(spacing: 10) {
                shapeButton(.coffee, title: "Coffee")
                shapeButton(.star, title: "Star")
                shapeButton(.heart, title: "Heart")
                customShapeButton
            }
        }
    }
    
    private func shapeButton(_ shape: StampShape, title: String) -> some View {
        Button {
            draftShape = shape
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(draftShape == shape ? accentColor : Color(.systemGray6))
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: shape.systemImage)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(draftShape == shape ? .white : .gray)
                }
                
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(draftShape == shape ? accentColor : .gray)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
    
    private var customShapeButton: some View {
        Button {
            showLogoPicker = true
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(draftShape == .custom ? accentColor : Color(.systemGray6))
                        .frame(width: 56, height: 56)
                    
                    Circle()
                        .stroke(
                            draftShape == .custom ? Color.white.opacity(0.9) : Color.gray.opacity(0.25),
                            style: StrokeStyle(lineWidth: 2, dash: draftShape == .custom ? [] : [6, 4])
                        )
                        .frame(width: 48, height: 48)
                    
                    if let draftLogoImageData,
                       let uiImage = UIImage(data: draftLogoImageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 28, height: 28)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    } else if let draftLogoImageURL,
                              let url = URL(string: draftLogoImageURL) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                                    .scaleEffect(0.65)
                                    .tint(draftShape == .custom ? .white : accentColor)
                                
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 28, height: 28)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                
                            case .failure:
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(draftShape == .custom ? .white : .gray)
                                
                            @unknown default:
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(draftShape == .custom ? .white : .gray)
                            }
                        }
                    } else {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(draftShape == .custom ? .white : .gray)
                    }
                }
                
                Text("Custom")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(draftShape == .custom ? accentColor : .gray)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
    
    private var backgroundSection: some View {
        DesignSectionCard(title: "Hintergrund", systemImage: "square.fill.on.square.fill") {
            VStack(alignment: .leading, spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(backgroundOptions) { option in
                            backgroundOptionCard(option)
                        }
                    }
                    .padding(.vertical, 2)
                }
                
                if draftSelectedVisualMaterialKey == "customColor" {
                    customColorEditor
                }
                
                if draftSelectedVisualMaterialKey == "backgroundImage" {
                    backgroundImageInfo
                }
            }
        }
    }
    
    private func backgroundOptionCard(_ option: BackgroundOption) -> some View {
        Button {
            draftSelectedVisualMaterialKey = option.key
            draftMaterial = option.linkedMaterial
            
            if option.type == .backgroundImage {
                showBackgroundPicker = true
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.clear)
                        .frame(width: 128, height: 86)
                        .overlay(backgroundPreview(option))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(
                                    draftSelectedVisualMaterialKey == option.key ? accentColor : Color.black.opacity(0.08),
                                    lineWidth: draftSelectedVisualMaterialKey == option.key ? 3 : 1
                                )
                        )
                    
                    if draftSelectedVisualMaterialKey == option.key {
                        Circle()
                            .fill(accentColor)
                            .frame(width: 24, height: 24)
                            .overlay(
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                            )
                            .padding(6)
                    }
                }
                
                Text(option.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                
                Text(option.subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }
            .frame(width: 128, alignment: .leading)
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private func backgroundPreview(_ option: BackgroundOption) -> some View {
        switch option.type {
        case .customColor:
            Color(hex: draftCustomMaterialHex) ?? Color(red: 0.78, green: 0.64, blue: 0.48)
            
        case .gradient:
            LinearGradient(
                colors: [
                    Color(hex: option.startHex) ?? .brown,
                    Color(hex: option.endHex) ?? .orange
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
        case .backgroundImage:
            if let draftBackgroundImageData,
               let uiImage = UIImage(data: draftBackgroundImageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else if let draftBackgroundImageURL,
                      let url = URL(string: draftBackgroundImageURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        LinearGradient(
                            colors: [Color.gray.opacity(0.15), Color.gray.opacity(0.30)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .overlay(
                            ProgressView()
                                .tint(.white)
                        )
                        
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                        
                    case .failure:
                        LinearGradient(
                            colors: [Color.gray.opacity(0.15), Color.gray.opacity(0.30)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .overlay(
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(.white)
                        )
                        
                    @unknown default:
                        LinearGradient(
                            colors: [Color.gray.opacity(0.15), Color.gray.opacity(0.30)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                }
            } else {
                LinearGradient(
                    colors: [Color.gray.opacity(0.15), Color.gray.opacity(0.30)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay(
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.white)
                )
            }
        }
    }
    
    private var customColorEditor: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Eigene Farbe")
                    .font(.system(size: 14, weight: .bold))
                
                Spacer()
                
                ColorPicker("", selection: Binding(
                    get: {
                        Color(hex: draftCustomMaterialHex) ?? Color(red: 0.78, green: 0.64, blue: 0.48)
                    },
                    set: { newColor in
                        draftCustomMaterialHex = newColor.toHex() ?? draftCustomMaterialHex
                    }
                ), supportsOpacity: false)
                .labelsHidden()
            }
            
            HStack(spacing: 10) {
                TextField("#C8A27A", text: $draftCustomMaterialHex)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(hex: draftCustomMaterialHex) ?? .white)
                    .frame(width: 42, height: 42)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.black.opacity(0.08), lineWidth: 1)
                    )
            }
        }
        .padding(12)
        .background(Color(.systemGray6).opacity(0.65))
        .cornerRadius(16)
    }
    
    private var backgroundImageInfo: some View {
        HStack(spacing: 10) {
            Image(systemName: "photo")
                .foregroundColor(accentColor)
            
            Text("Dein Bild wird automatisch zugeschnitten und im Kartenformat dargestellt.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(3)
            
            Spacer()
            
            Button("Neu wählen") {
                showBackgroundPicker = true
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(accentColor)
        }
        .padding(12)
        .background(Color(.systemGray6).opacity(0.65))
        .cornerRadius(16)
    }
    
    private var slidersSection: some View {
        HStack(spacing: 12) {
            MiniSliderCard(
                title: "Rundung",
                leadingText: "Eckig",
                trailingText: "Rund",
                value: $draftRoundness,
                accentColor: accentColor
            )
            
            MiniSliderCard(
                title: "Intensität",
                leadingText: "Leicht",
                trailingText: "Stark",
                value: $draftInkDensity,
                accentColor: accentColor
            )
        }
    }
    
    private var colorSection: some View {
        DesignSectionCard(title: "Stempelfarbe", systemImage: "paintpalette") {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    ForEach(quickStampColors, id: \.self) { hex in
                        Button {
                            draftStampColorHex = hex
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(Color(hex: hex) ?? brandBrown)
                                    .frame(width: 40, height: 40)
                                
                                if normalizedHex(draftStampColorHex) == normalizedHex(hex) {
                                    Circle()
                                        .stroke(Color.white, lineWidth: 3)
                                        .frame(width: 31, height: 31)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                HStack(spacing: 10) {
                    Image(systemName: "number")
                        .foregroundColor(.gray)
                    
                    TextField("#8B5E3C", text: $draftStampColorHex)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.system(size: 15, weight: .medium, design: .monospaced))
                    
                    ColorPicker("", selection: Binding(
                        get: {
                            Color(hex: draftStampColorHex) ?? brandBrown
                        },
                        set: { newColor in
                            draftStampColorHex = newColor.toHex() ?? draftStampColorHex
                        }
                    ), supportsOpacity: false)
                    .labelsHidden()
                }
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(14)
            }
        }
    }
    
    private var infoSection: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle")
                .foregroundColor(accentColor)
            
            Text("Custom beim Stempel-Symbol bedeutet: eigenes Logo hochladen. Beim Hintergrund kannst du eigene Farbe, Verläufe oder ein eigenes Bild nutzen.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(3)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.black.opacity(0.04), lineWidth: 1)
        )
    }
    
    private var confirmButton: some View {
        Button(action: saveDesignAndDismiss) {
            HStack(spacing: 10) {
                Text("Design bestätigen & weiter")
                Image(systemName: "arrow.right")
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(accentColor)
            .cornerRadius(18)
            .shadow(color: accentColor.opacity(0.20), radius: 12, x: 0, y: 6)
        }
        .padding(.top, 6)
    }
    
    private func saveDesignAndDismiss() {
        selectedShape = draftShape
        selectedMaterial = draftMaterial
        logoImageData = draftLogoImageData
        backgroundImageData = draftBackgroundImageData
        logoImageURL = draftLogoImageURL
        backgroundImageURL = draftBackgroundImageURL
        logoImageStoragePath = draftLogoImageStoragePath
        backgroundImageStoragePath = draftBackgroundImageStoragePath
        stampColorHex = draftStampColorHex
        roundness = draftRoundness
        inkDensity = draftInkDensity
        selectedVisualMaterialKey = draftSelectedVisualMaterialKey
        customMaterialHex = draftCustomMaterialHex
        
        dismiss()
    }
    
    private func normalizedHex(_ value: String) -> String {
        let cleaned = value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        
        return cleaned.hasPrefix("#") ? cleaned : "#\(cleaned)"
    }
}

// MARK: - Background Option

private struct BackgroundOption: Identifiable {
    let id = UUID()
    let key: String
    let title: String
    let subtitle: String
    let type: BackgroundOptionType
    let startHex: String
    let endHex: String
    let linkedMaterial: StampCardMaterial
}

private enum BackgroundOptionType {
    case customColor
    case gradient
    case backgroundImage
}

// MARK: - Section Card

private struct DesignSectionCard<Content: View>: View {
    let title: String
    let systemImage: String
    let content: Content
    
    init(title: String, systemImage: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .foregroundColor(Color(red: 0.45, green: 0.31, blue: 0.22))
                
                Text(title)
                    .font(.system(size: 18, weight: .bold))
            }
            
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(22)
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.black.opacity(0.04), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Mini Slider

private struct MiniSliderCard: View {
    let title: String
    let leadingText: String
    let trailingText: String
    @Binding var value: Double
    let accentColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .bold))
                .tracking(1.2)
                .foregroundColor(.gray)
            
            HStack {
                Text(leadingText)
                    .font(.system(size: 12, weight: .semibold))
                
                Spacer()
                
                Text(trailingText)
                    .font(.system(size: 12, weight: .semibold))
            }
            
            Slider(value: $value, in: 0.0...1.0)
                .tint(accentColor)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(22)
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.black.opacity(0.04), lineWidth: 1)
        )
    }
}

private extension Color {
    func toHex() -> String? {
        #if canImport(UIKit)
        let uiColor = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        guard uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return nil
        }

        return String(
            format: "#%02X%02X%02X",
            Int(red * 255),
            Int(green * 255),
            Int(blue * 255)
        )
        #else
        return nil
        #endif
    }
}
