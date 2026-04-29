//
//  OTPField.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct OTPField: View {
    @Binding var code: [String]
    
    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<6, id: \.self) { index in
                TextField("", text: $code[index])
                    .frame(width: 45, height: 55)
                    .background(Color.white)
                    .cornerRadius(10)
                    .multilineTextAlignment(.center)
                    .keyboardType(.numberPad)
                    .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.brandBorder, lineWidth: 1) // Nutzt jetzt den professionellen Rahmen
                )
            }
        }
    }
}
