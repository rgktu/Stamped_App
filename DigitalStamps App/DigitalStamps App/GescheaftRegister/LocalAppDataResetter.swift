import Foundation

enum LocalAppDataResetter {
    
    static func resetForFreshRegistration() {
        let keysToRemove = [
            // User
            "user_name",
            "user_email",
            "user_phone",
            "profile_image_data",
            
            // Navigation / Auth
            "selectedMainTab",
            "isLoggedIn",
            "savedAccountType",
            "businessUserRole",
            "isBusinessUpgradeFlow",
            
            // BusinessStore
            "business_profile",
            "business_subscription",
            "business_stats",
            "business_employees",
            "business_employee_invitations",
            "business_customers",
            "business_stamp_cards",
            
            // Optional alte/weitere lokale Daten
            "last_logged_in_email"
        ]
        
        for key in keysToRemove {
            UserDefaults.standard.removeObject(forKey: key)
        }
        
        UserDefaults.standard.synchronize()
    }
    
    static func resetOnlySessionNavigation() {
        let keysToRemove = [
            "selectedMainTab",
            "isLoggedIn",
            "isBusinessUpgradeFlow"
        ]
        
        for key in keysToRemove {
            UserDefaults.standard.removeObject(forKey: key)
        }
        
        UserDefaults.standard.synchronize()
    }
}
