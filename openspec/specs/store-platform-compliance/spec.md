# store-platform-compliance Specification

## Purpose

Defines the Android and iOS platform configuration requirements that ensure DeduzAí passes Google Play Store and Apple App Store review without restricted permissions, missing privacy declarations, identifier mismatches, or broken release-mode capabilities.

## Requirements

### Requirement: Android release manifest declares only required non-restricted permissions
The Android application manifest SHALL NOT declare `READ_MEDIA_IMAGES` or `SCHEDULE_EXACT_ALARM`, and SHALL explicitly declare `android.permission.INTERNET` so release builds can perform optional CNPJ lookup.

#### Scenario: Release manifest omits Play-restricted media and alarm permissions
- **WHEN** the Android release manifest is inspected or merged for an App Bundle build
- **THEN** `android.permission.READ_MEDIA_IMAGES` and `android.permission.SCHEDULE_EXACT_ALARM` are absent from the main manifest
- **AND** photo selection continues to function through the system Photo Picker without broad media storage access
- **AND** scheduled reminders continue to function using inexact alarm scheduling

#### Scenario: Release build permits optional CNPJ network lookup
- **WHEN** the app is built in release mode for Android and looks up a valid 14-digit CNPJ
- **THEN** the manifest includes `android.permission.INTERNET` and the HTTPS lookup is not blocked by missing network permission

### Requirement: Android disables automatic cloud backup of local app data
The Android application manifest SHALL explicitly set `android:allowBackup="false"` to prevent Android Auto Backup from copying the local SQLite database without receipt files or transferring fiscal records to cloud backup without user action.

#### Scenario: Local-only data is excluded from Android Auto Backup
- **WHEN** the Android application manifest is inspected
- **THEN** the `<application>` element declares `android:allowBackup="false"`

### Requirement: iOS bundle identifiers align with Android and App Group provisioning
The iOS Xcode project SHALL configure `PRODUCT_BUNDLE_IDENTIFIER` consistently across all build configurations: `br.com.skillo.deduzai` for `Runner`, `br.com.skillo.deduzai.ShareExtension` for `ShareExtension`, and `br.com.skillo.deduzai.RunnerTests` for `RunnerTests`, matching the `group.br.com.skillo.deduzai` App Group entitlement.

#### Scenario: All iOS targets share the unified identifier prefix
- **WHEN** the iOS project build settings are inspected across Debug, Release, and Profile configurations
- **THEN** `Runner` uses `br.com.skillo.deduzai`, `ShareExtension` uses `br.com.skillo.deduzai.ShareExtension`, and `RunnerTests` uses `br.com.skillo.deduzai.RunnerTests`

### Requirement: iOS ships a valid Privacy Manifest and export compliance declaration
The iOS `Runner` target SHALL bundle a `PrivacyInfo.xcprivacy` Privacy Manifest declaring `NSPrivacyTracking` as `false`, required-reason API categories, and conditional data types synced only when linked to an accountant (matching Play Store Data Safety), while `Info.plist` declares `ITSAppUsesNonExemptEncryption` as `false` and `CFBundleDevelopmentRegion` as `pt-BR`.

#### Scenario: Apple Privacy Manifest is included in the iOS app bundle
- **WHEN** the iOS app is archived or built for device
- **THEN** `PrivacyInfo.xcprivacy` is included in the `Runner` bundle resources with `NSPrivacyTracking` set to `false`, zero tracking domains, required-reason API entries, and `NSPrivacyCollectedDataTypes` reflecting user identity, financial/tax records, and uploaded receipts collected only when linked to an accountant

#### Scenario: Export compliance and default language are declared in Info.plist
- **WHEN** `ios/Runner/Info.plist` is inspected
- **THEN** `ITSAppUsesNonExemptEncryption` is `<false/>`
- **AND** `CFBundleDevelopmentRegion` is `pt-BR`

### Requirement: iOS V1 targets iPhone devices only
The iOS project SHALL set `TARGETED_DEVICE_FAMILY` to `"1"` (iPhone only) across `Runner` and `ShareExtension` targets so App Store Review evaluates the V1 release exclusively on iPhone form factors.

#### Scenario: iOS targets exclude iPad in V1
- **WHEN** the iOS project build settings are inspected for `Runner` and `ShareExtension`
- **THEN** `TARGETED_DEVICE_FAMILY` is `"1"` in Debug, Release, and Profile configurations

### Requirement: Mobile app complies with B2B external billing store policies
The iOS and Android mobile apps SHALL operate under a B2B client-reader model without displaying subscription prices, external payment URLs, upgrade prompts, or checkout calls-to-action to taxpayers, because accountant subscriptions are billed solely on the companion web portal.

#### Scenario: Accountant plan inactive or client reaches capacity
- **WHEN** linking fails because an accountant's external subscription is inactive or full
- **THEN** the mobile app displays a neutral Brazilian Portuguese informational message instructing the user to contact their accountant without linking to any external payment webpage

#### Scenario: Mobile settings and accountant screens omit purchase links
- **WHEN** `"Meu Contador"` and Settings screens are inspected
- **THEN** zero pricing tables, external checkout links, or in-app subscription purchase flows exist in the mobile app

### Requirement: iOS authentication includes Sign in with Apple parity
Whenever third-party sign-in (such as Google Sign-In) is offered to authenticate a taxpayer for accountant linking on iOS, the system SHALL offer Sign in with Apple as an equivalent, equally prominent option.

#### Scenario: Taxpayer initiates cloud authentication on iOS
- **WHEN** the sign-in sheet opens on iOS during accountant linking
- **THEN** Sign in with Apple is presented alongside Google Sign-In and Email sign-in with equal visual prominence and functional support
