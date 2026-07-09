import Foundation
import NaturalLanguage

/// Extracts one-time passwords from free-form text using native Apple
/// NaturalLanguage tokenization plus targeted regex patterns.
///
/// Design notes:
/// - Prefer 4–8 digit codes that appear near OTP-related keywords.
/// - Fall back to the most OTP-like number sequence in the message.
/// - Never return phone numbers, years, or amounts when avoidable.
public struct OTPExtractor: Sendable {

    public init() {}

    private static let keywordHints: [String] = [
        "otp", "code", "passcode", "password", "verification",
        "verify", "authenticate", "authentication", "login",
        "signin", "sign-in", "security", "pin", "token",
        "one-time", "onetime", "2fa", "mfa", "auth"
    ]

    /// Primary digit-run patterns, ordered by preference.
    private static let codePatterns: [NSRegularExpression] = {
        let raw = [
            #"(?<![0-9])([0-9]{6})(?![0-9])"#,          // classic 6-digit
            #"(?<![0-9])([0-9]{4})(?![0-9])"#,          // 4-digit
            #"(?<![0-9])([0-9]{8})(?![0-9])"#,          // 8-digit
            #"(?<![0-9])([0-9]{5})(?![0-9])"#,          // 5-digit
            #"(?<![0-9])([0-9]{7})(?![0-9])"#,          // 7-digit
            #"(?<![0-9A-Za-z])([0-9]{3}[\s\-][0-9]{3})(?![0-9A-Za-z])"#, // 123-456 / 123 456
        ]
        return raw.compactMap { try? NSRegularExpression(pattern: $0, options: []) }
    }()

    public struct ExtractionResult: Equatable, Sendable {
        public let code: String
        public let issuerHint: String?
        public let confidence: Double
    }

    public func extract(from message: String) -> ExtractionResult? {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let lowered = trimmed.lowercased()
        let hasKeyword = Self.keywordHints.contains { lowered.contains($0) }
        let issuerHint = detectIssuer(in: trimmed)

        // 1) Keyword-proximate candidates score higher.
        if let nearKeyword = bestCodeNearKeywords(in: trimmed, hasKeyword: hasKeyword) {
            return ExtractionResult(
                code: nearKeyword.code,
                issuerHint: issuerHint,
                confidence: nearKeyword.confidence
            )
        }

        // 2) NaturalLanguage tokenization pass for number-like tokens.
        if let fromNL = extractWithNaturalLanguage(from: trimmed, hasKeyword: hasKeyword) {
            return ExtractionResult(
                code: fromNL,
                issuerHint: issuerHint,
                confidence: hasKeyword ? 0.75 : 0.55
            )
        }

        // 3) Global regex fallback.
        if let fallback = firstCode(in: trimmed) {
            return ExtractionResult(
                code: fallback,
                issuerHint: issuerHint,
                confidence: hasKeyword ? 0.65 : 0.4
            )
        }

        return nil
    }

    public func extractCode(from message: String) -> String? {
        extract(from: message)?.code
    }

    // MARK: - NaturalLanguage (native Apple model stack)

    private func extractWithNaturalLanguage(from message: String, hasKeyword: Bool) -> String? {
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = message

        var numericTokens: [(String, Range<String.Index>)] = []
        tokenizer.enumerateTokens(in: message.startIndex..<message.endIndex) { range, _ in
            let token = String(message[range])
            let digits = token.filter(\.isNumber)
            if digits.count >= 4 && digits.count <= 8, isPlausibleOTP(digits) {
                numericTokens.append((digits, range))
            }
            return true
        }

        // Prefer tokens that sit near OTP keywords in the same sentence.
        if hasKeyword, let best = numericTokens.max(by: { lhs, rhs in
            keywordProximityScore(message: message, range: lhs.1)
                < keywordProximityScore(message: message, range: rhs.1)
        }) {
            return best.0
        }

        // Prefer 6-digit codes.
        if let six = numericTokens.first(where: { $0.0.count == 6 }) {
            return six.0
        }
        return numericTokens.first?.0
    }

