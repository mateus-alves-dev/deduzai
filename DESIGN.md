---
name: DeduzAí — Extrato Moderno
description: Calm Brazilian digital-statement visual system dedicated to year-round IRPF deduction tracking and audit readiness.
colors:
  petrol-teal: "#0B6E75"
  petrol-teal-dark: "#08545A"
  petrol-teal-bright: "#2DD4BF"
  petrol-container-light: "#E6F4F5"
  petrol-container-dark: "#103A3F"
  slate-navy-hero: "#0F1D2E"
  slate-navy-hero-dark: "#152436"
  porcelain-ground: "#F6F8FA"
  ledger-surface-light: "#FFFFFF"
  ledger-border-light: "#E2E8F0"
  ledger-divider-light: "#EEF2F6"
  ink-primary-light: "#0F1D2E"
  ink-secondary-light: "#526477"
  obsidian-ground-dark: "#0B121B"
  ledger-surface-dark: "#121C29"
  ledger-border-dark: "#223042"
  ledger-divider-dark: "#1C2939"
  ink-primary-dark: "#F1F5F9"
  ink-secondary-dark: "#94A3B8"
  verification-green: "#15803D"
  verification-green-bg: "#ECFDF5"
  pending-amber: "#B45309"
  pending-amber-bg: "#FEF3C7"
  alert-red: "#DC2626"
  alert-red-bg: "#FEF2F2"
typography:
  amount-display:
    fontFamily: "Inter, -apple-system, Roboto, sans-serif"
    fontSize: "32px"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-0.02em"
    fontFeature: "tnum"
  headline-large:
    fontFamily: "Inter, -apple-system, Roboto, sans-serif"
    fontSize: "30px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.02em"
  title-large:
    fontFamily: "Inter, -apple-system, Roboto, sans-serif"
    fontSize: "20px"
    fontWeight: 600
    lineHeight: 1.28
    letterSpacing: "-0.015em"
  title-medium:
    fontFamily: "Inter, -apple-system, Roboto, sans-serif"
    fontSize: "15px"
    fontWeight: 600
    lineHeight: 1.4
    letterSpacing: "-0.006em"
  body-medium:
    fontFamily: "Inter, -apple-system, Roboto, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.43
  label-medium:
    fontFamily: "Inter, -apple-system, Roboto, sans-serif"
    fontSize: "12px"
    fontWeight: 600
    lineHeight: 1.33
rounded:
  badge: "5px"
  chip: "10px"
  control: "12px"
  ledger: "14px"
  hero-card: "16px"
  sheet: "20px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "16px"
  lg: "24px"
  xl: "32px"
  xxl: "48px"
components:
  button-primary:
    backgroundColor: "{colors.petrol-teal}"
    textColor: "{colors.ledger-surface-light}"
    rounded: "{rounded.control}"
    height: "48px"
  button-secondary:
    backgroundColor: "{colors.ledger-surface-light}"
    textColor: "{colors.ink-primary-light}"
    rounded: "{rounded.control}"
    height: "48px"
  ledger-container:
    backgroundColor: "{colors.ledger-surface-light}"
    rounded: "{rounded.ledger}"
  fiscal-hero:
    backgroundColor: "{colors.slate-navy-hero}"
    textColor: "{colors.ledger-surface-light}"
    padding: "16px 16px 20px"
  badge-verified:
    backgroundColor: "{colors.verification-green-bg}"
    textColor: "{colors.verification-green}"
    rounded: "{rounded.badge}"
    padding: "2px 6px"
  badge-pending:
    backgroundColor: "{colors.pending-amber-bg}"
    textColor: "{colors.pending-amber}"
    rounded: "{rounded.badge}"
    padding: "2px 6px"
---

# Design System: DeduzAí — Extrato Moderno

## Overview

**Creative North Star: "Extrato Moderno"**

DeduzAí translates the calm precision of a modern Brazilian digital bank statement into an everyday workspace built specifically for *Imposto de Renda Pessoa Física (IRPF)* deductions. Rather than mimicking generic green personal-finance trackers or heavy accounting spreadsheets, every screen balances high-contrast tabular financial legibility with instant receipt-readiness visibility.

The system pairs cool porcelain grounds and hairline-bordered white ledger containers with a deep slate-navy fiscal header that anchors totals and audit readiness. Interactive emphasis belongs exclusively to petrol-teal, while verification badges (`Recibo OK` / `Sem recibo`) communicate audit status at a glance in both light and dark appearances.

