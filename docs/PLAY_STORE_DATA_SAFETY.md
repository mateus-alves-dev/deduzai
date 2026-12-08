# DeduzAí — Google Play Data Safety & Store Privacy Parity

This document records the authoritative **Google Play Console — Data Safety**
declarations for **DeduzAí** (`br.com.skillo.deduzai`) in hybrid mode
(`accountant-hybrid-sync`), aligned 1:1 with `ios/Runner/PrivacyInfo.xcprivacy`,
`lib/features/settings/presentation/screens/privacy_policy_screen.dart`,
`docs/site/privacy.html`, and `docs/site/support.html`.

---

## 1. Runtime Collection Model (Conditional Hybrid Architecture)

- **Default Organic Offline Mode:** Users who do not link an accountant
  operate **100% offline locally** on-device (Drift SQLite + app document
  storage) with **zero** cloud account creation, **zero** Firebase calls, and
  **zero** cloud data collection.
  - The only optional external network request in offline mode is a public
    HTTPS lookup to `https://brasilapi.com.br/api/cnpj/v1/<cnpj>` transmitting
    exclusively the 14-digit provider CNPJ (no user identity, CPF, receipt,
    amount, or dependent data).
- **Optional Accountant-Linked Cloud Sync Mode:** Cloud collection and sync are
  activated **only** when the taxpayer chooses to link an accountant via invite
  code or QR code (`Configurações > Meu Contador` or onboarding Step 1),
  authenticates (Google Sign-In, Sign in with Apple on iOS, or Email), and
  accepts explicit LGPD sensitive-data consent (`"Concordar e conectar"`).
- **Region Pinning:** All cloud authentication, Firestore documents, Cloud
  Storage receipt binaries, and Cloud Functions are pinned to
  **`southamerica-east1` (São Paulo, Brazil)**.
- **Local-Only Exclusions:** `filter_favorites`, CNPJ enrichment preferences,
  biometric lock settings, and notification schedules remain strictly local on
  device even when linked.

---

## 2. High-Level Play Console Data Safety Answers

| Question | Answer | Notes |
| --- | --- | --- |
| Does your app collect or share any of the required user data types? | **Yes** (Collected conditionally) | Collection occurs **only** if the user opts into accountant linking (`Meu Contador`). Unlinked users transmit zero personal data. |
| Is all of the user data collected by your app encrypted in transit? | **Yes** | All Firebase traffic (`southamerica-east1`) and optional BrasilAPI CNPJ lookups use HTTPS/TLS. |
| Do you provide a way for users to request that their data is deleted? | **Yes** (In-app + Web Guide) | In-app: `Configurações > Dados > Excluir conta na nuvem` (and inside `Meu Contador`, with two-step confirmation & recent-login verification). Web delete-account guide URL: `https://deduzai.app/support.html#exclusao-conta-nuvem` (also reachable via `suporte@deduzai.app`). |
| Does your app share user data with third parties (ads, analytics, brokers)? | **No** | Zero ad SDKs, zero analytics/crash telemetry, zero data brokers, `NSPrivacyTracking = false`. Synced records are accessible **solely** to the taxpayer's explicitly chosen active accountant (`activeAccountantId`), who acts as LGPD **Controlador** while DeduzAí acts as **Operador**. |
| Can the user revoke accountant access without losing local data? | **Yes** | `Configurações > Meu Contador > Desconectar contador` immediately clears `activeAccountantId` in the cloud and stops sync while preserving 100% of local data offline. |
| What happens when using `Apagar todos os dados` while linked? | **Explicit choice** | Prompts the linked user either to erase cloud account + local data together or wipe local storage after disconnecting/signing out. |

---

## 3. Data Types Collected (Only When Linked to an Accountant) & Apple Parity

Every data type below is **optional** (required only for the optional
accountant-sync feature), **collected exclusively for App Functionality**, **not
used for tracking or advertising**, and matches `ios/Runner/PrivacyInfo.xcprivacy`:

| Play Data Safety Category | Play Data Type | App Data Synced (When Linked) | Apple `PrivacyInfo.xcprivacy` Equivalent |
| --- | --- | --- | --- |
| **Personal info** | **Email address** | Taxpayer sign-in email (Google / Apple / Email) | `NSPrivacyCollectedDataTypeEmailAddress` (`Linked: true`, `Tracking: false`, `Purpose: AppFunctionality`) |
| **Personal info** | **User IDs** | Firebase Auth UID (`clientUid`) & active accountant link (`activeAccountantId`) | `NSPrivacyCollectedDataTypeUserID` (`Linked: true`, `Tracking: false`, `Purpose: AppFunctionality`) |
| **Financial info** | **Other financial info** | Deductible expenses (amounts, dates, categories, provider CNPJs), gross income / tax profile, monthly check-ins | `NSPrivacyCollectedDataTypeOtherFinancialInfo` (`Linked: true`, `Tracking: false`, `Purpose: AppFunctionality`) |
| **Photos and videos** | **Photos** | Receipt image attachments (`image/*`, `<= 10 MB`) uploaded for accountant review | `NSPrivacyCollectedDataTypePhotosorVideos` (`Linked: true`, `Tracking: false`, `Purpose: AppFunctionality`) |
| **Files and docs / App activity** | **Files and docs / Other user-generated content** | Receipt PDFs (`application/pdf`, `<= 20 MB`), registered dependents, and review collaboration state | `NSPrivacyCollectedDataTypeOtherUserContent` (`Linked: true`, `Tracking: false`, `Purpose: AppFunctionality`) |

> **LGPD Sensitive Health Data Note:** Medical, dental, and psychological
> receipts uploaded in linked mode constitute sensitive personal health data
> under **LGPD (Lei nº 13.709/2018, Art. 5º, II e Art. 11)**. Uploading is
> gated behind explicit affirmative consent (`"Concordar e conectar"`) in
> Brazilian Portuguese before any sync occurs.

---

## 4. Store Policy & B2B Compliance Notes

- **B2B Reader Model (Apple & Google Play Billing Policies):** Accountant
  subscriptions are managed solely on the companion web portal. Mobile iOS and
  Android apps contain **zero** external payment URLs (`stripe`, `asaas`,
  `mercadopago`, `pagarme`, `checkout`), **zero** subscription pricing tables,
  and **zero** upgrade or purchase CTAs.
- **Sign in with Apple Parity (iOS):** Sign in with Apple is offered with equal
  visual prominence alongside Google Sign-In and Email authentication whenever
  taxpayer cloud authentication is shown on iOS.
- **Public Store URLs (`docs/site/`):**
  - **Privacy Policy URL:** `https://deduzai.app/privacy.html` (`docs/site/privacy.html`)
  - **Support & Account Deletion URL:** `https://deduzai.app/support.html#exclusao-conta-nuvem` (`docs/site/support.html`)
  - **Contact / DPO Email:** `suporte@deduzai.app`
