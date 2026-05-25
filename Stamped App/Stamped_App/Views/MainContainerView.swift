import SwiftUI

struct MainContainerView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var businessStore: BusinessStore
    @EnvironmentObject var shopStore: ShopStore
    
    @AppStorage("selectedMainTab") private var selectedTab = 0
    @AppStorage("isLoggedIn") private var isLoggedIn = false
    
    @State private var showQR = false
    @State private var showScanner = false
    @State private var businessSyncError: String? = nil
    
    private var isBusinessNavigation: Bool {
        authVM.accountType == .business || authVM.accountType == .employee
    }
    
    private var centerButtonIcon: String {
        if authVM.canScanCustomers {
            return businessStore.canUseBusinessFeatures ? "qrcode.viewfinder" : "lock.fill"
        }
        
        return "qrcode"
    }
    
    private var canOpenCenterAction: Bool {
        if authVM.canScanCustomers {
            return businessStore.canUseBusinessFeatures
        }
        
        return true
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            currentTabView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            CustomTabBar(
                selectedTab: $selectedTab,
                centerIcon: centerButtonIcon,
                centerAction: handleCenterButtonTap,
                centerButtonDisabled: !canOpenCenterAction,
                unreadNotificationsCount: shopStore.unreadNotificationsCount,
                isBusinessMode: isBusinessNavigation
            )
        }
        .edgesIgnoringSafeArea(.bottom)
        .onAppear {
            selectedTab = 0
            startAppSync()
        }
        .onDisappear {
            stopAppSync()
        }
        .onChange(of: authVM.businessId) { _, _ in
            startBusinessSyncIfNeeded()
        }
        .onChange(of: authVM.isLoggedIn) { _, isLoggedIn in
            if isLoggedIn {
                startAppSync()
            } else {
                stopAppSync()
            }
        }
        .sheet(isPresented: $showQR) {
            QRCodeView()
        }
        .fullScreenCover(isPresented: $showScanner) {
            KundenScanFlowView()
                .environmentObject(businessStore)
        }
        .alert("Synchronisierung", isPresented: syncErrorBinding) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(businessSyncError ?? "Unbekannter Fehler")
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
            if isBusinessNavigation {
                NavigationStack {
                    BusinessDashboardView()
                        .environmentObject(authVM)
                        .environmentObject(businessStore)
                }
            } else {
                StampsView(shops: $shopStore.shops)
                    .environmentObject(shopStore)
            }
            
        case 2:
            MitteilungenView(shops: shopStore.shops)
                .environmentObject(authVM)
                .environmentObject(shopStore)
            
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
    
    private var syncErrorBinding: Binding<Bool> {
        Binding(
            get: {
                businessSyncError != nil
            },
            set: { newValue in
                if !newValue {
                    businessSyncError = nil
                }
            }
        )
    }
    
    private func startAppSync() {
        guard authVM.isLoggedIn else {
            stopAppSync()
            return
        }
        
        shopStore.startPublicBusinessesListener()
        shopStore.startFavoritesListener()
        shopStore.startStampProgressListener()
        shopStore.startUnreadNotificationsListener()
        
        startBusinessSyncIfNeeded()
    }
    
    private func stopAppSync() {
        businessStore.stopBusinessLiveSync()
        businessStore.stopBusinessContentLiveSync()
        shopStore.stopAllListeners()
    }
    
    private func startBusinessSyncIfNeeded() {
        guard authVM.isLoggedIn else {
            businessStore.stopBusinessLiveSync()
            businessStore.stopBusinessContentLiveSync()
            return
        }
        
        guard authVM.accountType == .business || authVM.accountType == .employee else {
            businessStore.stopBusinessLiveSync()
            businessStore.stopBusinessContentLiveSync()
            return
        }
        
        let cleanBusinessId = authVM.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            businessStore.stopBusinessLiveSync()
            businessStore.stopBusinessContentLiveSync()
            return
        }
        
        businessStore.startBusinessLiveSync(
            businessId: cleanBusinessId,
            onError: { message in
                businessSyncError = message
            }
        )
        
        businessStore.startBusinessContentLiveSync(
            businessId: cleanBusinessId,
            onError: { message in
                businessSyncError = message
            }
        )
    }
    
    private func handleCenterButtonTap() {
        if authVM.canScanCustomers {
            guard businessStore.canUseBusinessFeatures else {
                selectedTab = 3
                return
            }
            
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
    var centerButtonDisabled: Bool = false
    var unreadNotificationsCount: Int = 0
    var isBusinessMode: Bool = false
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    private var secondTabIcon: String {
        isBusinessMode ? "building.2" : "ticket"
    }
    
    private var secondTabSelectedIcon: String {
        isBusinessMode ? "building.2.fill" : "ticket.fill"
    }
    
    private var secondTabLabel: String {
        isBusinessMode ? "Geschäft" : "Stempel"
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            HStack(spacing: 0) {
                TabItem(
                    icon: "safari",
                    selectedIcon: "safari.fill",
                    label: "Entdecken",
                    isSelected: selectedTab == 0,
                    badgeCount: 0
                ) {
                    selectedTab = 0
                }
                
                TabItem(
                    icon: secondTabIcon,
                    selectedIcon: secondTabSelectedIcon,
                    label: secondTabLabel,
                    isSelected: selectedTab == 1,
                    badgeCount: 0
                ) {
                    selectedTab = 1
                }
                
                Color.clear
                    .frame(width: 70, height: 50)
                
                TabItem(
                    icon: "bell",
                    selectedIcon: "bell.fill",
                    label: "Mitteilungen",
                    isSelected: selectedTab == 2,
                    badgeCount: unreadNotificationsCount
                ) {
                    selectedTab = 2
                }
                
                TabItem(
                    icon: "person",
                    selectedIcon: "person.fill",
                    label: "Profil",
                    isSelected: selectedTab == 3,
                    badgeCount: 0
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
                            .fill(centerButtonDisabled ? Color.gray.opacity(0.55) : activeColor)
                            .frame(width: 58, height: 58)
                            .shadow(
                                color: centerButtonDisabled ? .clear : activeColor.opacity(0.3),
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
                .disabled(false)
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
    var badgeCount: Int = 0
    let action: () -> Void
    
    private let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: isSelected ? selectedIcon : icon)
                        .font(.system(size: 20, weight: isSelected ? .semibold : .regular))
                        .frame(height: 26)
                    
                    if badgeCount > 0 {
                        Text(badgeText)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .frame(minWidth: 16, minHeight: 16)
                            .padding(.horizontal, badgeCount > 9 ? 3 : 0)
                            .background(Color.red)
                            .clipShape(Capsule())
                            .offset(x: 10, y: -7)
                    }
                }
                
                Text(label)
                    .font(.system(size: 10, weight: isSelected ? .bold : .medium))
            }
            .foregroundColor(isSelected ? activeColor : Color.gray.opacity(0.5))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
    
    private var badgeText: String {
        badgeCount > 99 ? "99+" : "\(badgeCount)"
    }
}
