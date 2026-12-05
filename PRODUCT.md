# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Brazilian taxpayers (28–45+ years old, middle to upper income) who file the annual Brazilian Income Tax Return (*Imposto de Renda Pessoa Física — IRPF*, *modelo completo*):

- **Self-filers (*declarantes autônomos*):** File directly through Receita Federal's program/app without an accountant and want to maximize legitimate deductions with full proof on hand.
- **Accountant-assisted filers:** Organize deductible expenses and receipts throughout the year so they can hand off a clean, complete dossier to their accountant during declaration season (March–April).

## Product Purpose

Capture tax-deductible expenses at the exact moment they occur — via fast manual entry, camera OCR, or shared PDFs/images — so taxpayers never forget deductions or lose receipts over the fiscal year, and arrive at declaration season (March–April) with an audited, export-ready annual summary and receipt dossier.

## Positioning

Year-round, moment-of-expense capture dedicated specifically to Brazilian IRPF deductions — offline-first, privacy-respecting (LGPD-aligned), with local OCR, CNPJ/CNAE auto-categorization, Brazilian fiscal-year deduction caps, refund simulation, and tax-readiness auditing. Unlike general personal finance apps, every screen is built around maximizing legitimate IR deductions and surviving a *malha fina* audit.

## Operating Context

- **Capture moment:** Immediately after paying a doctor, dentist, therapist, pharmacy, school, pension, or alimony — often on the go, one-handed, with a paper receipt or digital PDF/NF-e in hand.
- **Review & declaration moment:** Monthly check-ins and intensive review in March–April (Brazilian fiscal year = calendar year), exporting PDF/CSV summaries or ZIP dossiers for self-filing or sending to an accountant.
- **Retention & compliance:** Receipts must remain legible and accessible for at least 5 years per Receita Federal rules; LGPD requires minimizing stored CPF and sensitive personal data.
- **Offline-first V1:** 100% local SQLite (Drift) storage, local receipt files, local biometric lock, and local encrypted/archive backup & restore. No backend or cloud sync in V1.

## Capabilities and Constraints

- **Core features:** Manual expense entry, OCR receipt scanning (ML Kit), PDF/image share intake, CNPJ/CNAE auto-categorization, receipt gallery & viewer (plus archived receipts), recurring expenses, dependents management, search with saved filter favorites, monthly & annual summaries, refund simulation, tax-readiness audit, PDF/CSV/dossier export, educational IR tips, smart business-day reminders, biometric lock, local backup/restore, and onboarding.
- **Deductible categories:** Saúde, Educação (annual cap R$ 3.561,50 configured as data, not hardcoded), Pensão alimentícia, Previdência privada (PGBL), Previdência social (INSS), Dependentes, Doações incentivadas, and Livro-Caixa.
- **Technical constraints:** Flutter 3 (Dart) targeting iOS and Android (`adaptive` platform conventions); Riverpod state management/DI; Drift local SQLite; GoRouter navigation; money stored as integer *centavos* (never floating-point); soft deletes via `deletedAt`.
- **Language convention:** All user-facing UI copy is in **Brazilian Portuguese** (`pt-BR`); code, commits, and technical docs are in English.

## Brand Commitments

- **Name:** DeduzAí.
- **Identity:** No incumbent visual direction is binding — open to a full visual redesign while preserving product truth, features, and Brazilian Portuguese copy clarity.

## Evidence on Hand

- Existing Flutter codebase (`lib/features/*`) with working implementations of all V1 flows and real Brazilian tax domain data (caps, brackets, CNAE mapping, IR tips).
- Product docs in `docs/PRD.md`, `docs/SDD.md`, `docs/PRD-SEARCH-ANALYTICS.md`, `docs/SDD-SEARCH-ANALYTICS.md`.
- Bundled font files in `assets/fonts/` (`Inter-Regular.ttf`, `Inter-SemiBold.ttf`, `Inter-Bold.ttf`).
- **Absences:** No external testimonials, press quotes, or customer benchmarks exist; do not fabricate any.

## Product Principles

1. **Speed at the moment of capture:** Logging a receipt or manual expense must take seconds with minimal friction, because habits fail when capture feels like bureaucracy.
2. **Audit-grade clarity:** Monetary totals, deduction caps, missing receipts, and category breakdowns must be immediately scannable and unambiguous — numbers use tabular figures and clear BRL formatting.
3. **Trust through privacy and permanence:** Local-first storage, biometric lock, backup visibility, and 5-year receipt organization should make the user feel their fiscal records are safe and under control.
4. **Native ergonomics on both platforms:** Respect iOS and Android interaction expectations where they differ, while keeping DeduzAí's identity unmistakable.
5. **Year-round calm, March–April readiness:** Frame everyday usage around effortless organization ("guardar comprovante"), not tax anxiety, while making declaration-season export and readiness checks effortless.
