# Design

## Context

See `proposal.md` for product motivation and scope. DeduzAí is a Flutter 3 (Dart) offline-first application using Feature-first Clean Architecture, Riverpod for DI/state management, Freezed for immutable domain models, Drift for local SQLite storage, and `share_plus` (^12.0.1) for native sharing.

Relevant existing building blocks:
- `lib/core/config/app_legal_config.dart` centralizes configurable public URLs (`AppLegalConfig.websiteUrl = 'https://deduzai.app'`).
- `lib/features/annual_summary/presentation/providers/annual_summary_provider.dart` provides `annualSummaryProvider(year)` and `grossAnnualIncomeProvider(year)`.
- `lib/features/annual_summary/domain/refund_simulation_service.dart` computes `RefundSimulation` (`estimatedRefundInCents`).
- `lib/features/tax_readiness/presentation/providers/tax_readiness_providers.dart` provides `taxReadinessAuditProvider(year)` returning `TaxReadinessReport` (`score`, `totalExpenses`, `missingReceipts`, `isReady`).
- `lib/features/annual_summary/presentation/providers/export_controller.dart` already demonstrates safe `SharePlus.instance.share(ShareParams(...))` usage with `exportShareOrigin(context)` for iPad popover anchoring.

## Goals / Non-Goals

**Goals:**
- Keep the entire acquisition flow 100% offline-first with zero new `pubspec.yaml` dependencies and zero external network calls.
- Enforce LGPD privacy structurally at the domain model level: `ShareCardData` simply does not have fields for CPF, CNPJ, gross income, dependents, provider names, or expense lists.
- Produce crisp, social-media-ready PNG cards (`1080×1080` for `1:1` and `1080×1920` for `9:16`) that render consistently regardless of the user's current light/dark app theme.
- Make every layer (UTM config, domain builder, PNG renderer, share service, and UI sheet) cleanly unit- and widget-testable via Riverpod provider overrides.

**Non-Goals:**
- No backend referral attribution, deep-link routing, or reward tracking.
- No changes to `PrivacyPolicyScreen` network disclosures (no new network calls are introduced).
- No changes to existing PDF/CSV/ZIP export services or `ExportController`.

## Decisions

### 1. Local PNG rendering via Flutter `RepaintBoundary` (`dart:ui`) instead of `pdf` rasterization
- **Decision**: Render a dedicated off-screen or preview `ShareCardCanvas` widget wrapped in a `RepaintBoundary`, capture it with `boundary.toImage(pixelRatio: 3.0)` (at logical `360×360` for `1:1` → `1080×1080` px, and `360×640` for `9:16` → `1080×1920` px), encode to PNG bytes, and write to `getTemporaryDirectory()/deduzai_share_ir_<year>_<format>.png`.
- **Rationale**: `RepaintBoundary` guarantees pixel-accurate WYSIWYG parity between the live preview and the shared image, supports DeduzAí's bundled `Inter` font and rich gradients/icons natively, and requires zero additional dependencies.
- **Alternative considered**: Rendering via the `pdf` package and rasterizing with `pdfrx`. Rejected because it duplicates layout code between Flutter preview widgets and PDF widgets and adds unnecessary rasterization latency.

