# Design

## Context

See `proposal.md` for motivation. DeduzAí is strictly local-first and zero-telemetry:
- `lib/app/bootstrap.dart` initializes Drift, notifications, and Riverpod without setting `FlutterError.onError`, `PlatformDispatcher.instance.onError`, or `ErrorWidget.builder`.
- `package_info_plus` and `share_plus` are already in `pubspec.yaml`, so diagnostic report generation and sharing require zero new packages.

## Goals / Non-Goals

**Goals:**
- Catch and record uncaught Flutter and Dart async errors reliably without crashing the error handler itself.
- Guarantee PII/fiscal redaction on every stored and exported log entry.
- Keep diagnostic storage tiny (bounded ring buffer, e.g., last 50 entries / max ~64 KB file on disk).

**Non-Goals:**
- Integrating Sentry, Firebase Crashlytics, or any remote analytics/telemetry SDK.
- Capturing native C++/Obj-C/Kotlin segfaults (covered by Apple/Google Play Console opt-in OS crash reports).

## Decisions

1. **Pure-Dart `DiagnosticLogService` with bounded local file persistence**
   - *Rationale*: Storing a small rolling JSONL or plain-text file (capped at 50 entries) inside `getApplicationSupportDirectory()/diagnostics.log` survives app restarts so users can report a crash after reopening the app, while staying completely invisible to user-facing receipt/backup directories.
   - *Alternative*: In-memory only buffer — rejected because a fatal crash clears memory before the user can tap `"Reportar problema"`.

2. **Regex-based `DiagnosticSanitizer` applied on write AND before export**
   - *Rationale*: Redacting on write ensures raw PII never touches disk; redacting again on export provides defense in depth. Patterns cover formatted/unformatted 11-digit CPF, 14-digit CNPJ, `R$` monetary strings, email addresses, and paths under `/receipts/` or `/Documents/`.

3. **Keep Flutter's red error screen in debug mode, friendly fallback only in release mode**
   - *Rationale*: Developers need full red error screens during local debugging; checking `kReleaseMode` inside `ErrorWidget.builder` gives developers fast feedback while protecting end users in production.

4. **Safe error-handler isolation**
   - *Rationale*: Any exception inside `DiagnosticLogService.recordError` must be swallowed silently so error logging can never cause an infinite error loop.

## Risks / Trade-offs

- **Over-redaction of numeric IDs** → Limit digit-sequence redaction to CPF/CNPJ formats (11 or 14 digits with optional punctuation) and explicit `R$` values so Dart line numbers and timestamps remain readable for debugging.
- **Temporary exported `.txt` file left in cache** → Write export file to `getTemporaryDirectory()` with a fixed filename (`deduzai-diagnostico.txt`) so repeated exports overwrite rather than accumulate.
