//
//  PushNotificationManager.swift
//  Stamped_App
//
//  Created by Göktu Sen on 25.05.26.
//

import Foundation
import UIKit
import UserNotifications
import FirebaseAuth
import FirebaseFirestore
import FirebaseMessaging
import Combine

final class PushNotificationManager: NSObject, ObservableObject {
    static let shared = PushNotificationManager()
    
    private let db = Firestore.firestore()
    
    private override init() {
        super.init()
    }
    
    func configure() {
        UNUserNotificationCenter.current().delegate = self
        Messaging.messaging().delegate = self
        requestPermission()
    }
    
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .badge, .sound]
        ) { granted, error in
            if let error {
                print("❌ Push permission error:", error.localizedDescription)
                return
            }
            
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
            
            print(granted ? "✅ Push erlaubt" : "⚠️ Push abgelehnt")
        }
    }
    
    func saveCurrentFCMTokenIfNeeded() {
        Messaging.messaging().token { token, error in
            if let error {
                print("❌ FCM Token Fehler:", error.localizedDescription)
                return
            }
            
            guard let token, !token.isEmpty else {
                print("⚠️ Kein FCM Token vorhanden")
                return
            }
            
            self.saveFCMToken(token)
        }
    }
    
    private func saveFCMToken(_ token: String) {
        guard let userId = Auth.auth().currentUser?.uid else {
            print("⚠️ Kein User eingeloggt, FCM Token nicht gespeichert")
            return
        }
        
        let userRef = db.collection("users").document(userId)
        
        userRef.setData([
            "fcmTokens": FieldValue.arrayUnion([token]),
            "lastFCMToken": token,
            "pushEnabled": true,
            "updatedAt": Timestamp(date: Date())
        ], merge: true) { error in
            if let error {
                print("❌ FCM Token konnte nicht gespeichert werden:", error.localizedDescription)
            } else {
                print("✅ FCM Token gespeichert")
            }
        }
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension PushNotificationManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        return [.banner, .sound, .badge]
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        print("📩 Push geöffnet:", userInfo)
    }
}

// MARK: - MessagingDelegate

extension PushNotificationManager: MessagingDelegate {
    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        guard let fcmToken, !fcmToken.isEmpty else {
            return
        }
        
        saveFCMToken(fcmToken)
    }
}
