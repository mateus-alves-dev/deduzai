# Tasks

## 1. Legal Config & In-App Legal Screens

- [x] 1.1 Create `lib/core/config/app_legal_config.dart` defining the configurable support/LGPD contact email and public Privacy Policy / Support URLs (with clear comments noting to replace placeholders with final maintainer details before store submission); verify `flutter analyze` passes
- [x] 1.2 Update `lib/features/settings/presentation/screens/privacy_policy_screen.dart` to accurately disclose all local data types (expenses, images and PDFs, dependents, recurring expenses, preferences, local backups), the optional HTTPS CNPJ lookup to BrasilAPI (`brasilapi.com.br`), the `"Contato"` section using `AppLegalConfig`, and the updated revision date; add/update widget tests verifying the BrasilAPI disclosure and contact section render
- [x] 1.3 Update `lib/features/settings/presentation/screens/terms_of_use_screen.dart` to add the `"Contato"` section using `AppLegalConfig` and updated revision date; add/update widget tests verifying rendering

## 2. Public Store Pages (Privacy Policy & Support)

- [x] 2.1 Create static, mobile-responsive Brazilian Portuguese HTML pages under `docs/site/` (`index.html`, `privacy.html`, `support.html`) matching the in-app Privacy Policy (including BrasilAPI CNPJ disclosure and LGPD rights) and providing FAQ + support contact; verify all HTML files open cleanly in a browser with no broken relative links
- [x] 2.2 Add a short `docs/site/README.md` explaining how to publish `docs/site/` via GitHub Pages (or custom domain) and mapping each disclosure to Google Play *Data Safety* and Apple *App Privacy* forms

## 3. Full Local Data Erasure (LGPD)

- [x] 3.1 Implement `LocalDataErasureService` and its Riverpod provider under `lib/features/settings/domain/` to cancel scheduled notifications, clear all user tables (`expenses`, `receipts`, `dependents`, `recurring_expenses`, `saved_filters`, `app_settings`) inside a transaction without destroying seeded tax reference tables, and delete all stored receipt files; add unit tests with `AppDatabase.forTesting()` and a temporary directory verifying complete erasure and preserved tax config
- [x] 3.2 Add the destructive `"Apagar todos os dados"` tile under the `"Dados"` section of `lib/features/settings/presentation/screens/settings_screen.dart` with a two-step confirmation dialog (reminding the user to create a backup first), invoking `LocalDataErasureService`, refreshing app state (including onboarding and biometric lock), and navigating to `/onboarding`; add widget tests covering cancellation at step 1/2 and confirmed erasure

## 4. Verification

- [x] 4.1 Run `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze`, and `flutter test`, confirming zero analyzer issues and 100% passing tests
