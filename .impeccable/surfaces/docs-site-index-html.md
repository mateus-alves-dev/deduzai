---
version: 1
slug: "docs-site-index-html"
primary_target: "docs/site/index.html"
related_targets: []
---

# Surface Brief — DeduzAí Landing Page (`docs/site/index.html`)

- **Scope:** Public static landing page (`docs/site/index.html`), zero-dependency HTML/CSS/JS served via GitHub Pages alongside `privacy.html` and `support.html`.
- **Visitor Mode:** Persuade.
- **Audience & Job:** Brazilian IRPF taxpayers (self-filers and accountant-assisted filers) evaluating whether DeduzAí is trustworthy, local-first, and practical enough to download on iOS or Android and use year-round.
- **Primary Action:** Download DeduzAí via App Store or Google Play (using ready-to-replace placeholder store links clearly marked for production swap), with secondary access to `privacy.html` and `support.html`.
- **Proof & Constraints:** Realistic synthetic "Extrato Moderno" ledger data (clearly labeled as illustrative), real Brazilian IRPF deduction rules and caps (Saúde sem limite, Educação R$ 3.561,50, PGBL 12%, etc.), transparent local-only LGPD & optional BrasilAPI CNPJ network architecture, zero fabricated testimonials or ratings, zero external build tools or runtime CDN dependencies, first-class Light and Dark modes (`prefers-color-scheme`).
- **Approved Comp:** `.impeccable/mocks/decision/linha-ano-fiscal.png`

## Direction contract

- **THESIS:** The landing page mirrors the real Brazilian IRPF fiscal year (capture at the moment of expense → monthly tracking → March–April declaration readiness), refusing generic fintech marketing cards and hero-metric fluff.
- **OWN-WORLD:** DeduzAí — Extrato Moderno: full-bleed deep slate-navy (`#0F1D2E`) fiscal statement header anchoring totals and receipt coverage, petrol-teal (`#0B6E75` / `#2DD4BF`) reserved strictly for primary actions and active controls, cool porcelain (`#F6F8FA`) / obsidian (`#0B121B`) ground, crisp white/dark 1px hairline-bordered grouped ledger containers (`#FFFFFF` / `#121C29`, `14px` radius), semantic `Recibo OK` green and `Sem recibo` amber badges, and Inter with strict tabular numerals (`tnum`).
- **STORY:** Within seconds the visitor understands that DeduzAí captures deductible IRPF expenses and receipts locally on their phone all year, trusts its 100% local LGPD privacy (zero cloud, optional BrasilAPI CNPJ lookup), and clicks to download on App Store or Google Play (or inspects Privacy / Support).
- **FIRST VIEWPORT:** Full-bleed deep slate-navy fiscal band at top with `DeduzAí` wordmark on left and `Início · Privacidade · Suporte` + `IRPF 2026` pill on right; inside the band, left column holds `"Chegue em março com o IR pronto — recibo por recibo"`, concise subcopy, and petrol-teal `"Baixar na App Store"` + outlined `"Baixar no Google Play"` buttons, while right column holds the live-looking annual statement summary card (`Total dedutível acumulado — R$ 14.820,50`, `18 de 20 comprovantes · 90%` progress bar). Immediately below on porcelain ground sits the three-stage `"Linha do Ano Fiscal"` strip (`No momento do gasto → Ao longo do ano → Em março e abril`), the grouped hairline-bordered `"DEZEMBRO 2026"` ledger preview (`Clínica São Lucas`, `Colégio Bandeirantes`, `Dra. Camila Ferreira`), and the 100% local LGPD footer strip.
- **FORM:** Linha do Ano Fiscal — candidate #3 on the grounded list (dealt lead of indices 3, 2, 4), `seed:ac68a0072186db1f`.
- **FINISH:** unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
