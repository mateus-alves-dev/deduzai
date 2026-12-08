# privacy-and-lgpd-compliance Specification

## Purpose

Ensures DeduzAí provides accurate LGPD-compliant privacy disclosures matching actual network and storage behavior, publishes store-required public Privacy Policy and Support pages, exposes a support/DPO contact channel, and allows users to erase all local data inside the app.

## Requirements

### Requirement: Privacy Policy accurately discloses local data and optional CNPJ lookup
The in-app Privacy Policy screen (`"Política de Privacidade"`) SHALL disclose all locally stored data, the optional public CNPJ lookup to `brasilapi.com.br`, and the conditional cloud sync to Firebase (`southamerica-east1`) activated only upon accountant linking—including sensitive health receipt sharing, accountant controller role, DeduzAí operator role, and consent revocation.

#### Scenario: User reads Privacy Policy in Settings
- **WHEN** the user opens `"Política de Privacidade"` from Settings
- **THEN** the screen discloses local storage of expenses, image and PDF receipts, dependents, and preferences for offline users
- **AND** states that optional CNPJ enrichment transmits only the provider's 14-digit CNPJ over HTTPS to `brasilapi.com.br`
- **AND** explains that cloud sync to Firebase in São Paulo (`southamerica-east1`) occurs solely when the user authenticates and consents to link an accountant, clarifying LGPD sensitive-data handling and revocation rights

### Requirement: Legal documents expose a support and LGPD contact channel
Both `"Política de Privacidade"` and `"Termos de Uso"` SHALL display a dedicated contact section with a configurable support/LGPD email address so users can reach the maintainer for privacy rights or support inquiries.

#### Scenario: User checks contact details in legal screens
- **WHEN** the user views `"Política de Privacidade"` or `"Termos de Uso"`
- **THEN** a `"Contato"` section displays the configured support/LGPD contact email and updated revision date

### Requirement: Static public Privacy Policy and Support pages are maintained in-repo
The repository SHALL include self-contained, responsive static HTML pages in Brazilian Portuguese (`docs/site/`) for the Privacy Policy and Support whose disclosures match the in-app hybrid Privacy Policy, store privacy declarations, and cloud account deletion instructions.

#### Scenario: Maintainer publishes store URLs from repository site assets
- **WHEN** the static site directory (`docs/site/`) is deployed to HTTPS hosting
- **THEN** a public Privacy Policy page and a public Support page (with FAQ, cloud account deletion guide, and contact email) are accessible without authentication
- **AND** the Privacy Policy text matches the in-app disclosure regarding local storage, BrasilAPI lookup, conditional Firebase (`southamerica-east1`) sync when linked to an accountant, and LGPD rights

### Requirement: User can permanently erase all local data from Settings
The `"Dados"` section of Settings SHALL provide an `"Apagar todos os dados"` action requiring explicit two-step destructive confirmation; upon confirmation, it deletes all local database records, receipt files, scheduled notifications, and active local link state, prompting or coordinating cloud deletion if an account is currently linked.

#### Scenario: User cancels full data erasure
- **WHEN** the user taps `"Apagar todos os dados"` and cancels at either confirmation step
- **THEN** no database records, receipt files, cloud accounts, or scheduled notifications are deleted

#### Scenario: User confirms full data erasure
- **WHEN** an unlinked user taps `"Apagar todos os dados"` and completes the two-step confirmation
- **THEN** all tables in the local SQLite database are cleared, all receipt files in the app's receipt directory are deleted, all scheduled notifications are cancelled, biometric lock and onboarding state are reset, and the app navigates to the initial onboarding flow with a confirmation feedback message

#### Scenario: User confirms full data erasure while linked to an accountant
- **WHEN** a cloud-linked user triggers `"Apagar todos os dados"`
- **THEN** the confirmation dialog clarifies whether cloud data will also be erased via full account deletion or only local device storage is cleared after revoking/signing out of the device session

### Requirement: Cloud-linked users can permanently delete their cloud account in-app
When authenticated in accountant-linked mode, the system SHALL provide an in-app `"Excluir conta na nuvem"` action with two-step destructive confirmation that revokes accountant access, deletes the cloud authentication account, and removes all synced cloud documents and receipt binaries.

#### Scenario: Linked user confirms permanent cloud account deletion
- **WHEN** an authenticated user selects `"Excluir conta na nuvem"`, completes the two-step confirmation, and satisfies recent-login verification if prompted
- **THEN** the backend revokes `activeAccountantId`, deletes all Firestore documents and Cloud Storage receipts under `users/{clientUid}`, and deletes the cloud authentication user
- **AND** local link credentials are cleared while informing the user clearly whether local device expenses are kept offline or erased as chosen

#### Scenario: Recent authentication is required before account deletion
- **WHEN** the cloud provider rejects account deletion because the user's sign-in session is stale
- **THEN** the app prompts the user to re-authenticate and retries deletion cleanly without leaving partial orphaned credentials
