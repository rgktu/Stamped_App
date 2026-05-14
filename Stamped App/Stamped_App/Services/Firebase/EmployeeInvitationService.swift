import Foundation
import FirebaseAuth
import FirebaseFirestore

final class EmployeeInvitationService {
    
    private let db = Firestore.firestore()
    
    private let usersCollection = "users"
    private let businessesCollection = "businesses"
    private let employeeInvitationsCollection = "employeeInvitations"
    private let notificationsCollection = "notifications"
    
    // MARK: - Public Invite
    
    func inviteEmployee(
        businessId: String?,
        businessName: String,
        invitedEmail: String,
        role: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let ownerId = Auth.auth().currentUser?.uid else {
            completion(.failure(EmployeeInvitationServiceError.noCurrentUser))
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
            completion(.failure(EmployeeInvitationServiceError.missingBusinessId))
            return
        }
        
        guard !cleanEmail.isEmpty, cleanEmail.contains("@"), cleanEmail.contains(".") else {
            completion(.failure(EmployeeInvitationServiceError.invalidEmail))
            return
        }
        
        guard !cleanRole.isEmpty else {
            completion(.failure(EmployeeInvitationServiceError.invalidRole))
            return
        }
        
        findUserByEmail(cleanEmail) { [weak self] result in
            guard let self else { return }
            
            switch result {
            case .failure(let error):
                completion(.failure(error))
                
            case .success(let invitedUser):
                guard invitedUser.id != ownerId else {
                    completion(.failure(EmployeeInvitationServiceError.cannotInviteYourself))
                    return
                }
                
                self.checkExistingInvitation(
                    businessId: cleanBusinessId,
                    invitedUserId: invitedUser.id
                ) { checkResult in
                    switch checkResult {
                    case .failure(let error):
                        completion(.failure(error))
                        
                    case .success(let alreadyExists):
                        if alreadyExists {
                            completion(.failure(EmployeeInvitationServiceError.invitationAlreadyExists))
                            return
                        }
                        
                        self.createInvitationDocuments(
                            ownerId: ownerId,
                            businessId: cleanBusinessId,
                            businessName: cleanBusinessName.isEmpty ? "Geschäft" : cleanBusinessName,
                            invitedUser: invitedUser,
                            invitedEmail: cleanEmail,
                            role: cleanRole,
                            completion: completion
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - Find User
    
    private func findUserByEmail(
        _ emailLowercase: String,
        completion: @escaping (Result<FirebaseUserProfile, Error>) -> Void
    ) {
        db.collection(usersCollection)
            .whereField("emailLowercase", isEqualTo: emailLowercase)
            .limit(to: 1)
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error {
                    completion(.failure(error))
                    return
                }
                
                if let document = snapshot?.documents.first {
                    do {
                        let user = try self.mapUserProfile(
                            documentId: document.documentID,
                            data: document.data()
                        )
                        completion(.success(user))
                    } catch {
                        completion(.failure(error))
                    }
                    return
                }
                
                self.findUserByExactEmailFallback(emailLowercase, completion: completion)
            }
    }
    
    private func findUserByExactEmailFallback(
        _ emailLowercase: String,
        completion: @escaping (Result<FirebaseUserProfile, Error>) -> Void
    ) {
        db.collection(usersCollection)
            .whereField("email", isEqualTo: emailLowercase)
            .limit(to: 1)
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let document = snapshot?.documents.first else {
                    completion(.failure(EmployeeInvitationServiceError.userNotFound))
                    return
                }
                
                do {
                    let user = try self.mapUserProfile(
                        documentId: document.documentID,
                        data: document.data()
                    )
                    completion(.success(user))
                } catch {
                    completion(.failure(error))
                }
            }
    }
    
    // MARK: - Existing Check
    
    private func checkExistingInvitation(
        businessId: String,
        invitedUserId: String,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        db.collection(businessesCollection)
            .document(businessId)
            .collection(employeeInvitationsCollection)
            .whereField("invitedUserId", isEqualTo: invitedUserId)
            .whereField("status", in: ["pending", "accepted"])
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                let exists = !(snapshot?.documents.isEmpty ?? true)
                completion(.success(exists))
            }
    }
    
    // MARK: - Create Docs
    
    private func createInvitationDocuments(
        ownerId: String,
        businessId: String,
        businessName: String,
        invitedUser: FirebaseUserProfile,
        invitedEmail: String,
        role: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let invitationRef = db.collection(businessesCollection)
            .document(businessId)
            .collection(employeeInvitationsCollection)
            .document()
        
        let notificationRef = db.collection(usersCollection)
            .document(invitedUser.id)
            .collection(notificationsCollection)
            .document()
        
        let invitationId = invitationRef.documentID
        let notificationId = notificationRef.documentID
        
        let now = FieldValue.serverTimestamp()
        
        let invitationData: [String: Any] = [
            "id": invitationId,
            "businessId": businessId,
            "businessName": businessName,
            "ownerId": ownerId,
            "invitedUserId": invitedUser.id,
            "invitedEmail": invitedEmail,
            "invitedName": invitedUser.fullName,
            "role": role,
            "status": "pending",
            "notificationId": notificationId,
            "createdAt": now,
            "updatedAt": now
        ]
        
        let notificationData: [String: Any] = [
            "id": notificationId,
            "kind": "invitation",
            "title": "Mitarbeiter-Einladung",
            "message": "\(businessName) möchte dich als Mitarbeiter hinzufügen. Wenn du annimmst, erhältst du Zugriff auf Scanner und Kundenliste.",
            "createdAt": now,
            "updatedAt": now,
            "isRead": false,
            "relatedTitle": businessName,
            "sourceKey": invitationId,
            
            "businessId": businessId,
            "businessName": businessName,
            "invitationId": invitationId,
            "invitationStatus": "pending",
            "role": role
        ]
        
        let batch = db.batch()
        batch.setData(invitationData, forDocument: invitationRef, merge: true)
        batch.setData(notificationData, forDocument: notificationRef, merge: true)
        
        batch.commit { error in
            if let error {
                completion(.failure(error))
            } else {
                completion(.success(()))
            }
        }
    }
    
    // MARK: - Mapping
    
    private func mapUserProfile(
        documentId: String,
        data: [String: Any]
    ) throws -> FirebaseUserProfile {
        let id = data["id"] as? String ?? documentId
        
        let fullName = data["fullName"] as? String ?? ""
        let email = data["email"] as? String ?? ""
        let phoneNumber = data["phoneNumber"] as? String ?? ""
        let accountType = data["accountType"] as? String ?? "undecided"
        let businessUserRole = data["businessUserRole"] as? String ?? "admin"
        let businessId = data["businessId"] as? String
        let customerCode = data["customerCode"] as? String
        let profileImageBase64 = data["profileImageBase64"] as? String
        let isActive = data["isActive"] as? Bool ?? true
        
        let createdTimestamp = data["createdAt"] as? Timestamp
        let updatedTimestamp = data["updatedAt"] as? Timestamp
        
        return FirebaseUserProfile(
            id: id,
            fullName: fullName,
            email: email,
            phoneNumber: phoneNumber,
            accountType: accountType,
            businessUserRole: businessUserRole,
            businessId: businessId,
            customerCode: customerCode,
            profileImageBase64: profileImageBase64,
            isActive: isActive,
            createdAt: createdTimestamp?.dateValue() ?? Date(),
            updatedAt: updatedTimestamp?.dateValue() ?? Date()
        )
    }
}

// MARK: - Errors

enum EmployeeInvitationServiceError: LocalizedError {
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
            return "Du bist aktuell nicht eingeloggt."
        case .missingBusinessId:
            return "Keine Business-ID gefunden."
        case .invalidEmail:
            return "Bitte gib eine gültige E-Mail-Adresse ein."
        case .invalidRole:
            return "Bitte wähle eine gültige Rolle aus."
        case .userNotFound:
            return "Für diese E-Mail wurde kein Stamped-Account gefunden. Der Mitarbeiter muss zuerst einen normalen Account erstellen."
        case .cannotInviteYourself:
            return "Du kannst dich nicht selbst als Mitarbeiter einladen."
        case .invitationAlreadyExists:
            return "Für diesen Nutzer existiert bereits eine offene oder angenommene Einladung."
        }
    }
}
