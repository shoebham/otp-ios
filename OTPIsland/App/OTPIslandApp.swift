import SwiftUI
import UserNotifications

@main
struct OTPIslandApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var inbox = OTPInboxViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(inbox)
                .onAppear { inbox.start() }
                .onDisappear { inbox.stop() }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        NotificationBridge.registerCategories()
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let info = response.notification.request.content.userInfo
        if let code = info[NotificationBridge.codeUserInfoKey] as? String {
            let otp = CapturedOTP(
                code: code,
                sender: (info["otp.sender"] as? String) ?? "",
                messagePreview: response.notification.request.content.body,
                source: (info["otp.source"] as? String) == "notification" ? .notification : .sms
            )
            LiveActivityBridge.present(otp: otp, duration: 60)
        }
        completionHandler()
    }
}
