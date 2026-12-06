# shareable-ir-summary-card Specification

## Purpose

Enables DeduzAí users to organically acquire new users by generating and sharing privacy-safe, branded IRPF summary and readiness image cards (1:1 and 9:16) or direct text invitations with configurable UTM links, 100% offline-first and LGPD-compliant.

## Requirements

### Requirement: Privacy-by-default shareable card content
The system SHALL generate shareable IR summary cards with monetary values hidden by default, displaying only non-sensitive organizational milestones for the selected fiscal year: fiscal year label, tax readiness score percentage, count of expenses with accessible receipts, and count of active deductible categories. The card SHALL NEVER include CPF, CNPJ, gross annual income, dependent names or counts, provider/beneficiary names, or itemized expense descriptions.

#### Scenario: Card opens in privacy mode by default
- **WHEN** the user opens the shareable card preview for a fiscal year with recorded expenses
- **THEN** the option to hide monetary values is enabled by default
- **AND** the preview displays the fiscal year, tax readiness percentage, organized receipt count, active category count, and DeduzAí branding
- **AND** no BRL currency amounts, CPF, CNPJ, provider names, dependent names, or gross income appear on the card

#### Scenario: Sensitive personal and fiscal fields are always excluded
- **WHEN** a user has expenses with CNPJ, beneficiary names, linked dependents, and a saved gross annual income
- **THEN** neither the rendered card image nor the accompanying share caption contains any CPF, CNPJ, beneficiary name, dependent name, or gross annual income value regardless of privacy toggle state

### Requirement: Explicit opt-in for estimated tax savings display
The system SHALL allow the user to explicitly opt in to display their estimated IRPF tax savings (in BRL) on the shareable card only when a positive estimated refund/savings simulation is available for the selected fiscal year. Whenever estimated savings are displayed, the card SHALL include a clear Portuguese disclaimer stating that the figure is an estimate and does not replace Receita Federal's official program.

#### Scenario: User opts in to show estimated savings with valid simulation
- **WHEN** the selected fiscal year has a positive estimated tax savings simulation and the user enables the `"Mostrar economia estimada"` option
- **THEN** the card preview updates to display the formatted estimated savings amount in BRL
- **AND** the card displays the non-official estimate disclaimer in Brazilian Portuguese

#### Scenario: Estimated savings toggle is unavailable without a positive simulation
- **WHEN** the user has not entered gross annual income for the selected fiscal year or the simulated estimated savings is zero
- **THEN** the `"Mostrar economia estimada"` toggle is disabled with a brief explanation indicating that a refund simulation is required
- **AND** the card remains in non-monetary milestone mode

### Requirement: Aspect ratio format selection and offline image rendering
The system SHALL allow the user to switch between two card aspect ratios — `"Quadrado (1:1)"` for messaging/feeds and `"Stories (9:16)"` for vertical stories/status — and render the selected card locally to a high-resolution PNG image file without making any external network requests.

#### Scenario: User switches between 1:1 and 9:16 formats
- **WHEN** the user selects `"Stories (9:16)"` in the shareable card preview
- **THEN** the live preview updates to a 9:16 vertical layout without clipping text or branding
- **AND** selecting `"Quadrado (1:1)"` returns the preview to the 1:1 square layout

#### Scenario: Card renders offline to a local PNG file
- **WHEN** the user taps `"Compartilhar cartão"` while the device has no internet connection
- **THEN** the system renders the card locally into a temporary PNG file and invokes the platform native share sheet with the image and a Portuguese caption containing the DeduzAí acquisition link
- **AND** zero external network calls are made

### Requirement: Contextual in-app entry points for card sharing and direct invites
The system SHALL expose user acquisition actions across three contextual locations: the Annual Summary screen (when the selected fiscal year has expenses), the Tax Readiness Audit screen (when the fiscal year has a positive readiness score), and Settings (always available for direct text-and-link invitations).

#### Scenario: Annual Summary exposes share-card action only when non-empty
- **WHEN** the user views the Annual Summary screen for a fiscal year with at least one recorded expense
- **THEN** a share-card action is visible and opens the shareable card preview for that fiscal year

#### Scenario: Annual Summary hides share-card action in empty state
- **WHEN** the user views the Annual Summary screen for a fiscal year with zero recorded expenses
- **THEN** the share-card action is not shown in the Annual Summary screen

#### Scenario: Tax Readiness Audit exposes contextual share CTA
- **WHEN** the user views the Tax Readiness Audit screen for a fiscal year with recorded expenses and a readiness score of 80% or higher
- **THEN** a contextual `"Compartilhar conquista"` action is displayed and opens the shareable card preview for that fiscal year

#### Scenario: Settings exposes direct app invitation regardless of expense count
- **WHEN** the user taps `"Indicar o DeduzAí"` in Settings (even with zero recorded expenses)
- **THEN** the system opens the platform native share sheet with a friendly Brazilian Portuguese invitation message and the configured DeduzAí acquisition URL with UTM parameters

### Requirement: Configurable UTM acquisition links
The system SHALL construct acquisition URLs from a centralized configurable base URL and append deterministic UTM query parameters (`utm_source=app_share`, `utm_medium=card` for image card shares or `utm_medium=invite` for direct Settings invitations, and `utm_campaign=ir_<year>` when a fiscal year applies or `utm_campaign=invite_settings` for Settings invitations).

#### Scenario: Card share URL includes card UTM parameters
- **WHEN** the user shares a card for fiscal year 2026
- **THEN** the share caption includes the configured acquisition URL with `utm_source=app_share`, `utm_medium=card`, and `utm_campaign=ir_2026`

#### Scenario: Direct invite URL includes invite UTM parameters
- **WHEN** the user shares an invitation from `"Indicar o DeduzAí"` in Settings
- **THEN** the shared text includes the configured acquisition URL with `utm_source=app_share`, `utm_medium=invite`, and `utm_campaign=invite_settings`

### Requirement: Graceful error handling and platform share positioning
The system SHALL prevent concurrent duplicate share triggers while rendering, provide valid popover positioning for tablet/iPad share sheets, and display a clear Brazilian Portuguese error message if image rendering or native sharing fails.

#### Scenario: Rendering or sharing failure shows user-friendly feedback
- **WHEN** local PNG rendering or native share sheet invocation throws an error
- **THEN** the app does not crash, re-enables the share button, and displays a Portuguese feedback message indicating that sharing could not be completed
