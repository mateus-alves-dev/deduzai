# ir-dossier-export Specification

## Purpose

Packages a complete annual Brazilian income tax (Imposto de Renda) deduction dossier—combining the annual PDF report, annual CSV spreadsheet, category-organized receipt files with deterministic filenames, and a structured manifest—while ensuring accurate receipt detection and LGPD-compliant handling of taxpayer identification.

## Requirements

### Requirement: Annual IR dossier ZIP packaging
The system SHALL allow users on the Annual Summary view (`"Anual"` tab) to export a complete annual IR dossier as `DeduzAi_Dossie_IR_<year>_<yyyyMMdd_HHmmss>.zip` (shared with MIME type `application/zip`) whenever the selected fiscal year has at least one expense or active dependent. The archive MUST contain `relatorio_IR_<year>.pdf`, UTF-8 BOM `despesas_IR_<year>.csv`, `manifest.json`, and all readable receipt files under `comprovantes/<category_slug>/`.

#### Scenario: Complete dossier export with expenses and receipts
- **WHEN** the user triggers IR dossier export for fiscal year 2025 with expenses across `"Saúde"` and `"Educação"` and attached receipt files on disk
- **THEN** the system generates `DeduzAi_Dossie_IR_2025_<timestamp>.zip` containing `relatorio_IR_2025.pdf`, `despesas_IR_2025.csv`, `manifest.json`, and the receipt files under `comprovantes/saude/` and `comprovantes/educacao/`, and opens the share sheet with `application/zip`

#### Scenario: Dossier export when no expenses have receipts
- **WHEN** the user triggers IR dossier export for a fiscal year that has expenses but zero attached receipts
- **THEN** the system generates a valid ZIP containing `relatorio_IR_<year>.pdf`, `despesas_IR_<year>.csv`, and `manifest.json` with zero receipt entries and no errors

#### Scenario: Dossier export unavailable for empty fiscal year
- **WHEN** the selected fiscal year has no expenses and no active dependents
- **THEN** annual export actions (dossier, PDF, and CSV) are hidden or disabled

---

### Requirement: Deterministic category-organized receipt filenames
The system SHALL store dossier receipts at `comprovantes/<category_slug>/<yyyy-MM-dd>_<sanitized_label>.<ext>`. Category slugs MUST be ASCII lowercase (`saude`, `educacao`, `pensao_alimenticia`, `previdencia_privada`, `dependentes`, `previdencia_social`, `doacoes_incentivadas`, `livro_caixa`). Labels MUST derive from beneficiary (or description fallback), ASCII-normalized, max 40 chars (`despesa` fallback), lowercase extension (`jpg` default), and `_2`, `_3` collision suffixes.

#### Scenario: Accented beneficiary sanitized deterministically
- **WHEN** a `"Saúde"` expense dated 2025-03-14 has beneficiary `"Clínica São José — Exames!"` and a `.JPG` receipt file
- **THEN** the receipt is stored in the ZIP at `comprovantes/saude/2025-03-14_clinica_sao_jose_exames.jpg`

#### Scenario: Beneficiary absent falls back to description
- **WHEN** an `"Educação"` expense dated 2025-02-10 has a null or blank beneficiary and description `"Mensalidade Escola"`
- **THEN** the receipt is stored at `comprovantes/educacao/2025-02-10_mensalidade_escola.jpg`

#### Scenario: Multiple receipts and filename collisions disambiguated
- **WHEN** an expense has two attached receipts (or two expenses in the same category share the same date and sanitized label)
- **THEN** the files are stored as `<base>.<ext>` and `<base>_2.<ext>` in deterministic order without overwriting each other

---

### Requirement: Dossier manifest and missing-receipt resilience
The system SHALL include a UTF-8 `manifest.json` at the ZIP root recording fiscal year, ISO-8601 timestamp, totals, dependent deductions, expense-to-receipt archive paths, and missing/unreadable receipt entries. Unreadable or missing receipt files MUST NOT abort export; the archive MUST still be generated, missing files MUST be recorded in `manifest.json`, and the user MUST receive a non-blocking Portuguese warning message.

#### Scenario: Manifest records complete expense and receipt mapping
- **WHEN** the dossier ZIP is generated for expenses with readable receipts
- **THEN** `manifest.json` contains the fiscal year, ISO-8601 generation timestamp, expense count, total spent, total deductible, dependent count, dependent deduction, each expense's mapped archive receipt paths, and an empty missing-receipts list

