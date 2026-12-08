# initial-onboarding Specification

## Purpose

Guides first-time DeduzAí users through a lightweight, skippable initial setup flow that explains the app's tax deduction value proposition, configures reminder notifications, optionally registers initial dependents, and transitions directly into logging their first deductible expense.

## Requirements

### Requirement: First-launch onboarding presentation and persistence
The system SHALL display the onboarding flow once on first launch and persist completion so returning users open directly on the main expense list.

#### Scenario: Fresh installation first launch
- **WHEN** the app launches for the first time with no recorded onboarding completion and no existing expenses
- **THEN** the app opens directly on step 1 of the onboarding flow without flashing the main expense list

#### Scenario: Subsequent launch after completion
- **WHEN** the user has previously completed or skipped onboarding and relaunches the app
- **THEN** the app opens directly on the main expense list (`/expenses`)

#### Scenario: Upgrade from an earlier app version with existing data
- **WHEN** an existing user updates to a version with onboarding and already has at least one expense recorded in local storage
- **THEN** the system automatically marks onboarding as completed and opens directly on the main expense list without showing onboarding

### Requirement: Multi-step guided onboarding flow
The onboarding flow SHALL present four ordered steps with a progress indicator, allow initiating optional accountant linking from step 1 without slowing organic users, and allow navigating backward to previous steps before completion.

#### Scenario: Step 1 — Value proposition
- **WHEN** the user views step 1 of onboarding
- **THEN** the screen presents DeduzAí's value proposition in Brazilian Portuguese—tracking deductible expenses year-round (Saúde, Educação, Previdência, Pensão, Dependentes) and keeping receipts organized for the Imposto de Renda
- **AND** provides a primary `"Começar"` button to advance to step 2 and a secondary `"Tenho código de contador"` action to optionally link an accountant

#### Scenario: Linking an accountant from step 1
- **WHEN** the user taps `"Tenho código de contador"` on step 1 and completes invite-code/QR validation, authentication, and LGPD consent
- **THEN** the accountant link is persisted and the user advances cleanly to step 2 (reminder configuration)
- **AND** canceling the linking modal returns the user to step 1 without network or authentication state changes

#### Scenario: Step 2 — Reminder configuration
- **WHEN** the user views step 2 of onboarding
- **THEN** the screen allows choosing a reminder frequency (`"Desativado"`, `"Diário"`, `"Semanal"`, `"Mensal"`) and, when a frequency other than `"Desativado"` is selected, a time of day (`"Manhã 8h"`, `"Tarde 13h"`, `"Noite 20h"`)
- **AND** defaults to `"Mensal"` and `"Manhã 8h"` (matching existing app defaults)
- **WHEN** the user taps `"Continuar"`
- **THEN** the selected frequency and time of day are persisted and scheduled

#### Scenario: Step 3 — Optional initial dependents
- **WHEN** the user views step 3 of onboarding
- **THEN** the screen explains that registering dependents increases annual IR deduction estimates
- **AND** allows adding one or more dependents using the standard dependent creation form, displaying added dependents in the step with the option to edit or remove them
- **AND** allows advancing to step 4 with zero dependents added via `"Continuar"`

#### Scenario: Step 4 — Ready to record first expense
- **WHEN** the user views step 4 of onboarding
- **THEN** the screen confirms setup is complete and presents a primary `"Registrar primeiro gasto"` button and a secondary `"Explorar o app"` button

#### Scenario: Launching first expense creation from onboarding
- **WHEN** the user taps `"Registrar primeiro gasto"` on step 4
- **THEN** onboarding is marked as completed
- **AND** the app navigates to the new expense form (`/expenses/new`) with `/expenses` as the back destination so canceling or saving returns to the main expense list

#### Scenario: Entering the app without immediately creating an expense
- **WHEN** the user taps `"Explorar o app"` on step 4
- **THEN** onboarding is marked as completed
- **AND** the app navigates directly to the main expense list (`/expenses`)

### Requirement: Skip option available on every onboarding step
The onboarding flow SHALL provide a `"Pular"` action visible on every step so users can exit immediately into the app at any point.

#### Scenario: Skipping on step 1
- **WHEN** the user taps `"Pular"` on step 1
- **THEN** onboarding is marked as completed and the app navigates directly to `/expenses`

#### Scenario: Skipping after configuring earlier steps
- **WHEN** the user optionally links an accountant from step 1, saves reminder preferences on step 2, or adds a dependent on step 3 and then taps `"Pular"`
- **THEN** onboarding is marked as completed, all previously saved accountant link state, reminder preferences, and dependents are preserved, and the app navigates directly to `/expenses`

### Requirement: Notification permission request during onboarding
When the user confirms an active reminder schedule in onboarding, the system SHALL request OS notification permission without blocking completion if denied.

#### Scenario: User chooses an active frequency and grants permission
- **WHEN** the user selects `"Diário"`, `"Semanal"`, or `"Mensal"` on step 2 and taps `"Continuar"`, and notification permission is not yet granted
- **THEN** the system requests OS notification permission
- **AND** persists the chosen frequency and time of day, schedules reminders, and advances to step 3

#### Scenario: User denies notification permission during onboarding
- **WHEN** the user denies the OS notification permission prompt on step 2
- **THEN** the onboarding flow does not block or error; it advances cleanly to step 3 while preserving the user's chosen preferences (so reminders activate if permission is granted later)

#### Scenario: User disables reminders during onboarding
- **WHEN** the user selects `"Desativado"` on step 2 and taps `"Continuar"`
- **THEN** the system persists `"Desativado"`, cancels any scheduled reminders, does not trigger the OS notification permission dialog, and advances to step 3
