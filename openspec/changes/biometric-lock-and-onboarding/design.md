# Design

## Context

See `proposal.md` for motivation and scope, and `specs/biometric-app-lock/spec.md` and `specs/initial-onboarding/spec.md` for behavioral contracts.

Relevant current codebase constraints:
- **App wiring**: `lib/app/bootstrap.dart` initializes `NotificationService` (with `onNotificationTap` calling `router.go('/summary')`), schedules notifications via a temporary `ProviderContainer`, and boots `DeduzAiApp` inside a `ProviderScope`. `lib/app/router.dart` currently exposes a top-level singleton `GoRouter` with `initialLocation: '/expenses'`.
- **Settings persistence**: `AppSettings` (`lib/core/database/tables/app_settings_table.dart`) is a key-value table (`key`, `value`) backed by `AppSettingsDao`. Adding new keys does **not** require a Drift schema migration (schema remains v11).
- **Existing feature scaffolds & reusable modules**:
  - `lib/features/auth/` already exists with empty `data/`, `presentation/providers/`, and `presentation/screens/` directories.
  - `lib/features/dependents/` already provides `DependentFormSheet.show(context)`, `DependentService`, and `dependentListProvider`.
  - `lib/features/notifications/` already provides `NotificationService` (`checkPermission`, `requestPermission`) and `NotificationScheduler` (`scheduleAll`), reusing `ReminderFrequency` and `ReminderTimeOfDay` from `app_settings_table.dart`.
