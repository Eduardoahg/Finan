# Local Reading (Phase 5, part 4, steps 1 and 2) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Read more accounts, dates and merchants from bank alerts, read the Popular table in screenshots, and suggest the category the person already uses for that merchant.

**Architecture:** The regex readers in `inbox/domain/readers` get more patterns. A new pure function rebuilds the Popular table from positioned OCR lines before the text reaches the field. A pure picker chooses the category from past expenses; the repository stores it in the draft payload.

**Tech Stack:** Flutter, Riverpod, Drift, freezed, ML Kit on Android (already installed). No new packages.

**Spec:** `docs/superpowers/specs/2026-12-26-phase5-part4-local-reading-design.md` (steps 1 and 2 only; step 3 gets its own plan after the Chrome trial).

## Global Constraints

- No new dependency. No database schema change: `schemaVersion` stays as it is.
- Amount, currency and kind logic do not change.
- Nothing reaches `transactions` without approval in the inbox.
- UI texts in `lib/l10n/app_es.arb`. No alert text, merchant or amount in logs.
- Test data is invented. Never paste a real alert.
- Regexes stay flat and bounded (Dart regexes backtrack).
- Run generators after changing a freezed class or the ARB: `dart run build_runner build`, `flutter gen-l10n`.
- The user approved on 2026-12-26: subagents, the three builds, merge to `main` and push. Publishing each version was approved too, at least 20 minutes apart; steps in `docs/RELEASES.md`.
- The repository is public: no real name, card, phone or merchant of the user in any file.

## Review Focus

- `Cargo a su tarjeta 5000 pesos` or `cuenta 1500.00`: the amount is not a card number → `last4` null (Task 2).
- A Popular row with an empty merchant cell: `Aprobada` is not the merchant → null (Task 3).
- `21 dic 10:30`: the hour is not a year → no date (Task 2).
- A screenshot that has no Popular table: the text stays exactly as the reader gave it (Task 3).
- The suggested category was archived while the draft waited: the tile, the form and the approval all go without it (Task 6).

## File Structure

| File | Responsibility |
|---|---|
| `lib/features/inbox/domain/readers/reader_fields.dart` | last4 and date patterns (modify) |
| `lib/features/inbox/domain/readers/general_reader.dart` | merchant patterns (modify) |
| `lib/features/inbox/domain/readers/popular_reader.dart` | status is never a merchant (modify) |
| `lib/features/inbox/domain/alert_image_text.dart` | OCR lines → text for the field (create) |
| `lib/features/inbox/domain/category_suggester.dart` | picks the category (create) |
| `lib/features/inbox/domain/pending_draft.dart` | `categoryId`, codec v2 (modify) |
| `lib/features/inbox/data/drift_inbox_repository.dart` | reads history, stores and checks the category (modify) |
| `share_inbox.dart`, its channel, `ShareChannel.kt`, `paste_alert_page.dart` | shared images arrive as lines (modify) |

---

### Task 1: New alerts to measure with

**Files:**
- Create: `test/features/inbox/fixtures/alert_corpus.json`
- Test: `test/features/inbox/domain/readers/alert_corpus_test.dart`

**Interfaces:**
- Produces: the test prints `CORPUS core=a/44 last4=b/n date=c/n merchant=d/n wrongLast4=e wrongDate=f wrongMerchant=g ignored=h/6`, where `core` is kind + amount + currency and `n` counts alerts whose expected value is not null.

- [ ] **Step 1: Write the corpus before touching any reader.** A JSON list of 50 invented texts, each `{"id", "bank", "text", "kind", "amountMinor", "currencyCode", "occurredOn", "last4", "merchant"}`, with `null` where the text does not say it.
  - 44 alerts from at least 12 institutions: Dominican banks, savings associations, cooperatives and digital wallets, plus 6 in English from foreign banks. At most 5 from Banco Popular.
  - Mix of kinds: purchases, withdrawals, deposits, transfers received, payroll, service payments, subscriptions and at least 4 declined. Mix of shapes: SMS on one line, push notification, `Label: value` e-mail, table. Mix of currencies: DOP, USD and at least one EUR.
  - At least 10 without last4, 8 without a date and 8 without a merchant.
  - 6 texts that are not movements, with `"kind": null`: a promotion without an amount, a security notice, a balance only, a greeting, a statement notice without an amount, a chat message.
  - Write each one as that institution would plausibly phrase it, without looking at the reader patterns. Do not reuse text from the existing tests.
