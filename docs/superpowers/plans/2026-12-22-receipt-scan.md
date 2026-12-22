# Receipt Scan Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Native execution, approved together with the design.

**Goal:** Fill amount, date and merchant of a new expense from a photo of a receipt.

**Architecture:** The platform readers return positioned lines; pure Dart joins them into rows and parses them; a section in the transaction form fills the fields.

**Tech Stack:** Flutter, Riverpod, ML Kit, Windows.Media.Ocr, Tesseract.js. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-22-receipt-scan-design.md`

## Global Constraints

- No `double` for money. UI texts in `app_es.arb`. No text, merchant or bytes in logs.
- No new dependency and no `CAMERA` permission.
- When in doubt the amount stays empty.

## Review Focus

- Subtotal, tax, cash or change taken as the total → never.
- `1,25O.00` or `1 250.00` → no amount, not a smaller one.
- Receipt in USD with a DOP account → amount not filled.
- Typed values → never replaced without asking.
- Kind changed or page closed while reading → nothing is applied.

### Task 1: Positioned lines

Files: `inbox/domain/image_text_reader.dart` (`TextLine`, `readLines`), its Android, Windows, Web and unsupported readers, native `readLines`, upright decode on Android. Test: `image_text_reader_channel_test.dart`.

- [ ] Channel test: `readLines` maps the lines and the error codes; malformed answers are `unreadable`
- [ ] Implement in Dart, Kotlin, C++ and JS interop; commit

### Task 2: Rows and parser

Files: `receipts/domain/{text_rows,receipt_data,receipt_parser}.dart` and their tests.

- `TextRows.join(List<TextLine>) -> List<String>`
- `ReceiptParser.parse(List<String> rows, {required Currency accountCurrency, required String baseCurrency, required DateTime today}) -> ReceiptData`

- [ ] Failing tests for every rule of the spec; implement; commit

### Task 3: Camera

Files: `receipts/domain/receipt_camera.dart`, `receipts/data/*`, `receipts/providers.dart`, `ReceiptCamera.kt`, manifest, `res/xml/receipt_photo_paths.xml`. `takePhoto() -> Result<Uint8List?>`, null when cancelled.

- [ ] Channel test; implement; commit

### Task 4: Form

Files: `receipts/presentation/receipt_scan_section.dart`, `transaction_form_page.dart`, ARB, form test.

- [ ] Widget tests: fills the fields, asks before replacing, hidden outside a new expense, notices; implement; commit

### Task 5: Docs and verification

- [ ] ROADMAP and ARCHITECTURE; build_runner, analyze, all tests, APK, Windows and Web builds; review of the whole diff
