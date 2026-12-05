# Proposal

## Why

DeduzAí's in-app Privacy Policy currently states that no data ever leaves the device and the app operates strictly offline, which contradicts the optional BrasilAPI CNPJ lookup (`brasilapi.com.br`) and omits newer data types (PDF receipts, dependents, and local backups). In addition, both Apple App Store and Google Play Store require publicly accessible HTTPS URLs for Privacy Policy and Support, a clear contact/DPO channel under LGPD, and an intuitive way for users to erase all locally stored data without uninstalling the app.

## What Changes

- Update the in-app Privacy Policy (`privacy_policy_screen.dart`) to accurately disclose:
  - All locally stored data types (expenses, images and PDF receipts, dependents, recurring rules, tax profile settings, and local backup archives).
  - Optional external HTTPS lookup to BrasilAPI (`brasilapi.com.br`) sending only the 14-digit provider CNPJ when auto-categorizing or enriching a receipt.
  - Contact/DPO channel for LGPD requests and support.
- Update the in-app Terms of Use (`terms_of_use_screen.dart`) to include a clear support/contact reference and updated effective date.
- Create static, publish-ready public web pages (HTML under `docs/site/` ready for GitHub Pages or custom domain hosting) for Privacy Policy (`/privacy`) and Support (`/support`), keeping copy consistent with the in-app legal screens and store *App Privacy* / *Data Safety* declarations.
- Add a destructive **"Apagar todos os dados"** action in Settings (`settings_screen.dart`) with two-step confirmation that permanently deletes all local SQLite records, stored receipt files, scheduled local notifications, and resets app preferences cleanly.

## Capabilities

### New Capabilities
- `privacy-and-lgpd-compliance`: Accurate privacy disclosure (including optional BrasilAPI CNPJ lookup), public HTTPS legal/support documentation, contact/DPO channel, and in-app full local data erasure under LGPD.

### Modified Capabilities
<!-- No existing specs have requirement-level changes. -->

## Impact

- Legal screens: `lib/features/settings/presentation/screens/privacy_policy_screen.dart`, `lib/features/settings/presentation/screens/terms_of_use_screen.dart`
- Settings & data erasure: `lib/features/settings/presentation/screens/settings_screen.dart`, new data-erasure service/provider under `lib/features/settings/` (coordinating with `AppDatabase`, `ReceiptStorageHelper`, and `NotificationService`)
- Public store pages: `docs/site/privacy.html`, `docs/site/support.html`, `docs/site/index.html` (ready for GitHub Pages)
- No breaking database schema changes.
