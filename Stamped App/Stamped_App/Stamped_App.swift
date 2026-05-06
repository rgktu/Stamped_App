import SwiftUI

@main
struct StampedApp: App {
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
