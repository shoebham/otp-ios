import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            InboxView()
                .tabItem { Label("Inbox", systemImage: "message.badge.filled.fill") }

            SetupView()
                .tabItem { Label("Setup", systemImage: "gearshape.2") }

            AboutView()
                .tabItem { Label("About", systemImage: "info.circle") }
        }
        .tint(.orange)
    }
}