- [ ] **Step 2: Write the test.** One `test` per entry is not wanted here: a single test reads the file, runs `AlertReaders.read(text, baseCurrency: 'DOP')`, compares merchants ignoring case and repeated spaces, and prints the line above followed by one line per miss (`id field expected=… got=…`). The `wrong…` counts are values that are neither null nor the expected one. Assertions: 50 entries, unique ids, at least 12 banks.
- [ ] **Step 3: Run it and keep the numbers.** Run: `flutter test test/features/inbox/domain/readers/alert_corpus_test.dart`. Expected: PASS. Put the printed line in the commit body as `Baseline:`.
- [ ] **Step 4: Commit** `test(inbox): add unseen alerts to measure the readers`

From here on the corpus is frozen. A miss in it is reported, never used to adjust a pattern.

### Task 2: Last four digits and dates

**Files:**
- Modify: `lib/features/inbox/domain/readers/reader_fields.dart`
- Test: `test/features/inbox/domain/readers/reader_fields_test.dart` (create)

**Interfaces:**
- Produces: `ReaderFields.last4Of(String) → String?` and `ReaderFields.dateOf(String) → String?`, same signatures as today.

- [ ] **Step 1: Write the failing tests**

```dart
const found = {
  'Consumo VISA *5566': '5566',
  'Compra TC*8080': '8080',
  'Cta ...1357': '1357',
  'Cta …1357': '1357',
  'tarjeta terminada 4321': '4321',
  'card ending 7788': '7788',
  'card ending in 7788': '7788',
  'aplicado a su cuenta 0099 el 30/11/2026': '0099',
  'Tarjeta 7777. 01/12/2026': '7777',
  'en tu cuenta de ahorro 9911': '9911',
  'tarjeta ****1234, terminada en 1234': '1234', // same card twice
};
const missing = [
  'Pago 2026 recibido',
  'Cargo a su tarjeta 5000 pesos',
  'Abono a cuenta 1500.00',
  'cuenta 1,500.00',
  'tarjeta 5000 DOP',
  'cuenta 0012345678',
  'De la cuenta 1111 a la cuenta 2222', // two accounts
];
const dates = {
  '21-DIC-2026': '2026-12-21',
  'Dec 20, 2026': '2026-12-20',
  '5 de enero de 2026': '2026-01-05',
  '3 sept 2026': '2026-09-03',
  '15-AUG-26': '2026-08-15',
};
const noDate = ['31-FEB-2026', '21 dic 10:30', '20 marzipan 2026'];
```

One test per map or list: `last4 with a clue`, `last4 without a clue or with two accounts is null`, `month names`, `not a date`.

- [ ] **Step 2: Run to see them fail.** Run: `flutter test test/features/inbox/domain/readers/reader_fields_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement.** `last4Of` collects the matches of all patterns into a set and returns the value only when the set has one element. `cuenta`/`tarjeta` allow one optional word after them (`de ahorro(s)`, `corriente`, `de crédito`, `de débito`, `de nómina`) and reject digits followed by more digits, a decimal or thousands part, or a currency word or code. `dateOf` tries ISO, then `D/M/Y`, then month names; months come from a Spanish + English map of full names and usual abbreviations, looked up by the whole word. A two-digit year counts only after `-` or `/`.
- [ ] **Step 4: Run all inbox tests.** Run: `flutter test test/features/inbox`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(inbox): read more card endings and written months`

### Task 3: Merchants and the table of a screenshot

