import SwiftUI
import UIKit

struct FavoriteHeartButton: View {
    let isFavorite: Bool
    let action: () -> Void
    
    var size: CGFloat = 38
    
    private let themeBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            
            withAnimation(.spring(response: 0.24, dampingFraction: 0.62)) {
                action()
            }
        }) {
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: size, height: size)
                    .shadow(color: .black.opacity(0.12), radius: 5, x: 0, y: 2)
                
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: size * 0.48, weight: .bold))
                    .foregroundColor(isFavorite ? .red : themeBrown)
                    .scaleEffect(isFavorite ? 1.12 : 1.0)
            }
            .frame(width: size + 10, height: size + 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.24, dampingFraction: 0.62), value: isFavorite)
    }
}
