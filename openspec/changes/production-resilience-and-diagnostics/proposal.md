# Proposal

## Why

Currently `lib/app/bootstrap.dart` and `lib/app/app.dart` register no global Flutter/Dart error handlers and no release-friendly `ErrorWidget.builder`. Once DeduzAí is published to external users on diverse Android and iOS devices, an unhandled widget or async error would display a blank gray screen or crash silently with zero actionable diagnostics for the maintainer—while the app's local-first, zero-telemetry promise precludes adding invasive third-party analytics or crash SDKs.

## What Changes

- Register global error handlers (`FlutterError.onError` and `PlatformDispatcher.instance.onError`) in `bootstrap.dart` to capture uncaught framework and asynchronous errors into a bounded, local-only diagnostic log buffer.
- Configure a friendly Brazilian Portuguese release `ErrorWidget.builder` so unexpected widget build failures show a calm recovery card instead of Flutter's default gray box.
- Implement a zero-telemetry `DiagnosticLogService` that stores a bounded ring buffer of recent errors on device and strips sensitive PII/fiscal patterns (CPF, CNPJ, BRL monetary amounts, user file paths) before writing or exporting.
- Add a **"Reportar problema"** entry in Settings (`settings_screen.dart`) that lets the user inspect metadata (app version, OS version, device platform) and share a sanitized diagnostic report (`.txt`) via the native share sheet or contact support—strictly on explicit user action, with zero automatic network transmission.

## Capabilities

### New Capabilities
- `production-error-handling`: Global Flutter/Dart error capture, graceful release error fallback UI, and user-initiated export of sanitized local diagnostic logs with zero background telemetry.

### Modified Capabilities
<!-- No existing specs have requirement-level changes. -->

## Impact

- App bootstrap & shell: `lib/app/bootstrap.dart`, `lib/app/app.dart`
- New diagnostics module: `lib/core/diagnostics/diagnostic_log_service.dart` (and sanitizer helper)
- Settings UI: `lib/features/settings/presentation/screens/settings_screen.dart` (plus lightweight support/report dialog or bottom sheet)
- Uses existing `package_info_plus` and `share_plus` dependencies; introduces no third-party telemetry SDKs.
