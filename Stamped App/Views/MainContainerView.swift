import SwiftUI

struct MainContainerView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var shopStore: ShopStore
    
    @AppStorage("selectedMainTab") private var selectedTab = 0
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    
    @State private var showQR = false
    @State private var showScanner = false
    
    private var centerButtonIcon: String {
        if authVM.canScanCustomers {
            return "qrcode.viewfinder"
        }
        
        return "qrcode"
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            currentTabView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            CustomTabBar(
                selectedTab: $selectedTab,
                centerIcon: centerButtonIcon,
                centerAction: handleCenterButtonTap
            )
        }
        .edgesIgnoringSafeArea(.bottom)
        .onAppear {
            selectedTab = 0
        }
        .sheet(isPresented: $showQR) {
            QRCodeView()
        }
        .fullScreenCover(isPresented: $showScanner) {
            KundenScanFlowView()
                .environmentObject(businessStore)
        }
    }
    
    @ViewBuilder
    private var currentTabView: some View {
        switch selectedTab {
        case 0:
            HomeView()
                .environmentObject(authVM)
                .environmentObject(businessStore)
                .environmentObject(shopStore)
            
        case 1:
            StampsView(shops: $shopStore.shops)
            
        case 2:
            MitteilungenView(shops: shopStore.shops)
            
        case 3:
            ProfilView()
                .environmentObject(authVM)
                .environmentObject(businessStore)
            
        default:
            HomeView()
                .environmentObject(authVM)
                .environmentObject(businessStore)
                .environmentObject(shopStore)
        }
    }
    
    private func handleCenterButtonTap() {
        if authVM.canScanCustomers {
            showScanner = true
        } else {
            showQR = true
        }
    }
}

// MARK: - Custom Tab Bar

struct CustomTabBar: View {
    @Binding var selectedTab: Int
    
    let centerIcon: String
    let centerAction: () -> Void
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        ZStack(alignment: .bottom) {
            HStack(spacing: 0) {
                TabItem(
                    icon: "safari",
                    selectedIcon: "safari.fill",
                    label: "Entdecken",
                    isSelected: selectedTab == 0
                ) {
                    selectedTab = 0
                }
                
                TabItem(
                    icon: "ticket",
                    selectedIcon: "ticket.fill",
                    label: "Stempel",
                    isSelected: selectedTab == 1
                ) {
                    selectedTab = 1
                }
                
                Color.clear
                    .frame(width: 70, height: 50)
                
                TabItem(
                    icon: "bell",
                    selectedIcon: "bell.fill",
                    label: "Mitteilungen",
                    isSelected: selectedTab == 2
                ) {
                    selectedTab = 2
                }
                
                TabItem(
                    icon: "person",
                    selectedIcon: "person.fill",
                    label: "Profil",
                    isSelected: selectedTab == 3
                ) {
                    selectedTab = 3
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 12)
            .padding(.bottom, 34)
            .background(
                Color.white
                    .shadow(
                        color: Color.black.opacity(0.05),
                        radius: 15,
                        x: 0,
                        y: -5
                    )
            )
            
            VStack {
                Button(action: centerAction) {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 68, height: 68)
                        
                        Circle()
                            .fill(activeColor)
                            .frame(width: 58, height: 58)
                            .shadow(
                                color: activeColor.opacity(0.3),
                                radius: 10,
                                x: 0,
                                y: 5
                            )
                        
                        Image(systemName: centerIcon)
                            .font(.system(size: 26, weight: .medium))
                            .foregroundColor(.white)
                    }
                }
                .buttonStyle(.plain)
                .padding(.bottom, 55)
            }
        }
    }
}

// MARK: - Tab Item

struct TabItem: View {
    let icon: String
    let selectedIcon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: isSelected ? selectedIcon : icon)
                    .font(.system(size: 20, weight: isSelected ? .semibold : .regular))
                    .frame(height: 26)
                
                Text(label)
                    .font(.system(size: 10, weight: isSelected ? .bold : .medium))
            }
            .foregroundColor(isSelected ? activeColor : Color.gray.opacity(0.5))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}
