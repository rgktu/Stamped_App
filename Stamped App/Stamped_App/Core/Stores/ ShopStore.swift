import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore
import CryptoKit

final class ShopStore: ObservableObject {
    @Published var shops: [Shop] = []
    @Published var unreadNotificationsCount: Int = 0
    
    private let db = Firestore.firestore()
    private let usersCollection = "users"
    private let favoritesCollection = "favorites"
    private let businessesCollection = "businesses"
    private let stampCardsCollection = "stampCards"
    
    private var favoritesListener: ListenerRegistration?
    private var publicBusinessesListener: ListenerRegistration?
    private var publicOffersListener: ListenerRegistration?
    private var stampProgressListener: ListenerRegistration?
    private var notificationsListener: ListenerRegistration?
    
    private var favoriteIDs: Set<UUID> = []
    private var remoteBusinessShops: [Shop] = []
    private var progressShopsByBusinessId: [String: Shop] = [:]
    private var activeOffersByBusinessId: [String: [ShopOffer]] = [:]
    
    // MARK: - Basic Helpers
    
    func index(for id: UUID) -> Int? {
        shops.firstIndex { $0.id == id }
    }
    
    func shop(for id: UUID) -> Shop? {
        guard let index = index(for: id) else {
            return nil
        }
        
        return shops[index]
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
    
    // MARK: - Public Businesses
    
    func startPublicBusinessesListener() {
        stopPublicBusinessesListener()
        startPublicOffersListener()
        
        publicBusinessesListener = db
            .collection(businessesCollection)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error {
                    print("Public Businesses Listener Fehler: \(error.localizedDescription)")
                    return
                }
                
                let documents = snapshot?.documents ?? []
                
                let publicBusinessDocuments = documents.filter { document in
                    let data = document.data()
                    
                    let verificationStatus = (data["verificationStatus"] as? String ?? "").lowercased()
                    let isSubscriptionActive = data["isSubscriptionActive"] as? Bool ?? false
                    let isPublished = data["isPublished"] as? Bool ?? false
                    let isSuspended = data["isSuspended"] as? Bool ?? false
                    
                    return verificationStatus == "approved" &&
                    isSubscriptionActive &&
                    isPublished &&
                    !isSuspended
                }
                
                self.buildRemoteShops(from: publicBusinessDocuments)
            }
    }
    
    func stopPublicBusinessesListener() {
        publicBusinessesListener?.remove()
        publicBusinessesListener = nil
    }
    
    // MARK: - Public Offers
    
    func startPublicOffersListener() {
        stopPublicOffersListener()
        
        publicOffersListener = db
            .collection("offers")
            .whereField("isActive", isEqualTo: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error {
                    print("Public Offers Listener Fehler: \(error.localizedDescription)")
                    return
                }
                
                let documents = snapshot?.documents ?? []
                var groupedOffers: [String: [ShopOffer]] = [:]
                
                for document in documents {
                    let data = document.data()
                    
                    guard
                        let businessId = data["businessId"] as? String,
                        let title = data["title"] as? String,
                        let description = data["description"] as? String,
                        let type = data["type"] as? String,
                        let validUntilTimestamp = data["validUntil"] as? Timestamp
                    else {
                        continue
                    }
                    
                    let validUntil = validUntilTimestamp.dateValue()
                    
                    if Calendar.current.startOfDay(for: validUntil) < Calendar.current.startOfDay(for: Date()) {
                        continue
                    }
                    
                    let offer = ShopOffer(
                        title: title,
                        description: description,
                        badgeText: type,
                        validUntil: validUntil,
                        isActive: true
                    )
                    
                    groupedOffers[businessId, default: []].append(offer)
                }
                
                for businessId in groupedOffers.keys {
                    groupedOffers[businessId]?.sort {
                        ($0.validUntil ?? Date.distantFuture) < ($1.validUntil ?? Date.distantFuture)
                    }
                }
                
                DispatchQueue.main.async {
                    self.activeOffersByBusinessId = groupedOffers
                    self.rebuildDisplayedShops()
                }
            }
    }
    
