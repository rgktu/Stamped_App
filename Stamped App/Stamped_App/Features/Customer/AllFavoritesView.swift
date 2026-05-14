import SwiftUI
import UIKit

struct AllFavoritesView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var shopStore: ShopStore
    
    @Environment(\.dismiss) private var dismiss
    @State private var selectedShop: Shop?
    
    @AppStorage("own_business_is_favorite") private var ownBusinessIsFavorite = false
    
    private let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var businessShop: Shop? {
        guard businessStore.profile.isPublished else { return nil }
        guard let activeCard = businessStore.activeStampCard else { return nil }
        
        let name = businessStore.profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        
        let category = businessStore.profile.category.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategory = category.isEmpty ? "Geschäft" : category
        
        return Shop(
            id: Shop.ownBusinessPreviewId,
            name: name,
            category: cleanCategory,
            subHeadline: "\(cleanCategory) • Dein Geschäft",
            imageName: "",
            color: themeBrown,
            currentStamps: 0,
            totalStamps: activeCard.requiredStamps,
            rewardText: activeCard.rewardText,
            rewardDescription: "Sammle \(activeCard.requiredStamps) Stempel",
            isFavorite: ownBusinessIsFavorite,
            isNew: true,
            isOwnBusiness: true,
            coverImageData: businessStore.profile.coverImageData,
            address: businessStore.profile.address
        )
    }
    
    private var favoriteNormalShopIDs: [UUID] {
        shopStore.shops
            .filter { !$0.isOwnBusiness }
            .filter { $0.isFavorite }
            .map { $0.id }
    }
    
    private var shouldShowBusinessShop: Bool {
        businessShop != nil && ownBusinessIsFavorite
    }
    
    private var favoritesCount: Int {
        favoriteNormalShopIDs.count + (shouldShowBusinessShop ? 1 : 0)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                if favoritesCount == 0 {
                    emptyState
                } else {
                    VStack(spacing: 18) {
                        if shouldShowBusinessShop,
                           let businessShop {
                            BigFavoriteCard(
                                shop: businessShop,
                                onOpen: {
                                    selectedShop = businessShop
                                },
                                onToggleFavorite: {
                                    ownBusinessIsFavorite.toggle()
                                }
                            )
                        }
                        
                        ForEach(favoriteNormalShopIDs, id: \.self) { id in
                            if let shop = shopStore.shop(for: id) {
                                BigFavoriteCard(
                                    shop: shop,
                                    onOpen: {
                                        selectedShop = shop
                                    },
                                    onToggleFavorite: {
                                        shopStore.toggleFavorite(shopID: id)
                                    }
                                )
                            }
                        }
                        
                        Text("\(favoritesCount) FAVORITEN GESPEICHERT")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.gray.opacity(0.6))
                            .padding(.top, 10)
                            .kerning(1.2)
                        
                        Color.clear.frame(height: 80)
                    }
                    .padding()
                }
            }
            .background(Color(.systemGray6).opacity(0.35))
        }
        .navigationDestination(item: $selectedShop) { shop in
            if shop.isOwnBusiness && (authVM.canManageBusiness || authVM.isEmployeeAccount) {
                BusinessDashboardView()
                    .environmentObject(authVM)
                    .environmentObject(businessStore)
            } else {
                ShopDetailView(shop: shopStore.binding(for: shop))
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            cleanOwnBusinessFavoriteIfNeeded()
        }
        .onChange(of: businessStore.profile.isPublished) { _, _ in
            cleanOwnBusinessFavoriteIfNeeded()
        }
    }
    
    private func cleanOwnBusinessFavoriteIfNeeded() {
        if businessShop == nil {
            ownBusinessIsFavorite = false
        }
    }
    
    private var header: some View {
        ZStack {
            HStack {
                Button(action: {
                    dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                }
                
                Spacer()
            }
            
            Text("Deine Favoriten")
                .font(.system(size: 17, weight: .bold))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.white)
    }
    
    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer()
            
            Image(systemName: "heart")
                .font(.system(size: 44, weight: .semibold))
                .foregroundColor(themeBrown.opacity(0.5))
            
            Text("Keine Favoriten")
                .font(.system(size: 22, weight: .bold))
            
            Text("Markiere Geschäfte mit dem Herz, damit sie hier erscheinen.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: 500)
    }
}

// MARK: - Big Favorite Card

struct BigFavoriteCard: View {
    let shop: Shop
    let onOpen: () -> Void
    let onToggleFavorite: () -> Void
    
    private var distanceText: String {
        let parts = shop.subHeadline.components(separatedBy: "•")
        return parts.last?.trimmingCharacters(in: .whitespacesAndNewlines) ?? shop.subHeadline
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Button(action: onOpen) {
                    ShopImageFillView(shop: shop, placeholderSystemName: "storefront")
                        .frame(height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .buttonStyle(.plain)
                
                FavoriteHeartButton(
                    isFavorite: shop.isFavorite,
                    action: onToggleFavorite,
                    size: 38
                )
                .padding(15)
            }
            
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 8) {
                        Text(shop.name)
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.black)
                            .lineLimit(1)
                        
                        if shop.isOwnBusiness {
                            Text("DEIN")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color(red: 0.44, green: 0.31, blue: 0.22))
                                .cornerRadius(5)
                        }
                    }
                    
                    HStack(spacing: 12) {
                        Label(shop.category, systemImage: "tag.fill")
                        Label(distanceText, systemImage: "mappin.and.ellipse")
                    }
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                }
                .padding(15)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
            }
            .buttonStyle(.plain)
        }
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}
