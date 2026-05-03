import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    
    @Binding var shops: [Shop]
    
    @State private var isSearching = false
    @State private var selectedCategory = "Alle"
    @State private var path = NavigationPath()
    
    @AppStorage("own_business_is_favorite") private var ownBusinessIsFavorite = false
    
    private let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private let categories = [
        "Alle",
        "Fashion",
        "Food",
        "Blumen",
        "Gesundheit",
        "Beauty",
        "Technik",
        "Bäckerei",
        "Café",
        "Restaurant",
        "Konditorei"
    ]
    
    private var businessShop: Shop? {
        let name = businessStore.profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        
        let category = businessStore.profile.category.trimmingCharacters(in: .whitespacesAndNewlines)
        let activeCard = businessStore.activeStampCard
        let cleanCategory = category.isEmpty ? "Geschäft" : category
        
        return Shop(
            id: Shop.ownBusinessPreviewId,
            name: name,
            category: cleanCategory,
            subHeadline: "\(cleanCategory) • Dein Geschäft",
            imageName: "",
            color: themeBrown,
            currentStamps: 0,
            totalStamps: activeCard?.requiredStamps ?? 10,
            rewardText: activeCard?.rewardText ?? "Belohnung folgt",
            rewardDescription: activeCard == nil
                ? "Noch keine aktive Stempelkarte"
                : "Sammle \(activeCard?.requiredStamps ?? 10) Stempel",
            isFavorite: ownBusinessIsFavorite,
            isNew: true,
            isOwnBusiness: true,
            coverImageData: businessStore.profile.coverImageData,
            address: businessStore.profile.address
        )
    }
    
    private var businessShopBinding: Binding<Shop>? {
        guard businessShop != nil else { return nil }
        
        return Binding(
            get: {
                businessShop ?? Shop(
                    id: Shop.ownBusinessPreviewId,
                    name: "",
                    category: "Geschäft",
                    subHeadline: "Geschäft • Dein Geschäft",
                    imageName: "",
                    color: themeBrown,
                    currentStamps: 0,
                    totalStamps: 10,
                    rewardText: "Belohnung folgt",
                    rewardDescription: "Sammle 10 Stempel",
                    isFavorite: ownBusinessIsFavorite,
                    isNew: true,
                    isOwnBusiness: true
                )
            },
            set: { newValue in
                ownBusinessIsFavorite = newValue.isFavorite
            }
        )
    }
    
    private var filteredNormalShopIndices: [Int] {
        shops.indices.filter { index in
            shopMatchesSelectedCategory(shops[index])
        }
    }
    
    private var favoriteNormalShopIndices: [Int] {
        shops.indices.filter { index in
            shops[index].isFavorite
        }
    }
    
    private var shouldShowBusinessShopInNearMe: Bool {
        guard let businessShop else { return false }
        return shopMatchesSelectedCategory(businessShop)
    }
    
    private var shouldShowBusinessShopInFavorites: Bool {
        guard businessShop != nil else { return false }
        return ownBusinessIsFavorite
    }
    
    private var hasNearMeContent: Bool {
        shouldShowBusinessShopInNearMe || !filteredNormalShopIndices.isEmpty
    }
    
    private var hasFavoritesContent: Bool {
        shouldShowBusinessShopInFavorites || !favoriteNormalShopIndices.isEmpty
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            ZStack(alignment: .bottom) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 25) {
                        headerSection
                        searchBarDummy
                        categoryPicker
                        
                        if hasFavoritesContent {
                            favoriteHorizontalSection
                        }
                        
                        nearMeSection
                        
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top, 4)
                }
                .background(Color.white)
            }
            .navigationDestination(for: String.self) { view in
                if view == "AllFavorites" {
                    AllFavoritesView(shops: $shops)
                }
            }
            .navigationDestination(for: Shop.self) { shop in
                destinationForShop(shop)
            }
            .fullScreenCover(isPresented: $isSearching) {
                SearchView(shops: $shops, isSearching: $isSearching)
                    .environmentObject(authVM)
                    .environmentObject(businessStore)
            }
        }
    }
    
    @ViewBuilder
    private func destinationForShop(_ shop: Shop) -> some View {
        if shop.isOwnBusiness && (authVM.canManageBusiness || authVM.isEmployeeAccount) {
            BusinessDashboardView()
                .environmentObject(authVM)
                .environmentObject(businessStore)
        } else if let index = shops.firstIndex(where: { $0.id == shop.id }) {
            ShopDetailView(shop: $shops[index])
        } else {
            ShopDetailView(shop: .constant(shop))
        }
    }
    
    private func shopMatchesSelectedCategory(_ shop: Shop) -> Bool {
        selectedCategory == "Alle" ||
        shop.category.localizedCaseInsensitiveContains(selectedCategory)
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Guten Morgen")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text("Entdecken")
                .font(.system(size: 32, weight: .bold, design: .rounded))
        }
        .padding(.horizontal)
        .padding(.top)
    }
    
    private var searchBarDummy: some View {
        Button(action: {
            isSearching = true
        }) {
            HStack {
                Image(systemName: "magnifyingglass")
                Text("Geschäft suchen...")
                Spacer()
            }
            .foregroundColor(.gray)
            .padding(12)
            .background(Color(.systemGray6))
            .cornerRadius(15)
            .padding(.horizontal)
        }
        .buttonStyle(.plain)
    }
    
    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(categories, id: \.self) { cat in
                    Button(action: {
                        withAnimation(.spring()) {
                            selectedCategory = cat
                        }
                    }) {
                        Text(cat)
                            .font(.system(size: 14, weight: .semibold))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(selectedCategory == cat ? themeBrown : Color(.systemGray6))
                            .foregroundColor(selectedCategory == cat ? .white : .black)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }
    
    private var favoriteHorizontalSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Favoriten")
                    .font(.title2)
                    .bold()
                
                Spacer()
                
                Button(action: {
                    path.append("AllFavorites")
                }) {
                    Text("Alle anzeigen")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(themeBrown)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 15) {
                    if shouldShowBusinessShopInFavorites,
                       let businessShopBinding {
                        FavoriteCard(
                            shop: businessShopBinding,
                            onOpen: {
                                path.append(businessShopBinding.wrappedValue)
                            }
                        )
                    }
                    
                    ForEach(favoriteNormalShopIndices, id: \.self) { index in
                        FavoriteCard(
                            shop: $shops[index],
                            onOpen: {
                                path.append(shops[index])
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
    }
    
    private var nearMeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("In deiner Nähe")
                .font(.title2)
                .bold()
                .padding(.horizontal)
            
            if hasNearMeContent {
                VStack(spacing: 8) {
                    if shouldShowBusinessShopInNearMe,
                       let businessShopBinding {
                        NearMeRow(
                            shop: businessShopBinding,
                            onOpen: {
                                path.append(businessShopBinding.wrappedValue)
                            }
                        )
                    }
                    
                    ForEach(filteredNormalShopIndices, id: \.self) { index in
                        NearMeRow(
                            shop: $shops[index],
                            onOpen: {
                                path.append(shops[index])
                            }
                        )
                    }
                }
                .padding(.horizontal)
            } else {
                emptyShopsState
                    .padding(.horizontal)
            }
        }
    }
    
    private var emptyShopsState: some View {
        VStack(spacing: 12) {
            Image(systemName: "storefront")
                .font(.system(size: 38, weight: .semibold))
                .foregroundColor(themeBrown.opacity(0.45))
            
            Text("Keine Geschäfte gefunden")
                .font(.system(size: 19, weight: .bold))
            
            Text("Wähle eine andere Kategorie oder suche später erneut.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 34)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGray6).opacity(0.45))
        .cornerRadius(20)
    }
}

// MARK: - Favorite Heart Button

struct FavoriteHeartButton: View {
    @Binding var isFavorite: Bool
    
    var size: CGFloat = 38
    
    private let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            
            withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) {
                isFavorite.toggle()
            }
        } label: {
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: size, height: size)
                    .shadow(color: .black.opacity(0.12), radius: 5, x: 0, y: 2)
                
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: size * 0.48, weight: .bold))
                    .foregroundColor(isFavorite ? .red : themeBrown)
                    .scaleEffect(isFavorite ? 1.12 : 1.0)
            }
            .frame(width: size + 10, height: size + 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.22, dampingFraction: 0.55), value: isFavorite)
    }
}

