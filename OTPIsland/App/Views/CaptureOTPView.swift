import UIKit
import ActivityKit
import SwiftUI

/// Paste an SMS / email OTP, extract with NaturalLanguage, pin to Dynamic Island & Lock Screen.
struct CaptureOTPView: View {
    @EnvironmentObject private var liveActivity: LiveActivityManager
    @StateObject private var clipboard = ClipboardOTPWatcher()

    @State private var messageText = ""
    @State private var extractedCode: String?
    @State private var issuerHint: String?
    @State private var confidence: Double = 0
    @State private var showCopied = false

    private let extractor = OTPExtractor()

    private let demos = [
        "Your Google verification code is 482913. Do not share it.",
        "[Amazon] Your OTP is 739104. Valid for 10 minutes.",
        "Bank of America: Your security code is 918273. Expires soon.",
        "Use 5521 to verify your WhatsApp account.",
        "Apple ID Code: 045-812. Enter it to continue."
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header

                    messageEditor

                    actionRow

                    if let code = extractedCode {
                        resultCard(code: code)
                    }

                    if liveActivity.isActivityActive {
                        activeBanner
                    }

                    if let error = liveActivity.lastError {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .padding(.horizontal)
                    }

                    demoSection
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("OTP Island")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if liveActivity.isActivityActive {
                        Button("End", role: .destructive) {
                            liveActivity.endActivity()
                        }
                    }
                }
            }
            .onAppear { clipboard.checkPasteboard() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                clipboard.checkPasteboard()
                if let detected = clipboard.lastDetected, messageText.isEmpty {
                    messageText = clipboard.lastRawText
                    applyExtraction(from: clipboard.lastRawText)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Capture & pin codes")
                .font(.title2.bold())
            Text("Paste an SMS or email. Apple’s NaturalLanguage tokenizer + smart patterns extract the OTP, then pin it to the Dynamic Island and Lock Screen in large type.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
    }

    private var messageEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Message")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            TextEditor(text: $messageText)
                .frame(minHeight: 120)
                .padding(10)
                .scrollContentBackground(.hidden)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .onChange(of: messageText) { _, newValue in
                    applyExtraction(from: newValue)
                }
        }
        .padding(.horizontal)
    }

    private var actionRow: some View {
        HStack(spacing: 12) {
            Button {
                if let clip = UIPasteboard.general.string {
                    messageText = clip
                    applyExtraction(from: clip)
                }
            } label: {
                Label("Paste", systemImage: "doc.on.clipboard")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button {
                guard let code = extractedCode else { return }
                liveActivity.presentSMSOTP(
                    code: code,
                    label: issuerHint ?? "SMS OTP",
                    subtitle: "From message",
                    duration: 60
                )
            } label: {
                Label("Pin to Island", systemImage: "platter.filled.top.and.arrow.up.iphone")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .disabled(extractedCode == nil)
        }
        .padding(.horizontal)
    }

    private func resultCard(code: String) -> some View {
        VStack(spacing: 12) {
            Text(issuerHint ?? "One-time password")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            Text(format(code))
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .contentTransition(.numericText())

            HStack {
                Label(String(format: "Confidence %.0f%%", confidence * 100), systemImage: "waveform.badge.magnifyingglass")
                Spacer()
                Button {
                    UIPasteboard.general.string = code
                    showCopied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { showCopied = false }
                } label: {
                    Label(showCopied ? "Copied" : "Copy", systemImage: showCopied ? "checkmark" : "doc.on.doc")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
        )
        .padding(.horizontal)
        .animation(.snappy, value: code)
    }

    private var activeBanner: some View {
        HStack {
            Image(systemName: "dot.radiowaves.left.and.right")
                .foregroundStyle(.orange)
            Text("Live Activity is running — check Dynamic Island or Lock Screen.")
                .font(.footnote)
            Spacer()
        }
        .padding()
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal)
    }

    private var demoSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Try a sample SMS")
                .font(.headline)
                .padding(.horizontal)

            ForEach(demos, id: \.self) { sample in
                Button {
                    messageText = sample
                    applyExtraction(from: sample)
                } label: {
                    Text(sample)
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
            }
        }
        .padding(.top, 8)
    }

    private func applyExtraction(from text: String) {
        if let result = extractor.extract(from: text) {
            extractedCode = result.code
            issuerHint = result.issuerHint
            confidence = result.confidence
        } else {
            extractedCode = nil
            issuerHint = nil
            confidence = 0
        }
    }

    private func format(_ code: String) -> String {
        let digits = code.filter(\.isNumber)
        guard digits.count >= 6 else { return code }
        let mid = digits.count / 2
        return "\(digits.prefix(mid)) \(digits.suffix(digits.count - mid))"
    }
}
