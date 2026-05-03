import SwiftUI

@main
struct DigitalStampsApp: App {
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
