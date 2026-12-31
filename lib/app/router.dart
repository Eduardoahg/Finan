import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/accounts/presentation/account_detail_page.dart';
import '../features/accounts/presentation/account_form_page.dart';
import '../features/accounts/presentation/accounts_page.dart';
import '../features/app_lock/presentation/security_page.dart';
import '../features/appearance/presentation/appearance_page.dart';
import '../features/auth/domain/auth_mode.dart';
import '../features/auth/domain/auth_state.dart';
import '../features/auth/presentation/account_page.dart';
import '../features/auth/presentation/auth_code_args.dart';
import '../features/auth/presentation/auth_code_page.dart';
import '../features/auth/presentation/auth_email_page.dart';
import '../features/auth/presentation/welcome_page.dart';
import '../features/auth/providers.dart';
import '../features/backup/presentation/backup_page.dart';
import '../features/backup/presentation/csv_import_page.dart';
import '../features/cards/presentation/card_plan_form_page.dart';
import '../features/categories/presentation/categories_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/exchange_rates/presentation/exchange_rates_page.dart';
import '../features/feedback/presentation/bug_report_page.dart';
import '../features/goals/presentation/goal_detail_page.dart';
import '../features/goals/presentation/goal_form_page.dart';
import '../features/goals/presentation/goals_page.dart';
import '../features/inbox/domain/pending_item.dart';
import '../features/inbox/presentation/inbox_page.dart';
import '../features/inbox/presentation/notification_settings_page.dart';
import '../features/inbox/presentation/paste_alert_args.dart';
import '../features/inbox/presentation/paste_alert_page.dart';
import '../features/inbox/presentation/pending_edit_page.dart';
import '../features/inbox/providers.dart';
import '../features/income_sources/presentation/income_source_form_page.dart';
import '../features/income_sources/presentation/income_sources_page.dart';
import '../features/loans/presentation/loan_detail_page.dart';
import '../features/loans/presentation/loan_form_page.dart';
import '../features/loans/presentation/loans_page.dart';
import '../features/purchases/presentation/couriers_page.dart';
import '../features/purchases/presentation/customs_calculator_page.dart';
import '../features/purchases/presentation/online_purchase_detail_page.dart';
import '../features/purchases/presentation/online_purchases_page.dart';
import '../features/purchases/presentation/purchase_settings_page.dart';
import '../features/recurring/presentation/auto_skipped_page.dart';
import '../features/recurring/presentation/occurrence_edit_page.dart';
import '../features/recurring/presentation/recurring_rule_form_page.dart';
import '../features/recurring/presentation/recurring_rules_page.dart';
import '../features/recurring/presentation/upcoming_page.dart';
import '../features/reports/presentation/reports_page.dart';
import '../features/settings/presentation/more_page.dart';
import '../features/settings/presentation/other_options_page.dart';
import '../features/settings/presentation/preferences_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/sync/domain/setup_outcome.dart';
import '../features/sync/presentation/account_setup_page.dart';
import '../features/sync/providers.dart';
import '../features/transactions/domain/transaction_entry.dart';
import '../features/transactions/presentation/transaction_form_page.dart';
import '../features/transactions/presentation/transactions_page.dart';
import 'form_window_page.dart';
import 'shell.dart';
import 'tab_fade.dart';

/// Route paths, so navigation never uses string literals in widgets.
abstract final class Routes {
  static const home = '/home';
  static const upcoming = '/home/upcoming';
  static const autoSkipped = '/home/upcoming/skipped';

  /// Edits a pending occurrence in the transaction form before posting it.
  static String editOccurrence(String ruleId, String dueOn) =>
      Uri(path: '/home/upcoming/edit', queryParameters: {'rule': ruleId, 'due': dueOn}).toString();
  static const reports = '/reports';
  static const transactions = '/transactions';
  static String newTransaction({TransactionKind? kind, String? accountId, String? toAccountId}) =>
      Uri(
        path: '/transactions/new',
        queryParameters: {'kind': ?kind?.name, 'account': ?accountId, 'to': ?toAccountId},
      ).toString();
  static String editTransaction(String id) => '/transactions/$id';

  static const accounts = '/accounts';
  static const newAccount = '/accounts/new';
  static String account(String id) => '/accounts/$id';
  static String editAccount(String id) => '/accounts/$id/edit';

