//
//  MainView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//
import SwiftUI

struct MainView: View {
    @State private var selectedTab = 1
    @State private var showQR = false // Dasx hier hat gefehlt!
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // WELCHE SEITE ZEIGEN?
            if selectedTab == 0 {
                HomeView()
            } else if selectedTab == 1 {
                StampsView()
            } else {
                Color.gray
            }
            
            // Jetzt übergeben wir beide Bindings an die Tab Bar
            CustomTabBar(selectedTab: $selectedTab, showQR: $showQR)
        }
        .edgesIgnoringSafeArea(.bottom)
        // Und wir fügen das Sheet hinzu, damit der Button auch etwas öffnet
        .sheet(isPresented: $showQR) {
            QRCodeView()
        }
    }
}
