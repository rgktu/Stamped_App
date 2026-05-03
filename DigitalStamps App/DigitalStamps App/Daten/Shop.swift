import SwiftUI
import UIKit

struct Shop: Identifiable, Hashable {
    var id: UUID = UUID()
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
    var coverImageData: Data? = nil
    
    // Adresse für Detailseite + Apple Maps
    var address: String = ""
    
    // Angebote für Laden-Aktionen
    var offers: [ShopOffer] = []
    
    // Aktive Angebote
    var visibleOffers: [ShopOffer] {
        offers.filter { $0.isActive }
    }
    
    // WICHTIG: Diese zwei Eigenschaften fixen deine aktuellen HomeView-Fehler
    var hasActiveOffers: Bool {
        !visibleOffers.isEmpty
    }
    
    var primaryOfferBadgeText: String {
        visibleOffers.first?.badgeText ?? ""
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

// MARK: - Preview Shops

extension Shop {
    static let ownBusinessPreviewId = UUID(uuidString: "11111111-1111-1111-1111-111111111111") ?? UUID()
    
    static var previewShops: [Shop] {
        [
            Shop(
                name: "Bäckerei Schmidt",
                category: "Bäckerei",
                subHeadline: "Bäckerei • 0.5 km",
                imageName: "Bäckerei Schmidt",
                color: .orange,
                currentStamps: 7,
                totalStamps: 10,
                rewardText: "1x gratis Croissant",
                rewardDescription: "Sammle 10 Stempel",
                isFavorite: true,
                isNew: false,
                address: "Schildergasse 65, 50667 Köln",
                offers: [
                    ShopOffer(
                        title: "Doppelte Stempel",
                        description: "Heute erhältst du bei jedem Einkauf doppelte Stempel.",
                        badgeText: "2x Stempel"
                    ),
                    ShopOffer(
                        title: "Croissant Aktion",
                        description: "Beim Kauf von 2 Croissants bekommst du 1 Kaffee günstiger.",
                        badgeText: "Aktion"
                    )
                ]
            ),
            Shop(
                name: "Café Central",
                category: "Café",
                subHeadline: "Coffee Shop • 1.2 km",
                imageName: "Café Central",
                color: .brown,
                currentStamps: 3,
                totalStamps: 5,
                rewardText: "1x gratis Cappuccino",
                rewardDescription: "Sammle 5 Stempel",
                isFavorite: true,
                isNew: true,
                address: "Hohenzollernring 38, 50672 Köln",
                offers: [
                    ShopOffer(
                        title: "Gratis Topping",
                        description: "Heute bekommst du ein kostenloses Topping auf deinen Kaffee.",
                        badgeText: "Gratis"
                    )
                ]
            ),
            Shop(
                name: "Süße Ecke",
                category: "Konditorei",
                subHeadline: "Konditorei • 0.8 km",
                imageName: "Süße Ecke",
                color: .pink,
                currentStamps: 10,
                totalStamps: 10,
                rewardText: "1x Stück Torte",
                rewardDescription: "Gratis Torte",
                isFavorite: true,
                isNew: false,
                address: "Aachener Straße 22, 50674 Köln",
                offers: [
                    ShopOffer(
                        title: "Torten-Special",
                        description: "Spare heute 10% auf ausgewählte Kuchenstücke.",
                        badgeText: "-10%"
                    )
                ]
            ),
            Shop(
                name: "Bäckerei Müller",
                category: "Bäckerei",
                subHeadline: "Bäckerei • 0.4 km entfernt",
                imageName: "Bäckerei Müller",
                color: .blue,
                currentStamps: 3,
                totalStamps: 10,
                rewardText: "1x gratis Brötchen",
                rewardDescription: "Sammle 10 Stempel",
                isFavorite: false,
                isNew: false,
                address: "Venloer Straße 241, 50823 Köln",
                offers: [
                    ShopOffer(
                        title: "Frühstücksdeal",
                        description: "Brötchen + Kaffee heute zum Sonderpreis.",
                        badgeText: "Deal"
                    )
                ]
            )
        ]
    }
}

// MARK: - Gemeinsame Shop Bild-Komponente

struct ShopImageFillView: View {
    let shop: Shop
    var placeholderSystemName: String = "storefront"
    var showDarkOverlay: Bool = false
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                shop.color.opacity(0.14)
                
                imageContent(width: geometry.size.width, height: geometry.size.height)
                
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
            Image(uiImage: uiImage)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()
        } else if let uiImage = resolvedAssetImage {
            Image(uiImage: uiImage)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()
        } else {
            Image(systemName: placeholderSystemName)
                .font(.system(size: min(width, height) * 0.36, weight: .semibold))
                .foregroundColor(shop.color)
        }
    }
    
    private var resolvedAssetImage: UIImage? {
        guard !shop.imageName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        
        if let image = UIImage(named: shop.imageName) {
            return image
        }
        
        if let image = UIImage(named: "\(shop.imageName).png") {
            return image
        }
        
        if let image = UIImage(named: "\(shop.imageName).jpg") {
            return image
        }
        
        if let image = UIImage(named: "\(shop.imageName).jpeg") {
            return image
        }
        
        return nil
    }
}
