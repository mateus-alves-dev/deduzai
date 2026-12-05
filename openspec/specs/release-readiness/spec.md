# release-readiness Specification

## Purpose

Defines the pre-launch quality and trust standards for DeduzAí's public 1.0.0 release, ensuring fiscally accurate Brazilian IRPF copy, production versioning, and repeatable Android and iOS release procedures.

## Requirements

### Requirement: Reminder copy cites only legitimately deductible IRPF expenses
Scheduled notification messages SHALL reference only legitimately deductible Brazilian IRPF expense categories (such as medical consultations, lab exams, dental visits, therapy, or education) and SHALL NOT suggest non-deductible standalone pharmacy medicines (`"remédios"`).

#### Scenario: Monthly reminder notification is scheduled
- **WHEN** the monthly reminder notification is scheduled
- **THEN** the notification body prompts the user to log deductible expenses such as consultations, exams, and therapy
- **AND** it does not mention `"remédios"` or standalone pharmacy purchases

### Requirement: Application declares public 1.0.0 release version
The application metadata SHALL declare version `1.0.0` (`1.0.0+1` or higher) before public store submission so both Google Play Store and Apple App Store present a stable initial release version.

#### Scenario: Version metadata is read at build and runtime
- **WHEN** `pubspec.yaml` is parsed and the Settings footer displays the app version
- **THEN** the semantic version is `1.0.0` (or newer) rather than a `0.x` pre-release version

### Requirement: Release documentation covers both Android and iOS store submission
The repository SHALL include a maintained release guide (`docs/RELEASE.md`) documenting the end-to-end build, signing, versioning, TestFlight/App Store Connect upload, and Google Play release checklist for `prod` flavor builds.

#### Scenario: Maintainer prepares a store release
- **WHEN** the maintainer follows `docs/RELEASE.md`
- **THEN** step-by-step instructions cover quality gates (`flutter analyze`, `flutter test`), Android App Bundle upload via `deploy_android.yml`, and iOS archive/TestFlight submission including `Runner` and `ShareExtension` provisioning
