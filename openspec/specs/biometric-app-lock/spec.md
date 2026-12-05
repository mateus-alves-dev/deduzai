# biometric-app-lock Specification

## Purpose

Protects sensitive personal tax, medical, and receipt records in DeduzAí with optional local biometric and device-credential authentication on launch, after configurable background inactivity, and in the OS app switcher.

## Requirements

### Requirement: Optional app lock toggle in Settings
The system SHALL provide a `"Segurança"` section in Settings containing an opt-in `"Bloqueio do aplicativo"` toggle (disabled by default) that protects app access using device biometrics or device credentials.

#### Scenario: Enabling app lock with enrolled authentication
- **WHEN** the user toggles `"Bloqueio do aplicativo"` on and the device supports biometric or device-credential authentication
- **THEN** the system prompts for local authentication before enabling the setting
- **AND** upon successful authentication, the enabled state is persisted and the lock is active for future launches and background returns

#### Scenario: Canceling authentication while enabling app lock
- **WHEN** the user toggles `"Bloqueio do aplicativo"` on and cancels or fails the authentication prompt
- **THEN** the toggle remains off and the enabled state is not persisted

#### Scenario: Enabling app lock on a device with no security configured
- **WHEN** the user attempts to enable `"Bloqueio do aplicativo"` on a device with neither biometrics nor a device PIN/passcode/pattern enrolled
- **THEN** the toggle remains off
- **AND** the system displays a Brazilian Portuguese message informing the user to configure biometrics or a device passcode in system settings (`"Configure biometria ou senha nas configurações do dispositivo para ativar o bloqueio."`)

#### Scenario: Disabling app lock requires authentication
- **WHEN** the user toggles `"Bloqueio do aplicativo"` off while it is enabled
- **THEN** the system prompts for local authentication
- **AND** only disables and persists the off state if authentication succeeds (or if the device no longer has any local authentication method configured)

### Requirement: Configurable background grace period
When app lock is enabled, the system SHALL allow the user to configure the background inactivity grace period under `"Segurança"` with options `"Imediato"` (0 seconds), `"1 min"` (60 seconds), and `"5 min"` (300 seconds), defaulting to `"Imediato"`.

#### Scenario: Grace period selector visibility
- **WHEN** `"Bloqueio do aplicativo"` is enabled
- **THEN** the `"Tempo para bloquear"` selector is displayed with `"Imediato"`, `"1 min"`, and `"5 min"` options
- **WHEN** `"Bloqueio do aplicativo"` is disabled
- **THEN** the `"Tempo para bloquear"` selector is hidden

#### Scenario: Persisting grace period selection
- **WHEN** the user selects `"1 min"` or `"5 min"`
- **THEN** the selected grace period is persisted across app restarts and applied to subsequent background-to-foreground transitions

### Requirement: Cold launch authentication gate
When app lock is enabled, the system SHALL block access to all application screens on cold launch until local authentication succeeds.

#### Scenario: Cold launch with app lock enabled
- **WHEN** the user opens DeduzAí from a terminated state while app lock is enabled
- **THEN** the lock screen is presented immediately without flashing expense lists, totals, or receipt images
- **AND** the system automatically triggers the native authentication prompt

#### Scenario: Cold launch with app lock disabled
- **WHEN** the user opens DeduzAí from a terminated state while app lock is disabled
- **THEN** no lock screen or authentication prompt is shown and the normal start screen is displayed

#### Scenario: Launch via notification deep-link while locked
- **WHEN** the user taps a scheduled reminder notification while app lock is enabled and the app is locked
- **THEN** the lock screen remains blocking until authentication succeeds
- **AND** once unlocked, the notification's destination screen is visible

### Requirement: Background grace period re-locking
When app lock is enabled, the system SHALL re-lock the app upon returning from the background if the elapsed background duration meets or exceeds the configured grace period.

#### Scenario: Returning after grace period expires
- **WHEN** app lock is enabled with grace period `"1 min"` and the app remains in the background for 60 seconds or more before returning to the foreground
- **THEN** the app transitions to the locked state and prompts for authentication before revealing app content

#### Scenario: Returning within grace period
- **WHEN** app lock is enabled with grace period `"5 min"` and the app returns to the foreground after 2 minutes in the background
- **THEN** the app resumes directly into the previous screen without prompting for authentication

#### Scenario: Immediate re-lock
- **WHEN** app lock is enabled with grace period `"Imediato"` and the app moves to the background and then resumes
- **THEN** the app locks immediately and prompts for authentication upon resume

#### Scenario: Transient system dialogs do not cause authentication loops
- **WHEN** an in-app authentication prompt or transient OS system dialog temporarily marks the app inactive while already authenticating
- **THEN** dismissing that dialog does not trigger a duplicate authentication prompt

### Requirement: Device credential fallback and error recovery
Authentication prompts SHALL support fallback to device credentials (PIN, passcode, or pattern) and handle user cancellations, lockouts, and removed device security gracefully.

#### Scenario: Fallback to device PIN or passcode
- **WHEN** biometric recognition fails or is unavailable on a device with a configured PIN/passcode/pattern
- **THEN** the OS authentication flow permits unlocking via the device credential

#### Scenario: User cancels authentication on the lock screen
- **WHEN** the user dismisses or cancels the native authentication prompt on the lock screen
- **THEN** the app remains locked
- **AND** the lock screen displays an explicit `"Desbloquear"` button to retry authentication

#### Scenario: Biometric lockout
- **WHEN** the OS reports temporary or permanent biometric lockout after repeated failed attempts
- **THEN** the app remains locked and displays a clear Brazilian Portuguese message instructing the user to retry later or use their device passcode

#### Scenario: Device security removed externally while app lock is enabled
- **WHEN** the user previously enabled app lock and later disabled all biometrics and device passcodes in OS settings
- **THEN** the lock screen detects that no local authentication method is available
- **AND** offers a recovery action (`"Continuar sem bloqueio"`) that disables app lock and unlocks access so offline local data is not permanently inaccessible

### Requirement: App switcher privacy overlay
When app lock is enabled, the system SHALL conceal sensitive application content whenever the app becomes inactive, hidden, or backgrounded so OS app-switcher snapshots do not expose private financial or medical data.

#### Scenario: Entering OS app switcher while locked or unlocked
- **WHEN** app lock is enabled and the app transitions to inactive, hidden, or background state
- **THEN** an opaque or heavily blurred privacy overlay displaying the DeduzAí lock branding immediately covers the entire viewport

#### Scenario: Returning from app switcher within grace period
- **WHEN** app lock is enabled, the app enters the app switcher briefly, and returns to active state within the configured grace period
- **THEN** the privacy overlay is removed and the previously visible screen is restored without prompting for authentication

#### Scenario: App lock disabled does not show privacy overlay
- **WHEN** app lock is disabled and the app enters the OS app switcher
- **THEN** no privacy overlay is rendered over the application
