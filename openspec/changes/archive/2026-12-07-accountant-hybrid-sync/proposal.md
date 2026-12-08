# Proposal

## Why

Direct-to-consumer IRPF apps suffer from seasonal usage and low taxpayer willingness to pay, whereas Brazilian accountants pay recurring SaaS fees to eliminate March–April receipt chasing over WhatsApp across dozens or hundreds of clients. Introducing an optional accountant-linked online mode lets DeduzAí keep organic taxpayers 100% offline at zero cloud infrastructure cost while unlocking a B2B2C distribution and monetization channel funded externally by accountants.

## What Changes

- **On-Demand Authentication & Accountant Linking**: Add invite-code and QR-code linking (during onboarding or via Settings) with on-demand Firebase Auth (Google, Sign in with Apple on iOS, and Email), explicit LGPD sensitive-data sharing consent, capacity/plan checks, active-link status, safe accountant switching, and offline-preserving unlinking.
- **Local-First Hybrid Cloud Sync**: Keep SQLite (Drift) as the single local source of truth for all users and add an optional outbox sync engine (active only while linked to an accountant) pushing expenses, receipts, dependents, monthly check-ins, and tax profile settings to Firebase (`southamerica-east1`) with zero cloud activity for unlinked users.
- **Partitioned-Ownership Accountant Reviews**: Display accountant-authored expense review statuses (`"Pendente"`, `"Aprovado"`, `"Precisa de ajuste"`), notes, and suggested categories read-only inside the mobile app without write conflicts.
- **Firebase Security & Web Portal Contract**: Define the multi-tenant Firestore, Cloud Storage, and Cloud Functions interface (under `users/{clientUid}/...` with `activeAccountantId` access control and shared `config/fiscalYears/{year}`) consumed by the companion Next.js/TypeScript accountant portal.
- **Onboarding & Compliance Updates**: Add an optional, skippable accountant invite-code/QR linking entry on onboarding step 1; update LGPD disclosures, Privacy Policy, static site pages, and `PrivacyInfo.xcprivacy` for conditional sensitive health receipt sharing; add in-app cloud account deletion; enforce Sign in with Apple parity and B2B external-billing store rules (no in-app payment links or pricing CTAs).
- **Explicitly Deferred (Phase 2 — Out of Scope)**: Automated web subscription billing webhooks, push notifications for adjustment requests, light accountant white-label branding, multi-device full cloud restore, and blocking the V1 offline store release (`1.0.0+1`).

## Capabilities

### New Capabilities

- `accountant-linking`: On-demand authentication, invite-code and QR-code linking to an accountant with capacity/plan validation, explicit LGPD consent, active link display, accountant switching, and offline-preserving unlinking.
- `hybrid-cloud-sync`: Conditional local-first outbox synchronization of taxpayer fiscal records and receipt files to Firebase (`southamerica-east1`) while linked, strict multi-tenant isolation, shared fiscal-year config, and zero cloud traffic for organic offline users.
- `accountant-expense-reviews`: Read-only synchronization and in-app display of accountant-authored expense review statuses, adjustment notes, and category suggestions with conflict-free partitioned ownership.

### Modified Capabilities

- `initial-onboarding`: Adds an optional, skippable accountant invite-code/QR entry action on onboarding step 1 while keeping the organic 4-step offline path frictionless.
- `privacy-and-lgpd-compliance`: Updates in-app and static-site privacy disclosures for conditional Firebase (`southamerica-east1`) sync and sensitive health data sharing, clarifies local erasure behavior when linked, and adds two-step in-app cloud account deletion.
- `store-platform-compliance`: Updates `PrivacyInfo.xcprivacy` and store privacy declarations for conditional cloud-linked data, enforces Sign in with Apple parity on iOS, and enforces B2B external-billing store compliance (no external payment links or purchase prompts in mobile builds).

## Impact

- **Mobile Database & Domain (`lib/core/database/`, `lib/core/domain/`, `lib/core/storage/`)**: Drift schema migration v13 -> v14 adding sync outbox, accountant link state, and cached expense review tables plus receipt SHA-256 / upload metadata; hooks in `ExpenseService`, `DependentService`, `MonthlyCheckinService`, and `LocalDataErasureService`.
- **Mobile Features & Navigation (`lib/features/`, `lib/app/router.dart`)**: New `lib/features/accountant_sync/` feature module, updates to `lib/features/onboarding/`, `lib/features/settings/`, `lib/features/expense_list/`, and `lib/features/expense_entry/`.
- **Dependencies & Native Platform (`pubspec.yaml`, `ios/`, `android/`)**: Firebase Core, Auth, Cloud Firestore, Cloud Storage, Cloud Functions, Google Sign-In, Sign in with Apple, and QR scanning packages (gated from executing network calls until linked); updated `ios/Runner/PrivacyInfo.xcprivacy` and Sign in with Apple entitlements.
- **Compliance & Companion Web Contract (`docs/site/`, `docs/FIREBASE_CONTRACT.md`)**: Updated static Privacy Policy and Support HTML pages plus documented Firestore/Storage Security Rules and Cloud Functions interface for the companion TypeScript Next.js accountant portal.