- **Native entrypoints**:
  - Android `MainActivity.kt` extends `FlutterActivity` (must be `FlutterFragmentActivity` for `local_auth`'s AndroidX `BiometricPrompt`).
  - Android `AndroidManifest.xml` lacks `android.permission.USE_BIOMETRIC`.
  - iOS `Info.plist` lacks `NSFaceIDUsageDescription`.

## Goals / Non-Goals

**Goals:**
- Zero visual flash of sensitive financial data on cold launch when biometric lock is enabled, and zero flash of `/expenses` on first launch before `/onboarding` renders.
- Keep `BiometricAuthService` and lock-state management cleanly injectable and unit-testable via Riverpod + `mocktail` without requiring physical biometric hardware in CI.
- Reuse existing `AppSettings`, `NotificationService`/`NotificationScheduler`, and `DependentFormSheet`/`dependentListProvider` to avoid duplicate logic.
- Ensure app lock cannot permanently lock users out of offline-only local data if OS security settings are removed externally.

**Non-Goals:**
- Custom in-app PIN/password creation or recovery (authentication relies solely on OS biometrics + OS device credential fallback via `local_auth`).
- Database-level SQLCipher encryption at rest (out of scope for this change; this change addresses UI/session access control).
- Native Android `FLAG_SECURE` screen-capture blocking (a Flutter-level privacy overlay covers the app switcher cross-platform without breaking user-initiated receipt screenshots; `FLAG_SECURE` can be added independently later if desired).
- Re-opening onboarding from Settings or interactive in-app coach marks/tooltips.

## Decisions

### 1. Preloading Startup Flags in `bootstrap.dart`
**Decision**: Extend the existing pre-`runApp` temporary `ProviderContainer` in `lib/app/bootstrap.dart` to read initial startup state before rendering the first frame:
- `initialBiometricLockEnabled`: reads `AppSettingsKeys.biometricLockEnabled == 'true'`.
- `initialBiometricGracePeriod`: reads `AppSettingsKeys.biometricGracePeriod` (defaults to `BiometricGracePeriod.immediate`).
- `initialOnboardingCompleted`: reads `AppSettingsKeys.onboardingCompleted`. If `null`, checks whether the user already has any expenses in `ExpenseDao` (an upgraded existing install); if count > 0, writes `onboarding_completed = 'true'` and returns `true`, otherwise returns `false`.

Pass these values into `ProviderScope.overrides` via synchronous bootstrap providers (e.g., `initialStartupStateProvider`), and construct `GoRouter` via a `routerProvider` (or pass `initialLocation` to a `createRouter(initialLocation: ...)` factory so `NotificationService`'s `onNotificationTap` still holds the active `GoRouter` reference).

**Rationale**: Reading Drift asynchronously inside `DeduzAiApp.build` would either briefly render `/expenses` (flashing sensitive data before locking or before redirecting to `/onboarding`) or require an artificial splash screen. Preloading during the existing bootstrap DB read (which already opens SQLite to schedule notifications) adds negligible latency (<10ms) and guarantees deterministic first-frame rendering.

**Alternatives considered**:
- *GoRouter async `redirect` querying `AppSettingsDao`*: Causes flicker or intermediate loading states on every route change and complicates deep-link navigation.
- *Splash route `/splash`*: Adds unnecessary visual transition delay for every returning user.

### 2. Root Overlay Architecture for Biometric Lock & Privacy Shield
**Decision**: Render the biometric lock screen and app-switcher privacy overlay as a root wrapper inside `MaterialApp.router(builder: (context, child) => AppLockGate(child: child!))` rather than as a GoRouter route (`/lock`).

**Rationale**:
- Preserves the exact navigation stack, form inputs, scroll positions, and open modals/bottom sheets when the app locks and unlocks after backgrounding.
- Guarantees that notification deep-links (e.g., `router.go('/summary')`) or push routes cannot bypass or dismiss the lock screen.
- Allows the privacy overlay (shown on `AppLifecycleState.inactive`, `hidden`, and `paused`) and the interactive lock screen (shown when `isLocked == true`) to be coordinated in one `WidgetsBindingObserver` widget (`AppLockGate`) with a single source of truth (`AppLockController` notifier).

**Alternatives considered**:
- *Dedicated `/lock` GoRouter route with redirect*: Destroys or complicates restoring modal bottom sheets, nested stack state (e.g., mid-entry `ExpenseFormScreen`), and notification deep-links.

### 3. Lifecycle State Machine & Grace Period Logic (`AppLockController`)
**Decision**: Implement a pure-Dart testable `AppLockController` (Riverpod `@Riverpod(keepAlive: true)` notifier) backed by an injectable `Clock` (`DateTime Function()`) and `BiometricAuthService` wrapper around `LocalAuthentication`.

State model (`AppLockState`):
- `enabled: bool` (initialized from preloaded startup state)
- `gracePeriod: BiometricGracePeriod` (`immediate` = 0s, `oneMinute` = 60s, `fiveMinutes` = 300s)
- `isLocked: bool` (initialized to `enabled` on cold launch)
- `isPrivacyOverlayVisible: bool` (true when `enabled` and lifecycle is `inactive`/`hidden`/`paused`, OR when `isLocked`)
- `isAuthenticating: bool` (guard flag preventing re-entrant/looping prompts while the OS biometric dialog causes an `inactive` → `resumed` cycle!)
- `lastBackgroundedAt: DateTime?`
- `authError: AppLockError?` (e.g., `cancelled`, `lockedOut`, `permanentlyLockedOut`, `noDeviceSecurity`, `unknown`)

Lifecycle transitions (handled when `enabled == true`):
1. `AppLifecycleState.inactive`: If `!isAuthenticating`, show privacy overlay (`isPrivacyOverlayVisible = true`). Do **not** record `lastBackgroundedAt` yet (so transient overlays like Control Center don't prematurely lock unless the app actually backgrounds, though privacy blur still protects the snapshot).
2. `AppLifecycleState.hidden` / `AppLifecycleState.paused`: Show privacy overlay; if `!isAuthenticating` and `lastBackgroundedAt == null`, record `lastBackgroundedAt = now()`.
3. `AppLifecycleState.resumed`:
   - If `isAuthenticating`: ignore (this `resumed` event is the OS biometric dialog closing).
   - Otherwise, compute `elapsed = lastBackgroundedAt != null ? now().difference(lastBackgroundedAt!) : Duration.zero`. Clear `lastBackgroundedAt`.
   - If `!isLocked && lastBackgroundedAt != null && elapsed >= gracePeriod.duration`: set `isLocked = true` and trigger `authenticate()`.
   - If `isLocked`: keep overlay/lock screen visible; if not already showing an error from an explicit cancel, trigger `authenticate()`.
   - If `!isLocked`: hide privacy overlay (`isPrivacyOverlayVisible = false`).

**Important `local_auth` interaction**:
- Use `AuthenticationOptions(biometricOnly: false, stickyAuth: true, useErrorDialogs: true)` (or the equivalent `local_auth` v2/v3 API parameters; verify exact installed version signature during implementation) so OS device PIN/passcode/pattern fallback works seamlessly on both iOS and Android, and `stickyAuth: true` handles Android Activity backgrounding during biometric prompts.
- Wrap `LocalAuthentication` behind a thin `BiometricAuthService` interface returning a sealed/enum `BiometricAuthResult` (`success`, `cancelled`, `notAvailable`, `lockedOut`, `permanentlyLockedOut`, `error`) so unit tests never invoke platform channels.
- When `authenticate()` returns `notAvailable` (user disabled OS PIN/biometrics externally while app lock was on), set `authError = AppLockError.noDeviceSecurity` so the lock screen presents `"Continuar sem bloqueio"`, which turns off `biometric_lock_enabled` and unlocks the app.

### 4. AppSettings Keys & Enums
**Decision**: Extend `lib/core/database/tables/app_settings_table.dart` with:
- `AppSettingsKeys.biometricLockEnabled = 'biometric_lock_enabled'` (`'true'` / `'false'`, default `'false'`)
- `AppSettingsKeys.biometricGracePeriod = 'biometric_grace_period'` (`'immediate'` / `'oneMinute'` / `'fiveMinutes'`, default `'immediate'`)
- `AppSettingsKeys.onboardingCompleted = 'onboarding_completed'` (`'true'` / `'false'`, default `'false'` for fresh installs)
- `enum BiometricGracePeriod { immediate, oneMinute, fiveMinutes }` with `.duration` (`Duration.zero`, `Duration(minutes: 1)`, `Duration(minutes: 5)`) and `.label` (`'Imediato'`, `'1 min'`, `'5 min'`).

**Rationale**: Matches the exact pattern of `ReminderFrequency` and `ReminderTimeOfDay` in `app_settings_table.dart`, avoiding database schema migrations and keeping all user preferences consistent.

### 5. Settings UI Integration (`"Segurança"`)
**Decision**: Add a `"Segurança"` section in `lib/features/settings/presentation/screens/settings_screen.dart` between `"Aparência"` and `"Automação"`:
- `SwitchListTile` for `"Bloqueio do aplicativo"` with subtitle `"Usar biometria ou senha do dispositivo"` and icon `Icons.lock_outline`.
- Toggling on calls `AppLockController.enableLock()` (checks availability → authenticates → persists `'true'`; on unavailable shows SnackBar with Portuguese guidance).
- Toggling off calls `AppLockController.disableLock()` (authenticates unless device security unavailable → persists `'false'`).
- When enabled, displays `"Tempo para bloquear"` label + `SegmentedButton<BiometricGracePeriod>` matching the exact visual styling of the existing `Notificações` and `Aparência` cards.

### 6. Onboarding Feature Module & Navigation
**Decision**: Create `lib/features/onboarding/` with:
- `presentation/screens/onboarding_screen.dart`: A full-screen `Scaffold` with a `PageView` (4 steps, `NeverScrollableScrollPhysics` or swipe-enabled synced with step indicator), top bar showing back button (steps 2–4), step progress dots/bar, and `"Pular"` `TextButton` on every step.
- Step widgets under `presentation/widgets/`:
  1. `OnboardingWelcomeStep`: Brand icon/illustration, headline, concise value highlights (year-round tracking, receipt photos, IR simulation), primary `"Começar"` button.
  2. `OnboardingRemindersStep`: Reuses `ReminderFrequency` and `ReminderTimeOfDay` `SegmentedButton` controls (defaulting to `monthly` + `morning`). On `"Continuar"`, persists both keys to `AppSettingsDao`; if `frequency != ReminderFrequency.none`, checks/requests notification permission via `NotificationService.requestPermission()`, then calls `NotificationScheduler.scheduleAll()` and invalidates `reminderFrequencyProvider`, `reminderTimeOfDayProvider`, and `notificationPermissionGrantedProvider`. If `frequency == ReminderFrequency.none`, cancels reminder without requesting permission.
  3. `OnboardingDependentsStep`: Brief explanation of per-dependent IR deduction (using `DeductionCaps.dependentDeductionFor(DateTime.now().year)`), watches `dependentListProvider`, shows `"Adicionar dependente"` button opening existing `DependentFormSheet.show(context)`, renders added dependents (tappable to edit via `DependentFormSheet`), and provides `"Continuar"`.
  4. `OnboardingReadyStep`: Confirmation message, primary `"Registrar primeiro gasto"` button, secondary `"Explorar o app"` button.
- Route `/onboarding` registered at root level (outside `ShellRoute` so bottom nav and FAB are hidden).
- **Navigating to first expense**: On `"Registrar primeiro gasto"`, mark `onboarding_completed = 'true'` and navigate via `context.go('/expenses/new')`. Because `path: 'new'` is nested under `path: '/expenses'` with `parentNavigatorKey: _rootNavigatorKey` in `lib/app/router.dart`, GoRouter builds the stack `['/expenses', '/expenses/new']` automatically so saving or backing out returns to `/expenses`.

### 7. Native Platform Configuration
**Decision**:
- **Android `MainActivity.kt`**: Change `FlutterActivity` import and superclass to `io.flutter.embedding.android.FlutterFragmentActivity`.
- **Android `AndroidManifest.xml`**: Add `<uses-permission android:name="android.permission.USE_BIOMETRIC"/>`.
- **iOS `Info.plist`**: Add `<key>NSFaceIDUsageDescription</key>` with `<string>Use o Face ID para proteger seus gastos e comprovantes do Imposto de Renda.</string>`.
- **`pubspec.yaml`**: Add `local_auth: ^2.3.0` (or latest compatible `^2.x`/`^3.x` resolved cleanly with `flutter pub get`).

## Risks / Trade-offs

- **[Risk] Infinite auth loop from `AppLifecycleState.inactive`/`resumed` caused by the OS biometric prompt itself** → Mitigation: Track `isAuthenticating` in `AppLockController`, ignore lifecycle transitions while `isAuthenticating == true`, and reset `isAuthenticating` in a `finally` block (with a brief post-auth debounce if needed on Android/iOS).
- **[Risk] Existing users upgrading the app unexpectedly forced into onboarding** → Mitigation: During `bootstrap.dart`, if `onboarding_completed` is absent in `AppSettings`, query total expense count (including soft-deleted via a count query or `getAll`); if > 0 (or if user already customized `theme_mode`/`reminder_frequency`), backfill `onboarding_completed = 'true'` automatically.
- **[Risk] `bootstrap.dart` scheduling notifications before first-launch onboarding** → Mitigation: On first launch (`!initialOnboardingCompleted`), `NotificationService.initialize` does not request iOS permissions automatically, and Android 13+ requires `POST_NOTIFICATIONS` permission anyway; still, deferring `scheduleAll()` until onboarding completes (or letting onboarding re-run `scheduleAll()` after user chooses frequency and grants permission) avoids redundant scheduling before user choice.
- **[Risk] Android task-switcher thumbnail timing with Flutter-rendered privacy overlay** → Mitigation: Rendering the privacy overlay immediately on `AppLifecycleState.inactive` (before `paused`) gives Flutter a frame to paint the shield before iOS/Android captures the app switcher snapshot. Note that on some Android OEMs, `FLAG_SECURE` is the only 100% guarantee against OS snapshot races; this trade-off is accepted to keep screenshots working when unlocked and can be added as a future opt-in toggle.
- **[Risk] `local_auth` version API differences (`local_auth` 2.x vs 3.x)** → Mitigation: Encapsulate all `local_auth` calls inside `BiometricAuthService` so API differences are isolated to one file, and verify exact API signatures against the resolved version after `flutter pub add local_auth`.