    func stopPublicOffersListener() {
        publicOffersListener?.remove()
        publicOffersListener = nil
    }
    
    private func buildRemoteShops(from documents: [QueryDocumentSnapshot]) {
        guard !documents.isEmpty else {
            DispatchQueue.main.async {
                self.remoteBusinessShops = []
                self.rebuildDisplayedShops()
            }
            return
        }
        
        let group = DispatchGroup()
        var builtShops: [Shop] = []
        let lock = NSLock()
        
        for document in documents {
            group.enter()
            
            let businessId = document.documentID
            let data = document.data()
            
            fetchActiveStampCardForPublicBusiness(businessId: businessId) { [weak self] activeCardData in
                guard let self else {
                    group.leave()
                    return
                }
                
                let shop = self.makeShop(
                    businessId: businessId,
                    businessData: data,
                    activeCardData: activeCardData,
                    progressData: nil
                )
                
                if let shop {
                    lock.lock()
                    builtShops.append(shop)
                    lock.unlock()
                }
                
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            self.remoteBusinessShops = builtShops.sorted {
                if $0.favoriteCount == $1.favoriteCount {
                    return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }
                
                return $0.favoriteCount > $1.favoriteCount
            }
            
            self.rebuildDisplayedShops()
        }
    }
    
    private func fetchActiveStampCardForPublicBusiness(
        businessId: String,
        completion: @escaping ([String: Any]?) -> Void
    ) {
        db.collection(businessesCollection)
            .document(businessId)
            .collection(stampCardsCollection)
            .getDocuments { snapshot, error in
                if let error {
                    print("Aktive Stempelkarte konnte nicht geladen werden: \(error.localizedDescription)")
                    completion(nil)
                    return
                }
                
                let activeCard = snapshot?.documents
                    .map { $0.data() }
                    .first(where: { data in
                        let isActive = data["isActive"] as? Bool ?? false
                        let isDraft = data["isDraft"] as? Bool ?? false
                        return isActive && !isDraft
                    })
                
                completion(activeCard)
            }
    }
    
    private func makeShop(
        businessId: String,
        businessData: [String: Any],
        activeCardData: [String: Any]?,
        progressData: [String: Any]?
    ) -> Shop? {
        guard let activeCardData else {
            return nil
        }
        
        let name = firstValidString(
            from: businessData,
            keys: [
                "businessName",
                "name"
            ]
        ) ?? (progressData?["businessName"] as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !name.isEmpty else {
            return nil
        }
        
        let categoryValue = firstValidString(
            from: businessData,
            keys: [
                "category",
                "businessCategory"
            ]
        ) ?? (progressData?["category"] as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let cleanCategory = categoryValue.isEmpty ? "Geschäft" : categoryValue
        
        let address = firstValidString(
            from: businessData,
            keys: [
                "address",
                "businessAddress"
            ]
        ) ?? (progressData?["address"] as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let street = firstValidString(from: businessData, keys: ["street"]) ?? ""
        let houseNumber = firstValidString(from: businessData, keys: ["houseNumber"]) ?? ""
        let postalCode = firstValidString(from: businessData, keys: ["postalCode", "zipCode"]) ?? ""
        let city = firstValidString(from: businessData, keys: ["city"]) ?? ""
        let district = firstValidString(from: businessData, keys: ["district", "cityDistrict"]) ?? ""
        let federalState = firstValidString(from: businessData, keys: ["federalState", "state"]) ?? ""
        let country = firstValidString(from: businessData, keys: ["country"]) ?? "Deutschland"
        
        let structuredAddressParts = [
            "\(street) \(houseNumber)".trimmingCharacters(in: .whitespacesAndNewlines),
            "\(postalCode) \(city)".trimmingCharacters(in: .whitespacesAndNewlines)
        ]
        .filter { !$0.isEmpty }
        
        let finalAddress = address.isEmpty
            ? structuredAddressParts.joined(separator: ", ")
            : address
        
        let searchCityKeywords = businessData["searchCityKeywords"] as? [String] ?? []
        
        let description = firstValidString(
            from: businessData,
            keys: [
                "description",
                "businessDescription",
                "about",
                "aboutText"
            ]
        ) ?? ""
        
        let rewardText = (activeCardData["rewardText"] as? String ?? progressData?["rewardText"] as? String ?? "Belohnung sammeln")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let requiredStamps = activeCardData["requiredStamps"] as? Int ?? progressData?["requiredStamps"] as? Int ?? 10
        let safeRequiredStamps = max(1, requiredStamps)
        
        let currentStamps = progressData?["currentStamps"] as? Int ?? 0
        let availableRewards = progressData?["availableRewards"] as? Int ?? 0
        
        let favoriteCount = businessData["favoriteCount"] as? Int ?? 0
        
        let coverImageURL = firstValidString(
            from: businessData,
            keys: [
                "coverImageURL",
                "coverImageUrl",
                "coverImageDownloadURL",
                "imageURL",
                "imageUrl",
                "businessImageURL",
                "businessImageUrl"
            ]
        )
        
        let shopId = stableUUID(from: businessId)
        let stampShape = StampShape(rawValue: activeCardData["stampShape"] as? String ?? "") ?? .coffee
        
        return Shop(
            id: shopId,
            businessId: businessId,
            name: name,
            category: cleanCategory,
            subHeadline: city.isEmpty ? "\(cleanCategory) • In deiner Nähe" : "\(cleanCategory) • \(city)",
            imageName: "",
            color: Color(red: 0.44, green: 0.31, blue: 0.22),
            currentStamps: currentStamps,
            totalStamps: safeRequiredStamps,
            rewardText: rewardText.isEmpty ? "Belohnung sammeln" : rewardText,
            rewardDescription: progressData?["rewardDescription"] as? String ?? "Sammle \(safeRequiredStamps) Stempel",
            isFavorite: favoriteIDs.contains(shopId),
            isNew: true,
            isOwnBusiness: false,
            description: description,
            coverImageData: nil,
            coverImageURL: coverImageURL,
            address: finalAddress,
            street: street,
            houseNumber: houseNumber,
            postalCode: postalCode,
            city: city,
            district: district,
            federalState: federalState,
            country: country,
            searchCityKeywords: searchCityKeywords,
            phoneNumber: firstValidString(
                from: businessData,
                keys: [
                    "phoneNumber",
                    "phone",
                    "telephone",
                    "businessPhone"
                ]
            ) ?? "",
            email: firstValidString(
                from: businessData,
                keys: [
                    "email",
                    "businessEmail",
                    "contactEmail"
                ]
            ) ?? "",
            websiteURL: firstValidString(
                from: businessData,
                keys: [
                    "websiteURL",
                    "websiteUrl",
                    "website",
                    "businessWebsite"
                ]
            ) ?? "",
            instagramName: firstValidString(
                from: businessData,
                keys: [
                    "instagramName",
                    "instagram",
                    "instagramURL",
                    "instagramUrl"
                ]
            ) ?? "",
            favoriteCount: favoriteCount,
            offers: activeOffersByBusinessId[businessId] ?? [],
            stampShape: stampShape,
            logoImageURL: activeCardData["logoImageURL"] as? String,
            backgroundImageURL: activeCardData["backgroundImageURL"] as? String,
            stampColorHex: activeCardData["stampColorHex"] as? String ?? "#8B5E3C",
            roundness: activeCardData["roundness"] as? Double ?? 0.70,
            inkDensity: activeCardData["inkDensity"] as? Double ?? 0.85,
            selectedVisualMaterialKey: activeCardData["selectedVisualMaterialKey"] as? String ?? "customColor",
            customMaterialHex: activeCardData["customMaterialHex"] as? String ?? "#C8A27A",
            stampsPerPurchase: activeCardData["stampsPerPurchase"] as? Int ?? 1,
            availableRewards: availableRewards
        )
    }
    
    private func firstValidString(
        from data: [String: Any],
        keys: [String]
    ) -> String? {
        for key in keys {
            let value = (data[key] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            if !value.isEmpty {
                return value
            }
        }
        
        return nil
    }
    
    private func rebuildDisplayedShops() {
        var mergedById: [UUID: Shop] = [:]
        
        for remoteShop in remoteBusinessShops {
            mergedById[remoteShop.id] = remoteShop
        }
        
        for progressShop in progressShopsByBusinessId.values {
            if let existing = mergedById[progressShop.id] {
                var merged = existing
                merged.currentStamps = progressShop.currentStamps
                merged.totalStamps = progressShop.totalStamps
                merged.rewardText = progressShop.rewardText
                merged.rewardDescription = progressShop.rewardDescription
                merged.address = progressShop.address
                merged.availableRewards = progressShop.availableRewards
                
                if merged.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    merged.description = progressShop.description
                }
                
                mergedById[progressShop.id] = merged
            } else {
                mergedById[progressShop.id] = progressShop
            }
        }
        
        var merged = Array(mergedById.values).sorted {
            if $0.favoriteCount == $1.favoriteCount {
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            
            return $0.favoriteCount > $1.favoriteCount
        }
        
        for index in merged.indices {
            merged[index].isFavorite = favoriteIDs.contains(merged[index].id)
            
            let businessId = merged[index].businessId?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            
            if !businessId.isEmpty {
                merged[index].offers = activeOffersByBusinessId[businessId] ?? []
            }
        }
        
        shops = merged
    }
    
    private func stableUUID(from string: String) -> UUID {
        if let uuid = UUID(uuidString: string) {
            return uuid
        }
        
        let digest = SHA256.hash(data: Data(string.utf8))
        let bytes = Array(digest)
        
        let uuidString = String(
            format: "%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-%02x%02x%02x%02x%02x%02x",
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5],
            bytes[6], bytes[7],
            bytes[8], bytes[9],
            bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        )
        
        return UUID(uuidString: uuidString) ?? UUID()
    }
    
    // MARK: - Customer Stamp Progress Listener
    
    func startStampProgressListener() {
        stopStampProgressListener()
        
        guard let userId = Auth.auth().currentUser?.uid else {
            progressShopsByBusinessId = [:]
            rebuildDisplayedShops()
            return
        }
        
        stampProgressListener = db
            .collection(usersCollection)
            .document(userId)
            .collection("stampProgress")
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error {
                    print("Stamp Progress Listener Fehler: \(error.localizedDescription)")
                    return
                }
                
                let documents = snapshot?.documents ?? []
                
                var newProgressShops: [String: Shop] = [:]
                let group = DispatchGroup()
                
                for document in documents {
                    let data = document.data()
                    let businessId = (data["businessId"] as? String ?? document.documentID)
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    guard !businessId.isEmpty else { continue }
                    
                    let currentStamps = data["currentStamps"] as? Int ?? 0
                    let availableRewards = data["availableRewards"] as? Int ?? 0
                    
                    guard currentStamps > 0 || availableRewards > 0 else {
                        continue
                    }
                    
                    group.enter()
                    
                    self.db.collection(self.businessesCollection)
                        .document(businessId)
                        .getDocument { businessSnapshot, _ in
                            let businessData = businessSnapshot?.data() ?? [:]
                            
                            self.fetchActiveStampCardForPublicBusiness(businessId: businessId) { activeCardData in
                                if let shop = self.makeShop(
                                    businessId: businessId,
                                    businessData: businessData,
                                    activeCardData: activeCardData,
                                    progressData: data
                                ) {
                                    newProgressShops[businessId] = shop
                                }
                                
                                group.leave()
                            }
                        }
                }
                
                group.notify(queue: .main) {
                    self.progressShopsByBusinessId = newProgressShops
                    self.rebuildDisplayedShops()
                }
            }
    }
    
    func stopStampProgressListener() {
        stampProgressListener?.remove()
        stampProgressListener = nil
    }
    
    // MARK: - Notification Badge Listener
    
    func startUnreadNotificationsListener() {
        stopUnreadNotificationsListener()
        
        guard let userId = Auth.auth().currentUser?.uid else {
            unreadNotificationsCount = 0
            return
        }
        
        notificationsListener = db
            .collection(usersCollection)
            .document(userId)
            .collection("notifications")
            .whereField("isRead", isEqualTo: false)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                
                DispatchQueue.main.async {
                    if let error {
                        print("Notifications Listener Fehler: \(error.localizedDescription)")
                        self.unreadNotificationsCount = 0
                        return
                    }
                    
                    self.unreadNotificationsCount = snapshot?.documents.count ?? 0
                }
            }
    }
    
    func stopUnreadNotificationsListener() {
        notificationsListener?.remove()
        notificationsListener = nil
    }
    
    // MARK: - Favorites
    
    func toggleFavorite(shopID: UUID) {
        guard let index = index(for: shopID) else {
            return
        }
        
        let newValue = !shops[index].isFavorite
        setFavorite(shopID: shopID, isFavorite: newValue)
    }
    
    func setFavorite(shopID: UUID, isFavorite: Bool) {
        let shopBeforeChange = shop(for: shopID)
        let wasFavorite = favoriteIDs.contains(shopID)
        
        if wasFavorite == isFavorite {
            return
        }
        
        if let index = index(for: shopID) {
            shops[index].isFavorite = isFavorite
            
            if isFavorite {
                shops[index].favoriteCount += 1
            } else {
                shops[index].favoriteCount = max(0, shops[index].favoriteCount - 1)
            }
        }
        
        if isFavorite {
            favoriteIDs.insert(shopID)
        } else {
            favoriteIDs.remove(shopID)
        }
        
        rebuildDisplayedShops()
        
        saveFavoriteToFirestore(
            shop: shopBeforeChange,
            shopID: shopID,
            isFavorite: isFavorite
        )
    }
    
    private func saveFavoriteToFirestore(
        shop: Shop?,
        shopID: UUID,
        isFavorite: Bool
    ) {
        guard let userId = Auth.auth().currentUser?.uid else {
            print("Kein eingeloggter User für Favorit.")
            return
        }
        
        let shopIdString = shopID.uuidString
        let businessId = shop?.businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let businessName = shop?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let favoriteRef = db
            .collection(usersCollection)
            .document(userId)
            .collection(favoritesCollection)
            .document(shopIdString)
        
        let followerRef = db
            .collection(businessesCollection)
            .document(businessId)
            .collection("followers")
            .document(userId)
        
        if isFavorite {
            var favoriteData: [String: Any] = [
                "shopId": shopIdString,
                "isFavorite": true,
                "createdAt": Timestamp(date: Date()),
                "updatedAt": Timestamp(date: Date())
            ]
            
            if !businessId.isEmpty {
                favoriteData["businessId"] = businessId
                favoriteData["businessName"] = businessName
            }
            
            favoriteRef.setData(favoriteData, merge: true) { [weak self] error in
                guard let self else { return }
                
                if let error {
                    print("Favorit konnte nicht gespeichert werden: \(error.localizedDescription)")
                    return
                }
                
                guard !businessId.isEmpty else {
                    return
                }
                
                let followerData: [String: Any] = [
                    "userId": userId,
                    "shopId": shopIdString,
                    "businessId": businessId,
                    "businessName": businessName,
                    "createdAt": Timestamp(date: Date()),
                    "updatedAt": Timestamp(date: Date())
                ]
                
                followerRef.setData(followerData, merge: true) { followerError in
                    if let followerError {
                        print("Follower konnte nicht gespeichert werden: \(followerError.localizedDescription)")
                        return
                    }
                    
                    self.updateBusinessFavoriteCount(
                        businessId: businessId,
                        increment: 1
                    )
                }
            }
        } else {
            favoriteRef.delete { [weak self] error in
                guard let self else { return }
                
                if let error {
                    print("Favorit konnte nicht entfernt werden: \(error.localizedDescription)")
                    return
                }
                
                guard !businessId.isEmpty else {
                    return
                }
                
                followerRef.delete { followerError in
                    if let followerError {
                        print("Follower konnte nicht entfernt werden: \(followerError.localizedDescription)")
                        return
                    }
                    
                    self.updateBusinessFavoriteCount(
                        businessId: businessId,
                        increment: -1
                    )
                }
            }
        }
    }
    
    private func updateBusinessFavoriteCount(
        businessId: String,
        increment: Int
    ) {
        guard !businessId.isEmpty else {
            return
        }
        
        let businessRef = db
            .collection(businessesCollection)
            .document(businessId)
        
        db.runTransaction { transaction, errorPointer in
            do {
                let snapshot = try transaction.getDocument(businessRef)
                let currentCount = snapshot.data()?["favoriteCount"] as? Int ?? 0
                let newCount = max(0, currentCount + increment)
                
                transaction.updateData(
                    [
                        "favoriteCount": newCount,
                        "updatedAt": Timestamp(date: Date())
                    ],
                    forDocument: businessRef
                )
            } catch let error as NSError {
                errorPointer?.pointee = error
            }
            
            return nil
        } completion: { _, error in
            if let error {
                print("FavoriteCount konnte nicht aktualisiert werden: \(error.localizedDescription)")
            }
        }
    }
    
    func loadFavoritesFromFirestore() {
        guard let userId = Auth.auth().currentUser?.uid else {
            resetFavoritesLocally()
            return
        }
        
        db.collection(usersCollection)
            .document(userId)
            .collection(favoritesCollection)
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                DispatchQueue.main.async {
                    if let error {
                        print("Favoriten konnten nicht geladen werden: \(error.localizedDescription)")
                        return
                    }
                    
                    let loadedFavoriteIDs = Set(
                        snapshot?.documents.compactMap { document in
                            UUID(uuidString: document.documentID)
                        } ?? []
                    )
                    
                    self.favoriteIDs = loadedFavoriteIDs
                    self.rebuildDisplayedShops()
                }
            }
    }
    
    func startFavoritesListener() {
        stopFavoritesListener()
        
        guard let userId = Auth.auth().currentUser?.uid else {
            resetFavoritesLocally()
            return
        }
        
        favoritesListener = db
            .collection(usersCollection)
            .document(userId)
            .collection(favoritesCollection)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                
                DispatchQueue.main.async {
                    if let error {
                        print("Favoriten-Listener Fehler: \(error.localizedDescription)")
                        return
                    }
                    
                    let loadedFavoriteIDs = Set(
                        snapshot?.documents.compactMap { document in
                            UUID(uuidString: document.documentID)
                        } ?? []
                    )
                    
                    self.favoriteIDs = loadedFavoriteIDs
                    self.rebuildDisplayedShops()
                }
            }
    }
    
    func stopFavoritesListener() {
        favoritesListener?.remove()
        favoritesListener = nil
    }
    
    func resetFavoritesLocally() {
        favoriteIDs = []
        rebuildDisplayedShops()
    }
    
    func stopAllListeners() {
        stopFavoritesListener()
        stopPublicBusinessesListener()
        stopPublicOffersListener()
        stopStampProgressListener()
        stopUnreadNotificationsListener()
    }
}
