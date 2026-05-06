import SwiftUI
import UIKit

struct StampCardsView: View {
    @EnvironmentObject var businessStore: BusinessStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var showCreateCard = false
    @State private var editingCard: StampCard? = nil
    @State private var showEditCard = false
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var activeCards: [StampCard] {
        businessStore.stampCards.filter { $0.isActive && !$0.isDraft }
    }
    
    private var draftCards: [StampCard] {
        businessStore.stampCards.filter { $0.isDraft }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    
                    HStack {
                        Text("Aktive Stempelkarten")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                        
                        Spacer()
                        
                        Text("\(activeCards.count) Aktiv")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(brandBrown)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(brandBrown.opacity(0.10))
                            .cornerRadius(20)
                    }
                    
                    if activeCards.isEmpty && draftCards.isEmpty {
                        emptyState
                    } else {
                        if !activeCards.isEmpty {
                            VStack(spacing: 14) {
                                ForEach(activeCards) { card in
                                    StampCardRow(
                                        card: card,
                                        onManage: {
                                            editingCard = card
                                            showEditCard = true
                                        },
                                        onDelete: {
                                            withAnimation(.spring()) {
                                                businessStore.removeStampCard(card)
                                            }
                                        }
                                    )
                                }
                            }
                        }
                        
                        if !draftCards.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Entwürfe")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.primary)
                                    .padding(.top, 8)
                                
                                ForEach(draftCards) { card in
                                    StampCardRow(
                                        card: card,
                                        onManage: {
                                            editingCard = card
                                            showEditCard = true
                                        },
                                        onDelete: {
                                            withAnimation(.spring()) {
                                                businessStore.removeStampCard(card)
                                            }
                                        }
                                    )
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
            newCardButton
                .padding(.bottom, 78)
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
        .background(Color(.systemGray6).opacity(0.55))
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $showCreateCard) {
            CreateStampCardView()
                .environmentObject(businessStore)
        }
        .navigationDestination(isPresented: $showEditCard) {
            if let editingCard {
                CreateStampCardView(editingCard: editingCard)
                    .environmentObject(businessStore)
            } else {
                EmptyView()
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
            
            Text("Meine Stempelkarten")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)
            
            Spacer()
            
            Color.clear.frame(width: 23, height: 23)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 18)
        .background(Color(.systemGray6).opacity(0.55))
    }
    
    private var emptyState: some View {
        VStack(spacing: 14) {
            Image("AppLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 86, height: 86)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(
                    color: Color.black.opacity(0.08),
                    radius: 10,
                    x: 0,
                    y: 5
                )
            
            Text("Noch keine Stempelkarte")
                .font(.system(size: 21, weight: .bold))
            
            Text("Erstelle deine erste Karte. Danach kannst du sie hier verwalten und später bearbeiten.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 46)
        .frame(maxWidth: .infinity)
    }
    
    private var newCardButton: some View {
        Button(action: {
            showCreateCard = true
        }) {
            HStack(spacing: 10) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 20, weight: .bold))
                
                Text("Neue Karte")
                    .font(.system(size: 18, weight: .bold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(brandBrown)
            .cornerRadius(18)
            .shadow(color: brandBrown.opacity(0.25), radius: 14, x: 0, y: 8)
            .padding(.horizontal, 24)
            .padding(.top, 14)
        }
    }
}

// MARK: - Row

struct StampCardRow: View {
    let card: StampCard
    let onManage: () -> Void
    let onDelete: () -> Void
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                StampCardSmallPreview(card: card)
                    .frame(width: 94, height: 68)
                
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(card.title)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        
                        if card.isDraft {
                            Text("ENTWURF")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.gray)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.gray.opacity(0.12))
                                .cornerRadius(6)
                        }
                    }
                    
                    Text(card.rewardText)
                        .font(.system(size: 14))
                        .foregroundColor(brandBrown)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                
                Spacer(minLength: 0)
            }
            
            Divider()
            
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("AKTIVE NUTZER")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.gray)
                    
                    Text("\(card.activeUsers)")
                        .font(.system(size: 15, weight: .bold))
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 3) {
                    Text("BELOHNUNGEN")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.gray)
                    
                    Text("\(card.rewardsRedeemed)")
                        .font(.system(size: 15, weight: .bold))
                }
                
                Spacer()
                
                Button(action: onManage) {
                    HStack(spacing: 6) {
                        Image(systemName: "pencil")
                            .font(.system(size: 12, weight: .semibold))
                        
                        Text("Verwalten")
                            .font(.system(size: 13, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .foregroundColor(.primary)
                    .frame(width: 112, height: 42)
                    .background(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 21)
                            .stroke(Color.gray.opacity(0.20), lineWidth: 1)
                    )
                    .cornerRadius(21)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 6)
        .contextMenu {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Stempelkarte löschen", systemImage: "trash")
            }
        }
    }
}

