//
//  StyleConfig.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

// MARK: - Exakte Farben aus dem Design
extension Color {
    // Das Haupt-Braun
    static let brandBrown = Color(red: 0.498, green: 0.349, blue: 0.227)
    // Ein helles, warmes Creme-Weiß für den Hintergrund
    static let brandBackground = Color(red: 0.988, green: 0.984, blue: 0.976)
    // Weicher Schatten
    static let brandShadow = Color.black.opacity(0.04)
    // Rahmenfarbe
    static let brandBorder = Color.black.opacity(0.06)
}

// MARK: - Der rotierende Hintergrund-Effekt
struct RotatingBackgroundView: View {
    @State private var rotation: Double = 0
    
    var body: some View {
        ZStack {
            Color.brandBackground.ignoresSafeArea()
            
            // Ein weicher, großer Farbkreis, der sich dreht
            RadialGradient(
                gradient: Gradient(colors: [
                    Color.brandBrown.opacity(0.08), // Sehr dezentes Braun
                    Color.brandBackground
                ]),
                center: .center,
                startRadius: 10,
                endRadius: 500
            )
            .scaleEffect(1.5)
            .offset(x: 100, y: -200) // Positionierung des Effekts
            .rotationEffect(.degrees(rotation))
            .onAppear {
                withAnimation(Animation.linear(duration: 40).repeatForever(autoreverses: false)) {
                    self.rotation = 360
                }
            }
        }
    }
}
