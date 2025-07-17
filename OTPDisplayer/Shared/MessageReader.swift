import Foundation
import MessageKit

class MessageReader: ObservableObject {
    @Published var messages: [String] = []

    func readMessages() {
        // In a real app, you would use the MessageKit framework to read SMS messages.
        // For now, we'll just use some sample data.
        self.messages = [
            "Your OTP is 123456",
            "Your verification code is 654321",
            "This is not an OTP message"
        ]
    }
}
