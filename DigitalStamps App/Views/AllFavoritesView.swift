import SwiftUI

struct AllFavoritesView: View {
    @Binding var shops: [Shop]
    @Environment(\.dismiss) private var dismiss
    
    private var favoriteIndices: [Int] {
        shops.indices.filter { shops[$0].isFavorite }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                if favoriteIndices.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 18) {
                        ForEach(favoriteIndices, id: \.self) { index in
                            NavigationLink {
                                ShopDetailView(shop: $shops[index])
                            } label: {
                                BigFavoriteCard(shop: $shops[index])
                            }
                            .buttonStyle(.plain)
                        }
                        
                        Text("\(favoriteIndices.count) FAVORITEN GESPEICHERT")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.gray.opacity(0.6))
                            .padding(.top, 10)
                            .kerning(1.2)
                        
                        Color.clear.frame(height: 80)
                    }
                    .padding()
                }
            }
            .background(Color(.systemGray6).opacity(0.35))
        }
        .navigationBarHidden(true)
    }
    
    private var header: some View {
        ZStack {
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                }
                
                Spacer()
            }
            
            Text("Deine Favoriten")
                .font(.system(size: 17, weight: .bold))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.white)
    }
    
    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer()
            
            Image(systemName: "heart")
                .font(.system(size: 44, weight: .semibold))
                .foregroundColor(Color(red: 0.44, green: 0.31, blue: 0.22).opacity(0.5))
            
            Text("Keine Favoriten")
                .font(.system(size: 22, weight: .bold))
            
            Text("Markiere Geschäfte mit dem Herz, damit sie hier erscheinen.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: 500)
    }
}

// MARK: - Big Favorite Card

struct BigFavoriteCard: View {
    @Binding var shop: Shop
    
    private var distanceText: String {
        let parts = shop.subHeadline.components(separatedBy: "•")
        
        if let last = parts.last {
            return last.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        }
        
        return shop.subHeadline
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                ShopImageFillView(shop: shop, placeholderSystemName: "storefront")
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                
                Button(action: {
                    withAnimation(.spring()) {
                        shop.isFavorite = false
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 38, height: 38)
                            .shadow(color: .black.opacity(0.10), radius: 4)
                        
                        Image(systemName: "heart.fill")
                            .foregroundColor(.red)
                            .font(.system(size: 18, weight: .semibold))
                    }
                }
                .padding(15)
            }
            
            VStack(alignment: .leading, spacing: 7) {
                Text(shop.name)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(.black)
                    .lineLimit(1)
                
                HStack(spacing: 12) {
                    Label(shop.category, systemImage: "tag.fill")
                    Label(distanceText, systemImage: "mappin.and.ellipse")
                }
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineLimit(1)
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
        }
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}
