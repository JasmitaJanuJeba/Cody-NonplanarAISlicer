# VibrationWidget

An iPhone app + home-screen widget that vibrates another person's phone with a single tap.

## How It Works

```
[Your iPhone widget] ──tap──► [POST /vibrate] ──► [Node.js backend] ──► [APNs] ──► [Partner's iPhone vibrates]
```

1. **Person A** installs the app, copies their APNs token, and shares it with Person B.
2. **Person B** installs the app, enters Person A's token in the Pairing screen and configures the server URL.
3. Person B adds the **VibrationWidget** to their Home Screen.
4. Tapping the **Buzz** button on the widget sends a silent push notification to Person A's device.
5. Person A's app receives the background push and fires a haptic vibration pattern.

Both users can pair with each other so either can buzz the other.

---

## Project Structure

```
VibrationWidget/
├── VibrationWidget/                  # Main iOS app (SwiftUI)
│   ├── VibrationWidgetApp.swift      # App entry point + AppDelegate (APNs registration, background push)
│   ├── ContentView.swift             # Main screen — status + send button
│   ├── PairingView.swift             # Settings sheet — server URL + partner token
│   ├── DeviceTokenStore.swift        # Shared UserDefaults (App Group) for token storage
│   ├── HapticService.swift           # CoreHaptics vibration pattern
│   ├── VibrateAPIClient.swift        # HTTP client for /vibrate and /register
│   ├── VibrationWidget.entitlements  # Push Notifications + App Groups
│   └── Info.plist                    # UIBackgroundModes: remote-notification
│
├── VibrationWidgetExtension/         # WidgetKit extension (iOS 17+)
│   ├── VibrationWidget.swift         # Widget UI — small (2×2) and medium (4×2) layouts
│   ├── VibrationWidgetBundle.swift   # @main bundle entry
│   ├── VibrateIntent.swift           # AppIntent — tapped by the widget button
│   └── Info.plist
│
└── VibrationWidget.xcodeproj/

backend/
├── server.js          # Express relay server — receives /vibrate, sends APNs push
├── package.json
├── .env.example       # Required environment variables
└── .gitignore
```

---

## Requirements

| Component | Minimum version |
|-----------|----------------|
| iOS       | 17.0 (interactive widgets + App Intents) |
| Xcode     | 15.3+ |
| Node.js   | 18+ |
| Apple Developer account | Required for APNs |

---

## Setup Guide

### 1. Apple Developer Portal

1. Create an **App ID** with:
   - Push Notifications capability
   - App Groups capability
2. Create a second **App ID** for the widget extension (e.g., `com.yourteam.vibrationwidget.widget`).
3. Add both to the same **App Group**: `group.com.yourteam.vibrationwidget`.
4. Create an **APNs Auth Key** (`.p8`) under *Certificates, Identifiers & Profiles → Keys*.
   Note the **Key ID** and your **Team ID**.

### 2. Xcode — update bundle identifiers

Replace every occurrence of `com.yourteam.vibrationwidget` with your actual bundle ID:

- `VibrationWidget/VibrationWidget.entitlements` — App Groups entry
- `VibrationWidgetExtension/VibrationWidgetExtension.entitlements` — App Groups entry
- `VibrationWidget.xcodeproj/project.pbxproj` — `PRODUCT_BUNDLE_IDENTIFIER` for both targets
- `VibrationWidget/Info.plist` — (auto via Xcode)
- `VibrationWidgetExtension/Info.plist`
- `VibrationWidgetExtension/VibrateIntent.swift` — App Group suite name
- `VibrationWidget/DeviceTokenStore.swift` — `appGroupID` constant

Set your **Development Team** in *Signing & Capabilities* for both targets.

### 3. Backend — local development

```bash
cd backend
npm install
cp .env.example .env
# Fill in APN_KEY_PATH, APN_KEY_ID, APN_TEAM_ID, APN_BUNDLE_ID in .env
mkdir certs
cp /path/to/AuthKey_XXXXXXXXXX.p8 certs/
npm run dev
```

Expose the server to the internet for device testing (e.g., using [ngrok](https://ngrok.com)):

```bash
ngrok http 3000
# Use the https URL as the "Relay Server URL" in the app
```

### 4. Backend — production deployment

Deploy `backend/` to any Node.js host (Railway, Render, Fly.io, etc.).
Set the environment variables from `.env.example` in the host's dashboard.
Use the production HTTPS URL in the app.

### 5. iOS app — first run

1. Build and run on a **physical iPhone** (push notifications do not work in the Simulator).
2. Accept the notification permission prompt.
3. Open the gear icon → Pairing Setup:
   - Enter your backend URL (e.g., `https://your-server.com`)
   - Copy your token and send it to your partner
   - Paste your partner's token and tap **Save & Register**
4. Long-press the Home Screen → tap **+** → search *VibrationWidget* → add Small or Medium size.
5. Tap **Buzz** on the widget — your partner's phone will vibrate!

---

## API Reference

### `POST /register`
Register a device token with the server.

```json
{ "token": "<64-char hex APNs token>" }
```
Response: `{ "status": "registered" }`

### `POST /vibrate`
Send a vibration to a specific device.

```json
{ "targetToken": "<64-char hex APNs token>" }
```
Response: `{ "status": "sent" }`

### `GET /health`
Liveness check.

Response: `{ "status": "ok", "registeredDevices": 2 }`

---

## Architecture Notes

- **Silent push** (`content-available: 1`) wakes the app in the background without showing a notification banner — the vibration is the only user-visible effect.
- **CoreHaptics** plays a three-burst pattern that mimics a phone call vibration. Devices without CoreHaptics fall back to `AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)`.
- The widget uses **App Intents** (`VibrateIntent`) — available iOS 17+ — which allows a button inside a widget to perform an action without launching the app.
- The **App Group** shared container (`group.com.yourteam.vibrationwidget`) is how the widget reads the server URL and partner token set by the main app.

---

## Security Considerations

- **Token exposure**: APNs tokens are not secret but treat them as semi-private; anyone with a token can send a push to that device.
- **Authentication**: For production, add a shared secret / API key header to `/vibrate` and validate it server-side.
- **HTTPS only**: Always use HTTPS for the backend URL. The app's `Info.plist` has `NSAllowsArbitraryLoads = false`.
- **Rate limiting**: Add rate limiting to `/vibrate` in production to prevent abuse.

---

## License

MIT
