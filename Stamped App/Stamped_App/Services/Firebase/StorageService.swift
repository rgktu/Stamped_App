//
//  FirebaseManager.swift
//  Stamped_App
//
//  Created by Joshua Dele on 08.05.26.
//

import Foundation
import FirebaseStorage

final class StorageService {
    
    static let shared = StorageService()
    
    private init() {}
    
    // MARK: - Business Base
    
    func businessBasePath(businessId: String) -> String {
        "businesses/\(clean(businessId))"
    }
    
    // MARK: - Business Bilder
    
    func businessCoverImagePath(businessId: String) -> String {
        "\(businessBasePath(businessId: businessId))/images/cover.jpg"
    }
    
    func businessLogoImagePath(businessId: String) -> String {
        "\(businessBasePath(businessId: businessId))/images/logo.jpg"
    }
    
    // MARK: - Stempelkarten Bilder
    
    func stampCardLogoPath(
        businessId: String,
        cardId: String
    ) -> String {
        "\(businessBasePath(businessId: businessId))/stampCards/\(clean(cardId))/logo.jpg"
    }
    
    func stampCardBackgroundPath(
        businessId: String,
        cardId: String
    ) -> String {
        "\(businessBasePath(businessId: businessId))/stampCards/\(clean(cardId))/background.jpg"
    }
    
    // MARK: - Angebote Bilder
    
    func offerImagePath(
        businessId: String,
        offerId: String
    ) -> String {
        "\(businessBasePath(businessId: businessId))/offers/\(clean(offerId))/image.jpg"
    }
    
    // MARK: - Verifizierungsdokumente
    
    func verificationDocumentPath(
        userId: String,
        businessId: String,
        fileName: String
    ) -> String {
        "business_verification_documents/\(clean(userId))/\(clean(businessId))/\(cleanFileName(fileName))"
    }
    
    // MARK: - Helpers
    
    private func clean(_ value: String) -> String {
        value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
            .replacingOccurrences(of: ":", with: "_")
    }
    
    private func cleanFileName(_ value: String) -> String {
        let cleaned = value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
            .replacingOccurrences(of: ":", with: "_")
        
        return cleaned.isEmpty ? "file" : cleaned
    }
}
