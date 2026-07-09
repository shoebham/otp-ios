import ActivityKit
import Foundation
import UserNotifications

/// Shared pipeline: extract OTP from free text → persist → Live Activity → local notification.
/// Used by Message Filter and Notification Service extensions (and the app for demos).
public enum OTPPipeline {

    public struct Result: Sendable {
        public let otp: CapturedOTP
        public let startedLiveActivity: Bool
    }

    private static let extractor = OTPExtractor()

    /// Process an inbound message/notification body.
    @discardableResult
    public static func process(
        body: String,
        sender: String,
        source: CaptureSource,
        presentLiveActivity: Bool = true,
        postLocalNotification: Bool = true,
        liveActivityDuration: TimeInterval = 60
    ) -> Result? {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        guard let extraction = extractor.extract(from: trimmed) else { return nil }

        let preview: String
        if trimmed.count > 160 {
            preview = String(trimmed.prefix(157)) + "…"
        } else {
            preview = trimmed
        }

        let otp = CapturedOTP(
            code: extraction.code,
            sender: sender,
            messagePreview: preview,
            source: source,
            issuerHint: extraction.issuerHint,
            confidence: extraction.confidence
        )

        OTPStore.shared.save(otp)

        var started = false
        if presentLiveActivity {
            started = LiveActivityBridge.present(otp: otp, duration: liveActivityDuration)
        }

        if postLocalNotification {
            NotificationBridge.postOTPNotification(otp: otp)
        }

        return Result(otp: otp, startedLiveActivity: started)
    }
}

// MARK: - Live Activity (shared, safe to call from extensions)

public enum LiveActivityBridge {
    /// Starts or replaces the OTP Live Activity. Returns false if Live Activities are off
    /// or ActivityKit rejects the request (common in some extension contexts).
    @discardableResult
    public static func present(otp: CapturedOTP, duration: TimeInterval = 60) -> Bool {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }

        let period = max(Int(duration), 1)
        let attributes = OTPActivityAttributes(
            activityID: otp.id.uuidString,
            source: otp.source == .sms ? .sms : .notification
        )
        let state = OTPActivityAttributes.ContentState(
            code: otp.code,
            label: otp.displayLabel,
            remainingSeconds: period,
            period: period,
            subtitle: Self.subtitle(for: otp)
        )
        let content = ActivityContent(
            state: state,
            staleDate: Date().addingTimeInterval(duration + 5)
        )

        // Prefer immediate request; if the system still holds a prior activity,
        // asynchronously end + retry so extensions never block on a semaphore.
        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
            CountdownUpdater.shared.start(
                code: otp.code,
                label: otp.displayLabel,
                subtitle: state.subtitle,
                period: period,
                expiry: Date().addingTimeInterval(duration)
            )
            return true
        } catch {
            Task {
                for activity in Activity<OTPActivityAttributes>.activities {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
                if let _ = try? Activity.request(attributes: attributes, content: content, pushType: nil) {
                    CountdownUpdater.shared.start(
                        code: otp.code,
                        label: otp.displayLabel,
                        subtitle: state.subtitle,
                        period: period,
                        expiry: Date().addingTimeInterval(duration)
                    )
                }
            }
            return false
        }
    }


    private static func subtitle(for otp: CapturedOTP) -> String {
        // Short caption under the code — never repeat the title (e.g. DemoBank twice).
        let fallback = otp.source == .sms ? "From Messages" : "From notification"
        let firstLine = otp.messagePreview
            .split(whereSeparator: \.isNewline)
            .map(String.init)
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        guard !firstLine.isEmpty else { return fallback }

        // Preview is only the code itself
        if firstLine.filter(\.isNumber) == otp.code { return fallback }
        // Preview is same as the label
        if firstLine.caseInsensitiveCompare(otp.displayLabel) == .orderedSame { return fallback }

        if firstLine.count > 42 {
            return String(firstLine.prefix(40)) + "…"
        }
        return firstLine
    }

    public static func endAll() {
        CountdownUpdater.shared.stop()
        for activity in Activity<OTPActivityAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}

// MARK: - Countdown ticker

final class CountdownUpdater: @unchecked Sendable {
    static let shared = CountdownUpdater()
    private var task: Task<Void, Never>?
    private let lock = NSLock()

    func start(code: String, label: String, subtitle: String, period: Int, expiry: Date) {
        lock.lock()
        task?.cancel()
        task = Task {
            while !Task.isCancelled {
                let remaining = max(0, Int(expiry.timeIntervalSinceNow.rounded(.down)))
                if remaining <= 0 {
                    LiveActivityBridge.endAll()
                    break
                }
                let state = OTPActivityAttributes.ContentState(
                    code: code,
                    label: label,
                    remainingSeconds: remaining,
                    period: period,
                    subtitle: subtitle
                )
                let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(TimeInterval(remaining + 2)))
                for activity in Activity<OTPActivityAttributes>.activities {
                    await activity.update(content)
                }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
        lock.unlock()
    }

    func stop() {
        lock.lock()
        task?.cancel()
        task = nil
        lock.unlock()
    }
}

// MARK: - Local notification (alerts user + re-opens path to Live Activity)

public enum NotificationBridge {
    public static let categoryID = "OTP_CAPTURED"
    public static let codeUserInfoKey = "otp.code"

    public static func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        registerCategories()
    }

    public static func registerCategories() {
        let pin = UNNotificationAction(identifier: "PIN_ISLAND", title: "Show on Island", options: [.foreground])
        let category = UNNotificationCategory(
            identifier: categoryID,
            actions: [pin],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    public static func postOTPNotification(otp: CapturedOTP) {
        let content = UNMutableNotificationContent()
        content.title = otp.displayLabel
        content.subtitle = "OTP ready"
        content.body = otp.formattedCode
        content.sound = .default
        content.categoryIdentifier = categoryID
        content.userInfo = [
            codeUserInfoKey: otp.code,
            "otp.id": otp.id.uuidString,
            "otp.sender": otp.sender,
            "otp.source": otp.source.rawValue
        ]
        // Time-sensitive style when available
        content.interruptionLevel = .timeSensitive

        let request = UNNotificationRequest(
            identifier: "otp-\(otp.id.uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
