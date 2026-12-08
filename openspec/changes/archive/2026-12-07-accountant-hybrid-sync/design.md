# Design

## Context

DeduzAí V1 is an offline-first Flutter (iOS & Android) application built on Riverpod (`flutter_riverpod`), `go_router`, and a local SQLite database via Drift (`AppDatabase`, currently `schemaVersion = 13` with 8 tables/DAOs in `lib/core/database/`). Key existing properties directly enable an incremental hybrid architecture:

- `Expenses` and `Dependents` already use UUID v4 primary keys, `updatedAt` timestamps, and `deletedAt` soft-delete markers (`lib/core/database/tables/expenses_table.dart`).
- `ReceiptStorageHelper` already writes receipts to app documents using portable `receipt_<uuid>.<ext>` filenames and tracks MIME types and byte sizes in `Receipts`.
- `LocalDataErasureService` provides atomic local cleanup of all Drift tables, receipt files, staging directories, and scheduled notifications.
- All user-facing UI strings are in Brazilian Portuguese (`pt-BR`); code and specs are in English; monetary amounts are integer *centavos*.

See `proposal.md` for business motivation and capability scope.

## Goals / Non-Goals

**Goals:**
- Keep 100% of existing offline-first speed, fiscal calculations, and zero cloud traffic for unlinked organic users.
- Provide reliable near-real-time synchronization to Firebase (`southamerica-east1` — São Paulo) when a taxpayer links to an accountant, including seamless catch-up backfill for existing offline data.
- Guarantee zero write conflicts between taxpayer mobile mutations and accountant web reviews via partitioned ownership.
- Provide instant, zero-migration accountant revocation and safe accountant switching using client-centric cloud paths (`users/{clientUid}/...`).
- Define an unambiguous Firestore, Cloud Storage, and Cloud Functions contract for the companion TypeScript Next.js accountant portal.
- Satisfy LGPD sensitive health data rules and Apple App Store / Google Play B2B external-billing, Sign in with Apple, and in-app account deletion policies.

**Non-Goals:**
- Building the Next.js accountant web frontend or Cloud Functions deployment repository directly inside this Flutter repository (this change documents and tests against the shared contract and Emulator suite; the TypeScript portal repo consumes `docs/FIREBASE_CONTRACT.md`).
- Automated B2B subscription billing webhooks (Stripe/Asaas), push notifications for review feedback, light accountant white-label branding, or full multi-device cloud restore (all deferred to Phase 2).
- Blocking or altering the V1 offline store submission (`1.0.0+1`).

## Decisions

### 1. Local-First Drift + Persistent Outbox Sync vs. Dual Storage Backends

**Decision:** Keep Drift SQLite as the single source of truth for all UI queries, tax-readiness audits, refund simulations, search, and dossier exports across both modes. Add a persistent `sync_outbox` table and a background/foreground sync worker active **only** when `accountant_link_state.activeAccountantId` is non-null.

**Rationale:**
- Every existing service (`ExpenseService`, `AnnualSummaryService`, `TaxReadinessAuditService`, `SearchService`, `ExportService`, `DossierExportService`) operates synchronously/reactively on Drift without duplicating queries.
- Moment-of-expense capture in clinics/basements without signal commits locally in milliseconds and flushes later automatically.
- Transitioning from offline -> linked -> unlinked requires zero runtime repository swapping.

**Alternatives Considered:**
- *If-else dual backend (`if linked -> Firestore else Drift`)*: Rejected because it duplicates every filter, summary, and export query, breaks during offline->online transitions, and degrades capture latency on poor networks.

### 2. Partitioned Ownership for Conflict-Free Two-Party Collaboration

**Decision:** Partition write authority strictly by subcollection:
- **Taxpayer writes only:** `users/{clientUid}/expenses/{expenseId}`, `receipts/{receiptId}`, `dependents/{dependentId}`, `monthly_checkins/{yearMonth}`, and `users/{clientUid}` (`taxProfile`).
- **Accountant writes only:** `users/{clientUid}/reviews/{expenseId}` (`accountantId`, `status`, `note`, `suggestedCategory`, `updatedAt`).

