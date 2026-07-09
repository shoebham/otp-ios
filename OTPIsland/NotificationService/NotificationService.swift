import UserNotifications
import OSLog

private let log = Logger(subsystem: "com.shoebham.OTPIsland", category: "NotificationService")

/// Processes **this app's** remote (or local mutable-content) notifications.
/// When the payload body contains an OTP, extract it and pin to Dynamic Island / Lock Screen.
///
/// Note: iOS does not deliver other apps' notifications (Messages, banks, etc.) here.
/// SMS OTPs are handled by the Message Filter extension instead.
class NotificationService: UNNotificationServiceExtension {
    private var contentHandler: ((UNNotificationContent) -> Void)?
    private var bestAttemptContent: UNMutableNotificationContent?

    override func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) {
        self.contentHandler = contentHandler
        bestAttemptContent = (request.content.mutableCopy() as? UNMutableNotificationContent)

        guard let bestAttemptContent else {
            contentHandler(request.content)
            return
        }

        let body = bestAttemptContent.body
        let title = bestAttemptContent.title
        let combined = [title, bestAttemptContent.subtitle, body]
            .filter { !$0.isEmpty }
            .joined(separator: "\n")

        if let result = OTPPipeline.process(
            body: combined,
            sender: title,
            source: .notification,
            presentLiveActivity: true,
            postLocalNotification: false, // already showing a notification
            liveActivityDuration: 60
        ) {
            log.info("Captured notification OTP")
            bestAttemptContent.title = result.otp.displayLabel
            bestAttemptContent.subtitle = "OTP ready"
            bestAttemptContent.body = result.otp.formattedCode
            bestAttemptContent.sound = .default
            bestAttemptContent.interruptionLevel = .timeSensitive
            bestAttemptContent.userInfo[NotificationBridge.codeUserInfoKey] = result.otp.code
        }

        contentHandler(bestAttemptContent)
    }

    override func serviceExtensionTimeWillExpire() {
        if let contentHandler, let bestAttemptContent {
            contentHandler(bestAttemptContent)
        }
    }
}
