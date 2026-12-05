# DeduzAí — Public Legal & Support Site (`docs/site/`)

Static, zero-dependency Brazilian Portuguese HTML pages providing the public HTTPS **Privacy Policy** and **Support / FAQ** URLs required by Google Play Store and Apple App Store Connect.

## Files

- `index.html` — Informational landing page linking to Privacy Policy and Support.
- `privacy.html` — Public Privacy Policy (LGPD), kept synchronized with `lib/features/settings/presentation/screens/privacy_policy_screen.dart`.
- `support.html` — Public Support & FAQ page with contact email.

## Before Store Submission

Replace the placeholder contact email (`suporte@deduzai.app`) and placeholder URLs (`https://deduzai.app/...`) in:

1. `lib/core/config/app_legal_config.dart`
2. `docs/site/index.html`, `docs/site/privacy.html`, `docs/site/support.html`

## Publishing via GitHub Pages

### Option A — Deploy from branch (`docs/site/`)

If publishing with a GitHub Actions Pages workflow (recommended so `docs/site/` serves at the site root):

1. In GitHub, open **Settings > Pages > Build and deployment** and set **Source** to **GitHub Actions**.
2. Add a workflow that uploads `docs/site` with `actions/upload-pages-artifact` and deploys via `actions/deploy-pages` on pushes to `main`.
3. Confirm the published HTTPS URLs load without authentication:
   - Privacy Policy URL: `https://<org-or-user>.github.io/<repo>/privacy.html`
   - Support URL: `https://<org-or-user>.github.io/<repo>/support.html`

### Option B — Custom Domain

1. Place a `CNAME` file containing your domain (e.g., `deduzai.app`) inside `docs/site/` (or configure it in **Settings > Pages > Custom domain**).
2. Point your DNS (`CNAME` or `A`/`AAAA` records) to GitHub Pages and enable **Enforce HTTPS**.
3. Update `AppLegalConfig.privacyPolicyUrl`, `AppLegalConfig.supportUrl`, and `AppLegalConfig.websiteUrl` to match.

## Store Form Mapping

### Store Listing URLs

| Store | Field | Target Page |
| --- | --- | --- |
| Apple App Store Connect | Privacy Policy URL | `privacy.html` |
| Apple App Store Connect | Support URL | `support.html` |
| Google Play Console | Privacy Policy URL | `privacy.html` |

### Google Play — *Data Safety* Form

| Question | Recommended Answer | Rationale (App Runtime Behavior) |
| --- | --- | --- |
| Does your app collect or share any of the required user data types? | **No** | All expenses, receipts (images & PDFs), dependents, recurring rules, preferences, and local backups stay exclusively on-device in SQLite and app storage. No backend, analytics, crash telemetry, or ad SDKs exist. |
| External network calls | Disclosed in Privacy Policy (`brasilapi.com.br`) | The optional CNPJ lookup sends **only** the 14-digit public provider CNPJ over HTTPS to BrasilAPI (`https://brasilapi.com.br/api/cnpj/v1/<cnpj>`). No user identity, CPF, amounts, descriptions, dependents, or receipt files are transmitted, and nothing is stored by the developer. |
| Encryption in transit | **Yes (HTTPS)** | BrasilAPI CNPJ enrichment exclusively uses `https://`. |
| Data deletion mechanism | In-app deletion available | Users can permanently erase all local data via **Configurações > Dados > Apagar todos os dados** (two-step confirmation) or by uninstalling the app. |

### Apple App Store Connect — *App Privacy* Nutrition Label

| Question | Recommended Answer | Rationale (App Runtime Behavior) |
| --- | --- | --- |
| Do you or your third-party partners collect data from this app? | **No, we do not collect data from this app** (*Data Not Collected*) | User financial data, receipts, dependents, and settings never leave the device unless the user explicitly exports/shares a local backup or report. |
| Optional BrasilAPI CNPJ lookup | Not personal user data / not linked to identity | Only the 14-digit public business CNPJ is sent over HTTPS to `brasilapi.com.br` on demand; no personal identifiers, device IDs, or receipt content are sent, and no tracking occurs. |
| Tracking across apps and websites (ATT) | **No** | Zero tracking, advertising, or third-party analytics SDKs. |
