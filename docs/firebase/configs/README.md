# Firebase Per-Flavor Configuration Files

This repository keeps emulator-safe placeholder configs checked in so debug builds and offline tests succeed without private credentials:

- Android per-flavor configs:
  - `android/app/src/dev/google-services.json`
  - `android/app/src/staging/google-services.json`
  - `android/app/src/prod/google-services.json`
  - Default build fallback: `android/app/google-services.json`
- iOS per-flavor configs:
  - `ios/Runner/Firebase/dev/GoogleService-Info.plist`
  - `ios/Runner/Firebase/staging/GoogleService-Info.plist`
  - `ios/Runner/Firebase/prod/GoogleService-Info.plist`
  - Default build fallback: `ios/Runner/GoogleService-Info.plist`

Runtime Firebase initialization is strictly lazy (`LazyFirebaseInitializer` + `FirebaseInitProvider` removed on Android, no `FirebaseApp.configure()` in `AppDelegate.swift`). You can also override credentials per build using `--dart-define`:

- `FIREBASE_API_KEY`
- `FIREBASE_APP_ID`
- `FIREBASE_MESSAGING_SENDER_ID`
- `FIREBASE_PROJECT_ID`
- `FIREBASE_STORAGE_BUCKET`
- `FIREBASE_IOS_CLIENT_ID`
- `FIREBASE_ANDROID_CLIENT_ID`
- `FIREBASE_SERVER_CLIENT_ID`
- `USE_FIREBASE_EMULATOR=true` and `FIREBASE_EMULATOR_HOST=127.0.0.1`
