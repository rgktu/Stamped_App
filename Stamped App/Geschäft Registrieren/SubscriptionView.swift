import SwiftUI

struct SubscriptionView: View {
    @Environment(\.dismiss) var dismiss
    @State private var selectedPlan: String = "Pro"
    @State private var navigateToStep1 = false
    @State private var showTrialInfo = false
    
    let brandBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    let backgroundColor = Color(red: 0.98, green: 0.97, blue: 0.95)
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // 1. TITEL GANZ OBEN
                    VStack(spacing: 4) {
                        Text("Wählen Sie Ihr Abo")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        Text("Finden Sie das passende Paket für Ihr Unternehmen.")
                            .font(.system(size: 13))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20) // Abstand zum oberen Bildschirmrand
                    
                    // 2. ZURÜCK BUTTON (Weiter unten)
                    HStack {
                        Button(action: { dismiss() }) {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.left")
                                    .font(.system(size: 16, weight: .bold))
        
                                    .font(.system(size: 14))
                            }
                            .foregroundColor(.black)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 25) // Hier steuerst du, wie viel tiefer der Button sein soll
                    
                    // 3. KARTEN
                    VStack(spacing: 10) {
                        PlanCard(
                            title: "5-Tägige Testphase",
                            price: "0€",
                            features: ["Basis-Funktionen", "1 Benutzer", "E-Mail Support"],
                            isSelected: selectedPlan == "Test",
                            showMoreInfo: true,
                            onInfoTap: { showTrialInfo = true }
                        )
                        .onTapGesture { selectedPlan = "Test" }
                        
                        PlanCard(
                            title: "Pro",
                            price: "19€",
                            features: ["Alles in Starter", "Unbegrenzte Projekte", "Team-Kollaboration", "Telefon-Support"],
                            isSelected: selectedPlan == "Pro",
                            isRecommended: true
                        )
                        .onTapGesture { selectedPlan = "Pro" }
                        
                        PlanCard(
                            title: "Premium",
                            price: "34€",
                            features: ["Alles in Pro", "Eigene Domain", "API-Zugriff", "Persönlicher Berater"],
                            isSelected: selectedPlan == "Premium",
                            showMoreInfo: false
                        )
                        .onTapGesture { selectedPlan = "Premium" }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 15)
                    
                    Spacer(minLength: 10)
                    
                    // 4. FOOTER
                    VStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Image(systemName: "shield.lefthalf.filled")
                            Text("Jederzeit kündbar • Sicher & Verschlüsselt")
                        }
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                        
                        Button(action: { navigateToStep1 = true }) {
                            HStack {
                                Spacer()
                                Text("Plan wählen & weiter")
                                    .font(.system(size: 16, weight: .bold))
                                Image(systemName: "arrow.right")
                                Spacer()
                            }
                            .foregroundColor(.white)
                            .frame(height: 52)
                            .background(brandBrown)
                            .cornerRadius(12)
                            .shadow(color: brandBrown.opacity(0.2), radius: 8, y: 4)
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.bottom, 15)
                }
            }
            .sheet(isPresented: $showTrialInfo) {
                TrialInformationView()
            }
            .navigationDestination(isPresented: $navigateToStep1) {
                RegisterBusinessStep1View()
            }
        }
    }
}

