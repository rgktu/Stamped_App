import SwiftUI

struct RootView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var shopStore: ShopStore
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    var body: some View {
        Group {
            if authVM.isLoading {
                loadingView
            } else if authVM.verificationEmailSent {
                EmailVerificationSentRootView()
                    .environmentObject(authVM)
            } else if authVM.isLoggedIn {
                MainContainerView()
                    .environmentObject(authVM)
                    .environmentObject(businessStore)
                    .environmentObject(shopStore)
            } else {
                unauthenticatedContent
            }
        }
        .animation(.spring(), value: authVM.isLoading)
        .animation(.spring(), value: authVM.isLoggedIn)
        .animation(.spring(), value: authVM.accountType)
        .animation(.spring(), value: authVM.didRegister)
        .animation(.spring(), value: authVM.isBusinessUpgradeFlow)
        .animation(.spring(), value: authVM.businessId)
        .animation(.spring(), value: authVM.verificationEmailSent)
    }
    
    private var loadingView: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .tint(brandBrown)
                    .scaleEffect(1.15)
                
                Text("Account wird geladen...")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.secondary)
            }
        }
    }
    
    @ViewBuilder
    private var unauthenticatedContent: some View {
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

// MARK: - Email Verification Root View

struct EmailVerificationSentRootView: View {
    @EnvironmentObject var authVM: AuthViewModel
    
    private let brandBrown = Color(red: 0.45, green: 0.31, blue: 0.22)
    
    private var displayEmail: String {
        let cleanEmail = authVM.email.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleanEmail.isEmpty ? "deine E-Mail-Adresse" : cleanEmail
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 26) {
                Spacer()
                
                ZStack {
                    Circle()
                        .fill(brandBrown.opacity(0.12))
                        .frame(width: 112, height: 112)
                    
                    Image(systemName: "envelope.badge.shield.half.filled")
                        .font(.system(size: 46, weight: .semibold))
                        .foregroundColor(brandBrown)
                }
                
                VStack(spacing: 12) {
                    Text("Bestätigungsmail gesendet")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                    
                    Text("Wir haben dir eine E-Mail zur Bestätigung gesendet.")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.center)
                    
                    Text(displayEmail)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(brandBrown)
                        .multilineTextAlignment(.center)
                        .padding(.top, 2)
                    
                    Text("Bitte öffne dein Postfach, bestätige deine E-Mail-Adresse und logge dich danach mit deinen Daten ein.")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.horizontal, 10)
                }
                
                VStack(spacing: 12) {
                    Button(action: {
                        goToLogin()
                    }) {
                        Text("OK, zum Login")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(brandBrown)
                            .cornerRadius(18)
                            .shadow(color: brandBrown.opacity(0.25), radius: 10, x: 0, y: 6)
                    }
                    .buttonStyle(.plain)
                    
                    Text("Du kannst dich erst einloggen, nachdem du den Link in der E-Mail bestätigt hast.")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .padding(.top, 8)
                
                Spacer()
            }
            .padding(30)
            .background(Color(.systemGray6).opacity(0.45).ignoresSafeArea())
        }
    }
    
    private func goToLogin() {
        let emailForLogin = authVM.email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        authVM.password = ""
        authVM.confirmPassword = ""
        authVM.errorMessage = nil
        authVM.isLoading = false
        
        authVM.isLoggedIn = false
        authVM.didRegister = false
        authVM.isAuthenticated = false
        authVM.needsEmailVerification = false
        authVM.verificationEmailSent = false
        authVM.isBusinessUpgradeFlow = false
        
        authVM.accountType = .undecided
        authVM.businessUserRole = .admin
        authVM.businessId = nil
        
        authVM.email = emailForLogin
    }
}