  /// Card plans live inside their card (never in the Loans list).
  static String newCardPlan(String cardId) => '/accounts/$cardId/plans/new';
  static String cardPlan(String cardId, String loanId) => '/accounts/$cardId/plans/$loanId';
  static String editCardPlan(String cardId, String loanId) =>
      '/accounts/$cardId/plans/$loanId/edit';

  static const more = '/more';
  static const otherOptions = '/more/options';
  static const settings = '/more/settings';
  static const categories = '/more/categories';
  static const incomeSources = '/more/income-sources';
  static const newIncomeSource = '/more/income-sources/new';
  static String editIncomeSource(String id) => '/more/income-sources/$id';
  static const preferences = '/more/preferences';
  static const appearance = '/more/appearance';
  static const exchangeRates = '/more/exchange-rates';
  static const userAccount = '/more/account';
  static const security = '/more/security';
  static const bugReport = '/more/report';
  static const welcome = '/welcome';
  static const signIn = '/welcome/sign-in';
  static const signUp = '/welcome/sign-up';
  static const authCode = '/welcome/code';

  /// First sign-in of an account on this device: prepares its database.
  static const setup = '/setup';
  static const backup = '/more/backup';
  static const inbox = '/more/inbox';
  static const pasteAlert = '/more/inbox/paste';
  static const inboxNotifications = '/more/inbox/notifications';
  static String editPending(String id) => '/more/inbox/$id/edit';
  static const csvImport = '/more/backup/csv';
  static const recurring = '/more/recurring';
  static const newRecurring = '/more/recurring/new';
  static String editRecurring(String id) => '/more/recurring/$id';
  static const loans = '/more/loans';
  static const newLoan = '/more/loans/new';
  static String loan(String id) => '/more/loans/$id';
  static String editLoan(String id) => '/more/loans/$id/edit';
  static const purchases = '/more/purchases';
  static const newPurchase = '/more/purchases/new';
  static const purchaseSettings = '/more/purchases/settings';
  static String purchase(String id) => '/more/purchases/$id';
  static const couriers = '/more/purchases/couriers';
  static const goals = '/more/goals';
  static const newGoal = '/more/goals/new';
  static String goal(String id) => '/more/goals/$id';
  static String editGoal(String id) => '/more/goals/$id/edit';

  /// Opens the rule form prefilled from a transaction ("Hacer recurrente").
  static String recurringFromTransaction(String transactionId) =>
      Uri(path: newRecurring, queryParameters: {'tx': transactionId}).toString();
}

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Same page as the router makes for a `builder`, but for its window.
FormWindowPage<void> _formPage(GoRouterState state, Widget form) => FormWindowPage(
  key: state.pageKey,
  name: state.name ?? state.path,
  arguments: {...state.pathParameters, ...state.uri.queryParameters},
  restorationId: state.pageKey.value,
  child: form,
);

