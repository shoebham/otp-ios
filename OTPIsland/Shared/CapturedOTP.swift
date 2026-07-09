import Foundation

/// An OTP captured from an SMS (Message Filter) or a push notification body.
public struct CapturedOTP: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var code: String
    public var sender: String
    public var messagePreview: String
    public var source: CaptureSource
    public var capturedAt: Date
    public var issuerHint: String?
    public var confidence: Double

    public init(
        id: UUID = UUID(),
        code: String,
        sender: String,
        messagePreview: String,
        source: CaptureSource,
        capturedAt: Date = .now,
        issuerHint: String? = nil,
        confidence: Double = 0
    ) {
        self.id = id
        self.code = code
        self.sender = sender
        self.messagePreview = messagePreview
        self.source = source
        self.capturedAt = capturedAt
        self.issuerHint = issuerHint
        self.confidence = confidence
    }

    public var displayLabel: String {
        if let issuerHint, !issuerHint.isEmpty { return issuerHint }
        if !sender.isEmpty { return sender }
        return source == .sms ? "SMS OTP" : "Notification OTP"
    }

    public var formattedCode: String {
        let digits = code.filter(\.isNumber)
        guard digits.count >= 6 else { return code }
        let mid = digits.count / 2
        return "\(digits.prefix(mid)) \(digits.suffix(digits.count - mid))"
    }
}

public enum CaptureSource: String, Codable, Hashable, Sendable {
    case sms
    case notification
}
