//
//  BusinessRegistrationFlowView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 01.05.26.
//

import SwiftUI

struct BusinessRegistrationFlowView: View {
    @StateObject var regVM = BusinessRegistrationViewModel()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            // Hier wird basierend auf der Zahl im ViewModel entschieden, welche View aktiv ist
            switch regVM.currentStep {
            case 1:
                RegisterBusinessStep1View()
            case 2:
                TaxInformationView()
            case 3:
                BankverbindungView()
            case 4:
                SubscriptionView()
            case 5:
                DatenPruefenView(onSuccess: {
                    // Was passiert, wenn alles fertig ist?
                    dismiss()
                })
            default:
                RegisterBusinessStep1View()
            }
        }
        .environmentObject(regVM) // Das macht regVM in JEDER Unterview verfügbar
    }
}
