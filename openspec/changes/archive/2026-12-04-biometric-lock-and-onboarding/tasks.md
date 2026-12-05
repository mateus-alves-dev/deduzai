# Tasks

## 1. Dependencies, Native Configuration & Settings Keys

- [x] 1.1 Add `local_auth` to `pubspec.yaml` and run `flutter pub get`; verify dependency resolves cleanly without version conflicts.
- [x] 1.2 Update `android/app/src/main/kotlin/br/com/skillo/deduzai/MainActivity.kt` to extend `FlutterFragmentActivity` instead of `FlutterActivity`, and add `<uses-permission android:name="android.permission.USE_BIOMETRIC"/>` to `android/app/src/main/AndroidManifest.xml`; verify both files compile/validate cleanly.
- [x] 1.3 Add `NSFaceIDUsageDescription` with a Brazilian Portuguese explanation (`"Use o Face ID para proteger seus gastos e comprovantes do Imposto de Renda."`) to `ios/Runner/Info.plist`; verify plist syntax with `plutil -lint ios/Runner/Info.plist`.
- [x] 1.4 Add `AppSettingsKeys.biometricLockEnabled`, `AppSettingsKeys.biometricGracePeriod`, `AppSettingsKeys.onboardingCompleted`, and `BiometricGracePeriod` enum (`immediate`, `oneMinute`, `fiveMinutes` with `.duration` and `.label`) to `lib/core/database/tables/app_settings_table.dart`; verify with `flutter analyze`.

## 2. Biometric Authentication Service & Lock Controller

- [x] 2.1 Implement `BiometricAuthService` (`lib/features/auth/data/biometric_auth_service.dart`) wrapping `LocalAuthentication` with `isDeviceSupported()` / availability checks and `authenticate()` configured with device-credential fallback (`biometricOnly: false`, `stickyAuth: true`) mapping platform exceptions to a typed `BiometricAuthResult` (`success`, `cancelled`, `notAvailable`, `lockedOut`, `permanentlyLockedOut`, `error`), plus Riverpod provider; verify unit tests mocking `LocalAuthentication` pass via `flutter test test/features/auth/data/biometric_auth_service_test.dart`.
- [x] 2.2 Implement `AppLockState` and `AppLockController` (`lib/features/auth/presentation/providers/app_lock_controller.dart`) with injectable clock, `AppSettingsDao`, and `BiometricAuthService` supporting cold-launch lock initialization, `enableLock()`, `disableLock()`, `setGracePeriod()`, `authenticate()`, `recoverFromRemovedDeviceSecurity()`, and `handleLifecycleChange(AppLifecycleState)` (including `isAuthenticating` re-entrancy guard and grace period evaluation); run `dart run build_runner build --delete-conflicting-outputs` and verify comprehensive unit tests covering all lock/grace-period/cancellation/lockout/recovery scenarios pass via `flutter test test/features/auth/presentation/providers/app_lock_controller_test.dart`.

## 3. Lock Screen, Privacy Overlay & Settings UI

- [x] 3.1 Build `AppLockScreen` (`lib/features/auth/presentation/screens/app_lock_screen.dart`) and `AppLockGate` (`lib/features/auth/presentation/widgets/app_lock_gate.dart`) observing `WidgetsBindingObserver` lifecycle transitions, displaying an opaque/blurred DeduzAí privacy overlay on `inactive`/`hidden`/`paused`, auto-triggering authentication on lock, showing `"Desbloquear"` retry button and Portuguese lockout messages, and offering `"Continuar sem bloqueio"` when device security is removed; verify widget tests pass via `flutter test test/features/auth/presentation/widgets/app_lock_gate_test.dart`.
- [x] 3.2 Add the `"Segurança"` section to `lib/features/settings/presentation/screens/settings_screen.dart` with the `"Bloqueio do aplicativo"` switch (`SwitchListTile`), unavailable-device SnackBar (`"Configure biometria ou senha nas configurações do dispositivo para ativar o bloqueio."`), and conditional `"Tempo para bloquear"` `SegmentedButton<BiometricGracePeriod>` (`"Imediato"`, `"1 min"`, `"5 min"`); verify widget tests for toggle enable/cancel/unavailable/disable and grace period persistence pass via `flutter test test/features/settings/presentation/screens/settings_screen_security_test.dart`.

## 4. Initial Onboarding Flow

- [x] 4.1 Implement `OnboardingController` / startup detection helper (`lib/features/onboarding/presentation/providers/onboarding_providers.dart`) to read and persist `AppSettingsKeys.onboardingCompleted`, including upgrade backfill logic that marks onboarding completed automatically if any expense already exists in `ExpenseDao`; verify unit tests using `AppDatabase.forTesting()` pass via `flutter test test/features/onboarding/presentation/providers/onboarding_providers_test.dart`.
- [x] 4.2 Build `OnboardingScreen` (`lib/features/onboarding/presentation/screens/onboarding_screen.dart`) and its four step widgets under `lib/features/onboarding/presentation/widgets/`:
  - Step 1 (`OnboardingWelcomeStep`): DeduzAí value proposition highlights + `"Começar"` CTA.
  - Step 2 (`OnboardingRemindersStep`): `ReminderFrequency` + conditional `ReminderTimeOfDay` selectors (defaulting to `"Mensal"` / `"Manhã 8h"`), notification permission request on `"Continuar"` when active, persistence + `NotificationScheduler.scheduleAll()` + provider invalidation, non-blocking on permission denial.
  - Step 3 (`OnboardingDependentsStep`): per-dependent IR deduction info, live `dependentListProvider` list, `"Adicionar dependente"` opening `DependentFormSheet.show(context)`, and `"Continuar"` working with 0+ dependents.
  - Step 4 (`OnboardingReadyStep`): `"Registrar primeiro gasto"` (marks completed and navigates to `/expenses/new`) and `"Explorar o app"` (marks completed and navigates to `/expenses`).
  - Top bar with back navigation on steps 2–4, step progress indicator, and `"Pular"` action on every step that persists completion while keeping already-saved preferences/dependents.
  - Verify widget tests covering full 4-step flow, skipping on step 1 and mid-flow, reminder permission granted/denied/disabled, adding a dependent, and final CTAs pass via `flutter test test/features/onboarding/presentation/screens/onboarding_screen_test.dart`.

## 5. App Bootstrap, Routing & End-to-End Verification

- [x] 5.1 Refactor `lib/app/router.dart`, `lib/app/bootstrap.dart`, and `lib/app/app.dart` to:
  - Preload initial startup state (`biometricLockEnabled`, `biometricGracePeriod`, `onboardingCompleted` with upgrade backfill) in `bootstrap.dart` before `runApp` and defer initial `scheduleAll()` when onboarding has not yet completed.
  - Provide `createRouter(initialLocation: ...)` / `routerProvider` registering root-level `/onboarding` outside `ShellRoute` and preserving `NotificationService` tap routing to `/summary`.
  - Wrap `MaterialApp.router(builder: ...)` with `AppLockGate` so cold launch starts locked without flashing `/expenses` or `/onboarding` and notification deep-links stay behind the lock overlay until authenticated.
  - Verify startup routing and cold-launch lock widget tests pass via `flutter test test/app/startup_flow_test.dart`.
- [x] 5.2 Run full static analysis (`flutter analyze`) and full test suite (`flutter test`) across the entire repository; verify zero analyzer warnings/errors and all existing and new tests pass.
