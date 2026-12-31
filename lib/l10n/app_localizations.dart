import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('es')];

  /// No description provided for @navHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// No description provided for @navTransactions.
  ///
  /// In es, this message translates to:
  /// **'Movimientos'**
  String get navTransactions;

  /// No description provided for @navAccounts.
  ///
  /// In es, this message translates to:
  /// **'Cuentas'**
  String get navAccounts;

  /// No description provided for @navReports.
  ///
  /// In es, this message translates to:
  /// **'Reportes'**
  String get navReports;

  /// No description provided for @navMore.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get navMore;

  /// No description provided for @privacyShow.
  ///
  /// In es, this message translates to:
  /// **'Mostrar montos'**
  String get privacyShow;

  /// No description provided for @privacyHide.
  ///
  /// In es, this message translates to:
  /// **'Ocultar montos'**
  String get privacyHide;

  /// No description provided for @amountHidden.
  ///
  /// In es, this message translates to:
  /// **'Monto oculto'**
  String get amountHidden;

  /// No description provided for @actionNewTransaction.
  ///
  /// In es, this message translates to:
  /// **'Nuevo movimiento'**
  String get actionNewTransaction;

  /// No description provided for @actionNew.
  ///
  /// In es, this message translates to:
  /// **'Nuevo'**
  String get actionNew;

  /// No description provided for @actionCreateAccount.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get actionCreateAccount;

  /// No description provided for @actionSeeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todos'**
  String get actionSeeAll;

  /// No description provided for @dashboardWelcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Bienvenido a Finan'**
  String get dashboardWelcomeTitle;

  /// No description provided for @dashboardWelcomeMessage.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primera cuenta para ver tu patrimonio, tus gastos del mes y los próximos pagos de tus tarjetas.'**
  String get dashboardWelcomeMessage;

  /// No description provided for @dashboardNetWorth.
  ///
  /// In es, this message translates to:
  /// **'Patrimonio neto'**
  String get dashboardNetWorth;

  /// No description provided for @dashboardMonthIncome.
  ///
  /// In es, this message translates to:
  /// **'Ingresos del mes'**
  String get dashboardMonthIncome;

  /// No description provided for @dashboardMonthExpenses.
  ///
  /// In es, this message translates to:
  /// **'Gastos del mes'**
  String get dashboardMonthExpenses;

  /// No description provided for @dashboardDueWeek.
  ///
  /// In es, this message translates to:
  /// **'Por pagar en 7 días'**
  String get dashboardDueWeek;

  /// No description provided for @dashboardFlow.
  ///
  /// In es, this message translates to:
  /// **'Ingresos y gastos, últimos 6 meses'**
  String get dashboardFlow;

  /// No description provided for @dashboardSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar movimientos'**
  String get dashboardSearch;

  /// No description provided for @dashboardAssets.
  ///
  /// In es, this message translates to:
  /// **'Lo que tienes'**
  String get dashboardAssets;

  /// No description provided for @dashboardLiabilities.
  ///
  /// In es, this message translates to:
  /// **'Lo que debes'**
  String get dashboardLiabilities;

  /// No description provided for @dashboardMissingRates.
  ///
  /// In es, this message translates to:
  /// **'Sin tasa para {currencies}: esas cuentas no se suman. Toca para registrar una tasa.'**
  String dashboardMissingRates(String currencies);

  /// No description provided for @dashboardByType.
  ///
  /// In es, this message translates to:
  /// **'Por tipo de cuenta ({currency})'**
  String dashboardByType(String currency);

  /// No description provided for @dashboardUpcomingPayments.
  ///
  /// In es, this message translates to:
  /// **'Próximos pagos de tarjetas'**
  String get dashboardUpcomingPayments;

  /// No description provided for @dueToday.
  ///
  /// In es, this message translates to:
  /// **'Vence hoy'**
  String get dueToday;

  /// No description provided for @dueTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Vence mañana'**
  String get dueTomorrow;

  /// No description provided for @loanAlertsTitle.
  ///
  /// In es, this message translates to:
  /// **'Préstamos por vencer'**
  String get loanAlertsTitle;

  /// No description provided for @loanAlertOverdue.
  ///
  /// In es, this message translates to:
  /// **'Vencida'**
  String get loanAlertOverdue;

  /// No description provided for @loanAlertPay.
  ///
  /// In es, this message translates to:
  /// **'Pago'**
  String get loanAlertPay;

  /// No description provided for @loanAlertLateFee.
  ///
  /// In es, this message translates to:
  /// **'Mora acumulada'**
  String get loanAlertLateFee;

  /// No description provided for @loanAlertCollect.
  ///
  /// In es, this message translates to:
  /// **'Cobro'**
  String get loanAlertCollect;

  /// No description provided for @loanAlertDueInDays.
  ///
  /// In es, this message translates to:
  /// **'Vence en {days} días'**
  String loanAlertDueInDays(int days);

  /// No description provided for @alertsTitle.
  ///
  /// In es, this message translates to:
  /// **'Alertas'**
  String get alertsTitle;

  /// No description provided for @savingsAlertGoalBehind.
  ///
  /// In es, this message translates to:
  /// **'Meta atrasada · {name}'**
  String savingsAlertGoalBehind(String name);

  /// No description provided for @savingsAlertGoalPastDeadline.
  ///
  /// In es, this message translates to:
  /// **'Meta con fecha pasada · {name}'**
  String savingsAlertGoalPastDeadline(String name);

  /// No description provided for @savingsAlertCertificateToday.
  ///
  /// In es, this message translates to:
  /// **'Certificado vence hoy · {name}'**
  String savingsAlertCertificateToday(String name);

  /// No description provided for @savingsAlertCertificateTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Certificado vence mañana · {name}'**
  String savingsAlertCertificateTomorrow(String name);

  /// No description provided for @savingsAlertCertificateDue.
  ///
  /// In es, this message translates to:
  /// **'Certificado vence en {days} días · {name}'**
  String savingsAlertCertificateDue(int days, String name);

  /// No description provided for @savingsNoticeGoalBehindTitle.
  ///
  /// In es, this message translates to:
  /// **'Meta atrasada'**
  String get savingsNoticeGoalBehindTitle;

  /// No description provided for @savingsNoticeGoalBehindBody.
  ///
  /// In es, this message translates to:
  /// **'{goalName}: vas por debajo del ritmo para llegar a tiempo'**
  String savingsNoticeGoalBehindBody(String goalName);

  /// No description provided for @savingsNoticeCertificateSoonTitle.
  ///
  /// In es, this message translates to:
  /// **'Certificado próximo a vencer'**
  String get savingsNoticeCertificateSoonTitle;

  /// No description provided for @savingsNoticeCertificateTodayTitle.
  ///
  /// In es, this message translates to:
  /// **'Un certificado vence hoy'**
  String get savingsNoticeCertificateTodayTitle;

  /// No description provided for @savingsNoticeCertificateBody.
  ///
  /// In es, this message translates to:
  /// **'{accountName}, vence el {date}'**
  String savingsNoticeCertificateBody(String accountName, String date);

  /// No description provided for @dueInDays.
  ///
  /// In es, this message translates to:
  /// **'Vence en {days} días · {date}'**
  String dueInDays(int days, String date);

  /// No description provided for @dashboardRecent.
  ///
  /// In es, this message translates to:
  /// **'Movimientos recientes'**
  String get dashboardRecent;

  /// No description provided for @dashboardNoTransactions.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay movimientos.'**
  String get dashboardNoTransactions;

  /// No description provided for @reportsTitle.
  ///
  /// In es, this message translates to:
  /// **'Reportes'**
  String get reportsTitle;

  /// No description provided for @reportsNote.
  ///
  /// In es, this message translates to:
  /// **'Montos en {currency}. Las transferencias y ajustes no cuentan como ingreso ni gasto.'**
  String reportsNote(String currency);

  /// No description provided for @reportsMonthly.
  ///
  /// In es, this message translates to:
  /// **'Ingresos y gastos por mes'**
  String get reportsMonthly;

  /// No description provided for @reportsChart.
  ///
  /// In es, this message translates to:
  /// **'Gráfico'**
  String get reportsChart;

  /// No description provided for @reportsTable.
  ///
  /// In es, this message translates to:
  /// **'Tabla'**
  String get reportsTable;

  /// No description provided for @income.
  ///
  /// In es, this message translates to:
  /// **'Ingresos'**
  String get income;

  /// No description provided for @expenses.
  ///
  /// In es, this message translates to:
  /// **'Gastos'**
  String get expenses;

  /// No description provided for @balance.
  ///
  /// In es, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @month.
  ///
  /// In es, this message translates to:
  /// **'Mes'**
  String get month;

  /// No description provided for @reportsEmptyPeriod.
  ///
  /// In es, this message translates to:
  /// **'Sin ingresos ni gastos en este periodo.'**
  String get reportsEmptyPeriod;

  /// No description provided for @reportsByCategory.
  ///
  /// In es, this message translates to:
  /// **'Gastos por categoría'**
  String get reportsByCategory;

  /// No description provided for @reportsNoExpenses.
  ///
  /// In es, this message translates to:
  /// **'Sin gastos en este periodo.'**
  String get reportsNoExpenses;

  /// No description provided for @reportsNoCategory.
  ///
  /// In es, this message translates to:
  /// **'Sin categoría'**
  String get reportsNoCategory;

  /// No description provided for @reportsDeletedCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría eliminada'**
  String get reportsDeletedCategory;

  /// No description provided for @transactionCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 movimiento} other{{count} movimientos}}'**
  String transactionCount(int count);

  /// No description provided for @reportsBySource.
  ///
  /// In es, this message translates to:
  /// **'Ingresos por fuente'**
  String get reportsBySource;

  /// No description provided for @reportsNoIncome.
  ///
  /// In es, this message translates to:
  /// **'Sin ingresos en este periodo.'**
  String get reportsNoIncome;

  /// No description provided for @reportsNoSource.
  ///
  /// In es, this message translates to:
  /// **'Sin fuente'**
  String get reportsNoSource;

  /// No description provided for @reportsDeletedSource.
  ///
  /// In es, this message translates to:
  /// **'Fuente eliminada'**
  String get reportsDeletedSource;

  /// No description provided for @reportsByCurrency.
  ///
  /// In es, this message translates to:
  /// **'Por moneda original'**
  String get reportsByCurrency;

  /// No description provided for @chartIncomeLegend.
  ///
  /// In es, this message translates to:
  /// **'Ingresos (sobre la línea)'**
  String get chartIncomeLegend;

  /// No description provided for @chartExpenseLegend.
  ///
  /// In es, this message translates to:
  /// **'Gastos (bajo la línea)'**
  String get chartExpenseLegend;

  /// No description provided for @chartTooltip.
  ///
  /// In es, this message translates to:
  /// **'Ingresos  {income}\nGastos    {expense}\nBalance   {balance}'**
  String chartTooltip(String income, String expense, String balance);

  /// No description provided for @periodThisMonth.
  ///
  /// In es, this message translates to:
  /// **'Este mes'**
  String get periodThisMonth;

  /// No description provided for @periodLastMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes pasado'**
  String get periodLastMonth;

  /// No description provided for @periodLast3Months.
  ///
  /// In es, this message translates to:
  /// **'Últimos 3 meses'**
  String get periodLast3Months;

  /// No description provided for @periodLast6Months.
  ///
  /// In es, this message translates to:
  /// **'Últimos 6 meses'**
  String get periodLast6Months;

  /// No description provided for @periodLast12Months.
  ///
  /// In es, this message translates to:
  /// **'Últimos 12 meses'**
  String get periodLast12Months;

  /// No description provided for @periodThisYear.
  ///
  /// In es, this message translates to:
  /// **'Este año'**
  String get periodThisYear;

  /// No description provided for @recurringDueNoticeTitle.
  ///
  /// In es, this message translates to:
  /// **'Hoy toca un movimiento recurrente'**
  String get recurringDueNoticeTitle;

  /// No description provided for @recurringDueNoticeAuto.
  ///
  /// In es, this message translates to:
  /// **'{name}, {date}. Finan lo registra al abrir la app.'**
  String recurringDueNoticeAuto(String name, String date);

  /// No description provided for @recurringDueNoticeAsk.
  ///
  /// In es, this message translates to:
  /// **'{name}, {date}. Confírmalo en Finan.'**
  String recurringDueNoticeAsk(String name, String date);

  /// No description provided for @recurringNoticeTitle.
  ///
  /// In es, this message translates to:
  /// **'Tienes un movimiento por confirmar'**
  String get recurringNoticeTitle;

  /// No description provided for @recurringNoticeBody.
  ///
  /// In es, this message translates to:
  /// **'{name}, {date}: {reason}'**
  String recurringNoticeBody(String name, String date, String reason);

  /// No description provided for @recurringNoticeLastChanceTitle.
  ///
  /// In es, this message translates to:
  /// **'Última oportunidad: se perderá en 48 h'**
  String get recurringNoticeLastChanceTitle;

  /// No description provided for @recurringNoticeLastChanceBody.
  ///
  /// In es, this message translates to:
  /// **'{name}, {date}, {amount}: {reason}'**
  String recurringNoticeLastChanceBody(String name, String date, String amount, String reason);

  /// No description provided for @recurringReasonPaused.
  ///
  /// In es, this message translates to:
  /// **'la regla estaba pausada'**
  String get recurringReasonPaused;

  /// No description provided for @recurringReasonAwaiting.
  ///
  /// In es, this message translates to:
  /// **'esperando tu confirmación'**
  String get recurringReasonAwaiting;

  /// No description provided for @recurringReasonMissingRate.
  ///
  /// In es, this message translates to:
  /// **'sin tasa {from}→{to}'**
  String recurringReasonMissingRate(String from, String to);

  /// No description provided for @recurringReasonStaleRate.
  ///
  /// In es, this message translates to:
  /// **'la tasa {from}→{to} es muy antigua'**
  String recurringReasonStaleRate(String from, String to);

  /// No description provided for @recurringReasonMissingToAmount.
  ///
  /// In es, this message translates to:
  /// **'falta el monto de destino'**
  String get recurringReasonMissingToAmount;

  /// No description provided for @recurringReasonAccountArchived.
  ///
  /// In es, this message translates to:
  /// **'cuenta archivada'**
  String get recurringReasonAccountArchived;

  /// No description provided for @recurringReasonAccountMissing.
  ///
  /// In es, this message translates to:
  /// **'cuenta no disponible'**
  String get recurringReasonAccountMissing;

  /// No description provided for @recurringReasonCategoryMissing.
  ///
  /// In es, this message translates to:
  /// **'categoría no disponible'**
  String get recurringReasonCategoryMissing;

  /// No description provided for @recurringReasonCurrencyMismatch.
  ///
  /// In es, this message translates to:
  /// **'la moneda de la cuenta cambió'**
  String get recurringReasonCurrencyMismatch;

  /// No description provided for @recurringReasonInvalid.
  ///
  /// In es, this message translates to:
  /// **'datos incompletos'**
  String get recurringReasonInvalid;

  /// No description provided for @loanNoticeInstallmentSoonTitle.
  ///
  /// In es, this message translates to:
  /// **'Cuota próxima a vencer'**
  String get loanNoticeInstallmentSoonTitle;

  /// No description provided for @loanNoticeInstallmentTodayTitle.
  ///
  /// In es, this message translates to:
  /// **'Una cuota vence hoy'**
  String get loanNoticeInstallmentTodayTitle;

  /// No description provided for @loanNoticeInstallmentBody.
  ///
  /// In es, this message translates to:
  /// **'{loanName}, {date}'**
  String loanNoticeInstallmentBody(String loanName, String date);

  /// No description provided for @loanNoticeCardSoonTitle.
  ///
  /// In es, this message translates to:
  /// **'Pago de tarjeta próximo'**
  String get loanNoticeCardSoonTitle;

  /// No description provided for @loanNoticeCardTodayTitle.
  ///
  /// In es, this message translates to:
  /// **'Hoy vence el pago de tarjeta'**
  String get loanNoticeCardTodayTitle;

  /// No description provided for @loanNoticeCardBody.
  ///
  /// In es, this message translates to:
  /// **'{cardName}, vence el {date}'**
  String loanNoticeCardBody(String cardName, String date);

  /// No description provided for @recurringTitle.
  ///
  /// In es, this message translates to:
  /// **'Recurrencias'**
  String get recurringTitle;

  /// No description provided for @recurringMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Alquiler, suscripciones, nómina y cuotas'**
  String get recurringMoreSubtitle;

  /// No description provided for @recurringNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva recurrencia'**
  String get recurringNew;

  /// No description provided for @recurringEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar recurrencia'**
  String get recurringEdit;

  /// No description provided for @recurringMakeRecurring.
  ///
  /// In es, this message translates to:
  /// **'Hacer recurrente'**
  String get recurringMakeRecurring;

  /// No description provided for @recurringAddAction.
  ///
  /// In es, this message translates to:
  /// **'Recurrencia'**
  String get recurringAddAction;

  /// No description provided for @recurringEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Automatiza lo que se repite'**
  String get recurringEmptyTitle;

  /// No description provided for @recurringEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Alquiler, suscripciones, nómina o cuotas: crea una recurrencia y Finan registra cada movimiento o te avisa para confirmarlo.'**
  String get recurringEmptyMessage;

  /// No description provided for @recurringEmptyAction.
  ///
  /// In es, this message translates to:
  /// **'Crear recurrencia'**
  String get recurringEmptyAction;

  /// No description provided for @recurringLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las recurrencias'**
  String get recurringLoadError;

  /// No description provided for @recurringGroupExpense.
  ///
  /// In es, this message translates to:
  /// **'Gastos'**
  String get recurringGroupExpense;

  /// No description provided for @recurringGroupIncome.
  ///
  /// In es, this message translates to:
  /// **'Ingresos'**
  String get recurringGroupIncome;

  /// No description provided for @recurringGroupTransfer.
  ///
  /// In es, this message translates to:
  /// **'Transferencias'**
  String get recurringGroupTransfer;

  /// No description provided for @recurringNextDue.
  ///
  /// In es, this message translates to:
  /// **'Próximo: {date}'**
  String recurringNextDue(String date);

  /// No description provided for @recurringNoNextDue.
  ///
  /// In es, this message translates to:
  /// **'Sin próximos vencimientos'**
  String get recurringNoNextDue;

  /// No description provided for @recurringModeAuto.
  ///
  /// In es, this message translates to:
  /// **'Automática'**
  String get recurringModeAuto;

  /// No description provided for @recurringModeAsk.
  ///
  /// In es, this message translates to:
  /// **'Por confirmar'**
  String get recurringModeAsk;

  /// No description provided for @recurringStatusPaused.
  ///
  /// In es, this message translates to:
  /// **'Pausada'**
  String get recurringStatusPaused;

  /// No description provided for @recurringStatusEnded.
  ///
  /// In es, this message translates to:
  /// **'Finalizada'**
  String get recurringStatusEnded;

  /// No description provided for @recurringPause.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get recurringPause;

  /// No description provided for @recurringResume.
  ///
  /// In es, this message translates to:
  /// **'Reanudar'**
  String get recurringResume;

  /// No description provided for @recurringDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get recurringDelete;

  /// No description provided for @recurringMenuTooltip.
  ///
  /// In es, this message translates to:
  /// **'Opciones de {name}'**
  String recurringMenuTooltip(String name);

  /// No description provided for @recurringPaused.
  ///
  /// In es, this message translates to:
  /// **'Recurrencia pausada'**
  String get recurringPaused;

  /// No description provided for @recurringResumed.
  ///
  /// In es, this message translates to:
  /// **'Recurrencia reanudada'**
  String get recurringResumed;

  /// No description provided for @recurringDeleted.
  ///
  /// In es, this message translates to:
  /// **'Recurrencia borrada'**
  String get recurringDeleted;

  /// No description provided for @recurringSaved.
  ///
  /// In es, this message translates to:
  /// **'Recurrencia guardada'**
  String get recurringSaved;

  /// No description provided for @recurringDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar recurrencia?'**
  String get recurringDeleteTitle;

  /// No description provided for @recurringDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se dejará de repetir \"{name}\". Los movimientos que ya se registraron se conservan.'**
  String recurringDeleteBody(String name);

  /// No description provided for @recurringBackdatedTitle.
  ///
  /// In es, this message translates to:
  /// **'Movimientos atrasados'**
  String get recurringBackdatedTitle;

  /// No description provided for @recurringBackdatedBody.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Se registrará 1 movimiento atrasado} other{Se registrarán {count} movimientos atrasados}}'**
  String recurringBackdatedBody(int count);

  /// No description provided for @recurringBackdatedConfirm.
  ///
  /// In es, this message translates to:
  /// **'Registrar y guardar'**
  String get recurringBackdatedConfirm;

  /// No description provided for @recurringCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get recurringCancel;

  /// No description provided for @recurringNotFound.
  ///
  /// In es, this message translates to:
  /// **'La recurrencia no existe'**
  String get recurringNotFound;

  /// No description provided for @recurringTransactionNotFound.
  ///
  /// In es, this message translates to:
  /// **'El movimiento no existe'**
  String get recurringTransactionNotFound;

  /// No description provided for @recurringFormLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el formulario'**
  String get recurringFormLoadError;

  /// No description provided for @recurringFieldName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get recurringFieldName;

  /// No description provided for @recurringFieldNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Netflix, Alquiler'**
  String get recurringFieldNameHint;

  /// No description provided for @recurringFieldAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get recurringFieldAmount;

  /// No description provided for @recurringFieldAmountSent.
  ///
  /// In es, this message translates to:
  /// **'Monto enviado'**
  String get recurringFieldAmountSent;

  /// No description provided for @recurringFieldAmountReceived.
  ///
  /// In es, this message translates to:
  /// **'Monto recibido'**
  String get recurringFieldAmountReceived;

  /// No description provided for @recurringFieldAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get recurringFieldAccount;

  /// No description provided for @recurringSelectAccount.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una cuenta'**
  String get recurringSelectAccount;

  /// No description provided for @recurringFieldFromAccount.
  ///
  /// In es, this message translates to:
  /// **'Desde la cuenta'**
  String get recurringFieldFromAccount;

  /// No description provided for @recurringFieldToAccount.
  ///
  /// In es, this message translates to:
  /// **'Hacia la cuenta'**
  String get recurringFieldToAccount;

  /// No description provided for @recurringFieldCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get recurringFieldCategory;

  /// No description provided for @recurringNoCategory.
  ///
  /// In es, this message translates to:
  /// **'Sin categoría'**
  String get recurringNoCategory;

  /// No description provided for @recurringFieldDescription.
  ///
  /// In es, this message translates to:
  /// **'Descripción (opcional)'**
  String get recurringFieldDescription;

  /// No description provided for @recurringKindExpense.
  ///
  /// In es, this message translates to:
  /// **'Gasto'**
  String get recurringKindExpense;

  /// No description provided for @recurringKindIncome.
  ///
  /// In es, this message translates to:
  /// **'Ingreso'**
  String get recurringKindIncome;

  /// No description provided for @recurringSectionSchedule.
  ///
  /// In es, this message translates to:
  /// **'Frecuencia'**
  String get recurringSectionSchedule;

  /// No description provided for @recurringFrequencyDaily.
  ///
  /// In es, this message translates to:
  /// **'Diaria'**
  String get recurringFrequencyDaily;

  /// No description provided for @recurringFrequencyWeekly.
  ///
  /// In es, this message translates to:
  /// **'Semanal'**
  String get recurringFrequencyWeekly;

  /// No description provided for @recurringFrequencyMonthly.
  ///
  /// In es, this message translates to:
  /// **'Mensual'**
  String get recurringFrequencyMonthly;

  /// No description provided for @recurringFrequencyYearly.
  ///
  /// In es, this message translates to:
  /// **'Anual'**
  String get recurringFrequencyYearly;

  /// No description provided for @recurringFieldFrequency.
  ///
  /// In es, this message translates to:
  /// **'Se repite'**
  String get recurringFieldFrequency;

  /// No description provided for @recurringFieldInterval.
  ///
  /// In es, this message translates to:
  /// **'Repetir cada'**
  String get recurringFieldInterval;

  /// No description provided for @recurringUnitDays.
  ///
  /// In es, this message translates to:
  /// **'días'**
  String get recurringUnitDays;

  /// No description provided for @recurringUnitWeeks.
  ///
  /// In es, this message translates to:
  /// **'semanas'**
  String get recurringUnitWeeks;

  /// No description provided for @recurringUnitMonths.
  ///
  /// In es, this message translates to:
  /// **'meses'**
  String get recurringUnitMonths;

  /// No description provided for @recurringUnitYears.
  ///
  /// In es, this message translates to:
  /// **'años'**
  String get recurringUnitYears;

  /// No description provided for @recurringFieldMonthDay.
  ///
  /// In es, this message translates to:
  /// **'Día del mes'**
  String get recurringFieldMonthDay;

  /// No description provided for @recurringMonthDayHelper.
  ///
  /// In es, this message translates to:
  /// **'Vacío: el día de la fecha de inicio'**
  String get recurringMonthDayHelper;

  /// No description provided for @recurringLastDay.
  ///
  /// In es, this message translates to:
  /// **'Último día del mes'**
  String get recurringLastDay;

  /// No description provided for @recurringFieldStart.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get recurringFieldStart;

  /// No description provided for @recurringFieldNoticeTime.
  ///
  /// In es, this message translates to:
  /// **'Hora del aviso (opcional)'**
  String get recurringFieldNoticeTime;

  /// No description provided for @recurringNoticeTimeHelper.
  ///
  /// In es, this message translates to:
  /// **'Sin hora, el aviso sale a las {time}. El movimiento se registra por fecha.'**
  String recurringNoticeTimeHelper(String time);

  /// No description provided for @recurringNoticeTimeLateHelper.
  ///
  /// In es, this message translates to:
  /// **'Sin hora, el aviso sale a las {time}. En este dispositivo puede llegar hasta una hora tarde. El movimiento se registra por fecha.'**
  String recurringNoticeTimeLateHelper(String time);

  /// No description provided for @recurringNoticesLateTitle.
  ///
  /// In es, this message translates to:
  /// **'Los avisos pueden llegar tarde'**
  String get recurringNoticesLateTitle;

  /// No description provided for @recurringNoticesLateBody.
  ///
  /// In es, this message translates to:
  /// **'Android puede retrasarlos hasta una hora. Si permites las alarmas exactas, llegan a la hora puesta.'**
  String get recurringNoticesLateBody;

  /// No description provided for @recurringNoticesLateAction.
  ///
  /// In es, this message translates to:
  /// **'Permitir'**
  String get recurringNoticesLateAction;

  /// No description provided for @recurringNoticesLateDismiss.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get recurringNoticesLateDismiss;

  /// No description provided for @recurringNoticeTimeClear.
  ///
  /// In es, this message translates to:
  /// **'Quitar la hora'**
  String get recurringNoticeTimeClear;

  /// No description provided for @recurringNoticesBlockedTitle.
  ///
  /// In es, this message translates to:
  /// **'Los avisos están desactivados'**
  String get recurringNoticesBlockedTitle;

  /// No description provided for @recurringNoticesBlockedBody.
  ///
  /// In es, this message translates to:
  /// **'Este dispositivo no deja que Finan te avise cuando toca un movimiento.'**
  String get recurringNoticesBlockedBody;

  /// No description provided for @recurringNoticesBlockedAction.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes'**
  String get recurringNoticesBlockedAction;

  /// No description provided for @recurringNextDueWithNotice.
  ///
  /// In es, this message translates to:
  /// **'Próximo: {date} · aviso {time}'**
  String recurringNextDueWithNotice(String date, String time);

  /// No description provided for @recurringStartFromTransaction.
  ///
  /// In es, this message translates to:
  /// **'El movimiento original cuenta como la primera vez'**
  String get recurringStartFromTransaction;

  /// No description provided for @recurringFieldEnd.
  ///
  /// In es, this message translates to:
  /// **'Termina'**
  String get recurringFieldEnd;

  /// No description provided for @recurringEndNever.
  ///
  /// In es, this message translates to:
  /// **'Nunca'**
  String get recurringEndNever;

  /// No description provided for @recurringEndOnDate.
  ///
  /// In es, this message translates to:
  /// **'En una fecha'**
  String get recurringEndOnDate;

  /// No description provided for @recurringEndAfterCount.
  ///
  /// In es, this message translates to:
  /// **'Después de N veces'**
  String get recurringEndAfterCount;

  /// No description provided for @recurringFieldEndDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha final'**
  String get recurringFieldEndDate;

  /// No description provided for @recurringFieldEndCount.
  ///
  /// In es, this message translates to:
  /// **'Número de veces'**
  String get recurringFieldEndCount;

  /// No description provided for @recurringSectionMode.
  ///
  /// In es, this message translates to:
  /// **'Al llegar la fecha'**
  String get recurringSectionMode;

  /// No description provided for @recurringModeAutoOption.
  ///
  /// In es, this message translates to:
  /// **'Registrar automáticamente'**
  String get recurringModeAutoOption;

  /// No description provided for @recurringModeAskOption.
  ///
  /// In es, this message translates to:
  /// **'Pedirme confirmación'**
  String get recurringModeAskOption;

  /// No description provided for @recurringTransferNote.
  ///
  /// In es, this message translates to:
  /// **'Las transferencias no cuentan como ingreso ni gasto.'**
  String get recurringTransferNote;

  /// No description provided for @recurringInvalidNumber.
  ///
  /// In es, this message translates to:
  /// **'Indica un número entero'**
  String get recurringInvalidNumber;

  /// No description provided for @recurringSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get recurringSave;

  /// No description provided for @recurringSaveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get recurringSaveChanges;

  /// No description provided for @scheduleEveryDay.
  ///
  /// In es, this message translates to:
  /// **'cada día'**
  String get scheduleEveryDay;

  /// No description provided for @scheduleEveryNDays.
  ///
  /// In es, this message translates to:
  /// **'cada {n} días'**
  String scheduleEveryNDays(int n);

  /// No description provided for @scheduleEveryWeek.
  ///
  /// In es, this message translates to:
  /// **'cada semana'**
  String get scheduleEveryWeek;

  /// No description provided for @scheduleEveryNWeeks.
  ///
  /// In es, this message translates to:
  /// **'cada {n} semanas'**
  String scheduleEveryNWeeks(int n);

  /// No description provided for @scheduleEveryMonthDay.
  ///
  /// In es, this message translates to:
  /// **'cada mes, día {day}'**
  String scheduleEveryMonthDay(String day);

  /// No description provided for @scheduleEveryNMonthsDay.
  ///
  /// In es, this message translates to:
  /// **'cada {n} meses, día {day}'**
  String scheduleEveryNMonthsDay(String day, int n);

  /// No description provided for @scheduleEveryMonthLast.
  ///
  /// In es, this message translates to:
  /// **'cada mes, último día'**
  String get scheduleEveryMonthLast;

  /// No description provided for @scheduleEveryNMonthsLast.
  ///
  /// In es, this message translates to:
  /// **'cada {n} meses, último día'**
  String scheduleEveryNMonthsLast(int n);

  /// No description provided for @scheduleEveryYearOn.
  ///
  /// In es, this message translates to:
  /// **'cada año, el {date}'**
  String scheduleEveryYearOn(String date);

  /// No description provided for @scheduleEveryNYearsOn.
  ///
  /// In es, this message translates to:
  /// **'cada {n} años, el {date}'**
  String scheduleEveryNYearsOn(String date, int n);

  /// No description provided for @scheduleEveryYearLast.
  ///
  /// In es, this message translates to:
  /// **'cada año, último día de {month}'**
  String scheduleEveryYearLast(String month);

  /// No description provided for @scheduleEveryNYearsLast.
  ///
  /// In es, this message translates to:
  /// **'cada {n} años, último día de {month}'**
  String scheduleEveryNYearsLast(String month, int n);

  /// No description provided for @upcomingTitle.
  ///
  /// In es, this message translates to:
  /// **'Próximos'**
  String get upcomingTitle;

  /// No description provided for @upcomingLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los próximos movimientos'**
  String get upcomingLoadError;

  /// No description provided for @upcomingPendingTitle.
  ///
  /// In es, this message translates to:
  /// **'Por confirmar'**
  String get upcomingPendingTitle;

  /// No description provided for @upcomingActionPost.
  ///
  /// In es, this message translates to:
  /// **'Registrar'**
  String get upcomingActionPost;

  /// No description provided for @upcomingActionEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get upcomingActionEdit;

  /// No description provided for @upcomingActionSkip.
  ///
  /// In es, this message translates to:
  /// **'Saltar'**
  String get upcomingActionSkip;

  /// No description provided for @upcomingResolvePreviousFirst.
  ///
  /// In es, this message translates to:
  /// **'Primero resuelve la ocurrencia anterior'**
  String get upcomingResolvePreviousFirst;

  /// No description provided for @upcomingNoticeSent.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Te avisamos 1 vez, no lo dejes pasar} other{Te avisamos {count} veces, no lo dejes pasar}}'**
  String upcomingNoticeSent(int count);

  /// No description provided for @upcomingPosted.
  ///
  /// In es, this message translates to:
  /// **'Movimiento registrado'**
  String get upcomingPosted;

  /// No description provided for @upcomingSkipped.
  ///
  /// In es, this message translates to:
  /// **'Ocurrencia omitida'**
  String get upcomingSkipped;

  /// No description provided for @upcomingPriceUp.
  ///
  /// In es, this message translates to:
  /// **'subió {percent} %'**
  String upcomingPriceUp(String percent);

  /// No description provided for @upcomingPriceDown.
  ///
  /// In es, this message translates to:
  /// **'bajó {percent} %'**
  String upcomingPriceDown(String percent);

  /// No description provided for @upcomingPriceChanged.
  ///
  /// In es, this message translates to:
  /// **'El monto de {name} {change}'**
  String upcomingPriceChanged(String name, String change);

  /// No description provided for @upcomingUpdateRuleAmount.
  ///
  /// In es, this message translates to:
  /// **'Actualizar monto de la regla'**
  String get upcomingUpdateRuleAmount;

  /// No description provided for @upcomingRuleUpdated.
  ///
  /// In es, this message translates to:
  /// **'Monto de la regla actualizado'**
  String get upcomingRuleUpdated;

  /// No description provided for @upcomingChartProjection.
  ///
  /// In es, this message translates to:
  /// **'Saldo'**
  String get upcomingChartProjection;

  /// No description provided for @upcomingChartCalendar.
  ///
  /// In es, this message translates to:
  /// **'Calendario'**
  String get upcomingChartCalendar;

  /// No description provided for @upcomingChartByCategory.
  ///
  /// In es, this message translates to:
  /// **'Categorías'**
  String get upcomingChartByCategory;

  /// No description provided for @upcomingChartAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get upcomingChartAccount;

  /// No description provided for @upcomingNegativeOn.
  ///
  /// In es, this message translates to:
  /// **'Quedaría en negativo el {date}'**
  String upcomingNegativeOn(String date);

  /// No description provided for @upcomingNoNegative.
  ///
  /// In es, this message translates to:
  /// **'Sin saldo negativo en los próximos 90 días'**
  String get upcomingNoNegative;

  /// No description provided for @upcomingNoAccounts.
  ///
  /// In es, this message translates to:
  /// **'Crea una cuenta para ver la proyección'**
  String get upcomingNoAccounts;

  /// No description provided for @upcomingHeatLess.
  ///
  /// In es, this message translates to:
  /// **'Menos'**
  String get upcomingHeatLess;

  /// No description provided for @upcomingHeatMore.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get upcomingHeatMore;

  /// No description provided for @upcomingHeatCell.
  ///
  /// In es, this message translates to:
  /// **'{date}: {amount}'**
  String upcomingHeatCell(String date, String amount);

  /// No description provided for @upcomingHeatNone.
  ///
  /// In es, this message translates to:
  /// **'sin salidas'**
  String get upcomingHeatNone;

  /// No description provided for @upcomingHeatSemantics.
  ///
  /// In es, this message translates to:
  /// **'Salidas por día de las próximas 13 semanas'**
  String get upcomingHeatSemantics;

  /// No description provided for @upcomingRange30.
  ///
  /// In es, this message translates to:
  /// **'30 días'**
  String get upcomingRange30;

  /// No description provided for @upcomingRange90.
  ///
  /// In es, this message translates to:
  /// **'90 días'**
  String get upcomingRange90;

  /// No description provided for @upcomingCategoriesEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay salidas previstas en este periodo'**
  String get upcomingCategoriesEmpty;

  /// No description provided for @upcomingMissingRates.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 salida sin tasa no se cuenta} other{{count} salidas sin tasa no se cuentan}}'**
  String upcomingMissingRates(int count);

  /// No description provided for @upcomingListTitle.
  ///
  /// In es, this message translates to:
  /// **'Próximos 90 días'**
  String get upcomingListTitle;

  /// No description provided for @upcomingListEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay vencimientos en los próximos 90 días'**
  String get upcomingListEmpty;

  /// No description provided for @upcomingInstallmentSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{date} · Cuota {seq}'**
  String upcomingInstallmentSubtitle(String date, int seq);

  /// No description provided for @upcomingInstallmentNoRate.
  ///
  /// In es, this message translates to:
  /// **'{date} · Cuota {seq} · sin tasa'**
  String upcomingInstallmentNoRate(String date, int seq);

  /// No description provided for @upcomingSubscriptionsTitle.
  ///
  /// In es, this message translates to:
  /// **'Suscripciones'**
  String get upcomingSubscriptionsTitle;

  /// No description provided for @upcomingSubscriptionsPerYear.
  ///
  /// In es, this message translates to:
  /// **'al año'**
  String get upcomingSubscriptionsPerYear;

  /// No description provided for @upcomingSubscriptionsTotal.
  ///
  /// In es, this message translates to:
  /// **'Total al año'**
  String get upcomingSubscriptionsTotal;

  /// No description provided for @upcomingWithoutRate.
  ///
  /// In es, this message translates to:
  /// **'{count} sin tasa'**
  String upcomingWithoutRate(int count);

  /// No description provided for @upcomingAutoSkippedLink.
  ///
  /// In es, this message translates to:
  /// **'Omitidas automáticamente'**
  String get upcomingAutoSkippedLink;

  /// No description provided for @upcomingAutoSkippedMessage.
  ///
  /// In es, this message translates to:
  /// **'Estas ocurrencias pasaron 47 días sin confirmar y se omitieron.'**
  String get upcomingAutoSkippedMessage;

  /// No description provided for @upcomingAutoSkippedEmpty.
  ///
  /// In es, this message translates to:
  /// **'Nada se ha omitido automáticamente'**
  String get upcomingAutoSkippedEmpty;

  /// No description provided for @upcomingWeekTitle.
  ///
  /// In es, this message translates to:
  /// **'Próximos 7 días'**
  String get upcomingWeekTitle;

  /// No description provided for @upcomingWeekOutflows.
  ///
  /// In es, this message translates to:
  /// **'Salidas'**
  String get upcomingWeekOutflows;

  /// No description provided for @upcomingWeekPending.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 por confirmar} other{{count} por confirmar}}'**
  String upcomingWeekPending(int count);

  /// No description provided for @upcomingWeekNegative.
  ///
  /// In es, this message translates to:
  /// **'{account} quedaría en negativo el {date}'**
  String upcomingWeekNegative(String account, String date);

  /// No description provided for @notificationChannelName.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get notificationChannelName;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In es, this message translates to:
  /// **'Avisos de recurrencias por confirmar'**
  String get notificationChannelDescription;

  /// No description provided for @transactionLoanTitle.
  ///
  /// In es, this message translates to:
  /// **'Movimiento de préstamo'**
  String get transactionLoanTitle;

  /// No description provided for @transactionLoanOwned.
  ///
  /// In es, this message translates to:
  /// **'Este movimiento pertenece a un préstamo. Se modifica desde el préstamo.'**
  String get transactionLoanOwned;

  /// No description provided for @loansTitle.
  ///
  /// In es, this message translates to:
  /// **'Préstamos'**
  String get loansTitle;

  /// No description provided for @loansMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Lo que debes y lo que te deben'**
  String get loansMoreSubtitle;

  /// No description provided for @loansTabPayable.
  ///
  /// In es, this message translates to:
  /// **'Debo'**
  String get loansTabPayable;

  /// No description provided for @loansTabReceivable.
  ///
  /// In es, this message translates to:
  /// **'Me deben'**
  String get loansTabReceivable;

  /// No description provided for @loansAdd.
  ///
  /// In es, this message translates to:
  /// **'Nuevo préstamo'**
  String get loansAdd;

  /// No description provided for @loansEmptyPayableTitle.
  ///
  /// In es, this message translates to:
  /// **'No tienes deudas registradas'**
  String get loansEmptyPayableTitle;

  /// No description provided for @loansEmptyReceivableTitle.
  ///
  /// In es, this message translates to:
  /// **'Nadie te debe por ahora'**
  String get loansEmptyReceivableTitle;

  /// No description provided for @loansEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Registra un préstamo para seguir sus cuotas y su saldo.'**
  String get loansEmptyMessage;

  /// No description provided for @loansLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los préstamos'**
  String get loansLoadError;

  /// No description provided for @loansSelectOne.
  ///
  /// In es, this message translates to:
  /// **'Selecciona un préstamo para ver su detalle'**
  String get loansSelectOne;

  /// No description provided for @loanNotFound.
  ///
  /// In es, this message translates to:
  /// **'No se encontró el préstamo'**
  String get loanNotFound;

  /// No description provided for @loanRemaining.
  ///
  /// In es, this message translates to:
  /// **'Saldo pendiente'**
  String get loanRemaining;

  /// No description provided for @loanPercentPaid.
  ///
  /// In es, this message translates to:
  /// **'{percent} % pagado'**
  String loanPercentPaid(int percent);

  /// No description provided for @loanNextInstallment.
  ///
  /// In es, this message translates to:
  /// **'Próxima cuota {date}'**
  String loanNextInstallment(String date);

  /// No description provided for @loanNoNextInstallment.
  ///
  /// In es, this message translates to:
  /// **'Sin cuotas pendientes'**
  String get loanNoNextInstallment;

  /// No description provided for @loanOpenEnded.
  ///
  /// In es, this message translates to:
  /// **'Sin plazo'**
  String get loanOpenEnded;

  /// No description provided for @loanStatusPaid.
  ///
  /// In es, this message translates to:
  /// **'Pagado'**
  String get loanStatusPaid;

  /// No description provided for @loanStatusWrittenOff.
  ///
  /// In es, this message translates to:
  /// **'Dado por perdido'**
  String get loanStatusWrittenOff;

  /// No description provided for @loanCounterparty.
  ///
  /// In es, this message translates to:
  /// **'Con {name}'**
  String loanCounterparty(String name);

  /// No description provided for @loanSummaryPrincipal.
  ///
  /// In es, this message translates to:
  /// **'Capital'**
  String get loanSummaryPrincipal;

  /// No description provided for @loanSummaryRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa anual'**
  String get loanSummaryRate;

  /// No description provided for @loanSummaryMethod.
  ///
  /// In es, this message translates to:
  /// **'Método'**
  String get loanSummaryMethod;

  /// No description provided for @loanSummaryTerm.
  ///
  /// In es, this message translates to:
  /// **'Plazo'**
  String get loanSummaryTerm;

  /// No description provided for @loanSummaryTermCount.
  ///
  /// In es, this message translates to:
  /// **'{count} cuotas'**
  String loanSummaryTermCount(int count);

  /// No description provided for @loanMethodNone.
  ///
  /// In es, this message translates to:
  /// **'Sin interés'**
  String get loanMethodNone;

  /// No description provided for @loanMethodFlat.
  ///
  /// In es, this message translates to:
  /// **'Interés plano'**
  String get loanMethodFlat;

  /// No description provided for @loanMethodFrench.
  ///
  /// In es, this message translates to:
  /// **'Cuota fija (francés)'**
  String get loanMethodFrench;

  /// No description provided for @loanMethodInterestOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo rédito'**
  String get loanMethodInterestOnly;

  /// No description provided for @loanFrequencyWeekly.
  ///
  /// In es, this message translates to:
  /// **'Semanal'**
  String get loanFrequencyWeekly;

  /// No description provided for @loanFrequencyBiweekly.
  ///
  /// In es, this message translates to:
  /// **'Quincenal'**
  String get loanFrequencyBiweekly;

  /// No description provided for @loanFrequencyMonthly.
  ///
  /// In es, this message translates to:
  /// **'Mensual'**
  String get loanFrequencyMonthly;

  /// No description provided for @loanFrequencyCustom.
  ///
  /// In es, this message translates to:
  /// **'Cada N días'**
  String get loanFrequencyCustom;

  /// No description provided for @loanScheduleTitle.
  ///
  /// In es, this message translates to:
  /// **'Calendario de cuotas'**
  String get loanScheduleTitle;

  /// No description provided for @loanInstallmentLabel.
  ///
  /// In es, this message translates to:
  /// **'Cuota {seq} · {date}'**
  String loanInstallmentLabel(int seq, String date);

  /// No description provided for @loanInstallmentDue.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get loanInstallmentDue;

  /// No description provided for @loanInstallmentPartial.
  ///
  /// In es, this message translates to:
  /// **'Parcial'**
  String get loanInstallmentPartial;

  /// No description provided for @loanInstallmentPaid.
  ///
  /// In es, this message translates to:
  /// **'Pagada'**
  String get loanInstallmentPaid;

  /// No description provided for @loanInstallmentSkipped.
  ///
  /// In es, this message translates to:
  /// **'Omitida'**
  String get loanInstallmentSkipped;

  /// No description provided for @loanInstallmentOverdue.
  ///
  /// In es, this message translates to:
  /// **'Vencida'**
  String get loanInstallmentOverdue;

  /// No description provided for @loanPaymentsTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial de pagos'**
  String get loanPaymentsTitle;

  /// No description provided for @loanPaymentsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay pagos'**
  String get loanPaymentsEmpty;

  /// No description provided for @loanPaymentInstallment.
  ///
  /// In es, this message translates to:
  /// **'Cuota'**
  String get loanPaymentInstallment;

  /// No description provided for @loanPaymentExtra.
  ///
  /// In es, this message translates to:
  /// **'Abono extra'**
  String get loanPaymentExtra;

  /// No description provided for @loanPaymentDisbursement.
  ///
  /// In es, this message translates to:
  /// **'Desembolso'**
  String get loanPaymentDisbursement;

  /// No description provided for @loanPaymentWriteOff.
  ///
  /// In es, this message translates to:
  /// **'Dado por perdido'**
  String get loanPaymentWriteOff;

  /// No description provided for @loanPaymentClosingCost.
  ///
  /// In es, this message translates to:
  /// **'Gastos de cierre'**
  String get loanPaymentClosingCost;

  /// No description provided for @loanActionPay.
  ///
  /// In es, this message translates to:
  /// **'Registrar pago'**
  String get loanActionPay;

  /// No description provided for @loanActionExtra.
  ///
  /// In es, this message translates to:
  /// **'Abono extra'**
  String get loanActionExtra;

  /// No description provided for @loanActionRepay.
  ///
  /// In es, this message translates to:
  /// **'Registrar abono'**
  String get loanActionRepay;

  /// No description provided for @loanActionWriteOff.
  ///
  /// In es, this message translates to:
  /// **'Dar por perdido'**
  String get loanActionWriteOff;

  /// No description provided for @loanActionUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer último pago'**
  String get loanActionUndo;

  /// No description provided for @loanDialogCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get loanDialogCancel;

  /// No description provided for @loanWriteOffTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Dar por perdido este préstamo?'**
  String get loanWriteOffTitle;

  /// No description provided for @loanWriteOffBody.
  ///
  /// In es, this message translates to:
  /// **'El saldo pendiente de \"{name}\" se ajustará a cero. No cuenta como gasto.'**
  String loanWriteOffBody(String name);

  /// No description provided for @loanWrittenOff.
  ///
  /// In es, this message translates to:
  /// **'Préstamo dado por perdido'**
  String get loanWrittenOff;

  /// No description provided for @loanUndoTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Deshacer el último pago?'**
  String get loanUndoTitle;

  /// No description provided for @loanUndoBody.
  ///
  /// In es, this message translates to:
  /// **'Se borrará el último pago registrado (aunque tenga una fecha anterior) con sus movimientos y la cuota volverá a su estado anterior.'**
  String get loanUndoBody;

  /// No description provided for @loanUndoConfirm.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get loanUndoConfirm;

  /// No description provided for @loanUndoTarget.
  ///
  /// In es, this message translates to:
  /// **'Pago del {date}'**
  String loanUndoTarget(String date);

  /// No description provided for @loanUndone.
  ///
  /// In es, this message translates to:
  /// **'Pago deshecho'**
  String get loanUndone;

  /// No description provided for @loanPayTitle.
  ///
  /// In es, this message translates to:
  /// **'Pagar cuota'**
  String get loanPayTitle;

  /// No description provided for @loanPayInstallment.
  ///
  /// In es, this message translates to:
  /// **'Cuota {seq} · vence {date}'**
  String loanPayInstallment(int seq, String date);

  /// No description provided for @loanPayAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get loanPayAmount;

  /// No description provided for @loanPaySplit.
  ///
  /// In es, this message translates to:
  /// **'Reparto'**
  String get loanPaySplit;

  /// No description provided for @loanPayFee.
  ///
  /// In es, this message translates to:
  /// **'Cargo'**
  String get loanPayFee;

  /// No description provided for @loanPayInterest.
  ///
  /// In es, this message translates to:
  /// **'Interés'**
  String get loanPayInterest;

  /// No description provided for @loanPayPrincipal.
  ///
  /// In es, this message translates to:
  /// **'Capital'**
  String get loanPayPrincipal;

  /// No description provided for @loanPayPartial.
  ///
  /// In es, this message translates to:
  /// **'La cuota quedará parcial. Faltará:'**
  String get loanPayPartial;

  /// No description provided for @loanPayExcess.
  ///
  /// In es, this message translates to:
  /// **'El excedente se aplicará como abono a capital:'**
  String get loanPayExcess;

  /// No description provided for @loanPayExcessCapped.
  ///
  /// In es, this message translates to:
  /// **'El excedente supera el capital pendiente; solo se ofrecerá como abono:'**
  String get loanPayExcessCapped;

  /// No description provided for @loanPayPartTooHigh.
  ///
  /// In es, this message translates to:
  /// **'Supera lo que falta de esta parte'**
  String get loanPayPartTooHigh;

  /// No description provided for @loanPaySplitMismatch.
  ///
  /// In es, this message translates to:
  /// **'El reparto debe sumar el monto (o lo que falta de la cuota)'**
  String get loanPaySplitMismatch;

  /// No description provided for @loanPayAccountAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto en {account}'**
  String loanPayAccountAmount(String account);

  /// No description provided for @loanPayAccountAmountHint.
  ///
  /// In es, this message translates to:
  /// **'Lo que salió o entró en la cuenta, en su moneda'**
  String get loanPayAccountAmountHint;

  /// No description provided for @loanPayAccountAmountRequired.
  ///
  /// In es, this message translates to:
  /// **'Indica cuánto salió o entró en la cuenta'**
  String get loanPayAccountAmountRequired;

  /// No description provided for @loanPayAccountAmountInvalid.
  ///
  /// In es, this message translates to:
  /// **'Revisa el monto en la cuenta: no corresponde a una tasa razonable'**
  String get loanPayAccountAmountInvalid;

  /// No description provided for @loanPayRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa {from} → {to}'**
  String loanPayRate(String from, String to);

  /// No description provided for @loanPayRateHint.
  ///
  /// In es, this message translates to:
  /// **'1 {from} = ? {to}. Se guarda con el movimiento y no cambia después.'**
  String loanPayRateHint(String from, String to);

  /// No description provided for @loanPayRateInvalid.
  ///
  /// In es, this message translates to:
  /// **'Indica una tasa válida'**
  String get loanPayRateInvalid;

  /// No description provided for @loanPayMissingRate.
  ///
  /// In es, this message translates to:
  /// **'No hay una tasa guardada para esa fecha'**
  String get loanPayMissingRate;

  /// No description provided for @loanPayDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha del pago'**
  String get loanPayDate;

  /// No description provided for @loanPayDateBeforeStart.
  ///
  /// In es, this message translates to:
  /// **'La fecha no puede ser anterior al inicio del préstamo'**
  String get loanPayDateBeforeStart;

  /// No description provided for @loanPayAmountRejected.
  ///
  /// In es, this message translates to:
  /// **'El monto debe ser mayor que cero y no superar lo pendiente'**
  String get loanPayAmountRejected;

  /// No description provided for @loanPayOverdueFirst.
  ///
  /// In es, this message translates to:
  /// **'Registra primero las cuotas vencidas'**
  String get loanPayOverdueFirst;

  /// No description provided for @loanPayNoAccount.
  ///
  /// In es, this message translates to:
  /// **'Elige la cuenta de pago del préstamo para registrar pagos'**
  String get loanPayNoAccount;

  /// No description provided for @loanPayNothingDue.
  ///
  /// In es, this message translates to:
  /// **'No hay cuotas pendientes'**
  String get loanPayNothingDue;

  /// No description provided for @loanPayFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo registrar el pago'**
  String get loanPayFailed;

  /// No description provided for @loanPaySave.
  ///
  /// In es, this message translates to:
  /// **'Guardar pago'**
  String get loanPaySave;

  /// No description provided for @loanPaySaved.
  ///
  /// In es, this message translates to:
  /// **'Pago registrado'**
  String get loanPaySaved;

  /// No description provided for @loanExtraTitle.
  ///
  /// In es, this message translates to:
  /// **'Abono extra a capital'**
  String get loanExtraTitle;

  /// No description provided for @loanExtraAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto a capital'**
  String get loanExtraAmount;

  /// No description provided for @loanExtraReduceTerm.
  ///
  /// In es, this message translates to:
  /// **'Reducir plazo'**
  String get loanExtraReduceTerm;

  /// No description provided for @loanExtraReduceTermHint.
  ///
  /// In es, this message translates to:
  /// **'Misma cuota, terminas antes'**
  String get loanExtraReduceTermHint;

  /// No description provided for @loanExtraLowerInstallment.
  ///
  /// In es, this message translates to:
  /// **'Bajar cuota'**
  String get loanExtraLowerInstallment;

  /// No description provided for @loanExtraLowerInstallmentHint.
  ///
  /// In es, this message translates to:
  /// **'Mismo plazo, cuotas menores'**
  String get loanExtraLowerInstallmentHint;

  /// No description provided for @loanExtraSaving.
  ///
  /// In es, this message translates to:
  /// **'Ahorro de interés:'**
  String get loanExtraSaving;

  /// No description provided for @loanExtraOverRemaining.
  ///
  /// In es, this message translates to:
  /// **'Supera el capital pendiente; se registrará como máximo:'**
  String get loanExtraOverRemaining;

  /// No description provided for @loanExtraSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar abono'**
  String get loanExtraSave;

  /// No description provided for @loanExtraSaved.
  ///
  /// In es, this message translates to:
  /// **'Abono registrado'**
  String get loanExtraSaved;

  /// No description provided for @loanRepayTitle.
  ///
  /// In es, this message translates to:
  /// **'Abono a un préstamo sin plazo'**
  String get loanRepayTitle;

  /// No description provided for @loanRepayPrincipal.
  ///
  /// In es, this message translates to:
  /// **'Capital'**
  String get loanRepayPrincipal;

  /// No description provided for @loanRepayInterest.
  ///
  /// In es, this message translates to:
  /// **'Interés (opcional)'**
  String get loanRepayInterest;

  /// No description provided for @loanEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar préstamo'**
  String get loanEdit;

  /// No description provided for @loanDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar préstamo'**
  String get loanDelete;

  /// No description provided for @loanDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar préstamo'**
  String get loanDeleteTitle;

  /// No description provided for @loanDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se eliminará \"{name}\" con sus cuotas, pagos y movimientos. Esta acción no se puede deshacer.'**
  String loanDeleteBody(String name);

  /// No description provided for @loanDeleteCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get loanDeleteCancel;

  /// No description provided for @loanDeleteConfirm.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get loanDeleteConfirm;

  /// No description provided for @loanDeleted.
  ///
  /// In es, this message translates to:
  /// **'Préstamo eliminado'**
  String get loanDeleted;

  /// No description provided for @loanSaved.
  ///
  /// In es, this message translates to:
  /// **'Préstamo guardado'**
  String get loanSaved;

  /// No description provided for @loanFormNew.
  ///
  /// In es, this message translates to:
  /// **'Nuevo préstamo'**
  String get loanFormNew;

  /// No description provided for @loanFormEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar préstamo'**
  String get loanFormEdit;

  /// No description provided for @loanFormSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar préstamo'**
  String get loanFormSave;

  /// No description provided for @loanFormSaveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get loanFormSaveChanges;

  /// No description provided for @loanFormLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el formulario'**
  String get loanFormLoadError;

  /// No description provided for @loanFormDirection.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get loanFormDirection;

  /// No description provided for @loanFormPayable.
  ///
  /// In es, this message translates to:
  /// **'Debo'**
  String get loanFormPayable;

  /// No description provided for @loanFormReceivable.
  ///
  /// In es, this message translates to:
  /// **'Me deben'**
  String get loanFormReceivable;

  /// No description provided for @loanFormName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get loanFormName;

  /// No description provided for @loanFormNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej.: Préstamo de la moto'**
  String get loanFormNameHint;

  /// No description provided for @loanFormCounterparty.
  ///
  /// In es, this message translates to:
  /// **'Persona o entidad (opcional)'**
  String get loanFormCounterparty;

  /// No description provided for @loanFormCurrency.
  ///
  /// In es, this message translates to:
  /// **'Moneda'**
  String get loanFormCurrency;

  /// No description provided for @loanFormPrincipal.
  ///
  /// In es, this message translates to:
  /// **'Capital'**
  String get loanFormPrincipal;

  /// No description provided for @loanFormRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa anual (%)'**
  String get loanFormRate;

  /// No description provided for @loanFormInvalidRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa no válida'**
  String get loanFormInvalidRate;

  /// No description provided for @loanFormOpenEnded.
  ///
  /// In es, this message translates to:
  /// **'Sin plazo'**
  String get loanFormOpenEnded;

  /// No description provided for @loanFormOpenEndedHint.
  ///
  /// In es, this message translates to:
  /// **'Sin cuotas fijas; registras abonos cuando quieras'**
  String get loanFormOpenEndedHint;

  /// No description provided for @loanFormMethod.
  ///
  /// In es, this message translates to:
  /// **'Método de interés'**
  String get loanFormMethod;

  /// No description provided for @loanFormTerm.
  ///
  /// In es, this message translates to:
  /// **'Número de cuotas'**
  String get loanFormTerm;

  /// No description provided for @loanFormInvalidTerm.
  ///
  /// In es, this message translates to:
  /// **'Número no válido'**
  String get loanFormInvalidTerm;

  /// No description provided for @loanFormFrequency.
  ///
  /// In es, this message translates to:
  /// **'Frecuencia'**
  String get loanFormFrequency;

  /// No description provided for @loanFormIntervalDays.
  ///
  /// In es, this message translates to:
  /// **'Días entre cuotas'**
  String get loanFormIntervalDays;

  /// No description provided for @loanFormStartOn.
  ///
  /// In es, this message translates to:
  /// **'Fecha de inicio'**
  String get loanFormStartOn;

  /// No description provided for @loanFormFirstDueOn.
  ///
  /// In es, this message translates to:
  /// **'Primera cuota'**
  String get loanFormFirstDueOn;

  /// No description provided for @loanFormPaymentAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta de pago'**
  String get loanFormPaymentAccount;

  /// No description provided for @loanFormNoAccount.
  ///
  /// In es, this message translates to:
  /// **'Sin cuenta'**
  String get loanFormNoAccount;

  /// No description provided for @loanFormDisbursement.
  ///
  /// In es, this message translates to:
  /// **'Registrar el desembolso en la cuenta'**
  String get loanFormDisbursement;

  /// No description provided for @loanFormDisbursementAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto en la moneda de la cuenta'**
  String get loanFormDisbursementAmount;

  /// No description provided for @loanFormAlreadyPaid.
  ///
  /// In es, this message translates to:
  /// **'Cuotas ya pagadas'**
  String get loanFormAlreadyPaid;

  /// No description provided for @loanFormAlreadyPaidHint.
  ///
  /// In es, this message translates to:
  /// **'Si el préstamo ya estaba en marcha'**
  String get loanFormAlreadyPaidHint;

  /// No description provided for @loanFormNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas (opcional)'**
  String get loanFormNotes;

  /// No description provided for @loanFormLocked.
  ///
  /// In es, this message translates to:
  /// **'Con pagos registrados solo puedes cambiar nombre, contraparte, cuenta de pago y notas.'**
  String get loanFormLocked;

  /// No description provided for @loanFormRatePeriod.
  ///
  /// In es, this message translates to:
  /// **'Tasa por período (%)'**
  String get loanFormRatePeriod;

  /// No description provided for @loanFormRateEntryAnnual.
  ///
  /// In es, this message translates to:
  /// **'Anual'**
  String get loanFormRateEntryAnnual;

  /// No description provided for @loanFormRateEntryPeriod.
  ///
  /// In es, this message translates to:
  /// **'Por período'**
  String get loanFormRateEntryPeriod;

  /// No description provided for @loanFormRateNotExact.
  ///
  /// In es, this message translates to:
  /// **'Esa tasa por período no equivale a una tasa anual exacta'**
  String get loanFormRateNotExact;

  /// No description provided for @loanFormInterestOnlyNotice.
  ///
  /// In es, this message translates to:
  /// **'Pagas solo el rédito (el interés) en cada período y el capital al final. No lleva plazo.'**
  String get loanFormInterestOnlyNotice;

  /// No description provided for @loanMoreTitle.
  ///
  /// In es, this message translates to:
  /// **'Más condiciones'**
  String get loanMoreTitle;

  /// No description provided for @loanClosingTitle.
  ///
  /// In es, this message translates to:
  /// **'Gastos de cierre'**
  String get loanClosingTitle;

  /// No description provided for @loanClosingAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto de los gastos de cierre'**
  String get loanClosingAmount;

  /// No description provided for @loanClosingPercent.
  ///
  /// In es, this message translates to:
  /// **'Calcular por porcentaje (%)'**
  String get loanClosingPercent;

  /// No description provided for @loanClosingMin.
  ///
  /// In es, this message translates to:
  /// **'Mínimo'**
  String get loanClosingMin;

  /// No description provided for @loanClosingMax.
  ///
  /// In es, this message translates to:
  /// **'Máximo'**
  String get loanClosingMax;

  /// No description provided for @loanClosingHint.
  ///
  /// In es, this message translates to:
  /// **'Se descuentan del capital que recibes y se pagan desde la cuenta de pago'**
  String get loanClosingHint;

  /// No description provided for @loanLateTitle.
  ///
  /// In es, this message translates to:
  /// **'Mora'**
  String get loanLateTitle;

  /// No description provided for @loanLateKind.
  ///
  /// In es, this message translates to:
  /// **'Recargo por mora'**
  String get loanLateKind;

  /// No description provided for @loanLateKindNone.
  ///
  /// In es, this message translates to:
  /// **'Sin recargo'**
  String get loanLateKindNone;

  /// No description provided for @loanLateKindPercent.
  ///
  /// In es, this message translates to:
  /// **'Porcentaje de la cuota atrasada'**
  String get loanLateKindPercent;

  /// No description provided for @loanLateKindFixed.
  ///
  /// In es, this message translates to:
  /// **'Monto fijo'**
  String get loanLateKindFixed;

  /// No description provided for @loanLateValuePercent.
  ///
  /// In es, this message translates to:
  /// **'Recargo (%)'**
  String get loanLateValuePercent;

  /// No description provided for @loanLateValueFixed.
  ///
  /// In es, this message translates to:
  /// **'Recargo (monto)'**
  String get loanLateValueFixed;

  /// No description provided for @loanLateGrace.
  ///
  /// In es, this message translates to:
  /// **'Días de gracia'**
  String get loanLateGrace;

  /// No description provided for @loanPrepayTitle.
  ///
  /// In es, this message translates to:
  /// **'Pago anticipado'**
  String get loanPrepayTitle;

  /// No description provided for @loanPrepayPercent.
  ///
  /// In es, this message translates to:
  /// **'Penalidad sobre el capital abonado (%)'**
  String get loanPrepayPercent;

  /// No description provided for @loanPrepayMonths.
  ///
  /// In es, this message translates to:
  /// **'Aplica durante los primeros (meses)'**
  String get loanPrepayMonths;

  /// No description provided for @loanPrepayMonthsHint.
  ///
  /// In es, this message translates to:
  /// **'Vacío: aplica siempre'**
  String get loanPrepayMonthsHint;

  /// No description provided for @loanCollateralTitle.
  ///
  /// In es, this message translates to:
  /// **'Garantía'**
  String get loanCollateralTitle;

  /// No description provided for @loanCollateralKind.
  ///
  /// In es, this message translates to:
  /// **'Tipo de garantía'**
  String get loanCollateralKind;

  /// No description provided for @loanCollateralNone.
  ///
  /// In es, this message translates to:
  /// **'Sin garantía'**
  String get loanCollateralNone;

  /// No description provided for @loanCollateralProperty.
  ///
  /// In es, this message translates to:
  /// **'Propiedad'**
  String get loanCollateralProperty;

  /// No description provided for @loanCollateralVehicle.
  ///
  /// In es, this message translates to:
  /// **'Vehículo'**
  String get loanCollateralVehicle;

  /// No description provided for @loanCollateralSavings.
  ///
  /// In es, this message translates to:
  /// **'Ahorros'**
  String get loanCollateralSavings;

  /// No description provided for @loanCollateralOther.
  ///
  /// In es, this message translates to:
  /// **'Otra'**
  String get loanCollateralOther;

  /// No description provided for @loanCollateralNote.
  ///
  /// In es, this message translates to:
  /// **'Detalle de la garantía (opcional)'**
  String get loanCollateralNote;

  /// No description provided for @loanGuaranteeAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta de ahorro'**
  String get loanGuaranteeAccount;

  /// No description provided for @loanGuaranteeAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto en garantía'**
  String get loanGuaranteeAmount;

  /// No description provided for @loanGuaranteePickAccount.
  ///
  /// In es, this message translates to:
  /// **'Elige la cuenta de ahorro'**
  String get loanGuaranteePickAccount;

  /// No description provided for @loanGuaranteeAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar otra cuenta'**
  String get loanGuaranteeAdd;

  /// No description provided for @loanGuaranteeRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar cuenta'**
  String get loanGuaranteeRemove;

  /// No description provided for @loanGuaranteeNoAccounts.
  ///
  /// In es, this message translates to:
  /// **'No tienes cuentas de ahorro para dar en garantía'**
  String get loanGuaranteeNoAccounts;

  /// No description provided for @loanInsuranceTitle.
  ///
  /// In es, this message translates to:
  /// **'Seguros'**
  String get loanInsuranceTitle;

  /// No description provided for @loanInsuranceAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar seguro'**
  String get loanInsuranceAdd;

  /// No description provided for @loanInsuranceRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar seguro'**
  String get loanInsuranceRemove;

  /// No description provided for @loanInsuranceKind.
  ///
  /// In es, this message translates to:
  /// **'Tipo de seguro'**
  String get loanInsuranceKind;

  /// No description provided for @loanInsuranceKindLife.
  ///
  /// In es, this message translates to:
  /// **'Seguro de vida'**
  String get loanInsuranceKindLife;

  /// No description provided for @loanInsuranceKindFire.
  ///
  /// In es, this message translates to:
  /// **'Seguro de incendio'**
  String get loanInsuranceKindFire;

  /// No description provided for @loanInsuranceKindVehicle.
  ///
  /// In es, this message translates to:
  /// **'Seguro de vehículo'**
  String get loanInsuranceKindVehicle;

  /// No description provided for @loanInsuranceKindOther.
  ///
  /// In es, this message translates to:
  /// **'Otro seguro'**
  String get loanInsuranceKindOther;

  /// No description provided for @loanInsuranceLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre (opcional)'**
  String get loanInsuranceLabel;

  /// No description provided for @loanInsuranceAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto por cuota'**
  String get loanInsuranceAmount;

  /// No description provided for @loanInsuranceUntil.
  ///
  /// In es, this message translates to:
  /// **'Terminó el {date}'**
  String loanInsuranceUntil(String date);

  /// No description provided for @loanInsuranceFrom.
  ///
  /// In es, this message translates to:
  /// **'Desde'**
  String get loanInsuranceFrom;

  /// No description provided for @loanPreviewInstallment.
  ///
  /// In es, this message translates to:
  /// **'Cuota'**
  String get loanPreviewInstallment;

  /// No description provided for @loanPreviewInsurance.
  ///
  /// In es, this message translates to:
  /// **'Seguro'**
  String get loanPreviewInsurance;

  /// No description provided for @loanPreviewReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibes'**
  String get loanPreviewReceived;

  /// No description provided for @loanPreviewTotalToPay.
  ///
  /// In es, this message translates to:
  /// **'Pagarás en total'**
  String get loanPreviewTotalToPay;

  /// No description provided for @loanPreviewTitle.
  ///
  /// In es, this message translates to:
  /// **'Vista previa del calendario'**
  String get loanPreviewTitle;

  /// No description provided for @loanPreviewEmpty.
  ///
  /// In es, this message translates to:
  /// **'Completa capital, tasa y plazo para ver las cuotas'**
  String get loanPreviewEmpty;

  /// No description provided for @loanPreviewRow.
  ///
  /// In es, this message translates to:
  /// **'Cuota {seq} · {date}'**
  String loanPreviewRow(int seq, String date);

  /// No description provided for @loanPreviewTotalInterest.
  ///
  /// In es, this message translates to:
  /// **'Interés total'**
  String get loanPreviewTotalInterest;

  /// No description provided for @loanPreviewMore.
  ///
  /// In es, this message translates to:
  /// **'y {count} cuotas más'**
  String loanPreviewMore(int count);

  /// No description provided for @backupPreviewTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Importar este respaldo?'**
  String get backupPreviewTitle;

  /// No description provided for @backupPreviewRestore.
  ///
  /// In es, this message translates to:
  /// **'Este dispositivo no tiene datos: se restaurará el respaldo tal cual.'**
  String get backupPreviewRestore;

  /// No description provided for @backupPreviewMerge.
  ///
  /// In es, this message translates to:
  /// **'Se combinará con tus datos. Si un registro existe en ambos lados, se conserva la versión editada más recientemente.'**
  String get backupPreviewMerge;

  /// No description provided for @backupPreviewCounts.
  ///
  /// In es, this message translates to:
  /// **'{inserted} nuevos · {updated} act. · {skipped} sin cambios'**
  String backupPreviewCounts(int inserted, int updated, int skipped);

  /// No description provided for @backupImportLoansReplaced.
  ///
  /// In es, this message translates to:
  /// **'El respaldo tiene una versión más reciente de {loans, plural, =1{1 préstamo} other{{loans} préstamos}}: se reemplazarán sus pagos ({payments}) y movimientos ({transactions}) de este dispositivo por los del respaldo.'**
  String backupImportLoansReplaced(int loans, int payments, int transactions);

  /// No description provided for @backupPreviewCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get backupPreviewCancel;

  /// No description provided for @backupPreviewConfirm.
  ///
  /// In es, this message translates to:
  /// **'Importar'**
  String get backupPreviewConfirm;

  /// No description provided for @backupImported.
  ///
  /// In es, this message translates to:
  /// **'Importado: {inserted} nuevos, {updated} actualizados'**
  String backupImported(int inserted, int updated);

  /// No description provided for @backupImportedLoansReplaced.
  ///
  /// In es, this message translates to:
  /// **'préstamos reemplazados: {loans} ({payments} pagos, {transactions} movimientos)'**
  String backupImportedLoansReplaced(int loans, int payments, int transactions);

  /// No description provided for @savingsSection.
  ///
  /// In es, this message translates to:
  /// **'Rendimiento'**
  String get savingsSection;

  /// No description provided for @savingsEnable.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta genera intereses'**
  String get savingsEnable;

  /// No description provided for @savingsEnableHint.
  ///
  /// In es, this message translates to:
  /// **'La app estima lo que ganas; el interés real lo registras tú.'**
  String get savingsEnableHint;

  /// No description provided for @savingsInstitution.
  ///
  /// In es, this message translates to:
  /// **'Tipo de entidad'**
  String get savingsInstitution;

  /// No description provided for @savingsInstitutionBank.
  ///
  /// In es, this message translates to:
  /// **'Banco'**
  String get savingsInstitutionBank;

  /// No description provided for @savingsInstitutionAssociation.
  ///
  /// In es, this message translates to:
  /// **'Asociación de ahorros y préstamos'**
  String get savingsInstitutionAssociation;

  /// No description provided for @savingsInstitutionCooperative.
  ///
  /// In es, this message translates to:
  /// **'Cooperativa'**
  String get savingsInstitutionCooperative;

  /// No description provided for @savingsInstitutionOther.
  ///
  /// In es, this message translates to:
  /// **'Otra'**
  String get savingsInstitutionOther;

  /// No description provided for @savingsKind.
  ///
  /// In es, this message translates to:
  /// **'Tipo de ahorro'**
  String get savingsKind;

  /// No description provided for @savingsKindDemand.
  ///
  /// In es, this message translates to:
  /// **'A la vista (retirable)'**
  String get savingsKindDemand;

  /// No description provided for @savingsKindContributions.
  ///
  /// In es, this message translates to:
  /// **'Aportaciones'**
  String get savingsKindContributions;

  /// No description provided for @savingsKindProgrammed.
  ///
  /// In es, this message translates to:
  /// **'Programado'**
  String get savingsKindProgrammed;

  /// No description provided for @savingsKindChristmas.
  ///
  /// In es, this message translates to:
  /// **'Navideño'**
  String get savingsKindChristmas;

  /// No description provided for @savingsKindCertificate.
  ///
  /// In es, this message translates to:
  /// **'Certificado financiero'**
  String get savingsKindCertificate;

  /// No description provided for @savingsRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa anual (%)'**
  String get savingsRate;

  /// No description provided for @savingsRateHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. 6,50'**
  String get savingsRateHint;

  /// No description provided for @savingsRateFrom.
  ///
  /// In es, this message translates to:
  /// **'Vigente desde'**
  String get savingsRateFrom;

  /// No description provided for @savingsRateEditHint.
  ///
  /// In es, this message translates to:
  /// **'Para cambiar la tasa usa «Nueva tasa desde…» en el detalle de la cuenta.'**
  String get savingsRateEditHint;

  /// No description provided for @savingsCompounding.
  ///
  /// In es, this message translates to:
  /// **'Capitalización'**
  String get savingsCompounding;

  /// No description provided for @savingsCompoundingNone.
  ///
  /// In es, this message translates to:
  /// **'Interés simple'**
  String get savingsCompoundingNone;

  /// No description provided for @savingsCompoundingMonthly.
  ///
  /// In es, this message translates to:
  /// **'Mensual'**
  String get savingsCompoundingMonthly;

  /// No description provided for @savingsCompoundingQuarterly.
  ///
  /// In es, this message translates to:
  /// **'Trimestral'**
  String get savingsCompoundingQuarterly;

  /// No description provided for @savingsCompoundingAnnual.
  ///
  /// In es, this message translates to:
  /// **'Anual'**
  String get savingsCompoundingAnnual;

  /// No description provided for @savingsCompoundingAtMaturity.
  ///
  /// In es, this message translates to:
  /// **'Al vencimiento'**
  String get savingsCompoundingAtMaturity;

  /// No description provided for @savingsDayCount.
  ///
  /// In es, this message translates to:
  /// **'Base de días'**
  String get savingsDayCount;

  /// No description provided for @savingsDayCountValue.
  ///
  /// In es, this message translates to:
  /// **'{days} días'**
  String savingsDayCountValue(int days);

  /// No description provided for @savingsWithholding.
  ///
  /// In es, this message translates to:
  /// **'Retención de ISR (%)'**
  String get savingsWithholding;

  /// No description provided for @savingsLockedUntil.
  ///
  /// In es, this message translates to:
  /// **'Bloqueado hasta'**
  String get savingsLockedUntil;

  /// No description provided for @savingsChristmasHint.
  ///
  /// In es, this message translates to:
  /// **'Interés simple; se entrega el 15 de diciembre.'**
  String get savingsChristmasHint;

  /// No description provided for @savingsContributionsHint.
  ///
  /// In es, this message translates to:
  /// **'Las aportaciones no se pueden retirar; los excedentes anuales los registras tú.'**
  String get savingsContributionsHint;

  /// No description provided for @savingsCertStartOn.
  ///
  /// In es, this message translates to:
  /// **'Fecha de inicio'**
  String get savingsCertStartOn;

  /// No description provided for @savingsCertTerm.
  ///
  /// In es, this message translates to:
  /// **'Plazo (meses)'**
  String get savingsCertTerm;

  /// No description provided for @savingsCertAutoRenew.
  ///
  /// In es, this message translates to:
  /// **'Renovación automática'**
  String get savingsCertAutoRenew;

  /// No description provided for @savingsCertPayout.
  ///
  /// In es, this message translates to:
  /// **'Destino del interés'**
  String get savingsCertPayout;

  /// No description provided for @savingsCertPayoutReinvest.
  ///
  /// In es, this message translates to:
  /// **'Reinvertir'**
  String get savingsCertPayoutReinvest;

  /// No description provided for @savingsCertPayoutAccount.
  ///
  /// In es, this message translates to:
  /// **'Pagar a una cuenta'**
  String get savingsCertPayoutAccount;

  /// No description provided for @savingsCertPayoutAccountField.
  ///
  /// In es, this message translates to:
  /// **'Cuenta de pago del interés'**
  String get savingsCertPayoutAccountField;

  /// No description provided for @savingsCertPenalty.
  ///
  /// In es, this message translates to:
  /// **'Penalidad por cancelar antes (%)'**
  String get savingsCertPenalty;

  /// No description provided for @savingsCertPenaltyHint.
  ///
  /// In es, this message translates to:
  /// **'Parte del interés ganado que se pierde'**
  String get savingsCertPenaltyHint;

  /// No description provided for @savingsErrorAccount.
  ///
  /// In es, this message translates to:
  /// **'El rendimiento solo aplica a cuentas de ahorro'**
  String get savingsErrorAccount;

  /// No description provided for @savingsErrorRate.
  ///
  /// In es, this message translates to:
  /// **'Escribe una tasa entre 0 y 1000 %, con hasta dos decimales'**
  String get savingsErrorRate;

  /// No description provided for @savingsErrorRateFrom.
  ///
  /// In es, this message translates to:
  /// **'Fecha de vigencia no válida'**
  String get savingsErrorRateFrom;

  /// No description provided for @savingsErrorRateDuplicate.
  ///
  /// In es, this message translates to:
  /// **'Ya hay una tasa desde esa fecha'**
  String get savingsErrorRateDuplicate;

  /// No description provided for @savingsErrorWithholding.
  ///
  /// In es, this message translates to:
  /// **'La retención debe estar entre 0 y 100 %'**
  String get savingsErrorWithholding;

  /// No description provided for @savingsErrorCompounding.
  ///
  /// In es, this message translates to:
  /// **'Esa capitalización no aplica a este tipo de ahorro'**
  String get savingsErrorCompounding;

  /// No description provided for @savingsErrorTerm.
  ///
  /// In es, this message translates to:
  /// **'El plazo debe estar entre 1 y {max} meses'**
  String savingsErrorTerm(int max);

  /// No description provided for @savingsErrorPenalty.
  ///
  /// In es, this message translates to:
  /// **'La penalidad debe estar entre 0 y 100 %'**
  String get savingsErrorPenalty;

  /// No description provided for @savingsErrorPayoutAccount.
  ///
  /// In es, this message translates to:
  /// **'Elige otra cuenta para el pago del interés'**
  String get savingsErrorPayoutAccount;

  /// No description provided for @savingsErrorLockedUntil.
  ///
  /// In es, this message translates to:
  /// **'La fecha de bloqueo debe ser posterior a la apertura'**
  String get savingsErrorLockedUntil;

  /// No description provided for @savingsErrorDayCount.
  ///
  /// In es, this message translates to:
  /// **'La base de días debe ser 360 o 365'**
  String get savingsErrorDayCount;

  /// No description provided for @savingsErrorStartOn.
  ///
  /// In es, this message translates to:
  /// **'Fecha de inicio no válida'**
  String get savingsErrorStartOn;

  /// No description provided for @savingsErrorGeneric.
  ///
  /// In es, this message translates to:
  /// **'Revisa los datos del rendimiento'**
  String get savingsErrorGeneric;

  /// No description provided for @savingsYieldTitle.
  ///
  /// In es, this message translates to:
  /// **'Rendimiento'**
  String get savingsYieldTitle;

  /// No description provided for @savingsAddYield.
  ///
  /// In es, this message translates to:
  /// **'Configurar rendimiento'**
  String get savingsAddYield;

  /// No description provided for @savingsCurrentRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa vigente'**
  String get savingsCurrentRate;

  /// No description provided for @savingsRatePerYear.
  ///
  /// In es, this message translates to:
  /// **'{rate} anual'**
  String savingsRatePerYear(String rate);

  /// No description provided for @savingsMonthEstimate.
  ///
  /// In es, this message translates to:
  /// **'Interés estimado este mes'**
  String get savingsMonthEstimate;

  /// No description provided for @savingsNetOfWithholding.
  ///
  /// In es, this message translates to:
  /// **'Neto de retención ({rate})'**
  String savingsNetOfWithholding(String rate);

  /// No description provided for @savingsRateHistory.
  ///
  /// In es, this message translates to:
  /// **'Historial de tasas'**
  String get savingsRateHistory;

  /// No description provided for @savingsRateSince.
  ///
  /// In es, this message translates to:
  /// **'Desde {date}'**
  String savingsRateSince(String date);

  /// No description provided for @savingsNewRate.
  ///
  /// In es, this message translates to:
  /// **'Nueva tasa desde…'**
  String get savingsNewRate;

  /// No description provided for @savingsNewRateTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva tasa'**
  String get savingsNewRateTitle;

  /// No description provided for @savingsNewRateHint.
  ///
  /// In es, this message translates to:
  /// **'La tasa anterior queda en el historial.'**
  String get savingsNewRateHint;

  /// No description provided for @savingsNewRateSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar tasa'**
  String get savingsNewRateSave;

  /// No description provided for @savingsNewRateCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get savingsNewRateCancel;

  /// No description provided for @savingsNewRateSaved.
  ///
  /// In es, this message translates to:
  /// **'Tasa agregada'**
  String get savingsNewRateSaved;

  /// No description provided for @savingsComparisonTitle.
  ///
  /// In es, this message translates to:
  /// **'Estimado vs. real (6 meses)'**
  String get savingsComparisonTitle;

  /// No description provided for @savingsComparisonMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes'**
  String get savingsComparisonMonth;

  /// No description provided for @savingsComparisonEstimated.
  ///
  /// In es, this message translates to:
  /// **'Estimado'**
  String get savingsComparisonEstimated;

  /// No description provided for @savingsComparisonReal.
  ///
  /// In es, this message translates to:
  /// **'Real'**
  String get savingsComparisonReal;

  /// No description provided for @savingsComparisonClosingNote.
  ///
  /// In es, this message translates to:
  /// **'Tu entidad acredita el interés solo en el mes de cierre: los demás meses el real sale en 0. El estimado se calcula mes a mes.'**
  String get savingsComparisonClosingNote;

  /// No description provided for @savingsRegisterInterest.
  ///
  /// In es, this message translates to:
  /// **'Registrar interés real'**
  String get savingsRegisterInterest;

  /// No description provided for @savingsInterestDescription.
  ///
  /// In es, this message translates to:
  /// **'Intereses'**
  String get savingsInterestDescription;

  /// No description provided for @savingsCooperativeNotice.
  ///
  /// In es, this message translates to:
  /// **'Las cooperativas no están cubiertas por el Fondo de Contingencia'**
  String get savingsCooperativeNotice;

  /// No description provided for @savingsChristmasAccrued.
  ///
  /// In es, this message translates to:
  /// **'Acumulado del ciclo navideño'**
  String get savingsChristmasAccrued;

  /// No description provided for @savingsChristmasDeliver.
  ///
  /// In es, this message translates to:
  /// **'a entregar el 15 de diciembre'**
  String get savingsChristmasDeliver;

  /// No description provided for @savingsLockContributions.
  ///
  /// In es, this message translates to:
  /// **'Aportaciones: no se pueden retirar'**
  String get savingsLockContributions;

  /// No description provided for @savingsLockProgrammed.
  ///
  /// In es, this message translates to:
  /// **'Bloqueada hasta el {date}'**
  String savingsLockProgrammed(String date);

  /// No description provided for @savingsProjectionTitle.
  ///
  /// In es, this message translates to:
  /// **'Proyección'**
  String get savingsProjectionTitle;

  /// No description provided for @savingsProjectionHint.
  ///
  /// In es, this message translates to:
  /// **'Desde el saldo actual, con la tasa de hoy y neta de retención. Estos campos no se guardan.'**
  String get savingsProjectionHint;

  /// No description provided for @savingsProjectionContribution.
  ///
  /// In es, this message translates to:
  /// **'Aporte mensual (opcional)'**
  String get savingsProjectionContribution;

  /// No description provided for @savingsProjectionCustom.
  ///
  /// In es, this message translates to:
  /// **'Otro plazo (meses)'**
  String get savingsProjectionCustom;

  /// No description provided for @savingsProjectionCustomError.
  ///
  /// In es, this message translates to:
  /// **'Escribe un plazo de 1 a {max} meses'**
  String savingsProjectionCustomError(int max);

  /// No description provided for @savingsProjectionMonths.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 mes} other{{count} meses}}'**
  String savingsProjectionMonths(int count);

  /// No description provided for @savingsProjectionBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo'**
  String get savingsProjectionBalance;

  /// No description provided for @savingsProjectionInterest.
  ///
  /// In es, this message translates to:
  /// **'Interés neto'**
  String get savingsProjectionInterest;

  /// No description provided for @savingsProjectionOutOfRange.
  ///
  /// In es, this message translates to:
  /// **'fuera de rango'**
  String get savingsProjectionOutOfRange;

  /// No description provided for @certificateTitle.
  ///
  /// In es, this message translates to:
  /// **'Certificado'**
  String get certificateTitle;

  /// No description provided for @certificatePrincipal.
  ///
  /// In es, this message translates to:
  /// **'Monto del plazo'**
  String get certificatePrincipal;

  /// No description provided for @certificateMaturity.
  ///
  /// In es, this message translates to:
  /// **'Vence'**
  String get certificateMaturity;

  /// No description provided for @certificateDaysLeft.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Vence hoy} =1{Falta 1 día} other{Faltan {count} días}}'**
  String certificateDaysLeft(int count);

  /// No description provided for @certificateRenewed.
  ///
  /// In es, this message translates to:
  /// **'Renovado automáticamente: plazo desde el {date}'**
  String certificateRenewed(String date);

  /// No description provided for @certificateMatured.
  ///
  /// In es, this message translates to:
  /// **'Vencido: decide qué hacer con el dinero'**
  String get certificateMatured;

  /// No description provided for @certificateGross.
  ///
  /// In es, this message translates to:
  /// **'Interés bruto al vencer'**
  String get certificateGross;

  /// No description provided for @certificateWithholding.
  ///
  /// In es, this message translates to:
  /// **'Retención'**
  String get certificateWithholding;

  /// No description provided for @certificateNet.
  ///
  /// In es, this message translates to:
  /// **'Neto al vencer'**
  String get certificateNet;

  /// No description provided for @certificateCancelToday.
  ///
  /// In es, this message translates to:
  /// **'Si cancelas hoy'**
  String get certificateCancelToday;

  /// No description provided for @certificateCancelHint.
  ///
  /// In es, this message translates to:
  /// **'Interés ganado a hoy menos la penalidad ({penalty}) y la retención'**
  String certificateCancelHint(String penalty);

  /// No description provided for @certificatePayTo.
  ///
  /// In es, this message translates to:
  /// **'a pagar en {account}'**
  String certificatePayTo(String account);

  /// No description provided for @certificateReinvest.
  ///
  /// In es, this message translates to:
  /// **'se reinvierte al vencer'**
  String get certificateReinvest;

  /// No description provided for @savingsLockDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Sacar dinero de una cuenta bloqueada?'**
  String get savingsLockDialogTitle;

  /// No description provided for @savingsLockContributionsBody.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta es de aportaciones. ¿Registrar igual?'**
  String get savingsLockContributionsBody;

  /// No description provided for @savingsLockProgrammedBody.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta está bloqueada hasta el {date}. ¿Registrar igual?'**
  String savingsLockProgrammedBody(String date);

  /// No description provided for @savingsLockCertificateBody.
  ///
  /// In es, this message translates to:
  /// **'Este certificado vence el {date}. ¿Registrar igual?'**
  String savingsLockCertificateBody(String date);

  /// No description provided for @savingsLockCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get savingsLockCancel;

  /// No description provided for @savingsLockConfirm.
  ///
  /// In es, this message translates to:
  /// **'Registrar igual'**
  String get savingsLockConfirm;

  /// No description provided for @guaranteeDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Sacar dinero que respalda un préstamo?'**
  String get guaranteeDialogTitle;

  /// No description provided for @guaranteeShortfallBefore.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta respalda un préstamo. Quedarías por debajo de lo comprometido por'**
  String get guaranteeShortfallBefore;

  /// No description provided for @guaranteeShortfallAfter.
  ///
  /// In es, this message translates to:
  /// **'. ¿Registrar igual?'**
  String get guaranteeShortfallAfter;

  /// No description provided for @guaranteeCommitted.
  ///
  /// In es, this message translates to:
  /// **'Comprometido en garantía'**
  String get guaranteeCommitted;

  /// No description provided for @guaranteeAvailable.
  ///
  /// In es, this message translates to:
  /// **'Disponible'**
  String get guaranteeAvailable;

  /// No description provided for @guaranteeOfLoans.
  ///
  /// In es, this message translates to:
  /// **'En garantía de: {names}'**
  String guaranteeOfLoans(String names);

  /// No description provided for @savingsAccountCreatedYieldFailed.
  ///
  /// In es, this message translates to:
  /// **'La cuenta se creó, pero el rendimiento no se guardó. Revisa los datos y guarda de nuevo.'**
  String get savingsAccountCreatedYieldFailed;

  /// No description provided for @savingsInterestCategoryError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo preparar la categoría de intereses. Inténtalo de nuevo.'**
  String get savingsInterestCategoryError;

  /// No description provided for @certificateUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No se pudo calcular el certificado. Revisa su fecha de inicio y su plazo.'**
  String get certificateUnavailable;

  /// No description provided for @transactionGoalTitle.
  ///
  /// In es, this message translates to:
  /// **'Movimiento de meta'**
  String get transactionGoalTitle;

  /// No description provided for @transactionGoalOwned.
  ///
  /// In es, this message translates to:
  /// **'Este movimiento pertenece a una meta. Se modifica desde la meta.'**
  String get transactionGoalOwned;

  /// No description provided for @goalsTitle.
  ///
  /// In es, this message translates to:
  /// **'Metas'**
  String get goalsTitle;

  /// No description provided for @goalsMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Ahorra para lo que quieres, con fecha y ritmo'**
  String get goalsMoreSubtitle;

  /// No description provided for @goalsAdd.
  ///
  /// In es, this message translates to:
  /// **'Nueva meta'**
  String get goalsAdd;

  /// No description provided for @goalsSectionActive.
  ///
  /// In es, this message translates to:
  /// **'Activas'**
  String get goalsSectionActive;

  /// No description provided for @goalsSectionAchieved.
  ///
  /// In es, this message translates to:
  /// **'Logradas'**
  String get goalsSectionAchieved;

  /// No description provided for @goalsSectionArchived.
  ///
  /// In es, this message translates to:
  /// **'Archivadas'**
  String get goalsSectionArchived;

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes metas'**
  String get goalsEmptyTitle;

  /// No description provided for @goalsEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Crea una meta para apartar dinero de una cuenta y seguir tu avance.'**
  String get goalsEmptyMessage;

  /// No description provided for @goalsLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las metas'**
  String get goalsLoadError;

  /// No description provided for @goalsSelectOne.
  ///
  /// In es, this message translates to:
  /// **'Elige una meta para ver su detalle'**
  String get goalsSelectOne;

  /// No description provided for @goalNotFound.
  ///
  /// In es, this message translates to:
  /// **'La meta no existe'**
  String get goalNotFound;

  /// No description provided for @goalPercent.
  ///
  /// In es, this message translates to:
  /// **'{percent} % ahorrado'**
  String goalPercent(int percent);

  /// No description provided for @goalOfTarget.
  ///
  /// In es, this message translates to:
  /// **'de'**
  String get goalOfTarget;

  /// No description provided for @goalDeadline.
  ///
  /// In es, this message translates to:
  /// **'Fecha límite: {date}'**
  String goalDeadline(String date);

  /// No description provided for @goalNoDeadline.
  ///
  /// In es, this message translates to:
  /// **'Sin fecha límite'**
  String get goalNoDeadline;

  /// No description provided for @goalAccount.
  ///
  /// In es, this message translates to:
  /// **'En {account}'**
  String goalAccount(String account);

  /// No description provided for @goalAchievedOn.
  ///
  /// In es, this message translates to:
  /// **'Lograda el {date}'**
  String goalAchievedOn(String date);

  /// No description provided for @goalStatusBehind.
  ///
  /// In es, this message translates to:
  /// **'Atrasada'**
  String get goalStatusBehind;

  /// No description provided for @goalStatusPastDeadline.
  ///
  /// In es, this message translates to:
  /// **'Fecha pasada'**
  String get goalStatusPastDeadline;

  /// No description provided for @goalStatusAchieved.
  ///
  /// In es, this message translates to:
  /// **'Lograda'**
  String get goalStatusAchieved;

  /// No description provided for @goalStatusArchived.
  ///
  /// In es, this message translates to:
  /// **'Archivada'**
  String get goalStatusArchived;

  /// No description provided for @goalPaceTitle.
  ///
  /// In es, this message translates to:
  /// **'Ritmo'**
  String get goalPaceTitle;

  /// No description provided for @goalPaceSuggested.
  ///
  /// In es, this message translates to:
  /// **'Ritmo sugerido'**
  String get goalPaceSuggested;

  /// No description provided for @goalPacePerMonth.
  ///
  /// In es, this message translates to:
  /// **'al mes'**
  String get goalPacePerMonth;

  /// No description provided for @goalPaceExpected.
  ///
  /// In es, this message translates to:
  /// **'Para ir al día deberías llevar'**
  String get goalPaceExpected;

  /// No description provided for @goalPaceAtThisRate.
  ///
  /// In es, this message translates to:
  /// **'A este ritmo llegas el {date}'**
  String goalPaceAtThisRate(String date);

  /// No description provided for @goalPaceAtThisRateNever.
  ///
  /// In es, this message translates to:
  /// **'A este ritmo tardarías más de 50 años'**
  String get goalPaceAtThisRateNever;

  /// No description provided for @goalPaceAverage.
  ///
  /// In es, this message translates to:
  /// **'Promedio de los últimos 3 meses'**
  String get goalPaceAverage;

  /// No description provided for @goalPaceNoData.
  ///
  /// In es, this message translates to:
  /// **'Aporta para ver cuándo llegas a tu meta.'**
  String get goalPaceNoData;

  /// No description provided for @goalPaceWithInterest.
  ///
  /// In es, this message translates to:
  /// **'Con intereses estimados llegas el {date}'**
  String goalPaceWithInterest(String date);

  /// No description provided for @goalPaceWithInterestNever.
  ///
  /// In es, this message translates to:
  /// **'Con intereses estimados tardarías más de 50 años'**
  String get goalPaceWithInterestNever;

  /// No description provided for @goalPacePastDeadline.
  ///
  /// In es, this message translates to:
  /// **'La fecha límite fue el {date} y aún no llegas a la meta. Puedes editarla para poner otra fecha.'**
  String goalPacePastDeadline(String date);

  /// No description provided for @goalBackingBefore.
  ///
  /// In es, this message translates to:
  /// **'Faltan'**
  String get goalBackingBefore;

  /// No description provided for @goalBackingAfter.
  ///
  /// In es, this message translates to:
  /// **'para respaldar tus metas'**
  String get goalBackingAfter;

  /// No description provided for @goalActionDeposit.
  ///
  /// In es, this message translates to:
  /// **'Aportar'**
  String get goalActionDeposit;

  /// No description provided for @goalActionWithdraw.
  ///
  /// In es, this message translates to:
  /// **'Retirar'**
  String get goalActionWithdraw;

  /// No description provided for @goalActionAssign.
  ///
  /// In es, this message translates to:
  /// **'Asignar lo que ya tengo'**
  String get goalActionAssign;

  /// No description provided for @goalActionRelease.
  ///
  /// In es, this message translates to:
  /// **'Liberar'**
  String get goalActionRelease;

  /// No description provided for @goalEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar meta'**
  String get goalEdit;

  /// No description provided for @goalArchive.
  ///
  /// In es, this message translates to:
  /// **'Archivar'**
  String get goalArchive;

  /// No description provided for @goalUnarchive.
  ///
  /// In es, this message translates to:
  /// **'Restaurar'**
  String get goalUnarchive;

  /// No description provided for @goalDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar meta'**
  String get goalDelete;

  /// No description provided for @goalMoreActions.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get goalMoreActions;

  /// No description provided for @goalDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar meta?'**
  String get goalDeleteTitle;

  /// No description provided for @goalDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se borran «{name}» y sus aportes. Sus transferencias quedan como movimientos normales.'**
  String goalDeleteBody(String name);

  /// No description provided for @goalDialogCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get goalDialogCancel;

  /// No description provided for @goalDeleteConfirm.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get goalDeleteConfirm;

  /// No description provided for @goalDeleted.
  ///
  /// In es, this message translates to:
  /// **'Meta eliminada'**
  String get goalDeleted;

  /// No description provided for @goalArchivedMessage.
  ///
  /// In es, this message translates to:
  /// **'Meta archivada'**
  String get goalArchivedMessage;

  /// No description provided for @goalUnarchivedMessage.
  ///
  /// In es, this message translates to:
  /// **'Meta restaurada'**
  String get goalUnarchivedMessage;

  /// No description provided for @goalHistoryTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get goalHistoryTitle;

  /// No description provided for @goalHistoryEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay aportes.'**
  String get goalHistoryEmpty;

  /// No description provided for @goalKindDeposit.
  ///
  /// In es, this message translates to:
  /// **'Aporte'**
  String get goalKindDeposit;

  /// No description provided for @goalKindWithdrawal.
  ///
  /// In es, this message translates to:
  /// **'Retiro'**
  String get goalKindWithdrawal;

  /// No description provided for @goalKindAssign.
  ///
  /// In es, this message translates to:
  /// **'Asignado'**
  String get goalKindAssign;

  /// No description provided for @goalKindRelease.
  ///
  /// In es, this message translates to:
  /// **'Liberado'**
  String get goalKindRelease;

  /// No description provided for @goalContributionDelete.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get goalContributionDelete;

  /// No description provided for @goalContributionDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar este movimiento de la meta?'**
  String get goalContributionDeleteTitle;

  /// No description provided for @goalContributionDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Si vino de una transferencia, la transferencia también se borra.'**
  String get goalContributionDeleteBody;

  /// No description provided for @goalContributionDeleted.
  ///
  /// In es, this message translates to:
  /// **'Movimiento borrado'**
  String get goalContributionDeleted;

  /// No description provided for @goalMoneyDepositTitle.
  ///
  /// In es, this message translates to:
  /// **'Aportar a la meta'**
  String get goalMoneyDepositTitle;

  /// No description provided for @goalMoneyWithdrawTitle.
  ///
  /// In es, this message translates to:
  /// **'Retirar de la meta'**
  String get goalMoneyWithdrawTitle;

  /// No description provided for @goalMoneyAssignTitle.
  ///
  /// In es, this message translates to:
  /// **'Asignar lo que ya tengo'**
  String get goalMoneyAssignTitle;

  /// No description provided for @goalMoneyReleaseTitle.
  ///
  /// In es, this message translates to:
  /// **'Liberar de la meta'**
  String get goalMoneyReleaseTitle;

  /// No description provided for @goalMoneyAssignHint.
  ///
  /// In es, this message translates to:
  /// **'Aparta dinero que ya está en {account}. No crea movimientos.'**
  String goalMoneyAssignHint(String account);

  /// No description provided for @goalMoneyReleaseHint.
  ///
  /// In es, this message translates to:
  /// **'Devuelve dinero de la meta a lo no asignado de {account}. No crea movimientos.'**
  String goalMoneyReleaseHint(String account);

  /// No description provided for @goalMoneyAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get goalMoneyAmount;

  /// No description provided for @goalMoneyAmountSent.
  ///
  /// In es, this message translates to:
  /// **'Monto enviado'**
  String get goalMoneyAmountSent;

  /// No description provided for @goalMoneyFromAccount.
  ///
  /// In es, this message translates to:
  /// **'Desde la cuenta'**
  String get goalMoneyFromAccount;

  /// No description provided for @goalMoneyToAccount.
  ///
  /// In es, this message translates to:
  /// **'Hacia la cuenta'**
  String get goalMoneyToAccount;

  /// No description provided for @goalMoneyArriving.
  ///
  /// In es, this message translates to:
  /// **'Monto que llega a {account}'**
  String goalMoneyArriving(String account);

  /// No description provided for @goalMoneyArrivingHint.
  ///
  /// In es, this message translates to:
  /// **'En la moneda de esa cuenta'**
  String get goalMoneyArrivingHint;

  /// No description provided for @goalMoneyRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa {from} → {base}'**
  String goalMoneyRate(String from, String base);

  /// No description provided for @goalMoneyRateHint.
  ///
  /// In es, this message translates to:
  /// **'1 {from} = ? {base}. Se guarda con el movimiento y no cambia después.'**
  String goalMoneyRateHint(String from, String base);

  /// No description provided for @goalMoneyDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get goalMoneyDate;

  /// No description provided for @goalMoneySave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get goalMoneySave;

  /// No description provided for @goalMoneySaved.
  ///
  /// In es, this message translates to:
  /// **'Meta actualizada'**
  String get goalMoneySaved;

  /// No description provided for @goalMoneyNoAccounts.
  ///
  /// In es, this message translates to:
  /// **'No tienes otra cuenta para mover el dinero.'**
  String get goalMoneyNoAccounts;

  /// No description provided for @goalErrorName.
  ///
  /// In es, this message translates to:
  /// **'Escribe un nombre de 1 a 80 caracteres'**
  String get goalErrorName;

  /// No description provided for @goalErrorTarget.
  ///
  /// In es, this message translates to:
  /// **'Escribe un objetivo mayor que cero'**
  String get goalErrorTarget;

  /// No description provided for @goalErrorAccount.
  ///
  /// In es, this message translates to:
  /// **'Elige una cuenta activa que no sea de préstamo'**
  String get goalErrorAccount;

  /// No description provided for @goalErrorAccountLocked.
  ///
  /// In es, this message translates to:
  /// **'Con aportes registrados no puedes cambiar la cuenta'**
  String get goalErrorAccountLocked;

  /// No description provided for @goalErrorCurrency.
  ///
  /// In es, this message translates to:
  /// **'La moneda debe ser la de la cuenta'**
  String get goalErrorCurrency;

  /// No description provided for @goalErrorDeadline.
  ///
  /// In es, this message translates to:
  /// **'La fecha límite debe ser posterior al inicio'**
  String get goalErrorDeadline;

  /// No description provided for @goalErrorNotes.
  ///
  /// In es, this message translates to:
  /// **'Las notas admiten hasta {max} caracteres'**
  String goalErrorNotes(int max);

  /// No description provided for @goalErrorAmountPositive.
  ///
  /// In es, this message translates to:
  /// **'El monto debe ser mayor que cero'**
  String get goalErrorAmountPositive;

  /// No description provided for @goalErrorAmount.
  ///
  /// In es, this message translates to:
  /// **'Revisa el monto'**
  String get goalErrorAmount;

  /// No description provided for @goalErrorWithdrawTooMuch.
  ///
  /// In es, this message translates to:
  /// **'No puedes retirar más de lo ahorrado en la meta'**
  String get goalErrorWithdrawTooMuch;

  /// No description provided for @goalErrorReleaseTooMuch.
  ///
  /// In es, this message translates to:
  /// **'No puedes liberar más de lo ahorrado en la meta'**
  String get goalErrorReleaseTooMuch;

  /// No description provided for @goalErrorAssignTooMuch.
  ///
  /// In es, this message translates to:
  /// **'No puedes asignar más de lo no asignado de la cuenta'**
  String get goalErrorAssignTooMuch;

  /// No description provided for @goalErrorOtherAccount.
  ///
  /// In es, this message translates to:
  /// **'Elige otra cuenta'**
  String get goalErrorOtherAccount;

  /// No description provided for @goalErrorToAmount.
  ///
  /// In es, this message translates to:
  /// **'Indica el monto que llega'**
  String get goalErrorToAmount;

  /// No description provided for @goalErrorRate.
  ///
  /// In es, this message translates to:
  /// **'Indica una tasa válida'**
  String get goalErrorRate;

  /// No description provided for @goalErrorMissingRate.
  ///
  /// In es, this message translates to:
  /// **'Falta la tasa de cambio. Escríbela.'**
  String get goalErrorMissingRate;

  /// No description provided for @goalErrorDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha no válida'**
  String get goalErrorDate;

  /// No description provided for @goalErrorDateBeforeStart.
  ///
  /// In es, this message translates to:
  /// **'La fecha no puede ser anterior al inicio de la meta'**
  String get goalErrorDateBeforeStart;

  /// No description provided for @goalErrorArchived.
  ///
  /// In es, this message translates to:
  /// **'La meta está archivada'**
  String get goalErrorArchived;

  /// No description provided for @goalErrorContributionSpent.
  ///
  /// In es, this message translates to:
  /// **'Ese dinero ya salió de la meta. Borra antes el retiro o la liberación.'**
  String get goalErrorContributionSpent;

  /// No description provided for @goalErrorGeneric.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar. Revisa los datos.'**
  String get goalErrorGeneric;

  /// No description provided for @accountDeleteHasTransactions.
  ///
  /// In es, this message translates to:
  /// **'La cuenta tiene movimientos. Puedes archivarla en su lugar.'**
  String get accountDeleteHasTransactions;

  /// No description provided for @accountDeleteHasGoals.
  ///
  /// In es, this message translates to:
  /// **'La cuenta tiene metas de ahorro. Bórralas o archiva la cuenta en su lugar.'**
  String get accountDeleteHasGoals;

  /// No description provided for @accountDeletePaysInterest.
  ///
  /// In es, this message translates to:
  /// **'La cuenta recibe el interés de un certificado. Cambia la cuenta de pago primero.'**
  String get accountDeletePaysInterest;

  /// No description provided for @accountDeleteHasRecurring.
  ///
  /// In es, this message translates to:
  /// **'Un movimiento recurrente usa la cuenta. Bórralo o cámbiale la cuenta primero.'**
  String get accountDeleteHasRecurring;

  /// No description provided for @accountDeleteHasLoans.
  ///
  /// In es, this message translates to:
  /// **'Un préstamo o un plan de tarjeta usa la cuenta. Cámbialo o bórralo primero.'**
  String get accountDeleteHasLoans;

  /// No description provided for @goalFormNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva meta'**
  String get goalFormNewTitle;

  /// No description provided for @goalFormEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar meta'**
  String get goalFormEditTitle;

  /// No description provided for @goalFormTemplateChristmas.
  ///
  /// In es, this message translates to:
  /// **'Ahorro navideño'**
  String get goalFormTemplateChristmas;

  /// No description provided for @goalTemplateChristmasName.
  ///
  /// In es, this message translates to:
  /// **'Ahorro navideño'**
  String get goalTemplateChristmasName;

  /// No description provided for @goalFormTemplateHint.
  ///
  /// In es, this message translates to:
  /// **'Plantilla'**
  String get goalFormTemplateHint;

  /// No description provided for @goalFormName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get goalFormName;

  /// No description provided for @goalFormAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta donde ahorras'**
  String get goalFormAccount;

  /// No description provided for @goalFormTarget.
  ///
  /// In es, this message translates to:
  /// **'Objetivo'**
  String get goalFormTarget;

  /// No description provided for @goalFormStart.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get goalFormStart;

  /// No description provided for @goalFormHasDeadline.
  ///
  /// In es, this message translates to:
  /// **'Con fecha límite'**
  String get goalFormHasDeadline;

  /// No description provided for @goalFormDeadline.
  ///
  /// In es, this message translates to:
  /// **'Fecha límite'**
  String get goalFormDeadline;

  /// No description provided for @goalFormColor.
  ///
  /// In es, this message translates to:
  /// **'Color'**
  String get goalFormColor;

  /// No description provided for @goalFormNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas (opcional)'**
  String get goalFormNotes;

  /// No description provided for @goalFormCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear meta'**
  String get goalFormCreate;

  /// No description provided for @goalFormSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get goalFormSave;

  /// No description provided for @goalFormLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la meta'**
  String get goalFormLoadError;

  /// No description provided for @goalFormNoAccounts.
  ///
  /// In es, this message translates to:
  /// **'Primero crea una cuenta donde guardar el dinero de la meta.'**
  String get goalFormNoAccounts;

  /// No description provided for @goalSaved.
  ///
  /// In es, this message translates to:
  /// **'Meta guardada'**
  String get goalSaved;

  /// No description provided for @loanSummaryRealCost.
  ///
  /// In es, this message translates to:
  /// **'Costo real'**
  String get loanSummaryRealCost;

  /// No description provided for @loanSummaryInterestPaid.
  ///
  /// In es, this message translates to:
  /// **'Rédito pagado'**
  String get loanSummaryInterestPaid;

  /// No description provided for @loanSummaryPrincipalPaid.
  ///
  /// In es, this message translates to:
  /// **'Capital pagado'**
  String get loanSummaryPrincipalPaid;

  /// No description provided for @loanScheduleInsurance.
  ///
  /// In es, this message translates to:
  /// **'Seguro'**
  String get loanScheduleInsurance;

  /// No description provided for @loanRatesTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial de tasas'**
  String get loanRatesTitle;

  /// No description provided for @loanRatesInitial.
  ///
  /// In es, this message translates to:
  /// **'Tasa inicial'**
  String get loanRatesInitial;

  /// No description provided for @loanRatesFrom.
  ///
  /// In es, this message translates to:
  /// **'Desde {date}'**
  String loanRatesFrom(String date);

  /// No description provided for @loanInsuranceSince.
  ///
  /// In es, this message translates to:
  /// **'Desde {date}'**
  String loanInsuranceSince(String date);

  /// No description provided for @loanInterestOnlyStuckTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu deuda no está bajando'**
  String get loanInterestOnlyStuckTitle;

  /// No description provided for @loanInterestOnlyStuckBody.
  ///
  /// In es, this message translates to:
  /// **'Los últimos 3 pagos fueron solo rédito. Abona a capital para reducir el saldo.'**
  String get loanInterestOnlyStuckBody;

  /// No description provided for @loanActionChangeRate.
  ///
  /// In es, this message translates to:
  /// **'Cambiar tasa'**
  String get loanActionChangeRate;

  /// No description provided for @loanActionUndoRate.
  ///
  /// In es, this message translates to:
  /// **'Deshacer último cambio de tasa'**
  String get loanActionUndoRate;

  /// No description provided for @loanRateSheetTitle.
  ///
  /// In es, this message translates to:
  /// **'Cambiar tasa'**
  String get loanRateSheetTitle;

  /// No description provided for @loanRateSheetHint.
  ///
  /// In es, this message translates to:
  /// **'Se recalculan las cuotas pendientes que vencen desde esa fecha. Las pagadas no cambian.'**
  String get loanRateSheetHint;

  /// No description provided for @loanRateEffective.
  ///
  /// In es, this message translates to:
  /// **'Vigente desde'**
  String get loanRateEffective;

  /// No description provided for @loanRateSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar tasa'**
  String get loanRateSave;

  /// No description provided for @loanRateSaved.
  ///
  /// In es, this message translates to:
  /// **'Tasa cambiada'**
  String get loanRateSaved;

  /// No description provided for @loanRateUndone.
  ///
  /// In es, this message translates to:
  /// **'Cambio de tasa deshecho'**
  String get loanRateUndone;

  /// No description provided for @loanRateDateInvalid.
  ///
  /// In es, this message translates to:
  /// **'La fecha debe ser posterior al inicio del préstamo y al último cambio de tasa'**
  String get loanRateDateInvalid;

  /// No description provided for @loanRateInvalid.
  ///
  /// In es, this message translates to:
  /// **'La tasa no es válida para este préstamo'**
  String get loanRateInvalid;

  /// No description provided for @loanRateFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cambiar la tasa'**
  String get loanRateFailed;

  /// No description provided for @loanRateUndoFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo deshacer: ya hay pagos en cuotas posteriores al cambio'**
  String get loanRateUndoFailed;

  /// No description provided for @loanPayLateFee.
  ///
  /// In es, this message translates to:
  /// **'{days, plural, =1{Mora por 1 día de atraso} other{Mora por {days} días de atraso}}'**
  String loanPayLateFee(int days);

  /// No description provided for @loanPayLateFeeHint.
  ///
  /// In es, this message translates to:
  /// **'Se cobra aparte de la cuota. Ponla en 0 para no cobrarla.'**
  String get loanPayLateFeeHint;

  /// No description provided for @loanExtraPenalty.
  ///
  /// In es, this message translates to:
  /// **'Penalidad por pago anticipado'**
  String get loanExtraPenalty;

  /// No description provided for @loanExtraPenaltyHint.
  ///
  /// In es, this message translates to:
  /// **'Se cobra aparte del capital abonado. Ponla en 0 para no cobrarla.'**
  String get loanExtraPenaltyHint;

  /// No description provided for @loanExtraSavingNet.
  ///
  /// In es, this message translates to:
  /// **'Ahorro neto de interés:'**
  String get loanExtraSavingNet;

  /// No description provided for @loanPayExtraTitle.
  ///
  /// In es, this message translates to:
  /// **'Abono a capital'**
  String get loanPayExtraTitle;

  /// No description provided for @loanPayExtraAmount.
  ///
  /// In es, this message translates to:
  /// **'Se abona a capital'**
  String get loanPayExtraAmount;

  /// No description provided for @loanInsuranceSaved.
  ///
  /// In es, this message translates to:
  /// **'Seguro guardado'**
  String get loanInsuranceSaved;

  /// No description provided for @loanInsuranceChange.
  ///
  /// In es, this message translates to:
  /// **'Cambiar monto'**
  String get loanInsuranceChange;

  /// No description provided for @loanInsuranceEnd.
  ///
  /// In es, this message translates to:
  /// **'Terminar'**
  String get loanInsuranceEnd;

  /// No description provided for @loanInsuranceSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar seguro'**
  String get loanInsuranceSave;

  /// No description provided for @loanInsuranceChangeTitle.
  ///
  /// In es, this message translates to:
  /// **'Cambiar el monto del seguro'**
  String get loanInsuranceChangeTitle;

  /// No description provided for @loanInsuranceChangeFrom.
  ///
  /// In es, this message translates to:
  /// **'Nuevo monto desde'**
  String get loanInsuranceChangeFrom;

  /// No description provided for @loanInsuranceChangeSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambio'**
  String get loanInsuranceChangeSave;

  /// No description provided for @loanInsuranceEndTitle.
  ///
  /// In es, this message translates to:
  /// **'Terminar el seguro'**
  String get loanInsuranceEndTitle;

  /// No description provided for @loanInsuranceEndFrom.
  ///
  /// In es, this message translates to:
  /// **'Deja de cobrarse desde'**
  String get loanInsuranceEndFrom;

  /// No description provided for @loanInsuranceEndSave.
  ///
  /// In es, this message translates to:
  /// **'Terminar seguro'**
  String get loanInsuranceEndSave;

  /// No description provided for @loanInsuranceAmountInvalid.
  ///
  /// In es, this message translates to:
  /// **'El monto debe ser mayor que cero'**
  String get loanInsuranceAmountInvalid;

  /// No description provided for @loanInsuranceDateInvalid.
  ///
  /// In es, this message translates to:
  /// **'La fecha debe ser posterior al inicio del seguro y no anterior al inicio del préstamo'**
  String get loanInsuranceDateInvalid;

  /// No description provided for @loanInsuranceFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el seguro'**
  String get loanInsuranceFailed;

  /// No description provided for @loanInsuranceNameTooLong.
  ///
  /// In es, this message translates to:
  /// **'El nombre del seguro es demasiado largo'**
  String get loanInsuranceNameTooLong;

  /// No description provided for @cardCycleTitle.
  ///
  /// In es, this message translates to:
  /// **'Este ciclo'**
  String get cardCycleTitle;

  /// No description provided for @cardCycleSpent.
  ///
  /// In es, this message translates to:
  /// **'Gastado desde el corte'**
  String get cardCycleSpent;

  /// No description provided for @cardCycleNextStatement.
  ///
  /// In es, this message translates to:
  /// **'Próximo corte: {date}'**
  String cardCycleNextStatement(String date);

  /// No description provided for @cardCycleNoStatementDay.
  ///
  /// In es, this message translates to:
  /// **'Indica el día de corte de la tarjeta para ver el ciclo y lo que toca pagar.'**
  String get cardCycleNoStatementDay;

  /// No description provided for @cardDueTitle.
  ///
  /// In es, this message translates to:
  /// **'A pagar'**
  String get cardDueTitle;

  /// No description provided for @cardDueAmount.
  ///
  /// In es, this message translates to:
  /// **'Del corte del {date}'**
  String cardDueAmount(String date);

  /// No description provided for @cardDueDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha límite: {date}'**
  String cardDueDate(String date);

  /// No description provided for @cardDueNoPaymentDay.
  ///
  /// In es, this message translates to:
  /// **'Sin día de pago'**
  String get cardDueNoPaymentDay;

  /// No description provided for @cardDueIn.
  ///
  /// In es, this message translates to:
  /// **'{days, plural, =0{Vence hoy} =1{Vence mañana} other{Vence en {days} días}}'**
  String cardDueIn(int days);

  /// No description provided for @cardMinPayment.
  ///
  /// In es, this message translates to:
  /// **'Pago mínimo'**
  String get cardMinPayment;

  /// No description provided for @cardMinPaymentNone.
  ///
  /// In es, this message translates to:
  /// **'Sin anotar'**
  String get cardMinPaymentNone;

  /// No description provided for @cardMinPaymentEdit.
  ///
  /// In es, this message translates to:
  /// **'Anotar pago mínimo'**
  String get cardMinPaymentEdit;

  /// No description provided for @cardMinPaymentTitle.
  ///
  /// In es, this message translates to:
  /// **'Pago mínimo del corte del {date}'**
  String cardMinPaymentTitle(String date);

  /// No description provided for @cardMinPaymentField.
  ///
  /// In es, this message translates to:
  /// **'Pago mínimo'**
  String get cardMinPaymentField;

  /// No description provided for @cardMinPaymentSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get cardMinPaymentSave;

  /// No description provided for @cardMinPaymentClear.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get cardMinPaymentClear;

  /// No description provided for @cardMinPaymentCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cardMinPaymentCancel;

  /// No description provided for @cardMinPaymentSaved.
  ///
  /// In es, this message translates to:
  /// **'Pago mínimo guardado'**
  String get cardMinPaymentSaved;

  /// No description provided for @cardPay.
  ///
  /// In es, this message translates to:
  /// **'Pagar tarjeta'**
  String get cardPay;

  /// No description provided for @cardPlansTitle.
  ///
  /// In es, this message translates to:
  /// **'Cuotas'**
  String get cardPlansTitle;

  /// No description provided for @cardPlansEmpty.
  ///
  /// In es, this message translates to:
  /// **'Sin compras en cuotas ni extrafinanciamientos.'**
  String get cardPlansEmpty;

  /// No description provided for @cardPlansAdd.
  ///
  /// In es, this message translates to:
  /// **'Nuevo plan'**
  String get cardPlansAdd;

  /// No description provided for @cardPlanKindExtraFinancing.
  ///
  /// In es, this message translates to:
  /// **'Extrafinanciamiento'**
  String get cardPlanKindExtraFinancing;

  /// No description provided for @cardPlanKindInstallmentPurchase.
  ///
  /// In es, this message translates to:
  /// **'Compra en cuotas'**
  String get cardPlanKindInstallmentPurchase;

  /// No description provided for @cardPlanProgress.
  ///
  /// In es, this message translates to:
  /// **'{paid} de {total} cuotas pagadas'**
  String cardPlanProgress(int paid, int total);

  /// No description provided for @cardPlanNext.
  ///
  /// In es, this message translates to:
  /// **'Próxima cuota {date}'**
  String cardPlanNext(String date);

  /// No description provided for @cardPlanLeft.
  ///
  /// In es, this message translates to:
  /// **'Falta por pagar'**
  String get cardPlanLeft;

  /// No description provided for @cardPlanDone.
  ///
  /// In es, this message translates to:
  /// **'Pagado'**
  String get cardPlanDone;

  /// No description provided for @cardPlanManualNotice.
  ///
  /// In es, this message translates to:
  /// **'Deshiciste una cuota: ya no se cobra sola, págala a mano.'**
  String get cardPlanManualNotice;

  /// No description provided for @cardPlanInstallmentManual.
  ///
  /// In es, this message translates to:
  /// **'Págala a mano'**
  String get cardPlanInstallmentManual;

  /// No description provided for @cardPlanFormNew.
  ///
  /// In es, this message translates to:
  /// **'Nuevo plan de tarjeta'**
  String get cardPlanFormNew;

  /// No description provided for @cardPlanFormEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar plan'**
  String get cardPlanFormEdit;

  /// No description provided for @cardPlanFormName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get cardPlanFormName;

  /// No description provided for @cardPlanFormNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej.: Nevera'**
  String get cardPlanFormNameHint;

  /// No description provided for @cardPlanFormPrincipal.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get cardPlanFormPrincipal;

  /// No description provided for @cardPlanFormTerm.
  ///
  /// In es, this message translates to:
  /// **'Número de cuotas'**
  String get cardPlanFormTerm;

  /// No description provided for @cardPlanFormRateMonthly.
  ///
  /// In es, this message translates to:
  /// **'Mensual'**
  String get cardPlanFormRateMonthly;

  /// No description provided for @cardPlanFormRateAnnual.
  ///
  /// In es, this message translates to:
  /// **'Anual'**
  String get cardPlanFormRateAnnual;

  /// No description provided for @cardPlanFormRateMonthlyField.
  ///
  /// In es, this message translates to:
  /// **'Tasa mensual (%)'**
  String get cardPlanFormRateMonthlyField;

  /// No description provided for @cardPlanFormRateAnnualField.
  ///
  /// In es, this message translates to:
  /// **'Tasa anual (%)'**
  String get cardPlanFormRateAnnualField;

  /// No description provided for @cardPlanFormRateHint.
  ///
  /// In es, this message translates to:
  /// **'0 si no tiene interés'**
  String get cardPlanFormRateHint;

  /// No description provided for @cardPlanFormStartOn.
  ///
  /// In es, this message translates to:
  /// **'Fecha de la compra o del desembolso'**
  String get cardPlanFormStartOn;

  /// No description provided for @cardPlanFormFirstDueOn.
  ///
  /// In es, this message translates to:
  /// **'Primera cuota'**
  String get cardPlanFormFirstDueOn;

  /// No description provided for @cardPlanFormReceived.
  ///
  /// In es, this message translates to:
  /// **'Ya recibí el dinero'**
  String get cardPlanFormReceived;

  /// No description provided for @cardPlanFormReceivedHint.
  ///
  /// In es, this message translates to:
  /// **'No se registra el desembolso: el saldo de tus cuentas ya lo incluye. Indica las cuotas ya pagadas.'**
  String get cardPlanFormReceivedHint;

  /// No description provided for @cardPlanFormDestination.
  ///
  /// In es, this message translates to:
  /// **'Cuenta que recibe el dinero'**
  String get cardPlanFormDestination;

  /// No description provided for @cardPlanFormDestinationRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige la cuenta que recibe el dinero'**
  String get cardPlanFormDestinationRequired;

  /// No description provided for @cardPlanFormDestinationAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto recibido en {currency}'**
  String cardPlanFormDestinationAmount(String currency);

  /// No description provided for @cardPlanFormCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría de la compra'**
  String get cardPlanFormCategory;

  /// No description provided for @cardPlanFormCategoryRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige la categoría de la compra'**
  String get cardPlanFormCategoryRequired;

  /// No description provided for @cardPlanFormNameRequired.
  ///
  /// In es, this message translates to:
  /// **'Escribe un nombre'**
  String get cardPlanFormNameRequired;

  /// No description provided for @cardPlanFormLocked.
  ///
  /// In es, this message translates to:
  /// **'Este plan ya tiene cuotas cobradas: el monto, las fechas y las condiciones no se pueden cambiar. Puedes cambiar el nombre y la categoría.'**
  String get cardPlanFormLocked;

  /// No description provided for @cardPlanFormMissingRate.
  ///
  /// In es, this message translates to:
  /// **'Falta la tasa de cambio {from} → {to} del {date} o de antes. Agrégala en Tasas de cambio y vuelve a guardar.'**
  String cardPlanFormMissingRate(String from, String to, String date);

  /// No description provided for @cardPlanFormAddRate.
  ///
  /// In es, this message translates to:
  /// **'Agregar tasa'**
  String get cardPlanFormAddRate;

  /// No description provided for @cardPlanFormSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar plan'**
  String get cardPlanFormSave;

  /// No description provided for @cardPlanSaved.
  ///
  /// In es, this message translates to:
  /// **'Plan guardado'**
  String get cardPlanSaved;

  /// No description provided for @purchasesTitle.
  ///
  /// In es, this message translates to:
  /// **'Compras en línea'**
  String get purchasesTitle;

  /// No description provided for @purchasesMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Calculadora de aduana, pedidos y couriers'**
  String get purchasesMoreSubtitle;

  /// No description provided for @couriersTitle.
  ///
  /// In es, this message translates to:
  /// **'Couriers'**
  String get couriersTitle;

  /// No description provided for @couriersSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Tarifas de tus casilleros'**
  String get couriersSubtitle;

  /// No description provided for @couriersAdd.
  ///
  /// In es, this message translates to:
  /// **'Nuevo courier'**
  String get couriersAdd;

  /// No description provided for @couriersEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar courier'**
  String get couriersEditTitle;

  /// No description provided for @couriersNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Nuevo courier'**
  String get couriersNewTitle;

  /// No description provided for @couriersEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes couriers'**
  String get couriersEmptyTitle;

  /// No description provided for @couriersEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Agrega tu casillero con su precio por libra y su cargo fijo para estimar el costo de tus compras.'**
  String get couriersEmptyMessage;

  /// No description provided for @couriersLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los couriers'**
  String get couriersLoadError;

  /// No description provided for @courierName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get courierName;

  /// No description provided for @courierNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Casillero Miami'**
  String get courierNameHint;

  /// No description provided for @courierCurrency.
  ///
  /// In es, this message translates to:
  /// **'Moneda de las tarifas'**
  String get courierCurrency;

  /// No description provided for @courierPerLb.
  ///
  /// In es, this message translates to:
  /// **'Precio por libra'**
  String get courierPerLb;

  /// No description provided for @courierFixedFee.
  ///
  /// In es, this message translates to:
  /// **'Cargo fijo por paquete'**
  String get courierFixedFee;

  /// No description provided for @courierPerLbShort.
  ///
  /// In es, this message translates to:
  /// **'por libra'**
  String get courierPerLbShort;

  /// No description provided for @courierFixedShort.
  ///
  /// In es, this message translates to:
  /// **'fijo'**
  String get courierFixedShort;

  /// No description provided for @courierSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get courierSave;

  /// No description provided for @courierDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get courierDelete;

  /// No description provided for @courierSaved.
  ///
  /// In es, this message translates to:
  /// **'Courier guardado'**
  String get courierSaved;

  /// No description provided for @courierDeleted.
  ///
  /// In es, this message translates to:
  /// **'Courier eliminado'**
  String get courierDeleted;

  /// No description provided for @courierDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar courier'**
  String get courierDeleteTitle;

  /// No description provided for @courierDeleteMessage.
  ///
  /// In es, this message translates to:
  /// **'Las compras que ya lo usan conservan sus datos.'**
  String get courierDeleteMessage;

  /// No description provided for @courierCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get courierCancel;

  /// No description provided for @customsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes de aduana'**
  String get customsTitle;

  /// No description provided for @customsHelp.
  ///
  /// In es, this message translates to:
  /// **'Valores por defecto para estimar impuestos. Puedes ajustarlos en cada compra.'**
  String get customsHelp;

  /// No description provided for @customsThreshold.
  ///
  /// In es, this message translates to:
  /// **'Límite libre de impuestos (USD)'**
  String get customsThreshold;

  /// No description provided for @customsItbis.
  ///
  /// In es, this message translates to:
  /// **'ITBIS'**
  String get customsItbis;

  /// No description provided for @customsDuty.
  ///
  /// In es, this message translates to:
  /// **'Arancel por defecto'**
  String get customsDuty;

  /// No description provided for @customsSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar ajustes'**
  String get customsSave;

  /// No description provided for @customsSaved.
  ///
  /// In es, this message translates to:
  /// **'Ajustes guardados'**
  String get customsSaved;

  /// No description provided for @customsInvalidPercent.
  ///
  /// In es, this message translates to:
  /// **'Escribe un porcentaje entre 0 y 100'**
  String get customsInvalidPercent;

  /// No description provided for @purchasesSettingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes de compras'**
  String get purchasesSettingsTitle;

  /// No description provided for @purchasesSettingsTooltip.
  ///
  /// In es, this message translates to:
  /// **'Couriers y ajustes de aduana'**
  String get purchasesSettingsTooltip;

  /// No description provided for @purchasesNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva compra'**
  String get purchasesNew;

  /// No description provided for @purchasesEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes compras en línea'**
  String get purchasesEmptyTitle;

  /// No description provided for @purchasesEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Calcula cuánto te costará un pedido con aduana y courier, y guárdalo para compararlo con lo que pagues de verdad.'**
  String get purchasesEmptyMessage;

  /// No description provided for @purchasesLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las compras'**
  String get purchasesLoadError;

  /// No description provided for @purchaseStatusOrdered.
  ///
  /// In es, this message translates to:
  /// **'Pedida'**
  String get purchaseStatusOrdered;

  /// No description provided for @purchaseStatusReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibida'**
  String get purchaseStatusReceived;

  /// No description provided for @purchaseStatusCancelled.
  ///
  /// In es, this message translates to:
  /// **'Cancelada'**
  String get purchaseStatusCancelled;

  /// No description provided for @purchaseOrderedOn.
  ///
  /// In es, this message translates to:
  /// **'Pedida el {date}'**
  String purchaseOrderedOn(String date);

  /// No description provided for @calcTitle.
  ///
  /// In es, this message translates to:
  /// **'Calculadora de aduana'**
  String get calcTitle;

  /// No description provided for @calcPrice.
  ///
  /// In es, this message translates to:
  /// **'Precio (USD)'**
  String get calcPrice;

  /// No description provided for @calcShipping.
  ///
  /// In es, this message translates to:
  /// **'Envío a Miami (USD)'**
  String get calcShipping;

  /// No description provided for @calcWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso (lb)'**
  String get calcWeight;

  /// No description provided for @calcWeightHelp.
  ///
  /// In es, this message translates to:
  /// **'Se cobra por libra completa.'**
  String get calcWeightHelp;

  /// No description provided for @calcCourier.
  ///
  /// In es, this message translates to:
  /// **'Courier'**
  String get calcCourier;

  /// No description provided for @calcNoCourier.
  ///
  /// In es, this message translates to:
  /// **'Sin courier'**
  String get calcNoCourier;

  /// No description provided for @calcCourierOverride.
  ///
  /// In es, this message translates to:
  /// **'Courier (monto manual, {currency})'**
  String calcCourierOverride(String currency);

  /// No description provided for @calcCourierOverrideHint.
  ///
  /// In es, this message translates to:
  /// **'Déjalo vacío para calcularlo por libra.'**
  String get calcCourierOverrideHint;

  /// No description provided for @calcDuty.
  ///
  /// In es, this message translates to:
  /// **'Arancel (%)'**
  String get calcDuty;

  /// No description provided for @calcRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa {from} → {to}'**
  String calcRate(String from, String to);

  /// No description provided for @calcRateRequired.
  ///
  /// In es, this message translates to:
  /// **'No hay una tasa guardada: escríbela para calcular.'**
  String get calcRateRequired;

  /// No description provided for @calcRateInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe una tasa válida'**
  String get calcRateInvalid;

  /// No description provided for @calcInvalidValue.
  ///
  /// In es, this message translates to:
  /// **'Revisa este valor'**
  String get calcInvalidValue;

  /// No description provided for @calcInvalidWeight.
  ///
  /// In es, this message translates to:
  /// **'Usa un número con un decimal como máximo'**
  String get calcInvalidWeight;

  /// No description provided for @calcBreakdown.
  ///
  /// In es, this message translates to:
  /// **'Desglose estimado'**
  String get calcBreakdown;

  /// No description provided for @calcCif.
  ///
  /// In es, this message translates to:
  /// **'Valor CIF (precio + envío)'**
  String get calcCif;

  /// No description provided for @calcTaxesNone.
  ///
  /// In es, this message translates to:
  /// **'No paga impuestos'**
  String get calcTaxesNone;

  /// No description provided for @calcTaxesApply.
  ///
  /// In es, this message translates to:
  /// **'Paga impuestos'**
  String get calcTaxesApply;

  /// No description provided for @calcThreshold.
  ///
  /// In es, this message translates to:
  /// **'Límite libre de impuestos'**
  String get calcThreshold;

  /// No description provided for @calcDutyLine.
  ///
  /// In es, this message translates to:
  /// **'Arancel'**
  String get calcDutyLine;

  /// No description provided for @calcItbisLine.
  ///
  /// In es, this message translates to:
  /// **'ITBIS'**
  String get calcItbisLine;

  /// No description provided for @calcLineProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get calcLineProduct;

  /// No description provided for @calcLineCourier.
  ///
  /// In es, this message translates to:
  /// **'Courier ({lb} lb)'**
  String calcLineCourier(int lb);

  /// No description provided for @calcLineTaxes.
  ///
  /// In es, this message translates to:
  /// **'Impuestos y aduana'**
  String get calcLineTaxes;

  /// No description provided for @calcLineTotal.
  ///
  /// In es, this message translates to:
  /// **'Total estimado'**
  String get calcLineTotal;

  /// No description provided for @calcDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'Es una estimación; aduanas y el courier deciden el monto final.'**
  String get calcDisclaimer;

  /// No description provided for @calcSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar como compra'**
  String get calcSave;

  /// No description provided for @calcNameLabel.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la compra'**
  String get calcNameLabel;

  /// No description provided for @calcNameSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get calcNameSave;

  /// No description provided for @calcNameCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get calcNameCancel;

  /// No description provided for @detailEstimated.
  ///
  /// In es, this message translates to:
  /// **'Estimado'**
  String get detailEstimated;

  /// No description provided for @detailReal.
  ///
  /// In es, this message translates to:
  /// **'Real'**
  String get detailReal;

  /// No description provided for @detailProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get detailProduct;

  /// No description provided for @detailCourier.
  ///
  /// In es, this message translates to:
  /// **'Courier'**
  String get detailCourier;

  /// No description provided for @detailTaxes.
  ///
  /// In es, this message translates to:
  /// **'Impuestos y aduana'**
  String get detailTaxes;

  /// No description provided for @detailTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get detailTotal;

  /// No description provided for @detailDifference.
  ///
  /// In es, this message translates to:
  /// **'Diferencia con el estimado'**
  String get detailDifference;

  /// No description provided for @detailPlanNote.
  ///
  /// In es, this message translates to:
  /// **'Pagado en cuotas con una tarjeta'**
  String get detailPlanNote;

  /// No description provided for @detailReceive.
  ///
  /// In es, this message translates to:
  /// **'Recibí el paquete'**
  String get detailReceive;

  /// No description provided for @detailCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar compra'**
  String get detailCancel;

  /// No description provided for @detailCancelTitle.
  ///
  /// In es, this message translates to:
  /// **'Cancelar compra'**
  String get detailCancelTitle;

  /// No description provided for @detailCancelMessage.
  ///
  /// In es, this message translates to:
  /// **'La compra queda como cancelada. No se crea ni se cambia ningún gasto.'**
  String get detailCancelMessage;

  /// No description provided for @detailCancelKeep.
  ///
  /// In es, this message translates to:
  /// **'Conservar'**
  String get detailCancelKeep;

  /// No description provided for @detailCancelConfirm.
  ///
  /// In es, this message translates to:
  /// **'Cancelar compra'**
  String get detailCancelConfirm;

  /// No description provided for @detailDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get detailDelete;

  /// No description provided for @detailDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar compra'**
  String get detailDeleteTitle;

  /// No description provided for @detailDeleteMessage.
  ///
  /// In es, this message translates to:
  /// **'Los gastos enlazados se conservan; solo se quita la compra.'**
  String get detailDeleteMessage;

  /// No description provided for @detailDeleteConfirm.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get detailDeleteConfirm;

  /// No description provided for @detailNotFound.
  ///
  /// In es, this message translates to:
  /// **'No se encontró la compra'**
  String get detailNotFound;

  /// No description provided for @detailLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la compra'**
  String get detailLoadError;

  /// No description provided for @detailCurrencyMismatch.
  ///
  /// In es, this message translates to:
  /// **'Esta compra se estimó en {purchase} y tu moneda base ahora es {base}. No se puede recibir sin mezclar monedas.'**
  String detailCurrencyMismatch(String purchase, String base);

  /// No description provided for @receiveTitle.
  ///
  /// In es, this message translates to:
  /// **'Recibí el paquete'**
  String get receiveTitle;

  /// No description provided for @receiveSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Anota lo que pagaste de verdad. Cada parte es opcional.'**
  String get receiveSubtitle;

  /// No description provided for @receiveProduct.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get receiveProduct;

  /// No description provided for @receiveProductNew.
  ///
  /// In es, this message translates to:
  /// **'Nuevo gasto'**
  String get receiveProductNew;

  /// No description provided for @receiveProductLink.
  ///
  /// In es, this message translates to:
  /// **'Enlazar gasto existente'**
  String get receiveProductLink;

  /// No description provided for @receiveProductPlan.
  ///
  /// In es, this message translates to:
  /// **'Enlazar plan de cuotas'**
  String get receiveProductPlan;

  /// No description provided for @receiveProductNone.
  ///
  /// In es, this message translates to:
  /// **'No registrar todavía'**
  String get receiveProductNone;

  /// No description provided for @receiveExpense.
  ///
  /// In es, this message translates to:
  /// **'Gasto'**
  String get receiveExpense;

  /// No description provided for @receiveNoExpenses.
  ///
  /// In es, this message translates to:
  /// **'No tienes gastos libres para enlazar.'**
  String get receiveNoExpenses;

  /// No description provided for @receivePlan.
  ///
  /// In es, this message translates to:
  /// **'Plan de cuotas'**
  String get receivePlan;

  /// No description provided for @receiveNoPlans.
  ///
  /// In es, this message translates to:
  /// **'No tienes planes de cuotas libres para enlazar.'**
  String get receiveNoPlans;

  /// No description provided for @receiveAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get receiveAccount;

  /// No description provided for @receiveAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get receiveAmount;

  /// No description provided for @receiveDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get receiveDate;

  /// No description provided for @receiveRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa {from} → {to}'**
  String receiveRate(String from, String to);

  /// No description provided for @receiveRateHelp.
  ///
  /// In es, this message translates to:
  /// **'Déjala vacía para usar la última tasa guardada.'**
  String get receiveRateHelp;

  /// No description provided for @receiveCourierSwitch.
  ///
  /// In es, this message translates to:
  /// **'Registrar el gasto del courier'**
  String get receiveCourierSwitch;

  /// No description provided for @receiveTaxesSwitch.
  ///
  /// In es, this message translates to:
  /// **'Registrar impuestos y aduana'**
  String get receiveTaxesSwitch;

  /// No description provided for @receiveSave.
  ///
  /// In es, this message translates to:
  /// **'Registrar recepción'**
  String get receiveSave;

  /// No description provided for @receiveDone.
  ///
  /// In es, this message translates to:
  /// **'Compra recibida'**
  String get receiveDone;

  /// No description provided for @receiveAmountInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un monto mayor que cero'**
  String get receiveAmountInvalid;

  /// No description provided for @receiveRateInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe una tasa válida'**
  String get receiveRateInvalid;

  /// No description provided for @receivePickRequired.
  ///
  /// In es, this message translates to:
  /// **'Elige una opción'**
  String get receivePickRequired;

  /// No description provided for @receiveNoAccounts.
  ///
  /// In es, this message translates to:
  /// **'Primero crea una cuenta para registrar el gasto.'**
  String get receiveNoAccounts;

  /// No description provided for @accountTitle.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get accountTitle;

  /// No description provided for @accountMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión o eliminar la cuenta'**
  String get accountMoreSubtitle;

  /// No description provided for @accountSignedInAs.
  ///
  /// In es, this message translates to:
  /// **'Sesión iniciada con'**
  String get accountSignedInAs;

  /// No description provided for @welcomeSignIn.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get welcomeSignIn;

  /// No description provided for @welcomeSignUp.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get welcomeSignUp;

  /// No description provided for @welcomeLogoLabel.
  ///
  /// In es, this message translates to:
  /// **'Logo de Finan'**
  String get welcomeLogoLabel;

  /// No description provided for @authSignInTitle.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get authSignInTitle;

  /// No description provided for @authSignUpTitle.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get authSignUpTitle;

  /// No description provided for @authEmailHint.
  ///
  /// In es, this message translates to:
  /// **'Te enviaremos un código de 6 dígitos. No necesitas contraseña.'**
  String get authEmailHint;

  /// No description provided for @authSendCode.
  ///
  /// In es, this message translates to:
  /// **'Enviar código'**
  String get authSendCode;

  /// No description provided for @signInEmailLabel.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get signInEmailLabel;

  /// No description provided for @signInCodeTitle.
  ///
  /// In es, this message translates to:
  /// **'Escribe el código'**
  String get signInCodeTitle;

  /// No description provided for @signInCodeSentTo.
  ///
  /// In es, this message translates to:
  /// **'Enviamos un código de 6 dígitos a {email}'**
  String signInCodeSentTo(String email);

  /// No description provided for @signInCodeHint.
  ///
  /// In es, this message translates to:
  /// **'Si no lo ves, míralo en Spam. Si pediste varios, solo sirve el último.'**
  String get signInCodeHint;

  /// No description provided for @signInCodeLabel.
  ///
  /// In es, this message translates to:
  /// **'Código de 6 dígitos'**
  String get signInCodeLabel;

  /// No description provided for @signInCodeAction.
  ///
  /// In es, this message translates to:
  /// **'Entrar'**
  String get signInCodeAction;

  /// No description provided for @signInResend.
  ///
  /// In es, this message translates to:
  /// **'Reenviar código'**
  String get signInResend;

  /// No description provided for @signInResendIn.
  ///
  /// In es, this message translates to:
  /// **'Reenviar código en {seconds} s'**
  String signInResendIn(int seconds);

  /// No description provided for @signInChangeEmail.
  ///
  /// In es, this message translates to:
  /// **'Cambiar correo'**
  String get signInChangeEmail;

  /// No description provided for @signOutAction.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get signOutAction;

  /// No description provided for @signOutConfirmTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Cerrar sesión?'**
  String get signOutConfirmTitle;

  /// No description provided for @signOutConfirmBody.
  ///
  /// In es, this message translates to:
  /// **'Los datos de este dispositivo se conservan. Podrás volver a entrar cuando quieras.'**
  String get signOutConfirmBody;

  /// No description provided for @signOutConfirmBodyDelete.
  ///
  /// In es, this message translates to:
  /// **'Los datos de esta cuenta se borrarán de este dispositivo. Lo que ya se subió volverá a bajar cuando entres de nuevo.'**
  String get signOutConfirmBodyDelete;

  /// No description provided for @localDataDeleteFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron borrar todos los datos de este dispositivo. Se intentará de nuevo al abrir la app.'**
  String get localDataDeleteFailed;

  /// No description provided for @localDataDeleteFailedNoRetry.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron borrar todos los datos de este dispositivo. Para borrarlos, entra y cierra sesión otra vez con la casilla marcada.'**
  String get localDataDeleteFailedNoRetry;

  /// No description provided for @accountCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get accountCancel;

  /// No description provided for @deleteAccountAction.
  ///
  /// In es, this message translates to:
  /// **'Eliminar mi cuenta'**
  String get deleteAccountAction;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar tu cuenta'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In es, this message translates to:
  /// **'Se borra tu cuenta, los datos guardados en el servidor y los datos de esta cuenta en este dispositivo.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountTypePrompt.
  ///
  /// In es, this message translates to:
  /// **'Para confirmar, escribe ELIMINAR'**
  String get deleteAccountTypePrompt;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In es, this message translates to:
  /// **'Eliminar cuenta'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountDone.
  ///
  /// In es, this message translates to:
  /// **'Cuenta eliminada. Sus datos se borraron de este dispositivo.'**
  String get deleteAccountDone;

  /// No description provided for @deleteAccountDoneLocalFailed.
  ///
  /// In es, this message translates to:
  /// **'Cuenta eliminada, pero no se pudieron borrar todos sus datos de este dispositivo. Se intentará de nuevo al abrir la app.'**
  String get deleteAccountDoneLocalFailed;

  /// No description provided for @deleteAccountDoneLocalFailedNoRetry.
  ///
  /// In es, this message translates to:
  /// **'Cuenta eliminada, pero no se pudieron borrar todos sus datos de este dispositivo. Lo que quedó sigue guardado aquí.'**
  String get deleteAccountDoneLocalFailedNoRetry;

  /// No description provided for @offlineBanner.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Tus datos se guardan en este dispositivo y se subirán cuando vuelva la conexión.'**
  String get offlineBanner;

  /// No description provided for @syncLastSuccess.
  ///
  /// In es, this message translates to:
  /// **'Sincronizado {when}'**
  String syncLastSuccess(String when);

  /// No description provided for @syncWhenJustNow.
  ///
  /// In es, this message translates to:
  /// **'hace un momento'**
  String get syncWhenJustNow;

  /// No description provided for @syncWhenMinutes.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{hace 1 min} other{hace {count} min}}'**
  String syncWhenMinutes(int count);

  /// No description provided for @syncWhenHours.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{hace 1 h} other{hace {count} h}}'**
  String syncWhenHours(int count);

  /// No description provided for @syncWhenDate.
  ///
  /// In es, this message translates to:
  /// **'el {date}'**
  String syncWhenDate(String date);

  /// No description provided for @syncNever.
  ///
  /// In es, this message translates to:
  /// **'Aún no se ha sincronizado'**
  String get syncNever;

  /// No description provided for @syncRunning.
  ///
  /// In es, this message translates to:
  /// **'Sincronizando…'**
  String get syncRunning;

  /// No description provided for @syncPending.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 cambio por subir} other{{count} cambios por subir}}'**
  String syncPending(int count);

  /// No description provided for @syncRejected.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 cambio no se pudo subir} other{{count} cambios no se pudieron subir}}'**
  String syncRejected(int count);

  /// No description provided for @syncNow.
  ///
  /// In es, this message translates to:
  /// **'Sincronizar ahora'**
  String get syncNow;

  /// No description provided for @signOutDeleteLocal.
  ///
  /// In es, this message translates to:
  /// **'Borrar también los datos de este dispositivo'**
  String get signOutDeleteLocal;

  /// No description provided for @signOutDeleteLocalUnknown.
  ///
  /// In es, this message translates to:
  /// **'No se pudo comprobar si tienes cambios sin subir. Si borras los datos de este dispositivo, se pierden los que no se hayan subido.'**
  String get signOutDeleteLocalUnknown;

  /// No description provided for @signOutDeleteLocalWarning.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Tienes 1 cambio sin subir. Si borras los datos de este dispositivo, se pierde.} other{Tienes {count} cambios sin subir. Si borras los datos de este dispositivo, se pierden.}}'**
  String signOutDeleteLocalWarning(int count);

  /// No description provided for @txKindOwnAccounts.
  ///
  /// In es, this message translates to:
  /// **'Entre mis cuentas'**
  String get txKindOwnAccounts;

  /// No description provided for @txTransferHint.
  ///
  /// In es, this message translates to:
  /// **'¿Le pagaste a alguien por transferencia? Regístralo como gasto.'**
  String get txTransferHint;

  /// No description provided for @txTransferHintAction.
  ///
  /// In es, this message translates to:
  /// **'Registrar como gasto'**
  String get txTransferHintAction;

  /// No description provided for @txPaidToLabel.
  ///
  /// In es, this message translates to:
  /// **'Pagado a (opcional)'**
  String get txPaidToLabel;

  /// No description provided for @txPaidToHelper.
  ///
  /// In es, this message translates to:
  /// **'Por seguridad, anota solo los últimos 4 dígitos de la cuenta a la que transferiste.'**
  String get txPaidToHelper;

  /// No description provided for @categoryFieldLabel.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get categoryFieldLabel;

  /// No description provided for @categoryPickerSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get categoryPickerSearch;

  /// No description provided for @categoryPickerRecents.
  ///
  /// In es, this message translates to:
  /// **'Recientes'**
  String get categoryPickerRecents;

  /// No description provided for @categoryPickerNone.
  ///
  /// In es, this message translates to:
  /// **'Sin categoría'**
  String get categoryPickerNone;

  /// No description provided for @categoryPickerGeneral.
  ///
  /// In es, this message translates to:
  /// **'{name} (general)'**
  String categoryPickerGeneral(String name);

  /// No description provided for @categoryPickerBack.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get categoryPickerBack;

  /// No description provided for @setupDownloading.
  ///
  /// In es, this message translates to:
  /// **'Bajando tus datos…'**
  String get setupDownloading;

  /// No description provided for @setupNeedsConnection.
  ///
  /// In es, this message translates to:
  /// **'Necesitas conexión para la primera vez con esta cuenta'**
  String get setupNeedsConnection;

  /// No description provided for @setupFailed.
  ///
  /// In es, this message translates to:
  /// **'No pudimos preparar tus datos en este dispositivo. Intenta de nuevo.'**
  String get setupFailed;

  /// No description provided for @setupRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get setupRetry;

  /// No description provided for @setupHiddenLocalData.
  ///
  /// In es, this message translates to:
  /// **'Este dispositivo guarda datos de antes de tener cuenta. No se mezclaron con los de esta cuenta y siguen aquí.'**
  String get setupHiddenLocalData;

  /// No description provided for @startFailed.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir tu sesión en este dispositivo. Tus datos siguen guardados. Intenta de nuevo.'**
  String get startFailed;

  /// No description provided for @updateSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar actualización'**
  String get updateSearch;

  /// No description provided for @updateCurrentVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión {version}'**
  String updateCurrentVersion(String version);

  /// No description provided for @updateSearching.
  ///
  /// In es, this message translates to:
  /// **'Buscando…'**
  String get updateSearching;

  /// No description provided for @updateNone.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes la última versión'**
  String get updateNone;

  /// No description provided for @updateTitle.
  ///
  /// In es, this message translates to:
  /// **'Hay una versión nueva: {version}'**
  String updateTitle(String version);

  /// No description provided for @updateNotes.
  ///
  /// In es, this message translates to:
  /// **'Novedades'**
  String get updateNotes;

  /// No description provided for @updateLater.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get updateLater;

  /// No description provided for @updateInstall.
  ///
  /// In es, this message translates to:
  /// **'Actualizar'**
  String get updateInstall;

  /// No description provided for @updateDownloading.
  ///
  /// In es, this message translates to:
  /// **'Descargando… {percent} %'**
  String updateDownloading(int percent);

  /// No description provided for @updateInstalling.
  ///
  /// In es, this message translates to:
  /// **'Abriendo el instalador…'**
  String get updateInstalling;

  /// No description provided for @updateCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get updateCancel;

  /// No description provided for @updateRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get updateRetry;

  /// No description provided for @updatePermission.
  ///
  /// In es, this message translates to:
  /// **'Android necesita tu permiso para que Finan instale su actualización. Actívalo en los ajustes, vuelve aquí y toca Actualizar.'**
  String get updatePermission;

  /// No description provided for @updateOpenSettings.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes'**
  String get updateOpenSettings;

  /// No description provided for @lockTitle.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu PIN'**
  String get lockTitle;

  /// No description provided for @lockPinLabel.
  ///
  /// In es, this message translates to:
  /// **'PIN, {count} de 6 dígitos'**
  String lockPinLabel(int count);

  /// No description provided for @lockBackspace.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get lockBackspace;

  /// No description provided for @lockWrong.
  ///
  /// In es, this message translates to:
  /// **'PIN incorrecto. {left, plural, =1{Te queda 1 intento} other{Te quedan {left} intentos}} antes de esperar.'**
  String lockWrong(int left);

  /// No description provided for @lockWait.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Prueba de nuevo en {time}.'**
  String lockWait(String time);

  /// No description provided for @lockWrongNoCount.
  ///
  /// In es, this message translates to:
  /// **'PIN incorrecto.'**
  String get lockWrongNoCount;

  /// No description provided for @lockFailed.
  ///
  /// In es, this message translates to:
  /// **'No pudimos comprobar el PIN. Revisa que haya espacio libre e intenta de nuevo.'**
  String get lockFailed;

  /// No description provided for @lockUnreadable.
  ///
  /// In es, this message translates to:
  /// **'No pudimos leer tu PIN en este dispositivo. Tus datos siguen guardados.'**
  String get lockUnreadable;

  /// No description provided for @lockRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get lockRetry;

  /// No description provided for @lockForgot.
  ///
  /// In es, this message translates to:
  /// **'Olvidé mi PIN'**
  String get lockForgot;

  /// No description provided for @lockBiometricsAction.
  ///
  /// In es, this message translates to:
  /// **'Usar huella o rostro'**
  String get lockBiometricsAction;

  /// No description provided for @lockBiometricsTitle.
  ///
  /// In es, this message translates to:
  /// **'Desbloquear Finan'**
  String get lockBiometricsTitle;

  /// No description provided for @lockBiometricsReason.
  ///
  /// In es, this message translates to:
  /// **'Usa tu huella o rostro para abrir Finan'**
  String get lockBiometricsReason;

  /// No description provided for @lockBiometricsCancel.
  ///
  /// In es, this message translates to:
  /// **'Usar PIN'**
  String get lockBiometricsCancel;

  /// No description provided for @lockCovered.
  ///
  /// In es, this message translates to:
  /// **'Finan está oculta'**
  String get lockCovered;

  /// No description provided for @forgotPinTitle.
  ///
  /// In es, this message translates to:
  /// **'Crear otro PIN'**
  String get forgotPinTitle;

  /// No description provided for @forgotPinBody.
  ///
  /// In es, this message translates to:
  /// **'Te enviaremos un código a {email}. Con él puedes crear otro PIN. Tus datos no se tocan.'**
  String forgotPinBody(String email);

  /// No description provided for @forgotPinSend.
  ///
  /// In es, this message translates to:
  /// **'Enviar código'**
  String get forgotPinSend;

  /// No description provided for @forgotPinConfirm.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get forgotPinConfirm;

  /// No description provided for @newPinTitle.
  ///
  /// In es, this message translates to:
  /// **'Elige un PIN de 6 dígitos'**
  String get newPinTitle;

  /// No description provided for @newPinRepeat.
  ///
  /// In es, this message translates to:
  /// **'Escríbelo otra vez'**
  String get newPinRepeat;

  /// No description provided for @newPinMismatch.
  ///
  /// In es, this message translates to:
  /// **'Los PIN no coinciden. Empieza de nuevo.'**
  String get newPinMismatch;

  /// No description provided for @newPinWeak.
  ///
  /// In es, this message translates to:
  /// **'Ese PIN es muy fácil de adivinar. Elige otro.'**
  String get newPinWeak;

  /// No description provided for @currentPinTitle.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu PIN actual'**
  String get currentPinTitle;

  /// No description provided for @securityTitle.
  ///
  /// In es, this message translates to:
  /// **'Seguridad'**
  String get securityTitle;

  /// No description provided for @securityMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Bloqueo con PIN y privacidad'**
  String get securityMoreSubtitle;

  /// No description provided for @securityPinSwitch.
  ///
  /// In es, this message translates to:
  /// **'Bloquear con PIN'**
  String get securityPinSwitch;

  /// No description provided for @securityPinSwitchHelp.
  ///
  /// In es, this message translates to:
  /// **'Pide el PIN al abrir Finan en este dispositivo'**
  String get securityPinSwitchHelp;

  /// No description provided for @securityChangePin.
  ///
  /// In es, this message translates to:
  /// **'Cambiar PIN'**
  String get securityChangePin;

  /// No description provided for @securityBiometrics.
  ///
  /// In es, this message translates to:
  /// **'Huella o rostro'**
  String get securityBiometrics;

  /// No description provided for @securityBiometricsHelp.
  ///
  /// In es, this message translates to:
  /// **'Sirve cualquier huella o rostro registrado en el teléfono'**
  String get securityBiometricsHelp;

  /// No description provided for @securityDelay.
  ///
  /// In es, this message translates to:
  /// **'Bloquear al salir'**
  String get securityDelay;

  /// No description provided for @securityDelayNow.
  ///
  /// In es, this message translates to:
  /// **'Al momento'**
  String get securityDelayNow;

  /// No description provided for @securityDelayMinutes.
  ///
  /// In es, this message translates to:
  /// **'{minutes, plural, =1{Después de 1 minuto} other{Después de {minutes} minutos}}'**
  String securityDelayMinutes(int minutes);

  /// No description provided for @securityHideOnBlur.
  ///
  /// In es, this message translates to:
  /// **'Ocultar al cambiar de ventana'**
  String get securityHideOnBlur;

  /// No description provided for @securityHideOnBlurHelp.
  ///
  /// In es, this message translates to:
  /// **'Tapa Finan mientras usas otra ventana'**
  String get securityHideOnBlurHelp;

  /// No description provided for @securityBlockScreenshots.
  ///
  /// In es, this message translates to:
  /// **'Impedir capturas de pantalla'**
  String get securityBlockScreenshots;

  /// No description provided for @securityNotChanged.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cambiarlo. Intenta de nuevo.'**
  String get securityNotChanged;

  /// No description provided for @securityLimits.
  ///
  /// In es, this message translates to:
  /// **'El PIN protege la pantalla. No cifra los archivos guardados en este dispositivo.'**
  String get securityLimits;

  /// No description provided for @securityNoRecovery.
  ///
  /// In es, this message translates to:
  /// **'Esta versión no tiene cuenta: si olvidas el PIN, no podrás recuperarlo.'**
  String get securityNoRecovery;

  /// No description provided for @moreLocalOnly.
  ///
  /// In es, this message translates to:
  /// **'Tus datos se guardan solo en este dispositivo.'**
  String get moreLocalOnly;

  /// No description provided for @backupTitle.
  ///
  /// In es, this message translates to:
  /// **'Respaldo e importación'**
  String get backupTitle;

  /// No description provided for @backupExport.
  ///
  /// In es, this message translates to:
  /// **'Exportar'**
  String get backupExport;

  /// No description provided for @backupImport.
  ///
  /// In es, this message translates to:
  /// **'Importar'**
  String get backupImport;

  /// No description provided for @backupEncrypted.
  ///
  /// In es, this message translates to:
  /// **'Respaldo cifrado'**
  String get backupEncrypted;

  /// No description provided for @backupEncryptedHint.
  ///
  /// In es, this message translates to:
  /// **'Todo, protegido con una contraseña'**
  String get backupEncryptedHint;

  /// No description provided for @backupPlain.
  ///
  /// In es, this message translates to:
  /// **'Respaldo sin cifrar (JSON)'**
  String get backupPlain;

  /// No description provided for @backupPlainHint.
  ///
  /// In es, this message translates to:
  /// **'Cualquiera que tenga el archivo puede leerlo'**
  String get backupPlainHint;

  /// No description provided for @backupPlainConfirm.
  ///
  /// In es, this message translates to:
  /// **'Este archivo lleva todas tus cuentas y movimientos. Cualquiera que lo abra podrá leerlos.'**
  String get backupPlainConfirm;

  /// No description provided for @backupPlainSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar sin cifrar'**
  String get backupPlainSave;

  /// No description provided for @backupCsv.
  ///
  /// In es, this message translates to:
  /// **'Movimientos (CSV)'**
  String get backupCsv;

  /// No description provided for @backupCsvHint.
  ///
  /// In es, this message translates to:
  /// **'Para Excel u hojas de cálculo. Sin cifrar'**
  String get backupCsvHint;

  /// No description provided for @backupRestore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar respaldo'**
  String get backupRestore;

  /// No description provided for @backupRestoreHint.
  ///
  /// In es, this message translates to:
  /// **'Cifrado o sin cifrar. Verás un resumen antes de aplicar cambios'**
  String get backupRestoreHint;

  /// No description provided for @backupStatement.
  ///
  /// In es, this message translates to:
  /// **'Extracto bancario (CSV)'**
  String get backupStatement;

  /// No description provided for @backupStatementHint.
  ///
  /// In es, this message translates to:
  /// **'Asigna las columnas y revisa antes de importar'**
  String get backupStatementHint;

  /// No description provided for @backupFooter.
  ///
  /// In es, this message translates to:
  /// **'Guarda tus respaldos fuera de este dispositivo. Los cifrados solo se abren en Finan 0.0.9 o posterior.'**
  String get backupFooter;

  /// No description provided for @backupSaved.
  ///
  /// In es, this message translates to:
  /// **'Respaldo guardado'**
  String get backupSaved;

  /// No description provided for @backupCsvSaved.
  ///
  /// In es, this message translates to:
  /// **'CSV guardado'**
  String get backupCsvSaved;

  /// No description provided for @backupEncrypting.
  ///
  /// In es, this message translates to:
  /// **'Cifrando…'**
  String get backupEncrypting;

  /// No description provided for @backupPassword.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get backupPassword;

  /// No description provided for @backupPasswordRepeat.
  ///
  /// In es, this message translates to:
  /// **'Repite la contraseña'**
  String get backupPasswordRepeat;

  /// No description provided for @backupPasswordShow.
  ///
  /// In es, this message translates to:
  /// **'Mostrar contraseña'**
  String get backupPasswordShow;

  /// No description provided for @backupPasswordWarning.
  ///
  /// In es, this message translates to:
  /// **'Si olvidas esta contraseña, nadie podrá abrir este respaldo. Finan no la guarda.'**
  String get backupPasswordWarning;

  /// No description provided for @backupPasswordShort.
  ///
  /// In es, this message translates to:
  /// **'Usa al menos {count} caracteres'**
  String backupPasswordShort(int count);

  /// No description provided for @backupPasswordsDiffer.
  ///
  /// In es, this message translates to:
  /// **'Las contraseñas no coinciden'**
  String get backupPasswordsDiffer;

  /// No description provided for @backupSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar respaldo'**
  String get backupSave;

  /// No description provided for @backupCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get backupCancel;

  /// No description provided for @backupOpenTitle.
  ///
  /// In es, this message translates to:
  /// **'Respaldo protegido'**
  String get backupOpenTitle;

  /// No description provided for @backupOpenMessage.
  ///
  /// In es, this message translates to:
  /// **'Escribe la contraseña con la que lo guardaste.'**
  String get backupOpenMessage;

  /// No description provided for @backupOpen.
  ///
  /// In es, this message translates to:
  /// **'Abrir'**
  String get backupOpen;

  /// No description provided for @backupOpening.
  ///
  /// In es, this message translates to:
  /// **'Abriendo…'**
  String get backupOpening;

  /// No description provided for @inboxTitle.
  ///
  /// In es, this message translates to:
  /// **'Pendientes de revisión'**
  String get inboxTitle;

  /// No description provided for @inboxMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Alertas del banco por aprobar'**
  String get inboxMoreSubtitle;

  /// No description provided for @inboxPaste.
  ///
  /// In es, this message translates to:
  /// **'Pegar alerta'**
  String get inboxPaste;

  /// No description provided for @inboxPasteHint.
  ///
  /// In es, this message translates to:
  /// **'Pega aquí el texto de la alerta de tu banco (correo, SMS o notificación).'**
  String get inboxPasteHint;

  /// No description provided for @inboxRead.
  ///
  /// In es, this message translates to:
  /// **'Leer'**
  String get inboxRead;

  /// No description provided for @inboxApprove.
  ///
  /// In es, this message translates to:
  /// **'Aprobar'**
  String get inboxApprove;

  /// No description provided for @inboxEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get inboxEdit;

  /// No description provided for @inboxDiscard.
  ///
  /// In es, this message translates to:
  /// **'Descartar'**
  String get inboxDiscard;

  /// No description provided for @inboxApproveReady.
  ///
  /// In es, this message translates to:
  /// **'Aprobar listos ({count})'**
  String inboxApproveReady(int count);

  /// No description provided for @inboxHomeCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 movimiento por revisar} other{{count} movimientos por revisar}}'**
  String inboxHomeCount(int count);

  /// No description provided for @inboxReady.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get inboxReady;

  /// No description provided for @inboxMissingAccount.
  ///
  /// In es, this message translates to:
  /// **'Falta cuenta'**
  String get inboxMissingAccount;

  /// No description provided for @inboxMissingDestination.
  ///
  /// In es, this message translates to:
  /// **'Falta cuenta destino'**
  String get inboxMissingDestination;

  /// No description provided for @inboxDestination.
  ///
  /// In es, this message translates to:
  /// **'Entrará a {account}'**
  String inboxDestination(String account);

  /// No description provided for @inboxCreateWallet.
  ///
  /// In es, this message translates to:
  /// **'Crear Cartera/monedero'**
  String get inboxCreateWallet;

  /// No description provided for @inboxChooseWallet.
  ///
  /// In es, this message translates to:
  /// **'Elegir cartera'**
  String get inboxChooseWallet;

  /// No description provided for @inboxChooseWalletTitle.
  ///
  /// In es, this message translates to:
  /// **'¿A qué cartera entran los retiros?'**
  String get inboxChooseWalletTitle;

  /// No description provided for @inboxChooseWalletBody.
  ///
  /// In es, this message translates to:
  /// **'Los próximos retiros también entrarán ahí. Puedes cambiarla al editar la cuenta.'**
  String get inboxChooseWalletBody;

  /// No description provided for @inboxWalletName.
  ///
  /// In es, this message translates to:
  /// **'Cartera/monedero'**
  String get inboxWalletName;

  /// No description provided for @inboxWalletCreatedTitle.
  ///
  /// In es, this message translates to:
  /// **'Cartera creada'**
  String get inboxWalletCreatedTitle;

  /// No description provided for @inboxWalletCreatedOk.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get inboxWalletCreatedOk;

  /// No description provided for @inboxWalletCreated.
  ///
  /// In es, this message translates to:
  /// **'Empieza con saldo 0. Si ya tenías efectivo, edita su saldo inicial en Cuentas.'**
  String get inboxWalletCreated;

  /// No description provided for @inboxNeedsRate.
  ///
  /// In es, this message translates to:
  /// **'Necesita tasa'**
  String get inboxNeedsRate;

  /// No description provided for @inboxCurrencyMismatch.
  ///
  /// In es, this message translates to:
  /// **'Moneda distinta de la cuenta'**
  String get inboxCurrencyMismatch;

  /// No description provided for @inboxPossibleDuplicate.
  ///
  /// In es, this message translates to:
  /// **'Posible duplicado'**
  String get inboxPossibleDuplicate;

  /// No description provided for @inboxDeclined.
  ///
  /// In es, this message translates to:
  /// **'Declinada: no se registra'**
  String get inboxDeclined;

  /// No description provided for @inboxDamaged.
  ///
  /// In es, this message translates to:
  /// **'Dañado'**
  String get inboxDamaged;

  /// No description provided for @inboxUnreadable.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer'**
  String get inboxUnreadable;

  /// No description provided for @inboxNoAmount.
  ///
  /// In es, this message translates to:
  /// **'No encontramos un monto en este texto'**
  String get inboxNoAmount;

  /// No description provided for @inboxAlreadyPasted.
  ///
  /// In es, this message translates to:
  /// **'Ya pegaste esta alerta'**
  String get inboxAlreadyPasted;

  /// No description provided for @inboxOcrCheckNumbers.
  ///
  /// In es, this message translates to:
  /// **'Revisa el monto y la fecha: el lector de imágenes puede confundir números.'**
  String get inboxOcrCheckNumbers;

  /// No description provided for @inboxShareNoText.
  ///
  /// In es, this message translates to:
  /// **'No encontramos texto en lo que compartiste.'**
  String get inboxShareNoText;

  /// No description provided for @inboxOcrNoText.
  ///
  /// In es, this message translates to:
  /// **'No encontramos texto en la captura.'**
  String get inboxOcrNoText;

  /// No description provided for @inboxOcrReading.
  ///
  /// In es, this message translates to:
  /// **'Leyendo la captura…'**
  String get inboxOcrReading;

  /// No description provided for @inboxOcrButton.
  ///
  /// In es, this message translates to:
  /// **'Leer de una captura'**
  String get inboxOcrButton;

  /// No description provided for @inboxOcrReplaceTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Reemplazar el texto?'**
  String get inboxOcrReplaceTitle;

  /// No description provided for @inboxOcrReplaceBody.
  ///
  /// In es, this message translates to:
  /// **'El texto que escribiste se cambiará por el de la captura.'**
  String get inboxOcrReplaceBody;

  /// No description provided for @inboxOcrReplace.
  ///
  /// In es, this message translates to:
  /// **'Reemplazar'**
  String get inboxOcrReplace;

  /// No description provided for @inboxOcrReplaceCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get inboxOcrReplaceCancel;

  /// No description provided for @inboxOcrTooLarge.
  ///
  /// In es, this message translates to:
  /// **'La imagen es muy grande o no se puede abrir.'**
  String get inboxOcrTooLarge;

  /// No description provided for @inboxOcrUnreadable.
  ///
  /// In es, this message translates to:
  /// **'La imagen es muy grande o no se puede abrir.'**
  String get inboxOcrUnreadable;

  /// No description provided for @inboxOcrNoLanguage.
  ///
  /// In es, this message translates to:
  /// **'Windows no tiene un idioma con reconocimiento de texto. Agrégalo en Configuración > Hora e idioma.'**
  String get inboxOcrNoLanguage;

  /// No description provided for @inboxOcrNeedsConnection.
  ///
  /// In es, this message translates to:
  /// **'Necesitas conexión la primera vez que lees una captura en la web.'**
  String get inboxOcrNeedsConnection;

  /// No description provided for @inboxApprovedCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 aprobado} other{{count} aprobados}}'**
  String inboxApprovedCount(int count);

  /// No description provided for @inboxFailedCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 no se pudo aprobar} other{{count} no se pudieron aprobar}}'**
  String inboxFailedCount(int count);

  /// No description provided for @inboxApproved.
  ///
  /// In es, this message translates to:
  /// **'Movimiento aprobado'**
  String get inboxApproved;

  /// No description provided for @inboxDiscarded.
  ///
  /// In es, this message translates to:
  /// **'Descartado'**
  String get inboxDiscarded;

  /// No description provided for @inboxUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get inboxUndo;

  /// No description provided for @inboxEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'No tienes movimientos por revisar'**
  String get inboxEmptyTitle;

  /// No description provided for @inboxEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Pega la alerta de tu banco y Finan la convierte en un movimiento para que la revises.'**
  String get inboxEmptyMessage;

  /// No description provided for @inboxNoDescription.
  ///
  /// In es, this message translates to:
  /// **'Sin descripción'**
  String get inboxNoDescription;

  /// No description provided for @inboxSuggestedCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría sugerida: {category}'**
  String inboxSuggestedCategory(String category);

  /// No description provided for @inboxError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo completar. Intenta de nuevo.'**
  String get inboxError;

  /// No description provided for @inboxNotifEntry.
  ///
  /// In es, this message translates to:
  /// **'Leer notificaciones'**
  String get inboxNotifEntry;

  /// No description provided for @inboxNotifIntro.
  ///
  /// In es, this message translates to:
  /// **'Finan leerá solo las notificaciones de las apps que elijas. Lo que encuentre irá a Pendientes; nada se registra sin tu aprobación.'**
  String get inboxNotifIntro;

  /// No description provided for @inboxNotifSwitch.
  ///
  /// In es, this message translates to:
  /// **'Leer notificaciones del banco'**
  String get inboxNotifSwitch;

  /// No description provided for @inboxNotifSwitchNeedsAccess.
  ///
  /// In es, this message translates to:
  /// **'Da acceso primero'**
  String get inboxNotifSwitchNeedsAccess;

  /// No description provided for @inboxNotifSwitchNeedsApp.
  ///
  /// In es, this message translates to:
  /// **'Marca al menos una app'**
  String get inboxNotifSwitchNeedsApp;

  /// No description provided for @inboxNotifAccessGranted.
  ///
  /// In es, this message translates to:
  /// **'Acceso del sistema: dado'**
  String get inboxNotifAccessGranted;

  /// No description provided for @inboxNotifAccessMissing.
  ///
  /// In es, this message translates to:
  /// **'Acceso del sistema: falta'**
  String get inboxNotifAccessMissing;

  /// No description provided for @inboxNotifGiveAccess.
  ///
  /// In es, this message translates to:
  /// **'Dar acceso'**
  String get inboxNotifGiveAccess;

  /// No description provided for @inboxNotifRestrictedHint.
  ///
  /// In es, this message translates to:
  /// **'Si Android dice «Ajuste restringido»: abre la información de la app, toca ⋮ y elige «Permitir ajustes restringidos». Luego vuelve y da el acceso.'**
  String get inboxNotifRestrictedHint;

  /// No description provided for @inboxNotifOpenAppInfo.
  ///
  /// In es, this message translates to:
  /// **'Abrir información de la app'**
  String get inboxNotifOpenAppInfo;

  /// No description provided for @inboxNotifApps.
  ///
  /// In es, this message translates to:
  /// **'Apps que Finan escucha'**
  String get inboxNotifApps;

  /// No description provided for @inboxNotifSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar app'**
  String get inboxNotifSearch;

  /// No description provided for @inboxNotifNoMatch.
  ///
  /// In es, this message translates to:
  /// **'Ninguna app coincide'**
  String get inboxNotifNoMatch;

  /// No description provided for @inboxNotifOpenAndroid.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes de Android'**
  String get inboxNotifOpenAndroid;

  /// No description provided for @inboxNotifTurnedOff.
  ///
  /// In es, this message translates to:
  /// **'Apagado. Para quitar el acceso, hazlo en los ajustes de Android.'**
  String get inboxNotifTurnedOff;

  /// No description provided for @inboxNotifUnreadable.
  ///
  /// In es, this message translates to:
  /// **'No la entendí · {source}'**
  String inboxNotifUnreadable(String source);

  /// No description provided for @inboxNotifUnreadableNoSource.
  ///
  /// In es, this message translates to:
  /// **'No la entendí'**
  String get inboxNotifUnreadableNoSource;

  /// No description provided for @inboxNotifFillByHand.
  ///
  /// In es, this message translates to:
  /// **'Llenar a mano'**
  String get inboxNotifFillByHand;

  /// No description provided for @inboxNotifHidden.
  ///
  /// In es, this message translates to:
  /// **'Texto oculto'**
  String get inboxNotifHidden;

  /// No description provided for @inboxNotifFormHeader.
  ///
  /// In es, this message translates to:
  /// **'Texto de la notificación'**
  String get inboxNotifFormHeader;

  /// No description provided for @moreTitle.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get moreTitle;

  /// No description provided for @moreOtherOptions.
  ///
  /// In es, this message translates to:
  /// **'Otras opciones'**
  String get moreOtherOptions;

  /// No description provided for @moreOtherOptionsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Categorías, recurrentes, préstamos, metas y más'**
  String get moreOtherOptionsSubtitle;

  /// No description provided for @moreSettings.
  ///
  /// In es, this message translates to:
  /// **'Configuración'**
  String get moreSettings;

  /// No description provided for @moreSettingsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Cuenta, seguridad, preferencias y respaldo'**
  String get moreSettingsSubtitle;

  /// No description provided for @categoriesTitle.
  ///
  /// In es, this message translates to:
  /// **'Categorías'**
  String get categoriesTitle;

  /// No description provided for @categoriesMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Gastos e ingresos, con subcategorías'**
  String get categoriesMoreSubtitle;

  /// No description provided for @incomeSourcesTitle.
  ///
  /// In es, this message translates to:
  /// **'Fuentes de ingreso'**
  String get incomeSourcesTitle;

  /// No description provided for @incomeSourcesMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Salario, alquileres, freelance y más'**
  String get incomeSourcesMoreSubtitle;

  /// No description provided for @preferencesTitle.
  ///
  /// In es, this message translates to:
  /// **'Preferencias'**
  String get preferencesTitle;

  /// No description provided for @preferencesMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Moneda base y otras monedas'**
  String get preferencesMoreSubtitle;

  /// No description provided for @appearanceTitle.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get appearanceTitle;

  /// No description provided for @appearanceMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Tema, color de la app y tarjetas de Inicio'**
  String get appearanceMoreSubtitle;

  /// No description provided for @appearanceAccent.
  ///
  /// In es, this message translates to:
  /// **'Color de la app'**
  String get appearanceAccent;

  /// No description provided for @appearanceAccentHelp.
  ///
  /// In es, this message translates to:
  /// **'Cambia botones y selecciones. Los ingresos siguen en verde y los gastos en terracota.'**
  String get appearanceAccentHelp;

  /// No description provided for @appearanceHome.
  ///
  /// In es, this message translates to:
  /// **'Tarjetas de Inicio'**
  String get appearanceHome;

  /// No description provided for @appearanceHomeHelp.
  ///
  /// In es, this message translates to:
  /// **'Marca las que quieres ver y usa las flechas para ordenarlas. Algunas solo salen cuando tienen algo que mostrar. En pantallas anchas se reparten en dos columnas.'**
  String get appearanceHomeHelp;

  /// No description provided for @appearanceReset.
  ///
  /// In es, this message translates to:
  /// **'Volver a lo original'**
  String get appearanceReset;

  /// No description provided for @homeSectionMonth.
  ///
  /// In es, this message translates to:
  /// **'Resumen del mes'**
  String get homeSectionMonth;

  /// No description provided for @homeSectionByType.
  ///
  /// In es, this message translates to:
  /// **'Por tipo de cuenta'**
  String get homeSectionByType;

  /// No description provided for @homeSectionInbox.
  ///
  /// In es, this message translates to:
  /// **'Pendientes de revisión'**
  String get homeSectionInbox;

  /// No description provided for @homeSectionLoanAlerts.
  ///
  /// In es, this message translates to:
  /// **'Avisos de préstamos y ahorros'**
  String get homeSectionLoanAlerts;

  /// No description provided for @homeSectionLoanAlertsHidden.
  ///
  /// In es, this message translates to:
  /// **'Las cuotas vencidas ya no saldrán en Inicio. Míralas en Préstamos.'**
  String get homeSectionLoanAlertsHidden;

  /// No description provided for @homeSectionUp.
  ///
  /// In es, this message translates to:
  /// **'Subir {name}'**
  String homeSectionUp(String name);

  /// No description provided for @homeSectionDown.
  ///
  /// In es, this message translates to:
  /// **'Bajar {name}'**
  String homeSectionDown(String name);

  /// No description provided for @homeCustomize.
  ///
  /// In es, this message translates to:
  /// **'Personalizar Inicio'**
  String get homeCustomize;

  /// No description provided for @colorName.
  ///
  /// In es, this message translates to:
  /// **'{token, select, forest{Verde bosque} sage{Salvia} olive{Oliva} mint{Menta} teal{Verde azulado} ocean{Azul océano} slate{Azul pizarra} indigo{Índigo} lavender{Lavanda} plum{Ciruela} berry{Frambuesa} rose{Rosa} wine{Vino} terracotta{Terracota} orange{Naranja} amber{Ámbar} mustard{Mostaza} sand{Arena} coffee{Café} graphite{Grafito} other{Color}}'**
  String colorName(String token);

  /// No description provided for @iconName.
  ///
  /// In es, this message translates to:
  /// **'{icon, select, restaurant{Restaurante} home{Casa} bolt{Electricidad} car{Carro} health{Salud} school{Estudios} leisure{Entretenimiento} shopping{Compras} bank{Banco} more{Otros} work{Trabajo} store{Negocio} trending{Inversión} refund{Reembolso} gift{Regalo} pets{Mascotas} family{Familia} travel{Viajes} phone{Teléfono} sport{Ejercicio} cafe{Cafetería} groceries{Supermercado} fastfood{Comida rápida} bar{Bebidas} fuel{Combustible} bus{Transporte público} taxi{Taxi} motorcycle{Motor} parking{Parqueo} repair{Reparaciones} water{Agua} internet{Internet} tv{Televisión} music{Música} games{Videojuegos} movie{Cine} book{Libros} computer{Computadora} clothes{Ropa} beauty{Peluquería} medicine{Medicinas} baby{Bebé} savings{Ahorro} card{Tarjeta} cash{Efectivo} tax{Impuestos} insurance{Seguro} donation{Donaciones} church{Iglesia} beach{Playa} hotel{Hotel} cleaning{Limpieza} garden{Jardín} party{Fiesta} other{Ícono}}'**
  String iconName(String icon);

  /// No description provided for @exchangeRatesTitle.
  ///
  /// In es, this message translates to:
  /// **'Tasas de cambio'**
  String get exchangeRatesTitle;

  /// No description provided for @exchangeRatesMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Historial y tasas actuales'**
  String get exchangeRatesMoreSubtitle;

  /// No description provided for @backupMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'JSON, CSV y extractos bancarios'**
  String get backupMoreSubtitle;

  /// No description provided for @privacyModeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Modo privacidad'**
  String get privacyModeSubtitle;

  /// No description provided for @shortcutsLabel.
  ///
  /// In es, this message translates to:
  /// **'Accesos directos'**
  String get shortcutsLabel;

  /// No description provided for @shortcutInbox.
  ///
  /// In es, this message translates to:
  /// **'Pendientes'**
  String get shortcutInbox;

  /// No description provided for @bugReportTitle.
  ///
  /// In es, this message translates to:
  /// **'Reportar un problema'**
  String get bugReportTitle;

  /// No description provided for @bugReportMoreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Anónimo: sin tu nombre ni tu correo'**
  String get bugReportMoreSubtitle;

  /// No description provided for @bugReportKindBug.
  ///
  /// In es, this message translates to:
  /// **'Error'**
  String get bugReportKindBug;

  /// No description provided for @bugReportKindIdea.
  ///
  /// In es, this message translates to:
  /// **'Idea'**
  String get bugReportKindIdea;

  /// No description provided for @bugReportKindOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get bugReportKindOther;

  /// No description provided for @bugReportMessageLabel.
  ///
  /// In es, this message translates to:
  /// **'Qué pasó'**
  String get bugReportMessageLabel;

  /// No description provided for @bugReportMessageHint.
  ///
  /// In es, this message translates to:
  /// **'Qué hacías, qué esperabas y qué pasó'**
  String get bugReportMessageHint;

  /// No description provided for @bugReportPrivacyNote.
  ///
  /// In es, this message translates to:
  /// **'No escribas montos, números de cuenta, nombres ni correos.'**
  String get bugReportPrivacyNote;

  /// No description provided for @bugReportSends.
  ///
  /// In es, this message translates to:
  /// **'Se envía sin tu nombre ni tu correo. Solo incluye la versión {version} y la plataforma {platform}.'**
  String bugReportSends(String version, String platform);

  /// No description provided for @bugReportSend.
  ///
  /// In es, this message translates to:
  /// **'Enviar'**
  String get bugReportSend;

  /// No description provided for @bugReportSent.
  ///
  /// In es, this message translates to:
  /// **'Gracias. Recibimos tu reporte.'**
  String get bugReportSent;

  /// No description provided for @insightsTitle.
  ///
  /// In es, this message translates to:
  /// **'El asistente notó'**
  String get insightsTitle;

  /// No description provided for @insightNoCategory.
  ///
  /// In es, this message translates to:
  /// **'Sin categoría'**
  String get insightNoCategory;

  /// No description provided for @insightLargeTitle.
  ///
  /// In es, this message translates to:
  /// **'Gasto grande en {category}'**
  String insightLargeTitle(String category);

  /// No description provided for @insightLargeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{date} · unas {times} veces lo normal'**
  String insightLargeSubtitle(String date, int times);

  /// No description provided for @insightSpikeTitle.
  ///
  /// In es, this message translates to:
  /// **'{category} subió {percent} %'**
  String insightSpikeTitle(String category, String percent);

  /// No description provided for @insightSpikeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Este mes, frente a tu promedio a esta fecha'**
  String get insightSpikeSubtitle;

  /// No description provided for @insightSubscriptionTitle.
  ///
  /// In es, this message translates to:
  /// **'{name} se cobra cada mes'**
  String insightSubscriptionTitle(String name);

  /// No description provided for @insightSubscriptionSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{months} meses seguidos y no es recurrente. ¿Es una suscripción?'**
  String insightSubscriptionSubtitle(int months);

  /// No description provided for @insightSmallTitle.
  ///
  /// In es, this message translates to:
  /// **'{count} gastos pequeños en {category}'**
  String insightSmallTitle(int count, String category);

  /// No description provided for @insightSmallSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Este mes, juntos suman'**
  String get insightSmallSubtitle;

  /// No description provided for @receiptScan.
  ///
  /// In es, this message translates to:
  /// **'Escanear factura'**
  String get receiptScan;

  /// No description provided for @receiptTakePhoto.
  ///
  /// In es, this message translates to:
  /// **'Tomar foto'**
  String get receiptTakePhoto;

  /// No description provided for @receiptPickImage.
  ///
  /// In es, this message translates to:
  /// **'Elegir imagen'**
  String get receiptPickImage;

  /// No description provided for @receiptReading.
  ///
  /// In es, this message translates to:
  /// **'Leyendo la factura…'**
  String get receiptReading;

  /// No description provided for @receiptReview.
  ///
  /// In es, this message translates to:
  /// **'Revisa el monto y la fecha antes de guardar.'**
  String get receiptReview;

  /// No description provided for @receiptMissing.
  ///
  /// In es, this message translates to:
  /// **'No encontramos: {fields}.'**
  String receiptMissing(String fields);

  /// No description provided for @receiptFieldAmount.
  ///
  /// In es, this message translates to:
  /// **'el monto'**
  String get receiptFieldAmount;

  /// No description provided for @receiptFieldDate.
  ///
  /// In es, this message translates to:
  /// **'la fecha'**
  String get receiptFieldDate;

  /// No description provided for @receiptFieldMerchant.
  ///
  /// In es, this message translates to:
  /// **'el comercio'**
  String get receiptFieldMerchant;

  /// No description provided for @receiptOtherCurrency.
  ///
  /// In es, this message translates to:
  /// **'El total está en {receiptCurrency} y la cuenta en {accountCurrency}: escribe el monto o cambia la cuenta.'**
  String receiptOtherCurrency(String receiptCurrency, String accountCurrency);

  /// No description provided for @receiptNothing.
  ///
  /// In es, this message translates to:
  /// **'No pudimos leer datos de la factura. Prueba con una foto más nítida o escribe el gasto.'**
  String get receiptNothing;

  /// No description provided for @receiptCameraFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo tomar la foto. Prueba con «Elegir imagen».'**
  String get receiptCameraFailed;

  /// No description provided for @receiptReplaceTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Reemplazar lo que escribiste?'**
  String get receiptReplaceTitle;

  /// No description provided for @receiptReplaceBody.
  ///
  /// In es, this message translates to:
  /// **'Los datos de la factura cambiarán campos que ya llenaste.'**
  String get receiptReplaceBody;

  /// No description provided for @receiptReplace.
  ///
  /// In es, this message translates to:
  /// **'Reemplazar'**
  String get receiptReplace;

  /// No description provided for @receiptKeep.
  ///
  /// In es, this message translates to:
  /// **'Dejar como está'**
  String get receiptKeep;

  /// No description provided for @accountLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la cuenta'**
  String get accountLoadError;

  /// No description provided for @accountNotFound.
  ///
  /// In es, this message translates to:
  /// **'La cuenta no existe'**
  String get accountNotFound;

  /// No description provided for @accountRestored.
  ///
  /// In es, this message translates to:
  /// **'Cuenta restaurada'**
  String get accountRestored;

  /// No description provided for @accountArchived.
  ///
  /// In es, this message translates to:
  /// **'Cuenta archivada'**
  String get accountArchived;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar cuenta?'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Solo se pueden eliminar cuentas sin movimientos. Si tiene historial, archívala.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleted.
  ///
  /// In es, this message translates to:
  /// **'Cuenta eliminada'**
  String get accountDeleted;

  /// No description provided for @accountCardBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo (negativo = deuda)'**
  String get accountCardBalance;

  /// No description provided for @accountCurrentBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo actual'**
  String get accountCurrentBalance;

  /// No description provided for @accountLimit.
  ///
  /// In es, this message translates to:
  /// **'Límite'**
  String get accountLimit;

  /// No description provided for @accountAvailable.
  ///
  /// In es, this message translates to:
  /// **'Disponible'**
  String get accountAvailable;

  /// No description provided for @accountStatement.
  ///
  /// In es, this message translates to:
  /// **'Corte'**
  String get accountStatement;

  /// No description provided for @accountDay.
  ///
  /// In es, this message translates to:
  /// **'Día {day}'**
  String accountDay(int day);

  /// No description provided for @accountPayment.
  ///
  /// In es, this message translates to:
  /// **'Pago'**
  String get accountPayment;

  /// No description provided for @accountNewMovement.
  ///
  /// In es, this message translates to:
  /// **'Movimiento'**
  String get accountNewMovement;

  /// No description provided for @accountAdjustBalance.
  ///
  /// In es, this message translates to:
  /// **'Ajustar saldo'**
  String get accountAdjustBalance;

  /// No description provided for @transactionsLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los movimientos'**
  String get transactionsLoadError;

  /// No description provided for @accountNoTransactions.
  ///
  /// In es, this message translates to:
  /// **'Sin movimientos en esta cuenta.'**
  String get accountNoTransactions;

  /// No description provided for @accountBalanceAdjusted.
  ///
  /// In es, this message translates to:
  /// **'Saldo ajustado'**
  String get accountBalanceAdjusted;

  /// No description provided for @accountAdjustHelp.
  ///
  /// In es, this message translates to:
  /// **'Escribe el saldo real. Se registrará un ajuste por la diferencia; no cuenta como ingreso ni gasto.'**
  String get accountAdjustHelp;

  /// No description provided for @accountRealBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo real'**
  String get accountRealBalance;

  /// No description provided for @accountAdjustConfirm.
  ///
  /// In es, this message translates to:
  /// **'Ajustar'**
  String get accountAdjustConfirm;

  /// No description provided for @accountUpdated.
  ///
  /// In es, this message translates to:
  /// **'Cuenta actualizada'**
  String get accountUpdated;

  /// No description provided for @accountCreated.
  ///
  /// In es, this message translates to:
  /// **'Cuenta creada'**
  String get accountCreated;

  /// No description provided for @accountEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar cuenta'**
  String get accountEditTitle;

  /// No description provided for @accountNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Nueva cuenta'**
  String get accountNewTitle;

  /// No description provided for @accountsSelectOne.
  ///
  /// In es, this message translates to:
  /// **'Elige una cuenta para ver su detalle'**
  String get accountsSelectOne;

  /// No description provided for @accountNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Banco Popular nómina'**
  String get accountNameHint;

  /// No description provided for @accountCurrencyHelp.
  ///
  /// In es, this message translates to:
  /// **'Agrega más monedas en Más › Preferencias'**
  String get accountCurrencyHelp;

  /// No description provided for @accountCurrentDebt.
  ///
  /// In es, this message translates to:
  /// **'Deuda actual'**
  String get accountCurrentDebt;

  /// No description provided for @accountOpeningBalance.
  ///
  /// In es, this message translates to:
  /// **'Saldo inicial'**
  String get accountOpeningBalance;

  /// No description provided for @accountDebtHelp.
  ///
  /// In es, this message translates to:
  /// **'Lo que debes hoy en la tarjeta'**
  String get accountDebtHelp;

  /// No description provided for @accountOpeningHelp.
  ///
  /// In es, this message translates to:
  /// **'Lo que hay en la cuenta hoy'**
  String get accountOpeningHelp;

  /// No description provided for @accountOpeningDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha del saldo inicial'**
  String get accountOpeningDate;

  /// No description provided for @accountCreditCard.
  ///
  /// In es, this message translates to:
  /// **'Tarjeta de crédito'**
  String get accountCreditCard;

  /// No description provided for @accountCreditLimit.
  ///
  /// In es, this message translates to:
  /// **'Límite de crédito'**
  String get accountCreditLimit;

  /// No description provided for @accountStatementDay.
  ///
  /// In es, this message translates to:
  /// **'Día de corte'**
  String get accountStatementDay;

  /// No description provided for @accountPaymentDay.
  ///
  /// In es, this message translates to:
  /// **'Día de pago'**
  String get accountPaymentDay;

  /// No description provided for @accountOptionalDetails.
  ///
  /// In es, this message translates to:
  /// **'Detalles opcionales'**
  String get accountOptionalDetails;

  /// No description provided for @accountInstitution.
  ///
  /// In es, this message translates to:
  /// **'Institución'**
  String get accountInstitution;

  /// No description provided for @accountLast4.
  ///
  /// In es, this message translates to:
  /// **'Últimos 4 dígitos'**
  String get accountLast4;

  /// No description provided for @accountLast4Help.
  ///
  /// In es, this message translates to:
  /// **'Nunca guardes el número completo'**
  String get accountLast4Help;

  /// No description provided for @accountIncludeInNetWorth.
  ///
  /// In es, this message translates to:
  /// **'Incluir en patrimonio neto'**
  String get accountIncludeInNetWorth;

  /// No description provided for @accountMainWallet.
  ///
  /// In es, this message translates to:
  /// **'Cartera principal'**
  String get accountMainWallet;

  /// No description provided for @accountMainWalletHelp.
  ///
  /// In es, this message translates to:
  /// **'Los retiros que avise tu banco entrarán aquí.'**
  String get accountMainWalletHelp;

  /// No description provided for @accountsLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las cuentas'**
  String get accountsLoadError;

  /// No description provided for @accountsEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes cuentas'**
  String get accountsEmptyTitle;

  /// No description provided for @accountsEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Agrega tu efectivo, cuentas bancarias o tarjetas para empezar a registrar movimientos.'**
  String get accountsEmptyMessage;

  /// No description provided for @accountsEmptyAction.
  ///
  /// In es, this message translates to:
  /// **'Crear primera cuenta'**
  String get accountsEmptyAction;

  /// No description provided for @csvColumn.
  ///
  /// In es, this message translates to:
  /// **'Columna {number}'**
  String csvColumn(int number);

  /// No description provided for @csvRateMissing.
  ///
  /// In es, this message translates to:
  /// **'Indica la tasa {from} → {base}'**
  String csvRateMissing(String from, String base);

  /// No description provided for @csvImportResult.
  ///
  /// In es, this message translates to:
  /// **'Importados {imported} · ya existían {duplicates} · con error {failed}'**
  String csvImportResult(int imported, int duplicates, int failed);

  /// No description provided for @csvImportTitle.
  ///
  /// In es, this message translates to:
  /// **'Importar extracto CSV'**
  String get csvImportTitle;

  /// No description provided for @csvPickFile.
  ///
  /// In es, this message translates to:
  /// **'Elegir archivo CSV'**
  String get csvPickFile;

  /// No description provided for @csvPickAnotherFile.
  ///
  /// In es, this message translates to:
  /// **'Elegir otro archivo'**
  String get csvPickAnotherFile;

  /// No description provided for @csvIntro.
  ///
  /// In es, this message translates to:
  /// **'Descarga el extracto de tu banco en CSV. El archivo se procesa solo en este dispositivo y podrás revisar cada movimiento antes de importarlo.'**
  String get csvIntro;

  /// No description provided for @csvTargetAccount.
  ///
  /// In es, this message translates to:
  /// **'Importar a la cuenta'**
  String get csvTargetAccount;

  /// No description provided for @csvColumns.
  ///
  /// In es, this message translates to:
  /// **'Columnas'**
  String get csvColumns;

  /// No description provided for @csvHasHeader.
  ///
  /// In es, this message translates to:
  /// **'La primera fila es encabezado'**
  String get csvHasHeader;

  /// No description provided for @csvDateFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de fecha'**
  String get csvDateFormat;

  /// No description provided for @csvDebit.
  ///
  /// In es, this message translates to:
  /// **'Débito (gastos)'**
  String get csvDebit;

  /// No description provided for @csvCredit.
  ///
  /// In es, this message translates to:
  /// **'Crédito (ingresos)'**
  String get csvCredit;

  /// No description provided for @csvDecimalSeparator.
  ///
  /// In es, this message translates to:
  /// **'Separador decimal'**
  String get csvDecimalSeparator;

  /// No description provided for @csvDecimalPoint.
  ///
  /// In es, this message translates to:
  /// **'Punto: 1,234.50'**
  String get csvDecimalPoint;

  /// No description provided for @csvDecimalComma.
  ///
  /// In es, this message translates to:
  /// **'Coma: 1.234,50'**
  String get csvDecimalComma;

  /// No description provided for @csvInvertSign.
  ///
  /// In es, this message translates to:
  /// **'Invertir signo'**
  String get csvInvertSign;

  /// No description provided for @csvInvertSignHelp.
  ///
  /// In es, this message translates to:
  /// **'Actívalo si tu banco muestra los gastos en positivo'**
  String get csvInvertSignHelp;

  /// No description provided for @csvPreview.
  ///
  /// In es, this message translates to:
  /// **'Vista previa'**
  String get csvPreview;

  /// No description provided for @csvPreviewNeedsAccount.
  ///
  /// In es, this message translates to:
  /// **'Elige la cuenta para ver la vista previa.'**
  String get csvPreviewNeedsAccount;

  /// No description provided for @csvPreviewSummary.
  ///
  /// In es, this message translates to:
  /// **'{valid} para importar · {duplicates} ya importados · {errors} con error'**
  String csvPreviewSummary(int valid, int duplicates, int errors);

  /// No description provided for @csvAlreadyImported.
  ///
  /// In es, this message translates to:
  /// **'Ya importado'**
  String get csvAlreadyImported;

  /// No description provided for @csvMoreLines.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{…y 1 línea más} other{…y {count} líneas más}}'**
  String csvMoreLines(int count);

  /// No description provided for @csvImportAction.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Importar 1 movimiento} other{Importar {count} movimientos}}'**
  String csvImportAction(int count);

  /// No description provided for @categoryRestored.
  ///
  /// In es, this message translates to:
  /// **'Categoría restaurada'**
  String get categoryRestored;

  /// No description provided for @categoryArchived.
  ///
  /// In es, this message translates to:
  /// **'Categoría archivada'**
  String get categoryArchived;

  /// No description provided for @categoryAddSub.
  ///
  /// In es, this message translates to:
  /// **'Agregar subcategoría'**
  String get categoryAddSub;

  /// No description provided for @categoryNewSub.
  ///
  /// In es, this message translates to:
  /// **'Nueva subcategoría'**
  String get categoryNewSub;

  /// No description provided for @categoryNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva categoría'**
  String get categoryNew;

  /// No description provided for @categoryEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar categoría'**
  String get categoryEdit;

  /// No description provided for @categoryIcon.
  ///
  /// In es, this message translates to:
  /// **'Ícono'**
  String get categoryIcon;

  /// No description provided for @iconOriginal.
  ///
  /// In es, this message translates to:
  /// **'Ícono original'**
  String get iconOriginal;

  /// No description provided for @exchangeRatesIntro.
  ///
  /// In es, this message translates to:
  /// **'Se usan para el patrimonio neto y como sugerencia al registrar movimientos. Cambiar una tasa no modifica movimientos ya guardados.'**
  String get exchangeRatesIntro;

  /// No description provided for @exchangeRatesEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin tasas registradas'**
  String get exchangeRatesEmptyTitle;

  /// No description provided for @exchangeRatesEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Se guardan solas al registrar movimientos en otra moneda, o puedes agregarlas aquí.'**
  String get exchangeRatesEmptyMessage;

  /// No description provided for @exchangeRatesNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva tasa'**
  String get exchangeRatesNew;

  /// No description provided for @exchangeRateDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar esta tasa?'**
  String get exchangeRateDeleteTitle;

  /// No description provided for @exchangeRateDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'{rate}, del {date}. Los movimientos ya guardados no cambian.'**
  String exchangeRateDeleteBody(String rate, String date);

  /// No description provided for @incomeSourceLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la fuente'**
  String get incomeSourceLoadError;

  /// No description provided for @incomeSourceNotFound.
  ///
  /// In es, this message translates to:
  /// **'La fuente no existe'**
  String get incomeSourceNotFound;

  /// No description provided for @incomeSourceSaved.
  ///
  /// In es, this message translates to:
  /// **'Fuente guardada'**
  String get incomeSourceSaved;

  /// No description provided for @incomeSourceArchived.
  ///
  /// In es, this message translates to:
  /// **'Fuente archivada'**
  String get incomeSourceArchived;

  /// No description provided for @incomeSourceRestored.
  ///
  /// In es, this message translates to:
  /// **'Fuente restaurada'**
  String get incomeSourceRestored;

  /// No description provided for @incomeSourceEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar fuente'**
  String get incomeSourceEdit;

  /// No description provided for @incomeSourceNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva fuente de ingreso'**
  String get incomeSourceNew;

  /// No description provided for @incomeSourceNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Alquiler apartamento Naco'**
  String get incomeSourceNameHint;

  /// No description provided for @incomeSourcePayer.
  ///
  /// In es, this message translates to:
  /// **'Pagador u origen (opcional)'**
  String get incomeSourcePayer;

  /// No description provided for @incomeSourcePayerHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Empresa, inquilino, cliente'**
  String get incomeSourcePayerHint;

  /// No description provided for @incomeSourceAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta donde suele entrar (opcional)'**
  String get incomeSourceAccount;

  /// No description provided for @incomeSourceCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría por defecto (opcional)'**
  String get incomeSourceCategory;

  /// No description provided for @incomeSourceCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear fuente'**
  String get incomeSourceCreate;

  /// No description provided for @incomeSourcesLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las fuentes'**
  String get incomeSourcesLoadError;

  /// No description provided for @incomeSourcesEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Configura de dónde viene tu dinero'**
  String get incomeSourcesEmptyTitle;

  /// No description provided for @incomeSourcesEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Salario, alquiler de un apartamento, trabajos puntuales, ventas, comisiones… Cada fuente puede tener su pagador y cuenta por defecto.'**
  String get incomeSourcesEmptyMessage;

  /// No description provided for @incomeSourcesAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar fuente'**
  String get incomeSourcesAdd;

  /// No description provided for @preferencesBaseCurrency.
  ///
  /// In es, this message translates to:
  /// **'Moneda base'**
  String get preferencesBaseCurrency;

  /// No description provided for @preferencesBaseCurrencyHelp.
  ///
  /// In es, this message translates to:
  /// **'Los reportes se expresan en esta moneda'**
  String get preferencesBaseCurrencyHelp;

  /// No description provided for @preferencesSecondaryCurrencies.
  ///
  /// In es, this message translates to:
  /// **'Monedas secundarias'**
  String get preferencesSecondaryCurrencies;

  /// No description provided for @preferencesTheme.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get preferencesTheme;

  /// No description provided for @transactionClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get transactionClose;

  /// No description provided for @transactionDestination.
  ///
  /// In es, this message translates to:
  /// **'Destino'**
  String get transactionDestination;

  /// No description provided for @transactionReceived.
  ///
  /// In es, this message translates to:
  /// **'Recibido'**
  String get transactionReceived;

  /// No description provided for @transactionCounterparty.
  ///
  /// In es, this message translates to:
  /// **'Contraparte'**
  String get transactionCounterparty;

  /// No description provided for @transactionMethod.
  ///
  /// In es, this message translates to:
  /// **'Método'**
  String get transactionMethod;

  /// No description provided for @transactionInBase.
  ///
  /// In es, this message translates to:
  /// **'En {base}'**
  String transactionInBase(String base);

  /// No description provided for @transactionStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get transactionStatus;

  /// No description provided for @transactionNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get transactionNote;

  /// No description provided for @filterAmountRangeInvalid.
  ///
  /// In es, this message translates to:
  /// **'Revisa el rango de montos'**
  String get filterAmountRangeInvalid;

  /// No description provided for @filterAnyDate.
  ///
  /// In es, this message translates to:
  /// **'Cualquier fecha'**
  String get filterAnyDate;

  /// No description provided for @filterClear.
  ///
  /// In es, this message translates to:
  /// **'Limpiar'**
  String get filterClear;

  /// No description provided for @filterClearDates.
  ///
  /// In es, this message translates to:
  /// **'Quitar fechas'**
  String get filterClearDates;

  /// No description provided for @filterCategories.
  ///
  /// In es, this message translates to:
  /// **'Categorías (incluye subcategorías)'**
  String get filterCategories;

  /// No description provided for @filterMore.
  ///
  /// In es, this message translates to:
  /// **'Más criterios'**
  String get filterMore;

  /// No description provided for @filterCounterparty.
  ///
  /// In es, this message translates to:
  /// **'Comercio o persona contiene'**
  String get filterCounterparty;

  /// No description provided for @filterTagsHelp.
  ///
  /// In es, this message translates to:
  /// **'Separadas por coma; basta con que tenga una'**
  String get filterTagsHelp;

  /// No description provided for @filterMinAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto mínimo ({currency})'**
  String filterMinAmount(String currency);

  /// No description provided for @filterMaxAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto máximo ({currency})'**
  String filterMaxAmount(String currency);

  /// No description provided for @filterApply.
  ///
  /// In es, this message translates to:
  /// **'Aplicar filtros'**
  String get filterApply;

  /// No description provided for @filterRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar filtro'**
  String get filterRemove;

  /// No description provided for @filterRemoveAll.
  ///
  /// In es, this message translates to:
  /// **'Quitar todos'**
  String get filterRemoveAll;

  /// No description provided for @transactionLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el movimiento'**
  String get transactionLoadError;

  /// No description provided for @transactionUpdated.
  ///
  /// In es, this message translates to:
  /// **'Movimiento actualizado'**
  String get transactionUpdated;

  /// No description provided for @transactionSaved.
  ///
  /// In es, this message translates to:
  /// **'Movimiento guardado'**
  String get transactionSaved;

  /// No description provided for @transactionDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar movimiento?'**
  String get transactionDeleteTitle;

  /// No description provided for @transactionDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Podrás deshacerlo justo después.'**
  String get transactionDeleteBody;

  /// No description provided for @transactionDeleted.
  ///
  /// In es, this message translates to:
  /// **'Movimiento eliminado'**
  String get transactionDeleted;

  /// No description provided for @transactionEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar movimiento'**
  String get transactionEditTitle;

  /// No description provided for @transactionBalanceAdjustment.
  ///
  /// In es, this message translates to:
  /// **'Ajuste de saldo'**
  String get transactionBalanceAdjustment;

  /// No description provided for @transactionReceivedHelp.
  ///
  /// In es, this message translates to:
  /// **'Lo que llega a la cuenta destino en su moneda'**
  String get transactionReceivedHelp;

  /// No description provided for @transactionRateHelp.
  ///
  /// In es, this message translates to:
  /// **'1 {from} = ? {base}. Se guarda con el movimiento y no cambia después.'**
  String transactionRateHelp(String from, String base);

  /// No description provided for @transactionPaymentMethod.
  ///
  /// In es, this message translates to:
  /// **'Método de pago (opcional)'**
  String get transactionPaymentMethod;

  /// No description provided for @transactionMethodUnset.
  ///
  /// In es, this message translates to:
  /// **'Sin especificar'**
  String get transactionMethodUnset;

  /// No description provided for @transactionTagsOptional.
  ///
  /// In es, this message translates to:
  /// **'Etiquetas (opcional)'**
  String get transactionTagsOptional;

  /// No description provided for @transactionTagsHint.
  ///
  /// In es, this message translates to:
  /// **'Separadas por coma: viaje, trabajo'**
  String get transactionTagsHint;

  /// No description provided for @transactionNoteOptional.
  ///
  /// In es, this message translates to:
  /// **'Nota (opcional)'**
  String get transactionNoteOptional;

  /// No description provided for @transactionPendingTitle.
  ///
  /// In es, this message translates to:
  /// **'Pendiente de confirmar'**
  String get transactionPendingTitle;

  /// No description provided for @transactionPendingHelp.
  ///
  /// In es, this message translates to:
  /// **'Aún no aparece en el banco'**
  String get transactionPendingHelp;

  /// No description provided for @transactionIncomeSource.
  ///
  /// In es, this message translates to:
  /// **'Fuente de ingreso'**
  String get transactionIncomeSource;

  /// No description provided for @transactionIncomeSourceHelp.
  ///
  /// In es, this message translates to:
  /// **'Crea fuentes en Más › Fuentes de ingreso'**
  String get transactionIncomeSourceHelp;

  /// No description provided for @transactionPayer.
  ///
  /// In es, this message translates to:
  /// **'Pagador / origen (opcional)'**
  String get transactionPayer;

  /// No description provided for @transactionMerchant.
  ///
  /// In es, this message translates to:
  /// **'Comercio (opcional)'**
  String get transactionMerchant;

  /// No description provided for @transactionTransfer.
  ///
  /// In es, this message translates to:
  /// **'Transferencia'**
  String get transactionTransfer;

  /// No description provided for @transactionsSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar por descripción, cuenta, categoría o etiqueta'**
  String get transactionsSearchHint;

  /// No description provided for @transactionsSearchClear.
  ///
  /// In es, this message translates to:
  /// **'Limpiar búsqueda'**
  String get transactionsSearchClear;

  /// No description provided for @transactionsNoAccountTitle.
  ///
  /// In es, this message translates to:
  /// **'Primero crea una cuenta'**
  String get transactionsNoAccountTitle;

  /// No description provided for @transactionsNoAccountMessage.
  ///
  /// In es, this message translates to:
  /// **'Los movimientos siempre pertenecen a una cuenta: efectivo, banco o tarjeta.'**
  String get transactionsNoAccountMessage;

  /// No description provided for @transactionsLimitShown.
  ///
  /// In es, this message translates to:
  /// **'Se muestran los {count} movimientos más recientes.'**
  String transactionsLimitShown(int count);

  /// No description provided for @transactionsLimitSearched.
  ///
  /// In es, this message translates to:
  /// **'Se buscó en los {count} movimientos más recientes.'**
  String transactionsLimitSearched(int count);

  /// No description provided for @transactionsLimitMore.
  ///
  /// In es, this message translates to:
  /// **'Mostrar más'**
  String get transactionsLimitMore;

  /// No description provided for @transactionsLimitSearchMore.
  ///
  /// In es, this message translates to:
  /// **'Buscar en los anteriores'**
  String get transactionsLimitSearchMore;

  /// No description provided for @transactionsNoResultsTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados'**
  String get transactionsNoResultsTitle;

  /// No description provided for @transactionsNoResultsMessage.
  ///
  /// In es, this message translates to:
  /// **'Prueba con otra palabra o quita algún filtro.'**
  String get transactionsNoResultsMessage;

  /// No description provided for @transactionsEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin movimientos todavía'**
  String get transactionsEmptyTitle;

  /// No description provided for @transactionsEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Registra tu primer ingreso, gasto o transferencia.'**
  String get transactionsEmptyMessage;

  /// No description provided for @transactionsMonthBalance.
  ///
  /// In es, this message translates to:
  /// **'Balance del mes'**
  String get transactionsMonthBalance;

  /// No description provided for @transactionsCategoryOrSource.
  ///
  /// In es, this message translates to:
  /// **'Categoría / fuente'**
  String get transactionsCategoryOrSource;

  /// No description provided for @sectionError.
  ///
  /// In es, this message translates to:
  /// **'Algo salió mal al mostrar esta sección.'**
  String get sectionError;

  /// No description provided for @commonCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get commonEdit;

  /// No description provided for @commonArchive.
  ///
  /// In es, this message translates to:
  /// **'Archivar'**
  String get commonArchive;

  /// No description provided for @commonRestore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar'**
  String get commonRestore;

  /// No description provided for @commonOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones'**
  String get commonOptions;

  /// No description provided for @commonName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get commonName;

  /// No description provided for @commonType.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get commonType;

  /// No description provided for @commonCurrency.
  ///
  /// In es, this message translates to:
  /// **'Moneda'**
  String get commonCurrency;

  /// No description provided for @commonDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get commonDate;

  /// No description provided for @tutorialProgress.
  ///
  /// In es, this message translates to:
  /// **'Paso {step} de {total}'**
  String tutorialProgress(int step, int total);

  /// No description provided for @tutorialSkip.
  ///
  /// In es, this message translates to:
  /// **'Omitir'**
  String get tutorialSkip;

  /// No description provided for @tutorialBack.
  ///
  /// In es, this message translates to:
  /// **'Atrás'**
  String get tutorialBack;

  /// No description provided for @tutorialNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get tutorialNext;

  /// No description provided for @tutorialStart.
  ///
  /// In es, this message translates to:
  /// **'Empezar'**
  String get tutorialStart;

  /// No description provided for @tutorialDone.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get tutorialDone;

  /// No description provided for @tutorialCreateAccount.
  ///
  /// In es, this message translates to:
  /// **'Crear mi primera cuenta'**
  String get tutorialCreateAccount;

  /// No description provided for @tutorialWelcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Conoce Finan en un minuto'**
  String get tutorialWelcomeTitle;

  /// No description provided for @tutorialWelcomeBody.
  ///
  /// In es, this message translates to:
  /// **'Te enseñamos dónde está cada cosa en la app. Puedes omitirlo y verlo después en Más > Configuración.'**
  String get tutorialWelcomeBody;

  /// No description provided for @tutorialAccountsTitle.
  ///
  /// In es, this message translates to:
  /// **'Tus cuentas'**
  String get tutorialAccountsTitle;

  /// No description provided for @tutorialAccountsBody.
  ///
  /// In es, this message translates to:
  /// **'Aquí van tu efectivo, tus cuentas de banco, tus ahorros y tus tarjetas. Finan calcula el saldo de cada una.'**
  String get tutorialAccountsBody;

  /// No description provided for @tutorialTransactionsTitle.
  ///
  /// In es, this message translates to:
  /// **'Tus movimientos'**
  String get tutorialTransactionsTitle;

  /// No description provided for @tutorialTransactionsBody.
  ///
  /// In es, this message translates to:
  /// **'Todos tus gastos, ingresos y transferencias. Puedes buscarlos, filtrarlos y corregirlos.'**
  String get tutorialTransactionsBody;

  /// No description provided for @tutorialReportsTitle.
  ///
  /// In es, this message translates to:
  /// **'En qué se va el dinero'**
  String get tutorialReportsTitle;

  /// No description provided for @tutorialReportsBody.
  ///
  /// In es, this message translates to:
  /// **'Mira cuánto ganas y gastas en cada periodo, y en qué categorías.'**
  String get tutorialReportsBody;

  /// No description provided for @tutorialInboxTitle.
  ///
  /// In es, this message translates to:
  /// **'Alertas de tu banco'**
  String get tutorialInboxTitle;

  /// No description provided for @tutorialInboxBody.
  ///
  /// In es, this message translates to:
  /// **'Pega aquí la alerta que te manda el banco y Finan prepara el movimiento. Nada se guarda hasta que lo apruebes.'**
  String get tutorialInboxBody;

  /// No description provided for @tutorialOptionsTitle.
  ///
  /// In es, this message translates to:
  /// **'Pagos, préstamos y metas'**
  String get tutorialOptionsTitle;

  /// No description provided for @tutorialOptionsBody.
  ///
  /// In es, this message translates to:
  /// **'Aquí están los pagos que se repiten, los préstamos, las metas de ahorro, las categorías y las compras en línea.'**
  String get tutorialOptionsBody;

  /// No description provided for @tutorialSettingsTitle.
  ///
  /// In es, this message translates to:
  /// **'PIN y respaldo'**
  String get tutorialSettingsTitle;

  /// No description provided for @tutorialSettingsBody.
  ///
  /// In es, this message translates to:
  /// **'Protege la app con un PIN y guarda un respaldo de tus datos. También puedes volver a ver este tutorial.'**
  String get tutorialSettingsBody;

  /// No description provided for @tutorialPrivacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Oculta tus montos'**
  String get tutorialPrivacyTitle;

  /// No description provided for @tutorialPrivacyBody.
  ///
  /// In es, this message translates to:
  /// **'Toca el ojo para esconder todos los montos cuando haya alguien cerca. Tócalo otra vez para verlos.'**
  String get tutorialPrivacyBody;

  /// No description provided for @tutorialFirstAccountTitle.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primera cuenta'**
  String get tutorialFirstAccountTitle;

  /// No description provided for @tutorialFirstAccountBody.
  ///
  /// In es, this message translates to:
  /// **'Empieza por tu efectivo o tu banco, con el dinero que tienes hoy. Después podrás anotar tus gastos e ingresos.'**
  String get tutorialFirstAccountBody;

  /// No description provided for @tutorialNewTitle.
  ///
  /// In es, this message translates to:
  /// **'Anota un movimiento'**
  String get tutorialNewTitle;

  /// No description provided for @tutorialNewBody.
  ///
  /// In es, this message translates to:
  /// **'Toca Nuevo cada vez que gastes o recibas dinero. En un gasto puedes escanear la factura y Finan llena los datos.'**
  String get tutorialNewBody;

  /// No description provided for @tutorialReplayTitle.
  ///
  /// In es, this message translates to:
  /// **'Ver el tutorial'**
  String get tutorialReplayTitle;

  /// No description provided for @tutorialReplaySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Repasa dónde está cada cosa'**
  String get tutorialReplaySubtitle;

  /// No description provided for @commonAccount.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get commonAccount;

  /// No description provided for @commonAmount.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get commonAmount;

  /// No description provided for @commonColor.
  ///
  /// In es, this message translates to:
  /// **'Color'**
  String get commonColor;

  /// No description provided for @commonNone.
  ///
  /// In es, this message translates to:
  /// **'Ninguna'**
  String get commonNone;

  /// No description provided for @commonSaveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get commonSaveChanges;

  /// No description provided for @commonUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get commonUndo;

  /// No description provided for @commonArchived.
  ///
  /// In es, this message translates to:
  /// **'Archivada'**
  String get commonArchived;

  /// No description provided for @commonShowArchived.
  ///
  /// In es, this message translates to:
  /// **'Mostrar archivadas'**
  String get commonShowArchived;

  /// No description provided for @commonHideArchived.
  ///
  /// In es, this message translates to:
  /// **'Ocultar archivadas'**
  String get commonHideArchived;

  /// No description provided for @commonDescription.
  ///
  /// In es, this message translates to:
  /// **'Descripción'**
  String get commonDescription;

  /// No description provided for @commonTags.
  ///
  /// In es, this message translates to:
  /// **'Etiquetas'**
  String get commonTags;

  /// No description provided for @commonPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get commonPending;

  /// No description provided for @commonRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa'**
  String get commonRate;

  /// No description provided for @commonFilters.
  ///
  /// In es, this message translates to:
  /// **'Filtros'**
  String get commonFilters;

  /// No description provided for @commonSource.
  ///
  /// In es, this message translates to:
  /// **'Fuente'**
  String get commonSource;

  /// No description provided for @commonInvalidRate.
  ///
  /// In es, this message translates to:
  /// **'Indica una tasa válida'**
  String get commonInvalidRate;

  /// No description provided for @commonReopenApp.
  ///
  /// In es, this message translates to:
  /// **'Cierra y vuelve a abrir la app.'**
  String get commonReopenApp;

  /// No description provided for @commonRateFromTo.
  ///
  /// In es, this message translates to:
  /// **'Tasa {from} → {base}'**
  String commonRateFromTo(String from, String base);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
