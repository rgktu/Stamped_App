import Foundation
import FirebaseFirestore

enum BusinessAdminSyncStorage {
    private static let isSuspendedKey = "business_admin_is_suspended"
    private static let paymentStatusKey = "business_admin_payment_status"
    private static let selectedPlanKey = "business_admin_selected_plan"
    
    static var isSuspended: Bool {
        get {
            UserDefaults.standard.bool(forKey: isSuspendedKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: isSuspendedKey)
        }
    }
    
    static var paymentStatus: String {
        get {
            UserDefaults.standard.string(forKey: paymentStatusKey) ?? "-"
        }
        set {
            UserDefaults.standard.set(newValue, forKey: paymentStatusKey)
        }
    }
    
    static var selectedPlanRawValue: String {
        get {
            UserDefaults.standard.string(forKey: selectedPlanKey) ?? SubscriptionPlan.trial.rawValue
        }
        set {
            UserDefaults.standard.set(newValue, forKey: selectedPlanKey)
        }
    }
    
    static func reset() {
        UserDefaults.standard.removeObject(forKey: isSuspendedKey)
        UserDefaults.standard.removeObject(forKey: paymentStatusKey)
        UserDefaults.standard.removeObject(forKey: selectedPlanKey)
    }
}

extension BusinessStore {
    
    func applyFirestoreBusinessData(_ data: [String: Any]) {
        let businessName = stringValue(data["businessName"])
        let category = stringValue(data["category"])
        let address = stringValue(data["address"])
        let description = stringValue(data["description"])
        let legalForm = stringValue(data["legalForm"])
        let vatId = stringValue(data["vatId"])
        let taxNumber = stringValue(data["taxNumber"])
        let accountHolder = stringValue(data["accountHolder"])
        let iban = stringValue(data["iban"])
        let bic = stringValue(data["bic"])
        let coverImageURL = stringValue(data["coverImageURL"])
        
        let selectedPlanRaw = stringValue(data["selectedPlan"])
        let verificationStatusRaw = stringValue(data["verificationStatus"])
        let subscriptionStatusRaw = stringValue(data["subscriptionStatus"])
        let paymentStatusRaw = stringValue(data["paymentStatus"])
        
        let isPublishedValue = boolValue(data["isPublished"])
        let isSubscriptionActiveValue = boolValue(data["isSubscriptionActive"])
        let isSuspendedValue = boolValue(data["isSuspended"])
        
        profile.businessName = businessName
        profile.category = category
        profile.address = address
        profile.description = description
        profile.legalForm = legalForm
        profile.vatId = vatId
        profile.taxNumber = taxNumber
        profile.accountHolder = accountHolder
        profile.iban = iban
        profile.bic = bic
        profile.coverImageURL = coverImageURL.isEmpty ? nil : coverImageURL
        
        if !coverImageURL.isEmpty {
            profile.coverImageData = nil
        }
        
        profile.isPublished = isPublishedValue && !isSuspendedValue
        
        switch verificationStatusRaw {
        case "approved":
            profile.verificationStatus = .approved
            profile.verifiedAt = dateValue(data["verifiedAt"]) ?? profile.verifiedAt ?? Date()
            
            if profile.verificationMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                profile.verificationMessage == "Dein Geschäft wurde eingereicht und wartet auf Freigabe." {
                profile.verificationMessage = "Dein Geschäft wurde freigeschaltet."
            }
            
        case "rejected":
            profile.verificationStatus = .rejected
            profile.verifiedAt = nil
            
            if profile.verificationMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                profile.verificationMessage == "Dein Geschäft wurde eingereicht und wartet auf Freigabe." {
                profile.verificationMessage = "Deine Geschäftseinreichung wurde abgelehnt. Bitte prüfe deine Angaben und reiche dein Geschäft erneut ein."
            }
            
        case "replaced":
            profile.verificationStatus = .rejected
            profile.verifiedAt = nil
            profile.verificationMessage = "Diese alte Einreichung wurde durch eine neue Einreichung ersetzt."
            
        default:
            profile.verificationStatus = .pending
            profile.verifiedAt = nil
            
            if profile.verificationMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                profile.verificationMessage = "Dein Geschäft wurde eingereicht und wartet auf Freigabe."
            }
        }
        
