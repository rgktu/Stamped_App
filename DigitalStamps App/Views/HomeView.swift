//
//  HomeView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct HomeView: View {
    @State private var searchText = ""
    @State private var selectedCategory = "Alle"
    @State private var selectedTab = 0
    
    let categories = ["Alle", "Fashion", "Food", "Blumen", "Gesundheit", "Beauty", "Technik"]
    
    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    
                    // --- HEADER ---
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Guten Morgen")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("Entdecken")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                    }
                    .padding(.horizontal)
                    .padding(.top, 20)
                    
                    // --- SUCHE ---
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        TextField("Geschäft suchen...", text: $searchText)
                    }
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(15)
                    .padding(.horizontal)
                    
                    // --- KATEGORIE-BALKEN ---
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(categories, id: \.self) { category in
                                Button(action: { selectedCategory = category }) {
                                    Text(category)
                                        .font(.system(size: 14, weight: .semibold))
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 10)
                                        .background(selectedCategory == category ? Color(red: 0.44, green: 0.31, blue: 0.22) : Color(.systemGray6))
                                        .foregroundColor(selectedCategory == category ? .white : .black)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    // --- FAVORITEN ---
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Text("Deine Favoriten")
                                .font(.title2).bold()
                            Spacer()
                            Button("Alle zeigen") { }
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color(red: 0.44, green: 0.31, blue: 0.22))
                        }
                        .padding(.horizontal)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 15) {
                                // Beispiel Karte 1 mit Rating
                                FavoriteCard(name: "Bäckerei Schmidt", sub: "Frische Backwaren • 0.4 km", rating: "8/10")
                                
                                // Beispiel Karte 2 mit NEU Badge
                                FavoriteCard(name: "Café Centr", sub: "Kaffee & Kuchen", badge: "NEU")
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // --- IN DEINER NÄHE ---
                    VStack(alignment: .leading, spacing: 15) {
                        Text("In deiner Nähe")
                            .font(.title2).bold()
                            .padding(.horizontal)
                        
                        VStack(spacing: 12) {
                            NearMeRow(name: "Modewelt", sub: "Mode & Accessoires • 300m")
                            NearMeRow(name: "Der Buchladen", sub: "Bücher • 850m")
                        }
                        .padding(.horizontal)
                    }
                    
                    // Abstand für die TabBar
                    Color.clear.frame(height: 120)
                }
            }
            
            // --- TAB BAR ---
            CustomTabBar(selectedTab: $selectedTab)
        }
        .edgesIgnoringSafeArea(.bottom)
    }
}

// MARK: - Sub-Views

struct FavoriteCard: View {
    let name: String
    let sub: String
    var rating: String? = nil
    var badge: String? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                // Bild-Platzhalter
                RoundedRectangle(cornerRadius: 25)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 260, height: 160)
                
                // Rating Label
                if let r = rating {
                    HStack(spacing: 4) {
                        Image(systemName: "star.circle.fill")
                            .foregroundColor(.orange)
                        Text(r)
                            .font(.caption2).bold()
                    }
                    .padding(8)
                    .background(Color.white)
                    .clipShape(Capsule())
                    .padding(12)
                }
                
                // Neu Label
                if let b = badge {
                    Text(b)
                        .font(.caption2).bold()
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(red: 0.44, green: 0.31, blue: 0.22).opacity(0.8))
                        .clipShape(Capsule())
                        .padding(12)
                }
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.headline)
                Text(sub).font(.subheadline).foregroundColor(.secondary)
            }
        }
    }
}

struct NearMeRow: View {
    let name: String
    let sub: String
    
    var body: some View {
        HStack(spacing: 15) {
            // Kleines Vorschaubild Platzhalter
            RoundedRectangle(cornerRadius: 15)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 60, height: 60)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.system(size: 16, weight: .bold))
                Text(sub).font(.system(size: 13)).foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.gray.opacity(0.5))
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
    }
}


struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        HomeView()
    }
}
