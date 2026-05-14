import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage

final class BusinessService {
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    // MARK: - Business laden
    
    func fetchBusiness(
        businessId: String,
        completion: @escaping (Result<[String: Any], Error>) -> Void
    ) {
        let cleanBusinessId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessServiceError.missingBusinessId))
            return
        }
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .getDocument { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let snapshot,
                      snapshot.exists,
                      let data = snapshot.data() else {
                    completion(.failure(BusinessServiceError.businessNotFound))
                    return
                }
                
                completion(.success(data))
            }
    }
    
    // MARK: - Business veröffentlichen / offline nehmen
    
    func updateBusinessPublished(
        businessId: String?,
        shouldPublish: Bool,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessServiceError.missingBusinessId))
            return
        }
        
        let businessRef = db.collection("businesses").document(cleanBusinessId)
        
        businessRef.getDocument { snapshot, error in
            if let error {
                completion(.failure(error))
                return
            }
            
            guard let snapshot,
                  snapshot.exists,
                  let data = snapshot.data() else {
                completion(.failure(BusinessServiceError.businessNotFound))
                return
            }
            
            if !shouldPublish {
                businessRef.updateData([
                    "isPublished": false,
                    "updatedAt": FieldValue.serverTimestamp()
                ]) { updateError in
                    if let updateError {
                        completion(.failure(updateError))
                    } else {
                        completion(.success(()))
                    }
                }
                return
            }
            
            let verificationStatus = (data["verificationStatus"] as? String ?? "pending")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            
            let subscriptionStatus = (data["subscriptionStatus"] as? String ?? "inactive")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            
            let selectedPlan = (data["selectedPlan"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            let isSubscriptionActive = data["isSubscriptionActive"] as? Bool ?? false
            let isSuspended = data["isSuspended"] as? Bool ?? false
            
            let businessName = (data["businessName"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            let category = (data["category"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            let address = (data["address"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard verificationStatus == "approved" else {
                completion(.failure(BusinessServiceError.businessNotApproved))
                return
            }
            
            guard isSubscriptionActive && subscriptionStatus == "active" else {
                completion(.failure(BusinessServiceError.subscriptionNotActive))
                return
            }
            
            guard !isSuspended else {
                completion(.failure(BusinessServiceError.businessSuspended))
                return
            }
            
            guard !businessName.isEmpty, !category.isEmpty, !address.isEmpty else {
                completion(.failure(BusinessServiceError.missingRequiredBusinessProfileData))
                return
            }
            
            if selectedPlan == SubscriptionPlan.trial.rawValue {
                let trialEndsAt = (data["trialEndsAt"] as? Timestamp)?.dateValue()
                
                guard let trialEndsAt else {
                    completion(.failure(BusinessServiceError.trialNotActive))
                    return
                }
                
                guard Date() < trialEndsAt else {
                    businessRef.updateData([
                        "isPublished": false,
                        "isSubscriptionActive": false,
                        "subscriptionStatus": "inactive",
                        "updatedAt": FieldValue.serverTimestamp()
                    ]) { _ in
                        completion(.failure(BusinessServiceError.trialExpired))
                    }
                    return
                }
            }
            
            self.hasActiveStampCard(businessId: cleanBusinessId) { result in
                switch result {
                case .failure(let error):
                    completion(.failure(error))
                    
                case .success(let hasActiveCard):
                    guard hasActiveCard else {
                        completion(.failure(BusinessServiceError.missingActiveStampCard))
                        return
                    }
                    
                    businessRef.updateData([
                        "isPublished": true,
                        "updatedAt": FieldValue.serverTimestamp()
                    ]) { updateError in
                        if let updateError {
                            completion(.failure(updateError))
                        } else {
                            completion(.success(()))
                        }
                    }
                }
            }
        }
    }
    private func hasActiveStampCard(
        businessId: String,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        db.collection("businesses")
            .document(businessId)
            .collection("stampCards")
            .whereField("isActive", isEqualTo: true)
            .whereField("isDraft", isEqualTo: false)
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                completion(.success(!(snapshot?.documents.isEmpty ?? true)))
            }
    }
    
    // MARK: - Subscription ändern
    
    func updateSubscriptionPlan(
        businessId: String?,
        selectedPlan: SubscriptionPlan,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessServiceError.missingBusinessId))
            return
        }
        
        let isTrial = selectedPlan == .trial
        let now = FieldValue.serverTimestamp()
        
        var data: [String: Any] = [
            "selectedPlan": selectedPlan.rawValue,
            "updatedAt": now
        ]
        
        if isTrial {
            data["subscriptionStatus"] = "active"
            data["isSubscriptionActive"] = true
            data["trialDays"] = 30
            
            let trialStartedAt = Timestamp(date: Date())
            let trialEndsAtDate = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
            let trialEndsAt = Timestamp(date: trialEndsAtDate)
            
            data["trialStartedAt"] = trialStartedAt
            data["trialEndsAt"] = trialEndsAt
        } else {
            data["subscriptionStatus"] = "active"
            data["isSubscriptionActive"] = true
            data["trialDays"] = 0
            data["trialStartedAt"] = FieldValue.delete()
            data["trialEndsAt"] = FieldValue.delete()
        }
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .setData(data, merge: true) { error in
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
    }
    
    // MARK: - Zahlungsmethode ändern
    
    func updatePaymentMethod(
        businessId: String?,
        accountHolder: String,
        iban: String,
        bic: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let cleanHolder = accountHolder.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanIban = iban
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        let cleanBic = bic
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessServiceError.missingBusinessId))
            return
        }
        
        let hasPayment = !cleanHolder.isEmpty && cleanIban.count >= 12
        
        var data: [String: Any] = [
            "accountHolder": cleanHolder,
            "iban": cleanIban,
            "bic": cleanBic,
            "paymentStatus": hasPayment ? "dummy_active" : "payment_required",
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        if hasPayment {
            data["isSubscriptionActive"] = true
            data["subscriptionStatus"] = "active"
        } else {
            data["isSubscriptionActive"] = false
            data["subscriptionStatus"] = "paymentRequired"
            data["isPublished"] = false
        }
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .setData(data, merge: true) { error in
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
    }
    
    func removePaymentMethod(
        businessId: String?,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        updatePaymentMethod(
            businessId: businessId,
            accountHolder: "",
            iban: "",
            bic: "",
            completion: completion
        )
    }
    
    // MARK: - Business erstellen / neu einreichen
    
    func createBusinessFromOnboarding(
        businessName: String,
        category: String,
        address: String,
        legalForm: String,
        vatId: String,
        taxNumber: String,
        accountHolder: String,
        iban: String,
        bic: String,
        selectedPlan: SubscriptionPlan,
        documentFileName: String,
        documentData: Data,
        documentContentType: String,
        previousBusinessId: String? = nil,
        completion: @escaping (Result<String, Error>) -> Void
        
    ) {
        guard let user = Auth.auth().currentUser else {
            completion(.failure(BusinessServiceError.noCurrentUser))
            return
        }
        
        let cleanBusinessName = businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLegalForm = legalForm.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanVatId = vatId.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanTaxNumber = taxNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAccountHolder = accountHolder.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanIban = iban
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        let cleanBic = bic
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        let cleanDocumentFileName = sanitizeFileName(documentFileName)
        let cleanDocumentContentType = documentContentType.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessName.isEmpty else {
            completion(.failure(BusinessServiceError.missingBusinessName))
            return
        }
        
        guard !cleanCategory.isEmpty else {
            completion(.failure(BusinessServiceError.missingCategory))
            return
        }
        
        guard !cleanAddress.isEmpty else {
            completion(.failure(BusinessServiceError.missingAddress))
            return
        }
        
        guard !cleanLegalForm.isEmpty else {
            completion(.failure(BusinessServiceError.missingLegalForm))
            return
        }
        
        guard !documentData.isEmpty else {
            completion(.failure(BusinessServiceError.missingDocument))
            return
        }
        
        guard !cleanDocumentFileName.isEmpty else {
            completion(.failure(BusinessServiceError.missingDocument))
            return
        }
        
        let userRef = db.collection("users").document(user.uid)
        let newBusinessRef = db.collection("businesses").document()
        let newBusinessId = newBusinessRef.documentID
        
        let selectedPlanRawValue = selectedPlan.rawValue
        let isTrial = selectedPlan == .trial
        
        let documentStoragePath = "business_verification_documents/\(user.uid)/\(newBusinessId)/\(cleanDocumentFileName)"
        let documentRef = storage.reference().child(documentStoragePath)
        
        let metadata = StorageMetadata()
        metadata.contentType = cleanDocumentContentType.isEmpty ? "application/octet-stream" : cleanDocumentContentType
        metadata.customMetadata = [
            "ownerId": user.uid,
            "businessId": newBusinessId,
            "originalFileName": cleanDocumentFileName
        ]
        
        documentRef.putData(documentData, metadata: metadata) { [weak self] _, uploadError in
            guard let self else { return }
            
            if let uploadError {
                completion(.failure(uploadError))
                return
            }
            
            documentRef.downloadURL { url, downloadURLError in
                if let downloadURLError {
                    completion(.failure(downloadURLError))
                    return
                }
                
                guard let documentDownloadURL = url?.absoluteString else {
                    completion(.failure(BusinessServiceError.documentUploadFailed))
                    return
                }
                
                let businessData: [String: Any] = [
                    "id": newBusinessId,
                    "ownerId": user.uid,
                    "ownerEmail": user.email ?? "",
                    
                    "businessName": cleanBusinessName,
                    "category": cleanCategory,
                    "address": cleanAddress,
                    
                    "legalForm": cleanLegalForm,
                    "vatId": cleanVatId,
                    "taxNumber": cleanTaxNumber,
                    
                    "accountHolder": cleanAccountHolder,
                    "iban": cleanIban,
                    "bic": cleanBic,
                    
                    "selectedPlan": selectedPlanRawValue,
                    
                    "verificationDocumentFileName": cleanDocumentFileName,
                    "verificationDocumentStoragePath": documentStoragePath,
                    "verificationDocumentDownloadURL": documentDownloadURL,
                    "verificationDocumentContentType": metadata.contentType ?? "application/octet-stream",
                    "verificationDocumentUploadedAt": FieldValue.serverTimestamp(),
                    
                    "verificationStatus": "pending",
                    "isPublished": false,
                    "isSubscriptionActive": false,
                    "isSuspended": false,
                    
                    "subscriptionStatus": "pendingVerification",
                    "paymentStatus": cleanIban.isEmpty ? "payment_required" : "pending",
                    "trialDays": isTrial ? 30 : 0,
                    "trialStartedAt": NSNull(),
                    "trialEndsAt": NSNull(),
                    "hasUsedTrial": false,
                    
                    
                    "previousBusinessId": previousBusinessId ?? NSNull(),
                    
                    "customersCount": 0,
                    "employeesCount": 0,
                    "stampCardsCount": 0,
                    "offersCount": 0,
                    
                    "createdAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp()
                ]
                
                let userUpdateData: [String: Any] = [
                    "accountType": "business",
                    "businessUserRole": "admin",
                    "businessId": newBusinessId,
                    "updatedAt": FieldValue.serverTimestamp()
                ]
                
                let batch = self.db.batch()
                
                batch.setData(businessData, forDocument: newBusinessRef, merge: true)
                batch.setData(userUpdateData, forDocument: userRef, merge: true)
                
                let cleanPreviousBusinessId = previousBusinessId?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                
                if !cleanPreviousBusinessId.isEmpty {
                    let oldBusinessRef = self.db.collection("businesses").document(cleanPreviousBusinessId)
                    
                    batch.setData([
                        "verificationStatus": "replaced",
                        "isPublished": false,
                        "isSubscriptionActive": false,
                        "isSuspended": true,
                        "subscriptionStatus": "inactive",
                        "paymentStatus": "replaced_by_new_submission",
                        "replacedByBusinessId": newBusinessId,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: oldBusinessRef, merge: true)
                }
                
                batch.commit { error in
                    if let error {
                        completion(.failure(error))
                        return
                    }
                    
                    completion(.success(newBusinessId))
                }
            }
        }
    }
    
    // MARK: - Helpers
    
    private func sanitizeFileName(_ fileName: String) -> String {
        let clean = fileName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
            .replacingOccurrences(of: ":", with: "_")
        
        if clean.isEmpty {
            return "verification_document"
        }
        
        return clean
    }
}

// MARK: - Errors

enum BusinessServiceError: LocalizedError {
    case noCurrentUser
    case missingBusinessId
    case businessNotFound
    case missingBusinessName
    case missingCategory
    case missingAddress
    case missingLegalForm
    case missingDocument
    case documentUploadFailed
    case businessNotApproved
    case subscriptionNotActive
    case businessSuspended
    case missingActiveStampCard
    case missingRequiredBusinessProfileData
    case trialExpired
    case trialNotActive
    case trialAlreadyUsed
    
    var errorDescription: String? {
        switch self {
        case .missingRequiredBusinessProfileData:
            return "Bitte hinterlege zuerst Name, Kategorie und Adresse im Geschäftsprofil."

        case .trialExpired:
            return "Deine Testphase ist abgelaufen. Wähle Pro oder Premium, um dein Geschäft wieder zu veröffentlichen."

        case .trialNotActive:
            return "Deine Testphase ist noch nicht aktiv."

        case .trialAlreadyUsed:
            return "Die kostenlose Testphase wurde bereits genutzt. Bitte wähle Pro oder Premium."
        case .noCurrentUser:
            return "Es wurde kein eingeloggter Nutzer gefunden."
        case .missingBusinessId:
            return "Es wurde keine Business-ID gefunden."
        case .businessNotFound:
            return "Das Geschäft wurde in der Datenbank nicht gefunden."
        case .missingBusinessName:
            return "Bitte gib den Namen deines Geschäfts ein."
        case .missingCategory:
            return "Bitte wähle eine Kategorie aus."
        case .missingAddress:
            return "Bitte gib die Adresse deines Geschäfts ein."
        case .missingLegalForm:
            return "Bitte wähle eine Rechtsform aus."
        case .missingDocument:
            return "Bitte lade ein Verifizierungsdokument hoch."
        case .documentUploadFailed:
            return "Das Dokument wurde hochgeladen, aber der Download-Link konnte nicht erstellt werden."
        case .businessNotApproved:
            return "Dein Geschäft kann erst veröffentlicht werden, wenn es freigeschaltet wurde."
        case .subscriptionNotActive:
            return "Dein Geschäft kann erst veröffentlicht werden, wenn dein Abo aktiv ist."
        case .businessSuspended:
            return "Dein Geschäft ist gesperrt und kann nicht veröffentlicht werden."
        case .missingActiveStampCard:
            return "Erstelle zuerst eine aktive Stempelkarte, bevor du dein Geschäft veröffentlichen kannst."
        }
    }
}