**Key Characteristics:**
- Deep slate-navy fiscal headers anchoring annual totals and live receipt-coverage bars
- Grouped single-container monthly ledgers separated by crisp 1px hairline dividers
- Strict tabular numerals (`tnum`) across every BRL amount, subtotal, cap, and percentage
- Adaptive iOS and Android bottom navigation without notched Material 2 FAB overlays
- First-class Dark Mode tuned for obsidian-slate readability rather than color inversion

## Colors

The palette is restrained and semantic: deep slate-navy anchors fiscal summaries, petrol-teal drives primary actions, cool porcelain and obsidian-slate frame working surfaces, and high-contrast semantic pills signal receipt verification and deduction caps.

### Primary
- **Petrol Teal** (`petrol-teal`): Primary interactive actions (`Fotografar recibo`, primary CTAs, active tabs, focused input borders). Lifts to **Bright Petrol Teal** (`petrol-teal-bright`) on dark surfaces to preserve contrast.
- **Petrol Container** (`petrol-container-light` / `petrol-container-dark`): Subtle tinted containers for Android navigation bar active indicators, tonal buttons, and empty-state icon wells.

### Secondary
- **Slate Navy Hero** (`slate-navy-hero` / `slate-navy-hero-dark`): Signature fiscal anchor surface for the Home header (`Gastos`), Annual Summary hero (`Resumo`), and Onboarding welcome card.

### Tertiary
- **Verification Green** (`verification-green` on `verification-green-bg`): Attached-receipt confirmation (`Recibo OK`) and tax-readiness passing states.
- **Pending Amber** (`pending-amber` on `pending-amber-bg`): Missing-receipt warnings (`Sem recibo`) and near-cap or attention-needed readiness states.
- **Alert Red** (`alert-red` on `alert-red-bg`): Exceeded deduction caps, destructive actions, and validation errors.

### Neutral
- **Porcelain Ground** (`porcelain-ground`) / **Obsidian Ground** (`obsidian-ground-dark`): Default scaffold canvas behind grouped ledger containers.
- **Ledger Surface** (`ledger-surface-light` / `ledger-surface-dark`): Crisp flat surface for grouped expense lists, summary cards, inputs, and bars.
- **Hairline Borders & Dividers** (`ledger-border-*`, `ledger-divider-*`): 1px structural boundaries replacing drop shadows.
- **Primary & Secondary Ink** (`ink-primary-*`, `ink-secondary-*`): High-contrast slate typography for titles, metadata, and month section headers.

### Named Rules
**The One-Accent Action Rule.** Reserve Petrol Teal for interactive controls, active navigation, and focused fields; never paint decorative backgrounds or passive status badges with the primary tint.

**The Semantic Status Rule.** Receipt verification (`Recibo OK` / `Sem recibo`) and readiness scores always read from `DeduzaiThemeExtension` semantic badge pairs so light and dark contrast stays ≥4.5:1.

## Typography

**Display & UI Font:** `Inter` (bundled in `assets/fonts/`, falling back to platform sans)
**Body Font:** `Inter` (bundled)

**Character:** Clean geometric-humanist sans-serif tuned for Brazilian Portuguese diacritics and dense financial scanning, anchored by strict tabular numerals (`FontFeature.tabularFigures()`) on every monetary figure and count.

### Hierarchy
- **Amount Display** (`amount-display`): Bold 32px with tight tracking (`-0.02em`) and tabular figures for annual deductible totals in fiscal hero headers.
- **Headline Large** (`headline-large`): Bold 30px for onboarding and major empty/audit statements.
- **Title Large** (`title-large`): SemiBold 20px for screen titles and prominent section heads.
- **Title Medium** (`title-medium`): SemiBold 15px for ledger vendor titles, card headings, and app bar titles.
- **Body Medium** (`body-medium`): Regular 14px for descriptions, tips copy, and form inputs.
- **Label Medium** (`label-medium`): SemiBold 12px for uppercase month headers (`DEZEMBRO 2026`), tab labels, and receipt badges (11px inside compact inline badges).

### Named Rules
**The Tabular Money Rule.** Every `R$` currency value, fiscal year, count, and percentage must apply `AppTextStyles.tabularFeatures` so columns and totals align vertically without jitter.

## Layout

DeduzAí uses a mobile-first single-column scroll rhythm with `16px` horizontal page gutters (`AppSpacing.md`). Sections maintain more breathing room above a heading (`18px`) than below it (`8px`). On `Gastos`, the deep slate-navy fiscal hero bleeds edge-to-edge behind the status bar (`SafeArea(bottom: false)`), followed immediately by an asymmetric two-button quick-capture row (`14:10` flex split favoring `Fotografar recibo` over `Manual`) and grouped monthly ledger containers.

