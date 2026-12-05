# Design

## Context

See `proposal.md` for motivation and scope. Currently:
- `ExportService` (`lib/features/annual_summary/data/export_service.dart`) only supports annual PDF (`generatePdf`) and annual CSV (`generateCsv`).
- `ExportService` checks `expense.receiptPath != null` for CSV `tem_comprovante` and PDF `"COMP."`, whereas `ExpenseService.createExpense` and `ExpenseService.attachReceipt` store receipts in the `Receipts` table (`ReceiptDao`) and leave `Expense.receiptPath` null.
- `ExportService._buildPdfHeader` hardcodes `'CPF: ***.***.***-**'`.
- `AnnualSummaryScreen` wraps both the `"Anual"` tab and `"Mensal"` (`MonthlySummaryScreen`) in one `Scaffold` whose `DeduzaiAppBar.actions` always triggers annual PDF/CSV export regardless of active tab.
- `MonthlySummaryScreen` and `SearchScreen` have no export controls.
- `pubspec.yaml` includes `pdf`, `csv`, `path`, `path_provider`, and `share_plus`, but no ZIP archiving package.

## Goals / Non-Goals

**Goals:**
- Unify receipt resolution across all export flows (Annual PDF/CSV, Annual IR Dossier ZIP, Monthly PDF/CSV, Filtered Search PDF/CSV) using `ReceiptDao` with legacy `Expense.receiptPath` fallback.
- Package annual IR dossiers in a background isolate with deterministic, collision-free receipt paths, `manifest.json`, optional PDF receipt appendix, and missing-receipt resilience.
- Remove hardcoded fake CPF placeholders and support opt-in, strictly ephemeral (in-memory only) taxpayer name/CPF inclusion in PDF headers.
- Provide clean, DRY PDF and CSV builders reusable across Annual, Monthly, and Search exports while preserving existing visual tokens (Inter fonts, green `#2E7D32` accent bar, category badges, UTF-8 BOM CSV).
- Keep the `"Resumo"` screen AppBar tab-aware so annual and monthly exports never collide or confuse users.

**Non-Goals:**
- Persisting taxpayer CPF or name in `AppSettings`, Drift, or secure storage (LGPD minimization).
- Cloud upload, email sending, or direct Receita Federal / PGD IRPF `.DEC` file import integration.
- Multi-month custom range ZIP dossiers (ZIP dossier is scoped to annual IR; Search/Monthly export CSV and PDF).
- Re-compressing or mutating stored receipt files on disk during export (read-only access to app documents directory; downscaling only in-memory if needed for PDF appendix).

## Decisions

### 1. ZIP Archiving Library: `archive` (pure Dart)
- **Choice**: Add `archive` (pure Dart `ZipEncoder` + `Archive` + `ArchiveFile`) to `pubspec.yaml`.
- **Rationale**: Zero native platform channel setup across iOS/Android, works inside `compute()` background isolates (`dart:isolate`) without `BackgroundIsolateBinaryMessenger`, and is fully unit-testable in pure `flutter test` with `ZipDecoder().decodeBytes(...)`.
- **Alternatives considered**: `flutter_archive` (requires platform channels, cannot run inside a pure Dart background isolate, harder to test in headless unit tests).

### 2. Receipt Resolution Layer
- **Choice**: Add `Future<Map<String, List<Receipt>>> getReceiptsByExpenseIds(List<String> expenseIds)` to `ReceiptDao` (batch query using `receipts.expenseId.isIn(expenseIds)` ordered by `createdAt` asc).
- **Helper mapping**: Build a plain data transfer map `Map<String, List<String>> receiptPathsByExpenseId` before crossing into any background isolate:
  - Start with all `Receipt.localPath` entries from `ReceiptDao` for each expense ID.
  - If an expense has a non-empty legacy `expense.receiptPath` not already in that list, append it as a fallback.
  - For CSV/PDF receipt presence flags, pass `Set<String> expenseIdsWithReceipts` (derived from `receiptPathsByExpenseId.keys` where the list is non-empty, or `ReceiptDao.getExpenseIdsWithReceipts` + legacy fallback).
- **Rationale**: Fixes the existing bug where `tem_comprovante` / `"COMP."` always showed absent for receipts added through `ExpenseService`, avoids N+1 queries, and passes only isolate-safe primitives (`Map<String, List<String>>`) into `compute()`.

