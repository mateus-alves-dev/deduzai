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
The system SHALL consume each pending shared image or PDF once when DeduzAí is launched, extract its receipt fields, and route to the pre-filled new expense form.

#### Scenario: Android cold start from a shared PDF receipt
- **WHEN** DeduzAí is terminated and the user shares a PDF receipt into DeduzAí on Android
- **THEN** DeduzAí launches, displays a processing indicator (`"Lendo comprovante…"`), extracts amount, date, CNPJ, and issuer name from the PDF, and opens the new expense form pre-filled with the extracted values and attached PDF

#### Scenario: Android cold start from a shared image receipt
- **WHEN** DeduzAí is terminated and the user shares a JPEG or PNG receipt image into DeduzAí on Android
- **THEN** DeduzAí launches, runs on-device OCR on the image, triggers CNPJ category suggestion when available, and opens the new expense form pre-filled with the extracted values and attached image

#### Scenario: iOS stages a receipt and prompts the user to open DeduzAí
- **WHEN** the user selects DeduzAí from the iOS share sheet for a PDF or image
- **THEN** the extension stages the receipt and tells the user that import will continue when they open DeduzAí

#### Scenario: iOS cold start with a staged receipt
- **WHEN** the user opens a terminated DeduzAí with a receipt staged by its iOS Share Extension
- **THEN** DeduzAí displays `"Lendo comprovante…"`, extracts receipt fields, and opens the pre-filled new expense form with the original receipt attached

### Requirement: Process shared receipts on warm resume without duplicate replay
The system SHALL receive and process shared images or PDFs while the app is already running in the background or foreground, and SHALL consume each share payload exactly once.

#### Scenario: Android warm resume from external share sheet
- **WHEN** DeduzAí is already running in the background and the user shares a PDF or image into DeduzAí on Android
- **THEN** DeduzAí comes to the foreground, processes the shared file, and navigates to the pre-filled new expense form

#### Scenario: iOS warm resume with a staged receipt
- **WHEN** the user returns DeduzAí to the foreground after its iOS Share Extension stages a PDF or image
- **THEN** DeduzAí processes the shared file and navigates to the pre-filled new expense form

#### Scenario: Returning to the app later does not re-import a consumed share
- **WHEN** the user finishes or cancels a shared-receipt import, backgrounds DeduzAí, and later re-opens DeduzAí from the app launcher
- **THEN** the previously consumed shared file is not re-processed and the app remains on its normal screen

### Requirement: Wait for the app to be accessible before importing a shared receipt
The system SHALL defer processing and navigation for pending shares until DeduzAí is in the foreground, any biometric lock is cleared, and first-run onboarding is complete.

#### Scenario: A share arrives while the biometric lock is active
- **WHEN** DeduzAí receives a shared receipt while locked
- **THEN** the lock screen stays in place and the app starts processing the receipt once the user unlocks it

#### Scenario: First launch has a pending share
- **WHEN** a user with a pending receipt opens DeduzAí before completing first-run onboarding
- **THEN** onboarding runs first and the app processes the receipt after the user finishes onboarding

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
