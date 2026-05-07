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
            return 3
        case .premium:
            return nil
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
                "5 Tage testen",
                "1 Stempelkarte erstellen",
                "QR-Scanner testen",
                "Geschäft bleibt bis Verifizierung offline",
                "E-Mail Support"
            ]
            
        case .pro:
            return [
                "Bis zu 3 aktive Stempelkarten",
                "Angebote erstellen",
                "Geschäftsprofil veröffentlichen",
                "Bis zu 3 Mitarbeiterzugänge",
                "E-Mail Support"
            ]
            
        case .premium:
            return [
                "Unbegrenzte Stempelkarten",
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
        currentSubscriptionPlan
    }
    
    var activeStampCardsCountForLimit: Int {
        stampCards.filter { $0.isActive && !$0.isDraft }.count
    }
    
    var canCreateMoreStampCards: Bool {
        guard canUseBusinessFeatures else {
            return false
        }
        
        guard let maxCards = selectedPlanRules.maxActiveStampCards else {
            return true
        }
        
        return activeStampCardsCountForLimit < maxCards
    }
    
    var stampCardLimitText: String {
        guard let maxCards = selectedPlanRules.maxActiveStampCards else {
            return "Unbegrenzte aktive Stempelkarten"
        }
        
        return "\(activeStampCardsCountForLimit) von \(maxCards) aktiven Stempelkarten genutzt"
    }
    
    var stampCardLimitReachedText: String {
        guard let maxCards = selectedPlanRules.maxActiveStampCards else {
            return ""
        }
        
        return "Dein aktueller Plan erlaubt maximal \(maxCards) aktive Stempelkarte(n). Wechsle auf einen höheren Plan, um weitere Karten zu erstellen."
    }
    
    var canInviteMoreEmployees: Bool {
        guard canUseBusinessFeatures else {
            return false
        }
        
        return employees.count + employeeInvitations.count < selectedPlanRules.maxEmployees
    }
    
    var employeeLimitText: String {
        let used = employees.count + employeeInvitations.count
        let maxEmployees = selectedPlanRules.maxEmployees
        
        if maxEmployees == 0 {
            return "Mitarbeiterzugänge sind in diesem Plan nicht enthalten"
        }
        
        return "\(used) von \(maxEmployees) Mitarbeiterzugängen genutzt"
    }
    
    var employeeLimitReachedText: String {
        let maxEmployees = selectedPlanRules.maxEmployees
        
        if maxEmployees == 0 {
            return "Dein aktueller Plan enthält keine Mitarbeiterzugänge."
        }
        
        return "Dein aktueller Plan erlaubt maximal \(maxEmployees) Mitarbeiterzugänge. Entferne eine Einladung oder wechsle auf einen höheren Plan."
    }
    
    var canUseOffersForCurrentPlan: Bool {
        canUseBusinessFeatures && selectedPlanRules.allowsOffers
    }
    
    var canPublishForCurrentPlan: Bool {
        canUseBusinessFeatures && selectedPlanRules.allowsPublishing
    }
}
