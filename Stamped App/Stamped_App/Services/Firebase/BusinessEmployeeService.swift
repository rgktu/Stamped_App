import Foundation
import FirebaseAuth
import FirebaseFirestore

final class BusinessEmployeeService {
    
    private let db = Firestore.firestore()
    
    // MARK: - Paths
    
    private func businessRef(_ businessId: String) -> DocumentReference {
        db.collection("businesses").document(businessId)
    }
    
    private func employeesRef(_ businessId: String) -> CollectionReference {
        businessRef(businessId).collection("employees")
    }
    
    private func invitationsRef(_ businessId: String) -> CollectionReference {
        businessRef(businessId).collection("employeeInvitations")
    }
    
    private func usersRef() -> CollectionReference {
        db.collection("users")
    }
    
    private func userNotificationsRef(_ userId: String) -> CollectionReference {
        usersRef()
            .document(userId)
            .collection("notifications")
    }
    
    // MARK: - Live Employees
    
    func listenToEmployees(
        businessId: String?,
        onUpdate: @escaping ([Employee]) -> Void,
        onError: @escaping (String) -> Void
    ) -> ListenerRegistration? {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            onError("Keine Business-ID für Mitarbeiter gefunden.")
            return nil
        }
        
        return employeesRef(cleanBusinessId)
            .whereField("isActive", isEqualTo: true)
            .addSnapshotListener { snapshot, error in
                if let error {
                    onError(error.localizedDescription)
                    return
                }
                
                let employees = snapshot?.documents.compactMap { document in
                    self.employee(from: document)
                } ?? []
                
                let sortedEmployees = employees.sorted {
                    $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }
                
                onUpdate(sortedEmployees)
            }
    }
    
    // MARK: - Live Pending Invitations
    
    func listenToPendingInvitations(
        businessId: String?,
        onUpdate: @escaping ([EmployeeInvitation]) -> Void,
        onError: @escaping (String) -> Void
    ) -> ListenerRegistration? {
        listenToInvitations(
            businessId: businessId,
            onUpdate: onUpdate,
            onError: onError
        )
    }
    
    // MARK: - Live Invitations
    
    func listenToInvitations(
        businessId: String?,
        onUpdate: @escaping ([EmployeeInvitation]) -> Void,
        onError: @escaping (String) -> Void
    ) -> ListenerRegistration? {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            onError("Keine Business-ID für Einladungen gefunden.")
            return nil
        }
        
        return invitationsRef(cleanBusinessId)
            .whereField("status", isEqualTo: "pending")
            .addSnapshotListener { snapshot, error in
                if let error {
                    onError(error.localizedDescription)
                    return
                }
                
                let invitations = snapshot?.documents.compactMap { document in
                    self.invitation(from: document)
                } ?? []
                
                let sortedInvitations = invitations.sorted {
                    $0.createdAt > $1.createdAt
                }
                
                onUpdate(sortedInvitations)
            }
    }
    
    // MARK: - Create Invitation
    
    func createInvitation(
        businessId: String?,
        businessName: String,
        email: String,
        role: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let ownerId = Auth.auth().currentUser?.uid else {
            completion(.failure(BusinessEmployeeServiceError.noCurrentUser))
            return
        }
        
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        let cleanBusinessName = businessName
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let cleanEmail = email
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        
        let cleanRole = readableRole(
            role.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessEmployeeServiceError.missingBusinessId))
            return
        }
        
        guard isValidEmail(cleanEmail) else {
            completion(.failure(BusinessEmployeeServiceError.invalidEmail))
            return
        }
        
        guard !cleanRole.isEmpty else {
            completion(.failure(BusinessEmployeeServiceError.missingRole))
            return
        }
        
        findUserByEmail(cleanEmail) { [weak self] result in
            guard let self else { return }
            
            switch result {
            case .failure(let error):
                completion(.failure(error))
                
            case .success(let invitedUser):
                if invitedUser.userId == ownerId {
                    completion(.failure(BusinessEmployeeServiceError.cannotInviteYourself))
                    return
                }
                
                self.checkIfAlreadyEmployee(
                    businessId: cleanBusinessId,
                    userId: invitedUser.userId
                ) { employeeResult in
                    switch employeeResult {
                    case .failure(let error):
                        completion(.failure(error))
                        
                    case .success(let isAlreadyEmployee):
                        if isAlreadyEmployee {
                            completion(.failure(BusinessEmployeeServiceError.alreadyEmployee))
                            return
                        }
                        
                        self.checkForExistingPendingInvitation(
                            businessId: cleanBusinessId,
                            email: cleanEmail
                        ) { existingResult in
                            switch existingResult {
                            case .failure(let error):
                                completion(.failure(error))
                                
                            case .success(let alreadyExists):
                                if alreadyExists {
                                    completion(.failure(BusinessEmployeeServiceError.invitationAlreadyExists))
                                    return
                                }
                                
                                self.saveInvitationAndNotification(
                                    businessId: cleanBusinessId,
                                    businessName: cleanBusinessName.isEmpty ? "Geschäft" : cleanBusinessName,
                                    email: cleanEmail,
                                    role: cleanRole,
                                    invitedUserId: invitedUser.userId,
                                    invitedUserName: invitedUser.fullName,
                                    invitedByUserId: ownerId,
                                    completion: completion
                                )
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Delete Employee
    
    func deleteEmployee(
        businessId: String?,
        employee: Employee,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            completion(.failure(BusinessEmployeeServiceError.noCurrentUser))
            return
        }
        
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessEmployeeServiceError.missingBusinessId))
            return
        }
        
        let cleanEmployeeUserId = employee.userId
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanEmployeeUserId.isEmpty else {
            completion(.failure(BusinessEmployeeServiceError.employeeUserIdMissing))
            return
        }
        
        guard cleanEmployeeUserId != currentUserId else {
            completion(.failure(BusinessEmployeeServiceError.cannotRemoveYourself))
            return
        }
        
        businessRef(cleanBusinessId).getDocument { [weak self] businessSnapshot, businessError in
            guard let self else { return }
            
            if let businessError {
                completion(.failure(businessError))
                return
            }
            
            let ownerId = (businessSnapshot?.data()?["ownerId"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard ownerId == currentUserId else {
                completion(.failure(BusinessEmployeeServiceError.onlyOwnerCanRemoveEmployees))
                return
            }
            
            let employeeDocumentRef = self.employeesRef(cleanBusinessId)
                .document(cleanEmployeeUserId)
            
            employeeDocumentRef.getDocument { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard snapshot?.exists == true else {
                    completion(.failure(BusinessEmployeeServiceError.employeeNotFound))
                    return
                }
                
                let batch = self.db.batch()
                
                batch.setData([
                    "isActive": false,
                    "removedAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: employeeDocumentRef, merge: true)
                
                batch.setData([
                    "employeesCount": FieldValue.increment(Int64(-1)),
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: self.businessRef(cleanBusinessId), merge: true)
                
                batch.commit { commitError in
                    if let commitError {
                        completion(.failure(commitError))
                        return
                    }
                    
                    self.resetRemovedEmployeeUserIfAllowed(
                        userId: cleanEmployeeUserId,
                        businessId: cleanBusinessId
                    ) { resetResult in
                        switch resetResult {
                        case .success:
                            completion(.success(()))
                            
                        case .failure(let resetError):
                            completion(.failure(resetError))
                        }
                    }
                }
            }
        }
    }
    
    private func resetRemovedEmployeeUserIfAllowed(
        userId: String,
        businessId: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let userRef = usersRef().document(userId)
        
        userRef.getDocument { snapshot, error in
            if let error {
                completion(.failure(error))
                return
            }
            
            let userBusinessId = (snapshot?.data()?["businessId"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard userBusinessId == businessId else {
                completion(.success(()))
                return
            }
            
            userRef.setData([
                "accountType": "customer",
                "businessUserRole": FieldValue.delete(),
                "businessId": FieldValue.delete(),
                "updatedAt": FieldValue.serverTimestamp()
            ], merge: true) { error in
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
        }
    }
    
    // MARK: - Cancel Invitation
    
    func cancelInvitation(
        businessId: String?,
        invitation: EmployeeInvitation,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanBusinessId = businessId?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard !cleanBusinessId.isEmpty else {
            completion(.failure(BusinessEmployeeServiceError.missingBusinessId))
            return
        }
        
        let invitationId = invitation.id.uuidString
        let invitationDocumentRef = invitationsRef(cleanBusinessId).document(invitationId)
        
        invitationDocumentRef.getDocument { [weak self] snapshot, error in
            guard let self else { return }
            
            if let error {
                completion(.failure(error))
                return
            }
            
            guard let invitationData = snapshot?.data() else {
                completion(.failure(BusinessEmployeeServiceError.invitationNotFound))
                return
            }
            
            let invitedUserId = (invitationData["invitedUserId"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            let notificationId = (invitationData["notificationId"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            let batch = self.db.batch()
            
            batch.setData([
                "status": "cancelled",
                "cancelledAt": FieldValue.serverTimestamp(),
                "updatedAt": FieldValue.serverTimestamp()
            ], forDocument: invitationDocumentRef, merge: true)
            
            if !invitedUserId.isEmpty && !notificationId.isEmpty {
                let notificationRef = self.userNotificationsRef(invitedUserId)
                    .document(notificationId)
                
                batch.setData([
                    "invitationStatus": "cancelled",
                    "title": "Einladung wurde zurückgezogen",
                    "message": "Die Einladung für \(invitationData["businessName"] as? String ?? "dieses Geschäft") wurde zurückgezogen.",
                    "isRead": false,
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: notificationRef, merge: true)
            }
            
            batch.setData([
                "employeeInvitationsCount": FieldValue.increment(Int64(-1)),
                "updatedAt": FieldValue.serverTimestamp()
            ], forDocument: self.businessRef(cleanBusinessId), merge: true)
            
            batch.commit { error in
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
        }
    }
    
    // MARK: - Find User
    
    private func findUserByEmail(
        _ email: String,
        completion: @escaping (Result<(userId: String, fullName: String), Error>) -> Void
    ) {
        let cleanEmail = email
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        
        usersRef()
            .whereField("emailLowercase", isEqualTo: cleanEmail)
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                if let document = snapshot?.documents.first {
                    let data = document.data()
                    let fullName = data["fullName"] as? String ?? "Mitarbeiter"
                    completion(.success((userId: document.documentID, fullName: fullName)))
                    return
                }
                
                self.findUserByOriginalEmailFallback(cleanEmail, completion: completion)
            }
    }
    
    private func findUserByOriginalEmailFallback(
        _ email: String,
        completion: @escaping (Result<(userId: String, fullName: String), Error>) -> Void
    ) {
        usersRef()
            .whereField("email", isEqualTo: email)
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let document = snapshot?.documents.first else {
                    completion(.failure(BusinessEmployeeServiceError.userNotFound))
                    return
                }
                
                let data = document.data()
                let fullName = data["fullName"] as? String ?? "Mitarbeiter"
                
                document.reference.setData([
                    "emailLowercase": email.lowercased(),
                    "updatedAt": FieldValue.serverTimestamp()
                ], merge: true)
                
                completion(.success((userId: document.documentID, fullName: fullName)))
            }
    }
    
    // MARK: - Duplicate Checks
    
    private func checkIfAlreadyEmployee(
        businessId: String,
        userId: String,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        employeesRef(businessId)
            .document(userId)
            .getDocument { snapshot, error in
                if let error {
                    completion(.failure(error))
                    return
                }
                
                let isActive = snapshot?.data()?["isActive"] as? Bool ?? false
                completion(.success(snapshot?.exists == true && isActive))
            }
    }
    
    private func checkForExistingPendingInvitation(
        businessId: String,
        email: String,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        invitationsRef(businessId)
            .whereField("email", isEqualTo: email.lowercased())
            .whereField("status", isEqualTo: "pending")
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
    
    // MARK: - Save Invitation + Notification
    
    private func saveInvitationAndNotification(
        businessId: String,
        businessName: String,
        email: String,
        role: String,
        invitedUserId: String,
        invitedUserName: String,
        invitedByUserId: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let invitationId = UUID().uuidString
        let notificationId = UUID().uuidString
        
        let invitationRef = invitationsRef(businessId)
            .document(invitationId)
        
        let notificationRef = userNotificationsRef(invitedUserId)
            .document(notificationId)
        
        let now = FieldValue.serverTimestamp()
        
        let invitationData: [String: Any] = [
            "id": invitationId,
            "businessId": businessId,
            "businessName": businessName,
            "email": email.lowercased(),
            "role": role,
            "status": "pending",
            "invitedUserId": invitedUserId,
            "invitedUserName": invitedUserName,
            "invitedByUserId": invitedByUserId,
            "notificationId": notificationId,
            "createdAt": now,
            "updatedAt": now
        ]
        
        let notificationData: [String: Any] = [
            "id": notificationId,
            "kind": "invitation",
            "title": "Einladung von \(businessName)",
            "message": "Du wurdest als Mitarbeiter für \(businessName) eingeladen. Du kannst die Einladung hier annehmen oder ablehnen.",
            "createdAt": now,
            "isRead": false,
            "relatedTitle": businessName,
            "sourceKey": "employeeInvitation_\(invitationId)",
            "businessId": businessId,
            "businessName": businessName,
            "invitationId": invitationId,
            "invitationStatus": "pending",
            "role": role,
            "updatedAt": now
        ]
        
        let batch = db.batch()
        
        batch.setData(invitationData, forDocument: invitationRef, merge: true)
        batch.setData(notificationData, forDocument: notificationRef, merge: true)
        batch.setData([
            "employeeInvitationsCount": FieldValue.increment(Int64(1)),
            "updatedAt": now
        ], forDocument: businessRef(businessId), merge: true)
        
        batch.commit { error in
            if let error {
                completion(.failure(error))
            } else {
                completion(.success(()))
            }
        }
    }
    
    // MARK: - Mapping
    
    private func employee(from document: QueryDocumentSnapshot) -> Employee? {
        let data = document.data()
        
        let userId = (data["userId"] as? String ?? document.documentID)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let idString = data["id"] as? String ?? userId
        let id = UUID(uuidString: idString) ?? UUID()
        
        return Employee(
            id: id,
            userId: userId,
            name: data["name"] as? String ?? "Mitarbeiter",
            email: data["email"] as? String ?? "",
            role: readableRole(data["role"] as? String ?? "Mitarbeiter")
        )
    }
    
    private func invitation(from document: QueryDocumentSnapshot) -> EmployeeInvitation? {
        let data = document.data()
        
        let idString = data["id"] as? String ?? document.documentID
        let id = UUID(uuidString: idString) ?? UUID()
        
        let statusRaw = (data["status"] as? String ?? "pending")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        
        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        
        return EmployeeInvitation(
            id: id,
            email: data["email"] as? String ?? "",
            role: readableRole(data["role"] as? String ?? "Mitarbeiter"),
            status: readableStatus(statusRaw),
            createdAt: createdAt
        )
    }
    
    // MARK: - Text Helpers
    
    private func readableRole(_ role: String) -> String {
        let cleanRole = role.trimmingCharacters(in: .whitespacesAndNewlines)
        
        switch cleanRole.lowercased() {
        case "manager":
            return "Manager"
        case "staff":
            return "Mitarbeiter"
        case "mitarbeiter":
            return "Mitarbeiter"
        default:
            return cleanRole.isEmpty ? "Mitarbeiter" : cleanRole
        }
    }
    
    private func readableStatus(_ status: String) -> String {
        switch status.lowercased() {
        case "pending":
            return "Ausstehend"
        case "accepted":
            return "Angenommen"
        case "declined":
            return "Abgelehnt"
        case "cancelled":
            return "Abgebrochen"
        default:
            return status
        }
    }
    
    // MARK: - Validation
    
    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        
        return value.range(
            of: pattern,
            options: .regularExpression
        ) != nil
    }
}

// MARK: - Errors

enum BusinessEmployeeServiceError: LocalizedError {
    case noCurrentUser
    case missingBusinessId
    case invalidEmail
    case missingRole
    case userNotFound
    case cannotInviteYourself
    case invitationAlreadyExists
    case alreadyEmployee
    case invitationNotFound
    case employeeUserIdMissing
    case employeeNotFound
    case cannotRemoveYourself
    case onlyOwnerCanRemoveEmployees
    
    var errorDescription: String? {
        switch self {
        case .noCurrentUser:
            return "Du bist aktuell nicht eingeloggt."
        case .missingBusinessId:
            return "Keine Business-ID gefunden."
        case .invalidEmail:
            return "Bitte gib eine gültige E-Mail-Adresse ein."
        case .missingRole:
            return "Bitte wähle eine Rolle aus."
        case .userNotFound:
            return "Für diese E-Mail wurde kein Stamped-Account gefunden. Der Nutzer muss zuerst einen Account erstellen."
        case .cannotInviteYourself:
            return "Du kannst dich nicht selbst als Mitarbeiter einladen."
        case .invitationAlreadyExists:
            return "Für diese E-Mail gibt es bereits eine offene Einladung."
        case .alreadyEmployee:
            return "Dieser Nutzer ist bereits Mitarbeiter in diesem Geschäft."
        case .invitationNotFound:
            return "Diese Einladung wurde nicht gefunden."
        case .employeeUserIdMissing:
            return "Die User-ID dieses Mitarbeiters fehlt."
        case .employeeNotFound:
            return "Dieser Mitarbeiter wurde nicht gefunden."
        case .cannotRemoveYourself:
            return "Du kannst dich nicht selbst als Mitarbeiter entfernen."
        case .onlyOwnerCanRemoveEmployees:
            return "Nur der Inhaber kann Mitarbeiter entfernen."
        }
    }
}
