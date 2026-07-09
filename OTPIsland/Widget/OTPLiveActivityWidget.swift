import ActivityKit
import SwiftUI
import WidgetKit

struct OTPLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OTPActivityAttributes.self) { context in
            LockScreenOTPView(state: context.state, source: context.attributes.source)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded — long-press / open Island
                DynamicIslandExpandedRegion(.leading) {
                    ExpandedLeadingBadge(source: context.attributes.source)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    ExpandedCountdown(
                        remaining: context.state.remainingSeconds,
                        progress: context.state.progress
                    )
                }

                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.formattedCode)
                        .font(.system(size: 32, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .tracking(1.5)
                        .minimumScaleFactor(0.55)
                        .lineLimit(1)
                        .foregroundStyle(.white)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    ExpandedBottomBar(
                        label: context.state.label,
                        subtitle: context.state.subtitle,
                        source: context.attributes.source
                    )
                }
            } compactLeading: {
                Image(systemName: iconName(for: context.attributes.source))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.orange)
            } compactTrailing: {
                Text(compactCode(context.state.code))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            } minimal: {
                ZStack {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.orange)
                }
            }
            .widgetURL(URL(string: "otpisland://open"))
            .keylineTint(.orange)
        }
    }

    private func iconName(for source: OTPLiveSource) -> String {
        switch source {
        case .sms: return "message.fill"
        case .notification: return "bell.badge.fill"
        }
    }

    private func compactCode(_ code: String) -> String {
        let digits = code.filter(\.isNumber)
        // Compact trailing is narrow — show all if ≤6, else last 6
        if digits.count > 6 { return String(digits.suffix(6)) }
        return digits
    }
}

// MARK: - Expanded pieces

private struct ExpandedLeadingBadge: View {
    let source: OTPLiveSource

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.orange.opacity(0.95),
                            Color.orange.opacity(0.65)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 44, height: 44)
            Image(systemName: source == .sms ? "message.fill" : "bell.badge.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .symbolRenderingMode(.hierarchical)
        }
        .padding(.leading, 2)
    }
}

private struct ExpandedCountdown: View {
    let remaining: Int
    let progress: Double

    private var urgent: Bool { remaining <= 5 }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 3.5)
            Circle()
                .trim(from: 0, to: max(0.02, progress))
                .stroke(
                    urgent ? Color.red : Color.orange,
                    style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.9), value: progress)

            VStack(spacing: 0) {
                Text("\(remaining)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(urgent ? .red : .white)
                Text("sec")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .frame(width: 44, height: 44)
        .padding(.trailing, 2)
    }
}

private struct ExpandedBottomBar: View {
    let label: String
    let subtitle: String
    let source: OTPLiveSource

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Text("·")
                .foregroundStyle(.white.opacity(0.35))

            Text(footerCaption)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)

            Spacer(minLength: 0)

            Text(source == .sms ? "SMS" : "ALERT")
                .font(.system(size: 10, weight: .bold))
                .tracking(0.6)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(Color.orange.opacity(0.22))
                )
                .foregroundStyle(.orange)
        }
        .padding(.top, 2)
    }

    private var footerCaption: String {
        // Avoid repeating the same name twice (label vs subtitle).
        let trimmed = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "Verification code" }
        if trimmed.caseInsensitiveCompare(label) == .orderedSame {
            return "Verification code"
        }
        return trimmed
    }
}

// MARK: - Lock Screen / StandBy / banner

struct LockScreenOTPView: View {
    let state: OTPActivityAttributes.ContentState
    let source: OTPLiveSource

    private var urgent: Bool { state.remainingSeconds <= 5 }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            // Brand / source badge
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.orange, Color.orange.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 48, height: 48)
                Image(systemName: source == .sms ? "message.fill" : "bell.badge.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(state.label)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(source == .sms ? "SMS" : "PUSH")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.orange.opacity(0.15)))
                }

                Text(state.formattedCode)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .tracking(2)
                    .minimumScaleFactor(0.45)
                    .lineLimit(1)
                    .foregroundStyle(.primary)

                Text(lockScreenCaption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            // Circular countdown
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.1), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: max(0.02, state.progress))
                    .stroke(
                        urgent ? Color.red : Color.orange,
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 0) {
                    Text("\(state.remainingSeconds)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(urgent ? .red : .primary)
                    Text("sec")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 58, height: 58)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .activityBackgroundTint(Color.black.opacity(0.28))
        .activitySystemActionForegroundColor(.orange)
    }

    private var lockScreenCaption: String {
        let trimmed = state.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed.caseInsensitiveCompare(state.label) == .orderedSame {
            return "One-time password · auto-hides"
        }
        return trimmed
    }
}