// MARK: - Trial Information View (Das Fenster aus dem Bild)
struct TrialInformationView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            Color(red: 0.98, green: 0.97, blue: 0.95).ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                Button(action: { dismiss() }) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.black)
                }
                .padding(.top, 20)
                
                Text("Regelungen zur Nutzung nach Ablauf der Testphase")
                    .font(.system(size: 28, weight: .bold))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                
                VStack(alignment: .leading, spacing: 20) {
                    Text("Die 5-tägige Testphase gibt Ihnen die Möglichkeit, die App in vollem Umfang kennenzulernen.")
                    
                    Text("Nach Ablauf der Testphase werden zunächst alle zuvor verfügbaren Funktionen deaktiviert. Anschließend haben Sie 7 Tage Zeit, ein Abonnement abzuschließen.")
                    
                    Text("Sollte innerhalb dieser Frist kein Abonnement abgeschlossen werden, wird Ihr gesamter Fortschritt dauerhaft gelöscht.")
                    
                    Text("Entscheiden Sie sich jedoch innerhalb der 7-tägigen Frist für ein Abonnement, können Sie nahtlos dort weitermachen, wo Sie aufgehört haben.")
                }
                .font(.system(size: 15))
                .foregroundColor(.primary.opacity(0.7))
                .lineSpacing(6)
                
                Spacer()
            }
            .padding(30)
        }
    }
}

// MARK: - PlanCard Modifiziert
struct PlanCard: View {
    let title: String
    let price: String
    let features: [String]
    let isSelected: Bool
    var isRecommended: Bool = false
    var showMoreInfo: Bool = false
    var onInfoTap: (() -> Void)? = nil
    
    let brandBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Badge oben rechts
            if isRecommended {
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill").font(.system(size: 7))
                        Text("EMPFOHLEN").font(.system(size: 8, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(brandBrown)
                    .foregroundColor(.white)
                    .cornerRadius(8, corners: [.bottomLeft])
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                // Header: Titel & Preis
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                    
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(price).font(.system(size: 26, weight: .bold))
                        Text("/Monat").font(.system(size: 12)).foregroundColor(.gray)
                    }
                }
                
                // Feature Liste
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(features, id: \.self) { feature in
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle")
                                .foregroundColor(brandBrown)
                                .font(.system(size: 14, weight: .semibold))
                            Text(feature)
                                .font(.system(size: 12))
                                .foregroundColor(.primary.opacity(0.8))
                        }
                    }
                }
                
                if showMoreInfo {
                    HStack {
                        Spacer()
                        Button(action: { onInfoTap?() }) {
                            Text("mehr erfahren")
                                .font(.system(size: 11, weight: .medium))
                                .underline()
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(.top, -5)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            // DIESE ZEILE HINZUFÜGEN: Zwingt die Karte auf volle Breite
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.white)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isSelected ? brandBrown : Color.clear, lineWidth: 2)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 4)
    }
}

struct SubscriptionView_Previews: PreviewProvider {
    static var previews: some View {
        SubscriptionView()
    }
}import SwiftUI

struct DatenPruefenView: View {
    @EnvironmentObject var regVM: BusinessRegistrationViewModel
    
    var onSuccess: () -> Void
    @State private var showSuccessAlert = false
    
    let brandBrown = Color(red: 139/255, green: 90/255, blue: 51/255)
    let backgroundBeige = Color(red: 252/255, green: 251/255, blue: 249/255)
    
    // Überprüfung, ob alle Pflichtfelder befüllt sind
    var isReadyToSubmit: Bool {
        !regVM.businessName.isEmpty &&
        !regVM.businessAddress.isEmpty &&
        !regVM.legalForm.isEmpty &&
        !regVM.taxNumber.isEmpty &&
        !regVM.iban.isEmpty
    }
    
