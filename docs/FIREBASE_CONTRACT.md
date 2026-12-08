# DeduzAí — Firebase Backend & Web Portal Contract

Authoritative contract for the **DeduzAí** hybrid cloud architecture connecting the offline-first Flutter mobile app and the companion TypeScript Next.js accountant portal.

All collection paths, field names, Storage paths/limits, Cloud Function signatures, and error codes in this document match [design.md](file:///Users/mateus/dev/deduzai/openspec/changes/accountant-hybrid-sync/design.md) and are verified by the reference rules and emulator suite in [docs/firebase/](file:///Users/mateus/dev/deduzai/docs/firebase/).

---

## 1. Region Pinning & Isolation Guarantees

| Service | Region | Purpose |
| :--- | :--- | :--- |
| Cloud Firestore | `southamerica-east1` (São Paulo) | Client fiscal documents, accountant links, and expense reviews |
| Cloud Storage | `southamerica-east1` (São Paulo) | Receipt binaries (`image/*` and `application/pdf`) |
| Cloud Functions (v2) | `southamerica-east1` (São Paulo) | Invite validation, transactional linking/unlinking, and account deletion |

- **LGPD Alignment:** Sensitive health receipts and fiscal records stay inside Brazilian cloud infrastructure (`southamerica-east1`).
- **Zero Cloud Traffic When Unlinked:** The Flutter app runs offline-first against Drift SQLite (`AppDatabase`). `Firebase.initializeApp()`, Auth, Firestore listeners, and Storage uploads are lazily gated and MUST NEVER execute when `activeAccountantId` is `null`.
- **Client-Centric Tenant Isolation:** All taxpayer data lives under `users/{clientUid}/...` and `users/{clientUid}/receipts/...`. Switching or unlinking accountants updates `users/{clientUid}.activeAccountantId` inside a server-side Cloud Function transaction, revoking prior accountant access instantaneously via Security Rules without migrating collections or Storage objects.

---

## 2. Authentication & Custom Claims

| Actor | Auth Mechanism | Identity Assertion in Rules |
| :--- | :--- | :--- |
| **Taxpayer (Mobile App)** | Firebase Auth on-demand (Google, Sign in with Apple on iOS, Email/Password) | `request.auth.uid == clientUid` |
| **Accountant (Web Portal)** | Firebase Auth with Admin-minted Custom Claim | `request.auth.token.accountantId` (non-empty `string`) |

- `request.auth.token.accountantId` MUST ONLY be provisioned via Firebase Admin SDK / backend provisioning; clients and portal users cannot self-assign custom claims.

---

## 3. Firestore Collections & Exact Field Schemas

### 3.1 `config/fiscalYears/{year}`

Shared annual IRPF brackets and deduction parameters (read online with deterministic bundled fallback in [fiscal_year_tax_config.dart](file:///Users/mateus/dev/deduzai/lib/core/domain/models/fiscal_year_tax_config.dart)).

- **Access:** Public read (`allow read: if true`); Admin SDK / Functions write only (`allow write: if false`).
- **Document ID:** 4-digit year string (e.g., `"2025"`, `"2026"`).

| Field | Type | Description / Example |
| :--- | :--- | :--- |
| `educationCapInCents` | `number` (int) | Annual education cap in centavos (`356150` = R$ 3.561,50) |
| `pgblRatePercent` | `number` (double) | Maximum PGBL deduction rate (`12`) |
| `dependentDeductionInCents` | `number` (int) | Annual per-dependent deduction in centavos (`227508` = R$ 2.275,08) |
| `simplifiedDiscountRatePercent` | `number` (double) | Simplified regime discount rate (`20`) |
| `simplifiedDiscountCapInCents` | `number` (int) | Simplified discount cap in centavos (`1675434` = R$ 16.754,34) |
| `isProvisional` | `boolean` | `true` when official Receita Federal table is provisional for the year |
| `brackets` | `array<map>` | Ordered progressive IRPF brackets (`[{ upperLimitInCents, ratePercent, deductionInCents }]`; `upperLimitInCents` is `null` on the top bracket) |
| `updatedAt` | `Timestamp` | Last server update timestamp |

> [!NOTE]
> `config/fiscalYears/{year}` is the canonical contract path from `design.md` and the OpenSpec specifications. Note that Firestore client SDKs require an even number of path segments for a document reference (whereas `config/fiscalYears/{year}` has 3 segments). Ensure the Firebase backend provisioning and client config reader agree on the physical Firestore document mapping if querying via standard client SDK `doc(...)` paths (for example, storing year maps inside `config/fiscalYears` or documents under `config/fiscalYears/years/{year}` alongside the rules pattern).

---

### 3.2 `accountants/{accountantId}`

Accountant firm/office metadata and seat accounting.

- **Access:** Read only by the owning accountant (`request.auth != null && request.auth.token.accountantId == accountantId`); Admin SDK / Cloud Functions write only (`allow write: if false`).

| Field | Type | Description |
| :--- | :--- | :--- |
| `displayName` | `string` | Office or accountant display name (e.g., `"Silva Contabilidade"`) |
| `crc` | `string` | CRC registration string (e.g., `"CRC-SP 123456/O-0"`) |
| `inviteCode` | `string` | Normalized uppercase invite code (e.g., `"DEDUZ-SILVA"`) |
| `planStatus` | `string` | `'active' \| 'inactive'` |
| `maxClients` | `number` (int) | Maximum concurrent linked client seats allowed by subscription plan |
| `activeClientsCount` | `number` (int) | Current active linked client count (`>= 0`), maintained transactionally by Cloud Functions |

---

### 3.3 `accountantInvites/{inviteCode}`

Invite code lookup index used strictly by Cloud Functions so clients cannot enumerate the accountant directory.

- **Access:** Direct client and accountant reads/writes denied (`allow read, write: if false`). Resolved solely via `validateInviteCode` and `linkAccountant`.
- **Document ID:** Normalized invite code (`code.trim().toUpperCase()`, e.g., `"DEDUZ-SILVA"`).

| Field | Type | Description |
| :--- | :--- | :--- |
| `accountantId` | `string` | Referenced `accountants/{accountantId}` document ID |
| `active` | `boolean` | Whether this invite code currently accepts lookups/links |
| `displayName` | `string` | Cached accountant display name |
| `crc` | `string` | Cached CRC registration |

---

### 3.4 `users/{clientUid}`

Taxpayer root workspace document.

- **Access:**
  - **Read:** Owning taxpayer (`request.auth.uid == clientUid`) OR active linked accountant (`resource != null && resource.data.activeAccountantId == request.auth.token.accountantId`).
  - **Create / Update (Taxpayer):** Owning taxpayer MAY ONLY set or modify `taxProfile` and `updatedAt`. Taxpayer MUST NOT write or mutate `activeAccountantId`, `linkedAt`, `consentVersion`, or `consentAcceptedAt` (all link/consent fields are written exclusively by Cloud Functions).
  - **Delete:** Denied directly via rules (`allow delete: if false`); MUST use `deleteClientAccount` callable.

| Field | Type | Owner | Description |
| :--- | :--- | :--- | :--- |
| `activeAccountantId` | `string \| null` | Functions/Admin | Active accountant ID, or `null` when unlinked |
| `linkedAt` | `Timestamp \| null` | Functions/Admin | Timestamp of current link activation |
| `consentVersion` | `string \| null` | Functions/Admin | Accepted LGPD consent version identifier (e.g., `"2026-01"`) |
| `consentAcceptedAt` | `Timestamp \| null` | Functions/Admin | Timestamp when taxpayer accepted LGPD consent |
| `updatedAt` | `Timestamp` | Taxpayer / Functions | Last update timestamp |
| `taxProfile` | `map` | Taxpayer | Taxpayer fiscal inputs, e.g. `{ "grossIncomeByYear": { "2026": 12000000 } }` (values in integer centavos) |

---

### 3.5 Subcollections under `users/{clientUid}/` (Partitioned Ownership)

Write authority is strictly partitioned so taxpayer mobile sync and accountant web reviews never target the same document:
- **Taxpayer writes only:** `expenses`, `receipts`, `dependents`, `monthly_checkins`, and `users/{clientUid}.taxProfile`.
- **Accountant writes only:** `reviews`.

#### `users/{clientUid}/expenses/{expenseId}`

- **Access:** Write (`create`, `update`, `delete`): owning taxpayer only; Read: owning taxpayer OR active linked accountant (`users/{clientUid}.activeAccountantId == request.auth.token.accountantId`).
- **Document ID:** UUID v4 matching local `Expenses.id`.

| Field | Type | Description |
| :--- | :--- | :--- |
| `date` | `Timestamp` | Expense date |
| `fiscalYear` | `number` (int) | Calendar fiscal year (`date.year`, e.g. `2026`) for year-scoped portal queries |
| `category` | `string` | `DeductionCategory.name`: `'saude' \| 'educacao' \| 'pensaoAlimenticia' \| 'previdenciaPrivada' \| 'dependentes' \| 'previdenciaSocial' \| 'doacoesIncentivadas' \| 'livroCaixa'` |
| `amountInCents` | `number` (int) | Amount in integer centavos |
| `description` | `string` | Expense description |
| `beneficiario` | `string \| null` | Provider / recipient name |
| `cnpj` | `string \| null` | 14-digit CNPJ string |
| `dependentId` | `string \| null` | Optional UUID referencing `dependents/{dependentId}` |
| `origem` | `string` | `'MANUAL' \| 'OCR' \| 'IMPORTADO' \| 'RECORRENTE'` |
| `createdAt` | `Timestamp` | Creation timestamp |
| `updatedAt` | `Timestamp \| null` | Last mutation timestamp (used for review resubmission comparison) |
| `deletedAt` | `Timestamp \| null` | Soft-delete tombstone timestamp (`null` when active) |

#### `users/{clientUid}/receipts/{receiptId}`

- **Access:** Write: owning taxpayer only; Read: owning taxpayer OR active linked accountant.
- **Document ID:** UUID v4 matching local `Receipts.id`.
- **Upload ordering invariant:** Upload the binary object to Cloud Storage first, then commit the Firestore `receipts/{receiptId}` metadata document.

| Field | Type | Description |
| :--- | :--- | :--- |
| `expenseId` | `string` | Referenced `expenses/{expenseId}` UUID |
| `storagePath` | `string` | Exact Cloud Storage path `users/{clientUid}/receipts/{receiptId}.{ext}` |
| `mimeType` | `string \| null` | e.g., `'image/jpeg'`, `'image/png'`, `'application/pdf'` |
| `sizeBytes` | `number \| null` | File size in bytes |
| `sha256` | `string \| null` | Lowercase hex SHA-256 digest of binary content |
| `ocrStatus` | `string \| null` | `'success' \| 'partial' \| 'failure' \| null` |
| `createdAt` | `Timestamp` | Creation timestamp |

#### `users/{clientUid}/dependents/{dependentId}`

- **Access:** Write: owning taxpayer only; Read: owning taxpayer OR active linked accountant.
- **Document ID:** UUID v4 matching local `Dependents.id`.

| Field | Type | Description |
| :--- | :--- | :--- |
| `name` | `string` | Dependent full name |
| `relationship` | `string` | `'FILHO' \| 'ENTEADO' \| 'CONJUGE' \| 'PAI_MAE' \| 'MENOR' \| 'OUTRO'` |
| `birthDate` | `Timestamp` | Dependent birth date |
| `createdAt` | `Timestamp` | Creation timestamp |
| `updatedAt` | `Timestamp \| null` | Last mutation timestamp |
| `deletedAt` | `Timestamp \| null` | Soft-delete tombstone timestamp |

#### `users/{clientUid}/monthly_checkins/{yearMonth}`

- **Access:** Write: owning taxpayer only; Read: owning taxpayer OR active linked accountant.
- **Document ID:** `YYYY-MM` (e.g., `"2026-03"`).

| Field | Type | Description |
| :--- | :--- | :--- |
| `year` | `number` (int) | 4-digit year (e.g., `2026`) |
| `month` | `number` (int) | Month `1..12` |
| `outcome` | `string` | `'completed' \| 'no_expenses'` |
| `completedAt` | `Timestamp` | Completion timestamp |
| `updatedAt` | `Timestamp` | Last update timestamp |

#### `users/{clientUid}/reviews/{expenseId}`

- **Access:**
  - **Read:** Owning taxpayer OR active linked accountant.
  - **Create / Update:** **ONLY** active linked accountant (`users/{clientUid}.activeAccountantId == request.auth.token.accountantId`), with `request.resource.data.accountantId == request.auth.token.accountantId` and `request.resource.data.status in ['pending', 'approved', 'needs_fix']`.
  - **Delete:** Denied (`allow delete: if false`); cleaned up only by `deleteClientAccount`.
- **Document ID:** `expenseId` (1:1 with `expenses/{expenseId}`).

| Field | Type | Description |
| :--- | :--- | :--- |
| `accountantId` | `string` | Authoring accountant ID (must match caller's `accountantId` token claim) |
| `status` | `string` | `'pending' \| 'approved' \| 'needs_fix'` |
| `note` | `string \| null` | Actionable guidance (e.g., `"Foto do recibo cortada"`, `"Falta CNPJ"`) |
| `suggestedCategory` | `string \| null` | Optional `DeductionCategory.name` suggestion |
| `updatedAt` | `Timestamp` | Review update timestamp |

- **Resubmission Detection (Zero Write Conflicts):** Taxpayers NEVER write to `reviews/{expenseId}`. When a taxpayer edits an expense marked `needs_fix`, `expenses/{expenseId}.updatedAt` becomes newer than `reviews/{expenseId}.updatedAt`, signaling `"Reenviado para revisão"` locally and in the accountant portal until the accountant emits a newer review.

#### Local-Only Excluded Datasets (Never Synced)

`filter_favorites`, `cnpj_preferences`, `recurring_expenses` templates, biometric lock settings (`biometric_lock_enabled`, `biometric_grace_period`), reminder schedules (`monthly_reminder_enabled`, `reminder_frequency`, `reminder_time_of_day`), `theme_mode`, and `diagnostic_logs` remain strictly local on-device.

---

## 4. Cloud Storage Contract (`southamerica-east1`)

- **Object Path:** `users/{clientUid}/receipts/{receiptId}.{ext}`
- **Read Rule:** Owning taxpayer (`request.auth.uid == clientUid`) OR active linked accountant (`firestore.get(/databases/(default)/documents/users/$(clientUid)).data.activeAccountantId == request.auth.token.accountantId`).
- **Write Rule:** Owning taxpayer ONLY (`request.auth != null && request.auth.uid == clientUid && request.resource != null`) subject to strict MIME type and byte-size caps:

| Content Type | Maximum Size | Bytes Limit |
| :--- | :--- | :--- |
| `image/*` | `10 MB` | `10 * 1024 * 1024` (`10485760`) |
| `application/pdf` | `20 MB` | `20 * 1024 * 1024` (`20971520`) |
| All other types (e.g., `text/plain`, `application/octet-stream`) | Rejected | Rejected |

---

## 5. Callable Cloud Functions (`southamerica-east1`)

All callable functions are deployed to region `southamerica-east1` (`firebase-functions/v2/https`).

### Standard Error Codes

| `HttpsError` Code | `details.reason` | Condition |
| :--- | :--- | :--- |
| `unauthenticated` | — | Caller is not signed in (`request.auth == null`) on authenticated callables |
| `invalid-argument` | — | Missing or blank required parameter (`code`, `consentVersion`) |
| `not-found` | — | Invite code not found, `accountantInvites/{code}.active != true`, or accountant doc missing |
| `failed-precondition` | `'inactive_plan'` | Target accountant `planStatus !== 'active'` |
| `failed-precondition` | `'capacity_reached'` | Target accountant `activeClientsCount >= maxClients` (for new link or switch) |

---

### 5.1 `validateInviteCode`

Resolves an accountant invite code without exposing the accountant directory. Allows unauthenticated callers during onboarding Step 1 before sign-in (protect with Firebase App Check in production).

- **Request:** `{ code: string }` (normalized via `trim().toUpperCase()`)
- **Validation:**
  1. Verify `code` is non-empty string (`invalid-argument`).
  2. Read `accountantInvites/{code}`; require `exists` and `active === true` (`not-found`).
  3. Read `accountants/{accountantId}`; require `exists` (`not-found`).
  4. Require `planStatus === 'active'` (`failed-precondition`, `details: { reason: 'inactive_plan' }`).
  5. Require `activeClientsCount < maxClients` (`failed-precondition`, `details: { reason: 'capacity_reached' }`).
- **Response:**
  ```json
  {
    "accountantId": "acc_silva",
    "displayName": "Silva Contabilidade",
    "crc": "CRC-SP 123456/O-0"
  }
  ```

---

### 5.2 `linkAccountant`

Transactionally links (or switches) the authenticated taxpayer to a validated accountant after explicit LGPD consent acceptance.

- **Auth:** Required (`request.auth != null`).
- **Request:** `{ code: string, consentVersion: string }`
- **Transactional Execution (all reads before writes):**
  1. Read `accountantInvites/{normalizedCode}` (`active === true` required -> `not-found`).
  2. Read `accountants/{targetAccId}` (`planStatus === 'active'` required -> `failed-precondition` / `inactive_plan`).
  3. Read `users/{uid}` to inspect existing `activeAccountantId` (`prevAccId`).
  4. If `prevAccId` is non-null and `prevAccId !== targetAccId`, read `accountants/{prevAccId}`.
  5. If `prevAccId !== targetAccId`, verify `targetAcc.activeClientsCount < targetAcc.maxClients` (`failed-precondition` / `capacity_reached`).
  6. If switching (`prevAccId && prevAccId !== targetAccId` and previous accountant exists), decrement `accountants/{prevAccId}.activeClientsCount` floored at `0`.
  7. If linking new or switching (`prevAccId !== targetAccId`), increment `accountants/{targetAccId}.activeClientsCount` by `1`.
  8. Merge `users/{uid}` with `activeAccountantId: targetAccId`, `linkedAt`, `consentVersion`, `consentAcceptedAt`, and `updatedAt`.
- **Response:**
  ```json
  {
    "activeAccountantId": "acc_silva",
    "displayName": "Silva Contabilidade",
    "crc": "CRC-SP 123456/O-0",
    "consentVersion": "2026-01",
    "linkedAt": "2026-03-01T12:00:00.000Z",
    "consentAcceptedAt": "2026-03-01T12:00:00.000Z"
  }
  ```

---

### 5.3 `unlinkAccountant`

Transactionally revokes the active accountant link while keeping taxpayer documents intact unless the user separately deletes their cloud account.

- **Auth:** Required (`request.auth != null`).
- **Request:** `{}` (empty)
- **Transactional Execution:**
  1. Read `users/{uid}`.
  2. If `activeAccountantId` is non-null, read `accountants/{activeAccountantId}`.
  3. If accountant exists, decrement `activeClientsCount` floored at `0`.
  4. If `users/{uid}` exists, set `activeAccountantId = null` and update `updatedAt`.
- **Response:**
  ```json
  {
    "unlinked": true,
    "previousAccountantId": "acc_silva"
  }
  ```

---

### 5.4 `deleteClientAccount`

Atomically unlinks any active accountant and permanently purges all cloud taxpayer records, receipt binaries, and Firebase Auth identity.

- **Auth:** Required (`request.auth != null`).
- **Request:** `{}` (empty)
- **Execution:**
  1. Verify caller UID (`request.auth.uid`).
  2. Run `unlinkAccountant` seat-decrement cleanup if `users/{uid}.activeAccountantId` is non-null.
  3. Recursively delete Firestore subcollections (`expenses`, `receipts`, `dependents`, `monthly_checkins`, `reviews`) and `users/{uid}`.
  4. Delete all Cloud Storage objects under prefix `users/{uid}/receipts/`.
  5. Delete the Firebase Auth user (`auth.deleteUser(uid)`).
- **Response:**
  ```json
  {
    "deleted": true,
    "uid": "<clientUid>"
  }
  ```

---

## 6. Per-Flavor Firebase Config Placement (`dev`, `staging`, `prod`)

The Flutter app defines three flavors in [lib/app/flavors.dart](file:///Users/mateus/dev/deduzai/lib/app/flavors.dart) (`AppFlavor.dev`, `AppFlavor.staging`, `AppFlavor.prod`) launched via `lib/main_dev.dart`, `lib/main_staging.dart`, and `lib/main_prod.dart`.

Each flavor MUST map to an isolated Firebase project configured in region `southamerica-east1` (e.g., `deduzai-dev`, `deduzai-staging`, `deduzai-prod`).

### Android (`google-services.json`)

Place the Firebase Android configuration files into Gradle flavor source directories under `android/app/src/`:

```text
android/app/src/
  dev/google-services.json
  staging/google-services.json
  prod/google-services.json
```

- Wire `com.google.gms.google-services` and matching `productFlavors` (`dev`, `staging`, `prod`) in [android/app/build.gradle.kts](file:///Users/mateus/dev/deduzai/android/app/build.gradle.kts), ensuring each Firebase Android app matches that flavor's `applicationId` (base production ID: `br.com.skillo.deduzai`, with optional `.dev` / `.staging` suffixes if distinct app IDs are configured).

### iOS (`GoogleService-Info.plist`)

Place flavor-specific Apple Firebase plists under `ios/Runner/Firebase/`:

```text
ios/Runner/Firebase/
  dev/GoogleService-Info.plist
  staging/GoogleService-Info.plist
  prod/GoogleService-Info.plist
```

- Select the flavor's options either by:
  1. Generating per-flavor Dart options (`lib/firebase_options_dev.dart`, `lib/firebase_options_staging.dart`, `lib/firebase_options_prod.dart`) via `flutterfire configure` and passing them to `Firebase.initializeApp(options: ...)` inside the lazy Firebase initializer based on `AppFlavor`, **and/or**
  2. Adding an Xcode build phase script that copies `ios/Runner/Firebase/<flavor>/GoogleService-Info.plist` into `$(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/GoogleService-Info.plist` for the active build scheme/configuration.
- Ensure `ios/Runner/Runner.entitlements` includes the Sign in with Apple capability (`com.apple.developer.applesignin`) alongside the existing App Group (`group.br.com.skillo.deduzai`), and register matching Bundle IDs (`br.com.skillo.deduzai` for prod) in each Firebase Apple app.

---

## 7. Local Reference & Emulator Verification

Reference configs, Security Rules, Cloud Functions, and automated rules tests live under [docs/firebase/](file:///Users/mateus/dev/deduzai/docs/firebase/):

- [firebase.json](file:///Users/mateus/dev/deduzai/docs/firebase/firebase.json) — Emulator ports (`auth: 9099`, `firestore: 8080`, `storage: 9199`, `functions: 5001`)
- [.firebaserc](file:///Users/mateus/dev/deduzai/docs/firebase/.firebaserc) — Default demo project `demo-deduzai-dev`
- [firestore.rules](file:///Users/mateus/dev/deduzai/docs/firebase/firestore.rules) — Multi-tenant & partitioned-write Firestore rules
- [firestore.indexes.json](file:///Users/mateus/dev/deduzai/docs/firebase/firestore.indexes.json) — Baseline index configuration
- [storage.rules](file:///Users/mateus/dev/deduzai/docs/firebase/storage.rules) — Receipt content-type (`image/* <= 10 MB`, `application/pdf <= 20 MB`) & access rules
- [functions/index.js](file:///Users/mateus/dev/deduzai/docs/firebase/functions/index.js) — Reference callable Cloud Functions (`southamerica-east1`)
- [functions/package.json](file:///Users/mateus/dev/deduzai/docs/firebase/functions/package.json) — Cloud Functions dependencies (`firebase-admin`, `firebase-functions`, Node 24)
- [rules-tests/package.json](file:///Users/mateus/dev/deduzai/docs/firebase/rules-tests/package.json) — Rules test runner dependencies (`@firebase/rules-unit-testing`, `firebase`)
- [rules-tests/rules.test.mjs](file:///Users/mateus/dev/deduzai/docs/firebase/rules-tests/rules.test.mjs) — Automated Emulator security rule test suite

Run the emulator verification suite (requires JDK 21+ for Firebase Emulator runtime):

```bash
cd docs/firebase/functions && npm install
cd ../rules-tests && npm install
firebase emulators:exec --project demo-deduzai-dev --config ../firebase.json --only firestore,storage "npm test"
```
