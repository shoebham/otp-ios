import Foundation

public struct OTPAccount: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var issuer: String
    public var secretBase32: String
    public var digits: Int
    public var period: Int
    public var algorithm: TOTPGenerator.Algorithm
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        issuer: String = "",
        secretBase32: String,
        digits: Int = 6,
        period: Int = 30,
        algorithm: TOTPGenerator.Algorithm = .sha1,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.issuer = issuer
        self.secretBase32 = secretBase32
        self.digits = digits
        self.period = period
        self.algorithm = algorithm
        self.createdAt = createdAt
    }

    public var displayTitle: String {
        if !issuer.isEmpty { return issuer }
        return name
    }

    public var displaySubtitle: String {
        if !issuer.isEmpty, !name.isEmpty, issuer != name { return name }
        return ""
    }

    public func generator() -> TOTPGenerator? {
        TOTPGenerator(
            base32Secret: secretBase32,
            digits: digits,
            period: period,
            algorithm: algorithm
        )
    }

    /// Parse `otpauth://totp/...` URIs (Google Authenticator style).
    public static func fromOTPAuthURI(_ uri: String) -> OTPAccount? {
        guard let url = URL(string: uri.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme?.lowercased() == "otpauth",
              (url.host?.lowercased() == "totp" || url.path.contains("totp"))
        else { return nil }

        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        var issuer = ""
        var name = path

        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            let items = components.queryItems ?? []
            let secret = items.first(where: { $0.name.lowercased() == "secret" })?.value ?? ""
            guard !secret.isEmpty else { return nil }

            issuer = items.first(where: { $0.name.lowercased() == "issuer" })?.value ?? ""
            let digits = Int(items.first(where: { $0.name.lowercased() == "digits" })?.value ?? "6") ?? 6
            let period = Int(items.first(where: { $0.name.lowercased() == "period" })?.value ?? "30") ?? 30
            let algoRaw = (items.first(where: { $0.name.lowercased() == "algorithm" })?.value ?? "SHA1").lowercased()
            let algorithm: TOTPGenerator.Algorithm
            switch algoRaw {
            case "sha256": algorithm = .sha256
            case "sha512": algorithm = .sha512
            default: algorithm = .sha1
            }

            // Label is often "Issuer:account"
            if path.contains(":") {
                let parts = path.split(separator: ":", maxSplits: 1).map(String.init)
                if issuer.isEmpty { issuer = parts[0] }
                name = parts.count > 1 ? parts[1] : parts[0]
            } else {
                name = path.isEmpty ? issuer : path
            }

            return OTPAccount(
                name: name.isEmpty ? "Account" : name,
                issuer: issuer,
                secretBase32: secret,
                digits: digits,
                period: period,
                algorithm: algorithm
            )
        }
        return nil
    }
}
