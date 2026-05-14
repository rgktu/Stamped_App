import Foundation
import FirebaseAuth
import FirebaseFirestore

struct CustomerStampProgress: Identifiable {
    let id = UUID()

    let businessId: String
    let businessName: String
    let category: String
    let address: String

    let stampsCollected: Int
    let currentStamps: Int
    let requiredStamps: Int
    let totalStamps: Int
    let stampsPerPurchase: Int

    let rewardText: String
    let rewardDescription: String

    let rewardsRedeemed: Int
    let availableRewards: Int

    // DESIGN DATEN

    let stampShapeRawValue: String
    let cardMaterialRawValue: String

    let logoImageURL: String?
    let backgroundImageURL: String?

    let stampColorHex: String
    let roundness: Double
    let inkDensity: Double

    let selectedVisualMaterialKey: String
    let customMaterialHex: String
}

final class CustomerStampProgressService {
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    
    func listenToProgress(
        businessId: String,
        onUpdate: @escaping (CustomerStampProgress?) -> Void,
        onError: @escaping (String) -> Void
    ) {
        stopListening()
        
        guard let userId = Auth.auth().currentUser?.uid else {
            onError("Du bist aktuell nicht eingeloggt.")
            return
        }
        
        let cleanBusinessId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessId.isEmpty else {
            onError("Keine Business-ID gefunden.")
            return
        }
        
        listener = db.collection("users")
            .document(userId)
            .collection("stampProgress")
            .document(cleanBusinessId)
            .addSnapshotListener { snapshot, error in
                if let error {
                    onError(error.localizedDescription)
                    return
                }
                
                guard let snapshot,
                      snapshot.exists,
                      let data = snapshot.data() else {
                    onUpdate(nil)
                    return
                }
                
                onUpdate(Self.mapProgressStatic(from: data, fallbackBusinessId: cleanBusinessId))
            }
    }
    
