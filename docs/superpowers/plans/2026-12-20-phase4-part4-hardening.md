# Phase 4 Part 4: Hardening Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Encrypted backups, no Android auto-backup of Finan data, and a CSP for the Web build.

**Architecture:** A `BackupCipher` wraps the existing JSON backup text in an authenticated envelope; `JsonBackupService` is untouched. Android and Web changes are configuration, checked by tests over the files and by running the app.

**Tech Stack:** Flutter, `cryptography` 2.9.0 (already installed), Riverpod 3.

**Spec:** `docs/superpowers/specs/2026-12-20-phase4-part4-hardening-design.md`

## Global Constraints
- Branch `feat/hardening`, no push, no merge, no release, no new packages, no schema change.
- UI text in Spanish in `lib/l10n/app_es.arb`. Password and key never logged or stored.
- Envelope: `format` = `finan-backup-encrypted`, `version` = 1; AES-256-GCM; Argon2id 19456 KiB, 2 iterations, 1 lane; salt 16 bytes, nonce 12 bytes; header authenticated.
- Header limits: memory ≤ 65536 KiB, iterations ≤ 10, lanes ≤ 4. Encrypted file ≤ 28 MiB; decrypted ≤ 20 MiB.
- Password: at least 10 characters, used exactly as typed.

## Review Focus
- File edited or re-saved by another program (key order, whitespace): still opens. Task 1.
- Header asking for gigabytes of memory: rejected before deriving. Task 1.
- Password with accents, spaces at the ends or emoji: opens with the same text. Task 1.
- Cancelling at any dialog: nothing written, page usable again. Task 2.
- Wrong password and retry: data untouched, the second try works. Task 2.

---

### Task 1: Backup cipher
**Files:** Create `lib/features/backup/domain/backup_cipher.dart`, `lib/features/backup/domain/encrypted_backup.dart`, `lib/features/backup/data/argon2_backup_cipher.dart`; modify `backup_models.dart` (limits), `providers.dart` (`backupCipherProvider`). Test: `test/features/backup/domain/encrypted_backup_test.dart`, `test/features/backup/data/argon2_backup_cipher_test.dart`.

**Interfaces — Produces:**
- `abstract interface class BackupCipher { Future<String> encrypt(String backup, String password); Future<Result<String>> decrypt(String file, String password); }`
- `EncryptedBackup.looksEncrypted(String text) → bool`, `EncryptedBackup.parse(String text) → Result<EncryptedBackup>`, `toJsonText()`, `List<int> get authenticatedHeader`.
- `BackupPassword.isValid(String) → bool`, `BackupPassword.minLength = 10`.

- [ ] Tests: round trip; two files differ; wrong password, changed byte in `data`, changed header all give `Err`; limits rejected by `parse`; re-encoded JSON opens; odd passwords; a fixed sample file opens.
- [ ] Run, see them fail; implement; run, see them pass; commit `feat(backup): encrypted backup file`.

### Task 2: Backup page
**Files:** Create `new_backup_password_dialog.dart`, `open_backup_dialog.dart` in `lib/features/backup/presentation/`; modify `file_io.dart` (instance methods behind `fileIoProvider`, `maxBytes`), `backup_page.dart`, `csv_import_page.dart`, `app_es.arb`. Test: `test/features/backup/presentation/backup_page_test.dart`.

**Interfaces — Consumes:** Task 1. **Produces:** `NewBackupPasswordDialog` pops the password; `OpenBackupDialog(file: String)` pops the decrypted text.

- [ ] Tests: encrypted export saves a file that opens with the password; short and different passwords are rejected; plain export asks first and cancelling saves nothing; encrypted import with wrong password, then right one, restores; plain import never asks for a password.
- [ ] Run, see them fail; implement; pass; commit `feat(backup): create and restore encrypted backups`.

### Task 3: Android auto-backup off
**Files:** Modify `android/app/src/main/AndroidManifest.xml`; create `res/xml/data_extraction_rules.xml`. Test: `test/platform/android_backup_test.dart` (reads both files).

- [ ] Test: `allowBackup="false"`, `dataExtractionRules` set, and the rules exclude `root`, `file`, `database`, `sharedpref` and `external` in `cloud-backup` and `device-transfer`.
- [ ] Fail, implement, pass, check the merged manifest of the built APK and `bmgr` on the emulator; commit `feat(android): keep data out of system backups`.

### Task 4: Web CSP
**Files:** Modify `web/index.html`, `CLAUDE.md`, `docs/ROADMAP.md`. Test: `test/platform/web_csp_test.dart`.

- [ ] Test: the policy has `default-src 'self'`, no `'unsafe-eval'`, no inline scripts in the page, and only the hosts of the spec.
- [ ] Fail, implement, pass. Build with `--no-web-resources-cdn`, open in a browser: create data, reload, encrypt, restore, emoji, no CSP errors. Commit `feat(web): content security policy`.

### Task 5: Close
- [ ] `ARCHITECTURE.md` §6 and §9, `ROADMAP.md`; review `git diff main...HEAD` against the spec.
- [ ] `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test`, three builds. Report real output.
