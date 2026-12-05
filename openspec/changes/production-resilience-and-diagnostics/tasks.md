# Tasks

## 1. Sanitizer & Local Diagnostic Log Service

- [ ] 1.1 Create `lib/core/diagnostics/diagnostic_sanitizer.dart` with pure functions redacting CPF, CNPJ, BRL monetary amounts, emails, and local document/receipt paths; add unit tests in `test/core/diagnostics/diagnostic_sanitizer_test.dart` covering formatted/unformatted PII patterns and preserving Dart stack frames, and verify `flutter test test/core/diagnostics/diagnostic_sanitizer_test.dart` passes
- [ ] 1.2 Implement `DiagnosticLogService` and its Riverpod provider in `lib/core/diagnostics/diagnostic_log_service.dart` with bounded persistence (max 50 entries in `diagnostics.log` under application support dir), failure-safe recording, and sanitized `.txt` report generation (including app version, platform, OS version, and `"Nenhum erro registrado."` fallback); add unit tests in `test/core/diagnostics/diagnostic_log_service_test.dart` covering ring-buffer truncation, persistence across instances, and report formatting, and verify tests pass

## 2. Global Error Handlers & Release Fallback UI

- [ ] 2.1 Wire `FlutterError.onError`, `PlatformDispatcher.instance.onError`, and release-mode `ErrorWidget.builder` (displaying a calm Brazilian Portuguese fallback card) in `lib/app/bootstrap.dart` (creating a reusable `ReleaseErrorFallbackWidget` under `lib/core/widgets/`); add widget tests verifying `ReleaseErrorFallbackWidget` renders the expected Portuguese copy without exposing raw exception text and verify `flutter test` passes

## 3. Settings Support & Diagnostic Export Entry

- [ ] 3.1 Add a `"Reportar problema"` tile under Settings (`lib/features/settings/presentation/screens/settings_screen.dart`) opening a dialog/sheet that displays the support contact email, confirms no personal or fiscal data is included, and provides a `"Compartilhar diagnóstico"` action that writes `deduzai-diagnostico.txt` to the temporary directory and opens `SharePlus`; add widget tests covering the dialog copy and share invocation

## 4. Verification

- [ ] 4.1 Run `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze`, and `flutter test`, confirming zero analyzer warnings/errors and 100% passing tests
