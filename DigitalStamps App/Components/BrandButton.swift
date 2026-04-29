//
//  BrandButton.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct BrandButton: View {
    let title: String
    var icon: String? = nil
    var backgroundColor: Color = .brandBrown // Standard ist Braun
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if let iconName = icon {
                    Image(systemName: iconName)
                        .font(.headline)
                }
                Text(title)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18) // Perfekte Höhe
            .background(backgroundColor)
            .foregroundColor(.white)
            .cornerRadius(14)
            // Schatten für professionellen Look
            .shadow(color: backgroundColor.opacity(0.2), radius: 10, x: 0, y: 5)
        }
    }
}