### 2. Dedicated brand palette for the shareable card (theme-independent)
- **Decision**: Render the shareable card with a fixed high-contrast brand visual treatment (using DeduzAí's primary brand surface and tabular numeric typography) rather than inheriting raw light/dark scaffold colors.
- **Rationale**: Shared cards appear on WhatsApp, Instagram Stories, and Telegram against varying viewer backgrounds. A self-contained, high-contrast brand card looks polished and recognizable regardless of whether the sender uses light or dark mode.

### 3. Structural privacy enforcement via `ShareCardData` and `ShareCardDataBuilder`
- **Decision**: Introduce a pure Dart `ShareCardDataBuilder` in `lib/features/growth/domain/` that takes `AnnualSummary`, `TaxReadinessReport`, and optional `RefundSimulation`, and outputs an immutable `ShareCardData` containing only:
  - `fiscalYear` (`int`)
  - `readinessScore` (`int`, 0–100)
  - `organizedReceiptsCount` (`int`, derived as expenses with accessible receipts = `totalExpenses - missingReceipts.length`, clamped ≥ 0)
  - `activeCategoriesCount` (`int`, `summary.categories.length`)
  - `estimatedSavingsInCents` (`int?`, populated only when `simulation.estimatedRefundInCents > 0`)
  - `showEstimatedSavings` (`bool`, defaults to `false`)
  - `format` (`ShareCardFormat`: `square` | `stories`)
- **Rationale**: By excluding PII/fiscal fields from the model itself, privacy leaks are structurally impossible even if UI layouts evolve later.

### 4. Centralized `AppGrowthConfig` with single cross-platform landing URL + UTM builder
- **Decision**: Create `lib/core/config/app_growth_config.dart` referencing `AppLegalConfig.websiteUrl` (`https://deduzai.app`) as the base URL, with a pure `buildShareUrl({required ShareUtmMedium medium, required String campaign})` helper using `Uri.replace(queryParameters: ...)`.
- **Rationale**: A single web landing URL works for both iOS and Android recipients in WhatsApp groups (where the sender's OS does not match every recipient's OS), while UTM parameters allow zero-SDK attribution on web analytics if enabled on the static landing page later.
- **Alternative considered**: Hardcoding separate Apple App Store and Google Play URLs. Rejected because sharing two links clutters WhatsApp messages and store IDs may still change before launch.

### 5. Module layout and injectable sharing
```
lib/core/config/
└── app_growth_config.dart

lib/features/growth/
├── domain/
│   ├── models/
│   │   └── share_card_data.dart          # Freezed model + ShareCardFormat enum
│   └── share_card_data_builder.dart      # Pure Dart privacy-safe builder
├── data/
│   ├── share_card_renderer.dart          # RepaintBoundary -> temp PNG File
│   └── growth_share_service.dart         # Injectable wrapper around SharePlus.instance.share
└── presentation/
    ├── providers/
    │   └── growth_providers.dart         # Riverpod providers + share controller state
    └── widgets/
        ├── share_card_canvas.dart        # 1:1 and 9:16 branded card widget
        └── share_summary_card_sheet.dart # Preview, format selector, privacy toggle, share CTA
```
- **Rationale**: Matches DeduzAí's Feature-first Clean Architecture (`domain` → `data` → `presentation`) and mirrors `diagnosticFileSharerProvider` / `ExportController` testability patterns.

### 6. Entry point integration
- **`AnnualSummaryScreen`**: Add a subtle `"Compartilhar"` icon button in `DeduzaiAppBar.actions` (next to `ExportIconButton`) when `_activeTab == 0 && exportSummary != null && !exportSummary.isEmpty`.
- **`TaxReadinessAuditScreen`**: Render a tonal `"Compartilhar conquista"` button inside `_ScoreHeaderCard` when `report.totalExpenses > 0 && report.score >= 80`.
- **`SettingsScreen`**: Add a `"Compartilhar"` section (or tile under `"Suporte"`) with `"Indicar o DeduzAí"` that directly invokes `GrowthShareService.shareInvite(...)` with `exportShareOrigin(context)`.

## Risks / Trade-offs

- **[Risk] Large `RepaintBoundary` capture at `pixelRatio: 3.0` on low-RAM Android devices** → **Mitigation**: Keep logical canvas dimensions fixed at `360×360` (`1080×1080` px) and `360×640` (`1080×1920` px) using `FittedBox` for on-screen preview, dispose `ui.Image` immediately after `toByteData(format: ImageByteFormat.png)`, and guard against concurrent taps with a busy state.
- **[Risk] Stale temporary PNG files accumulating in cache** → **Mitigation**: Write to a deterministic filename per `(fiscalYear, format)` inside `getTemporaryDirectory()` so repeated shares overwrite the same temp file rather than creating unbounded files.
- **[Risk] User misunderstanding estimated savings as guaranteed Receita Federal refund** → **Mitigation**: Default `showEstimatedSavings` to `false` and render an explicit disclaimer (`"Estimativa — não substitui o programa oficial da Receita Federal"`) directly on the card whenever monetary opt-in is enabled.
- **[Risk] `RepaintBoundary` not yet painted when user taps share immediately** → **Mitigation**: Await `WidgetsBinding.instance.endOfFrame` before calling `toImage` and catch any rendering error cleanly with a `SnackBar`.
