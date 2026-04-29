//
//  HomeView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct HomeView: View {
    @State private var searchText = ""
    @State private var selectedCategory = "Alle" // Merkt sich, welche Kategorie aktiv ist
    
    // Deine Kategorien als einfache Liste
    let categories = ["Alle", "Fashion", "Food", "Blumen", "Gesundheit", "Beauty", "Technik"]
    
    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    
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
                    
                    // --- KATEGORIE-BALKEN (Direkt unter Suche) ---
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(categories, id: \.self) { category in
                                Button(action: {
                                    selectedCategory = category
                                }) {
                                    Text(category)
                                        .font(.system(size: 14, weight: .semibold))
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 10)
                                        // Farbe ändert sich, wenn ausgewählt
                                        .background(selectedCategory == category ? Color.brown : Color(.systemGray6))
                                        .foregroundColor(selectedCategory == category ? .white : .black)
                                        .clipShape(Capsule()) // Macht es zum runden Balken
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    // --- FAVORITEN ---
                    VStack(alignment: .leading) {
                        Text("Deine Favoriten")
                            .font(.title3)
                            .bold()
                            .padding(.horizontal)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 15) {
                                StoreCard(name: "Bäckerei Schmidt", sub: "Frisch • 0.4km")
                                StoreCard(name: "Café Müller", sub: "Kaffee • 1.2km")
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // Platzhalter für TabBar-Abstand unten
                    Color.clear.frame(height: 100)
                }
            }
            
            // Platz für deine TabBar (kommt als nächstes)
            // CustomTabBar(...)
        }
        .edgesIgnoringSafeArea(.bottom)
    }
}

// Hilfs-Komponente für die Favoriten-Karten
struct StoreCard: View {
    let name: String
    let sub: String
    var body: some View {
        VStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 240, height: 150)
            
            Text(name).font(.headline).padding(.top, 5)
            Text(sub).font(.subheadline).foregroundColor(.secondary)
        }
    }
}

struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        HomeView()
    }
}
