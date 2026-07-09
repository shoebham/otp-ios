# OTP Island

iOS app that extracts one-time passwords with **native Apple frameworks** and pins them to the **Dynamic Island** (unlocked) and **Lock Screen** (large monospaced digits) via **Live Activities**.

![iOS 17.0+](https://img.shields.io/badge/iOS-17.0%2B-blue) ![SwiftUI](https://img.shields.io/badge/SwiftUI-ActivityKit-orange)

## Features

| Feature | Implementation |
|--------|----------------|
| OTP extraction from SMS/email text | `NaturalLanguage` tokenizer + keyword-aware regex |
| Dynamic Island (compact / expanded / minimal) | `ActivityKit` + Widget extension |
| Lock Screen large OTP | Live Activity lock-screen presentation |
| Authenticator (TOTP) | `CryptoKit` HMAC-SHA1/256/512 (RFC 6238) |
| Paste & sample messages | Capture tab |
| Pin / end Live Activity | One tap |

## Why not auto-read SMS?

Apple does **not** allow third-party apps to read the Messages inbox. OTP Island therefore:

1. Lets you **paste** (or share) the message text,
2. Optionally detects a fresh clipboard OTP when you return to the app,
3. Or uses **TOTP** accounts like any authenticator.

Extraction still uses on-device Apple models (`NaturalLanguage`) — no server, no cloud LLM required.

## Requirements

- Xcode 15+ (recommended Xcode 16 / 26)
- iOS 17.0+ device or simulator
- **Dynamic Island** hardware (iPhone 14 Pro and later) for island UI  
  Lock Screen Live Activity works on all Live Activity–capable devices
- Live Activities enabled for the app in **Settings**

## Open & run

```bash
# Generate the Xcode project (requires XcodeGen)
brew install xcodegen
xcodegen generate

open OTPIsland.xcodeproj
```

1. Select the **OTPIsland** scheme and a physical iPhone (island + lock screen behave best on device).
2. Set your **Team** under Signing for both `OTPIsland` and `OTPIslandWidget`.
3. Build & run (`⌘R`).
4. **Capture** tab → pick a sample SMS or paste a real one → **Pin to Island**.
5. Lock the phone to see the **large OTP** on the Lock Screen; unlock to see the **Dynamic Island**.

### Authenticator tab

- Add a TOTP secret (Base32) or paste an `otpauth://totp/...` URI.
- Tap the island icon to pin that account’s rotating code.

## Project layout

```
OTPIsland/
  App/                 # SwiftUI app (capture, accounts, about)
  Shared/              # OTP models, extractor, TOTP, Activity attributes
  Widget/              # Live Activity / Dynamic Island UI
project.yml            # XcodeGen spec
```

## Architecture

```
┌──────────────────┐     extract      ┌─────────────────┐
│  Paste / TOTP    │ ───────────────► │  OTPExtractor   │
│  Capture UI      │                  │  (NaturalLang.) │
└────────┬─────────┘                  └────────┬────────┘
         │                                     │
         │            ActivityKit              ▼
         │         ┌──────────────────────────────────┐
         └────────►│  LiveActivityManager             │
                   │  start / update / end            │
                   └─────────────────┬────────────────┘
                                     │
                   ┌─────────────────▼────────────────┐
                   │  OTPIslandWidget (WidgetKit)     │
                   │  • Dynamic Island compact/expand │
                   │  • Lock Screen big font OTP      │
                   └──────────────────────────────────┘
```

## Privacy

- All extraction and TOTP generation run **on-device**.
- No network permission is requested.
- Account secrets are stored in app container `UserDefaults` (suitable for personal use; harden with Keychain for production shipping).

## License

MIT — see [LICENSE](LICENSE).
