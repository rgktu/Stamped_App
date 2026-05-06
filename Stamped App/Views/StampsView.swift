import SwiftUI
import UIKit

struct StampsView: View {
    @Binding var shops: [Shop]
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    private let successColor = Color(red: 0.12, green: 0.69, blue: 0.47)
    
    @State private var selectedShopIndex: Int? = nil
    
    private var stampShopIndices: [Int] {
        shops.indices.filter { index in
            !shops[index].isOwnBusiness && shops[index].currentStamps > 0
        }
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
                        
                        if stampShopIndices.isEmpty {
                            emptyState
                                .padding(.horizontal)
                        } else {
                            VStack(spacing: 16) {
                                ForEach(stampShopIndices, id: \.self) { index in
                                    if shops[index].currentStamps >= shops[index].totalStamps {
                                        RewardReadyCard(
                                            shop: $shops[index],
                                            onOpenDetail: {
                                                selectedShopIndex = index
                                            }
                                        )
                                    } else {
                                        StampProgressCard(
                                            shop: shops[index],
                                            color: brandColor,
                                            onOpenDetail: {
                                                selectedShopIndex = index
                                            }
                                        )
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        Color.clear.frame(height: 120)
                    }
                }
            }
            .navigationDestination(
                isPresented: Binding(
                    get: { selectedShopIndex != nil },
                    set: { isPresented in
                        if !isPresented {
                            selectedShopIndex = nil
                        }
                    }
                )
            ) {
                if let selectedShopIndex,
                   shops.indices.contains(selectedShopIndex) {
                    ShopDetailView(
                        shop: $shops[selectedShopIndex],
                        showFavoriteButton: false
                    )
                } else {
                    EmptyView()
                }
            }
        }
    }
    
    private func totalStampsCount() -> Int {
        stampShopIndices.reduce(0) { total, index in
            total + shops[index].currentStamps
        }
    }
    
    private func readyRewardsCount() -> Int {
        stampShopIndices.filter { index in
            shops[index].currentStamps >= shops[index].totalStamps
        }.count
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image("AppLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 86, height: 86)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(
                    color: Color.black.opacity(0.08),
                    radius: 10,
                    x: 0,
                    y: 5
                )
            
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
    let onOpenDetail: () -> Void
    
    private var progressValue: Double {
        guard shop.totalStamps > 0 else { return 0 }
        return min(Double(shop.currentStamps) / Double(shop.totalStamps), 1.0)
    }
    
    var body: some View {
        Button(action: onOpenDetail) {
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
            }
            .padding()
            .background(Color.white)
            .cornerRadius(20)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Reward Ready Card

struct RewardReadyCard: View {
    @Binding var shop: Shop
    
    let onOpenDetail: () -> Void
    
    @State private var showRedeemSheet = false
    
    private let brandColor = Color(red: 0.44, green: 0.31, blue: 0.22)
    private let successColor = Color(red: 0.12, green: 0.69, blue: 0.47)
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                
                Text("GEWINN ERREICHT")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(successColor)
                    .cornerRadius(10)
                    .padding(.trailing, 14)
                    .padding(.top, 12)
            }
            
            VStack(alignment: .leading, spacing: 15) {
                Button(action: onOpenDetail) {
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
                                .foregroundColor(brandColor)
                                .bold()
                        }
                        
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
                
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
                    .background(brandColor)
                    .cornerRadius(15)
                }
                .buttonStyle(.plain)
            }
            .padding([.horizontal, .bottom])
        }
        .background(Color.white)
        .cornerRadius(25)
        .overlay(
            RoundedRectangle(cornerRadius: 25)
                .stroke(successColor.opacity(0.3), lineWidth: 2)
        )
        .sheet(isPresented: $showRedeemSheet) {
            RedeemRewardView(shop: $shop)
        }
    }
}

// MARK: - Redeem Reward View

struct RedeemRewardView: View {
    @Binding var shop: Shop
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var showRedeemedAlert = false
    @State private var didRedeem = false
    
