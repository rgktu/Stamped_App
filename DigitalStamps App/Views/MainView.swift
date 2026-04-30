//
//  MainView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

struct MainView: View {
    @State private var selectedTab = 1
    @State private var showQR = false
    
    // Wir brauchen die zentrale Datenquelle auch hier,
    // damit wir sie an HomeView und StampsView weitergeben können.
    @State private var shops = [
        Shop(name: "Bäckerei Schmidt", category: "Bäckerei", subHeadline: "Bäckerei • 0.5 km", imageName: "bakery", color: .orange, currentStamps: 7, totalStamps: 10, rewardText: "1x gratis Croissant", rewardDescription: "Sammle 10 Stempel", isFavorite: true, isNew: false),
        Shop(name: "Café Central", category: "Café", subHeadline: "Coffee Shop • 1.2 km", imageName: "coffee", color: .brown, currentStamps: 3, totalStamps: 5, rewardText: "1x gratis Cappuccino", rewardDescription: "Sammle 5 Stempel", isFavorite: true, isNew: true),
        Shop(name: "Bio Markt Grün", category: "Markt", subHeadline: "Lebensmittel • 2.4 km", imageName: "bio", color: .green, currentStamps: 0, totalStamps: 10, rewardText: "1x gratis Apfelsaft", rewardDescription: "Sammle 10 Stempel", isFavorite: true, isNew: false)
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            // WELCHE SEITE ZEIGEN?
            if selectedTab == 0 {
                // Jetzt mit Übergabe der Shops
                HomeView(shops: $shops)
            } else if selectedTab == 1 {
                // Jetzt mit Übergabe der Shops
                StampsView(shops: $shops)
            } else {
                Color.gray
            }
            
            // Bindings an die Tab Bar
            CustomTabBar(selectedTab: $selectedTab, showQR: $showQR)
        }
        .edgesIgnoringSafeArea(.bottom)
        // Sheet für den QR-Button
        .sheet(isPresented: $showQR) {
            QRCodeView()
        }
    }
}
