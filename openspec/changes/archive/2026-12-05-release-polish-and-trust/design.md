# Design

## Context

See `proposal.md` for motivation. Specifically:
- `lib/features/notifications/data/notification_service.dart` line 109 currently contains `'Não esqueça remédios, consultas e terapia.'`. Under Receita Federal IRPF rules, over-the-counter or pharmacy-bought medicines are not deductible unless itemized in a hospital invoice.
- `lib/features/backup/data/backup_archive_service.dart` creates a standard unencrypted `.zip` archive. Adding password encryption is intentionally deferred to a post-launch change (`backup-encryption`), so V1 must clearly inform users before they share the archive.
- `pubspec.yaml` is currently `version: 0.1.0+1`.
- `.github/workflows/deploy_android.yml` automates Android Play Store internal-track deploys, while iOS release steps are not yet documented.

## Goals / Non-Goals

**Goals:**
- Eliminate misleading tax copy in reminders and verify tips copy accuracy.
- Set transparent user expectations about `.zip` backup security in V1.
- Establish `1.0.0` versioning and a repeatable release checklist covering Android and iOS.

**Non-Goals:**
- Implementing AES/ZIP password encryption in this change (deferred to a dedicated post-launch change).
- Setting up macOS CI runners with Fastlane/Match for automated App Store uploads (documented as a manual Xcode/TestFlight workflow for V1).

## Decisions

1. **Update monthly reminder body to `'Você registrou gastos dedutíveis este mês? Não esqueça consultas, exames e terapia.'`**
   - *Rationale*: Every listed example is unambiguously deductible under Brazilian IRPF Saúde rules with proper receipts.

2. **Place the unencrypted-archive notice directly on the Backup screen near `"Criar backup"`**
   - *Rationale*: Users see the warning right before triggering export, without adding an extra blocking modal on every backup.

3. **Document iOS release in `docs/RELEASE.md` rather than adding a macOS GitHub Actions workflow immediately**
   - *Rationale*: Signing both `Runner` and `ShareExtension` with App Groups on macOS CI requires Apple API keys, certificates, and Match/keychain secrets; documenting the exact Xcode Archive + TestFlight steps unblocks V1 launch immediately with zero CI cost.

## Risks / Trade-offs

- **Users sharing unencrypted backups over messaging apps** → Mitigated in V1 by prominent privacy guidance on the backup screen; full password encryption remains a clean follow-up change.
