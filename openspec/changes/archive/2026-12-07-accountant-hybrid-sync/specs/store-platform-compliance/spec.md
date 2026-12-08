# store-platform-compliance Specification Delta

## MODIFIED Requirements

### Requirement: iOS ships a valid Privacy Manifest and export compliance declaration
The iOS `Runner` target SHALL bundle a `PrivacyInfo.xcprivacy` Privacy Manifest declaring `NSPrivacyTracking` as `false`, required-reason API categories, and conditional data types synced only when linked to an accountant (matching Play Store Data Safety), while `Info.plist` declares `ITSAppUsesNonExemptEncryption` as `false` and `CFBundleDevelopmentRegion` as `pt-BR`.

#### Scenario: Apple Privacy Manifest is included in the iOS app bundle
- **WHEN** the iOS app is archived or built for device
- **THEN** `PrivacyInfo.xcprivacy` is included in the `Runner` bundle resources with `NSPrivacyTracking` set to `false`, zero tracking domains, required-reason API entries, and `NSPrivacyCollectedDataTypes` reflecting user identity, financial/tax records, and uploaded receipts collected only when linked to an accountant

#### Scenario: Export compliance and default language are declared in Info.plist
- **WHEN** `ios/Runner/Info.plist` is inspected
- **THEN** `ITSAppUsesNonExemptEncryption` is `<false/>`
- **AND** `CFBundleDevelopmentRegion` is `pt-BR`

## ADDED Requirements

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
