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