    var body: some View {
        ZStack {
            backgroundBeige.ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 0) {
                headerView
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        titleSection
                        
                        if !isReadyToSubmit { validationErrorView }
                        
                        // 1. Geschäftsdetails -> Führt zu Schritt 1 (RegisterBusinessStep1View)
                        SummaryCard(title: "Geschäftsdetails", action: {
                            regVM.currentStep = 1
                        }) {
                            VStack(alignment: .leading, spacing: 15) {
                                SummaryRow(label: "UNTERNEHMENSNAME", value: regVM.businessName)
                                SummaryRow(label: "KATEGORIE", value: regVM.selectedCategory)
                            }
                        }
                        
                        // 2. Standort -> Führt zu Schritt 2 (TaxInformationView)
                        // Hinweis: In deinem Flow ist die Adresse in Schritt 1 & 2 verteilt,
                        // Schritt 2 ist laut BusinessRegistrationFlowView die TaxInformationView.
                        SummaryCard(title: "Standort", action: {
                            regVM.currentStep = 2
                        }) {
                            SummaryRow(label: "ADRESSE", value: regVM.businessAddress)
                        }
                        
                        // 3. Rechtliches -> Führt zu Schritt 3 (BankverbindungView)
                        SummaryCard(title: "Rechtliches", action: {
                            regVM.currentStep = 3
                        }) {
                            VStack(alignment: .leading, spacing: 15) {
                                SummaryRow(label: "RECHTSFORM", value: regVM.legalForm)
                                SummaryRow(label: "STEUERNUMMER", value: regVM.taxNumber)
                            }
                        }
                        
                        // 4. Gewählter Plan -> Führt zu Schritt 4 (SubscriptionView)
                        SummaryCard(title: "Gewählter Plan", action: {
                            regVM.currentStep = 4
                        }) {
                            planRow
                        }
                        
                        submitSection
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .navigationBarHidden(true)
        .alert("Registrierung erfolgreich", isPresented: $showSuccessAlert) {
            Button("Zum Dashboard", role: .cancel) { onSuccess() }
        } message: {
            Text("Ihre Daten werden nun geprüft. Wir melden uns in Kürze per E-Mail.")
        }
    }

    // MARK: - Subviews
    private var headerView: some View {
        VStack(spacing: 0) {
            Text("Geschäft registrieren")
                .font(.system(size: 16, weight: .bold))
                .padding(.top, 10)
            
            HStack {
                Button(action: { regVM.currentStep -= 1 }) {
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
            
            Capsule()
                .fill(brandBrown)
                .frame(height: 6)
                .padding(.top, 15)
        }
        .padding(.horizontal, 20)
    }

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Daten prüfen")
                .font(.system(size: 32, weight: .bold))
            Text("Bitte kontrollieren Sie Ihre Angaben ein letztes Mal.")
                .font(.system(size: 15))
                .foregroundColor(.gray)
        }
        .padding(.top, 25)
    }

    private var planRow: some View {
        HStack {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(brandBrown.opacity(0.1))
                    .frame(width: 40, height: 40)
                Image(systemName: "star.fill")
                    .foregroundColor(brandBrown)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(regVM.selectedPlan) Plan")
                    .font(.system(size: 16, weight: .bold))
                Text("Alle Funktionen enthalten")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
            Spacer()
            Text(regVM.selectedPlan == "Pro" ? "19,00 €" : "0,00 €")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(brandBrown)
        }
    }

    private var validationErrorView: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
            Text("Bitte füllen Sie alle erforderlichen Daten aus.")
                .font(.system(size: 12))
        }
        .foregroundColor(.red)
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(10)
    }

    private var submitSection: some View {
        VStack(spacing: 15) {
            Text("Durch Klicken auf \"Kostenpflichtig registrieren\" akzeptieren Sie unsere **AGB**.")
                .font(.system(size: 11))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            Button(action: {
                if isReadyToSubmit { showSuccessAlert = true }
            }) {
                Text("Kostenpflichtig registrieren")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(isReadyToSubmit ? brandBrown : Color.gray.opacity(0.5))
                    .cornerRadius(12)
            }
            .disabled(!isReadyToSubmit)
        }
        .padding(.bottom, 30)
    }
}

// MARK: - Hilfskomponenten
struct SummaryCard<Content: View>: View {
    let title: String
    let action: () -> Void
    let content: Content
    
    init(title: String, action: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.action = action
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.gray)
                Spacer()
                Button(action: action) {
                    Text("Bearbeiten")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color(red: 139/255, green: 90/255, blue: 51/255))
                }
            }
            content
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
    }
}

struct SummaryRow: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray.opacity(0.6))
            Text(value.isEmpty ? "Nicht angegeben" : value)
                .font(.system(size: 15, weight: .medium))
        }
    }
}
