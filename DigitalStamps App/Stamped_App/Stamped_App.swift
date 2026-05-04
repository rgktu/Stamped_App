import SwiftUI

@main
struct StampedApp: App {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var businessStore = BusinessStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authViewModel)
                .environmentObject(businessStore)
        }
    }
}
