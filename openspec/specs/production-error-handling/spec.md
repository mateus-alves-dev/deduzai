# production-error-handling Specification

## Purpose

Protects DeduzAí users in production against unhandled Flutter/Dart errors with graceful fallback UI and enables zero-telemetry troubleshooting through user-initiated export of sanitized local diagnostic logs.

## Requirements

### Requirement: Uncaught framework and platform errors are captured locally
At startup, the system SHALL register global handlers for Flutter framework errors and uncaught asynchronous platform errors, recording timestamped entries into a bounded local diagnostic log without transmitting any data over the network.

#### Scenario: Uncaught error occurs during app execution
- **WHEN** an uncaught Flutter framework error or platform asynchronous exception is raised
- **THEN** the error type, sanitized message, and truncated stack trace are appended to the local diagnostic log
- **AND** no background network request is initiated
- **AND** in debug builds, the error is still forwarded to Flutter's default console presentation

### Requirement: Release builds render a friendly fallback widget on build errors
In release mode, when a widget subtree throws during build, the system SHALL display a calm Brazilian Portuguese fallback UI informing the user that an unexpected error occurred instead of Flutter's default gray error box.

#### Scenario: Widget build throws in release mode
- **WHEN** a widget fails to build while running in release mode
- **THEN** the fallback widget renders a clear Portuguese message (such as `"Algo deu errado ao exibir esta seção."`) without exposing raw Dart stack traces to the user

### Requirement: Diagnostic logs sanitize sensitive personal and fiscal data
Before persisting or exporting diagnostic entries, the system SHALL redact sensitive patterns including Brazilian CPFs, CNPJs, formatted BRL monetary values, and user-specific file path segments.

#### Scenario: Error message contains CPF, CNPJ, monetary value, or receipt path
- **WHEN** an exception message containing a CPF (`123.456.789-00`), CNPJ (`12.345.678/0001-90`), BRL amount (`R$ 1.250,00`), or local receipt filename is recorded
- **THEN** those tokens are replaced with redaction placeholders (e.g., `[CPF]`, `[CNPJ]`, `[VALOR]`, `[PATH]`) before storage and export

### Requirement: User can export a sanitized diagnostic report from Settings
The Settings screen SHALL expose a `"Reportar problema"` entry that displays the support contact email, explains that no personal or fiscal data is included, and lets the user share a sanitized diagnostic `.txt` file containing app version, OS/platform info, and recent sanitized error entries through the native share sheet.

#### Scenario: User shares diagnostic report from Settings
- **WHEN** the user taps `"Reportar problema"` in Settings and confirms `"Compartilhar diagnóstico"`
- **THEN** the system generates a temporary UTF-8 `.txt` report containing app version, platform/OS metadata, and bounded sanitized log entries
- **AND** opens the native platform share sheet with that file

#### Scenario: Diagnostic report when no errors have occurred
- **WHEN** the user exports a diagnostic report and no uncaught errors have been recorded
- **THEN** the generated report still includes app version and platform metadata along with a clear `"Nenhum erro registrado."` indicator
