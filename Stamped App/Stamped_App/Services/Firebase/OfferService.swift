import Foundation
import FirebaseFirestore

final class OffersService {
    private let db = Firestore.firestore()

    func createOffer(_ offer: BusinessOffer) async throws {
        let documentId = offer.firestoreId ?? offer.id.uuidString
        let businessName = try await loadBusinessName(businessId: offer.businessId)

        let startsAt = Calendar.current.date(byAdding: .minute, value: -1, to: Date()) ?? Date()
        let validUntil = offer.validUntil

        let scheduledJobIds = try await createOfferScheduledJobs(
            offerId: documentId,
            businessId: offer.businessId,
            startsAt: startsAt,
            validUntil: validUntil
        )

        let offerData: [String: Any] = [
            "firestoreId": documentId,
            "id": offer.id.uuidString,
            "businessId": offer.businessId,
            "businessName": businessName,
            "title": offer.title,
            "description": offer.description,
            "type": offer.type.rawValue,
            "startsAt": Timestamp(date: startsAt),
            "validUntil": Timestamp(date: validUntil),
            "notifyOnCreate": true,
            "notifyBeforeEnd": true,
            "notifyAtEnd": true,
            "scheduledJobIds": scheduledJobIds,
            "isActive": offer.isActive,
            "createdAt": Timestamp(date: offer.createdAt),
            "updatedAt": Timestamp(date: Date())
        ]

        try await db.collection("offers").document(documentId).setData(offerData, merge: true)
        try await db.collection("businesses").document(offer.businessId).collection("offers").document(documentId).setData(offerData, merge: true)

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
                print("⚠️ Angebot gespeichert, aber Benachrichtigungen fehlgeschlagen:", error.localizedDescription)
            }
        }
    }

    func updateOffer(_ offer: BusinessOffer) async throws {
        let documentId = offer.firestoreId ?? offer.id.uuidString
        let businessName = try await loadBusinessName(businessId: offer.businessId)

        try await cancelOldScheduledJobs(offerId: documentId)

        let startsAt = Date()
        let scheduledJobIds = try await createOfferScheduledJobs(
            offerId: documentId,
            businessId: offer.businessId,
            startsAt: startsAt,
            validUntil: offer.validUntil
        )

        let updatedData: [String: Any] = [
            "firestoreId": documentId,
            "id": offer.id.uuidString,
            "businessId": offer.businessId,
            "businessName": businessName,
            "title": offer.title,
            "description": offer.description,
            "type": offer.type.rawValue,
            "startsAt": Timestamp(date: startsAt),
            "validUntil": Timestamp(date: offer.validUntil),
            "notifyOnCreate": true,
            "notifyBeforeEnd": true,
            "notifyAtEnd": true,
            "scheduledJobIds": scheduledJobIds,
            "updatedAt": Timestamp(date: Date()),
            "isActive": offer.isActive
        ]

        try await db.collection("offers").document(documentId).setData(updatedData, merge: true)
        try await db.collection("businesses").document(offer.businessId).collection("offers").document(documentId).setData(updatedData, merge: true)
    }

    func deleteOffer(_ offer: BusinessOffer) async throws {
        let documentId = offer.firestoreId ?? offer.id.uuidString

        try await cancelOldScheduledJobs(offerId: documentId)

        try await db.collection("offers").document(documentId).delete()
        try await db.collection("businesses").document(offer.businessId).collection("offers").document(documentId).delete()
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

    private func createOfferScheduledJobs(
        offerId: String,
        businessId: String,
        startsAt: Date,
        validUntil: Date
    ) async throws -> [String] {
        var createdJobIds: [String] = []

        let startJobId = UUID().uuidString
        try await createScheduledJob(
            jobId: startJobId,
            kind: "offerStart",
            businessId: businessId,
            offerId: offerId,
            runAt: startsAt
        )
        createdJobIds.append(startJobId)

        if let endingSoonDate = Calendar.current.date(byAdding: .hour, value: -24, to: validUntil),
           endingSoonDate > Date() {
            let endingSoonJobId = UUID().uuidString
            try await createScheduledJob(
                jobId: endingSoonJobId,
                kind: "offerEndingSoon",
                businessId: businessId,
                offerId: offerId,
                runAt: endingSoonDate
            )
            createdJobIds.append(endingSoonJobId)
        }

        if validUntil > Date() {
            let endedJobId = UUID().uuidString
            try await createScheduledJob(
                jobId: endedJobId,
                kind: "offerEnded",
                businessId: businessId,
                offerId: offerId,
                runAt: validUntil
            )
            createdJobIds.append(endedJobId)
        }

        return createdJobIds
    }

    private func createScheduledJob(
        jobId: String,
        kind: String,
        businessId: String,
        offerId: String,
        runAt: Date
    ) async throws {
        try await db.collection("scheduledJobs").document(jobId).setData([
            "id": jobId,
            "kind": kind,
            "businessId": businessId,
            "offerId": offerId,
            "runAt": Timestamp(date: adjustedRunAtRespectingQuietHours(runAt)),
            "originalRunAt": Timestamp(date: runAt),
            "status": "scheduled",
            "createdAt": Timestamp(date: Date()),
            "updatedAt": Timestamp(date: Date())
        ], merge: true)
    }

    private func cancelOldScheduledJobs(offerId: String) async throws {
        let snapshot = try await db.collection("scheduledJobs")
            .whereField("offerId", isEqualTo: offerId)
            .whereField("status", isEqualTo: "scheduled")
            .getDocuments()

        for document in snapshot.documents {
            try await document.reference.setData([
                "status": "cancelled",
                "updatedAt": Timestamp(date: Date())
            ], merge: true)
        }
    }

    private func adjustedRunAtRespectingQuietHours(_ date: Date) -> Date {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)

        if hour >= 22 {
            let nextDay = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            return calendar.date(bySettingHour: 6, minute: 0, second: 0, of: nextDay) ?? date
        }

        if hour < 6 {
            return calendar.date(bySettingHour: 6, minute: 0, second: 0, of: date) ?? date
        }

        return date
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

            let userSnapshot = try await db
                .collection("users")
                .document(userId)
                .getDocument()

            let userData = userSnapshot.data() ?? [:]

            let customerName = (
                userData["fullName"] as? String ??
                userData["name"] as? String ??
                userData["displayName"] as? String ??
                data["customerName"] as? String ??
                "Kunde"
            )
            .trimmingCharacters(in: .whitespacesAndNewlines)

            let displayName = customerName.isEmpty ? "Kunde" : customerName

            let notificationId = UUID().uuidString

            try await db
                .collection("users")
                .document(userId)
                .collection("notifications")
                .document(notificationId)
                .setData([
                    "id": notificationId,
                    "kind": "offer",
                    "title": "Neues Angebot",
                    "message": "Hallo \(displayName), \(businessName.isEmpty ? "ein Geschäft" : businessName) hat ein neues Angebot erstellt: \(offerTitle)",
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
