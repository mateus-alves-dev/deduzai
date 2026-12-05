# Proposal

## Why

DeduzAí stores sensitive personal financial and medical data—such as healthcare receipts, therapy bills, dependents' personal records, and annual tax deduction totals—with no device-level access protection, leaving private records visible to anyone with temporary access to an unlocked phone. At the same time, first-time users land directly on an empty expense list without guidance on how DeduzAí helps maximize Imposto de Renda deductions, how to configure reminders, or how to set up dependents, increasing early drop-off and missed deductions.

## What Changes

- Add optional **biometric and device credential app lock** (`local_auth`) under a new `"Segurança"` section in `SettingsScreen`, supporting Face ID, Touch ID, fingerprint, and automatic fallback to device PIN/passcode/pattern.
- Lock the application on cold launch and after a configurable background grace period (`"Imediato"`, `"1 min"`, `"5 min"`), while concealing sensitive content with a privacy blur/overlay whenever the app enters the background or OS app switcher.
- Configure required native platform capabilities for `local_auth`: `FlutterFragmentActivity` and `USE_BIOMETRIC` permission on Android, and `NSFaceIDUsageDescription` on iOS.
- Add a lightweight 4-step **initial onboarding** flow shown once on first launch and persisted via `AppSettings`:
  1. Value proposition overview introducing year-round IR deduction tracking and receipt organization.
  2. Reminder frequency and time-of-day setup (reusing existing `ReminderFrequency` and `ReminderTimeOfDay` settings) with OS notification permission request.
  3. Optional initial dependents registration (reusing existing `DependentFormSheet` and `DependentService`).
  4. Ready state with a direct CTA to register the first expense (`/expenses/new`) or enter the app (`/expenses`).
- Provide a `"Pular"` (skip) action on every onboarding step and detect upgraded existing installations so returning users with prior expenses are not forced through onboarding.

## Capabilities

### New Capabilities
- `biometric-app-lock`: Optional local biometric and device-credential authentication that protects app content on cold start, after configurable background inactivity grace periods, and in the OS app switcher, managed from Settings.
- `initial-onboarding`: First-launch guided multi-step onboarding flow persisted in `AppSettings` that introduces DeduzAí, configures reminder preferences and notification permissions, optionally registers initial dependents, and leads directly into first-expense creation with skip support on every step.

### Modified Capabilities
<!-- No existing capabilities in openspec/specs/ are modified by this change. -->

## Impact

- **Dependencies**: Adds `local_auth` to `pubspec.yaml`.
- **Native Configuration**:
  - `android/app/src/main/kotlin/br/com/skillo/deduzai/MainActivity.kt` (extend `FlutterFragmentActivity` instead of `FlutterActivity`).
  - `android/app/src/main/AndroidManifest.xml` (add `android.permission.USE_BIOMETRIC`).
  - `ios/Runner/Info.plist` (add `NSFaceIDUsageDescription`).
- **App Wiring & Routing**: `lib/app/bootstrap.dart`, `lib/app/app.dart`, `lib/app/router.dart` (preload lock/onboarding flags to avoid UI flash, add `/onboarding` route outside `ShellRoute`, wrap app content with lifecycle-aware lock/privacy overlay).
- **Database / Settings**: `lib/core/database/tables/app_settings_table.dart` (new `AppSettingsKeys` and `BiometricGracePeriod` enum; no Drift schema version bump required because `AppSettings` is key-value).
- **Features**:
  - Populates `lib/features/auth/` (`data/`, `presentation/providers/`, `presentation/screens/`).
  - Adds `lib/features/onboarding/` (`presentation/providers/`, `presentation/screens/`, `presentation/widgets/`).
  - Updates `lib/features/settings/presentation/screens/settings_screen.dart` to add the `"Segurança"` section.
  - Reuses `lib/features/notifications/` (`NotificationService`, `NotificationScheduler`, providers) and `lib/features/dependents/` (`DependentFormSheet`, `dependentListProvider`).