    func loadProgress(
        businessId: String,
        completion: @escaping (Result<CustomerStampProgress?, Error>) -> Void
    ) {
        guard let userId = Auth.auth().currentUser?.uid else {
            completion(.failure(CustomerStampProgressServiceError.noCurrentUser))
            return
        }
        
        let cleanBusinessId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(CustomerStampProgressServiceError.missingBusinessId))
            return
        }
        
        db.collection("users")
            .document(userId)
            .collection("stampProgress")
            .document(cleanBusinessId)
            .getDocument { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let snapshot,
                      snapshot.exists,
                      let data = snapshot.data() else {
                    completion(.success(nil))
                    return
                }
                
                completion(.success(Self.mapProgressStatic(from: data, fallbackBusinessId: cleanBusinessId)))
            }
    }
    
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    static func mapProgressStatic(
        from data: [String: Any],
        fallbackBusinessId: String
    ) -> CustomerStampProgress {
        let businessId = data["businessId"] as? String ?? fallbackBusinessId
        let stampsCollected = intValue(data["stampsCollected"], defaultValue: 0)
        let requiredStamps = intValue(data["requiredStamps"], defaultValue: intValue(data["totalStamps"], defaultValue: 10))
        let safeRequiredStamps = max(1, requiredStamps)
        let totalStamps = max(1, intValue(data["totalStamps"], defaultValue: safeRequiredStamps))
        let rewardsRedeemed = intValue(data["rewardsRedeemed"], defaultValue: 0)
        
        let availableRewards: Int
        if let storedAvailableRewards = data["availableRewards"] as? Int {
            availableRewards = storedAvailableRewards
        } else if let storedAvailableRewards = data["availableRewards"] as? NSNumber {
            availableRewards = storedAvailableRewards.intValue
        } else {
            let earnedRewards = stampsCollected / safeRequiredStamps
            availableRewards = max(earnedRewards - rewardsRedeemed, 0)
        }
        
        let currentStamps: Int
        if let storedCurrentStamps = data["currentStamps"] as? Int {
            currentStamps = storedCurrentStamps
        } else if let storedCurrentStamps = data["currentStamps"] as? NSNumber {
            currentStamps = storedCurrentStamps.intValue
        } else {
            let rest = stampsCollected % safeRequiredStamps
            
            if stampsCollected > 0 && rest == 0 && availableRewards > 0 {
                currentStamps = safeRequiredStamps
            } else {
                currentStamps = rest
            }
        }
        
        return CustomerStampProgress(
            businessId: businessId,
            businessName: stringValue(data["businessName"]).isEmpty ? "Geschäft" : stringValue(data["businessName"]),
            category: stringValue(data["category"]).isEmpty ? "Geschäft" : stringValue(data["category"]),
            address: stringValue(data["address"]),
            stampsCollected: stampsCollected,
            currentStamps: max(0, min(currentStamps, totalStamps)),
            requiredStamps: safeRequiredStamps,
            totalStamps: totalStamps,
            stampsPerPurchase: max(1, intValue(data["stampsPerPurchase"], defaultValue: 1)),
            rewardText: stringValue(data["rewardText"]).isEmpty ? "Belohnung" : stringValue(data["rewardText"]),
            rewardDescription: stringValue(data["rewardDescription"]).isEmpty ? "Sammle \(safeRequiredStamps) Stempel" : stringValue(data["rewardDescription"]),
            rewardsRedeemed: max(0, rewardsRedeemed),
            availableRewards: max(0, availableRewards),
            stampShapeRawValue: stringValue(data["stampShapeRawValue"]).isEmpty ? "circle" : stringValue(data["stampShapeRawValue"]),
            cardMaterialRawValue: stringValue(data["cardMaterialRawValue"]).isEmpty ? "paper" : stringValue(data["cardMaterialRawValue"]),
            logoImageURL: stringValue(data["logoImageURL"]).isEmpty ? nil : stringValue(data["logoImageURL"]),
            backgroundImageURL: stringValue(data["backgroundImageURL"]).isEmpty ? nil : stringValue(data["backgroundImageURL"]),
            stampColorHex: stringValue(data["stampColorHex"]).isEmpty ? "#111111" : stringValue(data["stampColorHex"]),
            roundness: doubleValue(data["roundness"], defaultValue: 0.5),
            inkDensity: doubleValue(data["inkDensity"], defaultValue: 0.5),
            selectedVisualMaterialKey: stringValue(data["selectedVisualMaterialKey"]).isEmpty ? "default" : stringValue(data["selectedVisualMaterialKey"]),
            customMaterialHex: stringValue(data["customMaterialHex"]).isEmpty ? "#FFFFFF" : stringValue(data["customMaterialHex"])
        )
    }
    
    private static func stringValue(_ value: Any?) -> String {
        if let value = value as? String {
            return value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        if let value = value as? NSNumber {
            return value.stringValue
        }
        
        return ""
    }
    
    private static func intValue(_ value: Any?, defaultValue: Int) -> Int {
        if let value = value as? Int {
            return value
        }
        
        if let value = value as? NSNumber {
            return value.intValue
        }
        
        if let value = value as? String,
           let int = Int(value) {
            return int
        }
        
        return defaultValue
    }

    private static func doubleValue(_ value: Any?, defaultValue: Double) -> Double {
        if let value = value as? Double {
            return value
        }

        if let value = value as? NSNumber {
            return value.doubleValue
        }

        if let value = value as? String,
           let double = Double(value) {
            return double
        }

        return defaultValue
    }
}

enum CustomerStampProgressServiceError: LocalizedError {
    case noCurrentUser
    case missingBusinessId
    
    var errorDescription: String? {
        switch self {
        case .noCurrentUser:
            return "Du bist aktuell nicht eingeloggt."
        case .missingBusinessId:
            return "Keine Business-ID gefunden."
        }
    }
}
