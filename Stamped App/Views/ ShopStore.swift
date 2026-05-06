import SwiftUI
import Combine

final class ShopStore: ObservableObject {
    @Published var shops: [Shop] = Shop.previewShops
    
    func index(for id: UUID) -> Int? {
        shops.firstIndex { $0.id == id }
    }
    
    func shop(for id: UUID) -> Shop? {
        guard let index = index(for: id) else {
            return nil
        }
        
        return shops[index]
    }
    
    func toggleFavorite(shopID: UUID) {
        guard let index = index(for: shopID) else {
            return
        }
        
        shops[index].isFavorite.toggle()
    }
    
    func setFavorite(shopID: UUID, isFavorite: Bool) {
        guard let index = index(for: shopID) else {
            return
        }
        
        shops[index].isFavorite = isFavorite
    }
    
    func binding(for shop: Shop) -> Binding<Shop> {
        Binding(
            get: { [weak self] in
                guard let self,
                      let index = self.index(for: shop.id) else {
                    return shop
                }
                
                return self.shops[index]
            },
            set: { [weak self] newValue in
                guard let self,
                      let index = self.index(for: shop.id) else {
                    return
                }
                
                self.shops[index] = newValue
            }
        )
    }
}
