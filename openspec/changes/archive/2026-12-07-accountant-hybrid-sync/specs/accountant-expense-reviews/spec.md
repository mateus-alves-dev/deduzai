# accountant-expense-reviews Specification

## Purpose

Enables accountants to attach review statuses, adjustment notes, and suggested categories to taxpayer expenses in real time through partitioned ownership, without ever creating write conflicts against taxpayer-owned expense data.

## ADDED Requirements

### Requirement: Partitioned ownership preventing write conflicts
Accountant review feedback SHALL reside exclusively in `users/{clientUid}/reviews/{expenseId}`, writable only by the client's `activeAccountantId` and readable by both the taxpayer and that active accountant, so taxpayer writes and accountant writes never target the same document.

#### Scenario: Taxpayer edits an expense concurrently with an accountant review
- **WHEN** a linked taxpayer updates an expense's amount or receipt while the accountant writes a review in `reviews/{expenseId}`
- **THEN** neither write overwrites or conflicts with the other's fields

#### Scenario: Taxpayer attempts to forge an approval review
- **WHEN** a taxpayer client attempts to write directly to `users/{clientUid}/reviews/{expenseId}`
- **THEN** backend security rules reject the write

### Requirement: Real-time display of accountant review status badges
While linked, the taxpayer app SHALL subscribe to or refresh `users/{clientUid}/reviews`, cache reviews locally, and render clear Brazilian Portuguese status badges (`"Aguardando revisão"`, `"Aprovado"`, `"Precisa de ajuste"`) on synced expense items.

#### Scenario: Accountant approves a synced expense in the web portal
- **WHEN** the active accountant sets `reviews/{expenseId}.status` to `approved`
- **THEN** the taxpayer's expense list and expense detail reflect the `"Aprovado"` status badge upon sync

### Requirement: Actionable adjustment guidance in expense detail
When an expense review has status `needs_fix`, the expense detail view SHALL prominently display the accountant's note (such as `"Foto do recibo cortada"` or `"Falta CNPJ"`) and any optional `suggestedCategory` so the taxpayer can fix the record directly.

#### Scenario: Taxpayer opens an expense flagged for adjustment
- **WHEN** the taxpayer opens an expense whose review status is `needs_fix` with a note and a `suggestedCategory`
- **THEN** the expense detail screen displays the accountant's message and highlights the suggested category with a one-tap option to apply it before saving

### Requirement: Review lifecycle on taxpayer edit and accountant unlink
When a taxpayer updates an expense whose review status is `needs_fix`, the app SHALL signal that the item is awaiting re-review until the accountant updates the review, and when unlinking from an accountant, remote review badges SHALL clear cleanly without altering any taxpayer expense or receipt.

#### Scenario: Taxpayer fixes a flagged expense and saves
- **WHEN** the taxpayer edits and saves an expense previously marked `needs_fix` (for example attaching a clearer receipt or adding a CNPJ)
- **THEN** the updated expense syncs to the cloud and displays `"Reenviado para revisão"` locally until the accountant emits a newer review timestamp

#### Scenario: Taxpayer unlinks their accountant
- **WHEN** the taxpayer disconnects the active accountant
- **THEN** cached accountant review badges are cleared from display while all taxpayer expenses and receipts remain intact
