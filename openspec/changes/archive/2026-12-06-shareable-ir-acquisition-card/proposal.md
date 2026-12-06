# Proposal

## Why

DeduzAí is a 100% offline-first V1 mobile app with no backend, no paid marketing SDKs, and strict LGPD privacy boundaries, which means organic word-of-mouth is its primary user acquisition channel. Today, taxpayers can audit their *malha fina* readiness and simulate IRPF refund savings, but have no privacy-safe way to share those milestones or invite friends and family via WhatsApp or Stories.

## What Changes

- Add a **Shareable IR Summary & Readiness Card** flow that renders a branded, privacy-safe PNG card locally on-device in two aspect ratios: **Quadrado (1:1)** for WhatsApp/feeds and **Stories (9:16)** for Instagram/WhatsApp Status.
- Enforce **LGPD privacy-by-default**: monetary values are hidden by default (`hideMonetaryValues = true`), displaying only non-sensitive achievements (fiscal year, tax readiness score %, organized receipt count, and active deductible categories) and strictly excluding CPF, CNPJ, gross income, dependent details, provider names, and expense lists.
- Support an **explicit opt-in toggle** to display the user's estimated tax savings (available only when a positive refund simulation exists), always paired with a clear non-official estimate disclaimer.
- Add a centralized **`AppGrowthConfig`** (alongside `AppLegalConfig`) providing configurable acquisition URLs with deterministic UTM parameters (`utm_source`, `utm_medium`, `utm_campaign`) and pt-BR invite copy.
- Expose three contextual in-app entry points:
  - **Annual Summary (`AnnualSummaryScreen`)**: share-card action when the selected fiscal year has recorded expenses.
  - **Tax Readiness Audit (`TaxReadinessAuditScreen`)**: contextual share CTA when the fiscal year has a positive readiness score (e.g., ready or high readiness).
  - **Settings (`SettingsScreen`)**: `"Indicar o DeduzAí"` action to share an invite message and acquisition link even when no expenses are logged.

## Capabilities

### New Capabilities
- `shareable-ir-summary-card`: Offline-first generation and native sharing of privacy-safe IR summary/readiness image cards (1:1 and 9:16) and text-based app invitations with configurable UTM acquisition links.

### Modified Capabilities
<!-- No existing capability requirements are changing; privacy-and-lgpd-compliance remains intact because zero external network calls are added. -->

## Impact

- **New feature module**: `lib/features/growth/` (domain models and privacy-safe card builder, local PNG renderer and injectable share service, preview/customization bottom sheet, and card canvas widgets).
- **Shared config**: `lib/core/config/app_growth_config.dart` for configurable landing URL and UTM builder (reusing `AppLegalConfig.websiteUrl` as default base URL).
- **Existing screens touched**:
  - `lib/features/annual_summary/presentation/screens/annual_summary_screen.dart`
  - `lib/features/tax_readiness/presentation/screens/tax_readiness_audit_screen.dart`
  - `lib/features/settings/presentation/screens/settings_screen.dart`
- **Dependencies**: Zero new packages required — reuses existing `share_plus`, `path_provider`, `intl`, and Flutter `RenderRepaintBoundary` (`dart:ui`).
- **Non-goals (out of scope for V1)**: No backend referral tracking, no reward/coupon codes, no third-party analytics SDKs, and no modifications to existing PDF/CSV/ZIP dossier exports.
