import Foundation
import CryptoKit

/// RFC 6238 TOTP generator using Apple CryptoKit (HMAC-SHA1 / SHA256 / SHA512).
public struct TOTPGenerator: Sendable {
    public enum Algorithm: String, Codable, CaseIterable, Sendable {
        case sha1
        case sha256
        case sha512
    }

    public let secret: Data
    public let digits: Int
    public let period: Int
    public let algorithm: Algorithm

    public init(secret: Data, digits: Int = 6, period: Int = 30, algorithm: Algorithm = .sha1) {
        self.secret = secret
        self.digits = digits
        self.period = max(period, 1)
        self.algorithm = algorithm
    }

    public init?(base32Secret: String, digits: Int = 6, period: Int = 30, algorithm: Algorithm = .sha1) {
        guard let data = Base32.decode(base32Secret) else { return nil }
        self.init(secret: data, digits: digits, period: period, algorithm: algorithm)
    }

    public func code(at date: Date = .now) -> String {
        let counter = UInt64(floor(date.timeIntervalSince1970 / Double(period)))
        return code(counter: counter)
    }

    public func remainingSeconds(at date: Date = .now) -> Int {
        let elapsed = Int(date.timeIntervalSince1970) % period
        return period - elapsed
    }

    public func code(counter: UInt64) -> String {
        var bigEndian = counter.bigEndian
        let counterData = Data(bytes: &bigEndian, count: MemoryLayout<UInt64>.size)
        let hash = hmac(data: counterData)

        // Dynamic truncation (RFC 4226)
        let offset = Int(hash[hash.count - 1] & 0x0f)
        let truncated =
            (UInt32(hash[offset]) & 0x7f) << 24 |
            (UInt32(hash[offset + 1]) & 0xff) << 16 |
            (UInt32(hash[offset + 2]) & 0xff) << 8 |
            (UInt32(hash[offset + 3]) & 0xff)

        let modulus = UInt32(pow(10, Double(digits)))
        let otp = truncated % modulus
        return String(format: "%0\(digits)d", otp)
    }

    private func hmac(data: Data) -> Data {
        let key = SymmetricKey(data: secret)
        switch algorithm {
        case .sha1:
            return Data(HMAC<Insecure.SHA1>.authenticationCode(for: data, using: key))
        case .sha256:
            return Data(HMAC<SHA256>.authenticationCode(for: data, using: key))
        case .sha512:
            return Data(HMAC<SHA512>.authenticationCode(for: data, using: key))
        }
    }
}

/// Minimal Base32 (RFC 4648) decoder for TOTP secrets.
public enum Base32 {
    private static let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")

    public static func decode(_ string: String) -> Data? {
        let cleaned = string
            .uppercased()
            .filter { !$0.isWhitespace && $0 != "=" && $0 != "-" }

        var bits: UInt64 = 0
        var bitCount = 0
        var output = Data()

        for char in cleaned {
            guard let index = alphabet.firstIndex(of: char) else { return nil }
            bits = (bits << 5) | UInt64(index)
            bitCount += 5
            if bitCount >= 8 {
                bitCount -= 8
                output.append(UInt8((bits >> bitCount) & 0xff))
            }
        }
        return output.isEmpty ? nil : output
    }
}
