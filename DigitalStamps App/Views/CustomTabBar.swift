import SwiftUI

struct CustomTabBar: View {
    @Binding var selectedTab: Int
    
    // Die Markenfarbe (Dunkelbraun)
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        ZStack(alignment: .bottom) { // Ausrichtung auf Bottom für bessere Kontrolle
            
            // 1. Der Haupt-Balken
            HStack(spacing: 0) {
                TabItem(icon: "safari", label: "Entdecken", isSelected: selectedTab == 0) { selectedTab = 0 }
                TabItem(icon: "ticket", label: "Stempel", isSelected: selectedTab == 1) { selectedTab = 1 }
                
                // Platzhalter für den Scan-Button (präziser Spacer)
                Color.clear.frame(width: 70, height: 50)
                
                TabItem(icon: "bell", label: "Mitteilungen", isSelected: selectedTab == 2) { selectedTab = 2 }
                TabItem(icon: "person", label: "Profil", isSelected: selectedTab == 3) { selectedTab = 3 }
            }
            .padding(.horizontal, 10)
            .padding(.top, 12)
            .padding(.bottom, 34) // Optimiert für iPhones ohne Home-Button
            .background(
                // Ultra Thin Material für einen modernen Glass-Look
                RoundedRectangle(cornerRadius: 0)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: -5)
            )
            
            // 2. Der Scan-Button (Floating Action Button)
            VStack {
                Button(action: {
                    print("QR Scan öffnet...")
                }) {
                    ZStack {
                        // Weißer Rand um den Button für "Clean"-Look
                        Circle()
                            .fill(Color.white)
                            .frame(width: 68, height: 68)
                        
                        Circle()
                            .fill(activeColor)
                            .frame(width: 58, height: 58)
                            .shadow(color: activeColor.opacity(0.3), radius: 10, x: 0, y: 5)
                        
                        Image(systemName: "qrcode.viewfinder")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundColor(.white)
                    }
                }
                .padding(.bottom, 55) // Positioniert den Button perfekt über der Mitte
            }
        }
    }
}

struct TabItem: View {
    let icon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    let activeColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: isSelected ? "\(icon).fill" : icon) // Nutzt Fill-Icons bei Selektion
                    .font(.system(size: 20, weight: isSelected ? .semibold : .regular))
                    .frame(height: 26)
                
                Text(label)
                    .font(.system(size: 10, weight: isSelected ? .bold : .medium))
            }
            .foregroundColor(isSelected ? activeColor : Color.gray.opacity(0.5))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PlainButtonStyle()) // Verhindert graues Flashen beim Klicken
    }
}
