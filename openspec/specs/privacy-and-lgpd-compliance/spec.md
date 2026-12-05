# privacy-and-lgpd-compliance Specification

## Purpose

Ensures DeduzAí provides accurate LGPD-compliant privacy disclosures matching actual network and storage behavior, publishes store-required public Privacy Policy and Support pages, exposes a support/DPO contact channel, and allows users to erase all local data inside the app.

## Requirements

### Requirement: Privacy Policy accurately discloses local data and optional CNPJ lookup
The in-app Privacy Policy screen (`"Política de Privacidade"`) SHALL accurately list all locally stored data types (expenses, image and PDF receipts, dependents, recurring rules, tax profile settings, and local backups) and SHALL explicitly disclose that optional CNPJ enrichment sends only the provider's 14-digit CNPJ over HTTPS to `brasilapi.com.br` without transmitting user identity, CPF, amounts, or receipt files.

#### Scenario: User reads Privacy Policy in Settings
- **WHEN** the user opens `"Política de Privacidade"` from Settings
- **THEN** the screen discloses local storage of expenses, image and PDF receipts, dependents, and preferences
- **AND** it states that the only external network call is the optional public CNPJ lookup to BrasilAPI (`brasilapi.com.br`) containing solely the 14-digit CNPJ
- **AND** it does not falsely claim zero external network calls

### Requirement: Legal documents expose a support and LGPD contact channel
Both `"Política de Privacidade"` and `"Termos de Uso"` SHALL display a dedicated contact section with a configurable support/LGPD email address so users can reach the maintainer for privacy rights or support inquiries.

#### Scenario: User checks contact details in legal screens
- **WHEN** the user views `"Política de Privacidade"` or `"Termos de Uso"`
- **THEN** a `"Contato"` section displays the configured support/LGPD contact email and updated revision date

### Requirement: Static public Privacy Policy and Support pages are maintained in-repo
The repository SHALL include self-contained, responsive static HTML pages in Brazilian Portuguese for the Privacy Policy and Support (ready for HTTPS hosting via GitHub Pages or a custom domain) whose privacy disclosures match the in-app Privacy Policy and Apple/Google store privacy declarations.

#### Scenario: Maintainer publishes store URLs from repository site assets
- **WHEN** the static site directory (`docs/site/`) is deployed to HTTPS hosting
- **THEN** a public Privacy Policy page and a public Support page (with FAQ and contact email) are accessible without authentication
- **AND** the Privacy Policy text matches the in-app disclosure regarding local storage, BrasilAPI CNPJ lookup, and LGPD rights

### Requirement: User can permanently erase all local data from Settings
The `"Dados"` section of Settings SHALL provide an `"Apagar todos os dados"` action requiring explicit two-step destructive confirmation; upon confirmation, the system SHALL permanently delete all local database records, remove all stored receipt files from disk, cancel scheduled local notifications, invalidate live providers, and return the user to a clean initial state.

#### Scenario: User cancels full data erasure
- **WHEN** the user taps `"Apagar todos os dados"` and cancels at either confirmation step
- **THEN** no database records, receipt files, or scheduled notifications are deleted

#### Scenario: User confirms full data erasure
- **WHEN** the user taps `"Apagar todos os dados"` and completes the two-step confirmation
- **THEN** all tables in the local SQLite database are cleared, all receipt files in the app's receipt directory are deleted, all scheduled notifications are cancelled, biometric lock and onboarding state are reset, and the app navigates to the initial onboarding flow with a confirmation feedback message