// MARK: - Small Preview

struct StampCardSmallPreview: View {
    let card: StampCard
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var stampColor: Color {
        Color(hex: card.stampColorHex) ?? brandBrown
    }
    
    private var stampOpacity: Double {
        max(0.30, min(1.0, card.inkDensity))
    }
    
    private var backgroundGradient: LinearGradient {
        let pair = gradientPair(for: card.selectedVisualMaterialKey)
        
        return LinearGradient(
            colors: [pair.start, pair.end],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    var body: some View {
        ZStack {
            backgroundLayer
            
            LazyVGrid(
                columns: Array(repeating: GridItem(.fixed(18), spacing: 4), count: 4),
                spacing: 5
            ) {
                ForEach(0..<8, id: \.self) { index in
                    miniStamp(index: index)
                }
            }
            .padding(8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
    }
    
    @ViewBuilder
    private var backgroundLayer: some View {
        if card.selectedVisualMaterialKey == "backgroundImage",
           let backgroundImageData = card.backgroundImageData,
           let uiImage = UIImage(data: backgroundImageData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .overlay(Color.black.opacity(0.20))
        } else {
            backgroundGradient
        }
    }
    
    private func miniStamp(index: Int) -> some View {
        let stampCount = max(1, min(card.requiredStamps, 30))
        let rewardIndex = min(7, stampCount - 1)
        let isReward = index == rewardIndex
        let isFilled = index < min(card.stampsPerPurchase, 7) && !isReward
        
        return RoundedRectangle(cornerRadius: 7 + CGFloat(card.roundness * 8), style: .continuous)
            .fill(isFilled ? Color.white.opacity(0.10) : Color.clear)
            .frame(width: 18, height: 18)
            .overlay(
                RoundedRectangle(cornerRadius: 7 + CGFloat(card.roundness * 8), style: .continuous)
                    .stroke(
                        isReward ? Color.white.opacity(0.70) : Color.white.opacity(0.35),
                        style: StrokeStyle(lineWidth: 1.1, dash: isReward ? [] : [4, 3])
                    )
            )
            .overlay {
                if isReward {
                    Image(systemName: "gift")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.white.opacity(0.9))
                } else if isFilled {
                    miniIcon
                }
            }
    }
    
    @ViewBuilder
    private var miniIcon: some View {
        if card.stampShape == .custom,
           let logoImageData = card.logoImageData,
           let uiImage = UIImage(data: logoImageData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .padding(3)
                .opacity(stampOpacity)
        } else {
            Image(systemName: card.stampShape.systemImage)
                .font(.system(size: 7, weight: .bold))
                .foregroundColor(stampColor.opacity(stampOpacity))
        }
    }
    
    private func gradientPair(for key: String) -> (start: Color, end: Color) {
        switch key {
        case "customColor":
            let color = Color(hex: card.customMaterialHex) ?? Color(red: 0.78, green: 0.64, blue: 0.48)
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
            let color = Color(hex: card.customMaterialHex) ?? brandBrown
            return (color, color.opacity(0.90))
        }
    }
}
// MARK: - Previews

#Preview("StampCardsView - Leer") {
    let store = BusinessStore()
    store.resetAllBusinessData()
    
    return NavigationStack {
        StampCardsView()
            .environmentObject(store)
    }
}

#Preview("StampCardSmallPreview") {
    let card = StampCard(
        title: "Kaffee Karte",
        rewardText: "1 Kaffee gratis",
        stampsPerPurchase: 3,
        requiredStamps: 8,
        activeUsers: 24,
        rewardsRedeemed: 6,
        isActive: true,
        isDraft: false,
        stampShape: .coffee,
        cardMaterial: .kraft
    )
    
    return VStack(spacing: 20) {
        StampCardSmallPreview(card: card)
            .frame(width: 188, height: 136)
        
        StampCardRow(
            card: card,
            onManage: { },
            onDelete: { }
        )
        .padding()
    }
    .background(Color(.systemGray6))
}
