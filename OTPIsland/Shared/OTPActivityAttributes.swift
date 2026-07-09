import ActivityKit
import Foundation

/// Shared Live Activity attributes for displaying an OTP on the Lock Screen
/// and in the Dynamic Island.
public struct OTPActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        /// The current one-time password digits.
        public var code: String
        /// Human-readable label (issuer / account / "SMS OTP").
        public var label: String
        /// Seconds remaining before the code is considered stale (TOTP) or dismissed.
        public var remainingSeconds: Int
        /// Total validity period in seconds (e.g. 30 for TOTP, 60 for SMS).
        public var period: Int
        /// Optional secondary line (account name, phone last-4, etc.).
        public var subtitle: String

        public init(
            code: String,
            label: String,
            remainingSeconds: Int,
            period: Int = 30,
            subtitle: String = ""
        ) {
            self.code = code
            self.label = label
            self.remainingSeconds = remainingSeconds
            self.period = period
            self.subtitle = subtitle
        }

        public var progress: Double {
            guard period > 0 else { return 0 }
            return max(0, min(1, Double(remainingSeconds) / Double(period)))
        }

        /// Formatted code with a mid-gap for readability: "123 456".
        public var formattedCode: String {
            let digits = code.filter(\.isNumber)
            guard digits.count >= 6 else { return code }
            let mid = digits.count / 2
            let start = digits.prefix(mid)
            let end = digits.suffix(digits.count - mid)
            return "\(start) \(end)"
        }
    }

    /// Stable identity for the Live Activity (account id or session id).
    public var activityID: String
    /// Kind of OTP being shown.
    public var source: OTPSource

    public init(activityID: String, source: OTPSource) {
        self.activityID = activityID
        self.source = source
    }
}

public enum OTPSource: String, Codable, Hashable, Sendable {
    case sms
    case totp
    case manual
}
