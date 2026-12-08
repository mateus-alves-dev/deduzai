# accountant-linking Specification

## Purpose

Allows taxpayers to optionally link their DeduzAí workspace to a registered accountant via invite code or QR code, using on-demand authentication and explicit LGPD consent, while supporting accountant switching and offline-preserving unlinking.

## ADDED Requirements

### Requirement: Invite code and QR code accountant lookup
The system SHALL allow a taxpayer to initiate linking by entering a normalized accountant invite code or scanning an accountant invite QR code from initial onboarding or Settings (`"Meu Contador"`).

#### Scenario: Taxpayer enters a valid active accountant invite code
- **WHEN** the taxpayer enters or scans an active invite code (for example `DEDUZ-SILVA`)
- **THEN** the system resolves and displays the accountant's display name and CRC registration for confirmation before activating any link

#### Scenario: Taxpayer enters an unknown or malformed invite code
- **WHEN** the taxpayer submits an invite code that does not match an active accountant record
- **THEN** the system displays a clear Brazilian Portuguese validation error (`"Código de contador não encontrado."`) and remains in offline-only mode

### Requirement: On-demand authentication for cloud linking
The system SHALL require taxpayer authentication via Google, Sign in with Apple (on iOS), or Email only when initiating or managing an accountant link, never forcing authentication for unlinked organic users.

#### Scenario: Unauthenticated taxpayer confirms a valid invite code
- **WHEN** an unauthenticated taxpayer validates an accountant invite code and chooses to proceed
- **THEN** the system presents the sign-in flow and authenticates the taxpayer before persisting any cloud link

#### Scenario: Taxpayer cancels sign-in during linking
- **WHEN** the taxpayer dismisses or cancels authentication before completing the link
- **THEN** no accountant link is created and all existing local data remains strictly offline

### Requirement: Accountant plan status and client capacity enforcement
The system SHALL reject new client link activations when the target accountant's subscription plan is inactive or has reached its active client seat capacity, returning an actionable error without modifying local data.

#### Scenario: Accountant plan is inactive or suspended
- **WHEN** a taxpayer attempts to link using an invite code belonging to an accountant whose plan is inactive
- **THEN** the backend rejects the link request and the app displays `"Este contador não está com o plano ativo no momento."`

#### Scenario: Accountant active client seat limit is reached
- **WHEN** a taxpayer attempts to link to an accountant whose active linked client count already equals their plan's `maxClients` limit
- **THEN** the backend rejects the link request and the app informs the taxpayer that the office has reached its client limit without altering local records

### Requirement: Explicit LGPD sensitive-data consent before activation
Before activating cloud synchronization with an accountant, the system SHALL present a dedicated Brazilian Portuguese consent summary disclosing sensitive health receipt sharing, accountant controller responsibility, and revocation rights, requiring explicit affirmative acceptance.

#### Scenario: Taxpayer accepts LGPD sharing consent
- **WHEN** an authenticated taxpayer reviews the consent terms and taps `"Concordar e conectar"`
- **THEN** the system records `consentVersion`, timestamp, and `activeAccountantId` on the cloud link before enabling synchronization

#### Scenario: Taxpayer declines LGPD sharing consent
- **WHEN** the taxpayer declines or cancels the consent step
- **THEN** the system aborts link activation, does not upload any local records or receipts, and keeps the workspace offline

### Requirement: Active accountant status display and switching
While linked, Settings (`"Meu Contador"`) SHALL display the connected accountant's name, CRC, link timestamp, and sync status, and SHALL allow switching directly to another valid accountant code without losing local fiscal records.

#### Scenario: Taxpayer switches from Accountant A to Accountant B
- **WHEN** a linked taxpayer validates Accountant B's invite code, confirms switching, and accepts consent
- **THEN** `activeAccountantId` updates atomically to Accountant B, revoking Accountant A's cloud read access immediately while preserving existing taxpayer records and local files

### Requirement: Offline-preserving accountant unlinking
A linked taxpayer SHALL be able to unlink their active accountant from Settings (`"Meu Contador"`) at any time, immediately stopping cloud synchronization and revoking accountant cloud access while retaining 100% of local expenses, receipts, and dependents offline.

#### Scenario: Taxpayer confirms unlinking their accountant
- **WHEN** a linked taxpayer taps `"Desconectar contador"` and confirms the action
- **THEN** the system clears `activeAccountantId` in the cloud, stops background cloud synchronization, revokes the accountant's access to cloud documents and receipts, and keeps all local expenses and receipt files intact for offline use