## Elevation & Depth

This system is **flat by default**. Depth and hierarchy are communicated through surface contrast (porcelain ground vs. crisp white ledger containers vs. deep slate-navy fiscal hero) and 1px hairline borders (`ledger-border-*`), with `elevation: 0` and `surfaceTintColor: Colors.transparent` across cards, app bars, and navigation bars.

### Named Rules
**The Hairline Over Shadow Rule.** Never add drop shadows to resting cards or list tiles; separate surfaces with 1px hairline borders and tonal ground contrast.

## Shapes

Corners follow a disciplined, functional progression: compact verification badges use crisp `5px` corners (`rounded.badge`), chips and segmented controls use `10px` (`rounded.chip`), buttons and inputs use `12px` (`rounded.control`), grouped ledger containers and cards use `14px` (`rounded.ledger`), fiscal hero cards use `16px` (`rounded.hero-card`), modal bottom sheets use `20px` top corners (`rounded.sheet`), and year selectors/progress tracks use full pills (`999px`).

## Components

### Buttons
- **Shape:** Gently rounded rectangle (`12px` radius), minimum `48px` height for comfortable touch ergonomics.
- **Primary (`FilledButton`):** Petrol Teal fill (`#0B6E75` light / `#2DD4BF` dark) with high-contrast foreground (`#FFFFFF` light / `#042F2E` dark) and zero elevation.
- **Secondary (`OutlinedButton`):** Ledger surface fill with 1px hairline border (`ledger-border-*`) and primary ink label.

### Cards / Containers
- **Corner Style:** `14px` radius (`rounded.ledger`) for cards and grouped monthly ledgers; `16px` for `HeroSummaryHeader`.
- **Background:** Flat `ledger-surface-*` with `elevation: 0`.
- **Border:** Full 1px hairline border (`ledger-border-*`). Never place a thick colored bar down one side of a rounded card.
- **Internal Padding:** `14px` horizontal / `13px` vertical on ledger rows; `16px` on summary and settings cards.

### Inputs / Fields
- **Style:** Filled `ledger-surface-*` background, `12px` radius, 1px `ledger-border-*` resting stroke, `14px` internal padding.
- **Focus:** `1.5px` Petrol Teal stroke.
- **Error:** 1px Alert Red stroke with Brazilian Portuguese recovery guidance.

### Navigation
- **Adaptive Bottom Bar (`CustomBottomBar`):** Four top-level destinations (`Gastos`, `Resumo`, `Dicas`, `Config`) with a 1px top hairline divider and no notched FAB. Renders clean 58pt hairline-bordered tab items on iOS/macOS and a Material 3 `NavigationBar` (68dp, tinted indicator pill) on Android.
- **Top App Bar (`DeduzaiAppBar`):** Flat `ledger-surface-*` bar with 1px bottom hairline divider (`ledger-border-*`) and SemiBold 18px title.

### Fiscal Hero & Verification Ledger (Signature Component)
- **Fiscal Hero (`_FiscalHeroHeader`, `HeroSummaryHeader`):** Deep slate-navy container displaying the annual deductible total in 32px tabular numerals and an embedded translucent progress card (`Comprovantes anexados`) linking directly to `/summary/audit`.
- **Grouped Ledger Row (`ExpenseListTile`):** Flat row inside a rounded hairline container with a `10px` category dot, vendor title, `Categoria · dd mmm` metadata, inline tappable `Recibo OK` / `Sem recibo` badge, and right-aligned tabular BRL amount.

## Do's and Don'ts

### Do:
- **Do** read semantic surface, border, hero, and badge colors from `context.deduzaiColors` (`DeduzaiThemeExtension`) so Light and Dark modes stay balanced.
- **Do** apply `AppTextStyles.tabularFeatures` to every currency value, year, count, and percentage.
- **Do** group related list rows inside one hairline-bordered container separated by 1px `ledgerDivider` rules instead of stacking individual cards.
- **Do** keep primary capture actions (`Fotografar recibo` and `Manual`) directly accessible in the work area without obstructing the bottom navigation bar.

### Don't:
- **Don't** place a 4px colored accent bar down the left side of a rounded card or tile — use a leading 10px category dot or 34×34px tinted icon badge instead.
- **Don't** reintroduce a notched `BottomAppBar` or floating center FAB that conflicts with iOS tab bar conventions.
- **Don't** hardcode raw light-only hex colors (`Colors.green`, `Colors.black26`) in feature widgets; use semantic theme tokens.
- **Don't** use `DateFormat(..., 'pt_BR')` inside isolated reusable tiles without safe fallback, so widget rendering stays resilient across environments.
