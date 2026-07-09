# OTP Island

Captures one-time passwords from **incoming SMS** and **this app’s notifications**, then shows them on the **Dynamic Island** (unlocked) and **Lock Screen** (large monospaced digits) via Live Activities.

## How capture works (iOS reality)

Apple does **not** allow third-party apps to:

- Read the Messages inbox
- Read other apps’ notifications (Messages, banking apps, Gmail, …)

This project uses the **only supported hooks**:

| Source | Mechanism | What you get |
|--------|-----------|----------------|
| **SMS / MMS** | [Message Filter extension](https://developer.apple.com/documentation/identitylookup/sms-and-mms-message-filtering) (`IdentityLookup`) | Message body + sender for **unknown senders** only (not in Contacts), after the user enables the filter |
| **Push to this app** | Notification Service Extension | OTP text inside **your** remote notifications (`mutable-content: 1`) |

When an OTP is found:

1. On-device extraction (`NaturalLanguage` + keyword-aware regex)
2. Saved to App Group (`group.com.shoebham.OTPIsland`)
3. Live Activity started → Dynamic Island + Lock Screen
4. Local notification (SMS path) so you get a banner even if the Island start is deferred

## Setup on device

1. Build & run **OTPIsland** on a physical iPhone (set Signing Team for **all four targets**).
2. Accept **notifications**.
3. **Settings → Messages → Unknown & Spam**
   - Enable **Filter Unknown Senders**
   - Under **SMS Filtering**, select **OTP Island**
4. **Settings → OTP Island → Live Activities → On**
5. Send a test SMS from a number **not** in Contacts that contains a 4–8 digit code.

Use **Inbox → ⋯ → Simulate sample SMS** to exercise the pipeline without a real message.

## Targets

| Target | Role |
|--------|------|
| `OTPIsland` | Main SwiftUI app (inbox, setup, about) |
| `OTPIslandMessageFilter` | SMS filter extension — sees unknown-sender SMS |
| `OTPIslandNotificationService` | Rewrites this app’s OTP pushes + starts Live Activity |
| `OTPIslandWidget` | Live Activity UI (Island + Lock Screen) |

## Project layout

```
OTPIsland/
  App/                  # UI + AppDelegate (notification actions)
  Shared/               # Extractor, App Group store, Live Activity bridge
  MessageFilter/        # ILMessageFilterExtension
  NotificationService/  # UNNotificationServiceExtension
  Widget/               # ActivityKit presentations
project.yml             # XcodeGen
```

```bash
brew install xcodegen   # if needed
xcodegen generate
open OTPIsland.xcodeproj
```

### App Group

All targets share:

`group.com.shoebham.OTPIsland`

In [Apple Developer](https://developer.apple.com) → Identifiers, create this App Group and enable it for the App ID and each extension ID (Xcode can do this when you enable App Groups under Signing & Capabilities).

## Privacy

- SMS/notification text is processed **on-device only**
- No network permission required for the SMS path
- History lives in the shared App Group container

## License

MIT — see [LICENSE](LICENSE).
