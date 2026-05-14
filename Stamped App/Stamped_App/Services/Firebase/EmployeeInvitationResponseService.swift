import Foundation
import FirebaseAuth
import FirebaseFirestore

final class EmployeeInvitationResponseService {
    
    private let db = Firestore.firestore()
    
    // MARK: - Accept Invitation
    
    func acceptInvitation(
        notification: DigitalNotification,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let currentUser = Auth.auth().currentUser else {
            completion(.failure(EmployeeInvitationResponseServiceError.noCurrentUser))
            return
        }
        
        let userId = currentUser.uid
        
        let cleanBusinessId = notification.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let cleanInvitationId = notification.invitationId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let cleanRole = notification.role?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "Mitarbeiter"
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(EmployeeInvitationResponseServiceError.missingBusinessId))
            return
        }
        
        guard !cleanInvitationId.isEmpty else {
            completion(.failure(EmployeeInvitationResponseServiceError.missingInvitationId))
            return
        }
        
        let userRef = db.collection("users").document(userId)
        
        let notificationRef = userRef
            .collection("notifications")
            .document(notification.id.uuidString)
        
        let businessRef = db.collection("businesses").document(cleanBusinessId)
        
        let invitationRef = businessRef
            .collection("employeeInvitations")
            .document(cleanInvitationId)
        
        let employeeRef = businessRef
            .collection("employees")
            .document(userId)
        
        userRef.getDocument { [weak self] userSnapshot, userError in
            guard let self else { return }
            
            if let userError {
                completion(.failure(userError))
                return
            }
            
            guard let userData = userSnapshot?.data() else {
                completion(.failure(EmployeeInvitationResponseServiceError.userDocumentNotFound))
                return
            }
            
            let fullName = (userData["fullName"] as? String ?? "Mitarbeiter")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            let email = (userData["email"] as? String ?? currentUser.email ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            self.db.runTransaction { transaction, errorPointer in
                do {
                    let invitationSnapshot = try transaction.getDocument(invitationRef)
                    
                    guard invitationSnapshot.exists else {
                        errorPointer?.pointee = EmployeeInvitationResponseServiceError.invitationNotFound as NSError
                        return nil
                    }
                    
                    let invitationData = invitationSnapshot.data() ?? [:]
                    
                    let currentStatus = (invitationData["status"] as? String ?? "pending")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .lowercased()
                    
                    guard currentStatus == "pending" else {
                        errorPointer?.pointee = EmployeeInvitationResponseServiceError.invitationAlreadyAnswered as NSError
                        return nil
                    }
                    
                    let invitedUserId = (invitationData["invitedUserId"] as? String ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    guard invitedUserId == userId else {
                        errorPointer?.pointee = EmployeeInvitationResponseServiceError.invitationDoesNotBelongToUser as NSError
                        return nil
                    }
                    
                    let invitedEmail = (invitationData["email"] as? String ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .lowercased()
                    
                    let currentEmail = email.lowercased()
                    
                    guard invitedEmail == currentEmail else {
                        errorPointer?.pointee = EmployeeInvitationResponseServiceError.emailDoesNotMatchInvitation as NSError
                        return nil
                    }
                    
                    transaction.setData([
                        "accountType": "employee",
                        "businessUserRole": "employee",
                        "businessId": cleanBusinessId,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: userRef, merge: true)
                    
                    transaction.setData([
                        "id": userId,
                        "userId": userId,
                        "name": fullName.isEmpty ? "Mitarbeiter" : fullName,
                        "email": email,
                        "role": cleanRole,
                        "isActive": true,
                        "acceptedAt": FieldValue.serverTimestamp(),
                        "createdAt": FieldValue.serverTimestamp(),
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: employeeRef, merge: true)
                    
                    transaction.setData([
                        "status": "accepted",
                        "acceptedByUserId": userId,
                        "acceptedAt": FieldValue.serverTimestamp(),
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: invitationRef, merge: true)
                    
                    transaction.setData([
                        "invitationStatus": "accepted",
                        "isRead": true,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: notificationRef, merge: true)
                    
                    return nil
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }
            } completion: { _, error in
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
        }
    }
    
    // MARK: - Decline Invitation
    
    func declineInvitation(
        notification: DigitalNotification,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let currentUser = Auth.auth().currentUser else {
            completion(.failure(EmployeeInvitationResponseServiceError.noCurrentUser))
            return
        }
        
        let userId = currentUser.uid
        
        let cleanBusinessId = notification.businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let cleanInvitationId = notification.invitationId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(EmployeeInvitationResponseServiceError.missingBusinessId))
            return
        }
        
        guard !cleanInvitationId.isEmpty else {
            completion(.failure(EmployeeInvitationResponseServiceError.missingInvitationId))
            return
        }
        
        let userRef = db.collection("users").document(userId)
        
        let notificationRef = userRef
            .collection("notifications")
            .document(notification.id.uuidString)
        
        let invitationRef = db.collection("businesses")
            .document(cleanBusinessId)
            .collection("employeeInvitations")
            .document(cleanInvitationId)
        
        db.runTransaction { transaction, errorPointer in
            do {
                let invitationSnapshot = try transaction.getDocument(invitationRef)
                
                guard invitationSnapshot.exists else {
                    errorPointer?.pointee = EmployeeInvitationResponseServiceError.invitationNotFound as NSError
                    return nil
                }
                
                let invitationData = invitationSnapshot.data() ?? [:]
                
                let currentStatus = (invitationData["status"] as? String ?? "pending")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .lowercased()
                
                guard currentStatus == "pending" else {
                    errorPointer?.pointee = EmployeeInvitationResponseServiceError.invitationAlreadyAnswered as NSError
                    return nil
                }
                
                let invitedUserId = (invitationData["invitedUserId"] as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                guard invitedUserId == userId else {
                    errorPointer?.pointee = EmployeeInvitationResponseServiceError.invitationDoesNotBelongToUser as NSError
                    return nil
                }
                
                transaction.setData([
                    "status": "declined",
                    "declinedByUserId": userId,
                    "declinedAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: invitationRef, merge: true)
                
                transaction.setData([
                    "invitationStatus": "declined",
                    "isRead": true,
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: notificationRef, merge: true)
                
                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        } completion: { _, error in
            if let error {
                completion(.failure(error))
            } else {
                completion(.success(()))
            }
        }
    }
}

// MARK: - Errors

enum EmployeeInvitationResponseServiceError: LocalizedError {
    case noCurrentUser
    case missingBusinessId
    case missingInvitationId
    case userDocumentNotFound
    case invitationNotFound
    case invitationAlreadyAnswered
    case invitationDoesNotBelongToUser
    case emailDoesNotMatchInvitation
    
    var errorDescription: String? {
        switch self {
        case .noCurrentUser:
            return "Du bist aktuell nicht eingeloggt."
        case .missingBusinessId:
            return "Diese Einladung enthält keine Business-ID."
        case .missingInvitationId:
            return "Diese Einladung enthält keine Einladungs-ID."
        case .userDocumentNotFound:
            return "Dein Nutzerprofil wurde nicht gefunden."
        case .invitationNotFound:
            return "Diese Einladung wurde nicht gefunden."
        case .invitationAlreadyAnswered:
            return "Diese Einladung wurde bereits beantwortet."
        case .invitationDoesNotBelongToUser:
            return "Diese Einladung gehört nicht zu deinem Account."
        case .emailDoesNotMatchInvitation:
            return "Diese Einladung gehört zu einer anderen E-Mail-Adresse."
        }
    }
}
