# Proposal

## Why

In Brazil, most tax-deductible receipts—such as municipal service invoices (NFS-e), health plan reimbursement statements, laboratory bills, and school tuition invoices—are delivered digitally as PDF files via WhatsApp, email, or provider portals rather than printed paper. Currently, DeduzAí only supports camera capture and photo gallery selection (`image/jpeg`), forcing users to screenshot PDFs or manually re-type expenses instead of importing or sharing documents directly into the app.

## What Changes

- **PDF receipt import and extraction**: Allow users to pick PDF files directly from device storage when creating an expense or attaching a receipt to an existing expense. Extract embedded PDF text first and fall back to rendering the initial page(s) to images for on-device ML Kit OCR when the PDF is a scan, feeding the resulting text through `OcrService` regex parsing (amount, emission date, CNPJ, and beneficiário) and CNPJ auto-categorization.
- **Original PDF persistence and viewing**: Store the original unmodified PDF file in the app documents directory with `mimeType = 'application/pdf'` in the existing `Receipts` table (reusing the existing `mimeType` column without a database schema migration). Update `ReceiptViewerScreen` to render PDF receipts with page navigation and zoom, update `ArchivedReceiptsScreen` to display a PDF indicator/preview instead of failing image decoding, and pass the stored `mimeType` when sharing receipts.
- **OS share sheet intake ("Compartilhar com DeduzAí")**: Register Android `ACTION_SEND` intent filters (for `image/*` and `application/pdf`) and an iOS Share Extension with App Group handoff so users can share an image or PDF directly from WhatsApp, Gmail, or Files into DeduzAí. Both cold-start and warm-resume share events automatically process the shared file (PDF extraction or image OCR) and navigate directly to `ExpenseFormScreen` pre-filled with the extracted fields and attached receipt.
- **Graceful error handling and limits**: Reject unsupported file types, corrupt or password-protected PDFs, and oversized files with clear Brazilian Portuguese feedback, while still allowing manual completion when text extraction yields partial or no fields.

## Capabilities

### New Capabilities

- `pdf-receipt-import`: Importing PDF receipts from device storage, extracting text with rendered-page OCR fallback into `OcrResult`, storing original PDF files with `mimeType = 'application/pdf'`, and rendering/sharing PDF receipts in the receipt viewer and archived receipts gallery.
- `system-share-intake`: Receiving single image or PDF files shared from external apps via Android `ACTION_SEND` and iOS Share Extension (cold start and warm resume), running receipt extraction, and landing directly in the pre-filled expense creation flow.

### Modified Capabilities

<!-- No existing specs in openspec/specs/ yet; all requirements are captured in the new capabilities above. -->

## Impact

- **Expense Entry (`lib/features/expense_entry/`)**:
  - `data/ocr_service.dart` and new PDF extraction/rendering service for PDF text extraction and page-to-image OCR fallback.
  - `domain/expense_service.dart`: stop hardcoding `'image/jpeg'`; persist actual receipt `mimeType` in `createExpense` and `attachReceipt`.
  - `presentation/screens/camera_capture_screen.dart`: add `"Importar PDF"` action alongside `"Fotografar"` and `"Usar foto existente"`.
  - `presentation/screens/expense_form_screen.dart`: accept incoming pre-filled `OcrResult` / shared import payload, display attached PDF file badge/preview, and persist `ExpenseOrigem.importado` for shared/PDF-imported expenses.
- **Core Models (`lib/core/domain/models/`)**:
  - `ocr_result.dart`: extend `OcrResult` to carry receipt MIME type (defaulting to `'image/jpeg'` for backward compatibility) and optional original file name / import source metadata.
- **Receipt Gallery (`lib/features/receipt_gallery/`)**:
  - `presentation/screens/receipt_viewer_screen.dart`: branch rendering by `mimeType` (`application/pdf` vs image), support attaching PDFs from the empty state, and pass `mimeType` to `SharePlus`.
  - `presentation/screens/archived_receipts_screen.dart`: render a PDF preview/icon for PDF receipts and share with `mimeType`.
- **App Wiring & Navigation (`lib/app/`)**:
  - `app.dart`, `bootstrap.dart`, `router.dart`: initialize share-intake stream listener, handle cold-start initial shared file and warm-resume shared files, and route to `/expenses/new` with pre-filled import data.
- **Platform Configuration (`android/`, `ios/`)**:
  - `android/app/src/main/AndroidManifest.xml`: add `ACTION_SEND` intent filters for `image/*` and `application/pdf`.
  - `ios/Runner/Info.plist`, `ios/Runner/AppDelegate.swift`, `ios/Runner/SceneDelegate.swift`, and a new `ios/ShareExtension/` Xcode target with shared App Group entitlement and URL scheme handoff.
- **Dependencies (`pubspec.yaml`)**:
  - Add packages for native document/PDF picking, PDF text extraction + page rendering/viewing, and OS share intent reception.
- **Database (`lib/core/database/`)**:
  - No schema migration required (`Receipts.mimeType` and `ExpenseOrigem.importado` already exist).
