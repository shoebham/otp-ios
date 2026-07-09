import ActivityKit
import SwiftUI
import WidgetKit

struct OTPLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OTPActivityAttributes.self) { context in
            LockScreenOTPView(state: context.state, source: context.attributes.source)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Image(systemName: iconName(for: context.attributes.source))
                            .font(.title2)
                            .foregroundStyle(.orange)
                        Text(context.state.label)
                            .font(.caption2.weight(.semibold))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(context.state.remainingSeconds)s")
                            .font(.caption.monospacedDigit().weight(.bold))
                            .foregroundStyle(context.state.remainingSeconds <= 5 ? .red : .secondary)
                        ProgressView(value: context.state.progress)
                            .tint(.orange)
                            .frame(width: 48)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.formattedCode)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.subtitle.isEmpty ? "One-time password" : context.state.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                Image(systemName: iconName(for: context.attributes.source))
                    .foregroundStyle(.orange)
            } compactTrailing: {
                Text(compactCode(context.state.code))
                    .font(.caption.monospacedDigit().weight(.bold))
                    .foregroundStyle(.orange)
            } minimal: {
                Text(String(context.state.code.suffix(2)))
                    .font(.caption2.monospacedDigit().weight(.bold))
                    .foregroundStyle(.orange)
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
        if digits.count > 6 { return String(digits.suffix(6)) }
        return digits
    }
}

struct LockScreenOTPView: View {
    let state: OTPActivityAttributes.ContentState
    let source: OTPLiveSource

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: source == .sms ? "message.fill" : "bell.badge.fill")
                        .foregroundStyle(.orange)
                    Text(state.label)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                }

                Text(state.formattedCode)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(.primary)

                if !state.subtitle.isEmpty {
                    Text(state.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .stroke(.quaternary, lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: state.progress)
                        .stroke(
                            state.remainingSeconds <= 5 ? Color.red : Color.orange,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    Text("\(state.remainingSeconds)")
                        .font(.headline.monospacedDigit())
                }
                .frame(width: 56, height: 56)

                Text("sec")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .activityBackgroundTint(Color.black.opacity(0.35))
        .activitySystemActionForegroundColor(.orange)
    }
}