        if isSuspendedValue {
            profile.isPublished = false
            profile.verificationMessage = "Dein Geschäft wurde vorübergehend gesperrt. Bitte kontaktiere den Stamped Support."
        }
        
        let selectedPlan = SubscriptionPlan(rawValue: selectedPlanRaw) ?? .trial
        subscription.planName = selectedPlan.rawValue
        BusinessAdminSyncStorage.selectedPlanRawValue = selectedPlan.rawValue
        
        subscription.isActive = isSubscriptionActiveValue && !isSuspendedValue
        
        switch subscriptionStatusRaw {
        case "active":
            subscription.status = .active
            
        case "inactive":
            subscription.status = .inactive
            
        case "cancelled":
            subscription.status = .cancelled
            
        case "paymentRequired":
            subscription.status = .paymentRequired
            
        case "paymentPending":
            subscription.status = .paymentPending
            
        default:
            subscription.status = .pendingVerification
        }
        
        BusinessAdminSyncStorage.isSuspended = isSuspendedValue
        BusinessAdminSyncStorage.paymentStatus = paymentStatusRaw.isEmpty ? "-" : paymentStatusRaw
        
        if selectedPlan == .trial {
            subscription.trialStartedAt = dateValue(data["trialStartedAt"])
            subscription.trialEndsAt = dateValue(data["trialEndsAt"])
            subscription.hasUsedTrial = subscription.trialStartedAt != nil
            
            if let trialEndsAt = subscription.trialEndsAt {
                subscription.nextBillingDate = formattedBusinessSyncDate(trialEndsAt)
            } else if subscription.isActive {
                subscription.nextBillingDate = "Testphase aktiv"
            } else {
                subscription.nextBillingDate = "Nach Freigabe"
            }
        } else {
            subscription.trialStartedAt = nil
            subscription.trialEndsAt = nil
            subscription.hasUsedTrial = false
            
            if subscription.isActive {
                subscription.nextBillingDate = nextBusinessSyncMonthlyBillingDateString()
            } else {
                subscription.nextBillingDate = "Nach Abo-Aktivierung"
            }
        }
        
        if accountHolder.isEmpty || iban.isEmpty {
            subscription.paymentMethodName = "Keine Zahlungsmethode"
            subscription.paymentLastDigits = ""
            subscription.isPaymentMethodVerified = false
        } else {
            subscription.paymentMethodName = "SEPA-Lastschrift"
            subscription.paymentLastDigits = String(iban.suffix(4))
            subscription.isPaymentMethodVerified = paymentStatusRaw == "dummy_active" ||
                paymentStatusRaw == "active" ||
                subscription.isActive
        }
        
        if profile.verificationStatus != .approved || !subscription.isActive || isSuspendedValue {
            profile.isPublished = false
        }
        
        ensurePublishStateIsValid()
        syncStats()
    }
    
    private func stringValue(_ value: Any?) -> String {
        if let value = value as? String {
            return value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        if let value = value as? NSNumber {
            return value.stringValue
        }
        
        return ""
    }
    
    private func boolValue(_ value: Any?) -> Bool {
        if let value = value as? Bool {
            return value
        }
        
        if let value = value as? NSNumber {
            return value.boolValue
        }
        
        if let value = value as? String {
            let clean = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return clean == "true" || clean == "1" || clean == "yes" || clean == "wahr"
        }
        
        return false
    }
    
    private func dateValue(_ value: Any?) -> Date? {
        if let timestamp = value as? Timestamp {
            return timestamp.dateValue()
        }
        
        if let date = value as? Date {
            return date
        }
        
        return nil
    }
    
    private func formattedBusinessSyncDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
    
    private func nextBusinessSyncMonthlyBillingDateString() -> String {
        let calendar = Calendar.current
        let today = Date()
        let nextMonth = calendar.date(byAdding: .month, value: 1, to: today) ?? today
        return formattedBusinessSyncDate(nextMonth)
    }
}