### 3. Export Architecture & File Organization
- **Choice**: Keep shared export primitives in `lib/features/annual_summary/data/` (or introduce a cohesive export data/domain slice referenced by Annual, Monthly, and Search without circular imports):
  - `ExportOptions` (value object): `bool includeReceiptAppendix = false`, `String? taxpayerName`, `String? taxpayerCpf`. Ephemeral—instantiated in dialog state, passed directly to export call, never persisted.
  - `DossierManifest` & `DossierResult` (value objects): `File zipFile`, `int receiptCount`, `List<MissingReceiptEntry> missingReceipts`.
  - `ExportFilenameHelper` (pure Dart utility):
    - Category slug mapping for all 8 `DeductionCategory` values (`saude`, `educacao`, `pensao_alimenticia`, `previdencia_privada`, `dependentes`, `previdencia_social`, `doacoes_incentivadas`, `livro_caixa`).
    - Accent stripping (reusing the same Portuguese diacritic normalization approach as `SearchService.normalizeText`), lowercase ASCII sanitization, collapsing non-`[a-z0-9]` runs to `_`, trimming underscores, capping at 40 chars, fallback `'despesa'`.
    - Deterministic deduplication tracker (`Set<String> usedPaths`) appending `_2`, `_3`, etc. before the file extension.
    - CPF validation/formatting helper (`11` digits -> `XXX.XXX.XXX-XX`).
  - `ExportService`:
    - Generalize CSV generation into a shared `buildCsvString(List<Expense> expenses, {Set<String> expenseIdsWithReceipts = const {}})` helper and thin file-writing entry points: `generateAnnualCsv`, `generateMonthlyCsv`, `generateSearchCsv` (keeping backward-compatible `generateCsv` signature or delegating cleanly).
    - Generalize PDF shared components (`_buildPdfHeader` accepting configurable subtitle + optional `ExportOptions` + custom quick-stats widget, `_buildPdfFooter`, `_buildCategorySections`, `_buildTotalRow`) so Annual, Monthly, and Search PDFs share identical visual branding and typography without copy-pasting 400 lines of layout code.
    - Add `buildAnnualPdfBytes(..., ExportOptions options, Map<String, List<String>> receiptPathsByExpenseId)` supporting the optional `"Anexo de Comprovantes"` section.
    - Add `generateMonthlyPdf(MonthlySummary summary, List<Expense> expenses, {Set<String> expenseIdsWithReceipts, ExportOptions options})`.
    - Add `generateSearchPdf(SearchFilter filter, List<Expense> expenses, {Set<String> expenseIdsWithReceipts, ExportOptions options})`.
    - Add `DossierExportService` (or method group on `ExportService` / dedicated `lib/features/annual_summary/data/dossier_export_service.dart` with `@riverpod` provider) that orchestrates:
      1. Loading Inter font `ByteData` on the main isolate (`rootBundle.load`).
      2. Dispatching a single background isolate (`compute`) that generates the annual PDF bytes (with optional receipt appendix), annual CSV bytes (with UTF-8 BOM), reads readable receipt files from disk, tracks any missing/unreadable paths, encodes `manifest.json`, and encodes the final ZIP bytes via `ZipEncoder().encode(archive)`.
      3. Writing the resulting ZIP to `getTemporaryDirectory()` as `DeduzAi_Dossie_IR_<year>_<timestamp>.zip` and returning `DossierResult`.
- **Rationale**: Running PDF + CSV + file reads + ZIP encoding inside a single `compute()` call keeps the main UI isolate smooth even for 100+ expenses and dozens of receipt photos, while keeping pure byte-building methods `@visibleForTesting` for fast deterministic unit tests.

### 4. Optional PDF Receipt Appendix Memory & Layout Strategy
- **Choice**: When `options.includeReceiptAppendix` is `true`, iterate over expenses in the same grouped category order as the report, read each existing receipt file's bytes, wrap with `pw.MemoryImage(bytes)` inside a `try/catch` (catching invalid/corrupt image formats gracefully), and render inside a constrained `pw.Container` (`maxHeight: 520`, `fit: pw.BoxFit.contain`) with a structured header caption (date, category, beneficiary/description, BRL amount).
- **Rationale**: Prevents `pdf` package `TooManyPagesException` or layout overflow from oversized tall receipts, guarantees corrupt/non-image files (e.g., an accidentally attached non-image file) produce a readable fallback note instead of aborting the export, and keeps default exports fast by leaving appendix disabled by default.

### 5. Search Filter Summary Formatting
- **Choice**: Create a pure Dart `SearchFilterSummaryFormatter` (used by `ExportService` for Search PDF and testable independently) that converts a `SearchFilter` into a `List<String>` of Portuguese summary lines (e.g. `Busca: "clínica"`, `Categorias: Saúde, Educação`, `Período: 01/01/2025 a 31/12/2025`, `Valor: R$ 50,00 a R$ 500,00`, `Comprovante: Com comprovante`, `Ordenação: Valor (maior)`), or `['Todos os gastos (sem filtros)']` when `!filter.hasActiveFilters`.
- **Search PDF table layout**: Unlike Annual/Monthly PDFs (which group by category), Search PDF renders a flat table preserving the user's exact `SearchSortOrder`, adding a `CATEGORIA` column between `DATA` and `BENEFICIÁRIO / CNPJ`.

