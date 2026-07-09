import Foundation

/// Cross-process store for OTPs written by the Message Filter / Notification Service
/// and read by the main app + Live Activity pipeline.
public final class OTPStore: @unchecked Sendable {
    public static let shared = OTPStore()

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let maxHistory = 50

    public init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
    }

    public func save(_ otp: CapturedOTP) {
        if let data = try? encoder.encode(otp) {
            defaults.set(data, forKey: AppGroup.latestOTPKey)
        }

        var history = loadHistory()
        history.removeAll { $0.code == otp.code && $0.capturedAt.timeIntervalSince(otp.capturedAt) < 120 }
        history.insert(otp, at: 0)
        if history.count > maxHistory {
            history = Array(history.prefix(maxHistory))
        }
        if let data = try? encoder.encode(history) {
            defaults.set(data, forKey: AppGroup.historyKey)
        }
        defaults.synchronize()

        // Wake the main app if it is suspended/foregrounded.
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(AppGroup.darwinNotificationName),
            nil,
            nil,
            true
        )
    }

    public func latest() -> CapturedOTP? {
        guard let data = defaults.data(forKey: AppGroup.latestOTPKey) else { return nil }
        return try? decoder.decode(CapturedOTP.self, from: data)
    }

    public func loadHistory() -> [CapturedOTP] {
        guard let data = defaults.data(forKey: AppGroup.historyKey) else { return [] }
        return (try? decoder.decode([CapturedOTP].self, from: data)) ?? []
    }

    public func clearHistory() {
        defaults.removeObject(forKey: AppGroup.historyKey)
        defaults.removeObject(forKey: AppGroup.latestOTPKey)
        defaults.synchronize()
    }
}