**Rationale:**
- Eliminates field-level merge conflicts, CRDT complexity, and silent overwrites when a taxpayer edits offline while an accountant reviews online.
- Gives accountants actionable workflow value beyond passive read-only viewing (`approved`, `needs_fix` with notes and suggested category).
- If a taxpayer edits an expense whose review is `needs_fix`, `expenses/{id}.updatedAt` becomes newer than `reviews/{id}.updatedAt` (and the app clears/updates the local display status to `"Reenviado para revisão"`), signaling re-review cleanly without mutating the `reviews` document from the client.

**Alternatives Considered:**
- *Read-only accountant access*: Rejected because accountants still fall back to WhatsApp to ask clients to fix blurry receipts or missing CNPJs.
- *Full bidirectional expense editing*: Rejected for Phase 1 due to offline conflict resolution complexity and audit-trail ambiguity.

### 3. Client-Centric Tenant Isolation (`users/{clientUid}`) & `southamerica-east1` Region

**Decision:** Store all synced documents under `users/{clientUid}/...` and receipt binaries under `users/{clientUid}/receipts/{receiptId}.{ext}`, gated by `users/{clientUid}.activeAccountantId` and Firebase Auth Custom Claims (`request.auth.token.accountantId`), all pinned to `southamerica-east1` (São Paulo).

**Rationale:**
- Switching from Accountant A to Accountant B or unlinking only updates `activeAccountantId` inside a server-side Cloud Function transaction. Accountant A loses read access instantaneously via Security Rules without copying or migrating years of receipt files.
- Keeps Brazilian sensitive health receipts inside Brazilian cloud infrastructure (`southamerica-east1`) for LGPD alignment.

**Alternatives Considered:**
- *Nesting client data under `accountants/{accountantId}/clients/{clientUid}`*: Rejected because changing accountants requires migrating collections and Storage objects, and unlinking creates ownership confusion over the taxpayer's 5-year receipt archive.

### 4. Invite Code / QR Code + On-Demand Auth vs. Store Attribution

**Decision:** Activate accountant linking via explicit invite code (e.g., `DEDUZ-SILVA`) or QR code scanned/typed from onboarding Step 1 (`"Tenho código de contador"`) or Settings (`"Meu Contador"`), triggering Firebase Auth (Google, Sign in with Apple on iOS, Email) only when the taxpayer commits to linking.

**Rationale:**
- Firebase Dynamic Links is shut down, and deferred deep linking through App Store / Play Store installs is brittle (especially on iOS SKAdNetwork / privacy prompts).
- Lets organic offline users convert into accountant-linked users anytime without reinstalling.
- Organic users never see a login wall on first launch.

### 5. Companion Web Portal Stack (Next.js + Firebase TypeScript) vs. Flutter Web

**Decision:** Keep this repository purely for the Flutter mobile app and pair it with a separate TypeScript codebase (`Next.js` web portal + `Firebase Cloud Functions` + Firestore/Storage Security Rules) documented in `docs/FIREBASE_CONTRACT.md`, sharing annual tax brackets/caps via `config/fiscalYears/{year}` with bundled local fallback.

**Rationale:**
- Accountants work side-by-side with Receita Federal's desktop program (`Ctrl+F`, text copy/paste of CNPJs/amounts, multi-tab PDF inspection, dense tables), where DOM-native Next.js outperforms Canvas-rendered Flutter Web.
- Cloud Functions already require TypeScript/Node; sharing exact Firestore/Review schemas across Functions and Next.js eliminates contract drift.

### 6. Local Drift Schema v14 Additions

