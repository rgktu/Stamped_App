//
//  BusinessAutomationSetupService.swift
//  Stamped_App
//
//  Created by Göktu Sen on 25.05.26.
//

import Foundation
import FirebaseFirestore

final class BusinessAutomationSetupService {

    private let db = Firestore.firestore()

    func ensureBusinessBackendStructure(
        businessId: String
    ) async {

        let cleanBusinessId = businessId
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanBusinessId.isEmpty else {
            return
        }

        await createAutomationSettingsIfNeeded(
            businessId: cleanBusinessId
        )

        await createDefaultCustomerSegmentsIfNeeded(
            businessId: cleanBusinessId
        )
    }

    // MARK: - Automation Settings

    private func createAutomationSettingsIfNeeded(
        businessId: String
    ) async {

        let ref = db.collection("businesses")
            .document(businessId)
            .collection("automationSettings")
            .document("main")

        do {
            let snapshot = try await ref.getDocument()

            if snapshot.exists {
                return
            }

            try await ref.setData([
                "inactive14Enabled": true,
                "inactive28Enabled": true,
                "offerEndingSoonEnabled": true,
                "offerEndedEnabled": true,
                "quietHoursEnabled": true,
                "quietHoursStart": "22:00",
                "quietHoursEnd": "06:00",
                "createdAt": Timestamp(date: Date()),
                "updatedAt": Timestamp(date: Date())
            ])

        } catch {
            print("❌ Failed creating automation settings:", error)
        }
    }

    // MARK: - Customer Segments

    private func createDefaultCustomerSegmentsIfNeeded(
        businessId: String
    ) async {

        await createSegment(
            businessId: businessId,
            segmentId: "active",
            name: "Aktive Kunden",
            daysWithoutVisit: 0,
            description: "Aktive Kunden"
        )

        await createSegment(
            businessId: businessId,
            segmentId: "inactive14",
            name: "14 Tage inaktiv",
            daysWithoutVisit: 14,
            description: "Kunden seit 14 Tagen inaktiv"
        )

        await createSegment(
            businessId: businessId,
            segmentId: "inactive28",
            name: "28 Tage inaktiv",
            daysWithoutVisit: 28,
            description: "Kunden seit 28 Tagen inaktiv"
        )

        await createSegment(
            businessId: businessId,
            segmentId: "inactive60",
            name: "60 Tage inaktiv",
            daysWithoutVisit: 60,
            description: "Kunden seit 60 Tagen inaktiv"
        )
    }

    private func createSegment(
        businessId: String,
        segmentId: String,
        name: String,
        daysWithoutVisit: Int,
        description: String
    ) async {

        let ref = db.collection("businesses")
            .document(businessId)
            .collection("customerSegments")
            .document(segmentId)

        do {
            let snapshot = try await ref.getDocument()

            if snapshot.exists {
                return
            }

            try await ref.setData([
                "id": segmentId,
                "name": name,
                "daysWithoutVisit": daysWithoutVisit,
                "description": description,
                "createdAt": Timestamp(date: Date()),
                "updatedAt": Timestamp(date: Date())
            ])

        } catch {
            print("❌ Failed creating customer segment:", error)
        }
    }
}
