import SwiftUI
import UIKit

struct SearchView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var shopStore: ShopStore
    
    @Binding var isSearching: Bool
    
    @State private var searchText = ""
    @State private var path = NavigationPath()
    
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
    
    private var filteredNormalShopIDs: [UUID] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !query.isEmpty else {
            return shopStore.shops
                .filter { !$0.isOwnBusiness }
                .map { $0.id }
        }
        
        return shopStore.shops
            .filter { !$0.isOwnBusiness }
            .filter { shop in
                shop.name.localizedCaseInsensitiveContains(query) ||
                shop.category.localizedCaseInsensitiveContains(query) ||
                shop.subHeadline.localizedCaseInsensitiveContains(query) ||
                shop.address.localizedCaseInsensitiveContains(query) ||
                shop.visibleOffers.contains { offer in
                    offer.title.localizedCaseInsensitiveContains(query) ||
                    offer.description.localizedCaseInsensitiveContains(query) ||
                    offer.badgeText.localizedCaseInsensitiveContains(query)
                }
            }
            .map { $0.id }
    }
    
    private var shouldShowBusinessShop: Bool {
        guard let businessShop else { return false }
        
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !query.isEmpty else {
            return true
        }
        
        return businessShop.name.localizedCaseInsensitiveContains(query) ||
        businessShop.category.localizedCaseInsensitiveContains(query) ||
        businessShop.subHeadline.localizedCaseInsensitiveContains(query) ||
        businessShop.address.localizedCaseInsensitiveContains(query) ||
        businessShop.rewardText.localizedCaseInsensitiveContains(query) ||
        businessShop.rewardDescription.localizedCaseInsensitiveContains(query)
    }
    
    private var hasResults: Bool {
        shouldShowBusinessShop || !filteredNormalShopIDs.isEmpty
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                searchHeader
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("Suchergebnisse")
                            .font(.title2)
                            .bold()
                            .padding(.horizontal)
                        
                        if hasResults {
                            VStack(spacing: 14) {
                                if shouldShowBusinessShop,
                                   let businessShop {
                                    SearchResultRow(
                                        shop: businessShop,
                                        onOpen: {
                                            path.append(businessShop)
                                        },
                                        onToggleFavorite: {
                                            ownBusinessIsFavorite.toggle()
                                        }
                                    )
                                }
                                
                                ForEach(filteredNormalShopIDs, id: \.self) { id in
                                    if let shop = shopStore.shop(for: id) {
                                        SearchResultRow(
                                            shop: shop,
                                            onOpen: {
                                                path.append(shop)
                                            },
                                            onToggleFavorite: {
                                                shopStore.toggleFavorite(shopID: id)
                                            }
                                        )
                                    }
                                }
                            }
                            .padding(.horizontal)
                        } else {
                            emptyState
                        }
                        
                        Color.clear.frame(height: 80)
                    }
                    .padding(.top, 12)
                }
            }
            .background(Color(.systemGray6).opacity(0.35))
            .navigationDestination(for: Shop.self) { shop in
                destinationForShop(shop)
            }
            .onChange(of: businessStore.profile.isPublished) { _, isPublished in
                if !isPublished {
                    ownBusinessIsFavorite = false
                }
            }
        }
    }
    
    @ViewBuilder
    private func destinationForShop(_ shop: Shop) -> some View {
        if shop.isOwnBusiness && (authVM.canManageBusiness || authVM.isEmployeeAccount) {
            BusinessDashboardView()
                .environmentObject(authVM)
                .environmentObject(businessStore)
        } else {
            ShopDetailView(shop: shopStore.binding(for: shop))
        }
    }
    
    private var searchHeader: some View {
        HStack(spacing: 14) {
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.gray)
                
                TextField("Geschäft oder Angebot suchen...", text: $searchText)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray.opacity(0.55))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(Color(.systemGray6))
            .cornerRadius(13)
            
            Button("Abbrechen") {
                isSearching = false
            }
            .foregroundColor(themeBrown)
            .font(.system(size: 16, weight: .semibold))
            .buttonStyle(.plain)
        }
        .padding(.horizontal)
        .padding(.top, 18)
        .padding(.bottom, 12)
        .background(Color.white)
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 38, weight: .semibold))
                .foregroundColor(themeBrown.opacity(0.5))
            
            Text("Keine Ergebnisse")
                .font(.system(size: 21, weight: .bold))
            
            Text("Versuche es mit einem anderen Namen, einer Kategorie oder einem Angebot.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

// MARK: - Search Result Row

struct SearchResultRow: View {
    let shop: Shop
    let onOpen: () -> Void
    let onToggleFavorite: () -> Void
    
    private let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var progressValue: Double {
        guard shop.totalStamps > 0 else { return 0 }
        return min(Double(shop.currentStamps) / Double(shop.totalStamps), 1.0)
    }
    
    private var progressText: String {
        if shop.currentStamps >= shop.totalStamps {
            return "GESCHAFFT!"
        }
        
        return "\(shop.currentStamps)/\(shop.totalStamps) Stempel"
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    ShopImageFillView(
                        shop: shop,
                        placeholderSystemName: shop.isOwnBusiness ? "storefront.fill" : "storefront"
                    )
                    .frame(width: 82, height: 82)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(shop.name)
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    
                                    if shop.isOwnBusiness {
                                        Text("DEIN")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 3)
                                            .background(themeBrown)
                                            .cornerRadius(5)
                                    }
                                }
                                
                                Text(shop.subHeadline)
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.gray.opacity(0.45))
                                .padding(.top, 3)
                        }
                        
                        if shop.hasActiveOffers {
                            HStack(spacing: 6) {
                                Image(systemName: "tag.fill")
                                    .font(.system(size: 10, weight: .bold))
                                
                                Text(shop.primaryOfferBadgeText)
                                    .font(.system(size: 11, weight: .bold))
                                    .lineLimit(1)
                                
                                Text("•")
                                    .font(.system(size: 11, weight: .bold))
                                
                                Text(shop.visibleOffers.first?.validUntilText ?? "Aktiv")
                                    .font(.system(size: 11, weight: .semibold))
                                    .lineLimit(1)
                            }
                            .foregroundColor(themeBrown)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(themeBrown.opacity(0.08))
                            .cornerRadius(12)
                        }
                        
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(progressText)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(themeBrown)
                            
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.gray.opacity(0.18))
                                        .frame(height: 7)
                                    
                                    Capsule()
                                        .fill(themeBrown)
                                        .frame(width: max(8, geo.size.width * progressValue), height: 7)
                                }
                            }
                            .frame(height: 7)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            
            FavoriteHeartButton(
                isFavorite: shop.isFavorite,
                action: onToggleFavorite,
                size: 36
            )
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
    }
}
