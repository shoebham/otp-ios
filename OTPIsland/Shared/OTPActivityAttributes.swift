import ActivityKit
import Foundation

/// Shared Live Activity attributes for displaying an OTP on the Lock Screen
/// and in the Dynamic Island.
public struct OTPActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var code: String
        public var label: String
        public var remainingSeconds: Int
        public var period: Int
        public var subtitle: String

        public init(
            code: String,
            label: String,
            remainingSeconds: Int,
            period: Int = 60,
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

        public var formattedCode: String {
            let digits = code.filter(\.isNumber)
            guard digits.count >= 6 else { return code }
            let mid = digits.count / 2
            let start = digits.prefix(mid)
            let end = digits.suffix(digits.count - mid)
            return "\(start) \(end)"
        }
    }

    public var activityID: String
    public var source: OTPLiveSource

    public init(activityID: String, source: OTPLiveSource) {
        self.activityID = activityID
        self.source = source
    }
}

public enum OTPLiveSource: String, Codable, Hashable, Sendable {
    case sms
    case notification
}
