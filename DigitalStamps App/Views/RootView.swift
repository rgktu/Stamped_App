//
//  RootView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct RootView: View {
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    
    var body: some View {
        if isLoggedIn {
            // STATT HomeView() rufen wir hier die MainContainerView() auf.
            // Die MainContainerView hat ihre eigene 'shops' Datenquelle.
            MainContainerView()
        } else {
            LoginView()
        }
    }
}
