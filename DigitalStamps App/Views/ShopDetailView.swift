//
//  ShopDetailView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

struct ShopDetailView: View {
    @Binding var shop: Shop // Binding hinzugefügt, damit das Herz-Klicken gespeichert wird
    @Environment(\.dismiss) var dismiss
    
    // Braunton für die Schrift (passend zur Kategorie-Box)
    let brownColor = Color(red: 0.55, green: 0.35, blue: 0.25)
    
    var stampsRemaining: Int {
        max(0, shop.totalStamps - shop.currentStamps)
    }

    var body: some View {
        VStack(spacing: 0) {
            // --- HEADER ---
            ZStack {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.black)
                    }
                    Spacer()
                }
                Text(shop.name).font(.system(size: 17, weight: .bold))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    
                    // --- BILD-KARTE ---
                    ZStack(alignment: .bottomLeading) {
                        RoundedRectangle(cornerRadius: 28)
                            .fill(shop.color.opacity(0.15))
                            .frame(height: 200)
                            .overlay(
                                Image(systemName: "storefront")
                                    .font(.system(size: 45))
                                    .foregroundColor(shop.color)
                            )
                        
                        // Favoriten-Herz (Oben rechts)
                        VStack {
                            HStack {
                                Spacer()
                                Button(action: {
                                    shop.isFavorite.toggle() // Wechselt Favoriten-Status
                                }) {
                                    ZStack {
                                        Circle()
                                            .fill(.white.opacity(0.6))
                                            .frame(width: 38, height: 38)
                                        
                                        Image(systemName: shop.isFavorite ? "heart.fill" : "heart")
                                            .foregroundColor(shop.isFavorite ? .red : .white)
                                            .font(.system(size: 20))
                                    }
                                }
                                .padding(15)
                            }
                            Spacer()
                        }
                        
                        // Badge & Text (JETZT IN BRAUN)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(shop.category.uppercased())
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(brownColor)
                                .foregroundColor(.white)
                                .cornerRadius(6)
                            
                            // Schriftfarbe auf Braun geändert für bessere Lesbarkeit
                            Text(shop.subHeadline)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(brownColor)
                        }
                        .padding(20)
                    }
                    .padding(.horizontal)

                    // --- RESTLICHE SEKTIONEN ---
                    VStack(spacing: 6) {
                        Text("Noch \(stampsRemaining) Stempel bis zur Belohnung")
                            .font(.system(size: 24, weight: .bold))
                            .multilineTextAlignment(.center)
                        
                        Text(shop.rewardDescription)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 30)

                    // Stempel Board
                    VStack {
                        LazyVGrid(columns: Array(repeating: GridItem(.fixed(48), spacing: 12), count: 5), spacing: 18) {
                            ForEach(1...shop.totalStamps, id: \.self) { index in
                                if index <= shop.currentStamps {
                                    ZStack {
                                        Circle().fill(brownColor).frame(width: 48, height: 48)
                                        Image(systemName: "checkmark.seal.fill").foregroundColor(.white).font(.system(size: 20))
                                    }
                                } else {
                                    Circle().stroke(Color.gray.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [4]))
                                        .frame(width: 48, height: 48)
                                        .overlay(Text("\(index)").font(.system(size: 14, weight: .bold)).foregroundColor(.gray.opacity(0.3)))
                                }
                            }
                        }
                        .padding(25)
                    }
                    .background(Color.white).cornerRadius(25).shadow(color: .black.opacity(0.04), radius: 10).padding(.horizontal)

                    // Green Box
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(Color.green.opacity(0.12)).frame(width: 40, height: 40)
                            Image(systemName: "gift.fill").foregroundColor(.green).font(.system(size: 16))
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Nächste Belohnung").font(.system(size: 15, weight: .bold))
                            Text(shop.rewardText).font(.system(size: 14)).foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding(15).background(Color.green.opacity(0.06)).cornerRadius(18).padding(.horizontal)
                }
            }
        }
        .navigationBarHidden(true)
        .background(Color.white.ignoresSafeArea())
    }
}
