import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            CaptureOTPView()
                .tabItem {
                    Label("Capture", systemImage: "text.viewfinder")
                }

            AccountsView()
                .tabItem {
                    Label("Authenticator", systemImage: "lock.shield")
                }

            AboutView()
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .tint(.orange)
    }
}

#Preview {
    RootView()
        .environmentObject(AccountStore())
        .environmentObject(LiveActivityManager.shared)
}