// MARK: - Favorite Card

struct FavoriteCard: View {
    @Binding var shop: Shop
    let onOpen: () -> Void
    
    private let cardWidth: CGFloat = 220
    private let imageHeight: CGFloat = 130
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                Button(action: onOpen) {
                    ShopImageFillView(shop: shop, placeholderSystemName: "storefront")
                        .frame(width: cardWidth, height: imageHeight)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .buttonStyle(.plain)
                
                FavoriteHeartButton(isFavorite: $shop.isFavorite, size: 38)
                    .padding(10)
            }
            
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(shop.name)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.black)
                        .lineLimit(1)
                    
                    Text(shop.subHeadline)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .frame(width: cardWidth, alignment: .leading)
            }
            .buttonStyle(.plain)
        }
        .frame(width: cardWidth, alignment: .leading)
    }
}

// MARK: - Near Me Row

struct NearMeRow: View {
    @Binding var shop: Shop
    let onOpen: () -> Void
    
    private let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 15) {
                    ShopImageFillView(
                        shop: shop,
                        placeholderSystemName: shop.isOwnBusiness ? "storefront.fill" : "mappin.and.ellipse"
                    )
                    .frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(shop.name)
                            .bold()
                            .foregroundColor(.black)
                            .lineLimit(1)
                        
                        Text(shop.subHeadline)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                        
                        if shop.isOwnBusiness {
                            Text("DEIN GESCHÄFT")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(themeBrown)
                                .cornerRadius(6)
                        }
                    }
                    
                    Spacer()
                }
            }
            .buttonStyle(.plain)
            
            FavoriteHeartButton(isFavorite: $shop.isFavorite, size: 36)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(15)
        .shadow(color: .black.opacity(0.05), radius: 2)
        .padding(.vertical, 4)
    }
}