**Decision:** Upgrade `AppDatabase` (`schemaVersion = 14`) additively:
1. **`Receipts` additions:** nullable `sha256` (`TEXT`), `remoteStoragePath` (`TEXT`), and `syncState` (`TEXT`, default `'local_only'`).
2. **`AccountantLinkState` table** (single-row state): `clientUid`, `activeAccountantId`, `accountantName`, `accountantCrc`, `inviteCode`, `consentVersion`, `consentAcceptedAt`, `linkedAt`, `lastSyncedAt`, `status` (`unlinked | linking | linked | auth_expired`).
3. **`SyncOutbox` table**: `id` (UUID), `entityType` (`expense | receipt | dependent | monthly_checkin | tax_profile`), `entityId`, `operation` (`upsert | delete`), `payloadJson`, `attemptCount`, `nextRetryAt`, `lastError`, `status` (`pending | in_flight | failed_permanent`), `createdAt`, `updatedAt`. Coalescing rule: new mutations for the same `(entityType, entityId)` supersede/replace prior pending rows so edits before flush upload only latest state.
4. **`ExpenseReviews` table**: `expenseId` (PK), `accountantId`, `status` (`pending | approved | needs_fix`), `note`, `suggestedCategory`, `reviewedAt`, `expenseUpdatedAtAtReview`, `localResubmitted` (`bool`).

**Rationale:** Additive columns/tables migrate existing V1 SQLite databases safely without touching existing user expenses or receipts, and keep offline users untouched (`sync_outbox` stays empty).

### 7. LGPD, Account Deletion & Store Compliance Architecture

**Decision:**
- Require explicit affirmative LGPD consent (`consentVersion` persisted server-side in `linkAccountant`) before uploading any health receipt or fiscal record.
- Implement server-side `unlinkAccountant` and `deleteClientAccount` callable Cloud Functions so revocation and account deletion are atomic (clearing Storage objects, Firestore subcollections, active seat counters, and Firebase Auth UID even if the client drops mid-request).
- Coordinate `LocalDataErasureService` with `AccountantLinkService` when linked: deleting cloud account revokes & purges cloud records first (handling recent-auth re-login if Firebase Auth raises `requires-recent-login`), while `"Apagar todos os dados"` explicitly warns/offers cloud deletion vs. local wipe + unlink/sign-out.
- Ensure zero external payment URLs, pricing, or subscription prompts appear anywhere in the iOS/Android UI (B2B reader model); enforce Sign in with Apple parity on iOS; update `ios/Runner/PrivacyInfo.xcprivacy` and `docs/site/` disclosures accurately.

## Data & Security Contract

```text
FIRESTORE (southamerica-east1)
==============================
config/fiscalYears/{year}               (public read; admin write)
  - educationCapInCents, pgblRatePercent, dependentDeductionInCents, brackets[], updatedAt

accountants/{accountantId}              (read: owning accountant via claim; write: Functions/Admin)
  - displayName, crc, inviteCode, planStatus ('active'|'inactive'), maxClients, activeClientsCount

accountantInvites/{inviteCode}          (write: Functions/Admin; read via validateInviteCode callable)
  - accountantId, active, displayName, crc

users/{clientUid}                       (read: owner OR matching activeAccountantId; write: owner taxProfile only; link fields via Functions)
  - activeAccountantId (string | null)
  - linkedAt, consentVersion, consentAcceptedAt, updatedAt
  - taxProfile: { grossIncomeByYear: { "2026": 12000000 } }

  /expenses/{expenseId}                 (write: owner; read: owner OR matching activeAccountantId)
    - date, fiscalYear, category, amountInCents, description,
      beneficiario, cnpj, dependentId, origem, createdAt, updatedAt, deletedAt

  /receipts/{receiptId}                 (write: owner; read: owner OR matching activeAccountantId)
    - expenseId, storagePath, mimeType, sizeBytes, sha256, ocrStatus, createdAt

  /dependents/{dependentId}             (write: owner; read: owner OR matching activeAccountantId)
    - name, relationship, birthDate, createdAt, updatedAt, deletedAt

  /monthly_checkins/{yearMonth}         (write: owner; read: owner OR matching activeAccountantId)
    - year, month, outcome, completedAt, updatedAt

  /reviews/{expenseId}                  (write: ONLY matching activeAccountantId; read: owner OR matching activeAccountantId)
    - accountantId, status ('pending'|'approved'|'needs_fix'),
      note, suggestedCategory, updatedAt

CLOUD STORAGE (southamerica-east1)
==================================
users/{clientUid}/receipts/{receiptId}.{ext}
  - write: owner only; contentType matches image/* (<= 10 MB) or application/pdf (<= 20 MB)
  - read: owner OR accountant where firestore.get(/databases/(default)/documents/users/$(clientUid)).data.activeAccountantId == request.auth.token.accountantId
```