    private let brandBrown = Color(red: 0.44, green: 0.31, blue: 0.22)
    private let successColor = Color(red: 0.12, green: 0.69, blue: 0.47)
    
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.white,
                        Color(red: 0.97, green: 0.95, blue: 0.93)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    header
                    
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 26) {
                            rewardHeaderCard
                            
                            qrCodeCard
                            
                            instructionCard
                            
                            redeemButton
                            
                            Spacer(minLength: 40)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 18)
                        .padding(.bottom, 40)
                    }
                }
            }
            .alert("Gewinn eingelöst", isPresented: $showRedeemedAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Der Gewinn wurde eingelöst. Deine Stempelkarte wurde wieder auf 0 gesetzt.")
            }
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: {
                dismiss()
            }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundColor(.black)
            }
            .buttonStyle(.plain)
            
            Spacer()
            
            Text("DEIN GEWINN")
                .font(.system(size: 18, weight: .bold))
                .tracking(1.5)
            
            Spacer()
            
            Color.clear
                .frame(width: 25, height: 25)
        }
        .padding(.horizontal, 24)
        .padding(.top, 18)
        .padding(.bottom, 8)
    }
    
    private var rewardHeaderCard: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(successColor.opacity(0.12))
                    .frame(width: 86, height: 86)
                
                Image(systemName: didRedeem ? "checkmark.seal.fill" : "gift.fill")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundColor(didRedeem ? successColor : brandBrown)
            }
            
            VStack(spacing: 8) {
                Text(didRedeem ? "Gewinn eingelöst" : "Gewinn freigeschaltet")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                
                Text(shop.rewardText)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(brandBrown)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(brandBrown.opacity(0.09))
                    .clipShape(Capsule())
            }
            
            Text(didRedeem ? "Deine Stempelkarte wurde zurückgesetzt." : "Zeige diesen QR-Code an der Kasse vor, damit dein Gewinn eingelöst werden kann.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 18)
        .background(Color.white)
        .cornerRadius(30)
        .shadow(color: Color.black.opacity(0.045), radius: 18, x: 0, y: 10)
    }
    
    private var qrCodeCard: some View {
        VStack(spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("EINLÖSECODE")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(1.4)
                        .foregroundColor(.gray)
                    
                    Text(shop.name)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                Text(didRedeem ? "EINGELÖST" : "AKTIV")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(didRedeem ? successColor : brandBrown)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background((didRedeem ? successColor : brandBrown).opacity(0.10))
                    .clipShape(Capsule())
            }
            
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color.white)
                    .frame(height: 310)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(Color.black.opacity(0.05), lineWidth: 1)
                    )
                
                Image(systemName: "qrcode")
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .padding(54)
                    .frame(width: 290, height: 290)
                    .foregroundColor(.black)
                    .opacity(didRedeem ? 0.25 : 1.0)
                
                QRFrameCorners()
                    .stroke(didRedeem ? successColor.opacity(0.45) : brandBrown.opacity(0.48), lineWidth: 4)
                    .frame(width: 255, height: 255)
                
                if didRedeem {
                    VStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 54, weight: .bold))
                            .foregroundColor(successColor)
                        
                        Text("Eingelöst")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundColor(successColor)
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 18)
                    .background(.ultraThinMaterial)
                    .cornerRadius(24)
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(30)
        .shadow(color: Color.black.opacity(0.045), radius: 18, x: 0, y: 10)
    }
    
    private var instructionCard: some View {
        HStack(alignment: .top, spacing: 13) {
            RoundedRectangle(cornerRadius: 14)
                .fill(brandBrown.opacity(0.10))
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundColor(brandBrown)
                )
            
            VStack(alignment: .leading, spacing: 5) {
                Text("So funktioniert’s")
                    .font(.system(size: 16, weight: .bold))
                
                Text("Später scannt das Geschäft diesen QR-Code. Aktuell kannst du den Vorgang mit dem Button unten simulieren.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            
            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.035), radius: 12, x: 0, y: 7)
    }
    
    private var redeemButton: some View {
        Button(action: redeemReward) {
            HStack(spacing: 9) {
                Image(systemName: didRedeem ? "checkmark.circle.fill" : "checkmark.seal.fill")
                
                Text(didRedeem ? "Gewinn eingelöst" : "Demo: Gewinn einlösen")
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(didRedeem ? successColor : brandBrown)
            .cornerRadius(18)
            .shadow(color: (didRedeem ? successColor : brandBrown).opacity(0.20), radius: 14, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .disabled(didRedeem)
        .opacity(didRedeem ? 0.85 : 1.0)
    }
    
    private func redeemReward() {
        guard !didRedeem else { return }
        
        withAnimation(.spring()) {
            didRedeem = true
            shop.currentStamps = 0
        }
        
        showRedeemedAlert = true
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
