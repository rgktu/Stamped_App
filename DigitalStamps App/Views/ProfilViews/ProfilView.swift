import SwiftUI
import UIKit

struct ProfilView: View {
    @EnvironmentObject var vm: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    
    @State private var showScanner = false
    
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    @AppStorage("user_name") private var userName = "Max Mustermann"
    @AppStorage("user_email") private var userEmail = "max.mustermann@example.com"
    @AppStorage("profile_image_data") private var profileImageData: Data?
    
    private var displayBusinessName: String {
        let name = businessStore.profile.businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if name.isEmpty {
            return vm.isEmployeeAccount ? "Mitarbeiter Bereich" : "Geschäft Übersicht"
        }
        
        return vm.isEmployeeAccount ? "\(name) Mitarbeiter" : "\(name) Übersicht"
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 25) {
                    
                    Text("Profil")
                        .font(.system(size: 20, weight: .bold))
                        .padding(.top, 20)
                    
                    profileCard
                    
                    settingsCard
                    
                    footer
                    
                    Color.clear.frame(height: 90)
                }
            }
            .background(Color(.systemGray6).opacity(0.5))
            .edgesIgnoringSafeArea(.bottom)
            .fullScreenCover(isPresented: $showScanner) {
                KundenScanFlowView()
                    .environmentObject(businessStore)
            }
        }
    }
    
    // MARK: - Profile Card
    
    private var profileCard: some View {
        VStack(spacing: 15) {
            if let profileImageData,
               let uiImage = UIImage(data: profileImageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 100, height: 100)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 4)
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 6)
            } else {
                Circle()
                    .fill(activeColor.opacity(0.4))
                    .frame(width: 100, height: 100)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.white.opacity(0.7))
                    )
            }
            
            VStack(spacing: 4) {
                Text(userName)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                
                Text(userEmail)
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            
            accountBadge
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .background(Color.white)
        .cornerRadius(30)
        .padding(.horizontal)
        .shadow(color: Color.black.opacity(0.03), radius: 15, x: 0, y: 10)
    }
    
    private var accountBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: badgeIcon)
            Text(vm.roleTitle)
        }
        .font(.system(size: 12, weight: .bold))
        .foregroundColor(badgeColor)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(badgeColor.opacity(0.10))
        .cornerRadius(16)
    }
    
    private var badgeIcon: String {
        if vm.isBusinessAdmin {
            return "checkmark.seal.fill"
        }
        
        if vm.isEmployeeAccount {
            return "person.badge.key.fill"
        }
        
        return "person.fill"
    }
    
    private var badgeColor: Color {
        if vm.isBusinessAdmin {
            return activeColor
        }
        
        if vm.isEmployeeAccount {
            return .orange
        }
        
        return .gray
    }
    
    // MARK: - Settings Card
    
    private var settingsCard: some View {
        VStack(spacing: 0) {
            NavigationLink(destination: KontoVerwaltenView()) {
                ProfileRow(icon: "person.fill", color: .blue, title: "Konto verwalten")
            }
            
            Divider().padding(.leading, 60)
            
            if vm.canManageBusiness || vm.isEmployeeAccount {
                NavigationLink(
                    destination: BusinessDashboardView()
                        .environmentObject(businessStore)
                        .environmentObject(vm)
                ) {
                    ProfileRow(
                        icon: vm.isEmployeeAccount ? "person.badge.key.fill" : "chart.bar.fill",
                        color: vm.isEmployeeAccount ? .orange : .green,
                        title: displayBusinessName
                    )
                }
                
                Divider().padding(.leading, 60)
            }
            
            if vm.canScanCustomers {
                Button(action: {
                    showScanner = true
                }) {
                    ProfileRow(
                        icon: "qrcode.viewfinder",
                        color: activeColor,
                        title: "QR-Code Scanner"
                    )
                }
                .buttonStyle(.plain)
                
                Divider().padding(.leading, 60)
            }
            
            if vm.isCustomerAccount || vm.accountType == .undecided {
                Button(action: {
                    withAnimation(.spring()) {
                        vm.startBusinessRegistrationFromExistingAccount()
                    }
                }) {
                    ProfileRow(
                        icon: "house.fill",
                        color: .orange,
                        title: "Geschäft registrieren"
                    )
                }
                .buttonStyle(.plain)
                
                Divider().padding(.leading, 60)
            }
            
            Button(action: {
                withAnimation(.spring()) {
                    vm.logout()
                }
            }) {
                ProfileRow(
                    icon: "rectangle.portrait.and.arrow.right",
                    color: .red,
                    title: "Abmelden",
                    isLast: true
                )
            }
            .buttonStyle(.plain)
        }
        .background(Color.white)
        .cornerRadius(25)
        .padding(.horizontal)
        .shadow(color: Color.black.opacity(0.03), radius: 15, x: 0, y: 10)
    }
    
    // MARK: - Footer
    
    private var footer: some View {
        VStack(spacing: 4) {
            Text("Version 1.0.8 (Build 2023.01)")
                .font(.caption2)
                .foregroundColor(.gray)
            
            Text("DIGITALSTAMPS")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray.opacity(0.5))
        }
        .padding(.top, 10)
    }
}

// MARK: - Unterstützende Ansichten

struct ProfileRow: View {
    let icon: String
    let color: Color
    let title: String
    var isLast: Bool = false
    
    var body: some View {
        HStack(spacing: 15) {
            ZaragozaIcon(icon: icon, color: color)
            
            Text(title)
                .foregroundColor(color == .red ? .red : .primary)
                .font(.system(size: 16, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.gray.opacity(0.3))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 15)
        .contentShape(Rectangle())
    }
}

struct ZaragozaIcon: View {
    let icon: String
    let color: Color
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(color.opacity(0.1))
                .frame(width: 36, height: 36)
            
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.system(size: 16, weight: .semibold))
        }
    }
}