**Callable Cloud Functions (`southamerica-east1`):**
1. `validateInviteCode({ code })` -> verifies code exists and accountant `planStatus == 'active'` and `activeClientsCount < maxClients`; returns `{ accountantId, displayName, crc }` (requires auth or rate-limited App Check; never exposes full accountant directory).
2. `linkAccountant({ code, consentVersion })` -> transactional update: verifies capacity, increments/decrements `activeClientsCount` cleanly if switching from prior accountant, sets `users/{uid}.activeAccountantId`, `linkedAt`, `consentVersion`, `consentAcceptedAt`.
3. `unlinkAccountant()` -> transactional update: decrements accountant's `activeClientsCount` (floored at 0), sets `users/{uid}.activeAccountantId = null`.
4. `deleteClientAccount()` -> verifies caller UID, runs `unlinkAccountant` cleanup if linked, recursively deletes Firestore subcollections (`expenses`, `receipts`, `dependents`, `monthly_checkins`, `reviews`) + `users/{uid}` + Storage prefix `users/{uid}/receipts/`, and deletes the Firebase Auth user.

## Risks / Trade-offs

- **Large initial upload when organic user links after months offline** → Mitigation: Run outbox worker asynchronously in bounded sequential batches (e.g., 2 concurrent uploads max) with progress banner in `"Meu Contador"` and resumable Storage uploads so UI and receipt capture stay responsive.
- **Accountant portal Firestore read amplification & 5-year Storage egress** → Mitigation: Query accountant dashboard scoped by fiscal year + pagination, enforce image compression (`flutter_image_compress`) and hard Storage Security Rule size caps (10 MB image / 20 MB PDF), and store SHA-256 to skip redundant re-uploads.
- **Unlinked users accidentally triggering Firebase network calls at startup** → Mitigation: Gate `Firebase.initializeApp()` and Auth/Firestore/Storage provider initialization behind lazy on-demand triggers or strict `isLinked` checks, verified by an automated offline regression test asserting zero network calls when unlinked.
- **Apple App Store rejection over B2B billing or Sign in with Apple / Account Deletion** → Mitigation: Enforce zero pricing/checkout UI in mobile builds, equal-prominence Sign in with Apple alongside Google/Email, and end-to-end tested in-app cloud account deletion handling stale auth (`requires-recent-login`).
- **Drift v13 -> v14 migration on existing V1 installs** → Mitigation: Purely additive columns/tables guarded with `_hasColumn`/`_hasTable` helpers matching existing `AppDatabase` migration style, tested with schema migration unit tests.

## Migration Plan

1. **Prerequisite (Phase 0):** Complete remaining manual verification task 7.2 in `pdf-receipt-and-share-import` and ship V1 offline `1.0.0+1` to App Store and Google Play.
2. **Contract & Backend Setup (Phase 1 Start):** Publish `docs/FIREBASE_CONTRACT.md` and deploy/emulator-verify Firestore/Storage rules and the 4 callable Cloud Functions in `southamerica-east1` alongside the companion TypeScript repository.
3. **Mobile Rollout:** Ship Drift v14 additive migration and gated Firebase integration; existing V1 users upgrade cleanly in offline mode with zero UX disruption and can opt into accountant linking from Settings (`"Meu Contador"`) anytime.
4. **Rollback:** Because Drift remains the local source of truth and Firebase sync is gated behind `activeAccountantId`, disabling the feature flag or revoking linking reverts clients cleanly to local-only operation without data loss.
