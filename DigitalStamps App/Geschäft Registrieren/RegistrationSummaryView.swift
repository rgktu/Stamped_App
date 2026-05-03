import SwiftUI

struct RegistrationSummaryView: View {
    @Environment(\.dismiss) var dismiss
    
    // --- Mock-Daten ---
    @State private var companyName: String = "Nordic Craft Furniture GmbH"
    @State private var legalForm: String = "Gesellschaft mit beschränkter Haftung (GmbH)"
    @State private var street: String = "Koppelweg 12"
    @State private var city: String = "20095 Hamburg"
    @State private var country: String = "Deutschland"
    
    // --- Steuerungs-States ---
    @State private var showEditDetailsSheet = false
    @State private var showEditLocationSheet = false
    @State private var showSuccessAlert = false
    
    let brandBrown = Color(red: 139/255, green: 90/255, blue: 51/255)
    let backgroundBeige = Color(red: 252/255, green: 251/255, blue: 249/255)
    
    var body: some View {
        ZStack {
            backgroundBeige.ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 0) {
                Text("Geschäft registrieren")
                    .font(.system(size: 16, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)

                Group {
                    HStack {
                        Button(action: { dismiss() }) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                        }
                        Spacer()
                        Text("Schritt 05 von 05")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                    }
                    .padding(.top, 10)
                    
                    GeometryReader { geo in
                        Capsule()
                            .fill(brandBrown)
                            .frame(width: geo.size.width, height: 6)
                    }
                    .frame(height: 6)
                    .padding(.top, 15)
                }
                .padding(.horizontal, 20)
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Daten prüfen")
                                .font(.system(size: 32, weight: .bold))
                            
                            Text("Bitte kontrollieren Sie Ihre Angaben ein letztes Mal, bevor Sie die Registrierung abschließen.")
                                .font(.system(size: 15))
                                .foregroundColor(.gray)
                                .lineSpacing(2)
                        }
                        .padding(.top, 25)
                        
                        // --- Karten-Sektionen (jetzt mit eindeutigen Namen) ---
                        RegSummaryCard(title: "Geschäftsdetails", action: { showEditDetailsSheet = true }) {
                            VStack(alignment: .leading, spacing: 15) {
                                RegSummaryRow(label: "UNTERNEHMENSNAME", value: companyName)
                                RegSummaryRow(label: "RECHTSFORM", value: legalForm)
                            }
                        }
                        
                        RegSummaryCard(title: "Standort", action: { showEditLocationSheet = true }) {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "mappin.and.ellipse")
                                    .foregroundColor(brandBrown)
                                    .padding(.top, 2)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(street)
                                    Text(city)
                                    Text(country)
                                }
                                .font(.system(size: 15))
                            }
                        }
                        
                        RegSummaryCard(title: "Abonnement", action: { }) {
                            HStack {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(brandBrown.opacity(0.1))
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "star.fill")
                                        .foregroundColor(brandBrown)
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Pro Plan")
                                        .font(.system(size: 16, weight: .bold))
                                    Text("Jährliche Abrechnung")
                                        .font(.system(size: 12))
                                        .foregroundColor(.gray)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("19,00 €")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(brandBrown)
                                    Text("PRO MONAT")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(.gray)
                                }
                            }
                            .padding(12)
                            .background(Color.white)
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(brandBrown.opacity(0.1), lineWidth: 1))
                        }
                        
                        Text("Durch Klicken auf \"Kostenpflichtig registrieren\" akzeptieren Sie unsere **AGB** sowie die **Datenschutzerklärung**.")
                            .font(.system(size: 11))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 10)
                        
                        VStack(spacing: 12) {
                            Button(action: { showSuccessAlert = true }) {
                                HStack {
                                    Text("Kostenpflichtig registrieren")
                                        .font(.system(size: 16, weight: .bold))
                                    Image(systemName: "chevron.right")
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(brandBrown)
                                .cornerRadius(12)
                            }
                            
                            Button(action: { dismiss() }) {
                                Text("Zurück")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.black)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 56)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2), lineWidth: 1))
                            }
                        }
                        .padding(.bottom, 30)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .navigationBarHidden(true)
        .alert("Registrierung erfolgreich", isPresented: $showSuccessAlert) {
            Button("Zum Dashboard", role: .cancel) { }
        } message: {
            Text("Ihre Daten werden nun geprüft. Wir melden uns in Kürze per E-Mail.")
        }
        .sheet(isPresented: $showEditDetailsSheet) {
            RegEditFormView(title: "Geschäftsdetails", fields: [
                ("Unternehmensname", $companyName),
                ("Rechtsform", $legalForm)
            ])
        }
        .sheet(isPresented: $showEditLocationSheet) {
            RegEditFormView(title: "Standort", fields: [
                ("Straße & Hausnummer", $street),
                ("PLZ & Ort", $city),
                ("Land", $country)
            ])
        }
    }
}

// --- Hilfskomponenten (mit eindeutigen Präfixen 'Reg' gegen Redeclaration-Fehler) ---

struct RegSummaryCard<Content: View>: View {
    let title: String
    let action: () -> Void
    let content: Content
    let brandBrown = Color(red: 139/255, green: 90/255, blue: 51/255)
    
    init(title: String, action: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.action = action
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text(title).font(.system(size: 18, weight: .bold))
                Spacer()
                Button(action: action) {
                    Label("Bearbeiten", systemImage: "pencil").font(.system(size: 13, weight: .medium))
                }
                .foregroundColor(brandBrown)
            }
            content
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
    }
}

struct RegSummaryRow: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 10, weight: .bold)).foregroundColor(.gray).tracking(1)
            Text(value).font(.system(size: 15)).foregroundColor(.black)
        }
    }
}

struct RegEditFormView: View {
    @Environment(\.dismiss) var dismiss
    let title: String
    var fields: [(String, Binding<String>)]
    let brandBrown = Color(red: 139/255, green: 90/255, blue: 51/255)
    
    var body: some View {
        NavigationView {
            Form {
                ForEach(0..<fields.count, id: \.self) { index in
                    TextField(fields[index].0, text: fields[index].1)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fertig") { dismiss() }.foregroundColor(brandBrown).fontWeight(.bold)
                }
            }
        }
    }
}

#Preview {
    RegistrationSummaryView()
}
