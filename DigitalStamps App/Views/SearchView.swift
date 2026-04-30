//
//  SearchView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

struct SearchView: View {
    @Binding var shops: [Shop]
    @Binding var isSearching: Bool
    @State private var searchText = ""
    
    // Farbe für den "Abbrechen" Button und Fortschrittsbalken
    let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var filteredShops: [Shop] {
        if searchText.isEmpty {
            return shops
        } else {
            return shops.filter { $0.name.localizedCaseInsensitiveContains(searchText) || $0.category.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // --- CUSTOM SEARCH HEADER ---
                HStack(spacing: 15) {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        TextField("Bäckerei", text: $searchText)
                            .autocorrectionDisabled()
                        
                        if !searchText.isEmpty {
                            Button(action: { searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray.opacity(0.6))
                            }
                        }
                    }
                    .padding(10)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    Button("Abbrechen") {
                        isSearching = false
                    }
                    .foregroundColor(themeBrown)
                    .font(.system(size: 17, weight: .semibold))
                }
                .padding()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Suchergebnisse")
                            .font(.title2)
                            .bold()
                            .padding(.horizontal)
                        
                        ForEach(filteredShops) { shop in
                            NavigationLink(destination: ShopDetailView(shop: bindingFor(shop: shop))) {
                                SearchResultRow(shop: shop)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.top, 10)
                }
            }
        }
    }
    
    // Hilfsfunktion um das richtige Binding für den Shop zu finden
    private func bindingFor(shop: Shop) -> Binding<Shop> {
        guard let index = shops.firstIndex(where: { $0.id == shop.id }) else {
            fatalError("Shop nicht gefunden")
        }
        return $shops[index]
    }
}

struct SearchResultRow: View {
    let shop: Shop
    let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        HStack(spacing: 15) {
            // --- BILD PLATZHALTER ---
            RoundedRectangle(cornerRadius: 15)
                .fill(shop.color.opacity(0.2))
                .frame(width: 80, height: 80)
                .overlay(
                    Image(systemName: "storefront")
                        .foregroundColor(shop.color)
                        .font(.title2)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(shop.name)
                            .font(.system(size: 18, weight: .bold))
                        Text("\(shop.category) • 0.4 km entfernt") // Beispielwert für Entfernung
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                
                Spacer(minLength: 5)
                
                // --- FORTSCHRITTSBALKEN ---
                VStack(alignment: .trailing, spacing: 4) {
                    Text(shop.currentStamps == shop.totalStamps ? "GESCHAFFT!" : "\(shop.currentStamps)/\(shop.totalStamps) Stempel")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(themeBrown)
                    
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(0.2))
                                .frame(height: 8)
                            
                            Capsule()
                                .fill(themeBrown)
                                .frame(width: geo.size.width * CGFloat(Double(shop.currentStamps) / Double(shop.totalStamps)), height: 8)
                        }
                    }
                    .frame(height: 8)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
        .padding(.horizontal)
    }
}