### 6. UI Entry Points & Tab Awareness
- **Annual Summary (`AnnualSummaryScreen`)**:
  - Listen to `_tabController` (`addListener`) so the shared `DeduzaiAppBar.actions` switches cleanly by active tab:
    - Tab 0 (`"Anual"`): Show a single clean `"Exportar"` action (or Dossier + menu button) opening a modal bottom sheet (`AnnualExportSheet`) with:
      - Primary option: `"Dossiê completo IR (ZIP)"` — subtitle `"PDF + CSV + comprovantes organizados por categoria"`
      - Secondary options: `"Relatório PDF"` and `"Planilha CSV"`
      - Toggle: `"Incluir comprovantes no PDF"` (default `false`, applies to ZIP's PDF and standalone PDF)
      - Collapsible/toggleable optional section: `"Identificação do contribuinte (opcional)"` with `"Nome completo"` and `"CPF"` inputs and helper note `"Usado apenas neste arquivo. Não fica salvo no app."`
    - Tab 1 (`"Mensal"`): Do NOT show annual export buttons in the AppBar (either show a monthly `"Exportar"` AppBar icon synced to `selectedMonthProvider` or let `MonthlySummaryScreen` own the export button cleanly—actually showing the inline `"Exportar <Mês>"` button in `MonthlySummaryScreen` per PRD RF8.9 AND omitting the misleading annual buttons from the AppBar when tab index == 1 prevents any ambiguity and keeps `MonthlySummaryScreen` self-contained).
- **Monthly Summary (`MonthlySummaryScreen`)**:
  - Add a `monthlyExpensesProvider(MonthPeriod)` (or fetch via `ExpenseDao.getByMonth` sorted descending by date) so export uses the exact month's expenses without duplicating query logic.
  - Convert `MonthlySummaryScreen` (or its export action widget) to track loading state and display an `"Exportar <Mês>"` button (e.g., `FilledButton.tonalIcon` or `OutlinedButton.icon` at the bottom/top action row when `!summary.isEmpty`) that opens a lightweight format chooser bottom sheet (`"Planilha CSV"` / `"Relatório PDF"`).
- **Search (`SearchScreen`)**:
  - Add an export `IconButton` (`Icons.ios_share` / `Icons.download_outlined`, tooltip `"Exportar resultado"`) in `SearchScreen`'s `DeduzaiAppBar.actions`, enabled only when `resultsAsync.value` is non-empty and no export is currently running.
  - Tapping opens a lightweight format chooser bottom sheet (`"Planilha CSV"` / `"Relatório PDF"`), exporting `resultsAsync.value!` together with the current `SearchFilter`.

### 7. Monthly DAO Ordering
- **Choice**: Update `ExpenseDao.getByMonth` to add `..orderBy([(e) => OrderingTerm.desc(e.date)])` (matching `watchByYear`).
- **Rationale**: Ensures monthly CSV and PDF exports have deterministic date-descending order even before in-memory sorting.

## Risks / Trade-offs

- **[Large receipt sets increasing memory usage during ZIP/PDF appendix generation]** → Process inside a background isolate; keep PDF receipt appendix opt-in (default `false`); store JPEG receipts in ZIP with `ArchiveFile.noCompress` (JPEG is already compressed, so skipping deflate saves CPU time and peak RAM while maintaining near-identical ZIP size).
- **[Missing or deleted receipt files on disk (e.g. OS cache eviction or manual removal)]** → Check `file.existsSync()` and wrap file reads in `try/catch`; log missing entries into `manifest.json` and notify the user with a SnackBar instead of failing the dossier export.
- **[Temporary files accumulating in temp directory]** → Files are written to `getTemporaryDirectory()`, which iOS/Android automatically purge; keep deterministic timestamped filenames so consecutive exports do not overwrite an actively shared file.
- **[Invalid or malformed CPF entered by user]** → Validate 11 numeric digits (and optionally standard check digits or 11-digit format per spec) before dismissing the export sheet so invalid input is caught immediately with inline error copy.
- **[Dependent deductions in Annual PDF]** → `AnnualSummary` already includes `dependentCount` and `dependentDeductionInCents`; ensure both the Annual PDF and `manifest.json` accurately reflect dependent deductions alongside category totals so `Total Dedutível Geral` reconciles with itemized lines.
