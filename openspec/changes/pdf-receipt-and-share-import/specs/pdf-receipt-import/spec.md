# Spec Delta

## Purpose

Enables taxpayers to import PDF fiscal documents from device storage, extract expense fields via embedded text or rendered-page OCR fallback, store original unmodified PDF files as receipts, and view or share PDF receipts across the app.

## ADDED Requirements

### Requirement: Select PDF receipt from device files
The system SHALL allow users to select a PDF file from device storage from the receipt capture flow when creating a new expense or attaching a receipt to an existing expense.

#### Scenario: User initiates PDF selection from capture screen
- **WHEN** the user opens the receipt capture screen and taps `"Importar PDF"`
- **THEN** the system opens the native device file picker filtered to PDF documents (`application/pdf`)

#### Scenario: User cancels file selection
- **WHEN** the user dismisses the native file picker without selecting a file
- **THEN** the system remains on the receipt capture screen without displaying an error or modifying form state

### Requirement: Validate imported PDF files
The system SHALL validate selected PDF files before extraction and storage, rejecting unsupported formats, files larger than 20 MB, corrupted PDFs, and password-protected PDFs with Brazilian Portuguese feedback.

#### Scenario: Oversized PDF file is rejected
- **WHEN** the user selects a PDF file larger than 20 MB
- **THEN** the system rejects the file and displays `"Arquivo muito grande (máximo 20 MB)."` without saving it

#### Scenario: Password-protected PDF is rejected
- **WHEN** the user selects an encrypted PDF that requires a password to open
- **THEN** the system rejects the file and displays `"PDF protegido por senha não pode ser importado."` without saving it

#### Scenario: Corrupted or unreadable PDF is rejected
- **WHEN** the user selects a corrupted or non-PDF file
- **THEN** the system rejects the file and displays `"Não foi possível abrir este arquivo PDF."` without saving it

### Requirement: Extract expense fields from PDF text with OCR fallback
The system SHALL extract expense fields (amount, emission date, CNPJ, and issuer name) from embedded text in the first two pages of an imported PDF, falling back to rendering those pages as images for on-device text recognition when embedded text is absent or insufficient.

#### Scenario: Digital PDF with embedded text extracts fields directly
- **WHEN** the user imports a text-based PDF invoice (such as an NFS-e or health plan statement) containing amount, date, CNPJ, and issuer name
- **THEN** the system extracts the fields from the embedded PDF text without rendering pages, pre-fills the expense form, and triggers CNPJ category suggestion when a CNPJ is found

#### Scenario: Scanned PDF falls back to on-device OCR
- **WHEN** the user imports an image-only scanned PDF with no usable embedded text
- **THEN** the system renders up to the first two pages to temporary images, runs on-device text recognition, parses the combined text into expense fields, deletes the temporary images, and pre-fills the expense form

#### Scenario: Partial or failed extraction keeps PDF attached for manual completion
- **WHEN** PDF extraction yields only some fields or no recognizable fields
- **THEN** the system retains the imported PDF as the expense receipt, displays the partial (`"Alguns campos não foram lidos. Confira antes de salvar."`) or failure (`"Não conseguimos ler este comprovante. Preencha manualmente."`) banner, and allows manual completion

#### Scenario: Extraction exceeds 15-second timeout
- **WHEN** PDF processing runs longer than 15 seconds
- **THEN** the system displays `"Processamento demorou mais que o esperado"` with `"Aguardar"` and `"Preencher manualmente"` options, preserving the attached PDF if the user chooses manual entry

### Requirement: Store original PDF receipt with MIME type metadata
The system SHALL copy the original unmodified PDF file into application storage and persist its local path, byte size, extraction status, and `application/pdf` MIME type when saving a new expense or attaching a receipt to an existing expense.

#### Scenario: Save new expense with imported PDF receipt
- **WHEN** the user saves a new expense populated from a PDF import
- **THEN** the system stores the expense with origin `IMPORTADO`, keeps the original PDF copy in application documents storage, and records a receipt entry with `mimeType = "application/pdf"` and accurate file byte size

#### Scenario: Attach PDF receipt to an existing expense with matching amount
- **WHEN** the user attaches a PDF receipt from the receipt viewer empty state of an existing expense and the extracted amount matches or is absent
- **THEN** the system stores the original PDF with `mimeType = "application/pdf"` linked to that expense and displays the PDF in the viewer

#### Scenario: Attach PDF receipt with mismatched amount prompts user
- **WHEN** the user attaches a PDF receipt to an existing expense and the extracted amount differs from the recorded expense amount
- **THEN** the system persists the PDF receipt and prompts `"Valor diferente"` offering `"Manter atual"` or `"Atualizar valor"`

### Requirement: View PDF receipts in the receipt viewer
The system SHALL render PDF receipts inside the receipt viewer with multi-page navigation, pinch-to-zoom, page indicator, expense metadata panel, and sharing controls.

#### Scenario: Open an expense with a stored PDF receipt
- **WHEN** the user opens the receipt viewer for an expense whose receipt has `mimeType = "application/pdf"`
- **THEN** the system displays the rendered PDF pages with scroll/page navigation, pinch-to-zoom, a current/total page indicator (e.g., `"1 / 2"`), and the expense metadata panel below

#### Scenario: Open receipt viewer when stored PDF file is missing or unreadable
- **WHEN** the user opens the receipt viewer for a PDF receipt whose file is missing or corrupted on disk
- **THEN** the system displays an inline error state with `"Não foi possível carregar o PDF."` instead of crashing

#### Scenario: Empty receipt viewer allows photo or PDF attachment
- **WHEN** the user opens the receipt viewer for an expense with no attached receipt
- **THEN** the system displays `"Nenhum comprovante anexado"` with guidance covering photos and PDFs and allows launching the capture flow to attach either format

### Requirement: Display and share PDF receipts with accurate MIME type
The system SHALL display a distinct PDF preview badge in the archived receipts list and pass `application/pdf` when sharing any PDF receipt through the system share sheet.

#### Scenario: Archived receipts list displays a PDF receipt
- **WHEN** the user opens `"Comprovantes arquivados"` containing a soft-deleted expense with a PDF receipt
- **THEN** the system renders a PDF document preview or icon badge instead of attempting image decoding

#### Scenario: Share a PDF receipt from the viewer or archive
- **WHEN** the user taps `"Compartilhar"` on a PDF receipt in the receipt viewer or archived receipts screen
- **THEN** the system invokes the system share sheet with the original PDF file and MIME type `application/pdf`
