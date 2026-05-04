import SwiftUI
import Combine

    class BusinessRegistrationViewModel: ObservableObject {
        @Published var currentStep: Int = 1
    // Schritt 1: Basis-Infos
    @Published var businessName: String = ""
    @Published var selectedCategory: String = ""
    @Published var businessAddress: String = ""
    
    // Schritt 2: Rechtliches (Namen angepasst für TaxInformationView)
    @Published var legalForm: String = "" // Geändert von selectedLegalForm
    @Published var vatId: String = ""
    @Published var taxNumber: String = ""
    @Published var isTaxConfirmed: Bool = false // Geändert von isConfirmed
    
    // Schritt 3: Bankverbindung (Habe ich vorgezogen, da Schritt 03 meist Bankdaten sind)
    @Published var accountHolder: String = ""
    @Published var iban: String = "DE"
    @Published var bic: String = ""
    
    // Schritt 4: Abo & Dokumente
    @Published var selectedPlan: String = "Pro"
    @Published var isDocumentUploaded: Bool = false
}
