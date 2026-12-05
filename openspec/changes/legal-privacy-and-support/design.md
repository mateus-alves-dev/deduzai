# Design

## Context

See `proposal.md` for motivation. Currently:
- `lib/features/settings/presentation/screens/privacy_policy_screen.dart` claims `"Nenhum dado é enviado para servidores externos. O aplicativo funciona inteiramente offline."`, contradicting `CnpjApiService` (`https://brasilapi.com.br/api/cnpj/v1/<cnpj>`).
- Neither `privacy_policy_screen.dart` nor `terms_of_use_screen.dart` includes a contact email.
- There are no public HTML pages in the repo for App Store Connect's required Privacy Policy URL and Support URL or Google Play's Privacy Policy URL.
- `settings_screen.dart` exposes backup/restore and archived receipts, but no in-app full data wipe.

## Goals / Non-Goals

**Goals:**
- Ensure zero discrepancy between app runtime behavior, in-app legal text, public store URLs, and App Privacy / Data Safety forms.
- Provide a safe, atomic-feeling local data wipe that leaves no orphaned receipt files or stale Riverpod state.
- Keep public web pages zero-dependency (plain semantic HTML + inline CSS) so they work immediately on GitHub Pages or any static host.

**Non-Goals:**
- Adding a remote backend or user account system.
- Configuring custom DNS or GitHub Pages settings outside the repository (documented as a manual follow-up).

## Decisions

1. **Centralize support contact constant in a shared Dart config file (`lib/core/config/app_legal_config.dart`)**
   - *Rationale*: Keeps the contact email and public legal URLs in one place (defaulting to a clear placeholder such as `suporte@deduzai.app` or configurable constant) so in-app screens and future support links never drift.

2. **Host static public pages under `docs/site/` (`index.html`, `privacy.html`, `support.html`)**
   - *Rationale*: Plain HTML/CSS requires no build pipeline and can be published directly via GitHub Pages or copied to any static host, immediately fulfilling Apple's Privacy Policy + Support URL requirements and Google Play's Privacy Policy URL requirement.

3. **Implement `LocalDataErasureService` for `"Apagar todos os dados"`**
   - *Rationale*: Performing erasure in a dedicated domain service (rather than inside the widget) makes it unit-testable with `AppDatabase.forTesting()` and a temporary receipt directory.
   - *Execution order*:
     1. Cancel all scheduled notifications via `NotificationService`.
     2. Delete all rows across user tables inside a single database transaction (preserving seed/reference tables such as fiscal-year tax config if seeded on open, or resetting cleanly so the next launch/onboarding works identically to a fresh install).
     3. Delete all files inside the app's local receipt storage directory (and any residual share-intake staging files).
     4. Invalidate Riverpod providers / update onboarding & biometric lock state and navigate to `/onboarding`.
   - *Confirmation UX*: Two-step confirmation dialog (first warning about permanent loss with a recommendation to create a backup first; second explicit destructive confirmation button `"Apagar tudo permanentemente"`).

## Risks / Trade-offs

- **Accidental data loss by a user** → Mitigated by two-step confirmation, prominent reminder to export a local backup first, and visually distinct destructive styling (`error` color).
- **Placeholder contact email shipped to stores by mistake** → Highlight in `tasks.md` and `app_legal_config.dart` comments that the real maintainer email must be set before store submission.
- **Clearing seeded fiscal-year configuration rows** → Ensure `LocalDataErasureService` only clears user-generated tables (`expenses`, `receipts`, `dependents`, `recurring_expenses`, `saved_filters`, `app_settings`) while preserving or re-seeding static tax brackets/caps so tax calculations keep working immediately after wipe.
