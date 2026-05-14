import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var shopStore: ShopStore
    
    @State private var isSearching = false
    @State private var selectedCategory = "Alle"
    @State private var path = NavigationPath()
    
    private let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private let categories = [
        "Alle",
        "Café",
        "Bäckerei",
        "Restaurant",
        "Bar",
        "Snack/Imbiss",
        "Geschäft"
    ]
    
    private var displayFirstName: String {
        let cleanName = authVM.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty else {
            return "User"
        }
        
        let firstName = cleanName
            .split(separator: " ")
            .first
            .map(String.init) ?? cleanName
        
        return firstName
    }
    
    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        
        switch hour {
        case 5..<11:
            return "Guten Morgen"
        case 11..<17:
            return "Guten Tag"
        case 17..<22:
            return "Guten Abend"
        default:
            return "Willkommen"
        }
    }
    
    private var filteredShopIDs: [UUID] {
        shopStore.shops
            .filter { shopMatchesSelectedCategory($0) }
            .map { $0.id }
    }
    
    private var favoriteShopIDs: [UUID] {
        shopStore.shops
            .filter { $0.isFavorite }
            .map { $0.id }
    }
    
    private var hasNearMeContent: Bool {
        !filteredShopIDs.isEmpty
    }
    
    private var hasFavoritesContent: Bool {
        !favoriteShopIDs.isEmpty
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
                .refreshable {
                    await refreshUserData()
                }
            }
            .navigationDestination(for: Shop.self) { shop in
                destinationForShop(shop)
            }
            .fullScreenCover(isPresented: $isSearching) {
                SearchView(isSearching: $isSearching)
                    .environmentObject(authVM)
                    .environmentObject(businessStore)
                    .environmentObject(shopStore)
            }
            .onAppear {
                authVM.loadCurrentUserProfile()
                shopStore.startPublicBusinessesListener()
                shopStore.startFavoritesListener()
            }
            .onDisappear {
                shopStore.stopFavoritesListener()
                shopStore.stopPublicBusinessesListener()
            }
        }
    }
    
    @ViewBuilder
    private func destinationForShop(_ shop: Shop) -> some View {
        let cleanShopBusinessId = shop.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cleanOwnBusinessId = authVM.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let isOwnRemoteBusiness =
        !cleanShopBusinessId.isEmpty &&
        !cleanOwnBusinessId.isEmpty &&
        cleanShopBusinessId == cleanOwnBusinessId &&
        (authVM.canManageBusiness || authVM.isEmployeeAccount)
        
        if isOwnRemoteBusiness {
            BusinessDashboardView()
                .environmentObject(authVM)
                .environmentObject(businessStore)
        } else {
            ShopDetailView(shop: shopStore.binding(for: shop))
        }
    }
    
    private func shopForID(_ id: UUID) -> Shop? {
        shopStore.shop(for: id)
    }
    
    private func shopMatchesSelectedCategory(_ shop: Shop) -> Bool {
        selectedCategory == "Alle" ||
        shop.category.localizedCaseInsensitiveContains(selectedCategory)
    }
    
    private func toggleFavorite(shopID: UUID) {
        shopStore.toggleFavorite(shopID: shopID)
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(greetingText), \(displayFirstName)")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            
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
                
                NavigationLink {
                    AllFavoritesView()
                        .environmentObject(authVM)
                        .environmentObject(businessStore)
                        .environmentObject(shopStore)
                } label: {
                    Text("Alle anzeigen")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(themeBrown)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 15) {
                    ForEach(favoriteShopIDs, id: \.self) { id in
                        if let shop = shopForID(id) {
                            FavoriteCard(
                                shop: shop,
                                onOpen: {
                                    path.append(shop)
                                },
                                onToggleFavorite: {
                                    toggleFavorite(shopID: id)
                                }
                            )
                        }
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
                    ForEach(filteredShopIDs, id: \.self) { id in
                        if let shop = shopForID(id) {
                            NearMeRow(
                                shop: shop,
                                onOpen: {
                                    path.append(shop)
                                },
                                onToggleFavorite: {
                                    toggleFavorite(shopID: id)
                                },
                                isOwnBusinessForCurrentUser: isOwnBusinessForCurrentUser(shop)
                            )
                        }
                    }
                }
                .padding(.horizontal)
            } else {
                emptyShopsState
                    .padding(.horizontal)
            }
        }
    }
    
    private func isOwnBusinessForCurrentUser(_ shop: Shop) -> Bool {
        let cleanShopBusinessId = shop.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cleanOwnBusinessId = authVM.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        return !cleanShopBusinessId.isEmpty &&
        !cleanOwnBusinessId.isEmpty &&
        cleanShopBusinessId == cleanOwnBusinessId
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
    
    private func refreshUserData() async {
        await MainActor.run {
            authVM.loadCurrentUserProfile()
            shopStore.loadFavoritesFromFirestore()
            shopStore.startPublicBusinessesListener()
        }
    }
}

// MARK: - Favorite Card

struct FavoriteCard: View {
    let shop: Shop
    let onOpen: () -> Void
    let onToggleFavorite: () -> Void
    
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
                
                FavoriteHeartButton(
                    isFavorite: shop.isFavorite,
                    action: onToggleFavorite,
                    size: 38
                )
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
    let shop: Shop
    let onOpen: () -> Void
    let onToggleFavorite: () -> Void
    var isOwnBusinessForCurrentUser: Bool = false
    
    private let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 15) {
                    ShopImageFillView(
                        shop: shop,
                        placeholderSystemName: isOwnBusinessForCurrentUser ? "storefront.fill" : "mappin.and.ellipse"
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
                        
                        if isOwnBusinessForCurrentUser {
                            Text("DEIN GESCHÄFT")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(themeBrown)
                                .cornerRadius(6)
                        } else if shop.businessId != nil {
                            Text("STAMPED PARTNER")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(themeBrown)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(themeBrown.opacity(0.10))
                                .cornerRadius(6)
                        }
                    }
                    
                    Spacer()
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
        .padding()
        .background(Color.white)
        .cornerRadius(15)
        .shadow(color: .black.opacity(0.05), radius: 2)
        .padding(.vertical, 4)
    }
}
