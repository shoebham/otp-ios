import UIKit
import SwiftUI

struct SetupView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Connect Messages")
                            .font(.title3.bold())
                        Text("iOS only lets third-party apps see SMS through a Message Filter extension — and only for unknown senders. Complete the steps below.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("1 · Allow notifications") {
                    Label {
                        Text("Open the app once and accept notification permission. Used when an OTP is captured and to re-pin the Island.")
                    } icon: {
                        Image(systemName: "bell.badge")
                    }
                }

                Section("2 · Enable SMS filter") {
                    step(1, "Open Settings → Messages")
                    step(2, "Tap Unknown & Spam")
                    step(3, "Turn on Filter Unknown Senders")
                    step(4, "Under SMS Filtering, select OTP Island")

                    Link(destination: URL(string: UIApplication.openSettingsURLString)!) {
                        Label("Open OTP Island Settings", systemImage: "gear")
                    }
                }

                Section("3 · Live Activities") {
                    step(1, "Settings → OTP Island → Live Activities → On")
                    step(2, "Optional: allow Frequent Updates")
                }

                Section("How capture works") {
                    labeled(
                        "SMS (primary)",
                        "Message Filter receives the body of SMS/MMS from numbers not in Contacts, extracts the OTP on-device, saves it, starts a Live Activity, and posts a local notification."
                    )
                    labeled(
                        "Notifications",
                        "A Notification Service Extension processes push payloads sent to this app that contain a code. iOS never shares other apps’ notifications (Gmail, bank apps, Messages banners)."
                    )
                }

                Section("Limits (Apple platform rules)") {
                    Text("• No access to the full SMS inbox or known-contact threads.\n• No access to other apps’ notification streams.\n• Only one SMS filter can be active system-wide.\n• Test with a number not saved in Contacts.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Setup")
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)")
                .font(.caption.weight(.bold))
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.orange.opacity(0.2)))
                .foregroundStyle(.orange)
            Text(text)
                .font(.subheadline)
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
