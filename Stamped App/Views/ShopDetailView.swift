import SwiftUI
import UIKit
import MapKit

struct ShopDetailView: View {
    @Binding var shop: Shop
    @Environment(\.dismiss) private var dismiss
    
    private let brownColor = Color(red: 0.55, green: 0.35, blue: 0.25)
    
    private var stampsRemaining: Int {
        max(0, shop.totalStamps - shop.currentStamps)
    }
    
    private var progressValue: Double {
        guard shop.totalStamps > 0 else { return 0 }
        return min(Double(shop.currentStamps) / Double(shop.totalStamps), 1.0)
    }
    
    private var displayAddress: String {
        let cleanAddress = shop.address.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !cleanAddress.isEmpty {
            return cleanAddress
        }
        
        return "Adresse noch nicht hinterlegt"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    imageCard
                    
                    progressHeadline
                    
                    progressBar
                    
                    stampBoard
                    
                    rewardBox
                    
                    locationBox
                    
                    Spacer(minLength: 90)
                }
                .padding(.top, 8)
            }
        }
        .navigationBarHidden(true)
        .background(Color.white.ignoresSafeArea())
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
            
            Text(shop.name)
                .font(.system(size: 17, weight: .bold))
                .lineLimit(1)
                .padding(.horizontal, 46)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color.white)
    }
    
    private var imageCard: some View {
        ZStack(alignment: .bottomLeading) {
            ShopImageFillView(
                shop: shop,
                placeholderSystemName: "storefront",
                showDarkOverlay: true
            )
            .frame(height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            
            VStack {
                HStack {
                    Spacer()
                    
                    FavoriteHeartButton(isFavorite: $shop.isFavorite, size: 42)
                        .padding(15)
                }
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(shop.category.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(brownColor)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                    
                    if shop.isNew {
                        Text("NEU")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.90))
                            .foregroundColor(brownColor)
                            .cornerRadius(6)
                    }
                }
                
                Text(shop.subHeadline)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .padding(20)
        }
        .padding(.horizontal)
    }
    
    private var progressHeadline: some View {
        VStack(spacing: 6) {
            if shop.currentStamps >= shop.totalStamps {
                Text("Belohnung freigeschaltet")
                    .font(.system(size: 24, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.primary)
            } else {
                Text("Noch \(stampsRemaining) Stempel bis\nzur Belohnung")
                    .font(.system(size: 24, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.primary)
            }
            
            Text(shop.rewardDescription)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 30)
    }
    
    private var progressBar: some View {
        VStack(spacing: 7) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.systemGray5))
                        .frame(height: 9)
                    
                    Capsule()
                        .fill(brownColor)
                        .frame(width: max(9, geo.size.width * progressValue), height: 9)
                }
            }
            .frame(height: 9)
            
            HStack {
                Text("\(shop.currentStamps) von \(shop.totalStamps) Stempeln")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(brownColor)
                
                Spacer()
                
                Text("\(Int(progressValue * 100))%")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(brownColor)
            }
        }
        .padding(.horizontal, 28)
    }
    
    private var stampBoard: some View {
        VStack {
            LazyVGrid(
                columns: Array(repeating: GridItem(.fixed(48), spacing: 12), count: 5),
                spacing: 18
            ) {
                ForEach(1...max(shop.totalStamps, 1), id: \.self) { index in
                    if index <= shop.currentStamps {
                        ZStack {
                            Circle()
                                .fill(brownColor)
                                .frame(width: 48, height: 48)
                            
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(.white)
                                .font(.system(size: 20))
                        }
                    } else {
                        Circle()
                            .stroke(
                                Color.gray.opacity(0.22),
                                style: StrokeStyle(lineWidth: 1, dash: [4])
                            )
                            .frame(width: 48, height: 48)
                            .overlay(
                                Text("\(index)")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.gray.opacity(0.32))
                            )
                    }
                }
            }
            .padding(25)
        }
        .background(Color.white)
        .cornerRadius(25)
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 5)
        .padding(.horizontal)
    }
    
    private var rewardBox: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.12))
                    .frame(width: 40, height: 40)
                
                Image(systemName: "gift.fill")
                    .foregroundColor(.green)
                    .font(.system(size: 16))
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Nächste Belohnung")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)
                
                Text(shop.rewardText)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(15)
        .background(Color.green.opacity(0.06))
        .cornerRadius(18)
        .padding(.horizontal)
    }
    
    private var locationBox: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(brownColor.opacity(0.12))
                        .frame(width: 42, height: 42)
                    
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundColor(brownColor)
                        .font(.system(size: 18, weight: .semibold))
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    Text("Adresse")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text(displayAddress)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                Spacer()
            }
            
            Button(action: openInAppleMaps) {
                HStack(spacing: 10) {
                    Image(systemName: "map.fill")
                    Text("In Apple Maps öffnen")
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(brownColor)
                .cornerRadius(16)
            }
            .buttonStyle(.plain)
            .disabled(shop.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(shop.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1.0)
        }
        .padding(16)
        .background(Color(.systemGray6).opacity(0.55))
        .cornerRadius(20)
        .padding(.horizontal)
    }
    
    private func openInAppleMaps() {
        let cleanAddress = shop.address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanAddress.isEmpty else { return }
        
        let encodedAddress = cleanAddress.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? cleanAddress
        let urlString = "http://maps.apple.com/?q=\(encodedAddress)"
        
        guard let url = URL(string: urlString) else { return }
        
        UIApplication.shared.open(url)
    }
}
