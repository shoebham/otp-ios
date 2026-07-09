import ActivityKit
import Foundation
import SwiftUI

/// Starts, updates, and ends OTP Live Activities for Dynamic Island + Lock Screen.
@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published private(set) var isActivityActive = false
    @Published private(set) var lastError: String?

    private var activity: Activity<OTPActivityAttributes>?
    private var tickerTask: Task<Void, Never>?
    private var totpGenerator: TOTPGenerator?
    private var smsExpiry: Date?
    private var pinnedLabel = ""
    private var pinnedSubtitle = ""
    private var pinnedSource: OTPSource = .manual
    private var pinnedActivityID = ""

    private init() {
        refreshActiveState()
    }

    func refreshActiveState() {
        isActivityActive = !Activity<OTPActivityAttributes>.activities.isEmpty
        activity = Activity<OTPActivityAttributes>.activities.first
    }

    // MARK: - SMS / one-shot OTP

    /// Pin a one-shot OTP (from SMS paste or manual entry) for `duration` seconds.
    func presentSMSOTP(
        code: String,
        label: String = "SMS OTP",
        subtitle: String = "",
        duration: TimeInterval = 60
    ) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            lastError = "Live Activities are disabled. Enable them in Settings → OTP Island."
            return
        }

        stopTicker()
        totpGenerator = nil
        smsExpiry = Date().addingTimeInterval(duration)
        pinnedLabel = label
        pinnedSubtitle = subtitle
        pinnedSource = .sms
        pinnedActivityID = UUID().uuidString

        let period = max(Int(duration), 1)
        let state = OTPActivityAttributes.ContentState(
            code: code,
            label: label,
            remainingSeconds: period,
            period: period,
            subtitle: subtitle
        )

        Task {
            await restart(state: state, source: .sms)
            startSMSTicker(code: code, period: period)
        }
    }

    // MARK: - TOTP account

    func presentTOTP(account: OTPAccount) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            lastError = "Live Activities are disabled. Enable them in Settings → OTP Island."
            return
        }
        guard let generator = account.generator() else {
            lastError = "Invalid TOTP secret for \(account.displayTitle)."
            return
        }

        stopTicker()
        totpGenerator = generator
        smsExpiry = nil
        pinnedLabel = account.displayTitle
        pinnedSubtitle = account.displaySubtitle
        pinnedSource = .totp
        pinnedActivityID = account.id.uuidString

        let state = OTPActivityAttributes.ContentState(
            code: generator.code(),
            label: account.displayTitle,
            remainingSeconds: generator.remainingSeconds(),
            period: generator.period,
            subtitle: account.displaySubtitle
        )

        Task {
            await restart(state: state, source: .totp)
            startTOTPTicker()
        }
    }

    func endActivity() {
        stopTicker()
        totpGenerator = nil
        smsExpiry = nil

        Task {
            for activity in Activity<OTPActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            self.activity = nil
            self.isActivityActive = false
        }
    }

    // MARK: - Internals

    /// Attributes are immutable for the life of an activity — always end and re-request
    /// when pinning a new OTP so source / id stay correct.
    private func restart(state: OTPActivityAttributes.ContentState, source: OTPSource) async {
        for existing in Activity<OTPActivityAttributes>.activities {
            await existing.end(nil, dismissalPolicy: .immediate)
        }
        activity = nil

        let attributes = OTPActivityAttributes(activityID: pinnedActivityID, source: source)
        let content = ActivityContent(
            state: state,
            staleDate: Date().addingTimeInterval(TimeInterval(state.remainingSeconds + 5))
        )

        do {
            let requested = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            activity = requested
            isActivityActive = true
            lastError = nil
        } catch {
            lastError = "Could not start Live Activity: \(error.localizedDescription)"
            isActivityActive = false
        }
    }

    private func startTOTPTicker() {
        tickerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, let generator = self.totpGenerator else { break }
                let state = OTPActivityAttributes.ContentState(
                    code: generator.code(),
                    label: self.pinnedLabel,
                    remainingSeconds: generator.remainingSeconds(),
                    period: generator.period,
                    subtitle: self.pinnedSubtitle
                )
                await self.push(state: state)
            }
        }
    }

    private func startSMSTicker(code: String, period: Int) {
        tickerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, let expiry = self.smsExpiry else { break }
                let remaining = max(0, Int(expiry.timeIntervalSinceNow.rounded(.down)))
                if remaining <= 0 {
                    await MainActor.run { self.endActivity() }
                    break
                }
                let state = OTPActivityAttributes.ContentState(
                    code: code,
                    label: self.pinnedLabel,
                    remainingSeconds: remaining,
                    period: period,
                    subtitle: self.pinnedSubtitle
                )
                await self.push(state: state)
            }
        }
    }

    private func push(state: OTPActivityAttributes.ContentState) async {
        let content = ActivityContent(
            state: state,
            staleDate: Date().addingTimeInterval(TimeInterval(max(state.remainingSeconds, 1) + 2))
        )
        if let activity {
            await activity.update(content)
        } else if let first = Activity<OTPActivityAttributes>.activities.first {
            activity = first
            await first.update(content)
        }
    }

    private func stopTicker() {
        tickerTask?.cancel()
        tickerTask = nil
    }
}