**Files:**
- Modify: `general_reader.dart`, `popular_reader.dart`
- Create: `lib/features/inbox/domain/alert_image_text.dart`
- Test: `general_reader_test.dart`, `popular_reader_test.dart`, `test/features/inbox/domain/alert_image_text_test.dart` (create)

**Interfaces:**
- Consumes: `TextLine` from `inbox/domain/image_text_reader.dart`.
- Produces: `abstract final class AlertImageText { static String compose(List<TextLine> lines); }`

- [ ] **Step 1: Write the failing merchant tests** (through `_read`, field `merchant`)

```dart
const merchants = {
  'Consumo RD\$100.00 Comercio: Tienda Ejemplo Fecha: 12/12/2026': 'Tienda Ejemplo',
  'Purchase of USD 12.00 at Demo Coffee on 12/12/2026': 'Demo Coffee',
  'Pago de servicio LUZ DEMO por RD\$900.00': 'LUZ DEMO',
  'Compra RD\$100.00 en TIENDA X con tarjeta *1234': 'TIENDA X',
};
const noMerchant = [
  'Pago de servicio RD\$900.00',
  'Pago de servicio realizado por RD\$900.00',
  'Purchase of USD 12.00 at 10:30',
  'Consumo RD\$100.00\nComercio:\nMonto: RD\$100.00',
];
```

Popular: a pipe table whose merchant cell is empty gives `merchant` null, not `Aprobada`.

- [ ] **Step 2: Write the failing table tests**

```dart
TextLine at(String t, int left, int right, int top) =>
    TextLine(t, left: left, right: right, top: top, bottom: top + 20);

final header = [
  at('Monto', 20, 80, 100), at('Moneda', 130, 200, 100), at('Fecha', 250, 310, 100),
  at('Comercio', 370, 460, 100), at('Estatus', 520, 590, 100),
];
final row = [
  at(r'RD$450.25', 20, 110, 150), at('Peso', 130, 175, 138), at('dominicano', 130, 225, 162),
  at('15/12/2026', 250, 350, 150), at('TIENDA', 370, 440, 138), at('EJEMPLO', 370, 455, 162),
  at('Aprobada', 520, 600, 150),
];
const table =
    'Monto | Moneda | Fecha | Comercio | Estatus\n'
    r'RD$450.25 | Peso dominicano | 15/12/2026 | TIENDA EJEMPLO | Aprobada';
```

Tests:
  - `joins cells split over two lines`: `compose([...header, ...row]) == table`.
  - `the order of the reader does not matter`: header and row read column by column give the same `table`.
  - `second line below the row`: with `Peso`/`TIENDA` at 150 and `dominicano`/`EJEMPLO` at 174, the same `table`.
  - `two movements stay in two rows`: a second row 100 px lower gives a third line with its own cells.
  - `text around the table is kept`: `Gracias por utilizar su VISA, terminada en 1234.` above and `En caso de requerir mayor información` below stay outside the table; `PopularReader().read` of the result gives 45025 DOP, `2026-12-15`, `1234`, `TIENDA EJEMPLO`.
  - `no table`: lines without the headers, headers merged in one line, or no amount under `Monto` give `lines.map((l) => l.text).join('\n')`.

- [ ] **Step 3: Run to see them fail.** Run: `flutter test test/features/inbox/domain`. Expected: FAIL.
- [ ] **Step 4: Implement the merchants.** Order: `Comercio:` label, `en X`, `at X`, `pago de servicio X`. The name starts with a letter, stays on its line (max 40 characters) and ends at `con|el|por|on`, punctuation, or the next `Label:`. After `at` and `pago de servicio` it starts in upper case and is not a currency token. In `PopularReader`, a cell that is only a status (`Aprobada`, `Declinada`, `No posee…`) is null.
- [ ] **Step 5: Implement `compose`:**
  1. Headers are the lines equal to `Monto`, `Moneda`, `Fecha`, `Comercio`, `Estatus` (ignoring case) at the same height. `Monto`, `Fecha` and `Comercio` are required; otherwise return the plain text.
  2. The table ends at the first line below the headers that starts with `En caso`, `Si necesita`, `Estamos` or `Atentamente`, or after a gap larger than three line heights.
  3. Each line in between goes to the header with the smallest `min(|left − left|, |center − center|)`.
  4. Each amount under `Monto` (`RD$` or `US$` and digits) starts a row; every other cell goes to the row with the nearest vertical center.
  5. Lines of one cell join top to bottom with a space; cells join with ` | `, and an empty cell stays empty.
  6. Lines above and below keep the reader's order.
