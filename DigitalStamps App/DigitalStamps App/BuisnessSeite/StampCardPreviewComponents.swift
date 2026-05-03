import SwiftUI
import UIKit

struct StampCardLivePreview: View {
    let title: String
    let rewardText: String
    let requiredStamps: Int
    let stampsPerPurchase: Int
    let selectedShape: StampShape
    let logoImageData: Data?
    let backgroundImageData: Data?
    let stampColorHex: String
    let roundness: Double
    let inkDensity: Double
    let selectedVisualMaterialKey: String
    let customMaterialHex: String
    
    var height: CGFloat = 190
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var stampColor: Color {
        Color(hex: stampColorHex) ?? brandBrown
    }
    
    private var previewCornerRadius: CGFloat {
        18 + CGFloat(roundness * 10)
    }
    
    private var stampOpacity: Double {
        max(0.30, min(1.0, inkDensity))
    }
    
    private var stampCount: Int {
        max(1, min(requiredStamps, 30))
    }
    
    private var filledCount: Int {
        max(0, min(stampsPerPurchase, stampCount))
    }
    
    private var stampSize: CGFloat {
        if stampCount <= 6 {
            return 32
        } else if stampCount <= 12 {
            return 28
        } else if stampCount <= 18 {
            return 23
        } else {
            return 20
        }
    }
    
    private var gridColumns: [GridItem] {
        Array(
            repeating: GridItem(.fixed(stampSize), spacing: stampCount > 18 ? 4 : 6),
            count: min(stampCount, 6)
        )
    }
    
    var body: some View {
        ZStack {
            backgroundLayer
            
            VStack(alignment: .leading, spacing: 12) {
                Text("LIVE VORSCHAU")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.6)
                    .foregroundColor(.white.opacity(0.82))
                
                Text(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Stempelkarte" : title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                
                LazyVGrid(columns: gridColumns, alignment: .leading, spacing: stampCount > 18 ? 4 : 6) {
                    ForEach(0..<stampCount, id: \.self) { index in
                        stampSlot(index: index)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Text("Belohnung: \(rewardText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Noch keine Belohnung" : rewardText)")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                
                Spacer(minLength: 0)
            }
            .padding(22)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: previewCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: previewCornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.12), radius: 16, x: 0, y: 8)
    }
    
    @ViewBuilder
    private var backgroundLayer: some View {
        if selectedVisualMaterialKey == "backgroundImage",
           let backgroundImageData,
           let uiImage = UIImage(data: backgroundImageData) {
            GeometryReader { geometry in
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                    .overlay(Color.black.opacity(0.24))
            }
        } else {
            previewGradient
        }
    }
    
    private var previewGradient: LinearGradient {
        let pair = gradientPair(for: selectedVisualMaterialKey)
        
        return LinearGradient(
            colors: [pair.start, pair.end],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    @ViewBuilder
    private func stampSlot(index: Int) -> some View {
        let rewardIndex = stampCount - 1
        let isRewardSlot = stampCount > 1 && index == rewardIndex
        let isFilled = index < filledCount && !isRewardSlot
        
        RoundedRectangle(cornerRadius: 8 + CGFloat(roundness * 14), style: .continuous)
            .fill(isFilled ? Color.white.opacity(0.12) : Color.clear)
            .frame(width: stampSize, height: stampSize)
            .overlay(
                RoundedRectangle(cornerRadius: 8 + CGFloat(roundness * 14), style: .continuous)
                    .stroke(
                        isRewardSlot ? Color.white.opacity(0.72) : Color.white.opacity(0.38),
                        style: StrokeStyle(lineWidth: 1.5, dash: isRewardSlot ? [] : [6, 4])
                    )
            )
            .overlay {
                if isRewardSlot {
                    Image(systemName: "gift")
                        .font(.system(size: stampSize * 0.42, weight: .semibold))
                        .foregroundColor(.white.opacity(0.92))
                } else if isFilled {
                    stampSymbol
                }
            }
    }
    
    @ViewBuilder
    private var stampSymbol: some View {
        if selectedShape == .custom,
           let logoImageData,
           let uiImage = UIImage(data: logoImageData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .padding(stampSize * 0.18)
                .opacity(stampOpacity)
        } else {
            Image(systemName: selectedShape.systemImage)
                .font(.system(size: stampSize * 0.42, weight: .semibold))
                .foregroundColor(stampColor.opacity(stampOpacity))
        }
    }
    
    private func gradientPair(for key: String) -> (start: Color, end: Color) {
        switch key {
        case "customColor":
            let color = Color(hex: customMaterialHex) ?? Color(red: 0.78, green: 0.64, blue: 0.48)
            return (color, color.opacity(0.90))
            
        case "mocha":
            return (
                Color(hex: "#C8A27A") ?? brandBrown,
                Color(hex: "#8B5E3C") ?? brandBrown
            )
            
        case "creamSunset":
            return (
                Color(hex: "#F2E1C2") ?? .orange,
                Color(hex: "#D6A77A") ?? .brown
            )
            
        case "berry":
            return (
                Color(hex: "#D96C75") ?? .pink,
                Color(hex: "#F2B880") ?? .orange
            )
            
        case "ocean":
            return (
                Color(hex: "#355C7D") ?? .blue,
                Color(hex: "#6C8FB3") ?? .cyan
            )
            
        case "emerald":
            return (
                Color(hex: "#159B86") ?? .green,
                Color(hex: "#7AD3C2") ?? .mint
            )
            
        case "violet":
            return (
                Color(hex: "#7A5AF8") ?? .purple,
                Color(hex: "#C084FC") ?? .pink
            )
            
        default:
            let color = Color(hex: customMaterialHex) ?? brandBrown
            return (color, color.opacity(0.90))
        }
    }
}

// MARK: - Color Helper

extension Color {
    init?(hex: String) {
        let cleaned = hex
            .trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
            .uppercased()
        
        guard cleaned.count == 6 || cleaned.count == 8 else {
            return nil
        }
        
        var int: UInt64 = 0
        
        guard Scanner(string: cleaned).scanHexInt64(&int) else {
            return nil
        }
        
        let a, r, g, b: UInt64
        
        if cleaned.count == 8 {
            a = (int & 0xFF000000) >> 24
            r = (int & 0x00FF0000) >> 16
            g = (int & 0x0000FF00) >> 8
            b = int & 0x000000FF
        } else {
            a = 255
            r = (int & 0xFF0000) >> 16
            g = (int & 0x00FF00) >> 8
            b = int & 0x0000FF
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
    
    func toHex() -> String? {
        let uiColor = UIColor(self)
        
        guard let components = uiColor.cgColor.converted(
            to: CGColorSpace(name: CGColorSpace.sRGB)!,
            intent: .defaultIntent,
            options: nil
        )?.components else {
            return nil
        }
        
        let r: CGFloat
        let g: CGFloat
        let b: CGFloat
        
        if components.count >= 3 {
            r = components[0]
            g = components[1]
            b = components[2]
        } else if components.count == 2 {
            r = components[0]
            g = components[0]
            b = components[0]
        } else {
            return nil
        }
        
        return String(
            format: "#%02X%02X%02X",
            Int(r * 255),
            Int(g * 255),
            Int(b * 255)
        )
    }
}
