//
//  KundenScanFlowView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

struct KundenScanFlowView: View {
    @Environment(\.dismiss) var dismiss
    @State private var activeStep: ScanStep = .scanner
    @State private var customerID: String = ""
    
    enum ScanStep {
        case scanner, manualInput, result
    }
    
    var body: some View {
        ZStack {
            switch activeStep {
            case .scanner:
                ScannerMainView(activeStep: $activeStep)
            case .manualInput:
                ManualIDInputView(activeStep: $activeStep, customerID: $customerID)
            case .result:
                ScanResultView(activeStep: $activeStep)
            }
        }
        .transition(.opacity)
        .animation(.default, value: activeStep)
    }
}
// MARK: - 1. SCANNER VIEW
struct ScannerMainView: View {
    @Binding var activeStep: KundenScanFlowView.ScanStep
    @Environment(\.dismiss) var dismiss
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack {
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "arrow.left").font(.title3).foregroundColor(.black)
                }
                Spacer()
                Text("Kunden-QR scannen").font(.headline)
                Spacer()
                Image(systemName: "flashlight.on.fill")
                    .padding(8).background(Color.white).clipShape(Circle()).shadow(radius: 2)
            }
            .padding()
            
            Text("Kundenidentifikation").font(.caption).foregroundColor(.gray).padding(.top)
            
            // Scanner Dummy Rahmen
            ZStack {
                RoundedRectangle(cornerRadius: 30)
                    .fill(Color.black.opacity(0.1))
                    .frame(height: 350)
                
                Image(systemName: "viewfinder")
                    .font(.system(size: 300, weight: .ultraLight))
                    .foregroundColor(activeColor)
                
                Text("Kamera-Feed hier") // Platzhalter für echte Kamera
                    .foregroundColor(.gray)
            }
            .padding(30)
            
            VStack(spacing: 8) {
                Text("Positionieren Sie den QR-Code\ndes Kunden im Rahmen")
                    .bold().multilineTextAlignment(.center)
                Text("Der Scanvorgang startet automatisch,\nsobald der Code erkannt wird.")
                    .font(.caption).foregroundColor(.gray).multilineTextAlignment(.center)
            }
            
            Button(action: { activeStep = .result }) {
                Text("Warte auf Scan...").font(.footnote).padding(8)
                    .background(activeColor.opacity(0.1)).cornerRadius(20)
            }
            .padding(.top)
            
            Spacer()
            
            Button("Weiter") { activeStep = .result }
                .buttonStyle(LargeBrandButtonStyle())
            
            Button(action: { activeStep = .manualInput }) {
                HStack {
                    Image(systemName: "keyboard")
                    Text("ID manuell eingeben")
                }
                .font(.subheadline).bold().foregroundColor(activeColor)
                .frame(maxWidth: .infinity).padding().overlay(
                    RoundedRectangle(cornerRadius: 15).stroke(activeColor.opacity(0.3))
                )
            }
            .padding(.horizontal)
            .padding(.bottom, 30)
        }
    }
}