- [ ] **Step 6: Run all inbox tests.** Run: `flutter test test/features/inbox`. Expected: PASS.
- [ ] **Step 7: Commit** `feat(inbox): read more merchants and the Popular table of a screenshot`

### Task 4: Screenshots use the positions

**Files:**
- Modify: `share_inbox.dart`, `share_inbox_channel.dart`, `unsupported_share_inbox.dart`, `image_text_reader_channel.dart`, `paste_alert_page.dart`, `android/app/src/main/kotlin/com/finanapp/finan_app/ShareChannel.kt`
- Test: `share_inbox_channel_test.dart`, `paste_alert_page_test.dart`, `fake_share_inbox.dart`

**Interfaces:**
- Consumes: `AlertImageText.compose`, `ImageTextReader.readLines`.
- Produces: `ShareInbox.readSharedImage() → Future<Result<List<TextLine>>>`; `List<TextLine> textLinesOf(List<Map<Object?, Object?>> found)` in `image_text_reader_channel.dart`, used by both channels.

- [ ] **Step 1: Change the tests first.** The channel test answers one line map and expects one `TextLine` with that text and position; an answer that is not a list of maps is `unreadable`; the error codes stay as they are. `FakeShareInbox.readResult` becomes `Result<List<TextLine>>`. In the page tests, results become lines. New page tests: `a screenshot of the Popular table fills one row` and `a shared screenshot of the Popular table fills one row`, both expecting the `table` text of Task 3 in the field.
- [ ] **Step 2: Run to see them fail.** Run: `flutter test test/features/inbox`. Expected: FAIL to compile or FAIL.
- [ ] **Step 3: Implement.** `ShareChannel.kt`: `ImageOcr.readLines` instead of `ImageOcr.read`; update the class comments on both sides. The page calls `readLines`, and `_showReadResult` takes `Result<List<TextLine>>` and fills the field with `AlertImageText.compose`. `ImageTextReader.read` and native `readImage` stay.
- [ ] **Step 4: Run.** Run: `flutter test test/features/inbox test/features/receipts` and `flutter analyze`. Expected: PASS, 0 issues.
- [ ] **Step 5: Commit** `feat(inbox): keep the columns of a screenshot`

### Task 5: Measure and close version 0.10.0

**Files:**
- Modify: `alert_corpus_test.dart`, `docs/ARCHITECTURE.md` (§7), `docs/ROADMAP.md` (phase 5, task 5), the spec (measured numbers)

- [ ] **Step 1: Run the corpus test** and compare with the baseline of Task 1. No hit count may be lower, no `wrong…` count may be higher, and `wrongLast4` must be 0. Add those as assertions with the new numbers. If one fails, stop and report the alert; do not tune the pattern to it.
- [ ] **Step 2: Update the docs** with what was built and the before/after numbers. Say that a table whose headers the reader joins in one line (possible on Web) stays as plain text.
- [ ] **Step 3: Full check.** Run: `dart run build_runner build`, `flutter analyze`, `flutter test`. Expected: 0 issues, all green.
- [ ] **Step 4: Builds, once approved.** Run: `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web --no-web-resources-cdn`. Expected: all three finish. The APK build is the only check that compiles the Kotlin change.
- [ ] **Step 5: Version.** `pubspec.yaml` `0.10.0+13` and `lib/core/app_version.dart` `0.10.0`; 1.0.0 is kept for when every phase is done.
- [ ] **Step 6: Commit** `docs: record the local reading results` and `chore: bump version to 0.10.0`
- [ ] **Step 7: Manual test for the user.** On the phone, share a real screenshot of a Popular e-mail to Finan and check amount, date, card and merchant. Until then, real screenshots count as not tested.

