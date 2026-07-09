import Foundation

/// Shared App Group used by the main app, Message Filter, Notification Service, and Widget.
public enum AppGroup {
    public static let identifier = "group.com.shoebham.OTPIsland"

    public static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }

    public static let latestOTPKey = "latestOTP.v1"
    public static let historyKey = "otpHistory.v1"
    public static let darwinNotificationName = "com.shoebham.OTPIsland.otpDetected" as CFString
}
