import SwiftUI

struct MainContainerView: View {
    @State private var selectedTab = 0
        @State private var showQR = false
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // --- 1. SEITEN-LOGIK ---
            Group {
                if selectedTab == 0 {
                    HomeView()
                } else if selectedTab == 1 {
                    StampsView()
                } else if selectedTab == 2 {
                    Text("Mitteilungen").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(.systemGroupedBackground))
                } else if selectedTab == 3 {
                    Text("Profil").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(.systemGroupedBackground))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // --- 2. CUSTOM TAB BAR ---
            CustomTabBar(selectedTab: $selectedTab, showQR: $showQR)
        }
        .edgesIgnoringSafeArea(.bottom)
        .sheet(isPresented: $showQR) {
            QRCodeView() // Xcode findet diese View jetzt in der anderen Datei
        }
    }
}

// MARK: - Custom Tab Bar
struct CustomTabBar: View {
    @Binding var selectedTab: Int
    @Binding var showQR: Bool
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        ZStack(alignment: .bottom) {
            HStack(spacing: 0) {
                TabItem(icon: "safari", label: "Entdecken", isSelected: selectedTab == 0) { selectedTab = 0 }
                TabItem(icon: "ticket", label: "Stempel", isSelected: selectedTab == 1) { selectedTab = 1 }
                
                Color.clear.frame(width: 70, height: 50)
                
                TabItem(icon: "bell", label: "Mitteilungen", isSelected: selectedTab == 2) { selectedTab = 2 }
                TabItem(icon: "person", label: "Profil", isSelected: selectedTab == 3) { selectedTab = 3 }
            }
            .padding(.horizontal, 10)
            .padding(.top, 12)
            .padding(.bottom, 34)
            .background(Color.white.shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: -5))
            
            VStack {
                Button(action: { showQR = true }) {
                    ZStack {
                        Circle().fill(Color.white).frame(width: 68, height: 68)
                        Circle().fill(activeColor).frame(width: 58, height: 58)
                            .shadow(color: activeColor.opacity(0.3), radius: 10, x: 0, y: 5)
                        Image(systemName: "qrcode.viewfinder")
                            .font(.system(size: 26, weight: .medium)).foregroundColor(.white)
                    }
                }
                .padding(.bottom, 55)
            }
        }
    }
}

struct TabItem: View {
    let icon: String; let label: String; let isSelected: Bool; let action: () -> Void
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: isSelected ? "\(icon).fill" : icon)
                    .font(.system(size: 20, weight: isSelected ? .semibold : .regular)).frame(height: 26)
                Text(label).font(.system(size: 10, weight: isSelected ? .bold : .medium))
            }
            .foregroundColor(isSelected ? activeColor : Color.gray.opacity(0.5)).frame(maxWidth: .infinity)
        }.buttonStyle(PlainButtonStyle())
    }
}
