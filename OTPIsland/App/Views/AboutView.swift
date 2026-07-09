import SwiftUI

struct AboutView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("How it works") {
                    labeled("Capture", "Paste SMS/email text. Native NaturalLanguage + patterns pull out the OTP.")
                    labeled("Dynamic Island", "While unlocked on Island devices, the code stays in the compact / expanded island.")
                    labeled("Lock Screen", "A Live Activity shows the code in large monospaced type with a countdown.")
                    labeled("Authenticator", "Optional TOTP accounts use CryptoKit (HMAC) — fully on-device.")
                }

                Section("Privacy") {
                    Text("OTP text never leaves the device. Extraction uses Apple’s on-device NaturalLanguage stack. TOTP secrets stay in app storage. Live Activities are rendered by the system UI.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Requirements") {
                    labeled("iOS", "17.0+ (Live Activities / Dynamic Island)")
                    labeled("Island hardware", "iPhone 14 Pro and later for Dynamic Island; Lock Screen Live Activity works on all supported devices.")
                    labeled("Permission", "Enable Live Activities for OTP Island in Settings.")
                }

                Section("Limits") {
                    Text("iOS does not allow third-party apps to read the SMS inbox. Paste the message, use the share sheet, or rely on TOTP accounts instead.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
