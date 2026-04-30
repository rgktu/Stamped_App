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
            HomeView() // Hier landet der User nach dem Klick
        } else {
            LoginView()
        }
    }
}
