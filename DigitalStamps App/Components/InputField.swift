//
//  InputField.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct InputField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.black.opacity(0.8))
                .padding(.leading, 2)
            
            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                }
            }
            .font(.system(size: 16, design: .rounded))
            .padding()
            .frame(height: 55) // Standard-Höhe für alle Felder
            .background(Color.white)
            .cornerRadius(12)
            // Dezenter Rahmen
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.brandBorder, lineWidth: 1)
            )
            // Sehr weicher Schatten
            .shadow(color: Color.brandShadow, radius: 8, x: 0, y: 2)
        }
    }
}
