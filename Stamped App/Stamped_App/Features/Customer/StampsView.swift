import SwiftUI
import UIKit

struct StampsView: View {
    @Binding var shops: [Shop]
    @EnvironmentObject var shopStore: ShopStore
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    private let successColor = Color(red: 0.12, green: 0.69, blue: 0.47)
    
    @State private var selectedShopID: UUID? = nil
    
    private var stampShopIDs: [UUID] {
        shops
            .filter { shop in
                guard shop.businessId != nil else {
                    return false
                }
                
                return shop.currentStamps > 0 ||
                shop.availableRewards > 0
            }
            .map { $0.id }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        titleHeader
                        
                        statsHeader
                        
                        Text("STEMPELKARTEN")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                        
                        if stampShopIDs.isEmpty {
                            emptyState
                                .padding(.horizontal)
                        } else {
                            stampCardsList
                        }
                        
                        Color.clear.frame(height: 120)
                    }
                }
            }
            .navigationDestination(
                isPresented: Binding(
                    get: {
                        selectedShopID != nil
                    },
                    set: { isPresented in
                        if !isPresented {
                            selectedShopID = nil
                        }
                    }
                )
            ) {
                if let selectedShopID,
                   let shop = shopStore.shop(for: selectedShopID) {
                    ShopDetailView(
                        shop: shopStore.binding(for: shop),
                        showFavoriteButton: false
                    )
                    .environmentObject(shopStore)
                } else {
                    EmptyView()
                }
            }
            .onAppear {
                shopStore.startFavoritesListener()
                shopStore.startStampProgressListener()
                shopStore.startPublicBusinessesListener()
            }
        }
    }
    
    private var titleHeader: some View {
        Text("Meine Stempel")
            .font(.system(size: 32, weight: .bold, design: .rounded))
            .padding(.horizontal)
            .padding(.top, 34)
    }
    
    private var statsHeader: some View {
        HStack(spacing: 15) {
            StatusCard(
                title: "ALLE STEMPEL",
                value: "\(totalStampsCount())",
                bgColor: brandColor.opacity(0.1)
            )
            
            StatusCard(
                title: "BEREIT",
                value: "\(readyRewardsCount()) Gewinn",
                bgColor: successColor.opacity(0.1),
                textColor: successColor
            )
        }
        .padding(.horizontal)
    }
    
    private var stampCardsList: some View {
        VStack(spacing: 16) {
            ForEach(stampShopIDs, id: \.self) { id in
                if let shop = shopStore.shop(for: id) {
                    if shop.availableRewards > 0 || shop.currentStamps >= shop.totalStamps {
                        RewardReadyCard(
                            shop: shop,
                            onOpenDetail: {
                                selectedShopID = id
                            }
                        )
                    } else {
                        StampProgressCard(
                            shop: shop,
                            color: brandColor,
                            onOpenDetail: {
                                selectedShopID = id
                            }
                        )
                    }
                }
            }
        }
        .padding(.horizontal)
    }
    
    private func totalStampsCount() -> Int {
        stampShopIDs.reduce(0) { total, id in
            guard let shop = shopStore.shop(for: id) else {
                return total
            }
            
            return total + shop.currentStamps
        }
    }
    
    private func readyRewardsCount() -> Int {
        stampShopIDs.reduce(0) { total, id in
            guard let shop = shopStore.shop(for: id) else {
                return total
            }
            
            return total + max(0, shop.availableRewards)
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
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
            
            Text("Noch keine Stempel")
                .font(.system(size: 21, weight: .bold))
            
            Text("Sobald du bei echten veröffentlichten Geschäften Stempel sammelst, erscheinen deine Karten hier.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 44)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(22)
    }
}

// MARK: - Status Card

struct StatusCard: View {
    let title: String
    let value: String
    let bgColor: Color
    var textColor: Color = .primary
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(textColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(bgColor)
        .cornerRadius(15)
    }
}

// MARK: - Stamp Progress Card

struct StampProgressCard: View {
    let shop: Shop
    let color: Color
    let onOpenDetail: () -> Void
    
    private var progressValue: Double {
        guard shop.totalStamps > 0 else {
            return 0
        }
        
        return min(Double(shop.currentStamps) / Double(shop.totalStamps), 1.0)
    }
    
    var body: some View {
        Button(action: onOpenDetail) {
            HStack(spacing: 15) {
                ShopImageFillView(shop: shop, placeholderSystemName: "storefront")
                    .frame(width: 62, height: 62)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                
                VStack(alignment: .leading, spacing: 7) {
                    Text(shop.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color(.systemGray5))
                                .frame(height: 8)
                            
                            Capsule()
                                .fill(color)
                                .frame(
                                    width: max(
                                        shop.currentStamps > 0 ? 8 : 0,
                                        geo.size.width * progressValue
                                    ),
                                    height: 8
                                )
                        }
                    }
                    .frame(height: 8)
                    
                    Text("\(shop.currentStamps) von \(shop.totalStamps) Stempeln")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.gray.opacity(0.35))
            }
            .padding()
            .background(Color.white)
            .cornerRadius(20)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Reward Ready Card

struct RewardReadyCard: View {
    let shop: Shop
    let onOpenDetail: () -> Void
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    private let successColor = Color(red: 0.12, green: 0.69, blue: 0.47)
    
    private var rewardCount: Int {
        max(1, shop.availableRewards)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                
                Text("\(rewardCount) GEWINN BEREIT")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(successColor)
                    .cornerRadius(10)
                    .padding(.trailing, 14)
                    .padding(.top, 12)
            }
            
            VStack(alignment: .leading, spacing: 15) {
                Button(action: onOpenDetail) {
                    HStack(spacing: 15) {
                        ShopImageFillView(shop: shop, placeholderSystemName: "storefront")
                            .frame(width: 62, height: 62)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(shop.name)
                                .font(.headline)
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            
                            Text(shop.rewardText)
                                .font(.subheadline)
                                .foregroundColor(brandColor)
                                .bold()
                                .lineLimit(1)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.gray.opacity(0.35))
                    }
                }
                .buttonStyle(.plain)
                
                Button(action: onOpenDetail) {
                    HStack {
                        Image(systemName: "gift.fill")
                        Text("Gewinn anzeigen")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(brandColor)
                    .cornerRadius(15)
                }
                .buttonStyle(.plain)
            }
            .padding([.horizontal, .bottom])
        }
        .background(Color.white)
        .cornerRadius(25)
        .overlay(
            RoundedRectangle(cornerRadius: 25)
                .stroke(successColor.opacity(0.3), lineWidth: 2)
        )
    }
}
