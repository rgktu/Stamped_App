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

        UNUserNotificationCenter.current().delegate = self
        Messaging.messaging().delegate = self

        let options: UNAuthorizationOptions = [
            .alert,
            .badge,
            .sound,
        ]

        UNUserNotificationCenter.current()
            .requestAuthorization(options: options) { granted, error in

                if let error = error {
                    print("❌ Push Fehler:")
                    print(error)
                    return
                }

                print("✅ Push erlaubt: \(granted)")

                DispatchQueue.main.async {
                    application.registerForRemoteNotifications()
                }

                self.savePushSetting(granted)
            }

        return true
    }

    // ========================================
    // APNS TOKEN
    // ========================================

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken

        print("✅ APNS Token gesetzt")

        fetchAndSaveFCMToken()
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("❌ APNS Registrierung fehlgeschlagen:")
        print(error.localizedDescription)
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

        print("🔥 FCM TOKEN AUTOMATISCH:")
        print(token)

        saveFCMToken(token)
    }

    // ========================================
    // TOKEN LADEN NACH APNS
    // ========================================

    private func fetchAndSaveFCMToken() {
        Messaging.messaging().token { token, error in

            if let error = error {
                print("❌ FCM Fehler nach APNS:")
                print(error)
                return
            }

            guard let token = token else {
                print("❌ Kein FCM Token nach APNS")
                return
            }

            print("🔥 FCM TOKEN NACH APNS:")
            print(token)

            self.saveFCMToken(token)
        }
    }

    // ========================================
    // PUSH EINSTELLUNG SPEICHERN
    // ========================================

    private func savePushSetting(_ granted: Bool) {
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

    // ========================================
    // FCM TOKEN SPEICHERN
    // ========================================

    private func saveFCMToken(_ token: String) {
        guard let uid = Auth.auth().currentUser?.uid else {
            print("❌ Kein User eingeloggt")
            return
        }

        Firestore.firestore()
            .collection("users")
            .document(uid)
            .setData([
                "fcmTokens": FieldValue.arrayUnion([token]),
            ], merge: true)

        print("✅ FCM Token gespeichert")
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