final routerProvider = Provider<GoRouter>((ref) {
  final cloud = ref.read(cloudEnabledProvider);
  // Re-run `redirect` whenever the session changes (sign-in, sign-out).
  final refresh = cloud ? ValueNotifier<int>(0) : null;
  if (cloud) {
    ref
      ..listen(authStateProvider, (_, _) => refresh!.value++)
      // Also keeps the signed-in account's setup alive while it runs.
      ..listen(currentAccountSetupProvider, (_, _) => refresh!.value++);
    ref.onDispose(refresh!.dispose);
  }
  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.home,
    refreshListenable: refresh,
    // With cloud on, the app is gated behind sign-in.
    redirect: (context, state) {
      if (!cloud) return null;
      final path = state.uri.path;
      final signedIn = ref.read(authRepositoryProvider).current is AuthSignedIn;
      final inWelcome = path == Routes.welcome || path.startsWith('${Routes.welcome}/');
      if (!signedIn) return inWelcome ? null : Routes.welcome;
      // Signed in: the account database must be prepared before any page
      // that reads it.
      final ready = ref.read(currentAccountSetupProvider)?.value is SetupReady;
      final inSetup = path == Routes.setup;
      if (!ready) return inSetup ? null : Routes.setup;
      if (inWelcome || inSetup) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.welcome,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const WelcomePage(),
        routes: [
          GoRoute(
            path: 'sign-in',
            parentNavigatorKey: _rootKey,
            builder: (context, state) => const AuthEmailPage(mode: AuthMode.signIn),
          ),
          GoRoute(
            path: 'sign-up',
            parentNavigatorKey: _rootKey,
            builder: (context, state) => AuthEmailPage(
              mode: AuthMode.signUp,
              initialEmail: state.extra is String ? state.extra as String : null,
            ),
          ),
          GoRoute(
            path: 'code',
            parentNavigatorKey: _rootKey,
            redirect: (context, state) => state.extra is AuthCodeArgs ? null : Routes.welcome,
            builder: (context, state) {
              final args = state.extra! as AuthCodeArgs;
              return AuthCodePage(email: args.email, mode: args.mode);
            },
          ),
        ],
      ),
      GoRoute(
        path: Routes.setup,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const AccountSetupPage(),
      ),
      StatefulShellRoute(
        builder: (context, state, shell) => AdaptiveShell(shell: shell, path: state.uri.path),
        // An indexed stack whose hidden tabs also stay out of hero animations:
        // every tab shows the same snackbar and has the same kind of button.
        navigatorContainerBuilder: (context, shell, children) => TabFade(
          index: shell.currentIndex,
          child: IndexedStack(
            index: shell.currentIndex,
            children: [
              for (final (i, child) in children.indexed)
                Offstage(
                  offstage: i != shell.currentIndex,
                  child: TickerMode(
                    enabled: i == shell.currentIndex,
                    child: HeroMode(enabled: i == shell.currentIndex, child: child),
                  ),
                ),
            ],
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const DashboardPage(),
                routes: [
                  GoRoute(
                    path: 'upcoming',
                    builder: (context, state) => const UpcomingPage(),
                    routes: [
                      GoRoute(
                        path: 'skipped',
                        builder: (context, state) => const AutoSkippedPage(),
                      ),
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _formPage(
                          state,
                          OccurrenceEditPage(
                            ruleId: state.uri.queryParameters['rule'] ?? '',
                            dueOn: state.uri.queryParameters['due'] ?? '',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.transactions,
                builder: (context, state) => const TransactionsPage(),
                routes: [
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: _rootKey,
                    pageBuilder: (context, state) => _formPage(
                      state,
                      TransactionFormPage(
                        initialKind: TransactionKind.values
                            .asNameMap()[state.uri.queryParameters['kind']],
                        initialAccountId: state.uri.queryParameters['account'],
                        initialToAccountId: state.uri.queryParameters['to'],
                        // In-app prefill (e.g. "Registrar interés real"); lost
                        // on a web reload, where the plain form opens.
                        prefill: state.extra is TransactionDraft
                            ? state.extra! as TransactionDraft
                            : null,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: _rootKey,
                    pageBuilder: (context, state) => _formPage(
                      state,
                      TransactionFormPage(transactionId: state.pathParameters['id']),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.accounts,
                builder: (context, state) => const AccountsPage(),
                routes: [
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: _rootKey,
                    pageBuilder: (context, state) => _formPage(state, const AccountFormPage()),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) =>
                        AccountDetailPage(accountId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _formPage(
                          state,
                          AccountFormPage(accountId: state.pathParameters['id']),
                        ),
                      ),
                      GoRoute(
                        path: 'plans/new',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _formPage(
                          state,
                          CardPlanFormPage(cardAccountId: state.pathParameters['id']!),
                        ),
                      ),
                      GoRoute(
                        path: 'plans/:loanId',
                        parentNavigatorKey: _rootKey,
                        builder: (context, state) => LoanDetailPage(
                          loanId: state.pathParameters['loanId']!,
                          cardAccountId: state.pathParameters['id'],
                        ),
                        routes: [
                          GoRoute(
                            path: 'edit',
                            parentNavigatorKey: _rootKey,
                            pageBuilder: (context, state) => _formPage(
                              state,
                              CardPlanFormPage(
                                cardAccountId: state.pathParameters['id']!,
                                loanId: state.pathParameters['loanId'],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.reports, builder: (context, state) => const ReportsPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.more,
                builder: (context, state) => const MorePage(),
                routes: [
                  GoRoute(path: 'options', builder: (context, state) => const OtherOptionsPage()),
                  GoRoute(path: 'settings', builder: (context, state) => const SettingsPage()),
                  GoRoute(path: 'categories', builder: (context, state) => const CategoriesPage()),
                  if (cloud)
                    GoRoute(path: 'account', builder: (context, state) => const AccountPage()),
                  GoRoute(path: 'security', builder: (context, state) => const SecurityPage()),
                  if (cloud)
                    GoRoute(path: 'report', builder: (context, state) => const BugReportPage()),
                  GoRoute(
                    path: 'income-sources',
                    builder: (context, state) => const IncomeSourcesPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) =>
                            _formPage(state, const IncomeSourceFormPage()),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _formPage(
                          state,
                          IncomeSourceFormPage(sourceId: state.pathParameters['id']),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'recurring',
                    builder: (context, state) => const RecurringRulesPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _formPage(
                          state,
                          RecurringRuleFormPage(fromTransactionId: state.uri.queryParameters['tx']),
                        ),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _formPage(
                          state,
                          RecurringRuleFormPage(ruleId: state.pathParameters['id']),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'loans',
                    builder: (context, state) => const LoansPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _formPage(state, const LoanFormPage()),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootKey,
                        builder: (context, state) =>
                            LoanDetailPage(loanId: state.pathParameters['id']!),
                        routes: [
                          GoRoute(
                            path: 'edit',
                            parentNavigatorKey: _rootKey,
                            pageBuilder: (context, state) =>
                                _formPage(state, LoanFormPage(loanId: state.pathParameters['id'])),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'purchases',
                    builder: (context, state) => const OnlinePurchasesPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) =>
                            _formPage(state, const CustomsCalculatorPage()),
                      ),
                      GoRoute(
                        path: 'settings',
                        builder: (context, state) => const PurchaseSettingsPage(),
                      ),
                      GoRoute(path: 'couriers', builder: (context, state) => const CouriersPage()),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootKey,
                        builder: (context, state) =>
                            OnlinePurchaseDetailPage(purchaseId: state.pathParameters['id']!),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'goals',
                    builder: (context, state) => const GoalsPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _formPage(state, const GoalFormPage()),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootKey,
                        builder: (context, state) =>
                            GoalDetailPage(goalId: state.pathParameters['id']!),
                        routes: [
                          GoRoute(
                            path: 'edit',
                            parentNavigatorKey: _rootKey,
                            pageBuilder: (context, state) =>
                                _formPage(state, GoalFormPage(goalId: state.pathParameters['id'])),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'preferences',
                    builder: (context, state) => const PreferencesPage(),
                  ),
                  GoRoute(path: 'appearance', builder: (context, state) => const AppearancePage()),
                  GoRoute(
                    path: 'exchange-rates',
                    builder: (context, state) => const ExchangeRatesPage(),
                  ),
                  GoRoute(
                    path: 'inbox',
                    builder: (context, state) => const InboxPage(),
                    routes: [
                      GoRoute(
                        path: 'paste',
                        parentNavigatorKey: _rootKey,
                        builder: (context, state) => PasteAlertPage(
                          args: state.extra is PasteAlertArgs
                              ? state.extra as PasteAlertArgs
                              : null,
                        ),
                      ),
                      GoRoute(
                        path: 'notifications',
                        // Only Android has a listener: elsewhere go to the inbox.
                        redirect: (context, state) =>
                            ref.read(notificationCaptureProvider).supported ? null : Routes.inbox,
                        builder: (context, state) => const NotificationSettingsPage(),
                      ),
                      GoRoute(
                        path: ':id/edit',
                        // The item travels in `extra`; a web reload loses it.
                        redirect: (context, state) =>
                            state.extra is PendingItem &&
                                ((state.extra! as PendingItem).draft != null ||
                                    (state.extra! as PendingItem).rawText != null)
                            ? null
                            : Routes.inbox,
                        builder: (context, state) =>
                            PendingEditPage(item: state.extra! as PendingItem),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'backup',
                    builder: (context, state) => const BackupPage(),
                    routes: [
                      GoRoute(
                        path: 'csv',
                        parentNavigatorKey: _rootKey,
                        builder: (context, state) => const CsvImportPage(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