#### Scenario: Missing receipt file does not abort dossier generation
- **WHEN** one receipt file referenced by an expense no longer exists on disk while other expenses and receipts are valid
- **THEN** the system completes ZIP generation with all readable files, records the missing file and expense ID in `manifest.json`, opens the share sheet, and notifies the user (e.g., `"Dossiê gerado, mas 1 comprovante(s) não foram encontrados no dispositivo."`)

---

### Requirement: Optional PDF receipt appendix mode
The system SHALL offer an opt-in `"Incluir comprovantes no PDF"` toggle (disabled by default) for annual dossier and annual PDF exports. When enabled, the PDF MUST append an `"Anexo de Comprovantes"` section rendering each readable receipt image scaled to A4 bounds with its expense date, category, beneficiary/description, and formatted amount; missing or undecodable images MUST display `"Comprovante indisponível no dispositivo"` without failing generation.

#### Scenario: Receipt appendix disabled by default
- **WHEN** the user opens annual export options and exports without toggling `"Incluir comprovantes no PDF"`
- **THEN** the generated annual PDF contains only the summary and expense tables without receipt image pages

#### Scenario: Receipt appendix enabled embeds receipt images
- **WHEN** the user enables `"Incluir comprovantes no PDF"` and exports the annual dossier or annual PDF
- **THEN** the generated PDF appends an `"Anexo de Comprovantes"` section displaying each readable receipt image with its expense caption

#### Scenario: Corrupt or missing receipt image handled during appendix build
- **WHEN** `"Incluir comprovantes no PDF"` is enabled and one receipt file is missing or cannot be decoded as an image
- **THEN** PDF generation succeeds, valid receipt images render normally, and the unavailable receipt displays `"Comprovante indisponível no dispositivo"`

---

### Requirement: Accurate receipt detection in exports
The system SHALL determine receipt attachment status from associated receipt records (with fallback to any legacy receipt path on the expense record). CSV exports MUST write `"sim"`/`"nao"` in `tem_comprovante` and PDF exports MUST render `"S"`/`"N"` accordingly.

#### Scenario: Expense with receipt in receipt records reports receipt present
- **WHEN** an expense has one or more rows in the receipt records table and a null legacy `receiptPath` column
- **THEN** CSV exports mark `tem_comprovante` as `"sim"` and PDF exports display `"S"`

#### Scenario: Expense without any receipt reports receipt absent
- **WHEN** an expense has no rows in the receipt records table and a null legacy `receiptPath` column
- **THEN** CSV exports mark `tem_comprovante` as `"nao"` and PDF exports display `"N"`

---

### Requirement: LGPD-compliant taxpayer identification in PDF reports
Exported PDF reports SHALL NOT include a hardcoded masked CPF placeholder (`"CPF: ***.***.***-**"`). By default, PDF headers MUST omit taxpayer name and CPF. Users MAY voluntarily provide name and/or an 11-digit CPF for a single export; such input MUST NOT be persisted locally, MUST be formatted as `XXX.XXX.XXX-XX`, and invalid CPF input MUST be blocked with inline validation before export begins.

#### Scenario: Default PDF omits CPF placeholder
- **WHEN** the user exports an annual PDF or IR dossier without opting in to taxpayer identification
- **THEN** the PDF header displays the title, fiscal year, and generation date, and contains no `"CPF:"` line or masked placeholder

#### Scenario: Opt-in taxpayer identification appears only in current export
- **WHEN** the user opts in to include name `"Maria Silva"` and CPF `"12345678901"` in the export options dialog
- **THEN** the generated PDF header displays `"Contribuinte: Maria Silva"` and `"CPF: 123.456.789-01"`, and neither value is stored in the local database or app settings after export completes

#### Scenario: Invalid CPF blocked before export
- **WHEN** the user opts in to include CPF and enters `"12345"` (fewer than 11 digits)
- **THEN** the export dialog displays a Portuguese validation error (e.g., `"Informe um CPF válido com 11 dígitos"`) and does not start export

---

### Requirement: Responsive off-main-thread export and concurrency guard
Heavy export assembly (PDF rendering, receipt loading, and ZIP encoding) SHALL execute off the main UI isolate. While an export is running, the UI MUST show a loading indicator and prevent duplicate concurrent exports; on failure, it MUST clear loading state and show a Portuguese error SnackBar.

#### Scenario: Loading state guards against duplicate export taps
- **WHEN** an IR dossier export is in progress
- **THEN** a loading indicator is shown and export triggers are disabled until the operation finishes or fails
