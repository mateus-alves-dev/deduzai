# Tasks

## 1. Acquisition Configuration & UTM Link Builder

- [x] 1.1 Create `lib/core/config/app_growth_config.dart` with `ShareUtmMedium` (`card`, `invite`), deterministic `buildShareUrl(...)` anchored on `AppLegalConfig.websiteUrl`, and Portuguese share/invite copy builders, and verify unit tests in `test/core/config/app_growth_config_test.dart` pass for card (`utm_medium=card`, `utm_campaign=ir_<year>`) and invite (`utm_medium=invite`, `utm_campaign=invite_settings`) URLs.

## 2. Privacy-Safe Domain Models & Builder

- [x] 2.1 Create `lib/features/growth/domain/models/share_card_data.dart` (`ShareCardFormat` enum and Freezed `ShareCardData` model containing only non-PII milestone fields and optional `estimatedSavingsInCents` with `showEstimatedSavings` defaulting to `false`), run `dart run build_runner build --delete-conflicting-outputs`, and verify generated `.freezed.dart` compiles cleanly.
- [x] 2.2 Create `lib/features/growth/domain/share_card_data_builder.dart` to build `ShareCardData` from `AnnualSummary`, `TaxReadinessReport`, and optional `RefundSimulation` (clamping `organizedReceiptsCount >= 0` and only populating `estimatedSavingsInCents` when `estimatedRefundInCents > 0`), and verify unit tests in `test/features/growth/domain/share_card_data_builder_test.dart` confirm default privacy mode, opt-in eligibility, and zero leakage of CPF/CNPJ/gross income/dependents.

## 3. Local PNG Renderer & Native Share Service

- [x] 3.1 Create `lib/features/growth/data/share_card_renderer.dart` to capture a `RenderRepaintBoundary` at `pixelRatio: 3.0`, dispose `ui.Image` immediately, and write deterministic temporary PNG files (`deduzai_share_ir_<year>_<format>.png`) under `getTemporaryDirectory()`, and verify widget/unit tests in `test/features/growth/data/share_card_renderer_test.dart` confirm non-empty PNG output and error propagation on invalid boundary.
- [x] 3.2 Create `lib/features/growth/data/growth_share_service.dart` and Riverpod providers in `lib/features/growth/presentation/providers/growth_providers.dart` wrapping `SharePlus.instance.share` with `sharePositionOrigin` support and busy-state concurrency guard, and verify unit tests in `test/features/growth/data/growth_share_service_test.dart` confirm both card+caption sharing and direct invite sharing pass expected parameters and prevent concurrent triggers.

## 4. Shareable Card Canvas & Preview Bottom Sheet UI

- [x] 4.1 Create `lib/features/growth/presentation/widgets/share_card_canvas.dart` rendering the branded, theme-independent `1:1` (`360×360` logical) and `9:16` (`360×640` logical) card layouts with tabular figures, non-monetary milestones by default, and conditional estimated savings + legal disclaimer when opted in, and verify widget tests in `test/features/growth/presentation/widgets/share_card_canvas_test.dart` assert no overflow in both formats and proper disclaimer visibility.
- [x] 4.2 Create `lib/features/growth/presentation/widgets/share_summary_card_sheet.dart` with live `FittedBox` preview, `"Quadrado (1:1)"` / `"Stories (9:16)"` `SegmentedButton`, `"Mostrar economia estimada"` toggle (disabled with explanation when simulation is unavailable), `"Compartilhar cartão"` CTA, and error `SnackBar` handling, and verify widget tests in `test/features/growth/presentation/widgets/share_summary_card_sheet_test.dart` cover default privacy state, format switching, opt-in toggle behavior, and share failure feedback.

## 5. Contextual In-App Entry Points

- [x] 5.1 Wire the share-card action into `lib/features/annual_summary/presentation/screens/annual_summary_screen.dart` (visible on the Annual tab only when `!summary.isEmpty`) and verify widget tests confirm visibility on non-empty summaries and absence in empty state.
- [x] 5.2 Wire the `"Compartilhar conquista"` CTA into `lib/features/tax_readiness/presentation/screens/tax_readiness_audit_screen.dart` (visible when `report.totalExpenses > 0 && report.score >= 80`) and verify widget tests confirm conditional rendering and sheet launch.
- [x] 5.3 Add `"Indicar o DeduzAí"` to `lib/features/settings/presentation/screens/settings_screen.dart` invoking `GrowthShareService.shareInvite(...)` with `exportShareOrigin(context)` and verify widget tests confirm the tile is always visible and triggers native share with invite UTM URL.

## 6. Integration Verification

- [x] 6.1 Run `flutter analyze` and `flutter test` across the entire repository and verify zero analyzer warnings/errors and all existing and new tests pass.
