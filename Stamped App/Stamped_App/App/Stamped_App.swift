import SwiftUI
import FirebaseCore
import FirebaseMessaging
import UserNotifications
import FirebaseFirestore
import FirebaseAuth

@main
struct StampedApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self)
    var delegate

    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var businessStore = BusinessStore()
    @StateObject private var shopStore = ShopStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authViewModel)
                .environmentObject(businessStore)
                .environmentObject(shopStore)
        }
    }
}

// ========================================
// APP DELEGATE
// ========================================

class AppDelegate: NSObject,
                   UIApplicationDelegate,
                   UNUserNotificationCenterDelegate,
                   MessagingDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions:
        [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {

        FirebaseApp.configure()

        // ========================================
        // PUSH ERLAUBNIS
        // ========================================

        UNUserNotificationCenter.current().delegate = self

        let options: UNAuthorizationOptions = [
            .alert,
            .badge,
            .sound,
        ]

        UNUserNotificationCenter.current()
            .requestAuthorization(options: options) {
                granted, error in

                if let error = error {
                    print("❌ Push Fehler:")
                    print(error)
                    return
                }

                print("✅ Push erlaubt: \(granted)")

                guard let uid = Auth.auth().currentUser?.uid else {
                    print("❌ Kein User eingeloggt")
                    return
                }

                Firestore.firestore()
                    .collection("users")
                    .document(uid)
                    .setData([
                        "pushNotifications": granted,
                    ], merge: true)

                print("✅ Push Einstellung gespeichert")
            }

        application.registerForRemoteNotifications()

        Messaging.messaging().delegate = self

        // ========================================
        // MANUELLER FCM TOKEN
        // ========================================

        Messaging.messaging().token { token, error in

            if let error = error {
                print("❌ FCM Fehler:")
                print(error)
                return
            }

            guard let token = token else {
                print("❌ Kein Token")
                return
            }

            print("🔥 MANUELLER FCM TOKEN:")
            print(token)

            guard let uid = Auth.auth().currentUser?.uid else {
                print("❌ Kein User eingeloggt")
                return
            }

            let db = Firestore.firestore()

            db
                .collection("users")
                .document(uid)
                .setData([
                    "fcmTokens": FieldValue.arrayUnion([token]),
                ], merge: true)

            print("✅ Token gespeichert")
        }

        return true
    }

    // ========================================
    // FCM TOKEN AUTOMATISCH
    // ========================================

    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {

        guard let token = fcmToken else {
            return
        }

        print("🔥 FCM TOKEN:")
        print(token)

        guard let uid = Auth.auth().currentUser?.uid else {
            print("❌ Kein User eingeloggt")
            return
        }

        let db = Firestore.firestore()

        db
            .collection("users")
            .document(uid)
            .setData([
                "fcmTokens": FieldValue.arrayUnion([token]),
            ], merge: true)

        print("✅ Token gespeichert")
    }

    // ========================================
    // PUSH WÄHREND APP OFFEN
    // ========================================

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler:
        @escaping (UNNotificationPresentationOptions) -> Void
    ) {

        completionHandler([
            .banner,
            .sound,
            .badge,
        ])
    }
}