    private func keywordProximityScore(message: String, range: Range<String.Index>) -> Int {
        let windowStart = message.index(range.lowerBound, offsetBy: -40, limitedBy: message.startIndex) ?? message.startIndex
        let windowEnd = message.index(range.upperBound, offsetBy: 40, limitedBy: message.endIndex) ?? message.endIndex
        let window = message[windowStart..<windowEnd].lowercased()
        return Self.keywordHints.reduce(0) { partial, hint in
            partial + (window.contains(hint) ? 1 : 0)
        }
    }

    // MARK: - Regex helpers

    private func bestCodeNearKeywords(in message: String, hasKeyword: Bool) -> (code: String, confidence: Double)? {
        guard hasKeyword else { return nil }
        let ns = message as NSString
        let full = NSRange(location: 0, length: ns.length)

        var candidates: [(code: String, score: Int)] = []
        for pattern in Self.codePatterns {
            for match in pattern.matches(in: message, options: [], range: full) {
                let range = match.numberOfRanges > 1 ? match.range(at: 1) : match.range
                guard range.location != NSNotFound else { continue }
                let raw = ns.substring(with: range)
                let code = raw.filter(\.isNumber)
                guard isPlausibleOTP(code) else { continue }

                // Score by keyword proximity + preferred length (6 wins).
                let start = max(0, range.location - 48)
                let len = min(ns.length - start, range.length + 96)
                let window = ns.substring(with: NSRange(location: start, length: len)).lowercased()
                var score = Self.keywordHints.reduce(0) { $0 + (window.contains($1) ? 3 : 0) }
                if code.count == 6 { score += 5 }
                else if code.count == 4 || code.count == 8 { score += 2 }
                candidates.append((code, score))
            }
        }

        guard let best = candidates.max(by: { $0.score < $1.score }), best.score > 0 else {
            return nil
        }
        let confidence = min(0.99, 0.7 + Double(best.score) * 0.03)
        return (best.code, confidence)
    }

    private func firstCode(in message: String) -> String? {
        let ns = message as NSString
        let full = NSRange(location: 0, length: ns.length)
        for pattern in Self.codePatterns {
            if let match = pattern.firstMatch(in: message, options: [], range: full) {
                let range = match.numberOfRanges > 1 ? match.range(at: 1) : match.range
                let raw = ns.substring(with: range)
                let code = raw.filter(\.isNumber)
                if isPlausibleOTP(code) { return code }
            }
        }
        return nil
    }

    private func isPlausibleOTP(_ digits: String) -> Bool {
        guard (4...8).contains(digits.count) else { return false }
        // Reject trivial / sequential-looking junk less aggressively;
        // still drop all-identical digits.
        let unique = Set(digits)
        if unique.count == 1 { return false }
        // Reject years in common range if exactly 4 digits.
        if digits.count == 4, let year = Int(digits), (1990...2035).contains(year) {
            return false
        }
        return true
    }

    private func detectIssuer(in message: String) -> String? {
        // Common "XYZ: your code is..." or "[XYZ]" prefixes.
        if let regex = try? NSRegularExpression(pattern: #"^[\s]*([A-Za-z][A-Za-z0-9 .&_-]{1,24})[\s]*[:\-–]"#),
           let match = regex.firstMatch(in: message, range: NSRange(message.startIndex..., in: message)),
           let range = Range(match.range(at: 1), in: message) {
            let name = message[range].trimmingCharacters(in: .whitespacesAndNewlines)
            if name.count >= 2 { return String(name) }
        }
        if let regex = try? NSRegularExpression(pattern: #"\[([A-Za-z0-9 .&_-]{2,24})\]"#),
           let match = regex.firstMatch(in: message, range: NSRange(message.startIndex..., in: message)),
           let range = Range(match.range(at: 1), in: message) {
            return String(message[range])
        }
        return nil
    }
}