Review, merge, push and release 0.10.0 happen here, before Task 6.

### Task 6: Suggested category (version 0.11.0)

**Files:**
- Create: `lib/features/inbox/domain/category_suggester.dart`
- Modify: `pending_draft.dart`, `draft_builder.dart`, `drift_inbox_repository.dart`, `pending_item_tile.dart`, `inbox_page.dart`, `app_es.arb`
- Test: `category_suggester_test.dart` (create), `pending_draft_codec_test.dart`, `drift_inbox_repository_test.dart`, `inbox_page_test.dart`

**Interfaces:**
- Produces:
  - `typedef PastExpense = ({String description, String? counterparty, String categoryId});`
  - `abstract final class CategorySuggester { static String? pick(String merchant, Iterable<PastExpense> newestFirst); }`
  - `PendingDraft.categoryId` (`String?`), `PendingDraftCodec.version == 2`
  - `PendingItemTile({… required String? categoryName})`
  - ARB `inboxSuggestedCategory`: `Categoría sugerida: {category}`

- [ ] **Step 1: Write the failing picker tests** (`a`, `b`, `c` are category ids, newest first, all for `TIENDA DEMO`)

| History | Result |
|---|---|
| empty, or only other merchants | null |
| `a` | `a` |
| `a a b` / `b a a` / `a b a` | `a` |
| `a b` / `a b c` | null |
| `b c a a a a` | null |
| `a` saved as `tienda   demo`, or as counterparty `Tienda Demo` with another description | `a` |
| merchant `''` with a past empty description | null |

- [ ] **Step 2: Write the failing codec tests.** A round trip keeps `categoryId`; a v1 payload without it decodes with null; v1 with the key is rejected; a number in `categoryId` is rejected; the "future version" test uses `'v': 3`.
- [ ] **Step 3: Write the failing repository tests**
  - `suggests the category used before in that shop`: an earlier expense with category → the new draft has it, and `approve(id)` saves it.
  - `learns from a correction`: approve the first alert with `edited` in category B → the next alert of that shop suggests B.
  - `ignores deleted expenses and archived categories`.
  - `an archived suggestion is dropped`: archive after pasting → `watchPending` gives `categoryId` null and `approve(id)` saves without category.
  - `income and withdrawals get no category`.
  - `a notification gets the suggestion too`.
- [ ] **Step 4: Write the failing page test** `the suggested category shows and the form starts with it`: the tile shows `Categoría sugerida: <name>`, and Editar opens the form with that category chosen.
- [ ] **Step 5: Run to see them fail.** Run: `flutter test test/features/inbox`. Expected: FAIL.
- [ ] **Step 6: Implement.** `pick` compares lower-cased text with single spaces and returns the category if it is the only one, or if it appears in at least 2 of the 3 newest matches. `_insertDraft` calls it only for `AlertKind.expense` with a description, with live expenses joined to live, non-archived expense categories, newest `occurredAt` first. `toTransactionDraft` copies `categoryId` only for expenses. `watchPending` (add `_db.categories` to `readsFrom`) and `_approve` clear a `categoryId` that is no longer live. The page takes the name from `categoryPath` and `categoriesByIdProvider`.
- [ ] **Step 7: Run.** Run: `dart run build_runner build`, `flutter gen-l10n`, `flutter test test/features/inbox`, `flutter analyze`. Expected: PASS, 0 issues.
- [ ] **Step 8: Commit** `feat(inbox): suggest the category already used in a shop`
- [ ] **Step 9: Close version 0.11.0.** Update `docs/ARCHITECTURE.md` (`pending_items` payload v2, §7) and `docs/ROADMAP.md`; `pubspec.yaml` `0.11.0+14` and `lib/core/app_version.dart` `0.11.0`. Full check and the three builds as in Task 5. Commits `docs: describe the suggested category` and `chore: bump version to 0.11.0`.
