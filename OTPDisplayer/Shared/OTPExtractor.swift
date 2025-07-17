import Foundation
import NaturalLanguage

class OTPExtractor {
    func extractOTP(from message: String) -> String? {
        let recognizer = NLEntityRecognizer.init()
        recognizer.processString(message)

        let tokens = recognizer.tokens(for: .init(string: message))

        for token in tokens {
            if let entity = recognizer.entity(for: token) {
                if entity.type == .organizationName {
                    let organizationName = String(message[token.range])
                    if organizationName.lowercased().contains("otp") || organizationName.lowercased().contains("code") {
                        // This is likely an OTP message, now we need to find the number
                        let nsMessage = message as NSString
                        let range = NSMakeRange(0, nsMessage.length)
                        let regex = try! NSRegularExpression(pattern: "[0-9]{6}", options: [])
                        let matches = regex.matches(in: message, options: [], range: range)
                        if let match = matches.first {
                            return nsMessage.substring(with: match.range)
                        }
                    }
                }
            }
        }
        return nil
    }
}
