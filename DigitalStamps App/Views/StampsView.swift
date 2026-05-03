import SwiftUI
import UIKit

struct StampsView: View {
    @Binding var shops: [Shop]
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    private let successColor = Color(red: 0.12, green: 0.69, blue: 0.47)
    
    private var stampShops: [Shop] {
        shops.filter { !$0.isOwnBusiness }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("Meine Stempel")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .padding(.horizontal)
                            .padding(.top, 34)
                        
                        HStack(spacing: 15) {
                            StatusCard(
                                title: "ALLE STEMPEL",
                                value: "\(totalStampsCount())",
                                bgColor: brandColor.opacity(0.1)
                            )
                            
                            StatusCard(
                                title: "BEREIT ZUM EINSAMMELN",
                                value: "\(readyRewardsCount()) Gewinn",
                                bgColor: successColor.opacity(0.1),
                                textColor: successColor
                            )
                        }
                        .padding(.horizontal)
                        
                        Text("STAMPS")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                        
                        if stampShops.isEmpty {
                            emptyState
                                .padding(.horizontal)
                        } else {
                            VStack(spacing: 16) {
                                ForEach(shops.indices, id: \.self) { index in
                                    if !shops[index].isOwnBusiness {
                                        if shops[index].currentStamps >= shops[index].totalStamps {
                                            RewardReadyCard(shop: $shops[index], color: successColor)
                                        } else {
                                            NavigationLink {
                                                ShopDetailView(shop: $shops[index])
                                            } label: {
                                                StampProgressCard(shop: shops[index], color: brandColor)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        Color.clear.frame(height: 120)
                    }
                }
            }
        }
    }
    
    private func totalStampsCount() -> Int {
        stampShops.reduce(0) { $0 + $1.currentStamps }
    }
    
    private func readyRewardsCount() -> Int {
        stampShops.filter { $0.currentStamps >= $0.totalStamps }.count
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "ticket")
                .font(.system(size: 42, weight: .semibold))
                .foregroundColor(brandColor.opacity(0.45))
            
            Text("Noch keine Stempel")
                .font(.system(size: 21, weight: .bold))
            
            Text("Sobald du bei Geschäften Stempel sammelst, erscheinen deine Karten hier.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 44)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(22)
    }
}

// MARK: - Status Card

struct StatusCard: View {
    let title: String
    let value: String
    let bgColor: Color
    var textColor: Color = .primary
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(textColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(bgColor)
        .cornerRadius(15)
    }
}

// MARK: - Stamp Progress Card

struct StampProgressCard: View {
    let shop: Shop
    let color: Color
    
    private var progressValue: Double {
        guard shop.totalStamps > 0 else { return 0 }
        return min(Double(shop.currentStamps) / Double(shop.totalStamps), 1.0)
    }
    
    var body: some View {
        HStack(spacing: 15) {
            ShopImageFillView(shop: shop, placeholderSystemName: "storefront")
                .frame(width: 62, height: 62)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            
            VStack(alignment: .leading, spacing: 7) {
                Text(shop.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.systemGray5))
                            .frame(height: 8)
                        
                        Capsule()
                            .fill(color)
                            .frame(width: max(8, geo.size.width * progressValue), height: 8)
                    }
                }
                .frame(height: 8)
                
                Text("\(shop.currentStamps) von \(shop.totalStamps) Stempeln")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
    }
}

// MARK: - Reward Ready Card

struct RewardReadyCard: View {
    @Binding var shop: Shop
    
    let color: Color
    
    @State private var showRedeemSheet = false
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                
                Text("GEWINN ERREICHT")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(color)
                    .cornerRadius(10)
                    .padding(.trailing, 14)
                    .padding(.top, 12)
            }
            
            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 15) {
                    ShopImageFillView(shop: shop, placeholderSystemName: "storefront")
                        .frame(width: 62, height: 62)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(shop.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        
                        Text("Stempelkarte voll!")
                            .font(.subheadline)
                            .foregroundColor(color)
                            .bold()
                    }
                    
                    Spacer()
                }
                
                Button(action: {
                    showRedeemSheet = true
                }) {
                    HStack {
                        Image(systemName: "gift.fill")
                        Text("Gewinn abholen")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(color)
                    .cornerRadius(15)
                }
            }
            .padding([.horizontal, .bottom])
        }
        .background(Color.white)
        .cornerRadius(25)
        .overlay(
            RoundedRectangle(cornerRadius: 25)
                .stroke(color.opacity(0.3), lineWidth: 2)
        )
        .sheet(isPresented: $showRedeemSheet) {
            RedeemRewardView(shop: shop)
        }
    }
}

// MARK: - Redeem Reward View

struct RedeemRewardView: View {
    let shop: Shop
    
    @Environment(\.dismiss) var dismiss
    
    private let successColor = Color(red: 0.12, green: 0.69, blue: 0.47)
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                header
                
                ShopImageFillView(shop: shop, placeholderSystemName: "storefront")
                    .frame(width: 300, height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 6)
                
                qrCard
                
                Text(shop.rewardText)
                    .font(.headline)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 15)
                    .background(successColor.opacity(0.1))
                    .foregroundColor(successColor)
                    .clipShape(Capsule())
                
                Spacer()
                
                Text("Zeige diesen Code an der Kasse vor,\num deinen Gewinn einzulösen.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 34)
                    .padding(.bottom, 40)
            }
            .background(Color.white.ignoresSafeArea())
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.title2)
                    .foregroundColor(.black)
            }
            
            Spacer()
            
            Text("DEIN GEWINN")
                .font(.headline)
                .tracking(1)
            
            Spacer()
            
            Color.clear.frame(width: 24, height: 24)
        }
        .padding(.horizontal)
        .padding(.top, 18)
    }
    
    private var qrCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.05), radius: 20)
                .frame(width: 300, height: 300)
            
            Image(systemName: "qrcode")
                .resizable()
                .interpolation(.none)
                .padding(42)
                .frame(width: 280, height: 280)
            
            QRFrameCorners()
                .stroke(Color.brown.opacity(0.6), lineWidth: 4)
                .frame(width: 260, height: 260)
        }
    }
}

// MARK: - QR Frame Corners

struct QRFrameCorners: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let length: CGFloat = 30
        
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + length))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + length, y: rect.minY))
        
        path.move(to: CGPoint(x: rect.maxX - length, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + length))
        
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY - length))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - length, y: rect.maxY))
        
        path.move(to: CGPoint(x: rect.minX + length, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - length))
        
        return path
    }
}
