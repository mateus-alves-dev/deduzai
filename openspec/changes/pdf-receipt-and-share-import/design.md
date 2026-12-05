# Design

## Context

See [proposal.md](proposal.md) for product motivation and scope.

Current codebase constraints that shape this design:
- **Database schema is already prepared**: `Receipts` (`lib/core/database/tables/receipts_table.dart`) already includes `mimeType` (`text().nullable()`), `tamanhoBytes`, and `ocrStatus`, and `ExpenseOrigem` (`lib/core/domain/models/expense_origem.dart`) already defines `importado('IMPORTADO')`. However, `ExpenseService.createExpense` and `ExpenseService.attachReceipt` currently hardcode `mimeType: const Value('image/jpeg')`.
- **OCR pipeline**: `OcrService` (`lib/features/expense_entry/data/ocr_service.dart`) runs ML Kit on images with a 15-second timeout and parses Brazilian receipt text via `_parseText` (amount, date, CNPJ with modulo-11 + OCR typo recovery, beneficiário). `parseText` is currently `@visibleForTesting`.
- **Navigation & DI**: Riverpod (`riverpod_annotation: ^4.0.0`) is the DI container; GoRouter (`lib/app/router.dart`) manages routes with a `_rootNavigatorKey`. `ExpenseFormScreen` currently takes only `expenseId` and does not accept pre-populated `OcrResult` input.
- **Receipt gallery**: `ReceiptViewerScreen` and `ArchivedReceiptsScreen` assume every receipt is an image rendered via `Image.file` and call `SharePlus` without passing `mimeType`.
- **Platform setup**: Android uses Kotlin DSL (`applicationId = "br.com.skillo.deduzai"`, `launchMode="singleTop"`, `isMinifyEnabled = true`). iOS uses Flutter's modern `UISceneDelegate` (`SceneDelegate: FlutterSceneDelegate`) + `AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate` — an important constraint for incoming URL/share handoff.
- **Offline-first & LGPD**: All OCR, PDF text extraction, and rendering MUST happen on-device with no cloud upload of fiscal documents.

## Goals / Non-Goals

**Goals:**
- Support importing PDF receipts from device storage and rendering/viewing them in-app while preserving the unmodified original PDF for 5-year tax retention.
- Extract expense fields from PDFs using embedded text first, falling back seamlessly to rasterized-page ML Kit OCR for scanned PDFs, reusing `OcrService` parsing logic as a single source of truth.
- Support OS share intake (single image or PDF) on Android (`ACTION_SEND`) and iOS (Share Extension + App Group) across both cold start and warm resume without duplicate replay.
- Require zero Drift database migrations.

**Non-Goals:**
- Multi-receipt batch creation in a single share action (when multiple files are shared, only the first supported image or PDF is imported with a user notice).
- Editing, annotating, or password-unlocking encrypted PDFs.
- Cloud-based OCR or remote PDF processing.
- Changing existing export/PDF-generation flows (`pdf` package remains solely for generating annual summary PDFs).

## Decisions

### 1. PDF Parsing, Rendering, and Viewing Library: `pdfrx` + `file_picker`
- **Choice**: Use `pdfrx` (PDFium-backed) for all three PDF operations—embedded text extraction (`page.loadText()`), page-to-image rasterization (`page.render()`), and in-app viewing (`PdfViewer.file`)—paired with `file_picker` for native PDF selection (`FileType.custom`, `allowedExtensions: ['pdf']`).
- **Rationale**: `pubspec.yaml` only has `pdf` (generation-only). `pdfrx` consolidates text extraction, rasterization, and pinch-to-zoom viewing under one permissive open-source dependency and one native engine, avoiding license conflicts and binary bloat. `file_picker` uses Android SAF and iOS `UIDocumentPickerViewController`, requiring no broad storage permissions.
- **Alternatives considered**:
  - `syncfusion_flutter_pdf` + `pdfx`: Syncfusion imposes commercial/community license restrictions; `pdfx` lacks embedded text extraction and has fragmented maintenance.
  - Platform-native `PdfRenderer` / `PDFKit` via custom channels: duplicates rendering, zoom, and text-extraction code across Kotlin and Swift.

