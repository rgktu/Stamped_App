import SwiftUI
import Foundation

// MARK: - Plan Limits / Features

extension SubscriptionPlan {
    
    var monthlyPriceText: String {
        switch self {
        case .trial:
            return "0 €"
        case .pro:
            return "19 €"
        case .premium:
            return "34 €"
        }
    }
    
    var maxActiveStampCards: Int? {
        switch self {
        case .trial:
            return 1
        case .pro:
            return 1
        case .premium:
            return 1
        }
    }
    
    var maxEmployees: Int {
        switch self {
        case .trial:
            return 0
        case .pro:
            return 3
        case .premium:
            return 5
        }
    }
    
    var allowsOffers: Bool {
        switch self {
        case .trial:
            return false
        case .pro, .premium:
            return true
        }
    }
    
    var allowsPublishing: Bool {
        switch self {
        case .trial:
            return false
        case .pro, .premium:
            return true
        }
    }
    
    var supportResponseText: String {
        switch self {
        case .trial:
            return "Antwort in ca. 3–5 Werktagen"
        case .pro:
            return "Antwort in ca. 24–48 Stunden"
        case .premium:
            return "Priorisierter Support in ca. 12–24 Stunden"
        }
    }
    
    var supportPriorityTitle: String {
        switch self {
        case .trial:
            return "Standard-Support"
        case .pro:
            return "Pro-Support"
        case .premium:
            return "Premium-Support"
        }
    }
    
    var featureList: [String] {
        switch self {
        case .trial:
            return [
                "30 Tage kostenlos testen",
                "1 Stempelkarte erstellen",
                "QR-Scanner testen",
                "Geschäft bleibt bis Verifizierung offline",
                "E-Mail Support"
            ]
            
        case .pro:
            return [
                "1 aktive Stempelkarte",
                "Angebote erstellen",
                "Geschäftsprofil veröffentlichen",
                "Bis zu 3 Mitarbeiterzugänge",
                "E-Mail Support"
            ]
            
        case .premium:
            return [
                "1 aktive Stempelkarte",
                "Unbegrenzte Angebote",
                "Bis zu 5 Mitarbeiterzugänge",
                "Premium-Support"
            ]
        }
    }
}

// MARK: - BusinessStore Plan Helpers

extension BusinessStore {
    
    var selectedPlanRules: SubscriptionPlan {
        self.currentSubscriptionPlan
    }
    
    var activeStampCardsCountForLimit: Int {
        self.activeStampCard == nil ? 0 : 1
    }
    
    var canCreateMoreStampCards: Bool {
        guard self.canUseBusinessFeatures else {
            return false
        }
        
        return self.activeStampCard == nil
    }
    
    var stampCardLimitText: String {
        if self.activeStampCard == nil {
            return "0 von 1 aktiver Stempelkarte genutzt"
        }
        
        return "1 von 1 aktiver Stempelkarte genutzt"
    }
    
    var stampCardLimitReachedText: String {
        return "Pro Geschäft ist genau eine aktive Stempelkarte erlaubt. Du kannst deine bestehende Karte jederzeit verwalten und bearbeiten."
    }
    
    var totalEmployeeSlotsUsedForLimit: Int {
        self.employees.count + self.employeeInvitations.count
    }
    
    var canInviteMoreEmployees: Bool {
        guard self.canUseBusinessFeatures else {
            return false
        }
        
        return self.totalEmployeeSlotsUsedForLimit < self.selectedPlanRules.maxEmployees
    }
    
    var employeeLimitText: String {
        let used = self.totalEmployeeSlotsUsedForLimit
        let maxEmployees = self.selectedPlanRules.maxEmployees
        
        if maxEmployees == 0 {
            return "Mitarbeiterzugänge sind in diesem Plan nicht enthalten"
        }
        
        return "\(used) von \(maxEmployees) Mitarbeiterzugängen genutzt"
    }
    
    var employeeLimitReachedText: String {
        let maxEmployees = self.selectedPlanRules.maxEmployees
        
        if maxEmployees == 0 {
            return "Dein aktueller Plan enthält keine Mitarbeiterzugänge."
        }
        
        return "Dein aktueller Plan erlaubt maximal \(maxEmployees) Mitarbeiterzugänge. Entferne eine Einladung oder wechsle auf einen höheren Plan."
    }
    
    var canUseOffersForCurrentPlan: Bool {
        self.canUseBusinessFeatures && self.selectedPlanRules.allowsOffers
    }
    
    var canPublishForCurrentPlan: Bool {
        self.canUseBusinessFeatures && self.selectedPlanRules.allowsPublishing
    }
}
