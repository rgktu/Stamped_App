import Foundation

enum BusinessAccessState: String, Codable, Equatable {
    case noBusiness
    case pending
    case approved
    case rejected
    case suspended
    case noSubscription
    case trialExpired
}

extension BusinessStore {
    
    var businessAccessState: BusinessAccessState {
        let hasBusinessName = !profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasSelectedPlan = !subscription.planName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        
        if !hasBusinessName && !hasSelectedPlan {
            return .noBusiness
        }
        
        if BusinessAdminSyncStorage.isSuspended {
            return .suspended
        }
        
        if isTrialExpired {
            return .trialExpired
        }
        
        switch profile.verificationStatus {
        case .pending:
            return .pending
            
        case .rejected:
            return .rejected
            
        case .approved:
            if !subscription.isActive || subscription.status != .active {
                return .noSubscription
            }
            
            return .approved

        case .suspended:
            return .suspended
        }
    }
    
    var canAccessBusinessDashboard: Bool {
        isBusinessVerified &&
        subscription.isActive &&
        subscription.status == .active &&
        !isTrialExpired
    }
    
    var canPublishFromApp: Bool {
        canAccessBusinessDashboard &&
        hasRequiredBusinessProfileData &&
        hasActiveStampCard
    }
}
