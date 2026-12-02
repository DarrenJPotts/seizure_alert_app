# Stable App Check token for local debug builds

Run the emulator with the ignored local token file:

```powershell
flutter run -d emulator-5554 --dart-define-from-file=.local/app-check-debug.json
```

Or supply a registered token directly:

```powershell
flutter run --dart-define=FIREBASE_APP_CHECK_DEBUG_TOKEN=YOUR_REGISTERED_TOKEN
```

Register the token under Firebase Console → App Check → the Android app →
Manage debug tokens. This repository's local file reuses the emulator token
previously shown in its logs. It stays stable across reinstallations when the
same file is supplied. Keep the file out of version control and shared builds.

Debug tokens stay valid until revoked in Firebase. They are not production
attestation tokens. Without a define, debug builds use the SDK-generated token.
Release/profile builds always use Play Integrity on Android and App Attest with
DeviceCheck fallback on Apple platforms, regardless of the define.
