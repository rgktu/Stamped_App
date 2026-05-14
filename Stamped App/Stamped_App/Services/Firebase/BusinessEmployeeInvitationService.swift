import Foundation
import FirebaseAuth
import FirebaseFirestore

final class BusinessEmployeeInvitationService {
    
    private let db = Firestore.firestore()
    
    // MARK: - Public
    
    func inviteEmployee(
        businessId: String?,
        businessName: String,
        invitedEmail: String,
        role: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let inviterUserId = Auth.auth().currentUser?.uid else {
            completion(.failure(BusinessEmployeeInvitationServiceError.noCurrentUser))
            return
        }
        
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let cleanBusinessName = businessName
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let cleanEmail = invitedEmail
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        
        let cleanRole = role
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessEmployeeInvitationServiceError.missingBusinessId))
            return
        }
        
        guard !cleanEmail.isEmpty, cleanEmail.contains("@"), cleanEmail.contains(".") else {
            completion(.failure(BusinessEmployeeInvitationServiceError.invalidEmail))
            return
        }
        
        guard !cleanRole.isEmpty else {
            completion(.failure(BusinessEmployeeInvitationServiceError.invalidRole))
            return
        }
        
        findUserByEmail(cleanEmail) { [weak self] result in
            guard let self else { return }
            
            switch result {
            case .success(let invitedUser):
                if invitedUser.userId == inviterUserId {
                    completion(.failure(BusinessEmployeeInvitationServiceError.cannotInviteYourself))
                    return
                }
                
                self.checkExistingInvitation(
                    businessId: cleanBusinessId,
                    invitedUserId: invitedUser.userId,
                    invitedEmail: cleanEmail
                ) { existingResult in
                    switch existingResult {
                    case .success(let alreadyExists):
                        if alreadyExists {
                            completion(.failure(BusinessEmployeeInvitationServiceError.invitationAlreadyExists))
                            return
                        }
                        
                        self.createInvitationAndNotification(
                            businessId: cleanBusinessId,
                            businessName: cleanBusinessName.isEmpty ? "Geschäft" : cleanBusinessName,
                            inviterUserId: inviterUserId,
                            invitedUserId: invitedUser.userId,
                            invitedUserName: invitedUser.fullName,
                            invitedEmail: cleanEmail,
                            role: cleanRole,
                            completion: completion
                        )
                        
                    case .failure(let error):
                        completion(.failure(error))
                    }
                }
                
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - User Lookup
    
    private func findUserByEmail(
        _ email: String,
        completion: @escaping (Result<InvitedUserLookupResult, Error>) -> Void
    ) {
        db.collection("users")
            .whereField("email", isEqualTo: email)
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let document = snapshot?.documents.first else {
                    completion(.failure(BusinessEmployeeInvitationServiceError.userNotFound))
                    return
                }
                
                let data = document.data()
                
                let fullName = (data["fullName"] as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                let accountType = (data["accountType"] as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                let businessId = (data["businessId"] as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                let result = InvitedUserLookupResult(
                    userId: document.documentID,
                    fullName: fullName.isEmpty ? "Mitarbeiter" : fullName,
                    email: email,
                    accountType: accountType,
                    businessId: businessId
                )
                
                completion(.success(result))
            }
    }
    
    // MARK: - Duplicate Check
    
    private func checkExistingInvitation(
        businessId: String,
        invitedUserId: String,
        invitedEmail: String,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        db.collection("businesses")
            .document(businessId)
            .collection("employeeInvitations")
            .whereField("invitedUserId", isEqualTo: invitedUserId)
            .whereField("status", isEqualTo: "pending")
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                if let documents = snapshot?.documents, !documents.isEmpty {
                    completion(.success(true))
                    return
                }
                
                self.db.collection("businesses")
                    .document(businessId)
                    .collection("employeeInvitations")
                    .whereField("email", isEqualTo: invitedEmail)
                    .whereField("status", isEqualTo: "pending")
                    .limit(to: 1)
                    .getDocuments { secondSnapshot, secondError in
                        if let secondError {
                            completion(.failure(secondError))
                            return
                        }
                        
                        let exists = !(secondSnapshot?.documents.isEmpty ?? true)
                        completion(.success(exists))
                    }
            }
    }
    
    // MARK: - Create Invitation + Notification
    
    private func createInvitationAndNotification(
        businessId: String,
        businessName: String,
        inviterUserId: String,
        invitedUserId: String,
        invitedUserName: String,
        invitedEmail: String,
        role: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let invitationRef = db.collection("businesses")
            .document(businessId)
            .collection("employeeInvitations")
            .document()
        
        let notificationRef = db.collection("users")
            .document(invitedUserId)
            .collection("notifications")
            .document(invitationRef.documentID)
        
        let now = FieldValue.serverTimestamp()
        let invitationId = invitationRef.documentID
        
        let invitationData: [String: Any] = [
            "id": invitationId,
            "businessId": businessId,
            "businessName": businessName,
            "inviterUserId": inviterUserId,
            "invitedUserId": invitedUserId,
            "name": invitedUserName,
            "email": invitedEmail,
            "role": role,
            "status": "pending",
            "createdAt": now,
            "updatedAt": now
        ]
        
        let notificationData: [String: Any] = [
            "id": invitationId,
            "type": "businessEmployeeInvitation",
            "title": "Mitarbeiter-Einladung",
            "message": "\(businessName) möchte dich als \(role) hinzufügen.",
            "businessId": businessId,
            "businessName": businessName,
            "invitationId": invitationId,
            "role": role,
            "status": "pending",
            "isRead": false,
            "createdAt": now,
            "updatedAt": now
        ]
        
        let batch = db.batch()
        batch.setData(invitationData, forDocument: invitationRef, merge: true)
        batch.setData(notificationData, forDocument: notificationRef, merge: true)
        
        batch.commit { error in
            if let error {
                completion(.failure(error))
                return
            }
            
            completion(.success(()))
        }
    }
}

// MARK: - Lookup Model

private struct InvitedUserLookupResult {
    let userId: String
    let fullName: String
    let email: String
    let accountType: String
    let businessId: String
}

// MARK: - Errors

enum BusinessEmployeeInvitationServiceError: LocalizedError {
    case noCurrentUser
    case missingBusinessId
    case invalidEmail
    case invalidRole
    case userNotFound
    case cannotInviteYourself
    case invitationAlreadyExists
    
    var errorDescription: String? {
        switch self {
        case .noCurrentUser:
            return "Es wurde kein eingeloggter Nutzer gefunden."
        case .missingBusinessId:
            return "Es wurde keine Business-ID gefunden."
        case .invalidEmail:
            return "Bitte gib eine gültige E-Mail-Adresse ein."
        case .invalidRole:
            return "Bitte wähle eine Rolle aus."
        case .userNotFound:
            return "Für diese E-Mail-Adresse wurde kein Account gefunden. Der Mitarbeiter muss zuerst einen normalen Account erstellen."
        case .cannotInviteYourself:
            return "Du kannst dich nicht selbst als Mitarbeiter einladen."
        case .invitationAlreadyExists:
            return "Für diesen Nutzer gibt es bereits eine offene Einladung."
        }
    }
}
