import Foundation
import FirebaseFirestore

final class OffersService {
    private let db = Firestore.firestore()

    func createOffer(_ offer: BusinessOffer) async throws {
        let documentId = offer.firestoreId ?? offer.id.uuidString
        let businessName = try await loadBusinessName(businessId: offer.businessId)

        try await db.collection("offers").document(documentId).setData([
            "firestoreId": documentId,
            "id": offer.id.uuidString,
            "businessId": offer.businessId,
            "businessName": businessName,
            "title": offer.title,
            "description": offer.description,
            "type": offer.type.rawValue,
            "validUntil": Timestamp(date: offer.validUntil),
            "isActive": offer.isActive,
            "createdAt": Timestamp(date: offer.createdAt)
        ], merge: true)

        if offer.isActive && !offer.isExpired {
            do {
                try await notifyFollowersAboutNewOffer(
                    offerId: documentId,
                    businessId: offer.businessId,
                    businessName: businessName,
                    offerTitle: offer.title,
                    offerDescription: offer.description
                )
            } catch {
                print("⚠️ Angebot gespeichert, aber Benachrichtigungen konnten nicht erstellt werden:", error.localizedDescription)
            }
        }
    }

    func updateOffer(_ offer: BusinessOffer) async throws {
        let documentId = offer.firestoreId ?? offer.id.uuidString
        let businessName = try await loadBusinessName(businessId: offer.businessId)

        try await db.collection("offers").document(documentId).setData([
            "firestoreId": documentId,
            "id": offer.id.uuidString,
            "businessId": offer.businessId,
            "businessName": businessName,
            "title": offer.title,
            "description": offer.description,
            "type": offer.type.rawValue,
            "validUntil": Timestamp(date: offer.validUntil),
            "isActive": offer.isActive,
            "createdAt": Timestamp(date: offer.createdAt)
        ], merge: true)
    }

    func deleteOffer(_ offer: BusinessOffer) async throws {
        let documentId = offer.firestoreId ?? offer.id.uuidString
        try await db.collection("offers").document(documentId).delete()
    }

    func loadOffers(for businessId: String) async throws -> [BusinessOffer] {
        let snapshot = try await db.collection("offers")
            .whereField("businessId", isEqualTo: businessId)
            .getDocuments()

        return snapshot.documents
            .compactMap { makeBusinessOffer(from: $0) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func loadPublicOffers() async throws -> [BusinessOffer] {
        let snapshot = try await db.collection("offers")
            .whereField("isActive", isEqualTo: true)
            .getDocuments()

        return snapshot.documents
            .compactMap { makeBusinessOffer(from: $0) }
            .filter { !$0.isExpired }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func loadActiveOffers(for businessId: String) async throws -> [ShopOffer] {
        let offers = try await loadOffers(for: businessId)

        return offers
            .filter { $0.isActive && !$0.isExpired }
            .map { offer in
                ShopOffer(
                    title: offer.title,
                    description: offer.description,
                    badgeText: offer.type.rawValue,
                    validUntil: offer.validUntil,
                    isActive: offer.isActive
                )
            }
    }

    private func makeBusinessOffer(from document: QueryDocumentSnapshot) -> BusinessOffer? {
        let data = document.data()

        guard
            let idString = data["id"] as? String,
            let id = UUID(uuidString: idString),
            let businessId = data["businessId"] as? String,
            let title = data["title"] as? String,
            let description = data["description"] as? String,
            let typeString = data["type"] as? String,
            let type = BusinessOfferType(rawValue: typeString),
            let validUntilTimestamp = data["validUntil"] as? Timestamp,
            let isActive = data["isActive"] as? Bool,
            let createdAtTimestamp = data["createdAt"] as? Timestamp
        else {
            return nil
        }

        return BusinessOffer(
            firestoreId: document.documentID,
            id: id,
            businessId: businessId,
            title: title,
            description: description,
            type: type,
            validUntil: validUntilTimestamp.dateValue(),
            isActive: isActive,
            createdAt: createdAtTimestamp.dateValue()
        )
    }

    private func loadBusinessName(businessId: String) async throws -> String {
        let snapshot = try await db.collection("businesses")
            .document(businessId)
            .getDocument()

        let data = snapshot.data() ?? [:]

        return (data["businessName"] as? String ?? data["name"] as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func notifyFollowersAboutNewOffer(
        offerId: String,
        businessId: String,
        businessName: String,
        offerTitle: String,
        offerDescription: String
    ) async throws {
        let followersSnapshot = try await db
            .collection("businesses")
            .document(businessId)
            .collection("followers")
            .getDocuments()

        for document in followersSnapshot.documents {
            let data = document.data()
            let userId = (data["userId"] as? String ?? document.documentID)
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard !userId.isEmpty else {
                continue
            }

            let notificationId = UUID().uuidString

            try await db.collection("users")
                .document(userId)
                .collection("notifications")
                .document(notificationId)
                .setData([
                    "id": notificationId,
                    "kind": "offer",
                    "title": "Neues Angebot",
                    "message": "\(businessName.isEmpty ? "Ein Geschäft" : businessName) hat ein neues Angebot erstellt: \(offerTitle)",
                    "createdAt": Timestamp(date: Date()),
                    "updatedAt": Timestamp(date: Date()),
                    "isRead": false,
                    "relatedTitle": offerTitle,
                    "sourceKey": "offer_\(offerId)",
                    "businessId": businessId,
                    "businessName": businessName,
                    "offerId": offerId,
                    "offerDescription": offerDescription
                ], merge: true)
        }
    }
}
