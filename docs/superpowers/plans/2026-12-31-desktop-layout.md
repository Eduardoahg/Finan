# Desktop Layout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** From 1024 dp up, a sidebar with seven sections, a dashboard home, accounts with their detail beside them and forms in a window.

**Architecture:** Widths decide, never platforms. The routes stay the same: the sidebar reads the current address, and the forms change only the page that wraps them. Below 1024 dp nothing changes.

**Tech Stack:** Flutter, Riverpod 3 with generator, go_router 18, material_ui, fl_chart. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-31-desktop-layout-design.md` (approved 2026-12-31). Part 1 of its §7, the sync, is already committed.

## Global Constraints

- Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Amounts only through `AmountText` / `CountingAmount`; colors, spaces and radii only from `core/theme`.
- New texts in `lib/l10n/app_es.arb`, then `flutter gen-l10n`.
- Breakpoints: `Breakpoints.expanded` = 1024; four summaries in a row from 1280.
- No schema, server or package changes. Nothing is pushed or published.
- Stage files by name: `build_runner` rewrites line endings of many `*.g.dart`.

## Review Focus

1. The window gets narrower than 1024 dp with a form half written: the text stays (Task 4).
2. A section hidden in Apariencia: its summary and chart are hidden too (Task 2).
3. "Ocultar montos" is on: no new amount shows its figure (Task 2).
4. A low window: every section can be reached and the bottom of the sidebar stays in view (Task 1).
5. The selected account is deleted from the side panel: the panel goes back to the invitation (Task 3).

### Task 1: Sidebar

**Files:**
- Create: `lib/app/sidebar.dart`
- Modify: `lib/app/shell.dart`, `lib/app/router.dart` (shell builder), `lib/features/sync/presentation/sync_status_tile.dart`, `loans_page.dart`, `goals_page.dart`, `app_es.arb`
- Test: `test/app/sidebar_test.dart`, `test/features/sync/presentation/sync_status_tile_test.dart`

**Interfaces:**
- Produces: `AdaptiveShell({required StatefulNavigationShell shell, required String path})`, where `path` is `state.uri.path` of the shell route; `Sidebar({required int branch, required String path, required ValueChanged<int> onBranch})`; `SyncStatusTile({bool compact = false})`, where compact is one line that syncs when tapped.

- [ ] **Step 1: Failing tests** in `sidebar_test.dart`, at 1440x900 unless said otherwise:
  - the rail has exactly Inicio, Movimientos, Cuentas, Reportes, Préstamos, Metas, Más;
  - tapping Préstamos opens the loans page, marks index 4 and shows no `BackButton`; the same for Metas and index 5;
  - Más, Otras opciones, Categorías marks index 6 and shows a `BackButton`; Préstamos opened from there marks index 4;
  - one pending item shows `1` in the rail;
  - at 1100x420, "Ocultar montos" is inside the view and Más can be scrolled to and tapped;
  - at 800 and 400 wide there are five destinations and Préstamos is not one of them;
  - resizing from 1440 to 800 on Préstamos keeps the loans page and marks Más.
  - `sync_status_tile_test.dart`: compact shows "Sincronizado hace un momento" and a tap runs `syncNow`.
- [ ] **Step 2:** Run both files. Expected: the new tests fail.
- [ ] **Step 3:** Implement. `Sidebar` is a `NavigationRail(extended: true, scrollable: true, trailingAtBottom: true)`; the badge is `pendingCountProvider`; Préstamos and Metas navigate with `context.go`. The compact sync tile shows only when `syncSchedulerProvider` is not null. Loans and goals set `automaticallyImplyLeading: !wide`.
- [ ] **Step 4:** Run both files plus `test/features/tutorial`, `test/app`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(shell): sidebar with loans and goals on wide screens`.

### Task 2: Home as a dashboard

**Files:**
- Create: `lib/features/dashboard/presentation/dashboard_summaries.dart`, `month_flow_card.dart`, `recent_table_card.dart` (same folder), `lib/features/transactions/presentation/transaction_texts.dart`
- Modify: `dashboard_page.dart`, `transactions_table.dart` (use the shared texts), `lib/features/reports/providers.dart`, `app_es.arb`
- Test: `test/features/dashboard/dashboard_wide_test.dart`

