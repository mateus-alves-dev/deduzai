---
version: 1
slug: "lib-app-app-shell-dart"
primary_target: "lib/app/app_shell.dart"
related_targets: ["lib/core/theme/app_theme.dart","lib/features/expense_list/presentation/screens/expense_list_screen.dart","lib/features/annual_summary/presentation/screens/annual_summary_screen.dart"]
---

# Surface Brief — DeduzAí App Shell & Core Surfaces

- **Scope:** Full app visual & UX redesign (`lib/core/theme/`, `lib/app/`, `lib/features/expense_list/`, `lib/features/expense_entry/`, `lib/features/annual_summary/`, `lib/features/monthly_summary/`, `lib/features/tax_readiness/`, `lib/features/search/`, `lib/features/tips/`, `lib/features/settings/`, `lib/features/onboarding/`, `lib/features/receipt_gallery/`, `lib/features/recurring_expenses/`, `lib/features/backup/`).
- **Mode:** Operate
- **Platform:** adaptive (iOS + Android via Flutter)
- **Chosen sketch:** `.impeccable/mocks/decision/extrato-moderno.html`

## Direction contract

- **THESIS:** DeduzAí owns the calm precision of a Brazilian digital bank statement purpose-built for IRPF deductions — refusing the generic green-card + notched-amber-FAB personal finance tracker.
- **OWN-WORLD:** Cool porcelain ground (`#F6F8FA`) and crisp white grouped ledger containers (`#FFFFFF`) with hairline rules (`#E2E8F0`), anchored by a deep slate-navy fiscal header (`#0F1D2E`) and petrol-teal primary interactive tint (`#0B6E75`); full first-class dark mode (`#0B121B` ground, `#121C29` surface, `#2DD4BF` tint). Inter typography with strict tabular figures on all BRL values and inline receipt-status badges (`Recibo OK` / `Sem recibo`).
- **STORY:** A Brazilian taxpayer opens the app right after a deductible payment or during March–April review, sees their accumulated deductible total and receipt coverage immediately, captures a receipt via OCR or manual entry in seconds, and exports an audit-ready annual summary or accountant dossier with confidence.
- **FIRST VIEWPORT:** Deep slate-navy top header with `DeduzAí · Extrato IR`, fiscal year pill, tabular annual deductible total, and live receipt-coverage progress bar (`#2DD4BF` fill). Directly below: two-button quick-capture row (`Fotografar recibo` primary petrol-teal + `+ Manual` crisp outlined). Below that: grouped monthly ledger containers with category indicator dots, vendor/date metadata, inline receipt verification chips, and right-aligned tabular BRL amounts. Bottom: clean 4-destination adaptive navigation bar (`Gastos`, `Resumo`, `Dicas`, `Config`) with no notched FAB.
- **FORM:** Extrato Moderno (candidate 2 of 7, selected in safer register), `seed:88cf7c472889c298`.
- **FINISH:** unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
