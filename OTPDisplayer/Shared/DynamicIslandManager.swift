import Foundation
import ActivityKit

@available(iOS 16.1, *)
class DynamicIslandManager {
    func startActivity(otp: String) {
        let attributes = OTPActivityAttributes(otp: otp)
        let contentState = OTPActivityAttributes.ContentState(otp: otp)

        do {
            _ = try Activity.request(attributes: attributes, contentState: contentState)
        } catch (let error) {
            print("Error starting activity: \(error.localizedDescription)")
        }
    }
}

struct OTPActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var otp: String
    }

    var otp: String
}
