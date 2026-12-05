# Tasks

## 1. Domain Models & Pure Audit Service

- [ ] 1.1 Create Freezed domain models (`TaxReadinessReport`, `MissingReceiptIssue`, `MissingReceiptReason`, `MissingProviderInfoIssue`, `PendingRecurringIssue`, `DuplicateExpenseGroup`) in `lib/features/tax_readiness/domain/models/tax_readiness_report.dart` and verify `dart run build_runner build --delete-conflicting-outputs` generates `.freezed.dart` with zero errors.
- [ ] 1.2 Implement pure Dart `TaxReadinessAuditService` in `lib/features/tax_readiness/domain/tax_readiness_audit_service.dart` covering fiscal-year scoping, unified receipt presence and injected `fileExists` validation, Saúde/Educação CNPJ and beneficiary checks, pending recurring occurrence stepping via `RecurringExpenseService.computeNextDueDate` (capped at 60 occurrences/year and fiscal-year cutoff), same-day/amount/category duplicate grouping, and clamped `0..100` readiness score calculation; verify with `flutter analyze`.
- [ ] 1.3 Add unit tests in `test/features/tax_readiness/domain/tax_readiness_audit_service_test.dart` covering all spec scenarios (cross-year and soft-delete exclusion, missing vs broken receipt file, legacy `receiptPath` vs `Receipts` table, Saúde/Educação missing CNPJ/beneficiary/both, exempt categories, past-year December 31 recurring cutoff, inactive/future templates, 2-way and 3-way duplicate groups, empty year, and score clamping/99% cap with remaining issues) and verify `flutter test test/features/tax_readiness/domain/tax_readiness_audit_service_test.dart` passes.

## 2. Data Access, Search Filter Preset & Riverpod Providers

- [ ] 2.1 Add `Stream<Map<String, List<String>>> watchReceiptPathsByExpenseId()` to `lib/core/database/daos/receipt_dao.dart` and add a Drift in-memory database test (`AppDatabase.forTesting()`) verifying grouped paths emit reactively on receipt insertion; verify with `flutter test`.
- [ ] 2.2 Add `void applyFilter(SearchFilter filter)` to `SearchNotifier` in `lib/features/search/presentation/providers/search_providers.dart` (cancelling any pending debounce timer and setting state immediately) and verify via unit test that a fiscal-year + `SearchReceiptFilter.withoutReceipt` preset applies cleanly.
- [ ] 2.3 Implement reactive Riverpod providers (`taxReadinessAuditServiceProvider`, `receiptPathsByExpenseIdProvider`, `taxReadinessAuditProvider(int year)`) in `lib/features/tax_readiness/presentation/providers/tax_readiness_providers.dart` with async deduplicated `File(path).exists()` resolution (injectable for tests), and verify with a provider test that mutating an expense or attaching a receipt reactively updates the emitted `TaxReadinessReport`.

## 3. UI Components, Routing & Annual Summary Integration

- [ ] 3.1 Build `TaxReadinessCard` ("Pronto para o IR?") in `lib/features/tax_readiness/presentation/widgets/tax_readiness_card.dart` showing the readiness percentage, progress indicator with `AppColors` status semantics (`"Tudo pronto para o IR"`, `"Quase pronto"`, `"Atenção necessária"`), issue summary counts, and tap action to open `/summary/audit`; add widget tests verifying 100% ready state, active-issues state, and navigation trigger, and run `flutter test`.
- [ ] 3.2 Build `TaxReadinessAuditScreen` in `lib/features/tax_readiness/presentation/screens/tax_readiness_audit_screen.dart` displaying the score header, all four audit sections (showing passing checkmarks when a category has zero findings), and one-tap deep links (`/expenses/:id` for flagged expenses, `"Ver na busca"` applying the fiscal-year `withoutReceipt` preset and pushing `/search`, and `"Registrar pendentes"` / `/recurring/:id` for pending recurring items); add widget tests verifying each deep link and passing-section state, and run `flutter test`.
- [ ] 3.3 Register child route `/summary/audit` (`path: 'audit'`, `parentNavigatorKey: _rootNavigatorKey`) in `lib/app/router.dart` and integrate `TaxReadinessCard` into `AnnualSummaryScreen` (`lib/features/annual_summary/presentation/screens/annual_summary_screen.dart`) inside `_SummaryBody` (below `HeroSummaryHeader`) and above `_EmptyState` when pending recurring expenses exist for the selected year; add widget tests verifying year-switch reactivity and empty-year pending-recurring visibility, and run `flutter test`.

## 4. End-to-End Verification

- [ ] 4.1 Run `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze`, and the full `flutter test` suite, verifying zero analyzer issues and all tests passing.
