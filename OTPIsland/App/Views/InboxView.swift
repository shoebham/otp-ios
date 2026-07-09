import SwiftUI

struct InboxView: View {
    @EnvironmentObject private var inbox: OTPInboxViewModel

    var body: some View {
        NavigationStack {
            Group {
                if inbox.history.isEmpty {
                    emptyState
                } else {
                    List {
                        if let latest = inbox.latest {
                            Section("Latest") {
                                OTPCard(otp: latest, isLatest: true) {
                                    inbox.pin(latest)
                                }
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .listRowBackground(Color.clear)
                            }
                        }

                        Section("History") {
                            ForEach(inbox.history) { otp in
                                OTPRow(otp: otp) { inbox.pin(otp) }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("OTP Island")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("End Island", role: .destructive) {
                        inbox.endLiveActivity()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Simulate sample SMS") {
                            inbox.simulateSMS(
                                "Your Google verification code is 482913. Do not share it.",
                                sender: "Google"
                            )
                        }
                        Button("Simulate bank OTP") {
                            inbox.simulateSMS(
                                "[HDFC] OTP for txn is 739104. Valid for 10 min.",
                                sender: "HDFCBK"
                            )
                        }
                        Divider()
                        Button("Clear history", role: .destructive) {
                            inbox.clear()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Waiting for OTPs", systemImage: "message.badge")
        } description: {
            Text("When an SMS from an unknown sender contains a code, it appears here and on the Dynamic Island / Lock Screen.\n\nFinish Setup first, then send yourself a test SMS.")
        } actions: {
            Button("Simulate sample SMS") {
                inbox.simulateSMS("Your verification code is 123456")
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
        }
    }
}

private struct OTPCard: View {
    let otp: CapturedOTP
    var isLatest: Bool = false
    let onPin: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(otp.displayLabel, systemImage: otp.source == .sms ? "message.fill" : "bell.badge.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(otp.capturedAt, style: .time)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Text(otp.formattedCode)
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Text(otp.messagePreview)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Button(action: onPin) {
                Label("Pin to Dynamic Island & Lock Screen", systemImage: "platter.filled.top.and.arrow.up.iphone")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

private struct OTPRow: View {
    let otp: CapturedOTP
    let onPin: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(otp.displayLabel)
                    .font(.subheadline.weight(.semibold))
                Text(otp.formattedCode)
                    .font(.title3.monospacedDigit().weight(.bold))
                Text(otp.capturedAt, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            Button(action: onPin) {
                Image(systemName: "platter.filled.top.and.arrow.up.iphone")
                    .foregroundStyle(.orange)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}
