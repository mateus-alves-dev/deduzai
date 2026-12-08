# Tasks

## 1. Firebase Contract, Security Rules & Emulator Baseline

- [x] 1.1 Document the authoritative Firestore schema (`config/fiscalYears/{year}`, `accountants/{accountantId}`, `accountantInvites/{inviteCode}`, `users/{clientUid}` and subcollections `expenses`, `receipts`, `dependents`, `monthly_checkins`, `reviews`), Cloud Storage path/size rules (`<= 10 MB` image, `<= 20 MB` PDF), `southamerica-east1` region pinning, and callable Cloud Functions (`validateInviteCode`, `linkAccountant`, `unlinkAccountant`, `deleteClientAccount`) in `docs/FIREBASE_CONTRACT.md`, and verify all collection/field names match `design.md`
- [x] 1.2 Add reference Firestore Security Rules, Cloud Storage Security Rules, and Firebase Emulator rules test specification (verifying cross-accountant isolation, client-only fiscal writes, accountant-only `reviews` writes, and file-size/content-type caps) under `docs/firebase/` or the companion backend workspace, and verify all security rule assertions pass against the Firebase Emulator Suite

## 2. Local Database Schema v14 & Sync Domain Models

- [x] 2.1 Upgrade `AppDatabase` (`lib/core/database/app_database.dart`) from `schemaVersion = 13` to `14`, adding `sha256`, `remoteStoragePath`, and `syncState` columns to `Receipts`, adding `AccountantLinkState`, `SyncOutbox`, and `ExpenseReviews` Drift tables/DAOs, regenerating `.g.dart` via `dart run build_runner build --delete-conflicting-outputs`, and verifying `flutter analyze` passes
- [x] 2.2 Add Freezed domain models (`AccountantLinkInfo`, `OutboxItem`, `ExpenseReview`, `CloudFiscalYearConfig`) and DAO coalescing/upsert methods in `lib/features/accountant_sync/domain/`, regenerating code and adding unit tests using `AppDatabase.forTesting()` verifying v13 -> v14 migration preserves existing V1 rows, outbox coalescing works per `(entityType, entityId)`, and `flutter test` passes for the new database and DAO tests

## 3. On-Demand Authentication & Accountant Linking

- [x] 3.1 Add Firebase Core, Auth, Firestore, Storage, Functions, Google Sign-In, Sign in with Apple, and QR scanner dependencies to `pubspec.yaml` and platform configs (`GoogleService-Info.plist` / `google-services.json` per flavor, Sign in with Apple entitlement), gated behind a lazy initializer so unlinked app launches execute zero Firebase calls, and verify both iOS (`flutter build ios --no-codesign --debug --target lib/main_dev.dart`) and Android (`flutter build apk --debug --target lib/main_dev.dart`) build cleanly
- [x] 3.2 Implement `AccountantAuthService` (Google Sign-In, Sign in with Apple on iOS with equal UI prominence, and Email) and `AccountantLinkService` (calling `validateInviteCode`, `linkAccountant`, and `unlinkAccountant` in `southamerica-east1`) in `lib/features/accountant_sync/`, and verify unit tests with mocked FirebaseAuth/Functions cover valid linking, inactive/full accountant rejection, switching, and unlinking
- [x] 3.3 Implement the Brazilian Portuguese LGPD sensitive-data consent sheet (`"Concordar e conectar"` / cancel) and the `"Meu Contador"` management screen in Settings (invite code input, QR scanner, active accountant info/sync status, switch accountant, `"Desconectar contador"`), and verify widget tests cover consent decline abort, capacity errors, and offline-preserving unlinking
- [x] 3.4 Update `OnboardingWelcomeStep` / `OnboardingScreen` (`lib/features/onboarding/`) to add an optional `"Tenho código de contador"` action on Step 1 opening the invite-code/QR linking flow before continuing through the 4-step sequence, preserving `"Pular"` and backward navigation across all steps, and update/run onboarding widget tests in `test/features/onboarding/` to verify both organic offline (zero auth/network calls) and linked paths pass

## 4. Local-First Outbox Sync Engine

