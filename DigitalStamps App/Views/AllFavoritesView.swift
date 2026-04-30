//
//  AllFavoritesView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

struct AllFavoritesView: View {
    @Binding var shops: [Shop]
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // --- KOMPAKTER HEADER (Wie in ShopDetailView) ---
            ZStack {
                HStack {
                    Button(action: { dismiss() }) {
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
            .padding(.vertical, 8)
            .background(Color.white)

            ScrollView {
                VStack(spacing: 20) {
                    ForEach(shops.indices, id: \.self) { index in
                        if shops[index].isFavorite {
                            NavigationLink(value: shops[index]) {
                                BigFavoriteCard(shop: $shops[index])
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    
                    Text("\(shops.filter({$0.isFavorite}).count) FAVORITEN GESPEICHERT")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.gray.opacity(0.6))
                        .padding(.top, 10)
                        .kerning(1.2)
                }
                .padding()
            }
            .background(Color(.systemGray6).opacity(0.3))
        }
        .navigationBarHidden(true)
    }
}

struct BigFavoriteCard: View {
    @Binding var shop: Shop
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // --- BILD-BEREICH ---
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 0) // CornerRadius kommt vom Container
                    .fill(shop.color.opacity(0.15))
                    .frame(height: 180)
                    .overlay(
                        Image(systemName: "storefront")
                            .font(.system(size: 40))
                            .foregroundColor(shop.color)
                    )
                
                // Herz-Button (FIXED: Icon jetzt sichtbar)
                Button(action: { shop.isFavorite = false }) {
                    ZStack {
                        Circle()
                            .fill(.white)
                            .frame(width: 35, height: 35)
                            .shadow(color: .black.opacity(0.1), radius: 4)
                        
                        Image(systemName: "heart.fill")
                            .foregroundColor(.red)
                            .font(.system(size: 18))
                    }
                }
                .padding(15)
            }
            
            // --- TEXT-BEREICH ---
            VStack(alignment: .leading, spacing: 4) {
                Text(shop.name)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                
                HStack(spacing: 12) {
                    Label(shop.category, systemImage: "tag.fill")
                    Label(shop.subHeadline.components(separatedBy: "•").last?.trimmingCharacters(in: .whitespaces) ?? "", systemImage: "mappin.and.ellipse")
                }
                .font(.system(size: 13))
                .foregroundColor(.secondary)
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
        }
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}
