# Spec Delta

## ADDED Requirements

### Requirement: Unencrypted backup archive privacy notice
The backup management screen SHALL display a clear Brazilian Portuguese privacy notice informing users that the exported `.zip` archive is not password-encrypted and contains sensitive fiscal records and receipts, advising them to store the file in a secure personal location.

#### Scenario: User views the backup screen before exporting
- **WHEN** the user opens `"Backup e restauração"` from Settings
- **THEN** the screen displays an explicit notice stating that the `.zip` backup is not encrypted and should be saved in a trusted private location (avoiding public or shared channels)
