# Spec Delta

## Purpose

Allows users to share images or PDF receipts directly into DeduzAí from external apps such as WhatsApp, Gmail, or Files on Android and iOS, automatically extracting receipt data and opening the pre-filled expense creation flow.

## ADDED Requirements

### Requirement: Register DeduzAí as an OS share target for images and PDFs
The system SHALL register as a share destination on Android and iOS for single image files (`image/*`) and PDF documents (`application/pdf`) so users can select `"DeduzAí"` from external apps' share sheets.

#### Scenario: Share a PDF from an external app on Android or iOS
- **WHEN** the user opens a PDF invoice in WhatsApp, Gmail, or Files and invokes the system share sheet
- **THEN** `"DeduzAí"` is listed as an available share target

#### Scenario: Share a receipt image from an external app on Android or iOS
- **WHEN** the user opens a receipt image in WhatsApp, Photos, or Gmail and invokes the system share sheet
- **THEN** `"DeduzAí"` is listed as an available share target

### Requirement: Process shared receipts on cold start
The system SHALL consume an initial shared image or PDF when launched from an external app share action, extract its receipt fields, and route directly to the pre-filled new expense form.

#### Scenario: Cold start from shared PDF receipt
- **WHEN** DeduzAí is terminated and the user shares a PDF receipt into DeduzAí from an external app
- **THEN** DeduzAí launches, displays a processing indicator (`"Lendo comprovante…"`), extracts amount, date, CNPJ, and issuer name from the PDF, and opens the new expense form pre-filled with the extracted values and attached PDF

#### Scenario: Cold start from shared image receipt
- **WHEN** DeduzAí is terminated and the user shares a JPEG or PNG receipt image into DeduzAí from an external app
- **THEN** DeduzAí launches, runs on-device OCR on the image, triggers CNPJ category suggestion when available, and opens the new expense form pre-filled with the extracted values and attached image

### Requirement: Process shared receipts on warm resume without duplicate replay
The system SHALL receive and process shared images or PDFs while the app is already running in the background or foreground, and SHALL consume each share payload exactly once.

#### Scenario: Warm resume from external share sheet
- **WHEN** DeduzAí is already running in the background and the user shares a PDF or image into DeduzAí
- **THEN** DeduzAí comes to the foreground, processes the shared file, and navigates to the pre-filled new expense form

#### Scenario: Returning to the app later does not re-import a consumed share
- **WHEN** the user finishes or cancels a shared-receipt import, backgrounds DeduzAí, and later re-opens DeduzAí from the app launcher
- **THEN** the previously consumed shared file is not re-processed and the app remains on its normal screen

### Requirement: Handle unsupported, invalid, or multi-file share payloads
The system SHALL validate incoming shared files and provide clear Brazilian Portuguese feedback when a shared payload is unsupported, unreadable, oversized, or contains multiple files.

#### Scenario: Unsupported file type is shared
- **WHEN** an external app sends a shared payload whose MIME type is neither an image nor `application/pdf`
- **THEN** the system ignores the payload and displays `"Formato não suportado. Compartilhe uma imagem ou PDF."` without crashing

#### Scenario: Unreadable or oversized shared file fails validation
- **WHEN** a shared PDF is password-protected, corrupted, or exceeds 20 MB, or a shared file cannot be read from the source URI
- **THEN** the system displays an appropriate Brazilian Portuguese error message and does not open a broken expense form

#### Scenario: Multiple files are shared at once
- **WHEN** an external app shares multiple files in a single share action
- **THEN** the system imports the first supported image or PDF file and displays `"Apenas o primeiro comprovante foi importado."`

### Requirement: Persist shared receipt metadata and clean up unsaved files
The system SHALL persist expenses created from shared intake with origin `IMPORTADO` and the receipt's actual MIME type, and SHALL clean up temporary share staging files after import or cancellation.

#### Scenario: Save expense created from a shared receipt
- **WHEN** the user reviews and saves a new expense opened from an OS share action
- **THEN** the system saves the expense with origin `IMPORTADO`, stores the receipt in application documents storage with its detected MIME type (`application/pdf`, `image/jpeg`, or `image/png`), and removes any temporary staging copy

#### Scenario: Cancel expense created from a shared receipt
- **WHEN** the user navigates back from a pre-filled shared expense form without saving
- **THEN** no expense or receipt record is written to the database and the copied receipt file is removed from disk
