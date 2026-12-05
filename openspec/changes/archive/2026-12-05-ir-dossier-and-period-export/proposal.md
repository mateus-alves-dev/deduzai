# Proposal

## Why

DeduzAí currently exports only standalone annual PDF and CSV files from the Annual Summary screen, leaving two major gaps for Brazilian taxpayers preparing their Imposto de Renda return or responding to a Receita Federal audit ("malha fina"):
1. **No unified tax dossier with receipts**: Users must share the annual report separately from individual receipt photos, and the current PDF/CSV export relies on the legacy `Expense.receiptPath` column instead of the `Receipts` table while hardcoding a placeholder `"CPF: ***.***.***-**"` header that conflicts with LGPD data-minimization standards.
2. **No monthly or filtered exports**: `MonthlySummaryScreen` lacks the month-scoped export specified in `docs/PRD-SEARCH-ANALYTICS.md` (RF8.9), and `SearchScreen` lacks the filtered-results export for sharing specific subsets (e.g., all Education expenses for a period) with an accountant.

## What Changes

- **Add Annual IR Dossier Export (ZIP)**: Introduce a complete annual dossier export on the Annual Summary screen that packages into a single ZIP file:
  - The annual deductible expenses PDF report (with optional embedded receipt-images appendix mode)
  - The annual UTF-8 BOM CSV spreadsheet
  - All attached receipt files organized into category subdirectories using deterministic, sanitized filenames matching expense date and beneficiary (handling multiple receipts per expense and gracefully noting missing files)
  - A machine- and human-readable manifest (`manifest.json` / summary) listing included expenses, receipt file mappings, and any missing receipt warnings
- **Fix Receipt Resolution & LGPD Compliance in Exports**:
  - Resolve attached receipts from the `Receipts` table (`ReceiptDao`) with fallback to legacy `Expense.receiptPath`, fixing the `tem_comprovante` CSV column and PDF `"COMP."` indicator across all exports.
  - Remove the hardcoded `"CPF: ***.***.***-**"` placeholder from PDF headers; allow optional, non-persisted taxpayer identification (name/CPF) only when the user explicitly opts in during export generation.
- **Add Monthly Summary Export**: Add CSV and PDF export actions to `MonthlySummaryScreen` (and make the `Resumo` screen AppBar tab-aware) so users can export only the selected month's expenses with monthly totals and comparison context.
- **Add Search Filtered Export**: Add CSV and PDF export actions to `SearchScreen` to export only the currently filtered and sorted result set, including a human-readable summary of active filters in the report.

## Capabilities

### New Capabilities
- `ir-dossier-export`: Packaging and exporting a complete annual IR tax dossier (ZIP archive with annual PDF, annual CSV, category-organized receipts with deterministic filenames, manifest, optional PDF receipt appendix, accurate receipt detection, and LGPD-compliant taxpayer identification handling).
- `period-filtered-export`: Exporting period-scoped (single month) and filter-scoped (search results with active filter summary) expense datasets as CSV and PDF directly from the Monthly Summary and Search screens.

### Modified Capabilities
<!-- No existing specs in openspec/specs/ are modified by this change. -->

## Impact

- **Dependencies**: Adds a pure-Dart ZIP archiving dependency (`archive`) to `pubspec.yaml`.
- **Export & Data Layer**:
  - `lib/features/annual_summary/data/export_service.dart` (generalized PDF/CSV builders, LGPD header cleanup, accurate receipt status, optional PDF receipt appendix)
  - New dossier packaging service (e.g., under `lib/features/annual_summary/data/` or shared export module) and `ReceiptDao` batch query for fetching all receipts for a list of expense IDs
- **UI & Providers**:
  - `lib/features/annual_summary/presentation/screens/annual_summary_screen.dart` (dossier export entry point / export options sheet, tab-aware AppBar actions)
  - `lib/features/monthly_summary/presentation/screens/monthly_summary_screen.dart` and providers (monthly CSV/PDF export actions and month expense retrieval)
  - `lib/features/search/presentation/screens/search_screen.dart` (filtered CSV/PDF export action and active filter summary formatting)
- **Tests**: Unit and widget tests covering ZIP structure, deterministic filename sanitization/deduplication, missing-receipt resilience, LGPD header behavior, monthly export scoping, and filtered search export.
