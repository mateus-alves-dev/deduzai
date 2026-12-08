# hybrid-cloud-sync Specification

## Purpose

Provides optional, local-first cloud synchronization of taxpayer fiscal data and receipts to Firebase in the São Paulo (`southamerica-east1`) region only while linked to an active accountant, ensuring strict multi-tenant isolation and zero cloud traffic for organic offline users.

## ADDED Requirements

### Requirement: Zero cloud network activity for unlinked organic users
When no accountant link is active, the system SHALL operate strictly on local storage and SHALL NOT initiate cloud authentication, database listeners, background uploads, or analytics/cloud telemetry connections.

#### Scenario: Unlinked user creates and exports expenses offline
- **WHEN** a taxpayer without an active accountant link launches the app, creates expenses with receipts, and exports reports
- **THEN** all data stays strictly on the device and zero requests are sent to cloud sync or storage endpoints

### Requirement: Local-first persistence and queued outbox sync when linked
All taxpayer reads and writes SHALL continue to commit to local storage first, and while an accountant link is active, mutations to synced entities SHALL be enqueued in a persistent local outbox for background synchronization.

#### Scenario: Linked taxpayer captures an expense with poor or absent connectivity
- **WHEN** a linked taxpayer logs an expense and photo receipt while offline or inside a clinic with no signal
- **THEN** the expense and compressed receipt persist immediately to local storage as `"Pendente de envio"`
- **AND** the outbox automatically uploads the record and receipt once connectivity returns

### Requirement: Initial backfill upon linking an existing offline workspace
When a taxpayer with existing local fiscal records links to an accountant for the first time, the system SHALL enqueue all non-excluded existing synced records and receipt files for upload so the accountant receives the complete year-to-date history.

#### Scenario: Organic user connects an accountant after months of offline usage
- **WHEN** a taxpayer who already has 30 local expenses, dependents, and monthly check-ins completes accountant linking
- **THEN** the system queues those existing records and receipts into the outbox and uploads them sequentially in the background

### Requirement: Synchronized dataset scope and local-only exclusions
While linked, the system SHALL synchronize taxpayer expenses (including soft deletes via `deletedAt`), receipts (metadata, SHA-256 checksum, and binary file), dependents, monthly check-ins, and fiscal tax profile settings, while keeping filter favorites, CNPJ preferences, biometric lock settings, and reminder schedules strictly local.

#### Scenario: Taxpayer changes local UI or security preferences while linked
- **WHEN** a linked taxpayer saves a search filter favorite, configures biometric lock, or changes reminder schedule
- **THEN** no cloud sync operation is queued or transmitted for those device-local preferences

### Requirement: Receipt file size enforcement and integrity checksums
Before uploading any receipt binary to cloud storage, the system SHALL compute a SHA-256 digest and enforce maximum upload limits of 10 MB for images and 20 MB for PDFs, matching backend storage security rules.

#### Scenario: Linked user attaches a valid compressed image or PDF receipt
- **WHEN** a receipt file within size limits (image <= 10 MB, PDF <= 20 MB) is queued for upload
- **THEN** the system computes its SHA-256 checksum, uploads the file to `users/{clientUid}/receipts/{receiptId}.{ext}`, and records the storage path, MIME type, byte size, and SHA-256 in the receipt metadata document

#### Scenario: Oversized receipt exceeds cloud upload policy
- **WHEN** a legacy or external file exceeds the cloud upload size threshold
- **THEN** the local record remains intact on device, the sync item surfaces a clear actionable file-size error without crashing, and other queued items continue syncing

### Requirement: Resilient retry and backoff on sync failures
Failed cloud sync items SHALL retry automatically with bounded exponential backoff without blocking local app usage, surfacing a recoverable sync status indicator in Settings when retries exhaust or authentication expires.

#### Scenario: Cloud session expires while sync items are pending
- **WHEN** a linked user's cloud session token expires or is revoked during background sync
- **THEN** pending mutations remain safely queued in the local outbox and Settings displays a prompt to re-authenticate without losing local changes

### Requirement: Multi-tenant data isolation in southamerica-east1
All cloud sync databases, functions, and receipt storage buckets SHALL reside in `southamerica-east1` (São Paulo), storing taxpayer records under `users/{clientUid}` so only the owning taxpayer can write fiscal records and only the accountant matching `activeAccountantId` can read them.

#### Scenario: Accountant attempts to access an unlinked or former client's data
- **WHEN** an accountant requests documents or receipt files for a `clientUid` whose `activeAccountantId` is null or belongs to another accountant
- **THEN** security rules deny both Firestore reads and Cloud Storage downloads

#### Scenario: Accountant attempts to mutate taxpayer expense or receipt records
- **WHEN** an accountant attempts to create, update, or delete documents under `users/{clientUid}/expenses`, `receipts`, `dependents`, or `monthly_checkins`
- **THEN** security rules reject the write because taxpayer fiscal records are strictly client-owned

### Requirement: Shared fiscal-year configuration with offline fallback
The system SHALL support reading annual IRPF deduction caps and tax brackets from the shared cloud fiscal configuration (`config/fiscalYears/{year}`) when online, falling back deterministically to the bundled local configuration when offline or unlinked.

#### Scenario: App launches offline or unlinked
- **WHEN** the app computes annual deduction caps or refund simulations without cloud access
- **THEN** calculations use the bundled local fiscal-year tax configuration identically to V1
