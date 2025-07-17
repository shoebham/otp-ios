import SwiftUI

@main
struct OTPDisplayerApp: App {
    let notificationManager = NotificationManager()

    init() {
        notificationManager.requestAuthorization()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
