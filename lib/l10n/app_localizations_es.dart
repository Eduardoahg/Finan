// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get navHome => 'Inicio';

  @override
  String get navTransactions => 'Movimientos';

  @override
  String get navAccounts => 'Cuentas';

  @override
  String get navReports => 'Reportes';

  @override
  String get navMore => 'Más';

  @override
  String get privacyShow => 'Mostrar montos';

  @override
  String get privacyHide => 'Ocultar montos';

  @override
  String get amountHidden => 'Monto oculto';

  @override
  String get actionNewTransaction => 'Nuevo movimiento';

  @override
  String get actionNew => 'Nuevo';

  @override
  String get actionCreateAccount => 'Crear cuenta';

  @override
  String get actionSeeAll => 'Ver todos';

  @override
  String get dashboardWelcomeTitle => 'Bienvenido a Finan';

  @override
  String get dashboardWelcomeMessage =>
      'Crea tu primera cuenta para ver tu patrimonio, tus gastos del mes y los próximos pagos de tus tarjetas.';

  @override
  String get dashboardNetWorth => 'Patrimonio neto';

  @override
  String get dashboardAssets => 'Lo que tienes';

  @override
  String get dashboardLiabilities => 'Lo que debes';

  @override
  String dashboardMissingRates(String currencies) {
    return 'Sin tasa para $currencies: esas cuentas no se suman. Toca para registrar una tasa.';
  }

  @override
  String dashboardByType(String currency) {
    return 'Por tipo de cuenta ($currency)';
  }

  @override
  String get dashboardUpcomingPayments => 'Próximos pagos de tarjetas';

  @override
  String get dueToday => 'Vence hoy';

  @override
  String get dueTomorrow => 'Vence mañana';

  @override
  String dueInDays(int days, String date) {
    return 'Vence en $days días · $date';
  }

  @override
  String get dashboardRecent => 'Movimientos recientes';

  @override
  String get dashboardNoTransactions => 'Aún no hay movimientos.';

  @override
  String get reportsTitle => 'Reportes';

  @override
  String reportsNote(String currency) {
    return 'Montos en $currency. Las transferencias y ajustes no cuentan como ingreso ni gasto.';
  }

  @override
  String get reportsMonthly => 'Ingresos y gastos por mes';

  @override
  String get reportsChart => 'Gráfico';

  @override
  String get reportsTable => 'Tabla';

  @override
  String get income => 'Ingresos';

  @override
  String get expenses => 'Gastos';

  @override
  String get balance => 'Balance';

  @override
  String get month => 'Mes';

  @override
  String get reportsEmptyPeriod => 'Sin ingresos ni gastos en este periodo.';

  @override
  String get reportsByCategory => 'Gastos por categoría';

  @override
  String get reportsNoExpenses => 'Sin gastos en este periodo.';

  @override
  String get reportsNoCategory => 'Sin categoría';

  @override
  String get reportsDeletedCategory => 'Categoría eliminada';

  @override
  String transactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count movimientos',
      one: '1 movimiento',
    );
    return '$_temp0';
  }

  @override
  String get reportsBySource => 'Ingresos por fuente';

  @override
  String get reportsNoIncome => 'Sin ingresos en este periodo.';

  @override
  String get reportsNoSource => 'Sin fuente';

  @override
  String get reportsDeletedSource => 'Fuente eliminada';

  @override
  String get reportsByCurrency => 'Por moneda original';

  @override
  String get chartIncomeLegend => 'Ingresos (sobre la línea)';

  @override
  String get chartExpenseLegend => 'Gastos (bajo la línea)';

  @override
  String chartTooltip(String income, String expense, String balance) {
    return 'Ingresos  $income\nGastos    $expense\nBalance   $balance';
  }

  @override
  String get periodThisMonth => 'Este mes';

  @override
  String get periodLastMonth => 'Mes pasado';

  @override
  String get periodLast3Months => 'Últimos 3 meses';

  @override
  String get periodLast6Months => 'Últimos 6 meses';

  @override
  String get periodLast12Months => 'Últimos 12 meses';

  @override
  String get periodThisYear => 'Este año';

  @override
  String get recurringNoticeTitle => 'Tienes un movimiento por confirmar';

  @override
  String recurringNoticeBody(String name, String date, String reason) {
    return '$name, $date: $reason';
  }

  @override
  String get recurringNoticeLastChanceTitle => 'Última oportunidad: se perderá en 48 h';

  @override
  String recurringNoticeLastChanceBody(String name, String date, String amount, String reason) {
    return '$name, $date, $amount: $reason';
  }

  @override
  String get recurringReasonPaused => 'la regla estaba pausada';

  @override
  String get recurringReasonAwaiting => 'esperando tu confirmación';

  @override
  String recurringReasonMissingRate(String from, String to) {
    return 'sin tasa $from→$to';
  }

  @override
  String recurringReasonStaleRate(String from, String to) {
    return 'la tasa $from→$to es muy antigua';
  }

  @override
  String get recurringReasonMissingToAmount => 'falta el monto de destino';

  @override
  String get recurringReasonAccountArchived => 'cuenta archivada';

  @override
  String get recurringReasonAccountMissing => 'cuenta no disponible';

  @override
  String get recurringReasonCategoryMissing => 'categoría no disponible';

  @override
  String get recurringReasonCurrencyMismatch => 'la moneda de la cuenta cambió';

  @override
  String get recurringReasonInvalid => 'datos incompletos';
}
