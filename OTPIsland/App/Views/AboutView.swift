import SwiftUI

struct AboutView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("What this app does") {
                    Text("Captures one-time passwords from **incoming SMS** (via Message Filter) or **this app’s notifications**, then shows them on the **Dynamic Island** and **Lock Screen** in large type using Live Activities.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section("On-device tech") {
                    labeled("NaturalLanguage", "Tokenizes message text and scores OTP-like numbers near verification keywords.")
                    labeled("IdentityLookup", "Message Filter extension receives unknown-sender SMS bodies from the system.")
                    labeled("UserNotifications", "Notification Service Extension rewrites OTP pushes; local alerts when SMS OTPs are found.")
                    labeled("ActivityKit", "Dynamic Island + Lock Screen Live Activity with countdown.")
                }

                Section("Privacy") {
                    Text("Message bodies are processed on-device only. OTPs stay in an App Group container shared by the app and its extensions. Nothing is uploaded.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Requirements") {
                    labeled("iOS", "17.0+")
                    labeled("Hardware", "Dynamic Island on iPhone 14 Pro and later; Lock Screen Live Activity on all supported devices.")
                }
            }
            .navigationTitle("About")
        }
    }

    private func labeled(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(body).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