### 2. Text-First PDF Extraction with 2-Page OCR Fallback (`PdfReceiptService`)
- **Choice**: Create `PdfReceiptService` in `lib/features/expense_entry/data/pdf_receipt_service.dart` that orchestrates validation, archival copy, text extraction, and OCR fallback, then delegates field parsing to a promoted public `OcrService.parseText(...)`.
- **Pipeline**:
  1. **Validate**: Reject missing files, files > 20 MB (`20 * 1024 * 1024`), non-PDF magic header (`%PDF-`), password-protected PDFs, and corrupt documents via typed `PdfImportException` (`tooLarge`, `passwordProtected`, `corrupt`, `unsupportedFormat`).
  2. **Archive original**: Copy the unmodified PDF to `<appDocumentsDir>/receipt_<timestamp>.pdf`.
  3. **Extract embedded text (pages 1–2)**: Load text from up to the first 2 pages (`math.min(doc.pages.length, 2)`). Run `OcrService.parseText(combinedText, savedPath, mimeType: 'application/pdf', ...)`.
  4. **OCR fallback condition**: If embedded text has fewer than 30 non-whitespace characters, OR yields `OcrStatus.failure` while having fewer than 80 non-whitespace characters (common for watermark-only scanned PDFs), render pages 1–2 at ~200 DPI (capped at ~1600 px width to bound RAM) to temporary PNGs in `getTemporaryDirectory()`, run ML Kit `TextRecognizer` on each page, concatenate recognized text, and re-run `OcrService.parseText(...)`. Always delete temporary PNGs in a `finally` block.
  5. **Timeout**: Enforce the existing 15-second timeout (`_ocrTimeout`) with the same `"Aguardar"` / `"Preencher manualmente"` dialog; choosing manual entry preserves `savedPath` and `mimeType = 'application/pdf'`.
- **Alternatives considered**:
  - Always rasterize PDFs and run ML Kit: slower, higher memory/battery usage, and lower accuracy on crisp digital NFS-e documents than direct embedded text extraction.
  - Extracting all pages of large statements (e.g., 20-page health plan booklets): risks OOM and timeouts; totals, dates, and CNPJ on Brazilian invoices/statements consistently appear on page 1–2.

### 3. Backward-Compatible `OcrResult` and `ExpenseService` Extensions
- **Choice**: Extend Freezed `OcrResult` (`lib/core/domain/models/ocr_result.dart`) with default-valued fields:
  - `@Default('image/jpeg') String mimeType`
  - `String? originalFileName`
  - `@Default(false) bool fromImport`
  - Convenience getter `bool get isPdf => mimeType == 'application/pdf'`
  Keep `imagePath` as the receipt path property to avoid breaking existing callers and tests.
  Update `ExpenseService.createExpense` and `ExpenseService.attachReceipt` to accept `String mimeType = 'image/jpeg'` and `OcrStatus? ocrStatus`, removing hardcoded `'image/jpeg'` and accurately storing `OcrStatus` (including `partial`).
- **Rationale**: Zero database schema changes, full backward compatibility with existing tests (`ocr_service_test.dart`, etc.), and accurate `Receipts.mimeType` and `Expenses.origem` (`ExpenseOrigem.importado` when `fromImport == true`).
- **Alternatives considered**:
  - Introducing a separate `PdfImportResult` model: would duplicate form-prefill, CNPJ lookup, and viewer-attachment plumbing across `CameraCaptureScreen`, `ExpenseFormScreen`, and `ReceiptViewerScreen`.