// MARK: - 2. MANUELLE EINGABE
struct ManualIDInputView: View {
    @Binding var activeStep: KundenScanFlowView.ScanStep
    @Binding var customerID: String
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Button(action: { activeStep = .scanner }) {
                    Image(systemName: "arrow.left").font(.title3).foregroundColor(.black)
                }
                Spacer()
                Text("ID manuell eingeben").font(.headline)
                Spacer()
                Color.clear.frame(width: 30)
            }.padding()
            
            VStack(spacing: 10) {
                Text("Kunden-ID eingeben").font(.title2).bold()
                Text("Geben Sie die 8-stellige Kunden-ID ein,\num fortzufahren.")
                    .font(.subheadline).foregroundColor(.gray).multilineTextAlignment(.center)
            }
            .padding(.top, 40)
            
            // Dummy Code Felder
            HStack(spacing: 15) {
                ForEach(0..<4) { i in
                    VStack {
                        Text(i < customerID.count ? "9" : "").font(.title).bold()
                        Rectangle().fill(i < customerID.count ? activeColor : Color.gray.opacity(0.3)).frame(height: 2)
                    }.frame(width: 30)
                }
                Text("|").foregroundColor(activeColor)
                ForEach(0..<4) { _ in
                    Rectangle().fill(Color.gray.opacity(0.3)).frame(width: 30, height: 2)
                }
            }
            .padding(.vertical, 40)
            
            // Nummern-Pad Dummy
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 20) {
                ForEach(1...9, id: \.self) { num in
                    Button("\(num)") { customerID.append("\(num)") }.font(.title2).bold().foregroundColor(.black)
                        .frame(height: 60).background(Color.white).cornerRadius(15).shadow(radius: 1)
                }
                Color.clear
                Button("0") { customerID.append("0") }.font(.title2).bold().foregroundColor(.black)
                    .frame(height: 60).background(Color.white).cornerRadius(15).shadow(radius: 1)
                Button(action: { if !customerID.isEmpty { customerID.removeLast() } }) {
                    Image(systemName: "delete.left").font(.title2).foregroundColor(.black)
                }
            }
            .padding(.horizontal, 30)
            
            Spacer()
            
            Button("Kunden finden →") { activeStep = .result }
                .buttonStyle(LargeBrandButtonStyle())
            
            Button("Zurück zum Scanner") { activeStep = .scanner }
                .font(.caption).bold().foregroundColor(.gray)
                .padding(.bottom, 30)
        }
    }
}

// MARK: - 3. ERGEBNIS VIEW
struct ScanResultView: View {
    @Binding var activeStep: KundenScanFlowView.ScanStep
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        ScrollView {
            VStack(spacing: 25) {
                Text("Kunden-Scan").font(.headline).padding()
                
                HStack {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                    Text("QR-Code erfolgreich erkannt").font(.subheadline).foregroundColor(.green)
                }
                .padding().frame(maxWidth: .infinity).background(Color.green.opacity(0.1)).cornerRadius(15)
                
                VStack {
                    Image(systemName: "person.crop.circle.fill") // Platzhalter für Mayimilian
                        .resizable().frame(width: 100, height: 100).foregroundColor(.gray.opacity(0.3))
                    Text("Mayimilian Weber").font(.title2).bold()
                    Text("Stammkunde seit April 2023").font(.caption).foregroundColor(.gray)
                }
                
                // Stempelkarte
                VStack(alignment: .leading) {
                    HStack {
                        Text("Stempelkarte").font(.caption).bold().foregroundColor(.gray)
                        Spacer()
                        Image(systemName: "checkmark.seal.fill").foregroundColor(activeColor)
                    }
                    
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 10) {
                        ForEach(0..<6) { _ in
                            Image(systemName: "cup.and.saucer.fill")
                                .padding(10).background(activeColor.opacity(0.15)).clipShape(Circle()).foregroundColor(activeColor)
                        }
                        ForEach(7..<10) { _ in
                            Circle().stroke(Color.gray.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [2]))
                                .frame(width: 40, height: 40)
                        }
                        Image(systemName: "gift.fill")
                            .padding(10).background(activeColor.opacity(0.1)).clipShape(Circle()).foregroundColor(activeColor)
                    }
                }
                .padding().background(Color.white).cornerRadius(20).shadow(radius: 2)
                
                VStack(spacing: 12) {
                    Button("Stempel geben") { }
                        .buttonStyle(LargeBrandButtonStyle())
                    
                    Button(action: {}) {
                        HStack {
                            Image(systemName: "gift")
                            Text("Belohnung einlösen")
                        }
                        .font(.headline).foregroundColor(.gray.opacity(0.5))
                        .frame(maxWidth: .infinity).padding().background(Color.gray.opacity(0.1)).cornerRadius(15)
                    }
                }
                
                Button("Zurück zum Scanner") { activeStep = .scanner }
                    .font(.caption).bold().foregroundColor(.gray).padding(.top)
            }
            .padding()
        }
    }
}

// Hilfs-Button Style
struct LargeBrandButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundColor(.white)
            .frame(maxWidth: .infinity).padding()
            .background(Color(red: 0.44, green: 0.31, blue: 0.22))
            .cornerRadius(15).padding(.horizontal)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
    }
}
