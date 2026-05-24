import SwiftUI
import UIKit

struct Shop: Identifiable, Hashable {
    static let ownBusinessPreviewId = UUID(uuidString: "F4B6E65B-5E0B-4F4B-8D0B-9E6F1A2C3D44")!

    var id: UUID = UUID()
    var businessId: String? = nil
    
    var name: String
    var category: String
    var subHeadline: String
    var imageName: String
    var color: Color
    var currentStamps: Int
    var totalStamps: Int
    var rewardText: String
    var rewardDescription: String
    var isFavorite: Bool
    var isNew: Bool
    var isOwnBusiness: Bool = false
    var description: String = ""
    
    var coverImageData: Data? = nil
    var coverImageURL: String? = nil
    
    var address: String = ""
    var street: String = ""
    var houseNumber: String = ""
    var postalCode: String = ""
    var city: String = ""
    var district: String = ""
    var federalState: String = ""
    var country: String = "Deutschland"
    var searchCityKeywords: [String] = []
    
    var phoneNumber: String = ""
    var email: String = ""
    var websiteURL: String = ""
    var instagramName: String = ""
    
    var favoriteCount: Int = 0
    
    var offers: [ShopOffer] = []
    
    var stampShape: StampShape = .coffee
    var logoImageURL: String? = nil
    var backgroundImageURL: String? = nil
    var stampColorHex: String = "#8B5E3C"
    var roundness: Double = 0.70
    var inkDensity: Double = 0.85
    var selectedVisualMaterialKey: String = "customColor"
    var customMaterialHex: String = "#C8A27A"
    var stampsPerPurchase: Int = 1
    var availableRewards: Int = 0
    
    var visibleOffers: [ShopOffer] {
        offers.filter { $0.isActive }
    }
    
    var hasActiveOffers: Bool {
        !visibleOffers.isEmpty
    }
    
    var primaryOfferBadgeText: String {
        visibleOffers.first?.badgeText ?? ""
    }
    
    var hasContactInfo: Bool {
        !phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !websiteURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !instagramName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var favoriteCountText: String {
        favoriteCount == 1 ? "1 Follower" : "\(favoriteCount) Follower"
    }
    
    var cleanCitySearchText: String {
        [
            city,
            district,
            postalCode,
            federalState,
            country,
            address
        ]
        .joined(separator: " ")
        .lowercased()
        .folding(options: .diacriticInsensitive, locale: .current)
    }
    
    static func == (lhs: Shop, rhs: Shop) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Shop Offer

struct ShopOffer: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var description: String
    var badgeText: String
    var validUntil: Date? = nil
    var isActive: Bool = true
    
    var validUntilText: String {
        guard let validUntil else {
            return "Aktiv"
        }
        
        let calendar = Calendar.current
        
        if calendar.isDateInToday(validUntil) {
            return "Heute"
        }
        
        if calendar.isDateInTomorrow(validUntil) {
            return "Morgen"
        }
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .short
        
        return "bis \(formatter.string(from: validUntil))"
    }
}

// MARK: - Shop Image

struct ShopImageFillView: View {
    let shop: Shop
    var placeholderSystemName: String = "storefront"
    var showDarkOverlay: Bool = false
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                shop.color.opacity(0.14)
                
                imageContent(
                    width: geometry.size.width,
                    height: geometry.size.height
                )
                
                if showDarkOverlay {
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.02),
                            Color.black.opacity(0.42)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
    }
    
    @ViewBuilder
    private func imageContent(width: CGFloat, height: CGFloat) -> some View {
        if let coverImageData = shop.coverImageData,
           let uiImage = UIImage(data: coverImageData) {
            imageFromUIImage(
                uiImage,
                width: width,
                height: height
            )
            
        } else if let url = validCoverImageURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    loadingView(width: width, height: height)
                    
                case .success(let image):
                    image
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .scaledToFill()
                        .frame(width: width, height: height)
                        .clipped()
                    
                case .failure:
                    fallbackImageContent(width: width, height: height)
                    
                @unknown default:
                    fallbackImageContent(width: width, height: height)
                }
            }
            
        } else {
            fallbackImageContent(width: width, height: height)
        }
    }
    
    @ViewBuilder
    private func fallbackImageContent(width: CGFloat, height: CGFloat) -> some View {
        if let uiImage = resolvedAssetImage {
            imageFromUIImage(
                uiImage,
                width: width,
                height: height
            )
        } else {
            placeholderView(width: width, height: height)
        }
    }
    
    private func imageFromUIImage(
        _ uiImage: UIImage,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        Image(uiImage: uiImage)
            .resizable()
            .interpolation(.high)
            .antialiased(true)
            .scaledToFill()
            .frame(width: width, height: height)
            .clipped()
    }
    
    private func loadingView(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            shop.color.opacity(0.10)
            
            ProgressView()
                .tint(shop.color)
        }
        .frame(width: width, height: height)
    }
    
    private func placeholderView(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            shop.color.opacity(0.14)
            
            Image(systemName: placeholderSystemName)
                .font(.system(size: min(width, height) * 0.36, weight: .semibold))
                .foregroundColor(shop.color)
        }
        .frame(width: width, height: height)
    }
    
    private var validCoverImageURL: URL? {
        let rawURL = shop.coverImageURL?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !rawURL.isEmpty else {
            return nil
        }
        
        return URL(string: rawURL)
    }
    
    private var resolvedAssetImage: UIImage? {
        let cleanName = shop.imageName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty else {
            return nil
        }
        
        if let image = UIImage(named: cleanName) {
            return image
        }
        
        if let image = UIImage(named: "\(cleanName).png") {
            return image
        }
        
        if let image = UIImage(named: "\(cleanName).jpg") {
            return image
        }
        
        if let image = UIImage(named: "\(cleanName).jpeg") {
            return image
        }
        
        return nil
    }
}