- [x] 4.1 Hook `ExpenseService`, `DependentService`, `MonthlyCheckinController`, and `GrossIncomeUpdater` to enqueue coalesced `SyncOutbox` entries inside local write transactions strictly when `AccountantLinkState` is linked, leaving unlinked local writes unqueued, and verify unit tests confirm zero outbox rows are created while unlinked and matching mutations enqueue when linked
- [x] 4.2 Implement `OutboxSyncEngine` (background/foreground flush worker with bounded concurrency, SHA-256 computation + 10 MB image / 20 MB PDF enforcement on `ReceiptStorageHelper` files, Storage upload before Firestore metadata commit, exponential backoff, `auth_expired` surfacing, and initial full backfill on first link), plus unit tests verifying retries, soft-delete propagation (`deletedAt`), oversized-file error isolation, and zero exclusion of `filter_favorites`/`cnpj_preferences`/biometrics/reminders
- [x] 4.3 Add shared cloud fiscal-year config reader (`config/fiscalYears/{year}`) with deterministic bundled local fallback in `lib/core/domain/models/fiscal_year_tax_config.dart`, and verify unit tests confirm offline/unlinked execution uses bundled parameters identically to V1

## 5. Accountant Expense Reviews Consumption

- [x] 5.1 Implement `ExpenseReviewSyncService` to subscribe to or refresh `users/{clientUid}/reviews` while linked, persist into `ExpenseReviews`, mark locally edited `needs_fix` items as `"Reenviado para revisão"`, and clear cached reviews cleanly on unlink; verify unit tests cover concurrent edit/review non-conflict and unlink cleanup
- [x] 5.2 Display accountant review status badges (`"Aguardando revisão"`, `"Aprovado"`, `"Precisa de ajuste"`, `"Reenviado para revisão"`) on synced items in `ExpenseListScreen` and show an actionable adjustment banner (note + one-tap `suggestedCategory` apply) in `ExpenseFormScreen`, and verify widget tests cover badge rendering, suggestion application, and clean state when unlinked

## 6. LGPD, Account Deletion & Store Compliance

- [x] 6.1 Update `PrivacyPolicyScreen`, `TermsOfUseScreen`, and `docs/site/` (`privacy.html`, `support.html`) in Brazilian Portuguese to disclose conditional Firebase `southamerica-east1` sync, sensitive health receipt sharing, Contador (Controlador) / DeduzAí (Operador) roles, consent revocation, and cloud account deletion instructions, and verify copy parity via widget and link checks
- [x] 6.2 Implement in-app `"Excluir conta na nuvem"` (two-step destructive confirmation invoking `deleteClientAccount` with `requires-recent-login` re-authentication recovery) and update `"Apagar todos os dados"` in `LocalDataErasureService` and Settings so linked users explicitly choose cloud+local deletion or local wipe after sign-out/unlink, and verify unit and widget tests cover cancellation, stale-session re-auth, and complete cleanup
- [x] 6.3 Update `ios/Runner/PrivacyInfo.xcprivacy` (conditional cloud-linked `NSPrivacyCollectedDataTypes`, `NSPrivacyTracking = false`) and Play Store Data Safety documentation, and verify by audit/widget tests that zero external payment URLs, pricing tables, or upgrade CTAs exist anywhere in the mobile app

## 7. End-to-End Integration & Regression Verification

- [x] 7.1 Run `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze`, and `flutter test` across the entire repository and verify zero analyzer errors/warnings and 100% passing unit and widget tests
- [x] 7.2 Execute an automated offline-regression test suite confirming an unlinked organic user launches, completes onboarding, logs an expense + receipt, and exports reports with zero Firebase initialization or network calls
- [x] 7.3 Execute an integration test against the Firebase Emulator Suite covering the full lifecycle: organic offline usage -> onboarding/Settings link with capacity check & LGPD consent -> initial backfill -> expense/receipt sync -> accountant review (`needs_fix`) -> taxpayer edit & re-review -> accountant switch -> unlink (verifying prior accountant access denial & local retention) -> in-app cloud account deletion

## Workflow follow-up

- Complete remaining V1 manual verification task 7.2 in `openspec/changes/pdf-receipt-and-share-import/tasks.md` and ship V1 offline (`1.0.0+1`) to Apple App Store and Google Play before executing Phase 1 (`accountant-hybrid-sync`).
- Implement the companion TypeScript Next.js accountant portal and Cloud Functions repository against `docs/FIREBASE_CONTRACT.md` so live portal reviews can be exercised alongside Task 7.3.
- Run `/openspec-apply-change` when ready to begin Phase 1 implementation, and archive `accountant-hybrid-sync` once all tasks and compliance checks pass.
