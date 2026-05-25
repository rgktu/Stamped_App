import Foundation
import FirebaseAuth
import FirebaseFirestore

// MARK: - Firebase User Model

struct FirebaseUserProfile: Identifiable, Codable, Equatable {
    var id: String
    var fullName: String
    var email: String
    var phoneNumber: String
    var accountType: String
    var businessUserRole: String
    var businessId: String?
    var customerCode: String?
    var profileImageBase64: String?
    var isActive: Bool
    var createdAt: Date
    var updatedAt: Date
}

// MARK: - User Service

final class UserService {

    private let db = Firestore.firestore()
    private let usersCollection = "users"

    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }

    // MARK: - Create User Document

    func createUserDocument(
        fullName: String,
        email: String,
        accountType: String = "undecided",
        businessUserRole: String = "admin",
        birthDate: Date,
        preferredNotificationHour: Int = 15,
        completion: @escaping (Error?) -> Void
    ) {

        guard let userId = currentUserId else {
            completion(UserServiceError.noCurrentUser)
            return
        }

        let cleanEmail = email
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let emailLowercase = cleanEmail.lowercased()

        let now = Timestamp(date: Date())

        let calendar = Calendar.current

        let birthMonth = calendar.component(
            .month,
            from: birthDate
        )

        let birthDay = calendar.component(
            .day,
            from: birthDate
        )

        let data: [String: Any] = [
            "id": userId,

            "fullName": fullName,

            "email": cleanEmail,

            "emailLowercase": emailLowercase,

            "phoneNumber": "",

            "accountType": accountType,

            "businessUserRole": businessUserRole,

            "businessId": NSNull(),

            "customerCode": generateCustomerCode(),

            "profileImageBase64": NSNull(),

            "isActive": true,

            // ========================================
            // GEBURTSTAG
            // ========================================

            "birthDate": Timestamp(date: birthDate),

            "birthMonth": birthMonth,

            "birthDay": birthDay,

            // ========================================
            // PUSH
            // ========================================

            "pushNotifications": true,

            "preferredNotificationHour":
                preferredNotificationHour,

            // ========================================
            // TIMESTAMPS
            // ========================================

            "createdAt": now,

            "updatedAt": now,
        ]

        db.collection(usersCollection)
            .document(userId)
            .setData(data, merge: true) { error in
                completion(error)
            }
    }

    // MARK: - Fetch Current User

    func fetchCurrentUser(
        completion: @escaping (
            Result<FirebaseUserProfile, Error>
        ) -> Void
    ) {

        guard let userId = currentUserId else {
            completion(
                .failure(UserServiceError.noCurrentUser)
            )
            return
        }

        db.collection(usersCollection)
            .document(userId)
            .getDocument { snapshot, error in

                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot,
                      snapshot.exists,
                      let data = snapshot.data() else {

                    completion(
                        .failure(
                            UserServiceError.userDocumentNotFound
                        )
                    )

                    return
                }

                do {

                    let user = try self.mapUserProfile(
                        documentId: snapshot.documentID,
                        data: data
                    )

                    self.ensureEmailLowercaseExistsIfNeeded(
                        userId: snapshot.documentID,
                        email: user.email,
                        data: data
                    )

                    completion(.success(user))

                } catch {

                    completion(.failure(error))
                }
            }
    }

    // MARK: - Update Account Type

    func updateAccountType(
        accountType: String,
        businessUserRole: String,
        completion: @escaping (Error?) -> Void
    ) {

        guard let userId = currentUserId else {
            completion(UserServiceError.noCurrentUser)
            return
        }

        let data: [String: Any] = [
            "accountType": accountType,

            "businessUserRole": businessUserRole,

            "updatedAt": Timestamp(date: Date()),
        ]

        db.collection(usersCollection)
            .document(userId)
            .setData(data, merge: true) { error in
                completion(error)
            }
    }

    // MARK: - Update Business ID

    func updateBusinessId(
        businessId: String,
        completion: @escaping (Error?) -> Void
    ) {

        guard let userId = currentUserId else {
            completion(UserServiceError.noCurrentUser)
            return
        }

        let data: [String: Any] = [
            "businessId": businessId,

            "updatedAt": Timestamp(date: Date()),
        ]

        db.collection(usersCollection)
            .document(userId)
            .setData(data, merge: true) { error in
                completion(error)
            }
    }

    // MARK: - Update User Profile

    func updateUserProfile(
        fullName: String,
        phoneNumber: String,
        profileImageData: Data?,
        completion: @escaping (Error?) -> Void
    ) {

        guard let userId = currentUserId else {
            completion(UserServiceError.noCurrentUser)
            return
        }

        let cleanName = fullName
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        let cleanPhone = phoneNumber
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        var data: [String: Any] = [
            "fullName": cleanName,

            "phoneNumber": cleanPhone,

            "updatedAt": Timestamp(date: Date()),
        ]

        if let profileImageData {

            data["profileImageBase64"] =
                profileImageData.base64EncodedString()

        } else {

            data["profileImageBase64"] = NSNull()
        }

        db.collection(usersCollection)
            .document(userId)
            .setData(data, merge: true) { error in
                completion(error)
            }
    }

    // MARK: - Update Email in Firestore

    func updateEmailInFirestore(
        email: String,
        completion: @escaping (Error?) -> Void
    ) {

        guard let userId = currentUserId else {
            completion(UserServiceError.noCurrentUser)
            return
        }

        let cleanEmail = email
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        let data: [String: Any] = [
            "email": cleanEmail,

            "emailLowercase": cleanEmail.lowercased(),

            "updatedAt": Timestamp(date: Date()),
        ]

        db.collection(usersCollection)
            .document(userId)
            .setData(data, merge: true) { error in
                completion(error)
            }
    }

    // MARK: - Helpers

    private func mapUserProfile(
        documentId: String,
        data: [String: Any]
    ) throws -> FirebaseUserProfile {

        let id = data["id"] as? String ?? documentId

        let fullName = data["fullName"] as? String ?? ""

        let email = data["email"] as? String ?? ""

        let phoneNumber =
            data["phoneNumber"] as? String ?? ""

        let accountType =
            data["accountType"] as? String ?? "undecided"

        let businessUserRole =
            data["businessUserRole"] as? String ?? "admin"

        let businessId =
            data["businessId"] as? String

        let customerCode =
            data["customerCode"] as? String

        let profileImageBase64 =
            data["profileImageBase64"] as? String

        let isActive =
            data["isActive"] as? Bool ?? true

        let createdTimestamp =
            data["createdAt"] as? Timestamp

        let updatedTimestamp =
            data["updatedAt"] as? Timestamp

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

            createdAt:
                createdTimestamp?.dateValue() ?? Date(),

            updatedAt:
                updatedTimestamp?.dateValue() ?? Date()
        )
    }

    func validateEmployeeMembership(
        businessId: String,
        completion: @escaping (Bool) -> Void
    ) {

        guard let userId = currentUserId else {
            completion(false)
            return
        }

        let cleanBusinessId = businessId
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !cleanBusinessId.isEmpty else {
            completion(false)
            return
        }

        db.collection("businesses")
            .document(cleanBusinessId)
            .collection("employees")
            .document(userId)
            .getDocument { snapshot, error in

                if let error {

                    print(
                        "Employee Membership Check Fehler: \(error.localizedDescription)"
                    )

                    completion(false)

                    return
                }

                guard let data = snapshot?.data(),
                      snapshot?.exists == true else {

                    completion(false)

                    return
                }

                let isActive =
                    data["isActive"] as? Bool ?? false

                completion(isActive)
            }
    }

    func resetCurrentUserToCustomer(
        completion: @escaping (Error?) -> Void
    ) {

        guard let userId = currentUserId else {
            completion(UserServiceError.noCurrentUser)
            return
        }

        let data: [String: Any] = [
            "accountType": "customer",

            "businessUserRole": "admin",

            "businessId": FieldValue.delete(),

            "updatedAt": Timestamp(date: Date()),
        ]

        db.collection(usersCollection)
            .document(userId)
            .setData(data, merge: true) { error in
                completion(error)
            }
    }

    private func ensureEmailLowercaseExistsIfNeeded(
        userId: String,
        email: String,
        data: [String: Any]
    ) {

        let existingEmailLowercase =
            data["emailLowercase"] as? String ?? ""

        let cleanEmail = email
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard existingEmailLowercase.isEmpty,
              !cleanEmail.isEmpty else {
            return
        }

        db.collection(usersCollection)
            .document(userId)
            .setData([
                "emailLowercase":
                    cleanEmail.lowercased(),

                "updatedAt":
                    Timestamp(date: Date()),
            ], merge: true)
    }

    private func generateCustomerCode() -> String {

        String(
            Int.random(
                in: 10_000_000...99_999_999
            )
        )
    }
}

// MARK: - User Service Error

enum UserServiceError: LocalizedError {

    case noCurrentUser

    case userDocumentNotFound

    case invalidUserData

    var errorDescription: String? {

        switch self {

        case .noCurrentUser:
            return "Es ist kein eingeloggter Firebase-User vorhanden."

        case .userDocumentNotFound:
            return "Das User-Dokument wurde in Firestore nicht gefunden."

        case .invalidUserData:
            return "Die User-Daten in Firestore sind ungültig."
        }
    }
}