### 4. System Share Intake via Thin Native Platform Channel (`br.com.skillo.deduzai/share_intake`)
- **Choice**: Implement a minimal, self-contained platform bridge (`MethodChannel` for `getInitialSharedFile` + `EventChannel` for live warm-resume events) wrapped behind a testable Dart `ShareIntakeChannel` / `ShareIntakeService` in `lib/features/expense_entry/data/share_intake_service.dart`, rather than adding `receive_sharing_intent`.
- **Rationale**: DeduzAí uses Flutter's newer `UISceneDelegate` (`SceneDelegate: FlutterSceneDelegate` + `FlutterImplicitEngineDelegate`) on iOS and AGP Kotlin DSL with `isMinifyEnabled = true` on Android. Third-party share-intent plugins frequently lag behind `UISceneDelegate` URL routing and Gradle upgrades, and still require manually authoring the iOS Share Extension target and App Group entitlements. A ~80-line Kotlin handler in `MainActivity.kt` + ~100-line Swift `ShareViewController` & `SceneDelegate` URL handler gives deterministic single-consumption semantics, proper `UIScene` cold/warm support, and immediate `content://` stream copying before Android revokes transient URI permissions.
- **Platform Details**:
  - **Android (`AndroidManifest.xml` + `MainActivity.kt`)**:
    - Register `<intent-filter>` for `ACTION_SEND` and `ACTION_SEND_MULTIPLE` with `CATEGORY_DEFAULT` for `application/pdf` and `image/*` on `MainActivity` (`singleTop`).
    - On `onCreate` and `onNewIntent`, extract URI(s), count total items (`extraFileCount = max(0, total - 1)`), find the first supported image/PDF URI, stream it into `cacheDir/shared_intake/<uuid>.<ext>` via `ContentResolver`, resolve `mimeType` and `DISPLAY_NAME`, and either stash once for `getInitialSharedFile` (clearing immediately upon read) or emit on `EventChannel`.
  - **iOS (`Info.plist`, `SceneDelegate.swift`, `ios/ShareExtension/`)**:
    - Enable App Group `group.br.com.skillo.deduzai` on both `Runner` and `ShareExtension` targets; register URL scheme `deduzai-share` in `Runner/Info.plist`.
    - `ShareViewController` (`NSExtensionActivationRule` accepting `public.image` and `com.adobe.pdf`) copies the first supported item into `<AppGroupContainer>/shared_intake/<uuid>.<ext>`, writes an atomic `pending_share.json` descriptor (`{path, mimeType, fileName, extraFileCount}`), opens `deduzai-share://import`, and completes.
    - `SceneDelegate` inspects `connectionOptions.urlContexts` (cold start) and `scene(_:openURLContexts:)` (warm resume), atomically reads & deletes `pending_share.json`, and forwards the payload to Flutter.
  - **Image format normalization**: Shared images in `image/heic` or >10 MB are compressed/converted to JPEG (`image/jpeg`) via existing `OcrService` / `FlutterImageCompress`; standard `image/jpeg` and `image/png` retain their detected MIME type when copied into app documents storage.
- **Alternatives considered**:
  - `receive_sharing_intent`: Rejected due to brittle `UISceneDelegate` compatibility, unmaintained PR backlog, and the fact that iOS Share Extension Xcode target configuration is required either way.

