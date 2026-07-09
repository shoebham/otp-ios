import SwiftUI

@main
struct OTPIslandApp: App {
    @StateObject private var accountStore = AccountStore()
    @StateObject private var liveActivity = LiveActivityManager.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(accountStore)
                .environmentObject(liveActivity)
        }
    }
}
