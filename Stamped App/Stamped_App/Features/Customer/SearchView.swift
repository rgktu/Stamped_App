import SwiftUI
import UIKit

struct SearchView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var shopStore: ShopStore
    
    @Binding var isSearching: Bool
    
    @State private var searchText = ""
    @State private var cityText = ""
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
        
        let address = businessStore.profile.address.trimmingCharacters(in: .whitespacesAndNewlines)
        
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
            address: address
        )
    }
    
    private var filteredNormalShopIDs: [UUID] {
        let query = normalizeSearchText(searchText)
        let cityQuery = normalizeSearchText(cityText)
        
        return shopStore.shops
            .filter { !$0.isOwnBusiness }
            .filter { shop in
                guard !cityQuery.isEmpty else {
                    return true
                }
                
                return matchesCitySearch(shop: shop, cityQuery: cityQuery)
            }
            .filter { shop in
                guard !query.isEmpty else {
                    return true
                }
                
                return matchesGeneralSearch(shop: shop, query: query)
            }
            .sorted {
                if $0.favoriteCount == $1.favoriteCount {
                    return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }
                
                return $0.favoriteCount > $1.favoriteCount
            }
            .map { $0.id }
    }
    
    private var shouldShowBusinessShop: Bool {
        guard let businessShop else { return false }
        
        let query = normalizeSearchText(searchText)
        let cityQuery = normalizeSearchText(cityText)
        
        if !cityQuery.isEmpty &&
            !matchesCitySearch(shop: businessShop, cityQuery: cityQuery) {
            return false
        }
        
        guard !query.isEmpty else {
            return true
        }
        
        return matchesGeneralSearch(shop: businessShop, query: query)
    }
    
    private var hasResults: Bool {
        shouldShowBusinessShop || !filteredNormalShopIDs.isEmpty
    }
    
    private var resultHeadline: String {
        let city = cityText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if city.isEmpty {
            return "Suchergebnisse"
        }
        
        return "Geschäfte in \(city)"
    }
    
    private var resultSubheadline: String {
        let city = cityText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if city.isEmpty {
            return "Nach Followern sortiert"
        }
        
        return "Stadt, PLZ und Stadtteil werden berücksichtigt"
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                searchHeader
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(resultHeadline)
                                .font(.title2)
                                .bold()
                            
                            Text(resultSubheadline)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.secondary)
                        }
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
        VStack(spacing: 10) {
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
            
            HStack(spacing: 9) {
                Image(systemName: "mappin.and.ellipse")
                    .foregroundColor(themeBrown)
                
                TextField("Stadt, Stadtteil oder PLZ eingeben", text: $cityText)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.words)
                
                if !cityText.isEmpty {
                    Button(action: {
                        cityText = ""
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
            
            Text("Versuche es mit einem anderen Namen, einer Kategorie, einem Angebot, einer Stadt, einem Stadtteil oder einer PLZ.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    private func matchesGeneralSearch(shop: Shop, query: String) -> Bool {
        let searchableText = normalizeSearchText(
            [
                shop.name,
                shop.category,
                shop.subHeadline,
                shop.address,
                shop.street,
                shop.houseNumber,
                shop.postalCode,
                shop.city,
                shop.district,
                shop.federalState,
                shop.country,
                shop.rewardText,
                shop.rewardDescription,
                shop.description
            ]
            .joined(separator: " ")
        )
        
        if searchableText.contains(query) {
            return true
        }
        
        return shop.visibleOffers.contains { offer in
            let offerText = normalizeSearchText(
                [
                    offer.title,
                    offer.description,
                    offer.badgeText
                ]
                .joined(separator: " ")
            )
            
            return offerText.contains(query)
        }
    }
    
    private func matchesCitySearch(shop: Shop, cityQuery: String) -> Bool {
        let keywords = shop.searchCityKeywords.map { normalizeSearchText($0) }
        
        if keywords.contains(cityQuery) {
            return true
        }
        
        if keywords.contains(where: { $0.contains(cityQuery) || cityQuery.contains($0) }) {
            return true
        }
        
        let structuredLocationText = normalizeSearchText(
            [
                shop.city,
                shop.district,
                shop.postalCode,
                shop.federalState,
                shop.country,
                shop.address,
                shop.street
            ]
            .joined(separator: " ")
        )
        
        if structuredLocationText.contains(cityQuery) {
            return true
        }
        
        let queryWords = cityQuery
            .split(separator: " ")
            .map(String.init)
            .filter { $0.count >= 2 }
        
        if queryWords.isEmpty {
            return false
        }
        
        return queryWords.allSatisfy { word in
            structuredLocationText.contains(word) ||
            keywords.contains(where: { $0.contains(word) })
        }
    }
    
    private func normalizeSearchText(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .folding(options: .diacriticInsensitive, locale: .current)
            .replacingOccurrences(of: "ß", with: "ss")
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
    
    private var followerText: String {
        shop.favoriteCount == 1 ? "1 Follower" : "\(shop.favoriteCount) Follower"
    }
    
    private var locationText: String {
        let cityLine = [
            shop.postalCode,
            shop.city
        ]
        .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        .joined(separator: " ")
        
        if !shop.district.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !cityLine.isEmpty {
            return "\(shop.district) • \(cityLine)"
        }
        
        if !cityLine.isEmpty {
            return cityLine
        }
        
        if !shop.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return shop.address
        }
        
        return shop.subHeadline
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
                                
                                Text(shop.category)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(themeBrown)
                                    .lineLimit(1)
                                
                                Text(locationText)
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                
                                if shop.favoriteCount > 0 {
                                    HStack(spacing: 4) {
                                        Image(systemName: "heart.fill")
                                            .font(.system(size: 10, weight: .bold))
                                        
                                        Text(followerText)
                                            .font(.system(size: 11, weight: .bold))
                                    }
                                    .foregroundColor(.red.opacity(0.85))
                                }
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
