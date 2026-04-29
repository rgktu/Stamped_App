//
//  CheckboxStyle.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 29.04.26.
//

import SwiftUI

struct CheckboxStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(action: {
            configuration.isOn.toggle()
        }) {
            HStack(alignment: .top) {
                Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(configuration.isOn ? .brandBrown : .gray)
                    .font(.system(size: 20))
                
                configuration.label
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}
