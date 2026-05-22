import Foundation
import FirebaseFirestore

final class BusinessLiveSyncService {
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    
    func startListening(
        businessId: String?,
        onUpdate: @escaping ([String: Any]) -> Void,
        onError: @escaping (String) -> Void
    ) {
        stopListening()
        
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            onError("Keine Business-ID gefunden.")
            return
        }
        
        listener = db.collection("businesses")
            .document(cleanBusinessId)
            .addSnapshotListener { snapshot, error in
                if let error {
                    onError(error.localizedDescription)
                    return
                }
                
                guard let snapshot,
                      snapshot.exists,
                      let data = snapshot.data() else {
                    onError("Geschäft wurde nicht gefunden.")
                    return
                }
                
                onUpdate(data)
            }
    }
    
    func updateBusinessProfile(
        businessId: String?,
        businessName: String,
        category: String,
        address: String,
        description: String,
        legalForm: String,
        vatId: String,
        taxNumber: String,
        coverImageURL: String?,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let cleanBusinessName = businessName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLegalForm = legalForm.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanVatId = vatId.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanTaxNumber = taxNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessLiveSyncServiceError.missingBusinessId))
            return
        }
        
        guard !cleanBusinessName.isEmpty else {
            completion(.failure(BusinessLiveSyncServiceError.missingBusinessName))
            return
        }
        
        var data: [String: Any] = [
            "businessName": cleanBusinessName,
            "category": cleanCategory,
            "address": cleanAddress,
            "description": cleanDescription,
            "legalForm": cleanLegalForm,
            "vatId": cleanVatId,
            "taxNumber": cleanTaxNumber,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        if let coverImageURL,
           !coverImageURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            data["coverImageURL"] = coverImageURL.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            data["coverImageURL"] = FieldValue.delete()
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
    
    func updateBusinessPublished(
        businessId: String?,
        isPublished: Bool,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessLiveSyncServiceError.missingBusinessId))
            return
        }
        
        db.collection("businesses")
            .document(cleanBusinessId)
            .setData(
                [
                    "isPublished": isPublished,
                    "updatedAt": FieldValue.serverTimestamp()
                ],
                merge: true
            ) { error in
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
    }
    
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    deinit {
        stopListening()
    }
}

enum BusinessLiveSyncServiceError: LocalizedError {
    case missingBusinessId
    case missingBusinessName
    
    var errorDescription: String? {
        switch self {
        case .missingBusinessId:
            return "Keine Business-ID gefunden."
        case .missingBusinessName:
            return "Bitte gib den Namen deines Geschäfts ein."
        }
    }
}
