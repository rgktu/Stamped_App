import SwiftUI
import FirebaseCore

@main
struct StampedApp: App {
    
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var businessStore = BusinessStore()
    @StateObject private var shopStore = ShopStore()
    
    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authViewModel)
                .environmentObject(businessStore)
                .environmentObject(shopStore)
        }
    }
}
