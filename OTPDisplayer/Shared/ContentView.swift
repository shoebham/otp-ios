import SwiftUI
import UserNotifications

struct ContentView: View {
    @ObservedObject var messageReader = MessageReader()
    let otpExtractor = OTPExtractor()
    let notificationManager = NotificationManager()
    let dynamicIslandManager = DynamicIslandManager()

    @State private var otp: String?

    var body: some View {
        VStack {
            if let otp = otp {
                Text("OTP: \(otp)")
                    .font(.largeTitle)
                    .padding()
            } else {
                Text("No OTP found")
                    .padding()
            }
        }
        .onAppear {
            self.messageReader.readMessages()
            for message in self.messageReader.messages {
                if let otp = self.otpExtractor.extractOTP(from: message) {
                    self.otp = otp
                    if #available(iOS 16.1, *) {
                        self.dynamicIslandManager.startActivity(otp: otp)
                    } else {
                        self.notificationManager.showOTPNotification(otp: otp)
                    }
                    break
                }
            }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