### 5. App-Level Share Intake Coordinator, Routing, and Unsaved File Cleanup
- **Choice**:
  - Add a `ShareIntakeCoordinator` (Riverpod notifier/listener mounted in `DeduzAiApp` via `ConsumerStatefulWidget` or dedicated wrapper widget inside `MaterialApp.router`'s `builder` / `AppShell`) that checks `getInitialSharedFile()` once after the first frame and listens to the warm-resume stream.
  - Add a lightweight processing overlay/dialog (`"Lendo comprovante…"`) during intake processing so users see immediate feedback before landing on `/expenses/new`.
  - Update `/expenses/new` route in `lib/app/router.dart` to accept `state.extra as OcrResult?` and pass `initialOcrResult` to `ExpenseFormScreen`.
  - On `ExpenseFormScreen`: display a compact attached-PDF banner/chip when `_ocrResult?.isPdf == true`, pre-fill fields in `initState` when `initialOcrResult != null`, and delete any newly copied unsaved receipt file in `dispose()` if the user exits without saving (guarding so existing saved receipts in edit mode are never touched).
  - Always delete temporary staging files in `shared_intake/` in a `finally` block once processing finishes or fails.
- **Rationale**: Using `state.extra` keeps GoRouter URLs clean while passing rich `OcrResult` state directly to `ExpenseFormScreen`; cleanup in `dispose` prevents orphaned multi-megabyte PDFs from accumulating on disk when users cancel shared imports.

### 6. Receipt Viewer & Archive Rendering Strategy
- **Choice**: Add a shared helper `bool isPdfReceipt(Receipt receipt)` checking `receipt.mimeType == 'application/pdf' || receipt.localPath.toLowerCase().endsWith('.pdf')`.
  - `ReceiptViewerScreen`: render `PdfViewer.file` with a `PdfViewerController` and bottom-right/top-right pill indicator (`"$currentPage / $pageCount"`) and an explicit error fallback (`"Não foi possível carregar o PDF."`) for missing/corrupt files; keep `InteractiveViewer` + `Image.file` for images; pass `XFile(receipt.localPath, mimeType: receipt.mimeType)` to `SharePlus`.
  - `ArchivedReceiptsScreen`: render a styled 56×56 PDF badge (`Icons.picture_as_pdf_outlined` + `"PDF"`) when `isPdfReceipt(receipt)` is true, avoiding `Image.file` decode failures, and pass `mimeType: receipt.mimeType` to `SharePlus`.

## Risks / Trade-offs

- **[App binary size increase from PDFium in `pdfrx`]** → Accept the ~5–8 MB per-ABI addition (split per ABI in release Play Store AAB builds) because reliable offline PDF text extraction + rendering + viewing for Brazilian NFS-e is core functionality.
- **[iOS Share Extension target & App Group provisioning requires Xcode project configuration]** → Document exact Xcode target, bundle ID (`<runnerBundleId>.ShareExtension`), App Group (`group.br.com.skillo.deduzai`), and flavor considerations in `tasks.md`, and keep Swift code minimal so it compiles cleanly across flavors.
- **[iOS Share Extension 120 MB memory limit]** → Do NOT run PDF parsing or OCR inside the Share Extension; the extension only streams/copies the raw file to the shared App Group container and hands off immediately to the main app.
- **[Scanned multi-page PDFs with high DPI can cause memory spikes during OCR fallback]** → Cap fallback to the first 2 pages, cap rendered image width at ~1600 px, process pages sequentially (not in parallel), and delete each temporary PNG immediately after ML Kit processes it.
- **[Share intake arriving while user is mid-edit on another screen]** → Push `/expenses/new` onto `_rootNavigatorKey` on top of the current navigation stack so returning/cancelling pops cleanly back to wherever the user was without discarding in-progress state beneath.
- **[ProGuard / R8 stripping `MainActivity` or native PDFium classes in Android release builds]** → Verify `android/app/proguard-rules.pro` and test a release/profile build if any keep rules are required by `pdfrx`.

## Migration Plan

- **Database**: No Drift schema version bump or migration needed (`Receipts.mimeType`, `Receipts.tamanhoBytes`, `Receipts.ocrStatus`, and `ExpenseOrigem.importado` already exist). Legacy receipts with `mimeType == null` continue to be treated as images unless their file path ends with `.pdf`.
- **iOS Provisioning**: Developers/CI must register the `ShareExtension` App ID and enable the `group.br.com.skillo.deduzai` App Group capability in Apple Developer Portal / Xcode signing profiles before App Store builds.
- **Rollback**: Feature is additive; removing the Android intent filters, iOS Share Extension target, and `"Importar PDF"` button cleanly disables intake without affecting existing expenses or image receipts.
