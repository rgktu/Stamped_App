import Foundation
import FirebaseFirestore
import FirebaseStorage

final class BusinessContentService {
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    // MARK: - Paths
    
    private func businessRef(_ businessId: String) -> DocumentReference {
        db.collection("businesses").document(businessId)
    }
    
    private func usersRef() -> CollectionReference {
        db.collection("users")
    }
    
    private func userStampProgressRef(userId: String, businessId: String) -> DocumentReference {
        db.collection("users")
            .document(userId)
            .collection("stampProgress")
            .document(businessId)
    }
    
    private func stampCardsRef(_ businessId: String) -> CollectionReference {
        businessRef(businessId).collection("stampCards")
    }
    
    private func customersRef(_ businessId: String) -> CollectionReference {
        businessRef(businessId).collection("customers")
    }
    
    // MARK: - Stamp Cards Listener
    
    func listenToStampCards(
        businessId: String?,
        onUpdate: @escaping ([StampCard]) -> Void,
        onError: @escaping (String) -> Void
    ) -> ListenerRegistration? {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            onError("Keine Business-ID für Stempelkarten gefunden.")
            return nil
        }
        
        return stampCardsRef(cleanBusinessId)
            .order(by: "createdAt", descending: false)
            .addSnapshotListener { snapshot, error in
                if let error {
                    onError(error.localizedDescription)
                    return
                }
                
                let cards = snapshot?.documents.compactMap { document in
                    self.stampCard(from: document)
                } ?? []
                
                let sortedCards = cards.sorted { $0.createdAt < $1.createdAt }
                
                if sortedCards.count <= 1 {
                    onUpdate(sortedCards)
                    return
                }
                
                let preferredCard =
                    sortedCards.first { $0.isActive && !$0.isDraft }
                    ??
                    sortedCards.first { !$0.isDraft }
                    ??
                    sortedCards.first
                
                guard let preferredCard else {
                    onUpdate([])
                    return
                }
                
                self.saveSingleStampCard(
                    businessId: cleanBusinessId,
                    card: preferredCard
                )
                
                onUpdate([preferredCard])
            }
    }
    
    // MARK: - Customers Listener
    
    func listenToCustomers(
        businessId: String?,
        onUpdate: @escaping ([BusinessCustomer]) -> Void,
        onError: @escaping (String) -> Void
    ) -> ListenerRegistration? {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            onError("Keine Business-ID für Kunden gefunden.")
            return nil
        }
        
        return customersRef(cleanBusinessId)
            .order(by: "joinedAt", descending: true)
            .addSnapshotListener { snapshot, error in
                if let error {
                    onError(error.localizedDescription)
                    return
                }
                
                let customers = snapshot?.documents.compactMap { document in
                    self.customer(from: document)
                } ?? []
                
                onUpdate(customers)
            }
    }
    
    // MARK: - Global Customer Lookup
    
    func findOrCreateBusinessCustomerFromGlobalCode(
        businessId: String?,
        rawCustomerCode: String,
        completion: @escaping (Result<BusinessCustomer, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cleanCustomerCode = normalizeCustomerCode(rawCustomerCode)
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        guard cleanCustomerCode.count >= 6 else {
            completion(.failure(BusinessContentServiceError.invalidCustomerCode))
            return
        }
        
        findExistingBusinessCustomer(
            businessId: cleanBusinessId,
            customerCode: cleanCustomerCode
        ) { [weak self] existingResult in
            guard let self else { return }
            
            switch existingResult {
            case .success(let existingCustomer):
                self.ensureExistingCustomerHasGlobalUserId(
                    businessId: cleanBusinessId,
                    customer: existingCustomer
                ) {
                    completion(.success(existingCustomer))
                }
                
            case .failure:
                self.findGlobalUserByCustomerCode(cleanCustomerCode) { globalResult in
                    switch globalResult {
                    case .success(let globalUserResult):
                        self.saveCustomerFromGlobalUser(
                            businessId: cleanBusinessId,
                            customer: globalUserResult.customer,
                            globalUserId: globalUserResult.userId
                        ) { saveResult in
                            switch saveResult {
                            case .success:
                                completion(.success(globalUserResult.customer))
                            case .failure(let error):
                                completion(.failure(error))
                            }
                        }
                        
                    case .failure(let error):
                        completion(.failure(error))
                    }
                }
            }
        }
    }
    
    private func findExistingBusinessCustomer(
        businessId: String,
        customerCode: String,
        completion: @escaping (Result<BusinessCustomer, Error>) -> Void
    ) {
        customersRef(businessId)
            .whereField("customerCode", isEqualTo: customerCode)
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let document = snapshot?.documents.first,
                      let customer = self.customer(from: document) else {
                    completion(.failure(BusinessContentServiceError.customerNotFound))
                    return
                }
                
                completion(.success(customer))
            }
    }
    
    private func findGlobalUserByCustomerCode(
        _ customerCode: String,
        completion: @escaping (Result<(userId: String, customer: BusinessCustomer), Error>) -> Void
    ) {
        usersRef()
            .whereField("customerCode", isEqualTo: customerCode)
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let document = snapshot?.documents.first else {
                    completion(.failure(BusinessContentServiceError.customerNotFound))
                    return
                }
                
                let data = document.data()
                
                let fullName = (data["fullName"] as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                let email = (data["email"] as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                let customer = BusinessCustomer(
                    id: UUID(),
                    name: fullName.isEmpty ? "Kunde" : fullName,
                    email: email,
                    customerCode: customerCode,
                    stampsCollected: 0,
                    rewardsRedeemed: 0,
                    lastVisitText: "Neu hinzugefügt",
                    joinedAt: Date()
                )
                
                completion(.success((userId: document.documentID, customer: customer)))
            }
    }
    
    private func ensureExistingCustomerHasGlobalUserId(
        businessId: String,
        customer: BusinessCustomer,
        completion: @escaping () -> Void
    ) {
        let customerCode = normalizeCustomerCode(customer.customerCode ?? "")
        
        guard !customerCode.isEmpty else {
            completion()
            return
        }
        
        let customerRef = customersRef(businessId).document(customer.id.uuidString)
        
        customerRef.getDocument { [weak self] snapshot, _ in
            guard let self else {
                completion()
                return
            }
            
            let existingGlobalUserId = (snapshot?.data()?["globalUserId"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            if !existingGlobalUserId.isEmpty {
                completion()
                return
            }
            
            self.usersRef()
                .whereField("customerCode", isEqualTo: customerCode)
                .limit(to: 1)
                .getDocuments { userSnapshot, _ in
                    guard let userDocument = userSnapshot?.documents.first else {
                        completion()
                        return
                    }
                    
                    customerRef.setData([
                        "globalUserId": userDocument.documentID,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], merge: true) { _ in
                        completion()
                    }
                }
        }
    }
    
    // MARK: - Stamp Card Image Upload
    
    private func uploadStampCardImagesIfNeeded(
        businessId: String,
        card: StampCard,
        completion: @escaping (Result<StampCard, Error>) -> Void
    ) {
        var updatedCard = card
        
        let group = DispatchGroup()
        var uploadError: Error?
        
        if let logoImageData = card.logoImageData {
            group.enter()
            
            let path = "businesses/\(businessId)/stampCards/\(card.id.uuidString)/logo.jpg"
            
            uploadImageData(
                logoImageData,
                path: path,
                contentType: "image/jpeg"
            ) { result in
                switch result {
                case .success(let url):
                    updatedCard.logoImageURL = url
                    updatedCard.logoImageStoragePath = path
                    
                case .failure(let error):
                    uploadError = error
                }
                
                group.leave()
            }
        }
        
        if let backgroundImageData = card.backgroundImageData {
            group.enter()
            
            let path = "businesses/\(businessId)/stampCards/\(card.id.uuidString)/background.jpg"
            
            uploadImageData(
                backgroundImageData,
                path: path,
                contentType: "image/jpeg"
            ) { result in
                switch result {
                case .success(let url):
                    updatedCard.backgroundImageURL = url
                    updatedCard.backgroundImageStoragePath = path
                    
                case .failure(let error):
                    uploadError = error
                }
                
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            if let uploadError {
                completion(.failure(uploadError))
            } else {
                completion(.success(updatedCard))
            }
        }
    }
    
    private func uploadImageData(
        _ data: Data,
        path: String,
        contentType: String,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        let ref = storage.reference().child(path)
        
        let metadata = StorageMetadata()
        metadata.contentType = contentType
        
        ref.putData(data, metadata: metadata) { _, error in
            if let error {
                completion(.failure(error))
                return
            }
            
            ref.downloadURL { url, urlError in
                if let urlError {
                    completion(.failure(urlError))
                    return
                }
                
                guard let urlString = url?.absoluteString else {
                    completion(.failure(BusinessContentServiceError.imageUploadFailed))
                    return
                }
                
                completion(.success(urlString))
            }
        }
    }
    
    // MARK: - Stamp Cards Write
    
    func saveStampCard(
        businessId: String?,
        card: StampCard,
        completion: ((Result<Void, Error>) -> Void)? = nil
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion?(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        uploadStampCardImagesIfNeeded(
            businessId: cleanBusinessId,
            card: card
        ) { uploadResult in
            switch uploadResult {
            case .failure(let error):
                completion?(.failure(error))
                
            case .success(let uploadedCard):
                self.stampCardsRef(cleanBusinessId)
                    .document(uploadedCard.id.uuidString)
                    .setData(self.stampCardData(uploadedCard), merge: true) { error in
                        if let error {
                            completion?(.failure(error))
                            return
                        }
                        
                        self.updateBusinessCounters(businessId: cleanBusinessId)
                        
                        if uploadedCard.isActive && !uploadedCard.isDraft {
                            self.syncActiveCardToAllUserProgresses(
                                businessId: cleanBusinessId,
                                activeCard: uploadedCard
                            )
                            
                            self.rebuildActiveUsersForStampCard(
                                businessId: cleanBusinessId,
                                activeCard: uploadedCard
                            )
                        }
                        
                        completion?(.success(()))
                    }
            }
        }
    }
    
    func saveSingleStampCard(
        businessId: String?,
        card: StampCard,
        completion: ((Result<Void, Error>) -> Void)? = nil
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion?(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        uploadStampCardImagesIfNeeded(
            businessId: cleanBusinessId,
            card: card
        ) { uploadResult in
            switch uploadResult {
            case .failure(let error):
                completion?(.failure(error))
                
            case .success(let uploadedCard):
                let collectionRef = self.stampCardsRef(cleanBusinessId)
                let cardRef = collectionRef.document(uploadedCard.id.uuidString)
                
                collectionRef.getDocuments { snapshot, error in
                    if let error {
                        completion?(.failure(error))
                        return
                    }
                    
                    let batch = self.db.batch()
                    
                    snapshot?.documents.forEach { document in
                        if document.documentID != uploadedCard.id.uuidString {
                            batch.deleteDocument(document.reference)
                        }
                    }
                    
                    var singleCard = uploadedCard
                    singleCard.isActive = true
                    singleCard.isDraft = false
                    
                    batch.setData(
                        self.stampCardData(singleCard),
                        forDocument: cardRef,
                        merge: true
                    )
                    
                    batch.setData(
                        [
                            "stampCardsCount": 1,
                            "updatedAt": FieldValue.serverTimestamp()
                        ],
                        forDocument: self.businessRef(cleanBusinessId),
                        merge: true
                    )
                    
                    batch.commit { error in
                        if let error {
                            completion?(.failure(error))
                            return
                        }
                        
                        self.updateBusinessCounters(businessId: cleanBusinessId)
                        
                        self.syncActiveCardToAllUserProgresses(
                            businessId: cleanBusinessId,
                            activeCard: singleCard
                        )
                        
                        self.rebuildActiveUsersForStampCard(
                            businessId: cleanBusinessId,
                            activeCard: singleCard
                        )
                        
                        completion?(.success(()))
                    }
                }
            }
        }
    }
    
    func deleteStampCard(
        businessId: String?,
        card: StampCard,
        completion: ((Result<Void, Error>) -> Void)? = nil
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion?(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        let businessDocumentRef = businessRef(cleanBusinessId)
        let cardDocumentRef = stampCardsRef(cleanBusinessId).document(card.id.uuidString)
        
        cardDocumentRef.delete { error in
            if let error {
                completion?(.failure(error))
                return
            }
            
            self.stampCardsRef(cleanBusinessId).getDocuments { snapshot, counterError in
                if let counterError {
                    completion?(.failure(counterError))
                    return
                }
                
                let remainingCards = snapshot?.documents ?? []
                
                let remainingActiveCards = remainingCards.filter { document in
                    let data = document.data()
                    let isActive = data["isActive"] as? Bool ?? false
                    let isDraft = data["isDraft"] as? Bool ?? false
                    return isActive && !isDraft
                }
                
                var businessUpdateData: [String: Any] = [
                    "stampCardsCount": remainingCards.count,
                    "updatedAt": FieldValue.serverTimestamp()
                ]
                
                if remainingActiveCards.isEmpty {
                    businessUpdateData["isPublished"] = false
                }
                
                businessDocumentRef.setData(
                    businessUpdateData,
                    merge: true
                ) { businessUpdateError in
                    if let businessUpdateError {
                        completion?(.failure(businessUpdateError))
                        return
                    }
                    
                    self.updateBusinessCounters(businessId: cleanBusinessId)
                    completion?(.success(()))
                }
            }
        }
    }
    
    // MARK: - Customers Write
    
    func saveCustomer(
        businessId: String?,
        customer: BusinessCustomer,
        completion: ((Result<Void, Error>) -> Void)? = nil
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion?(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        customersRef(cleanBusinessId)
            .document(customer.id.uuidString)
            .setData(customerData(customer), merge: true) { error in
                if let error {
                    completion?(.failure(error))
                } else {
                    self.updateBusinessCounters(businessId: cleanBusinessId)
                    completion?(.success(()))
                }
            }
    }
    
    private func saveCustomerFromGlobalUser(
        businessId: String,
        customer: BusinessCustomer,
        globalUserId: String,
        completion: ((Result<Void, Error>) -> Void)? = nil
    ) {
        var data = customerData(customer)
        data["globalUserId"] = globalUserId
        
        customersRef(businessId)
            .document(customer.id.uuidString)
            .setData(data, merge: true) { error in
                if let error {
                    completion?(.failure(error))
                    return
                }
                
                self.fetchActiveCard(businessId: businessId) { activeCard in
                    if let activeCard {
                        self.createOrUpdateUserStampProgress(
                            userId: globalUserId,
                            businessId: businessId,
                            customer: customer,
                            activeCard: activeCard
                        )
                        
                        self.rebuildActiveUsersForStampCard(
                            businessId: businessId,
                            activeCard: activeCard
                        )
                    }
                    
                    self.updateBusinessCounters(businessId: businessId)
                    completion?(.success(()))
                }
            }
    }
    
    func deleteCustomer(
        businessId: String?,
        customer: BusinessCustomer,
        completion: ((Result<Void, Error>) -> Void)? = nil
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion?(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        customersRef(cleanBusinessId)
            .document(customer.id.uuidString)
            .delete { error in
                if let error {
                    completion?(.failure(error))
                } else {
                    self.updateBusinessCounters(businessId: cleanBusinessId)
                    completion?(.success(()))
                }
            }
    }
    
    // MARK: - Scanner Transaction: Add Stamp
    
    func addStampTransaction(
        businessId: String?,
        customerId: UUID,
        activeCard: StampCard,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        resolveGlobalUserIdForBusinessCustomer(
            businessId: cleanBusinessId,
            customerId: customerId
        ) { [weak self] resolvedResult in
            guard let self else { return }
            
            switch resolvedResult {
            case .success(let resolvedGlobalUserId):
                self.runAddStampTransaction(
                    businessId: cleanBusinessId,
                    customerId: customerId,
                    globalUserId: resolvedGlobalUserId,
                    activeCard: activeCard,
                    completion: completion
                )
                
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    private func runAddStampTransaction(
        businessId: String,
        customerId: UUID,
        globalUserId: String?,
        activeCard: StampCard,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let customerRef = customersRef(businessId).document(customerId.uuidString)
        let cardRef = stampCardsRef(businessId).document(activeCard.id.uuidString)
        let businessDocumentRef = businessRef(businessId)
        let stampsToAdd = max(1, activeCard.stampsPerPurchase)
        
        db.runTransaction { transaction, errorPointer in
            do {
                let customerSnapshot = try transaction.getDocument(customerRef)
                let cardSnapshot = try transaction.getDocument(cardRef)
                let businessSnapshot = try transaction.getDocument(businessDocumentRef)
                
                guard customerSnapshot.exists else {
                    errorPointer?.pointee = BusinessContentServiceError.customerNotFound as NSError
                    return nil
                }
                
                guard cardSnapshot.exists else {
                    errorPointer?.pointee = BusinessContentServiceError.stampCardNotFound as NSError
                    return nil
                }
                
                let customerData = customerSnapshot.data() ?? [:]
                let businessData = businessSnapshot.data() ?? [:]
                let cardData = cardSnapshot.data() ?? [:]
                
                let currentStamps = customerData["stampsCollected"] as? Int ?? 0
                let currentRewardsRedeemed = customerData["rewardsRedeemed"] as? Int ?? 0
                let currentCardActiveUsers = cardData["activeUsers"] as? Int ?? 0
                let requiredStamps = max(1, activeCard.requiredStamps)
                
                let newStamps = currentStamps + stampsToAdd
                
                let wasActiveBefore = self.countsAsActiveStampCardUser(
                    stampsCollected: currentStamps,
                    rewardsRedeemed: currentRewardsRedeemed,
                    requiredStamps: requiredStamps
                )
                
                let isActiveAfter = self.countsAsActiveStampCardUser(
                    stampsCollected: newStamps,
                    rewardsRedeemed: currentRewardsRedeemed,
                    requiredStamps: requiredStamps
                )
                
                transaction.setData([
                    "stampsCollected": newStamps,
                    "rewardsRedeemed": currentRewardsRedeemed,

                    "lastVisitText": "Gerade eben",

                    "lastVisitAt": FieldValue.serverTimestamp(),
                    "lastActivityAt": FieldValue.serverTimestamp(),

                    "inactiveSegment": "active",

                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: customerRef, merge: true)
                
                let activeUserDifference: Int
                
                if !wasActiveBefore && isActiveAfter {
                    activeUserDifference = 1
                } else if wasActiveBefore && !isActiveAfter {
                    activeUserDifference = -1
                } else {
                    activeUserDifference = 0
                }
                
                if activeUserDifference != 0 {
                    transaction.setData([
                        "activeUsers": max(0, currentCardActiveUsers + activeUserDifference),
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: cardRef, merge: true)
                }
                
                transaction.setData([
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: businessDocumentRef, merge: true)
                
                if let globalUserId,
                   !globalUserId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let progressRef = self.userStampProgressRef(
                        userId: globalUserId,
                        businessId: businessId
                    )
                    
                    transaction.setData(
                        self.userStampProgressData(
                            businessId: businessId,
                            businessData: businessData,
                            activeCard: activeCard,
                            stampsCollected: newStamps,
                            rewardsRedeemed: currentRewardsRedeemed
                        ),
                        forDocument: progressRef,
                        merge: true
                    )
                }
                
                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        } completion: { _, error in
            if let error {
                completion(.failure(error))
            } else {
                self.rebuildActiveUsersForStampCard(
                    businessId: businessId,
                    activeCard: activeCard
                )
                
                completion(.success(()))
            }
        }
    }
    
    // MARK: - Scanner Transaction: Redeem Reward
    
    func redeemRewardTransaction(
        businessId: String?,
        customerId: UUID,
        activeCard: StampCard,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        resolveGlobalUserIdForBusinessCustomer(
            businessId: cleanBusinessId,
            customerId: customerId
        ) { [weak self] resolvedResult in
            guard let self else { return }
            
            switch resolvedResult {
            case .success(let resolvedGlobalUserId):
                self.runRedeemRewardTransaction(
                    businessId: cleanBusinessId,
                    customerId: customerId,
                    globalUserId: resolvedGlobalUserId,
                    activeCard: activeCard,
                    completion: completion
                )
                
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    private func runRedeemRewardTransaction(
        businessId: String,
        customerId: UUID,
        globalUserId: String?,
        activeCard: StampCard,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let customerRef = customersRef(businessId).document(customerId.uuidString)
        let cardRef = stampCardsRef(businessId).document(activeCard.id.uuidString)
        let businessDocumentRef = businessRef(businessId)
        let requiredStamps = max(1, activeCard.requiredStamps)
        
        db.runTransaction { transaction, errorPointer in
            do {
                let customerSnapshot = try transaction.getDocument(customerRef)
                let cardSnapshot = try transaction.getDocument(cardRef)
                let businessSnapshot = try transaction.getDocument(businessDocumentRef)
                
                guard customerSnapshot.exists else {
                    errorPointer?.pointee = BusinessContentServiceError.customerNotFound as NSError
                    return nil
                }
                
                guard cardSnapshot.exists else {
                    errorPointer?.pointee = BusinessContentServiceError.stampCardNotFound as NSError
                    return nil
                }
                
                let customerData = customerSnapshot.data() ?? [:]
                let businessData = businessSnapshot.data() ?? [:]
                let cardData = cardSnapshot.data() ?? [:]
                
                let stampsCollected = customerData["stampsCollected"] as? Int ?? 0
                let rewardsRedeemed = customerData["rewardsRedeemed"] as? Int ?? 0
                let cardRewardsRedeemed = cardData["rewardsRedeemed"] as? Int ?? 0
                let currentCardActiveUsers = cardData["activeUsers"] as? Int ?? 0
                
                let earnedRewards = stampsCollected / requiredStamps
                let availableRewards = max(earnedRewards - rewardsRedeemed, 0)
                
                guard availableRewards > 0 else {
                    errorPointer?.pointee = BusinessContentServiceError.noRewardAvailable as NSError
                    return nil
                }
                
                let newRewardsRedeemed = rewardsRedeemed + 1
                
                let wasActiveBefore = self.countsAsActiveStampCardUser(
                    stampsCollected: stampsCollected,
                    rewardsRedeemed: rewardsRedeemed,
                    requiredStamps: requiredStamps
                )
                
                let isActiveAfter = self.countsAsActiveStampCardUser(
                    stampsCollected: stampsCollected,
                    rewardsRedeemed: newRewardsRedeemed,
                    requiredStamps: requiredStamps
                )
                
                transaction.setData([
                    "stampsCollected": stampsCollected,
                    "rewardsRedeemed": newRewardsRedeemed,

                    "lastVisitText": "Gerade eben",

                    "lastVisitAt": FieldValue.serverTimestamp(),
                    "lastActivityAt": FieldValue.serverTimestamp(),

                    "inactiveSegment": "active",

                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: customerRef, merge: true)
                
                transaction.setData([
                    "rewardsRedeemed": cardRewardsRedeemed + 1,
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: cardRef, merge: true)
                
                let activeUserDifference: Int
                
                if !wasActiveBefore && isActiveAfter {
                    activeUserDifference = 1
                } else if wasActiveBefore && !isActiveAfter {
                    activeUserDifference = -1
                } else {
                    activeUserDifference = 0
                }
                
                if activeUserDifference != 0 {
                    transaction.setData([
                        "activeUsers": max(0, currentCardActiveUsers + activeUserDifference),
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: cardRef, merge: true)
                }
                
                transaction.setData([
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: businessDocumentRef, merge: true)
                
                if let globalUserId,
                   !globalUserId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let progressRef = self.userStampProgressRef(
                        userId: globalUserId,
                        businessId: businessId
                    )
                    
                    transaction.setData(
                        self.userStampProgressData(
                            businessId: businessId,
                            businessData: businessData,
                            activeCard: activeCard,
                            stampsCollected: stampsCollected,
                            rewardsRedeemed: newRewardsRedeemed
                        ),
                        forDocument: progressRef,
                        merge: true
                    )
                }
                
                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        } completion: { _, error in
            if let error {
                completion(.failure(error))
            } else {
                self.rebuildActiveUsersForStampCard(
                    businessId: businessId,
                    activeCard: activeCard
                )
                
                completion(.success(()))
            }
        }
    }
    // MARK: - Reward QR
    
    func redeemRewardFromPayload(
        businessId: String?,
        rewardPayload: String,
        activeCard: StampCard,
        completion: @escaping (Result<BusinessCustomer, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let parsed = parseRewardPayload(rewardPayload)
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        guard parsed.businessId == cleanBusinessId else {
            completion(.failure(BusinessContentServiceError.invalidRewardCode))
            return
        }
        
        guard !parsed.customerCode.isEmpty else {
            completion(.failure(BusinessContentServiceError.invalidRewardCode))
            return
        }
        
        findOrCreateBusinessCustomerFromGlobalCode(
            businessId: cleanBusinessId,
            rawCustomerCode: parsed.customerCode
        ) { [weak self] result in
            guard let self else { return }
            
            switch result {
            case .success(let customer):
                self.redeemRewardTransaction(
                    businessId: cleanBusinessId,
                    customerId: customer.id,
                    activeCard: activeCard
                ) { redeemResult in
                    switch redeemResult {
                    case .success:
                        completion(.success(customer))
                    case .failure(let error):
                        completion(.failure(error))
                    }
                }
                
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    private func parseRewardPayload(_ rawValue: String) -> (businessId: String, customerCode: String) {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmed.uppercased().hasPrefix("STAMPED-REWARD|") {
            let parts = trimmed.components(separatedBy: "|")
            
            var businessId = ""
            var customerCode = ""
            
            for part in parts {
                if part.hasPrefix("businessId=") {
                    businessId = part.replacingOccurrences(of: "businessId=", with: "")
                }
                
                if part.hasPrefix("customerCode=") {
                    customerCode = normalizeCustomerCode(
                        part.replacingOccurrences(of: "customerCode=", with: "")
                    )
                }
            }
            
            return (businessId, customerCode)
        }
        
        return ("", "")
    }
    
    // MARK: - Resolve Customer User
    
    private func resolveGlobalUserIdForBusinessCustomer(
        businessId: String,
        customerId: UUID,
        completion: @escaping (Result<String?, Error>) -> Void
    ) {
        let customerRef = customersRef(businessId).document(customerId.uuidString)
        
        customerRef.getDocument { [weak self] snapshot, error in
            guard let self else { return }
            
            if let error {
                completion(.failure(error))
                return
            }
            
            guard let data = snapshot?.data() else {
                completion(.failure(BusinessContentServiceError.customerNotFound))
                return
            }
            
            let existingGlobalUserId = (data["globalUserId"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            if !existingGlobalUserId.isEmpty {
                completion(.success(existingGlobalUserId))
                return
            }
            
            let customerCode = self.normalizeCustomerCode(data["customerCode"] as? String ?? "")
            
            guard !customerCode.isEmpty else {
                completion(.success(nil))
                return
            }
            
            self.usersRef()
                .whereField("customerCode", isEqualTo: customerCode)
                .limit(to: 1)
                .getDocuments { userSnapshot, userLookupError in
                    if let userLookupError {
                        completion(.failure(userLookupError))
                        return
                    }
                    
                    guard let userDocument = userSnapshot?.documents.first else {
                        completion(.success(nil))
                        return
                    }
                    
                    let userId = userDocument.documentID
                    
                    customerRef.setData([
                        "globalUserId": userId,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], merge: true) { _ in
                        completion(.success(userId))
                    }
                }
        }
    }
    
    // MARK: - User Stamp Progress
    
    private func createOrUpdateUserStampProgress(
        userId: String,
        businessId: String,
        customer: BusinessCustomer,
        activeCard: StampCard
    ) {
        businessRef(businessId).getDocument { [weak self] snapshot, _ in
            guard let self else { return }
            
            let businessData = snapshot?.data() ?? [:]
            
            self.userStampProgressRef(userId: userId, businessId: businessId)
                .setData(
                    self.userStampProgressData(
                        businessId: businessId,
                        businessData: businessData,
                        activeCard: activeCard,
                        stampsCollected: customer.stampsCollected,
                        rewardsRedeemed: customer.rewardsRedeemed
                    ),
                    merge: true
                )
        }
    }
    
    private func syncActiveCardToAllUserProgresses(
        businessId: String,
        activeCard: StampCard
    ) {
        businessRef(businessId).getDocument { [weak self] businessSnapshot, _ in
            guard let self else { return }
            
            let businessData = businessSnapshot?.data() ?? [:]
            
            self.customersRef(businessId).getDocuments { customersSnapshot, _ in
                guard let documents = customersSnapshot?.documents else { return }
                
                for document in documents {
                    let data = document.data()
                    
                    let globalUserId = (data["globalUserId"] as? String ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    guard !globalUserId.isEmpty else { continue }
                    
                    let stampsCollected = data["stampsCollected"] as? Int ?? 0
                    let rewardsRedeemed = data["rewardsRedeemed"] as? Int ?? 0
                    
                    self.userStampProgressRef(userId: globalUserId, businessId: businessId)
                        .setData(
                            self.userStampProgressData(
                                businessId: businessId,
                                businessData: businessData,
                                activeCard: activeCard,
                                stampsCollected: stampsCollected,
                                rewardsRedeemed: rewardsRedeemed
                            ),
                            merge: true
                        )
                }
            }
        }
    }
    
    private func userStampProgressData(
        businessId: String,
        businessData: [String: Any],
        activeCard: StampCard,
        stampsCollected: Int,
        rewardsRedeemed: Int
    ) -> [String: Any] {
        let businessName = businessData["businessName"] as? String ?? "Geschäft"
        let category = businessData["category"] as? String ?? "Geschäft"
        let address = businessData["address"] as? String ?? ""
        let requiredStamps = max(1, activeCard.requiredStamps)
        
        let earnedRewards = stampsCollected / requiredStamps
        let availableRewards = max(earnedRewards - rewardsRedeemed, 0)
        let progressStamps = progressStampsForDisplay(
            stampsCollected: stampsCollected,
            rewardsRedeemed: rewardsRedeemed,
            requiredStamps: requiredStamps
        )
        
        return [
            "businessId": businessId,
            "businessName": businessName,
            "category": category,
            "address": address,
            "stampsCollected": stampsCollected,
            "currentStamps": progressStamps,
            "requiredStamps": requiredStamps,
            "totalStamps": requiredStamps,
            "stampsPerPurchase": max(1, activeCard.stampsPerPurchase),
            "rewardText": activeCard.rewardText,
            "rewardDescription": "Sammle \(requiredStamps) Stempel",
            "rewardsRedeemed": rewardsRedeemed,
            "availableRewards": availableRewards,
            "updatedAt": FieldValue.serverTimestamp()
        ]
    }
    
    private func progressStampsForDisplay(
        stampsCollected: Int,
        rewardsRedeemed: Int,
        requiredStamps: Int
    ) -> Int {
        let safeRequired = max(1, requiredStamps)
        let usedStamps = max(0, rewardsRedeemed) * safeRequired
        let remainingStamps = max(0, stampsCollected - usedStamps)
        let rest = remainingStamps % safeRequired
        
        let availableRewards = max((stampsCollected / safeRequired) - rewardsRedeemed, 0)
        
        if stampsCollected > 0 && rest == 0 && availableRewards > 0 {
            return safeRequired
        }
        
        return rest
    }
    
    private func fetchActiveCard(
        businessId: String,
        completion: @escaping (StampCard?) -> Void
    ) {
        stampCardsRef(businessId)
            .whereField("isActive", isEqualTo: true)
            .whereField("isDraft", isEqualTo: false)
            .limit(to: 1)
            .getDocuments { snapshot, _ in
                guard let document = snapshot?.documents.first else {
                    completion(nil)
                    return
                }
                
                completion(self.stampCard(from: document))
            }
    }
    
    // MARK: - Active Stamp Card Users
    
    private func currentProgressStamps(
        stampsCollected: Int,
        rewardsRedeemed: Int,
        requiredStamps: Int
    ) -> Int {
        let safeRequired = max(1, requiredStamps)
        let usedStamps = max(0, rewardsRedeemed) * safeRequired
        let remainingStamps = max(0, stampsCollected - usedStamps)
        
        return remainingStamps % safeRequired
    }
    
    private func countsAsActiveStampCardUser(
        stampsCollected: Int,
        rewardsRedeemed: Int,
        requiredStamps: Int
    ) -> Bool {
        let progress = currentProgressStamps(
            stampsCollected: stampsCollected,
            rewardsRedeemed: rewardsRedeemed,
            requiredStamps: requiredStamps
        )
        
        return progress > 0
    }
    
    func rebuildActiveUsersForStampCard(
        businessId: String?,
        activeCard: StampCard,
        completion: ((Result<Int, Error>) -> Void)? = nil
    ) {
        let cleanBusinessId = businessId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion?(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        customersRef(cleanBusinessId).getDocuments { snapshot, error in
            if let error {
                completion?(.failure(error))
                return
            }
            
            let documents = snapshot?.documents ?? []
            let requiredStamps = max(1, activeCard.requiredStamps)
            
            let activeCount = documents.filter { document in
                let data = document.data()
                let stampsCollected = data["stampsCollected"] as? Int ?? 0
                let rewardsRedeemed = data["rewardsRedeemed"] as? Int ?? 0
                
                return self.countsAsActiveStampCardUser(
                    stampsCollected: stampsCollected,
                    rewardsRedeemed: rewardsRedeemed,
                    requiredStamps: requiredStamps
                )
            }.count
            
            self.stampCardsRef(cleanBusinessId)
                .document(activeCard.id.uuidString)
                .setData([
                    "activeUsers": activeCount,
                    "updatedAt": FieldValue.serverTimestamp()
                ], merge: true) { updateError in
                    if let updateError {
                        completion?(.failure(updateError))
                    } else {
                        completion?(.success(activeCount))
                    }
                }
        }
    }
    
    // MARK: - Counters
    
    private func updateBusinessCounters(businessId: String) {
        Task {
            do {
                let customersSnapshot = try await customersRef(businessId).getDocuments()
                let cardsSnapshot = try await stampCardsRef(businessId).getDocuments()
                
                try await businessRef(businessId).setData([
                    "customersCount": customersSnapshot.documents.count,
                    "stampCardsCount": cardsSnapshot.documents.count,
                    "updatedAt": FieldValue.serverTimestamp()
                ], merge: true)
            } catch {
                print("Counter update failed: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Customer Segments

    private func inactiveSegment(
        lastActivityAt: Date?
    ) -> String {
        guard let lastActivityAt else {
            return "lostCustomer"
        }
        
        let calendar = Calendar.current
        let startOfLastActivity = calendar.startOfDay(for: lastActivityAt)
        let startOfToday = calendar.startOfDay(for: Date())
        
        let days = calendar.dateComponents(
            [.day],
            from: startOfLastActivity,
            to: startOfToday
        ).day ?? 0
        
        if days >= 60 {
            return "lostCustomer"
        }
        
        if days >= 28 {
            return "inactive28"
        }
        
        if days >= 14 {
            return "inactive14"
        }
        
        return "active"
    }

    func refreshCustomerSegments(
        businessId: String?,
        completion: ((Result<Void, Error>) -> Void)? = nil
    ) {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion?(.failure(BusinessContentServiceError.missingBusinessId))
            return
        }
        
        customersRef(cleanBusinessId).getDocuments { snapshot, error in
            if let error {
                completion?(.failure(error))
                return
            }
            
            let documents = snapshot?.documents ?? []
            let batch = self.db.batch()
            
            for document in documents {
                let data = document.data()
                
                let lastActivityTimestamp =
                    data["lastActivityAt"] as? Timestamp ??
                    data["lastVisitAt"] as? Timestamp
                
                let segment = self.inactiveSegment(
                    lastActivityAt: lastActivityTimestamp?.dateValue()
                )
                
                batch.setData([
                    "inactiveSegment": segment,
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: document.reference, merge: true)
            }
            
            batch.commit { commitError in
                if let commitError {
                    completion?(.failure(commitError))
                } else {
                    completion?(.success(()))
                }
            }
        }
    }
    
    // MARK: - Mapping
    
    private func stampCardData(_ card: StampCard) -> [String: Any] {
        var data: [String: Any] = [
            "id": card.id.uuidString,
            "title": card.title,
            "rewardText": card.rewardText,
            "stampsPerPurchase": max(1, card.stampsPerPurchase),
            "requiredStamps": max(1, card.requiredStamps),
            "activeUsers": card.activeUsers,
            "rewardsRedeemed": card.rewardsRedeemed,
            "isActive": card.isActive,
            "isDraft": card.isDraft,
            "stampShape": card.stampShape.rawValue,
            "cardMaterial": card.cardMaterial.rawValue,
            "stampColorHex": card.stampColorHex,
            "roundness": card.roundness,
            "inkDensity": card.inkDensity,
            "selectedVisualMaterialKey": card.selectedVisualMaterialKey,
            "customMaterialHex": card.customMaterialHex,
            "createdAt": Timestamp(date: card.createdAt),
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        if let logoImageURL = card.logoImageURL,
           !logoImageURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            data["logoImageURL"] = logoImageURL
        } else {
            data["logoImageURL"] = FieldValue.delete()
        }
        
        if let backgroundImageURL = card.backgroundImageURL,
           !backgroundImageURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            data["backgroundImageURL"] = backgroundImageURL
        } else {
            data["backgroundImageURL"] = FieldValue.delete()
        }
        
        if let logoImageStoragePath = card.logoImageStoragePath,
           !logoImageStoragePath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            data["logoImageStoragePath"] = logoImageStoragePath
        } else {
            data["logoImageStoragePath"] = FieldValue.delete()
        }
        
        if let backgroundImageStoragePath = card.backgroundImageStoragePath,
           !backgroundImageStoragePath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            data["backgroundImageStoragePath"] = backgroundImageStoragePath
        } else {
            data["backgroundImageStoragePath"] = FieldValue.delete()
        }
        
        return data
    }
    
    private func customerData(_ customer: BusinessCustomer) -> [String: Any] {

        let now = Timestamp(date: Date())

        return [
            "id": customer.id.uuidString,
            "name": customer.name,
            "email": customer.email,
            "customerCode": normalizeCustomerCode(customer.customerCode ?? ""),
            "stampsCollected": customer.stampsCollected,
            "rewardsRedeemed": customer.rewardsRedeemed,
            "lastVisitText": customer.lastVisitText,

            // AKTIVITÄT
            "lastVisitAt": now,
            "lastActivityAt": now,
            "inactiveSegment": "active",
            "pushEnabled": true,
            "autoCampaignsEnabled": true,

            "joinedAt": Timestamp(date: customer.joinedAt),
            "updatedAt": FieldValue.serverTimestamp()
        ]
    }
    
    private func stampCard(from document: QueryDocumentSnapshot) -> StampCard? {
        let data = document.data()
        
        let id = UUID(uuidString: data["id"] as? String ?? document.documentID) ?? UUID()
        let stampShape = StampShape(rawValue: data["stampShape"] as? String ?? "") ?? .coffee
        let cardMaterial = StampCardMaterial(rawValue: data["cardMaterial"] as? String ?? "") ?? .kraft
        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        
        return StampCard(
            id: id,
            title: data["title"] as? String ?? "Stempelkarte",
            rewardText: data["rewardText"] as? String ?? "Belohnung",
            stampsPerPurchase: data["stampsPerPurchase"] as? Int ?? 1,
            requiredStamps: data["requiredStamps"] as? Int ?? 10,
            activeUsers: data["activeUsers"] as? Int ?? 0,
            rewardsRedeemed: data["rewardsRedeemed"] as? Int ?? 0,
            isActive: data["isActive"] as? Bool ?? true,
            isDraft: data["isDraft"] as? Bool ?? false,
            stampShape: stampShape,
            cardMaterial: cardMaterial,
            createdAt: createdAt,
            logoImageData: nil,
            backgroundImageData: nil,
            logoImageURL: data["logoImageURL"] as? String,
            backgroundImageURL: data["backgroundImageURL"] as? String,
            logoImageStoragePath: data["logoImageStoragePath"] as? String,
            backgroundImageStoragePath: data["backgroundImageStoragePath"] as? String,
            stampColorHex: data["stampColorHex"] as? String ?? "#8B5E3C",
            roundness: data["roundness"] as? Double ?? 0.70,
            inkDensity: data["inkDensity"] as? Double ?? 0.85,
            selectedVisualMaterialKey: data["selectedVisualMaterialKey"] as? String ?? "customColor",
            customMaterialHex: data["customMaterialHex"] as? String ?? "#C8A27A"
        )
    }
    
    private func customer(from document: QueryDocumentSnapshot) -> BusinessCustomer? {
        let data = document.data()
        
        let id = UUID(uuidString: data["id"] as? String ?? document.documentID) ?? UUID()
        let joinedAt = (data["joinedAt"] as? Timestamp)?.dateValue() ?? Date()
        
        return BusinessCustomer(
            id: id,
            name: data["name"] as? String ?? "Kunde",
            email: data["email"] as? String ?? "",
            customerCode: normalizeCustomerCode(data["customerCode"] as? String ?? ""),
            stampsCollected: data["stampsCollected"] as? Int ?? 0,
            rewardsRedeemed: data["rewardsRedeemed"] as? Int ?? 0,
            lastVisitText: data["lastVisitText"] as? String ?? "Unbekannt",
            joinedAt: joinedAt
        )
    }
    
    private func normalizeCustomerCode(_ rawValue: String) -> String {
        rawValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .filter { $0.isNumber }
    }
}

// MARK: - Errors

enum BusinessContentServiceError: LocalizedError {
    case missingBusinessId
    case invalidCustomerCode
    case invalidRewardCode
    case customerNotFound
    case stampCardNotFound
    case noRewardAvailable
    case imageUploadFailed
    
    var errorDescription: String? {
        switch self {
        case .missingBusinessId:
            return "Keine Business-ID gefunden."
        case .invalidCustomerCode:
            return "Diese Kunden-ID ist ungültig."
        case .invalidRewardCode:
            return "Dieser Gewinn-QR-Code ist ungültig oder gehört nicht zu diesem Geschäft."
        case .customerNotFound:
            return "Dieser Kunde wurde nicht gefunden."
        case .stampCardNotFound:
            return "Die aktive Stempelkarte wurde nicht gefunden."
        case .noRewardAvailable:
            return "Dieser Kunde hat aktuell keine verfügbare Belohnung."
        case .imageUploadFailed:
            return "Das Stempelkarten-Bild wurde hochgeladen, aber der Link konnte nicht erstellt werden."
        }
    }
}