**Interfaces:**
- Produces: `TransactionTexts.of(BuildContext, WidgetRef)` with `account(e)`, `category(e)`, `description(e)`; `lastMonthsTotalsProvider` (`Stream<List<MonthTotals>>`, `ReportPeriod.last6Months`); `DashboardSummaries({required List<HomeSection> visible})`; `MonthFlowCard()`; `RecentTableCard()`.

- [ ] **Step 1: Failing tests**, with one account, one income and one expense:
  - at 1440 the four labels "Patrimonio neto", "Ingresos del mes", "Gastos del mes", "Por pagar en 7 días" share one top; at 1100 they take two rows;
  - at 1440 there is a `BarChart` and the recent movements have the headings Fecha, Descripción, Categoría, Cuenta, Monto;
  - hiding `month` removes both month summaries and the chart; hiding `week` removes "Por pagar en 7 días"; hiding `netWorth` removes its summary;
  - with privacy on, no text contains the figure of the income;
  - the search of the top opens Movimientos with its box focused;
  - at 400 there is no chart and no "Ingresos del mes".
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement. Wide column: chart (`month`) and table (`recent`); narrow column: the others but `netWorth`, in the person's order. The missing rates notice goes under the summaries. "Por pagar" shows only when `upcomingWeekProvider` has data. The net worth summary keeps "Lo que tienes" and "Lo que debes"; the chart card keeps the month balance.
- [ ] **Step 4:** `dart run build_runner build`, then run the file and `test/features/transactions`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(home): dashboard on wide screens`.

### Task 3: Accounts with their detail

**Files:**
- Modify: `accounts_page.dart`, `account_detail_page.dart`, `app_es.arb`, `test/app/snackbar_after_form_test.dart`
- Test: `test/features/accounts/presentation/accounts_page_wide_test.dart`

**Interfaces:**
- Produces: `AccountDetailPage({required String accountId, bool embedded = false, VoidCallback? onClosed})`; `AccountTile({required AccountWithBalance item, bool selected = false, VoidCallback? onTap})`.

- [ ] **Step 1: Failing tests:** at 1440, "Elige una cuenta para ver su detalle" shows, tapping an account shows its "Nuevo movimiento" beside the list, with no `BackButton`; deleting it brings the invitation back; at 400 a tap opens the full page with a `BackButton`.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement like `goals_page.dart`: list 420 wide, divider, detail with `ValueKey(id)`. The loans and goals shortcuts stay only below 1024.
- [ ] **Step 4:** Run the file and `snackbar_after_form_test.dart`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(accounts): list and detail on wide screens`.

### Task 4: Forms in a window

**Files:**
- Create: `lib/app/form_window_page.dart`
- Modify: `lib/app/router.dart` (every `new`, edit and `:id` form route of the spec, card plans and the occurrence edit)
- Test: `test/app/form_window_test.dart`

**Interfaces:**
- Produces: `FormWindowPage<T> extends MaterialPage<T>`; `createRoute` returns the usual route below 1024 and a window route (not opaque, `fullscreenDialog`, barrier that does not close) from there. The width is read once, when it opens, so that a resize never replaces the route.

- [ ] **Step 1: Failing tests** with the account form:
  - at 1440 the form is at most 672 wide, centered, and "Cuentas" stays behind it;
  - a click outside keeps it; `Esc` closes it; its `CloseButton` closes it; `Esc` in an open date picker closes only the picker;
  - typing a name and resizing to 800 keeps the text and fills the width;
  - saving closes it and shows "Cuenta creada";
  - opening `/accounts/new` directly shows the form over Cuentas;
  - at 400 it fills the screen with a `BackButton`.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement. `Esc` through `CallbackShortcuts` around a `FocusScope(autofocus: true)`, so that the autofocus of the form's own fields still works.
- [ ] **Step 4:** Run the file and `test/app`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(shell): forms open in a window on wide screens`.

### Task 5: Documents and full check

- [ ] `docs/ARCHITECTURE.md` (home order, expanded layout) and `docs/ROADMAP.md` say what was built.
- [ ] `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test -j 14` (all pass).
- [ ] `flutter build web --release --no-web-resources-cdn --dart-define-from-file=env/dev.json` in this copy, served at `http://localhost:8091`.
- [ ] Commit `docs: desktop layout`.
