//
//  HomeView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct HomeView: View {
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var selectedCategory = "Alle"
    
    @Binding var shops: [Shop]
    
    let categories = ["Alle", "Fashion", "Food", "Blumen", "Gesundheit", "Beauty", "Technik"]

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 25) {
                        headerSection
                        searchBarDummy
                        categoryPicker

                        if !shops.filter({ $0.isFavorite }).isEmpty {
                            favoriteHorizontalSection
                        }

                        nearMeSection
                        
                        Color.clear.frame(height: 100)
                    }
                }
            }
            .navigationDestination(for: String.self) { view in
                if view == "AllFavorites" {
                    AllFavoritesView(shops: $shops)
                }
            }
            .navigationDestination(for: Shop.self) { shop in
                if let index = shops.firstIndex(where: { $0.id == shop.id }) {
                    ShopDetailView(shop: $shops[index])
                }
            }
            .fullScreenCover(isPresented: $isSearching) {
                SearchView(shops: $shops, isSearching: $isSearching)
            }
        }
    }
    
    // MARK: - Sections
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Guten Morgen").font(.subheadline).foregroundColor(.secondary)
            Text("Entdecken").font(.system(size: 32, weight: .bold, design: .rounded))
        }.padding(.horizontal).padding(.top)
    }

    private var searchBarDummy: some View {
        Button(action: { isSearching = true }) {
            HStack {
                Image(systemName: "magnifyingglass")
                Text("Geschäft suchen...")
                Spacer()
            }
            .foregroundColor(.gray)
            .padding(12).background(Color(.systemGray6)).cornerRadius(15).padding(.horizontal)
        }
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(categories, id: \.self) { cat in
                    Button(cat) { selectedCategory = cat }
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 20).padding(.vertical, 10)
                        .background(selectedCategory == cat ? Color(red: 0.44, green: 0.31, blue: 0.22) : Color(.systemGray6))
                        .foregroundColor(selectedCategory == cat ? .white : .black)
                        .clipShape(Capsule())
                }
            }.padding(.horizontal)
        }
    }

    private var favoriteHorizontalSection: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Favoriten").font(.title2).bold()
                Spacer()
                NavigationLink("Alle anzeigen", value: "AllFavorites")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(red: 0.44, green: 0.31, blue: 0.22))
            }.padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 15) {
                    // Wir nutzen indices, um ein Binding an die FavoriteCard zu übergeben
                    ForEach(shops.indices, id: \.self) { index in
                        if shops[index].isFavorite {
                            FavoriteCard(shop: $shops[index])
                        }
                    }
                }.padding(.horizontal)
            }
        }
    }

    private var nearMeSection: some View {
        VStack(alignment: .leading) {
            Text("In deiner Nähe").font(.title2).bold().padding(.horizontal)
            ForEach(shops.indices, id: \.self) { index in
                NavigationLink(value: shops[index]) {
                    NearMeRow(shop: shops[index])
                }
                .buttonStyle(PlainButtonStyle())
            }.padding(.horizontal)
        }
    }
}

// MARK: - Unter-Views (Karten)

struct FavoriteCard: View {
    @Binding var shop: Shop // Binding, damit das Herz klickbar ist
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                // Klick auf die Karte führt zur Detailseite
                NavigationLink(value: shop) {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(shop.color.opacity(0.15))
                        .frame(width: 220, height: 130)
                        .overlay(
                            Image(systemName: "storefront")
                                .font(.system(size: 30))
                                .foregroundColor(shop.color)
                        )
                }
                .buttonStyle(PlainButtonStyle())
                
                // Klick auf das Herz schaltet Favorit aus
                Button(action: {
                    withAnimation(.spring()) {
                        shop.isFavorite.toggle()
                    }
                }) {
                    Image(systemName: shop.isFavorite ? "heart.fill" : "heart")
                        .foregroundColor(.red)
                        .padding(8)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.1), radius: 3)
                }
                .padding(10)
            }
            
            Text(shop.name).font(.system(size: 16, weight: .bold)).foregroundColor(.black)
            Text(shop.subHeadline).font(.system(size: 12)).foregroundColor(.secondary)
        }
    }
}

struct NearMeRow: View {
    let shop: Shop
    var body: some View {
        HStack(spacing: 15) {
            RoundedRectangle(cornerRadius: 15)
                .fill(shop.color.opacity(0.1))
                .frame(width: 60, height: 60)
                .overlay(Image(systemName: "mappin.and.ellipse").foregroundColor(shop.color))
            VStack(alignment: .leading) {
                Text(shop.name).bold().foregroundColor(.black)
                Text(shop.subHeadline).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundColor(.gray)
        }
        .padding().background(Color.white).cornerRadius(15).shadow(color: .black.opacity(0.05), radius: 2)
        .padding(.vertical, 4)
    }
}
