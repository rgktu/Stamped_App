import SwiftUI

struct RootView: View {
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore

    var body: some View {
        Group {
            if isLoggedIn {
                MainContainerView()
                    .environmentObject(authVM)
                    .environmentObject(businessStore)
            } else {
                if authVM.didRegister && authVM.accountType == .undecided {
                    AccountSelectionView()
                        .environmentObject(authVM)
                        .environmentObject(businessStore)
                } else {
                    switch authVM.accountType {
                    case .business:
                        BusinessOnboardingView()
                            .environmentObject(authVM)
                            .environmentObject(businessStore)
                        
                    case .customer:
                        CustomerOnboardingView()
                            .environmentObject(authVM)
                        
                    case .employee:
                        LandingView()
                            .environmentObject(authVM)
                        
                    case .undecided:
                        LandingView()
                            .environmentObject(authVM)
                    }
                }
            }
        }
        .animation(.spring(), value: isLoggedIn)
        .animation(.spring(), value: authVM.accountType)
        .animation(.spring(), value: authVM.didRegister)
    }
}
