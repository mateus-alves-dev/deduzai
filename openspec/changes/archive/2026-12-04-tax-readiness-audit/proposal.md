# Proposal

## Why

Brazilian taxpayers filing the annual *Imposto de Renda* (modelo completo) risk having deductions rejected or triggering Receita Federal's *malha fina* due to missing receipts, incomplete provider identification on Saúde and Educação expenses, forgotten recurring expenses, or accidentally duplicated entries. Today, `AnnualSummaryScreen` totals expenses and simulates refunds, but gives users no automated pre-filing audit to catch and fix compliance gaps before exporting or declaring.

## What Changes

- Introduce a pure Dart pre-filing **Tax Readiness Audit** (`tax-readiness-audit`) domain capability that evaluates a selected fiscal year's expenses, receipts, and active recurring templates for four common Receita Federal / *malha fina* issues:
  1. **Missing or broken receipts**: Expenses with no linked receipt (neither in the `Receipts` table nor via `Expenses.receiptPath`) or whose referenced receipt file is missing on disk.
  2. **Incomplete Saúde / Educação provider data**: Expenses in `Saúde` or `Educação` missing CNPJ (`cnpj == null || cnpj.trim().isEmpty`) or beneficiary/provider name (`beneficiario == null || beneficiario.trim().isEmpty`).
  3. **Pending recurring expenses**: Active, non-deleted `RecurringExpenses` templates with unconfirmed due occurrences falling within the selected fiscal year (up to the evaluation date).
  4. **Potential duplicate expenses**: Groups of two or more expenses in the fiscal year sharing the same calendar date (year/month/day), exact `amountInCents`, and `category`.
- Compute a fiscal-year **readiness score** (0–100%) and categorized issue counts so users immediately understand how close their records are to filing-ready.
- Surface a **"Pronto para o IR?"** readiness summary card inside `AnnualSummaryScreen` (Annual tab) for the currently selected fiscal year, displaying the readiness score, progress indicator, and issue breakdown.
- Provide a dedicated **Tax Readiness Audit detail view** (accessible from the summary card) listing each audit category and flagged item with one-tap deep links to inspect and fix issues:
  - Open an individual expense directly in `ExpenseFormScreen` (`/expenses/:id`) to attach a receipt, fill in CNPJ/beneficiary, or delete a duplicate.
  - Open pre-filtered `/search` (e.g., expenses without receipts in the selected fiscal year) for bulk review.
  - Open recurring expense registration / management (`/recurring` or the recurring registration sheet) for pending recurring items.

## Capabilities

### New Capabilities
- `tax-readiness-audit`: Pre-filing fiscal-year compliance audit evaluating expenses, receipts, and recurring templates for missing/broken receipts, missing Saúde/Educação CNPJ or beneficiary, pending recurring occurrences, and potential duplicates, with a readiness score and one-tap deep links to remediate each finding.

### Modified Capabilities
<!-- None. No existing OpenSpec capabilities exist yet in openspec/specs/. -->

## Impact

- **New feature module**: `lib/features/tax_readiness/` (or co-located domain/presentation under `lib/features/annual_summary/` — detailed in `design.md`) containing pure Dart audit models, `TaxReadinessAuditService`, Riverpod providers, readiness summary card, and audit detail view.
- **Affected existing files**:
  - `lib/features/annual_summary/presentation/screens/annual_summary_screen.dart` — integrate the "Pronto para o IR?" readiness card into `_SummaryBody` (and handle empty/recurring-only states).
  - `lib/core/database/daos/receipt_dao.dart` — add a batch/stream query returning receipt `localPath`s grouped by `expenseId` so the audit can verify both DB presence and file existence on disk.
  - `lib/features/search/presentation/providers/search_providers.dart` — add a helper method on `SearchNotifier` to apply an arbitrary `SearchFilter` preset before navigating to `/search` (for one-tap filtered deep links).
  - `lib/app/router.dart` — register a dedicated route (e.g., `/summary/audit` or modal sheet) if navigating to a full detail screen.
- **Database schema**: No schema migrations required; all required columns already exist in `Expenses`, `Receipts`, and `RecurringExpenses`.
- **Dependencies**: No new packages required; uses existing Drift, Riverpod, Freezed, GoRouter, and `dart:io` (via an injectable file-existence check for testability).
