//
//  StampsView.swift
//  DigitalStamps App
//
//  Created by Göktu Sen on 30.04.26.
//

import SwiftUI

// MARK: - Stamps Main View
struct StampsView: View {
    @Binding var shops: [Shop]
    
    let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    let successColor = Color(red: 0.12, green: 0.69, blue: 0.47)
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 25) {
                        Text("Meine Stempel")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .padding(.horizontal)
                            .padding(.top, 20)
                        
                        HStack(spacing: 15) {
                            StatusCard(title: "ALLE STEMPEL", value: "\(totalStampsCount())", bgColor: brandColor.opacity(0.1))
                            StatusCard(title: "BEREIT ZUM EINSAMMELN", value: "\(readyRewardsCount()) Gewinn", bgColor: successColor.opacity(0.1), textColor: successColor)
                        }
                        .padding(.horizontal)
                        
                        Text("STAMPS")
                            .font(.caption).fontWeight(.bold).foregroundColor(.secondary).padding(.horizontal)
                        
                        VStack(spacing: 20) {
                            ForEach(shops.indices, id: \.self) { index in
                                if shops[index].currentStamps >= shops[index].totalStamps {
                                    // Karte für vollen Gewinn
                                    RewardReadyCard(shop: $shops[index], color: successColor)
                                } else {
                                    // NAVIGATION FIX: Hier wird jetzt die echte ShopDetailView aufgerufen
                                    NavigationLink(destination: ShopDetailView(shop: $shops[index])) {
                                        StampProgressCard(
                                            name: shops[index].name,
                                            stamps: shops[index].currentStamps,
                                            total: shops[index].totalStamps,
                                            imageName: shops[index].imageName,
                                            color: brandColor
                                        )
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        Color.clear.frame(height: 100)
                    }
                }
            }
        }
    }
    
    func totalStampsCount() -> Int { shops.reduce(0) { $0 + $1.currentStamps } }
    func readyRewardsCount() -> Int { shops.filter { $0.currentStamps >= $0.totalStamps }.count }
}

// MARK: - Sub-Components (StatusCard, StampProgressCard, RewardReadyCard etc. bleiben gleich...)
// ... (Hier folgen die restlichen Komponenten aus deinem vorherigen Code)

// MARK: - Sub-Components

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
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(textColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(bgColor)
        .cornerRadius(15)
    }
}

struct StampProgressCard: View {
    let name: String
    let stamps: Int
    let total: Int
    let imageName: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 15) {
            ZStack {
                Circle().fill(color.opacity(0.1)).frame(width: 50, height: 50)
                Text("☕️").font(.title2)
            }
            
            VStack(alignment: .leading, spacing: 5) {
                Text(name).font(.headline)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(.systemGray5)).frame(height: 8)
                        Capsule().fill(color).frame(width: geo.size.width * CGFloat(stamps) / CGFloat(total), height: 8)
                    }
                }
                .frame(height: 8)
                Text("\(stamps) von \(total) Stempeln").font(.caption).foregroundColor(.secondary)
            }
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundColor(.secondary)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
    }
}

struct RewardReadyCard: View {
    @Binding var shop: Shop
    let color: Color
    @State private var showRedeemSheet = false
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Text("GEWINN ERREICHT")
                    .font(.system(size: 10, weight: .bold)).foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(color).cornerRadius(10, corners: [.bottomLeft])
            }
            
            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 15) {
                    RoundedRectangle(cornerRadius: 15).fill(color.opacity(0.1))
                        .frame(width: 60, height: 60)
                        .overlay(Text("🍰").font(.title))
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(shop.name).font(.headline)
                        Text("Stempelkarte voll!").font(.subheadline).foregroundColor(color).bold()
                    }
                    Spacer()
                }
                
                Button(action: { showRedeemSheet = true }) {
                    HStack {
                        Image(systemName: "gift.fill")
                        Text("Gewinn abholen")
                    }
                    .font(.headline).foregroundColor(.white)
                    .frame(maxWidth: .infinity).frame(height: 50)
                    .background(color).cornerRadius(15)
                }
            }
            .padding([.horizontal, .bottom])
        }
        .background(Color.white).cornerRadius(25)
        .overlay(RoundedRectangle(cornerRadius: 25).stroke(color.opacity(0.3), lineWidth: 2))
        .sheet(isPresented: $showRedeemSheet) {
            RedeemRewardView(shop: shop)
        }
    }
}

// MARK: - Redeem View (QR Code)

struct RedeemRewardView: View {
    let shop: Shop
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left").font(.title2).foregroundColor(.black)
                    }
                    Spacer()
                    Text("DEIN GEWINN").font(.headline).tracking(1)
                    Spacer()
                    Color.clear.frame(width: 24)
                }
                .padding()

                Spacer()

                ZStack {
                    RoundedRectangle(cornerRadius: 30)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.05), radius: 20)
                        .frame(width: 300, height: 300)
                    
                    Image(systemName: "qrcode")
                        .resizable()
                        .interpolation(.none)
                        .padding(40)
                        .frame(width: 280, height: 280)
                    
                    QRFrameCorners().stroke(Color.brown.opacity(0.6), lineWidth: 4).frame(width: 260, height: 260)
                }

                Text(shop.rewardText)
                    .font(.headline)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 15)
                    .background(Color(red: 0.12, green: 0.69, blue: 0.47).opacity(0.1))
                    .foregroundColor(Color(red: 0.12, green: 0.69, blue: 0.47))
                    .clipShape(Capsule())

                Spacer()
                
                Text("Zeige diesen Code an der Kasse vor,\num deinen Gewinn einzulösen.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 40)
            }
        }
    }
}

// MARK: - Visual Helpers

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

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

// MARK: - Preview
struct StampsView_Previews: PreviewProvider {
    static var previews: some View {
        StampsView(shops: .constant([
            Shop(name: "Bäckerei Schmidt", category: "Bäckerei", subHeadline: "Bäckerei • 0.5 km", imageName: "bakery", color: .orange, currentStamps: 7, totalStamps: 10, rewardText: "1x gratis Croissant", rewardDescription: "Sammle 10 Stempel", isFavorite: true, isNew: false),
            Shop(name: "Süße Ecke", category: "Café", subHeadline: "Konditoren • 0.8 km", imageName: "cake", color: .pink, currentStamps: 10, totalStamps: 10, rewardText: "1x Stück Torte", rewardDescription: "Gratis Torte", isFavorite: true, isNew: false)
        ]))
    }
}
