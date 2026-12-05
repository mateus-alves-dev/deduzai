# period-filtered-export Specification

## Purpose

Enables taxpayers to export period-scoped (single month) and filter-scoped (active search results) deductible expense datasets as CSV spreadsheets or formatted PDF reports directly from the Monthly Summary and Search screens.

## Requirements

### Requirement: Monthly Summary period-scoped export
The system SHALL provide CSV (`DeduzAi_Mensal_<yyyy-MM>_<yyyyMMdd_HHmmss>.csv`) and PDF (`DeduzAi_Mensal_<yyyy-MM>_<yyyyMMdd_HHmmss>.pdf`) export actions on the Monthly Summary view (`"Mensal"` tab) exporting only non-deleted expenses from the selected month in date-descending order. Export actions MUST be hidden or disabled when the month is empty, and switching to `"Mensal"` on the `"Resumo"` screen MUST NOT display annual-only export actions in the shared AppBar.

#### Scenario: Monthly CSV export contains only selected month expenses
- **WHEN** the user selects March 2026 on the Monthly Summary screen and exports CSV while expenses also exist in February 2026 and April 2026
- **THEN** the system generates `DeduzAi_Mensal_2026-03_<timestamp>.csv` with UTF-8 BOM, standard columns (`data`, `categoria`, `beneficiario`, `cnpj`, `valor`, `descricao`, `tem_comprovante`), and ONLY the non-deleted expenses from March 2026

#### Scenario: Monthly PDF export displays period header and comparison context
- **WHEN** the user selects March 2026 on the Monthly Summary screen and exports PDF
- **THEN** the generated PDF displays the period header (e.g., `"Relatório Mensal · Março/2026"`), quick stats showing expense count, categories, month total, and previous-month percentage variation (when previous month data exists), category breakdown sections with subtotals, and contains no hardcoded fake CPF placeholder

#### Scenario: Empty month disables export
- **WHEN** the user navigates to a month with zero recorded expenses
- **THEN** monthly export actions are disabled or hidden

#### Scenario: Tab-aware AppBar actions on Resumo screen
- **WHEN** the user switches from the `"Anual"` tab to the `"Mensal"` tab on the `"Resumo"` screen
- **THEN** the AppBar no longer triggers annual export; export actions apply strictly to the selected month

---

### Requirement: Search filtered results export
The system SHALL provide an `"Exportar resultado"` action on the Search screen (`"Buscar gastos"`) allowing CSV (`DeduzAi_Busca_<yyyyMMdd_HHmmss>.csv`) and PDF (`DeduzAi_Busca_<yyyyMMdd_HHmmss>.pdf`) export of ONLY the currently matched expenses in their active sort order. The export action MUST be disabled when search results are empty or loading.

#### Scenario: Filtered CSV export matches active filters and sort order
- **WHEN** the user filters `"Educação"` expenses from `01/01/2025` to `31/12/2025` sorted by `"Valor (maior)"` and exports CSV
- **THEN** the generated `DeduzAi_Busca_<timestamp>.csv` includes UTF-8 BOM, standard columns (`data`, `categoria`, `beneficiario`, `cnpj`, `valor`, `descricao`, `tem_comprovante`), and ONLY the matched `"Educação"` expenses in descending amount order

#### Scenario: Empty search results disable export
- **WHEN** active search filters match zero expenses
- **THEN** the Search screen export action is disabled

---

### Requirement: Active filter summary in filtered PDF export
The filtered PDF generated from the Search screen SHALL include a `"Filtros aplicados"` summary block listing every active criterion (text query, categories, date range, amount range, receipt status, and sort order), or `"Todos os gastos (sem filtros)"` when unfiltered. Its table MUST preserve the active sort order with date, category, beneficiary/CNPJ, BRL amount, and accurate receipt status (`"S"`/`"N"`), followed by the filtered total, with no hardcoded CPF placeholder.

#### Scenario: Filtered PDF renders active criteria and matching total
- **WHEN** the user searches `"clínica"` with category `"Saúde"`, date range `01/01/2025` to `31/12/2025`, amount range `R$ 50,00` to `R$ 500,00`, and receipt filter `"Com comprovante"`, then exports PDF
- **THEN** the PDF displays the `"Filtros aplicados"` block listing query, categories, date range, amount range, receipt filter, and sort order, shows the matching expense count and total amount, lists the expenses in active sort order with category column, and omits any fake CPF placeholder

#### Scenario: Unfiltered search export labels scope clearly
- **WHEN** the user exports PDF from the Search screen with no filters applied
- **THEN** the `"Filtros aplicados"` block displays `"Todos os gastos (sem filtros)"`

---

### Requirement: Share sheet delivery and feedback for period and filtered exports
Both Monthly Summary and Search exports SHALL write the generated file to temporary storage, open the platform share sheet with the matching MIME type (`text/csv` or `application/pdf`), display a loading indicator while generating, and surface a Portuguese error SnackBar on failure without crashing.

#### Scenario: Successful period or filtered export invokes share sheet
- **WHEN** a monthly or filtered CSV/PDF file finishes generating
- **THEN** the system opens the platform share sheet with the temporary file and matching MIME type (`text/csv` or `application/pdf`) and clears the loading indicator

#### Scenario: Export generation failure surfaces error feedback
- **WHEN** an error occurs while generating a monthly or filtered export file
- **THEN** the loading indicator is cleared and a Portuguese error SnackBar (e.g., `"Erro ao exportar: ..."`) is shown
