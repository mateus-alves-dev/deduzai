# Tasks

## 1. Dependencies & Data Access Foundation

- [ ] 1.1 Add the `archive` package to `pubspec.yaml` and run `flutter pub get`; verify dependency resolution succeeds without version conflicts.
- [ ] 1.2 Add `Future<Map<String, List<Receipt>>> getReceiptsByExpenseIds(List<String> expenseIds)` (ordered by `createdAt` asc) to `ReceiptDao` (`lib/core/database/daos/receipt_dao.dart`) and add `..orderBy([(e) => OrderingTerm.desc(e.date)])` to `ExpenseDao.getByMonth` (`lib/core/database/daos/expense_dao.dart`); verify with unit tests using `AppDatabase.forTesting()` (`flutter test`) that batch receipt lookup returns ordered receipts per expense and `getByMonth` returns expenses in descending date order.

## 2. Export Utilities, Options & Filter Summary Formatting

- [ ] 2.1 Create `ExportOptions` (ephemeral `includeReceiptAppendix`, `taxpayerName`, `taxpayerCpf`), `DossierManifest`/`MissingReceiptEntry`/`DossierResult` models, and `ExportFilenameHelper` (category slug mapping for all 8 `DeductionCategory` values, accent stripping, ASCII sanitization, 40-char cap, fallback `'despesa'`, collision/multi-receipt `_2`/`_3` suffixing, and 11-digit CPF validation/formatting) under `lib/features/annual_summary/data/`; verify with unit tests covering accented names, missing beneficiary fallback, collision disambiguation, and valid/invalid CPF formatting.
- [ ] 2.2 Create `SearchFilterSummaryFormatter` converting `SearchFilter` into Portuguese summary lines (query, categories, open/closed date range, open/closed amount range, receipt filter, sort order, or `"Todos os gastos (sem filtros)"` when unfiltered); verify with unit tests covering every filter combination and the unfiltered default.

## 3. Generalized CSV/PDF Export Service (LGPD, Receipts & Appendix)

- [ ] 3.1 Refactor `ExportService` (`lib/features/annual_summary/data/export_service.dart`) to resolve receipt status from `expenseIdsWithReceipts` (derived from `ReceiptDao` + legacy `Expense.receiptPath` fallback), remove the hardcoded `'CPF: ***.***.***-**'` header line, and render optional ephemeral `taxpayerName`/`taxpayerCpf` only when supplied in `ExportOptions`; verify with unit tests that CSV `tem_comprovante` outputs `"sim"`/`"nao"` accurately from receipt records and default PDF bytes do not contain masked CPF placeholders while opt-in PDFs render formatted identification.
- [ ] 3.2 Add optional `"Anexo de Comprovantes"` rendering to `ExportService.buildPdfBytes` when `ExportOptions.includeReceiptAppendix` is `true`, scaling readable receipt images within A4 bounds with expense captions and rendering `"Comprovante indisponível no dispositivo"` for missing or corrupt images without failing; verify with unit tests using valid sample image bytes, missing paths, and corrupt bytes.
- [ ] 3.3 Add `generateMonthlyCsv`, `generateMonthlyPdf` (period header `"Relatório Mensal · <Mês>/<Ano>"`, monthly stats with previous-month comparison, category sections, and subtotal/total), `generateSearchCsv`, and `generateSearchPdf` (`"Filtros aplicados"` block, flat sorted table with `CATEGORIA` column, and filtered total) to `ExportService` with deterministic filename patterns (`DeduzAi_Mensal_<yyyy-MM>_...`, `DeduzAi_Busca_...`); verify with unit tests asserting CSV BOM, row scoping, sort order preservation, and non-empty valid PDF output.

## 4. Annual IR Dossier ZIP Service

- [ ] 4.1 Implement `DossierExportService` (with `@riverpod` provider and `dart run build_runner build --delete-conflicting-outputs`) that builds the annual PDF, UTF-8 BOM CSV, category-organized receipts (`comprovantes/<slug>/<yyyy-MM-dd>_<label>.<ext>`), and `manifest.json` inside a background isolate via `compute()`, writes `DeduzAi_Dossie_IR_<year>_<yyyyMMdd_HHmmss>.zip` to temporary storage, and returns `DossierResult` with missing-receipt records without aborting on missing files; verify with unit tests inspecting decoded ZIP entries via `ZipDecoder`, verifying manifest JSON structure, multi-receipt disambiguation, zero-receipt years, missing-file resilience, and optional PDF receipt appendix toggle.

## 5. Annual Summary UI & Tab-Aware Export Sheet

- [ ] 5.1 Build `AnnualExportSheet` modal bottom sheet presenting `"Dossiê completo IR (ZIP)"`, `"Relatório PDF"`, and `"Planilha CSV"`, the `"Incluir comprovantes no PDF"` switch (default off), and the collapsible `"Identificação do contribuinte (opcional)"` fields (`"Nome completo"`, `"CPF"` with inline 11-digit validation and non-persistence notice `"Usado apenas neste arquivo. Não fica salvo no app."`); verify with widget tests that invalid CPF blocks submission and valid options are passed ephemerally without writing to `AppSettings`.
- [ ] 5.2 Update `AnnualSummaryScreen` (`lib/features/annual_summary/presentation/screens/annual_summary_screen.dart`) to listen to `_tabController` so AppBar export actions appear only on Tab 0 (`"Anual"`), open `AnnualExportSheet`, guard against concurrent exports with a loading indicator, share ZIP/PDF/CSV via `SharePlus` with matching MIME types (`application/zip`, `application/pdf`, `text/csv`), and show a Portuguese warning SnackBar when `DossierResult.missingReceipts` is non-empty or an error SnackBar on failure; verify with widget tests covering empty-year hiding, tab switching hiding annual actions on `"Mensal"`, and loading/error states.

## 6. Monthly Summary & Search Screen Export UI

- [ ] 6.1 Add `monthlyExpensesProvider(MonthPeriod)` (or reuse sorted `ExpenseDao.getByMonth` + receipt lookup) and add a monthly export action (`"Exportar <Mês>"` opening a CSV/PDF format chooser sheet, disabled/hidden when `summary.isEmpty`) to `MonthlySummaryScreen` (`lib/features/monthly_summary/presentation/screens/monthly_summary_screen.dart`) with loading state, `SharePlus` delivery, and error SnackBar handling; verify with widget tests confirming empty months disable/hide export and populated months expose CSV and PDF actions.
- [ ] 6.2 Add an `"Exportar resultado"` AppBar action button (opening a CSV/PDF format chooser sheet) to `SearchScreen` (`lib/features/search/presentation/screens/search_screen.dart`) enabled only when `searchResultsProvider` has non-empty results and idle, exporting the exact matched/sorted list and active `SearchFilter` with loading and error SnackBar feedback; verify with widget tests confirming the button is disabled on empty results and enabled with active results.

## 7. Integration Verification

- [ ] 7.1 Run `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze`, and the full `flutter test` suite; verify zero analyzer warnings/errors and all unit and widget tests pass.
